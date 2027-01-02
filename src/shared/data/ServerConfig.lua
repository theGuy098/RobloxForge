--!strict
-- Réglages serveur : persistance, sécurité des remotes, affectation par catégorie.
-- Les chiffres marqués (proposition) sont à valider (voir docs/serveurs.md).

export type Category = { id: string, minIndex: number }

-- Profil de démarrage : ce que les deux init lancent. Les noms sont ceux des modules, sans leur dossier.
export type Profile = {
	features: { string }, -- drapeaux allumés ; tous les autres sont éteints
	services: { string }, -- services sans drapeau à démarrer (server/init.server.lua)
	controllers: { string }, -- modules client sans drapeau à démarrer (client/init.client.lua)
	menu: boolean, -- menu d'arrivée avant d'entrer dans le monde
	slimeIntro: boolean, -- ancienne scène d'accueil du slime
	oldWorld: boolean, -- charge l'ancien monde de 3 072 studs (server/AncienMonde.lua, hors de la place)
	cycleSeconds: number?, -- durée d'un jour de jeu en secondes réelles ; nil = celle de DayNight (40 min)
	daySeconds: number?, -- part du cycle passée de jour (voir DayNight.Config)
	dayFrom: number?,
	dayTo: number?,
	storeName: string?, -- sauvegarde à part ; nil = celle du jeu
}

export type ServerConfig = {
	storeName: string,
	sessionKeyPrefix: string,
	useLiveStoreInStudio: boolean,
	bootstrapWorld: boolean,
	profile: string,
	profiles: { [string]: Profile },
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
	-- Profil lu par défaut. L'attribut `Profil` posé sur ReplicatedStorage.Shared (tools/studio/envoyer_code) gagne.
	profile = "balade",
	profiles = {}, -- remplis plus bas
	-- Tous les drapeaux, éteints : c'est le profil de démarrage qui allume (voir `profiles` plus bas).
	features = {
		cliffWalls = false, -- parois de roche du plateau
		caveAmbience = false, -- ambiance des grottes
		music = false, -- musique par région (silencieuse tant qu'aucun asset n'est renseigné)
		dayNightWeather = false, -- cycle jour/nuit, météo et lumières du soir : images contrôlées aux six heures clés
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
		atelier = false, -- réparer, fondre, améliorer, nommer (§15.6, AtelierPage) : à essayer en Studio
		hazards = false, -- brume, chaleur, froid, vent, marée... par région : à valider en Studio
		worldState = false, -- état commun à tous les serveurs (DataStore, MemoryStore)
		chantiers = false, -- grands chantiers des joueurs : dépend de `worldState`
		cityAttacks = false, -- villes attaquées : dépend de `worldState`
		story = false, -- histoire (prologue, chapitre 1) : demande aussi quests et dialogue
		interfaceGestures = false, -- gestes du corps à l'ouverture des pages : à voir en Studio
		emotes = false, -- roue des gestes et des phrases (touche O) : à voir en Studio
		-- La Fêlure s'ouvre : éclats à ramasser et monstres (RiftService) ; jamais vue dans Studio.
		rifts = false,
		trade = false, -- échanges (InventoryTransfer, EchangePage) : à valider en Studio à deux joueurs
		keyBindings = false, -- remappage des touches (aucun contrôleur ne lit encore le registre)
		admin = false, -- console d'administration : inactive tant que AdminConfig.adminUserIds est vide
		training = false, -- mannequin d'entraînement + mode spectateur
		dialogue = false, -- arbres de dialogue serveur : à valider en Studio
		monetisation = false, -- achats : seulement après renseignement des productId (MonetisationData)
		quests = false, -- tutoriel, quête principale et quêtes secondaires : déroulés de bout en bout par les tests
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
		tutorialHints = false,
		-- Évènements mondiaux (boss mondial à horaire fixe, saisons) : annonce et bandeau, à valider en Studio.
		worldEvents = false,
		-- Guidage vers l'objectif de la quête principale (flèche à l'écran, passage gratuit par le passeur,
		-- désactivable). Dépend de `quests` : ne jamais l'activer seul. À valider en Studio.
		guide = false,
		lightShafts = false, -- rayons entre les arbres et lueurs de forêt la nuit
		-- Téléportation depuis la carte, pour visiter vite pendant les essais : profil balade seulement, jamais dans le jeu.
		terrainContinent = false, -- sol du continent écrit autour des joueurs (TerrainContinent)
		horizon = false, -- montagnes lointaines (HorizonController)
		voyageLibre = false,
		dungeons = false, -- donjons : la Cave qui respire ; jamais vue dans Studio, à valider avant d'allumer
		audioBalade = false, -- ambiance sonore du Val d'Aube (AudioBaladeController), muette sans identifiants de sons
		coffres = false, -- un coffre par ville (champ townStorage), jamais vu dans Studio
		passeurs = false, -- voyage payant entre villes connues ; attend l'étiquette « Passeur » dans les villes
		bossEchelle = false, -- boss plus solide avec plusieurs joueurs (BossScaling) : à valider en Studio
		guilde = false, -- Tour de la Guilde : inscription, rangs, contrats ; jamais vue dans Studio
		reputation = false, -- page Liens : villes, factions, amis (ReputationService)
		amisPremieresHeures = false, -- douze amis de plus au Val et à Hautépine ; demande `reputation`
		ouverture = false, -- scène d'arrivée de 4 minutes, jamais vue en Studio
		pvp = false, -- combat entre joueurs selon la zone (plan §14.2) ; demande aussi `death`
		crime = false, -- crime, primes, chasseurs (plan §14.3)
		prison = false, -- peine, travail, évasion : attend les pièces étiquetées dans le monde
		mentor = false, -- maître et apprenti (plan §17, champ mentor) : sans écran pour l'instant
		habitantsVal = false, -- les 43 habitants du Val d'Aube (NpcValDAubeService) ; demande NpcService, jamais vus dans Studio
		gestesVie = false, -- récolte, cuisine, coffre, repos, marque : le corps fait le geste ; à voir en Studio
		water = false, -- nappes d'eau : courant, écume, éclats (EauController)
		verrouillage = false, -- bouton tactile de visée verrouillée : à voir sur téléphone
		statuts = false, -- brûlure, gel, poison, saignement posés par les finishers : à régler en Studio
		postesValDAube = false, -- repères invisibles : forge, atelier, boutique, livres, feu du Val d'Aube
		combatsVal = false, -- bêtes des repaires : combats de 4 à 7 s, deux attaquants à la fois ; demande `monstresVal`
		monstresVal = false, -- les 8 monstres du Val d'Aube (ReperesMonstresService) : à voir en Studio
		sonsActions = false, -- un son net par action (SfxController)
		barresVivantes = false, -- vie et énergie en rubans à côté des personnages (BarresVivantesController) : à voir en Studio
		histoireSecours = false, -- l'histoire ne bloque jamais : remplace ou saute ce qui ne tourne pas (StoryFlow.readiness)
		retoursCombat = false, -- expérience qui vole vers la marque, gros impacts, recharges lisibles (RetoursCombatController)
		recolte = false, -- gisements du Val d'Aube (GatherRegionService) ; jamais avec GatherService
		peche = false, -- pêche au Val d'Aube (PecheService)
		cuisine = false, -- cuisine et repas (RepasService) : dégâts, défense, expérience, vie rendue
		fauneAmbiance = false, -- petits animaux d'ambiance ; une espèce sans modèle installé ne paraît pas
		pageUnique = false, -- sac en liste et fiche, un seul bouton (PageListeFiche) : à voir sur téléphone
		forgeGestes = false, -- forge en cinq gestes : seule façon de faire une arme (ForgeGestesService)
		arbreMarque = false, -- stats automatiques et arbre de la marque ; la conversion du profil est définitive
		butinEnAttente = false, -- sac plein : l'équipement gagné est gardé de côté au lieu d'être perdu
		animMonstres = false, -- poses vivantes des monstres (logic/monstres/poses/Vivant) : à voir en Studio
		mobilierServices = false, -- meubles 3D autour des repères des services ; demande les modèles importés
		nomsAnglais = false, -- noms d'objets, de monstres, de gens et de quêtes en anglais (noms/NomsTables)
		reglagesSauves = false, -- langue, volumes, accessibilité et qualité gardés dans le profil (ReglagesService)
		repairesRoute = false, -- monstres vers Brèchemoulin et la capitale ; à allumer avec repairesSylve et monstresVal
		repairesSylve = false, -- monstres et bois autour de Hautépine
		repairesCote = false, -- bêtes et gisements de la Côte des Brisants et des Basses-Fanges ; avec `monstresVal`, `recolte`
		objets3D = false, -- vrais modèles en main et au prologue (ReplicatedStorage.ObjetsTenus, ObjetsHistoire) ; à voir en Studio
		chapitre4 = false, -- histoire : chapitres 4 à 8, joués côté serveur (demande story) ; jamais vus dans Studio
		donjonsChapitres = false, -- trois donjons des chapitres 3 à 5 (demande dungeons)
		donjonsFin = false, -- cinq donjons des chapitres 6 à 8 (demande dungeons)
		animMetiers = false, -- boire, manger, mélanger, parler, chute : le son tombe au choc ; demande gestesVie
		animAttaques = false, -- un geste par attaque de monstre et de boss ; demande animMonstres
		premiersPas = false, -- chaque système présenté une fois, but toujours écrit ; demande quests et guide
		animCompetences = false, -- un geste par compétence de classe (GestesClasse) ; jamais vu en jeu
		projetsGuilde = false, -- but et boss de la semaine au tableau de l'étage ; demande guildeJoueurs, etageGuilde, dungeons
		courrier = false, -- au retour : ventes, commandes, guilde, à récupérer ; lecture seule
		maitriseArmes = false, -- maniement par famille d'arme : titres, traînée, salut, +2 % au plus
		villesLointaines = false, -- villes posées : version légère au loin ; modèles à envoyer
		reserveGravure = false, -- gravure par formules sûres et livres rares mérités
		chambre = false, -- chambre du joueur, à part ; ChambreData.placeId = 0 : sur le même serveur
		voyage = false, -- carte à toucher, route au sol, brouillard, monture qui suit
		animDeplacement = false, -- nage, escalade, saut, blessé, allure selon l'arme
		eveil = false, -- épreuves du niveau 100 et voie à choisir (+3 % contre les monstres au plus)
		chefsOeuvre = false, -- pièces forgées hors pair, coût certain, aucun gain de force
		hospice = false, -- blessure longue après une mort, soins, aide aux malades
		chroniques = false, -- premiers du monde et pages personnelles
		marcheInfos = false, -- informateurs en ville : renseignements vrais contre des écus
		lieuxVivants = false, -- petits lieux des routes : feu, coffre, récolte, vue, voyageur
		travauxVilles = false, -- un petit travail par chapitre et des charrettes
		ressentiCombat = false, -- coup parfait, parade, esquive, coup final : écran, secousse, vibration
		bossDeMonde = false, -- boss de monde avec un corps, à heure fixe (avec bossTelegraph et terrainContinent)
		rythmeHistoire = false, -- chapitres 4 à 8 : quêtes plus généreuses (avec story et chapitre4)
		quetesRegions = false, -- quêtes secondaires des régions des chapitres 4 à 8 (avec story et chapitre4)
		experienceMetiers = false, -- forge, commerce, exploration et soins donnent aussi de l'expérience, plafonnée par jour
		fetesSaison = false, -- fêtes du calendrier : activités, page, récompense une fois par an
		decouvertes = false, -- 65 lieux à trouver et leur carnet ; demande terrainContinent
		sonVivant = false, -- ambiances par lieu et heure, priorité de la voix et du danger, volumes séparés
		confortLecture = false, -- daltonisme et taille du texte appliqués partout, en direct
		grandsRoles = false, -- corps et tenue fixes des grands rôles ; modèles à envoyer
		encheres = false, -- hôtel des ventes aux enchères par ville : mises, fin, remboursement des dépassés
		travauxVal = false, -- petits travaux du Val d'Aube à la place des chasses imposées ; demande story
		factionsVilles = false, -- une faction par ville : trésor, puissance, hiérarchie, étage ; guerres plus tard
		etageGuilde = false, -- étage de guilde à la Tour (plan §17.3) ; demande guildeJoueurs
		petitsObjets3d = false, -- petits objets modelés (outils, gisements, sac, héron) à la place des formes simples
		bossPhasesNouveaux = false, -- combats de 12 boss du monde ; demande bossTelegraph
		ambianceRegions = false, -- ambiance sonore et lumière propres à chaque région et ville
		contratsRegions = false, -- contrats de la Guilde hors du Val, niveaux 21 à 200 ; demande guilde
		gardes = false, -- gardes des villes, geôle et tableaux ; demande pvp, crime et prison (`prison` jamais sans lui)
		pnjVivants = false, -- habitants : gestes de métier complets au repos (NpcIdleController)
		presenceRecit = false, -- personnages présents selon l'avancée de chaque joueur (demande story)
		quetesRares = false, -- quêtes rares (QueteRareService) : attend le champ de profil du même nom
		boutiquesLouees = false, -- étals loués par les joueurs (BoutiqueLoueeService)
		guildeJoueurs = false, -- guildes de joueurs (GuildeJoueursService)
		contratsJoueurs = false, -- commandes entre joueurs (ContratJoueurService)
		ecranMort = false, -- écran de mort côté joueur ; demande death
		pageCompetences = false, -- page Compétences
		pageBoss = false, -- page Boss (BossConnusService)
		recolteRegions = false, -- gisements des six régions lointaines ; demande recolte
		pecheRegions = false, -- poissons de chaque région ; demande peche
		marqueAvantBras = false, -- marque sur l'avant-bras, caméra aux yeux, carte sortie du sac ; demande interfaceGestures et emotes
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

-- Socle d'un jeu avec sauvegarde : progression, sac, classes et pages. Aucun ne pose d'objet dans le monde.
local PLAYER_SERVICES = {
	"ServerCategoryService",
	"ProgressionService",
	"ClassService",
	"ForgeService",
	"CraftingService",
	"DestinyService",
	"LoadoutService",
	"ArmorModelService",
	"CombatActionService",
	"SkillService",
	"FinisherService",
	"NpcService",
	"ShopService",
}

local PLAYER_CONTROLLERS = {
	"State",
	"Hud",
	"LootToast",
	"StatusBar",
	"ZoneTitle",
	"BossBar",
	"Minimap",
	"DialoguePanel",
	"CombatController",
	"CombatHud",
	"VfxController",
	"MonsterVisuals",
	"SkillBar",
	"ArmorSkillBar",
	"NpcMarcheController",
	"NpcDetailController",
	"NpcVoiceController",
	"SfxController",
	"MapAnimController",
	"AmbientParticlesController",
	"PlayerMomentsController",
	"FinisherPlayer",
	"LightQualityController",
	"MouseLockController",
	"MovementController",
}

local function with(list: { string }, more: { string }): { string }
	local all = table.clone(list)
	for _, name in more do
		table.insert(all, name)
	end
	return all
end

ServerConfig.profiles = {
	-- Se promener dans le Val d'Aube : lumière, eau, végétation et réglages. Aucune sauvegarde n'est lue ni écrite.
	balade = {
		features = {
			"dayNightWeather",
			"lightShafts",
			"water",
			"settingsScreen",
			"audioBalade",
			"footsteps",
			"terrainContinent",
			"horizon",
			"voyageLibre",
		},
		services = { "AntiCheatService", "ErrorTelemetryService" },
		controllers = {
			"ExplorationController",
			"CarteController",
			"MapAnimController",
			"LightQualityController",
			"MovementController",
		},
		-- Demande du créateur : 6 minutes de jour, 2 minutes de nuit.
		cycleSeconds = 480,
		daySeconds = 360,
		dayFrom = 5,
		dayTo = 20,
		menu = false,
		slimeIntro = false,
		oldWorld = false,
	},
	-- Jalon 2 : les deux premières heures, au Val d'Aube.
	val_daube = {
		features = {
			"dayNightWeather",
			"lightShafts",
			"water",
			"settingsScreen",
			"audioBalade",
			"footsteps",
			"quests",
			"dialogue",
			"story",
			"guide",
			"death",
			"monsterModels",
			"interfaceGestures",
			"emotes",
		},
		services = with({ "AntiCheatService", "ErrorTelemetryService" }, PLAYER_SERVICES),
		controllers = PLAYER_CONTROLLERS,
		menu = true,
		slimeIntro = false,
		oldWorld = false,
	},
	-- Profil d'essai (08_PLAN.md) : val_daube, plus une étape à la fois. Sauvegarde à part, jamais celle du jeu. Se choisit
	-- avec l'attribut `Profil` = "tranche" dans une copie de la place.
	tranche = {
		storeName = "PlayerData_tranche_v1",
		features = {
			"dayNightWeather",
			"lightShafts",
			"water",
			"settingsScreen",
			"audioBalade",
			"footsteps",
			"quests",
			"dialogue",
			"story",
			"guide",
			"death",
			"monsterModels",
			"interfaceGestures",
			"emotes",
			"monstresVal",
			"postesValDAube",
			"habitantsVal",
			"tutorialHints",
			"sonsActions",
			"barresVivantes",
			"histoireSecours",
			"retoursCombat",
			"recolte",
			"peche",
			"cuisine",
			"pageUnique",
			"marqueAvantBras",
			"forgeGestes",
			"arbreMarque",
			"butinEnAttente",
			"mobilierServices",
			"reglagesSauves",
			"objets3D",
			"animMonstres",
			"terrainContinent",
			"dungeons",
			"bossTelegraph",
			"social",
			"repairesRoute",
			"repairesSylve",
			"music",
			"coffres",
			"passeurs",
			"guilde",
			"reputation",
			"ouverture",
			"combatsVal",
			"statuts",
			"verrouillage",
			"amisPremieresHeures",
			"atelier",
			"gestesVie",
			"fauneAmbiance",
			"nomsAnglais",
			"repairesCote",
		},
		services = with(
			{ "AntiCheatService", "ErrorTelemetryService", "MarketService" },
			PLAYER_SERVICES
		),
		controllers = PLAYER_CONTROLLERS,
		menu = true,
		slimeIntro = false,
		oldWorld = false,
	},
	-- L'ancien jeu (version 251 de la place), tel qu'il démarrait avant la refonte. Refusé dans la place Orrevane.
	ancien = {
		features = {
			"cliffWalls",
			"caveAmbience",
			"music",
			"dayNightWeather",
			"quests",
			"tutorialHints",
			"guide",
		},
		services = with({
			"AntiCheatService",
			"ErrorTelemetryService",
			"ChestService",
			"GatherService",
			"PoiService",
			"MarketService",
			"MapTeleportService",
			"RespawnService",
		}, PLAYER_SERVICES),
		controllers = with(PLAYER_CONTROLLERS, { "ChestController" }),
		menu = true,
		slimeIntro = true,
		oldWorld = true,
	},
}

-- Applique un profil : lui seul décide des drapeaux. Un nom inconnu garde le profil courant.
local function apply(name: string)
	local profile = ServerConfig.profiles[name]
	if profile == nil then
		warn("[RobloxForge] profil de démarrage inconnu : " .. name)
		return
	end
	ServerConfig.profile = name
	for flag in ServerConfig.features do
		ServerConfig.features[flag] = false
	end
	for _, flag in profile.features do
		assert(ServerConfig.features[flag] ~= nil, "drapeau inconnu dans un profil : " .. flag)
		ServerConfig.features[flag] = true
	end
	if profile.storeName ~= nil then
		ServerConfig.storeName = profile.storeName
	end
end

apply(ServerConfig.profile)
-- Hors de Roblox (tests Lune), `game` n'existe pas : le profil par défaut reste en place.
if game ~= nil then
	local chosen = ((script :: any).Parent.Parent :: Instance):GetAttribute("Profil")
	if type(chosen) == "string" and chosen ~= ServerConfig.profile then
		apply(chosen)
	end
end

return ServerConfig
