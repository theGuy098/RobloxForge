--!strict
-- Schéma versionné du profil joueur : valeurs par défaut, migrations, validation.
-- Logique pure : les réglages (noms de stats, points par niveau…) sont injectés.
-- Les champs de la version 11 (PD §24.2) sont toujours présents après migration ; les autres modules
-- doivent quand même accepter leur absence (profil pas encore migré, faux profil de test).

export type Defaults = {
	startingLevel: number,
	pointsPerLevel: number,
	maxStatShare: number,
	statNames: { string },
	startingEcus: number,
	startingCategory: string,
	classIds: { string },
	startingStatPoints: number,
}

local ProfilFacultatif = (require :: any)(
	if game ~= nil then script.Parent.ProfilFacultatif else "./ProfilFacultatif"
)

local StatsAuto = if script ~= nil
	then require(script.Parent.StatsAuto)
	else (require :: any)("./StatsAuto")

-- Un objet unique. Tout ce qui suit `damaged` est facultatif (absent = valeur par défaut).
export type Item = {
	defId: string,
	itemLevel: number,
	rarity: string,
	power: number,
	-- Fêlé : raté à la récupération ou pari perdu.
	damaged: boolean,
	-- Durabilité en pourcentage, entier de 0 (brisé) à 100. Absent = 100.
	durability: number?,
	-- Nom de l'artisan qui l'a fait (« Forgée par … »). Absent = objet trouvé ou acheté.
	smithName: string?,
	-- Nom donné par son propriétaire, déjà passé par le filtre de texte de Roblox.
	givenName: string?,
	-- Histoire : au plus 12 lignes codées (voir logic/ItemHistory).
	history: { string }?,
	-- Amélioration, de 0 à 10. Absent = 0.
	upgrade: number?,
	-- Objet d'histoire : ne tombe jamais, ne se vend ni ne se fond.
	storyItem: boolean?,
	-- Chef-d'œuvre : rang chez son artisan, et numéro de la série du modèle (0 : série complète).
	chef: number?,
	serie: number?,
	-- Qualité de fabrication (forge), entier de 0 à 100. Absent = objet sans qualité connue.
	quality: number?,
}

export type TownVault = {
	materials: { [string]: number },
	consumables: { [string]: number },
	items: { [string]: Item },
}

export type PlayerData = {
	schemaVersion: number,
	createdAt: number,
	lastSeen: number,
	level: number,
	xp: number,
	unspentPoints: number,
	stats: { [string]: number },
	classId: string?,
	classChangedAt: number,
	introSeen: boolean,
	skills: { [string]: { level: number, xp: number, windowStart: number, windowXp: number } },
	consumables: { [string]: number },
	forgeLevel: number,
	forgeXp: number,
	materials: { [string]: number },
	items: { [string]: Item },
	books: { [string]: { classId: string, state: string } },
	ecus: number,
	equippedWeaponId: string?,
	-- Armures portées : emplacement (casque, plastron, bottes) -> identifiant d'objet. Facultatif.
	equipment: { [string]: string }?,
	vip: { active: boolean, expiresAt: number },
	matchmaking: { equipmentScore: number, questScore: number, category: string },
	-- PNJ : lieux découverts et quêtes secondaires. Facultatifs (absents des profils plus anciens),
	-- donc sans changement de version.
	discovered: { [string]: boolean }?,
	quests: { active: { [string]: number }, done: { [string]: boolean } }?,
	-- Achats du jour chez les marchands PNJ : clé "<pnj>|<offre>" -> { day, count }. Facultatif.
	shopBuys: { [string]: { day: number, count: number } }?,
	-- Coffres ouverts : identifiant du coffre -> instant (os.time) où il sera de nouveau disponible. Facultatif.
	chests: { [string]: number }?,
	-- Panneau du destin : XP cumulée par branche de spécialisation. Facultatif.
	destiny: { [string]: number }?,
	-- Marché : ce qu'il détient pour le joueur, par ville (voir logic/MarketLedger). Facultatif.
	market: {
		[string]: {
			ecus: number,
			goods: { [string]: number },
			details: { [string]: any },
		},
	}?,
	-- Champs de la version 7 : toujours présents après migration (voir `extensionDefaults`).
	-- Récompense quotidienne : jour UTC de la dernière réclamation (-1 = jamais) et position dans la série.
	dailyReward: { lastClaimDay: number, streak: number },
	-- Tutoriel : étape atteinte, étapes accomplies et tutoriel passé.
	tutorial: { index: number, done: { [string]: boolean }, skipped: boolean },
	-- Quête principale : quête en cours (absente tant qu'elle n'a pas été initialisée), objectif, progression.
	mainQuest: { current: string?, index: number, count: number, done: { [string]: boolean } },
	-- Quêtes suivies à l'écran (identifiant de la quête, absent si aucune).
	questJournal: { tracked: string? },
	-- Succès : un entier par succès, dans l'ordre des données (voir Achievements:serialize).
	achievements: { number },
	-- Réputation par ville : { points, day, gained, lost } (voir Reputation).
	reputation: { [string]: { points: number, day: number, gained: number, lost: number } },
	-- Journal de lore : bitset encodé (voir LoreJournal.serialize). Chaîne vide = rien débloqué.
	loreJournal: string,
	-- Achats et droits (voir Receipt.serialize). Chaîne vide = joueur neuf.
	monetisation: string,
	-- Passe de saison. Les paliers réclamés sont indexés par leur numéro converti en texte,
	-- car une table JSON n'a que des clés textuelles.
	season: {
		seasonId: string,
		xp: number,
		day: number,
		dayXp: { [string]: number },
		claimedFree: { [string]: boolean },
		claimedPremium: { [string]: boolean },
	},
	-- Réglages du joueur : accessibilité, volumes par groupe audio, qualité graphique choisie.
	settings: {
		accessibility: {
			colorblind: string,
			textScale: number,
			reduceMotion: boolean,
			subtitles: boolean,
			highContrast: boolean,
		},
		audioMix: { [string]: number },
		quality: string,
		-- Autres réglages des interfaces et animations : identifiant -> booléen, nombre ou texte court.
		options: { [string]: any }?,
	},
	-- Compteurs de pitié du butin, par rareté (voir LootPity.encode / decode).
	lootPity: { [string]: number },
	-- Maîtrise de métier : niveau et XP par métier.
	mastery: { [string]: { level: number, xp: number } },
	-- Cinématiques déjà vues : identifiants séparés par des virgules (voir CinematicPlan.serialize).
	cinematicSeen: string,
	-- Dernière version de notes de patch vue (« M.m.p »), chaîne vide si aucune.
	patchNotesSeen: string,
	-- Champs de la version 8 : toujours présents après migration (voir `houseDefaults`).
	-- Maison : état de HousePlan sérialisé (« niveau;index,x,z,rot;... », « 1 » = maison vide au niveau de base).
	house: string,
	-- Coffre personnel : quantité par objet (identifiant d'objet -> nombre, voir logic/HouseFlow).
	storage: { [string]: number },
	-- Champ de la version 9 : toujours présent après migration (voir `dialogueDefaults`).
	-- Récompenses de dialogue déjà accordées : un identifiant par effet de gain (voir DialogueFlow.claimRewards).
	dialogueRewarded: { string },
	-- Champ de la version 10 : toujours présent après migration (voir `specializationDefaults`).
	-- Spécialisation du panneau du destin choisie par le joueur (identifiant de DestinyTuning), « » = aucune.
	-- Les points d'activité sont ceux de `destiny` (même source que la progression des branches).
	specialization: string,
	-- Dernière ville ou dernier relais visité : point de réapparition (voir logic/RespawnPoint). Facultatif,
	-- absent = Anse-aux-Mouettes ; sans changement de version, comme `discovered`.
	lastPlace: string?,
	-- Champs de la version 11 (voir `worldDefaults`).
	-- Choix de l'histoire (PD §5.13) : nom du drapeau -> valeur courte (« lanterne » -> « famille »).
	storyFlags: { [string]: string },
	-- La marque : dessin (1 à 6), éclats gagnés, cachée sous un gant ou non.
	mark: { design: number, shards: number, hidden: boolean },
	-- Factions : publique et cachée (« » = aucune), rang de 0 à 5 par faction, soupçon de 0 à 100.
	factions: {
		public: string,
		hidden: string,
		ranks: { [string]: number },
		suspicion: number,
	},
	-- Amitié : identifiant de PNJ -> palier de 0 (inconnu) à 4 (proche).
	friendship: { [string]: number },
	-- Un coffre par ville (identifiant de ville -> coffre).
	townStorage: { [string]: TownVault },
	-- Crime : « innocent », « suspect », « criminel » ou « prison » ; prime ; secondes de peine restantes.
	crime: { state: string, bounty: number, sentence: number },
	-- Maître (UserId, 0 = aucun), apprentis (deux au plus), techniques transmises.
	mentor: { master: number, apprentices: { number }, techniques: { string } },
	-- Guilde de joueurs (« » = aucune).
	guildId: string,
	-- Dernier endroit sûr où le joueur s'est reposé. Absent tant qu'il ne s'est reposé nulle part.
	lastSafe: { x: number, y: number, z: number, place: string? }?,
	-- Pages du carnet trouvées et matériaux du livre de collection (identifiant -> vrai).
	pages: { [string]: boolean },
	collection: { [string]: boolean },
	-- Version 12 : arbre de la marque. `converti` : stats automatiques (logic/StatsAuto).
	arbre: {
		converti: boolean,
		noeuds: { [any]: any },
		anciennesStats: any?,
		anciensNoeuds: any?,
	},
	-- Objets et livres gardés de côté (sac plein, doublon) : rendus dès qu'il y a de la place. Facultatif.
	attente: {
		items: { [string]: Item },
		books: { [string]: { classId: string, state: string } },
	}?,
	-- Champs facultatifs sans changement de version, absents d'un profil neuf (formes : voir `pendingProblem`).
	-- Les trois derniers portent des biens en attente : jamais effacés ni « réparés ».
	quetesRares: any?, -- logic/QueteRare
	boutiques: any?, -- logic/BoutiqueLouee
	guildOutbox: any?, -- logic/GuildeJoueurs
	factionOutbox: any?, -- logic/FactionsVilles : don en attente
	contratsJoueurs: any?, -- logic/ContratJoueur
	encheres: any?, -- logic/Encheres : mises, ventes en route et dépôt
	-- Montures possédées et monture choisie (logic/Ecurie), facultatif comme les quatre précédents.
	mounts: any?,
	-- Éclats pris à la dernière ouverture de Fêlure : { id, pris } (logic/Rift). Jamais refusé : voir DataHealth.
	felure: any?,
	-- Maîtrise d'arme par famille : { [famille] = { level, xp, trainee? } } (logic/MaitriseArmes).
	maitriseArmes: any?,
	-- Livres pris à la Réserve et livres gravés (logic/ReserveGravure), facultatif.
	reserveGravure: any?,
	-- Blessure longue et malades aidés (logic/Hospice), facultatif.
	hospice: any?,
	-- Éveil au niveau 100 : { essais = { [épreuve] = { kills, clears } }, voies = { [épreuve] = voie } }.
	eveil: any?,
	-- Nombre de chefs-d'œuvre faits (logic/ChefOeuvre) ; chaque pièce porte son rang dans `chef`.
	chefsOeuvre: number?,
	-- Compteurs du jour de l'expérience des métiers (logic/ExperienceMetiers), facultatif.
	experienceMetiers: any?,
	-- Envois du marché partagé en cours (logic/MarketOutbox) : des biens, jamais effacés.
	marketOutbox: any?,
	-- Fêtes de saison (logic/Fetes) et lieux trouvés (logic/Decouvertes) : facultatifs, jamais refusés.
	fetes: any?,
	decouvertes: any?,
}

export type Schema = {
	currentVersion: number,
	default: (now: number) -> PlayerData,
	migrate: (raw: any, now: number) -> (PlayerData?, { string }, string?),
	validate: (data: any) -> (boolean, string?),
}

local CURRENT_VERSION = 12

local DataSchema = {}

-- Plafond d'objets fabriqués ou achetés par profil (limite DataStore de 4 Mo). Très généreux.
DataSchema.MAX_ITEMS = 2000

-- Bornes des champs de la version 7. Un profil qui les dépasse est corrompu ou forgé : `validate` le refuse,
-- et `DataHealth` tronque les listes à ces plafonds avant. Elles protègent aussi la taille du profil
-- (limite DataStore) : un client ne peut donc jamais le gonfler sans borne.
DataSchema.LIMITS = {
	-- Longueur maximale d'un identifiant (quête, succès, ville, métier, groupe audio, réglage).
	idLength = 64,
	-- Index d'étape (tutoriel, quête principale) et nombre d'objectifs : aucune donnée n'en a autant.
	step = 1000,
	-- Entrées d'une carte d'identifiants accomplis (étapes du tutoriel, quêtes principales).
	doneEntries = 500,
	-- Petites cartes par identifiant : villes, métiers, groupes audio, raretés, XP journalière.
	groupEntries = 32,
	-- Succès : un entier par succès de la liste de données.
	achievements = 500,
	-- Paliers de passe de saison, réclamés gratuitement ou en premium.
	seasonTiers = 200,
	-- Compteur généraliste (XP, points de réputation, succès, compteurs de pitié, stats de métier).
	counter = 1000000000,
	-- Jour UTC (entier). 10 millions de jours dépassent largement toute date plausible.
	day = 10000000,
	-- Texte du journal de lore encodé (un caractère par six entrées du catalogue : très largement suffisant).
	loreText = 1024,
	-- Identifiants de cinématiques déjà vues, séparés par des virgules.
	cinematicText = 2048,
	-- Achats et droits : au plus MAX_REMEMBERED identifiants d'achat (Receipt) plus les droits.
	monetisationText = 16384,
	-- Mémoire des reçus d'achat (Receipt.MAX_REMEMBERED) : le plus ancien est oublié au-delà.
	receiptIds = 200,
	-- Version de notes de patch « M.m.p ».
	patchText = 32,
	-- Niveau de maîtrise maximal (CraftingData.maxLevel).
	masteryLevel = 100,
	-- Plan de maison (HousePlan.encode) : 60 meubles tiennent très largement sous 2 Ko.
	houseText = 2048,
	-- Objets rangés au coffre : au plus autant d'entrées qu'il y a d'emplacements dans le plus grand coffre
	-- (HouseData.tiers, 200 emplacements). Un objet occupe au moins un emplacement, donc la borne est exacte.
	storageEntries = 200,
	-- Identifiants de récompenses de dialogue déjà accordées (DialogueFlow.claimRewards). Le contenu actuel
	-- en compte bien moins : au-delà, le profil est corrompu. Chaque identifiant tient dans idLength.
	dialogueRewards = 500,
	-- Branches du panneau du destin (DestinyData : 5 d'activité, 4 d'équipement, 12 de maîtrise d'arme).
	-- Le contenu actuel en compte 21 : 64 laissent de la marge sans permettre de gonfler le profil.
	destinyEntries = 64,
	-- Version 11 : objets.
	durabilityMax = 100,
	upgradeMax = 10,
	qualityMax = 100,
	-- Noms de l'artisan et de l'objet, en octets (un accent en prend deux).
	nameBytes = 48,
	-- Histoire d'un objet : nombre de lignes et taille d'une ligne codée.
	historyLines = 12,
	historyLineBytes = 64,
	defIdLength = 64,
	-- Version 11 : profil.
	storyFlags = 100,
	flagValue = 32,
	markDesigns = 6,
	markShards = 16,
	factions = 16,
	factionRank = 5,
	suspicion = 100,
	friends = 40,
	friendTier = 4,
	towns = 16,
	-- Par ville : piles de matériaux, piles de consommables, objets uniques.
	townStacks = 200,
	townItems = 100,
	apprentices = 2,
	techniques = 64,
	pages = 500,
	-- 2 294 matériaux au lancement : de la marge sans permettre de gonfler le profil.
	collection = 3000,
	options = 64,
	optionText = 64,
	-- Version 12. Objets hors du sac et des coffres : lots tombés et attente, comptés ensemble.
	outsideItems = 2000,
	-- Butin mis en attente sac plein.
	waiting = 100,
	fallenLots = 64,
	-- Au moins ArbreMarque.MAX_NOEUDS.
	treeNodes = 3000,
	-- Quêtes rares, boutiques, coffre de guilde et contrats : larges exprès (un profil refusé expulse le joueur).
	rareDays = 64,
	rareDone = 500,
	pendingText = 256,
	pendingOps = 64,
	pendingTowns = 64,
	pendingDepth = 8,
	-- Taille JSON (majorée) des quatre champs ensemble au-delà de laquelle DataHealth signale le profil (jamais un
	-- refus : les listes sont plafonnées là où elles se remplissent). Limite d'un DataStore : 4 194 304.
	pendingBytes = 2000000,
}

DataSchema.PENDING_FIELDS =
	{ "quetesRares", "boutiques", "guildOutbox", "contratsJoueurs", "factionOutbox", "encheres" }

local GOOD_KINDS = { item = true, book = true, material = true, consumable = true }
DataSchema.GOOD_KINDS = GOOD_KINDS

-- États de crime possibles.
DataSchema.CRIME_STATES = { innocent = true, suspect = true, criminel = true, prison = true }

-- Coffre de ville qui reçoit l'ancien coffre personnel à la migration 11 (Val d'Aube, id de la carte).
DataSchema.HOME_TOWN = "val_daube"

-- Coffre de ville vide (tables neuves).
function DataSchema.emptyVault(): TownVault
	return { materials = {}, consumables = {}, items = {} }
end

-- Contenu des champs de la version 7 pour un joueur neuf. Une seule source : `default` et la migration 7
-- s'en servent. Chaque valeur est sûre : rien n'est débloqué, réclamé ni acheté.
local function extensionDefaults(): { [string]: any }
	return {
		-- Jamais réclamée, série vide.
		dailyReward = { lastClaimDay = -1, streak = 0 },
		-- Première étape, aucune étape accomplie, tutoriel non sauté.
		tutorial = { index = 0, done = {}, skipped = false },
		-- Pas de quête en cours : elle est initialisée par MainQuest.newState au premier chargement.
		mainQuest = { index = 0, count = 0, done = {} },
		-- Aucune quête suivie.
		questJournal = {},
		achievements = {},
		reputation = {},
		loreJournal = "",
		-- Vide : Receipt.deserialize("") rend un état de joueur neuf.
		monetisation = "",
		-- Aucune saison commencée (seasonId vide avant le premier passage de refresh).
		season = {
			seasonId = "",
			xp = 0,
			day = 0,
			dayXp = {},
			claimedFree = {},
			claimedPremium = {},
		},
		-- Valeurs de AccessibilityData.defaults, et « auto » pour la qualité. Les volumes vides
		-- reprennent les valeurs par défaut de AudioMix.
		settings = {
			accessibility = {
				colorblind = "none",
				textScale = 1,
				reduceMotion = false,
				subtitles = false,
				highContrast = false,
			},
			audioMix = {},
			quality = "auto",
			options = {},
		},
		lootPity = {},
		mastery = {},
		cinematicSeen = "",
		patchNotesSeen = "",
	}
end

-- Exposé pour DataHealth : il remplace un champ de mauvais type par sa valeur par défaut.
DataSchema.extensionDefaults = extensionDefaults

-- Plan de la maison vide au niveau de base : c'est HousePlan.encode(HousePlan.empty(1)). Le schéma ne
-- requiert pas HousePlan (il reste pur et léger) : un test vérifie que les deux valeurs concordent.
local EMPTY_HOUSE = "1"

-- Contenu des champs de la version 8 pour un joueur neuf : maison vide, coffre vide. Source unique pour
-- `default` et la migration 8, comme `extensionDefaults` pour la version 7.
local function houseDefaults(): { [string]: any }
	return {
		house = EMPTY_HOUSE,
		storage = {},
	}
end

-- Exposé pour les tests et DataHealth.
DataSchema.houseDefaults = houseDefaults

-- Contenu du champ de la version 9 pour un joueur neuf : aucune récompense de dialogue accordée. Source unique
-- pour `default` et la migration 9, comme pour les versions précédentes.
local function dialogueDefaults(): { [string]: any }
	return {
		dialogueRewarded = {},
	}
end

-- Exposé pour les tests et DataHealth.
DataSchema.dialogueDefaults = dialogueDefaults

-- Contenu du champ de la version 10 pour un joueur neuf : aucune spécialisation choisie. Source unique pour
-- `default` et la migration 10. Le vide est sûr : il ne donne aucun bonus et ne retire rien.
local function specializationDefaults(): { [string]: any }
	return {
		specialization = "",
	}
end

-- Exposé pour les tests et DataHealth.
DataSchema.specializationDefaults = specializationDefaults

-- Contenu des champs de la version 11 pour un joueur neuf : rien de choisi, rien de gagné, rien à payer.
-- `lastSafe` n'y est pas : il reste absent tant que le joueur ne s'est reposé nulle part.
local function worldDefaults(): { [string]: any }
	return {
		storyFlags = {},
		mark = { design = 1, shards = 0, hidden = false },
		factions = { public = "", hidden = "", ranks = {}, suspicion = 0 },
		friendship = {},
		townStorage = {},
		crime = { state = "innocent", bounty = 0, sentence = 0 },
		mentor = { master = 0, apprentices = {}, techniques = {} },
		guildId = "",
		pages = {},
		collection = {},
	}
end

DataSchema.worldDefaults = worldDefaults

-- Contenu du champ de la version 12 pour un joueur neuf : arbre vide, rien de converti.
local function treeDefaults(): { [string]: any }
	return {
		arbre = { converti = false, noeuds = {} },
	}
end

DataSchema.treeDefaults = treeDefaults

local function size(map: any): number
	local count = 0
	if type(map) == "table" then
		for _ in map do
			count += 1
		end
	end
	return count
end

-- Objets du sac et des coffres de ville : c'est ce total que `MAX_ITEMS` borne.
function DataSchema.bagCount(data: any): number
	local total = size(data.items)
	if type(data.townStorage) == "table" then
		for _, vault in data.townStorage do
			if type(vault) == "table" then
				total += size(vault.items)
			end
		end
	end
	return total
end

-- Déplace l'ancien coffre personnel dans le coffre du Val d'Aube, sans rien perdre ni rien juger : une
-- quantité anormale est déplacée telle quelle, DataHealth la traite ensuite. Un coffre qui n'est pas une
-- table reste en place (il sera signalé). `storage` reste un champ vide : HouseService le lit encore.
local function moveStorage(data: { [string]: any })
	local storage = data.storage
	if type(storage) ~= "table" or type(data.townStorage) ~= "table" or next(storage) == nil then
		return
	end
	local vault = data.townStorage[DataSchema.HOME_TOWN]
	if type(vault) ~= "table" then
		vault = DataSchema.emptyVault()
		data.townStorage[DataSchema.HOME_TOWN] = vault
	end
	local materials = vault.materials
	if type(materials) ~= "table" then
		materials = {}
		vault.materials = materials
	end
	for key, count in storage do
		local held = materials[key]
		materials[key] = if type(held) == "number" and type(count) == "number"
			then held + count
			else count
	end
	data.storage = {}
end

local function deepCopy(value: any): any
	if type(value) ~= "table" then
		return value
	end
	local copy: { [any]: any } = {}
	for k, v in value :: { [any]: any } do
		copy[k] = deepCopy(v)
	end
	return copy
end

-- Entier dans [min, max]. NaN échoue à chaque comparaison, et les infinis dépassent toujours une borne finie.
local function isIntegerIn(value: any, min: number, max: number): boolean
	return type(value) == "number" and value >= min and value <= max and math.floor(value) == value
end

local function isNumberIn(value: any, min: number, max: number): boolean
	return type(value) == "number" and value >= min and value <= max
end

local function isTextUpTo(value: any, maxLength: number): boolean
	return type(value) == "string" and #value <= maxLength
end

-- Identifiant non vide et de longueur bornée : une clé de table ou un nom sans séparateur ni texte libre.
local function isId(value: any): boolean
	return type(value) == "string" and #value > 0 and #value <= DataSchema.LIMITS.idLength
end

local function countEntries(map: { [any]: any }): number
	local count = 0
	for _ in map do
		count += 1
	end
	return count
end

-- Table dont les clés sont des identifiants (au plus `maxEntries`) et dont chaque valeur passe `isValue`.
local function isMapOf(value: any, maxEntries: number, isValue: (any) -> boolean): boolean
	if type(value) ~= "table" then
		return false
	end
	local map = value :: { [any]: any }
	if countEntries(map) > maxEntries then
		return false
	end
	for key, item in map do
		if not isId(key) or not isValue(item) then
			return false
		end
	end
	return true
end

local function isFlag(value: any): boolean
	return type(value) == "boolean"
end

local function isCounter(value: any): boolean
	return isIntegerIn(value, 0, DataSchema.LIMITS.counter)
end

local function isDay(value: any): boolean
	return isIntegerIn(value, 0, DataSchema.LIMITS.day)
end

local function isVolume(value: any): boolean
	return isNumberIn(value, 0, 1)
end

-- Achats : « p=<id1>,<id2>|<droits> » (Receipt.serialize), ou chaîne vide pour un joueur neuf.
-- La mémoire des reçus est bornée : plus de receiptIds identifiants serait une sauvegarde gonflée.
local function isMonetisation(text: any): boolean
	if type(text) ~= "string" or #text > DataSchema.LIMITS.monetisationText then
		return false
	end
	if text == "" then
		return true
	end
	if string.sub(text, 1, 2) ~= "p=" then
		return false
	end
	local bar = string.find(text, "|", 1, true)
	if bar == nil then
		return false
	end
	local ids = string.sub(text, 3, bar - 1)
	local count = 0
	if ids ~= "" then
		count = 1
		for _ in string.gmatch(ids, ",") do
			count += 1
		end
	end
	return count <= DataSchema.LIMITS.receiptIds
end

-- Exposé pour DataHealth, qui refuse de réparer un champ de droits ou d'achats invalide.
DataSchema.isMonetisation = isMonetisation

local function isDailyReward(value: any): boolean
	return type(value) == "table"
		and isIntegerIn(value.lastClaimDay, -1, DataSchema.LIMITS.day)
		and isCounter(value.streak)
end

local function isTutorial(value: any): boolean
	local L = DataSchema.LIMITS
	return type(value) == "table"
		and isIntegerIn(value.index, 0, L.step)
		and type(value.skipped) == "boolean"
		and isMapOf(value.done, L.doneEntries, isFlag)
end

local function isMainQuest(value: any): boolean
	local L = DataSchema.LIMITS
	return type(value) == "table"
		and (value.current == nil or isId(value.current))
		and isIntegerIn(value.index, 0, L.step)
		and isIntegerIn(value.count, 0, L.step)
		and isMapOf(value.done, L.doneEntries, isFlag)
end

local function isReputationEntry(entry: any): boolean
	return type(entry) == "table"
		and isCounter(entry.points)
		and isDay(entry.day)
		and isCounter(entry.gained)
		and isCounter(entry.lost)
end

local function isMastery(entry: any): boolean
	return type(entry) == "table"
		and isIntegerIn(entry.level, 1, DataSchema.LIMITS.masteryLevel)
		and isCounter(entry.xp)
end

local function isSeason(value: any): boolean
	local L = DataSchema.LIMITS
	return type(value) == "table"
		and isTextUpTo(value.seasonId, L.idLength)
		and isCounter(value.xp)
		and isDay(value.day)
		and isMapOf(value.dayXp, L.groupEntries, isCounter)
		and isMapOf(value.claimedFree, L.seasonTiers, isFlag)
		and isMapOf(value.claimedPremium, L.seasonTiers, isFlag)
end

local function isSettings(value: any): boolean
	if type(value) ~= "table" then
		return false
	end
	local acc = value.accessibility
	-- L'échelle de texte réelle va de 0,9 à 1,3 ; des bornes plus larges évitent de refuser une future valeur.
	return type(acc) == "table"
		and isId(acc.colorblind)
		and isNumberIn(acc.textScale, 0.5, 2)
		and type(acc.reduceMotion) == "boolean"
		and type(acc.subtitles) == "boolean"
		and type(acc.highContrast) == "boolean"
		and isMapOf(value.audioMix, DataSchema.LIMITS.groupEntries, isVolume)
		and isId(value.quality)
end

-- Plan de maison : texte non vide, borné, qui commence par le niveau. Seule la forme est vérifiée ici ;
-- la validité complète (meubles, porte, rotation) relève de HousePlan.decode, appelé par HouseService.
local function isHouse(text: any): boolean
	return type(text) == "string"
		and #text > 0
		and #text <= DataSchema.LIMITS.houseText
		and string.match(text, "^%d+") ~= nil
end

-- Exposé pour DataHealth, qui refuse de réparer un plan de maison illisible (un meuble payé serait perdu).
DataSchema.isHouse = isHouse

-- Coffre : au plus storageEntries objets, chacun avec une quantité entière positive ou nulle.
local function isStorage(value: any): boolean
	return isMapOf(value, DataSchema.LIMITS.storageEntries, isCounter)
end

-- Spécialisation : « » (aucune) ou un identifiant borné. Le schéma ne charge pas DestinyTuning : un identifiant
-- inconnu mais bien formé reste accepté, et DestinyBalance le refuse sans planter.
local function isSpecialization(value: any): boolean
	return type(value) == "string" and (value == "" or isId(value))
end

-- Dernier lieu visité : identifiant borné, jamais vide (absent = aucun).
local function isLastPlace(value: any): boolean
	return type(value) == "string" and isId(value)
end

-- Points du panneau du destin (XP de branche) : nombre fini, positif ou nul, et borné par un compteur.
-- Une valeur NaN ou infinie ne passe ni la borne basse ni la haute, donc elle est refusée.
local function isBranchPoints(value: any): boolean
	return isNumberIn(value, 0, DataSchema.LIMITS.counter)
end

-- Récompenses de dialogue : liste séquentielle (pas de trou, pas de clé autre qu'un indice) d'identifiants
-- textuels, bornée. Un doublon est toléré ici : DataHealth le retire avant la validation.
local function isDialogueRewarded(value: any): boolean
	if type(value) ~= "table" then
		return false
	end
	local list = value :: { any }
	if countEntries(list) ~= #list or #list > DataSchema.LIMITS.dialogueRewards then
		return false
	end
	for _, id in list do
		if not isId(id) then
			return false
		end
	end
	return true
end

-- Liste des succès : une table séquentielle (pas de trou, pas de clé autre qu'un indice) de compteurs.
local function isAchievements(value: any): boolean
	if type(value) ~= "table" then
		return false
	end
	local list = value :: { any }
	if countEntries(list) ~= #list or #list > DataSchema.LIMITS.achievements then
		return false
	end
	for _, item in list do
		if not isCounter(item) then
			return false
		end
	end
	return true
end

-- Nom affiché (artisan, objet) : texte non vide, borné, sans caractère de contrôle.
local function isName(value: any): boolean
	return type(value) == "string"
		and #value > 0
		and #value <= DataSchema.LIMITS.nameBytes
		and string.find(value, "%c") == nil
end

-- Liste sans trou d'au plus `max` valeurs qui passent `isValue`.
local function isList(value: any, max: number, isValue: (any) -> boolean): boolean
	if type(value) ~= "table" then
		return false
	end
	local list = value :: { any }
	if countEntries(list) ~= #list or #list > max then
		return false
	end
	for _, item in list do
		if not isValue(item) then
			return false
		end
	end
	return true
end

local function isHistoryLine(value: any): boolean
	return type(value) == "string"
		and #value > 0
		and #value <= DataSchema.LIMITS.historyLineBytes
		and string.find(value, "%c") == nil
end

DataSchema.isName = isName
DataSchema.isHistoryLine = isHistoryLine

-- Un objet unique, où qu'il soit rangé. Les champs facultatifs sont bornés quand ils sont présents.
local function isItem(item: any): boolean
	local L = DataSchema.LIMITS
	if type(item) ~= "table" then
		return false
	end
	return isTextUpTo(item.defId, L.defIdLength)
		and isTextUpTo(item.rarity, L.idLength)
		and isNumberIn(item.power, -L.counter, L.counter)
		and type(item.damaged) == "boolean"
		and isIntegerIn(item.itemLevel, 0, L.counter)
		and (item.durability == nil or isIntegerIn(item.durability, 0, L.durabilityMax))
		and (item.upgrade == nil or isIntegerIn(item.upgrade, 0, L.upgradeMax))
		and (item.smithName == nil or isName(item.smithName))
		and (item.givenName == nil or isName(item.givenName))
		and (item.history == nil or isList(item.history, L.historyLines, isHistoryLine))
		and (item.storyItem == nil or type(item.storyItem) == "boolean")
		and (item.quality == nil or isIntegerIn(item.quality, 0, L.qualityMax))
		and (item.chef == nil or isIntegerIn(item.chef, 1, L.counter))
		and (item.serie == nil or isIntegerIn(item.serie, 0, 100))
end

DataSchema.isItem = isItem

local function isOption(value: any): boolean
	return type(value) == "boolean"
		or isNumberIn(value, -DataSchema.LIMITS.counter, DataSchema.LIMITS.counter)
		or isTextUpTo(value, DataSchema.LIMITS.optionText)
end

-- Renvoie le nom du premier champ de la version 11 invalide, ou nil. `items` sert à refuser un objet rangé
-- à deux endroits et à compter tous les objets du profil ensemble.
local function worldProblem(d: { [string]: any }): string?
	local L = DataSchema.LIMITS
	local function isFlagValue(value: any): boolean
		return isTextUpTo(value, L.flagValue)
	end
	if not isMapOf(d.storyFlags, L.storyFlags, isFlagValue) then
		return "invalid storyFlags"
	end
	local mark = d.mark
	if
		type(mark) ~= "table"
		or not isIntegerIn(mark.design, 1, L.markDesigns)
		or not isIntegerIn(mark.shards, 0, L.markShards)
		or type(mark.hidden) ~= "boolean"
	then
		return "invalid mark"
	end
	local factions = d.factions
	if
		type(factions) ~= "table"
		or not (factions.public == "" or isId(factions.public))
		or not (factions.hidden == "" or isId(factions.hidden))
		or not isIntegerIn(factions.suspicion, 0, L.suspicion)
		or not isMapOf(factions.ranks, L.factions, function(rank: any): boolean
			return isIntegerIn(rank, 0, L.factionRank)
		end)
	then
		return "invalid factions"
	end
	if
		not isMapOf(d.friendship, L.friends, function(tier: any): boolean
			return isIntegerIn(tier, 0, L.friendTier)
		end)
	then
		return "invalid friendship"
	end
	local crime = d.crime
	if
		type(crime) ~= "table"
		or DataSchema.CRIME_STATES[crime.state] ~= true
		or not isCounter(crime.bounty)
		or not isCounter(crime.sentence)
	then
		return "invalid crime"
	end
	local mentor = d.mentor
	local function isUserId(value: any): boolean
		return isIntegerIn(value, -2 ^ 53, 2 ^ 53)
	end
	if
		type(mentor) ~= "table"
		or not isUserId(mentor.master)
		or not isList(mentor.apprentices, L.apprentices, isUserId)
		or not isList(mentor.techniques, L.techniques, isId)
	then
		return "invalid mentor"
	end
	if not (d.guildId == "" or isId(d.guildId)) then
		return "invalid guildId"
	end
	local safe = d.lastSafe
	if safe ~= nil then
		if
			type(safe) ~= "table"
			or not isNumberIn(safe.x, -1e7, 1e7)
			or not isNumberIn(safe.y, -1e7, 1e7)
			or not isNumberIn(safe.z, -1e7, 1e7)
			or (safe.place ~= nil and not isId(safe.place))
		then
			return "invalid lastSafe"
		end
	end
	if not isMapOf(d.pages, L.pages, isFlag) then
		return "invalid pages"
	end
	if not isMapOf(d.collection, L.collection, isFlag) then
		return "invalid collection"
	end
	local options = d.settings.options
	if options ~= nil and not isMapOf(options, L.options, isOption) then
		return "invalid settings"
	end

	local towns = d.townStorage
	if type(towns) ~= "table" or countEntries(towns) > L.towns then
		return "invalid townStorage"
	end
	local total = countEntries(d.items)
	local seen: { [string]: boolean } = {}
	for cityId, vault in towns :: { [any]: any } do
		if
			not isId(cityId)
			or type(vault) ~= "table"
			or not isMapOf(vault.materials, L.townStacks, isCounter)
			or not isMapOf(vault.consumables, L.townStacks, isCounter)
			or type(vault.items) ~= "table"
			or countEntries(vault.items) > L.townItems
		then
			return "invalid townStorage"
		end
		for uid, item in vault.items :: { [any]: any } do
			if not isId(uid) or not isItem(item) then
				return "invalid townStorage item"
			end
			if seen[uid] or d.items[uid] ~= nil then
				return "duplicate item"
			end
			seen[uid] = true
			total += 1
		end
	end
	if total > DataSchema.MAX_ITEMS then
		return "too many items"
	end

	-- Lots d'objets tombés et attente : mêmes objets, donc mêmes règles, et aucun à deux endroits.
	for uid in d.items do
		seen[uid] = true
	end
	local outside = 0
	local function unique(uid: any, item: any): boolean
		if not isId(uid) or seen[uid] or not isItem(item) then
			return false
		end
		seen[uid] = true
		outside += 1
		return true
	end
	local fallen = crime.fallen
	if fallen ~= nil then
		if type(fallen) ~= "table" or countEntries(fallen) > L.fallenLots then
			return "invalid fallen"
		end
		for lotId, lot in fallen :: { [any]: any } do
			if
				not isId(lotId)
				or type(lot) ~= "table"
				or type(lot.goods) ~= "table"
				or type(lot.killer) ~= "number"
				or type(lot.at) ~= "number"
			then
				return "invalid fallen lot"
			end
			for _, good in lot.goods :: { [any]: any } do
				if type(good) ~= "table" or not GOOD_KINDS[good.kind] or not isId(good.id) then
					return "invalid fallen good"
				end
				if good.kind == "item" then
					if not unique(good.id, good.item) then
						return "invalid fallen item"
					end
				elseif good.kind == "book" then
					if type(good.book) ~= "table" or type(good.book.classId) ~= "string" then
						return "invalid fallen book"
					end
				elseif not isIntegerIn(good.count, 1, L.counter) then
					return "invalid fallen count"
				end
			end
		end
	end
	local waiting = d.attente
	if waiting ~= nil then
		if
			type(waiting) ~= "table"
			or type(waiting.items) ~= "table"
			or type(waiting.books) ~= "table"
		then
			return "invalid attente"
		end
		for uid, item in waiting.items :: { [any]: any } do
			if not unique(uid, item) then
				return "invalid attente item"
			end
		end
		for bookId, book in waiting.books :: { [any]: any } do
			if not isId(bookId) or type(book) ~= "table" or type(book.classId) ~= "string" then
				return "invalid attente book"
			end
		end
	end
	if outside > L.outsideItems then
		return "too many items outside the bag"
	end
	return nil
end

-- ---- Quêtes rares, boutiques louées, coffre de guilde, contrats ----------------------------------

-- Majorant de la taille JSON d'une valeur, ou nil si un DataStore ne peut pas l'écrire (ou trop profonde).
local function jsonSize(value: any, depth: number): number?
	local kind = type(value)
	if kind == "string" then
		local _, escaped = string.gsub(value, '[%c"\\]', "")
		return #value + 5 * escaped + 2
	elseif kind == "number" then
		return if value == value and math.abs(value) ~= math.huge then 24 else nil
	elseif kind == "boolean" then
		return 5
	elseif kind ~= "table" or depth >= DataSchema.LIMITS.pendingDepth then
		return nil
	end
	local total = 2
	for key, child in value :: { [any]: any } do
		local a, b = jsonSize(key, depth + 1), jsonSize(child, depth + 1)
		if a == nil or b == nil then
			return nil
		end
		total += a + b + 2
	end
	return total
end

function DataSchema.jsonSize(value: any): number?
	return jsonSize(value, 0)
end

-- Entier exact positif : les dates (os.time) et les numéros d'opération dépassent `LIMITS.counter`.
local function isWhole(value: any): boolean
	return isIntegerIn(value, 0, 2 ^ 53)
end

local function isShort(value: any): boolean
	return isTextUpTo(value, DataSchema.LIMITS.pendingText)
end

local function optional(value: any, isValue: (any) -> boolean): boolean
	return value == nil or isValue(value)
end

local function isTable(value: any): boolean
	return type(value) == "table"
end

local function isShortMap(value: any, max: number?, isValue: (any) -> boolean): boolean
	if type(value) ~= "table" or (max ~= nil and countEntries(value) > max) then
		return false
	end
	for key, item in value :: { [any]: any } do
		if not isShort(key) or not isValue(item) then
			return false
		end
	end
	return true
end

-- Écus et marchandises engagés ou en dépôt. La fiche d'un objet n'est pas rejugée ici (elle était valide en
-- sortant du sac). Aucune borne de longueur : une liste trop longue doit pouvoir être vidée par le joueur.
local function isBundle(value: any): boolean
	return type(value) == "table"
		and optional(value.ecus, isWhole)
		and optional(value.goods, function(goods: any): boolean
			return isShortMap(goods, nil, isWhole)
		end)
		and optional(value.details, function(details: any): boolean
			return isShortMap(details, nil, isTable)
		end)
end

local function isRareState(value: any): boolean
	local L = DataSchema.LIMITS
	if type(value) ~= "table" then
		return false
	end
	local active = value.active
	return isList(value.jours, L.rareDays, isDay)
		and isCounter(value.semaine)
		and isCounter(value.derniere)
		and isMapOf(value.faites, L.rareDone, function(done: any): boolean
			return type(done) == "table" and isDay(done.jour) and isId(done.issue)
		end)
		and (
			active == nil
			or (
				type(active) == "table"
				and isId(active.id)
				and isWhole(active.debut)
				and isWhole(active.fin)
				and isIntegerIn(active.index, 1, L.counter)
				and isCounter(active.count)
			)
		)
end

local function isShopOp(op: any): boolean
	return type(op) == "table"
		and isShort(op.id)
		and isShort(op.player)
		and isShort(op.kind)
		and isShort(op.town)
		and optional(op.stall, isShort)
		and optional(op.listing, isShort)
		and optional(op.itemKey, isShort)
		and optional(op.name, isShort)
		and optional(op.quantity, isWhole)
		and optional(op.unitPrice, isWhole)
		and optional(op.vip, isFlag)
		and optional(op.classes, function(classes: any): boolean
			-- Une entrée par livre possédé (au plus 1000, voir `validate`).
			return isList(classes, 1000, isShort)
		end)
		and isBundle(op.escrow)
		and isWhole(op.at)
end

local function isWant(want: any): boolean
	return type(want) == "table"
		and isShort(want.kind)
		and isShort(want.id)
		and optional(want.minRarity, isShort)
		and optional(want.minLevel, isWhole)
		and optional(want.forged, isFlag)
end

local function isContractOp(op: any): boolean
	return type(op) == "table"
		and isShort(op.id)
		and isShort(op.player)
		and isShort(op.kind)
		and isShort(op.town)
		and optional(op.contractId, isShort)
		and optional(op.want, isWant)
		and optional(op.quantity, isWhole)
		and optional(op.unitPrice, isWhole)
		and optional(op.duration, isWhole)
		and optional(op.vip, isFlag)
		and isBundle(op.escrow)
		and isWhole(op.at)
end

local function isGuildOp(op: any): boolean
	return type(op) == "table"
		and isShort(op.id)
		and isWhole(op.seq)
		and isWhole(op.floor)
		and isShort(op.kind)
		and isShort(op.guild)
		and optional(op.ecus, isWhole)
		and optional(op.itemKey, isShort)
		and optional(op.quantity, isWhole)
		and optional(op.detail, isTable)
end

local function isAuctionOp(op: any): boolean
	return type(op) == "table"
		and isShort(op.id)
		and isShort(op.player)
		and isShort(op.kind)
		and isShort(op.town)
		and optional(op.lotId, isShort)
		and optional(op.itemKey, isShort)
		and optional(op.quantity, isWhole)
		and optional(op.price, isWhole)
		and optional(op.duration, isWhole)
		and optional(op.vip, isFlag)
		and isBundle(op.escrow)
		and isWhole(op.at)
end

-- Boutiques et contrats : { seq, ops, towns, depot }. `opsRequired` : les contrats ne recréent pas `ops`.
local function isHeldState(value: any, isOp: (any) -> boolean, opsRequired: boolean): boolean
	local L = DataSchema.LIMITS
	local function ops(map: any): boolean
		return isShortMap(map, L.pendingOps, isOp)
	end
	return type(value) == "table"
		and optional(value.seq, isWhole)
		and (if opsRequired then ops(value.ops) else optional(value.ops, ops))
		and optional(value.towns, function(towns: any): boolean
			return isShortMap(towns, L.pendingTowns, isFlag)
		end)
		and optional(value.depot, function(depot: any): boolean
			return isShortMap(depot, L.pendingTowns, isBundle)
		end)
end

local PENDING_CHECKS: { [string]: (any) -> boolean } = {
	quetesRares = isRareState,
	boutiques = function(value: any): boolean
		return isHeldState(value, isShopOp, false)
	end,
	guildOutbox = function(value: any): boolean
		return type(value) == "table"
			and isWhole(value.seq)
			and isShortMap(value.ops, DataSchema.LIMITS.pendingOps, isGuildOp)
	end,
	contratsJoueurs = function(value: any): boolean
		return isHeldState(value, isContractOp, true)
	end,
	encheres = function(value: any): boolean
		return isHeldState(value, isAuctionOp, true)
	end,
	factionOutbox = function(value: any): boolean
		local function isGift(op: any): boolean
			return type(op) == "table"
				and isShort(op.id)
				and isWhole(op.seq)
				and isShort(op.city)
				and optional(op.ecus, isWhole)
				and optional(op.itemKey, isShort)
				and optional(op.quantity, isWhole)
		end
		return type(value) == "table" and isWhole(value.seq) and optional(value.op, isGift)
	end,
}

-- Nom du premier des quatre champs qui est invalide, ou nil. Un champ absent est toujours accepté.
function DataSchema.pendingProblem(d: any): string?
	for _, name in DataSchema.PENDING_FIELDS do
		local value = d[name]
		if value ~= nil then
			if jsonSize(value, 0) == nil or not PENDING_CHECKS[name](value) then
				return "invalid " .. name
			end
		end
	end
	return nil
end

-- Montures : { owned = { [id] = true }, chosen = id? }. Un identifiant inconnu d'un serveur plus ancien
-- est gardé.
function DataSchema.mountsValid(value: any): boolean
	if type(value) ~= "table" or (value.chosen ~= nil and type(value.chosen) ~= "string") then
		return false
	end
	if value.owned == nil then
		return true
	end
	if type(value.owned) ~= "table" then
		return false
	end
	local count = 0
	for id, held in value.owned do
		count += 1
		if type(id) ~= "string" or #id > 64 or held ~= true or count > 64 then
			return false
		end
	end
	return true
end

-- Éveil (logic/Eveil). Une épreuve ou une voie inconnue d'un serveur plus ancien est gardée.
function DataSchema.eveilValid(value: any): boolean
	local function small(map: any, check: (any) -> boolean): boolean
		if map == nil then
			return true
		end
		if type(map) ~= "table" then
			return false
		end
		local count = 0
		for id, entry in map do
			count += 1
			if type(id) ~= "string" or #id > 32 or count > 32 or not check(entry) then
				return false
			end
		end
		return true
	end
	local function counter(n: any): boolean
		return type(n) == "number" and n % 1 == 0 and n >= 0 and n <= 1000000
	end
	return type(value) == "table"
		and small(value.essais, function(entry: any): boolean
			return type(entry) == "table" and counter(entry.kills) and counter(entry.clears)
		end)
		and small(value.voies, function(voie: any): boolean
			return type(voie) == "string" and #voie <= 32
		end)
end

-- Une famille d'arme. Une famille ou une traînée inconnue d'un serveur plus ancien est gardée.
function DataSchema.weaponMasteryEntry(entry: any): boolean
	return type(entry) == "table"
		and type(entry.level) == "number"
		and entry.level % 1 == 0
		and entry.level >= 1
		and entry.level <= DataSchema.LIMITS.masteryLevel
		and type(entry.xp) == "number"
		and entry.xp >= 0
		and entry.xp <= DataSchema.LIMITS.counter
		and (entry.trainee == nil or (type(entry.trainee) == "string" and #entry.trainee <= 32))
end

-- Réserve et gravure : { obtenus = { [classe] = true }, livres = { [livre] = formule } }, 100 entrées au plus.
function DataSchema.reserveGravureValid(value: any): boolean
	if type(value) ~= "table" then
		return false
	end
	local function map(set: any, okValue: (any) -> boolean): boolean
		if set == nil then
			return true
		end
		if type(set) ~= "table" then
			return false
		end
		local count = 0
		for id, entry in set do
			count += 1
			if type(id) ~= "string" or #id > 64 or count > 100 or not okValue(entry) then
				return false
			end
		end
		return true
	end
	return map(value.obtenus, function(flag)
		return flag == true
	end) and map(value.livres, function(formula)
		return type(formula) == "string" and #formula >= 1 and #formula <= 64
	end)
end

-- Hospice : quatre nombres facultatifs, finis et positifs.
function DataSchema.hospiceValid(value: any): boolean
	if type(value) ~= "table" then
		return false
	end
	for _, key in { "blessure", "jour", "aides", "total" } do
		local n = value[key]
		if n ~= nil and not (type(n) == "number" and n >= 0 and n < 1e12) then
			return false
		end
	end
	return true
end

function DataSchema.experienceMetiersValid(value: any): boolean
	return value ~= nil and ProfilFacultatif.sain("experienceMetiers", value)
end

-- Maîtrise d'arme : au plus 64 familles, chacune lisible.
function DataSchema.weaponMasteryValid(value: any): boolean
	if type(value) ~= "table" then
		return false
	end
	local count = 0
	for id, entry in value do
		count += 1
		if
			type(id) ~= "string"
			or #id > 32
			or count > 64
			or not DataSchema.weaponMasteryEntry(entry)
		then
			return false
		end
	end
	return true
end

-- Renvoie le nom du problème de l'arbre (version 12), ou nil.
local function treeProblem(tree: any): string?
	if
		type(tree) ~= "table"
		or type(tree.converti) ~= "boolean"
		or type(tree.noeuds) ~= "table"
		or countEntries(tree.noeuds) > DataSchema.LIMITS.treeNodes
		or (tree.anciennesStats ~= nil and type(tree.anciennesStats) ~= "table")
	then
		return "invalid arbre"
	end
	return nil
end

-- Faux seulement si l'arbre est présent et refuse ces nœuds. Une erreur de l'arbre n'est pas un refus : elle
-- ne doit ni bloquer un joueur ni vider son arbre.
function DataSchema.nodesAccepted(noeuds: any): boolean
	local module = StatsAuto.arbre()
	if module == nil then
		return true
	end
	local ran, ok = pcall(module.valider, noeuds)
	return not ran or ok ~= false
end

-- Renvoie le nom du premier champ de la version 7 invalide, ou nil si tous sont valides.
-- Les champs sont obligatoires ici : `migrate` les a déjà ajoutés aux anciens profils.
local function extensionProblem(d: { [string]: any }): string?
	local L = DataSchema.LIMITS
	if not isDailyReward(d.dailyReward) then
		return "invalid dailyReward"
	end
	if not isTutorial(d.tutorial) then
		return "invalid tutorial"
	end
	if not isMainQuest(d.mainQuest) then
		return "invalid mainQuest"
	end
	local journal = d.questJournal
	if type(journal) ~= "table" or (journal.tracked ~= nil and not isId(journal.tracked)) then
		return "invalid questJournal"
	end
	if not isAchievements(d.achievements) then
		return "invalid achievements"
	end
	if not isMapOf(d.reputation, L.groupEntries, isReputationEntry) then
		return "invalid reputation"
	end
	if not isTextUpTo(d.loreJournal, L.loreText) then
		return "invalid loreJournal"
	end
	if not isMonetisation(d.monetisation) then
		return "invalid monetisation"
	end
	if not isSeason(d.season) then
		return "invalid season"
	end
	if not isSettings(d.settings) then
		return "invalid settings"
	end
	if not isMapOf(d.lootPity, L.groupEntries, isCounter) then
		return "invalid lootPity"
	end
	if not isMapOf(d.mastery, L.groupEntries, isMastery) then
		return "invalid mastery"
	end
	if not isTextUpTo(d.cinematicSeen, L.cinematicText) then
		return "invalid cinematicSeen"
	end
	if not isTextUpTo(d.patchNotesSeen, L.patchText) then
		return "invalid patchNotesSeen"
	end
	return nil
end

function DataSchema.new(defaults: Defaults): Schema
	local knownClasses: { [string]: boolean } = {}
	for _, id in defaults.classIds do
		knownClasses[id] = true
	end

	local function default(now: number): PlayerData
		local stats: { [string]: number } = {}
		for _, name in defaults.statNames do
			stats[name] = defaults.startingStatPoints
		end
		local profile: any = {
			schemaVersion = CURRENT_VERSION,
			createdAt = now,
			lastSeen = now,
			level = defaults.startingLevel,
			xp = 0,
			unspentPoints = defaults.pointsPerLevel * defaults.startingLevel,
			stats = stats,
			classId = nil,
			classChangedAt = 0,
			introSeen = false,
			skills = {},
			consumables = {},
			forgeLevel = 0,
			forgeXp = 0,
			materials = {},
			items = {},
			books = {},
			ecus = defaults.startingEcus,
			vip = { active = false, expiresAt = 0 },
			matchmaking = {
				equipmentScore = 0,
				questScore = 0,
				category = defaults.startingCategory,
			},
			discovered = {},
			quests = { active = {}, done = {} },
		}
		-- Les champs des versions 7 et 8 viennent des mêmes sources que les migrations 7 et 8.
		for key, value in extensionDefaults() do
			profile[key] = value
		end
		for key, value in houseDefaults() do
			profile[key] = value
		end
		for key, value in dialogueDefaults() do
			profile[key] = value
		end
		for key, value in specializationDefaults() do
			profile[key] = value
		end
		for key, value in worldDefaults() do
			profile[key] = value
		end
		for key, value in treeDefaults() do
			profile[key] = value
		end
		return profile :: PlayerData
	end

	-- migrations[n] transforme un profil de version n - 1 en profil de version n.
	local migrations: { [number]: (data: any, now: number) -> any } = {
		-- Version 0 : prototype d'avant la phase 3 (clés Level, Gold, LastSeen).
		[1] = function(data: any, now: number): any
			local base = default(now)
			local legacy = data :: { [string]: any }
			local level = legacy.Level
			if type(level) == "number" and level >= 1 and math.floor(level) == level then
				base.level = level
				base.unspentPoints = defaults.pointsPerLevel * level
			end
			local gold = legacy.Gold
			if type(gold) == "number" and gold >= 0 then
				base.ecus = math.floor(gold)
			end
			local lastSeen = legacy.LastSeen
			if type(lastSeen) == "number" then
				base.lastSeen = lastSeen
			end
			-- La forme v1 n'a ni livres ni date de changement de classe.
			local shaped = base :: any
			shaped.schemaVersion = 1
			shaped.books = nil
			shaped.classChangedAt = nil
			-- Avant la version 3, aucune stat n'avait de point de départ.
			for name in shaped.stats do
				shaped.stats[name] = 0
			end
			return shaped
		end,
		-- Version 2 (phase 5) : livres de classe et date du dernier changement de classe.
		[2] = function(data: any, _now: number): any
			local upgraded = data :: { [string]: any }
			upgraded.schemaVersion = 2
			upgraded.books = upgraded.books or {}
			upgraded.classChangedAt = upgraded.classChangedAt or 0
			return upgraded
		end,
		-- Version 3 : points de départ offerts dans chaque stat (10 par stat).
		[3] = function(data: any, _now: number): any
			local upgraded = data :: { [string]: any }
			upgraded.schemaVersion = 3
			local stats = upgraded.stats :: { [string]: number }
			for _, name in defaults.statNames do
				stats[name] = (stats[name] or 0) + defaults.startingStatPoints
			end
			return upgraded
		end,
		-- Version 4 : cinématique d'arrivée (jouée une seule fois par joueur).
		[4] = function(data: any, _now: number): any
			local upgraded = data :: { [string]: any }
			upgraded.schemaVersion = 4
			if upgraded.introSeen == nil then
				upgraded.introSeen = false
			end
			return upgraded
		end,
		-- Version 5 : forge, matériaux et objets fabriqués (phase 6).
		[5] = function(data: any, _now: number): any
			local upgraded = data :: { [string]: any }
			upgraded.schemaVersion = 5
			upgraded.forgeLevel = upgraded.forgeLevel or 0
			upgraded.forgeXp = upgraded.forgeXp or 0
			upgraded.materials = upgraded.materials or {}
			upgraded.items = upgraded.items or {}
			return upgraded
		end,
		-- Version 6 : artisanat hors forge et consommables (phase 7).
		[6] = function(data: any, _now: number): any
			local upgraded = data :: { [string]: any }
			upgraded.schemaVersion = 6
			upgraded.skills = upgraded.skills or {}
			upgraded.consumables = upgraded.consumables or {}
			return upgraded
		end,
		-- Version 7 : récompense quotidienne, tutoriel, quêtes, succès, réputation, monétisation,
		-- passe de saison, réglages, pitié du butin, maîtrise, cinématiques et notes de patch.
		-- Seuls les champs absents reçoivent leur valeur par défaut : rien d'existant n'est modifié.
		[7] = function(data: any, _now: number): any
			local upgraded = data :: { [string]: any }
			upgraded.schemaVersion = 7
			for key, value in extensionDefaults() do
				if upgraded[key] == nil then
					upgraded[key] = value
				end
			end
			return upgraded
		end,
		-- Version 8 : maison personnelle et coffre. Même règle : seuls les champs absents sont ajoutés, donc
		-- une maison déjà posée n'est jamais écrasée.
		[8] = function(data: any, _now: number): any
			local upgraded = data :: { [string]: any }
			upgraded.schemaVersion = 8
			for key, value in houseDefaults() do
				if upgraded[key] == nil then
					upgraded[key] = value
				end
			end
			return upgraded
		end,
		-- Version 9 : récompenses de dialogue déjà accordées, persistées (plus de mémoire RAM du serveur).
		-- Même règle : seul le champ absent reçoit sa valeur par défaut, rien d'existant n'est modifié.
		[9] = function(data: any, _now: number): any
			local upgraded = data :: { [string]: any }
			upgraded.schemaVersion = 9
			for key, value in dialogueDefaults() do
				if upgraded[key] == nil then
					upgraded[key] = value
				end
			end
			return upgraded
		end,
		-- Version 10 : spécialisation du panneau du destin. Même règle : seul le champ absent reçoit « »,
		-- et les points de `destiny` déjà gagnés ne sont pas touchés.
		[10] = function(data: any, _now: number): any
			local upgraded = data :: { [string]: any }
			upgraded.schemaVersion = 10
			for key, value in specializationDefaults() do
				if upgraded[key] == nil then
					upgraded[key] = value
				end
			end
			return upgraded
		end,
		-- Version 11 : histoire, marque, factions, amitiés, coffres de ville, crime, maître, guilde, carnet.
		-- Les champs absents sont ajoutés et l'ancien coffre passe au Val d'Aube. La maison, les objets et
		-- tout le reste sont gardés tels quels (les champs nouveaux des objets sont facultatifs).
		[11] = function(data: any, _now: number): any
			local upgraded = data :: { [string]: any }
			upgraded.schemaVersion = 11
			for key, value in worldDefaults() do
				if upgraded[key] == nil then
					upgraded[key] = value
				end
			end
			local settings = upgraded.settings
			if type(settings) == "table" and settings.options == nil then
				settings.options = {}
			end
			moveStorage(upgraded)
			return upgraded
		end,
		-- Version 12 : arbre de la marque. Seul le champ absent est ajouté, rien d'autre ne change : la
		-- conversion aux stats automatiques se fait en jeu (StatsAuto.convertir).
		[12] = function(data: any, _now: number): any
			local upgraded = data :: { [string]: any }
			upgraded.schemaVersion = 12
			for key, value in treeDefaults() do
				if upgraded[key] == nil then
					upgraded[key] = value
				end
			end
			return upgraded
		end,
	}

	local function migrate(raw: any, now: number): (PlayerData?, { string }, string?)
		local steps: { string } = {}
		if type(raw) ~= "table" then
			return nil, steps, "profile data is not a table"
		end
		local data: any = deepCopy(raw)
		local version = (data :: { [string]: any }).schemaVersion
		if version == nil then
			version = 0
		end
		if type(version) ~= "number" or math.floor(version) ~= version or version < 0 then
			return nil, steps, "invalid schemaVersion"
		end
		if version > CURRENT_VERSION then
			return nil, steps, "profile written by a newer version of the game"
		end
		-- Un profil vierge (table vide, jamais utilisé) reçoit simplement les valeurs par défaut.
		if next(data :: { [any]: any }) == nil then
			return default(now), steps, nil
		end
		for target = (version :: number) + 1, CURRENT_VERSION do
			local step = migrations[target]
			if step == nil then
				return nil, steps, "missing migration to version " .. tostring(target)
			end
			local ok, result = pcall(step, data, now)
			if not ok then
				return nil,
					steps,
					"migration to version " .. tostring(target) .. " failed: " .. tostring(result)
			end
			data = result
			table.insert(steps, string.format("v%d->v%d", target - 1, target))
		end
		return data :: PlayerData, steps, nil
	end

	-- L'infini passe le test « entier » (math.floor(inf) == inf) : il est donc refusé à part.
	local function isNonNegativeInteger(value: any): boolean
		return type(value) == "number"
			and value == value
			and value ~= math.huge
			and value >= 0
			and math.floor(value) == value
	end

	local function validate(data: any): (boolean, string?)
		if type(data) ~= "table" then
			return false, "not a table"
		end
		local d = data :: { [string]: any }
		if d.schemaVersion ~= CURRENT_VERSION then
			return false, "wrong schemaVersion"
		end
		if type(d.level) ~= "number" or d.level < 1 or math.floor(d.level) ~= d.level then
			return false, "invalid level"
		end
		if not isNonNegativeInteger(d.xp) then
			return false, "invalid xp"
		end
		if not isCounter(d.ecus) then
			return false, "invalid ecus"
		end
		if not isNonNegativeInteger(d.unspentPoints) then
			return false, "invalid unspentPoints"
		end
		if type(d.stats) ~= "table" then
			return false, "invalid stats"
		end
		local total = d.unspentPoints :: number
		-- Points totaux : 3 par niveau, plus les points de départ offerts dans chaque stat.
		local expectedTotal = defaults.pointsPerLevel * (d.level :: number)
			+ defaults.startingStatPoints * #defaults.statNames
		local cap = math.floor(expectedTotal * defaults.maxStatShare)
		local treeError = treeProblem(d.arbre)
		if treeError ~= nil then
			return false, treeError
		end
		local converted = d.arbre.converti == true
		for _, name in defaults.statNames do
			local points = (d.stats :: { [string]: any })[name]
			if not isNonNegativeInteger(points) then
				return false, "invalid stat " .. name
			end
			if (points :: number) > cap then
				return false, "stat above cap: " .. name
			end
			total += points :: number
		end
		if converted then
			-- Stats automatiques : rien n'est réparti à la main, et c'est l'arbre qui contrôle les nœuds.
			if d.unspentPoints ~= 0 then
				return false, "inconsistent point total"
			end
			for _, name in defaults.statNames do
				if d.stats[name] ~= defaults.startingStatPoints then
					return false, "allocated stat on converted profile: " .. name
				end
			end
			if not DataSchema.nodesAccepted(d.arbre.noeuds) then
				return false, "invalid arbre noeuds"
			end
		elseif total ~= expectedTotal then
			return false, "inconsistent point total"
		end
		if d.classId ~= nil and (type(d.classId) ~= "string" or not knownClasses[d.classId]) then
			return false, "invalid classId"
		end
		if type(d.introSeen) ~= "boolean" then
			return false, "invalid introSeen"
		end
		if d.equippedWeaponId ~= nil and type(d.equippedWeaponId) ~= "string" then
			return false, "invalid equipped weapon"
		end
		if d.equipment ~= nil then
			if type(d.equipment) ~= "table" then
				return false, "invalid equipment"
			end
			for slot, uid in d.equipment :: { [any]: any } do
				if type(slot) ~= "string" or type(uid) ~= "string" then
					return false, "invalid equipment slot"
				end
			end
		end
		if not isNonNegativeInteger(d.forgeLevel) or not isNonNegativeInteger(d.forgeXp) then
			return false, "invalid forge"
		end
		if type(d.materials) ~= "table" or type(d.items) ~= "table" then
			return false, "invalid inventory"
		end
		for materialId, count in d.materials :: { [any]: any } do
			if type(materialId) ~= "string" or not isCounter(count) then
				return false, "invalid material"
			end
		end
		local itemCount = 0
		for itemId, item in d.items :: { [any]: any } do
			itemCount += 1
			if type(itemId) ~= "string" or not isItem(item) then
				return false, "invalid item"
			end
		end
		if itemCount > DataSchema.MAX_ITEMS then
			return false, "too many items"
		end
		if type(d.skills) ~= "table" or type(d.consumables) ~= "table" then
			return false, "invalid crafting"
		end
		for activity, skill in d.skills :: { [any]: any } do
			if
				type(activity) ~= "string"
				or type(skill) ~= "table"
				or not isNonNegativeInteger(skill.level)
				or not isNonNegativeInteger(skill.xp)
				or not isNonNegativeInteger(skill.windowXp)
				or type(skill.windowStart) ~= "number"
			then
				return false, "invalid skill"
			end
		end
		for consumableId, count in d.consumables :: { [any]: any } do
			if type(consumableId) ~= "string" or not isCounter(count) then
				return false, "invalid consumable"
			end
		end
		if not isNonNegativeInteger(d.classChangedAt) then
			return false, "invalid classChangedAt"
		end
		if type(d.books) ~= "table" then
			return false, "invalid books"
		end
		local owned: { [string]: boolean } = {}
		local equippedCount = 0
		local bookCount = 0
		for bookId, book in d.books :: { [any]: any } do
			bookCount += 1
			if type(bookId) ~= "string" or bookId == "" or type(book) ~= "table" then
				return false, "invalid book"
			end
			if type(book.classId) ~= "string" or not knownClasses[book.classId] then
				return false, "invalid book class"
			end
			if owned[book.classId] then
				return false, "duplicate class book"
			end
			owned[book.classId] = true
			if book.state == "equipped" then
				equippedCount += 1
				if book.classId ~= d.classId then
					return false, "equipped book does not match class"
				end
			elseif book.state ~= "free" then
				return false, "invalid book state"
			end
		end
		if bookCount > 1000 then
			return false, "too many books"
		end
		if d.classId ~= nil and equippedCount ~= 1 then
			return false, "class without equipped book"
		end
		if d.classId == nil and equippedCount ~= 0 then
			return false, "equipped book without class"
		end
		local vip = d.vip
		if
			type(vip) ~= "table"
			or type(vip.active) ~= "boolean"
			or type(vip.expiresAt) ~= "number"
		then
			return false, "invalid vip"
		end
		local mm = d.matchmaking
		if
			type(mm) ~= "table"
			or type(mm.equipmentScore) ~= "number"
			or type(mm.questScore) ~= "number"
			or type(mm.category) ~= "string"
		then
			return false, "invalid matchmaking"
		end
		if d.market ~= nil then
			if type(d.market) ~= "table" then
				return false, "invalid market"
			end
			for cityId, held in d.market :: { [any]: any } do
				if
					type(cityId) ~= "string"
					or type(held) ~= "table"
					or not isNonNegativeInteger(held.ecus)
					or type(held.goods) ~= "table"
					or type(held.details) ~= "table"
				then
					return false, "invalid market deposit"
				end
				for itemKey, count in held.goods :: { [any]: any } do
					if type(itemKey) ~= "string" or not isNonNegativeInteger(count) then
						return false, "invalid market good"
					end
				end
			end
		end
		if d.shopBuys ~= nil then
			if type(d.shopBuys) ~= "table" then
				return false, "invalid shopBuys"
			end
			for key, entry in d.shopBuys :: { [any]: any } do
				if
					type(key) ~= "string"
					or type(entry) ~= "table"
					or not isNonNegativeInteger(entry.day)
					or not isNonNegativeInteger(entry.count)
				then
					return false, "invalid shopBuys entry"
				end
			end
		end
		if d.chests ~= nil then
			if type(d.chests) ~= "table" then
				return false, "invalid chests"
			end
			for key, readyAt in d.chests :: { [any]: any } do
				if type(key) ~= "string" or type(readyAt) ~= "number" then
					return false, "invalid chest entry"
				end
			end
		end
		if d.destiny ~= nil then
			if not isMapOf(d.destiny, DataSchema.LIMITS.destinyEntries, isBranchPoints) then
				return false, "invalid destiny"
			end
		end
		if d.discovered ~= nil then
			if type(d.discovered) ~= "table" then
				return false, "invalid discovered"
			end
			for placeId, found in d.discovered :: { [any]: any } do
				if type(placeId) ~= "string" or type(found) ~= "boolean" then
					return false, "invalid discovered place"
				end
			end
		end
		if d.quests ~= nil then
			local q = d.quests
			if type(q) ~= "table" or type(q.active) ~= "table" or type(q.done) ~= "table" then
				return false, "invalid quests"
			end
			for questId, progress in q.active :: { [any]: any } do
				if type(questId) ~= "string" or not isNonNegativeInteger(progress) then
					return false, "invalid active quest"
				end
			end
			for questId, done in q.done :: { [any]: any } do
				if type(questId) ~= "string" or type(done) ~= "boolean" then
					return false, "invalid done quest"
				end
			end
		end
		local extensionError = extensionProblem(d)
		if extensionError ~= nil then
			return false, extensionError
		end
		if not isHouse(d.house) then
			return false, "invalid house"
		end
		if not isStorage(d.storage) then
			return false, "invalid storage"
		end
		if not isDialogueRewarded(d.dialogueRewarded) then
			return false, "invalid dialogueRewarded"
		end
		if not isSpecialization(d.specialization) then
			return false, "invalid specialization"
		end
		if d.lastPlace ~= nil and not isLastPlace(d.lastPlace) then
			return false, "invalid lastPlace"
		end
		local worldError = worldProblem(d)
		if worldError ~= nil then
			return false, worldError
		end
		local pendingError = DataSchema.pendingProblem(d)
		if pendingError ~= nil then
			return false, pendingError
		end
		if d.mounts ~= nil and not DataSchema.mountsValid(d.mounts) then
			return false, "invalid mounts"
		end
		if d.maitriseArmes ~= nil and not DataSchema.weaponMasteryValid(d.maitriseArmes) then
			return false, "invalid maitriseArmes"
		end
		if d.reserveGravure ~= nil and not DataSchema.reserveGravureValid(d.reserveGravure) then
			return false, "invalid reserveGravure"
		end
		if d.hospice ~= nil and not DataSchema.hospiceValid(d.hospice) then
			return false, "invalid hospice"
		end
		-- Champs facultatifs des nouveaux systèmes (logic/ProfilFacultatif).
		for _, name in ProfilFacultatif.CHAMPS do
			if not ProfilFacultatif.sain(name, d[name]) then
				return false, "invalid " .. name
			end
		end
		return true, nil
	end

	return {
		currentVersion = CURRENT_VERSION,
		default = default,
		migrate = migrate,
		validate = validate,
	}
end

return DataSchema
