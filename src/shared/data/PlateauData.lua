--!strict
-- Plateau central de Valdrenne (région antique_couronne, capitale Aureval) : un haut plateau entouré
-- de falaises de 120 studs, quatre rampes en lacets qui montent au pied de chaque point cardinal,
-- des secteurs et villages sur le dessus, et un réseau de grottes sous le dessus.
-- Données pures : Relief lit l'altitude, les rampes et les secteurs ; les grottes sont creusées ailleurs.
-- Nord = -Z. Angles en degrés, mesurés depuis +X vers +Z (0 = est, 90 = sud, 270 = nord).
-- Points de chemin et de tunnel : { x, z, y } en positions 1, 2, 3 (comme MapLayout).

export type Point = { number }
export type Ramp = { id: string, width: number, points: { Point } }
export type Sector = {
	id: string,
	kind: string,
	angMin: number,
	angMax: number,
	rMin: number,
	rMax: number,
}
export type Village =
	{ id: string, name: string, kind: string, x: number, z: number, radius: number }
export type Entrance = { id: string, x: number, z: number, y: number, facing: number }
export type Tunnel = { id: string, from: string, to: string, points: { Point }, radius: number }
export type Chamber = {
	x: number,
	z: number,
	y: number,
	radius: number,
	height: number,
	boss: string,
}

local PlateauData = {}

-- Géométrie. Le dessus est à `topY`, le pied de la falaise à `footY` (terrain normal).
PlateauData.center = { x = 0, z = 0 }
PlateauData.topRadius = 7000 -- bord du dessus
PlateauData.cliffWidth = 300 -- bande de falaise, du bord du dessus au pied (rapport 2,5 studs de large par stud de haut)
PlateauData.footY = 24
PlateauData.height = 120
PlateauData.topY = PlateauData.footY + PlateauData.height -- 144
PlateauData.rampWidth = 30
PlateauData.capital = { x = -420, z = 0 } -- Aureval, au centre du dessus

PlateauData.footRadius = PlateauData.topRadius + PlateauData.cliffWidth

local function smooth(t: number): number
	local c = math.clamp(t, 0, 1)
	return c * c * (3 - 2 * c)
end

-- Altitude de la falaise (sans bruit) à la distance r du centre : palier topY jusqu'au bord, puis une
-- courbe en S jusqu'à footY au pied. Pente max 1,5 x 120 / 300 = 0,6 (1,7 stud de large par stud de haut
-- au plus raide), pente moyenne 0,4 ; continue et dérivable partout.
function PlateauData.cliffHeight(r: number): number
	local top = PlateauData.topRadius
	local foot = PlateauData.footRadius
	if r >= foot then
		return PlateauData.footY
	end
	if r <= top then
		return PlateauData.topY
	end
	local t = (r - top) / (foot - top)
	return PlateauData.topY - (PlateauData.topY - PlateauData.footY) * smooth(t)
end

-- Rampe en lacets : allers-retours tangentiels (s = décalage latéral, r = distance au centre),
-- de part et d'autre de l'axe du point cardinal, puis une tête plate jusqu'à Aureval.
local PINS: { { number } } = {
	{ -230, 7340 }, -- pied, sur le terrain normal
	{ 230, 7300 },
	{ -230, 7240 },
	{ 230, 7180 },
	{ -230, 7120 },
	{ 230, 7075 },
	{ -230, 7030 }, -- la montée se fait sur les derniers allers (pente ~0,1)
	{ 230, 7000 }, -- bord du dessus
}

local function ramp(id: string, angle: number): Ramp
	local rad = math.rad(angle)
	local ux, uz = math.cos(rad), math.sin(rad)
	local tx, tz = -uz, ux
	local c = PlateauData.center
	local points: { Point } = {}
	for _, pin in PINS do
		local s, r = pin[1], pin[2]
		table.insert(
			points,
			{ c.x + r * ux + s * tx, c.z + r * uz + s * tz, PlateauData.cliffHeight(r) }
		)
	end
	-- Tête plate sur le dessus, puis route droite jusqu'à la capitale.
	table.insert(points, { c.x + 6900 * ux, c.z + 6900 * uz, PlateauData.topY })
	table.insert(points, { PlateauData.capital.x, PlateauData.capital.z, PlateauData.topY })
	return { id = id, width = PlateauData.rampWidth, points = points }
end

PlateauData.ramps = {
	ramp("nord", 270),
	ramp("est", 0),
	ramp("sud", 90),
	ramp("ouest", 180),
}

-- Secteurs du dessus : un disque central (capitale) puis six secteurs angulaires de 1000 à 7000 studs.
-- Les bornes d'angle sont en degrés, de 0 (inclus) à 360 (exclu). Les rampes tombent sur les frontières.
PlateauData.sectors = {
	{ id = "capitale", kind = "prairie", angMin = 0, angMax = 360, rMin = 0, rMax = 1000 },
	{ id = "champs_sud_est", kind = "champs", angMin = 0, angMax = 90, rMin = 1000, rMax = 7000 },
	{
		id = "foret_claire_sud_ouest",
		kind = "foret_claire",
		angMin = 90,
		angMax = 135,
		rMin = 1000,
		rMax = 7000,
	},
	{
		id = "prairie_ouest_sud",
		kind = "prairie",
		angMin = 135,
		angMax = 180,
		rMin = 1000,
		rMax = 7000,
	},
	{
		id = "prairie_ouest_nord",
		kind = "prairie",
		angMin = 180,
		angMax = 225,
		rMin = 1000,
		rMax = 7000,
	},
	{
		id = "foret_dense_nord",
		kind = "foret_dense",
		angMin = 225,
		angMax = 315,
		rMin = 1000,
		rMax = 7000,
	},
	{
		id = "foret_claire_nord_est",
		kind = "foret_claire",
		angMin = 315,
		angMax = 360,
		rMin = 1000,
		rMax = 7000,
	},
}

-- Villages du dessus (altitude : topY), chacun dans son secteur, loin de la capitale.
PlateauData.villages = {
	{ id = "ble_d_or", name = "Blé-d'Or", kind = "agricole", x = 2687, z = 2687, radius = 90 },
	{ id = "les_orges", name = "Les Orges", kind = "agricole", x = 5262, z = 1915, radius = 90 },
	{ id = "vallevert", name = "Vallevert", kind = "agricole", x = 1710, z = 4698, radius = 90 },
	{ id = "saulnay", name = "Saulnay", kind = "prairie", x = -1573, z = 3894, radius = 90 },
	{ id = "ronceval", name = "Ronceval", kind = "prairie", x = -3338, z = 1349, radius = 90 },
	{
		id = "petitmoulin",
		name = "Petitmoulin",
		kind = "prairie",
		x = -4713,
		z = -2197,
		radius = 90,
	},
	{
		id = "cressonnieres",
		name = "Cressonnières",
		kind = "prairie",
		x = 4078,
		z = -1902,
		radius = 90,
	},
}

-- Grottes : huit entrées dans la falaise (y = 46, sous le dessus), un tunnel par entrée jusqu'à la
-- chambre centrale, quatre liaisons entre entrées voisines, et deux culs-de-sac listés.
PlateauData.caves = {
	entrances = {
		{ id = "entree_1", x = 6615, z = 2408, y = 46, facing = 20 },
		{ id = "entree_2", x = 2975, z = 6380, y = 46, facing = 65 },
		{ id = "entree_3", x = -2408, z = 6615, y = 46, facing = 110 },
		{ id = "entree_4", x = -6381, z = 2975, y = 46, facing = 155 },
		{ id = "entree_5", x = -6615, z = -2408, y = 46, facing = 200 },
		{ id = "entree_6", x = -2975, z = -6381, y = 46, facing = 245 },
		{ id = "entree_7", x = 2408, z = -6615, y = 46, facing = 290 },
		{ id = "entree_8", x = 6381, z = -2975, y = 46, facing = 335 },
	},
	tunnels = {
		-- Tunnels principaux : chaque entrée rejoint la chambre.
		{
			id = "axe_1",
			from = "entree_1",
			to = "chambre",
			radius = 7,
			points = { { 6615, 2408, 46 }, { 3550, 1200, 54 }, { 0, 0, 60 } },
		},
		{
			id = "axe_2",
			from = "entree_2",
			to = "chambre",
			radius = 7,
			points = { { 2975, 6380, 46 }, { 1400, 3200, 54 }, { 0, 0, 60 } },
		},
		{
			id = "axe_3",
			from = "entree_3",
			to = "chambre",
			radius = 7,
			points = { { -2408, 6615, 46 }, { -1200, 3550, 54 }, { 0, 0, 60 } },
		},
		{
			id = "axe_4",
			from = "entree_4",
			to = "chambre",
			radius = 7,
			points = { { -6381, 2975, 46 }, { -3200, 1400, 54 }, { 0, 0, 60 } },
		},
		{
			id = "axe_5",
			from = "entree_5",
			to = "chambre",
			radius = 7,
			points = { { -6615, -2408, 46 }, { -3550, -1200, 54 }, { 0, 0, 60 } },
		},
		{
			id = "axe_6",
			from = "entree_6",
			to = "chambre",
			radius = 7,
			points = { { -2975, -6381, 46 }, { -1400, -3200, 54 }, { 0, 0, 60 } },
		},
		{
			id = "axe_7",
			from = "entree_7",
			to = "chambre",
			radius = 7,
			points = { { 2408, -6615, 46 }, { 1200, -3550, 54 }, { 0, 0, 60 } },
		},
		{
			id = "axe_8",
			from = "entree_8",
			to = "chambre",
			radius = 7,
			points = { { 6381, -2975, 46 }, { 3200, -1400, 54 }, { 0, 0, 60 } },
		},
		-- Liaisons entre entrées voisines (boucles qui passent sous le dessus, à 5200 studs du centre).
		{
			id = "liaison_1_2",
			from = "entree_1",
			to = "entree_2",
			radius = 5,
			points = { { 6615, 2408, 46 }, { 3800, 4000, 50 }, { 2975, 6380, 46 } },
		},
		{
			id = "liaison_3_4",
			from = "entree_3",
			to = "entree_4",
			radius = 5,
			points = { { -2408, 6615, 46 }, { -4000, 3800, 50 }, { -6381, 2975, 46 } },
		},
		{
			id = "liaison_5_6",
			from = "entree_5",
			to = "entree_6",
			radius = 5,
			points = { { -6615, -2408, 46 }, { -4000, -3800, 50 }, { -2975, -6381, 46 } },
		},
		{
			id = "liaison_7_8",
			from = "entree_7",
			to = "entree_8",
			radius = 5,
			points = { { 2408, -6615, 46 }, { 3800, -4000, 50 }, { 6381, -2975, 46 } },
		},
		-- Culs-de-sac : tunnels qui s'arrêtent sans rejoindre le réseau.
		{
			id = "cul_de_sac_1",
			from = "entree_8",
			to = "cul_de_sac",
			radius = 4,
			points = { { 6381, -2975, 46 }, { 5000, -2400, 50 }, { 4600, -2300, 50 } },
		},
		{
			id = "cul_de_sac_2",
			from = "entree_4",
			to = "cul_de_sac",
			radius = 4,
			points = { { -6381, 2975, 46 }, { -5000, 2400, 50 }, { -4600, 2300, 50 } },
		},
	},
	deadEnds = { "cul_de_sac_1", "cul_de_sac_2" },
	chamber = {
		x = 0,
		z = 0,
		y = 60,
		radius = 90,
		height = 45,
		boss = "souvenir_du_premier_forgeron",
	} :: Chamber,
}

-- Altitude en un point, distance signée au bord du dessus (négative = dessus), secteur.
function PlateauData.contains(x: number, z: number): boolean
	return math.sqrt(x * x + z * z) <= PlateauData.topRadius
end

function PlateauData.edgeDistance(x: number, z: number): number
	return math.sqrt(x * x + z * z) - PlateauData.topRadius
end

-- Secteur du dessus qui contient (x, z), ou nil hors du dessus.
function PlateauData.sectorAt(x: number, z: number): Sector?
	local r = math.sqrt(x * x + z * z)
	local a = math.deg(math.atan2(z, x)) % 360
	for _, sector in PlateauData.sectors do
		if r >= sector.rMin and r < sector.rMax and a >= sector.angMin and a < sector.angMax then
			return sector
		end
	end
	return nil
end

-- Validation des données. Renvoie la liste des problèmes (vide si tout est valide).
function PlateauData.validate(): { string }
	local problems: { string } = {}
	local function bad(message: string)
		table.insert(problems, message)
	end

	-- Secteurs : chaque point du dessus (hors bords) appartient à exactement un secteur.
	for r = 50, PlateauData.topRadius - 50, 137 do
		for a = 0.7, 359.9, 3.1 do
			local x = r * math.cos(math.rad(a))
			local z = r * math.sin(math.rad(a))
			local count = 0
			for _, sector in PlateauData.sectors do
				if
					r >= sector.rMin
					and r < sector.rMax
					and a >= sector.angMin
					and a < sector.angMax
				then
					count += 1
				end
			end
			if count ~= 1 then
				bad(`secteurs : {count} secteur(s) en ({math.floor(x)}, {math.floor(z)})`)
				break
			end
		end
	end

	-- Rampes : pente max 0,28, départ au pied, arrivée sur le dessus, au moins 5 épingles.
	for _, rampData in PlateauData.ramps do
		local pins = #rampData.points - 2
		if pins < 5 then
			bad(`rampe {rampData.id} : {pins} épingles`)
		end
		local first = rampData.points[1]
		local onFoot = math.sqrt(first[1] * first[1] + first[2] * first[2])
			>= PlateauData.footRadius
		if not onFoot or first[3] ~= PlateauData.footY then
			bad(`rampe {rampData.id} : départ hors du pied de la falaise`)
		end
		local last = rampData.points[#rampData.points]
		if last[3] ~= PlateauData.topY or not PlateauData.contains(last[1], last[2]) then
			bad(`rampe {rampData.id} : arrivée hors du dessus`)
		end
		for i = 1, #rampData.points - 1 do
			local a, b = rampData.points[i], rampData.points[i + 1]
			local run = math.sqrt((b[1] - a[1]) ^ 2 + (b[2] - a[2]) ^ 2)
			local slope = if run > 0 then math.abs(b[3] - a[3]) / run else 0
			if slope > 0.28 then
				bad(`rampe {rampData.id} tronçon {i} : pente {slope}`)
			end
		end
	end

	-- Villages : dans un secteur, hors de la capitale, identifiants distincts.
	local seen: { [string]: boolean } = {}
	for _, village in PlateauData.villages do
		if seen[village.id] then
			bad(`village {village.id} en double`)
		end
		seen[village.id] = true
		if PlateauData.sectorAt(village.x, village.z) == nil then
			bad(`village {village.id} hors des secteurs`)
		end
		local dc = math.sqrt(
			(village.x - PlateauData.capital.x) ^ 2 + (village.z - PlateauData.capital.z) ^ 2
		)
		if dc < 1000 then
			bad(`village {village.id} trop près de la capitale`)
		end
	end

	-- Grottes : 6 à 9 entrées dans la falaise, chambre sous le dessus, tunnels sous le dessus,
	-- réseau connexe (hors culs-de-sac listés).
	local caves = PlateauData.caves
	local nEntrances = #caves.entrances
	if nEntrances < 6 or nEntrances > 9 then
		bad(`grottes : {nEntrances} entrées`)
	end
	local chamber = caves.chamber
	if chamber.y < PlateauData.footY or chamber.y + chamber.height > PlateauData.topY - 15 then
		bad("grottes : chambre hors de la roche sous le dessus")
	end
	if chamber.boss == "" then
		bad("grottes : chambre sans boss")
	end
	local deadEnd: { [string]: boolean } = {}
	for _, id in caves.deadEnds do
		deadEnd[id] = true
	end
	local nodes: { [string]: boolean } = { chambre = true }
	for _, entrance in caves.entrances do
		nodes[entrance.id] = true
	end
	local parent: { [string]: string } = {}
	local function find(id: string): string
		while parent[id] ~= nil and parent[id] ~= id do
			id = parent[id]
		end
		return id
	end
	for id in nodes do
		parent[id] = id
	end
	for _, tunnel in caves.tunnels do
		for _, point in tunnel.points do
			if point[3] < PlateauData.footY or point[3] > PlateauData.topY - 15 then
				bad(`tunnel {tunnel.id} : altitude {point[3]} hors de la roche`)
			end
		end
		if tunnel.radius < 4 or tunnel.radius > 9 then
			bad(`tunnel {tunnel.id} : rayon {tunnel.radius}`)
		end
		if deadEnd[tunnel.id] then
			continue
		end
		if not nodes[tunnel.from] or not nodes[tunnel.to] then
			bad(`tunnel {tunnel.id} : extrémité inconnue`)
		else
			parent[find(tunnel.from)] = find(tunnel.to)
		end
	end
	local root = find("chambre")
	for id in nodes do
		if find(id) ~= root then
			bad(`grottes : {id} non relié à la chambre`)
		end
	end

	return problems
end

return PlateauData
