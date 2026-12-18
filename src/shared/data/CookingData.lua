--!strict
-- Cuisine et alchimie (données uniquement) : plats, boissons et potions, avec ingrédients réels
-- (identifiants de MaterialCatalog / MaterialData) et effets.
-- Effets possibles : { kind = "stat", stat = <nom de Stats.lua>, amount = <fraction de la valeur de
-- base> } ou { kind = "status", statusId = <identifiant de StatusData, bénéfique> }.
-- Les identifiants de plats commencent par "plat_", "boi_" ou "alc_" pour ne jamais recouvrir
-- ConsumableCatalog (potions de soin).

local CookingData: any = {
	-- Ordre d'affichage et catégories : un seul plat actif par catégorie.
	categories = { "nourriture", "boisson", "potion" },
	-- Durée de péremption d'un plat fabriqué, en secondes (passé ce délai, il ne peut plus être mangé).
	shelfLife = { nourriture = 7200, boisson = 3600, potion = 21600 },
	-- Qualité 1 à 5 : +1 par tranche de 20 niveaux au-dessus du niveau de la recette, plus un bonus
	-- de +1 tiré avec une chance de 15 %. Chaque qualité au-dessus de 1 ajoute 10 % à l'effet de stat.
	qualityStep = 20,
	qualityMax = 5,
	qualityBumpChance = 0.15,
	qualityEffectStep = 0.1,
	-- Plafond d'un bonus de stat fabriqué (avant qualité), en fraction de la valeur de base.
	statMax = 0.15,
	-- Durée d'un effet : 5 à 30 minutes.
	durationMin = 300,
	durationMax = 1800,

	recipes = {
		-- Plats (nourriture)
		{
			id = "plat_ragout_de_sanglier",
			name = "Ragoût de sanglier",
			category = "nourriture",
			level = 1,
			durationSeconds = 600,
			inputs = {
				{ id = "viande_viande_de_sanglier", count = 2 },
				{ id = "legume_carotte", count = 1 },
				{ id = "cond_sel_gris", count = 1 },
			},
			effects = { { kind = "status", statusId = "regeneration" } :: any },
		},
		{
			id = "plat_soupe_de_poireau",
			name = "Soupe de poireau",
			category = "nourriture",
			level = 1,
			durationSeconds = 420,
			inputs = {
				{ id = "legume_poireau", count = 2 },
				{ id = "legume_navet", count = 1 },
				{ id = "cond_sel_gris", count = 1 },
			},
			effects = { { kind = "stat", stat = "Endurance", amount = 0.04 } },
		},
		{
			id = "plat_truite_grillee",
			name = "Truite grillée",
			category = "nourriture",
			level = 1,
			durationSeconds = 600,
			inputs = {
				{ id = "poisson_truite", count = 2 },
				{ id = "herbe_melisse_des_rives", count = 1 },
				{ id = "cond_sel_gris", count = 1 },
			},
			effects = { { kind = "stat", stat = "Agilite", amount = 0.04 } },
		},
		{
			id = "plat_brochet_au_thym",
			name = "Brochet au thym",
			category = "nourriture",
			level = 2,
			durationSeconds = 600,
			inputs = {
				{ id = "poisson_brochet", count = 2 },
				{ id = "herbe_thym_de_la_sylve_grise", count = 1 },
			},
			effects = { { kind = "stat", stat = "Esprit", amount = 0.04 } },
		},
		{
			id = "plat_saumon_fume",
			name = "Saumon fumé",
			category = "nourriture",
			level = 2,
			durationSeconds = 900,
			inputs = {
				{ id = "poisson_saumon", count = 2 },
				{ id = "cond_sel_gris", count = 2 },
			},
			effects = { { kind = "stat", stat = "Endurance", amount = 0.05 } },
		},
		{
			id = "plat_lapin_aux_champignons",
			name = "Lapin aux champignons",
			category = "nourriture",
			level = 2,
			durationSeconds = 900,
			inputs = {
				{ id = "viande_viande_de_lapin", count = 2 },
				{ id = "champi_cepe", count = 1 },
				{ id = "legume_oignon", count = 1 },
			},
			effects = {
				{ kind = "stat", stat = "Force", amount = 0.03 },
				{ kind = "status", statusId = "protection" } :: any,
			},
		},
		{
			id = "plat_gateau_aux_fruits",
			name = "Gâteau aux fruits",
			category = "nourriture",
			level = 2,
			durationSeconds = 300,
			inputs = {
				{ id = "fruit_pomme_des_rives", count = 2 },
				{ id = "farine_farine_de_ble", count = 1 },
			},
			effects = { { kind = "stat", stat = "Esprit", amount = 0.03 } },
		},
		{
			id = "plat_tarte_aux_baies",
			name = "Tarte aux baies",
			category = "nourriture",
			level = 3,
			durationSeconds = 1200,
			inputs = {
				{ id = "fruit_mure_des_brumes", count = 2 },
				{ id = "farine_farine_de_avoine", count = 1 },
				{ id = "cond_cannelle", count = 1 },
			},
			effects = { { kind = "stat", stat = "Concentration", amount = 0.05 } },
		},
		{
			id = "plat_pain_de_seigle",
			name = "Pain de seigle",
			category = "nourriture",
			level = 4,
			durationSeconds = 900,
			inputs = {
				{ id = "farine_farine_de_seigle", count = 2 },
				{ id = "cond_cumin", count = 1 },
			},
			effects = { { kind = "status", statusId = "regeneration" } :: any },
		},
		{
			id = "plat_potage_de_citrouille",
			name = "Potage de citrouille",
			category = "nourriture",
			level = 3,
			durationSeconds = 600,
			inputs = {
				{ id = "legume_potiron", count = 2 },
				{ id = "cond_muscade", count = 1 },
			},
			effects = { { kind = "stat", stat = "Intelligence", amount = 0.04 } },
		},
		{
			id = "plat_salade_de_betterave",
			name = "Salade de betterave",
			category = "nourriture",
			level = 2,
			durationSeconds = 420,
			inputs = {
				{ id = "legume_betterave", count = 2 },
				{ id = "legume_radis", count = 1 },
				{ id = "herbe_achillee_des_rives", count = 1 },
			},
			effects = { { kind = "stat", stat = "Endurance", amount = 0.03 } },
		},
		{
			id = "plat_civet_de_cerf",
			name = "Civet de cerf",
			category = "nourriture",
			level = 3,
			durationSeconds = 1200,
			inputs = {
				{ id = "viande_viande_de_cerf", count = 2 },
				{ id = "champi_morille", count = 1 },
				{ id = "cond_poivre_noir", count = 1 },
			},
			effects = { { kind = "stat", stat = "Force", amount = 0.06 } },
		},
		{
			id = "plat_brochettes_de_perdrix",
			name = "Brochettes de perdrix",
			category = "nourriture",
			level = 2,
			durationSeconds = 600,
			inputs = {
				{ id = "viande_viande_de_perdrix", count = 2 },
				{ id = "cond_piment", count = 1 },
			},
			effects = { { kind = "stat", stat = "Agilite", amount = 0.05 } },
		},
		{
			id = "plat_omelette_aux_herbes",
			name = "Omelette aux herbes",
			category = "nourriture",
			level = 1,
			durationSeconds = 300,
			inputs = {
				{ id = "viande_viande_de_faisan", count = 1 },
				{ id = "legume_oignon", count = 1 },
				{ id = "herbe_melisse_des_rives", count = 1 },
			},
			effects = { { kind = "stat", stat = "Concentration", amount = 0.03 } },
		},
		{
			id = "plat_ragout_de_lievre",
			name = "Ragoût de lièvre",
			category = "nourriture",
			level = 4,
			durationSeconds = 1200,
			inputs = {
				{ id = "viande_viande_de_lievre", count = 3 },
				{ id = "legume_celeri", count = 1 },
				{ id = "cond_clou_de_girofle", count = 1 },
			},
			effects = { { kind = "status", statusId = "regeneration" } :: any },
		},
		{
			id = "plat_pate_de_sanglier_au_safran",
			name = "Pâté de sanglier au safran",
			category = "nourriture",
			level = 4,
			durationSeconds = 1500,
			inputs = {
				{ id = "viande_viande_de_sanglier", count = 2 },
				{ id = "cond_safran", count = 1 },
				{ id = "farine_farine_de_orge", count = 1 },
			},
			effects = {
				{ kind = "stat", stat = "Force", amount = 0.04 },
				{ kind = "status", statusId = "protection" } :: any,
			},
		},
		{
			id = "plat_festin_des_rives",
			name = "Festin des rives",
			category = "nourriture",
			level = 5,
			durationSeconds = 1800,
			inputs = {
				{ id = "viande_viande_de_cerf", count = 2 },
				{ id = "legume_panais", count = 1 },
				{ id = "fruit_pomme_des_rives", count = 1 },
			},
			effects = {
				{ kind = "stat", stat = "Endurance", amount = 0.06 },
				{ kind = "stat", stat = "Force", amount = 0.03 },
			},
		},
		{
			id = "plat_soupe_de_champignons",
			name = "Soupe de champignons",
			category = "nourriture",
			level = 2,
			durationSeconds = 420,
			inputs = {
				{ id = "champi_pleurote", count = 2 },
				{ id = "legume_oignon", count = 1 },
			},
			effects = { { kind = "status", statusId = "regeneration" } :: any },
		},

		-- Boissons
		{
			id = "boi_infusion_de_menthe",
			name = "Infusion de menthe",
			category = "boisson",
			level = 1,
			durationSeconds = 300,
			inputs = {
				{ id = "herbe_menthe_des_salines", count = 2 },
				{ id = "herbe_melisse_des_rives", count = 1 },
			},
			effects = { { kind = "stat", stat = "Intelligence", amount = 0.03 } },
		},
		{
			id = "boi_cidre_de_pomme",
			name = "Cidre de pomme",
			category = "boisson",
			level = 2,
			durationSeconds = 900,
			inputs = {
				{ id = "fruit_pomme_des_rives", count = 3 },
				{ id = "herbe_achillee_des_rives", count = 1 },
			},
			effects = { { kind = "stat", stat = "Endurance", amount = 0.03 } },
		},
		{
			id = "boi_jus_de_mure_fermente",
			name = "Jus de mûre fermenté",
			category = "boisson",
			level = 3,
			durationSeconds = 900,
			inputs = {
				{ id = "fruit_mure_des_brumes", count = 3 },
				{ id = "herbe_gentiane_des_brumes", count = 1 },
			},
			effects = { { kind = "stat", stat = "Concentration", amount = 0.04 } },
		},
		{
			id = "boi_tisane_de_camomille",
			name = "Tisane de camomille",
			category = "boisson",
			level = 1,
			durationSeconds = 600,
			inputs = {
				{ id = "herbe_camomille_des_salines", count = 2 },
				{ id = "herbe_consoude_des_salines", count = 1 },
			},
			effects = { { kind = "status", statusId = "protection" } :: any },
		},

		-- Potions (alchimie)
		{
			id = "alc_elixir_de_force",
			name = "Élixir de force",
			category = "potion",
			level = 1,
			durationSeconds = 900,
			inputs = {
				{ id = "herbe_achillee_des_rives", count = 2 },
				{ id = "poudre_poudre_de_fer", count = 1 },
				{ id = "reactif_soufre", count = 1 },
			},
			effects = { { kind = "stat", stat = "Force", amount = 0.1 } },
		},
		{
			id = "alc_philtre_de_givre",
			name = "Philtre de givre",
			category = "potion",
			level = 2,
			durationSeconds = 900,
			inputs = {
				{ id = "herbe_menthe_des_salines", count = 2 },
				{ id = "essence_essence_mineure_de_givre", count = 1 },
				{ id = "reactif_sel_de_mercure", count = 1 },
			},
			effects = { { kind = "stat", stat = "Concentration", amount = 0.08 } },
		},
		{
			id = "alc_tonique_de_nature",
			name = "Tonique de nature",
			category = "potion",
			level = 1,
			durationSeconds = 900,
			inputs = {
				{ id = "herbe_melisse_des_rives", count = 2 },
				{ id = "essence_essence_mineure_de_nature", count = 1 },
			},
			effects = { { kind = "status", statusId = "regeneration" } :: any },
		},
		{
			id = "alc_fiole_de_bastion",
			name = "Fiole de bastion",
			category = "potion",
			level = 2,
			durationSeconds = 900,
			inputs = {
				{ id = "herbe_consoude_des_salines", count = 2 },
				{ id = "poudre_poudre_de_zinc", count = 1 },
				{ id = "reactif_sel_de_mercure", count = 1 },
			},
			effects = { { kind = "status", statusId = "protection" } :: any },
		},
		{
			id = "alc_potion_de_vivacite",
			name = "Potion de vivacité",
			category = "potion",
			level = 1,
			durationSeconds = 600,
			inputs = {
				{ id = "fleur_violette", count = 2 },
				{ id = "reactif_soufre", count = 1 },
				{ id = "herbe_trefle_des_salines", count = 1 },
			},
			effects = { { kind = "stat", stat = "Agilite", amount = 0.08 } },
		},
		{
			id = "alc_elixir_de_savoir",
			name = "Élixir de savoir",
			category = "potion",
			level = 3,
			durationSeconds = 900,
			inputs = {
				{ id = "champi_pleurote", count = 2 },
				{ id = "essence_essence_mineure_de_arcane", count = 1 },
				{ id = "reactif_alcool_pur", count = 1 },
			},
			effects = { { kind = "stat", stat = "Intelligence", amount = 0.08 } },
		},
		{
			id = "alc_fiole_de_concentration",
			name = "Fiole de concentration",
			category = "potion",
			level = 3,
			durationSeconds = 900,
			inputs = {
				{ id = "herbe_gentiane_des_brumes", count = 2 },
				{ id = "reactif_alcool_pur", count = 1 },
				{ id = "poudre_poudre_de_cuivre", count = 1 },
			},
			effects = { { kind = "stat", stat = "Concentration", amount = 0.08 } },
		},
		{
			id = "alc_draught_d_esprit",
			name = "Breuvage d'esprit",
			category = "potion",
			level = 3,
			durationSeconds = 1200,
			inputs = {
				{ id = "herbe_pissenlit_des_brumes", count = 2 },
				{ id = "essence_essence_mineure_de_lumiere", count = 1 },
				{ id = "reactif_cire_d_abeille", count = 1 },
			},
			effects = { { kind = "stat", stat = "Esprit", amount = 0.08 } },
		},
		{
			id = "alc_philtre_de_foudre",
			name = "Philtre de foudre",
			category = "potion",
			level = 1,
			durationSeconds = 600,
			inputs = {
				{ id = "essence_essence_mineure_de_foudre", count = 1 },
				{ id = "poudre_poudre_de_cuivre", count = 1 },
				{ id = "herbe_melisse_des_rives", count = 1 },
			},
			effects = { { kind = "stat", stat = "Agilite", amount = 0.06 } },
		},
		{
			id = "alc_baume_de_sang",
			name = "Baume de sang",
			category = "potion",
			level = 2,
			durationSeconds = 900,
			inputs = {
				{ id = "herbe_arnica_des_salines", count = 2 },
				{ id = "essence_essence_mineure_de_sang", count = 1 },
			},
			effects = { { kind = "status", statusId = "regeneration" } :: any },
		},
		{
			id = "alc_huile_de_resistance",
			name = "Huile de résistance",
			category = "potion",
			level = 6,
			durationSeconds = 900,
			inputs = {
				{ id = "reactif_huile_de_lin", count = 1 },
				{ id = "reactif_argile", count = 1 },
				{ id = "herbe_consoude_des_salines", count = 2 },
			},
			effects = {
				{ kind = "stat", stat = "Endurance", amount = 0.08 },
				{ kind = "status", statusId = "protection" } :: any,
			},
		},
		{
			id = "alc_essence_de_braise",
			name = "Essence de braise",
			category = "potion",
			level = 2,
			durationSeconds = 900,
			inputs = {
				{ id = "essence_essence_mineure_de_feu", count = 1 },
				{ id = "poudre_poudre_de_zinc", count = 1 },
				{ id = "reactif_resine_de_pin", count = 1 },
			},
			effects = { { kind = "stat", stat = "Intelligence", amount = 0.06 } },
		},
		{
			id = "alc_elixir_des_ombres",
			name = "Élixir des ombres",
			category = "potion",
			level = 2,
			durationSeconds = 900,
			inputs = {
				{ id = "essence_essence_mineure_de_ombre", count = 1 },
				{ id = "herbe_belladone_des_salines", count = 1 },
				{ id = "reactif_charbon_actif", count = 1 },
			},
			effects = { { kind = "stat", stat = "Esprit", amount = 0.06 } },
		},
	} :: { any },
}

return CookingData
