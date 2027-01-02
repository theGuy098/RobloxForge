--!strict
-- Récolte : Confins Brisés (PLAN_DIRECTEUR §15.3 et §16.1). Raccord : docs/reprise/branchement/recolte_regions.md.
-- Matières de MaterialCatalog uniquement ; les plus chères sortent loin du centre (niveau de gisement).

local C = require("./Commun")

return C.region({
	region = "confins_brises",
	center = { -9650, -9150 },
	levels = { 160, 185 },
	levelStep = 450,
	-- Villes : rien ne pousse dans leurs rues.
	keepOut = { { -9650, -9150, 500 }, { -1000, -10750, 1700 } },
	spots = {
		{ kind = "arbre", x = -10472, z = -9325 },
		{ kind = "herbe", x = -9090, z = -9150 },
		{ kind = "champignon", x = -9102, z = -9034 },
		{ kind = "minerai", x = -9138, z = -8922 },
	},
	order = { "arbre", "herbe", "champignon", "minerai" },
	kinds = {
		arbre = C.kind("arbre", {
			biomes = {
				foret_petrifiee = 1.5,
				foret_feuillus = 1.5,
				terres_corrompues = 0.1,
				vallee_fluviale = 1,
			},
			pool = {
				C.entry("bois_bois_de_chene_de_l_antique_couronne", 4),
				C.entry("bois_bois_de_if_de_l_antique_couronne", 3),
				C.entry("bois_bois_de_cedre_de_l_antique_couronne", 3),
				C.entry("bois_ench_bois_de_chene_ancestral", 0.3, 175),
			},
		}),
		herbe = C.kind("herbe", {
			biomes = {
				terres_corrompues = 2,
				champ_bataille_ancien = 3,
				vallee_fluviale = 2,
				plages_dunes_cotieres = 1,
			},
			pool = {
				C.entry("herbe_ortie_de_l_antique_couronne", 2),
				C.entry("herbe_lotus_de_l_antique_couronne", 1, 170),
				C.entry("reactif_cochenille", 8),
				C.entry("reactif_gaude", 8),
				C.entry("reactif_guano", 6),
				C.entry("cond_sirop_d_erable", 2),
			},
		}),
		champignon = C.kind("champignon", {
			biomes = { foret_petrifiee = 2, terres_corrompues = 1, champ_bataille_ancien = 0.5 },
			pool = {
				C.entry("champi_truffe", 0.6),
				C.entry("champi_champignon_de_cendre", 0.6),
				C.entry("champi_champignon_luisant", 10),
			},
		}),
		minerai = C.kind("minerai", {
			biomes = {
				hauts_pics_enneiges = 3,
				terres_corrompues = 1,
				champ_bataille_ancien = 1,
				cote_rocheuse = 2,
			},
			pool = {
				C.entry("pierre_bloc_de_pierre_runique", 1),
				C.entry("pierre_bloc_de_pierre_de_brume", 2),
				C.entry("pierre_bloc_de_gneiss", 8),
				C.entry("minerai_minerai_de_mithril", 1.5),
				C.entry("gemme_cristal_de_roche_brut", 2),
				C.entry("minerai_minerai_de_astralium", 0.02, 175),
				C.entry("gemme_cristal_d_ombre_brut", 0.4, 170),
			},
			slope = { 0, 1.6 },
		}),
	},
})
