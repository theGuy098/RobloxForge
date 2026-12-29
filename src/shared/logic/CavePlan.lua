--!strict
-- Plan des grottes du plateau central (logique pure, sans API Roblox, déterministe) : à partir de
-- PlateauData.caves, produit les primitives à creuser dans le voxel (capsules le long des tunnels et
-- des bouches, dôme de la chambre), les piliers laissés debout, et les points de lumière.
-- TerrainService creuse, CaveService éclaire ; les tests vérifient le réseau sans Studio.
-- Repère : x et z horizontaux, y vertical. Les vecteurs sont des tables { x, y, z } simples.

local PlateauData = (require :: any)(
	if game ~= nil
		then game:GetService("ReplicatedStorage")
			:WaitForChild("Shared")
			:WaitForChild("data")
			:WaitForChild("PlateauData")
		else "../data/PlateauData"
)
local Seeded = (require :: any)(
	if game ~= nil
		then game:GetService("ReplicatedStorage")
			:WaitForChild("Shared")
			:WaitForChild("logic")
			:WaitForChild("Seeded")
		else "./Seeded"
)

export type Vec = { x: number, y: number, z: number }

-- Formes des données de PlateauData (le module est chargé sans typage précis).
type Tun = { id: string, from: string, to: string, points: { { number } }, radius: number }
type Ent = { id: string, x: number, z: number, y: number, facing: number }
type Cham = { x: number, z: number, y: number, radius: number, height: number, boss: string }

-- Primitive creusée : capsule (deux centres, un rayon), dôme (demi-ellipsoïde posé sur a, de sommet b).
-- Les champs x0, z0, x1, z1 (boîte horizontale) et low (altitude basse) servent au tri par chunk.
export type Primitive = {
	kind: string,
	a: Vec,
	b: Vec,
	radius: number,
	owner: string,
	x0: number,
	z0: number,
	x1: number,
	z1: number,
	low: number,
}

-- Pilier laissé debout dans la chambre (disque vertical, non creusé).
export type Pillar = { x: number, z: number, radius: number, y0: number, y1: number }

export type Light = { x: number, y: number, z: number, owner: string }

export type Tunnel = { id: string, radius: number, path: { Vec } }

local CavePlan = {}

local SPACING = 16 -- pas horizontal entre deux centres de tunnel (studs), corde ondulée comprise < 24
local WIND_AMPLITUDE = 1.5 -- ondulation latérale, en rayons de tunnel (nulle aux deux extrémités)
local MOUTH_RADIUS = 16 -- bouche plus large que le tunnel, qui traverse la falaise
local MOUTH_OUT_RADIUS = PlateauData.footRadius - 35 -- la bouche sort de la falaise vers ce rayon
local MOUTH_INNER_LIFT = 9 -- centre de la bouche au fond : 9 studs au-dessus de l'entrée
local MOUTH_OUTER_Y = 40 -- centre de la bouche dehors : sol à 24 = footY
local LIGHT_START = 20 -- première lumière à 20 studs du début de chaque tunnel
local LIGHT_SPACING = 40
local CELL = 128 -- taille des cases de la grille spatiale (= taille des chunks du terrain)
local PILLAR_RADIUS = 6
local PILLAR_RING = 48 -- distance moyenne des piliers au centre de la chambre
local CHAMBER_LIGHT_RING = 30
local CHAMBER_LIGHT_LIFT = 12

type Built = {
	primitives: { Primitive },
	pillars: { Pillar },
	tunnels: { Tunnel },
	lights: { Light },
	cells: { [string]: { Primitive } },
}

local cache: Built? = nil

local function horizontal(a: { number }, b: { number }): number
	return math.sqrt((b[1] - a[1]) ^ 2 + (b[2] - a[2]) ^ 2)
end

local function distance3(a: Vec, b: Vec): number
	return math.sqrt((b.x - a.x) ^ 2 + (b.y - a.y) ^ 2 + (b.z - a.z) ^ 2)
end

local function cellIndex(v: number): number
	return math.floor(v / CELL)
end

local function cellKey(i: number, k: number): string
	return `{i}:{k}`
end

-- Point à l'abscisse horizontale `s` le long de la polyligne PlateauData (points { x, z, y }).
-- Renvoie x, y, z et la direction horizontale locale (dx, dz).
local function pointAt(points: { { number } }, s: number): (number, number, number, number, number)
	local walked = 0
	for i = 1, #points - 1 do
		local a, b = points[i], points[i + 1]
		local dx, dz = b[1] - a[1], b[2] - a[2]
		local len = math.sqrt(dx * dx + dz * dz)
		if walked + len >= s or i == #points - 1 then
			local t = if len > 0 then math.clamp((s - walked) / len, 0, 1) else 0
			return a[1] + dx * t, a[3] + (b[3] - a[3]) * t, a[2] + dz * t, dx, dz
		end
		walked += len
	end
	local last = points[#points]
	return last[1], last[3], last[2], 1, 0
end

-- Centre de galerie : la polyligne, échantillonnée tous les SPACING studs, ondulée doucement.
-- L'ondulation suit une graine (identifiant du tunnel) et s'annule aux extrémités : les galeries
-- partent exactement de leur entrée et arrivent exactement à leur nœud.
local function windingPath(tunnel: Tun): { Vec }
	local points = tunnel.points
	local total = 0
	for i = 1, #points - 1 do
		total += horizontal(points[i], points[i + 1])
	end
	local count = math.max(1, math.ceil(total / SPACING))
	local rng = Seeded.new(`cave:wind:{tunnel.id}`)
	local phase1, phase2 = rng() * math.pi * 2, rng() * math.pi * 2
	local amplitude = WIND_AMPLITUDE * tunnel.radius * (0.8 + 0.4 * rng())
	local path: { Vec } = {}
	for k = 0, count do
		local u = k / count
		local x, y, z, dx, dz = pointAt(points, total * u)
		local wave = math.sin(math.pi * u)
			* (
				0.6 * math.sin(2 * math.pi * 2 * u + phase1)
				+ 0.4 * math.sin(2 * math.pi * 3 * u + phase2)
			)
		local len = math.sqrt(dx * dx + dz * dz)
		local offset = amplitude * wave
		if len > 0 then
			x += -dz / len * offset
			z += dx / len * offset
		end
		table.insert(path, { x = x, y = y, z = z })
	end
	return path
end

local function capsule(a: Vec, b: Vec, radius: number, owner: string): Primitive
	return {
		kind = "capsule",
		a = a,
		b = b,
		radius = radius,
		owner = owner,
		x0 = math.min(a.x, b.x) - radius,
		z0 = math.min(a.z, b.z) - radius,
		x1 = math.max(a.x, b.x) + radius,
		z1 = math.max(a.z, b.z) + radius,
		low = math.min(a.y, b.y) - radius,
	}
end

-- Bouche d'une entrée : de l'intérieur de la falaise jusqu'au dehors, à la pente du tunnel.
local function mouth(entrance: Ent): Primitive
	local rad = math.rad(entrance.facing)
	local inner: Vec = { x = entrance.x, y = entrance.y + MOUTH_INNER_LIFT, z = entrance.z }
	local outer: Vec = {
		x = math.cos(rad) * MOUTH_OUT_RADIUS,
		y = MOUTH_OUTER_Y,
		z = math.sin(rad) * MOUTH_OUT_RADIUS,
	}
	return capsule(inner, outer, MOUTH_RADIUS, entrance.id)
end

local function dome(chamber: Cham): Primitive
	local radius = chamber.radius
	return {
		kind = "dome",
		a = { x = chamber.x, y = chamber.y, z = chamber.z },
		b = { x = chamber.x, y = chamber.y + chamber.height, z = chamber.z },
		radius = radius,
		owner = "chambre",
		x0 = chamber.x - radius,
		z0 = chamber.z - radius,
		x1 = chamber.x + radius,
		z1 = chamber.z + radius,
		low = chamber.y,
	}
end

-- Quatre à six piliers sur un anneau autour du centre, positions et hauteurs tirées de la graine.
local function buildPillars(chamber: Cham): { Pillar }
	local rng = Seeded.new("cave:pillars:chambre")
	local count = 4 + math.floor(rng() * 3)
	local phase = rng() * math.pi * 2
	local pillars: { Pillar } = {}
	for i = 1, count do
		local angle = phase + (i - 1) * 2 * math.pi / count + (rng() - 0.5) * 0.3
		local d = PILLAR_RING * (0.9 + 0.2 * rng())
		local x, z = chamber.x + d * math.cos(angle), chamber.z + d * math.sin(angle)
		-- Le pilier monte jusqu'au plafond du dôme, mesuré à son bord le plus éloigné du centre.
		local far = math.min(d + PILLAR_RADIUS, chamber.radius)
		local ceiling = chamber.y
			+ chamber.height * math.sqrt(math.max(0, 1 - (far / chamber.radius) ^ 2))
		table.insert(pillars, {
			x = x,
			z = z,
			radius = PILLAR_RADIUS,
			y0 = chamber.y - 2,
			y1 = ceiling - 2,
		})
	end
	return pillars
end

local function addLights(path: { Vec }, owner: string, out: { Light })
	local along = 0
	local nextAt = LIGHT_START
	for k = 1, #path - 1 do
		local a, b = path[k], path[k + 1]
		local len = distance3(a, b)
		if len > 0 then
			while nextAt <= along + len do
				local t = (nextAt - along) / len
				table.insert(out, {
					x = a.x + (b.x - a.x) * t,
					y = a.y + (b.y - a.y) * t,
					z = a.z + (b.z - a.z) * t,
					owner = owner,
				})
				nextAt += LIGHT_SPACING
			end
			along += len
		end
	end
end

local function build(): Built
	if cache then
		return cache
	end
	local caves = PlateauData.caves
	local primitives: { Primitive } = {}
	local tunnels: { Tunnel } = {}
	local lights: { Light } = {}
	for _, tunnel in caves.tunnels do
		local path = windingPath(tunnel)
		table.insert(tunnels, { id = tunnel.id, radius = tunnel.radius, path = path })
		for k = 1, #path - 1 do
			table.insert(primitives, capsule(path[k], path[k + 1], tunnel.radius, tunnel.id))
		end
		addLights(path, tunnel.id, lights)
	end
	for _, entrance in caves.entrances do
		table.insert(primitives, mouth(entrance))
	end
	local chamber = caves.chamber
	table.insert(primitives, dome(chamber))
	for i = 0, 3 do
		local angle = math.rad(45 + i * 90)
		table.insert(lights, {
			x = chamber.x + CHAMBER_LIGHT_RING * math.cos(angle),
			y = chamber.y + CHAMBER_LIGHT_LIFT,
			z = chamber.z + CHAMBER_LIGHT_RING * math.sin(angle),
			owner = "chambre",
		})
	end
	local cells: { [string]: { Primitive } } = {}
	for _, prim in primitives do
		for i = cellIndex(prim.x0), cellIndex(prim.x1) do
			for k = cellIndex(prim.z0), cellIndex(prim.z1) do
				local key = cellKey(i, k)
				local list = cells[key]
				if list == nil then
					list = {}
					cells[key] = list
				end
				table.insert(list, prim)
			end
		end
	end
	local built: Built = {
		primitives = primitives,
		pillars = buildPillars(chamber),
		tunnels = tunnels,
		lights = lights,
		cells = cells,
	}
	cache = built
	return built
end

-- Toutes les primitives creusées (capsules des tunnels et des bouches, dôme de la chambre).
function CavePlan.primitives(): { Primitive }
	return build().primitives
end

-- Les tunnels (y compris culs-de-sac) : identifiant, rayon, centres ondulés de la galerie.
function CavePlan.tunnels(): { Tunnel }
	return build().tunnels
end

-- Piliers de la chambre, laissés debout : ils ne sont pas creusés.
function CavePlan.pillars(): { Pillar }
	return build().pillars
end

-- Lumières (un cristal toutes les 40 studs le long des tunnels, quatre dans la chambre).
function CavePlan.lights(): { Light }
	return build().lights
end

-- Identifiants des cases (chunks) de taille `size` touchées par la boîte horizontale donnée.
-- Clés « cx:cz » où cx et cz sont les coins de la case, comme le terrain les nomme.
function CavePlan.touchedChunks(
	minX: number,
	minZ: number,
	maxX: number,
	maxZ: number,
	size: number
): { string }
	local keys: { string } = {}
	for i = math.floor(minX / size), math.floor(maxX / size) do
		for k = math.floor(minZ / size), math.floor(maxZ / size) do
			table.insert(keys, `{i * size}:{k * size}`)
		end
	end
	return keys
end

local function overlaps(
	prim: Primitive,
	minX: number,
	minZ: number,
	maxX: number,
	maxZ: number
): boolean
	return prim.x1 >= minX and prim.x0 <= maxX and prim.z1 >= minZ and prim.z0 <= maxZ
end

-- Primitives dont la boîte horizontale touche la boîte donnée (bords compris).
function CavePlan.chunkPrimitives(
	minX: number,
	minZ: number,
	maxX: number,
	maxZ: number
): { Primitive }
	local cells = build().cells
	local seen: { [Primitive]: boolean } = {}
	local found: { Primitive } = {}
	for i = cellIndex(minX), cellIndex(maxX) do
		for k = cellIndex(minZ), cellIndex(maxZ) do
			for _, prim in (cells[cellKey(i, k)] or {}) :: { Primitive } do
				if not seen[prim] and overlaps(prim, minX, minZ, maxX, maxZ) then
					seen[prim] = true
					table.insert(found, prim)
				end
			end
		end
	end
	return found
end

-- Piliers qui touchent la boîte donnée.
function CavePlan.chunkPillars(minX: number, minZ: number, maxX: number, maxZ: number): { Pillar }
	local found: { Pillar } = {}
	for _, pillar in build().pillars do
		if
			pillar.x + pillar.radius >= minX
			and pillar.x - pillar.radius <= maxX
			and pillar.z + pillar.radius >= minZ
			and pillar.z - pillar.radius <= maxZ
		then
			table.insert(found, pillar)
		end
	end
	return found
end

-- Lumières dont la position horizontale est dans la boîte donnée.
function CavePlan.lightsInBox(minX: number, minZ: number, maxX: number, maxZ: number): { Light }
	local found: { Light } = {}
	for _, light in build().lights do
		if light.x >= minX and light.x <= maxX and light.z >= minZ and light.z <= maxZ then
			table.insert(found, light)
		end
	end
	return found
end

-- Altitude la plus basse à creuser dans la boîte (sol des galeries, de la chambre, des piliers),
-- avec 4 studs de marge, ou nil s'il n'y a rien. Le terrain doit descendre au moins jusque-là.
function CavePlan.chunkBottom(minX: number, minZ: number, maxX: number, maxZ: number): number?
	local lowest: number? = nil
	for _, prim in CavePlan.chunkPrimitives(minX, minZ, maxX, maxZ) do
		lowest = math.min(lowest or math.huge, prim.low)
	end
	for _, pillar in CavePlan.chunkPillars(minX, minZ, maxX, maxZ) do
		lowest = math.min(lowest or math.huge, pillar.y0)
	end
	return if lowest then lowest - 4 else nil
end

-- Distance d'un point à un segment 3D, et paramètre t du point le plus proche.
local function segmentDistance(x: number, y: number, z: number, a: Vec, b: Vec): number
	local dx, dy, dz = b.x - a.x, b.y - a.y, b.z - a.z
	local len2 = dx * dx + dy * dy + dz * dz
	local t = if len2 > 0
		then math.clamp(((x - a.x) * dx + (y - a.y) * dy + (z - a.z) * dz) / len2, 0, 1)
		else 0
	return math.sqrt((x - a.x - dx * t) ^ 2 + (y - a.y - dy * t) ^ 2 + (z - a.z - dz * t) ^ 2)
end

-- Vrai si le point (x, y, z) est dans un vide creusé (pilier et roche exclus).
function CavePlan.contains(x: number, y: number, z: number): boolean
	local built = build()
	for _, pillar in built.pillars do
		if
			(x - pillar.x) ^ 2 + (z - pillar.z) ^ 2 <= pillar.radius ^ 2
			and y >= pillar.y0
			and y <= pillar.y1
		then
			return false
		end
	end
	for _, prim in (built.cells[cellKey(cellIndex(x), cellIndex(z))] or {}) :: { Primitive } do
		if prim.kind == "dome" then
			local h = prim.b.y - prim.a.y
			local reach = ((x - prim.a.x) ^ 2 + (z - prim.a.z) ^ 2) / prim.radius ^ 2
				+ ((y - prim.a.y) / h) ^ 2
			if y >= prim.a.y and reach <= 1 then
				return true
			end
		elseif segmentDistance(x, y, z, prim.a, prim.b) <= prim.radius then
			return true
		end
	end
	return false
end

-- Altitude du sol praticable au-dessus de (x, z) : le plus haut des sols creusés, ou sommet d'un
-- pilier. nil si le point n'est dans aucun vide (roche pleine).
function CavePlan.floorY(x: number, z: number): number?
	local built = build()
	for _, pillar in built.pillars do
		if (x - pillar.x) ^ 2 + (z - pillar.z) ^ 2 <= pillar.radius ^ 2 then
			return pillar.y1
		end
	end
	local best: number? = nil
	for _, prim in (built.cells[cellKey(cellIndex(x), cellIndex(z))] or {}) :: { Primitive } do
		if prim.kind == "dome" then
			local reach = ((x - prim.a.x) ^ 2 + (z - prim.a.z) ^ 2) / prim.radius ^ 2
			if reach <= 1 then
				best = math.max(best or -math.huge, prim.a.y)
			end
		else
			local a, b = prim.a, prim.b
			local dx, dz = b.x - a.x, b.z - a.z
			local len2 = dx * dx + dz * dz
			local t = if len2 > 0
				then math.clamp(((x - a.x) * dx + (z - a.z) * dz) / len2, 0, 1)
				else 0
			local d2 = (x - a.x - dx * t) ^ 2 + (z - a.z - dz * t) ^ 2
			if d2 <= prim.radius ^ 2 then
				local centreY = a.y + (b.y - a.y) * t
				local floor = centreY - math.sqrt(prim.radius ^ 2 - d2)
				best = math.max(best or -math.huge, floor)
			end
		end
	end
	return best
end

-- Pente maximale du sol le long des tunnels (dénivelé / distance horizontale), tous tunnels compris.
function CavePlan.maxFloorSlope(): number
	local worst = 0
	for _, tunnel in build().tunnels do
		local path = tunnel.path
		for k = 1, #path - 1 do
			local a, b = path[k], path[k + 1]
			local run = math.sqrt((b.x - a.x) ^ 2 + (b.z - a.z) ^ 2)
			if run > 0 then
				worst = math.max(worst, math.abs(b.y - a.y) / run)
			end
		end
	end
	return worst
end

-- Réseau connexe : chaque tunnel relié (hors culs-de-sac) part de son entrée et arrive à son nœud,
-- et toutes les entrées sont atteintes depuis la chambre.
function CavePlan.isConnected(): boolean
	local caves = PlateauData.caves
	local nodes: { [string]: Vec } = {
		chambre = { x = caves.chamber.x, y = caves.chamber.y, z = caves.chamber.z },
	}
	for _, entrance in caves.entrances do
		nodes[entrance.id] = { x = entrance.x, y = entrance.y, z = entrance.z }
	end
	local dead: { [string]: boolean } = {}
	for _, id in caves.deadEnds do
		dead[id] = true
	end
	local adjacency: { [string]: { string } } = {}
	for id in nodes do
		adjacency[id] = {}
	end
	for _, tunnel in caves.tunnels do
		if dead[tunnel.id] then
			continue
		end
		local from, to = nodes[tunnel.from], nodes[tunnel.to]
		if from == nil or to == nil then
			return false
		end
		local first, last = tunnel.points[1], tunnel.points[#tunnel.points]
		local startsAt = { x = first[1], y = first[3], z = first[2] }
		local endsAt = { x = last[1], y = last[3], z = last[2] }
		if distance3(startsAt, from) > 0.5 or distance3(endsAt, to) > 0.5 then
			return false
		end
		table.insert(adjacency[tunnel.from], tunnel.to)
		table.insert(adjacency[tunnel.to], tunnel.from)
	end
	local reached: { [string]: boolean } = { chambre = true }
	local queue = { "chambre" }
	local head = 1
	while head <= #queue do
		for _, neighbour in adjacency[queue[head]] do
			if not reached[neighbour] then
				reached[neighbour] = true
				table.insert(queue, neighbour)
			end
		end
		head += 1
	end
	for _, entrance in caves.entrances do
		if not reached[entrance.id] then
			return false
		end
	end
	return true
end

-- Problèmes du plan (liste vide si tout est valide) : réseau, pentes, bornes, piliers, bouches.
function CavePlan.validate(): { string }
	local problems: { string } = {}
	local function bad(message: string)
		table.insert(problems, message)
	end
	local built = build()

	if not CavePlan.isConnected() then
		bad("grottes : réseau non connexe ou tunnel mal relié à son entrée")
	end
	if CavePlan.maxFloorSlope() > 0.3 then
		bad(`grottes : pente du sol {CavePlan.maxFloorSlope()} au-dessus de 0,3`)
	end
	for _, prim in built.primitives do
		local reach = math.max(
			math.sqrt(prim.a.x ^ 2 + prim.a.z ^ 2),
			math.sqrt(prim.b.x ^ 2 + prim.b.z ^ 2)
		) + prim.radius
		if reach > PlateauData.footRadius + MOUTH_RADIUS then
			bad(`primitive {prim.owner} hors de la falaise`)
		end
		-- Un dôme s'élève de sa hauteur (b.y - a.y), pas de son rayon.
		local top = if prim.kind == "dome"
			then prim.b.y
			else math.max(prim.a.y, prim.b.y) + prim.radius
		if prim.low < PlateauData.footY - 1 or top > PlateauData.topY - 15 then
			bad(`primitive {prim.owner} hors de la roche ({prim.low} à {top})`)
		end
	end
	local chamber = PlateauData.caves.chamber
	local nPillars = #built.pillars
	if nPillars < 4 or nPillars > 6 then
		bad(`grottes : {nPillars} piliers`)
	end
	for _, pillar in built.pillars do
		if math.sqrt(pillar.x ^ 2 + pillar.z ^ 2) + pillar.radius > chamber.radius then
			bad("grottes : pilier hors de la chambre")
		end
	end
	if not CavePlan.contains(chamber.x, chamber.y, chamber.z) then
		bad("grottes : le centre de la chambre est plein")
	end
	return problems
end

return CavePlan
