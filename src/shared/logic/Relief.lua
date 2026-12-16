--!strict
-- Altitude et matériau en tout point d'un continent. Logique pure : les données du continent
-- (ContinentData) et son relief dessiné (MapLayout) sont injectés.

local PATH_MARGIN = 3 -- replat au-delà de la largeur du chemin (les voxels font 4 studs)
local MAX_SHOULDER = 90 -- raccord latéral le plus large entre un chemin et la montagne
local CELL = 256
local CUT = 40 -- demi-largeur de la tranchée d'une route sous un chemin plus haut

type Segment = {
	ax: number,
	az: number,
	ay: number,
	bx: number,
	bz: number,
	by: number,
	half: number,
}

local Relief = {}

local function smooth(a: number, b: number, x: number): number
	local t = math.clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end

local function n(x: number, z: number, scale: number, offset: number): number
	return math.noise(x / scale + offset, z / scale - offset, 0.37)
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
	local grid = buildGrid(layout.paths)
	local startZone = continent.startZone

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

	-- Massif et sommets. `open` vaut 0 sur les routes : elles passent au fond de vallées.
	local function mountains(x: number, z: number, h: number, open: number): (number, number)
		local massif = layout.massif
		local d = math.sqrt((x - massif.x) ^ 2 + (z - massif.z) ^ 2)
		local inside = 1 - smooth(massif.radius * 0.7, massif.radius, d)
		if inside > 0 then
			local floor = massif.baseHeight + n(x, z, 380, 6.1) * 45 + n(x, z, 110, 2.9) * 12
			h += (floor - h) * inside * open
		end
		for _, peak in layout.peaks do
			local away = math.sqrt((x - peak.x) ^ 2 + (z - peak.z) ^ 2)
			if away < peak.radius then
				local t = 1 - away / peak.radius
				-- Arêtes : nulles au sommet et au pied pour garder l'altitude annoncée.
				local ridge = (0.5 - math.abs(n(x, z, 190, 8.4))) * 280 * t * (1 - t)
				local top = massif.baseHeight + (peak.height - massif.baseHeight) * t ^ 1.5 + ridge
				if top > h then
					h += (top - h) * open
				end
			end
		end
		return h, inside
	end

	local function villages(x: number, z: number, h: number): (number, number)
		local nearest = 1e9
		for _, village in layout.villages do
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
		-- Régions : mélange des paramètres selon la distance (frontières ondulées).
		local wx = x + n(x, z, 5200, 11.3) * 4200
		local wz = z + n(x, z, 5200, 23.9) * 4200
		local nearest = 1e12
		local distances = table.create(#continent.regions, 0)
		local main = continent.regions[1]
		for i, r in continent.regions do
			local d = math.sqrt((wx - r.x) ^ 2 + (wz - r.z) ^ 2)
			distances[i] = d
			if d < nearest then
				nearest, main = d, r
			end
		end
		local base, hills, peaks, total = 0, 0, 0, 0
		for i, r in continent.regions do
			local w = math.max(0, 1 - (distances[i] - nearest) / continent.regionBlend)
			if w > 0 then
				w *= w
				base += r.base * w
				hills += r.hills * w
				peaks += r.peaks * w
				total += w
			end
		end
		base, hills, peaks = base / total, hills / total, peaks / total

		local h = base
			+ n(x, z, 620, 3.1) * hills
			+ n(x, z, 170, 7.7) * hills * 0.35
			+ n(x, z, 45, 1.3) * 2
		if peaks > 1 then
			local ridge = math.max(0, 0.5 - math.abs(n(x, z, 520, 9.2))) * 2
			h += ridge ^ 2 * peaks * smooth(-0.25, 0.35, n(x, z, 1500, 4.8))
		end

		local road = 1e9
		for _, line in continent.roads do
			road = math.min(road, segDist(x, z, line))
		end
		local massif: number
		h, massif = mountains(x, z, h, smooth(60, 520, road))
		if road < 90 then
			local calm = base + n(x, z, 620, 3.1) * math.min(hills, 18)
			h += (calm - h) * (1 - smooth(18, 90, road))
		end
		local cityDistance = 1e9
		for _, c in continent.cities do
			local d = math.sqrt((x - c.x) ^ 2 + (z - c.z) ^ 2) - c.radius
			cityDistance = math.min(cityDistance, d)
			if d < 260 then
				h += (c.y - h) * (1 - smooth(0, 260, d))
			end
		end
		local river = segDist(x, z, continent.river)
		if river < 160 then
			h += (-9 - h) * (1 - smooth(30, 160, river))
		end

		-- Côtes : rayon du continent, et rivage sud droit autour du port de départ.
		local sea = math.sqrt(x * x + z * z)
			+ n(x, z, 4300, 31.7) * continent.coastNoise
			- continent.radius
		if math.abs(x) < 9000 and z > 40000 then
			sea = z - continent.southCoastZ - n(x, 0, 260, 5.5) * 120
		end
		if sea > -130 then
			h += (3 - h) * smooth(-130, -30, sea)
			h += (-34 - h) * smooth(-20, 110, sea)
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

		local open = village >= 0 and h >= 4 -- hors village et au-dessus du rivage
		local paved = ford or path <= -2 or (open and road < 7 and cityDistance > -20)
		local trodden = path <= 1.5 or (open and (river < 45 or cityDistance < 0 or road < 10))
		local material: string = main.ground
		if paved then
			material = "Cobblestone"
		elseif trodden then
			material = "Ground"
		elseif village < 0 then
			material = if village < -45 then "Cobblestone" else "Grass"
		elseif h < 4 then
			material = "Sand"
		elseif massif > 0.2 or h > 260 then
			local jitter = n(x, z, 70, 12.5) * 60
			if h > 480 + jitter then
				material = "Snow"
			elseif h > 250 + jitter then
				material = "Rock"
			else
				material = if n(x, z, 90, 4.4) > 0.22 then "LeafyGrass" else "Grass"
			end
		elseif h > base + 150 then
			material = "Snow"
		elseif h > base + 70 then
			material = "Rock"
		elseif n(x, z, 90, 4.4) > 0.22 then
			material = main.patch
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
