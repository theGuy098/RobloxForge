--!strict
-- Zones de chasse du monde local de la place (3072 studs). Le bestiaire décrit des zones du continent, absentes
-- de la place : ici, chaque zone dont une quête a besoin est rattachée à la ville qui lui répond, avec un rayon.
-- Logique pure : l'appelant lit la position du joueur et la passe en argument.

local WorldPlaces = require("./WorldPlaces")
local CampsSupplementaires = require("../data/monstres/camps_supplementaires")

export type Zone = { id: string, placeId: string, radius: number }

local LocalZones = {}

-- Rayon de chasse autour du centre de la ville, en studs : la ville (130 à 150) plus ses abords, où rôdent les
-- créatures (mesuré sur la carte de la place : grèves, champs et lisières tiennent dans ce rayon).
local HUNTING_RADIUS = 380

-- Zones du bestiaire que les quêtes visent, et la ville locale qui les porte.
LocalZones.zones = {
	{ id = "zone_rives", placeId = "port_de_mareval", radius = HUNTING_RADIUS },
	{ id = "zone_champs_de_sel", placeId = "brechemoulin", radius = HUNTING_RADIUS },
} :: { Zone }

-- Zone de chasse d'un camp, d'après son nom (attribut NameKey). Les camps sont dans la campagne, hors du rayon des
-- villes : sans cette table, aucun de leurs monstres ne comptait pour les quêtes « abattre dans une zone ».
local campZones: { [string]: string } = {
	monster_gelatin = "zone_rives",
	monster_crab = "zone_rives",
}
for _, camp in CampsSupplementaires.camps :: { any } do
	if type(camp.zone) == "string" then
		campZones["monster_" .. camp.species] = camp.zone
	end
end

function LocalZones.ofCamp(nameKey: any): string?
	return if type(nameKey) == "string" then campZones[nameKey] else nil
end

-- Identifiant de la zone qui contient le point (x, z), ou nil hors de toute zone. La plus proche l'emporte.
function LocalZones.zoneAt(x: number, z: number): string?
	local best: string? = nil
	local bestDistance = math.huge
	for _, zone in LocalZones.zones do
		local place = WorldPlaces.byId(false, zone.placeId)
		if place ~= nil then
			local distance = math.sqrt((place.x - x) ^ 2 + (place.z - z) ^ 2)
			if distance <= zone.radius and distance < bestDistance then
				best, bestDistance = zone.id, distance
			end
		end
	end
	return best
end

-- Région de récolte (GatherData.regionLevel) d'un point de la place : celle de la zone de chasse de la ville la plus
-- proche (Brèchemoulin : champs de sel ; Anse et Mareval : rives). Les points de récolte du service sont tirés
-- d'après le continent, dont la région à ces coordonnées est l'Antique Couronne (niveaux 180 et plus) : sans cette
-- correction, un joueur de niveau 3 récoltait du bois « ancestral ».
local REGION_OF_ZONE: { [string]: string } = {
	zone_rives = "rives",
	zone_champs_de_sel = "champs_de_sel",
}
local DEFAULT_REGION = "rives"

function LocalZones.regionAt(x: number, z: number): string
	local best = DEFAULT_REGION
	local bestDistance = math.huge
	for _, place in WorldPlaces.cities(false) do
		local distance = math.sqrt((place.x - x) ^ 2 + (place.z - z) ^ 2)
		if distance < bestDistance then
			bestDistance = distance
			best = DEFAULT_REGION
			for _, zone in LocalZones.zones do
				if zone.placeId == place.id then
					best = REGION_OF_ZONE[zone.id] or DEFAULT_REGION
				end
			end
		end
	end
	return best
end

return LocalZones
