-- Installateur « mobilier premium » (agent mobilier_premium) : PosteForge, PosteAtelier, Etal, gisements Recolte_*,
-- NavireDesPasseurs et lanternes de ville (LanterneCarte). À lancer en Edit via execute_luau. Jamais de Play, jamais de sauvegarde.
--
-- Trois modes (variable MODE) :
--   "dry"     MESURE SEULEMENT : liste les cibles, vérifie l'ajustement des gabarits s'ils sont disponibles, ne modifie rien
--             (aucun objet créé, aucun déplacement). C'est le mode par défaut.
--   "install" remplace chaque cible : l'ancien modèle est rangé dans ServerStorage.AnciensModeles.mobilier_premium,
--             le nouveau reprend nom, position, orientation, attributs, étiquettes (CollectionService), lumières, Fire,
--             ProximityPrompt et PrimaryPart (Harvest) de l'ancien. Idempotent : une cible déjà remplacée est ignorée.
--   "revert"  détruit les nouveaux modèles et remet les anciens à leur place d'origine.
-- ONLY limite aux familles listées (staged install) : forge, atelier, etal, gisement, navire, lanterne.
--
-- Gabarits : ServerStorage._MobilierPremium (créé au premier install), rempli depuis LOT_IDS (identifiants des GLB envoyés par le pilote :
-- art/export/premium/mobilier_premium/lot_*.glb) ou, à défaut, déjà présent dans ce dossier.
-- Les données entre BEGIN DATA / END DATA sont régénérées par `python art/blender/premium/embed_data.py` (manifeste du Blender).
-- Réglages passés par `shared.MP_OPTS` (table) pour relancer sans recoller tout le code : MODE, ONLY, LIMIT (cibles par famille).
-- selene: allow(global_usage)
local OPTS: any = shared.MP_OPTS or {}
local MODE: string = OPTS.MODE or "dry"
local ONLY: { [string]: boolean } = OPTS.ONLY or {} -- ex. { forge = true, gisement = true } ; vide = tout
local LIMIT: number = OPTS.LIMIT or math.huge -- nombre de cibles par famille (essai sur un seul modèle : 1)
-- Identifiants des GLB envoyés et approuvés (22 décembre) ; lot_navire contient le navire ET les lanternes.
local LOT_IDS: { [string]: number } = {
	lot_postes = 91597117805053,
	lot_etals = 89502634189056,
	lot_gisements = 71837235860290,
	lot_navire = 138680443724899,
}
-- Échelle posée à l'installation (Model:ScaleTo) : le navire de 58 studs gênait le ponton ; 0,68 le ramène à 40 studs de coque.
local SCALE: { [string]: number } = { navire_passeurs = 0.68 }
local SHIP_SHIFT_X = 3 -- poupe à x = -586, juste après le bout du ponton (-590)

local Workspace = game:GetService("Workspace")
local ServerStorage = game:GetService("ServerStorage")
local InsertService = game:GetService("InsertService")
local CollectionService = game:GetService("CollectionService")

-- stylua: ignore start
-- BEGIN DATA
local DATA: { [string]: any } = {
	etal_a = { lot = "lot_etals", tris = 936, pieces = { Counter = { c = {0, 0, 1.71}, rgb = {160, 112, 68}, tris = 60 }, Wood = { c = {0.525, 0.8, 4.745}, rgb = {100, 70, 44}, tris = 192 }, Roof = { c = {-0.8, 0.583, 8.038}, rgb = {150, 70, 56}, tris = 60 }, Wall = { c = {0.8, 0.583, 8.038}, rgb = {228, 216, 188}, tris = 60 }, Glass = { c = {0.31, 1.159, 4.71}, rgb = {80, 160, 210}, tris = 300 }, Glass2 = { c = {1.29, -0.832, 5.11}, rgb = {206, 84, 112}, tris = 246 }, Blade = { c = {-0.3, -1.7, 6.55}, rgb = {110, 150, 84}, tris = 18 } }, colliders = {  } },
	etal_b = { lot = "lot_etals", tris = 1034, pieces = { Counter = { c = {0, 0, 1.71}, rgb = {160, 112, 68}, tris = 60 }, Wood = { c = {-0.735, 0.8, 4.745}, rgb = {100, 70, 44}, tris = 236 }, Roof = { c = {-0.8, 0.583, 8.038}, rgb = {150, 70, 56}, tris = 60 }, Wall = { c = {0.8, 0.583, 8.038}, rgb = {228, 216, 188}, tris = 60 }, Glass2 = { c = {-0.023, 1.317, 5.16}, rgb = {206, 84, 112}, tris = 288 }, Glass = { c = {0.852, 0.557, 5.16}, rgb = {80, 160, 210}, tris = 300 }, Blade = { c = {-1.513, -0.437, 4.413}, rgb = {110, 150, 84}, tris = 30 } }, colliders = {  } },
	gisement_bois_a = { lot = "lot_gisements", tris = 478, pieces = { Wood = { c = {1.324, -0.025, 1.766}, rgb = {126, 108, 90}, tris = 146 }, Wood2 = { c = {1.27, -2.316, 2.349}, rgb = {176, 142, 100}, tris = 96 }, Trim = { c = {4.5, -1.8, 1.95}, rgb = {86, 92, 106}, tris = 12 }, Cut = { c = {1.297, -0.045, 1.783}, rgb = {238, 218, 172}, tris = 224 } }, colliders = {  } },
	gisement_bois_b = { lot = "lot_gisements", tris = 570, pieces = { Wood = { c = {1.339, -1.722, 1.766}, rgb = {126, 108, 90}, tris = 170 }, Trim = { c = {1.137, -1.385, 2.635}, rgb = {86, 92, 106}, tris = 24 }, Wood2 = { c = {1.286, -4.069, 2.325}, rgb = {176, 142, 100}, tris = 110 }, Cut = { c = {1.281, -1.708, 1.781}, rgb = {238, 218, 172}, tris = 266 } }, colliders = {  } },
	gisement_bois_c = { lot = "lot_gisements", tris = 378, pieces = { Wood = { c = {-1.637, 0.015, 1.766}, rgb = {126, 108, 90}, tris = 98 }, Wood2 = { c = {-1.693, -2.909, 2.114}, rgb = {176, 142, 100}, tris = 104 }, Trim = { c = {-4.3, -1.6, 1.95}, rgb = {86, 92, 106}, tris = 12 }, Cut = { c = {-1.586, -0.678, 1.783}, rgb = {238, 218, 172}, tris = 164 } }, colliders = {  } },
	gisement_herbe_a = { lot = "lot_gisements", tris = 388, pieces = { Earth = { c = {0.05, -0.006, 0.325}, rgb = {94, 104, 66}, tris = 28 }, Blade = { c = {-0.008, -0.134, 2.272}, rgb = {146, 184, 128}, tris = 160 }, Bud = { c = {0.125, 0.086, 4.721}, rgb = {196, 120, 190}, tris = 140 }, Blade2 = { c = {0.17, -0.064, 1.807}, rgb = {206, 226, 164}, tris = 60 } }, colliders = {  } },
	gisement_herbe_b = { lot = "lot_gisements", tris = 418, pieces = { Earth = { c = {0.05, -0.006, 0.325}, rgb = {94, 104, 66}, tris = 28 }, Blade = { c = {0.038, 0.044, 2.285}, rgb = {146, 184, 128}, tris = 180 }, Bud = { c = {0.07, 0.234, 4.826}, rgb = {196, 120, 190}, tris = 140 }, Blade2 = { c = {-0.448, 0.186, 1.755}, rgb = {206, 226, 164}, tris = 70 } }, colliders = {  } },
	gisement_herbe_c = { lot = "lot_gisements", tris = 328, pieces = { Earth = { c = {0.05, -0.006, 0.325}, rgb = {94, 104, 66}, tris = 28 }, Blade = { c = {0.322, 0.106, 2.356}, rgb = {146, 184, 128}, tris = 138 }, Bud = { c = {0.48, 0.448, 5.154}, rgb = {196, 120, 190}, tris = 112 }, Blade2 = { c = {0.111, 0.144, 1.946}, rgb = {206, 226, 164}, tris = 50 } }, colliders = {  } },
	gisement_minerai_a = { lot = "lot_gisements", tris = 228, pieces = { Stone = { c = {-0.02, -0.543, 1.703}, rgb = {106, 114, 132}, tris = 48 }, Stone2 = { c = {-0.156, -0.136, 3.497}, rgb = {160, 168, 184}, tris = 12 }, Ore = { c = {-0.219, -1.228, 2.243}, rgb = {160, 70, 48}, tris = 120 }, Ore2 = { c = {0.088, -1.366, 3.246}, rgb = {214, 130, 88}, tris = 48 } }, colliders = {  } },
	gisement_minerai_b = { lot = "lot_gisements", tris = 246, pieces = { Stone = { c = {0.589, -0.2, 1.79}, rgb = {106, 114, 132}, tris = 48 }, Stone2 = { c = {-0.042, 0.061, 3.445}, rgb = {160, 168, 184}, tris = 12 }, Ore = { c = {0.053, -1.117, 2.547}, rgb = {160, 70, 48}, tris = 120 }, Ore2 = { c = {-0.411, -0.953, 3.151}, rgb = {214, 130, 88}, tris = 66 } }, colliders = {  } },
	gisement_minerai_c = { lot = "lot_gisements", tris = 210, pieces = { Stone = { c = {-0.075, -0.248, 1.834}, rgb = {106, 114, 132}, tris = 48 }, Stone2 = { c = {-0.046, 0.165, 3.48}, rgb = {160, 168, 184}, tris = 12 }, Ore = { c = {-0.084, -1.334, 2.475}, rgb = {160, 70, 48}, tris = 102 }, Ore2 = { c = {0.264, -1.093, 3.155}, rgb = {214, 130, 88}, tris = 48 } }, colliders = {  } },
	abreuvoir_a = { lot = "lot_mob_eau", tris = 96, pieces = { Wood = { c = {0, 0, 1.631}, rgb = {122, 88, 56}, tris = 60 }, Wood2 = { c = {0, 0, 0.6}, rgb = {150, 112, 74}, tris = 24 }, Water = { c = {0, 0, 2}, rgb = {96, 160, 210}, tris = 12 } }, colliders = {  } },
	abreuvoir_b = { lot = "lot_mob_eau", tris = 96, pieces = { Stone = { c = {0.65, 0, 1.225}, rgb = {150, 144, 134}, tris = 36 }, Water = { c = {0, 0, 2.43}, rgb = {96, 160, 210}, tris = 12 }, Trim = { c = {3.879, 0, 4.141}, rgb = {64, 68, 80}, tris = 48 } }, colliders = {  } },
	abreuvoir_c = { lot = "lot_mob_eau", tris = 84, pieces = { Wood2 = { c = {0.05, 0, 1}, rgb = {150, 112, 74}, tris = 24 }, Water = { c = {0, 0, 1.98}, rgb = {96, 160, 210}, tris = 12 }, Hay = { c = {-0.4, 4.3, 0.7}, rgb = {214, 190, 112}, tris = 12 }, Wood = { c = {1, 0.2, 0.4}, rgb = {122, 88, 56}, tris = 36 } }, colliders = {  } },
	fontaine_a = { lot = "lot_mob_eau", tris = 348, pieces = { Stone = { c = {0, 0, 1}, rgb = {150, 146, 138}, tris = 92 }, Water = { c = {0, 0, 4.74}, rgb = {96, 160, 210}, tris = 100 }, Stone2 = { c = {0, 0, 3.15}, rgb = {190, 186, 176}, tris = 134 }, Bronze = { c = {0, 0, 8.1}, rgb = {112, 150, 130}, tris = 22 } }, colliders = {  } },
	fontaine_b = { lot = "lot_mob_eau", tris = 118, pieces = { Stone = { c = {0, 0, 3}, rgb = {150, 146, 138}, tris = 24 }, Stone2 = { c = {0, -0.225, 3.25}, rgb = {190, 186, 176}, tris = 48 }, Trim = { c = {0, 0.7, 4}, rgb = {70, 74, 86}, tris = 22 }, Water = { c = {0, -0.9, 2.7}, rgb = {96, 160, 210}, tris = 24 } }, colliders = {  } },
	fontaine_c = { lot = "lot_mob_eau", tris = 266, pieces = { Stone = { c = {0, 0, 3.25}, rgb = {150, 146, 138}, tris = 106 }, Water = { c = {0, 0, 2.68}, rgb = {96, 160, 210}, tris = 76 }, Stone2 = { c = {0, 0, 3.25}, rgb = {190, 186, 176}, tris = 36 }, Trim = { c = {0, 0, 3.9}, rgb = {70, 74, 86}, tris = 48 } }, colliders = {  } },
	lavoir_a = { lot = "lot_mob_eau", tris = 168, pieces = { Stone = { c = {0, 0, 0.9}, rgb = {152, 146, 136}, tris = 12 }, Stone2 = { c = {0, -0.202, 1.663}, rgb = {190, 184, 172}, tris = 36 }, Water = { c = {0, 0, 1.92}, rgb = {96, 160, 210}, tris = 12 }, Wood = { c = {0, 0, 4.125}, rgb = {120, 84, 52}, tris = 72 }, Roof = { c = {0, 0, 7.065}, rgb = {188, 188, 188}, tris = 36 } }, colliders = {  } },
	lavoir_b = { lot = "lot_mob_eau", tris = 216, pieces = { Stone = { c = {0, 0.475, 2.2}, rgb = {152, 146, 136}, tris = 24 }, Stone2 = { c = {0, -0.193, 2.633}, rgb = {190, 184, 172}, tris = 72 }, Water = { c = {0, 0, 1.78}, rgb = {96, 160, 210}, tris = 12 }, Wood = { c = {1.15, 0.3, 1.65}, rgb = {120, 84, 52}, tris = 96 }, Trim = { c = {5.8, 1, 1.25}, rgb = {64, 68, 80}, tris = 12 } }, colliders = {  } },
	lavoir_c = { lot = "lot_mob_eau", tris = 144, pieces = { Stone = { c = {0, 0.425, 3.4}, rgb = {152, 146, 136}, tris = 24 }, Stone2 = { c = {0, 0.067, 4.101}, rgb = {190, 184, 172}, tris = 48 }, Water = { c = {0, -0.2, 1.72}, rgb = {96, 160, 210}, tris = 12 }, Wood = { c = {0, -2.2, 3.7}, rgb = {120, 84, 52}, tris = 48 }, Roof = { c = {0, 0.2, 6.55}, rgb = {188, 188, 188}, tris = 12 } }, colliders = {  } },
	puits_a = { lot = "lot_mob_eau", tris = 324, pieces = { Stone = { c = {0, 0, 1.25}, rgb = {150, 144, 134}, tris = 76 }, Water = { c = {0, 0, 0.97}, rgb = {70, 110, 150}, tris = 36 }, Stone2 = { c = {0, 0, 2.6}, rgb = {188, 182, 170}, tris = 80 }, Wood = { c = {0.201, 0, 3.875}, rgb = {122, 86, 54}, tris = 72 }, Roof = { c = {0, 0, 6.462}, rgb = {188, 188, 188}, tris = 36 }, Trim = { c = {0, 0, 3.475}, rgb = {62, 66, 78}, tris = 24 } }, colliders = {  } },
	puits_b = { lot = "lot_mob_eau", tris = 318, pieces = { Stone = { c = {0, 0, 1.25}, rgb = {150, 144, 134}, tris = 76 }, Water = { c = {0, 0, 0.97}, rgb = {70, 110, 150}, tris = 36 }, Stone2 = { c = {0, 0, 2.6}, rgb = {188, 182, 170}, tris = 80 }, Trim = { c = {0, 0, 4.605}, rgb = {62, 66, 78}, tris = 72 }, Roof = { c = {0, 0, 7.05}, rgb = {188, 188, 188}, tris = 14 }, Brass = { c = {0.013, 0, 7.95}, rgb = {200, 160, 70}, tris = 16 }, Wood = { c = {1.932, 1.6, 2.9}, rgb = {122, 86, 54}, tris = 24 } }, colliders = {  } },
	puits_c = { lot = "lot_mob_eau", tris = 288, pieces = { Stone = { c = {-1.126, 0, 2.7}, rgb = {150, 144, 134}, tris = 88 }, Water = { c = {0, 0, 0.97}, rgb = {70, 110, 150}, tris = 36 }, Stone2 = { c = {0.689, 0, 1.375}, rgb = {188, 182, 170}, tris = 92 }, Wood = { c = {0.598, 0, 3.796}, rgb = {122, 86, 54}, tris = 48 }, Trim = { c = {0.3, 0, 5.15}, rgb = {62, 66, 78}, tris = 24 } }, colliders = {  } },
	cloture_a = { lot = "lot_mob_jardin", tris = 264, pieces = { Paint = { c = {0, 0, 1.7}, rgb = {222, 222, 222}, tris = 216 }, Wood = { c = {0, 0.2, 1.55}, rgb = {150, 110, 70}, tris = 24 }, Wood2 = { c = {0, 0.1, 1.8}, rgb = {124, 90, 58}, tris = 24 } }, colliders = {  } },
	cloture_b = { lot = "lot_mob_jardin", tris = 84, pieces = { Wood2 = { c = {0, 0, 2}, rgb = {124, 90, 58}, tris = 36 }, Wood = { c = {0.029, 0, 2.085}, rgb = {150, 110, 70}, tris = 48 } }, colliders = {  } },
	cloture_c = { lot = "lot_mob_jardin", tris = 244, pieces = { Stone = { c = {0, 0, 3.1}, rgb = {156, 150, 140}, tris = 76 }, Trim = { c = {0, 0, 3.6}, rgb = {54, 58, 70}, tris = 168 } }, colliders = {  } },
	etendoir_a = { lot = "lot_mob_jardin", tris = 168, pieces = { Wood = { c = {0, 0, 3.4}, rgb = {130, 92, 58}, tris = 24 }, Rope = { c = {0, 0, 6.5}, rgb = {196, 168, 120}, tris = 12 }, Cloth = { c = {-0.052, 0.052, 4.6}, rgb = {224, 224, 224}, tris = 132 } }, colliders = {  } },
	etendoir_b = { lot = "lot_mob_jardin", tris = 196, pieces = { Wood = { c = {0, 0, 3.056}, rgb = {130, 92, 58}, tris = 108 }, Cloth = { c = {0.2, -0.068, 4.5}, rgb = {224, 224, 224}, tris = 88 } }, colliders = {  } },
	etendoir_c = { lot = "lot_mob_jardin", tris = 324, pieces = { Wood = { c = {0, 0, 3.3}, rgb = {130, 92, 58}, tris = 36 }, Rope = { c = {0, 0, 5.2}, rgb = {196, 168, 120}, tris = 24 }, Cloth = { c = {0.001, 0.052, 4.1}, rgb = {224, 224, 224}, tris = 264 } }, colliders = {  } },
	pots_fleurs_a = { lot = "lot_mob_jardin", tris = 312, pieces = { Terra = { c = {0, 0, 1.1}, rgb = {178, 98, 70}, tris = 92 }, Leaf = { c = {0.035, -0.004, 3.202}, rgb = {84, 134, 70}, tris = 100 }, Petal = { c = {0.093, 0, 4.229}, rgb = {230, 230, 230}, tris = 120 } }, colliders = {  } },
	pots_fleurs_b = { lot = "lot_mob_jardin", tris = 288, pieces = { Wood = { c = {0, 0, 0.7}, rgb = {130, 92, 58}, tris = 12 }, Trim = { c = {0, -0.62, 0.725}, rgb = {58, 60, 70}, tris = 24 }, Leaf = { c = {0.004, 0.01, 1.888}, rgb = {84, 134, 70}, tris = 112 }, Petal = { c = {0, 0.018, 2.675}, rgb = {230, 230, 230}, tris = 140 } }, colliders = {  } },
	pots_fleurs_c = { lot = "lot_mob_jardin", tris = 486, pieces = { Stone = { c = {0, 0, 0.6}, rgb = {150, 144, 134}, tris = 12 }, Terra = { c = {0.037, 0, 1.9}, rgb = {178, 98, 70}, tris = 114 }, Leaf = { c = {0.016, -0.001, 2.903}, rgb = {84, 134, 70}, tris = 180 }, Petal = { c = {0.19, 0.15, 3.773}, rgb = {230, 230, 230}, tris = 180 } }, colliders = {  } },
	banc_a = { lot = "lot_mob_rue", tris = 120, pieces = { Wood = { c = {0, 0.246, 1.579}, rgb = {142, 100, 62}, tris = 60 }, Paint = { c = {0, 0.247, 2.776}, rgb = {222, 222, 222}, tris = 60 } }, colliders = {  } },
	banc_b = { lot = "lot_mob_rue", tris = 80, pieces = { Stone = { c = {0, 0, 1.05}, rgb = {154, 148, 138}, tris = 68 }, Wood = { c = {0, -0.2, 2.2}, rgb = {142, 100, 62}, tris = 12 } }, colliders = {  } },
	banc_c = { lot = "lot_mob_rue", tris = 192, pieces = { Trim = { c = {0, 0.218, 1.764}, rgb = {56, 60, 72}, tris = 120 }, Paint = { c = {0, 0.137, 2.726}, rgb = {222, 222, 222}, tris = 72 } }, colliders = {  } },
	enseigne_a = { lot = "lot_mob_rue", tris = 248, pieces = { Trim = { c = {0, -1.525, 5.2}, rgb = {56, 58, 68}, tris = 36 }, Wood = { c = {0, -1.87, 4.141}, rgb = {110, 76, 48}, tris = 48 }, Paint = { c = {0.25, -2.2, 3.7}, rgb = {222, 222, 222}, tris = 56 }, Brass = { c = {0.25, -1.94, 3.475}, rgb = {214, 172, 72}, tris = 108 } }, colliders = {  } },
	enseigne_b = { lot = "lot_mob_rue", tris = 164, pieces = { Trim = { c = {0, -1.525, 5.2}, rgb = {56, 58, 68}, tris = 36 }, Wood = { c = {0, -1.87, 4.141}, rgb = {110, 76, 48}, tris = 48 }, Paint = { c = {0, -2.2, 3.7}, rgb = {222, 222, 222}, tris = 12 }, Terra = { c = {0.252, -2.197, 3.5}, rgb = {178, 98, 70}, tris = 32 }, Brass = { c = {0.52, -2.2, 3.75}, rgb = {214, 172, 72}, tris = 36 } }, colliders = {  } },
	enseigne_c = { lot = "lot_mob_rue", tris = 168, pieces = { Trim = { c = {0, -1.525, 5.2}, rgb = {56, 58, 68}, tris = 36 }, Wood = { c = {0, -1.87, 4.141}, rgb = {110, 76, 48}, tris = 48 }, Paint = { c = {0, -2.2, 3.7}, rgb = {222, 222, 222}, tris = 12 }, Terra = { c = {0.25, -2.2, 3.5}, rgb = {178, 98, 70}, tris = 60 }, Brass = { c = {0.25, -2.2, 4.55}, rgb = {214, 172, 72}, tris = 12 } }, colliders = {  } },
	kiosque_a = { lot = "lot_mob_rue", tris = 332, pieces = { Stone = { c = {0, -1.324, 0.65}, rgb = {168, 162, 150}, tris = 80 }, Stone2 = { c = {0, 0, 1.75}, rgb = {196, 190, 178}, tris = 24 }, Wood = { c = {0, 0, 5.1}, rgb = {236, 232, 220}, tris = 96 }, Paint = { c = {0, 0, 2.9}, rgb = {222, 222, 222}, tris = 84 }, Roof = { c = {0, 0, 10.2}, rgb = {188, 188, 188}, tris = 30 }, Brass = { c = {0.038, 0, 12.85}, rgb = {214, 172, 72}, tris = 18 } }, colliders = {  } },
	kiosque_b = { lot = "lot_mob_rue", tris = 168, pieces = { Stone = { c = {0, 0, 0.8}, rgb = {168, 162, 150}, tris = 12 }, Wood = { c = {0, 0, 5}, rgb = {236, 232, 220}, tris = 48 }, Paint = { c = {0, 0, 5.85}, rgb = {222, 222, 222}, tris = 84 }, Roof = { c = {0, 0, 10.45}, rgb = {188, 188, 188}, tris = 6 }, Brass = { c = {0.029, 0, 13.05}, rgb = {214, 172, 72}, tris = 18 } }, colliders = {  } },
	kiosque_c = { lot = "lot_mob_rue", tris = 338, pieces = { Stone = { c = {0, 0, 0.6}, rgb = {168, 162, 150}, tris = 56 }, Trim = { c = {0, 0, 5.944}, rgb = {60, 64, 76}, tris = 216 }, Roof = { c = {0, 0, 9.7}, rgb = {188, 188, 188}, tris = 32 }, Brass = { c = {0, 0, 12}, rgb = {214, 172, 72}, tris = 34 } }, colliders = {  } },
	panneau_quete_a = { lot = "lot_mob_rue", tris = 144, pieces = { Wood = { c = {0, 0, 3.6}, rgb = {118, 82, 52}, tris = 36 }, Paint = { c = {0, -0.1, 4.2}, rgb = {222, 222, 222}, tris = 12 }, Roof = { c = {0, 0, 6.9}, rgb = {188, 188, 188}, tris = 24 }, Paper = { c = {0.02, -0.3, 4.168}, rgb = {236, 228, 204}, tris = 72 } }, colliders = {  } },
	panneau_quete_b = { lot = "lot_mob_rue", tris = 132, pieces = { Wood = { c = {0, 0, 3.1}, rgb = {118, 82, 52}, tris = 36 }, Paint = { c = {0, 0, 4.2}, rgb = {222, 222, 222}, tris = 12 }, Paper = { c = {0.009, 0, 3.952}, rgb = {236, 228, 204}, tris = 72 }, Trim = { c = {0, 0, 0.3}, rgb = {60, 62, 72}, tris = 12 } }, colliders = {  } },
	panneau_quete_c = { lot = "lot_mob_rue", tris = 84, pieces = { Wood = { c = {0.009, 0, 3.775}, rgb = {118, 82, 52}, tris = 36 }, Paint = { c = {0, -0.45, 4.6}, rgb = {222, 222, 222}, tris = 12 }, Paper = { c = {0.036, -0.62, 4.627}, rgb = {236, 228, 204}, tris = 24 }, Trim = { c = {0, 0, 0.3}, rgb = {60, 62, 72}, tris = 12 } }, colliders = {  } },
	statue_place_a = { lot = "lot_mob_rue", tris = 276, pieces = { Stone = { c = {0, 0, 2.55}, rgb = {160, 156, 148}, tris = 24 }, Stone2 = { c = {0, 0, 3.35}, rgb = {198, 194, 184}, tris = 24 }, Bronze = { c = {0.046, 0.189, 9.718}, rgb = {112, 150, 130}, tris = 204 }, Brass = { c = {2.48, -0.88, 10.86}, rgb = {214, 172, 72}, tris = 24 } }, colliders = {  } },
	statue_place_b = { lot = "lot_mob_rue", tris = 304, pieces = { Stone = { c = {0, 0, 2.55}, rgb = {160, 156, 148}, tris = 24 }, Stone2 = { c = {0, 0, 3.35}, rgb = {198, 194, 184}, tris = 24 }, Bronze = { c = {0.284, 0, 9.533}, rgb = {112, 150, 130}, tris = 196 }, Brass = { c = {2.96, -0.8, 13.26}, rgb = {214, 172, 72}, tris = 60 } }, colliders = {  } },
	statue_place_c = { lot = "lot_mob_rue", tris = 182, pieces = { Stone = { c = {0, 0, 6.775}, rgb = {160, 156, 148}, tris = 48 }, Stone2 = { c = {0, 0, 7.15}, rgb = {198, 194, 184}, tris = 36 }, Bronze = { c = {0, 0, 10.725}, rgb = {112, 150, 130}, tris = 56 }, Brass = { c = {0, 0, 13.9}, rgb = {214, 172, 72}, tris = 42 } }, colliders = {  } },
	caisse_a = { lot = "lot_mob_stock", tris = 140, pieces = { Wood = { c = {0, 0, 1.2}, rgb = {150, 108, 66}, tris = 44 }, Wood2 = { c = {0.197, 0.025, 1.525}, rgb = {176, 136, 90}, tris = 84 }, Hay = { c = {-0.3, 0, 2.3}, rgb = {214, 190, 112}, tris = 12 } }, colliders = {  } },
	caisse_b = { lot = "lot_mob_stock", tris = 180, pieces = { Wood = { c = {0.017, 0.017, 2.275}, rgb = {150, 108, 66}, tris = 132 }, Wood2 = { c = {0.015, 0.015, 3.355}, rgb = {176, 136, 90}, tris = 36 }, Trim = { c = {-1.2, -1.25, 1.2}, rgb = {60, 62, 72}, tris = 12 } }, colliders = {  } },
	caisse_c = { lot = "lot_mob_stock", tris = 152, pieces = { Wood = { c = {-1.4, 0, 1.1}, rgb = {150, 108, 66}, tris = 44 }, Wood2 = { c = {-1.4, 0, 2.28}, rgb = {176, 136, 90}, tris = 12 }, Sack = { c = {1.781, 0.258, 1.35}, rgb = {210, 192, 156}, tris = 84 }, Trim = { c = {1.2, -0.4, 1.65}, rgb = {60, 62, 72}, tris = 12 } }, colliders = {  } },
	charrette_a = { lot = "lot_mob_stock", tris = 348, pieces = { Wood = { c = {0, -1.475, 1.7}, rgb = {138, 96, 58}, tris = 284 }, Hay = { c = {0, 0.5, 3.5}, rgb = {214, 190, 112}, tris = 12 }, Trim = { c = {0, 0.4, 1.7}, rgb = {58, 60, 70}, tris = 52 } }, colliders = {  } },
	charrette_b = { lot = "lot_mob_stock", tris = 588, pieces = { Wood = { c = {0, -1.908, 1.5}, rgb = {138, 96, 58}, tris = 424 }, Wood2 = { c = {0, 0, 3.4}, rgb = {172, 130, 86}, tris = 48 }, Hay = { c = {0, 0.3, 4.6}, rgb = {214, 190, 112}, tris = 12 }, Trim = { c = {0, 0, 1.5}, rgb = {58, 60, 70}, tris = 104 } }, colliders = {  } },
	charrette_c = { lot = "lot_mob_stock", tris = 216, pieces = { Wood = { c = {0, -1.302, 1.253}, rgb = {138, 96, 58}, tris = 148 }, Wood2 = { c = {0, 0.363, 2.2}, rgb = {172, 130, 86}, tris = 36 }, Sack = { c = {0.1, 0.5, 2.5}, rgb = {210, 192, 156}, tris = 12 }, Trim = { c = {0, -1.6, 1}, rgb = {58, 60, 70}, tris = 20 } }, colliders = {  } },
	tas_bois_a = { lot = "lot_mob_stock", tris = 740, pieces = { Wood = { c = {0.07, 0, 1.85}, rgb = {128, 92, 62}, tris = 352 }, Cut = { c = {0.065, -3.01, 1.85}, rgb = {236, 214, 168}, tris = 352 }, Wood2 = { c = {0, 0, 2.6}, rgb = {170, 134, 92}, tris = 24 }, Roof = { c = {0, 0, 5.4}, rgb = {150, 120, 84}, tris = 12 } }, colliders = {  } },
	tas_bois_b = { lot = "lot_mob_stock", tris = 600, pieces = { Wood = { c = {0.048, 0, 1.85}, rgb = {128, 92, 62}, tris = 288 }, Cut = { c = {0.043, -2.01, 1.85}, rgb = {236, 214, 168}, tris = 288 }, Wood2 = { c = {0, 0, 1.6}, rgb = {170, 134, 92}, tris = 24 } }, colliders = {  } },
	tas_bois_c = { lot = "lot_mob_stock", tris = 328, pieces = { Wood = { c = {1.499, -0.62, 0.839}, rgb = {128, 92, 62}, tris = 152 }, Cut = { c = {1.457, -2.248, 0.85}, rgb = {236, 214, 168}, tris = 152 }, Wood2 = { c = {3.8, -1.5, 2.75}, rgb = {170, 134, 92}, tris = 12 }, Trim = { c = {4.05, -1.5, 3.2}, rgb = {70, 72, 84}, tris = 12 } }, colliders = {  } },
	tonneau_a = { lot = "lot_mob_stock", tris = 212, pieces = { Wood = { c = {0, 0, 1.5}, rgb = {132, 92, 56}, tris = 56 }, Trim = { c = {0, 0, 1.5}, rgb = {58, 60, 70}, tris = 120 }, Wood2 = { c = {0, 0, 3}, rgb = {160, 120, 80}, tris = 36 } }, colliders = {  } },
	tonneau_b = { lot = "lot_mob_stock", tris = 420, pieces = { Wood = { c = {0, 0.05, 2.8}, rgb = {132, 92, 56}, tris = 132 }, Trim = { c = {0, 0.05, 2.8}, rgb = {58, 60, 70}, tris = 288 } }, colliders = {  } },
	tonneau_c = { lot = "lot_mob_stock", tris = 272, pieces = { Wood = { c = {0, 0, 1.692}, rgb = {132, 92, 56}, tris = 104 }, Trim = { c = {0, -0.694, 2.1}, rgb = {58, 60, 70}, tris = 132 }, Wood2 = { c = {0, -1.68, 2.1}, rgb = {160, 120, 80}, tris = 36 } }, colliders = {  } },
	lanterne_ville_a = { lot = "lot_navire", tris = 280, pieces = { Stone = { c = {0, 0, 0.7}, rgb = {150, 142, 128}, tris = 32 }, Trim = { c = {1.06, -0.017, 5.346}, rgb = {58, 62, 74}, tris = 172 }, Glow = { c = {2, 0, 8}, rgb = {255, 200, 118}, tris = 44 }, Roof = { c = {2, 0, 9.225}, rgb = {150, 70, 56}, tris = 32 } }, colliders = {  } },
	lanterne_ville_b = { lot = "lot_navire", tris = 276, pieces = { Stone = { c = {0, 0, 0.7}, rgb = {150, 142, 128}, tris = 32 }, Trim = { c = {0, -0.019, 6.525}, rgb = {58, 62, 74}, tris = 168 }, Glow = { c = {0, 0, 9.865}, rgb = {255, 200, 118}, tris = 44 }, Roof = { c = {0, 0, 11.274}, rgb = {150, 70, 56}, tris = 32 } }, colliders = {  } },
	lanterne_ville_c = { lot = "lot_navire", tris = 228, pieces = { Stone = { c = {0, 0, 0.7}, rgb = {150, 142, 128}, tris = 32 }, Wood = { c = {0.708, 0, 4.556}, rgb = {120, 84, 52}, tris = 36 }, Trim = { c = {1.7, -0.017, 7.75}, rgb = {58, 62, 74}, tris = 84 }, Glow = { c = {1.7, 0, 7.6}, rgb = {255, 200, 118}, tris = 44 }, Roof = { c = {1.7, 0, 8.825}, rgb = {150, 70, 56}, tris = 32 } }, colliders = {  } },
	navire_passeurs = { lot = "lot_navire", tris = 1114, pieces = { Hull = { c = {0, -1.25, 5.65}, rgb = {104, 70, 44}, tris = 122 }, Hull2 = { c = {0, -1.25, 8.18}, rgb = {52, 100, 128}, tris = 44 }, Deck = { c = {0, -1.25, 10.675}, rgb = {188, 150, 102}, tris = 28 }, Wood = { c = {0, -5.035, 28.931}, rgb = {134, 96, 62}, tris = 396 }, Glow = { c = {0, -1.725, 13.475}, rgb = {255, 196, 110}, tris = 96 }, Trim = { c = {0.863, -1.725, 11.423}, rgb = {56, 56, 66}, tris = 120 }, Sail = { c = {0, -4.404, 31.546}, rgb = {234, 226, 200}, tris = 176 }, Rope = { c = {0, -5.247, 28.825}, rgb = {196, 168, 120}, tris = 132 } }, colliders = { { {0, 23.2, 11}, {10.6, 7.6, 5} } } },
	atelier_a = { lot = "lot_postes", tris = 666, pieces = { Wood = { c = {0, 0.257, 3}, rgb = {112, 76, 50}, tris = 156 }, Top = { c = {0, 0, 2.85}, rgb = {186, 138, 88}, tris = 36 }, Trim = { c = {-0.212, -0.435, 4.225}, rgb = {78, 84, 98}, tris = 216 }, Glass = { c = {-0.418, 0.7, 3.7}, rgb = {64, 150, 160}, tris = 156 }, Glass2 = { c = {-0.4, 0.7, 3.85}, rgb = {190, 70, 92}, tris = 78 }, Wall = { c = {1.641, 0.429, 3.35}, rgb = {236, 224, 192}, tris = 24 } }, colliders = {  } },
	atelier_b = { lot = "lot_postes", tris = 750, pieces = { Wood = { c = {-0.445, 0.345, 2.9}, rgb = {112, 76, 50}, tris = 168 }, Top = { c = {0, 0, 2.85}, rgb = {186, 138, 88}, tris = 36 }, Trim = { c = {-0.712, -0.865, 3.41}, rgb = {78, 84, 98}, tris = 72 }, Glass = { c = {-1.023, 1.168, 4.8}, rgb = {64, 150, 160}, tris = 246 }, Glass2 = { c = {-1.541, 1.146, 4.875}, rgb = {190, 70, 92}, tris = 168 }, Wall = { c = {0.196, 0.825, 4.225}, rgb = {236, 224, 192}, tris = 60 } }, colliders = {  } },
	forge_a = { lot = "lot_postes", tris = 1114, pieces = { Stone2 = { c = {2.5, -0.5, 7.345}, rgb = {196, 182, 152}, tris = 72 }, Wood = { c = {3.55, -0.35, 5.55}, rgb = {128, 88, 54}, tris = 396 }, Stone = { c = {2.5, 0.5, 7.15}, rgb = {164, 100, 78}, tris = 120 }, Roof = { c = {2.5, -0.4, 9.75}, rgb = {70, 84, 110}, tris = 36 }, Roof2 = { c = {2.5, -0.4, 9.75}, rgb = {104, 118, 142}, tris = 24 }, Glow = { c = {5.513, 1, 4.091}, rgb = {255, 150, 60}, tris = 64 }, Glow2 = { c = {5.825, 1.385, 4.95}, rgb = {255, 222, 120}, tris = 20 }, Trim = { c = {3.57, -0.144, 3.575}, rgb = {40, 40, 46}, tris = 260 }, Anvil = { c = {4.2, -1.862, 3.735}, rgb = {150, 158, 178}, tris = 122 } }, colliders = { { {6, 1, 1.8}, {5.6, 5.4, 3.6} } } },
	forge_b = { lot = "lot_postes", tris = 1174, pieces = { Stone2 = { c = {-2.5, -0.5, 7.345}, rgb = {196, 182, 152}, tris = 108 }, Wood = { c = {-3.55, -0.35, 5.52}, rgb = {128, 88, 54}, tris = 444 }, Stone = { c = {-2.5, 0.5, 7.15}, rgb = {164, 100, 78}, tris = 120 }, Roof = { c = {-2.5, -0.4, 9.75}, rgb = {70, 84, 110}, tris = 36 }, Roof2 = { c = {-2.5, -0.4, 9.75}, rgb = {104, 118, 142}, tris = 24 }, Glow = { c = {-5.513, 1, 4.091}, rgb = {255, 150, 60}, tris = 64 }, Glow2 = { c = {-5.825, 1.385, 4.95}, rgb = {255, 222, 120}, tris = 20 }, Trim = { c = {-3.57, -0.144, 3.575}, rgb = {40, 40, 46}, tris = 224 }, Anvil = { c = {-4.2, 0.095, 3.735}, rgb = {150, 158, 178}, tris = 134 } }, colliders = { { {-6, 1, 1.8}, {5.6, 5.4, 3.6} } } },
}
-- END DATA
-- stylua: ignore end

-- Hauteur du point d'interaction de l'ancien modèle au-dessus du sol (studs) : origine du nouveau modèle = au sol, sous ce point.
local ANVIL_Y = 2.1 -- anvil() de 02_villes.lua : CFrame.new(0, 2.1, 0)
local BENCH_Y = 2.6 -- bench() : plateau à 2.6
local STALL_Y = 1.7 -- stall() : comptoir à 1.7
local SHIP_BOTTOM = 4 -- coque de 8 studs centrée sur sc : le bas est à -4
local CORE_ABOVE_GROUND = { ore = 1, wood = 1, herb = 0.7 } -- hauteur du noyau (PrimaryPart) au-dessus du sol dans 03_vegetation.lua
local SHIP_YAW = -math.pi / 2 -- l'avant du modèle (-Z) doit viser +X (proue de l'ancien navire)

local M = Enum.Material
local PIECE_MATERIAL: { [string]: Enum.Material } = {
	Stone = M.Slate,
	Stone2 = M.Limestone,
	Wood = M.Wood,
	Wood2 = M.Wood,
	Top = M.WoodPlanks,
	Counter = M.WoodPlanks,
	Anvil = M.Metal,
	Trim = M.Metal,
	Roof = M.Slate,
	Roof2 = M.Slate,
	Glow = M.Neon,
	Glow2 = M.Neon,
	Glass = M.SmoothPlastic,
	Glass2 = M.SmoothPlastic,
	Wall = M.SmoothPlastic,
	Accent = M.SmoothPlastic,
	Ore = M.Metal,
	Ore2 = M.Metal,
	Cut = M.SmoothPlastic,
	Hull = M.WoodPlanks,
	Hull2 = M.WoodPlanks,
	Deck = M.WoodPlanks,
	Sail = M.Fabric,
	Rope = M.Fabric,
	Blade = M.SmoothPlastic,
	Blade2 = M.SmoothPlastic,
	Bud = M.SmoothPlastic,
	Earth = M.Ground,
}
local FAMILY_MATERIAL: { [string]: { [string]: Enum.Material } } = {
	etal = { Roof = M.Fabric, Wall = M.Fabric },
	lanterne = { Roof = M.SmoothPlastic },
}
-- Pièces qui bloquent le joueur ; tout le reste est sans collision (CanCollide = false). Fidélité : Hull pour les masses compactes.
local COLLIDES: { [string]: { [string]: string } } = {
	forge = { Anvil = "Box" },
	atelier = { Top = "Box" },
	etal = { Counter = "Box" },
	gisement_minerai = { Stone = "Hull" },
	gisement_bois = { Wood = "Hull", Wood2 = "Hull" },
	gisement_herbe = {},
	navire = { Hull = "Hull" },
	lanterne = { Stone = "Box" },
}
local PIECE_PRIMARY: { [string]: string } =
	{ gisement_minerai = "Stone", gisement_bois = "Wood", gisement_herbe = "Blade" }
local BIG_SHADOW_DIAGONAL = 12 -- CastShadow seulement au-delà de cette diagonale (studs)

local log: { string } = {}
local function say(s: string)
	table.insert(log, s)
end

local function cleanName(n: string): string
	return (n:gsub("%.%d+$", ""))
end

local function worldFolder(): Instance
	return Workspace:WaitForChild("World")
end

local function wanted(fam: string): boolean
	return next(ONLY) == nil or ONLY[fam] == true
end

-- ------------------------------------------------------------------ gabarits
local function templatesFolder(create: boolean): Folder?
	local f = ServerStorage:FindFirstChild("_MobilierPremium")
	if f == nil and create then
		f = Instance.new("Folder")
		f.Name = "_MobilierPremium"
		f.Parent = ServerStorage
	end
	return f :: Folder?
end

-- Repère GLB -> Roblox : deux candidats (l'importateur peut retourner l'avant). Le meilleur ajustement des pièces gagne ;
-- si c'est l'autre, on tourne le modèle de pi pour retrouver le repère voulu (avant = -Y Blender = -Z Roblox).
local function mapB(c: { number }): Vector3
	return Vector3.new(-c[1], c[3], c[2])
end
local function mapA(c: { number }): Vector3
	return Vector3.new(c[1], c[3], -c[2])
end

local function fit(tpl: Model, info: any): (Vector3, number, number)
	local best, bestErr, bestFlip = Vector3.zero, math.huge, 0
	for flip = 0, 1 do
		local map = if flip == 0 then mapB else mapA
		local sum, n = Vector3.zero, 0
		for key, p in info.pieces do
			local part = tpl:FindFirstChild(key)
			if part and part:IsA("BasePart") then
				sum += part.Position - map(p.c)
				n += 1
			end
		end
		if n > 0 then
			local origin = sum / n
			local err = 0
			for key, p in info.pieces do
				local part = tpl:FindFirstChild(key)
				if part and part:IsA("BasePart") then
					err += (part.Position - (origin + map(p.c))).Magnitude
				end
			end
			if err < bestErr then
				best, bestErr, bestFlip = origin, err, flip
			end
		end
	end
	return best, bestErr, bestFlip
end

local function flatten(container: Instance, name: string): Model?
	local src: Instance? = nil
	for _, d in container:GetDescendants() do
		if (d:IsA("Model") or d:IsA("Folder")) and cleanName(d.Name) == "Mob_" .. name then
			src = d
			break
		end
	end
	if src == nil then
		return nil
	end
	local m = Instance.new("Model")
	m.Name = name
	for _, d in src:GetDescendants() do
		if d:IsA("MeshPart") then
			local clone = d:Clone()
			clone.Name = cleanName(d.Name)
			for _, c in clone:GetChildren() do
				c:Destroy()
			end
			clone.Parent = m
		end
	end
	return m
end

local function loadTemplates(create: boolean): { [string]: Model }
	local out: { [string]: Model } = {}
	local folder = templatesFolder(false)
	if folder then
		for _, c in folder:GetChildren() do
			if c:IsA("Model") then
				out[c.Name] = c
			end
		end
	end
	for lot, id in LOT_IDS do
		if id and id > 0 then
			local need = false
			for name, info in DATA do
				if info.lot == lot and out[name] == nil then
					need = true
				end
			end
			if need then
				local ok, container = pcall(InsertService.LoadAsset, InsertService, id)
				if not ok then
					say("ECHEC LoadAsset " .. lot .. " : " .. tostring(container))
				else
					for name, info in DATA do
						if info.lot == lot and out[name] == nil then
							local tpl = flatten(container :: Instance, name)
							if tpl then
								local origin, err, flip = fit(tpl, info)
								tpl:SetAttribute("OriginOffset", origin)
								tpl:SetAttribute("Flip", flip)
								tpl:SetAttribute("FitError", err)
								if create then
									tpl.Parent = templatesFolder(true)
								end
								out[name] = tpl
							else
								say("gabarit introuvable dans " .. lot .. " : " .. name)
							end
						end
					end
					(container :: Instance):Destroy()
				end
			end
		end
	end
	return out
end

-- ------------------------------------------------------------------ outils d'installation
local function copyAttrs(from: Instance, to: Instance)
	for k, v in from:GetAttributes() do
		if string.sub(k, 1, 9) ~= "TechAvant" then
			to:SetAttribute(k, v)
		end
	end
end

local function transfer(old: BasePart?, new: BasePart?)
	-- attributs, étiquettes et tout enfant non physique (lumières, Fire, ProximityPrompt, Attachment...) passent à la nouvelle pièce
	if old == nil or new == nil then
		return
	end
	copyAttrs(old, new)
	for _, tag in CollectionService:GetTags(old) do
		CollectionService:AddTag(new, tag)
	end
	for _, c in old:GetChildren() do
		if not c:IsA("BasePart") and not c:IsA("Model") then
			c:Clone().Parent = new
		end
	end
end

local function instancePath(i: Instance): string
	return i:GetFullName()
end

local function oldFolder(create: boolean): Folder?
	local a = ServerStorage:FindFirstChild("AnciensModeles")
	if a == nil and create then
		a = Instance.new("Folder")
		a.Name = "AnciensModeles"
		a.Parent = ServerStorage
	end
	if a == nil then
		return nil
	end
	local f = a:FindFirstChild("mobilier_premium")
	if f == nil and create then
		f = Instance.new("Folder")
		f.Name = "mobilier_premium"
		f.Parent = a
	end
	return f :: Folder?
end

local idCounter = 0
local function nextId(): string
	idCounter += 1
	return string.format("mp%d_%d", os.time(), idCounter)
end

-- Construit le nouveau modèle depuis le gabarit, posé de sorte que l'origine du gabarit tombe sur `base` (CFrame au sol).
local function build(tpl: Model, variant: string, fam: string, base: CFrame): Model
	local info = DATA[variant]
	local origin: Vector3 = tpl:GetAttribute("OriginOffset") :: Vector3
	local flip: number = tpl:GetAttribute("Flip") :: number
	local m = tpl:Clone()
	m.Name = "tmp"
	local mats = FAMILY_MATERIAL[fam]
	local coll = COLLIDES[fam] or {}
	for _, p in m:GetChildren() do
		if p:IsA("MeshPart") then
			local pi = info.pieces[p.Name]
			if pi then
				p.Color = Color3.fromRGB(pi.rgb[1], pi.rgb[2], pi.rgb[3])
			end
			p.Material = (mats and mats[p.Name]) or PIECE_MATERIAL[p.Name] or M.SmoothPlastic
			p.Anchored = true
			p.CanTouch = false
			p.CanQuery = false
			p.Massless = true
			local mode = coll[p.Name]
			p.CanCollide = mode ~= nil
			p.CollisionFidelity = if mode == "Hull"
				then Enum.CollisionFidelity.Hull
				else Enum.CollisionFidelity.Box
			p.RenderFidelity = Enum.RenderFidelity.Automatic
			p.CastShadow = p.Size.Magnitude > BIG_SHADOW_DIAGONAL
				and string.sub(p.Name, 1, 4) ~= "Glow"
				and p.Name ~= "Cut"
				and string.sub(p.Name, 1, 5) ~= "Blade"
			p:SetAttribute("Role", if string.sub(p.Name, 1, 5) == "Glass" then "Fiole" else p.Name) -- « Glass » serait pris pour une fenêtre par NightLights
			if p.Name == "Glow" or p.Name == "Glow2" then
				p.CastShadow = false
			end
		end
	end
	m.WorldPivot = CFrame.new(origin)
	for _, c in info.colliders or {} do
		local part = Instance.new("Part")
		part.Name = "Col"
		local cc = if flip == 0 then mapB(c[1]) else mapA(c[1])
		local sz = if flip == 0
			then Vector3.new(c[2][1], c[2][3], c[2][2])
			else Vector3.new(c[2][1], c[2][3], c[2][2])
		part.Size = sz
		part.CFrame = CFrame.new(origin + cc)
		part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow, part.Transparency =
			true, true, false, false, false, 1
		part:SetAttribute("MPCol", true)
		part.Parent = m
	end
	local rot = if flip == 1 then CFrame.Angles(0, math.pi, 0) else CFrame.identity
	local k = SCALE[variant]
	if k then
		m:ScaleTo(k)
	end
	m:PivotTo(base * rot)
	m:SetAttribute("MobilierPremium", variant)
	return m
end

local function findPart(model: Instance, pred: (BasePart) -> boolean): BasePart?
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and pred(d) then
			return d
		end
	end
	return nil
end

local function hasTag(tag: string): (BasePart) -> boolean
	return function(p: BasePart)
		return CollectionService:HasTag(p, tag)
	end
end

local function sortedByX(list: { Model }): { Model }
	table.sort(list, function(a, b)
		local pa, pb = a:GetPivot().Position, b:GetPivot().Position
		if pa.X ~= pb.X then
			return pa.X < pb.X
		end
		return pa.Z < pb.Z
	end)
	return list
end

-- ------------------------------------------------------------------ cibles
type Target = {
	old: Model,
	fam: string, -- famille de matériaux / collisions
	variant: string,
	base: CFrame,
	map: { { string | BasePart? } }?, -- couples (clé de pièce neuve, pièce ancienne source)
	recolor: { [string]: Color3 }?,
	primary: string?,
}

local function collectTargets(): { Target }
	local out: { Target } = {}
	local world = worldFolder()
	local function fresh(m: Instance): boolean
		return m:GetAttribute("MobilierPremium") == nil and not m:IsDescendantOf(ServerStorage)
	end
	local list: { [string]: { Model } } = {
		PosteForge = {},
		PosteAtelier = {},
		Etal = {},
		NavireDesPasseurs = {},
		LanterneCarte = {},
	}
	for _, d in world:GetDescendants() do
		if d:IsA("Model") and list[d.Name] and fresh(d) then
			table.insert(list[d.Name], d)
		end
	end
	if wanted("forge") then
		for i, m in sortedByX(list.PosteForge) do
			local a = findPart(m, hasTag("Forge"))
			if a then
				table.insert(out, {
					old = m,
					fam = "forge",
					variant = if i % 2 == 1 then "forge_a" else "forge_b",
					base = a.CFrame * CFrame.new(0, -ANVIL_Y, 0),
					map = {
						{ "Anvil", a },
						{
							"Glow",
							findPart(m, function(p)
								return p:FindFirstChildOfClass("Fire") ~= nil
							end),
						},
					},
				})
			end
		end
	end
	if wanted("atelier") then
		for i, m in sortedByX(list.PosteAtelier) do
			local a = findPart(m, hasTag("Workstation"))
			if a then
				table.insert(out, {
					old = m,
					fam = "atelier",
					variant = if i % 2 == 1 then "atelier_a" else "atelier_b",
					base = a.CFrame * CFrame.new(0, -BENCH_Y, 0),
					map = { { "Top", a } },
				})
			end
		end
	end
	if wanted("etal") then
		for i, m in sortedByX(list.Etal) do
			local a = findPart(m, hasTag("PotionShop"))
			if a then
				local cloth: { Color3 } = {}
				for _, d in m:GetDescendants() do
					if d:IsA("BasePart") and d.Material == Enum.Material.Fabric and #cloth < 2 then
						table.insert(cloth, d.Color)
					end
				end
				local rec: { [string]: Color3 } = {}
				if cloth[1] then
					rec.Roof = cloth[1]
				end
				if cloth[2] then
					rec.Wall = cloth[2]
				end
				table.insert(out, {
					old = m,
					fam = "etal",
					variant = if i % 2 == 1 then "etal_a" else "etal_b",
					base = a.CFrame * CFrame.new(0, -STALL_Y, 0),
					map = { { "Counter", a } },
					recolor = rec,
				})
			end
		end
	end
	if wanted("navire") then
		for _, m in list.NavireDesPasseurs do
			local hull: BasePart? = nil
			for _, d in m:GetDescendants() do
				-- la coque = la plus grande emprise au sol (un mât de 44 studs a une diagonale plus grande que la coque)
				if
					d:IsA("BasePart")
					and (hull == nil or d.Size.X * d.Size.Z > hull.Size.X * hull.Size.Z)
				then
					hull = d
				end
			end
			if hull then
				table.insert(out, {
					old = m,
					fam = "navire",
					variant = "navire_passeurs",
					base = CFrame.new(SHIP_SHIFT_X, 0, 0)
						* hull.CFrame
						* CFrame.new(0, -SHIP_BOTTOM, 0)
						* CFrame.Angles(0, SHIP_YAW, 0),
					map = {},
				})
			end
		end
	end
	if wanted("gisement") then
		local res = world:FindFirstChild("Ressources")
		if res then
			local kids = res:GetChildren()
			table.sort(kids, function(a, b)
				return a.Name < b.Name
					or (a.Name == b.Name and a:GetPivot().Position.X < b:GetPivot().Position.X)
			end)
			local count: { [string]: number } = {}
			for _, m in kids do
				if m:IsA("Model") and m.PrimaryPart and fresh(m) then
					local core = m.PrimaryPart :: BasePart
					local kind = core:GetAttribute("Harvest")
					local fam = if kind == "ore"
						then "gisement_minerai"
						elseif kind == "wood" then "gisement_bois"
						elseif kind == "herb" then "gisement_herbe"
						else nil
					if fam and CORE_ABOVE_GROUND[kind :: string] then
						count[fam] = (count[fam] or 0) + 1
						local v = ({ "a", "b", "c" })[(count[fam] - 1) % 3 + 1]
						local look = core.CFrame.LookVector
						local yaw = math.atan2(-look.X, -look.Z)
						local pos = core.Position
							- Vector3.new(0, CORE_ABOVE_GROUND[kind :: string], 0)
						local rec: { [string]: Color3 } = {}
						if kind == "herb" then
							for _, d in m:GetChildren() do
								if d:IsA("BasePart") and d ~= core then
									rec.Bud = d.Color
									break
								end
							end
						end
						table.insert(out, {
							old = m,
							fam = fam,
							variant = fam .. "_" .. v,
							base = CFrame.new(pos) * CFrame.Angles(0, yaw, 0),
							map = { { PIECE_PRIMARY[fam], core } },
							recolor = rec,
							primary = PIECE_PRIMARY[fam],
						})
					end
				end
			end
		end
	end
	if wanted("lanterne") then
		for i, m in sortedByX(list.LanterneCarte) do
			local cf, size = m:GetBoundingBox()
			local yaw = (m:GetAttribute("DecorYaw") :: number?) or 0
			table.insert(out, {
				old = m,
				fam = "lanterne",
				variant = "lanterne_ville_" .. ({ "a", "b", "c" })[(i - 1) % 3 + 1],
				base = CFrame.new(cf.X, cf.Y - size.Y / 2, cf.Z) * CFrame.Angles(0, yaw, 0),
				map = {
					{
						"Glow",
						findPart(m, function(p)
							return p:GetAttribute("Role") == "Glow"
						end),
					},
				},
			})
		end
	end
	local seen: { [string]: number } = {}
	local kept: { Target } = {}
	for _, t in out do
		seen[t.fam] = (seen[t.fam] or 0) + 1
		if seen[t.fam] <= LIMIT then
			table.insert(kept, t)
		end
	end
	return kept
end

-- ------------------------------------------------------------------ exécution
local function install(targets: { Target }, tpls: { [string]: Model })
	local store = oldFolder(true) :: Folder
	local done, skipped = 0, 0
	for i, t in targets do
		local tpl = tpls[t.variant]
		if tpl == nil then
			skipped += 1
			continue
		end
		local parent = t.old.Parent
		local id = nextId()
		local new = build(tpl, t.variant, t.fam, t.base)
		new.Name = t.old.Name
		copyAttrs(t.old, new)
		new:SetAttribute("MobilierPremium", t.variant)
		new:SetAttribute("MPId", id)
		for key, color in t.recolor or {} do
			local p = new:FindFirstChild(key)
			if p and p:IsA("BasePart") then
				p.Color = color
			end
		end
		for _, pair in t.map or {} do
			local key, oldPart = pair[1] :: string, pair[2] :: BasePart?
			local np = new:FindFirstChild(key)
			if np and np:IsA("BasePart") and oldPart then
				transfer(oldPart, np)
				np.CanQuery = true -- le point d'interaction doit rester visé
			end
		end
		if t.primary then
			new.PrimaryPart = new:FindFirstChild(t.primary) :: BasePart?
		end
		-- l'ancien : rangé (pas détruit), avec la trace de sa place d'origine
		t.old:SetAttribute("MPId", id)
		t.old:SetAttribute("MPParentPath", instancePath(parent :: Instance))
		local ov = Instance.new("ObjectValue")
		ov.Name = "_MPParent"
		ov.Value = parent
		ov.Parent = t.old
		t.old.Parent = store
		new.Parent = parent
		done += 1
		if i % 8 == 0 then
			task.wait()
		end
	end
	say(string.format("installé : %d, sans gabarit : %d", done, skipped))
end

local function revert()
	local store = oldFolder(false)
	local back, gone = 0, 0
	for _, d in Workspace:GetDescendants() do
		if
			d:IsA("Model")
			and d:GetAttribute("MobilierPremium") ~= nil
			and d:GetAttribute("MPId")
			and wanted(string.match(d:GetAttribute("MobilierPremium") :: string, "^%a+") or "")
		then
			local id = d:GetAttribute("MPId")
			local parentOf: Instance? = nil
			if store then
				for _, o in store:GetChildren() do
					if o:GetAttribute("MPId") == id then
						local ov = o:FindFirstChild("_MPParent") :: ObjectValue?
						parentOf = ov and ov.Value
						if parentOf then
							ov.Parent = nil
							o:SetAttribute("MPId", nil)
							o:SetAttribute("MPParentPath", nil)
							o.Parent = parentOf
							back += 1
						end
					end
				end
			end
			d:Destroy()
			gone += 1
		end
	end
	say(string.format("annulé : %d nouveaux détruits, %d anciens remis", gone, back))
end

if MODE == "revert" then
	revert()
	return table.concat(log, "\n")
end

local tpls = loadTemplates(MODE == "install")
local targets = collectTargets()
-- mesure (toujours) : rien n'est créé ni déplacé en mode dry
local byFam: { [string]: { n: number, parts: number, tpl: number } } = {}
for _, t in targets do
	local f = byFam[t.fam] or { n = 0, parts = 0, tpl = 0 }
	f.n += 1
	for _, d in t.old:GetDescendants() do
		if d:IsA("BasePart") then
			f.parts += 1
		end
	end
	if tpls[t.variant] then
		f.tpl += 1
	end
	byFam[t.fam] = f
end
for fam, f in byFam do
	say(
		string.format(
			"%-18s cibles=%d  pièces anciennes=%d  gabarits prêts=%d",
			fam,
			f.n,
			f.parts,
			f.tpl
		)
	)
end
for _, t in targets do
	local pos = t.base.Position
	say(
		string.format(
			"  %-12s %-20s -> %-18s base=(%.1f, %.1f, %.1f) %s",
			t.fam,
			t.old.Name,
			t.variant,
			pos.X,
			pos.Y,
			pos.Z,
			t.old:GetFullName()
		)
	)
end
for name, tpl in tpls do
	say(
		string.format(
			"gabarit %s : ajustement erreur=%.2f  flip=%d",
			name,
			tpl:GetAttribute("FitError") or -1,
			tpl:GetAttribute("Flip") or -1
		)
	)
end
if MODE == "install" then
	install(targets, tpls)
else
	say("MODE dry : rien n'a été modifié")
end
return table.concat(log, "\n")
