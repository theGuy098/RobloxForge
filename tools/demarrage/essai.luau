--!nocheck
-- Démarre pour de vrai init.server puis init.client, avec un Roblox simulé (tools/interface/faux_roblox.luau, lu sans
-- être modifié), et seulement les modules que le manifeste enverrait. Les deux mondes se parlent par les remotes.
-- `Essai.lance("balade")` renvoie { problemes, serveur, client, charges } ; aucun problème = tout a démarré.
-- Limite : pas de physique, de terrain, de réseau ni de modèles. Ce qui dépend d'eux se vérifie dans Studio.
local luau = require("@lune/luau")

local Faux = require("../interface/faux_roblox")
local Manifeste = require("./manifeste")

local Essai = {}

local ECRAN = {
	width = 844,
	height = 390,
	touch = true,
	insets = { top = 58, bottom = 21, left = 47, right = 47 },
}
-- Durées simulées (secondes) : le client attend un remote absent jusqu'à 30 s, il faut donc aller au-delà.
local SECONDES_SERVEUR = 25
local SECONDES_CLIENT = 34

local function rien() end

-- Propriétés réelles de Roblox que la base de Lune ne connaît pas (sinon l'essai signalerait des fautes qui n'en sont
-- pas). Une propriété absente d'ici ET de Roblox reste donc une erreur : vérifier dans Studio avant d'en ajouter.
local function valeursManquantes(env, classe)
	local V, C = env.Vector3, env.CFrame
	if classe == "Part" or classe == "MeshPart" or classe == "SpawnLocation" then
		return { Position = V.zero, CFrame = C.new(), AssemblyLinearVelocity = V.zero }
	elseif classe == "Humanoid" then
		return { CameraOffset = V.zero, MoveDirection = V.zero, AutoRotate = true }
	elseif classe == "Atmosphere" then
		return { StartDistance = 0 }
	elseif classe == "AudioPlayer" then
		return { IsPlaying = false, TimeLength = 1, TimePosition = 0, IsReady = true }
	elseif classe == "Attachment" then
		return { WorldPosition = V.zero, WorldCFrame = C.new() }
	end
	return nil
end

local function completer(env, instance)
	local valeurs = valeursManquantes(env, instance.ClassName)
	for cle, valeur in valeurs or {} do
		if not pcall(function()
			assert(instance[cle] ~= nil)
		end) then
			instance[cle] = valeur
		end
	end
	return instance
end

-- Ne garde dans ReplicatedStorage.Shared et Client que les modules envoyés.
local function elaguer(racine, dossier, envoyes)
	local function visiter(instance, chemin)
		local garde = false
		for _, enfant in instance:GetChildren() do
			if visiter(enfant, chemin .. "/" .. enfant.Name) then
				garde = true
			else
				enfant:Destroy()
			end
		end
		return garde or envoyes[chemin .. ".lua"] or envoyes[chemin .. "/init.lua"]
	end
	visiter(racine, dossier)
end

-- Note chaque module partagé chargé, chaque texte absent et chaque module chargé hors du manifeste.
local function surveiller(monde, cote, envoyes, resultat)
	monde.retouches = setmetatable({}, {
		__index = function(_, chemin)
			return function(module)
				resultat.charges[chemin] = true
				if not envoyes[chemin] then
					resultat.ajoute(cote, "module chargé mais jamais envoyé : " .. chemin)
				end
				if chemin == "src/shared/data/Strings.lua" then
					local get = module.get
					module.get = function(cle, ...)
						local texte = get(cle, ...)
						if texte == cle and string.match(cle, "^%l[%w_]+_[%w_]+$") then
							resultat.ajoute(cote, "texte absent : " .. cle)
						end
						return texte
					end
				end
			end
		end,
	})
end

-- Deux abonnements de la même ligne de code au même signal : le module a démarré deux fois.
local function surveillerSignal(signal, nom, cote, resultat)
	local vus, connecter = {}, signal.Connect
	signal.Connect = function(soi, rappel)
		local source, ligne = debug.info(rappel, "sl")
		local cle = `{source}:{ligne}`
		if vus[cle] then
			resultat.ajoute(cote, `double abonnement à {nom} par {cle}`)
		end
		vus[cle] = true
		return connecter(soi, rappel)
	end
end

local function fauxProfileStore(monde)
	local signaux = monde.env.game:GetService("CollectionService")
	local magasin = {}
	function magasin:StartSessionAsync()
		return {
			Data = table.clone(self.modele),
			LastSavedData = {},
			OnSessionEnd = signaux:GetInstanceAddedSignal("fin"),
			OnAfterSave = signaux:GetInstanceAddedSignal("sauve"),
			AddUserId = rien,
			EndSession = rien,
			Save = rien,
			IsActive = function()
				return true
			end,
		}
	end
	return {
		New = function(nom, modele)
			local vrai = setmetatable({ nom = nom, modele = modele }, { __index = magasin })
			vrai.Mock = vrai
			return vrai
		end,
	}
end

local function serveur(profil, envoyes, resultat)
	local monde = Faux.monde(ECRAN)
	local env, jeu = monde.env, monde.env.game
	local replicated = jeu:GetService("ReplicatedStorage")
	replicated.Shared:SetAttribute("Profil", profil)
	elaguer(replicated.Shared, "src/shared", envoyes)
	replicated:FindFirstChild("Remotes"):Destroy()
	surveiller(monde, "serveur", envoyes, resultat)
	jeu.PlaceId = 137621574860810
	jeu.JobId = "essai"
	jeu.BindToClose = rien
	jeu.CreatorType = env.Enum.CreatorType.User
	jeu.CreatorId = 0
	rawset(env.Enum.KeyCode, "FromName", function(touches, nom)
		return touches[nom]
	end)
	local run = jeu:GetService("RunService")
	run.IsServer = function()
		return true
	end
	run.IsClient = function()
		return false
	end
	jeu:GetService("Workspace").GetPartBoundsInRadius = function()
		return {}
	end
	jeu:GetService("Workspace").GetServerTimeNow = function()
		return 1798000000 + monde.horloge
	end

	-- La carte posée dans la place : certains services l'attendent avant de démarrer.
	local carte, village = env.Instance.new("Folder"), env.Instance.new("Folder")
	carte.Name, village.Name = "Carte", "ValDAube"
	village.Parent = carte
	carte.Parent = jeu:GetService("Workspace")

	-- Un corps R15 réduit à sa racine et à son Humanoid : de quoi habiller et poser un habitant.
	jeu:GetService("Players").CreateHumanoidModelFromDescription = function()
		local corps, racine = env.Instance.new("Model"), env.Instance.new("Part")
		racine.Name = "HumanoidRootPart"
		racine.Parent = corps
		env.Instance.new("Humanoid").Parent = corps
		corps.PrimaryPart = racine
		return corps
	end

	-- Remotes créés par RemoteService : la file vers le client et l'évènement reçu du client.
	local creer = env.Instance.new
	local collection = jeu:GetService("CollectionService")
	resultat.versClient, resultat.remotes = {}, {}
	env.Instance = {
		new = function(classe, dans)
			local instance = completer(env, creer(classe, nil))
			if classe == "RemoteEvent" then
				instance.OnServerEvent = collection:GetInstanceAddedSignal("remote")
				instance.FireClient = function(soi, _, ...)
					table.insert(resultat.versClient, table.pack(soi.Name, ...))
				end
				instance.FireAllClients = function(soi, ...)
					table.insert(resultat.versClient, table.pack(soi.Name, ...))
				end
			end
			if dans then
				instance.Parent = dans
			end
			return instance
		end,
	}

	-- L'arbre du serveur, chargé ici : faux_roblox ne monte que `shared` et `client`.
	local racine = creer("Folder")
	racine.Name = "Server"
	racine.Parent = jeu:GetService("ServerScriptService")
	local paquets = creer("Folder")
	paquets.Name = "ServerPackages"
	paquets.Parent = racine.Parent
	local profileStore = creer("ModuleScript")
	profileStore.Name = "ProfileStore"
	profileStore.Parent = paquets
	local chemins, charges = {}, { [profileStore] = { valeur = fauxProfileStore(monde) } }
	for chemin in envoyes do
		local reste = string.match(chemin, "^src/server/(.+)%.lua$")
		if reste and reste ~= "init.server" then
			local ici, morceaux = racine, string.split(reste, "/")
			for index, nom in morceaux do
				local suivant = ici:FindFirstChild(nom)
				if suivant == nil then
					suivant = creer(if index == #morceaux then "ModuleScript" else "Folder")
					suivant.Name = nom
					suivant.Parent = ici
				end
				ici = suivant
			end
			chemins[ici] = chemin
		end
	end
	local textes = Manifeste.sources()
	local executer
	local function demander(cible)
		local deja = charges[cible]
		if deja then
			if deja.enCours then
				error("dépendance circulaire : " .. tostring(chemins[cible]), 2)
			end
			return deja.valeur
		end
		local chemin = chemins[cible]
		if chemin == nil then
			-- Module partagé : faux_roblox le connaît par son chemin.
			local nom = string.gsub(cible:GetFullName(), "^ReplicatedStorage%.Shared", "src/shared")
			nom = string.gsub(nom, "%.", "/")
			return monde.module(if textes[nom .. ".lua"] then nom .. ".lua" else nom .. "/init.lua")
		end
		charges[cible] = { enCours = true }
		local ok, valeur = pcall(executer, chemin, cible)
		if not ok then
			charges[cible] = nil
			error(valeur, 0)
		end
		charges[cible] = { valeur = valeur }
		resultat.charges[chemin] = true
		return valeur
	end
	function executer(chemin, script)
		local propre = setmetatable({ script = script, require = demander }, { __index = env })
		return luau.load(luau.compile(textes[chemin], { optimizationLevel = 1, debugLevel = 1 }), {
			debugName = chemin,
			environment = propre,
			injectGlobals = false,
		})()
	end
	for _, nom in { "Heartbeat", "Stepped" } do
		surveillerSignal(run[nom], nom, "serveur", resultat)
	end
	env.task.spawn(executer, Manifeste.SERVEUR, racine)
	monde.avance(SECONDES_SERVEUR, 0.1)
	local dossier = replicated:FindFirstChild("Remotes")
	if dossier == nil then
		resultat.ajoute("serveur", "aucun remote créé")
	else
		for _, remote in dossier:GetChildren() do
			resultat.remotes[remote.Name] = remote
		end
	end
	return monde
end

local function client(profil, envoyes, resultat, mondeServeur)
	local monde = Faux.monde(ECRAN)
	local jeu = monde.env.game
	local replicated = jeu:GetService("ReplicatedStorage")
	replicated.Shared:SetAttribute("Profil", profil)
	elaguer(replicated.Shared, "src/shared", envoyes)
	elaguer(monde.player.PlayerScripts.Client, "src/client", envoyes)
	surveiller(monde, "client", envoyes, resultat)
	jeu.PlaceId = 137621574860810
	jeu.JobId = "essai"
	jeu:GetService("Workspace").GetServerTimeNow = function()
		return 1798000000 + monde.horloge
	end
	local env, creer = monde.env, monde.env.Instance.new
	env.Instance = {
		new = function(classe, dans)
			local instance = completer(env, creer(classe, nil))
			if dans then
				instance.Parent = dans
			end
			return instance
		end,
	}
	completer(env, monde.humanoid)
	-- Direction du soleil : Roblox la donne toujours.
	jeu:GetService("Lighting").GetSunDirection = function()
		return monde.env.Vector3.new(0.3, 0.8, 0.5).Unit
	end

	-- Un remote que le serveur n'a pas créé n'existe pas non plus ici : le client l'attendrait 30 secondes.
	local dossier = replicated.Remotes
	local fabriquer = dossier.FindFirstChild
	local connus = {}
	local function trouver(_, nom)
		if connus[nom] then
			return connus[nom]
		end
		local original = resultat.remotes[nom]
		if original == nil then
			resultat.ajoute("client", "remote non déclaré : " .. tostring(nom))
			return nil
		end
		local remote = fabriquer(dossier, nom)
		local classe = original.ClassName
		remote.IsA = function(_, voulue)
			return voulue == classe
		end
		surveillerSignal(remote.OnClientEvent, nom, "client", resultat)
		connus[nom] = remote
		return remote
	end
	dossier.FindFirstChild = trouver
	dossier.WaitForChild = trouver
	monde.reponses = setmetatable({}, {
		__index = function(_, nom)
			return function(...)
				local remote, arguments = resultat.remotes[nom], table.pack(...)
				return mondeServeur.fait(function()
					return remote.OnServerInvoke(
						mondeServeur.player,
						table.unpack(arguments, 1, arguments.n)
					)
				end)
			end
		end,
	})
	local run = jeu:GetService("RunService")
	for _, nom in { "Heartbeat", "RenderStepped", "PreRender" } do
		surveillerSignal(run[nom], nom, "client", resultat)
	end
	local function echanger()
		for _, envoi in resultat.versClient do
			if connus[envoi[1]] then
				monde.envoie(envoi[1], table.unpack(envoi, 2, envoi.n))
			end
		end
		table.clear(resultat.versClient)
		for _, envoi in monde.envois do
			local remote = resultat.remotes[envoi[1]]
			if remote then
				remote.OnServerEvent:Fire(mondeServeur.player, table.unpack(envoi, 2))
			end
		end
		table.clear(monde.envois)
	end
	monde.env.task.spawn(monde.module, Manifeste.CLIENT)
	for _ = 1, SECONDES_CLIENT * 2 do
		monde.avance(0.5, 0.1)
		mondeServeur.avance(0.5, 0.1)
		echanger()
	end
	return monde
end

-- `sans` : module retiré de l'envoi, pour prouver que l'essai voit bien un manque.
function Essai.lance(profil, sans)
	local liste, inconnus = Manifeste.profil(profil)
	local envoyes = {}
	for _, chemin in liste do
		envoyes[chemin] = chemin ~= sans or nil
	end
	local vus = {}
	local resultat = { problemes = {}, charges = {}, inconnus = inconnus, liste = liste }
	function resultat.ajoute(cote, message)
		local ligne = `[{cote}] {message}`
		if not vus[ligne] then
			vus[ligne] = true
			table.insert(resultat.problemes, ligne)
		end
	end
	-- Tout est compilé d'avance par faux_roblox : aucune lecture de disque pendant l'essai.
	Manifeste.sources()
	resultat.serveur = serveur(profil, envoyes, resultat)
	resultat.client = client(profil, envoyes, resultat, resultat.serveur)
	for cote, monde in { serveur = resultat.serveur, client = resultat.client } do
		for _, message in monde.errors do
			resultat.ajoute(cote, "erreur : " .. message)
		end
		for _, message in monde.avertissements do
			-- Aucun modèle en ligne ici : ces deux messages sont attendus, et eux seuls.
			if
				not string.find(message, "^%[ArmorModelService%] .* chargement impossible")
				and not string.find(message, "modèle d'arme introuvable", 1, true)
			then
				resultat.ajoute(cote, "avertissement : " .. message)
			end
		end
	end
	return resultat
end

return Essai
