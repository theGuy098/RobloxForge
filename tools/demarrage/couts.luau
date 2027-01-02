--!nocheck
-- Ce que le jeu fait en continu, tous drapeaux allumés, dans le faux Roblox : abonnements à chaque image, réveils de
-- boucles, parcours de Workspace, objets créés, messages réseau, requêtes aux magasins. Des NOMBRES, pas des temps.
-- `lune run tools/demarrage/mesurer_couts.luau joueurs [secondes] [attente]`. Limite : carte, monstres et habitants absents ; leur coût
-- se mesure avec MicroProfiler dans Studio.
local Essai = require("./essai")
local Config = require("../../src/shared/data/ServerConfig")

local Couts = {}

local IMAGES =
	{ "Heartbeat", "Stepped", "RenderStepped", "PreRender", "PreSimulation", "PostSimulation" }
local HORS = { voyageLibre = true, cliffWalls = true, caveAmbience = true }

local function ligne(rappel)
	local source, numero = debug.info(rappel, "sl")
	return `{string.match(source, '(src/[^"%]]+)') or source}:{numero}`
end

local function compte(table_, cle, n)
	table_[cle] = (table_[cle] or 0) + (n or 1)
end

local function neuf()
	return {
		deplacements = {},
		duree = {},
		images = {},
		reveils = {},
		parcours = {},
		objets = {},
		magasins = {},
		reseau = {},
	}
end

-- Branche les compteurs d'un côté. `c.actif` : on ne compte qu'une fois le démarrage passé.
local function brancher(monde, c)
	local env, jeu = monde.env, monde.env.game
	local run = jeu:GetService("RunService")
	c.abonnes = {}
	for _, nom in IMAGES do
		local signal = run[nom]
		local connecter = signal.Connect
		signal.Connect = function(soi, rappel)
			local ou = ligne(rappel)
			local connexion
			connexion = connecter(soi, function(...)
				if not c.actif then
					return rappel(...)
				end
				compte(c.mesures.images, `{nom} {ou}`)
				local debut = os.clock()
				rappel(...)
				-- Indication seulement (monde vide, machine partagée) : sert à classer, jamais à tester.
				compte(c.mesures.duree, `{nom} {ou}`, os.clock() - debut)
			end)
			table.insert(c.abonnes, { connexion = connexion, ou = `{nom} {ou}` })
			return connexion
		end
	end

	-- La place de l'appelant : la première ligne du jeu dans la pile.
	local function appelant()
		for niveau = 3, 12 do
			local source, numero = debug.info(niveau, "sl")
			if source == nil then
				break
			end
			local chemin = string.match(source, 'src/[^"%]]+')
			if chemin then
				return `{chemin}:{numero}`
			end
		end
		return "?"
	end

	local tache = env.task
	env.task = setmetatable({
		wait = function(duree)
			if c.actif then
				compte(c.mesures.reveils, appelant())
			end
			return tache.wait(duree)
		end,
		delay = function(duree, rappel, ...)
			if c.actif then
				compte(c.mesures.reveils, appelant())
			end
			return tache.delay(duree, rappel, ...)
		end,
	}, { __index = tache })

	local espace = jeu:GetService("Workspace")
	local parcourir = espace.GetDescendants
	espace.GetDescendants = function(soi)
		if c.actif then
			compte(c.mesures.parcours, appelant())
		end
		return parcourir(soi)
	end
	-- Pièces déplacées d'un coup : le nombre de pièces compte plus que le nombre d'appels.
	local deplacer = espace.BulkMoveTo
	espace.BulkMoveTo = function(soi, pieces, ...)
		if c.actif then
			compte(c.mesures.deplacements, appelant(), #pieces)
		end
		return deplacer(soi, pieces, ...)
	end
	local etiquettes = jeu:GetService("CollectionService")
	local marques = etiquettes.GetTagged
	etiquettes.GetTagged = function(soi, nom)
		if c.actif then
			compte(c.mesures.parcours, appelant() .. " GetTagged")
		end
		return marques(soi, nom)
	end

	local creer = env.Instance.new
	env.Instance = {
		new = function(classe, dans)
			if c.actif then
				compte(c.mesures.objets, appelant())
			end
			return creer(classe, dans)
		end,
	}

	-- Magasins : chaque requête, par service Roblox, nom et opération.
	for _, service in { "DataStoreService", "MemoryStoreService" } do
		local s = jeu:GetService(service)
		for _, ouvreur in
			{ "GetDataStore", "GetOrderedDataStore", "GetHashMap", "GetSortedMap", "GetQueue" }
		do
			local ok, ouvrir = pcall(function()
				return s[ouvreur]
			end)
			if ok and ouvrir then
				s[ouvreur] = function(soi, nom, ...)
					local magasin = ouvrir(soi, nom, ...)
					return setmetatable({}, {
						__index = function(_, methode)
							return function(_, ...)
								if c.actif then
									compte(c.mesures.magasins, `{service} {nom} {methode}`)
								end
								return magasin[methode](magasin, ...)
							end
						end,
					})
				end
			end
		end
	end
	local messages = jeu:GetService("MessagingService")
	local publier = messages.PublishAsync
	messages.PublishAsync = function(soi, sujet, ...)
		if c.actif then
			compte(c.mesures.magasins, `MessagingService {sujet} PublishAsync`)
		end
		return publier(soi, sujet, ...)
	end
end

function Couts.drapeaux()
	local deja, liste = {}, {}
	for _, nom in Config.profiles.tranche.features do
		deja[nom] = true
	end
	for nom in Config.features do
		if not deja[nom] and not HORS[nom] then
			table.insert(liste, nom)
		end
	end
	table.sort(liste)
	return liste
end

local function ajouter(serveur, numero)
	local env = serveur.env
	local joueur = serveur.ajouteJoueur("Essai" .. numero, 100 + numero)
	local corps, racine = env.Instance.new("Model"), env.Instance.new("Part")
	racine.Name, racine.Position = "HumanoidRootPart", env.Vector3.new(numero * 8, 5, 0)
	racine.AssemblyLinearVelocity = env.Vector3.zero
	racine.Parent = corps
	local humanoid = env.Instance.new("Humanoid")
	humanoid.MoveDirection = env.Vector3.zero
	humanoid.Parent = corps
	corps.PrimaryPart = racine
	corps.Parent = env.workspace
	joueur.Character = corps
	joueur.RespawnLocation = serveur.player.RespawnLocation
	env.game:GetService("Players").PlayerAdded:Fire(joueur)
end

-- Renvoie les mesures d'une fenêtre de `secondes` après le démarrage, avec `joueurs` joueurs.
function Couts.mesure(joueurs, secondes, attente)
	local cotes = { client = { mesures = neuf() }, serveur = { mesures = neuf() } }
	local r = Essai.lance("tranche", nil, Couts.drapeaux(), function(cote, monde)
		brancher(monde, cotes[cote])
		-- En jeu, pas sur l'écran titre : « Jouer » est pressé dès que le menu s'ouvre.
		local reglages = getmetatable(monde.retouches)
		local suite = reglages.__index
		reglages.__index = function(t, chemin)
			local retouche = suite(t, chemin)
			if chemin ~= "src/client/ui/MainMenu.lua" then
				return retouche
			end
			return function(module)
				retouche(module)
				module.show = function(jouer)
					jouer()
				end
			end
		end
	end)
	for numero = 2, joueurs do
		ajouter(r.serveur, numero)
	end
	-- `attente` : laisser passer les lectures d'arrivée avant de compter.
	for tour = 1, (attente or 5) * 2 do
		-- Le client n'a besoin que de sortir de l'ouverture : au-delà, seul le serveur avance (l'essai reste court).
		if tour <= 20 then
			r.client.avance(0.5, 0.1)
		end
		r.serveur.avance(0.5, 0.1)
		r.echanger()
	end
	table.clear(r.versClient)
	table.clear(r.client.envois)
	cotes.client.actif, cotes.serveur.actif = true, true
	local PAS = 0.1
	for _ = 1, secondes * 2 do
		for _ = 1, 5 do
			r.client.avance(PAS, PAS)
			r.serveur.avance(PAS, PAS)
		end
		for _, envoi in r.versClient do
			compte(cotes.serveur.mesures.reseau, "vers client " .. envoi[1])
		end
		for _, envoi in r.client.envois do
			compte(cotes.client.mesures.reseau, "vers serveur " .. envoi[1])
		end
		r.echanger()
	end
	cotes.client.actif, cotes.serveur.actif = false, false
	local sortie = { secondes = secondes, images = secondes / PAS, joueurs = joueurs, resultat = r }
	for nom, cote in cotes do
		local actifs = {}
		for _, abonne in cote.abonnes do
			if abonne.connexion.Connected then
				table.insert(actifs, abonne.ou)
			end
		end
		for rendu in r[nom].rendus do
			table.insert(actifs, "BindToRenderStep " .. rendu)
		end
		table.sort(actifs)
		sortie[nom] = cote.mesures
		sortie[nom].abonnes = actifs
	end
	return sortie
end

function Couts.total(table_, filtre)
	local somme = 0
	for cle, n in table_ do
		if filtre == nil or string.find(cle, filtre, 1, true) then
			somme += n
		end
	end
	return somme
end

return Couts
