--!strict
-- Point d'entrée serveur. Le profil de démarrage (ServerConfig.profiles) dit quoi lancer ; chaque service part dans
-- son propre fil, protégé : absent, en panne ou en attente, il n'arrête pas les autres et son erreur est écrite.
--   startFeature(drapeau, nom, chargeur) : démarre si le drapeau est allumé ;
--   service(nom, chargeur) : démarre si le profil cite ce nom dans `services`.
-- Les `require` restent DANS les chargeurs : un module que le profil n'utilise pas peut manquer dans la place.
-- tools/demarrage/manifeste.luau lit ces blocs pour savoir quels modules envoyer.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ServerConfig = require(Shared.data.ServerConfig)
local Demarrage = require(Shared.logic.Demarrage)
local AuditLog = require(script.services.AuditLog)
local RemoteService = require(script.remotes.RemoteService)

-- Au-delà, un service encore en train de démarrer est signalé (il attend sans doute un objet absent de la place).
local SLOW_START_SECONDS = 20

local profile = ServerConfig.profiles[ServerConfig.profile]
local wanted = Demarrage.set(profile.services)
local launcher = Demarrage.new({
	spawn = task.spawn :: any,
	log = function(message: string)
		warn("[RobloxForge] " .. message)
	end,
})

-- Un même service peut servir plusieurs drapeaux (ServicesVilleService) : le premier allumé le lance.
local shared: { [string]: boolean } = {}
local function startFeature(flag: string, name: string, loader: () -> any)
	if ServerConfig.features[flag] and not shared[name] then
		shared[name] = true
		launcher.run(name, loader)
	end
end

local function service(name: string, loader: () -> any)
	if wanted[name] then
		launcher.run(name, loader)
	end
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

-- 1. Surveillance.
service("AntiCheatService", function()
	return require(script.services.AntiCheatService)
end)
service("ErrorTelemetryService", function()
	local ErrorTelemetryService = require(script.services.ErrorTelemetryService)
	return {
		start = function()
			RemoteService.on(
				"ReportClientError",
				function(player: Player, message: string, trace: string): any
					pcall(ErrorTelemetryService.recordClient, player, message, trace)
					return nil
				end
			)
			ErrorTelemetryService.start()
		end,
	}
end)

-- 2. Fonctions à drapeau.
startFeature("social", "PartyService", function()
	return require(script.services.PartyService)
end)
startFeature("social", "ChatService", function()
	return require(script.services.ChatService)
end)
startFeature("liveOps", "LiveOpsService", function()
	return require(script.services.LiveOpsService)
end)
startFeature("rewards", "RewardService", function()
	return require(script.services.RewardService)
end)
-- Achats : aucun produit n'est configuré tant que MonetisationData est vide.
startFeature("monetisation", "PurchaseService", function()
	return {
		start = function()
			local DataService = require(script.persistence.DataService)
			local Receipt = require(Shared.logic.Receipt)
			local PurchaseService = require(script.services.PurchaseService)
			PurchaseService.start({
				load = function(userId: number)
					local player = Players:GetPlayerByUserId(userId)
					local data = if player ~= nil then DataService.get(player) else nil
					if data == nil then
						return nil -- profil non chargé : Roblox rejouera le reçu
					end
					return Receipt.deserialize((data :: any).monetisation)
				end,
				save = function(userId: number, state): boolean
					local player = Players:GetPlayerByUserId(userId)
					local data: any = if player ~= nil then DataService.get(player) else nil
					if player == nil or data == nil then
						return false
					end
					local previous = data.monetisation
					data.monetisation = Receipt.serialize(state)
					local flushOk, confirmed = pcall(DataService.flush, player)
					if flushOk and confirmed == true then
						return true
					end
					data.monetisation = previous -- annule : un rejeu doit pouvoir réussir
					return false
				end,
			})
		end,
	}
end)
startFeature("mounts", "MountService", function()
	return require(script.services.MountService)
end)
startFeature("house", "HouseService", function()
	return require(script.services.HouseService)
end)
startFeature("quests", "QuestService", function()
	return require(script.services.QuestService)
end)
startFeature("dialogue", "DialogueService", function()
	local DialogueService = require(script.services.DialogueService)
	local NpcService = require(script.services.NpcService)
	return {
		start = function()
			DialogueService.start({ positionOf = NpcService.positionOfId })
		end,
	}
end)
startFeature("reputation", "ReputationService", function()
	local ReputationService = require(script.services.ReputationService)
	local NpcService = require(script.services.NpcService)
	return {
		start = function()
			ReputationService.start({
				near = NpcService.isNearNpc,
				onInventory = function(player)
					require(script.services.ForgeService).pushInitial(player)
					require(script.services.CraftingService).pushInitial(player)
				end,
				onEcus = function(player)
					require(script.services.ProgressionService).pushInitial(player)
				end,
			})
		end,
	}
end)
startFeature("story", "StoryService", function()
	return require(script.services.StoryService)
end)
startFeature("presenceRecit", "PresenceRecitService", function()
	return require(script.services.PresenceRecitService)
end)
startFeature("reputation", "ServicesVilleHabitants", function()
	return require(script.services.ServicesVilleHabitants)
end)
startFeature("monsterModels", "MonsterModelService", function()
	return require(script.services.MonsterModelService)
end)
startFeature("monstresVal", "ReperesMonstresService", function()
	return require(script.services.ReperesMonstresService)
end)
startFeature("postesValDAube", "PostesValDAubeService", function()
	return require(script.services.PostesValDAubeService)
end)
startFeature("leaderboards", "LeaderboardService", function()
	return require(script.services.LeaderboardService)
end)
startFeature("admin", "AdminService", function()
	return require(script.services.AdminService)
end)
startFeature("training", "TrainingDummyService", function()
	return require(script.services.TrainingDummyService)
end)
startFeature("training", "SpectateService", function()
	return require(script.services.SpectateService)
end)
startFeature("cinematics", "CinematicService", function()
	return require(script.services.CinematicService)
end)
startFeature("bossTelegraph", "BossPhaseService", function()
	return require(script.services.BossPhaseService)
end)
startFeature("worldEvents", "WorldEventService", function()
	return require(script.services.WorldEventService)
end)
startFeature("petitsObjets3d", "SacDosService", function()
	return require(script.services.SacDosService)
end)
startFeature("death", "DeathService", function()
	return require(script.services.DeathService)
end)
-- Avant les repères des villes : il bâtit la geôle où ils se posent.
startFeature("gardes", "GardesService", function()
	return require(script.services.GardesService)
end)
-- Repères invisibles des villes : le premier drapeau allumé pose ceux de tous les drapeaux allumés.
startFeature("coffres", "ServicesVilleService", function()
	return require(script.services.ServicesVilleService)
end)
startFeature("passeurs", "ServicesVilleService", function()
	return require(script.services.ServicesVilleService)
end)
startFeature("crime", "ServicesVilleService", function()
	return require(script.services.ServicesVilleService)
end)
startFeature("prison", "ServicesVilleService", function()
	return require(script.services.ServicesVilleService)
end)
startFeature("guilde", "ServicesVilleService", function()
	return require(script.services.ServicesVilleService)
end)
startFeature("mobilierServices", "MobilierServicesService", function()
	return require(script.services.MobilierServicesService)
end)
startFeature("prison", "PrisonService", function()
	return require(script.services.PrisonService)
end)
startFeature("crime", "CrimeService", function()
	return require(script.services.CrimeService)
end)
startFeature("pvp", "PvpService", function()
	return require(script.services.PvpService)
end)
startFeature("atelier", "RepairService", function()
	return require(script.services.RepairService)
end)
startFeature("emotes", "GestureService", function()
	return require(script.services.GestureService)
end)
startFeature("hazards", "HazardService", function()
	return require(script.services.HazardService)
end)
startFeature("rifts", "RiftService", function()
	return require(script.services.RiftService)
end)
startFeature("worldState", "WorldStateService", function()
	return require(script.services.WorldStateService)
end)
-- Chantiers et villes attaquées vivent dans l'état commun : sans `worldState`, rien à faire.
if ServerConfig.features.worldState then
	startFeature("chantiers", "ChantierService", function()
		return {
			start = function()
				local DataService = require(script.persistence.DataService)
				local Transaction = require(Shared.logic.Transaction)
				require(script.services.ChantierService).start({
					world = require(script.services.WorldStateService),
					bag = function(player: Player, source: string): any
						local data: any = DataService.get(player)
						return data and data[source]
					end,
					take = function(player: Player, source: string, ops: { any }): boolean
						local data: any = DataService.get(player)
						if data == nil then
							return false
						end
						local ok, result = Transaction.apply(data[source], ops)
						if ok then
							data[source] = result
							-- Le sac à l'écran suit le don.
							require(script.services.ForgeService).pushInitial(player)
							require(script.services.CraftingService).pushInitial(player)
						end
						return ok
					end,
				})
			end,
		}
	end)
	startFeature("cityAttacks", "CityAttackService", function()
		return {
			start = function()
				require(script.services.CityAttackService).start({
					world = require(script.services.WorldStateService),
				})
			end,
		}
	end)
end

-- 3. Socle du jeu.
service("ProgressionService", function()
	return require(script.services.ProgressionService)
end)
if wanted.ProgressionService then
	startFeature("arbreMarque", "ArbreService", function()
		return require(script.services.ArbreService)
	end)
end
service("ClassService", function()
	return require(script.services.ClassService)
end)
service("ForgeService", function()
	return require(script.services.ForgeService)
end)
-- Seule façon de créer une arme quand elle tourne : ForgeService refuse alors les anciens chemins.
if wanted.ForgeService then
	startFeature("forgeGestes", "ForgeGestesService", function()
		return require(script.services.ForgeGestesService)
	end)
end
service("CraftingService", function()
	return require(script.services.CraftingService)
end)
service("ChestService", function()
	return require(script.services.ChestService)
end)
service("DestinyService", function()
	return require(script.services.DestinyService)
end)
service("GatherService", function()
	return require(script.services.GatherService)
end)
service("PoiService", function()
	return require(script.services.PoiService)
end)
service("MarketService", function()
	return require(script.services.MarketService)
end)
service("LoadoutService", function()
	return require(script.services.LoadoutService)
end)
service("ShopService", function()
	return require(script.services.ShopService)
end)
service("ArmorModelService", function()
	return require(script.services.ArmorModelService)
end)
service("CombatActionService", function()
	return require(script.services.CombatActionService)
end)
-- Après le combat, avant les joueurs : une partie peut attendre un joueur qui revient.
startFeature("terrainContinent", "TerrainContinent", function()
	return require(script.services.TerrainContinent)
end)
startFeature("voyageLibre", "VoyageLibreService", function()
	return require(script.services.VoyageLibreService)
end)
startFeature("coffres", "CoffresService", function()
	return require(script.services.CoffresService)
end)
startFeature("passeurs", "PasseursService", function()
	return require(script.services.PasseursService)
end)
startFeature("guilde", "GuildeService", function()
	return require(script.services.GuildeService)
end)
startFeature("contratsJoueurs", "ContratJoueurService", function()
	return require(script.services.ContratJoueurService)
end)
startFeature("boutiquesLouees", "BoutiqueLoueeService", function()
	return require(script.services.BoutiqueLoueeService)
end)
startFeature("trade", "TradeService", function()
	return require(script.services.TradeService)
end)
startFeature("mentor", "MentorService", function()
	return require(script.services.MentorService)
end)
startFeature("guildeJoueurs", "GuildeJoueursService", function()
	return require(script.services.GuildeJoueursService)
end)
startFeature("etageGuilde", "EtageService", function()
	return require(script.services.EtageService)
end)
startFeature("encheres", "EnchereService", function()
	return require(script.services.EnchereService)
end)
startFeature("fetesSaison", "FetesService", function()
	return require(script.services.FetesService)
end)
startFeature("decouvertes", "DecouvertesService", function()
	return require(script.services.DecouvertesService)
end)
startFeature("maitriseArmes", "MaitriseArmesService", function()
	return require(script.services.MaitriseArmesService)
end)
startFeature("reserveGravure", "ReserveGravureService", function()
	return require(script.services.ReserveGravureService)
end)
startFeature("voyage", "VoyageService", function()
	return require(script.services.VoyageService)
end)
startFeature("chambre", "ChambreService", function()
	return require(script.services.ChambreService)
end)
startFeature("eveil", "EveilService", function()
	return require(script.services.EveilService)
end)
startFeature("chefsOeuvre", "ChefOeuvreService", function()
	return require(script.services.ChefOeuvreService)
end)
startFeature("hospice", "HospiceService", function()
	return require(script.services.HospiceService)
end)
startFeature("chroniques", "ChroniquesService", function()
	return require(script.services.ChroniquesService)
end)
startFeature("marcheInfos", "MarcheInfosService", function()
	return require(script.services.MarcheInfosService)
end)
startFeature("factionsVilles", "FactionsVillesService", function()
	return require(script.services.FactionsVillesService)
end)
startFeature("projetsGuilde", "ProjetsGuildeService", function()
	return require(script.services.ProjetsGuildeService)
end)
startFeature("courrier", "CourrierService", function()
	return require(script.services.CourrierService)
end)
startFeature("dungeons", "DungeonService", function()
	return require(script.services.DungeonService)
end)
service("SkillService", function()
	return require(script.services.SkillService)
end)
service("FinisherService", function()
	return require(script.services.FinisherService)
end)
service("NpcService", function()
	return require(script.services.NpcService)
end)
startFeature("quetesRares", "QueteRareService", function()
	return require(script.services.QueteRareService)
end)
startFeature("pageBoss", "BossConnusService", function()
	return require(script.services.BossConnusService)
end)
startFeature("recolte", "GatherRegionService", function()
	return require(script.services.GatherRegionService)
end)
startFeature("peche", "PecheService", function()
	return require(script.services.PecheService)
end)
startFeature("cuisine", "RepasService", function()
	return require(script.services.RepasService)
end)
-- Attend le village posé dans Workspace.Carte ; sans NpcService, personne ne pourrait leur parler.
if wanted.NpcService then
	startFeature("lieuxVivants", "LieuxVivantsService", function()
		return require(script.services.LieuxVivantsService)
	end)
	startFeature("habitantsVal", "NpcValDAubeService", function()
		return require(script.services.NpcValDAubeService)
	end)
end
service("MapTeleportService", function()
	return require(script.services.MapTeleportService)
end)
service("RespawnService", function()
	return require(script.services.RespawnService)
end)
-- Ancien monde : seulement avec le profil `ancien`, jamais dans la place de la refonte.
if profile.oldWorld then
	launcher.run("AncienMonde", function()
		return require(script.AncienMonde)
	end)
end
service("ServerCategoryService", function()
	return require(script.services.ServerCategoryService)
end)

-- L'ouverture s'abonne à l'arrivée des profils : avant PlayerService. Sans profil de joueur, rien à jouer.
if wanted.ProgressionService then
	startFeature("ouverture", "OuvertureService", function()
		return require(script.services.OuvertureService)
	end)
end

if wanted.ProgressionService then
	startFeature("reglagesSauves", "ReglagesService", function()
		return require(script.services.ReglagesService)
	end)
end

-- 4. Profils des joueurs, en dernier : chaque service est déjà prêt à recevoir le premier arrivé. Un profil de
-- démarrage sans ProgressionService (la balade) ne lit et n'écrit aucune sauvegarde.
if wanted.ProgressionService then
	launcher.run("PlayerService", function()
		local PlayerService = require(script.services.PlayerService)
		PlayerService.onReady(function(player, data)
			print(string.format("[RobloxForge] %s prêt (niveau %d)", player.Name, data.level))
			launcher.each("assess", player, data)
			launcher.each("pushInitial", player)
		end)
		PlayerService.onLeaving(function(player)
			launcher.each("forget", player)
			launcher.each("playerLeft", player)
			RemoteService.forget(player)
		end)
		return PlayerService
	end)
else
	Players.PlayerRemoving:Connect(RemoteService.forget)
end

task.delay(SLOW_START_SECONDS, function()
	for _, name in launcher.named("en_cours") do
		warn("[RobloxForge] " .. name .. " : démarrage toujours en attente")
	end
end)
print(
	string.format(
		"[RobloxForge] profil « %s » : %d services démarrés, %d en erreur",
		ServerConfig.profile,
		#launcher.named("demarre"),
		#launcher.named("erreur")
	)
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
Players.PlayerAdded:Connect(streamAroundSpawn)
for _, existing in Players:GetPlayers() do
	streamAroundSpawn(existing)
end
