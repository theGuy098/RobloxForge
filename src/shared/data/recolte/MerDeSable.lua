--!strict
-- Récolte : Mer de Sable (PLAN_DIRECTEUR §15.3 et §16.1). Raccord : docs/reprise/branchement/recolte_regions.md.
-- Matières de MaterialCatalog uniquement ; les plus chères sortent loin du centre (niveau de gisement).

local C = require("./Commun")

return C.region({
	region = "mer_de_sable",
	center = { -1500, 20300 },
	levels = { 70, 95 },
	levelStep = 450,
	-- Villes : rien ne pousse dans leurs rues.
	keepOut = { { -1500, 20300, 1700 } },
	spots = {
		{ kind = "arbre", x = -1684, z = 22050 },
		{ kind = "verger", x = -1866, z = 22022 },
		{ kind = "herbe", x = 260, z = 20300 },
		{ kind = "minerai", x = 250, z = 20484 },
	},
	order = { "arbre", "verger", "herbe", "minerai" },
	kinds = {
		arbre = C.kind("arbre", {
			biomes = { oasis = 5, vallee_fluviale = 3, foret_feuillus = 2, cote_rocheuse = 0.2 },
			pool = {
				C.entry("bois_bois_de_cedre_des_sables_runiques", 5),
				C.entry("bois_bois_de_frene_des_sables_runiques", 4),
				C.entry("bois_bois_de_pin_des_sables_runiques", 4),
				C.entry("bois_ench_bois_de_chene_runique", 0.6, 80),
				C.entry("bois_ench_bois_de_orme_runique", 0.4, 85),
			},
		}),
		verger = C.kind("verger", {
			biomes = { oasis = 4 },
			pool = {
				C.entry("fruit_abricot_des_sables_runiques", 4),
				C.entry("fruit_myrtille_des_sables_runiques", 3),
				C.entry("fruit_baie_de_sureau_des_sables_runiques", 3),
			},
		}),
		herbe = C.kind("herbe", {
			biomes = {
				oasis = 3,
				desert_dunes = 0.4,
				desert_rocheux = 1,
				plages_dunes_cotieres = 1,
				canyons_mesas = 0.6,
			},
			pool = {
				C.entry("herbe_valeriane_des_sables_runiques", 4),
				C.entry("herbe_lavande_des_sables_runiques", 4),
				C.entry("herbe_digitale_des_sables_runiques", 2, 76),
				C.entry("fleur_pensee", 2),
				C.entry("fleur_fleur_de_cendre", 2),
				C.entry("reactif_sable_fin", 3),
			},
		}),
		minerai = C.kind("minerai", {
			biomes = { desert_rocheux = 3, canyons_mesas = 3, desert_dunes = 0.5, salines = 1 },
			pool = {
				C.entry("pierre_bloc_de_pierre_ponce", 5),
				C.entry("pierre_bloc_de_tuf", 5),
				C.entry("pierre_bloc_de_porphyre", 3),
				C.entry("cond_sel_rose", 3),
				C.entry("gemme_peridot_brut", 1),
				C.entry("minerai_minerai_de_titane", 1.5, 76),
				C.entry("minerai_minerai_de_platine", 0.8, 82),
				C.entry("gemme_diamant_brut", 0.25, 88),
			},
			slope = { 0, 1.6 },
		}),
	},
})
