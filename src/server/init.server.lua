--!strict
-- Point d'entrée serveur : affiche l'avancement dans la console, puis démarre les services.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ServerConfig = require(Shared.data.ServerConfig)
local StatusReport = require(Shared.logic.StatusReport)

local AuditLog = require(script.services.AuditLog)
-- Services récents, non encore éprouvés en Studio : leur échec ne doit jamais empêcher le serveur de démarrer.
local function optional(name: string, loader: () -> any): any
	local ok, result = pcall(loader)
	if not ok then
		warn("[RobloxForge] service optionnel indisponible : " .. name .. " : " .. tostring(result))
		return nil
	end
	return result
end
local AntiCheatService = optional("AntiCheatService", function()
	return require(script.services.AntiCheatService)
end)
local ErrorTelemetryService = optional("ErrorTelemetryService", function()
	return require(script.services.ErrorTelemetryService)
end)
local BootstrapService = require(script.services.BootstrapService)
local BridgeService = require(script.services.BridgeService)
local FinisherService = require(script.services.FinisherService)
local ClassService = require(script.services.ClassService)
local ChestService = require(script.services.ChestService)
local DestinyService = require(script.services.DestinyService)
local GatherService = require(script.services.GatherService)
local PoiService = require(script.services.PoiService)
local CraftingService = require(script.services.CraftingService)
local ForgeService = require(script.services.ForgeService)
local CombatActionService = require(script.services.CombatActionService)
local GreyboxService = require(script.services.GreyboxService)
local LoadoutService = require(script.services.LoadoutService)
local ShopService = require(script.services.ShopService)
local ArmorModelService = require(script.services.ArmorModelService)
local SkillService = require(script.services.SkillService)
local MarketService = require(script.services.MarketService)
local MapTeleportService = require(script.services.MapTeleportService)
local NpcService = require(script.services.NpcService)
local WorldService = require(script.services.WorldService)
local TerrainService = require(script.services.TerrainService)
local PlateauService = require(script.services.PlateauService)
local CaveService = require(script.services.CaveService)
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
-- Services activables par drapeau (ServerConfig.features), chargés et démarrés en protégé.
local function startFeature(flag: string, name: string, loader: () -> any)
	if not ServerConfig.features[flag] then
		return
	end
	local ok, err = pcall(function()
		loader().start()
	end)
	if not ok then
		warn("[RobloxForge] " .. name .. " : " .. tostring(err))
	end
end
startFeature("social", "PartyService", function()
	return require(script.services.PartyService)
end)
startFeature("social", "ChatService", function()
	return require(script.services.ChatService)
end)
startFeature("bossTelegraph", "BossPhaseService", function()
	return require(script.services.BossPhaseService)
end)
if AntiCheatService then
	local ok, err = pcall(AntiCheatService.start)
	if not ok then
		warn("[RobloxForge] AntiCheatService : " .. tostring(err))
	end
end
if ErrorTelemetryService then
	local ok, err = pcall(ErrorTelemetryService.start)
	if not ok then
		warn("[RobloxForge] ErrorTelemetryService : " .. tostring(err))
	end
	RemoteService.on("ReportClientError", function(player: Player, message: string, trace: string)
		pcall(ErrorTelemetryService.recordClient, player, message, trace)
	end)
end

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
	DestinyService.pushInitial(player)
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
DestinyService.start()
GatherService.start()
PoiService.start()
MarketService.start()
LoadoutService.start()
ShopService.start()
ArmorModelService.start()
CombatActionService.start()
SkillService.start()
FinisherService.start()
NpcService.start()
MapTeleportService.start()
local world = workspace:FindFirstChild("World")
local bootstrapped = false
if world == nil and ServerConfig.bootstrapWorld then
	world, bootstrapped = BootstrapService.ensureWorld()
end
if world then
	WorldService.start(world)
	if world:GetAttribute("Continent") then
		TerrainService.start({ generateStart = bootstrapped })
		if bootstrapped then
			BootstrapService.start(TerrainService)
		end
		PlateauService.start()
		CaveService.start()
		if ServerConfig.features.cliffWalls then
			local ok, err = pcall(function()
				require(script.services.CliffWallService).start()
			end)
			if not ok then
				warn("[RobloxForge] CliffWallService : " .. tostring(err))
			end
		end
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

-- À chaque (ré)apparition, le moteur charge d'abord ce qui entoure le personnage : sans cela, après une
-- mort et un retour au village de départ, les bâtiments mettent longtemps à revenir côté client.
local function streamAroundSpawn(player: Player)
	player.CharacterAdded:Connect(function(character: Model)
		local root = character:WaitForChild("HumanoidRootPart", 10)
		if root and root:IsA("BasePart") and (player :: any).RequestStreamAroundAsync then
			pcall(function()
				(player :: any):RequestStreamAroundAsync(root.Position, 4)
			end)
		end
	end)
end
game:GetService("Players").PlayerAdded:Connect(streamAroundSpawn)
for _, existing in game:GetService("Players"):GetPlayers() do
	streamAroundSpawn(existing)
end
