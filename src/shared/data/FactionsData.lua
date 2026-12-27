--!strict
-- Les trois factions publiques (PD §6.1) : siège, visage, travail compté, missions, ce qu'on gagne et ce qu'on
-- perd ailleurs. Logique dans shared/logic/Factions.lua. Tout joueur peut lire ce fichier : il ne contient que ce
-- qui est affiché au grand jour.

export type Mission = { act: string, count: number, city: string? }
export type Faction = {
	id: string,
	-- Ville du siège et personnage qui reçoit les adhésions.
	city: string,
	npc: string,
	-- Mérite par acte de réputation (ReputationData.acts). Négatif : ce que la faction ne pardonne pas.
	merit: { [string]: number },
	-- Trois missions sont tirées chaque semaine dans cette liste.
	missions: { Mission },
	-- Remise par rang, par genre de prix (ReputationData.prices.kinds).
	discount: { [string]: number },
	-- Avis des villes par rang tenu : positif ou négatif. Disparaît en quittant la faction.
	cities: { [string]: number },
}

local FactionsData = {}

-- Quête de l'histoire à finir avant toute adhésion (chapitre 1).
FactionsData.opensAfter = "c1_01"

-- Mérite demandé pour les rangs 1 à 5. Le rang 1 s'obtient en entrant.
FactionsData.thresholds = { 0, 120, 360, 900, 1800 }
-- Mérite gagné par le travail en un jour, au plus. Les missions s'ajoutent.
FactionsData.meritPerDay = 40
FactionsData.missionMerit = 30
FactionsData.missionsPerWeek = 3
-- Après un départ : jours avant d'entrer ailleurs, et rangs perdus dans la faction quittée.
FactionsData.leaveDays = 7
FactionsData.leaveRanks = 1

FactionsData.order = { "enclumes", "lames", "veilleurs" }

FactionsData.byId = {
	enclumes = {
		id = "enclumes",
		city = "aureval",
		npc = "aureval_donneur",
		merit = {
			fine_work = 6,
			repair_other = 6,
			worksite = 8,
			contract = 5,
			contract_broken = -15,
			theft = -15,
		},
		missions = {
			{ act = "fine_work", count = 8 },
			{ act = "repair_other", count = 5 },
			{ act = "worksite", count = 3 },
			{ act = "fine_work", count = 4, city = "cruxmont" },
			{ act = "contract", count = 4 },
		},
		discount = { forge = 0.03, reparation = 0.03 },
		cities = { cruxmont = 20, brasillon = 20, feuillancre = -20, hautepine = -10 },
	},
	lames = {
		id = "lames",
		city = "aureval",
		npc = "tour_commandante",
		merit = {
			boss = 12,
			contract = 6,
			quest = 3,
			city_defended = 20,
			word_kept = 5,
			quest_abandoned = -10,
			contract_broken = -15,
			aggression = -10,
			murder = -30,
		},
		missions = {
			{ act = "contract", count = 5 },
			{ act = "boss", count = 3 },
			{ act = "quest", count = 6 },
			{ act = "monster", count = 40 },
			{ act = "word_kept", count = 3 },
		},
		discount = { contrat = 0.03, monture = 0.03 },
		cities = { selvent = 20, anse_aux_mouettes = 10, feuillancre = -10, cantelame = -10 },
	},
	veilleurs = {
		id = "veilleurs",
		city = "vigile_sur_neige",
		npc = "vigile_sur_neige_donneur",
		merit = {
			heal = 5,
			grave = 5,
			bounty = 12,
			city_defended = 15,
			amends = 3,
			theft = -20,
			aggression = -15,
			murder = -40,
			jailbreak = -30,
			grave_robbed = -25,
		},
		missions = {
			{ act = "heal", count = 10 },
			{ act = "grave", count = 5 },
			{ act = "bounty", count = 2 },
			{ act = "grave", count = 3, city = "croquevase" },
			{ act = "quest", count = 4 },
		},
		discount = { soins = 0.04, auberge = 0.02 },
		cities = {
			vigile_sur_neige = 20,
			brechemoulin = 10,
			hautepine = -20,
			port_de_mareval = -10,
		},
	},
} :: { [string]: Faction }

return FactionsData
