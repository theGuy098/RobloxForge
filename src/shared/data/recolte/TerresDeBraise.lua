--!strict
-- Récolte : Terres de Braise (PLAN_DIRECTEUR §15.3 et §16.1). Raccord : docs/reprise/branchement/recolte_regions.md.
-- Matières de MaterialCatalog uniquement ; les plus chères sortent loin du centre (niveau de gisement).

local C = require("./Commun")

return C.region({
	region = "terres_de_braise",
	center = { 13700, 8350 },
	levels = { 120, 145 },
	levelStep = 450,
	-- Villes : rien ne pousse dans leurs rues.
	keepOut = { { 13700, 8350, 1300 } },
	spots = {
		{ kind = "arbre", x = 15053, z = 8492 },
		{ kind = "herbe", x = 13020, z = 9528 },
		{ kind = "champignon", x = 15030, z = 8633 },
		{ kind = "minerai", x = 15060, z = 8350 },
	},
	order = { "arbre", "herbe", "champignon", "minerai" },
	kinds = {
		arbre = C.kind("arbre", {
			biomes = {
				foret_petrifiee = 5,
				foret_feuillus = 3,
				plaine_cendres = 0.5,
				vallee_fluviale = 2,
			},
			pool = {
				C.entry("bois_bois_de_chene_des_cendres_vives", 4),
				C.entry("bois_bois_de_if_des_cendres_vives", 3),
				C.entry("bois_bois_de_charme_des_cendres_vives", 3),
				C.entry("bois_ench_bois_de_chene_ardent", 0.3, 135),
			},
		}),
		herbe = C.kind("herbe", {
			biomes = {
				plaine_cendres = 2,
				steppe = 3,
				prairie_vallonnee = 3,
				champs_geothermiques = 1,
				lacs_altitude = 2,
			},
			pool = {
				C.entry("herbe_plantain_des_cendres_vives", 2),
				C.entry("herbe_mandragore_des_cendres_vives", 1, 130),
				C.entry("reactif_soufre", 4),
				C.entry("reactif_cendre_fine", 4),
				C.entry("reactif_charbon_actif", 3),
				C.entry("legume_lentille", 2),
				C.entry("cereale_sorgho", 2),
			},
		}),
		champignon = C.kind("champignon", {
			biomes = { foret_petrifiee = 2, plaine_cendres = 1, foret_feuillus = 2 },
			pool = {
				C.entry("champi_bolet_pourpre", 2),
				C.entry("champi_champignon_cristallin", 1, 130),
				C.entry("champi_coulemelle", 4),
			},
		}),
		minerai = C.kind("minerai", {
			biomes = {
				plateau_foudroye = 4,
				champs_geothermiques = 4,
				plaine_cendres = 1.5,
				volcan_actif = 2,
			},
			pool = {
				C.entry("pierre_bloc_de_pierre_de_lave", 4),
				C.entry("pierre_bloc_de_basalte", 2),
				C.entry("pierre_bloc_de_pierre_ponce", 4),
				C.entry("minerai_minerai_de_titane", 4),
				C.entry("gemme_cristal_de_roche_brut", 1.5),
				C.entry("minerai_minerai_de_obsidienne", 0.8, 130),
				C.entry("minerai_minerai_de_adamantite", 0.5, 138),
			},
			slope = { 0, 1.6 },
		}),
	},
})
