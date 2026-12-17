--!strict
-- Altitude et matériau en tout point d'un continent. Logique pure : les données du continent
-- (ContinentData), son relief dessiné (MapLayout) et les réglages (ReliefStyle) sont injectés.
-- Couches, dans l'ordre : régions déformées (base, collines, signature), massif, chaînes et détails
-- (vallées, dunes, plateaux, crevasses, caldeira), rivière sinueuse, côtes (baies, îlots, falaises),
-- lacs et mares, puis routes, villes et chemins qui aplanissent par-dessus. Tout est une fonction
-- de (x, z) : aucun état, et aucune allocation dans `sample` (les distances régionales sont réutilisées).

local ReliefStyle = (require :: any)(
	if game ~= nil
		then game:GetService("ReplicatedStorage")
			:WaitForChild("Shared")
			:WaitForChild("data")
			:WaitForChild("ReliefStyle")
		else "../data/ReliefStyle"
)
local PlateauData = (require :: any)(
	if game ~= nil
		then game:GetService("ReplicatedStorage")
			:WaitForChild("Shared")
			:WaitForChild("data")
			:WaitForChild("PlateauData")
		else "../data/PlateauData"
)

local PATH_MARGIN = 3 -- replat au-delà de la largeur du chemin (les voxels font 4 studs)
local MAX_SHOULDER = 90 -- raccord latéral le plus large entre un chemin et la montagne
local CELL = 256
local CUT = 40 -- demi-largeur de la tranchée d'une route sous un chemin plus haut

local TUNING = ReliefStyle.tuning
local LIMITS = ReliefStyle.limits
local LAKES = ReliefStyle.lakes
local GRAD = LIMITS.noiseGradient
local PLATEAU = ReliefStyle.plateau
local TOP_R = PlateauData.topRadius
local FOOT_R = PlateauData.footRadius
local TOP_Y = PlateauData.topY
local CARDINALS = { 0, 90, 180, -90 } -- axes des rampes (degrés, comme atan2)

type Segment = {
	ax: number,
	az: number,
	ay: number,
	bx: number,
	bz: number,
	by: number,
	half: number,
}

type Style = { [string]: number }

local Relief = {}

local function smooth(a: number, b: number, x: number): number
	local t = math.clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end

local function n(x: number, z: number, scale: number, offset: number): number
	return math.noise(x / scale + offset, z / scale - offset, 0.37)
end

-- Bruit décorrélé des autres : une graine par couche.
local function m(x: number, z: number, scale: number, seed: number): number
	return math.noise(x / scale + seed * 1.7, z / scale - seed * 2.3, 0.61 + seed * 0.13)
end

-- Chaînes : ridged noise basse fréquence dans un repère étiré (crêtes allongées, pas de cellules).
-- Trois octaves seulement, pondérées faiblement : l'essentiel de l'amplitude est à grande échelle.
local RIDGE_COS, RIDGE_SIN = math.cos(TUNING.ridgeAngle), math.sin(TUNING.ridgeAngle)
local function ridged(x: number, z: number): number
	local u = x * RIDGE_COS + z * RIDGE_SIN
	local v = -x * RIDGE_SIN + z * RIDGE_COS
	local px, pz = u / TUNING.ridgeLong, v / TUNING.ridgeShort
	local sum, amp, weight, total = 0, 1, 1, 0
	for octave = 1, 3 do
		local r = 1 - math.abs(math.noise(px, pz, 0.21 * octave))
		r = r * r * weight
		weight = math.clamp(r * 1.8, 0, 1)
		sum += r * amp
		total += amp
		amp *= TUNING.ridgePersist
		px *= 2
		pz *= 2
	end
	return sum / total
end

-- Vallée en V le long d'une ligne de drainage (passage par zéro d'un bruit). La distance à la
-- ligne est sous-estimée par |v| * échelle / GRAD : la pente du creusement reste donc <= cap.
local function valleyCut(x: number, z: number, depth: number, cap: number): number
	local dist = math.abs(m(x, z, TUNING.valleyScale, 1)) * TUNING.valleyScale / GRAD
	return depth * math.max(0, 1 - dist * cap / depth)
end

-- Crevasses : fentes en V sur des plaques de glacier (mêmes garanties de pente que les vallées).
local function crevasseCut(x: number, z: number, depth: number): number
	local dist = math.abs(m(x, z, TUNING.crevasseScale, 3)) * TUNING.crevasseScale / GRAD
	local cover = smooth(0, 0.25, m(x, z, TUNING.crevasseCover, 4))
	return depth * math.max(0, 1 - dist * LIMITS.mountainSlope / depth) * cover
end

-- Dunes : ondes parallèles à la direction du vent, sinueuses, crêtes arrondies.
local function duneAt(x: number, z: number, amp: number, dirX: number, dirZ: number): number
	local u = x * dirX + z * dirZ + m(x, z, 500, 5) * TUNING.duneWarp
	local s = 0.5 + 0.5 * math.sin(u * (2 * math.pi / TUNING.duneLength))
	return amp * s * s
end

-- Caldeira : cuvette au centre de la région, bordure surélevée plus loin.
local function calderaAt(x: number, z: number, cx: number, cz: number, depth: number): number
	local d = math.sqrt((x - cx) ^ 2 + (z - cz) ^ 2)
	local R = TUNING.calderaRadius
	return -depth * (1 - smooth(0, R, d))
		+ TUNING.calderaRim * smooth(0.45 * R, 0.8 * R, d) * (1 - smooth(R, 1.5 * R, d))
end

local function segDist(px: number, pz: number, line: { { number } }): number
	local best = 1e9
	for i = 1, #line - 1 do
		local ax, az, bx, bz = line[i][1], line[i][2], line[i + 1][1], line[i + 1][2]
		local dx, dz = bx - ax, bz - az
		local t =
			math.clamp(((px - ax) * dx + (pz - az) * dz) / math.max(dx * dx + dz * dz, 1e-6), 0, 1)
		local d = math.sqrt((px - ax - dx * t) ^ 2 + (pz - az - dz * t) ^ 2)
		best = math.min(best, d)
	end
	return best
end

-- Plateau central (PlateauData). Angle (degrés) entre (x, z) et l'axe de rampe le plus proche.
local function cardinalGap(x: number, z: number): number
	local a = math.deg(math.atan2(z, x))
	local best = 180
	for _, c in CARDINALS do
		best = math.min(best, math.abs((a - c + 540) % 360 - 180))
	end
	return best
end

-- Poids du plateau (1 = dans la falaise ou sur le dessus, 0 = terrain normal), altitude imposée,
-- matériau. Le bord et la falaise sont décalés par un bruit, sauf à l'axe des rampes (chemin exact).
local function plateauAt(x: number, z: number): (number, number, string)
	local r = math.sqrt(x * x + z * z)
	if r > FOOT_R + 100 then
		return 0, 0, ""
	end
	local irregular =
		smooth(PLATEAU.cardinalGap, PLATEAU.cardinalGap + PLATEAU.cardinalFade, cardinalGap(x, z))
	local q = r + irregular * m(x, z, PLATEAU.edgeScale, 41) * PLATEAU.edgeNoise * 2
	local w = 1 - smooth(FOOT_R, FOOT_R + 50, q)
	if w <= 0 then
		return 0, 0, ""
	end
	local sector = PlateauData.sectorAt(x, z)
	local kind: string = if sector then sector.kind else "prairie"
	if q <= TOP_R then
		local amp: number = if r < 1000
			then PLATEAU.topMicro.capitale
			else (PLATEAU.topMicro[kind] or 2)
		local h = TOP_Y + amp * m(x, z, 260, 43) + 1.5 * n(x, z, 1400, 44)
		local patch = n(x, z, 120, 45)
		local material: string
		if kind == "champs" then
			material = if patch > 0.2 then "Ground" else "Grass"
		elseif kind == "prairie" then
			material = if patch > 0.3 then "LeafyGrass" else "Grass"
		else
			material = if patch > 0.25 then "Grass" else "LeafyGrass"
		end
		return w, h, material
	end
	if q >= FOOT_R then
		return w, PlateauData.footY, "Slate"
	end
	-- Falaise : marches (paliers plats en Ground/Grass, contremarches en Rock), sauf au bord et au pied.
	local base = PlateauData.cliffHeight(q)
	local k = base / PLATEAU.march
	local floor = math.floor(k)
	local f = k - floor
	local stepped = (floor + smooth(1 - PLATEAU.riser, 1, f)) * PLATEAU.march
	local mask = smooth(TOP_R, TOP_R + 15, q) * (1 - smooth(FOOT_R - 30, FOOT_R, q))
	local h = base + (stepped - base) * PLATEAU.marchMix * mask
	local material: string
	if mask < 0.5 then
		material = "Slate"
	elseif f >= 1 - PLATEAU.riser then
		material = "Rock"
	elseif n(x, z, 90, 46) > 0 then
		material = "Ground"
	else
		material = "Grass"
	end
	return w, h, material
end

-- Range les tronçons des chemins dans une grille pour ne tester que les voisins.
local function buildGrid(paths: { any }): { [string]: { Segment } }
	local grid: { [string]: { Segment } } = {}
	for _, path in paths do
		for i = 1, #path.points - 1 do
			local a, b = path.points[i], path.points[i + 1]
			local segment: Segment = {
				ax = a[1],
				az = a[2],
				ay = a[3],
				bx = b[1],
				bz = b[2],
				by = b[3],
				half = path.width / 2,
			}
			local reach = segment.half + PATH_MARGIN + MAX_SHOULDER
			local x0, x1 = math.min(a[1], b[1]) - reach, math.max(a[1], b[1]) + reach
			local z0, z1 = math.min(a[2], b[2]) - reach, math.max(a[2], b[2]) + reach
			for cx = x0 // CELL, x1 // CELL do
				for cz = z0 // CELL, z1 // CELL do
					local id = `{cx}:{cz}`
					local list = grid[id]
					if list == nil then
						list = {}
						grid[id] = list
					end
					table.insert(list :: { Segment }, segment)
				end
			end
		end
	end
	return grid
end

function Relief.new(continent: any, layout: any)
	-- Les rampes du plateau sont des chemins comme les autres (aplanissement exact, pente <= 0,28).
	local allPaths: { any } = table.clone(layout.paths)
	for _, ramp in PlateauData.ramps do
		table.insert(allPaths, ramp)
	end
	local grid = buildGrid(allPaths)
	-- Villages du dessus : posés à l'altitude du plateau.
	local villageList: { any } = table.clone(layout.villages)
	for _, village in PlateauData.villages do
		table.insert(villageList, {
			id = village.id,
			name = village.name,
			x = village.x,
			z = village.z,
			y = TOP_Y,
			radius = village.radius,
		})
	end
	local startZone = continent.startZone
	local massif = layout.massif
	local blend = continent.regionBlend * TUNING.regionBlendScale

	-- Une signature par région, complétée par les valeurs par défaut. Les dunes ont une direction.
	local styles: { Style } = {}
	for i, r in continent.regions do
		local own: any = ReliefStyle.regions[r.id] or {}
		local s: Style = {}
		for key, default in ReliefStyle.defaults do
			s[key] = own[key] or default
		end
		s.dirX = math.cos(own.duneDir or 0)
		s.dirZ = math.sin(own.duneDir or 0)
		styles[i] = s
	end
	local dists: { number } = table.create(#continent.regions, 0)

	local function startSample(x: number, z: number): (number, number, number)
		local h = 18 + n(x, z, 420, 3.1) * 26 + n(x, z, 140, 7.7) * 9 + n(x, z, 45, 1.3) * 2
		local road = segDist(x, z, startZone.road)
		if road < 40 then
			local calm = 18 + n(x, z, 420, 3.1) * 18
			h += (calm - h) * (1 - smooth(10, 40, road))
		end
		for _, c in startZone.camps do
			local d = math.sqrt((x - c[1]) ^ 2 + (z - c[2]) ^ 2)
			h += (c[4] - h) * (1 - smooth(c[3], c[3] + 60, d))
		end
		for _, t in startZone.towns do
			local d = math.sqrt((x - t[1]) ^ 2 + (z - t[2]) ^ 2)
			h += (t[4] - h) * (1 - smooth(t[3], t[3] + 110, d))
		end
		local river = segDist(x, z, startZone.river)
		h += (-8 - h) * (1 - smooth(18, 75, river))
		local coast = 730 + n(x, 0, 260, 5.5) * 120
		h += (3 - h) * smooth(coast - 130, coast - 30, z)
		h += (-34 - h) * smooth(coast - 20, coast + 110, z)
		return h, road, river
	end

	-- Sommets dessinés à la main : arêtes nulles au sommet et au pied pour garder l'altitude annoncée.
	local function peaksAt(x: number, z: number, h: number, open: number): number
		for _, peak in layout.peaks do
			local dx, dz = x - peak.x, z - peak.z
			if dx * dx + dz * dz < peak.radius * peak.radius then
				local away = math.sqrt(dx * dx + dz * dz)
				local t = 1 - away / peak.radius
				local ridge = (0.5 - math.abs(n(x, z, 190, 8.4))) * 280 * t * (1 - t)
				local top = massif.baseHeight + (peak.height - massif.baseHeight) * t ^ 1.5 + ridge
				if top > h then
					h += (top - h) * open
				end
			end
		end
		return h
	end

	local function villages(x: number, z: number, h: number): (number, number)
		local nearest = 1e9
		for _, village in villageList do
			local d = math.sqrt((x - village.x) ^ 2 + (z - village.z) ^ 2) - village.radius
			nearest = math.min(nearest, d)
			if d < 120 then
				local shoulder = math.clamp(math.abs(h - village.y) * 0.6, 20, 120)
				h += (village.y - h) * (1 - smooth(4, shoulder, d))
			end
		end
		return h, nearest
	end

	-- Chemins : altitude exacte sur toute la largeur, puis raccord doux.
	-- Renvoie l'altitude et la distance au bord du chemin (négative = dessus).
	local function paths(x: number, z: number, h: number): (number, number)
		local list = grid[`{x // CELL}:{z // CELL}`]
		if list == nil then
			return h, 1e9
		end
		local edge = 1e9
		local onSum, onWeight, nearSum, nearWeight, gapMin = 0, 0, 0, 0, 1e9
		for _, s in list do
			local dx, dz = s.bx - s.ax, s.bz - s.az
			local t = math.clamp(
				((x - s.ax) * dx + (z - s.az) * dz) / math.max(dx * dx + dz * dz, 1e-6),
				0,
				1
			)
			local d = math.sqrt((x - s.ax - dx * t) ^ 2 + (z - s.az - dz * t) ^ 2)
			local y = s.ay + (s.by - s.ay) * t
			edge = math.min(edge, d - s.half)
			local gap = d - s.half - PATH_MARGIN
			if gap <= 0 then
				local w = 1 / (d + 0.25) ^ 4
				onSum += y * w
				onWeight += w
			elseif gap < MAX_SHOULDER then
				local w = 1 / gap ^ 2
				nearSum += y * w
				nearWeight += w
				gapMin = math.min(gapMin, gap)
			end
		end
		if onWeight > 0 then
			return onSum / onWeight, edge
		end
		if nearWeight > 0 then
			local y = nearSum / nearWeight
			local shoulder = math.clamp(math.abs(h - y) * 0.5, 14, MAX_SHOULDER)
			h += (y - h) * (1 - smooth(0, shoulder, gapMin))
		end
		return h, edge
	end

	local relief = {}

	-- Distance au bord du chemin le plus proche (négative = sur le chemin).
	function relief.pathEdge(x: number, z: number): number
		local _, edge = paths(x, z, 0)
		return edge
	end

	-- Altitude et nom de matériau (Enum.Material) en un point.
	function relief.sample(x: number, z: number): (number, string)
		-- Régions : frontières déformées par deux octaves de bruit ; poids continus et larges.
		local wx = x
			+ m(x, z, 9000, 31) * TUNING.regionWarp
			+ m(x, z, 3000, 32) * TUNING.regionWarp2
		local wz = z
			+ m(x, z, 9000, 33) * TUNING.regionWarp
			+ m(x, z, 3000, 34) * TUNING.regionWarp2
		local nearest = 1e12
		for i, r in continent.regions do
			local d = math.sqrt((wx - r.x) ^ 2 + (wz - r.z) ^ 2)
			dists[i] = d
			if d < nearest then
				nearest = d
			end
		end
		local base, hills, peaks, total = 0, 0, 0, 0
		local plain, micro, ridge, valley, dune, dirX, dirZ = 0, 0, 0, 0, 0, 0, 0
		local mesa, crevasse, marsh, cliff, snowLine, calderaSum = 0, 0, 0, 0, 0, 0
		-- Deux régions dominantes : le matériau du sol se mélange entre elles près de la frontière.
		local w1, w2, r1, r2 = 0, 0, nil, nil
		for i, r in continent.regions do
			local w = math.max(0, 1 - (dists[i] - nearest) / blend)
			if w > 0 then
				w *= w
				if w > w1 then
					w2, r2, w1, r1 = w1, r1, w, r
				elseif w > w2 then
					w2, r2 = w, r
				end
				local s = styles[i]
				base += r.base * w
				hills += r.hills * w
				peaks += r.peaks * w
				plain += s.plain * w
				micro += s.micro * w
				ridge += s.ridge * w
				valley += s.valley * w
				dune += s.dune * w
				dirX += s.dirX * w
				dirZ += s.dirZ * w
				mesa += s.mesa * w
				crevasse += s.crevasse * w
				marsh += s.marsh * w
				cliff += s.cliff * w
				snowLine += s.snowLine * w
				if s.caldera > 0 then
					calderaSum += w * calderaAt(x, z, r.x, r.z, s.caldera)
				end
				total += w
			end
		end
		local inv = 1 / total
		base, hills, peaks = base * inv, hills * inv, peaks * inv
		plain, micro, ridge = plain * inv, micro * inv, ridge * inv
		valley, dune, mesa = valley * inv, dune * inv, mesa * inv
		crevasse, marsh, cliff = crevasse * inv, marsh * inv, cliff * inv
		snowLine, calderaSum = snowLine * inv, calderaSum * inv

		-- Relief de base : ondulations douces à grande échelle, micro-relief discret.
		local h = base
			+ n(x, z, TUNING.rollScale, 3.1) * hills * plain * 0.9
			+ n(x, z, 620, 7.7) * hills * plain * 0.25
			+ m(x, z, TUNING.microScale, 1) * TUNING.microAmp * micro

		local road = 1e9
		for _, line in continent.roads do
			road = math.min(road, segDist(x, z, line))
		end
		local cityDistance = 1e9
		for _, c in continent.cities do
			cityDistance =
				math.min(cityDistance, math.sqrt((x - c.x) ^ 2 + (z - c.z) ^ 2) - c.radius)
		end

		-- Massif : le cœur est un plateau d'altitude, puis les chaînes et sommets le dessinent.
		local mOpen = smooth(60, 520, road)
		local dm = math.sqrt((x - massif.x) ^ 2 + (z - massif.z) ^ 2)
		local inside = 1 - smooth(massif.radius * 0.7, massif.radius, dm)
		if inside > 0 then
			local floor = massif.baseHeight + n(x, z, 1500, 6.1) * 45 + n(x, z, 600, 2.9) * 12
			h += (floor - h) * inside * mOpen
		end

		-- Détails : atténués près des routes et des villes (ils ne gênent ni les déplacements ni la ville).
		local near = smooth(TUNING.roadClear, TUNING.roadFade, road)
			* smooth(120, 500, cityDistance)
		local detail, crest, crack, hollow = 0, 0, 0, 0
		local crestAmp = peaks * ridge
		if crestAmp > 0.5 then
			local cx = x + m(x, z, 2500, 1) * TUNING.ridgeWarp
			local cz = z + m(x, z, 2500, 2) * TUNING.ridgeWarp
			-- Cols : la chaîne s'abaisse par endroits, le long de sa crête.
			local pass = 0.55 + 0.45 * smooth(-0.3, 0.3, m(x, z, TUNING.passScale, 5))
			crest = ridged(cx, cz) * pass
			detail += crestAmp * crest
		end
		local cap = LIMITS.lowSlope
			+ (LIMITS.mountainSlope - LIMITS.lowSlope) * math.clamp(crestAmp / 200, 0, 1)
		if valley > 0.5 then
			-- Vallées en V : elles se regroupent en réseaux, et forment des creux où la neige s'accumule.
			local network = smooth(0.1, 0.5, m(x, z, TUNING.valleyNetwork, 9))
			local carve = valleyCut(x, z, valley, cap) * network
			detail -= carve
			hollow = carve / valley
		end
		if dune > 0.5 then
			local len = math.max(math.sqrt(dirX * dirX + dirZ * dirZ), 1e-6)
			detail += duneAt(x, z, dune, dirX / len, dirZ / len)
		end
		if mesa > 0.5 then
			detail += mesa * smooth(-0.1, 0.2, m(x, z, TUNING.mesaScale, 6))
		end
		if crevasse > 0.5 then
			local carve = crevasseCut(x, z, crevasse)
			detail -= carve
			crack = carve / crevasse
		end
		h += (detail + calderaSum) * near
		h = peaksAt(x, z, h, mOpen)

		-- Routes : calme au plus près, raccord jusqu'à 90 studs.
		if road < 90 then
			local calm = base + n(x, z, 620, 3.1) * math.min(hills, 18)
			h += (calm - h) * (1 - smooth(18, 90, road))
		end
		for _, c in continent.cities do
			local d = math.sqrt((x - c.x) ^ 2 + (z - c.z) ^ 2) - c.radius
			if d < 260 then
				h += (c.y - h) * (1 - smooth(0, 260, d))
			end
		end

		-- Rivière sinueuse : la distance est mesurée depuis un point déformé (méandres). Fond à -9
		-- (eau), berges en V qui montent, creusement fondu vers `riverFade`.
		local rx = x + m(x, z, TUNING.riverMeanderScale, 12) * TUNING.riverMeander
		local rz = z + m(x, z, TUNING.riverMeanderScale, 13) * TUNING.riverMeander
		local river = segDist(rx, rz, continent.river)
		if river < TUNING.riverFade then
			local bank = -9 + river * TUNING.riverSlope
			h += (math.min(h, bank) - h) * (1 - smooth(
				0.6 * TUNING.riverFade,
				TUNING.riverFade,
				river
			))
		end

		-- Côtes : baies et caps à grande échelle, anses, îlots au large. Le port de départ garde un
		-- rivage droit ; il se raccorde au reste de la côte à 5000-9000 studs.
		local radial = math.sqrt(x * x + z * z)
			+ m(x, z, TUNING.coastMacroScale, 21) * TUNING.coastMacro
			+ m(x, z, TUNING.coastMidScale, 22) * TUNING.coastMid
			+ m(x, z, TUNING.coastFineScale, 23) * TUNING.coastFine
			- continent.radius
		local sea = radial
		if math.abs(x) < 9000 and z > 40000 then
			local port = z - continent.southCoastZ - n(x, 0, 260, 5.5) * 120
			sea = port + (radial - port) * smooth(5000, 9000, math.abs(x))
		end
		if sea > -130 then
			h += (3 - h) * smooth(-130, -30, sea)
			h += (-34 - h) * smooth(-20, 110, sea)
		end
		-- Falaises par endroits : un plateau de `cliff` studs derrière la plage, qui tombe vers la mer.
		if cliff > 0.5 then
			h += cliff * smooth(-160, -120, sea) * (1 - smooth(-60, -24, sea)) * smooth(
				-0.3,
				0.3,
				m(x, z, 1500, 25)
			)
		end
		-- Îlots : émergent quand le bruit dépasse un seuil, à 40-520 studs de la côte.
		if sea > 40 and sea < 520 then
			local isle = (m(x, z, TUNING.islandScale, 24) - TUNING.islandLevel)
				* TUNING.islandHeight
			if isle > 0 then
				h += isle * smooth(40, 150, sea) * (1 - smooth(380, 520, sea))
			end
		end

		-- Lacs : cuvettes sous le niveau de la mer, bords doux, loin des routes et du fleuve.
		for i, lake in LAKES do
			local dx, dz = x - lake.x, z - lake.z
			local d = math.sqrt(dx * dx + dz * dz) / lake.r
			if d < 1.6 then
				local dn = d * (1 + 0.35 * m(x, z, lake.r * 0.6, 40 + i))
				local w = (1 - smooth(0.75, 1.25, dn))
					* smooth(50, 160, road)
					* smooth(50, 160, river)
				h += (TUNING.lakeBed - h) * w
			end
		end
		-- Mares de marais : moins nombreuses, plus grandes et sinueuses.
		if marsh > 0.05 then
			local pool = marsh
				* smooth(TUNING.lakeFrom, TUNING.lakeTo, m(x, z, TUNING.lakeScale, 8))
				* smooth(40, 140, road)
				* smooth(60, 200, cityDistance)
				* (1 - smooth(-300, -150, sea))
			h += (TUNING.lakeLevel - h) * pool
		end

		-- Raccord avec la zone de départ dessinée à la main.
		local lx, lz = x - continent.start.x, z - continent.start.z
		local edge = math.max(math.abs(lx), math.abs(lz))
		if edge < continent.startHalfSize then
			local sh, sroad, sriver = startSample(lx, lz)
			local w = 1 - smooth(continent.startHalfSize - 500, continent.startHalfSize, edge)
			h += (sh - h) * w
			if w > 0.5 then
				road, river = sroad, sriver
			end
		end

		-- Gué : une route reste au sec, qu'elle traverse le fleuve ou un marais.
		local ford = false
		if road < 26 and h < 1 then
			h += (1 - h) * (1 - smooth(12, 26, road))
			ford = road < 12 and river < 160
		end

		-- Plateau central : la falaise et le dessus remplacent le relief des régions (routes et lacs compris).
		local pw, ph, pm = plateauAt(x, z)
		if pw > 0 then
			h += (ph - h) * pw
		end

		local village: number
		h, village = villages(x, z, h)
		local below = h
		local path: number
		h, path = paths(x, z, h)
		-- Une route qui croise un chemin bien plus haut passe dessous (pont de corde au-dessus).
		if road < CUT and h > below then
			local keep = (1 - smooth(14, CUT, road)) * smooth(6, 16, h - below)
			h += (below - h) * keep
			if keep > 0.05 then
				path = 1e9
			end
		end

		-- Matériau : chemins et villes d'abord, puis altitude, pente (crêtes) et humidité.
		-- Le sol suit la région dominante, mais se mêle à la voisine près de la frontière.
		local zone: any = r1
		if r2 ~= nil then
			local frac = w2 / (w1 + w2)
			if frac + 0.4 * m(x, z, 700, 35) > 0.5 then
				zone = r2
			end
		end
		local onLand = village >= 0 and h >= 4 -- hors village et au-dessus du rivage
		local paved = ford or path <= -2 or (onLand and road < 7 and cityDistance > -20)
		local trodden = path <= 1.5 or (onLand and (river < 45 or cityDistance < 0 or road < 10))
		local material: string = zone.ground
		-- selene: allow(if_same_then_else)
		if paved then
			material = "Cobblestone"
		elseif trodden then
			material = "Ground"
		elseif village < 0 then
			material = if village < -45 then "Cobblestone" else "Grass"
		elseif h < 4 then
			material = if marsh > 0.5 and h > -2 then "Mud" else "Sand"
		elseif crack > 0.5 then
			material = "Glacier"
		elseif river < 45 or (h < 9 and river < 90) then
			material = "Ground" -- graviers et galets au bord de l'eau
		elseif marsh > 0.5 and h < 8 then
			material = "Mud"
		elseif inside > 0.2 or h > 260 then
			local jitter = m(x, z, 1200, 36) * 30
			if h > snowLine + jitter - 80 * hollow then
				material = "Snow" -- neige au-dessus de la ligne, et plus bas dans les creux
			elseif h > 250 + jitter or (crest > 0.7 and crestAmp > 100) then
				material = "Rock"
			elseif crest > 0.56 and crestAmp > 100 and h > base + 60 then
				material = "Slate" -- éboulis au pied des crêtes
			else
				material = if n(x, z, 90, 4.4) > 0.22 then "LeafyGrass" else "Grass"
			end
		elseif h > base + 150 then
			material = "Snow"
		elseif h > base + 110 + m(x, z, 1200, 36) * 30 or (crest > 0.7 and crestAmp > 100) then
			material = "Rock"
		elseif crest > 0.56 and crestAmp > 100 and h > base + 60 then
			material = "Slate"
		elseif n(x, z, 90, 4.4) > 0.22 then
			material = zone.patch
		end
		if pw > 0.5 and not paved and not trodden and village >= 0 then
			material = pm
		end
		return h, material
	end

	-- Passerelles à poser là où un chemin enjambe le vide laissé par une route.
	function relief.bridges(): { any }
		local found: { any } = {}
		for _, path in layout.paths do
			for i = 1, #path.points - 1 do
				local a, b = path.points[i], path.points[i + 1]
				local length = math.sqrt((b[1] - a[1]) ^ 2 + (b[2] - a[2]) ^ 2)
				local first: number? = nil
				local last = 0
				for s = 0, length, 4 do
					local t = s / length
					local x, z = a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t
					local y = a[3] + (b[3] - a[3]) * t
					local crossing = false
					for _, line in continent.roads do
						crossing = crossing or segDist(x, z, line) < CUT + 4
					end
					if crossing and relief.sample(x, z) < y - 1 then
						first = first or s
						last = s
					end
				end
				if first then
					local function at(s: number): { number }
						local t = math.clamp(s / length, 0, 1)
						return {
							a[1] + (b[1] - a[1]) * t,
							a[2] + (b[2] - a[2]) * t,
							a[3] + (b[3] - a[3]) * t,
						}
					end
					table.insert(found, {
						from = at(first - 8),
						to = at(last + 8),
						width = path.width,
					})
				end
			end
		end
		return found
	end

	return relief
end

return Relief
