--!strict
-- Récolte : Steppes d'Ocre (PLAN_DIRECTEUR §15.3 et §16.1). Raccord : docs/reprise/branchement/recolte_regions.md.
-- Matières de MaterialCatalog uniquement ; les plus chères sortent loin du centre (niveau de gisement).

local C = require("./Commun")

return C.region({
	region = "steppes_d_ocre",
	center = { -15000, 11750 },
	levels = { 45, 70 },
	levelStep = 450,
	-- Villes : rien ne pousse dans leurs rues.
	keepOut = { { -15000, 11750, 1500 } },
	spots = {
		{ kind = "arbre", x = -13440, z = 11750 },
		{ kind = "herbe", x = -13449, z = 11913 },
		{ kind = "champ", x = -13474, z = 12074 },
		{ kind = "minerai", x = -13516, z = 12232 },
	},
	order = { "arbre", "herbe", "champ", "minerai" },
	kinds = {
		arbre = C.kind("arbre", {
			biomes = { savane = 1, vallee_fluviale = 4, salines = 0.3, steppe = 1 },
			pool = {
				C.entry("bois_bois_de_chene_des_salines", 4),
				C.entry("bois_bois_de_frene_des_salines", 4),
				C.entry("bois_bois_de_orme_des_salines", 3),
				C.entry("bois_bois_de_cedre_des_salines", 2),
				C.entry("bois_ench_bois_de_chene_cristallise", 2, 52),
				C.entry("bois_ench_bois_de_saule_cristallise", 1, 60),
			},
		}),
		herbe = C.kind("herbe", {
			biomes = {
				savane = 3,
				steppe = 3,
				salines = 1,
				vallee_fluviale = 2,
				canyons_mesas = 0.5,
			},
			pool = {
				C.entry("herbe_menthe_des_salines", 4),
				C.entry("herbe_arnica_des_salines", 4),
				C.entry("fleur_iris", 2),
				C.entry("fleur_fleur_de_sel", 2),
				C.entry("reactif_resine_de_pin", 2),
				C.entry("reactif_seve_d_erable", 2, 50),
				C.entry("herbe_belladone_des_salines", 1, 55),
			},
		}),
		champ = C.kind("champ", {
			biomes = { savane = 2, steppe = 3 },
			pool = {
				C.entry("cereale_seigle", 4),
				C.entry("cereale_mais", 4),
				C.entry("fibre_ramie_brut", 3),
				C.entry("legume_celeri", 2),
				C.entry("legume_pois", 2),
				C.entry("cereale_millet", 2, 52),
				C.entry("cond_paprika", 1.5),
				C.entry("cond_cumin", 1.5, 55),
			},
		}),
		minerai = C.kind("minerai", {
			biomes = { canyons_mesas = 4, savane = 0.6, steppe = 0.6, salines = 1.5 },
			pool = {
				C.entry("minerai_minerai_de_argent", 4),
				C.entry("minerai_minerai_de_nickel", 3),
				C.entry("pierre_bloc_de_gres", 5),
				C.entry("pierre_bloc_de_schiste", 3),
				C.entry("pierre_bloc_de_silex", 3),
				C.entry("minerai_minerai_de_cobalt", 2, 50),
				C.entry("minerai_minerai_de_or", 1, 58),
				C.entry("gemme_jade_brut", 0.6),
				C.entry("gemme_turquoise_brut", 0.4, 55),
			},
			slope = { 0, 1.6 },
		}),
	},
})
