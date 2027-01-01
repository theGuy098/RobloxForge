--!strict
-- Récolte : Couronne Blanche (PLAN_DIRECTEUR §15.3 et §16.1). Raccord : docs/reprise/branchement/recolte_regions.md.
-- Matières de MaterialCatalog uniquement ; les plus chères sortent loin du centre (niveau de gisement).

local C = require("./Commun")

return C.region({
	region = "couronne_blanche",
	center = { 5850, -21900 },
	levels = { 90, 115 },
	levelStep = 450,
	-- Villes : rien ne pousse dans leurs rues.
	keepOut = { { 5850, -21900, 1600 } },
	spots = {
		{ kind = "arbre", x = 7510, z = -21900 },
		{ kind = "herbe", x = 7501, z = -21726 },
		{ kind = "champignon", x = 7474, z = -21555 },
		{ kind = "verger", x = 7429, z = -21387 },
	},
	order = { "arbre", "herbe", "champignon", "verger", "minerai" },
	kinds = {
		arbre = C.kind("arbre", {
			biomes = {
				taiga = 4,
				foret_coniferes = 4,
				foret_givree = 2,
				foret_feuillus = 2,
				vallee_fluviale = 1,
			},
			pool = {
				C.entry("bois_bois_de_epicea_de_la_couronne_blanche", 5),
				C.entry("bois_bois_de_pin_de_la_couronne_blanche", 5),
				C.entry("bois_bois_de_meleze_de_la_couronne_blanche", 4),
				C.entry("bois_bois_de_bouleau_de_la_couronne_blanche", 3),
				C.entry("bois_ench_bois_de_epicea_lumineux", 0.4, 105),
			},
		}),
		herbe = C.kind("herbe", {
			biomes = { taiga = 2, toundra = 4, vallee_fluviale = 2, foret_givree = 1 },
			pool = {
				C.entry("herbe_gentiane_de_la_couronne_blanche", 4),
				C.entry("herbe_achillee_de_la_couronne_blanche", 4),
				C.entry("herbe_romarin_de_la_couronne_blanche", 3),
				C.entry("herbe_aconit_de_la_couronne_blanche", 1.5, 100),
				C.entry("fleur_chardon", 2),
				C.entry("fleur_lys", 2),
				C.entry("reactif_argile", 2),
			},
		}),
		champignon = C.kind("champignon", {
			biomes = { taiga = 2, foret_givree = 2, foret_feuillus = 3 },
			pool = {
				C.entry("champi_vesse_de_loup", 5),
				C.entry("champi_champignon_luisant", 3),
			},
		}),
		verger = C.kind("verger", {
			biomes = { foret_feuillus = 1, taiga = 0.3 },
			pool = {
				C.entry("fruit_raisin_de_la_couronne_blanche", 4),
				C.entry("fruit_fraise_de_la_couronne_blanche", 3),
				C.entry("fruit_eglantine_de_la_couronne_blanche", 3),
			},
		}),
		minerai = C.kind("minerai", {
			biomes = {
				hauts_pics_enneiges = 4,
				toundra = 1.5,
				fjords = 2,
				glacier = 2,
				taiga = 0.3,
			},
			pool = {
				C.entry("pierre_bloc_de_gneiss", 5),
				C.entry("pierre_bloc_de_albatre", 3),
				C.entry("minerai_minerai_de_titane", 3),
				C.entry("pierre_bloc_de_tuf", 3),
				C.entry("gemme_ambre_brute", 1),
				C.entry("minerai_minerai_de_mithril", 0.8, 100),
				C.entry("gemme_cristal_de_givre_brut", 0.3, 105),
			},
			slope = { 0, 1.6 },
		}),
	},
})
