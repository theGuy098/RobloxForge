--!strict
-- Point d'entrée client : état du joueur, interface (carte, menu, pages) et contrôle du combat.

local CombatController = require(script.controllers.combat.CombatController)
local NpcMarcheController = require(script.controllers.NpcMarcheController)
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

task.spawn(function()
	-- Diagnostic en premier : il capte les erreurs des autres contrôleurs (surcouche masquée par défaut :
	-- 4 appuis dans le coin supérieur gauche, ou F9 sur PC). Ne doit jamais empêcher le démarrage.
	pcall(DiagnosticController.start)
	pcall(LanguageController.start)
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
	local qualityOk, qualityError = pcall(QualityController.start)
	if not qualityOk then
		warn("[RobloxForge] QualityController : " .. tostring(qualityError))
	end
	pcall(DiagnosticOverlay.start)
	-- Fonctions récentes activables dans ServerConfig.features (chargées en protégé).
	local features = require(game:GetService("ReplicatedStorage").Shared.data.ServerConfig).features
	local function startOptional(flag: string, path: string, loader: () -> any)
		if not features[flag] then
			return
		end
		local loaded, result = pcall(function()
			return loader().start()
		end)
		if not loaded then
			warn("[RobloxForge] " .. path .. " : " .. tostring(result))
		end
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
	startOptional("quests", "QuestController", function()
		return require(script.controllers.QuestController)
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
	State.start()
	Hud.start()
	LootToast.start()
	StatusBar.start()
	ZoneTitle.start()
	BossBar.start()
	ChestController.start()
	Minimap.start()
	DialoguePanel.start()
	CombatController.start()
	CombatHud.start()
	VfxController.start()
	MonsterVisuals.start()
	SkillBar.start()
	ArmorSkillBar.start()
	NpcMarcheController.start()
	NpcVoiceController.start()
	SfxController.start()
	MapAnimController.start()
	FinisherPlayer.start()
	LightQualityController.start()
	MouseLockController.start()
	MovementController.start()
	MainMenu.show(function()
		-- Première arrivée : cinématique du slime, puis on note qu'elle a été vue.
		if State.player ~= nil and State.player.introSeen == false then
			task.delay(1.5, function()
				Cinematic.play(function()
					RemoteClient.fire("IntroSeen")
				end)
			end)
		end
	end)
end)
