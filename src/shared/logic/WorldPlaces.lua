--!strict
-- Source unique des villes réellement présentes dans le monde chargé. Le grand continent pose l'attribut
-- `Continent` sur Workspace.World ; sans lui, c'est le monde local de la place qui est affiché.
-- Logique pure : l'appelant lit l'attribut et le passe en argument.

local ContinentData = require("../data/ContinentData")
local LocalWorldData = require("../data/LocalWorldData")

export type Place = { id: string, x: number, z: number, y: number?, radius: number, kind: string }

local WorldPlaces = {}

-- Nom de l'attribut posé sur Workspace.World par le générateur du continent.
WorldPlaces.CONTINENT_ATTRIBUTE = "Continent"

-- Étendue du grand continent, en studs (carte 2 x 66 km).
local CONTINENT_SPAN = 132000

-- Règle unique du mode de monde. `world` est Workspace.World (ou nil s'il n'est pas encore là) ; le module reste
-- pur : il ne fait qu'appeler GetAttribute sur l'objet reçu. Sans monde, on répond « local ».
function WorldPlaces.isContinent(world: any): boolean
	return world ~= nil and world:GetAttribute(WorldPlaces.CONTINENT_ATTRIBUTE) == true
end

-- Villes et relais où un joueur peut se rendre dans le monde chargé.
function WorldPlaces.cities(isContinent: boolean): { Place }
	return if isContinent then ContinentData.cities :: any else LocalWorldData.cities :: any
end

-- Côté du carré à représenter sur la carte, en studs.
function WorldPlaces.span(isContinent: boolean): number
	return if isContinent then CONTINENT_SPAN else LocalWorldData.span
end

function WorldPlaces.byId(isContinent: boolean, id: string): Place?
	for _, place in WorldPlaces.cities(isContinent) do
		if place.id == id then
			return place
		end
	end
	return nil
end

return WorldPlaces
