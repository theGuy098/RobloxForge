--!strict
-- Récolte : Verte Démesure (PLAN_DIRECTEUR §15.3 et §16.1). Raccord : docs/reprise/branchement/recolte_regions.md.
-- Matières de MaterialCatalog uniquement ; les plus chères sortent loin du centre (niveau de gisement).

local C = require("./Commun")

return C.region({
	region = "verte_demesure",
	center = { 24700, -8250 },
	levels = { 100, 125 },
	levelStep = 450,
	-- Villes : rien ne pousse dans leurs rues.
	keepOut = { { 24700, -8250, 1600 }, { 16700, -4850, 1400 } },
	spots = {
		{ kind = "arbre", x = 26360, z = -8250 },
		{ kind = "verger", x = 26138, z = -7420 },
		{ kind = "herbe", x = 26351, z = -8076 },
		{ kind = "champignon", x = 26043, z = -7274 },
	},
	order = { "arbre", "verger", "herbe", "champignon", "minerai" },
	kinds = {
		arbre = C.kind("arbre", {
			biomes = {
				jungle = 4,
				foret_bambous = 3,
				foret_nuages = 2,
				mangrove = 2,
				vallee_fluviale = 1,
			},
			pool = {
				C.entry("bois_bois_de_noyer_du_col_noir", 4),
				C.entry("bois_bois_de_cedre_du_col_noir", 4),
				C.entry("bois_bois_de_if_du_col_noir", 3),
				C.entry("bois_ench_bois_de_chene_givre", 2),
				C.entry("bois_ench_bois_de_saule_givre", 1, 110),
			},
		}),
		verger = C.kind("verger", {
			biomes = { jungle = 2, foret_bambous = 0.5 },
			pool = {
				C.entry("fruit_peche_du_col_noir", 4),
				C.entry("fruit_framboise_du_col_noir", 3),
				C.entry("fruit_baie_de_genievre_du_col_noir", 2),
				C.entry("cond_sucre_brun", 2),
			},
		}),
		herbe = C.kind("herbe", {
			biomes = {
				jungle = 2,
				foret_nuages = 3,
				mangrove = 2,
				foret_bambous = 1,
				vallee_fluviale = 2,
			},
			pool = {
				C.entry("herbe_mandragore_du_col_noir", 3),
				C.entry("herbe_belladone_du_col_noir", 3),
				C.entry("herbe_arnica_du_col_noir", 3),
				C.entry("fleur_pivoine", 2),
				C.entry("reactif_latex", 2),
				C.entry("reactif_guano", 1.5),
				C.entry("cond_miel_sauvage", 1.5, 110),
			},
		}),
		champignon = C.kind("champignon", {
			biomes = { foret_nuages = 3, jungle = 1, foret_bambous = 1 },
			pool = {
				C.entry("champi_mycelium_ancien", 3),
				C.entry("champi_chanterelle", 5),
			},
		}),
		minerai = C.kind("minerai", {
			biomes = {
				hauts_pics_enneiges = 3,
				foret_nuages = 1,
				jungle = 0.5,
				plages_dunes_cotieres = 0.3,
			},
			pool = {
				C.entry("minerai_minerai_de_platine", 3),
				C.entry("pierre_bloc_de_porphyre", 4),
				C.entry("pierre_bloc_de_albatre", 4),
				C.entry("gemme_corail_brut", 2),
				C.entry("gemme_il_de_tigre_brute", 2),
				C.entry("minerai_minerai_de_orichalque", 0.5, 112),
			},
			slope = { 0.1, 1.6 },
		}),
	},
})
