--!strict
-- Guidage du joueur vers l'objectif de la quête principale : direction, distance, passage gratuit par le
-- passeur d'un lieu déjà découvert quand le trajet le rapproche nettement de la cible, et note de niveau.
--
-- Logique pure : aucune API Roblox. Le serveur fixe la cible et la liste des lieux découverts ; le client
-- recalcule la direction en direct à partir de la position du joueur. Le guidage n'inflige aucune pénalité :
-- pas de temps limité, pas d'XP ni d'écus retirés, et le passage gratuit ne vaut que pour le trajet proposé.
--
-- Repères : x vers l'est, z vers le sud, donc le nord est -z (convention Roblox). Unités : studs.

local Guide = {}

-- Conversion indicative pour l'affichage en mètres (1 stud ≈ 0,28 m dans Roblox).
Guide.METRES_PER_STUD = 0.28
-- Gain minimal (en studs) pour proposer le passeur : en dessous, marcher reste plus simple.
Guide.MIN_FERRY_GAIN = 1500
-- Écart de niveau toléré avant d'afficher une note.
Guide.LEVEL_MARGIN = 3

export type Point = { x: number, z: number }
export type Place = { id: string, name: string?, x: number, z: number, passeur: Point? }
export type Lookup = {
	places: { [string]: Point },
	npcs: { [string]: Point },
	zones: { [string]: Point },
}
export type Direction = { distance: number, metres: number, bearing: number, sector: number }
export type LevelNote = { kind: string, level: number }

-- Vrai pour un point fini (les NaN et l'infini sont refusés).
local function isPoint(value: any): boolean
	if type(value) ~= "table" then
		return false
	end
	local x, z = value.x, value.z
	return type(x) == "number"
		and type(z) == "number"
		and x == x
		and z == z
		and math.abs(x) < math.huge
		and math.abs(z) < math.huge
end

local function distanceBetween(a: Point, b: Point): number
	return math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2)
end

-- Direction et distance de `from` vers `to`. `bearing` : degrés, 0 = nord, 90 = est. `sector` : 0 (N) à 7
-- (NO), par pas de 45°. Renvoie nil si un point est invalide.
function Guide.describe(from: any, to: any): Direction?
	if not isPoint(from) or not isPoint(to) then
		return nil
	end
	local dx = to.x - from.x
	local dz = to.z - from.z
	local bearing = math.deg(math.atan2(dx, -dz))
	if bearing < 0 then
		bearing += 360
	end
	local distance = distanceBetween(from, to)
	return {
		distance = distance,
		metres = math.floor(distance * Guide.METRES_PER_STUD + 0.5),
		bearing = bearing,
		sector = math.floor((bearing + 22.5) / 45) % 8,
	}
end

-- Position de la cible d'un objectif de la quête principale, ou nil si l'objectif n'a pas de lieu :
--   reach : une ville ou un relais ; talk et deliver : le PNJ visé ; kill : le centre de la zone (« zone_<id> »).
-- gather et craft n'ont pas de lieu fixe : pas de guidage.
function Guide.targetOf(objective: any, lookup: Lookup): Point?
	if type(objective) ~= "table" or type(objective.target) ~= "string" then
		return nil
	end
	local kind = objective.type
	local target: string = objective.target
	if kind == "reach" then
		return lookup.places[target]
	elseif kind == "talk" or kind == "deliver" then
		return lookup.npcs[target]
	elseif kind == "kill" then
		local zone = string.match(target, "^zone_(.+)$")
		if zone == nil then
			return nil
		end
		return lookup.zones[zone]
	end
	return nil
end

-- Lieu découvert, avec passeur, qui rapproche le plus le joueur de la cible d'au moins MIN_FERRY_GAIN studs.
-- Renvoie nil si marcher reste le plus simple.
function Guide.bestFerry(target: any, from: any, discovered: { Place }): Place?
	if not isPoint(target) or not isPoint(from) then
		return nil
	end
	local best: Place? = nil
	local bestDistance = distanceBetween(from, target) - Guide.MIN_FERRY_GAIN
	for _, place in discovered do
		if place.passeur ~= nil and isPoint(place) then
			local remaining = distanceBetween(place, target)
			if remaining < bestDistance then
				best = place
				bestDistance = remaining
			end
		end
	end
	return best
end

-- Vrai si le passage vers `destId` est celui que le guidage propose : il est alors gratuit.
function Guide.freeRide(destId: string, target: any, from: any, discovered: { Place }): boolean
	local ferry = Guide.bestFerry(target, from, discovered)
	return ferry ~= nil and ferry.id == destId
end

-- Note de niveau entre la quête et le joueur : « above » quand la quête dépasse le niveau du joueur de plus
-- que LEVEL_MARGIN, « below » quand le joueur le dépasse de plus que LEVEL_MARGIN, sinon nil.
function Guide.levelNote(questLevel: any, playerLevel: any): LevelNote?
	if type(questLevel) ~= "number" or type(playerLevel) ~= "number" then
		return nil
	end
	if questLevel ~= math.floor(questLevel) or playerLevel ~= math.floor(playerLevel) then
		return nil
	end
	if questLevel > playerLevel + Guide.LEVEL_MARGIN then
		return { kind = "above", level = questLevel }
	end
	if playerLevel > questLevel + Guide.LEVEL_MARGIN then
		return { kind = "below", level = questLevel }
	end
	return nil
end

return Guide
