-- Installe les quadrupèdes riggés à partir de art/export/rigs/quadrupedes.glb.
--
-- Avant : importer quadrupedes.glb avec le 3D Importer de Studio (sans fusionner les maillages),
-- puis exécuter ce script en mode Edit (barre de commande ou MCP execute_luau). Il est autonome.
--   1. regroupe les maillages « Monstre_<id>__<Articulation>__<rôle> » par espèce ;
--   2. retrouve la transformation Blender -> Studio (rotation, échelle, translation) par les positions ;
--   3. crée un Part invisible par articulation, les Motor6D et les soudures (contrat de types.lua) ;
--   4. reprend couleur et matériau par rôle de ReplicatedStorage.MonsterVisuals.<id> ;
--   5. range l'ancien dans ServerStorage.MonstresAvantRig et installe le nouveau.
-- Le modèle importé n'est pas modifié (maillages clonés) ; relancer le script est sans danger.
-- Une espèce incomplète ou déformée n'est pas installée. Renvoie un compte rendu texte.
--
-- Modèle installé : PrimaryPart « Racine » (ancrée) à l'origine du monde, avant -Z, haut +Y,
-- gauche -X, hauteur réelle en studs. Les Part d'articulation sont alignés sur ces axes.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")
local ChangeHistoryService = game:GetService("ChangeHistoryService")

-- >>> données générées par art/blender/monsters.py
local RIGS = {
	rat_des_cales = {
		h = 1.9,
		p = { Racine = { 0, 0, 0 }, Bassin = { 0, 0.512, 1.004 }, Colonne = { 0, 0.217, 1.095 }, Poitrine = { 0, -0.281, 1.106 }, Cou = { 0, -0.78, 1.14 }, Tete = { 0, -0.996, 1.242 }, Machoire = { 0, -1.392, 1.197 }, Queue1 = { 0, 0.762, 1.118 }, Queue2 = { 0.113, 1.306, 0.891 }, EpauleAvG = { 0.317, -0.69, 0.959 }, CoudeAvG = { 0.374, -0.712, 0.476 }, PatteAvG = { 0.374, -0.735, 0.097 }, HancheArG = { 0.317, 0.512, 0.959 }, GenouArG = { 0.374, 0.626, 0.476 }, PatteArG = { 0.374, 0.467, 0.097 }, EpauleAvD = { -0.317, -0.69, 0.959 }, CoudeAvD = { -0.374, -0.712, 0.476 }, PatteAvD = { -0.374, -0.735, 0.097 }, HancheArD = { -0.317, 0.512, 0.959 }, GenouArD = { -0.374, 0.626, 0.476 }, PatteArD = { -0.374, 0.467, 0.097 } },
		m = { Colonne = { corps = { 0, -0.055, 1.05 }, second = { 0, -0.077, 0.846 } }, Poitrine = { corps = { 0, -0.553, 1.106 } }, Cou = { corps = { 0, -0.961, 1.179 } }, Tete = { corps = { 0, -1.188, 1.322 }, ivoire = { 0, -1.517, 1.424 }, second = { 0, -1.472, 1.549 }, sombre = { 0, -1.617, 1.334 } }, Machoire = { second = { -0.002, -1.585, 1.138 }, sombre = { -0.002, -1.585, 1.197 } }, Queue1 = { second = { 0.044, 1.028, 1.016 } }, Queue2 = { second = { 0.228, 1.574, 1.174 } }, EpauleAvG = { corps = { 0.317, -0.69, 0.722 } }, CoudeAvG = { corps = { 0.374, -0.712, 0.343 } }, PatteAvG = { sombre = { 0.374, -0.814, 0.086 } }, HancheArG = { corps = { 0.317, 0.534, 0.727 } }, GenouArG = { corps = { 0.374, 0.562, 0.331 } }, PatteArG = { sombre = { 0.374, 0.387, 0.086 } }, EpauleAvD = { corps = { -0.317, -0.69, 0.722 } }, CoudeAvD = { corps = { -0.374, -0.712, 0.343 } }, PatteAvD = { sombre = { -0.374, -0.814, 0.086 } }, HancheArD = { corps = { -0.317, 0.534, 0.727 } }, GenouArD = { corps = { -0.374, 0.562, 0.331 } }, PatteArD = { sombre = { -0.374, 0.387, 0.086 } } },
	},
	loup_gris = {
		h = 3.4,
		p = { Racine = { 0, 0, 0 }, Bassin = { 0, 0.882, 1.808 }, Colonne = { 0, 0.351, 1.971 }, Poitrine = { 0, -0.547, 1.991 }, Cou = { 0, -1.444, 2.053 }, Tete = { 0, -1.832, 2.236 }, Machoire = { 0, -2.546, 2.155 }, Queue1 = { 0, 1.33, 2.012 }, Queue2 = { 0, 2.024, 2.318 }, EpauleAvG = { 0.571, -1.281, 1.726 }, CoudeAvG = { 0.673, -1.322, 0.857 }, PatteAvG = { 0.673, -1.363, 0.175 }, HancheArG = { 0.571, 0.882, 1.726 }, GenouArG = { 0.673, 1.086, 0.857 }, PatteArG = { 0.673, 0.8, 0.175 }, EpauleAvD = { -0.571, -1.281, 1.726 }, CoudeAvD = { -0.673, -1.322, 0.857 }, PatteAvD = { -0.673, -1.363, 0.175 }, HancheArD = { -0.571, 0.882, 1.726 }, GenouArD = { -0.673, 1.086, 0.857 }, PatteArD = { -0.673, 0.8, 0.175 } },
		m = { Colonne = { corps = { 0, -0.139, 1.889 }, second = { 0, -0.179, 2.144 } }, Poitrine = { corps = { 0, -1.036, 1.991 }, second = { 0, -0.746, 2.914 } }, Cou = { corps = { 0, -1.77, 2.123 }, second = { 0, -1.447, 2.876 } }, Tete = { corps = { 0, -2.179, 2.594 }, ivoire = { 0, -2.771, 2.563 }, second = { 0, -2.49, 2.703 }, sombre = { 0, -2.951, 2.4 } }, Machoire = { second = { -0.003, -2.893, 2.049 }, sombre = { -0.003, -2.893, 2.155 } }, Queue1 = { corps = { 0, 1.774, 2.275 } }, Queue2 = { corps = { -0.018, 2.534, 2.62 }, second = { -0.011, 3.056, 2.866 } }, EpauleAvG = { corps = { 0.571, -1.281, 1.304 } }, CoudeAvG = { corps = { 0.673, -1.322, 0.665 } }, PatteAvG = { sombre = { 0.673, -1.506, 0.155 } }, HancheArG = { corps = { 0.571, 0.892, 1.315 } }, GenouArG = { corps = { 0.673, 0.985, 0.632 } }, PatteArG = { sombre = { 0.673, 0.657, 0.155 } }, EpauleAvD = { corps = { -0.571, -1.281, 1.303 } }, CoudeAvD = { corps = { -0.673, -1.322, 0.665 } }, PatteAvD = { sombre = { -0.673, -1.506, 0.155 } }, HancheArD = { corps = { -0.571, 0.893, 1.316 } }, GenouArD = { corps = { -0.673, 0.985, 0.632 } }, PatteArD = { sombre = { -0.673, 0.657, 0.155 } } },
	},
	mulot_meunier = {
		h = 2.2,
		p = { Racine = { 0, 0, 0 }, Bassin = { 0, 0.597, 1.163 }, Colonne = { 0, 0.255, 1.268 }, Poitrine = { 0, -0.322, 1.281 }, Cou = { 0, -0.9, 1.321 }, Tete = { 0, -1.149, 1.439 }, Machoire = { 0, -1.608, 1.386 }, Queue1 = { 0, 0.886, 1.294 }, Queue2 = { 0.131, 1.516, 1.032 }, EpauleAvG = { 0.368, -0.795, 1.111 }, CoudeAvG = { 0.433, -0.821, 0.551 }, PatteAvG = { 0.433, -0.847, 0.113 }, HancheArG = { 0.368, 0.597, 1.111 }, GenouArG = { 0.433, 0.728, 0.551 }, PatteArG = { 0.433, 0.544, 0.113 }, EpauleAvD = { -0.368, -0.795, 1.111 }, CoudeAvD = { -0.433, -0.821, 0.551 }, PatteAvD = { -0.433, -0.847, 0.113 }, HancheArD = { -0.368, 0.597, 1.111 }, GenouArD = { -0.433, 0.728, 0.551 }, PatteArD = { -0.433, 0.544, 0.113 } },
		m = { Colonne = { corps = { 0, -0.06, 1.216 }, second = { 0, -0.086, 0.979 } }, Poitrine = { corps = { 0, -0.637, 1.281 } }, Cou = { corps = { 0, -1.109, 1.366 } }, Tete = { corps = { 0, -1.372, 1.531 }, ivoire = { 0, -1.753, 1.649 }, second = { 0, -1.7, 1.793 }, sombre = { 0, -1.869, 1.544 } }, Machoire = { ivoire = { -0.003, -2.036, 1.489 }, second = { -0.002, -1.832, 1.318 }, sombre = { -0.002, -1.832, 1.386 } }, Queue1 = { second = { 0.051, 1.194, 1.177 } }, Queue2 = { second = { 0.264, 1.827, 1.36 } }, EpauleAvG = { corps = { 0.368, -0.795, 0.836 } }, CoudeAvG = { corps = { 0.433, -0.821, 0.398 } }, PatteAvG = { sombre = { 0.433, -0.939, 0.1 } }, HancheArG = { corps = { 0.368, 0.622, 0.841 } }, GenouArG = { corps = { 0.433, 0.655, 0.383 } }, PatteArG = { sombre = { 0.433, 0.452, 0.1 } }, EpauleAvD = { corps = { -0.368, -0.795, 0.836 } }, CoudeAvD = { corps = { -0.433, -0.821, 0.398 } }, PatteAvD = { sombre = { -0.433, -0.939, 0.1 } }, HancheArD = { corps = { -0.368, 0.623, 0.842 } }, GenouArD = { corps = { -0.433, 0.655, 0.383 } }, PatteArD = { sombre = { -0.433, 0.452, 0.1 } } },
	},
	sanglier_cuirasse = {
		h = 3.6,
		p = { Racine = { 0, 0, 0 }, Bassin = { 0, 1.901, 1.975 }, Colonne = { 0, 1.321, 2.153 }, Poitrine = { 0, 0.341, 2.175 }, Cou = { 0, -0.64, 2.242 }, Tete = { 0, -1.063, 2.443 }, Machoire = { 0, -1.843, 2.353 }, Queue1 = { 0, 2.391, 2.197 }, Queue2 = { 0, 2.614, 2.443 }, EpauleAvG = { 0.624, -0.462, 1.885 }, CoudeAvG = { 0.735, -0.506, 0.936 }, PatteAvG = { 0.735, -0.551, 0.192 }, HancheArG = { 0.624, 1.901, 1.885 }, GenouArG = { 0.735, 2.124, 0.936 }, PatteArG = { 0.735, 1.812, 0.192 }, EpauleAvD = { -0.624, -0.462, 1.885 }, CoudeAvD = { -0.735, -0.506, 0.936 }, PatteAvD = { -0.735, -0.551, 0.192 }, HancheArD = { -0.624, 1.901, 1.885 }, GenouArD = { -0.735, 2.124, 0.936 }, PatteArD = { -0.735, 1.812, 0.192 } },
		m = { Colonne = { corps = { 0, 0.786, 2.064 }, second = { 0, 0.742, 2.342 } }, Poitrine = { corps = { 0, -0.194, 2.175 }, second = { 0, -0.06, 2.868 } }, Cou = { corps = { 0, -0.996, 2.319 }, second = { 0, -0.643, 3.141 } }, Tete = { corps = { 0, -1.442, 2.599 }, ivoire = { 0, -2.088, 2.799 }, second = { 0, -1.782, 2.952 }, sombre = { 0, -2.285, 2.622 } }, Machoire = { ivoire = { -0.005, -2.569, 2.528 }, second = { -0.004, -2.222, 2.237 }, sombre = { -0.004, -2.222, 2.353 } }, Queue1 = { corps = { 0, 2.553, 2.388 } }, EpauleAvG = { corps = { 0.624, -0.462, 1.424 } }, CoudeAvG = { corps = { 0.735, -0.506, 0.726 } }, PatteAvG = { sombre = { 0.735, -0.707, 0.169 } }, HancheArG = { corps = { 0.624, 1.913, 1.436 } }, GenouArG = { corps = { 0.735, 2.014, 0.69 } }, PatteArG = { sombre = { 0.735, 1.656, 0.169 } }, EpauleAvD = { corps = { -0.624, -0.462, 1.423 } }, CoudeAvD = { corps = { -0.735, -0.506, 0.726 } }, PatteAvD = { sombre = { -0.735, -0.707, 0.169 } }, HancheArD = { corps = { -0.624, 1.913, 1.437 } }, GenouArD = { corps = { -0.735, 2.014, 0.69 } }, PatteArD = { sombre = { -0.735, 1.656, 0.169 } } },
	},
	cerf_spectre = {
		h = 5.6,
		p = { Racine = { 0, 0, 0 }, Bassin = { 0, 1.553, 1.99 }, Colonne = { 0, 1.109, 2.126 }, Poitrine = { 0, 0.358, 2.143 }, Cou = { 0, -0.392, 2.331 }, Tete = { 0, -1.007, 3.286 }, Machoire = { 0, -1.519, 3.235 }, Queue1 = { 0, 1.928, 2.16 }, Queue2 = { 0, 2.099, 2.348 }, EpauleAvG = { 0.478, -0.256, 1.921 }, CoudeAvG = { 0.563, -0.29, 0.932 }, PatteAvG = { 0.563, -0.324, 0.147 }, HancheArG = { 0.478, 1.553, 1.921 }, GenouArG = { 0.563, 1.723, 0.932 }, PatteArG = { 0.563, 1.485, 0.147 }, EpauleAvD = { -0.478, -0.256, 1.921 }, CoudeAvD = { -0.563, -0.29, 0.932 }, PatteAvD = { -0.563, -0.324, 0.147 }, HancheArD = { -0.478, 1.553, 1.921 }, GenouArD = { -0.563, 1.723, 0.932 }, PatteArD = { -0.563, 1.485, 0.147 } },
		m = { Colonne = { corps = { 0, 0.7, 2.058 }, detail = { 0, 0.921, 2.245 }, second = { 0, 0.666, 1.751 } }, Poitrine = { corps = { 0, -0.051, 2.143 }, detail = { 0, 0.154, 2.16 } }, Cou = { corps = { 0, -0.607, 2.749 } }, Tete = { corps = { 0, -1.211, 3.423 }, detail = { 0, -1.404, 4.545 }, second = { 0, -1.474, 4.355 }, sombre = { -0.003, -1.857, 3.349 } }, Machoire = { second = { -0.003, -1.809, 3.146 }, sombre = { -0.003, -1.809, 3.235 } }, Queue1 = { corps = { 0, 2.052, 2.306 } }, EpauleAvG = { corps = { 0.478, -0.256, 1.432 } }, CoudeAvG = { corps = { 0.563, -0.29, 0.625 } }, PatteAvG = { sombre = { 0.563, -0.444, 0.13 } }, HancheArG = { corps = { 0.478, 1.585, 1.436 } }, GenouArG = { corps = { 0.563, 1.629, 0.611 } }, PatteArG = { sombre = { 0.563, 1.365, 0.13 } }, EpauleAvD = { corps = { -0.478, -0.256, 1.431 } }, CoudeAvD = { corps = { -0.563, -0.29, 0.625 } }, PatteAvD = { sombre = { -0.563, -0.444, 0.13 } }, HancheArD = { corps = { -0.478, 1.585, 1.437 } }, GenouArD = { corps = { -0.563, 1.629, 0.611 } }, PatteArD = { sombre = { -0.563, 1.365, 0.13 } } },
	},
	cerf_blanc_des_brumes = {
		h = 12,
		p = { Racine = { 0, 0, 0 }, Bassin = { 0, 2.002, 3.724 }, Colonne = { 0, 1.191, 3.974 }, Poitrine = { 0, -0.181, 4.005 }, Cou = { 0, -1.553, 4.348 }, Tete = { 0, -2.675, 6.094 }, Machoire = { 0, -3.611, 6.001 }, Queue1 = { 0, 2.688, 4.036 }, Queue2 = { 0, 3, 4.379 }, EpauleAvG = { 0.873, -1.303, 3.599 }, CoudeAvG = { 1.029, -1.366, 1.791 }, PatteAvG = { 1.029, -1.428, 0.356 }, HancheArG = { 0.873, 2.002, 3.599 }, GenouArG = { 1.029, 2.314, 1.791 }, PatteArG = { 1.029, 1.877, 0.356 }, EpauleAvD = { -0.873, -1.303, 3.599 }, CoudeAvD = { -1.029, -1.366, 1.791 }, PatteAvD = { -1.029, -1.428, 0.356 }, HancheArD = { -0.873, 2.002, 3.599 }, GenouArD = { -1.029, 2.314, 1.791 }, PatteArD = { -1.029, 1.877, 0.356 } },
		m = { Racine = { detail = { -0.101, 3.53, 2.508 }, ["or"] = { 0, 3.324, 0.263 }, sombre = { -0.084, 3.301, 1.293 } }, Colonne = { corps = { 0, 0.443, 3.849 }, detail = { 0, 0.848, 4.192 }, second = { 0, 0.381, 4.358 } }, Poitrine = { corps = { 0, -0.929, 4.005 }, detail = { 0, -0.555, 4.036 }, second = { 0.001, -0.396, 6.079 } }, Cou = { corps = { 0, -1.944, 5.112 }, second = { 0.001, -1.615, 6.643 } }, Tete = { corps = { 0, -3.049, 6.344 }, detail = { 0, -3.106, 9.233 }, ["or"] = { 0, -2.877, 9.226 }, second = { 0.001, -3.525, 6.838 }, sombre = { -0.005, -4.229, 6.209 } }, Machoire = { second = { -0.005, -4.141, 5.838 }, sombre = { -0.005, -4.141, 6.001 } }, Queue1 = { corps = { 0, 2.915, 4.302 } }, EpauleAvG = { corps = { 0.873, -1.303, 2.704 } }, CoudeAvG = { corps = { 1.029, -1.366, 1.231 } }, PatteAvG = { sombre = { 1.029, -1.646, 0.325 } }, HancheArG = { corps = { 0.873, 2.062, 2.713 } }, GenouArG = { corps = { 1.029, 2.142, 1.205 } }, PatteArG = { sombre = { 1.029, 1.659, 0.325 } }, EpauleAvD = { corps = { -0.873, -1.303, 2.704 } }, CoudeAvD = { corps = { -1.029, -1.366, 1.231 } }, PatteAvD = { sombre = { -1.029, -1.646, 0.325 } }, HancheArD = { corps = { -0.873, 2.062, 2.714 } }, GenouArD = { corps = { -1.029, 2.142, 1.205 } }, PatteArD = { sombre = { -1.029, 1.659, 0.325 } } },
	},
	bouquetin_ferreux = {
		h = 4.2,
		p = { Racine = { 0, 0, 0 }, Bassin = { 0, 1.947, 2.029 }, Colonne = { 0, 1.351, 2.212 }, Poitrine = { 0, 0.344, 2.235 }, Cou = { 0, -0.664, 2.304 }, Tete = { 0, -1.099, 2.51 }, Machoire = { 0, -1.901, 2.419 }, Queue1 = { 0, 2.451, 2.258 }, Queue2 = { 0, 2.68, 2.51 }, EpauleAvG = { 0.641, -0.481, 1.938 }, CoudeAvG = { 0.756, -0.527, 0.962 }, PatteAvG = { 0.756, -0.572, 0.197 }, HancheArG = { 0.641, 1.947, 1.938 }, GenouArG = { 0.756, 2.176, 0.962 }, PatteArG = { 0.756, 1.855, 0.197 }, EpauleAvD = { -0.641, -0.481, 1.938 }, CoudeAvD = { -0.756, -0.527, 0.962 }, PatteAvD = { -0.756, -0.572, 0.197 }, HancheArD = { -0.641, 1.947, 1.938 }, GenouArD = { -0.756, 2.176, 0.962 }, PatteArD = { -0.756, 1.855, 0.197 } },
		m = { Colonne = { corps = { 0, 0.802, 2.121 }, second = { 0, 0.756, 1.709 } }, Poitrine = { corps = { 0, -0.206, 2.235 } }, Cou = { corps = { 0, -1.03, 2.383 } }, Tete = { corps = { 0, -1.489, 2.67 }, ivoire = { 0, -1.153, 3.46 }, second = { 0, -2.29, 2.629 }, sombre = { 0, -2.355, 2.694 } }, Machoire = { second = { -0.004, -2.29, 2.299 }, sombre = { -0.004, -2.29, 1.939 } }, Queue1 = { corps = { 0, 2.618, 2.454 } }, EpauleAvG = { corps = { 0.641, -0.481, 1.463 } }, CoudeAvG = { corps = { 0.756, -0.527, 0.747 } }, PatteAvG = { sombre = { 0.756, -0.733, 0.174 } }, HancheArG = { corps = { 0.641, 1.959, 1.476 } }, GenouArG = { corps = { 0.756, 2.063, 0.709 } }, PatteArG = { sombre = { 0.756, 1.695, 0.174 } }, EpauleAvD = { corps = { -0.641, -0.481, 1.462 } }, CoudeAvD = { corps = { -0.756, -0.527, 0.747 } }, PatteAvD = { sombre = { -0.756, -0.733, 0.174 } }, HancheArD = { corps = { -0.641, 1.96, 1.477 } }, GenouArD = { corps = { -0.756, 2.063, 0.709 } }, PatteArD = { sombre = { -0.756, 1.695, 0.174 } } },
	},
	chacal_vitreux = {
		h = 3.4,
		p = { Racine = { 0, 0, 0 }, Bassin = { 0, 0.759, 1.557 }, Colonne = { 0, 0.302, 1.697 }, Poitrine = { 0, -0.471, 1.715 }, Cou = { 0, -1.244, 1.768 }, Tete = { 0, -1.578, 1.926 }, Machoire = { 0, -2.193, 1.855 }, Queue1 = { 0, 1.146, 1.732 }, Queue2 = { 0, 1.743, 1.996 }, EpauleAvG = { 0.492, -1.103, 1.486 }, CoudeAvG = { 0.58, -1.138, 0.738 }, PatteAvG = { 0.58, -1.174, 0.151 }, HancheArG = { 0.492, 0.759, 1.486 }, GenouArG = { 0.58, 0.935, 0.738 }, PatteArG = { 0.58, 0.689, 0.151 }, EpauleAvD = { -0.492, -1.103, 1.486 }, CoudeAvD = { -0.58, -1.138, 0.738 }, PatteAvD = { -0.58, -1.174, 0.151 }, HancheArD = { -0.492, 0.759, 1.486 }, GenouArD = { -0.58, 0.935, 0.738 }, PatteArD = { -0.58, 0.689, 0.151 } },
		m = { Colonne = { corps = { 0, -0.119, 1.627 }, detail = { 0.059, 0.6, 2.641 }, second = { 0, -0.155, 1.311 } }, Poitrine = { corps = { 0, -0.892, 1.715 }, detail = { 0.03, -0.795, 2.826 } }, Cou = { corps = { 0, -1.525, 1.828 } }, Tete = { corps = { 0, -1.876, 2.427 }, detail = { 0, -2.386, 2.207 }, second = { 0, -2.348, 2.431 }, sombre = { -0.003, -2.541, 1.973 } }, Machoire = { second = { -0.003, -2.491, 1.764 }, sombre = { -0.003, -2.491, 1.855 } }, Queue1 = { corps = { 0, 1.528, 1.959 } }, Queue2 = { corps = { -0.016, 2.182, 2.256 }, second = { -0.01, 2.632, 2.468 } }, EpauleAvG = { corps = { 0.492, -1.103, 1.123 } }, CoudeAvG = { corps = { 0.58, -1.138, 0.573 } }, PatteAvG = { sombre = { 0.58, -1.297, 0.134 } }, HancheArG = { corps = { 0.492, 0.768, 1.132 } }, GenouArG = { corps = { 0.58, 0.849, 0.544 } }, PatteArG = { sombre = { 0.58, 0.566, 0.134 } }, EpauleAvD = { corps = { -0.492, -1.103, 1.122 } }, CoudeAvD = { corps = { -0.58, -1.138, 0.573 } }, PatteAvD = { sombre = { -0.58, -1.297, 0.134 } }, HancheArD = { corps = { -0.492, 0.769, 1.133 } }, GenouArD = { corps = { -0.58, 0.849, 0.544 } }, PatteArD = { sombre = { -0.58, 0.566, 0.134 } } },
	},
	loup_blanc = {
		h = 3.8,
		p = { Racine = { 0, 0, 0 }, Bassin = { 0, 0.985, 2.02 }, Colonne = { 0, 0.392, 2.203 }, Poitrine = { 0, -0.611, 2.226 }, Cou = { 0, -1.614, 2.294 }, Tete = { 0, -2.048, 2.499 }, Machoire = { 0, -2.846, 2.408 }, Queue1 = { 0, 1.487, 2.248 }, Queue2 = { 0, 2.262, 2.591 }, EpauleAvG = { 0.639, -1.432, 1.929 }, CoudeAvG = { 0.753, -1.478, 0.958 }, PatteAvG = { 0.753, -1.523, 0.196 }, HancheArG = { 0.639, 0.985, 1.929 }, GenouArG = { 0.753, 1.213, 0.958 }, PatteArG = { 0.753, 0.894, 0.196 }, EpauleAvD = { -0.639, -1.432, 1.929 }, CoudeAvD = { -0.753, -1.478, 0.958 }, PatteAvD = { -0.753, -1.523, 0.196 }, HancheArD = { -0.639, 0.985, 1.929 }, GenouArD = { -0.753, 1.213, 0.958 }, PatteArD = { -0.753, 0.894, 0.196 } },
		m = { Colonne = { corps = { 0, -0.155, 2.112 }, second = { 0, -0.201, 2.396 } }, Poitrine = { corps = { 0, -1.158, 2.226 }, second = { 0, -0.834, 3.257 } }, Cou = { corps = { 0, -1.979, 2.372 }, second = { 0, -1.617, 3.214 } }, Tete = { corps = { 0.001, -2.435, 2.899 }, ivoire = { 0, -3.097, 2.864 }, second = { 0, -2.783, 3.021 }, sombre = { 0, -3.298, 2.683 } }, Machoire = { second = { -0.004, -3.234, 2.29 }, sombre = { -0.004, -3.234, 2.408 } }, Queue1 = { corps = { 0, 1.983, 2.543 } }, Queue2 = { corps = { -0.02, 2.832, 2.928 }, second = { -0.013, 3.416, 3.203 } }, EpauleAvG = { corps = { 0.639, -1.432, 1.457 } }, CoudeAvG = { corps = { 0.753, -1.478, 0.743 } }, PatteAvG = { sombre = { 0.753, -1.683, 0.173 } }, HancheArG = { corps = { 0.639, 0.997, 1.47 } }, GenouArG = { corps = { 0.753, 1.101, 0.706 } }, PatteArG = { sombre = { 0.753, 0.734, 0.173 } }, EpauleAvD = { corps = { -0.639, -1.432, 1.456 } }, CoudeAvD = { corps = { -0.753, -1.478, 0.743 } }, PatteAvD = { sombre = { -0.753, -1.683, 0.173 } }, HancheArD = { corps = { -0.639, 0.998, 1.47 } }, GenouArD = { corps = { -0.753, 1.101, 0.706 } }, PatteArD = { sombre = { -0.753, 0.734, 0.173 } } },
	},
	salamandre = {
		h = 2.8,
		p = { Racine = { 0, 0, 0 }, Bassin = { 0, 0.279, 1.123 }, Colonne = { 0, -0.237, 1.282 }, Poitrine = { 0, -1.11, 1.302 }, Cou = { 0, -1.983, 1.361 }, Tete = { 0, -2.36, 1.183 }, Machoire = { 0, -3.054, 1.103 }, Queue1 = { 0, 0.716, 1.321 }, Queue2 = { 0.397, 1.986, 0.806 }, EpauleAvG = { 0.556, -1.824, 1.202 }, CoudeAvG = { 1.31, -1.943, 0.964 }, PatteAvG = { 1.389, -2.141, 0.151 }, HancheArG = { 0.556, 0.279, 1.202 }, GenouArG = { 1.31, 0.16, 0.964 }, PatteArG = { 1.389, -0.038, 0.151 }, EpauleAvD = { -0.556, -1.824, 1.202 }, CoudeAvD = { -1.31, -1.943, 0.964 }, PatteAvD = { -1.389, -2.141, 0.151 }, HancheArD = { -0.556, 0.279, 1.202 }, GenouArD = { -1.31, 0.16, 0.964 }, PatteArD = { -1.389, -0.038, 0.151 } },
		m = { Colonne = { corps = { 0, -0.713, 1.202 }, detail = { -0.007, -0.151, 2.224 }, second = { 0, -0.752, 0.845 }, sombre = { 0, -0.102, 2.112 } }, Poitrine = { corps = { 0, -1.586, 1.302 }, detail = { -0.009, -1.343, 2.318 }, sombre = { 0, -1.471, 2.112 } }, Cou = { corps = { 0, -2.334, 1.361 } }, Tete = { corps = { 0, -2.697, 1.321 }, detail = { 0, -3.272, 1.5 }, second = { 0, -3.391, 1.286 }, sombre = { -0.003, -3.448, 1.236 } }, Machoire = { second = { -0.003, -3.391, 1 }, sombre = { -0.003, -3.391, 1.103 } }, Queue1 = { corps = { 0.131, 1.309, 1.139 } }, Queue2 = { corps = { 0.159, 2.711, 0.813 }, detail = { 0.23, 3.736, 1.512 } }, EpauleAvG = { corps = { 0.92, -1.845, 1.12 } }, CoudeAvG = { corps = { 1.321, -2.014, 0.654 } }, PatteAvG = { sombre = { 1.389, -2.221, 0.151 } }, HancheArG = { corps = { 0.92, 0.258, 1.12 } }, GenouArG = { corps = { 1.321, 0.089, 0.654 } }, PatteArG = { sombre = { 1.389, -0.118, 0.151 } }, EpauleAvD = { corps = { -0.92, -1.845, 1.12 } }, CoudeAvD = { corps = { -1.32, -2.014, 0.656 } }, PatteAvD = { sombre = { -1.389, -2.221, 0.151 } }, HancheArD = { corps = { -0.92, 0.258, 1.12 } }, GenouArD = { corps = { -1.32, 0.089, 0.656 } }, PatteArD = { sombre = { -1.389, -0.118, 0.151 } } },
	},
	limier_de_marbre = {
		h = 4,
		p = { Racine = { 0, 0, 0 }, Bassin = { 0, 1.084, 2.127 }, Colonne = { 0, 0.46, 2.319 }, Poitrine = { 0, -0.596, 2.343 }, Cou = { 0, -1.652, 2.415 }, Tete = { 0, -2.108, 2.631 }, Machoire = { 0, -2.948, 2.535 }, Queue1 = { 0, 1.613, 2.367 }, Queue2 = { 0.24, 2.765, 1.887 }, EpauleAvG = { 0.672, -1.46, 2.031 }, CoudeAvG = { 0.792, -1.508, 1.008 }, PatteAvG = { 0.792, -1.556, 0.206 }, HancheArG = { 0.672, 1.084, 2.031 }, GenouArG = { 0.792, 1.324, 1.008 }, PatteArG = { 0.792, 0.988, 0.206 }, EpauleAvD = { -0.672, -1.46, 2.031 }, CoudeAvD = { -0.792, -1.508, 1.008 }, PatteAvD = { -0.792, -1.556, 0.206 }, HancheArD = { -0.672, 1.084, 2.031 }, GenouArD = { -0.792, 1.324, 1.008 }, PatteArD = { -0.792, 0.988, 0.206 } },
		m = { Colonne = { corps = { 0, -0.116, 2.223 }, detail = { 0, 0.507, 2.817 }, second = { 0, -0.164, 1.791 } }, Poitrine = { corps = { 0, -1.172, 2.343 }, detail = { 0, -1.052, 2.845 } }, Cou = { corps = { 0, -2.035, 2.497 } }, Tete = { corps = { 0.001, -2.516, 3.051 }, detail = { 0, -3.212, 3.015 }, second = { 0, -3.16, 3.152 }, sombre = { -0.004, -3.425, 2.696 } }, Machoire = { second = { -0.004, -3.356, 2.41 }, sombre = { -0.004, -3.356, 2.535 } }, Queue1 = { second = { 0.093, 2.177, 2.152 } }, Queue2 = { second = { 0.483, 3.334, 2.487 } }, EpauleAvG = { corps = { 0.672, -1.46, 1.529 } }, CoudeAvG = { corps = { 0.792, -1.508, 0.727 } }, PatteAvG = { sombre = { 0.792, -1.724, 0.182 } }, HancheArG = { corps = { 0.672, 1.131, 1.538 } }, GenouArG = { corps = { 0.792, 1.191, 0.7 } }, PatteArG = { sombre = { 0.792, 0.82, 0.182 } }, EpauleAvD = { corps = { -0.672, -1.46, 1.528 } }, CoudeAvD = { corps = { -0.792, -1.508, 0.727 } }, PatteAvD = { sombre = { -0.792, -1.724, 0.182 } }, HancheArD = { corps = { -0.672, 1.132, 1.539 } }, GenouArD = { corps = { -0.792, 1.191, 0.7 } }, PatteArD = { sombre = { -0.792, 0.82, 0.182 } } },
	},
}
-- <<< fin des données générées

-- squelettes.lua, Quadrupede : { articulation, parent }, parents d'abord.
local SQUELETTE = {
	{ "Bassin", "Racine" },
	{ "Colonne", "Bassin" },
	{ "Poitrine", "Colonne" },
	{ "Cou", "Poitrine" },
	{ "Tete", "Cou" },
	{ "Machoire", "Tete" },
	{ "Queue1", "Bassin" },
	{ "Queue2", "Queue1" },
}
for _, cote in { "G", "D" } do
	for _, membre in { { "Poitrine", "EpauleAv", "CoudeAv", "PatteAv" }, { "Bassin", "HancheAr", "GenouAr", "PatteAr" } } do
		local parent = membre[1]
		for i = 2, 4 do
			local nom = membre[i] .. cote
			table.insert(SQUELETTE, { nom, parent })
			parent = nom
		end
	end
end

local TOLERANCE = 0.1 -- écart maximal, en studs du modèle, entre une pièce et sa place attendue

local function point(t)
	return Vector3.new(t[1], t[2], t[3])
end

-- Repère de Blender (avant -Y, gauche +X) -> repère du jeu (avant -Z, gauche -X).
local function versJeu(v)
	return Vector3.new(-v.X, v.Z, v.Y)
end

-- Matrices 3x3 : { colonne1, colonne2, colonne3 }.
local function appliquer(m, v)
	return m[1] * v.X + m[2] * v.Y + m[3] * v.Z
end

local function appliquerTransposee(m, v)
	return Vector3.new(m[1]:Dot(v), m[2]:Dot(v), m[3]:Dot(v))
end

local function norme(m)
	return math.sqrt(m[1]:Dot(m[1]) + m[2]:Dot(m[2]) + m[3]:Dot(m[3]))
end

-- Similitude studio = cs + k.R.(blender - cb), par moindres carrés sur des paires { blender, studio }.
-- R est le facteur orthogonal de la décomposition polaire de la covariance croisée.
local function similitude(paires)
	local origine = paires[1][2] -- on travaille près de zéro : les Vector3 sont en simple précision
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
	return { r = r, k = k, residu = residu }
end

-- Maillages importés par espèce : especes[id]["Articulation__rôle"] = { MeshPart, ... }.
local function collecter()
	local especes = {}
	local archive = ServerStorage:FindFirstChild("MonstresAvantRig")
	for _, conteneur in { Workspace, ServerStorage } do
		for _, item in conteneur:GetDescendants() do
			if not item:IsA("MeshPart") or item:FindFirstChild("Soudure") then
				continue -- un maillage déjà soudé appartient à un modèle installé
			end
			if archive and item:IsDescendantOf(archive) then
				continue
			end
			local id, art, role = string.match(item.Name, "^Monstre_(.-)__(%w+)__(%a+)")
			if id then
				especes[id] = especes[id] or {}
				local cle = art .. "__" .. role
				especes[id][cle] = especes[id][cle] or {}
				table.insert(especes[id][cle], item)
			end
		end
	end
	return especes
end

local function hauteur(modele)
	local bas, haut = math.huge, -math.huge
	for _, item in modele:GetDescendants() do
		if item:IsA("BasePart") and item.Transparency < 1 then
			local cf, s = item.CFrame, item.Size
			local demi = (math.abs(cf.RightVector.Y) * s.X + math.abs(cf.UpVector.Y) * s.Y + math.abs(cf.LookVector.Y) * s.Z) / 2
			bas = math.min(bas, cf.Position.Y - demi)
			haut = math.max(haut, cf.Position.Y + demi)
		end
	end
	return haut - bas
end

-- Modèle actuel : une pièce par rôle, le rôle étant le dernier segment du nom.
local function parRole(modele)
	local roles = {}
	for _, item in modele:GetDescendants() do
		if item:IsA("BasePart") and item.Transparency < 1 then
			local role = string.match(item.Name, "_([^_]+)$") or item.Name
			local connu = roles[role]
			if not connu or item.Size.Magnitude > connu.Size.Magnitude then
				roles[role] = item
			end
		end
	end
	return roles
end

local function habiller(mesh, source)
	mesh:ClearAllChildren()
	mesh.Color = source.Color
	mesh.Material = source.Material
	mesh.MaterialVariant = source.MaterialVariant
	mesh.Reflectance = source.Reflectance
	mesh.Transparency = source.Transparency
	mesh.CastShadow = source.CastShadow
	if source:IsA("MeshPart") then
		mesh.TextureID = source.TextureID
		mesh.DoubleSided = source.DoubleSided
	end
	for _, child in source:GetChildren() do
		if child:IsA("SurfaceAppearance") or child:IsA("Texture") or child:IsA("Decal") then
			child:Clone().Parent = mesh
		end
	end
end

local function neutraliser(part)
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
end

local function construire(id, rig, trouve, ancien, sim)
	local modele = Instance.new("Model")
	modele.Name = id
	for nom, valeur in ancien:GetAttributes() do
		modele:SetAttribute(nom, valeur)
	end

	local arts = {}
	local function articulation(nom)
		local part = Instance.new("Part")
		part.Name = nom
		part.Size = Vector3.new(0.1, 0.1, 0.1)
		part.CFrame = CFrame.new(versJeu(point(rig.p[nom])))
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
	for _, os_ in SQUELETTE do
		local nom, parent = os_[1], os_[2]
		local part = articulation(nom)
		local moteur = Instance.new("Motor6D")
		moteur.Name = nom
		moteur.Part0 = arts[parent]
		moteur.Part1 = part
		moteur.C0 = arts[parent].CFrame:ToObjectSpace(part.CFrame)
		moteur.Parent = part
	end

	local roles = parRole(ancien)
	for art, parRoles in rig.m do
		for role, centre in parRoles do
			local source = trouve[art .. "__" .. role][1]
			local mesh = source:Clone()
			mesh.Name = source.Name
			habiller(mesh, roles[role])
			neutraliser(mesh)
			mesh.Anchored = false
			-- rotation importée ramenée dans le repère du jeu : C . R^-1 . rotation
			local cf = source.CFrame
			local function redresser(v)
				return versJeu(appliquerTransposee(sim.r, v))
			end
			mesh.Size = source.Size / sim.k
			mesh.CFrame = CFrame.fromMatrix(
				versJeu(point(centre)),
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

-- L'ancien modèle statique est conservé ; un rig précédent, lui, est simplement remplacé.
local function ranger(ancien)
	if ancien:FindFirstChildWhichIsA("Motor6D", true) then
		ancien:Destroy()
		return
	end
	local archive = ServerStorage:FindFirstChild("MonstresAvantRig")
	if not archive then
		archive = Instance.new("Folder")
		archive.Name = "MonstresAvantRig"
		archive.Parent = ServerStorage
	end
	if archive:FindFirstChild(ancien.Name) then
		ancien.Name ..= "_" .. os.time()
	end
	ancien.Parent = archive
end

local function installer(id, rig, trouve, visuels)
	if not trouve then
		return false, "aucun maillage importé trouvé"
	end
	local manquants, doubles, paires = {}, {}, {}
	for art, parRoles in rig.m do
		for role, centre in parRoles do
			local cle = art .. "__" .. role
			local liste = trouve[cle]
			if not liste then
				table.insert(manquants, cle)
			elseif #liste > 1 then
				table.insert(doubles, cle)
			else
				table.insert(paires, { point(centre), liste[1].CFrame.Position })
			end
		end
	end
	if #manquants > 0 then
		table.sort(manquants)
		return false, "maillages manquants : " .. table.concat(manquants, ", ")
	end
	if #doubles > 0 then
		return false, string.format("%d maillages en double (GLB importé deux fois ?)", #doubles)
	end
	local ancien = visuels and visuels:FindFirstChild(id)
	if not ancien then
		return false, "modèle actuel introuvable dans ReplicatedStorage.MonsterVisuals"
	end
	local roles = parRole(ancien)
	for _, parRoles in rig.m do
		for role in parRoles do
			if not roles[role] then
				return false, "le modèle actuel n'a pas de pièce de rôle « " .. role .. " »"
			end
		end
	end
	local sim, erreur = similitude(paires)
	if not sim then
		return false, erreur
	end
	if sim.residu > TOLERANCE then
		return false, string.format("pièces déplacées ou déformées (écart %.3f stud)", sim.residu)
	end

	local avant = hauteur(ancien)
	local modele = construire(id, rig, trouve, ancien, sim)
	ranger(ancien)
	modele.Parent = visuels
	return true,
		string.format(
			"%d maillages, échelle d'import %.4f, écart %.4f, hauteur %.2f (ancien : %.2f)",
			#paires,
			sim.k,
			sim.residu,
			hauteur(modele),
			avant
		)
end

local especes = collecter()
local visuels = ReplicatedStorage:FindFirstChild("MonsterVisuals")
local ids = {}
for id in RIGS do
	table.insert(ids, id)
end
table.sort(ids)

local lignes, installes = {}, 0
for _, id in ids do
	local ok, ran, detail = pcall(installer, id, RIGS[id], especes[id], visuels)
	if not ok then
		ran, detail = false, "erreur : " .. tostring(ran)
	end
	if ran then
		installes += 1
	end
	table.insert(lignes, string.format("%s %s : %s", ran and "[ok]" or "[--]", id, detail))
end
pcall(function()
	ChangeHistoryService:SetWaypoint("Rigs des quadrupèdes")
end)

table.insert(lignes, 1, string.format("Rigs des quadrupèdes : %d / %d installés", installes, #ids))
table.insert(lignes, "Le modèle importé n'a pas été touché : le supprimer après vérification.")
return table.concat(lignes, "\n")
