--!strict
-- Calendrier annuel des événements saisonniers de Valdrenne (données pures). La logique de dates et
-- de bonus est dans shared/logic/SeasonEvents.lua.
--
-- Dates : mois et jour de début et de fin, bornes incluses, en UTC. Un événement dont la fin est
-- avant le début (solstice de glace : 20 décembre au 5 janvier) passe le nouvel an.
-- Bonus : XP, butin et prix, chacun au plus +25 % par événement. Quand plusieurs événements se
-- chevauchent, les bonus s'additionnent mais sont plafonnés à `maxCombinedBonus` (+40 %) par type.
-- Décor et quêtes : identifiants logiques, résolus côté client et serveur par les systèmes concernés.

local SeasonEventData: any = {
	maxEventBonus = 0.25,
	maxCombinedBonus = 0.4,
	events = {
		{
			id = "fete_moisson_aureval",
			name = "Fête de la moisson d'Aureval",
			startMonth = 8,
			startDay = 25,
			endMonth = 9,
			endDay = 5,
			bonus = { xp = 0.1, loot = 0.1, price = 0 },
			quests = { "moisson_gerbes", "moisson_pain_du_village" },
			rewards = { cosmetic = "chapeau_de_paille" },
			decor = { "etals_de_moisson", "guirlandes_d_epis" },
		},
		{
			id = "nuit_des_cendres",
			name = "Nuit des cendres",
			startMonth = 10,
			startDay = 25,
			endMonth = 11,
			endDay = 2,
			bonus = { xp = 0.15, loot = 0.05, price = 0 },
			quests = { "veiller_les_braises", "rendre_les_cendres" },
			rewards = { cosmetic = "cape_de_cendre" },
			decor = { "braseros_de_cendre", "brume_basse" },
		},
		{
			id = "invasion_gobeline",
			name = "Invasion gobeline",
			startMonth = 3,
			startDay = 10,
			endMonth = 3,
			endDay = 20,
			bonus = { xp = 0.1, loot = 0.1, price = 0 },
			quests = { "repousser_les_gobelins", "piller_le_camp_gobelin" },
			rewards = { cosmetic = "casque_de_gobelin_trophee" },
			decor = { "palissades_gobelines", "feux_de_camp_verts" },
		},
		{
			id = "marche_des_brumes",
			name = "Marché des brumes",
			startMonth = 8,
			startDay = 30,
			endMonth = 9,
			endDay = 15,
			bonus = { xp = 0, loot = 0.05, price = 0.1 },
			quests = { "acheter_un_fragment_de_brume" },
			rewards = { cosmetic = "lanterne_de_brume" },
			decor = { "etals_de_brume", "rubans_gris" },
		},
		{
			id = "solstice_de_glace",
			name = "Solstice de glace",
			startMonth = 12,
			startDay = 20,
			endMonth = 1,
			endDay = 5,
			bonus = { xp = 0.05, loot = 0.1, price = 0.05 },
			quests = { "allumer_les_lanternes_de_givre", "offrande_au_solstice" },
			rewards = { cosmetic = "manteau_de_givre" },
			decor = { "lanternes_de_givre", "sapins_argentes" },
		},
		{
			id = "grande_chasse",
			name = "Grande chasse",
			startMonth = 10,
			startDay = 1,
			endMonth = 10,
			endDay = 15,
			bonus = { xp = 0.2, loot = 0.1, price = 0 },
			quests = { "trophee_du_chasseur", "traque_des_alphas" },
			rewards = { cosmetic = "arc_de_la_grande_chasse" },
			decor = { "tentes_de_chasse", "trophees_sur_poteaux" },
		},
	},
}

return SeasonEventData
