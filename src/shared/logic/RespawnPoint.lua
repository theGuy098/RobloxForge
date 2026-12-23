--!strict
-- Point de réapparition : la dernière ville ou le dernier relais visité, mémorisé dans le profil (`lastPlace`).
-- Un joueur neuf, ou dont le lieu enregistré n'existe pas dans le monde chargé, réapparaît à l'Anse-aux-Mouettes.
-- Logique pure : les lieux viennent de WorldPlaces.cities(...), jamais d'une liste figée ici.

export type Place = { id: string, x: number, z: number, radius: number }

local RespawnPoint = {}

-- Lieu de départ des joueurs neufs (ville de l'intro).
RespawnPoint.DEFAULT_ID = "anse_aux_mouettes"

local function isFinite(value: any): boolean
	return type(value) == "number" and value == value and math.abs(value) < math.huge
end

-- Identifiant du lieu dont le territoire contient (x, z). Au chevauchement, le centre le plus proche gagne.
-- Nil en pleine nature.
function RespawnPoint.placeAt(places: { Place }, x: number, z: number): string?
	if not isFinite(x) or not isFinite(z) then
		return nil
	end
	local bestId: string? = nil
	local bestDistance = math.huge
	for _, place in places do
		local squared = (place.x - x) ^ 2 + (place.z - z) ^ 2
		if squared <= place.radius ^ 2 and squared < bestDistance then
			bestId = place.id
			bestDistance = squared
		end
	end
	return bestId
end

-- Lieu où réapparaître : `lastPlace` s'il existe dans `places`, sinon l'Anse, sinon le premier lieu connu.
-- Nil seulement si `places` est vide.
function RespawnPoint.resolve(places: { Place }, lastPlace: any): Place?
	local fallback: Place? = nil
	for _, place in places do
		if type(lastPlace) == "string" and place.id == lastPlace then
			return place
		end
		if place.id == RespawnPoint.DEFAULT_ID then
			fallback = place
		end
	end
	return fallback or places[1]
end

-- Nouveau `lastPlace` après un déplacement : la ville dont le joueur foule le territoire, sinon l'ancienne
-- valeur (en pleine nature on garde la dernière ville visitée).
function RespawnPoint.remember(places: { Place }, current: string?, x: number, z: number): string?
	return RespawnPoint.placeAt(places, x, z) or current
end

return RespawnPoint
