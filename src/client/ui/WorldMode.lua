--!strict
-- Quel monde le joueur habite-t-il : le grand continent généré (attribut `Continent` sur Workspace.World) ou
-- le monde local construit dans la place (3072 studs, trois villes) ? Même règle que MapTeleportService côté
-- serveur : sans l'attribut, c'est le monde local. Les cartes et les intitulés de zone passent par ici.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local WorldPlaces = require(Shared.logic.WorldPlaces)

local WorldMode = {}

-- Vrai si le grand continent est chargé.
function WorldMode.isContinent(): boolean
	return WorldPlaces.isContinent(Workspace:FindFirstChild("World"))
end

-- Villes du monde chargé (source unique : WorldPlaces).
function WorldMode.cities(): { WorldPlaces.Place }
	return WorldPlaces.cities(WorldMode.isContinent())
end

-- Côté du carré à représenter sur la carte, en studs.
function WorldMode.span(): number
	return WorldPlaces.span(WorldMode.isContinent())
end

return WorldMode
