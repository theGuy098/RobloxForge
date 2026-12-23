--!strict
-- Choix des sources de particules d'ambiance (logique pure, aucune API Roblox).
-- Entrée : la position du joueur, l'heure de jeu, le matériau du sol, sa vitesse et les objets étiquetés
-- proches (déjà filtrés par une grille). Sortie : la courte liste des sources qui reçoivent un émetteur,
-- dans la part du plafond de particules réservée à l'ambiance. Les données sont dans
-- data/AmbientParticlesData.lua.

local Data = require("../data/AmbientParticlesData")

type Kind = Data.Kind
type Window = Data.Window
type Place = Data.Place

export type Candidate = {
	id: string,
	kind: string,
	x: number,
	-- nil : au sol sous le joueur.
	y: number?,
	z: number,
	distance: number,
	-- Poids de 0 à 1 (heure, sol, vitesse, mouvement réduit).
	weight: number,
	-- Particules vivantes attendues si la source reçoit un émetteur.
	demand: number,
	priority: number,
	-- L'objet étiqueté porte la source (haut de la pièce) : le contrôleur retrouve la pièce par `id`.
	tagged: boolean,
}

export type Choice = { id: string, kind: string, grant: number, candidate: Candidate }

export type TaggedHit = { key: string, x: number, y: number, z: number, top: number }

export type Context = {
	x: number,
	z: number,
	-- Hauteur du sol sous le joueur.
	groundY: number,
	hour: number,
	-- Nom du matériau de Terrain sous le joueur ("Grass"...), nil si inconnu.
	material: string?,
	speed: number,
	reducedMotion: boolean,
	-- Identifiant de la ville où se tient le joueur (WorldPlaces), nil en pleine nature.
	placeId: string?,
	-- Objets étiquetés proches, par étiquette.
	tagged: { [string]: { TaggedHit } },
	-- Débit global de la qualité courante (Data.tiers[...].rateScale).
	rateScale: number,
}

export type Limits = {
	slots: number,
	-- Particules vivantes au plus (somme des demandes accordées).
	allowance: number,
	-- Source déjà active au tour précédent (bonus de stabilité).
	previous: { [string]: boolean }?,
}

local AmbientParticles = {}

local GOLDEN = 0.6180339887
local HOURS_PER_DAY = 24
-- Poids minimal pour qu'une source existe : en dessous, l'émission serait invisible.
local MIN_WEIGHT = 0.05
-- Cellule (studs) du maillage des sources en anneau, et part de cellules qui portent une source (/1000).
local RING_CELL = 24
local RING_DENSITY = 550
local RING_HASH_X = 73856093
local RING_HASH_Z = 19349663
local RING_HASH_MOD = 1000
-- Clé d'une cellule de grille : (cx + décalage) * pas + (cz + décalage).
local GRID_OFFSET = 32768
local GRID_STEP = 65536
-- Poids du bonus de proximité dans le score (0 = ignorée, 1 = distance seule).
local DISTANCE_SCORE = 0.5
-- Écart de priorité qui sépare deux sources de poids égal (petit : le poids décide d'abord).
local PRIORITY_SCORE = 0.01

local kindById: { [string]: Kind } = {}
for _, kind in Data.kinds do
	kindById[kind.id] = kind
end

function AmbientParticles.kind(id: string): Kind?
	return kindById[id]
end

---------------------------------------------------------------------------------------------------
-- Heure

-- Poids (0 à 1) d'une fenêtre horaire : 0 hors fenêtre, fondu à l'entrée et à la sortie, 1 au milieu.
function AmbientParticles.dayWeight(window: Window?, hour: number): number
	if window == nil then
		return 1
	end
	local span = (window.to - window.from) % HOURS_PER_DAY
	if span == 0 then
		return 1
	end
	local into = (hour - window.from) % HOURS_PER_DAY
	if into > span then
		return 0
	end
	local fade = math.min(window.fade, span / 2)
	if fade <= 0 then
		return 1
	end
	return math.clamp(math.min(into / fade, (span - into) / fade), 0, 1)
end

---------------------------------------------------------------------------------------------------
-- Sol, vitesse, débit

function AmbientParticles.groundAllowed(kind: Kind, material: string?): boolean
	local grounds = kind.grounds
	if grounds == nil then
		return true
	end
	if material == nil then
		return false
	end
	return table.find(grounds, material) ~= nil
end

function AmbientParticles.speedFactor(kind: Kind, speed: number): number
	local weights = kind.speedWeight
	if weights == nil then
		return 1
	end
	local t = math.clamp(speed / Data.WALK_SPEED, 0, 1)
	return weights[1] + (weights[2] - weights[1]) * t
end

-- Particules vivantes en régime établi pour un débit de 1 : somme de débit x durée de vie moyenne.
function AmbientParticles.steadyCount(kind: Kind): number
	local total = 0
	for _, emitter in kind.emitters do
		total += emitter.rate * (emitter.lifetime[1] + emitter.lifetime[2]) / 2
	end
	return total
end

function AmbientParticles.tier(presetId: string?): Data.Tier
	local tiers = Data.tiers
	return tiers[presetId or Data.DEFAULT_TIER] or tiers[Data.DEFAULT_TIER]
end

-- Particules que l'ambiance peut garder vivantes pour un plafond donné (le reste va au combat).
function AmbientParticles.allowance(cap: number): number
	return math.max(0, math.floor(cap * Data.AMBIENT_SHARE))
end

---------------------------------------------------------------------------------------------------
-- Grille : objets étiquetés proches sans parcourir le monde

export type Grid = {
	cell: number,
	cells: { [number]: { [string]: boolean } },
	points: { [string]: TaggedHit },
	where: { [string]: number },
}

function AmbientParticles.newGrid(cell: number): Grid
	return { cell = cell, cells = {}, points = {}, where = {} }
end

local function cellKey(grid: Grid, x: number, z: number): number
	return (math.floor(x / grid.cell) + GRID_OFFSET) * GRID_STEP
		+ math.floor(z / grid.cell)
		+ GRID_OFFSET
end

function AmbientParticles.gridRemove(grid: Grid, key: string)
	local at = grid.where[key]
	if at == nil then
		return
	end
	local members = grid.cells[at]
	if members ~= nil then
		members[key] = nil
		if next(members) == nil then
			grid.cells[at] = nil
		end
	end
	grid.where[key] = nil
	grid.points[key] = nil
end

function AmbientParticles.gridAdd(grid: Grid, hit: TaggedHit)
	AmbientParticles.gridRemove(grid, hit.key)
	local at = cellKey(grid, hit.x, hit.z)
	local members = grid.cells[at]
	if members == nil then
		members = {}
		grid.cells[at] = members
	end
	members[hit.key] = true
	grid.where[hit.key] = at
	grid.points[hit.key] = hit
end

-- Objets à moins de `radius` de (x, z) : seules les cellules voisines sont lues.
function AmbientParticles.gridNear(grid: Grid, x: number, z: number, radius: number): { TaggedHit }
	local found: { TaggedHit } = {}
	local cx0 = math.floor((x - radius) / grid.cell)
	local cx1 = math.floor((x + radius) / grid.cell)
	local cz0 = math.floor((z - radius) / grid.cell)
	local cz1 = math.floor((z + radius) / grid.cell)
	local limit = radius * radius
	for cx = cx0, cx1 do
		for cz = cz0, cz1 do
			local members = grid.cells[(cx + GRID_OFFSET) * GRID_STEP + cz + GRID_OFFSET]
			if members ~= nil then
				for key in members do
					local point = grid.points[key]
					local dx, dz = point.x - x, point.z - z
					if dx * dx + dz * dz <= limit then
						table.insert(found, point)
					end
				end
			end
		end
	end
	return found
end

---------------------------------------------------------------------------------------------------
-- Villes

-- Ville dont le disque contient (x, z) ; la plus proche de son centre si plusieurs se recouvrent.
function AmbientParticles.placeAt(
	places: { { id: string, x: number, z: number, radius: number } },
	x: number,
	z: number
): string?
	local best: string? = nil
	local bestDistance = math.huge
	for _, place in places do
		local dx, dz = place.x - x, place.z - z
		local distance = dx * dx + dz * dz
		if distance <= place.radius * place.radius and distance < bestDistance then
			best = place.id
			bestDistance = distance
		end
	end
	return best
end

---------------------------------------------------------------------------------------------------
-- Candidats

local function ringHash(cx: number, cz: number, seed: number): number
	return (cx * RING_HASH_X + cz * RING_HASH_Z + seed * GOLDEN * RING_HASH_MOD) % RING_HASH_MOD
end

local function kindSeed(id: string): number
	local seed = 0
	for i = 1, #id do
		seed = (seed * 31 + string.byte(id, i)) % 9973
	end
	return seed
end

-- Points d'un anneau [rMin, rMax] autour de (x, z), accrochés au maillage du monde : un point garde son
-- identifiant tant que le joueur le garde à portée, il ne suit pas le joueur.
function AmbientParticles.ringPoints(
	kind: Kind,
	x: number,
	z: number
): { { id: string, x: number, z: number } }
	local range = kind.ringRadius or { 0, Data.RANGE }
	local rMin, rMax = range[1], range[2]
	local seed = kindSeed(kind.id)
	local points = {}
	local cx0, cx1 = math.floor((x - rMax) / RING_CELL), math.floor((x + rMax) / RING_CELL)
	local cz0, cz1 = math.floor((z - rMax) / RING_CELL), math.floor((z + rMax) / RING_CELL)
	for cx = cx0, cx1 do
		for cz = cz0, cz1 do
			if ringHash(cx, cz, seed) < RING_DENSITY then
				-- Position fixe dans la cellule, tirée du hasard déterministe.
				local fx = (ringHash(cx + 1, cz, seed) + 0.5) / RING_HASH_MOD
				local fz = (ringHash(cx, cz + 1, seed) + 0.5) / RING_HASH_MOD
				local px = (cx + fx) * RING_CELL
				local pz = (cz + fz) * RING_CELL
				local distance = math.sqrt((px - x) ^ 2 + (pz - z) ^ 2)
				if distance >= rMin and distance <= rMax then
					table.insert(points, { id = `{kind.id}:{cx}:{cz}`, x = px, z = pz })
				end
			end
		end
	end
	return points
end

local function push(
	list: { Candidate },
	kind: Kind,
	ctx: Context,
	weight: number,
	steady: number,
	base: {
		id: string,
		x: number,
		y: number?,
		z: number,
		tagged: boolean,
	}
)
	if weight < MIN_WEIGHT then
		return
	end
	local dx, dz = base.x - ctx.x, base.z - ctx.z
	local distance = math.sqrt(dx * dx + dz * dz)
	if distance > Data.RANGE then
		return
	end
	table.insert(list, {
		id = base.id,
		kind = kind.id,
		x = base.x,
		y = base.y,
		z = base.z,
		distance = distance,
		weight = weight,
		demand = steady * weight * ctx.rateScale,
		priority = kind.priority,
		tagged = base.tagged,
	})
end

-- Toutes les sources possibles, pondérées. Les sources désactivées dans les données sont ignorées.
function AmbientParticles.candidates(ctx: Context, places: { [string]: Place }?): { Candidate }
	local list: { Candidate } = {}
	local placeTable = places or Data.places
	for _, kind in Data.kinds do
		if not kind.enabled then
			continue
		end
		local weight = AmbientParticles.dayWeight(kind.hours, ctx.hour)
		if ctx.reducedMotion then
			weight *= kind.calmScale
		end
		if weight < MIN_WEIGHT then
			continue
		end
		local steady = AmbientParticles.steadyCount(kind)
		if kind.anchor == "tag" then
			local hits: { TaggedHit } = ctx.tagged[kind.tag or ""] or {}
			for _, hit in hits do
				push(list, kind, ctx, weight, steady, {
					id = `{kind.id}:{hit.key}`,
					x = hit.x,
					y = if kind.offsetTop then hit.top else hit.y,
					z = hit.z,
					tagged = true,
				})
			end
		elseif AmbientParticles.groundAllowed(kind, ctx.material) then
			local grounded = weight * AmbientParticles.speedFactor(kind, ctx.speed)
			if kind.anchor == "feet" then
				push(list, kind, ctx, grounded, steady, {
					id = `{kind.id}:feet`,
					x = ctx.x,
					y = nil,
					z = ctx.z,
					tagged = false,
				})
			elseif kind.anchor == "ring" then
				for _, point in AmbientParticles.ringPoints(kind, ctx.x, ctx.z) do
					push(list, kind, ctx, grounded, steady, {
						id = point.id,
						x = point.x,
						y = nil,
						z = point.z,
						tagged = false,
					})
				end
			end
		end
		-- Ancres de la ville du joueur : posées dans les données pour les objets sans étiquette
		-- (quai, forge d'Anse, cheminées du décor). Valables pour tous les types, sans condition de sol.
		local place = if ctx.placeId then placeTable[ctx.placeId] else nil
		if place ~= nil then
			for i, anchor in place.anchors do
				if anchor.kind == kind.id then
					push(list, kind, ctx, weight, steady, {
						id = `{kind.id}:{ctx.placeId}:{i}`,
						x = anchor.x,
						y = anchor.y,
						z = anchor.z,
						tagged = false,
					})
				end
			end
		end
	end
	return list
end

---------------------------------------------------------------------------------------------------
-- Choix

local function score(candidate: Candidate, sticky: boolean): number
	local near = 1 - DISTANCE_SCORE * candidate.distance / Data.RANGE
	local value = candidate.weight * near - candidate.priority * PRIORITY_SCORE
	if sticky then
		value += Data.STICKY_BONUS
	end
	return value
end

-- Retient les meilleures sources : au plus `slots` émetteurs, `maxSlots` par type, et une somme de
-- demandes qui tient dans `allowance`. Une source qui ne rentre qu'en partie garde la part accordée
-- (`grant`, de MIN_GRANT à 1) ; en dessous, elle est laissée de côté.
function AmbientParticles.select(candidates: { Candidate }, limits: Limits): { Choice }
	local previous = limits.previous or {}
	local ordered = table.clone(candidates)
	table.sort(ordered, function(a: Candidate, b: Candidate): boolean
		local sa, sb = score(a, previous[a.id] == true), score(b, previous[b.id] == true)
		if sa ~= sb then
			return sa > sb
		end
		return a.id < b.id
	end)
	local chosen: { Choice } = {}
	local perKind: { [string]: number } = {}
	local duplicateLimit = Data.DUPLICATE_RADIUS * Data.DUPLICATE_RADIUS
	local remaining = limits.allowance
	for _, candidate in ordered do
		if #chosen >= limits.slots then
			break
		end
		local kind = kindById[candidate.kind]
		if kind == nil or (perKind[candidate.kind] or 0) >= kind.maxSlots then
			continue
		end
		-- Un objet étiqueté et une ancre de ville au même endroit ne font qu'une source.
		local duplicate = false
		for _, other in chosen do
			if other.kind == candidate.kind then
				local dx, dz = other.candidate.x - candidate.x, other.candidate.z - candidate.z
				if dx * dx + dz * dz < duplicateLimit then
					duplicate = true
					break
				end
			end
		end
		if duplicate then
			continue
		end
		local grant = if candidate.demand <= 0 then 1 else math.min(1, remaining / candidate.demand)
		if grant < Data.MIN_GRANT then
			continue
		end
		remaining -= candidate.demand * grant
		perKind[candidate.kind] = (perKind[candidate.kind] or 0) + 1
		table.insert(
			chosen,
			{ id = candidate.id, kind = candidate.kind, grant = grant, candidate = candidate }
		)
	end
	return chosen
end

-- Débit à poser sur un émetteur : poids de la source x débit de la qualité x part accordée.
function AmbientParticles.slotRate(choice: Choice, rateScale: number): number
	return choice.candidate.weight * rateScale * choice.grant
end

return AmbientParticles
