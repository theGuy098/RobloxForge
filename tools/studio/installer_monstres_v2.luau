--!nocheck
-- GÉNÉRÉ par art/blender/monstres_v2/generer_donnees.py : ne pas modifier à la main.
-- Installe les monstres v2 (GLB de art/export/monstres_v2, une fois envoyés à Roblox) dans ReplicatedStorage.MonsterVisuals.
-- À lancer en mode Edit, sous le verrou Studio (tools/verrou_studio.sh) : execute_luau avec ce fichier.
--   MODE = "installer" : pour chaque espèce, l'ancien gabarit est DÉPLACÉ dans ServerStorage.MonsterVisualsAnciens (jamais écrasé),
--                         puis le modèle v2 est posé sous le même nom. Rejouable : un modèle déjà en v2 est ignoré (FORCE = true : refait).
--   MODE = "retour"    : remet l'ancien gabarit à sa place (supprime le modèle v2).
--   MODE = "matiere"   : passe en SmoothPlastic tout Fabric d'un modèle v2 dont le rôle n'est pas un vrai tissu (TISSUS), sans rien reconstruire.
--   MODE = "verifier"  : compte les maillages, les Motor6D, la hauteur et l'écart au sol, sans rien changer.
-- Contrat : docs/monstres/contrat_modeles.md (Racine au sol, avant -Z, une Part invisible par articulation, un Motor6D par
-- articulation, C1 = identité, maillages « Monstre_<id>__<Articulation>__<role> » soudés à leur articulation, 1 unité = 1 stud).
local MODE = "installer"
local SEULEMENT = nil -- par exemple { "rat_des_cales", "heron_de_sel" } ; nil = toutes les espèces des lots envoyés
local FORCE = false

local InsertService = game:GetService("InsertService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

-- Squelettes (tools/monstres/squelettes.json) : { articulation, parent }, parents d'abord.
local SQUELETTES = {
	Amorphe = {
		{ "Corps", "Racine" },
	},
	Bipede = {
		{ "Bassin", "Racine" }, { "Poitrine", "Bassin" }, { "Cou", "Poitrine" }, { "Tete", "Cou" }, { "EpauleG", "Poitrine" }, { "CoudeG", "EpauleG" }, { "MainG", "CoudeG" }, { "EpauleD", "Poitrine" }, { "CoudeD", "EpauleD" }, { "MainD", "CoudeD" }, { "HancheG", "Bassin" }, { "GenouG", "HancheG" }, { "PiedG", "GenouG" }, { "HancheD", "Bassin" }, { "GenouD", "HancheD" }, { "PiedD", "GenouD" },
	},
	Crustace = {
		{ "Corps", "Racine" }, { "Tete", "Corps" }, { "PinceBrasG", "Corps" }, { "PinceMainG", "PinceBrasG" }, { "PinceBrasD", "Corps" }, { "PinceMainD", "PinceBrasD" }, { "P1CuisseG", "Corps" }, { "P1TarseG", "P1CuisseG" }, { "P1CuisseD", "Corps" }, { "P1TarseD", "P1CuisseD" }, { "P2CuisseG", "Corps" }, { "P2TarseG", "P2CuisseG" }, { "P2CuisseD", "Corps" }, { "P2TarseD", "P2CuisseD" }, { "P3CuisseG", "Corps" }, { "P3TarseG", "P3CuisseG" }, { "P3CuisseD", "Corps" }, { "P3TarseD", "P3CuisseD" },
	},
	Flottant = {
		{ "Corps", "Racine" }, { "Tete", "Corps" }, { "BrasG", "Corps" }, { "BrasD", "Corps" },
	},
	Massif = {
		{ "Bassin", "Racine" }, { "Poitrine", "Bassin" }, { "Tete", "Poitrine" }, { "EpauleG", "Poitrine" }, { "CoudeG", "EpauleG" }, { "PoingG", "CoudeG" }, { "EpauleD", "Poitrine" }, { "CoudeD", "EpauleD" }, { "PoingD", "CoudeD" }, { "HancheG", "Bassin" }, { "GenouG", "HancheG" }, { "PiedG", "GenouG" }, { "HancheD", "Bassin" }, { "GenouD", "HancheD" }, { "PiedD", "GenouD" },
	},
	Quadrupede = {
		{ "Bassin", "Racine" }, { "Colonne", "Bassin" }, { "Poitrine", "Colonne" }, { "Cou", "Poitrine" }, { "Tete", "Cou" }, { "Machoire", "Tete" }, { "Queue1", "Bassin" }, { "Queue2", "Queue1" }, { "EpauleAvG", "Poitrine" }, { "CoudeAvG", "EpauleAvG" }, { "PatteAvG", "CoudeAvG" }, { "HancheArG", "Bassin" }, { "GenouArG", "HancheArG" }, { "PatteArG", "GenouArG" }, { "EpauleAvD", "Poitrine" }, { "CoudeAvD", "EpauleAvD" }, { "PatteAvD", "CoudeAvD" }, { "HancheArD", "Bassin" }, { "GenouArD", "HancheArD" }, { "PatteArD", "GenouArD" },
	},
	Serpentiforme = {
		{ "Tete", "Racine" }, { "S1", "Tete" }, { "S2", "S1" }, { "S3", "S2" }, { "S4", "S3" }, { "S5", "S4" }, { "S6", "S5" }, { "S7", "S6" },
	},
	Volant = {
		{ "Corps", "Racine" }, { "Tete", "Corps" }, { "AileG", "Corps" }, { "BoutAileG", "AileG" }, { "AileD", "Corps" }, { "BoutAileD", "AileD" }, { "SerreG", "Corps" }, { "SerreD", "Corps" },
	},
}

local LOTS = {
	lot_01 = { assetId = 126847828024715 },
	lot_02 = { assetId = 80818665919007 },
	lot_03 = { assetId = 106943087803676 },
	lot_04 = { assetId = 92646719661478 },
	lot_05 = { assetId = 71727006714826 },
	lot_b_01 = { assetId = 140703328072413 },
	lot_b_02 = { assetId = 106121605720308 },
	lot_c_01 = { assetId = 138542958893700 },
	lot_c_02 = { assetId = 109757664748458 },
	lot_e_01 = { assetId = 0 },
	lot_p_01 = { assetId = 117846313425162 },
}

-- Repère de Blender du modèle final : 1 unité = 1 stud, Z haut, avant -Y, gauche +X, origine = Racine (au sol, au centre).
-- Vrais tissus : seuls ces rôles gardent Fabric (pelages, peaux et plumes : SmoothPlastic).
local TISSUS = { bandana = true, cape = true, capuche = true, chapeau = true, chemise = true, cire = true, corde = true, feuille = true, gilet = true, haillons = true, haillons2 = true, manteau = true, manteau2 = true, paille = true, pantalon = true, robe = true, robe2 = true, sac = true, tabard = true, toile = true }
local ESPECES = {
	rat_des_cales = {
		lot = "lot_01",
		morphotype = "Quadrupede",
		hauteur = 1.9,
		pivots = {
			Bassin = { 0, 1.2639, 0.9866 },
			Colonne = { 0, 0.1965, 1.1412 },
			Cou = { 0, -1.4201, 0.9443 },
			CoudeAvD = { -0.3816, -1.2422, 0.4812 },
			CoudeAvG = { 0.3816, -1.2422, 0.4812 },
			EpauleAvD = { -0.3506, -1.1597, 0.7906 },
			EpauleAvG = { 0.3506, -1.1597, 0.7906 },
			GenouArD = { -0.5672, 0.9339, 0.5328 },
			GenouArG = { 0.5672, 0.9339, 0.5328 },
			HancheArD = { -0.5157, 1.367, 0.9866 },
			HancheArG = { 0.5157, 1.367, 0.9866 },
			Machoire = { 0, -1.9363, 0.903 },
			PatteArD = { -0.5157, 1.6558, 0.2028 },
			PatteArG = { 0.5157, 1.6558, 0.2028 },
			PatteAvD = { -0.3713, -1.3247, 0.1409 },
			PatteAvG = { 0.3713, -1.3247, 0.1409 },
			Poitrine = { 0, -1.1081, 0.8422 },
			Queue1 = { 0, 1.7744, 0.935 },
			Queue2 = { 0, 2.3777, 0.6256 },
			Racine = { 0, 0.0779, -0.0241 },
			Tete = { 0, -1.6754, 1.0691 },
		},
		n = 32,
		refs = {
			{ "Bassin__corps", 0, 1.3154, 1.0072 },
			{ "Machoire__ivoire", 0, -2.9686, 0.9614 },
			{ "Poitrine__corps", 0, -1.1081, 0.8422 },
			{ "Queue2__chair", 0.0069, 2.7459, 0.4098 },
			{ "Colonne__poil", 0, 0.1072, 1.6062 },
			{ "PatteArG__chair", 0.5235, 1.3398, 0.0996 },
		},
		roles = {
			chair = { 196, 140, 128, "SmoothPlastic" },
			corde = { 206, 86, 76, "Fabric" },
			corps = { 92, 84, 80, "SmoothPlastic" },
			ivoire = { 226, 216, 190, "SmoothPlastic" },
			oeil = { 56, 40, 38, "SmoothPlastic" },
			poil = { 65, 59, 56, "SmoothPlastic" },
			sombre = { 62, 52, 52, "SmoothPlastic" },
			toile = { 177, 159, 122, "Fabric" },
			ventre = { 125, 114, 108, "SmoothPlastic" },
		},
	},
	mouette_charognarde = {
		lot = "lot_01",
		morphotype = "Volant",
		hauteur = 3,
		pivots = {
			AileD = { -0.4609, 0.0912, 2.1325 },
			AileG = { 0.7825, 0.0912, 2.1325 },
			BoutAileD = { -2.3261, 0.3398, 2.7915 },
			BoutAileG = { 2.6476, 0.3398, 2.7915 },
			Corps = { 0.1608, 0.3398, 1.8589 },
			Racine = { 0.1608, 0.2155, -0.0062 },
			SerreD = { -0.1874, 0.3647, 1.4237 },
			SerreG = { 0.5089, 0.3647, 1.4237 },
			Tete = { 0.1608, -0.7171, 2.1325 },
		},
		n = 24,
		refs = {
			{ "AileD__corps", -1.3782, 0.5313, 2.4564 },
			{ "BoutAileG__sombre", 3.9874, 1.0257, 2.6122 },
			{ "Tete__tache", 0.1608, -2.06, 2.2568 },
			{ "SerreG__pattes", 0.5431, 0.007, 0.6583 },
			{ "BoutAileD__sombre", -3.7998, 0.9022, 2.6122 },
			{ "AileG__ventre", 1.7705, 1.4191, 2.3558 },
		},
		roles = {
			algue = { 64, 120, 100, "SmoothPlastic" },
			bec = { 240, 184, 56, "SmoothPlastic" },
			corps = { 122, 128, 132, "SmoothPlastic" },
			ivoire = { 226, 216, 190, "SmoothPlastic" },
			oeil = { 222, 196, 104, "SmoothPlastic" },
			os = { 226, 216, 190, "SmoothPlastic" },
			pattes = { 226, 130, 100, "SmoothPlastic" },
			sombre = { 62, 52, 52, "SmoothPlastic" },
			tache = { 220, 72, 60, "SmoothPlastic" },
			ventre = { 222, 216, 200, "SmoothPlastic" },
		},
	},
	naufrage_errant = {
		lot = "lot_01",
		morphotype = "Bipede",
		hauteur = 5.2,
		pivots = {
			Bassin = { -0.0243, 0.7848, 2.2364 },
			Cou = { -0.0243, -0.149, 3.8397 },
			CoudeD = { -1.0931, -0.5294, 2.4113 },
			CoudeG = { 1.0446, -0.5294, 2.4113 },
			EpauleD = { -0.9959, -0.0435, 3.6745 },
			EpauleG = { 0.9474, -0.0435, 3.6745 },
			GenouD = { -0.4615, 0.7071, 1.119 },
			GenouG = { 0.413, 0.7071, 1.119 },
			HancheD = { -0.4615, 0.7848, 2.1878 },
			HancheG = { 0.413, 0.7848, 2.1878 },
			MainD = { -1.0737, -1.0152, 1.1482 },
			MainG = { 1.0251, -1.0152, 1.1482 },
			PiedD = { -0.4615, 0.7848, 0.3611 },
			PiedG = { 0.413, 0.7848, 0.3611 },
			Poitrine = { -0.0243, 0.5589, 2.5765 },
			Racine = { -0.0243, 0.7848, 0.1473 },
			Tete = { -0.0243, -0.4201, 3.9077 },
		},
		n = 30,
		refs = {
			{ "Bassin__bouee", -0.0093, 0.7848, 2.7223 },
			{ "MainD__fer", -1.0737, -1.3716, 0.6078 },
			{ "Tete__oeil", -0.0243, -1.101, 4.5191 },
			{ "PiedG__peau", 0.413, 0.5323, 0.3191 },
			{ "CoudeG__peau", 1.0596, -0.7353, 1.8656 },
			{ "EpauleD__chemise", -0.9959, -0.2266, 3.1137 },
		},
		roles = {
			algue = { 66, 90, 66, "SmoothPlastic" },
			bois = { 128, 108, 82, "Wood" },
			bouee = { 214, 92, 80, "SmoothPlastic" },
			chemise = { 96, 116, 132, "Fabric" },
			corde = { 176, 148, 100, "Fabric" },
			fer = { 118, 108, 100, "Metal" },
			ivoire = { 226, 216, 190, "SmoothPlastic" },
			oeil = { 104, 190, 172, "Neon" },
			pantalon = { 116, 88, 66, "Fabric" },
			peau = { 176, 190, 180, "SmoothPlastic" },
			sombre = { 62, 52, 52, "SmoothPlastic" },
		},
	},
	heron_de_sel = {
		lot = "lot_01",
		morphotype = "Volant",
		hauteur = 5.6,
		pivots = {
			AileD = { -0.392, 0.4939, 3.3379 },
			AileG = { 0.6437, 0.4939, 3.3379 },
			BoutAileD = { -1.7573, 0.6351, 3.6674 },
			BoutAileG = { 2.009, 0.6351, 3.6674 },
			Corps = { 0.1259, 0.5881, 2.9612 },
			Racine = { 0.1259, 0.4939, -0.0047 },
			SerreD = { -0.1378, 0.5881, 2.5846 },
			SerreG = { 0.3895, 0.5881, 2.5846 },
			Tete = { 0.1259, -0.3064, 3.2908 },
		},
		n = 24,
		refs = {
			{ "AileD__corps", -1.0746, 0.8145, 3.4848 },
			{ "BoutAileG__sombre", 3.0265, 1.1728, 3.339 },
			{ "Tete__bec", 0.1367, -1.7552, 4.8828 },
			{ "SerreG__pattes", 0.4405, 0.1708, 1.1286 },
			{ "BoutAileD__sombre", -2.8796, 1.0851, 3.339 },
			{ "AileG__sel", 1.4109, 0.6342, 3.7477 },
		},
		roles = {
			bec = { 214, 160, 52, "SmoothPlastic" },
			corps = { 160, 168, 166, "SmoothPlastic" },
			ivoire = { 226, 216, 190, "SmoothPlastic" },
			oeil = { 236, 164, 60, "Neon" },
			pattes = { 190, 146, 62, "SmoothPlastic" },
			sel = { 232, 232, 224, "Sand" },
			sombre = { 62, 52, 52, "SmoothPlastic" },
			ventre = { 226, 222, 206, "SmoothPlastic" },
		},
	},
	mulot_meunier = {
		lot = "lot_01",
		morphotype = "Quadrupede",
		hauteur = 2.2,
		pivots = {
			Bassin = { 0, 0.5317, 0.8455 },
			Colonne = { 0, -0.1076, 1.0066 },
			Cou = { 0, -1.0713, 0.802 },
			CoudeAvD = { -0.4546, -1.0122, 0.4383 },
			CoudeAvG = { 0.4546, -1.0122, 0.4383 },
			EpauleAvD = { -0.4262, -0.9364, 0.7035 },
			EpauleAvG = { 0.4262, -0.9364, 0.7035 },
			GenouArD = { -0.6346, 0.2286, 0.5614 },
			GenouArG = { 0.6346, 0.2286, 0.5614 },
			HancheArD = { -0.5872, 0.6265, 0.8455 },
			HancheArG = { 0.5872, 0.6265, 0.8455 },
			Machoire = { 0, -1.481, 0.6987 },
			PatteArD = { -0.5872, 0.8917, 0.2015 },
			PatteArG = { 0.5872, 0.8917, 0.2015 },
			PatteAvD = { -0.4452, -1.0879, 0.1446 },
			PatteAvG = { 0.4452, -1.0879, 0.1446 },
			Poitrine = { 0, -0.889, 0.7508 },
			Queue1 = { 0, 1.0858, 0.7982 },
			Queue2 = { 0, 1.5973, 0.514 },
			Racine = { 0, -0.1786, -0.0069 },
			Tete = { 0, -1.2205, 0.8645 },
		},
		n = 32,
		refs = {
			{ "Bassin__corps", 0, 0.6013, 0.8645 },
			{ "Machoire__ivoire", 0, -2.1213, 0.7547 },
			{ "Queue2__chair", 0, 1.9109, 0.3455 },
			{ "EpauleAvG__corps", 0.4262, -0.9448, 0.6001 },
			{ "Colonne__farine", -0.0052, -0.1106, 1.8306 },
			{ "PatteAvD__chair", -0.4544, -1.2543, 0.1368 },
		},
		roles = {
			bois = { 98, 72, 50, "Wood" },
			chair = { 196, 140, 128, "SmoothPlastic" },
			corde = { 116, 146, 92, "Fabric" },
			corps = { 150, 120, 88, "SmoothPlastic" },
			farine = { 221, 211, 188, "Sand" },
			ivoire = { 226, 216, 190, "SmoothPlastic" },
			oeil = { 50, 36, 34, "SmoothPlastic" },
			poil = { 124, 99, 73, "SmoothPlastic" },
			sombre = { 62, 52, 52, "SmoothPlastic" },
			toile = { 206, 168, 100, "Fabric" },
			ventre = { 202, 194, 176, "SmoothPlastic" },
		},
	},
	epouvantail_cendre = {
		lot = "lot_01",
		morphotype = "Bipede",
		hauteur = 5.8,
		pivots = {
			Bassin = { 0, 0.6995, 2.198 },
			Cou = { 0, 0.4966, 3.8344 },
			CoudeD = { -0.9409, 0.4377, 2.5089 },
			CoudeG = { 0.9409, 0.4377, 2.5089 },
			EpauleD = { -0.8591, 0.5195, 3.6953 },
			EpauleG = { 0.8591, 0.5195, 3.6953 },
			GenouD = { -0.3109, 0.6341, 1.0935 },
			GenouG = { 0.3109, 0.6341, 1.0935 },
			HancheD = { -0.3109, 0.6995, 2.1571 },
			HancheG = { 0.3109, 0.6995, 2.1571 },
			MainD = { -0.9245, 0.3559, 1.3635 },
			MainG = { 0.9245, 0.3559, 1.3635 },
			PiedD = { -0.3109, 0.6995, 0.2508 },
			PiedG = { 0.3109, 0.6995, 0.2508 },
			Poitrine = { 0, 0.6505, 2.4844 },
			Racine = { 0, 0.6995, 0.0708 },
			Tete = { 0, 0.4377, 4.0389 },
		},
		n = 34,
		refs = {
			{ "Bassin__corde", 0, 0.4891, 2.5172 },
			{ "Tete__chapeau", 0, 0.4167, 5.3355 },
			{ "PiedG__paille", 0.3143, 0.0994, 0.2012 },
			{ "MainD__fer", -0.9245, -0.5293, 3.5026 },
			{ "MainD__paille", -0.9205, 0.3071, 1.2578 },
			{ "Cou__paille", 0, 0.4966, 3.9103 },
		},
		roles = {
			bois = { 98, 72, 50, "Wood" },
			chapeau = { 96, 80, 62, "Fabric" },
			corde = { 176, 148, 100, "Fabric" },
			fer = { 92, 98, 108, "Metal" },
			ivoire = { 226, 216, 190, "SmoothPlastic" },
			manteau = { 94, 81, 67, "Fabric" },
			manteau2 = { 126, 140, 100, "Fabric" },
			oeil = { 236, 164, 60, "Neon" },
			paille = { 206, 176, 108, "Fabric" },
			sombre = { 62, 52, 52, "SmoothPlastic" },
			toile = { 176, 150, 108, "Fabric" },
		},
	},
	vieux_crabe_roi = {
		lot = "lot_02",
		morphotype = "Crustace",
		hauteur = 9.4,
		pivots = {
			Corps = { 0, 1.1906, 3.4404 },
			P1CuisseD = { -4.2744, -0.686, 3.1276 },
			P1CuisseG = { 4.2744, -0.686, 3.1276 },
			P1TarseD = { -7.2978, -0.4775, 5.0042 },
			P1TarseG = { 7.2978, -0.4775, 5.0042 },
			P2CuisseD = { -4.2744, 0.8778, 3.1276 },
			P2CuisseG = { 4.2744, 0.8778, 3.1276 },
			P2TarseD = { -7.2978, 0.982, 5.0042 },
			P2TarseG = { 7.2978, 0.982, 5.0042 },
			P3CuisseD = { -4.2744, 2.4416, 3.1276 },
			P3CuisseG = { 4.2744, 2.4416, 3.1276 },
			P3TarseD = { -7.2978, 2.4416, 5.0042 },
			P3TarseG = { 7.2978, 2.4416, 5.0042 },
			PinceBrasD = { -3.7531, -1.4158, 3.5446 },
			PinceBrasG = { 3.7531, -1.4158, 3.5446 },
			PinceMainD = { -6.151, -3.3966, 5.734 },
			PinceMainG = { 6.151, -3.3966, 5.734 },
			Racine = { 0, 0.982, -0.1043 },
			Tete = { 0, -2.7711, 3.8053 },
		},
		n = 33,
		refs = {
			{ "Corps__algue", 0.1146, 2.7181, 3.2524 },
			{ "PinceMainG__ivoire", 7.5327, -4.6021, 8.6089 },
			{ "PinceMainD__ivoire", -7.1884, -4.7713, 8.0798 },
			{ "P3TarseD__pattes", -8.8715, 3.4698, 2.7458 },
			{ "P3TarseG__pattes", 8.8715, 3.4698, 2.7458 },
			{ "Tete__ivoire", 0, -4.014, 2.9656 },
		},
		roles = {
			algue = { 64, 88, 64, "SmoothPlastic" },
			carapace = { 92, 56, 56, "Slate" },
			coquille = { 175, 152, 104, "Sand" },
			couronne = { 232, 124, 104, "Slate" },
			ivoire = { 226, 216, 190, "Sand" },
			oeil = { 104, 190, 172, "Neon" },
			pattes = { 172, 100, 68, "Slate" },
			plaque = { 150, 86, 64, "Slate" },
			sombre = { 62, 52, 52, "SmoothPlastic" },
			ventre = { 190, 174, 140, "Sand" },
		},
	},
	meunier_fendu = {
		lot = "lot_02",
		morphotype = "Massif",
		hauteur = 10.4,
		pivots = {
			Bassin = { 0, -0.1318, 3.1265 },
			CoudeD = { -2.7346, -0.4964, 4.038 },
			CoudeG = { 2.7346, -0.4964, 4.038 },
			EpauleD = { -2.37, -0.3141, 5.7699 },
			EpauleG = { 2.37, -0.3141, 5.7699 },
			GenouD = { -1.0938, -0.3141, 1.5769 },
			GenouG = { 1.0938, -0.3141, 1.5769 },
			HancheD = { -1.0027, -0.1318, 2.9442 },
			HancheG = { 1.0027, -0.1318, 2.9442 },
			PiedD = { -1.1394, -0.1318, 0.6654 },
			PiedG = { 1.1394, -0.1318, 0.6654 },
			PoingD = { -2.7346, -0.861, 2.3973 },
			PoingG = { 2.7346, -0.861, 2.3973 },
			Poitrine = { 0, -0.3141, 3.5823 },
			Racine = { 0, -0.1318, 0.2096 },
			Tete = { 0, -0.5876, 6.4991 },
		},
		n = 38,
		refs = {
			{ "Bassin__fer", 0.0142, -0.1424, 3.6045 },
			{ "Tete__toile", -0.4324, -0.6954, 8.2319 },
			{ "EpauleG__fer", 3.1192, -0.3141, 6.3183 },
			{ "EpauleD__fer", -3.1192, -0.3141, 6.3183 },
			{ "PoingD__pierre2", -2.7346, -0.9476, 2.0783 },
			{ "PoingG__pierre2", 2.7346, -0.9476, 2.0783 },
		},
		roles = {
			bois = { 96, 70, 50, "Wood" },
			corde = { 176, 148, 100, "Fabric" },
			fer = { 110, 112, 118, "Metal" },
			oeil = { 236, 164, 60, "Neon" },
			pierre = { 176, 160, 132, "Slate" },
			pierre2 = { 128, 138, 104, "Slate" },
			sombre = { 62, 52, 52, "SmoothPlastic" },
			toile = { 226, 190, 118, "Fabric" },
		},
	},
	brigand_du_phare = {
		lot = "lot_03",
		morphotype = "Bipede",
		hauteur = 3.9,
		pivots = {
			Bassin = { 0, 0.2519, 1.2542 },
			Cou = { 0, 0.0308, 2.2918 },
			CoudeD = { -0.7458, -0.0091, 1.4357 },
			CoudeG = { 0.7458, -0.0091, 1.4357 },
			EpauleD = { -0.6809, 0.0558, 2.1815 },
			EpauleG = { 0.6809, 0.0558, 2.1815 },
			GenouD = { -0.3242, 0.2001, 0.6381 },
			GenouG = { 0.3242, 0.2001, 0.6381 },
			HancheD = { -0.3242, 0.2519, 1.2217 },
			HancheG = { 0.3242, 0.2519, 1.2217 },
			MainD = { -0.7328, -0.0739, 0.7224 },
			MainG = { 0.7328, -0.0739, 0.7224 },
			PiedD = { -0.3242, 0.2519, 0.5214 },
			PiedG = { 0.3242, 0.2519, 0.5214 },
			Poitrine = { 0, 0.1984, 1.4811 },
			Racine = { 0, 0, 0 },
			Tete = { 0, -0.0334, 2.402 },
		},
		n = 25,
		refs = {
			{ "Bassin__cuir", 0.0066, 0.2484, 1.5291 },
			{ "MainD__fer", -0.7328, -0.1388, 3.4947 },
			{ "MainD__peau", -0.6862, -0.125, 0.509 },
			{ "MainG__peau", 0.6902, -0.125, 0.509 },
			{ "Tete__ivoire", 0.0051, -0.5332, 2.4866 },
			{ "MainD__bois", -0.7254, -0.1196, 1.6566 },
		},
		roles = {
			bandana = { 222, 96, 84, "Fabric" },
			bois = { 98, 72, 50, "Wood" },
			corde = { 176, 148, 100, "Fabric" },
			cuir = { 108, 78, 54, "SmoothPlastic" },
			fer = { 128, 130, 136, "Metal" },
			gilet = { 150, 86, 64, "Fabric" },
			ivoire = { 226, 216, 190, "SmoothPlastic" },
			oeil = { 104, 190, 172, "Neon" },
			pantalon = { 82, 104, 116, "Fabric" },
			peau = { 150, 170, 120, "SmoothPlastic" },
			sombre = { 62, 52, 52, "SmoothPlastic" },
		},
	},
	chasseur_du_phare = {
		lot = "lot_03",
		morphotype = "Bipede",
		hauteur = 6.3,
		pivots = {
			Bassin = { 0.0937, 0.2655, 2.3089 },
			Cou = { 0.0937, 0.0356, 3.8297 },
			CoudeD = { -0.7594, -0.0127, 2.5908 },
			CoudeG = { 0.9468, -0.0127, 2.5908 },
			EpauleD = { -0.6852, 0.0615, 3.7036 },
			EpauleG = { 0.8727, 0.0615, 3.7036 },
			GenouD = { -0.2178, 0.2062, 1.1591 },
			GenouG = { 0.4053, 0.2062, 1.1591 },
			HancheD = { -0.2178, 0.2655, 2.2719 },
			HancheG = { 0.4053, 0.2655, 2.2719 },
			MainD = { -0.7445, -0.0868, 1.5523 },
			MainG = { 0.932, -0.0868, 1.5523 },
			PiedD = { -0.2178, 0.2655, 0.2467 },
			PiedG = { 0.4053, 0.2655, 0.2467 },
			Poitrine = { 0.0937, 0.2099, 2.5686 },
			Racine = { 0, 0, 0 },
			Tete = { 0.0937, -0.0312, 4.0152 },
		},
		n = 25,
		refs = {
			{ "Bassin__cire", 0.115, 0.2656, 1.8784 },
			{ "MainD__fer", -0.7445, -0.161, 5.8364 },
			{ "Cou__peau", 0.0937, 0.0223, 3.9003 },
			{ "PiedD__cuir", -0.2178, 0.043, 0.2142 },
			{ "MainD__bois", -0.736, -0.1391, 3.1031 },
			{ "MainD__peau", -0.696, -0.1459, 1.2995 },
		},
		roles = {
			bois = { 98, 72, 50, "Wood" },
			cire = { 226, 168, 52, "Fabric" },
			corde = { 176, 148, 100, "Fabric" },
			cuir = { 108, 78, 54, "SmoothPlastic" },
			fer = { 128, 130, 136, "Metal" },
			gilet = { 78, 99, 110, "Fabric" },
			ivoire = { 226, 216, 190, "SmoothPlastic" },
			oeil = { 104, 190, 172, "Neon" },
			pantalon = { 57, 72, 80, "Fabric" },
			peau = { 196, 150, 126, "SmoothPlastic" },
			sombre = { 62, 52, 52, "SmoothPlastic" },
		},
	},
	lancier_sale = {
		lot = "lot_03",
		morphotype = "Bipede",
		hauteur = 4.8,
		pivots = {
			Bassin = { -0.4437, 0.3354, 1.6686 },
			Cou = { -0.4437, 0.1138, 2.9197 },
			CoudeD = { -1.3016, 0.0673, 1.8688 },
			CoudeG = { 0.4142, 0.0673, 1.8688 },
			EpauleD = { -1.2301, 0.1388, 2.7982 },
			EpauleG = { 0.3427, 0.1388, 2.7982 },
			GenouD = { -0.8012, 0.2782, 0.918 },
			GenouG = { -0.0862, 0.2782, 0.918 },
			HancheD = { -0.8012, 0.3354, 1.6329 },
			HancheG = { -0.0862, 0.3354, 1.6329 },
			MainD = { -1.2873, -0.0042, 0.9394 },
			MainG = { 0.3999, -0.0042, 0.9394 },
			PiedD = { -0.8012, 0.3354, 0.3961 },
			PiedG = { -0.0862, 0.3354, 0.3961 },
			Poitrine = { -0.4437, 0.2818, 1.9189 },
			Racine = { 0, 0, 0 },
			Tete = { -0.4437, 0.0494, 3.0627 },
		},
		n = 26,
		refs = {
			{ "Bassin__cuir", -0.4364, 0.3315, 1.5596 },
			{ "MainD__fer", -1.2873, -0.0757, 4.4068 },
			{ "MainG__coquille", 0.7173, -0.6548, 1.2969 },
			{ "Tete__ivoire", -0.4388, -0.4401, 3.2079 },
			{ "PiedD__cuir", -0.8012, 0.1209, 0.3657 },
			{ "EpauleD__casque", -1.2333, 0.1388, 2.3843 },
		},
		roles = {
			bois = { 98, 72, 50, "Wood" },
			casque = { 140, 150, 156, "Metal" },
			coquille = { 232, 214, 196, "Sand" },
			corde = { 176, 148, 100, "Fabric" },
			crete = { 66, 170, 160, "SmoothPlastic" },
			cuir = { 108, 78, 54, "SmoothPlastic" },
			fer = { 128, 130, 136, "Metal" },
			gilet = { 168, 146, 101, "Fabric" },
			ivoire = { 226, 216, 190, "SmoothPlastic" },
			oeil = { 104, 190, 172, "Neon" },
			pantalon = { 82, 104, 116, "Fabric" },
			peau = { 158, 178, 168, "SmoothPlastic" },
			sombre = { 62, 52, 52, "SmoothPlastic" },
		},
	},
	saunier_creux = {
		lot = "lot_03",
		morphotype = "Bipede",
		hauteur = 5.4,
		pivots = {
			Bassin = { 0.3322, 0.3914, 2.1472 },
			Cou = { 0.3322, -0.0372, 3.7217 },
			CoudeD = { -0.5127, -0.1616, 2.439 },
			CoudeG = { 1.1771, -0.1616, 2.439 },
			EpauleD = { -0.4359, 0.0112, 3.5912 },
			EpauleG = { 1.1003, 0.0112, 3.5912 },
			GenouD = { 0.0096, 0.3299, 1.1103 },
			GenouG = { 0.6548, 0.3299, 1.1103 },
			HancheD = { 0.0096, 0.3914, 2.1088 },
			HancheG = { 0.6548, 0.3914, 2.1088 },
			MainD = { -0.4973, -0.3344, 1.2869 },
			MainG = { 1.1618, -0.3344, 1.2869 },
			PiedD = { 0.0096, 0.3914, 0.2423 },
			PiedG = { 0.6548, 0.3914, 0.2423 },
			Poitrine = { 0.3322, 0.2877, 2.416 },
			Racine = { 0, 0, 0 },
			Tete = { 0.3322, -0.1616, 3.8754 },
		},
		n = 23,
		refs = {
			{ "Bassin__corde", 0.34, 0.3872, 2.4728 },
			{ "MainD__fer", -0.4973, -0.5649, 4.4553 },
			{ "PiedD__cuir", 0.0096, 0.161, 0.2083 },
			{ "MainG__peau", 1.118, -0.4016, 1.0019 },
			{ "Poitrine__sel", 0.325, 0.5893, 4.106 },
			{ "MainD__bois", -0.4973, -0.4623, 2.6695 },
		},
		roles = {
			bois = { 98, 72, 50, "Wood" },
			capuche = { 150, 154, 126, "Fabric" },
			corde = { 176, 148, 100, "Fabric" },
			cuir = { 108, 78, 54, "SmoothPlastic" },
			fer = { 128, 130, 136, "Metal" },
			ivoire = { 226, 216, 190, "SmoothPlastic" },
			oeil = { 236, 164, 60, "Neon" },
			peau = { 196, 190, 178, "SmoothPlastic" },
			robe = { 206, 198, 176, "Fabric" },
			robe2 = { 113, 91, 69, "Fabric" },
			sel = { 236, 234, 224, "Sand" },
			sombre = { 62, 52, 52, "SmoothPlastic" },
			vide = { 44, 38, 40, "SmoothPlastic" },
		},
	},
	pillard_des_salines = {
		lot = "lot_03",
		morphotype = "Bipede",
		hauteur = 3.4,
		pivots = {
			Bassin = { 0.0003, 0.137, 1.2982 },
			Cou = { 0.0003, -0.3675, 2.3491 },
			CoudeD = { -0.7116, -0.5139, 1.4202 },
			CoudeG = { 0.7122, -0.5139, 1.4202 },
			EpauleD = { -0.6438, -0.3105, 2.2338 },
			EpauleG = { 0.6444, -0.3105, 2.2338 },
			GenouD = { -0.3048, 0.0827, 0.7558 },
			GenouG = { 0.3054, 0.0827, 0.7558 },
			HancheD = { -0.3048, 0.137, 1.2643 },
			HancheG = { 0.3054, 0.137, 1.2643 },
			MainD = { -0.698, -0.7173, 0.6067 },
			MainG = { 0.6987, -0.7173, 0.6067 },
			PiedD = { -0.3048, 0.137, 0.7016 },
			PiedG = { 0.3054, 0.137, 0.7016 },
			Poitrine = { 0.0003, 0.0149, 1.5355 },
			Racine = { 0, 0, 0 },
			Tete = { 0.0003, -0.5139, 2.4169 },
		},
		n = 27,
		refs = {
			{ "Bassin__corde", 0.0072, 0.1333, 1.5857 },
			{ "Tete__oeil", 0.0003, -1.0232, 2.85 },
			{ "MainD__peau", -0.6536, -0.7713, 0.3756 },
			{ "Poitrine__orbe", 0.0105, 0.4081, 3.2475 },
			{ "MainG__peau", 0.6581, -0.7713, 0.3756 },
			{ "MainD__fer", -0.6404, -0.819, 2.2334 },
		},
		roles = {
			bois = { 98, 72, 50, "Wood" },
			corde = { 176, 148, 100, "Fabric" },
			cuir = { 108, 78, 54, "SmoothPlastic" },
			fer = { 128, 130, 136, "Metal" },
			haillons = { 150, 120, 84, "Fabric" },
			haillons2 = { 124, 138, 98, "Fabric" },
			ivoire = { 226, 216, 190, "SmoothPlastic" },
			oeil = { 236, 164, 60, "Neon" },
			orbe = { 236, 188, 80, "Neon" },
			peau = { 190, 150, 120, "SmoothPlastic" },
			sac = { 176, 142, 92, "Fabric" },
			sombre = { 62, 52, 52, "SmoothPlastic" },
		},
	},
	garde_des_moulins = {
		lot = "lot_03",
		morphotype = "Bipede",
		hauteur = 4.9,
		pivots = {
			Bassin = { 0.2318, 0.1661, 1.9279 },
			Cou = { 0.2318, -0.0115, 3.5243 },
			CoudeD = { -0.8325, -0.0733, 2.239 },
			CoudeG = { 1.296, -0.0733, 2.239 },
			EpauleD = { -0.7506, 0.0085, 3.3851 },
			EpauleG = { 1.2141, 0.0085, 3.3851 },
			GenouD = { -0.1776, 0.1006, 0.9455 },
			GenouG = { 0.6411, 0.1006, 0.9455 },
			HancheD = { -0.1776, 0.1661, 1.887 },
			HancheG = { 0.6411, 0.1661, 1.887 },
			MainD = { -0.8161, -0.1552, 1.1338 },
			MainG = { 1.2796, -0.1552, 1.1338 },
			PiedD = { -0.1776, 0.1661, 0.307 },
			PiedG = { 0.6411, 0.1661, 0.307 },
			Poitrine = { 0.2318, 0.1231, 2.2144 },
			Racine = { 0, 0, 0 },
			Tete = { 0.2318, -0.0631, 3.7126 },
		},
		n = 25,
		refs = {
			{ "Bassin__cuir", 0.2401, 0.1617, 2.275 },
			{ "Tete__oeil", 0.2318, -0.6204, 4.2277 },
			{ "PiedD__cuir", -0.1776, -0.0795, 0.2722 },
			{ "MainD__fer", -1.5038, -0.2371, 3.3442 },
			{ "MainG__peau", 1.2141, -0.2299, 0.8478 },
			{ "CoudeD__tabard", -0.8325, -0.0746, 1.7597 },
		},
		roles = {
			bois = { 98, 72, 50, "Wood" },
			cape = { 112, 128, 96, "Fabric" },
			corde = { 176, 148, 100, "Fabric" },
			cuir = { 108, 78, 54, "SmoothPlastic" },
			fer = { 128, 130, 136, "Metal" },
			ivoire = { 226, 216, 190, "SmoothPlastic" },
			oeil = { 236, 164, 60, "Neon" },
			pantalon = { 112, 86, 60, "Fabric" },
			peau = { 176, 160, 138, "SmoothPlastic" },
			pierre = { 170, 160, 140, "Slate" },
			sombre = { 62, 52, 52, "SmoothPlastic" },
			tabard = { 214, 190, 120, "Fabric" },
		},
	},
	menhir_des_recifs = {
		lot = "lot_03",
		morphotype = "Massif",
		hauteur = 5.4,
		pivots = {
			Bassin = { -0.0015, 0.1057, 1.2943 },
			CoudeD = { -1.2598, -0.1101, 2.5166 },
			CoudeG = { 1.2568, -0.1101, 2.5166 },
			EpauleD = { -1.0441, 0.0338, 3.02 },
			EpauleG = { 1.0411, 0.0338, 3.02 },
			GenouD = { -0.5408, 0.0338, 0.719 },
			GenouG = { 0.5378, 0.0338, 0.719 },
			HancheD = { -0.5048, 0.1057, 1.1505 },
			HancheG = { 0.5018, 0.1057, 1.1505 },
			PiedD = { -0.5768, 0.1057, 0.4674 },
			PiedG = { 0.5737, 0.1057, 0.4674 },
			PoingD = { -1.2598, -0.3258, 1.7976 },
			PoingG = { 1.2568, -0.3258, 1.7976 },
			Poitrine = { -0.0015, 0.0338, 1.6682 },
			Racine = { 0, 0, 0 },
			Tete = { -0.0015, -0.0382, 3.3795 },
		},
		n = 23,
		refs = {
			{ "Bassin__ivoire", -0.0015, 0.1057, 1.1864 },
			{ "Poitrine__pierre2", -0.0015, 0.1057, 5.0476 },
			{ "Poitrine__oeil", -0.0026, -0.6745, 3.0958 },
			{ "CoudeG__pierre", 1.2652, -0.1815, 2.3117 },
			{ "CoudeD__pierre", -1.2515, -0.1815, 2.3117 },
			{ "Poitrine__corail", 0.0631, -0.6614, 4.3361 },
		},
		roles = {
			algue = { 64, 120, 100, "SmoothPlastic" },
			corail = { 222, 112, 92, "Slate" },
			ivoire = { 226, 216, 190, "Sand" },
			oeil = { 104, 190, 172, "Neon" },
			pierre = { 122, 132, 138, "Slate" },
			pierre2 = { 65, 83, 92, "Slate" },
			sombre = { 62, 52, 52, "SmoothPlastic" },
		},
	},
	gardien_des_falaises = {
		lot = "lot_03",
		morphotype = "Massif",
		hauteur = 4.9,
		pivots = {
			Bassin = { -0.0598, 0.198, 1.5591 },
			CoudeD = { -1.6931, -0.0247, 2.3386 },
			CoudeG = { 1.5736, -0.0247, 2.3386 },
			EpauleD = { -1.4704, 0.1238, 2.8212 },
			EpauleG = { 1.3508, 0.1238, 2.8212 },
			GenouD = { -0.728, 0.1238, 0.8538 },
			GenouG = { 0.6084, 0.1238, 0.8538 },
			HancheD = { -0.6908, 0.198, 1.4106 },
			HancheG = { 0.5713, 0.198, 1.4106 },
			PiedD = { -0.7651, 0.198, 0.4826 },
			PiedG = { 0.6455, 0.198, 0.4826 },
			PoingD = { -1.6931, -0.2474, 1.6333 },
			PoingG = { 1.5736, -0.2474, 1.6333 },
			Poitrine = { -0.0598, 0.1238, 1.8412 },
			Racine = { 0, 0, 0 },
			Tete = { -0.0598, 0.0495, 3.1924 },
		},
		n = 24,
		refs = {
			{ "Bassin__pierre2", -0.0598, 0.2214, 1.5591 },
			{ "Tete__pierre2", -0.0598, -0.1361, 4.3432 },
			{ "PoingG__strate", 2.019, -1.0641, 1.8561 },
			{ "EpauleD__pierre2", -1.5136, 0.114, 2.6677 },
			{ "EpauleG__pierre2", 1.4105, 0.1025, 2.6677 },
			{ "Poitrine__corail", -0.0783, -0.8403, 2.9691 },
		},
		roles = {
			corail = { 222, 112, 92, "Slate" },
			ivoire = { 226, 216, 190, "Sand" },
			oeil = { 104, 190, 172, "Neon" },
			pierre = { 175, 155, 114, "Slate" },
			pierre2 = { 74, 93, 104, "Slate" },
			sombre = { 62, 52, 52, "SmoothPlastic" },
			strate = { 150, 86, 64, "Slate" },
		},
	},
	gardien_des_bassins = {
		lot = "lot_04",
		morphotype = "Massif",
		hauteur = 7.9,
		pivots = {
			Bassin = { 0, 0.0946, 2.8175 },
			CoudeD = { -2.6518, -0.154, 3.9777 },
			CoudeG = { 2.6518, -0.154, 3.9777 },
			EpauleD = { -2.4032, 0.0117, 4.9721 },
			EpauleG = { 2.4032, 0.0117, 4.9721 },
			GenouD = { -1.0358, 0.0117, 1.4916 },
			GenouG = { 1.0358, 0.0117, 1.4916 },
			HancheD = { -0.9944, 0.0946, 2.6518 },
			HancheG = { 0.9944, 0.0946, 2.6518 },
			PiedD = { -1.0773, 0.0946, 0.5386 },
			PiedG = { 1.0773, 0.0946, 0.5386 },
			PoingD = { -2.6518, -0.4026, 2.7346 },
			PoingG = { 2.6518, -0.4026, 2.7346 },
			Poitrine = { 0, 0.0117, 3.2153 },
			Racine = { 0, 0, 0 },
			Tete = { 0, -0.0711, 5.3864 },
		},
		n = 25,
		refs = {
			{ "Bassin__mousse", 0.4972, -0.9827, 2.6518 },
			{ "EpauleD__sel2", -2.8333, 0.0117, 6.2135 },
			{ "EpauleG__sel2", 2.8522, 0.0117, 6.2095 },
			{ "PoingD__terre2", -2.6518, -0.5212, 2.486 },
			{ "Tete__oeil", 0, -0.9893, 5.9151 },
			{ "PiedD__terre2", -1.0773, -0.1954, 0.5179 },
		},
		roles = {
			mousse = { 116, 140, 92, "SmoothPlastic" },
			oeil = { 236, 164, 60, "Neon" },
			sel = { 240, 238, 228, "Sand" },
			sel2 = { 200, 214, 206, "Sand" },
			sombre = { 62, 52, 52, "SmoothPlastic" },
			terre = { 112, 86, 60, "Slate" },
			terre2 = { 89, 68, 48, "Slate" },
		},
	},
	statue_des_digues = {
		lot = "lot_04",
		morphotype = "Massif",
		hauteur = 4.7,
		pivots = {
			Bassin = { -0.0381, 0.0839, 1.5946 },
			CoudeD = { -1.2551, -0.1679, 2.5598 },
			CoudeG = { 1.1788, -0.1679, 2.5598 },
			EpauleD = { -1.0033, 0, 3.0214 },
			EpauleG = { 0.927, 0, 3.0214 },
			GenouD = { -0.5417, 0, 0.8813 },
			GenouG = { 0.4654, 0, 0.8813 },
			HancheD = { -0.4997, 0.0839, 1.4268 },
			HancheG = { 0.4235, 0.0839, 1.4268 },
			PiedD = { -0.5837, 0.0839, 0.5455 },
			PiedG = { 0.5074, 0.0839, 0.5455 },
			PoingD = { -1.2551, -0.4196, 1.8464 },
			PoingG = { 1.1788, -0.4196, 1.8464 },
			Poitrine = { -0.0381, 0, 1.9136 },
			Racine = { 0, 0, 0 },
			Tete = { -0.0381, -0.0839, 3.4411 },
		},
		n = 24,
		refs = {
			{ "Bassin__robe", -0.0381, 0.0839, 1.196 },
			{ "Tete__mousse", 0.2976, 0.1679, 4.4062 },
			{ "EpauleD__robe", -1.0904, -0.0434, 2.8413 },
			{ "EpauleG__robe", 1.0229, -0.0522, 2.8407 },
			{ "PoingG__fer", 1.1788, -0.5036, 1.5527 },
			{ "PoingD__pierre", -1.2551, -0.5036, 1.645 },
		},
		roles = {
			fer = { 128, 130, 136, "Metal" },
			mousse = { 116, 140, 92, "SmoothPlastic" },
			oeil = { 236, 164, 60, "Neon" },
			pierre = { 199, 187, 159, "Slate" },
			robe = { 177, 163, 130, "Slate" },
			socle = { 110, 91, 72, "Slate" },
			sombre = { 62, 52, 52, "SmoothPlastic" },
		},
	},
	gelatin = {
		lot = "lot_04",
		morphotype = "Amorphe",
		hauteur = 2.8,
		pivots = {
			Corps = { 0, 0, 1.0949 },
			Racine = { 0, 0, 0 },
		},
		n = 7,
		refs = {
			{ "Corps__bulle", -0.0576, 0.3579, 1.6317 },
			{ "Corps__sombre", 0, -1.0881, 0.8534 },
			{ "Corps__gel2", -0.3501, -0.4279, 1.6006 },
			{ "Corps__pousse", 0, 0.0778, 2.3265 },
			{ "Corps__gel", 0, 0, 1.0502 },
			{ "Corps__ivoire", 0, -1.0035, 1.2311 },
		},
		roles = {
			bulle = { 226, 242, 236, "SmoothPlastic" },
			gel = { 96, 176, 168, "SmoothPlastic" },
			gel2 = { 176, 224, 204, "SmoothPlastic" },
			ivoire = { 226, 216, 190, "SmoothPlastic" },
			oeil = { 44, 60, 70, "SmoothPlastic" },
			pousse = { 110, 184, 90, "SmoothPlastic" },
			sombre = { 62, 52, 52, "SmoothPlastic" },
		},
	},
	mucilage_de_l_ecume = {
		lot = "lot_04",
		morphotype = "Amorphe",
		hauteur = 4.2,
		pivots = {
			Corps = { 0, 0.0046, 1.7314 },
			Racine = { 0, 0, 0 },
		},
		n = 8,
		refs = {
			{ "Corps__cristal", -0.022, 0.6822, 3.196 },
			{ "Corps__sombre", 0, -1.8405, 1.3466 },
			{ "Corps__gel", 0, 0.0046, 1.8551 },
			{ "Corps__ivoire", 0, -1.6971, 1.987 },
			{ "Corps__pousse", 0.0212, 0.5052, 3.7377 },
			{ "Corps__ecume", -0.1267, 0.3335, 2.9702 },
		},
		roles = {
			cristal = { 200, 240, 232, "Sand" },
			ecume = { 236, 244, 240, "SmoothPlastic" },
			gel = { 120, 178, 176, "SmoothPlastic" },
			ivoire = { 226, 216, 190, "SmoothPlastic" },
			lueur = { 104, 190, 172, "Neon" },
			oeil = { 40, 60, 70, "SmoothPlastic" },
			pousse = { 210, 108, 92, "SmoothPlastic" },
			sombre = { 62, 52, 52, "SmoothPlastic" },
		},
	},
	croute_vive = {
		lot = "lot_04",
		morphotype = "Amorphe",
		hauteur = 3.2,
		pivots = {
			Corps = { -0.0379, -0.0257, 1.2931 },
			Racine = { 0, 0, 0 },
		},
		n = 6,
		refs = {
			{ "Corps__cristal", 0.0608, 0.3197, 2.6549 },
			{ "Corps__oeil", -0.0379, -1.3426, 1.4913 },
			{ "Corps__gel", 0, 0, 1.2077 },
			{ "Corps__croute", -0.1882, 0.0638, 1.9828 },
			{ "Corps__lueur", -0.1621, -0.4373, 1.6095 },
			{ "Corps__ivoire", -0.0379, -1.2434, 1.5055 },
		},
		roles = {
			cristal = { 246, 244, 236, "Sand" },
			croute = { 236, 230, 214, "Sand" },
			gel = { 190, 168, 128, "Sand" },
			ivoire = { 226, 216, 190, "SmoothPlastic" },
			lueur = { 236, 164, 60, "Neon" },
			oeil = { 60, 46, 36, "SmoothPlastic" },
			sombre = { 62, 52, 52, "SmoothPlastic" },
		},
	},
	limon_des_salines = {
		lot = "lot_04",
		morphotype = "Amorphe",
		hauteur = 2.7,
		pivots = {
			Corps = { 0.0738, -0.1947, 1.1256 },
			Racine = { 0, 0, 0 },
		},
		n = 7,
		refs = {
			{ "Corps__cristal", -0.0556, 0.2017, 2.2706 },
			{ "Corps__sombre", 0.0738, -1.3585, 0.8129 },
			{ "Corps__gel", 0.0738, -0.1947, 1.008 },
			{ "Corps__gel2", 0.0002, -0.0011, 1.4736 },
			{ "Corps__ivoire", 0.0738, -1.268, 1.2168 },
			{ "Corps__orbe", 0, 0, 2.0664 },
		},
		roles = {
			cristal = { 232, 236, 226, "Sand" },
			gel = { 96, 112, 70, "SmoothPlastic" },
			gel2 = { 140, 150, 96, "SmoothPlastic" },
			ivoire = { 226, 216, 190, "SmoothPlastic" },
			oeil = { 50, 44, 30, "SmoothPlastic" },
			orbe = { 238, 190, 84, "Neon" },
			sombre = { 62, 52, 52, "SmoothPlastic" },
		},
	},
	rainette_perlee = {
		lot = "lot_04",
		morphotype = "Quadrupede",
		hauteur = 1.8,
		pivots = {
			Bassin = { 0, 1.1377, 0.9444 },
			Colonne = { 0, 0.3278, 1.0344 },
			Cou = { 0, -0.8445, 0.9823 },
			CoudeAvD = { -0.6157, -0.7853, 0.2813 },
			CoudeAvG = { 0.6157, -0.7853, 0.2813 },
			EpauleAvD = { -0.5873, -0.7095, 0.8497 },
			EpauleAvG = { 0.5873, -0.7095, 0.8497 },
			GenouArD = { -0.9473, 0.8346, 0.234 },
			GenouArG = { 0.9473, 0.8346, 0.234 },
			HancheArD = { -0.8999, 1.2324, 0.9444 },
			HancheArG = { 0.8999, 1.2324, 0.9444 },
			Machoire = { 0, -1.4366, 0.8047 },
			PatteArD = { -0.8999, 1.4977, 0.2056 },
			PatteArG = { 0.8999, 1.4977, 0.2056 },
			PatteAvD = { -0.6063, -0.8611, 0.1487 },
			PatteAvG = { 0.6063, -0.8611, 0.1487 },
			Poitrine = { 0, -0.6622, 0.8971 },
			Queue1 = { 0, 1.7416, 0.8971 },
			Queue2 = { 0, 1.9121, 0.6129 },
			Racine = { 0, 0, 0 },
			Tete = { 0, -0.9937, 1.0865 },
		},
		n = 27,
		refs = {
			{ "Bassin__corps", 0, 1.2093, 0.9444 },
			{ "Machoire__ventre", 0, -1.775, 0.8237 },
			{ "CoudeAvD__corps", -0.6157, -0.7904, 0.273 },
			{ "EpauleAvG__corps", 0.5873, -0.7089, 0.604 },
			{ "PatteArD__chair", -0.9296, 1.03, 0.1582 },
			{ "PatteArG__chair", 0.9296, 1.03, 0.1582 },
		},
		roles = {
			chair = { 222, 112, 92, "SmoothPlastic" },
			corps = { 96, 142, 150, "SmoothPlastic" },
			ivoire = { 226, 216, 190, "SmoothPlastic" },
			lueur = { 104, 190, 172, "Neon" },
			oeil = { 236, 214, 120, "SmoothPlastic" },
			perle = { 244, 232, 232, "SmoothPlastic" },
			sombre = { 62, 52, 52, "SmoothPlastic" },
			ventre = { 226, 218, 196, "SmoothPlastic" },
		},
	},
	rainette_du_phare = {
		lot = "lot_04",
		morphotype = "Quadrupede",
		hauteur = 2.9,
		pivots = {
			Bassin = { 0, 1.3554, 0.8988 },
			Colonne = { 0, 0.3891, 1.0018 },
			Cou = { 0, -0.9572, 0.9761 },
			CoudeAvD = { -0.5583, -0.9035, 0.3405 },
			CoudeAvG = { 0.5583, -0.9035, 0.3405 },
			EpauleAvD = { -0.5325, -0.8348, 0.8558 },
			EpauleAvG = { 0.5325, -0.8348, 0.8558 },
			GenouArD = { -0.8589, 1.0805, 0.2546 },
			GenouArG = { 0.8589, 1.0805, 0.2546 },
			HancheArD = { -0.816, 1.4413, 0.8988 },
			HancheArG = { 0.816, 1.4413, 0.8988 },
			Machoire = { 0, -1.5413, 0.785 },
			PatteArD = { -0.816, 1.6818, 0.2288 },
			PatteArG = { 0.816, 1.6818, 0.2288 },
			PatteAvD = { -0.5497, -0.9723, 0.1773 },
			PatteAvG = { 0.5497, -0.9723, 0.1773 },
			Poitrine = { 0, -0.7919, 0.8988 },
			Queue1 = { 0, 1.9029, 0.8558 },
			Queue2 = { 0, 2.0575, 0.5981 },
			Racine = { 0, 0, 0 },
			Tete = { 0, -1.0925, 1.0705 },
		},
		n = 27,
		refs = {
			{ "Bassin__corps", 0, 1.4203, 0.8988 },
			{ "Machoire__ventre", 0, -1.8842, 0.8021 },
			{ "Tete__bois", 0, -1.0367, 2.1113 },
			{ "Colonne__lueur", 0, 0.3676, 1.8029 },
			{ "CoudeAvD__corps", -0.5583, -0.9032, 0.3198 },
			{ "PatteAvG__chair", 0.5642, -1.0939, 0.1773 },
		},
		roles = {
			bois = { 206, 190, 156, "Wood" },
			chair = { 226, 150, 100, "SmoothPlastic" },
			corps = { 150, 92, 74, "SmoothPlastic" },
			ivoire = { 226, 216, 190, "SmoothPlastic" },
			lueur = { 104, 190, 172, "Neon" },
			oeil = { 104, 190, 172, "SmoothPlastic" },
			sombre = { 62, 52, 52, "SmoothPlastic" },
			ventre = { 230, 210, 170, "SmoothPlastic" },
		},
	},
	crabe_de_roche = {
		lot = "lot_05",
		morphotype = "Crustace",
		hauteur = 2.2,
		pivots = {
			Corps = { -0.1609, 0.8109, 0.583 },
			P1CuisseD = { -0.9063, 0.1527, 0.536 },
			P1CuisseG = { 0.5844, 0.1527, 0.536 },
			P1TarseD = { -1.5175, 0.1292, 0.9357 },
			P1TarseG = { 1.1956, 0.1292, 0.9357 },
			P2CuisseD = { -1.1072, 0.6934, 0.536 },
			P2CuisseG = { 0.7853, 0.6934, 0.536 },
			P2TarseD = { -1.7184, 0.7639, 0.9357 },
			P2TarseG = { 1.3965, 0.7639, 0.9357 },
			P3CuisseD = { -1.0425, 1.2106, 0.536 },
			P3CuisseG = { 0.7206, 1.2106, 0.536 },
			P3TarseD = { -1.6537, 1.3751, 0.9357 },
			P3TarseG = { 1.3318, 1.3751, 0.9357 },
			PinceBrasD = { -1.1483, 0.0116, 0.7241 },
			PinceBrasG = { 0.8264, 0.0116, 0.7241 },
			PinceMainD = { -1.8066, -0.4115, 0.9592 },
			PinceMainG = { 1.4847, -0.4115, 0.9592 },
			Racine = { 0, 0, 0 },
			Tete = { -0.1609, -0.3645, 0.7241 },
		},
		n = 30,
		refs = {
			{ "Corps__carapace", -0.1609, 0.7378, 0.7006 },
			{ "PinceMainG__ivoire", 1.8267, -1.4455, 1.6554 },
			{ "PinceMainD__ivoire", -1.9526, -1.2273, 1.4134 },
			{ "P3TarseG__pied", 1.5804, 1.7048, 0.5213 },
			{ "P3TarseD__pied", -1.8916, 1.7164, 0.5276 },
			{ "P1TarseD__pied", -1.7118, 0.1292, 0.5123 },
		},
		roles = {
			bouche = { 150, 36, 56, "SmoothPlastic" },
			carapace = { 196, 58, 50, "SmoothPlastic" },
			cristal = { 70, 226, 196, "Neon" },
			dos = { 138, 34, 52, "SmoothPlastic" },
			ivoire = { 250, 240, 214, "SmoothPlastic" },
			oeil = { 255, 236, 120, "Neon" },
			pattes = { 214, 104, 56, "SmoothPlastic" },
			pied = { 244, 222, 170, "SmoothPlastic" },
			plaque = { 240, 186, 92, "SmoothPlastic" },
			sombre = { 70, 40, 46, "SmoothPlastic" },
			ventre = { 244, 214, 160, "SmoothPlastic" },
		},
	},
	loup_gris = {
		lot = "lot_05",
		morphotype = "Quadrupede",
		hauteur = 3.4,
		pivots = {
			Bassin = { 0, 1.2773, 2.0221 },
			Colonne = { 0, 0.2542, 2.091 },
			Cou = { 0, -1.3752, 2.153 },
			CoudeAvD = { -0.3651, -0.8792, 1.1609 },
			CoudeAvG = { 0.3651, -0.8792, 1.1609 },
			EpauleAvD = { -0.3445, -1.0307, 2.0565 },
			EpauleAvG = { 0.3445, -1.0307, 2.0565 },
			GenouArD = { -0.4134, 1.0568, 1.1264 },
			GenouArG = { 0.4134, 1.0568, 1.1264 },
			HancheArD = { -0.3789, 1.3462, 2.0221 },
			HancheArG = { 0.3789, 1.3462, 2.0221 },
			Machoire = { 0, -1.7541, 1.9119 },
			PatteArD = { -0.3789, 1.5391, 0.1757 },
			PatteArG = { 0.3789, 1.5391, 0.1757 },
			PatteAvD = { -0.3583, -1.1754, 0.1343 },
			PatteAvG = { 0.3583, -1.1754, 0.1343 },
			Poitrine = { 0, -0.9963, 2.091 },
			Queue1 = { 0, 1.639, 1.9876 },
			Queue2 = { 0, 2.259, 1.781 },
			Racine = { 0, 0, 0 },
			Tete = { 0, -1.6852, 2.2288 },
		},
		n = 30,
		refs = {
			{ "Bassin__corps", 0, 1.4505, 1.8843 },
			{ "Tete__ivoire", 0.0383, -2.4087, 1.9812 },
			{ "PatteAvD__pied", -0.3583, -1.3869, 0.1343 },
			{ "PatteArD__pied", -0.3789, 1.319, 0.1757 },
			{ "EpauleAvD__corps", -0.3445, -0.8812, 1.708 },
			{ "Queue2__ventre", 0.0021, 2.6076, 1.4443 },
		},
		roles = {
			bouche = { 214, 84, 104, "SmoothPlastic" },
			corps = { 92, 114, 182, "SmoothPlastic" },
			dos = { 46, 54, 108, "SmoothPlastic" },
			ivoire = { 250, 242, 216, "SmoothPlastic" },
			oeil = { 255, 218, 70, "Neon" },
			pied = { 242, 178, 62, "SmoothPlastic" },
			ventre = { 228, 232, 246, "SmoothPlastic" },
		},
	},
	lamproie_des_marees = {
		lot = "lot_b_01",
		morphotype = "Serpentiforme",
		hauteur = 3.2,
		pivots = {
			Racine = { 0, 0, 0 },
			S1 = { -0.0705, -0.9645, 1.5426 },
			S2 = { -0.0328, -0.8686, 0.7009 },
			S3 = { 0.6616, -0.4133, 0.4036 },
			S4 = { 0.6771, 0.5371, 0.3459 },
			S5 = { -0.1038, 0.8566, 0.3033 },
			S6 = { -0.7428, 1.2116, 0.2891 },
			S7 = { -0.6718, 1.7796, 0.5376 },
			Tete = { -0.0683, -1.2023, 1.78 },
		},
		n = 30,
		refs = {
			{ "S1__corail", -0.0683, -0.5824, 1.526 },
			{ "S7__ventre", -0.5466, 2.0992, 1.2002 },
			{ "Tete__oeil", -0.0683, -2.1773, 2.6949 },
			{ "S4__corps", 0.3458, 0.7122, 0.3312 },
			{ "S6__corps", -0.7419, 1.486, 0.3531 },
			{ "S2__dos", 0.2538, -0.5755, 0.5128 },
		},
		roles = {
			corail = { 240, 78, 74, "SmoothPlastic" },
			corps = { 58, 124, 172, "SmoothPlastic" },
			dos = { 38, 56, 112, "SmoothPlastic" },
			gencive = { 255, 150, 130, "SmoothPlastic" },
			gorge = { 116, 24, 56, "SmoothPlastic" },
			ivoire = { 250, 240, 214, "SmoothPlastic" },
			oeil = { 255, 214, 60, "Neon" },
			sombre = { 46, 38, 58, "SmoothPlastic" },
			ventre = { 250, 220, 164, "SmoothPlastic" },
		},
	},
	ours_brumeux = {
		lot = "lot_b_01",
		morphotype = "Quadrupede",
		hauteur = 2.7,
		pivots = {
			Bassin = { 0, 0.991, 1.1752 },
			Colonne = { 0, 0.552, 1.3103 },
			Cou = { 0, -0.4271, 1.4453 },
			CoudeAvD = { -0.7563, -0.1232, 0.6552 },
			CoudeAvG = { 0.7563, -0.1232, 0.6552 },
			EpauleAvD = { -0.6213, -0.157, 1.1752 },
			EpauleAvG = { 0.6213, -0.157, 1.1752 },
			GenouArD = { -0.6618, 0.8762, 0.6012 },
			GenouArG = { 0.6618, 0.8762, 0.6012 },
			HancheArD = { -0.5402, 1.126, 1.0064 },
			HancheArG = { 0.5402, 1.126, 1.0064 },
			Machoire = { 0, -0.7985, 1.3103 },
			PatteArD = { -0.6618, 1.0788, 0.2096 },
			PatteArG = { 0.6618, 1.0788, 0.2096 },
			PatteAvD = { -0.7698, -0.2718, 0.2636 },
			PatteAvG = { 0.7698, -0.2718, 0.2636 },
			Poitrine = { 0, -0.022, 1.344 },
			Queue1 = { 0, 1.565, 1.3103 },
			Queue2 = { 0, 1.7338, 1.3103 },
			Racine = { 0, 0, 0 },
			Tete = { 0, -0.6297, 1.4791 },
		},
		n = 30,
		refs = {
			{ "Bassin__corps", 0, 1.0311, 1.0809 },
			{ "Tete__ivoire", 0, -1.5443, 1.455 },
			{ "PatteAvD__dos", -0.7698, -0.3799, 0.176 },
			{ "PatteAvG__ivoire", 0.7655, -0.8678, 0.0917 },
			{ "PatteArG__ivoire", 0.658, 0.5516, 0.0775 },
			{ "EpauleAvG__corps", 0.693, -0.1497, 1.0226 },
		},
		roles = {
			bleu = { 62, 92, 250, "SmoothPlastic" },
			bouche = { 214, 62, 88, "SmoothPlastic" },
			brume = { 222, 235, 255, "SmoothPlastic" },
			corps = { 246, 166, 98, "SmoothPlastic" },
			dos = { 192, 94, 62, "SmoothPlastic" },
			ivoire = { 250, 240, 214, "SmoothPlastic" },
			oeil = { 96, 200, 255, "Neon" },
			sombre = { 46, 38, 58, "SmoothPlastic" },
			ventre = { 255, 220, 202, "SmoothPlastic" },
		},
	},
	serpent_cotier = {
		lot = "lot_b_01",
		morphotype = "Serpentiforme",
		hauteur = 3.4,
		pivots = {
			Racine = { 0, 0, 0 },
			S1 = { -0.1502, -0.2334, 2.3609 },
			S2 = { -0.1502, 0.2555, 1.8036 },
			S3 = { -0.0638, 0.558, 0.7953 },
			S4 = { 0.2964, 1.4583, 0.5216 },
			S5 = { -1.0505, 1.1342, 0.3775 },
			S6 = { -0.1862, -0.0542, 0.3343 },
			S7 = { 1.1823, 0.7021, 0.3055 },
			Tete = { -0.1502, -0.2343, 2.4158 },
		},
		n = 30,
		refs = {
			{ "S1__corps", -0.143, -0.0768, 2.0775 },
			{ "S4__ventre", -0.4126, 1.4953, 0.3432 },
			{ "S7__ivoire", 1.1417, 1.1919, 1.7906 },
			{ "S6__dos", 0.5112, 0.2085, 0.4701 },
			{ "Tete__oeil", -0.1502, -1.1263, 2.6955 },
			{ "S5__dos", -0.7183, 0.4564, 0.5254 },
		},
		roles = {
			bouche = { 206, 48, 84, "SmoothPlastic" },
			corps = { 30, 178, 200, "SmoothPlastic" },
			dos = { 20, 94, 134, "SmoothPlastic" },
			feu = { 250, 84, 44, "SmoothPlastic" },
			ivoire = { 250, 240, 214, "SmoothPlastic" },
			oeil = { 255, 170, 40, "Neon" },
			sombre = { 46, 38, 58, "SmoothPlastic" },
			ventre = { 196, 216, 252, "SmoothPlastic" },
		},
	},
	ours_de_l_ecume = {
		lot = "lot_b_01",
		morphotype = "Quadrupede",
		hauteur = 2.5,
		pivots = {
			Bassin = { 0, 1.1613, 1.01 },
			Colonne = { 0, 0.7842, 1.097 },
			Cou = { 0, -0.1148, 1.213 },
			CoudeAvD = { -0.5336, 0.1462, 0.575 },
			CoudeAvG = { 0.5336, 0.1462, 0.575 },
			EpauleAvD = { -0.4408, 0.1752, 1.01 },
			EpauleAvG = { 0.4408, 0.1752, 1.01 },
			GenouArD = { -0.4872, 0.9873, 0.546 },
			GenouArG = { 0.4872, 0.9873, 0.546 },
			HancheArD = { -0.3944, 1.2483, 0.894 },
			HancheArG = { 0.3944, 1.2483, 0.894 },
			Machoire = { 0, -0.7529, 1.0854 },
			PatteArD = { -0.4872, 1.2193, 0.169 },
			PatteArG = { 0.4872, 1.2193, 0.169 },
			PatteAvD = { -0.5452, -0.0568, 0.2038 },
			PatteAvG = { 0.5452, -0.0568, 0.2038 },
			Poitrine = { 0, 0.2622, 1.155 },
			Queue1 = { 0, 1.5673, 1.068 },
			Queue2 = { 0, 1.7123, 1.039 },
			Racine = { 0, 0, 0 },
			Tete = { 0, -0.5788, 1.242 },
		},
		n = 30,
		refs = {
			{ "Bassin__corps", 0, 1.1885, 0.9092 },
			{ "Tete__ivoire", 0, -1.4031, 1.161 },
			{ "PatteAvD__ecume", -0.5452, -0.1491, 0.1266 },
			{ "Poitrine__ecume", 0, 0.1035, 2.0029 },
			{ "PatteAvG__vert", 0.5419, -0.5434, 0.0671 },
			{ "EpauleAvG__corps", 0.4842, 0.1669, 0.8777 },
		},
		roles = {
			bouche = { 224, 66, 128, "SmoothPlastic" },
			corps = { 98, 50, 204, "SmoothPlastic" },
			ecume = { 238, 245, 255, "SmoothPlastic" },
			fonce = { 58, 34, 138, "SmoothPlastic" },
			ivoire = { 250, 240, 214, "SmoothPlastic" },
			vague = { 146, 154, 240, "SmoothPlastic" },
			vert = { 96, 250, 74, "Neon" },
		},
	},
	flamant_des_falaises = {
		lot = "lot_b_01",
		morphotype = "Volant",
		hauteur = 4.3,
		pivots = {
			AileD = { -0.4356, -0.1038, 2.1352 },
			AileG = { 0.4356, -0.1038, 2.1352 },
			BoutAileD = { -1.1593, -0.1038, 2.6059 },
			BoutAileG = { 1.1593, -0.1038, 2.6059 },
			Corps = { 0, 0.2123, 1.9244 },
			Racine = { 0, 0, 0 },
			SerreD = { -0.2389, 0.0718, 1.5028 },
			SerreG = { 0.2108, 0.1772, 1.5028 },
			Tete = { 0, -0.3497, 2.0649 },
		},
		n = 30,
		refs = {
			{ "AileD__clair", -1.0005, 0.1521, 2.3806 },
			{ "BoutAileG__rouge", 2.1725, 0.5356, 2.4385 },
			{ "SerreG__sombre", 0.1749, -0.0017, 0.0615 },
			{ "Tete__oeil", 0, -0.7975, 3.6626 },
			{ "Corps__rouge", 0, 1.6031, 1.9874 },
			{ "AileG__corps", 0.6983, 0.0367, 2.3194 },
		},
		roles = {
			bouche = { 150, 26, 60, "SmoothPlastic" },
			clair = { 196, 220, 230, "SmoothPlastic" },
			corps = { 42, 172, 166, "SmoothPlastic" },
			dos = { 22, 92, 114, "SmoothPlastic" },
			ivoire = { 250, 240, 214, "SmoothPlastic" },
			oeil = { 255, 214, 60, "Neon" },
			rouge = { 248, 58, 58, "SmoothPlastic" },
			sombre = { 46, 38, 58, "SmoothPlastic" },
		},
	},
	homard_du_phare = {
		lot = "lot_b_01",
		morphotype = "Crustace",
		hauteur = 3.3,
		pivots = {
			Corps = { 0, 0.1085, 0.802 },
			P1CuisseD = { -0.5728, -0.1589, 0.611 },
			P1CuisseG = { 0.5728, -0.1589, 0.611 },
			P1TarseD = { -1.1457, -0.3689, 0.8554 },
			P1TarseG = { 1.1457, -0.3689, 0.8554 },
			P2CuisseD = { -0.5728, 0.1848, 0.611 },
			P2CuisseG = { 0.5728, 0.1848, 0.611 },
			P2TarseD = { -1.1457, 0.1848, 0.8554 },
			P2TarseG = { 1.1457, 0.1848, 0.8554 },
			P3CuisseD = { -0.5728, 0.4904, 0.611 },
			P3CuisseG = { 0.5728, 0.4904, 0.611 },
			P3TarseD = { -1.1457, 0.7195, 0.8554 },
			P3TarseG = { 1.1457, 0.7195, 0.8554 },
			PinceBrasD = { -0.5346, -0.6171, 0.8402 },
			PinceBrasG = { 0.5346, -0.6171, 0.8402 },
			PinceMainD = { -1.5276, -1.1518, 1.1457 },
			PinceMainG = { 1.5276, -1.1518, 1.1457 },
			Racine = { 0, 0, 0 },
			Tete = { 0, -0.6935, 0.9165 },
		},
		n = 30,
		refs = {
			{ "Corps__clair", 0, 1.0373, 1.2668 },
			{ "PinceMainD__ivoire", -1.6849, -2.2902, 1.8347 },
			{ "PinceMainG__ivoire", 1.6838, -2.2574, 1.89 },
			{ "Tete__bouche", 0, -1.1647, 0.6755 },
			{ "P2TarseD__dos", -1.2884, 0.1848, 0.5043 },
			{ "P2TarseG__dos", 1.2884, 0.1848, 0.5043 },
		},
		roles = {
			bouche = { 150, 24, 76, "SmoothPlastic" },
			clair = { 254, 198, 222, "SmoothPlastic" },
			corps = { 214, 62, 200, "SmoothPlastic" },
			dos = { 122, 40, 156, "SmoothPlastic" },
			ivoire = { 250, 240, 214, "SmoothPlastic" },
			sombre = { 46, 38, 58, "SmoothPlastic" },
			vert = { 16, 190, 70, "Neon" },
		},
	},
	marmotte_blanche = {
		lot = "lot_b_02",
		morphotype = "Quadrupede",
		hauteur = 2.3,
		pivots = {
			Bassin = { 0, 0.5445, 0.8415 },
			Colonne = { 0, 0.2057, 0.9092 },
			Cou = { 0, -0.7091, 0.977 },
			CoudeAvD = { -0.7589, -0.621, 0.4552 },
			CoudeAvG = { 0.7589, -0.621, 0.4552 },
			EpauleAvD = { -0.6234, -0.5532, 0.7398 },
			EpauleAvG = { 0.6234, -0.5532, 0.7398 },
			GenouArD = { -0.7996, 0.4089, 0.4146 },
			GenouArG = { 0.7996, 0.4089, 0.4146 },
			HancheArD = { -0.6234, 0.6461, 0.6382 },
			HancheArG = { 0.6234, 0.6461, 0.6382 },
			Machoire = { 0, -1.0818, 0.8076 },
			PatteArD = { -0.7996, 0.558, 0.1571 },
			PatteArG = { 0.7996, 0.558, 0.1571 },
			PatteAvD = { -0.7725, -0.7769, 0.2249 },
			PatteAvG = { 0.7725, -0.7769, 0.2249 },
			Poitrine = { 0, -0.3364, 0.9092 },
			Queue1 = { 0, 1.1543, 0.8753 },
			Queue2 = { 0, 1.4253, 0.977 },
			Racine = { 0, 0, 0 },
			Tete = { 0, -0.8785, 1.0109 },
		},
		n = 30,
		refs = {
			{ "Bassin__blanc", -0.0078, 0.7273, 1.2987 },
			{ "PatteAvG__ivoire", 0.7725, -1.3227, 0.0739 },
			{ "Tete__rose", 0, -1.2784, 1.6325 },
			{ "PatteAvD__rose", -0.7725, -0.8653, 0.1483 },
			{ "PatteArG__rose", 0.7996, 0.3918, 0.1263 },
			{ "GenouArD__corps", -0.81, 0.5223, 0.3115 },
		},
		roles = {
			blanc = { 252, 246, 255, "SmoothPlastic" },
			bouche = { 168, 30, 96, "SmoothPlastic" },
			corps = { 236, 168, 250, "SmoothPlastic" },
			cristal = { 40, 250, 214, "Neon" },
			ivoire = { 250, 240, 214, "SmoothPlastic" },
			rose = { 246, 74, 184, "SmoothPlastic" },
			sombre = { 46, 38, 58, "SmoothPlastic" },
		},
	},
	pretre_des_salines = {
		lot = "lot_b_02",
		morphotype = "Bipede",
		hauteur = 4.1,
		pivots = {
			Bassin = { 0.2887, 0.2866, 1.1458 },
			Cou = { 0.2887, -0.0431, 2.2107 },
			CoudeD = { -0.7074, 0.0943, 1.7298 },
			CoudeG = { 1.2368, -0.0088, 1.7985 },
			EpauleD = { -0.2471, 0.163, 2.0733 },
			EpauleG = { 0.8246, 0.163, 2.0733 },
			GenouD = { 0.0277, 0.266, 0.5962 },
			GenouG = { 0.5498, 0.0393, 0.5962 },
			HancheD = { 0.0689, 0.2866, 1.0428 },
			HancheG = { 0.5086, 0.2866, 1.0428 },
			MainD = { -0.9342, -0.3523, 1.8809 },
			MainG = { 1.4017, -0.4897, 2.1557 },
			PiedD = { 0.0139, 0.4172, 0.184 },
			PiedG = { 0.5635, 0.0393, 0.184 },
			Poitrine = { 0.2887, 0.1973, 1.5237 },
			Racine = { 0, 0, 0 },
			Tete = { 0.2887, -0.1118, 2.3137 },
		},
		n = 30,
		refs = {
			{ "Bassin__nuit", 0.2828, 0.2866, 0.6983 },
			{ "MainD__vert", -0.9342, -0.4897, 3.2584 },
			{ "MainG__sel", 1.3533, -0.6518, 2.4325 },
			{ "MainD__nuit", -0.9342, -0.4897, 1.4275 },
			{ "Tete__nuit", 0.2887, 0.1109, 2.9242 },
			{ "Poitrine__robe", 0.2887, 0.1825, 1.8393 },
		},
		roles = {
			nuit = { 44, 40, 112, "SmoothPlastic" },
			peau = { 194, 174, 226, "SmoothPlastic" },
			robe = { 74, 72, 178, "SmoothPlastic" },
			sel = { 246, 244, 236, "SmoothPlastic" },
			sombre = { 46, 38, 58, "SmoothPlastic" },
			vert = { 70, 200, 10, "Neon" },
		},
	},
	grue_rose = {
		lot = "lot_b_02",
		morphotype = "Volant",
		hauteur = 2.7,
		pivots = {
			AileD = { -0.2271, 0.3907, 1.2206 },
			AileG = { 0.2271, 0.3907, 1.2206 },
			BoutAileD = { -0.477, 0.4588, 1.584 },
			BoutAileG = { 0.477, 0.4588, 1.584 },
			Corps = { 0, 0.527, 1.0389 },
			Racine = { 0, 0, 0 },
			SerreD = { -0.1363, 0.5497, 0.8799 },
			SerreG = { 0.1363, 0.4361, 0.8799 },
			Tete = { 0, 0.1863, 1.107 },
		},
		n = 30,
		refs = {
			{ "AileD__creme", -0.8908, 0.7507, 1.385 },
			{ "Tete__sombre", 0, -0.9426, 1.4212 },
			{ "BoutAileG__creme", 0.7131, 0.6794, 2.2492 },
			{ "SerreG__sombre", 0.1954, 0.031, 0.0387 },
			{ "Corps__orange", 0, 1.3227, 1.1233 },
			{ "Tete__bleu", 0, -0.1017, 1.9346 },
		},
		roles = {
			bleu = { 56, 160, 255, "Neon" },
			creme = { 255, 238, 196, "SmoothPlastic" },
			framboise = { 226, 66, 122, "SmoothPlastic" },
			orange = { 248, 146, 52, "SmoothPlastic" },
			rose = { 250, 146, 172, "SmoothPlastic" },
			sombre = { 46, 38, 58, "SmoothPlastic" },
		},
	},
	mouflon_des_bassins = {
		lot = "lot_b_02",
		morphotype = "Quadrupede",
		hauteur = 3.1,
		pivots = {
			Bassin = { 0, 1.2322, 1.6571 },
			Colonne = { 0, 0.6952, 1.6955 },
			Cou = { 0, -0.4173, 1.8106 },
			CoudeAvD = { -0.491, -0.494, 1.0434 },
			CoudeAvG = { 0.491, 0.0431, 0.8516 },
			EpauleAvD = { -0.4296, -0.1104, 1.4653 },
			EpauleAvG = { 0.4296, -0.1104, 1.4653 },
			GenouArD = { -0.4757, 1.0251, 1.0434 },
			GenouArG = { 0.4757, 1.2092, 1.0434 },
			HancheArD = { -0.3836, 1.3089, 1.4653 },
			HancheArG = { 0.3836, 1.3089, 1.4653 },
			Machoire = { 0, -0.9159, 1.6571 },
			PatteArD = { -0.4757, 1.3319, 0.2302 },
			PatteArG = { 0.4757, 1.5161, 0.2302 },
			PatteAvD = { -0.491, -0.3942, 0.5217 },
			PatteAvG = { 0.491, -0.1104, 0.2302 },
			Poitrine = { 0, 0.0047, 1.6571 },
			Queue1 = { 0, 1.6541, 1.8489 },
			Queue2 = { 0, 1.8459, 1.8106 },
			Racine = { 0, 0, 0 },
			Tete = { 0, -0.7241, 1.964 },
		},
		n = 28,
		refs = {
			{ "Bassin__corps", 0, 1.289, 1.778 },
			{ "Tete__sombre", 0, -1.4309, 1.7175 },
			{ "PatteAvG__sombre", 0.491, -0.1781, 0.1074 },
			{ "PatteArD__sombre", -0.4757, 1.2642, 0.1074 },
			{ "EpauleAvD__corps", -0.4216, -0.2248, 1.3395 },
			{ "GenouArG__brun", 0.4838, 1.4272, 0.6856 },
		},
		roles = {
			bleu = { 64, 138, 255, "Neon" },
			bouche = { 190, 66, 92, "SmoothPlastic" },
			brun = { 124, 66, 40, "SmoothPlastic" },
			corps = { 222, 148, 44, "SmoothPlastic" },
			creme = { 248, 236, 200, "SmoothPlastic" },
			sombre = { 46, 38, 58, "SmoothPlastic" },
		},
	},
	chasseur_des_salines = {
		lot = "lot_b_02",
		morphotype = "Bipede",
		hauteur = 3.5,
		pivots = {
			Bassin = { 0.0085, 0.1636, 0.8466 },
			Cou = { 0.0085, -0.2268, 1.6984 },
			CoudeD = { -0.9995, -0.1203, 1.237 },
			CoudeG = { 1.0023, -0.2268, 1.1873 },
			EpauleD = { -0.6871, 0.0572, 1.6274 },
			EpauleG = { 0.7042, 0.0572, 1.6274 },
			GenouD = { -0.5026, 0.1636, 0.5059 },
			GenouG = { 0.5196, -0.2268, 0.5059 },
			HancheD = { -0.2896, 0.1636, 0.7898 },
			HancheG = { 0.3067, 0.1636, 0.7898 },
			MainD = { -0.9285, -0.5604, 1.4287 },
			MainG = { 0.9313, -0.7237, 1.1447 },
			PiedD = { -0.4884, 0.3624, 0.1793 },
			PiedG = { 0.5054, -0.028, 0.1793 },
			Poitrine = { 0.0085, 0.1068, 1.1305 },
			Racine = { 0, 0, 0 },
			Tete = { 0.0085, -0.2978, 1.7694 },
		},
		n = 30,
		refs = {
			{ "Bassin__glace", 0.0127, 0.2708, 0.7406 },
			{ "Tete__nuit", 0.0085, -0.3475, 2.739 },
			{ "MainD__glace", -1.0646, 0.9045, 2.1252 },
			{ "MainG__magenta", 0.9313, -1.0144, 1.4111 },
			{ "MainD__peau", -0.9209, -0.656, 1.4084 },
			{ "Poitrine__peau", 0.0085, -0.1958, 1.6314 },
		},
		roles = {
			bouche = { 150, 26, 74, "SmoothPlastic" },
			glace = { 206, 248, 246, "SmoothPlastic" },
			ivoire = { 250, 240, 214, "SmoothPlastic" },
			magenta = { 248, 52, 240, "Neon" },
			nuit = { 28, 92, 104, "SmoothPlastic" },
			peau = { 112, 228, 172, "SmoothPlastic" },
			sombre = { 46, 38, 58, "SmoothPlastic" },
		},
	},
	tamanoir_des_marees = {
		lot = "lot_c_01",
		morphotype = "Quadrupede",
		hauteur = 3.3,
		pivots = {
			Bassin = { 0, 1.1466, 1.138 },
			Colonne = { 0, 0.6488, 1.1546 },
			Cou = { 0, -0.2916, 1.2855 },
			CoudeAvD = { -0.7376, -0.0114, 0.6955 },
			CoudeAvG = { 0.7376, -0.0114, 0.6955 },
			EpauleAvD = { -0.531, -0.0704, 1.1011 },
			EpauleAvG = { 0.531, -0.0704, 1.1011 },
			GenouArD = { -0.6491, 0.977, 0.6217 },
			GenouArG = { 0.6491, 0.977, 0.6217 },
			HancheArD = { -0.4573, 1.1835, 1.0274 },
			HancheArG = { 0.4573, 1.1835, 1.0274 },
			Machoire = { 0, -1.0185, 1.1225 },
			PatteArD = { -0.6343, 1.272, 0.3046 },
			PatteArG = { 0.6343, 1.272, 0.3046 },
			PatteAvD = { -0.7228, -0.181, 0.3267 },
			PatteAvG = { 0.7228, -0.181, 0.3267 },
			Poitrine = { 0, 0.0403, 1.1749 },
			Queue1 = { 0, 1.5154, 1.2855 },
			Queue2 = { 0, 2.2898, 1.8387 },
			Racine = { 0, 0, 0 },
			Tete = { 0, -0.5687, 1.2948 },
		},
		n = 30,
		refs = {
			{ "Colonne__corps", 0, 0.4121, 1.1533 },
			{ "Machoire__citron", 0, -2.0104, 0.6623 },
			{ "Queue2__citron", 0.0011, 2.1911, 2.4968 },
			{ "PatteAvD__griffe", -0.8713, -0.7169, 0.1676 },
			{ "PatteAvG__griffe", 0.8713, -0.7169, 0.1676 },
			{ "PatteArD__rose", -0.6815, 1.0742, 0.2698 },
		},
		roles = {
			bouche = { 214, 40, 74, "SmoothPlastic" },
			citron = { 190, 244, 56, "SmoothPlastic" },
			corps = { 186, 78, 222, "SmoothPlastic" },
			fonce = { 104, 48, 158, "SmoothPlastic" },
			griffe = { 246, 236, 208, "SmoothPlastic" },
			rose = { 255, 176, 222, "SmoothPlastic" },
			sombre = { 44, 38, 56, "SmoothPlastic" },
		},
	},
	mangouste_salee = {
		lot = "lot_c_01",
		morphotype = "Quadrupede",
		hauteur = 2.7,
		pivots = {
			Bassin = { 0, 0.3812, 0.7854 },
			Colonne = { 0, -0.0518, 0.8116 },
			Cou = { 0, -0.8143, 1.0187 },
			CoudeAvD = { -0.3616, -0.5635, 0.4763 },
			CoudeAvG = { 0.3616, -0.5635, 0.4763 },
			EpauleAvD = { -0.2449, -0.6685, 0.7562 },
			EpauleAvG = { 0.2449, -0.6685, 0.7562 },
			GenouArD = { -0.4082, 0.043, 0.4938 },
			GenouArG = { 0.4082, 0.043, 0.4938 },
			HancheArD = { -0.2449, 0.3521, 0.7562 },
			HancheArG = { 0.2449, 0.3521, 0.7562 },
			Machoire = { 0, -1.2937, 1.3925 },
			PatteArD = { -0.3849, 0.4396, 0.243 },
			PatteArG = { 0.3849, 0.4396, 0.243 },
			PatteAvD = { -0.3383, -0.7385, 0.2197 },
			PatteAvG = { 0.3383, -0.7385, 0.2197 },
			Poitrine = { 0, -0.581, 0.8437 },
			Queue1 = { 0, 0.702, 0.8437 },
			Queue2 = { 0, 1.431, 1.1061 },
			Racine = { 0, 0, 0 },
			Tete = { 0, -1.1216, 1.4613 },
		},
		n = 30,
		refs = {
			{ "Colonne__corps", 0, -0.2511, 1.1268 },
			{ "Queue2__sel", 0.0093, 1.4208, 2.1737 },
			{ "Tete__griffe", 0, -1.6892, 1.4626 },
			{ "PatteAvD__griffe", -0.3917, -1.0362, 0.0761 },
			{ "Queue1__corps", 0, 1.0891, 0.925 },
			{ "PatteArD__fonce", -0.4339, 0.245, 0.1797 },
		},
		roles = {
			bouche = { 222, 40, 70, "SmoothPlastic" },
			corps = { 190, 36, 130, "SmoothPlastic" },
			fonce = { 92, 22, 84, "SmoothPlastic" },
			griffe = { 246, 236, 208, "SmoothPlastic" },
			rose = { 246, 182, 190, "SmoothPlastic" },
			sel = { 54, 240, 214, "SmoothPlastic" },
			sombre = { 44, 38, 56, "SmoothPlastic" },
		},
	},
	scorpion_des_falaises = {
		lot = "lot_c_01",
		morphotype = "Crustace",
		hauteur = 2.3,
		pivots = {
			Corps = { 0, 0.0273, 0.5086 },
			P1CuisseD = { -0.4069, -0.227, 0.4803 },
			P1CuisseG = { 0.4069, -0.227, 0.4803 },
			P1TarseD = { -0.9324, -0.3966, 0.7629 },
			P1TarseG = { 0.9324, -0.3966, 0.7629 },
			P2CuisseD = { -0.4069, 0.1403, 0.4803 },
			P2CuisseG = { 0.4069, 0.1403, 0.4803 },
			P2TarseD = { -0.9324, 0.1685, 0.7629 },
			P2TarseG = { 0.9324, 0.1685, 0.7629 },
			P3CuisseD = { -0.4069, 0.5076, 0.4803 },
			P3CuisseG = { 0.4069, 0.5076, 0.4803 },
			P3TarseD = { -0.9324, 0.7619, 0.7629 },
			P3TarseG = { 0.9324, 0.7619, 0.7629 },
			PinceBrasD = { -0.3956, -0.4531, 0.5086 },
			PinceBrasG = { 0.3956, -0.4531, 0.5086 },
			PinceMainD = { -0.9324, -0.6509, 0.5934 },
			PinceMainG = { 0.9324, -0.6509, 0.5934 },
			Racine = { 0, 0, 0 },
			Tete = { 0, -0.4531, 0.5651 },
		},
		n = 29,
		refs = {
			{ "Corps__ambre", 0, 0.5473, 1.9835 },
			{ "PinceMainD__clair", -1.0848, -1.3337, 0.7461 },
			{ "PinceMainG__corps", 1.1084, -1.0324, 0.5916 },
			{ "P3TarseD__fonce", -1.0527, 0.8665, 0.4386 },
			{ "P3TarseG__fonce", 1.0527, 0.8665, 0.4386 },
			{ "Tete__ambre", 0, -0.7172, 0.9558 },
		},
		roles = {
			ambre = { 255, 176, 32, "SmoothPlastic" },
			clair = { 190, 212, 224, "SmoothPlastic" },
			corps = { 72, 108, 186, "SmoothPlastic" },
			fonce = { 38, 52, 108, "SmoothPlastic" },
			griffe = { 246, 236, 208, "SmoothPlastic" },
			sombre = { 44, 38, 56, "SmoothPlastic" },
		},
	},
	fantome_de_l_ecume = {
		lot = "lot_c_01",
		morphotype = "Flottant",
		hauteur = 4.5,
		pivots = {
			BrasD = { -0.6029, -0.1386, 2.5708 },
			BrasG = { 0.6029, -0.1386, 2.5708 },
			Corps = { 0, -0.0583, 1.8072 },
			Racine = { 0, 0, 0 },
			Tete = { 0, -0.1386, 2.7718 },
		},
		n = 22,
		refs = {
			{ "BrasD__bleu", -1.3514, -1.1352, 2.2734 },
			{ "BrasG__fonce", 1.3518, -1.0275, 2.2669 },
			{ "Corps__ecume", 0, 0.6514, 0.8119 },
			{ "Tete__fonce", 0, 0.5517, 3.4771 },
			{ "Corps__fonce", 0.0424, -0.0889, 2.0973 },
			{ "Tete__bleu", 0, -0.7133, 3.2013 },
		},
		roles = {
			bleu = { 44, 116, 255, "SmoothPlastic" },
			corps = { 236, 108, 88, "SmoothPlastic" },
			ecume = { 240, 248, 255, "SmoothPlastic" },
			fonce = { 138, 40, 66, "SmoothPlastic" },
			lueur = { 110, 214, 255, "SmoothPlastic" },
			rose = { 252, 192, 198, "SmoothPlastic" },
			sombre = { 44, 36, 68, "SmoothPlastic" },
		},
	},
	sorciere_des_dunes = {
		lot = "lot_c_01",
		morphotype = "Bipede",
		hauteur = 3.8,
		pivots = {
			Bassin = { 0, 0.0704, 1.1603 },
			Cou = { 0, 0.0034, 1.9307 },
			CoudeD = { -0.6699, 0.0034, 1.4282 },
			CoudeG = { 0.6699, 0.0034, 1.4282 },
			EpauleD = { -0.3684, 0.0704, 1.7632 },
			EpauleG = { 0.3684, 0.0704, 1.7632 },
			GenouD = { -0.2144, 0.0034, 0.5574 },
			GenouG = { 0.2144, 0.0034, 0.5574 },
			HancheD = { -0.201, 0.0369, 1.0598 },
			HancheG = { 0.201, 0.0369, 1.0598 },
			MainD = { -0.7101, -0.4655, 1.4617 },
			MainG = { 0.7101, -0.4655, 1.4617 },
			PiedD = { -0.2278, 0.0369, 0.1554 },
			PiedG = { 0.2278, 0.0369, 0.1554 },
			Poitrine = { 0, 0.0704, 1.3947 },
			Racine = { 0, 0, 0 },
			Tete = { 0, -0.0971, 2.0646 },
		},
		n = 28,
		refs = {
			{ "Bassin__corps", 0.0313, 0.1718, 0.9581 },
			{ "MainD__verre", -0.7235, -0.633, 3.1432 },
			{ "MainG__verre", 0.7417, -1.0235, 1.5541 },
			{ "MainD__bois", -0.6569, -0.633, 1.6841 },
			{ "Tete__fonce", 0, 0.3628, 2.838 },
			{ "Tete__sombre", 0, -0.4695, 2.44 },
		},
		roles = {
			bois = { 112, 72, 50, "SmoothPlastic" },
			corps = { 218, 38, 40, "SmoothPlastic" },
			dent = { 246, 236, 208, "SmoothPlastic" },
			fonce = { 116, 20, 44, "SmoothPlastic" },
			peau = { 204, 142, 98, "SmoothPlastic" },
			sable = { 244, 206, 150, "SmoothPlastic" },
			sombre = { 44, 38, 56, "SmoothPlastic" },
			verre = { 40, 240, 232, "SmoothPlastic" },
		},
	},
	cerf_du_phare = {
		lot = "lot_c_01",
		morphotype = "Quadrupede",
		hauteur = 2.7,
		pivots = {
			Bassin = { 0, 0.6604, 0.9856 },
			Colonne = { 0, 0.367, 0.9856 },
			Cou = { 0, -0.1388, 1.1539 },
			CoudeAvD = { -0.1767, -0.0421, 0.544 },
			CoudeAvG = { 0.1767, -0.0421, 0.544 },
			EpauleAvD = { -0.1514, -0.0337, 0.9225 },
			EpauleAvG = { 0.1514, -0.0337, 0.9225 },
			GenouArD = { -0.1935, 0.5552, 0.6281 },
			GenouArG = { 0.1935, 0.5552, 0.6281 },
			HancheArD = { -0.143, 0.6604, 0.9646 },
			HancheArG = { 0.143, 0.6604, 0.9646 },
			Machoire = { 0, -0.559, 1.4437 },
			PatteArD = { -0.1851, 0.7656, 0.2579 },
			PatteArG = { 0.1851, 0.7656, 0.2579 },
			PatteAvD = { -0.1767, -0.0337, 0.2285 },
			PatteAvG = { 0.1767, -0.0337, 0.2285 },
			Poitrine = { 0, 0.0084, 0.9856 },
			Queue1 = { 0, 0.8918, 1.0908 },
			Queue2 = { 0, 1.018, 1.0487 },
			Racine = { 0, 0, 0 },
			Tete = { 0, -0.3794, 1.5207 },
		},
		n = 30,
		refs = {
			{ "Colonne__corps", 0, 0.1907, 1.2008 },
			{ "Tete__fonce", 0, -1.1023, 1.4946 },
			{ "PatteArD__fonce", -0.1848, 0.6602, 0.1196 },
			{ "Tete__menthe", 0, -0.4727, 2.1299 },
			{ "PatteAvG__fonce", 0.176, -0.1139, 0.1196 },
			{ "Queue1__pale", 0, 0.9809, 1.0968 },
		},
		roles = {
			bouche = { 206, 30, 66, "SmoothPlastic" },
			corps = { 250, 84, 140, "SmoothPlastic" },
			dent = { 246, 236, 208, "SmoothPlastic" },
			fonce = { 142, 30, 88, "SmoothPlastic" },
			menthe = { 44, 244, 180, "SmoothPlastic" },
			pale = { 255, 206, 236, "SmoothPlastic" },
			sombre = { 44, 38, 56, "SmoothPlastic" },
		},
	},
	serpent_des_marees = {
		lot = "lot_c_01",
		morphotype = "Serpentiforme",
		hauteur = 4.5,
		pivots = {
			Racine = { 0, 0, 0 },
			S1 = { 0.2329, 0.1651, 2.702 },
			S2 = { 0.2329, 0.4512, 2.0482 },
			S3 = { 0.2329, 0.4512, 1.3535 },
			S4 = { 0.2493, 0.5329, 0.7406 },
			S5 = { 0.6824, 1.0233, 0.4219 },
			S6 = { 1.418, -0.1209, 0.3565 },
			S7 = { -0.2983, -0.6521, 0.2584 },
			Tete = { 0.2329, -0.1618, 3.1107 },
		},
		n = 28,
		refs = {
			{ "S1__citron", 0.2329, 0.8462, 2.617 },
			{ "S7__fonce", -0.6723, -0.4098, 0.3266 },
			{ "Tete__ventre", 0.2329, -1.198, 3.3305 },
			{ "S5__citron", 1.3338, 0.5043, 0.8136 },
			{ "S3__citron", 0.2329, 1.1178, 1.1268 },
			{ "S6__ventre", 0.5763, -0.3489, 0.1698 },
		},
		roles = {
			citron = { 188, 250, 48, "SmoothPlastic" },
			corps = { 126, 82, 208, "SmoothPlastic" },
			dent = { 246, 236, 208, "SmoothPlastic" },
			fonce = { 58, 36, 112, "SmoothPlastic" },
			langue = { 255, 92, 150, "SmoothPlastic" },
			sombre = { 44, 38, 56, "SmoothPlastic" },
			ventre = { 218, 192, 240, "SmoothPlastic" },
		},
	},
	murene_des_bassins = {
		lot = "lot_c_01",
		morphotype = "Serpentiforme",
		hauteur = 5.2,
		pivots = {
			Racine = { 0, 0, 0 },
			S1 = { -0.0177, -0.8549, 3.9444 },
			S2 = { -0.0177, -0.0967, 3.9444 },
			S3 = { -0.0177, 0.5009, 3.427 },
			S4 = { -0.0177, 0.6793, 2.6242 },
			S5 = { -0.0177, 0.4652, 1.8215 },
			S6 = { -0.0177, -0.2305, 0.5727 },
			S7 = { -0.0177, 0.6169, 0.7957 },
			Tete = { -0.0177, -1.4792, 3.65 },
		},
		n = 30,
		refs = {
			{ "S1__bleu", -0.0177, -0.9662, 4.6798 },
			{ "S7__bleu", -0.243, 1.8646, 1.0232 },
			{ "S6__sel", 0.046, -0.7021, 0.6967 },
			{ "S3__bleu", -0.0177, 1.3537, 3.3876 },
			{ "Tete__dent", -0.0177, -2.5453, 3.0703 },
			{ "S4__ventre", -0.0177, 0.1062, 2.2829 },
		},
		roles = {
			bleu = { 40, 116, 255, "SmoothPlastic" },
			bouche = { 214, 44, 70, "SmoothPlastic" },
			corps = { 214, 152, 34, "SmoothPlastic" },
			dent = { 246, 236, 208, "SmoothPlastic" },
			fonce = { 108, 66, 22, "SmoothPlastic" },
			pierre = { 188, 186, 176, "SmoothPlastic" },
			sel = { 244, 248, 246, "SmoothPlastic" },
			sombre = { 44, 38, 56, "SmoothPlastic" },
			ventre = { 232, 228, 156, "SmoothPlastic" },
		},
	},
	herisson_des_digues = {
		lot = "lot_c_02",
		morphotype = "Quadrupede",
		hauteur = 3.3,
		pivots = {
			Bassin = { 0.039, 0.495, 1.2551 },
			Colonne = { 0.039, -0.0714, 1.2551 },
			Cou = { 0.039, -1.1026, 1.2551 },
			CoudeAvD = { -0.9099, -0.9574, 0.6935 },
			CoudeAvG = { 0.9879, -0.9574, 0.6935 },
			EpauleAvD = { -0.6194, -0.8605, 1.013 },
			EpauleAvG = { 0.6974, -0.8605, 1.013 },
			GenouArD = { -0.8808, 0.4466, 0.6741 },
			GenouArG = { 0.9588, 0.4466, 0.6741 },
			HancheArD = { -0.5419, 0.5918, 0.9646 },
			HancheArG = { 0.6199, 0.5918, 0.9646 },
			Machoire = { 0.039, -1.6835, 1.0614 },
			PatteArD = { -0.8518, 0.6402, 0.3353 },
			PatteArG = { 0.9298, 0.6402, 0.3353 },
			PatteAvD = { -0.8711, -1.1704, 0.3449 },
			PatteAvG = { 0.9491, -1.1704, 0.3449 },
			Poitrine = { 0.039, -0.7637, 1.2551 },
			Queue1 = { 0.039, 1.0759, 0.9646 },
			Queue2 = { 0.039, 1.6569, 0.9646 },
			Racine = { 0, 0, 0 },
			Tete = { 0.039, -1.2963, 1.2551 },
		},
		n = 29,
		refs = {
			{ "Colonne__corps", 0.039, -0.1228, 1.0192 },
			{ "Queue2__creme", 0.039, 2.2607, 1.3469 },
			{ "Tete__sombre", 0.039, -2.2838, 1.3946 },
			{ "PatteAvG__dent", 1.1287, -1.7477, 0.174 },
			{ "PatteAvD__dent", -1.0506, -1.7477, 0.174 },
			{ "PatteArG__fonce", 1.0249, 0.4073, 0.3178 },
		},
		roles = {
			bouche = { 214, 42, 66, "SmoothPlastic" },
			corps = { 196, 82, 66, "SmoothPlastic" },
			creme = { 246, 214, 180, "SmoothPlastic" },
			dent = { 246, 236, 208, "SmoothPlastic" },
			fonce = { 104, 30, 48, "SmoothPlastic" },
			sombre = { 44, 38, 56, "SmoothPlastic" },
			vert = { 88, 224, 66, "SmoothPlastic" },
		},
	},
	hibou_des_moulins = {
		lot = "lot_c_02",
		morphotype = "Volant",
		hauteur = 4.4,
		pivots = {
			AileD = { -0.6702, 0.2473, 2.4362 },
			AileG = { 0.6702, 0.2473, 2.4362 },
			BoutAileD = { -1.6755, 0.3143, 3.0226 },
			BoutAileG = { 1.6755, 0.3143, 3.0226 },
			Corps = { 0, 0.1886, 1.6403 },
			Racine = { 0, 0, 0 },
			SerreD = { -0.377, 0.1886, 0.9282 },
			SerreG = { 0.377, 0.1886, 0.9282 },
			Tete = { 0, 0.1467, 2.5618 },
		},
		n = 30,
		refs = {
			{ "AileD__bois", -1.2697, 0.2587, 2.4466 },
			{ "BoutAileG__toile", 2.4429, 0.2933, 2.9605 },
			{ "SerreG__sombre", 0.4021, 0.0546, 0.0969 },
			{ "Tete__rouge", 0, -0.2317, 3.6565 },
			{ "Corps__creme", 0, -0.531, 1.6666 },
			{ "AileG__corps", 1.1649, 0.2043, 2.261 },
		},
		roles = {
			bois = { 150, 98, 58, "SmoothPlastic" },
			bouche = { 214, 42, 66, "SmoothPlastic" },
			corne = { 250, 178, 60, "SmoothPlastic" },
			corps = { 84, 226, 184, "SmoothPlastic" },
			creme = { 232, 250, 214, "SmoothPlastic" },
			fonce = { 16, 92, 92, "SmoothPlastic" },
			rouge = { 246, 46, 104, "SmoothPlastic" },
			sombre = { 44, 38, 56, "SmoothPlastic" },
			toile = { 250, 232, 192, "SmoothPlastic" },
		},
	},
	paon_de_cristal = {
		lot = "lot_c_02",
		morphotype = "Volant",
		hauteur = 3.2,
		pivots = {
			AileD = { -0.3145, -0.1164, 1.338 },
			AileG = { 0.3145, -0.1164, 1.338 },
			BoutAileD = { -0.4529, 0.2296, 1.0864 },
			BoutAileG = { 0.4529, 0.2296, 1.0864 },
			Corps = { 0, 0.0723, 1.0549 },
			Racine = { 0, 0, 0 },
			SerreD = { -0.1887, 0.0723, 0.8033 },
			SerreG = { 0.1887, 0.0723, 0.8033 },
			Tete = { 0, -0.2737, 1.2751 },
		},
		n = 27,
		refs = {
			{ "AileD__corps", -0.3555, 0.0331, 1.2237 },
			{ "Tete__or", 0, -0.8211, 2.4878 },
			{ "SerreG__sombre", 0.2013, -0.0283, 0.0524 },
			{ "BoutAileG__or", 0.5017, 0.8873, 0.8578 },
			{ "Corps__or", 0, 0.94, 1.9328 },
			{ "BoutAileD__or", -0.5017, 0.8873, 0.8578 },
		},
		roles = {
			bouche = { 214, 42, 66, "SmoothPlastic" },
			corps = { 240, 247, 255, "SmoothPlastic" },
			glace = { 140, 206, 244, "SmoothPlastic" },
			magenta = { 218, 52, 176, "SmoothPlastic" },
			["or"] = { 255, 196, 58, "SmoothPlastic" },
			prune = { 110, 26, 108, "SmoothPlastic" },
			sombre = { 44, 38, 56, "SmoothPlastic" },
		},
	},
	serpent_des_bassins = {
		lot = "lot_c_02",
		morphotype = "Serpentiforme",
		hauteur = 5.1,
		pivots = {
			Racine = { 0, 0, 0 },
			S1 = { 0, -2.2269, 3.1744 },
			S2 = { 0, -1.7714, 1.5043 },
			S3 = { 0, -1.3665, 0.7654 },
			S4 = { 0.1215, -0.334, 1.4031 },
			S5 = { 0, 1.0122, 1.0488 },
			S6 = { -0.1215, 1.9232, 0.9982 },
			S7 = { -0.0506, 2.7836, 0.7451 },
			Tete = { 0, -2.6317, 3.8324 },
		},
		n = 27,
		refs = {
			{ "S1__corps", -0.0035, -2.2131, 2.6554 },
			{ "S7__jaune", 0.1037, 3.9678, 0.9851 },
			{ "S4__jaune", 0.1289, 0.5494, 2.4865 },
			{ "Tete__sombre", 0, -3.7349, 4.5682 },
			{ "S3__ventre", 0.039, -0.8859, 0.9256 },
			{ "S5__corps", 0.0066, 1.4383, 0.8037 },
		},
		roles = {
			bouche = { 214, 42, 66, "SmoothPlastic" },
			corps = { 74, 136, 248, "SmoothPlastic" },
			dent = { 246, 236, 208, "SmoothPlastic" },
			fonce = { 30, 50, 140, "SmoothPlastic" },
			jaune = { 252, 214, 44, "SmoothPlastic" },
			sombre = { 44, 38, 56, "SmoothPlastic" },
			ventre = { 222, 230, 255, "SmoothPlastic" },
		},
	},
	fantome_blanc = {
		lot = "lot_c_02",
		morphotype = "Flottant",
		hauteur = 3,
		pivots = {
			BrasD = { -0.6217, -0.1626, 1.3481 },
			BrasG = { 0.6217, -0.1626, 1.3481 },
			Corps = { 0, -0.0936, 0.8992 },
			Racine = { 0, 0, 0 },
			Tete = { 0, -0.1281, 1.3136 },
		},
		n = 18,
		refs = {
			{ "BrasD__bleu", -1.0775, -1.2691, 1.944 },
			{ "Corps__rose", 0, -0.0164, 0.2373 },
			{ "BrasG__bleu", 1.0775, -1.2691, 1.944 },
			{ "Tete__rouille", 0.0652, -0.1919, 2.603 },
			{ "Corps__lueur", -0.015, 0.7672, 1.498 },
			{ "Tete__bleu", 0, -0.9036, 1.5037 },
		},
		roles = {
			bleu = { 36, 110, 255, "SmoothPlastic" },
			corps = { 246, 247, 250, "SmoothPlastic" },
			lueur = { 124, 220, 255, "SmoothPlastic" },
			ombre = { 160, 184, 224, "SmoothPlastic" },
			rose = { 232, 170, 170, "SmoothPlastic" },
			rouille = { 186, 82, 50, "SmoothPlastic" },
			sombre = { 44, 38, 56, "SmoothPlastic" },
		},
	},
	corbeau_des_moulins = {
		lot = "lot_c_02",
		morphotype = "Volant",
		hauteur = 4.3,
		pivots = {
			AileD = { -0.5358, 0.4257, 2.5697 },
			AileG = { 0.5358, 0.4257, 2.5697 },
			BoutAileD = { -1.5099, 0.6206, 3.3977 },
			BoutAileG = { 1.5099, 0.6206, 3.3977 },
			Corps = { 0, 0.5719, 1.9366 },
			Racine = { 0, 0, 0 },
			SerreD = { -0.4091, 0.5719, 1.3034 },
			SerreG = { 0.4091, 0.5719, 1.3034 },
			Tete = { 0, -0.1587, 2.5697 },
		},
		n = 30,
		refs = {
			{ "AileD__acier", -1.4063, 0.7501, 2.3803 },
			{ "BoutAileG__bleu", 2.6099, 0.6782, 1.7624 },
			{ "Tete__corne", 0, -1.8619, 2.8067 },
			{ "SerreG__sombre", 0.4481, 0.2991, 0.1071 },
			{ "Corps__bleu", 0, 2.3969, 0.988 },
			{ "Corps__acier", 0, -0.0729, 1.854 },
		},
		roles = {
			acier = { 104, 116, 166, "SmoothPlastic" },
			ble = { 250, 204, 84, "SmoothPlastic" },
			bleu = { 40, 150, 255, "SmoothPlastic" },
			bois = { 158, 104, 62, "SmoothPlastic" },
			bouche = { 214, 42, 66, "SmoothPlastic" },
			corne = { 150, 146, 158, "SmoothPlastic" },
			corps = { 58, 62, 98, "SmoothPlastic" },
			rose = { 255, 150, 184, "SmoothPlastic" },
			rouge = { 246, 46, 42, "SmoothPlastic" },
			sombre = { 44, 38, 56, "SmoothPlastic" },
		},
	},
	feu_follet_de_sel = {
		lot = "lot_c_02",
		morphotype = "Flottant",
		hauteur = 4.1,
		pivots = {
			BrasD = { -0.6176, 0.0225, 1.4324 },
			BrasG = { 0.6176, 0.0225, 1.4324 },
			Corps = { 0, 0.0225, 0.7058 },
			Racine = { 0, 0, 0 },
			Tete = { 0, 0.0588, 1.3234 },
		},
		n = 20,
		refs = {
			{ "BrasD__corps", -1.1654, -0.4398, 1.3578 },
			{ "BrasG__orange", 1.3899, -1.1964, 1.5907 },
			{ "Tete__pale", -0.0044, 0.2334, 3.216 },
			{ "Corps__sel", 0.0642, -0.0253, 0.6087 },
			{ "Tete__sombre", 0, -0.5806, 2.0655 },
			{ "BrasG__pale", 1.1614, -0.0534, 1.551 },
		},
		roles = {
			corps = { 52, 118, 240, "SmoothPlastic" },
			fer = { 112, 108, 128, "SmoothPlastic" },
			fonce = { 26, 46, 136, "SmoothPlastic" },
			orange = { 255, 156, 34, "Neon" },
			pale = { 172, 224, 248, "SmoothPlastic" },
			sel = { 246, 248, 250, "SmoothPlastic" },
			sombre = { 44, 38, 56, "SmoothPlastic" },
		},
	},
	sanglier_cuirasse = {
		lot = "lot_c_02",
		morphotype = "Quadrupede",
		hauteur = 3.6,
		pivots = {
			Bassin = { 0, 1.4327, 1.4896 },
			Colonne = { 0, 0.8434, 1.6159 },
			Cou = { 0, -0.5317, 1.7703 },
			CoudeAvD = { -0.8232, -0.0172, 0.8161 },
			CoudeAvG = { 0.8232, -0.0172, 0.8161 },
			EpauleAvD = { -0.6735, -0.064, 1.3961 },
			EpauleAvG = { 0.6735, -0.064, 1.3961 },
			GenouArD = { -0.7109, 1.2924, 0.788 },
			GenouArG = { 0.7109, 1.2924, 0.788 },
			HancheArD = { -0.5426, 1.4795, 1.3025 },
			HancheArG = { 0.5426, 1.4795, 1.3025 },
			Machoire = { 0, -1.3269, 1.1155 },
			PatteArD = { -0.6922, 1.573, 0.3858 },
			PatteArG = { 0.6922, 1.573, 0.3858 },
			PatteAvD = { -0.8045, -0.0453, 0.3858 },
			PatteAvG = { 0.8045, -0.0453, 0.3858 },
			Poitrine = { 0, 0.1231, 1.7703 },
			Queue1 = { 0, 2.1343, 1.6767 },
			Queue2 = { 0, 2.4617, 1.5832 },
			Racine = { 0, 0, 0 },
			Tete = { 0, -0.8124, 1.7235 },
		},
		n = 29,
		refs = {
			{ "Colonne__corps", 0, 0.3708, 1.76 },
			{ "Machoire__dent", 0, -2.1043, 1.31 },
			{ "Queue1__corps", 0, 2.4108, 1.4316 },
			{ "PatteAvD__fonce", -0.8229, -0.2132, 0.3216 },
			{ "PatteArG__fonce", 0.7099, 1.4126, 0.3117 },
			{ "PatteAvG__fonce", 0.8229, -0.2132, 0.3216 },
		},
		roles = {
			bouche = { 214, 42, 66, "SmoothPlastic" },
			braise = { 255, 128, 32, "SmoothPlastic" },
			corps = { 164, 98, 58, "SmoothPlastic" },
			creme = { 238, 214, 172, "SmoothPlastic" },
			dent = { 246, 236, 208, "SmoothPlastic" },
			fer = { 150, 160, 178, "SmoothPlastic" },
			fonce = { 76, 46, 38, "SmoothPlastic" },
			mousse = { 142, 178, 58, "SmoothPlastic" },
			sombre = { 44, 38, 56, "SmoothPlastic" },
		},
	},
	harpie_de_sable = {
		lot = "lot_e_01",
		morphotype = "Volant",
		hauteur = 3.5,
		pivots = {
			AileD = { -0.4472, 0.2254, 1.9676 },
			AileG = { 0.4472, 0.2254, 1.9676 },
			BoutAileD = { -1.3863, 0.449, 2.5937 },
			BoutAileG = { 1.3863, 0.449, 2.5937 },
			Corps = { 0, 0.1807, 1.5651 },
			Racine = { 0, 0, 0 },
			SerreD = { -0.3354, 0.1807, 1.2074 },
			SerreG = { 0.3354, 0.1807, 1.2074 },
			Tete = { 0, -0.4006, 2.1465 },
		},
		n = 30,
		refs = {
			{ "AileD__corps", -0.9167, 0.6362, 2.293 },
			{ "BoutAileG__ventre", 1.8772, 0.7621, 1.7894 },
			{ "SerreG__orange", 0.4338, -0.4677, 0.3533 },
			{ "Tete__langue", 0, -1.1608, 2.0481 },
			{ "Corps__orange", 0, 1.3993, 1.0523 },
			{ "AileG__sombre", 0.7938, 0.2702, 2.1219 },
		},
		roles = {
			corps = { 37, 73, 250, "SmoothPlastic" },
			langue = { 232, 70, 108, "SmoothPlastic" },
			membrane = { 84, 138, 255, "SmoothPlastic" },
			oeil = { 255, 232, 90, "Neon" },
			orange = { 250, 108, 37, "SmoothPlastic" },
			sombre = { 22, 34, 120, "SmoothPlastic" },
			ventre = { 168, 219, 255, "SmoothPlastic" },
		},
	},
	chat_des_marees = {
		lot = "lot_e_01",
		morphotype = "Quadrupede",
		hauteur = 2.7,
		pivots = {
			Bassin = { 0, 0.6069, 1.5759 },
			Colonne = { 0, 0.0027, 1.5243 },
			Cou = { 0, -0.9061, 1.3229 },
			CoudeAvD = { -0.3769, -0.8028, 0.5432 },
			CoudeAvG = { 0.3769, -0.8028, 0.5432 },
			EpauleAvD = { -0.3615, -0.7615, 1.3435 },
			EpauleAvG = { 0.3615, -0.7615, 1.3435 },
			GenouArD = { -0.3769, 0.4416, 0.6981 },
			GenouArG = { 0.3769, 0.4416, 0.6981 },
			HancheArD = { -0.3511, 0.6585, 1.5759 },
			HancheArG = { 0.3511, 0.6585, 1.5759 },
			Machoire = { 0, -1.1488, 0.9046 },
			PatteArD = { -0.3511, 0.8031, 0.2695 },
			PatteArG = { 0.3511, 0.8031, 0.2695 },
			PatteAvD = { -0.3718, -0.8441, 0.2385 },
			PatteAvG = { 0.3718, -0.8441, 0.2385 },
			Poitrine = { 0, -0.7357, 1.3694 },
			Queue1 = { 0, 0.936, 1.5501 },
			Queue2 = { 0, 1.4937, 1.3952 },
			Racine = { 0, 0, 0 },
			Tete = { 0, -1.0455, 1.2661 },
		},
		n = 30,
		refs = {
			{ "Bassin__corps", 0, 0.6585, 1.6017 },
			{ "Tete__ivoire", -0.0523, -1.9776, 1.0144 },
			{ "Queue2__flamme", 0, 2.1668, 2.1216 },
			{ "Poitrine__ivoire", 0, -0.7654, 1.9907 },
			{ "CoudeAvG__corps", 0.4021, -0.803, 0.4448 },
			{ "PatteArD__ivoire", -0.3511, 0.5874, 0.5541 },
		},
		roles = {
			corps = { 51, 158, 104, "SmoothPlastic" },
			flamme = { 250, 37, 38, "SmoothPlastic" },
			ivoire = { 208, 240, 220, "SmoothPlastic" },
			oeil = { 255, 80, 52, "Neon" },
			sombre = { 20, 82, 84, "SmoothPlastic" },
			ventre = { 150, 196, 150, "SmoothPlastic" },
		},
	},
	tapir_des_digues = {
		lot = "lot_e_01",
		morphotype = "Quadrupede",
		hauteur = 2.8,
		pivots = {
			Bassin = { 0, 1.4002, 1.3836 },
			Colonne = { 0, 0.782, 1.4995 },
			Cou = { 0, -0.3772, 1.4995 },
			CoudeAvD = { -0.7573, 0.0478, 0.7653 },
			CoudeAvG = { 0.7573, 0.0478, 0.7653 },
			EpauleAvD = { -0.6801, 0.0092, 1.3449 },
			EpauleAvG = { 0.6801, 0.0092, 1.3449 },
			GenouArD = { -0.7573, 1.207, 0.7499 },
			GenouArG = { 0.7573, 1.207, 0.7499 },
			HancheArD = { -0.6182, 1.5161, 1.1904 },
			HancheArG = { 0.6182, 1.5161, 1.1904 },
			Machoire = { 0, -0.8795, 1.5768 },
			PatteArD = { -0.7573, 1.462, 0.2553 },
			PatteArG = { 0.7573, 1.462, 0.2553 },
			PatteAvD = { -0.7573, -0.0681, 0.3171 },
			PatteAvG = { 0.7573, -0.0681, 0.3171 },
			Poitrine = { 0, 0.0865, 1.4995 },
			Queue1 = { 0, 2.0185, 1.4609 },
			Queue2 = { 0, 2.2503, 1.3449 },
			Racine = { 0, 0, 0 },
			Tete = { 0, -0.6477, 1.5227 },
		},
		n = 29,
		refs = {
			{ "Bassin__corps", 0, 2.0061, 1.5882 },
			{ "Tete__sombre", 0, -1.735, 1.6189 },
			{ "CoudeAvD__ventre", -0.7735, -0.0047, 0.5674 },
			{ "PatteArG__sombre", 0.7573, 1.2344, 0.168 },
			{ "EpauleAvG__corps", 0.7474, 0.005, 1.1733 },
			{ "GenouArD__ventre", -0.7661, 1.3762, 0.5433 },
		},
		roles = {
			bouche = { 150, 22, 64, "SmoothPlastic" },
			corps = { 70, 232, 208, "SmoothPlastic" },
			ivoire = { 250, 240, 214, "SmoothPlastic" },
			oeil = { 255, 70, 90, "Neon" },
			rouge = { 250, 37, 72, "SmoothPlastic" },
			sombre = { 14, 96, 112, "SmoothPlastic" },
			ventre = { 186, 238, 255, "SmoothPlastic" },
		},
	},
	ecrevisse_cristalline = {
		lot = "lot_e_01",
		morphotype = "Crustace",
		hauteur = 2.1,
		pivots = {
			Corps = { 0, 0.1701, 0.6229 },
			P1CuisseD = { -0.4404, -0.0354, 0.4761 },
			P1CuisseG = { 0.4404, -0.0354, 0.4761 },
			P1TarseD = { -0.8808, -0.1969, 0.664 },
			P1TarseG = { 0.8808, -0.1969, 0.664 },
			P2CuisseD = { -0.4404, 0.2289, 0.4761 },
			P2CuisseG = { 0.4404, 0.2289, 0.4761 },
			P2TarseD = { -0.8808, 0.2289, 0.664 },
			P2TarseG = { 0.8808, 0.2289, 0.664 },
			P3CuisseD = { -0.4404, 0.4637, 0.4761 },
			P3CuisseG = { 0.4404, 0.4637, 0.4761 },
			P3TarseD = { -0.8808, 0.6399, 0.664 },
			P3TarseG = { 0.8808, 0.6399, 0.664 },
			PinceBrasD = { -0.411, -0.3877, 0.6522 },
			PinceBrasG = { 0.411, -0.3877, 0.6522 },
			PinceMainD = { -1.0276, -0.9455, 1.0045 },
			PinceMainG = { 1.0276, -0.9455, 1.0045 },
			Racine = { 0, 0, 0 },
			Tete = { 0, -0.4464, 0.7109 },
		},
		n = 29,
		refs = {
			{ "Corps__clair", -0.0053, 0.8473, 0.9739 },
			{ "PinceMainG__cristal", 1.1559, -2.1098, 1.6585 },
			{ "PinceMainD__corps", -1.0716, -1.3223, 1.315 },
			{ "P1TarseG__clair", 1.0435, -0.3308, 0.4016 },
			{ "P2TarseD__clair", -1.0467, 0.2008, 0.3963 },
			{ "Tete__ivoire", 0, -0.9518, 0.8131 },
		},
		roles = {
			bouche = { 120, 22, 92, "SmoothPlastic" },
			clair = { 190, 168, 255, "SmoothPlastic" },
			corps = { 37, 73, 250, "SmoothPlastic" },
			cristal = { 180, 250, 37, "SmoothPlastic" },
			dos = { 22, 40, 160, "SmoothPlastic" },
			ivoire = { 250, 240, 214, "SmoothPlastic" },
			oeil = { 190, 255, 50, "Neon" },
		},
	},
	faucon_des_digues = {
		lot = "lot_e_01",
		morphotype = "Volant",
		hauteur = 4.1,
		pivots = {
			AileD = { -0.5754, 0.4157, 1.8826 },
			AileG = { 0.5754, 0.4157, 1.8826 },
			BoutAileD = { -1.549, 0.637, 2.1481 },
			BoutAileG = { 1.549, 0.637, 2.1481 },
			Corps = { 0, 0.46, 1.617 },
			Racine = { 0, 0, 0 },
			SerreD = { -0.3718, 0.3272, 1.2187 },
			SerreG = { 0.3718, 0.3272, 1.2187 },
			Tete = { 0, -0.3367, 1.8826 },
		},
		n = 28,
		refs = {
			{ "AileD__corps", -1.2504, 0.7048, 1.983 },
			{ "BoutAileG__rouge", 3.0143, 1.5854, 1.7481 },
			{ "Tete__sombre", 0, -1.754, 3.0205 },
			{ "SerreG__sombre", 0.3606, -0.1908, 0.1246 },
			{ "AileG__corps", 1.2504, 0.7048, 1.983 },
			{ "BoutAileD__rouge", -3.0143, 1.5854, 1.7481 },
		},
		roles = {
			bouche = { 150, 26, 64, "SmoothPlastic" },
			clair = { 143, 161, 217, "SmoothPlastic" },
			corps = { 31, 146, 204, "SmoothPlastic" },
			dos = { 16, 70, 138, "SmoothPlastic" },
			ivoire = { 250, 240, 214, "SmoothPlastic" },
			oeil = { 255, 214, 40, "Neon" },
			rouge = { 250, 37, 72, "SmoothPlastic" },
			sombre = { 28, 30, 66, "SmoothPlastic" },
		},
	},
	crapaud_cristallin = {
		lot = "lot_p_01",
		morphotype = "Quadrupede",
		hauteur = 2.4,
		pivots = {
			Bassin = { 0, 1.063, 0.7263 },
			Colonne = { 0, 0.5761, 0.8176 },
			Cou = { 0, -0.3368, 0.848 },
			CoudeAvD = { -0.9129, -0.1238, 0.4828 },
			CoudeAvG = { 0.9129, -0.1238, 0.4828 },
			EpauleAvD = { -0.6086, -0.0934, 0.8176 },
			EpauleAvG = { 0.6086, -0.0934, 0.8176 },
			GenouArD = { -1.2477, 0.637, 0.5741 },
			GenouArG = { 1.2477, 0.637, 0.5741 },
			HancheArD = { -0.6999, 1.1543, 0.7567 },
			HancheArG = { 0.6999, 1.1543, 0.7567 },
			Machoire = { 0, -0.5803, 0.7993 },
			PatteArD = { -0.9129, 1.0326, 0.1785 },
			PatteArG = { 0.9129, 1.0326, 0.1785 },
			PatteAvD = { -0.9434, -0.3673, 0.1785 },
			PatteAvG = { 0.9434, -0.3673, 0.1785 },
			Poitrine = { 0, 0.0283, 0.8176 },
			Queue1 = { 0, 1.489, 0.5437 },
			Queue2 = { 0, 1.6108, 0.5133 },
			Racine = { 0, 0, 0 },
			Tete = { 0, -0.5803, 0.9697 },
		},
		n = 30,
		refs = {
			{ "Bassin__corps", 0.0249, 1.0029, 0.8053 },
			{ "Tete__ventre", 0, -1.5784, 1.0127 },
			{ "PatteAvD__pied", -0.9434, -0.5505, 0.111 },
			{ "PatteAvG__pied", 0.9434, -0.5505, 0.111 },
			{ "Poitrine__cristal", 0.002, 0.1436, 1.7372 },
			{ "GenouArD__dos", -1.1367, 0.9456, 0.4308 },
		},
		roles = {
			bouche = { 214, 64, 92, "SmoothPlastic" },
			corps = { 214, 108, 60, "SmoothPlastic" },
			cristal = { 150, 228, 255, "Neon" },
			dos = { 92, 44, 74, "SmoothPlastic" },
			ivoire = { 250, 240, 214, "SmoothPlastic" },
			oeil = { 255, 208, 52, "Neon" },
			pied = { 246, 190, 64, "SmoothPlastic" },
			sombre = { 46, 30, 52, "SmoothPlastic" },
			ventre = { 252, 230, 176, "SmoothPlastic" },
		},
	},
	rainette_cristalline = {
		lot = "lot_p_01",
		morphotype = "Quadrupede",
		hauteur = 2.7,
		pivots = {
			Bassin = { 0, 1.1923, 0.843 },
			Colonne = { 0, 0.5575, 1.0194 },
			Cou = { 0, -0.3948, 1.5132 },
			CoudeAvD = { -0.9523, 0.1342, 0.7019 },
			CoudeAvG = { 0.9523, 0.1342, 0.7019 },
			EpauleAvD = { -0.4938, -0.0774, 1.2663 },
			EpauleAvG = { 0.4938, -0.0774, 1.2663 },
			GenouArD = { -1.0228, 0.4164, 1.1252 },
			GenouArG = { 1.0228, 0.4164, 1.1252 },
			HancheArD = { -0.529, 1.2629, 0.843 },
			HancheArG = { 0.529, 1.2629, 0.843 },
			Machoire = { 0, -0.6417, 1.492 },
			PatteArD = { -0.8112, 1.1218, 0.1941 },
			PatteArG = { 0.8112, 1.1218, 0.1941 },
			PatteAvD = { -0.6701, -0.4301, 0.1941 },
			PatteAvG = { 0.6701, -0.4301, 0.1941 },
			Poitrine = { 0, -0.0421, 1.3015 },
			Queue1 = { 0, 1.6156, 0.6667 },
			Queue2 = { 0, 1.7566, 0.6314 },
			Racine = { 0, 0, 0 },
			Tete = { 0, -0.6417, 1.6895 },
		},
		n = 29,
		refs = {
			{ "Bassin__corps", 0, 1.0087, 0.9242 },
			{ "Tete__ventre", 0, -1.5968, 1.6701 },
			{ "PatteAvD__pied", -0.6701, -0.5846, 0.1033 },
			{ "CoudeAvG__dos", 0.8367, -0.1103, 0.4834 },
			{ "Poitrine__cristal", 0, 0.1738, 1.8601 },
			{ "PatteArD__pied", -0.8112, 0.9101, 0.0804 },
		},
		roles = {
			bouche = { 232, 70, 104, "SmoothPlastic" },
			corps = { 124, 208, 86, "SmoothPlastic" },
			cristal = { 110, 232, 240, "Neon" },
			dos = { 30, 104, 96, "SmoothPlastic" },
			ivoire = { 250, 240, 214, "SmoothPlastic" },
			oeil = { 255, 204, 48, "Neon" },
			pied = { 255, 168, 52, "SmoothPlastic" },
			sombre = { 46, 30, 52, "SmoothPlastic" },
			ventre = { 248, 250, 214, "SmoothPlastic" },
		},
	},
}

local VERSION_MODELE = 2
local DOSSIER_ANCIENS = "MonsterVisualsAnciens"

local function point(t)
	return Vector3.new(t[1], t[2], t[3])
end

-- Repère de Blender (avant -Y, gauche +X) -> repère du jeu (avant -Z, gauche -X).
local function versJeu(v)
	return Vector3.new(-v.X, v.Z, v.Y)
end

local function appliquer(m, v)
	return m[1] * v.X + m[2] * v.Y + m[3] * v.Z
end

local function appliquerTransposee(m, v)
	return Vector3.new(m[1]:Dot(v), m[2]:Dot(v), m[3]:Dot(v))
end

local function norme(m)
	return math.sqrt(m[1]:Dot(m[1]) + m[2]:Dot(m[2]) + m[3]:Dot(m[3]))
end

-- Similitude studio = cs + k.R.(blender - cb), moindres carrés sur des paires { blender, studio } (comme InstallateurRigsFiches).
local function similitude(paires)
	local origine = paires[1][2]
	local cb, cs = Vector3.zero, Vector3.zero
	for _, p in paires do
		cb += p[1]
		cs += p[2] - origine
	end
	cb /= #paires
	cs /= #paires
	local r = { Vector3.zero, Vector3.zero, Vector3.zero }
	for _, p in paires do
		local b, s = p[1] - cb, p[2] - origine - cs
		r[1] += s * b.X
		r[2] += s * b.Y
		r[3] += s * b.Z
	end
	for _ = 1, 40 do
		local det = r[1]:Dot(r[2]:Cross(r[3]))
		if math.abs(det) < 1e-9 then
			return nil, "pièces alignées ou confondues"
		end
		local inverse = { r[2]:Cross(r[3]) / det, r[3]:Cross(r[1]) / det, r[1]:Cross(r[2]) / det }
		local g = math.sqrt(norme(inverse) / norme(r))
		local ecart = 0
		for i = 1, 3 do
			local suivant = (r[i] * g + inverse[i] / g) / 2
			ecart += (suivant - r[i]).Magnitude
			r[i] = suivant
		end
		if ecart < 1e-6 then
			break
		end
	end
	if r[1]:Dot(r[2]:Cross(r[3])) < 0 then
		return nil, "import en miroir (gauche et droite inversées)"
	end
	local haut, bas = 0, 0
	for _, p in paires do
		local b, s = p[1] - cb, p[2] - origine - cs
		haut += s:Dot(appliquer(r, b))
		bas += b:Dot(b)
	end
	local k = haut / bas
	local residu = 0
	for _, p in paires do
		local b, s = p[1] - cb, p[2] - origine - cs
		residu = math.max(residu, (s - appliquer(r, b) * k).Magnitude / k)
	end
	return { r = r, k = k, residu = residu, cb = cb, cs = cs, origine = origine }
end

local function versBlender(sim, s)
	return sim.cb + appliquerTransposee(sim.r, s - sim.origine - sim.cs) / sim.k
end

local function neutraliser(part)
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
end

-- Boîte des pièces visibles : (bas, haut) en Y.
local function hauteurModele(modele)
	local bas, haut = math.huge, -math.huge
	for _, item in modele:GetDescendants() do
		if item:IsA("BasePart") and item.Transparency < 1 then
			local cf, s = item.CFrame, item.Size
			local demi = (math.abs(cf.RightVector.Y) * s.X + math.abs(cf.UpVector.Y) * s.Y + math.abs(cf.LookVector.Y) * s.Z) / 2
			bas = math.min(bas, cf.Position.Y - demi)
			haut = math.max(haut, cf.Position.Y + demi)
		end
	end
	return bas, haut
end

local function collecter(racine, id)
	local trouve = {}
	for _, item in racine:GetDescendants() do
		if item:IsA("MeshPart") then
			local ident, art, role = string.match(item.Name, "^Monstre_(.-)__(%w+)__(%w+)")
			if ident == id then
				local cle = art .. "__" .. role
				trouve[cle] = trouve[cle] or {}
				table.insert(trouve[cle], item)
			end
		end
	end
	return trouve
end

local function habiller(mesh, couleur)
	mesh:ClearAllChildren()
	if couleur then
		mesh.Color = Color3.fromRGB(couleur[1], couleur[2], couleur[3])
		mesh.Material = Enum.Material[couleur[4]] or Enum.Material.Plastic
	end
	mesh.TextureID = ""
	mesh.Transparency = 0
end

local function construire(id, rig, trouve, sim)
	local squelette = SQUELETTES[rig.morphotype]
	local modele = Instance.new("Model")
	modele.Name = id
	modele:SetAttribute("Morphotype", rig.morphotype)
	modele:SetAttribute("Hauteur", rig.hauteur)
	modele:SetAttribute("VersionModele", VERSION_MODELE)
	modele:SetAttribute("ModeleV2", true) -- le client préfère ce gabarit à `variantOf` (demande du pilote)
	local arts = {}
	local function articulation(nom)
		local part = Instance.new("Part")
		part.Name = nom
		part.Size = Vector3.new(0.1, 0.1, 0.1)
		part.CFrame = CFrame.new(versJeu(point(rig.pivots[nom])))
		part.Transparency = 1
		part.CastShadow = false
		part.Anchored = false
		neutraliser(part)
		part.Parent = modele
		arts[nom] = part
		return part
	end
	local racine = articulation("Racine")
	racine.Anchored = true
	modele.PrimaryPart = racine
	for _, os_ in squelette do
		local nom, parent = os_[1], os_[2]
		local part = articulation(nom)
		local moteur = Instance.new("Motor6D")
		moteur.Name = nom
		moteur.Part0 = arts[parent]
		moteur.Part1 = part
		moteur.C0 = arts[parent].CFrame:ToObjectSpace(part.CFrame)
		moteur.C1 = CFrame.identity
		moteur.Parent = part
	end
	local function redresser(v)
		return versJeu(appliquerTransposee(sim.r, v))
	end
	for cle, liste in trouve do
		local art, role = string.match(cle, "^(%w+)__(%w+)$")
		do
			local source = liste[1]
			local mesh = source:Clone()
			mesh.Name = source.Name
			habiller(mesh, rig.roles[role])
			neutraliser(mesh)
			mesh.Anchored = false
			mesh.CastShadow = source.Size.Magnitude > 1.2 -- pas d'ombre portée pour les petites pièces (budget mobile)
			local cf = source.CFrame
			mesh.Size = source.Size
			mesh.CFrame = CFrame.fromMatrix(
				versJeu(versBlender(sim, cf.Position)),
				redresser(cf.RightVector),
				redresser(cf.UpVector),
				redresser(-cf.LookVector)
			)
			local soudure = Instance.new("Weld")
			soudure.Name = "Soudure"
			soudure.Part0 = arts[art]
			soudure.Part1 = mesh
			soudure.C0 = arts[art].CFrame:ToObjectSpace(mesh.CFrame)
			soudure.Parent = mesh
			mesh.Parent = modele
		end
	end
	return modele
end

local function dossier(parent, nom)
	local d = parent:FindFirstChild(nom)
	if not d then
		d = Instance.new("Folder")
		d.Name = nom
		d.Parent = parent
	end
	return d
end

local assetsCharges = {}
local function chargerLot(lot)
	if assetsCharges[lot] then
		return assetsCharges[lot]
	end
	local numero = LOTS[lot].assetId
	if numero == 0 then
		return nil, "lot " .. lot .. " pas encore envoyé à Roblox (assetId = 0)"
	end
	local ok, asset = pcall(function()
		return InsertService:LoadAsset(numero)
	end)
	if not ok then
		return nil, "chargement de l'asset : " .. tostring(asset)
	end
	assetsCharges[lot] = asset
	return asset
end

local function installer(id)
	local rig = ESPECES[id]
	local visuels = dossier(ReplicatedStorage, "MonsterVisuals")
	local anciens = dossier(ServerStorage, DOSSIER_ANCIENS)
	local actuel = visuels:FindFirstChild(id)
	if actuel and actuel:GetAttribute("VersionModele") == VERSION_MODELE and not FORCE then
		return true, "déjà en v2"
	end
	local asset, erreur = chargerLot(rig.lot)
	if not asset then
		return false, erreur
	end
	local trouve = collecter(asset, id)
	local manquants, doubles, paires, total = {}, 0, {}, 0
	for _, liste in trouve do
		total += 1
		if #liste > 1 then
			doubles += 1
		end
	end
	for _, ref in rig.refs do
		local liste = trouve[ref[1]]
		if not liste then
			table.insert(manquants, ref[1])
		else
			table.insert(paires, { Vector3.new(ref[2], ref[3], ref[4]), liste[1].CFrame.Position })
		end
	end
	if #manquants > 0 or doubles > 0 or total ~= rig.n or #paires < 4 then
		return false, string.format("maillages manquants [%s], doubles %d, trouvés %d / %d", table.concat(manquants, ","), doubles, total, rig.n)
	end
	local sim, err = similitude(paires)
	if not sim then
		return false, err
	end
	-- L'importer convertit 1 m de GLB en 1 stud : l'échelle estimée (bruitée) est remplacée par 1.
	local kEstime = sim.k
	sim.k = 1
	if sim.residu > 0.6 * rig.hauteur then
		return false, string.format("pièces déplacées ou déformées (écart %.3f)", sim.residu)
	end
	local modele = construire(id, rig, trouve, sim)
	local bas, haut = hauteurModele(modele)
	local h = haut - bas
	-- remplacement : l'ancien gabarit part dans ServerStorage.MonsterVisualsAnciens (jamais écrasé : on y garde le plus ancien)
	if actuel then
		if actuel:GetAttribute("VersionModele") == VERSION_MODELE then
			actuel:Destroy() -- FORCE : on refait un modèle v2, la sauvegarde existe déjà
		else
			local deja = anciens:FindFirstChild(id)
			if deja then
				actuel.Name = id .. "_" .. tostring(os.time())
			end
			actuel.Parent = anciens
		end
	end
	modele.Parent = visuels
	local drapeau = (math.abs(h - rig.hauteur) > 0.15 * rig.hauteur) and " [HAUTEUR A VERIFIER]" or ""
	return true,
		string.format("%d maillages, échelle estimée %.3f, écart %.3f, hauteur %.2f (attendu %.2f), bas %.3f%s", #paires, kEstime, sim.residu, h, rig.hauteur, bas - (modele.PrimaryPart.Position.Y), drapeau)
end

local function retour(id)
	local visuels = ReplicatedStorage:FindFirstChild("MonsterVisuals")
	local anciens = ServerStorage:FindFirstChild(DOSSIER_ANCIENS)
	local ancien = anciens and anciens:FindFirstChild(id)
	if not (visuels and ancien) then
		return false, "pas d'ancien gabarit sauvegardé"
	end
	local actuel = visuels:FindFirstChild(id)
	if actuel then
		if actuel:GetAttribute("VersionModele") ~= VERSION_MODELE then
			return false, "le modèle en place n'est pas un v2 : rien touché"
		end
		actuel:Destroy()
	end
	ancien.Parent = visuels
	return true, "ancien gabarit remis"
end

local function matiere(id)
	local visuels = ReplicatedStorage:FindFirstChild("MonsterVisuals")
	local m = visuels and visuels:FindFirstChild(id)
	if not (m and m:GetAttribute("VersionModele") == VERSION_MODELE) then
		return false, "pas un modèle v2"
	end
	local changes = 0
	for _, item in m:GetDescendants() do
		if item:IsA("MeshPart") and item.Material == Enum.Material.Fabric then
			local role = string.match(item.Name, "__(%w+)$")
			if not TISSUS[role] then
				item.Material = Enum.Material.SmoothPlastic
				changes += 1
			end
		end
	end
	return true, string.format("%d pièces passées en SmoothPlastic", changes)
end

local function verifier(id)
	local visuels = ReplicatedStorage:FindFirstChild("MonsterVisuals")
	local m = visuels and visuels:FindFirstChild(id)
	if not m then
		return false, "absent"
	end
	local moteurs, meshs = 0, 0
	for _, item in m:GetDescendants() do
		if item:IsA("Motor6D") then
			moteurs += 1
		elseif item:IsA("MeshPart") then
			meshs += 1
		end
	end
	local bas, haut = hauteurModele(m)
	return true,
		string.format("v%s, %d Motor6D, %d maillages, hauteur %.2f, bas %.3f", tostring(m:GetAttribute("VersionModele")), moteurs, meshs, haut - bas, bas - m.PrimaryPart.Position.Y)
end

local ids = {}
for id in ESPECES do
	if not SEULEMENT or table.find(SEULEMENT, id) then
		table.insert(ids, id)
	end
end
table.sort(ids)
local action = if MODE == "retour" then retour elseif MODE == "verifier" then verifier elseif MODE == "matiere" then matiere else installer
local lignes, ok = {}, 0
for _, id in ids do
	local fait, reussi, message = pcall(action, id)
	if not fait then
		message = "erreur : " .. tostring(reussi)
		reussi = false
	end
	if reussi then
		ok += 1
	end
	table.insert(lignes, string.format("%s %s : %s", reussi and "[ok]" or "[--]", id, tostring(message)))
end
for _, asset in assetsCharges do
	asset:Destroy()
end
pcall(function()
	game:GetService("ChangeHistoryService"):SetWaypoint("Monstres v2 : " .. MODE)
end)
table.insert(lignes, 1, string.format("Monstres v2 (%s) : %d / %d", MODE, ok, #ids))
return table.concat(lignes, "\n")
