--!strict
-- Réputation par ville (données) : rangs et seuils, gains et pertes, prix, offres exclusives, et ce que
-- chaque ville valorise (PD §7.2). Les objets proposés sont des consommables réels de ConsumableData.
-- Logique dans shared/logic/Reputation.lua. Une ville ne juge que des actes : jamais un montant libre.

export type Rank = { id: string, name: string, threshold: number, discount: number }
-- Rang du mauvais côté : atteint quand l'avis descend à `threshold` ou plus bas.
export type LowRank = { id: string, name: string, threshold: number, surcharge: number }
-- Un acte. `trait` : ce qu'il montre du joueur ; `points` : signé ; `perDay` : fois comptées par jour et par ville.
-- `amends` : n'efface que la rancune, ne donne jamais de points (sinon on volerait pour se racheter).
export type Act = { trait: string, points: number, perDay: number, amends: boolean? }
-- Une ville. `start` : regard de départ sur les marqués ; `values` : poids de chaque trait (1 si absent) ;
-- `forgives` : poids des mauvais actes ; `money` : faux si l'avis ne touche pas les prix.
export type City = {
	start: number,
	values: { [string]: number },
	forgives: number?,
	money: boolean?,
}

local ReputationData = {}

-- Rangs du plus bas au plus haut. `discount` est la fraction retirée sur les achats (12 % au maximum).
ReputationData.ranks = {
	{ id = "inconnu", name = "Inconnu", threshold = 0, discount = 0 },
	{ id = "connu", name = "Connu", threshold = 100, discount = 0.02 },
	{ id = "apprecie", name = "Apprécié", threshold = 300, discount = 0.05 },
	{ id = "honore", name = "Honoré", threshold = 700, discount = 0.08 },
	{ id = "allie", name = "Allié", threshold = 1500, discount = 0.12 },
} :: { Rank }

-- Rangs de la rancune, du moins grave au plus grave. Aucun ne ferme une ville : voir `access`.
ReputationData.lowRanks = {
	{ id = "mal_vu", name = "Mal vu", threshold = -100, surcharge = 0.1 },
	{ id = "indesirable", name = "Indésirable", threshold = -300, surcharge = 0.2 },
} :: { LowRank }

-- Rancune au plus : même le pire voleur revient en quelques jours d'efforts.
ReputationData.maxGrudge = 500
-- Une ville oublie lentement : points de rancune effacés par jour, même sans rien faire. Un ami sur place
-- plaide pour toi : l'oubli va plus vite.
ReputationData.forgetPerDay = 4
ReputationData.friendForget = 1.5
-- Une rancune effacée par des actes se voit : la ville en parle pendant ce nombre de jours.
ReputationData.memoryDays = 7

-- Plafond de réputation par ville : au-delà, le rang maximal est atteint depuis longtemps.
ReputationData.maxPoints = 3000

-- Gains par source. Une quête rapporte beaucoup plus qu'un monstre : le monstre est une source passive.
ReputationData.gains = {
	quest = 25,
	delivery = 10,
	monster = 1,
}

-- Pertes par source. Volontairement peu nombreuses et modérées : la réputation se gagne lentement.
ReputationData.losses = {
	quest_abandoned = 15,
	thief_caught = 30,
}

-- Plafonds journaliers par ville (jour UTC), pour empêcher le farm d'une même ville.
ReputationData.dailyGainCap = 150
ReputationData.dailyLossCap = 60
-- Pertes d'une journée par des actes : autant qu'on peut gagner, pour qu'aucun crime ne devienne gratuit.
ReputationData.actLossCap = 150

-- Actes connus. Les autres domaines signalent un acte, jamais un nombre (ReputationService.signal).
ReputationData.acts = {
	quest = { trait = "service", points = 25, perDay = 6 },
	contract = { trait = "service", points = 15, perDay = 4 },
	delivery = { trait = "commerce", points = 10, perDay = 8 },
	trade = { trait = "commerce", points = 4, perDay = 5 },
	fine_work = { trait = "main", points = 8, perDay = 5 },
	repair_other = { trait = "partage", points = 8, perDay = 4 },
	worksite = { trait = "partage", points = 12, perDay = 3 },
	shared_fire = { trait = "partage", points = 5, perDay = 3 },
	discovery = { trait = "savoir", points = 12, perDay = 3 },
	clean_harvest = { trait = "nature", points = 3, perDay = 8 },
	boss = { trait = "courage", points = 20, perDay = 2 },
	monster = { trait = "courage", points = 1, perDay = 20 },
	city_defended = { trait = "courage", points = 40, perDay = 1 },
	heal = { trait = "soin", points = 5, perDay = 6 },
	grave = { trait = "morts", points = 6, perDay = 3 },
	word_kept = { trait = "parole", points = 10, perDay = 3 },
	bounty = { trait = "ordre", points = 20, perDay = 2 },
	-- Se racheter.
	amends = { trait = "ordre", points = 40, perDay = 3, amends = true },
	sentence_served = { trait = "ordre", points = 60, perDay = 1, amends = true },
	fine_paid = { trait = "ordre", points = 20, perDay = 1, amends = true },
	-- Ce qui fâche.
	quest_abandoned = { trait = "parole", points = -15, perDay = 4 },
	delivery_late = { trait = "commerce", points = -8, perDay = 6 },
	contract_broken = { trait = "parole", points = -20, perDay = 3 },
	theft = { trait = "ordre", points = -30, perDay = 4 },
	aggression = { trait = "ordre", points = -20, perDay = 3 },
	murder = { trait = "ordre", points = -60, perDay = 2 },
	jailbreak = { trait = "ordre", points = -40, perDay = 1 },
	wasteful_harvest = { trait = "nature", points = -4, perDay = 8 },
	grave_robbed = { trait = "morts", points = -25, perDay = 2 },
	scandal = { trait = "parole", points = -40, perDay = 1 },
} :: { [string]: Act }

-- Faits de jeu (GameEvents) qui sont aussi des actes. `field`, `value` : champ de la charge et valeur attendue ;
-- `unless` : champ et valeur qui écartent le fait.
ReputationData.events = {
	questCompleted = { act = "quest" },
	deliveryDone = { act = "delivery" },
	bossKilled = { act = "boss" },
	monsterKilled = { act = "monster" },
	placeReached = { act = "discovery", field = "first", value = true },
	-- Une arme commune n'est pas du bel ouvrage. Sans rareté dans la charge, l'arme compte.
	weaponForged = { act = "fine_work", unless = { field = "rarity", value = "commun" } },
	-- Un repas à la table du village (CuisineData.story.ateAt).
	objectUsed = { act = "shared_fire", field = "target", value = "table_du_village" },
	shopPurchase = { act = "trade" },
} :: {
	[string]: { act: string, field: string?, value: any, unless: { field: string, value: any }? },
}

-- Ce que chaque ville valorise (PD §7.2). Les quatre relais n'ont pas d'avis tranché.
ReputationData.towns = {
	-- « L'un des nôtres » : rien ne l'abîme.
	val_daube = { start = 100, values = { partage = 1.5, main = 1.5 }, forgives = 0 },
	brechemoulin = { start = 0, values = { service = 1.2, nature = 1.5, commerce = 1.2 } },
	-- Curieuse, intéressée : métier, rang, richesse.
	aureval = { start = 0, values = { main = 1.5, commerce = 1.5, courage = 0.5, nature = 0.5 } },
	-- Méfiante : elle regarde comment on traite la forêt.
	hautepine = { start = -40, values = { nature = 2.5, parole = 1.5, commerce = 0.5 } },
	-- « Tu es un client » : livrer à l'heure.
	port_de_mareval = { start = 0, values = { commerce = 2, courage = 0.5 } },
	anse_aux_mouettes = { start = 0, values = { partage = 1.5, courage = 1.2, commerce = 1.2 } },
	-- Elle te plaint : le respect des morts.
	croquevase = { start = 20, values = { morts = 3, soin = 1.5, commerce = 0.5 } },
	-- Elle attend de voir : courage et parole tenue.
	selvent = { start = -20, values = { courage = 1.5, parole = 2, commerce = 0.75 } },
	-- Elle veut t'écrire : savoir et découvertes.
	cantelame = { start = 20, values = { savoir = 2.5, morts = 1.2 } },
	-- Elle veut te soigner : l'aide aux malades, et la loi.
	vigile_sur_neige = { start = 30, values = { soin = 3, partage = 1.5, ordre = 1.5 } },
	-- Elle te trouve bruyant : récolte propre, lenteur.
	feuillancre = { start = -40, values = { nature = 3, savoir = 1.5, courage = 0.5 } },
	-- « Montre tes mains » : la qualité de ce que tu fabriques.
	cruxmont = { start = 0, values = { main = 2.5, courage = 1.2, commerce = 0.75 } },
	brasillon = { start = 0, values = { main = 2.5, courage = 1.5, parole = 0.75 } },
	-- Elle s'en moque, sauf si tu partages ton feu.
	dernier_feu = {
		start = 0,
		values = {
			partage = 4,
			service = 0.5,
			commerce = 0,
			main = 0.25,
			savoir = 0.25,
			courage = 0.5,
			ordre = 0.25,
		},
		money = false,
	},
	relais_des_salines = { start = 0, values = {} },
	relais_du_gue = { start = 0, values = {} },
	relais_de_la_sylve = { start = 0, values = {} },
	relais_du_lac = { start = 0, values = {} },
} :: { [string]: City }

-- Villes et relais dont la réputation se suit, dans l'ordre d'affichage.
ReputationData.cities = {
	"val_daube",
	"brechemoulin",
	"aureval",
	"hautepine",
	"port_de_mareval",
	"anse_aux_mouettes",
	"croquevase",
	"selvent",
	"cantelame",
	"vigile_sur_neige",
	"feuillancre",
	"cruxmont",
	"brasillon",
	"dernier_feu",
	"relais_des_salines",
	"relais_du_gue",
	"relais_de_la_sylve",
	"relais_du_lac",
}

-- Ce que chaque rang ouvre. `always` ne se ferme jamais : c'est ce qui permet de revenir.
ReputationData.access = {
	always = { "passage", "auberge", "boutique", "quetes", "rachat" },
	connu = { "rumeurs" },
	apprecie = { "commandes" },
	honore = { "reserve" },
	allie = { "conseil" },
	-- Fermé à partir de ce rang de rancune, en plus de tout ce que donnent les bons rangs.
	closedByGrudge = { "rumeurs", "commandes", "reserve", "conseil" },
}

-- Prix. `kinds` : ce qui se paie en ville. Toutes les remises réunies ne dépassent jamais `maxDiscount`, sous
-- la marge des marchands : acheter puis revendre au même endroit perd toujours de l'argent.
ReputationData.prices = {
	kinds = {
		"boutique",
		"auberge",
		"forge",
		"reparation",
		"soins",
		"passage",
		"monture",
		"contrat",
		"marche",
	},
	maxDiscount = 0.2,
	maxSurcharge = 0.6,
	friendDiscount = 0.03,
}

-- Offres réservées à un rang atteint : identifiants de consommables réels (ConsumableData).
ReputationData.exclusiveOffers = {
	apprecie = { "festin" },
	honore = { "potion_soin_majeure", "banquet" },
	allie = { "elixir_vital", "panacee" },
}

return ReputationData
