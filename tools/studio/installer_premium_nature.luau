--!nocheck
-- Installe la « nature premium » (arbres, buissons, rochers, 6 repères) dans Workspace.World.Vegetation et DecorNature.
-- Fichier GÉNÉRÉ par tools/studio/_gen_installer_premium_nature.py : ne pas éditer à la main, relancer le générateur.
-- À lancer en Edit (execute_luau), JAMAIS en Play, sans enregistrer ni publier la place.
--
--   ACTION = "etat"       mesure seulement (aucune écriture) : modèles concernés, triangles avant/après, gabarits prêts.
--   ACTION = "installer"  1) construit les gabarits ReplicatedStorage.NaturePremium depuis les GLB envoyés (LOT_IDS) ou
--                            depuis ServerStorage.NaturePremium_<lot> (import manuel du GLB) ;
--                         2) remplace chaque modèle par son gabarit (même nom, même pivot, même échelle, mêmes attributs) ;
--                         3) range l'ancien modèle dans ServerStorage.AnciensModeles.nature_premium.<dossier>.
--   ACTION = "annuler"    remet les anciens modèles à leur place et détruit les nouveaux (les gabarits restent).
--
-- Idempotent : un modèle déjà remplacé porte l'attribut NaturePremium et n'est pas retouché. Découpé en passes de
-- 35 s : si le résultat dit « pause », relancer la même action jusqu'à « terminé ».
local ACTION = "etat"

local LOT_IDS: { [string]: number } = {}

-- lot = GLB d'origine, fam = tree | bush | rock | repere, tris = triangles du nouveau modèle,
-- avant = triangles de l'ancien modèle mesurés dans Studio, pal = couleurs par pièce.
local DATA: { [string]: { lot: string, fam: string, tris: number, avant: number, pal: string } } = {
	["Arbre_aulne_01"] = {
		lot = "arbres_1",
		fam = "tree",
		tris = 602,
		avant = 13443,
		pal = "Trunk=102,79,66;Foliage_A=18,97,44;Foliage_B=60,140,52;Accent=109,166,94",
	},
	["Arbre_aulne_02"] = {
		lot = "arbres_1",
		fam = "tree",
		tris = 602,
		avant = 13354,
		pal = "Trunk=102,79,66;Foliage_A=18,97,44;Foliage_B=60,140,52;Accent=109,166,94",
	},
	["Arbre_cedre_etage_01"] = {
		lot = "arbres_1",
		fam = "tree",
		tris = 668,
		avant = 10176,
		pal = "Trunk=112,78,57;Foliage_A=25,97,41;Foliage_B=75,148,91;Accent=128,184,133",
	},
	["Arbre_cedre_etage_02"] = {
		lot = "arbres_1",
		fam = "tree",
		tris = 668,
		avant = 11978,
		pal = "Trunk=112,78,57;Foliage_A=25,97,41;Foliage_B=75,148,91;Accent=128,184,133",
	},
	["Arbre_cedre_etage_03"] = {
		lot = "arbres_1",
		fam = "tree",
		tris = 668,
		avant = 10206,
		pal = "Trunk=112,78,57;Foliage_A=25,97,41;Foliage_B=75,148,91;Accent=128,184,133",
	},
	["Arbre_charme_01"] = {
		lot = "arbres_1",
		fam = "tree",
		tris = 599,
		avant = 12553,
		pal = "Trunk=142,129,117;Foliage_A=34,104,38;Foliage_B=97,164,51;Accent=147,190,100",
	},
	["Arbre_charme_02"] = {
		lot = "arbres_1",
		fam = "tree",
		tris = 599,
		avant = 12790,
		pal = "Trunk=142,129,117;Foliage_A=34,104,38;Foliage_B=97,164,51;Accent=147,190,100",
	},
	["Arbre_chataignier_01"] = {
		lot = "arbres_1",
		fam = "tree",
		tris = 599,
		avant = 13228,
		pal = "Trunk=112,85,60;Foliage_A=37,97,30;Foliage_B=97,156,38;Accent=146,182,88",
	},
	["Arbre_chataignier_02"] = {
		lot = "arbres_1",
		fam = "tree",
		tris = 599,
		avant = 13359,
		pal = "Trunk=112,85,60;Foliage_A=37,97,30;Foliage_B=97,156,38;Accent=146,182,88",
	},
	["Arbre_epicea_tempete_v2_01"] = {
		lot = "arbres_1",
		fam = "tree",
		tris = 380,
		avant = 13155,
		pal = "Trunk=102,70,51;Foliage_A=30,97,44;Foliage_B=50,117,65;Accent=93,144,98",
	},
	["Arbre_epicea_tempete_v2_02"] = {
		lot = "arbres_1",
		fam = "tree",
		tris = 380,
		avant = 12258,
		pal = "Trunk=102,70,51;Foliage_A=30,97,44;Foliage_B=50,117,65;Accent=93,144,98",
	},
	["Arbre_erable_lobes_01"] = {
		lot = "arbres_1",
		fam = "tree",
		tris = 591,
		avant = 13096,
		pal = "Trunk=190,138,74;Foliage_A=20,128,10;Foliage_B=47,178,19;Accent=122,214,83",
	},
	["Arbre_erable_lobes_02"] = {
		lot = "arbres_2",
		fam = "tree",
		tris = 591,
		avant = 13286,
		pal = "Trunk=190,138,74;Foliage_A=20,128,10;Foliage_B=47,178,19;Accent=122,214,83",
	},
	["Arbre_erable_lobes_03"] = {
		lot = "arbres_2",
		fam = "tree",
		tris = 591,
		avant = 13461,
		pal = "Trunk=190,138,74;Foliage_A=20,128,10;Foliage_B=47,178,19;Accent=122,214,83",
	},
	["Arbre_frene_01"] = {
		lot = "arbres_2",
		fam = "tree",
		tris = 602,
		avant = 14620,
		pal = "Trunk=156,146,129;Foliage_A=67,128,44;Foliage_B=135,178,60;Accent=190,214,117",
	},
	["Arbre_frene_02"] = {
		lot = "arbres_2",
		fam = "tree",
		tris = 602,
		avant = 14601,
		pal = "Trunk=156,146,129;Foliage_A=67,128,44;Foliage_B=135,178,60;Accent=190,214,117",
	},
	["Arbre_frene_03"] = {
		lot = "arbres_2",
		fam = "tree",
		tris = 602,
		avant = 14616,
		pal = "Trunk=156,146,129;Foliage_A=67,128,44;Foliage_B=135,178,60;Accent=190,214,117",
	},
	["Arbre_if_millenaire_01"] = {
		lot = "arbres_2",
		fam = "tree",
		tris = 602,
		avant = 8133,
		pal = "Trunk=108,56,43;Foliage_A=27,97,72;Foliage_B=57,117,70;Accent=77,120,81",
	},
	["Arbre_if_millenaire_02"] = {
		lot = "arbres_2",
		fam = "tree",
		tris = 602,
		avant = 9772,
		pal = "Trunk=108,56,43;Foliage_A=27,97,72;Foliage_B=57,117,70;Accent=77,120,81",
	},
	["Arbre_if_millenaire_03"] = {
		lot = "arbres_2",
		fam = "tree",
		tris = 602,
		avant = 11291,
		pal = "Trunk=108,56,43;Foliage_A=27,97,72;Foliage_B=57,117,70;Accent=77,120,81",
	},
	["Arbre_marronnier_01"] = {
		lot = "arbres_2",
		fam = "tree",
		tris = 591,
		avant = 13424,
		pal = "Trunk=112,85,62;Foliage_A=17,98,32;Foliage_B=65,164,42;Accent=123,190,93",
	},
	["Arbre_marronnier_02"] = {
		lot = "arbres_2",
		fam = "tree",
		tris = 591,
		avant = 13425,
		pal = "Trunk=112,85,62;Foliage_A=17,98,32;Foliage_B=65,164,42;Accent=123,190,93",
	},
	["Arbre_marronnier_03"] = {
		lot = "arbres_2",
		fam = "tree",
		tris = 591,
		avant = 13431,
		pal = "Trunk=112,85,62;Foliage_A=17,98,32;Foliage_B=65,164,42;Accent=123,190,93",
	},
	["Arbre_noisetier_arbre_01"] = {
		lot = "arbres_2",
		fam = "tree",
		tris = 600,
		avant = 13324,
		pal = "Trunk=150,116,83;Foliage_A=39,112,42;Foliage_B=109,172,63;Accent=158,198,112",
	},
	["Arbre_noisetier_arbre_02"] = {
		lot = "arbres_3",
		fam = "tree",
		tris = 600,
		avant = 13435,
		pal = "Trunk=150,116,83;Foliage_A=39,112,42;Foliage_B=109,172,63;Accent=158,198,112",
	},
	["Arbre_noyer_01"] = {
		lot = "arbres_3",
		fam = "tree",
		tris = 591,
		avant = 14388,
		pal = "Trunk=116,87,59;Foliage_A=28,97,28;Foliage_B=104,178,43;Accent=161,208,99",
	},
	["Arbre_noyer_02"] = {
		lot = "arbres_3",
		fam = "tree",
		tris = 591,
		avant = 14394,
		pal = "Trunk=116,87,59;Foliage_A=28,97,28;Foliage_B=104,178,43;Accent=161,208,99",
	},
	["Arbre_noyer_03"] = {
		lot = "arbres_3",
		fam = "tree",
		tris = 591,
		avant = 14398,
		pal = "Trunk=116,87,59;Foliage_A=28,97,28;Foliage_B=104,178,43;Accent=161,208,99",
	},
	["Arbre_orme_01"] = {
		lot = "arbres_3",
		fam = "tree",
		tris = 599,
		avant = 13861,
		pal = "Trunk=128,96,67;Foliage_A=38,104,20;Foliage_B=128,178,38;Accent=186,214,99",
	},
	["Arbre_orme_02"] = {
		lot = "arbres_3",
		fam = "tree",
		tris = 599,
		avant = 13863,
		pal = "Trunk=128,96,67;Foliage_A=38,104,20;Foliage_B=128,178,38;Accent=186,214,99",
	},
	["Arbre_orme_03"] = {
		lot = "arbres_3",
		fam = "tree",
		tris = 599,
		avant = 13870,
		pal = "Trunk=128,96,67;Foliage_A=38,104,20;Foliage_B=128,178,38;Accent=186,214,99",
	},
	["Arbre_pin_cembro_01"] = {
		lot = "arbres_3",
		fam = "tree",
		tris = 352,
		avant = 4270,
		pal = "Trunk=120,82,59;Foliage_A=42,97,54;Foliage_B=94,146,102;Accent=142,182,143",
	},
	["Arbre_pin_cembro_02"] = {
		lot = "arbres_3",
		fam = "tree",
		tris = 352,
		avant = 6685,
		pal = "Trunk=120,82,59;Foliage_A=42,97,54;Foliage_B=94,146,102;Accent=142,182,143",
	},
	["Arbre_pin_cembro_03"] = {
		lot = "arbres_3",
		fam = "tree",
		tris = 352,
		avant = 5360,
		pal = "Trunk=120,82,59;Foliage_A=42,97,54;Foliage_B=94,146,102;Accent=142,182,143",
	},
	["Arbre_pin_noir_01"] = {
		lot = "arbres_3",
		fam = "tree",
		tris = 632,
		avant = 11460,
		pal = "Trunk=102,83,73;Foliage_A=18,97,34;Foliage_B=52,117,52;Accent=101,144,95",
	},
	["Arbre_pin_noir_02"] = {
		lot = "arbres_3",
		fam = "tree",
		tris = 632,
		avant = 10931,
		pal = "Trunk=102,83,73;Foliage_A=18,97,34;Foliage_B=52,117,52;Accent=101,144,95",
	},
	["Arbre_pin_noir_03"] = {
		lot = "arbres_4",
		fam = "tree",
		tris = 632,
		avant = 5216,
		pal = "Trunk=102,83,73;Foliage_A=18,97,34;Foliage_B=52,117,52;Accent=101,144,95",
	},
	["Arbre_pin_noir_v2_01"] = {
		lot = "arbres_4",
		fam = "tree",
		tris = 632,
		avant = 13214,
		pal = "Trunk=102,83,73;Foliage_A=13,97,32;Foliage_B=56,124,41;Accent=114,160,94",
	},
	["Arbre_pin_noir_v2_02"] = {
		lot = "arbres_4",
		fam = "tree",
		tris = 632,
		avant = 13238,
		pal = "Trunk=102,83,73;Foliage_A=13,97,32;Foliage_B=56,124,41;Accent=114,160,94",
	},
	["Arbre_saule_tetard_01"] = {
		lot = "arbres_4",
		fam = "tree",
		tris = 698,
		avant = 13134,
		pal = "Trunk=108,91,68;Foliage_A=87,128,49;Foliage_B=151,178,80;Accent=201,214,133",
	},
	["Arbre_saule_tetard_02"] = {
		lot = "arbres_4",
		fam = "tree",
		tris = 698,
		avant = 13123,
		pal = "Trunk=108,91,68;Foliage_A=87,128,49;Foliage_B=151,178,80;Accent=201,214,133",
	},
	["Arbre_saule_tetard_03"] = {
		lot = "arbres_4",
		fam = "tree",
		tris = 698,
		avant = 13132,
		pal = "Trunk=108,91,68;Foliage_A=87,128,49;Foliage_B=151,178,80;Accent=201,214,133",
	},
	["Buisson_aubepine_01"] = {
		lot = "buissons_1",
		fam = "bush",
		tris = 201,
		avant = 1494,
		pal = "Trunk=92,71,56;Foliage_A=29,83,29;Foliage_B=82,135,43;Accent=250,246,236",
	},
	["Buisson_aubepine_02"] = {
		lot = "buissons_1",
		fam = "bush",
		tris = 201,
		avant = 1492,
		pal = "Trunk=97,77,63;Foliage_A=39,93,39;Foliage_B=92,145,53;Accent=250,246,236",
	},
	["Buisson_aubepine_03"] = {
		lot = "buissons_1",
		fam = "bush",
		tris = 201,
		avant = 1491,
		pal = "Trunk=92,72,58;Foliage_A=33,87,33;Foliage_B=86,139,47;Accent=250,246,236",
	},
	["BuissonC_bruyere_01"] = {
		lot = "buissons_1",
		fam = "bush",
		tris = 176,
		avant = 1973,
		pal = "Trunk=98,72,54;Foliage_A=58,92,45;Foliage_B=110,152,62;Accent=244,238,226",
	},
	["BuissonC_bruyere_02"] = {
		lot = "buissons_1",
		fam = "bush",
		tris = 176,
		avant = 1973,
		pal = "Trunk=94,68,52;Foliage_A=56,90,47;Foliage_B=106,150,64;Accent=236,164,196",
	},
	["BuissonC_bruyere_03"] = {
		lot = "buissons_1",
		fam = "bush",
		tris = 176,
		avant = 1971,
		pal = "Trunk=100,74,56;Foliage_A=63,94,49;Foliage_B=114,154,66;Accent=178,130,216",
	},
	["Buisson_buis_01"] = {
		lot = "buissons_1",
		fam = "bush",
		tris = 152,
		avant = 1496,
		pal = "Trunk=98,76,52;Foliage_A=20,82,42;Foliage_B=57,124,53;Accent=109,167,94",
	},
	["Buisson_buis_02"] = {
		lot = "buissons_1",
		fam = "bush",
		tris = 152,
		avant = 1496,
		pal = "Trunk=107,85,61;Foliage_A=27,83,47;Foliage_B=66,133,62;Accent=119,176,104",
	},
	["Buisson_buis_03"] = {
		lot = "buissons_1",
		fam = "bush",
		tris = 152,
		avant = 1496,
		pal = "Trunk=111,89,65;Foliage_A=31,87,51;Foliage_B=70,137,66;Accent=124,180,109",
	},
	["BuissonC_buisson_ardent_01"] = {
		lot = "buissons_1",
		fam = "bush",
		tris = 200,
		avant = 1974,
		pal = "Trunk=100,76,58;Foliage_A=24,84,39;Foliage_B=68,142,52;Accent=224,46,30",
	},
	["BuissonC_buisson_ardent_02"] = {
		lot = "buissons_1",
		fam = "bush",
		tris = 200,
		avant = 1971,
		pal = "Trunk=96,74,56;Foliage_A=28,88,41;Foliage_B=74,148,53;Accent=242,130,32",
	},
	["BuissonC_buisson_ardent_03"] = {
		lot = "buissons_1",
		fam = "bush",
		tris = 200,
		avant = 1974,
		pal = "Trunk=102,80,60;Foliage_A=30,90,38;Foliage_B=79,150,51;Accent=246,196,40",
	},
	["BuissonC_eglantier_01"] = {
		lot = "buissons_2",
		fam = "bush",
		tris = 200,
		avant = 1978,
		pal = "Trunk=112,68,58;Foliage_A=37,102,46;Foliage_B=93,158,66;Accent=240,132,172",
	},
	["BuissonC_eglantier_02"] = {
		lot = "buissons_2",
		fam = "bush",
		tris = 200,
		avant = 1978,
		pal = "Trunk=108,62,56;Foliage_A=33,96,44;Foliage_B=87,150,62;Accent=226,84,140",
	},
	["BuissonC_eglantier_03"] = {
		lot = "buissons_2",
		fam = "bush",
		tris = 200,
		avant = 1964,
		pal = "Trunk=116,72,60;Foliage_A=41,104,48;Foliage_B=97,160,68;Accent=214,52,44",
	},
	["Buisson_framboisier_01"] = {
		lot = "buissons_2",
		fam = "bush",
		tris = 200,
		avant = 1495,
		pal = "Trunk=122,92,68;Foliage_A=48,106,41;Foliage_B=106,158,59;Accent=200,34,64",
	},
	["Buisson_framboisier_02"] = {
		lot = "buissons_2",
		fam = "bush",
		tris = 200,
		avant = 1493,
		pal = "Trunk=122,92,68;Foliage_A=48,106,41;Foliage_B=106,158,59;Accent=200,34,64",
	},
	["Buisson_framboisier_03"] = {
		lot = "buissons_2",
		fam = "bush",
		tris = 200,
		avant = 1493,
		pal = "Trunk=112,82,58;Foliage_A=38,96,31;Foliage_B=96,148,49;Accent=200,34,64",
	},
	["Buisson_genet_01"] = {
		lot = "buissons_2",
		fam = "bush",
		tris = 200,
		avant = 1496,
		pal = "Trunk=84,122,48;Foliage_A=52,104,32;Foliage_B=105,160,53;Accent=250,214,40",
	},
	["Buisson_genet_02"] = {
		lot = "buissons_2",
		fam = "bush",
		tris = 200,
		avant = 1495,
		pal = "Trunk=99,137,63;Foliage_A=67,119,47;Foliage_B=120,175,68;Accent=250,214,40",
	},
	["Buisson_genet_03"] = {
		lot = "buissons_2",
		fam = "bush",
		tris = 200,
		avant = 1496,
		pal = "Trunk=92,130,56;Foliage_A=60,112,40;Foliage_B=113,168,61;Accent=250,214,40",
	},
	["Buisson_houx_01"] = {
		lot = "buissons_2",
		fam = "bush",
		tris = 176,
		avant = 1492,
		pal = "Trunk=100,84,68;Foliage_A=20,82,42;Foliage_B=51,120,55;Accent=212,40,44",
	},
	["Buisson_houx_02"] = {
		lot = "buissons_2",
		fam = "bush",
		tris = 176,
		avant = 1492,
		pal = "Trunk=92,75,59;Foliage_A=10,82,36;Foliage_B=43,117,48;Accent=212,40,44",
	},
	["Buisson_houx_03"] = {
		lot = "buissons_2",
		fam = "bush",
		tris = 176,
		avant = 1492,
		pal = "Trunk=92,75,59;Foliage_A=10,82,36;Foliage_B=43,117,48;Accent=212,40,44",
	},
	["BuissonC_laurier_01"] = {
		lot = "buissons_3",
		fam = "bush",
		tris = 176,
		avant = 1975,
		pal = "Trunk=92,70,52;Foliage_A=19,84,44;Foliage_B=86,160,61;Accent=46,28,62",
	},
	["BuissonC_laurier_02"] = {
		lot = "buissons_3",
		fam = "bush",
		tris = 176,
		avant = 1969,
		pal = "Trunk=96,72,54;Foliage_A=23,88,45;Foliage_B=92,166,63;Accent=238,224,120",
	},
	["BuissonC_laurier_03"] = {
		lot = "buissons_3",
		fam = "bush",
		tris = 176,
		avant = 1971,
		pal = "Trunk=92,69,51;Foliage_A=18,82,43;Foliage_B=80,154,57;Accent=90,44,100",
	},
	["Buisson_lilas_01"] = {
		lot = "buissons_3",
		fam = "bush",
		tris = 201,
		avant = 1496,
		pal = "Trunk=105,87,69;Foliage_A=35,91,42;Foliage_B=88,143,61;Accent=176,130,206",
	},
	["Buisson_lilas_02"] = {
		lot = "buissons_3",
		fam = "bush",
		tris = 201,
		avant = 1496,
		pal = "Trunk=107,89,71;Foliage_A=37,93,44;Foliage_B=90,145,63;Accent=176,130,206",
	},
	["Buisson_lilas_03"] = {
		lot = "buissons_3",
		fam = "bush",
		tris = 201,
		avant = 1494,
		pal = "Trunk=117,99,81;Foliage_A=47,103,54;Foliage_B=100,155,73;Accent=176,130,206",
	},
	["BuissonC_myrtilles_01"] = {
		lot = "buissons_3",
		fam = "bush",
		tris = 176,
		avant = 1972,
		pal = "Trunk=128,72,58;Foliage_A=41,108,50;Foliage_B=101,168,65;Accent=58,80,176",
	},
	["BuissonC_myrtilles_02"] = {
		lot = "buissons_3",
		fam = "bush",
		tris = 176,
		avant = 1974,
		pal = "Trunk=122,70,56;Foliage_A=45,112,52;Foliage_B=107,172,69;Accent=168,215,117",
	},
	["BuissonC_myrtilles_03"] = {
		lot = "buissons_3",
		fam = "bush",
		tris = 176,
		avant = 1971,
		pal = "Trunk=120,66,54;Foliage_A=37,100,48;Foliage_B=95,160,63;Accent=46,52,130",
	},
	["Buisson_noisetier_01"] = {
		lot = "buissons_3",
		fam = "bush",
		tris = 201,
		avant = 1492,
		pal = "Trunk=104,78,54;Foliage_A=38,92,27;Foliage_B=94,144,43;Accent=206,190,110",
	},
	["Buisson_noisetier_02"] = {
		lot = "buissons_3",
		fam = "bush",
		tris = 201,
		avant = 1492,
		pal = "Trunk=118,92,68;Foliage_A=52,106,41;Foliage_B=108,158,57;Accent=206,190,110",
	},
	["Buisson_noisetier_03"] = {
		lot = "buissons_3",
		fam = "bush",
		tris = 201,
		avant = 1492,
		pal = "Trunk=116,90,66;Foliage_A=50,104,39;Foliage_B=106,156,55;Accent=206,190,110",
	},
	["BuissonC_rhododendron_01"] = {
		lot = "buissons_4",
		fam = "bush",
		tris = 176,
		avant = 1966,
		pal = "Trunk=92,68,56;Foliage_A=17,82,49;Foliage_B=50,126,65;Accent=206,66,156",
	},
	["BuissonC_rhododendron_02"] = {
		lot = "buissons_4",
		fam = "bush",
		tris = 176,
		avant = 1975,
		pal = "Trunk=96,72,58;Foliage_A=18,82,49;Foliage_B=56,132,69;Accent=246,224,232",
	},
	["BuissonC_rhododendron_03"] = {
		lot = "buissons_4",
		fam = "bush",
		tris = 176,
		avant = 1972,
		pal = "Trunk=92,67,56;Foliage_A=16,82,50;Foliage_B=46,120,61;Accent=206,36,64",
	},
	["Buisson_rosier_sauvage_01"] = {
		lot = "buissons_4",
		fam = "bush",
		tris = 200,
		avant = 1495,
		pal = "Trunk=113,73,61;Foliage_A=43,103,47;Foliage_B=92,153,63;Accent=238,130,170",
	},
	["Buisson_rosier_sauvage_02"] = {
		lot = "buissons_4",
		fam = "bush",
		tris = 200,
		avant = 1492,
		pal = "Trunk=118,78,66;Foliage_A=48,108,52;Foliage_B=97,158,68;Accent=238,130,170",
	},
	["Buisson_rosier_sauvage_03"] = {
		lot = "buissons_4",
		fam = "bush",
		tris = 200,
		avant = 1494,
		pal = "Trunk=105,65,53;Foliage_A=35,95,39;Foliage_B=84,145,55;Accent=238,130,170",
	},
	["BuissonC_the_01"] = {
		lot = "buissons_4",
		fam = "bush",
		tris = 176,
		avant = 1970,
		pal = "Trunk=96,74,56;Foliage_A=18,82,49;Foliage_B=59,126,59;Accent=240,118,150",
	},
	["BuissonC_the_02"] = {
		lot = "buissons_4",
		fam = "bush",
		tris = 176,
		avant = 1966,
		pal = "Trunk=100,78,58;Foliage_A=19,82,48;Foliage_B=63,130,61;Accent=248,242,238",
	},
	["BuissonC_the_03"] = {
		lot = "buissons_4",
		fam = "bush",
		tris = 176,
		avant = 1971,
		pal = "Trunk=104,82,60;Foliage_A=27,90,41;Foliage_B=85,150,53;Accent=250,246,236",
	},
	["BuissonC_troene_01"] = {
		lot = "buissons_4",
		fam = "bush",
		tris = 176,
		avant = 1974,
		pal = "Trunk=98,76,58;Foliage_A=27,90,41;Foliage_B=81,152,57;Accent=246,240,224",
	},
	["BuissonC_troene_02"] = {
		lot = "buissons_4",
		fam = "bush",
		tris = 176,
		avant = 1973,
		pal = "Trunk=92,72,56;Foliage_A=22,82,40;Foliage_B=69,140,54;Accent=40,36,64",
	},
	["BuissonC_troene_03"] = {
		lot = "buissons_4",
		fam = "bush",
		tris = 176,
		avant = 1974,
		pal = "Trunk=104,82,58;Foliage_A=68,120,35;Foliage_B=148,192,60;Accent=250,244,214",
	},
	["colonnade_ruinee"] = {
		lot = "reperes_1",
		fam = "repere",
		tris = 868,
		avant = 8904,
		pal = "Wall=150,142,126;Stone=182,172,152;Rock=112,102,90;Accent=96,140,60",
	},
	["arc_brise"] = {
		lot = "reperes_1",
		fam = "repere",
		tris = 252,
		avant = 6492,
		pal = "Wall=150,142,126;Stone=182,172,152;Rock=112,102,90;Accent=96,140,60",
	},
	["rempart_tour"] = {
		lot = "reperes_1",
		fam = "repere",
		tris = 320,
		avant = 5860,
		pal = "Wall=176,168,152;Stone=200,192,172;Rock=124,116,104;Trim=66,62,70;Roof=150,78,56;Wood=128,90,58;Accent=96,140,60",
	},
	["statue_sans_tete"] = {
		lot = "reperes_1",
		fam = "repere",
		tris = 364,
		avant = 1654,
		pal = "Wall=150,142,126;Stone=182,172,152;Rock=112,102,90;Accent=96,140,60;Trim=100,104,116",
	},
	["chariot_renverse"] = {
		lot = "reperes_1",
		fam = "repere",
		tris = 518,
		avant = 8174,
		pal = "Wood=128,92,60;Trim=100,104,114;Accent=168,52,44;Rock=112,102,90",
	},
	["cairn_tombe_epee"] = {
		lot = "reperes_1",
		fam = "repere",
		tris = 592,
		avant = 9433,
		pal = "Stone=158,152,142;Rock=100,98,94;Wall=128,124,116;Accent=96,140,60;Trim=150,158,172;Glow=104,214,196",
	},
	["dalles_empilees"] = {
		lot = "rochers_1",
		fam = "rock",
		tris = 63,
		avant = 3254,
		pal = "Rock=190,180,154;RockB=146,136,116;Moss=84,124,52",
	},
	["eboulis_gres"] = {
		lot = "rochers_1",
		fam = "rock",
		tris = 240,
		avant = 1285,
		pal = "Rock=210,152,92;RockB=164,108,64;Sand=218,194,142",
	},
	["eboulis_mousse"] = {
		lot = "rochers_1",
		fam = "rock",
		tris = 240,
		avant = 3029,
		pal = "Rock=190,180,154;RockB=146,136,116;Moss=84,124,52",
	},
	["eboulis_neige"] = {
		lot = "rochers_1",
		fam = "rock",
		tris = 240,
		avant = 2327,
		pal = "Rock=118,124,134;RockB=78,84,96;Snow=240,245,252",
	},
	["rocher_gros_a"] = {
		lot = "rochers_1",
		fam = "rock",
		tris = 184,
		avant = 1846,
		pal = "Rock=128,124,118;RockB=90,87,85;Moss=84,124,52",
	},
	["rocher_gros_b"] = {
		lot = "rochers_1",
		fam = "rock",
		tris = 184,
		avant = 1693,
		pal = "Rock=100,104,114;RockB=68,72,82;Snow=240,245,252",
	},
	["rocher_gros_c"] = {
		lot = "rochers_1",
		fam = "rock",
		tris = 184,
		avant = 1963,
		pal = "Rock=210,152,92;RockB=164,108,64;Sand=218,194,142",
	},
	["menhir_grave"] = {
		lot = "rochers_2",
		fam = "rock",
		tris = 62,
		avant = 2341,
		pal = "Rock=146,140,128;RockB=106,102,94;Moss=84,124,52",
	},
	["menhir_incline"] = {
		lot = "rochers_2",
		fam = "rock",
		tris = 102,
		avant = 2971,
		pal = "Rock=128,124,118;RockB=90,87,85;Moss=84,124,52",
	},
	["rocher_moyen_a"] = {
		lot = "rochers_2",
		fam = "rock",
		tris = 184,
		avant = 1756,
		pal = "Rock=128,124,118;RockB=90,87,85;Moss=84,124,52",
	},
	["rocher_moyen_b"] = {
		lot = "rochers_2",
		fam = "rock",
		tris = 184,
		avant = 1686,
		pal = "Rock=118,124,134;RockB=78,84,96;Snow=240,245,252",
	},
	["rocher_petit_a"] = {
		lot = "rochers_2",
		fam = "rock",
		tris = 100,
		avant = 1314,
		pal = "Rock=146,140,128;RockB=106,102,94",
	},
	["rocher_petit_b"] = {
		lot = "rochers_2",
		fam = "rock",
		tris = 100,
		avant = 1773,
		pal = "Rock=210,152,92;RockB=164,108,64;Sand=218,194,142",
	},
}

local IS = game:GetService("InsertService")
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local FOLDERS = { "Vegetation", "DecorNature" }
local TIME_BUDGET_S = 35 -- au-delà, on rend la main (Studio gelé sinon)
local SHADOW_MIN_SIZE = 14 -- studs : CastShadow seulement sur les grands volumes
local HEIGHT_ALERT = 0.25 -- écart de hauteur nouveau/ancien signalé au-delà de 25 %
local T0 = os.clock()
local M = Enum.Material

local ROLES = {
	"Foliage_A",
	"Foliage_B",
	"RockB",
	"Rock",
	"Moss",
	"Snow",
	"Sand",
	"Trunk",
	"Accent",
	"Stone",
	"Wall",
	"Trim",
	"Wood",
	"Roof",
	"Glow",
}
local MAT = {
	Trunk = M.Wood,
	Wood = M.Wood,
	Trim = M.SmoothPlastic,
	Foliage_A = M.Grass,
	Foliage_B = M.Grass,
	Moss = M.Grass,
	Rock = M.Slate,
	RockB = M.Slate,
	Stone = M.Slate,
	Wall = M.Concrete,
	Roof = M.Brick,
	Sand = M.Sand,
	Snow = M.Snow,
	Glow = M.Neon,
}

local world = workspace:FindFirstChild("World")
if not world then
	return "Workspace.World absent"
end

local function roleOf(name: string): string?
	for _, r in ROLES do
		if string.sub(name, 1, #r) == r then
			return r
		end
	end
	return nil
end

local function palette(s: string): { [string]: Color3 }
	local p = {}
	for role, r, g, b in string.gmatch(s, "([%w_]+)=(%d+),(%d+),(%d+)") do
		p[role] =
			Color3.fromRGB(tonumber(r) :: number, tonumber(g) :: number, tonumber(b) :: number)
	end
	return p
end

local function collides(fam: string, role: string): boolean
	if fam == "repere" then
		return role ~= "Glow"
	end
	if fam == "tree" or fam == "bush" then
		return role == "Trunk"
	end
	return role == "Rock" or role == "RockB"
end

-- boîte englobante alignée sur le monde (ne dépend pas de l'orientation du pivot)
local function aabb(model: Model): (Vector3, Vector3)
	local lo, hi =
		Vector3.new(math.huge, math.huge, math.huge),
		Vector3.new(-math.huge, -math.huge, -math.huge)
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			local h = p.Size / 2
			for _, sx in { -1, 1 } do
				for _, sy in { -1, 1 } do
					for _, sz in { -1, 1 } do
						local w =
							p.CFrame:PointToWorldSpace(Vector3.new(h.X * sx, h.Y * sy, h.Z * sz))
						lo = Vector3.new(
							math.min(lo.X, w.X),
							math.min(lo.Y, w.Y),
							math.min(lo.Z, w.Z)
						)
						hi = Vector3.new(
							math.max(hi.X, w.X),
							math.max(hi.Y, w.Y),
							math.max(hi.Z, w.Z)
						)
					end
				end
			end
		end
	end
	return lo, hi
end

local function ensureFolder(parent: Instance, name: string): Folder
	local f = parent:FindFirstChild(name)
	if not f then
		f = Instance.new("Folder")
		f.Name = name
		f.Parent = parent
	end
	return f :: Folder
end

local templates = RS:FindFirstChild("NaturePremium") :: Folder? -- créé seulement par ACTION = "installer"
local report: { string } = {}

-- ---------------------------------------------------------------------------------------------- gabarits
local function buildTemplate(src: Instance, nom: string, info)
	local m = Instance.new("Model")
	m.Name = nom
	local pal = palette(info.pal)
	for _, d in src:GetDescendants() do
		if d:IsA("MeshPart") then
			d.Parent = m
		end
	end
	for _, c in m:GetChildren() do
		if not c:IsA("BasePart") then
			c:Destroy()
		end
	end
	for _, p in m:GetChildren() do
		local part = p :: MeshPart
		local role = roleOf(part.Name) or "Rock"
		local col = pal[role]
		if not col then
			report[#report + 1] = "sans couleur : " .. nom .. "/" .. part.Name
			col = Color3.fromRGB(200, 0, 200)
		end
		part.Color = col
		part.Material = MAT[role] or M.SmoothPlastic
		if role == "Accent" and info.fam ~= "tree" and info.fam ~= "repere" then
			part.Material = M.SmoothPlastic
		end
		if role == "Accent" and info.fam == "tree" then
			part.Material = M.Grass
		end
		part.Anchored = true
		part.CanTouch = false
		local c = collides(info.fam, role)
		part.CanCollide = c
		part.CanQuery = c
		if c then
			part.CollisionFidelity = Enum.CollisionFidelity.Box
		end
		part.RenderFidelity = Enum.RenderFidelity.Automatic
		part.CastShadow = part.Size.Magnitude >= SHADOW_MIN_SIZE
		part.TextureID = ""
		part:SetAttribute("Role", role)
		part.Name = role
	end
	local cf, size = m:GetBoundingBox()
	m.WorldPivot = CFrame.new(cf.Position.X, cf.Position.Y - size.Y / 2, cf.Position.Z) -- pivot au sol, au centre
	m:SetAttribute("Taille", size)
	m:SetAttribute("TrisPremium", info.tris)
	m:SetAttribute("Domaine", "nature_premium")
	local old = (templates :: Folder):FindFirstChild(nom)
	if old then
		old:Destroy()
	end
	m.Parent = templates
end

local function ensureTemplates(): (number, { string })
	local made, missingLots = 0, {}
	local byLot: { [string]: { string } } = {}
	for nom, info in DATA do
		if not (templates :: Folder):FindFirstChild(nom) then
			byLot[info.lot] = byLot[info.lot] or {}
			table.insert(byLot[info.lot], nom)
		end
	end
	for lot, noms in byLot do
		local container: Instance? = SS:FindFirstChild("NaturePremium_" .. lot)
		local loaded = false
		if not container and LOT_IDS[lot] then
			local ok, res = pcall(IS.LoadAsset, IS, LOT_IDS[lot])
			if ok then
				container = res
				loaded = true
			else
				report[#report + 1] = "LoadAsset échoué : " .. lot
			end
		end
		if not container then
			table.insert(missingLots, lot)
			continue
		end
		local nodes: { [string]: Instance } = {}
		for _, d in container:GetDescendants() do
			if string.sub(d.Name, 1, 6) == "Carte_" and (d:IsA("Model") or d:IsA("Folder")) then
				nodes[string.sub(d.Name, 7)] = d
			end
		end
		for _, nom in noms do
			if os.clock() - T0 > TIME_BUDGET_S then
				break
			end
			local node = nodes[nom]
			if node then
				buildTemplate(node, nom, DATA[nom])
				made += 1
			else
				report[#report + 1] = "absent du lot " .. lot .. " : " .. nom
			end
		end
		if loaded then
			container:Destroy()
		end
	end
	return made, missingLots
end

-- ---------------------------------------------------------------------------------------------- modèles du monde
local function targets(): { Model }
	local list = {}
	for _, fname in FOLDERS do
		local f = world:FindFirstChild(fname)
		if f then
			for _, o in f:GetChildren() do
				if o:IsA("Model") and DATA[o.Name] then
					table.insert(list, o)
				end
			end
		end
	end
	return list
end

local function etat(): string
	local n, done, pending, avant, apres, noTpl = 0, 0, 0, 0, 0, 0
	for _, o in targets() do
		n += 1
		local info = DATA[o.Name]
		if o:GetAttribute("NaturePremium") then
			done += 1
			apres += info.tris
		else
			pending += 1
			avant += info.avant
			apres += info.tris
			if not (templates and templates:FindFirstChild(o.Name)) then
				noTpl += 1
			end
		end
	end
	local tpl = templates and #templates:GetChildren() or 0
	return string.format(
		"ÉTAT : %d modèles concernés, %d déjà premium, %d à remplacer (%d sans gabarit prêt) ; gabarits prêts %d/%d ; triangles des modèles à remplacer : avant %d, après %d",
		n,
		done,
		pending,
		noTpl,
		tpl,
		(function()
			local c = 0
			for _ in DATA do
				c += 1
			end
			return c
		end)(),
		avant,
		apres
	)
end

local function installer(): string
	templates = ensureFolder(RS, "NaturePremium")
	local made, missing = ensureTemplates()
	local archiveRoot = ensureFolder(SS, "AnciensModeles")
	local arch = ensureFolder(archiveRoot, "nature_premium")
	local slot = (arch:GetAttribute("NextSlot") :: number?) or 1
	local replaced, skipped, alerts, maxDy, triOld, triNew = 0, 0, 0, 0, 0, 0
	local paused = false
	for _, old in targets() do
		if old:GetAttribute("NaturePremium") then
			continue
		end
		local tpl = (templates :: Folder):FindFirstChild(old.Name)
		if not tpl then
			skipped += 1
			continue
		end
		if os.clock() - T0 > TIME_BUDGET_S then
			paused = true
			break
		end
		local info = DATA[old.Name]
		local parent = old.Parent :: Instance
		local oLo, oHi = aabb(old)
		local new = (tpl :: Model):Clone()
		new:ScaleTo(old:GetScale())
		new:PivotTo(old:GetPivot())
		-- recalage sur l'ancien emprise (sol et centre), au cas où les pivots diffèrent
		local nLo, nHi = aabb(new)
		local shift = Vector3.new(
			(oLo.X + oHi.X - nLo.X - nHi.X) / 2,
			oLo.Y - nLo.Y,
			(oLo.Z + oHi.Z - nLo.Z - nHi.Z) / 2
		)
		if shift.Magnitude > 0.05 then
			new:PivotTo(new:GetPivot() + shift)
		end
		-- l'ancien pivot n'est pas au centre de la géométrie (il vient de la grille des lots GLB) : on le reprend tel quel,
		-- pour que OrigCF et les scripts de placement (09_nature_carte) se comportent comme avant ; la géométrie ne bouge pas.
		new.WorldPivot = old:GetPivot()
		maxDy = math.max(maxDy, math.abs(shift.Y))
		local oldNames: { [string]: string } = {}
		for _, p in old:GetDescendants() do
			if p:IsA("BasePart") then
				local r = (p:GetAttribute("Role") :: string?) or roleOf(p.Name)
				if r and not oldNames[r] then
					oldNames[r] = p.Name
				end
			end
		end
		for _, p in new:GetDescendants() do
			if p:IsA("BasePart") then
				local r = p:GetAttribute("Role") :: string?
				if r and oldNames[r] then
					p.Name = oldNames[r]
				end
			end
		end
		for k, v in old:GetAttributes() do
			new:SetAttribute(k, v)
		end
		local ho, hn = old:GetExtentsSize().Y, new:GetExtentsSize().Y
		if ho > 0 and math.abs(hn - ho) / ho > HEIGHT_ALERT then
			alerts += 1
			report[#report + 1] = string.format("hauteur %s : %.1f -> %.1f", old.Name, ho, hn)
		end
		new:SetAttribute("NaturePremium", true)
		new:SetAttribute("SlotId", slot)
		new:SetAttribute("TrisAvant", info.avant)
		new:SetAttribute("TrisApres", info.tris)
		old:SetAttribute("SlotId", slot)
		old:SetAttribute("ParentPath", parent:GetFullName())
		slot += 1
		local sub = ensureFolder(arch, parent.Name)
		new.Parent = parent
		old.Parent = sub
		replaced += 1
		triOld += info.avant
		triNew += info.tris
		if replaced % 25 == 0 then
			task.wait()
		end
	end
	arch:SetAttribute("NextSlot", slot)
	local msg = string.format(
		"%s : gabarits construits %d, modèles remplacés %d (triangles %d -> %d), sans gabarit %d, alertes hauteur %d, recalage sol max %.2f stud",
		paused and "pause (relancer)" or "terminé",
		made,
		replaced,
		triOld,
		triNew,
		skipped,
		alerts,
		maxDy
	)
	if #missing > 0 then
		msg ..= " ; lots absents (envoyer ou importer le GLB) : " .. table.concat(missing, ", ")
	end
	return msg
end

local function annuler(): string
	local arch = SS:FindFirstChild("AnciensModeles")
		and SS.AnciensModeles:FindFirstChild("nature_premium")
	if not arch then
		return "rien à annuler (archive absente)"
	end
	local bySlot: { [number]: Model } = {}
	for _, sub in arch:GetChildren() do
		for _, o in sub:GetChildren() do
			local id = o:GetAttribute("SlotId") :: number?
			if id and o:IsA("Model") then
				bySlot[id] = o
			end
		end
	end
	local back, n = 0, 0
	for _, fname in FOLDERS do
		local f = world:FindFirstChild(fname)
		if not f then
			continue
		end
		for _, m in f:GetChildren() do
			if m:IsA("Model") and m:GetAttribute("NaturePremium") then
				local id = m:GetAttribute("SlotId") :: number?
				local o = id and bySlot[id]
				if o then
					o:SetAttribute("SlotId", nil)
					o:SetAttribute("ParentPath", nil)
					o.Parent = m.Parent
					m:Destroy()
					back += 1
					n += 1
					if n % 25 == 0 then
						task.wait()
					end
				end
			end
		end
	end
	return string.format(
		"annulé : %d anciens modèles remis en place (reste dans l'archive : %d)",
		back,
		(function()
			local c = 0
			for _, s in arch:GetChildren() do
				c += #s:GetChildren()
			end
			return c
		end)()
	)
end

local result
if ACTION == "installer" then
	result = installer()
elseif ACTION == "annuler" then
	result = annuler()
else
	result = etat()
end
if #report > 0 then
	result ..= "\n" .. table.concat(report, "\n", 1, math.min(#report, 30))
end
return result
