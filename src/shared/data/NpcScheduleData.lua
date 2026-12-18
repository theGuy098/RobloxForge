--!strict
-- Emplois du temps des PNJ par rôle (données). Logique dans shared/logic/NpcSchedule.lua.
--
-- Chaque rôle découpe la journée en quatre phases (aube, jour, crépuscule, nuit, bornes de
-- shared/logic/DayNight.lua). Chaque phase est une suite de tronçons { activity, place, minutes, shop } :
-- `place` est un lieu logique (home, work, market, tavern, patrol, sleep), `minutes` la durée du tronçon,
-- `shop` indique si l'échoppe du PNJ est ouverte pendant ce tronçon. La somme des minutes d'une phase
-- doit égaler la durée de la phase (voir NpcSchedule.validate).
--
-- `sells` : le rôle tient une boutique. `nightOpen` : sa boutique reste ouverte la nuit (aubergiste, garde).

local NpcScheduleData = {}

-- Variation par PNJ : tout l'emploi du temps est décalé de ± `varianceMinutes`, tiré de l'identifiant du PNJ.
-- Deux forgerons ne sont donc pas en même temps à la forge, sans jamais changer d'ordre dans la journée.
NpcScheduleData.varianceMinutes = 15

-- Durée de la transition douce entre deux activités, en minutes de jeu.
NpcScheduleData.blendMinutes = 10

NpcScheduleData.places = { "home", "work", "market", "tavern", "patrol", "sleep" }

NpcScheduleData.roles = {
	forgeron = {
		sells = true,
		nightOpen = false,
		phases = {
			aube = {
				{ activity = "se_lever", place = "home", minutes = 60, shop = false },
				{ activity = "allumer_la_forge", place = "work", minutes = 120, shop = false },
			},
			jour = {
				{ activity = "forger", place = "work", minutes = 240, shop = true },
				{ activity = "pause_repas", place = "tavern", minutes = 60, shop = true },
				{ activity = "vendre_outils", place = "market", minutes = 120, shop = true },
				{ activity = "forger", place = "work", minutes = 120, shop = true },
			},
			crepuscule = {
				{ activity = "ranger_la_forge", place = "work", minutes = 60, shop = true },
				{ activity = "boire_un_verre", place = "tavern", minutes = 120, shop = false },
			},
			nuit = {
				{ activity = "dormir", place = "sleep", minutes = 540, shop = false },
			},
		},
	},

	marchand = {
		sells = true,
		nightOpen = false,
		phases = {
			aube = {
				{ activity = "se_lever", place = "home", minutes = 60, shop = false },
				{ activity = "installer_l_etal", place = "market", minutes = 120, shop = true },
			},
			jour = {
				{ activity = "vendre", place = "market", minutes = 360, shop = true },
				{ activity = "pause_repas", place = "tavern", minutes = 60, shop = true },
				{ activity = "vendre", place = "market", minutes = 120, shop = true },
			},
			crepuscule = {
				{ activity = "ranger_l_etal", place = "market", minutes = 90, shop = true },
				{ activity = "rentrer", place = "home", minutes = 90, shop = false },
			},
			nuit = {
				{ activity = "dormir", place = "sleep", minutes = 540, shop = false },
			},
		},
	},

	garde = {
		sells = true,
		-- Le poste de garde reste ouvert la nuit : c'est aussi là qu'on trouve des rations.
		nightOpen = true,
		phases = {
			aube = {
				{ activity = "relever_la_garde", place = "patrol", minutes = 60, shop = false },
				{ activity = "patrouiller", place = "patrol", minutes = 120, shop = false },
			},
			jour = {
				{ activity = "patrouiller", place = "patrol", minutes = 300, shop = true },
				{ activity = "pause_repas", place = "tavern", minutes = 60, shop = true },
				{ activity = "patrouiller", place = "patrol", minutes = 180, shop = true },
			},
			crepuscule = {
				{ activity = "patrouiller", place = "patrol", minutes = 120, shop = true },
				{ activity = "pause_repas", place = "tavern", minutes = 60, shop = true },
			},
			nuit = {
				{ activity = "garder_les_portes", place = "patrol", minutes = 540, shop = true },
			},
		},
	},

	aubergiste = {
		sells = true,
		nightOpen = true,
		phases = {
			aube = {
				{ activity = "allumer_le_feu", place = "tavern", minutes = 120, shop = false },
				{ activity = "ouvrir_la_salle", place = "tavern", minutes = 60, shop = true },
			},
			jour = {
				{ activity = "servir", place = "tavern", minutes = 420, shop = true },
				{ activity = "courses", place = "market", minutes = 120, shop = true },
			},
			crepuscule = {
				{ activity = "servir", place = "tavern", minutes = 180, shop = true },
			},
			nuit = {
				{ activity = "servir_la_nuit", place = "tavern", minutes = 480, shop = true },
				{ activity = "fermer_la_salle", place = "tavern", minutes = 60, shop = true },
			},
		},
	},

	villageois = {
		sells = false,
		nightOpen = false,
		phases = {
			aube = {
				{ activity = "se_lever", place = "home", minutes = 60, shop = false },
				{ activity = "aller_au_puits", place = "market", minutes = 120, shop = false },
			},
			jour = {
				{ activity = "travailler", place = "work", minutes = 360, shop = false },
				{ activity = "flaner", place = "market", minutes = 120, shop = false },
				{ activity = "manger", place = "home", minutes = 60, shop = false },
			},
			crepuscule = {
				{ activity = "rentrer", place = "home", minutes = 60, shop = false },
				{ activity = "veiller", place = "tavern", minutes = 120, shop = false },
			},
			nuit = {
				{ activity = "dormir", place = "sleep", minutes = 540, shop = false },
			},
		},
	},

	fermier = {
		sells = true,
		nightOpen = false,
		phases = {
			aube = {
				{ activity = "traire", place = "work", minutes = 120, shop = false },
				{ activity = "charger_la_charrette", place = "market", minutes = 60, shop = true },
			},
			jour = {
				{ activity = "cultiver", place = "work", minutes = 360, shop = false },
				{ activity = "vendre_au_marche", place = "market", minutes = 120, shop = true },
				{ activity = "manger", place = "home", minutes = 60, shop = false },
			},
			crepuscule = {
				{ activity = "rentrer_les_betes", place = "work", minutes = 90, shop = false },
				{ activity = "souper", place = "home", minutes = 90, shop = false },
			},
			nuit = {
				{ activity = "dormir", place = "sleep", minutes = 540, shop = false },
			},
		},
	},
}

return NpcScheduleData
