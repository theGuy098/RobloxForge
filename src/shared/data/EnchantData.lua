--!strict
-- Gemmes et runes (données uniquement, aucune logique) : effets sur les stats de Stats.lua
-- (noms exacts de ProgressionData.stats.names), qualité en 5 tiers, coûts en matériaux réels
-- (identifiants de MaterialCatalog / MaterialData) et garde-fous (plafond de bonus, pitié).
-- Enchanting.lua lit ces valeurs ; rien n'est calculé ici.

local EnchantData: any = {
	-- Emplacements d'un objet forgé : une arme commune ou rare en a 1, épique et légendaire 2,
	-- et +1 à partir du niveau 40 (plafond 3). Un objet abîmé n'en reçoit aucun.
	slots = {
		rarityBase = { commun = 1, rare = 1, epique = 2, legendaire = 2 },
		bonusFromLevel = 40,
		max = 3,
	},
	-- Tiers de qualité (1 à 5) : `weight` est la part des réussites tirées à ce tiers (somme = 1),
	-- `multiplier` s'applique à l'effet de la gemme ou de la rune.
	tiers = {
		{ name = "Ébauche", weight = 0.40, multiplier = 1.0 },
		{ name = "Solide", weight = 0.30, multiplier = 1.2 },
		{ name = "Fin", weight = 0.17, multiplier = 1.45 },
		{ name = "Superbe", weight = 0.09, multiplier = 1.75 },
		{ name = "Parfait", weight = 0.04, multiplier = 2.1 },
	},
	-- Plafond du bonus total d'une stat, en fraction de la valeur de base (0.30 = +30 %).
	-- Empêche qu'un objet multi-enchanté ne dépasse la progression normale du personnage.
	maxStatBonus = 0.30,
	-- Désertissage : part du coût de sertissage récupérée (au moins 1 exemplaire par matériau).
	-- La gemme elle-même est perdue.
	unsocketRefund = 0.5,
	-- Remplacer la rune déjà posée coûte plus cher : les quantités sont multipliées par ce facteur.
	replaceCostMultiplier = 1.5,
	-- Garde-fou de pitié : chaque échec consécutif ajoute `step` à la chance, plafonnée à `cap`.
	-- L'objet n'est jamais détruit : un échec ne coûte que des matériaux.
	pity = { step = 0.05, cap = 0.95 },

	-- Gemmes : matériaux « gemme_taillee_* » réels, sertis dans un emplacement libre.
	-- `amount` est la fraction de la valeur de base de la stat, au tier 1 (multipliée par le tier).
	gems = {
		{
			id = "gemme_taillee_rubis_taille",
			name = "Rubis taillé",
			element = "feu",
			stat = "Intelligence",
			amount = 0.03,
			cost = { { id = "lingot_lingot_d_acier", count = 1 } },
		},
		{
			id = "gemme_taillee_saphir_taille",
			name = "Saphir taillé",
			element = "glace",
			stat = "Concentration",
			amount = 0.03,
			cost = { { id = "lingot_lingot_d_acier", count = 1 } },
		},
		{
			id = "gemme_taillee_emeraude_taillee",
			name = "Émeraude taillée",
			element = "vie",
			stat = "Endurance",
			amount = 0.03,
			cost = { { id = "lingot_lingot_d_acier", count = 1 } },
		},
		{
			id = "gemme_taillee_topaze_taille",
			name = "Topaze taillée",
			element = "foudre",
			stat = "Agilite",
			amount = 0.03,
			cost = { { id = "lingot_lingot_d_acier", count = 1 } },
		},
		{
			id = "gemme_taillee_amethyste_taillee",
			name = "Améthyste taillée",
			element = "vol de vie",
			stat = "Esprit",
			amount = 0.025,
			cost = { { id = "lingot_lingot_d_acier", count = 1 } },
		},
		{
			id = "gemme_taillee_opale_taillee",
			name = "Opale taillée",
			element = "esquive",
			stat = "Agilite",
			amount = 0.025,
			cost = { { id = "lingot_lingot_d_acier", count = 1 } },
		},
		{
			id = "gemme_taillee_jade_taille",
			name = "Jade taillé",
			element = "résistance",
			stat = "Endurance",
			amount = 0.025,
			cost = { { id = "lingot_lingot_d_acier", count = 1 } },
		},
		{
			id = "gemme_taillee_grenat_taille",
			name = "Grenat taillé",
			element = "critique",
			stat = "Force",
			amount = 0.025,
			cost = { { id = "lingot_lingot_d_acier", count = 1 } },
		},
		{
			id = "gemme_taillee_onyx_taillee",
			name = "Onyx taillé",
			element = "ténèbres",
			stat = "Esprit",
			amount = 0.02,
			cost = { { id = "lingot_lingot_d_acier", count = 1 } },
		},
		{
			id = "gemme_taillee_turquoise_taille",
			name = "Turquoise taillée",
			element = "vent",
			stat = "Agilite",
			amount = 0.02,
			cost = { { id = "lingot_lingot_d_acier", count = 1 } },
		},
		{
			id = "gemme_taillee_lapis_lazuli_taille",
			name = "Lapis-lazuli taillé",
			element = "sagesse",
			stat = "Intelligence",
			amount = 0.02,
			cost = { { id = "lingot_lingot_d_acier", count = 1 } },
		},
		{
			id = "gemme_taillee_citrine_taille",
			name = "Citrine taillée",
			element = "précision",
			stat = "Concentration",
			amount = 0.02,
			cost = { { id = "lingot_lingot_d_acier", count = 1 } },
		},
		{
			id = "gemme_taillee_peridot_taille",
			name = "Péridot taillé",
			element = "poison",
			stat = "Force",
			amount = 0.02,
			cost = { { id = "lingot_lingot_d_acier", count = 1 } },
		},
		{
			id = "gemme_taillee_diamant_taille",
			name = "Diamant taillé",
			element = "lumière",
			stat = "Concentration",
			amount = 0.03,
			cost = { { id = "lingot_lingot_de_or", count = 1 } },
		},
		{
			id = "gemme_taillee_cristal_de_braise_taille",
			name = "Cristal de braise taillé",
			element = "feu supérieur",
			stat = "Intelligence",
			amount = 0.04,
			cost = { { id = "lingot_lingot_de_or", count = 1 } },
		},
		{
			id = "gemme_taillee_cristal_de_givre_taille",
			name = "Cristal de givre taillé",
			element = "glace supérieure",
			stat = "Concentration",
			amount = 0.04,
			cost = { { id = "lingot_lingot_de_or", count = 1 } },
		},
		{
			id = "gemme_taillee_cristal_de_foudre_taille",
			name = "Cristal de foudre taillé",
			element = "foudre supérieure",
			stat = "Agilite",
			amount = 0.04,
			cost = { { id = "lingot_lingot_de_or", count = 1 } },
		},
		{
			id = "gemme_taillee_cristal_d_ombre_taille",
			name = "Cristal d'ombre taillé",
			element = "ombre",
			stat = "Esprit",
			amount = 0.04,
			cost = { { id = "lingot_lingot_de_or", count = 1 } },
		},
	},

	-- Runes : enchantements posés sur un objet (au plus un par objet). `chance` est la probabilité
	-- de réussite de base (avant pitié) ; `cost` est payé à chaque tentative, réussie ou non.
	runes = {
		{
			id = "rune_brasier",
			name = "Rune du brasier",
			element = "feu",
			stat = "Intelligence",
			amount = 0.04,
			chance = 0.8,
			cost = {
				{ id = "essence_essence_mineure_de_feu", count = 2 },
				{ id = "lingot_lingot_d_acier", count = 1 },
			},
		},
		{
			id = "rune_gel",
			name = "Rune du gel",
			element = "glace",
			stat = "Concentration",
			amount = 0.04,
			chance = 0.75,
			cost = {
				{ id = "essence_essence_mineure_de_givre", count = 2 },
				{ id = "reactif_sel_de_mercure", count = 1 },
			},
		},
		{
			id = "rune_tempete",
			name = "Rune de la tempête",
			element = "foudre",
			stat = "Agilite",
			amount = 0.04,
			chance = 0.7,
			cost = {
				{ id = "essence_essence_pure_de_foudre", count = 1 },
				{ id = "poudre_poudre_de_cuivre", count = 1 },
			},
		},
		{
			id = "rune_sylve",
			name = "Rune de la sylve",
			element = "vie",
			stat = "Endurance",
			amount = 0.05,
			chance = 0.8,
			cost = {
				{ id = "essence_essence_mineure_de_nature", count = 2 },
				{ id = "reactif_resine_de_pin", count = 2 },
			},
		},
		{
			id = "rune_sangsue",
			name = "Rune de la sangsue",
			element = "vol de vie",
			stat = "Esprit",
			amount = 0.04,
			chance = 0.6,
			cost = {
				{ id = "essence_essence_pure_de_sang", count = 1 },
				{ id = "reactif_colle_d_os", count = 1 },
			},
		},
		{
			id = "rune_ombre_furtive",
			name = "Rune de l'ombre furtive",
			element = "esquive",
			stat = "Agilite",
			amount = 0.04,
			chance = 0.65,
			cost = {
				{ id = "essence_essence_pure_de_ombre", count = 1 },
				{ id = "poudre_poudre_de_argent", count = 1 },
			},
		},
		{
			id = "rune_tranchant",
			name = "Rune du tranchant",
			element = "critique",
			stat = "Force",
			amount = 0.04,
			chance = 0.7,
			cost = {
				{ id = "lingot_lingot_d_acier_trempe", count = 2 },
				{ id = "poudre_poudre_de_cobalt", count = 1 },
			},
		},
		{
			id = "rune_bastion",
			name = "Rune du bastion",
			element = "résistance",
			stat = "Endurance",
			amount = 0.04,
			chance = 0.75,
			cost = {
				{ id = "lingot_lingot_de_argent", count = 1 },
				{ id = "reactif_argile", count = 1 },
			},
		},
		{
			id = "rune_oeil_de_faucon",
			name = "Rune de l'œil de faucon",
			element = "précision",
			stat = "Concentration",
			amount = 0.04,
			chance = 0.75,
			cost = {
				{ id = "reactif_verre_brut", count = 1 },
				{ id = "poudre_poudre_de_argent", count = 1 },
			},
		},
		{
			id = "rune_marees",
			name = "Rune des marées",
			element = "eau",
			stat = "Esprit",
			amount = 0.03,
			chance = 0.8,
			cost = {
				{ id = "essence_essence_mineure_de_eau", count = 2 },
				{ id = "reactif_gomme_arabique", count = 1 },
			},
		},
		{
			id = "rune_vent_leger",
			name = "Rune du vent léger",
			element = "vent",
			stat = "Agilite",
			amount = 0.03,
			chance = 0.85,
			cost = {
				{ id = "essence_essence_mineure_de_vent", count = 2 },
				{ id = "reactif_huile_de_lin", count = 1 },
			},
		},
		{
			id = "rune_fer_ancien",
			name = "Rune du fer ancien",
			element = "force",
			stat = "Force",
			amount = 0.03,
			chance = 0.85,
			cost = {
				{ id = "lingot_lingot_d_acier_noir", count = 1 },
				{ id = "poudre_poudre_de_fer", count = 2 },
			},
		},
		{
			id = "rune_savoir",
			name = "Rune du savoir",
			element = "sagesse",
			stat = "Intelligence",
			amount = 0.03,
			chance = 0.85,
			cost = {
				{ id = "essence_essence_mineure_de_arcane", count = 2 },
				{ id = "reactif_soufre", count = 1 },
			},
		},
	},
}

return EnchantData
