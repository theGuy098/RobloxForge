--!strict
-- Réputation par ville (données) : rangs et seuils, gains et pertes, remises de boutique, offres
-- exclusives. Les villes sont celles de NpcData (identifiants réels). Les objets proposés sont des
-- consommables réels de ConsumableData. Logique dans shared/logic/Reputation.lua.

export type Rank = { id: string, name: string, threshold: number, discount: number }

local ReputationData = {}

-- Rangs du plus bas au plus haut. `discount` est la fraction retirée sur les achats (12 % au maximum).
ReputationData.ranks = {
	{ id = "inconnu", name = "Inconnu", threshold = 0, discount = 0 },
	{ id = "connu", name = "Connu", threshold = 100, discount = 0.02 },
	{ id = "apprecie", name = "Apprécié", threshold = 300, discount = 0.05 },
	{ id = "honore", name = "Honoré", threshold = 700, discount = 0.08 },
	{ id = "allie", name = "Allié", threshold = 1500, discount = 0.12 },
} :: { Rank }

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

-- Villes et relais dont la réputation se suit (identifiants de NpcData.places).
ReputationData.cities = {
	"brechemoulin",
	"hautepine",
	"croquevase",
	"cruxmont",
	"aureval",
	"cantelame",
	"brasillon",
	"vigile_sur_neige",
	"relais_des_salines",
	"relais_du_gue",
	"relais_de_la_sylve",
	"relais_du_lac",
	"anse_aux_mouettes",
	"port_de_mareval",
}

-- Offres réservées à un rang atteint : identifiants de consommables réels (ConsumableData).
ReputationData.exclusiveOffers = {
	apprecie = { "festin" },
	honore = { "potion_soin_majeure", "banquet" },
	allie = { "elixir_vital", "panacee" },
}

return ReputationData
