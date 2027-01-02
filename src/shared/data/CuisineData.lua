--!strict
-- Cuisine du Val d'Aube et repas partagé (plan directeur §15.4, §17.6, §23) : données seulement.
-- Quatre choix simples (base, garniture, cuisson, touche finale) donnent seize plats, tous réussis : on ne rate
-- pas par maladresse, on découvre. Le plat est fixé par la base et la garniture ; la cuisson et la touche changent
-- le goût (force du bonus, durée, bonus secondaire). Les ingrédients sont ceux de MaterialCatalog.
-- Les textes (noms, phrases) sont dans textes/Cuisine, sous les clés `cuisine_plat_<id>` et `cuisine_plat_<id>_phrase`.

export type Input = { id: string, count: number }
export type Choice = {
	id: string,
	inputs: { Input },
	-- Facteurs sur la force et sur la durée du bonus (1 = sans effet).
	amount: number,
	duration: number,
	-- Bonus secondaire (touche) : { stat = ..., amount = fraction }.
	stat2: string?,
	-- État bénéfique de StatusData donné en plus (garniture).
	status: string?,
	-- Secondes de cuisson (cuisson seulement).
	seconds: number?,
	-- Vrai : le panier du village peut fournir ces ingrédients.
	basket: boolean?,
	-- Statut d'apprentissage : niveau de métier demandé (le choix de base le plus simple vaut 1).
	level: number?,
}
export type Dish = {
	id: string,
	base: string,
	garniture: string,
	level: number,
	region: string,
}

local CuisineData = {}

-- Ordre des quatre étapes de l'écran.
CuisineData.steps = { "base", "garniture", "cuisson", "touche" }

-- Bonus de base d'un plat (fraction de la valeur de la statistique) et durée, avant les choix. Reste sous
-- CookingData.statMax (0,15) et dans la fourchette de durée 300 à 1800 s de CookingData.
CuisineData.baseAmount = 0.04
CuisineData.baseDuration = 600
CuisineData.statMax = 0.15
CuisineData.durationMin = 300
CuisineData.durationMax = 1800

-- Effet principal selon la base. Chaque nom devient l'attribut « Repas<nom> » du joueur, et chaque effet agit :
-- Force = dégâts portés (ProgressionService.damageOf) ; Endurance = dégâts reçus en moins (CombatService.hitPlayer) ;
-- Esprit = expérience des monstres (ProgressionService.rewardKill) ; Regeneration = vie rendue peu à peu
-- (RepasService). La page n'annonce que ceux-là.
CuisineData.effects = { "Force", "Endurance", "Esprit", "Regeneration" }
-- Regeneration : la fraction du bonus est rendue (part de la vie maximale) toutes les `regenPeriod` secondes.
CuisineData.regenPeriod = 5
CuisineData.baseStat = {
	viande = "Force",
	poisson = "Regeneration",
	legumes = "Endurance",
	farine = "Esprit",
}

CuisineData.choices = {
	base = {
		{
			id = "viande",
			inputs = { { id = "viande_viande_de_lapin", count = 2 } },
			amount = 1.05,
			duration = 1,
			level = 2,
			basket = false,
		},
		{
			id = "poisson",
			inputs = { { id = "poisson_truite", count = 2 } },
			amount = 1.05,
			duration = 1,
			level = 2,
			basket = false,
		},
		{
			id = "legumes",
			inputs = { { id = "legume_poireau", count = 1 }, { id = "legume_navet", count = 1 } },
			amount = 1,
			duration = 1.1,
			level = 1,
			basket = true,
		},
		{
			id = "farine",
			inputs = { { id = "farine_farine_de_ble", count = 2 } },
			amount = 0.95,
			duration = 1.2,
			level = 1,
			basket = false,
		},
	},
	garniture = {
		{
			id = "herbe",
			inputs = { { id = "herbe_melisse_des_rives", count = 1 } },
			amount = 1,
			duration = 1,
			status = "regeneration",
			basket = true,
		},
		{
			id = "champignon",
			inputs = { { id = "champi_pleurote", count = 1 } },
			amount = 1,
			duration = 1,
			status = "protection",
			basket = false,
		},
		{
			id = "fruit",
			inputs = { { id = "fruit_pomme_des_rives", count = 1 } },
			amount = 0.95,
			duration = 1.2,
			basket = false,
		},
		{
			id = "racine",
			inputs = { { id = "legume_carotte", count = 1 } },
			amount = 1.1,
			duration = 1,
			basket = true,
		},
	},
	-- Cuisson : pas d'ingrédient. Mijoter dure longtemps, griller frappe fort, le four est entre les deux.
	cuisson = {
		{ id = "mijoter", inputs = {}, amount = 0.9, duration = 1.4, seconds = 12, basket = true },
		{ id = "griller", inputs = {}, amount = 1.15, duration = 0.8, seconds = 8, basket = true },
		{ id = "four", inputs = {}, amount = 1, duration = 1, seconds = 10, basket = true },
	},
	-- Touche finale : un second bonus, léger. « nature » ne coûte rien.
	touche = {
		{
			id = "sel",
			inputs = { { id = "cond_sel_gris", count = 1 } },
			amount = 1,
			duration = 1.1,
			stat2 = "Endurance",
			basket = true,
		},
		{
			id = "miel",
			inputs = { { id = "cond_miel_sauvage", count = 1 } },
			amount = 0.95,
			duration = 1.2,
			stat2 = "Esprit",
			basket = false,
		},
		{
			id = "poivre",
			inputs = { { id = "cond_poivre_noir", count = 1 } },
			amount = 1.1,
			duration = 1,
			stat2 = "Force",
			basket = false,
		},
		{ id = "nature", inputs = {}, amount = 1, duration = 1, basket = true },
	},
} :: { [string]: { Choice } }

-- Le bonus secondaire vaut cette part du bonus principal.
CuisineData.stat2Share = 0.5

-- Choix proposé d'avance à chaque étape : un doigt suffit pour la soupe du village. Tout se récolte au Val d'Aube
-- (le sel gris n'y pousse pas : la touche proposée est « nature »).
CuisineData.defaults =
	{ base = "legumes", garniture = "herbe", cuisson = "mijoter", touche = "nature" }

-- Les seize plats du Val d'Aube : base x garniture. Niveau de métier = niveau de la base.
CuisineData.region = "val_d_aube"
local dishes: { Dish } = {}
for _, base in { "viande", "poisson", "legumes", "farine" } do
	for _, garniture in { "herbe", "champignon", "fruit", "racine" } do
		table.insert(dishes, {
			id = base .. "_" .. garniture,
			base = base,
			garniture = garniture,
			level = if base == "viande" or base == "poisson" then 2 else 1,
			region = CuisineData.region,
		})
	end
end
CuisineData.dishes = dishes

-- Qualité 1 à 5 (comme Cooking) : une tranche de `qualityStep` niveaux au-dessus du plat ajoute un cran.
CuisineData.qualityStep = 20
CuisineData.qualityMax = 5
CuisineData.qualityEffectStep = 0.1

-- Un plat cuisiné reste prêt (en mémoire du serveur, pas dans le profil) ce temps, puis il refroidit.
CuisineData.readySeconds = 600
CuisineData.readyMax = 3
-- Le client rend les secondes de cuisson ; le serveur accepte la fin à partir de cette part du temps.
CuisineData.finishTolerance = 0.85
-- Un seul plat en train de cuire par joueur ; on ne peut pas recommencer avant ce délai (secondes).
CuisineData.cookCooldown = 3

-- Panier du village (Odile) : fournit les ingrédients marqués `basket` aux foyers « village », sans gain de
-- métier ni d'expérience, une fois par joueur et par délai. Aucune matière n'entre dans le sac : un plat seulement.
CuisineData.basketCooldown = 1200

-- Première fois qu'un plat est cuisiné : une seule fois par plat, ce nombre de minutes de combat d'expérience.
CuisineData.discoveryGestures = 2

-- Expérience : ligne « cuisine » de l'équilibrage (plan 11.2). Gestes par heure = min(cadence x part, ressource /
-- ressource par geste) ; l'XP d'un geste vaut `xp_par_geste` minutes de combat. Même forme que params.json.
CuisineData.xpLine = {
	cadence_par_heure = 90, -- un plat toutes les 40 secondes
	part_active = 0.8,
	ressource_par_heure = 100, -- ingrédients que la récolte et l'achat fournissent
	ressource_par_geste = 4, -- ingrédients d'un plat (3 à 4)
	xp_par_geste = 2.4, -- comme la forge
}

-- Métier de CraftingData qui reçoit l'expérience de cuisine.
CuisineData.activity = "cuisine"

-- ---------------------------------------------------------------------------------------------------------------
-- Le repas à table.

CuisineData.table = {
	seats = 8,
	-- Plats posés en même temps sur une table.
	maxDishes = 4,
	-- Après le premier plat posé et le premier convive assis, on attend les autres (secondes), sauf table pleine.
	gatherSeconds = 20,
	-- Durée du repas (secondes) : le temps de manger, puis tout le monde se lève.
	mealSeconds = 8,
	-- Un plat posé qui n'est pas servi refroidit après ce temps.
	dishSeconds = 180,
	-- Un convive assis sans plat sur la table se lève seul après ce temps (une place ne se garde pas).
	seatHoldSeconds = 60,
	-- Distance (studs) pour poser, s'asseoir, et rayon du cercle des sièges autour du centre de la table.
	reach = 14,
	reachTolerance = 6,
	seatRadius = 4.5,
}

-- Bonus de table, modeste et temporaire. Convives : joueurs assis + villageois à demi. Le bonus de force est
-- plafonné à +15 %, celui de durée à +50 %.
CuisineData.bonus = {
	perGuestAmount = 0.01,
	perGuestDuration = 0.04,
	perDishAmount = 0.03,
	perDishDuration = 0.08,
	perRegionAmount = 0.03,
	perRegionDuration = 0.06,
	maxAmount = 0.15,
	maxDuration = 0.5,
}

-- Seul à table (un seul joueur assis) : les villageois s'assoient avec lui et comptent pour une demi-personne.
CuisineData.villagers = {
	ids = { "odile", "haldren", "nils" },
	weight = 0.5,
}

-- Durée du bonus de repas (secondes) : au plus une demi-heure, en plus du plafond de la cuisine.
CuisineData.mealBuffMax = 1800

-- Lieux. Les parties 3D posées par `pose` portent l'étiquette TableRepas (attribut TableId) et FeuCuisine
-- (attribut StationId) ; sans elles, ces positions de repli (Val d'Aube réel) servent. `village` : panier d'Odile
-- et villageois présents. Positions de la mission du 26 décembre : auberge et halle ; le village à confirmer.
CuisineData.tableTag = "TableRepas"
CuisineData.fireTag = "FeuCuisine"
CuisineData.places = {
	{
		id = "table_du_village",
		kind = "table",
		x = -258,
		y = 73,
		z = 7114,
		village = true,
	},
	{ id = "marmite", kind = "feu", x = -248, y = 73, z = 7118, village = true },
	{ id = "table_auberge", kind = "table", x = -310, y = 72, z = 7134, village = false },
	{ id = "foyer_auberge", kind = "feu", x = -318, y = 72, z = 7138, village = false },
	{ id = "table_halle", kind = "table", x = -122, y = 65, z = 7022, village = false },
	{ id = "foyer_halle", kind = "feu", x = -128, y = 65, z = 7028, village = false },
}

-- ---------------------------------------------------------------------------------------------------------------
-- Faits envoyés à l'agent `prologue` (via GameEvents, voir .claude/branchement/cuisine.md).
CuisineData.story = {
	-- Plat cuisiné à ce foyer -> objectUsed { target = "marmite" } (quête c0_03).
	cookedAt = { marmite = "marmite" },
	-- Repas pris à cette table -> objectUsed { target = "table_du_village" }.
	ateAt = { table_du_village = "table_du_village" },
}

-- Phrases d'habitants quand l'un d'eux partage la table : clé de texte `cuisine_hab_<qui>_<n>`.
CuisineData.villagerLines = { odile = 3, haldren = 3, nils = 3 }

-- ---------------------------------------------------------------------------------------------------------------
-- Sons : événements nommés, joués par le client quand le serveur ou le geste les annonce. `sons` branche son
-- matériel sur ces noms ; aucun fichier ici.
CuisineData.sounds = {
	choisir = "cuisine_choisir",
	couper = "cuisine_couper",
	remuer = "cuisine_remuer",
	mijoter = "cuisine_mijoter",
	griller = "cuisine_griller",
	four = "cuisine_four",
	dresser = "cuisine_dresser",
	decouverte = "cuisine_decouverte",
	poser_plat = "repas_poser_plat",
	asseoir = "repas_asseoir",
	lever = "repas_lever",
	manger = "repas_manger",
	trinquer = "repas_trinquer",
	fin = "repas_fin",
}

-- ---------------------------------------------------------------------------------------------------------------
-- Gestes pour le système de gestes (agent `forge`, lecture seule ici). Même forme que data/GestureData :
-- temps en secondes, mains L et R en studs depuis les épaules, `f` avant et `p` paume. Aucun n'a encore été vu
-- sur un personnage dans Studio : à régler avec le système de gestes. `son` : événement de CuisineData.sounds.
local GRIP = { 0, 0.1, -1 }

CuisineData.gestures = {
	-- Debout au foyer, tourne une cuillère dans le chaudron.
	remuer = {
		id = "remuer",
		object = "cuillere",
		loop = true,
		duration = 1.2,
		sound = "remuer",
		keys = {
			{ t = 0 },
			{
				t = 0.3,
				ease = { "Sine", "InOut" },
				chest = { yaw = 4, lean = 8 },
				R = { 0.7, -0.5, -1.2, f = GRIP },
			},
			{ t = 0.6, chest = { yaw = -4, lean = 8 }, R = { 0.5, -0.5, -1.4, f = GRIP } },
			{ t = 1.2, chest = { yaw = 4, lean = 8 }, R = { 0.7, -0.5, -1.2, f = GRIP } },
		},
	},
	-- Couteau sur une planche : deux coups secs.
	couper = {
		id = "couper",
		object = "couteau",
		duration = 0.9,
		sound = "couper",
		keys = {
			{ t = 0 },
			{ t = 0.15, R = { 0.6, 0.2, -1.1, f = GRIP }, L = { -0.4, -0.6, -1.2 } },
			{ t = 0.3, ease = { "Quad", "In" }, R = { 0.6, -0.7, -1.2, f = GRIP } },
			{ t = 0.5, R = { 0.6, 0.2, -1.1, f = GRIP } },
			{ t = 0.65, ease = { "Quad", "In" }, R = { 0.6, -0.7, -1.2, f = GRIP } },
			{ t = 0.9 },
		},
	},
	-- Broche tenue au-dessus des braises.
	griller = {
		id = "griller",
		object = "broche",
		loop = true,
		duration = 1.6,
		sound = "griller",
		keys = {
			{ t = 0 },
			{
				t = 0.4,
				chest = { lean = 10 },
				R = { 0.6, -0.8, -1.3, f = GRIP },
				L = { -0.4, -0.9, -1.3 },
			},
			{ t = 1.0, chest = { lean = 12 }, R = { 0.6, -0.8, -1.3, p = { 0.5, 0, 1 } } },
			{ t = 1.6, chest = { lean = 10 }, R = { 0.6, -0.8, -1.3, f = GRIP } },
		},
	},
	-- Plat levé à deux mains, déposé sur la table.
	poser_plat = {
		id = "poser_plat",
		object = "plat",
		duration = 1.1,
		sound = "poser_plat",
		keys = {
			{ t = 0 },
			{ t = 0.3, R = { 0.5, -0.4, -1.3 }, L = { -0.5, -0.4, -1.3 }, chest = { lean = 4 } },
			{
				t = 0.7,
				ease = { "Cubic", "Out" },
				chest = { lean = 14 },
				R = { 0.5, -1.2, -1.6 },
				L = { -0.5, -1.2, -1.6 },
			},
			{ t = 1.1 },
		},
	},
	-- Assis à table : le corps est assis (Humanoid.Sit), les mains reposent sur la table.
	assis = {
		id = "assis",
		loop = true,
		duration = 3,
		sound = "asseoir",
		keys = {
			{ t = 0 },
			{ t = 1.5, chest = { lean = 3 }, R = { 0.5, -1.3, -1.4 }, L = { -0.5, -1.3, -1.4 } },
			{ t = 3, chest = { lean = 2 }, R = { 0.5, -1.3, -1.4 }, L = { -0.5, -1.3, -1.4 } },
		},
	},
	-- Cuillère à la bouche, deux fois.
	manger = {
		id = "manger",
		object = "cuillere",
		duration = 2.4,
		sound = "manger",
		keys = {
			{ t = 0 },
			{ t = 0.4, R = { 0.4, -1.0, -1.3, f = GRIP } },
			{
				t = 0.8,
				ease = { "Quad", "Out" },
				chest = { lean = -2 },
				head = { lean = 6 },
				R = { 0.1, 0.6, -0.8, f = GRIP },
			},
			{ t = 1.2, R = { 0.4, -1.0, -1.3, f = GRIP } },
			{
				t = 1.7,
				ease = { "Quad", "Out" },
				head = { lean = 6 },
				R = { 0.1, 0.6, -0.8, f = GRIP },
			},
			{ t = 2.4 },
		},
	},
	-- Verre levé vers les voisins avant de manger.
	trinquer = {
		id = "trinquer",
		object = "verre",
		duration = 1.2,
		sound = "trinquer",
		keys = {
			{ t = 0 },
			{
				t = 0.5,
				ease = { "Cubic", "Out" },
				R = { 0.6, 0.5, -1.2, f = GRIP },
				head = { yaw = 8 },
			},
			{ t = 1.2 },
		},
	},
}

-- Quel geste accompagne quelle cuisson et quel moment du repas.
CuisineData.cookGesture = { mijoter = "remuer", griller = "griller", four = "remuer" }

function CuisineData.choice(step: string, id: string): Choice?
	local list = CuisineData.choices[step]
	if list == nil then
		return nil
	end
	for _, choice in list do
		if choice.id == id then
			return choice
		end
	end
	return nil
end

return CuisineData
