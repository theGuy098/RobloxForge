--!nocheck
-- TEST DE FUMÉE : à coller dans la barre de commande de Studio, en mode Édition (ou pendant un test Jeu).
--
-- Mode d'emploi :
--   1. Ouvrir le projet RobloxForge dans Studio, puis afficher la barre de commande (View → Command Bar).
--   2. Coller tout le contenu de ce fichier et valider (Entrée).
--   3. Lire la sortie : une ligne « ÉCHEC » par problème, puis le résumé « X modules chargés, Y échecs ».
--
-- Ce que fait le script :
--   - charge (require, sous pcall) chaque ModuleScript de ReplicatedStorage.Shared,
--     ServerScriptService.Server et StarterPlayer.StarterPlayerScripts.Client ;
--   - pour un module qui documente une fonction `validate()` sans argument (un commentaire
--     « -- validate() » dans sa source), appelle `validate()` sous pcall. Une liste renvoyée non vide
--     est comptée comme échec, chaque élément étant affiché. Les autres modules ne sont pas appelés ;
--   - n'appelle aucun `start()`, n'écrit dans aucun DataStore, ne modifie rien dans le jeu.
--
-- Limites à connaître :
--   - en mode Édition, un module client qui lit le joueur local au chargement échoue pour cette seule
--     raison ; le message d'erreur l'indique. Ce n'est pas un bug du module ;
--   - un module serveur qui touche un DataStore peut échouer hors d'un serveur de jeu, pour la même raison ;
--   - ce script ne remplace pas le lancement réel du jeu sur Studio (F5), qui reste à faire.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local StarterPlayer = game:GetService("StarterPlayer")

local PREFIX = "[RobloxForge] smoke : "
-- Motif d'un commentaire qui documente l'appel sans argument : « -- validate() ».
local VALIDATE_DOC = "%-%-%s*validate%(%)"

local roots = {
	{ label = "ReplicatedStorage.Shared", instance = ReplicatedStorage:FindFirstChild("Shared") },
	{
		label = "ServerScriptService.Server",
		instance = ServerScriptService:FindFirstChild("Server"),
	},
	{
		label = "StarterPlayer.StarterPlayerScripts.Client",
		instance = StarterPlayer:FindFirstChild("StarterPlayerScripts")
			and StarterPlayer.StarterPlayerScripts:FindFirstChild("Client"),
	},
}

local loaded = 0
local failed = 0
local validated = 0
local failures: { string } = {}

-- Vrai si la source du module contient la ligne de documentation de `validate()`. La source peut être
-- illisible selon les droits de la barre de commande : dans ce cas, on n'appelle rien.
local function documentsValidate(module: ModuleScript): boolean
	local ok, source = pcall(function()
		return module.Source
	end)
	return ok and type(source) == "string" and string.find(source, VALIDATE_DOC) ~= nil
end

local function record(message: string)
	failed += 1
	table.insert(failures, message)
end

for _, root in roots do
	if root.instance == nil then
		record(root.label .. " : dossier introuvable")
	else
		for _, descendant in root.instance:GetDescendants() do
			-- Seuls les ModuleScript comptent ; le script de démarrage init n'est jamais chargé ici.
			if descendant:IsA("ModuleScript") and descendant.Name ~= "init" then
				local name = descendant:GetFullName()
				local ok, result = pcall(require, descendant)
				if not ok then
					record(name .. " : " .. tostring(result))
				else
					loaded += 1
					if
						type(result) == "table"
						and type(result.validate) == "function"
						and documentsValidate(descendant)
					then
						validated += 1
						local okValidate, issues = pcall(result.validate)
						if not okValidate then
							record(name .. " : validate() a échoué : " .. tostring(issues))
						elseif type(issues) == "table" then
							for _, issue in issues do
								record(name .. " : validate() : " .. tostring(issue))
							end
						end
					end
				end
			end
		end
	end
end

-- Drapeaux actifs : pour chacun, on vérifie que ses services et contrôleurs se chargent, sans rien démarrer.
-- Chaque entrée donne le dossier de départ (server, client ou shared) puis le chemin jusqu'au ModuleScript.
-- Un drapeau absent de cette table, mais actif, est signalé : il faut déclarer son module ici.
local FEATURE_MODULES = {
	cliffWalls = { { "server", "services", "CliffWallService" } },
	caveAmbience = { { "client", "controllers", "CaveAmbienceController" } },
	music = { { "client", "controllers", "MusicController" } },
	dayNightWeather = { { "client", "controllers", "AtmosphereController" } },
	audioMix = { { "client", "controllers", "AudioMixController" } },
	bossTelegraph = {
		{ "server", "services", "BossPhaseService" },
		{ "client", "controllers", "BossTelegraphController" },
	},
	settingsScreen = { { "client", "ui", "SettingsScreen" } },
	loadingScreen = { { "client", "ui", "LoadingScreenView" } },
	dialogue = {
		{ "server", "services", "DialogueService" },
		{ "client", "controllers", "DialogueController" },
	},
	monetisation = { { "server", "services", "PurchaseService" } },
	quests = {
		{ "server", "services", "QuestService" },
		{ "client", "controllers", "QuestController" },
	},
	rewards = {
		{ "server", "services", "RewardService" },
		{ "client", "controllers", "RewardController" },
	},
	cinematics = {
		{ "server", "services", "CinematicService" },
		{ "client", "controllers", "CinematicController" },
	},
	social = {
		{ "server", "services", "PartyService" },
		{ "server", "services", "ChatService" },
		{ "client", "controllers", "SocialController" },
	},
}

-- Suit un chemin de noms à partir d'un dossier ; renvoie nil dès qu'un maillon manque.
local function findPath(start: Instance?, path: { string }): Instance?
	local node = start
	for _, childName in path do
		if node == nil then
			return nil
		end
		node = node:FindFirstChild(childName)
	end
	return node
end

local featureRoots = {
	server = ServerScriptService:FindFirstChild("Server"),
	client = StarterPlayer:FindFirstChild("StarterPlayerScripts")
		and StarterPlayer.StarterPlayerScripts:FindFirstChild("Client"),
	shared = ReplicatedStorage:FindFirstChild("Shared"),
}

local flagsActive = 0
local flagModulesChecked = 0
local configModule = findPath(featureRoots.shared, { "data", "ServerConfig" })
local okConfig, ServerConfigModule = pcall(function()
	return if configModule then require(configModule :: any) else nil
end)

if
	not okConfig
	or type(ServerConfigModule) ~= "table"
	or type(ServerConfigModule.features) ~= "table"
then
	record("ServerConfig.features : configuration illisible, drapeaux non vérifiés")
else
	local flagNames = {}
	for flagName in ServerConfigModule.features do
		table.insert(flagNames, flagName)
	end
	table.sort(flagNames)
	for _, flagName in flagNames do
		if ServerConfigModule.features[flagName] == true then
			flagsActive += 1
			local entries = FEATURE_MODULES[flagName]
			if entries == nil then
				record(
					"drapeau « "
						.. flagName
						.. " » actif sans module déclaré dans smoke_test.luau"
				)
			else
				for _, entry in entries do
					-- Le premier élément est le dossier de départ ; le reste est le chemin. La table déclarée
					-- n'est pas modifiée, pour que le script reste relançable dans la même session.
					local rootName = entry[1]
					local path = table.move(entry, 2, #entry, 1, {})
					local moduleInstance = findPath(featureRoots[rootName], path)
					local label = "drapeau « "
						.. flagName
						.. " » : "
						.. rootName
						.. "."
						.. table.concat(path, ".")
					if moduleInstance == nil or not moduleInstance:IsA("ModuleScript") then
						record(label .. " : module introuvable")
					else
						flagModulesChecked += 1
						local okFeature, featureError = pcall(require, moduleInstance)
						if not okFeature then
							record(label .. " : " .. tostring(featureError))
						end
					end
				end
			end
		end
	end
end

for _, message in failures do
	warn(PREFIX .. "ÉCHEC  " .. message)
end
print(
	string.format(
		"%sDrapeaux actifs : %d, modules de drapeaux vérifiés : %d",
		PREFIX,
		flagsActive,
		flagModulesChecked
	)
)
print(
	string.format(
		"%s%d modules chargés, %d échecs (%d validate() appelés)",
		PREFIX,
		loaded,
		failed,
		validated
	)
)
