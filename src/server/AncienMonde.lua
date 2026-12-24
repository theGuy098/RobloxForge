--!strict
-- EN RÉSERVE. L'ancien monde local de 3 072 studs et l'ancien continent généré (version 251 de la place) : terrain,
-- plateau, falaises, grottes, villes, camps. Rien de ce fichier ne part dans la place de la refonte, et `start`
-- refuse de s'y lancer (profil `ancien` de ServerConfig, voir docs/refonte/TRI_CODE.md).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local ServerConfig = require(ReplicatedStorage:WaitForChild("Shared").data.ServerConfig)
local services = script.Parent.services
local BootstrapService = require(services.BootstrapService)
local BridgeService = require(services.BridgeService)
local CaveService = require(services.CaveService)
local CityService = require(services.CityService)
local GreyboxService = require(services.GreyboxService)
local NpcService = require(services.NpcService)
local PlateauService = require(services.PlateauService)
local TerrainService = require(services.TerrainService)
local WorldService = require(services.WorldService)

-- La place Orrevane, vidée pour la refonte.
local REFONTE_PLACE_ID = 137621574860810

local AncienMonde = {}

function AncienMonde.start()
	assert(
		game.PlaceId ~= REFONTE_PLACE_ID,
		"l'ancien monde ne se charge pas dans la place de la refonte"
	)
	local world = Workspace:FindFirstChild("World")
	local bootstrapped = false
	if world == nil and ServerConfig.bootstrapWorld then
		world, bootstrapped = BootstrapService.ensureWorld()
	end
	if world == nil then
		GreyboxService.start()
		return
	end
	WorldService.start(world)
	if not world:GetAttribute("Continent") then
		return
	end
	TerrainService.start({ generateStart = bootstrapped })
	if bootstrapped then
		BootstrapService.start(TerrainService)
	end
	PlateauService.start()
	CaveService.start()
	if ServerConfig.features.cliffWalls then
		local ok, err = pcall(function()
			require(services.CliffWallService).start()
		end)
		if not ok then
			warn("[RobloxForge] CliffWallService : " .. tostring(err))
		end
	end
	CityService.start()
	NpcService.spawnWorld()
	BridgeService.start()
end

return AncienMonde
