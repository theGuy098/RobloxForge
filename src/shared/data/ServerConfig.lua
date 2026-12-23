--!strict
-- Réglages serveur : persistance, sécurité des remotes, affectation par catégorie.
-- Les chiffres marqués (proposition) sont à valider (voir docs/serveurs.md).

export type Category = { id: string, minIndex: number }

export type ServerConfig = {
	storeName: string,
	sessionKeyPrefix: string,
	useLiveStoreInStudio: boolean,
	bootstrapWorld: boolean,
	features: { [string]: boolean },
	kickMessages: { [string]: string },
	remotes: {
		maxStrikes: number,
		strikeWindowSeconds: number,
		maxDrops: number,
		dropWindowSeconds: number,
	},
	matchmaking: {
		categories: { Category },
		hysteresis: number,
		serverSize: number,
		weightLevel: number,
		weightEquipment: number,
		weightQuest: number,
		levelScoreScale: number,
		questGain: number,
		questLoss: number,
		listingTtlSeconds: number,
		listingRefreshSeconds: number,
		mapName: string,
	},
	audit: { bufferSize: number },
}

local ServerConfig: ServerConfig = {
	storeName = "PlayerData_v1",
	sessionKeyPrefix = "Player_",
	useLiveStoreInStudio = false,
	-- Lieu sans Workspace.World : générer le continent depuis le code (voir BootstrapService).
	bootstrapWorld = true,
	-- Fonctions récentes, jamais validées en Studio : chacune se coupe ici sans toucher au code.
	features = {
		cliffWalls = true, -- parois de roche du plateau
		caveAmbience = true, -- ambiance des grottes
		music = true, -- musique par région (silencieuse tant qu'aucun asset n'est renseigné)
		dayNightWeather = true, -- cycle jour/nuit, météo et lumières du soir : images contrôlées aux six heures clés
		audioMix = false, -- groupes de volumes ; SfxController gère déjà les volumes
		bossTelegraph = false, -- annonces de phase et télégraphes des boss : à valider en Studio
		settingsScreen = false, -- panneau de réglages (à ouvrir via SettingsScreen.toggle)
		loadingScreen = false, -- écran de chargement avec astuces (fermeture auto 20 s)
		mounts = false, -- montures et planeur : champ de profil `mounts` à définir avant activation
		house = false, -- maison et coffre de stockage (profil v8)
		footsteps = false, -- bruits de pas (aucun son renseigné pour l'instant)
		preload = false, -- préchargement des assets en arrière-plan
		monsterModels = false, -- modèles 3D de monstres chargés à la demande : à valider en Studio
		leaderboards = false, -- classements (OrderedDataStore) : à valider en Studio
		death = false, -- mort (plan directeur §14.1) : XP et usure, jamais d'écus ; à valider en Studio
		atelier = false, -- réparer, fondre, améliorer, nommer (§15.6) : aucun écran pour l'instant
		hazards = false, -- brume, chaleur, froid, vent, marée... par région : à valider en Studio
		worldState = false, -- état commun à tous les serveurs (DataStore, MemoryStore)
		chantiers = false, -- grands chantiers des joueurs : dépend de `worldState`, pas encore d'écran
		cityAttacks = false, -- villes attaquées : dépend de `worldState`, sans monstres d'assaut pour l'instant
		story = false, -- histoire (prologue, chapitre 1) : demande aussi quests et dialogue
		interfaceGestures = false, -- gestes du corps à l'ouverture des pages : à voir en Studio
		emotes = false, -- roue des gestes et des phrases (touche O) : à voir en Studio
		-- La Fêlure s'ouvre : RiftService attend la place des éclats et l'ajout au sac, pas encore branché.
		rifts = false,
		trade = false, -- échanges : TradeService attend des fonctions atomiques d'inventaire (non écrites)
		keyBindings = false, -- remappage des touches (aucun contrôleur ne lit encore le registre)
		admin = false, -- console d'administration : inactive tant que AdminConfig.adminUserIds est vide
		training = false, -- mannequin d'entraînement + mode spectateur
		dialogue = false, -- arbres de dialogue serveur : à valider en Studio
		monetisation = false, -- achats : seulement après renseignement des productId (MonetisationData)
		quests = true, -- tutoriel, quête principale et quêtes secondaires : déroulés de bout en bout par les tests
		rewards = false, -- récompense quotidienne, succès, réputation : à valider en Studio
		cinematics = false, -- cinématiques (caméra scriptée) : à valider en Studio
		social = false, -- groupe + chat filtré (TextService) : à valider en Studio avant activation
		characterSheet = false, -- fiche du personnage (touche P) : à valider en Studio
		-- Correction du butin des monstres (LootTuning, quantités par tranche) : désactivée tant que la
		-- correction n'a pas été validée. Drapeau coupé = tirages identiques à ceux d'avant la correction.
		lootTuning = false,
		-- Évènements en direct : notes de patch et retours joueurs (filtrage TextService à valider en Studio).
		liveOps = false,
		-- Bandeau d'indice du tutoriel : dépend de `quests`, ne jamais l'activer seul.
		tutorialHints = true,
		-- Évènements mondiaux (boss mondial à horaire fixe, saisons) : annonce et bandeau, à valider en Studio.
		worldEvents = false,
		-- Guidage vers l'objectif de la quête principale (flèche à l'écran, passage gratuit par le passeur,
		-- désactivable). Dépend de `quests` : ne jamais l'activer seul. À valider en Studio.
		guide = true,
	},
	kickMessages = {
		sessionStartFailed = "Vos données sont momentanément indisponibles (sauvegarde en ligne injoignable ou session encore ouverte ailleurs). Réessayez dans quelques minutes.",
		sessionEnded = "Votre session a été reprise par un autre serveur.",
		dataInvalid = "Vos données sont dans un état inattendu. Aucun changement n'a été enregistré.",
		tooManyViolations = "Trop de requêtes invalides.",
	},
	-- Les excès de cadence (clics rapides) sont ignorés sans sanction ; seul un déluge de 300 requêtes
	-- ignorées en 10 s est traité comme une attaque.
	remotes = { maxStrikes = 8, strikeWindowSeconds = 60, maxDrops = 300, dropWindowSeconds = 10 },
	matchmaking = {
		categories = {
			{ id = "cendre", minIndex = 0 },
			{ id = "fer", minIndex = 25 },
			{ id = "argent", minIndex = 50 },
			{ id = "aube", minIndex = 75 },
		},
		hysteresis = 5,
		serverSize = 40, -- (proposition) « taille moyenne » du questionnaire
		weightLevel = 0.5,
		weightEquipment = 0.3,
		weightQuest = 0.2,
		levelScoreScale = 150,
		questGain = 8,
		questLoss = 4,
		listingTtlSeconds = 90,
		listingRefreshSeconds = 30,
		mapName = "ServerListings",
	},
	audit = { bufferSize = 500 },
}

return ServerConfig
