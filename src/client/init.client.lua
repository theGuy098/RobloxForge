--!strict
-- Point d'entrée client : état du joueur, interface (carte, menu, pages) et contrôle du combat.

local CombatController = require(script.controllers.combat.CombatController)
local NpcMarcheController = require(script.controllers.NpcMarcheController)
local NpcDetailController = require(script.controllers.NpcDetailController)
local NpcVoiceController = require(script.controllers.NpcVoiceController)
local Cinematic = require(script.ui.Cinematic)
local RemoteClient = require(script.controllers.RemoteClient)
local State = require(script.controllers.State)
local VfxController = require(script.controllers.VfxController)
local SkillBar = require(script.ui.SkillBar)
local DialoguePanel = require(script.ui.DialoguePanel)
local Hud = require(script.ui.Hud)
local Minimap = require(script.ui.Minimap)
local CombatHud = require(script.ui.CombatHud)
local MainMenu = require(script.ui.MainMenu)
local SfxController = require(script.controllers.SfxController)
local MapAnimController = require(script.controllers.MapAnimController)
local AmbientParticlesController = require(script.controllers.AmbientParticlesController)
local PlayerMomentsController = require(script.controllers.PlayerMomentsController)
local FinisherPlayer = require(script.controllers.FinisherPlayer)
local LightQualityController = require(script.controllers.LightQualityController)
local QualityController = require(script.controllers.QualityController)
local DiagnosticController = require(script.controllers.DiagnosticController)
local DiagnosticOverlay = require(script.ui.DiagnosticOverlay)
local LanguageController = require(script.controllers.LanguageController)
local MouseLockController = require(script.controllers.MouseLockController)
local MovementController = require(script.controllers.MovementController)
local MonsterVisuals = require(script.controllers.MonsterVisuals)
local LootToast = require(script.ui.LootToast)
local StatusBar = require(script.ui.StatusBar)
local ZoneTitle = require(script.ui.ZoneTitle)
local BossBar = require(script.ui.BossBar)
local ArmorSkillBar = require(script.ui.ArmorSkillBar)
local ChestController = require(script.controllers.ChestController)

-- Attente maximale, après « Jouer », de la fin des démarrages et du profil du joueur (secondes).
local START_WAIT_SECONDS = 12

task.spawn(function()
	-- Diagnostic en premier : il capte les erreurs des autres contrôleurs (surcouche masquée par défaut :
	-- 4 appuis dans le coin supérieur gauche, ou F9 sur PC). Ne doit jamais empêcher le démarrage.
	pcall(DiagnosticController.start)
	pcall(LanguageController.start)
	-- Démarre un module sans jamais bloquer les suivants : une erreur est signalée, le reste continue.
	local function safeStart(name: string, start: () -> ())
		local started, result = pcall(start :: any)
		if not started then
			warn("[RobloxForge] " .. name .. " : " .. tostring(result))
		end
	end

	safeStart("QualityController", QualityController.start)
	pcall(DiagnosticOverlay.start)
	-- 1. Le strict nécessaire au menu, puis le menu : c'est la première chose que voit le joueur.
	-- Dans son propre fil : l'écoute d'un remote absent peut attendre 30 s, le menu ne doit pas en dépendre.
	task.spawn(safeStart, "State", State.start)
	safeStart("Hud", Hud.start)
	local startupDone = false
	safeStart("MainMenu", function()
		MainMenu.show(function()
			task.spawn(function()
				-- Le joueur peut cliquer avant la fin des démarrages ci-dessous, ou avant l'arrivée de son profil :
				-- on attend les deux, mais jamais sans limite.
				local deadline = os.clock() + START_WAIT_SECONDS
				while (not startupDone or State.player == nil) and os.clock() < deadline do
					task.wait()
				end
				-- Première arrivée : cinématique du slime, puis on note qu'elle a été vue.
				if State.player ~= nil and State.player.introSeen == false then
					task.delay(1.5, function()
						Cinematic.play(function()
							RemoteClient.fire("IntroSeen")
						end)
					end)
				else
					-- Cinématique déjà vue (ou profil absent) : le slime d'accueil ne reste pas en ville.
					Cinematic.dismissSlime()
				end
			end)
		end)
	end)

	-- Simple message de diagnostic : l'aller-retour réseau ne doit rien retarder.
	task.spawn(function()
		local ok, info = RemoteClient.invoke("GetServerInfo")
		if ok then
			print(
				string.format(
					"[RobloxForge] connecté : %d/%d joueurs sur ce serveur",
					info.players,
					info.maxPlayers
				)
			)
		else
			warn("[RobloxForge] le serveur n'a pas répondu à GetServerInfo")
		end
	end)

	-- 2. Le jeu, derrière le menu : un module par image, pour que le menu reste fluide sur téléphone.
	-- L'ordre compte : combat et interface d'abord, ambiance ensuite.
	local coreStarts: { { name: string, run: () -> () } } = {
		{ name = "LootToast", run = LootToast.start },
		{ name = "StatusBar", run = StatusBar.start },
		{ name = "ZoneTitle", run = ZoneTitle.start },
		{ name = "BossBar", run = BossBar.start },
		{ name = "ChestController", run = ChestController.start },
		{ name = "Minimap", run = Minimap.start },
		{ name = "DialoguePanel", run = DialoguePanel.start },
		{ name = "CombatController", run = CombatController.start },
		{ name = "CombatHud", run = CombatHud.start },
		{ name = "VfxController", run = VfxController.start },
		{ name = "MonsterVisuals", run = MonsterVisuals.start },
		{ name = "SkillBar", run = SkillBar.start },
		{ name = "ArmorSkillBar", run = ArmorSkillBar.start },
		{ name = "NpcMarcheController", run = NpcMarcheController.start },
		{ name = "NpcDetailController", run = NpcDetailController.start },
		{ name = "NpcVoiceController", run = NpcVoiceController.start },
		{ name = "SfxController", run = SfxController.start },
		{ name = "MapAnimController", run = MapAnimController.start },
		{ name = "AmbientParticlesController", run = AmbientParticlesController.start },
		{ name = "PlayerMomentsController", run = PlayerMomentsController.start },
		{ name = "FinisherPlayer", run = FinisherPlayer.start },
		{ name = "LightQualityController", run = LightQualityController.start },
		{ name = "MouseLockController", run = MouseLockController.start },
		{ name = "MovementController", run = MovementController.start },
	}
	for _, entry in coreStarts do
		task.wait()
		-- Un fil par module : celui qui attend un remote ne retient pas les suivants.
		task.spawn(safeStart, entry.name, entry.run)
	end

	-- 3. Fonctions récentes activables dans ServerConfig.features (chargées en protégé).
	local features = require(game:GetService("ReplicatedStorage").Shared.data.ServerConfig).features
	local function startOptional(flag: string, path: string, loader: () -> any)
		if not features[flag] then
			return
		end
		task.wait()
		safeStart(path, function()
			loader().start()
		end)
	end
	startOptional("caveAmbience", "CaveAmbienceController", function()
		return require(script.controllers.CaveAmbienceController)
	end)
	startOptional("music", "MusicController", function()
		return require(script.controllers.MusicController)
	end)
	startOptional("dayNightWeather", "AtmosphereController", function()
		return require(script.controllers.AtmosphereController)
	end)
	-- Fenêtres et lanternes du soir : suivent l'heure du même cycle.
	startOptional("dayNightWeather", "NightLightsController", function()
		return require(script.controllers.NightLightsController)
	end)
	startOptional("audioMix", "AudioMixController", function()
		return require(script.controllers.AudioMixController)
	end)
	startOptional("bossTelegraph", "BossTelegraphController", function()
		return require(script.controllers.BossTelegraphController)
	end)
	startOptional("loadingScreen", "LoadingScreenView", function()
		return require(script.ui.LoadingScreenView)
	end)
	startOptional("dialogue", "DialogueController", function()
		return require(script.controllers.DialogueController)
	end)
	startOptional("footsteps", "FootstepController", function()
		return require(script.controllers.FootstepController)
	end)
	startOptional("preload", "PreloadController", function()
		return require(script.controllers.PreloadController)
	end)
	startOptional("mounts", "MountController", function()
		return require(script.controllers.MountController)
	end)
	startOptional("house", "HouseController", function()
		return require(script.controllers.HouseController)
	end)
	startOptional("training", "TrainingController", function()
		return require(script.controllers.TrainingController)
	end)
	startOptional("leaderboards", "LeaderboardController", function()
		return require(script.controllers.LeaderboardController)
	end)
	startOptional("death", "DeathController", function()
		return require(script.controllers.DeathController)
	end)
	startOptional("interfaceGestures", "InterfaceGestures", function()
		return require(script.controllers.InterfaceGestures)
	end)
	startOptional("emotes", "EmoteController", function()
		return require(script.controllers.EmoteController)
	end)
	startOptional("hazards", "HazardController", function()
		return require(script.controllers.HazardController)
	end)
	startOptional("keyBindings", "KeyBindController", function()
		return require(script.controllers.KeyBindController)
	end)
	startOptional("quests", "QuestController", function()
		return require(script.controllers.QuestController)
	end)
	-- Lit QuestController.getState : sans le drapeau `quests`, le bandeau reste masqué.
	startOptional("tutorialHints", "TutorialHint", function()
		return require(script.ui.TutorialHint)
	end)
	startOptional("guide", "GuideHud", function()
		return require(script.ui.GuideHud)
	end)
	startOptional("rewards", "RewardController", function()
		return require(script.controllers.RewardController)
	end)
	startOptional("cinematics", "CinematicController", function()
		return require(script.controllers.CinematicController)
	end)
	startOptional("social", "SocialController", function()
		return require(script.controllers.SocialController)
	end)
	startOptional("liveOps", "LiveOpsController", function()
		return require(script.controllers.LiveOpsController)
	end)
	-- Le contrôleur doit démarrer avant le bandeau : celui-ci s'abonne à ses changements.
	startOptional("worldEvents", "WorldEventController", function()
		return require(script.controllers.WorldEventController)
	end)
	startOptional("worldEvents", "WorldEventBanner", function()
		return require(script.ui.WorldEventBanner)
	end)
	startupDone = true
end)
