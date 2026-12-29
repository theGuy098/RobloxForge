--!strict
-- Chargement paresseux des modèles 3D de monstres : un GLB de zone, ou un fichier découpé de quadrupèdes, n'est
-- chargé que lorsque des joueurs s'en approchent, et déchargé dès que plus personne n'en a besoin (voir ModelLoadPlan).
--
-- Stratégie mémoire et réseau :
-- - Les modèles chargés vivent dans ServerStorage.MonsterModelsCache. ServerStorage n'est jamais répliqué aux clients.
--   Un GLB de zone pèse environ 10 Mo : le répliquer à tous les joueurs, comme le faisait la version précédente
--   dans ReplicatedStorage, était trop lourd sur mobile.
-- - Un monstre n'est jamais livré en entier : cloneFor(monstreId) clone côté serveur le seul nœud « Monstre_<id> »
--   demandé. publier(monstreId) range ce clone, un par espèce, dans ReplicatedStorage.MonsterModels : le client
--   (MonsterVisuals) s'en sert de gabarit quand la place n'en a pas. Appelé par ReperesMonstresService.
-- - Les quadrupèdes sont découpés en fichiers, chacun contenant plusieurs espèces. Un fichier se charge une seule fois
--   pour toutes ses espèces : la clé de cache est le numéro d'asset du fichier, pas celui de l'espèce.
-- - Échec, délai dépassé ou nœud absent : cloneFor renvoie nil et l'appelant garde son apparence procédurale.
--   Rien n'est affiché au joueur, un warn part seulement dans les journaux du serveur.
-- - InsertService:LoadAsset est appelé sous pcall, dans une tâche séparée, avec un délai maximal. Le serveur ne bloque
--   donc jamais. Un chargement qui dépasse le délai est abandonné, et si l'asset arrive plus tard, il est détruit.
-- - Un modèle déchargé ou en échec ne se recharge pas avant DELAI_REPRISE secondes (anti-pompage).
--
-- - Ces fichiers sont tous de la première génération : hors du profil `ancien`, rien n'est chargé ni publié
--   (data/monstres/retires). Les nouveaux modèles se posent dans la place (ReplicatedStorage.MonsterVisuals).
--
-- Ce service n'est PAS démarré par défaut : il ne le sera que lorsque le drapeau ServerConfig.features.monsterModels
-- sera activé (voir docs/modeles_monstres_integration.md). Il ne lève jamais d'erreur vers le reste du jeu.

local InsertService = game:GetService("InsertService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MonsterModelLoader = require(Shared.logic.MonsterModelLoader)
local ModelLoadPlan = require(Shared.logic.ModelLoadPlan)
local Retires = require(Shared.data.monstres.retires)
local ServerConfig = require(Shared.data.ServerConfig)

local MonsterModelService = {}

-- Budget mémoire : au plus 2 modèles à la fois, 30 Mo au total, et aucun modèle au-delà de 12 Mo.
-- Le budget reste modeste sur mobile ; le réglage est à confirmer en Studio.
local BUDGET = { maxModeles = 2, maxMb = 30, maxModeleMb = 12, delaiReprise = 120 }
-- Tailles estimées pour le budget. Un GLB de zone pèse environ 10 Mo (estimation de W3_T1). quadrupedes.glb pèse
-- 60 Mo pour 9 fichiers, soit environ 7 Mo par fichier (estimation, à mesurer dans Studio).
local TAILLE_ZONE_MB = 10
local TAILLE_FICHIER_MB = 7
-- Délai maximal d'un InsertService:LoadAsset, en secondes. Au-delà, le chargement est abandonné.
local DELAI_CHARGEMENT = 20
-- Période de recalcul du plan, en secondes. Assez courte pour suivre les joueurs, assez longue pour ne pas pomper.
local PAUSE_PLAN = 5
-- Nom du dossier serveur qui range les modèles chargés. Jamais répliqué.
local NOM_DOSSIER = "MonsterModelsCache"

-- État d'un chargement en cours. « abandonne » passe à vrai si le délai est dépassé ou si le modèle est déchargé.
type Chargement = { fini: boolean, abandonne: boolean }
type Activite = { zones: { [string]: number }, especes: { [string]: number } }

-- État du cache : clés chargées ou en cours de chargement, et délais de reprise (voir ModelLoadPlan).
local etat: { charges: { [string]: number }, dechargeLe: { [string]: number } } =
	{ charges = {}, dechargeLe = {} }
-- Modèles en place : clé -> Model rangé dans le dossier serveur.
local modeles: { [string]: Instance? } = {}
-- Noms des nœuds réellement présents dans chaque modèle : permet de retrouver un monstre renommé par Roblox.
local nomsPresents: { [string]: { string } } = {}
-- Chargements en vol, par clé. Une clé absente signifie qu'aucun chargement n'attend.
local enCours: { [string]: Chargement? } = {}
-- Dernière activité signalée par le reste du serveur : nombre de joueurs par zone et par monstre.
local activite: Activite = { zones = {}, especes = {} }
local demarre = false

-- Dossier ServerStorage.MonsterModelsCache, créé s'il manque.
local function dossierCache(): Folder
	local existant = ServerStorage:FindFirstChild(NOM_DOSSIER)
	if existant ~= nil and existant:IsA("Folder") then
		return existant
	end
	local dossier = Instance.new("Folder")
	dossier.Name = NOM_DOSSIER
	dossier.Parent = ServerStorage
	return dossier
end

-- Un asset importé ne doit jamais apporter de script : on les retire avant de ranger le modèle.
local function retirerScripts(modele: Instance)
	for _, item in modele:GetDescendants() do
		if item:IsA("Script") or item:IsA("LocalScript") then
			item:Destroy()
		end
	end
end

-- Noms de tous les descendants : les monstres peuvent être rangés plus bas que la racine du modèle.
local function nomsDescendants(modele: Instance): { string }
	local noms: { string } = {}
	for _, item in modele:GetDescendants() do
		table.insert(noms, item.Name)
	end
	return noms
end

local function contient(liste: { string }, nom: string): boolean
	for _, element in liste do
		if element == nom then
			return true
		end
	end
	return false
end

-- Monstres attendus qui manquent dans le modèle chargé. Un manque n'empêche pas d'utiliser le reste.
local function absentsDuModele(
	genre: string,
	ref: string | number,
	presents: { string }
): { string }
	local absents: { string } = {}
	if genre == "zone" then
		local zoneId = ref :: string
		for _, nom in MonsterModelLoader.expectedNames(zoneId) or ({} :: { string }) do
			if MonsterModelLoader.findMonsterNode(zoneId, nom, presents) == nil then
				table.insert(absents, nom)
			end
		end
	else
		local assetId = ref :: number
		for _, espece in MonsterModelLoader.quadrupedSpecies() do
			local entree = MonsterModelLoader.quadrupedFor(espece)
			if
				entree ~= nil
				and entree.assetId == assetId
				and not contient(presents, entree.noeud)
			then
				table.insert(absents, entree.noeud)
			end
		end
	end
	return absents
end

-- Un chargement a échoué ou a dépassé le délai : la clé repasse hors de l'état « chargé » et ne sera retentée
-- qu'après DELAI_REPRISE secondes. Sans effet si le chargement a déjà été remplacé ou retiré.
local function echouer(cle: string, chargement: Chargement, motif: string)
	if enCours[cle] ~= chargement then
		return
	end
	enCours[cle] = nil
	etat.charges[cle] = nil
	etat.dechargeLe[cle] = os.clock()
	warn(
		`[MonsterModelService] {cle} : chargement impossible ({motif}), repli sur l'apparence procédurale`
	)
end

-- Range un modèle chargé dans le dossier serveur. Si le chargement a été retiré entre-temps, rien n'est gardé.
local function installer(
	cle: string,
	genre: string,
	ref: string | number,
	chargement: Chargement,
	conteneur: Instance,
	modele: Instance
)
	if enCours[cle] ~= chargement then
		conteneur:Destroy()
		return
	end
	retirerScripts(modele)
	local presents = nomsDescendants(modele)
	local absents = absentsDuModele(genre, ref, presents)
	if #absents > 0 then
		warn(
			`[MonsterModelService] {cle} : {#absents} nœud(s) absent(s) ({table.concat(
				absents,
				", "
			)})`
		)
	end

	-- Le modèle est rangé avant que son conteneur ne soit détruit : sinon il partirait avec lui.
	modele.Name = cle
	modele.Parent = dossierCache()
	modeles[cle] = modele
	nomsPresents[cle] = presents
	enCours[cle] = nil
	conteneur:Destroy()
end

-- Lance le chargement d'une clé dans une tâche séparée, avec un délai maximal. Ne bloque jamais l'appelant.
local function lancer(cle: string, genre: string, ref: string | number)
	if not Retires.chargementPermis(ServerConfig.profile) then
		etat.charges[cle] = nil
		return
	end
	local assetId: number?
	if type(ref) == "number" then
		assetId = ref
	else
		assetId = MonsterModelLoader.assetFor(ref)
	end
	if assetId == nil then
		-- Pas de numéro d'asset : la clé ne peut pas être chargée. On la retire de l'état pour qu'elle ne
		-- reste pas marquée « chargée », et le délai de reprise évite de la reproposer aussitôt.
		etat.charges[cle] = nil
		etat.dechargeLe[cle] = os.clock()
		return
	end

	local chargement: Chargement = { fini = false, abandonne = false }
	enCours[cle] = chargement
	local numero: number = assetId

	task.spawn(function()
		local ok, resultat = pcall(function(): Instance?
			return InsertService:LoadAsset(numero)
		end)
		chargement.fini = true

		if chargement.abandonne then
			-- Arrivé après le délai ou après le déchargement : l'asset n'est plus utile, on le jette.
			if ok and resultat ~= nil then
				resultat:Destroy()
			end
			return
		end
		if not ok then
			echouer(cle, chargement, tostring(resultat))
			return
		end
		if resultat == nil then
			echouer(cle, chargement, "réponse vide")
			return
		end
		local modele = resultat:FindFirstChildWhichIsA("Model")
		if modele == nil then
			resultat:Destroy()
			echouer(cle, chargement, "aucun Model dans l'asset")
			return
		end
		installer(cle, genre, ref, chargement, resultat, modele)
	end)

	task.delay(DELAI_CHARGEMENT, function()
		if not chargement.fini then
			chargement.abandonne = true
			echouer(cle, chargement, `délai de {DELAI_CHARGEMENT} s dépassé`)
		end
	end)
end

-- Retire un modèle chargé ou en cours de chargement. Un chargement en vol sera détruit à son arrivée.
local function retirer(cle: string)
	local enVol = enCours[cle]
	if enVol ~= nil then
		enVol.abandonne = true
		enCours[cle] = nil
	end
	local modele = modeles[cle]
	if modele ~= nil then
		modele:Destroy()
	end
	modeles[cle] = nil
	nomsPresents[cle] = nil
end

-- Un cycle : calcule le plan à partir de l'activité des joueurs, puis le applique.
local function planifier()
	if not Retires.chargementPermis(ServerConfig.profile) then
		return
	end
	local maintenant = os.clock()
	local demandesBrutes = MonsterModelLoader.demandes(activite)

	local demandes: { ModelLoadPlan.Demande } = {}
	local refs: { [string]: { genre: string, ref: string | number }? } = {}
	for _, demande in demandesBrutes do
		table.insert(demandes, {
			cle = demande.cle,
			joueurs = demande.joueurs,
			tailleMb = if demande.genre == "zone" then TAILLE_ZONE_MB else TAILLE_FICHIER_MB,
		})
		refs[demande.cle] = { genre = demande.genre, ref = demande.ref }
	end

	local plan = ModelLoadPlan.decide(demandes, etat, BUDGET, maintenant)
	for _, cle in plan.decharger do
		retirer(cle)
	end
	etat = ModelLoadPlan.appliquer(etat, plan, maintenant)
	for _, cle in plan.charger do
		local ref = refs[cle]
		if ref ~= nil then
			lancer(cle, ref.genre, ref.ref)
		end
	end
end

-- Copie d'une table de nombres : le service ne garde pas la table reçue, que l'appelant peut modifier ensuite.
local function copier(source: { [string]: number }?): { [string]: number }
	local copie: { [string]: number } = {}
	if type(source) == "table" then
		for cle, valeur in source do
			copie[cle] = valeur
		end
	end
	return copie
end

-- Lance la planification périodique. Sans effet si le service a déjà été lancé. Aucun modèle n'est chargé avant
-- que definirActivite ne signale des joueurs.
function MonsterModelService.start()
	if demarre then
		return
	end
	demarre = true

	dossierCache()
	-- Contrôle de cohérence des données, signalé une fois au démarrage.
	for _, probleme in MonsterModelLoader.validate().problems do
		warn(`[MonsterModelService] données : {probleme}`)
	end

	task.spawn(function()
		while true do
			-- pcall attend une valeur de retour : planifier ne rend rien, on l'enveloppe pour garder le motif d'erreur.
			local ok, erreur = pcall(function(): any
				planifier()
				return nil
			end)
			if not ok then
				warn(`[MonsterModelService] planification : {tostring(erreur)}`)
			end
			task.wait(PAUSE_PLAN)
		end
	end)
end

-- Remplace l'activité connue : joueurs par zone (zone -> nombre) et par monstre (identifiant -> nombre).
-- Appelé par le code qui sait où sont les joueurs. Une activité vide décharge tout au cycle suivant.
function MonsterModelService.definirActivite(nouvelle: Activite)
	if type(nouvelle) ~= "table" then
		activite = { zones = {}, especes = {} }
		return
	end
	activite = { zones = copier(nouvelle.zones), especes = copier(nouvelle.especes) }
end

-- Vrai une fois le modèle de la zone chargé et rangé dans le dossier serveur.
function MonsterModelService.isReady(zoneId: string): boolean
	local cle = MonsterModelLoader.cleZone(zoneId)
	return cle ~= nil and modeles[cle] ~= nil
end

-- Clone côté serveur le nœud « Monstre_<id> » d'un monstre, depuis le modèle chargé qui le contient. Renvoie nil si
-- le modèle n'est pas chargé ou si le nœud manque : l'appelant garde alors son apparence procédurale. Le clone n'est
-- pas parenté ici : l'appelant le place, et seul ce clone est répliqué.
function MonsterModelService.cloneFor(monstreId: string): Instance?
	local quadrupede = MonsterModelLoader.quadrupedFor(monstreId)
	local cle: string
	local nom: string?
	if quadrupede ~= nil then
		cle = MonsterModelLoader.cleFichier(quadrupede.assetId)
		nom = quadrupede.noeud
	else
		local zoneId = MonsterModelLoader.zoneOf(monstreId)
		if zoneId == nil then
			return nil
		end
		local cleZone = MonsterModelLoader.cleZone(zoneId)
		if cleZone == nil then
			return nil
		end
		cle = cleZone
		nom = MonsterModelLoader.findMonsterNode(zoneId, monstreId, nomsPresents[cleZone])
	end

	local modele = modeles[cle]
	if modele == nil or nom == nil then
		return nil
	end
	local noeud = modele:FindFirstChild(nom, true)
	if noeud == nil then
		return nil
	end
	return noeud:Clone()
end

-- Rend le modèle d'une espèce visible des clients, sous ReplicatedStorage.MonsterModels.<id>. Vrai s'il y est.
function MonsterModelService.publier(monstreId: string): boolean
	if not Retires.chargementPermis(ServerConfig.profile) then
		return false
	end
	local dossier = ReplicatedStorage:FindFirstChild(MonsterModelLoader.dossier)
	if dossier ~= nil and dossier:FindFirstChild(monstreId) ~= nil then
		return true
	end
	local clone = MonsterModelService.cloneFor(monstreId)
	if clone == nil then
		return false
	end
	local modele: Instance = clone
	if not clone:IsA("Model") then
		-- Nœud d'une seule pièce : le client attend un Model.
		modele = Instance.new("Model")
		clone.Parent = modele
	end
	modele.Name = monstreId
	for _, item in modele:GetDescendants() do
		if item:IsA("BasePart") then
			item.Anchored = true
		end
	end
	if dossier == nil then
		dossier = Instance.new("Folder")
		dossier.Name = MonsterModelLoader.dossier
		dossier.Parent = ReplicatedStorage
	end
	modele.Parent = dossier
	return true
end

return MonsterModelService
