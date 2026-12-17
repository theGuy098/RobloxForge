--!strict
-- Point d'entrée serveur : affiche l'avancement dans la console, puis démarre les services.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ServerConfig = require(Shared.data.ServerConfig)
local StatusReport = require(Shared.logic.StatusReport)

local AuditLog = require(script.services.AuditLog)
local BridgeService = require(script.services.BridgeService)
local FinisherService = require(script.services.FinisherService)
local ClassService = require(script.services.ClassService)
local ChestService = require(script.services.ChestService)
local PoiService = require(script.services.PoiService)
local CraftingService = require(script.services.CraftingService)
local ForgeService = require(script.services.ForgeService)
local CombatActionService = require(script.services.CombatActionService)
local GreyboxService = require(script.services.GreyboxService)
local LoadoutService = require(script.services.LoadoutService)
local ShopService = require(script.services.ShopService)
local SkillService = require(script.services.SkillService)
local MarketService = require(script.services.MarketService)
local MapTeleportService = require(script.services.MapTeleportService)
local NpcService = require(script.services.NpcService)
local WorldService = require(script.services.WorldService)
local TerrainService = require(script.services.TerrainService)
local CityService = require(script.services.CityService)
local PlayerService = require(script.services.PlayerService)
local ProgressionService = require(script.services.ProgressionService)
local RemoteService = require(script.remotes.RemoteService)
local ServerCategoryService = require(script.services.ServerCategoryService)

for _, line in StatusReport.lines() do
	print(line)
end

AuditLog.configure(ServerConfig.audit.bufferSize)

RemoteService.start({ enableDebug = RunService:IsStudio() })

-- Informations publiques du serveur. La catégorie (Cercle) reste cachée au joueur.
RemoteService.on("GetServerInfo", function(_: Player): any
	return {
		players = #Players:GetPlayers(),
		maxPlayers = ServerConfig.matchmaking.serverSize,
		serverTime = os.time(),
	}
end)

RemoteService.on("DebugEcho", function(_: Player, text: string, number: number): any
	return { text = text, number = number }
end)

PlayerService.onReady(function(player, data)
	print(string.format("[RobloxForge] %s prêt (niveau %d)", player.Name, data.level))
	ServerCategoryService.assess(player, data)
	ProgressionService.pushInitial(player)
	ClassService.pushInitial(player)
	ForgeService.pushInitial(player)
	CraftingService.pushInitial(player)
	ChestService.pushInitial(player)
end)

PlayerService.onLeaving(function(player)
	MarketService.forget(player)
	RemoteService.forget(player)
	SkillService.forget(player)
	CraftingService.forget(player)
	ServerCategoryService.playerLeft(player)
end)

ProgressionService.start()
ClassService.start()
ForgeService.start()
CraftingService.start()
ChestService.start()
PoiService.start()
MarketService.start()
LoadoutService.start()
ShopService.start()
CombatActionService.start()
SkillService.start()
FinisherService.start()
NpcService.start()
MapTeleportService.start()
local world = workspace:FindFirstChild("World")
if world then
	WorldService.start(world)
	if world:GetAttribute("Continent") then
		TerrainService.start()
		CityService.start()
		NpcService.spawnWorld()
		BridgeService.start()
	end
else
	GreyboxService.start()
end
ServerCategoryService.start()
PlayerService.start()

print(
	"[RobloxForge] Phases 3 à 7 : persistance, remotes, progression, classes, forge, artisanat et prototype gris démarrés"
)
