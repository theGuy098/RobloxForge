--!strict
-- Schéma versionné du profil joueur : valeurs par défaut, migrations, validation.
-- Logique pure : les réglages (noms de stats, points par niveau…) sont injectés.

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
	items: {
		[string]: {
			defId: string,
			itemLevel: number,
			rarity: string,
			power: number,
			damaged: boolean,
		},
	},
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
}

export type Schema = {
	currentVersion: number,
	default: (now: number) -> PlayerData,
	migrate: (raw: any, now: number) -> (PlayerData?, { string }, string?),
	validate: (data: any) -> (boolean, string?),
}

local CURRENT_VERSION = 10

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
}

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
		if not isNonNegativeInteger(d.ecus) then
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
		if total ~= expectedTotal then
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
			if type(materialId) ~= "string" or not isNonNegativeInteger(count) then
				return false, "invalid material"
			end
		end
		local itemCount = 0
		for itemId, item in d.items :: { [any]: any } do
			itemCount += 1
			if
				type(itemId) ~= "string"
				or type(item) ~= "table"
				or type(item.defId) ~= "string"
				or type(item.rarity) ~= "string"
				or type(item.power) ~= "number"
				or type(item.damaged) ~= "boolean"
				or not isNonNegativeInteger(item.itemLevel)
			then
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
			if type(consumableId) ~= "string" or not isNonNegativeInteger(count) then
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
