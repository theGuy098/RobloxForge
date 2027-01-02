--!strict
-- Point d'entrée client. Le profil de démarrage (ServerConfig.profiles) dit quoi lancer ; chaque module part dans son
-- propre fil, protégé : absent, en panne ou en attente d'un remote, il ne retient pas les autres.
--   startOptional(drapeau, nom, chargeur) : démarre si le drapeau est allumé ;
--   controller(nom, chargeur) : démarre si le profil cite ce nom dans `controllers`.
-- Les `require` restent DANS les chargeurs : un module que le profil n'utilise pas peut manquer dans la place.
-- tools/demarrage/manifeste.luau lit ces blocs pour savoir quels modules envoyer.

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local ServerConfig = require(Shared.data.ServerConfig)
local Demarrage = require(Shared.logic.Demarrage)

-- Attente maximale, après « Jouer », de la fin des démarrages et du profil du joueur (secondes).
local START_WAIT_SECONDS = 12

local profile = ServerConfig.profiles[ServerConfig.profile]
-- Feuilles et écorce d'abord : tant que ces images manquent, chaque carte de feuilles s'affiche pleine et l'arbre
-- ressemble à une boule (vu par le créateur sur téléphone).
task.spawn(function()
	game:GetService("ContentProvider"):PreloadAsync({
		"rbxassetid://135679401955712",
		"rbxassetid://76677331821771",
		"rbxassetid://122044125330147",
		"rbxassetid://120981039626918",
	})
end)
if profile.cycleSeconds ~= nil then
	local clock = require(Shared.logic.DayNight).DEFAULT_CONFIG
	clock.cycleSeconds = profile.cycleSeconds
	clock.daySeconds, clock.dayFrom, clock.dayTo =
		profile.daySeconds, profile.dayFrom, profile.dayTo
end
local wanted = Demarrage.set(profile.controllers)
local launcher = Demarrage.new({
	spawn = task.spawn :: any,
	log = function(message: string)
		warn("[RobloxForge] " .. message)
	end,
})

-- Un module par image : l'écran reste fluide sur téléphone pendant le démarrage.
local function startOptional(flag: string, name: string, loader: () -> any)
	if ServerConfig.features[flag] then
		task.wait()
		launcher.run(name, loader)
	end
end

local function controller(name: string, loader: () -> any)
	if wanted[name] then
		task.wait()
		launcher.run(name, loader)
	end
end

-- Menu d'arrivée, puis l'ancienne scène du slime si le profil la garde.
local function showMenu(finished: () -> boolean)
	local MainMenu = require(script.ui.MainMenu)
	MainMenu.show(function()
		if not profile.slimeIntro or ServerConfig.features.ouverture then
			return
		end
		task.spawn(function()
			local State = require(script.controllers.State)
			local Cinematic = require(script.ui.Cinematic)
			-- Le joueur peut cliquer avant la fin des démarrages, ou avant l'arrivée de son profil : on attend les
			-- deux, mais jamais sans limite.
			local deadline = os.clock() + START_WAIT_SECONDS
			while (not finished() or State.player == nil) and os.clock() < deadline do
				task.wait()
			end
			-- Première arrivée : cinématique du slime, puis on note qu'elle a été vue.
			if State.player ~= nil and State.player.introSeen == false then
				task.delay(1.5, function()
					Cinematic.play(function()
						require(script.controllers.RemoteClient).fire("IntroSeen")
					end)
				end)
			else
				-- Cinématique déjà vue (ou profil absent) : le slime d'accueil ne reste pas en ville.
				Cinematic.dismissSlime()
			end
		end)
	end)
end

task.spawn(function()
	-- 1. Diagnostic en premier : il capte les erreurs des autres (surcouche masquée par défaut : 4 appuis dans le
	-- coin supérieur gauche, ou F9 sur PC). Puis la langue, avant tout texte affiché, et la qualité.
	launcher.run("DiagnosticController", function()
		return require(script.controllers.DiagnosticController)
	end)
	launcher.run("LanguageController", function()
		return require(script.controllers.LanguageController)
	end)
	launcher.run("QualityController", function()
		return require(script.controllers.QualityController)
	end)
	launcher.run("DiagnosticOverlay", function()
		return require(script.ui.DiagnosticOverlay)
	end)

	-- 2. Le strict nécessaire au menu, puis le menu : c'est la première chose que voit le joueur.
	controller("State", function()
		return require(script.controllers.State)
	end)
	controller("Hud", function()
		return require(script.ui.Hud)
	end)
	local startupDone = false
	if profile.menu then
		launcher.run("MainMenu", function()
			return {
				start = function()
					showMenu(function(): boolean
						return startupDone
					end)
				end,
			}
		end)
	end

	-- 3. Le jeu, derrière le menu. L'ordre compte : combat et interface d'abord, ambiance ensuite.
	controller("LootToast", function()
		return require(script.ui.LootToast)
	end)
	controller("StatusBar", function()
		return require(script.ui.StatusBar)
	end)
	controller("ZoneTitle", function()
		return require(script.ui.ZoneTitle)
	end)
	controller("BossBar", function()
		return require(script.ui.BossBar)
	end)
	controller("ChestController", function()
		return require(script.controllers.ChestController)
	end)
	controller("Minimap", function()
		return require(script.ui.Minimap)
	end)
	controller("DialoguePanel", function()
		return require(script.ui.DialoguePanel)
	end)
	controller("CombatController", function()
		return require(script.controllers.combat.CombatController)
	end)
	controller("CombatHud", function()
		return require(script.ui.CombatHud)
	end)
	controller("VfxController", function()
		return require(script.controllers.VfxController)
	end)
	controller("MonsterVisuals", function()
		return require(script.controllers.MonsterVisuals)
	end)
	controller("SkillBar", function()
		return require(script.ui.SkillBar)
	end)
	controller("ArmorSkillBar", function()
		return require(script.ui.ArmorSkillBar)
	end)
	controller("NpcMarcheController", function()
		return require(script.controllers.NpcMarcheController)
	end)
	controller("NpcDetailController", function()
		return require(script.controllers.NpcDetailController)
	end)
	controller("NpcVoiceController", function()
		return require(script.controllers.NpcVoiceController)
	end)
	controller("SfxController", function()
		return require(script.controllers.SfxController)
	end)
	controller("MapAnimController", function()
		return require(script.controllers.MapAnimController)
	end)
	controller("AmbientParticlesController", function()
		return require(script.controllers.AmbientParticlesController)
	end)
	controller("PlayerMomentsController", function()
		return require(script.controllers.PlayerMomentsController)
	end)
	controller("FinisherPlayer", function()
		return require(script.controllers.FinisherPlayer)
	end)
	controller("LightQualityController", function()
		return require(script.controllers.LightQualityController)
	end)
	controller("MouseLockController", function()
		return require(script.controllers.MouseLockController)
	end)
	controller("MovementController", function()
		return require(script.controllers.MovementController)
	end)
	controller("ExplorationController", function()
		return require(script.controllers.ExplorationController)
	end)
	controller("CarteController", function()
		return require(script.controllers.CarteController)
	end)

	-- 4. Fonctions à drapeau.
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
	-- Mène aussi les lueurs de forêt (ForestGlowsController).
	startOptional("lightShafts", "LightShaftsController", function()
		return require(script.controllers.LightShaftsController)
	end)
	startOptional("audioBalade", "AudioBaladeController", function()
		return require(script.controllers.AudioBaladeController)
	end)
	startOptional("water", "EauController", function()
		return require(script.controllers.EauController)
	end)
	startOptional("audioMix", "AudioMixController", function()
		return require(script.controllers.AudioMixController)
	end)
	startOptional("nomsAnglais", "NomsController", function()
		return require(script.controllers.NomsController)
	end)
	startOptional("reglagesSauves", "SettingsScreen", function()
		return require(script.ui.SettingsScreen)
	end)
	startOptional("dungeons", "DungeonController", function()
		return require(script.controllers.DungeonController)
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
	startOptional("presenceRecit", "PresenceRecitController", function()
		return require(script.controllers.PresenceRecitController)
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
	startOptional("ecranMort", "EcranMortController", function()
		return require(script.controllers.EcranMortController)
	end)
	startOptional("barresVivantes", "BarresVivantesController", function()
		return require(script.controllers.BarresVivantesController)
	end)
	startOptional("retoursCombat", "RetoursCombatController", function()
		return require(script.controllers.RetoursCombatController)
	end)
	startOptional("forgeGestes", "ForgeController", function()
		return require(script.controllers.ForgeController)
	end)
	startOptional("recolte", "RecolteController", function()
		return require(script.controllers.RecolteController)
	end)
	-- Le même contrôleur sert à la récolte et à la pêche : un seul démarrage.
	if not ServerConfig.features.recolte then
		startOptional("peche", "RecolteController", function()
			return require(script.controllers.RecolteController)
		end)
	end
	startOptional("fauneAmbiance", "FauneAmbianceController", function()
		return require(script.controllers.FauneAmbianceController)
	end)
	startOptional("pvp", "PvpController", function()
		return require(script.controllers.PvpController)
	end)
	startOptional("crime", "CrimeController", function()
		return require(script.controllers.CrimeController)
	end)
	startOptional("interfaceGestures", "InterfaceGestures", function()
		return require(script.controllers.InterfaceGestures)
	end)
	startOptional("emotes", "EmoteController", function()
		return require(script.controllers.EmoteController)
	end)
	startOptional("gestesVie", "GesteVieController", function()
		return require(script.controllers.GesteVieController)
	end)
	startOptional("animMetiers", "GestesMetiers", function()
		return require(script.controllers.GestesMetiers)
	end)
	startOptional("voyage", "VoyageController", function()
		require(script.ui.CarteTrajet)
		return require(script.controllers.VoyageController)
	end)
	startOptional("lieuxVivants", "LieuxVivantsController", function()
		return require(script.controllers.LieuxVivantsController)
	end)
	startOptional("ressentiCombat", "RessentiCombatController", function()
		return require(script.controllers.RessentiCombatController)
	end)
	startOptional("villesLointaines", "VilleLodController", function()
		return require(script.controllers.VilleLodController)
	end)
	startOptional("sonVivant", "SonVivantController", function()
		return require(script.controllers.SonVivantController)
	end)
	startOptional("confortLecture", "ConfortLecture", function()
		return require(script.ui.ConfortLecture)
	end)
	startOptional("premiersPas", "TutorialHint", function()
		return require(script.ui.TutorialHint)
	end)
	startOptional("hazards", "HazardController", function()
		return require(script.controllers.HazardController)
	end)
	startOptional("rifts", "RiftController", function()
		return require(script.controllers.RiftController)
	end)
	startOptional("keyBindings", "KeyBindController", function()
		return require(script.controllers.KeyBindController)
	end)
	startOptional("quests", "QuestController", function()
		return require(script.controllers.QuestController)
	end)
	startOptional("quetesRares", "QueteRareController", function()
		return require(script.controllers.QueteRareController)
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
	startOptional("horizon", "HorizonController", function()
		return require(script.controllers.HorizonController)
	end)
	startOptional("social", "SocialController", function()
		return require(script.controllers.SocialController)
	end)
	startOptional("trade", "TradeController", function()
		return require(script.controllers.TradeController)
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
	if ServerConfig.features.worldState then
		startOptional("chantiers", "ChantierController", function()
			return require(script.controllers.ChantierController)
		end)
		startOptional("cityAttacks", "AssautBanniere", function()
			return require(script.ui.AssautBanniere)
		end)
	end
	-- Attend seul la fermeture du menu ; démarre aussi le ciel fendu (CielFenduController).
	startOptional("ouverture", "OuvertureController", function()
		return require(script.controllers.OuvertureController)
	end)
	startupDone = true
	print(
		string.format(
			"[RobloxForge] profil « %s » : %d modules démarrés, %d en erreur",
			ServerConfig.profile,
			#launcher.named("demarre"),
			#launcher.named("erreur")
		)
	)
end)
