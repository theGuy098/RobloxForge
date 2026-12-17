--!strict
-- Généré par art/blender/monsters.py : ne pas modifier à la main.
-- Quadrupèdes : pivots des articulations (squelettes.lua) et centres des maillages
-- « Monstre_<id>__<Articulation>__<rôle> ».
--
-- Repère de Blender, propre à chaque modèle : 1 unité = 1 stud, Z vers le haut, le monstre
-- regarde vers -Y, sa gauche est +X, origine = Racine (au sol, au centre du monstre).
-- Vers le repère du jeu (types.lua : avant -Z, haut +Y, gauche -X) : Vector3.new(-x, z, y).

export type Point = { number } -- { x, y, z }
export type Rig = {
	hauteur: number,
	pivots: { [string]: Point },
	parties: { [string]: { [string]: Point } }, -- articulation -> rôle -> centre
}

local Rigs: { [string]: Rig } = {
	rat_des_cales = {
		hauteur = 1.9,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.512, 1.004 },
			Colonne = { 0, 0.217, 1.095 },
			Poitrine = { 0, -0.281, 1.106 },
			Cou = { 0, -0.78, 1.14 },
			Tete = { 0, -0.996, 1.242 },
			Machoire = { 0, -1.392, 1.197 },
			Queue1 = { 0, 0.762, 1.118 },
			Queue2 = { 0.113, 1.306, 0.891 },
			EpauleAvG = { 0.317, -0.69, 0.959 },
			CoudeAvG = { 0.374, -0.712, 0.476 },
			PatteAvG = { 0.374, -0.735, 0.097 },
			HancheArG = { 0.317, 0.512, 0.959 },
			GenouArG = { 0.374, 0.626, 0.476 },
			PatteArG = { 0.374, 0.467, 0.097 },
			EpauleAvD = { -0.317, -0.69, 0.959 },
			CoudeAvD = { -0.374, -0.712, 0.476 },
			PatteAvD = { -0.374, -0.735, 0.097 },
			HancheArD = { -0.317, 0.512, 0.959 },
			GenouArD = { -0.374, 0.626, 0.476 },
			PatteArD = { -0.374, 0.467, 0.097 },
		},
		parties = {
			Colonne = {
				corps = { 0, -0.055, 1.05 },
				second = { 0, -0.077, 0.846 },
			},
			Poitrine = {
				corps = { 0, -0.553, 1.106 },
			},
			Cou = {
				corps = { 0, -0.961, 1.179 },
			},
			Tete = {
				corps = { 0, -1.188, 1.322 },
				ivoire = { 0, -1.517, 1.424 },
				second = { 0, -1.472, 1.549 },
				sombre = { 0, -1.617, 1.334 },
			},
			Machoire = {
				second = { -0.002, -1.585, 1.138 },
				sombre = { -0.002, -1.585, 1.197 },
			},
			Queue1 = {
				second = { 0.044, 1.028, 1.016 },
			},
			Queue2 = {
				second = { 0.228, 1.574, 1.174 },
			},
			EpauleAvG = {
				corps = { 0.317, -0.69, 0.722 },
			},
			CoudeAvG = {
				corps = { 0.374, -0.712, 0.343 },
			},
			PatteAvG = {
				sombre = { 0.374, -0.814, 0.086 },
			},
			HancheArG = {
				corps = { 0.317, 0.534, 0.727 },
			},
			GenouArG = {
				corps = { 0.374, 0.562, 0.331 },
			},
			PatteArG = {
				sombre = { 0.374, 0.387, 0.086 },
			},
			EpauleAvD = {
				corps = { -0.317, -0.69, 0.722 },
			},
			CoudeAvD = {
				corps = { -0.374, -0.712, 0.343 },
			},
			PatteAvD = {
				sombre = { -0.374, -0.814, 0.086 },
			},
			HancheArD = {
				corps = { -0.317, 0.534, 0.727 },
			},
			GenouArD = {
				corps = { -0.374, 0.562, 0.331 },
			},
			PatteArD = {
				sombre = { -0.374, 0.387, 0.086 },
			},
		},
	},
	rainette_perlee = {
		hauteur = 1.8,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.918, 0.957 },
			Colonne = { 0, 0.637, 1.043 },
			Poitrine = { 0, 0.162, 1.054 },
			Cou = { 0, -0.313, 1.087 },
			Tete = { 0, -0.518, 1.184 },
			Machoire = { 0, -0.897, 1.141 },
			Queue1 = { 0, 1.156, 1.065 },
			Queue2 = { 0, 1.264, 1.184 },
			EpauleAvG = { 0.302, -0.227, 0.914 },
			CoudeAvG = { 0.356, -0.248, 0.454 },
			PatteAvG = { 0.356, -0.27, 0.093 },
			HancheArG = { 0.302, 0.918, 0.914 },
			GenouArG = { 0.356, 1.026, 0.454 },
			PatteArG = { 0.356, 0.875, 0.093 },
			EpauleAvD = { -0.302, -0.227, 0.914 },
			CoudeAvD = { -0.356, -0.248, 0.454 },
			PatteAvD = { -0.356, -0.27, 0.093 },
			HancheArD = { -0.302, 0.918, 0.914 },
			GenouArD = { -0.356, 1.026, 0.454 },
			PatteArD = { -0.356, 0.875, 0.093 },
		},
		parties = {
			Colonne = {
				corps = { 0, 0.378, 1 },
				second = { 0, 0.357, 0.806 },
			},
			Poitrine = {
				corps = { 0, -0.097, 1.054 },
			},
			Cou = {
				corps = { 0, -0.486, 1.124 },
			},
			Tete = {
				corps = { 0, -0.702, 1.373 },
				ivoire = { 0, -1.015, 1.357 },
				second = { 0, -0.992, 1.419 },
				sombre = { 0, -1.111, 1.271 },
			},
			Machoire = {
				second = { -0.002, -1.08, 1.085 },
				sombre = { -0.002, -1.08, 1.141 },
			},
			Queue1 = {
				corps = { 0, 1.235, 1.157 },
			},
			EpauleAvG = {
				corps = { 0.302, -0.227, 0.69 },
			},
			CoudeAvG = {
				corps = { 0.356, -0.248, 0.352 },
			},
			PatteAvG = {
				sombre = { 0.356, -0.346, 0.082 },
			},
			HancheArG = {
				corps = { 0.302, 0.924, 0.696 },
			},
			GenouArG = {
				corps = { 0.356, 0.973, 0.335 },
			},
			PatteArG = {
				sombre = { 0.356, 0.799, 0.082 },
			},
			EpauleAvD = {
				corps = { -0.302, -0.227, 0.69 },
			},
			CoudeAvD = {
				corps = { -0.356, -0.248, 0.352 },
			},
			PatteAvD = {
				sombre = { -0.356, -0.346, 0.082 },
			},
			HancheArD = {
				corps = { -0.302, 0.924, 0.697 },
			},
			GenouArD = {
				corps = { -0.356, 0.973, 0.335 },
			},
			PatteArD = {
				sombre = { -0.356, 0.799, 0.082 },
			},
		},
	},
	tamanoir_des_marees = {
		hauteur = 3.3,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.449, 1.769 },
			Colonne = { 0, -0.364, 2.019 },
			Poitrine = { 0, -1.739, 2.05 },
			Cou = { 0, -3.114, 2.144 },
			Tete = { 0, -3.707, 1.862 },
			Machoire = { 0, -4.801, 1.737 },
			Queue1 = { 0, 1.136, 2.081 },
			Queue2 = { 0.625, 3.136, 1.269 },
			EpauleAvG = { 0.875, -2.864, 1.894 },
			CoudeAvG = { 2.062, -3.051, 1.519 },
			PatteAvG = { 2.188, -3.364, 0.237 },
			HancheArG = { 0.875, 0.449, 1.894 },
			GenouArG = { 2.062, 0.261, 1.519 },
			PatteArG = { 2.188, -0.051, 0.237 },
			EpauleAvD = { -0.875, -2.864, 1.894 },
			CoudeAvD = { -2.062, -3.051, 1.519 },
			PatteAvD = { -2.188, -3.364, 0.237 },
			HancheArD = { -0.875, 0.449, 1.894 },
			GenouArD = { -2.062, 0.261, 1.519 },
			PatteArD = { -2.188, -0.051, 0.237 },
		},
		parties = {
			Colonne = {
				corps = { 0, -1.114, 1.894 },
				second = { 0, -1.176, 1.331 },
			},
			Poitrine = {
				corps = { 0, -2.489, 2.05 },
			},
			Cou = {
				corps = { 0, -3.667, 2.144 },
			},
			Tete = {
				corps = { 0, -4.239, 2.081 },
				ivoire = { 0, -5.145, 2.363 },
				second = { 0, -5.332, 2.025 },
				sombre = { 0, -5.421, 2.114 },
			},
			Machoire = {
				ivoire = { -0.008, -5.819, 1.983 },
				second = { -0.005, -5.332, 1.575 },
				sombre = { -0.005, -5.332, 1.737 },
			},
			Queue1 = {
				corps = { 0.207, 2.071, 1.794 },
			},
			Queue2 = {
				corps = { 0.25, 4.278, 1.28 },
				detail = { 0.363, 5.894, 2.381 },
			},
			EpauleAvG = {
				corps = { 1.449, -2.897, 1.764 },
			},
			CoudeAvG = {
				corps = { 2.08, -3.164, 1.03 },
			},
			PatteAvG = {
				sombre = { 2.188, -3.489, 0.238 },
			},
			HancheArG = {
				corps = { 1.449, 0.415, 1.764 },
			},
			GenouArG = {
				corps = { 2.08, 0.149, 1.03 },
			},
			PatteArG = {
				sombre = { 2.188, -0.176, 0.238 },
			},
			EpauleAvD = {
				corps = { -1.449, -2.897, 1.764 },
			},
			CoudeAvD = {
				corps = { -2.08, -3.163, 1.033 },
			},
			PatteAvD = {
				sombre = { -2.188, -3.489, 0.238 },
			},
			HancheArD = {
				corps = { -1.449, 0.415, 1.764 },
			},
			GenouArD = {
				corps = { -2.08, 0.149, 1.033 },
			},
			PatteArD = {
				sombre = { -2.188, -0.176, 0.238 },
			},
		},
	},
	ours_brumeux = {
		hauteur = 2.7,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 1.377, 1.436 },
			Colonne = { 0, 0.956, 1.565 },
			Poitrine = { 0, 0.243, 1.581 },
			Cou = { 0, -0.47, 1.63 },
			Tete = { 0, -0.778, 1.776 },
			Machoire = { 0, -1.345, 1.711 },
			Queue1 = { 0, 1.734, 1.598 },
			Queue2 = { 0, 1.896, 1.776 },
			EpauleAvG = { 0.454, -0.34, 1.371 },
			CoudeAvG = { 0.535, -0.373, 0.681 },
			PatteAvG = { 0.535, -0.405, 0.139 },
			HancheArG = { 0.454, 1.377, 1.371 },
			GenouArG = { 0.535, 1.539, 0.681 },
			PatteArG = { 0.535, 1.312, 0.139 },
			EpauleAvD = { -0.454, -0.34, 1.371 },
			CoudeAvD = { -0.535, -0.373, 0.681 },
			PatteAvD = { -0.535, -0.405, 0.139 },
			HancheArD = { -0.454, 1.377, 1.371 },
			GenouArD = { -0.535, 1.539, 0.681 },
			PatteArD = { -0.535, 1.312, 0.139 },
		},
		parties = {
			Colonne = {
				corps = { 0, 0.567, 1.5 },
				second = { 0, 0.535, 1.209 },
			},
			Poitrine = {
				corps = { 0, -0.146, 1.581 },
			},
			Cou = {
				corps = { 0, -0.729, 1.686 },
			},
			Tete = {
				corps = { 0, -1.053, 2.06 },
				ivoire = { 0, -1.523, 2.035 },
				second = { 0, -1.488, 2.128 },
				sombre = { 0, -1.666, 1.906 },
			},
			Machoire = {
				second = { -0.003, -1.62, 1.627 },
				sombre = { -0.003, -1.62, 1.711 },
			},
			Queue1 = {
				corps = { 0, 1.852, 1.736 },
			},
			EpauleAvG = {
				corps = { 0.454, -0.34, 1.035 },
			},
			CoudeAvG = {
				corps = { 0.535, -0.373, 0.528 },
			},
			PatteAvG = {
				sombre = { 0.535, -0.518, 0.123 },
			},
			HancheArG = {
				corps = { 0.454, 1.386, 1.044 },
			},
			GenouArG = {
				corps = { 0.535, 1.46, 0.502 },
			},
			PatteArG = {
				sombre = { 0.535, 1.199, 0.123 },
			},
			EpauleAvD = {
				corps = { -0.454, -0.34, 1.035 },
			},
			CoudeAvD = {
				corps = { -0.535, -0.373, 0.528 },
			},
			PatteAvD = {
				sombre = { -0.535, -0.518, 0.123 },
			},
			HancheArD = {
				corps = { -0.454, 1.386, 1.045 },
			},
			GenouArD = {
				corps = { -0.535, 1.46, 0.502 },
			},
			PatteArD = {
				sombre = { -0.535, 1.199, 0.123 },
			},
		},
	},
	mangouste_salee = {
		hauteur = 2.7,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 1.217, 1.268 },
			Colonne = { 0, 0.845, 1.383 },
			Poitrine = { 0, 0.215, 1.397 },
			Cou = { 0, -0.415, 1.44 },
			Tete = { 0, -0.687, 1.569 },
			Machoire = { 0, -1.188, 1.512 },
			Queue1 = { 0, 1.532, 1.411 },
			Queue2 = { 0, 1.675, 1.569 },
			EpauleAvG = { 0.401, -0.301, 1.211 },
			CoudeAvG = { 0.472, -0.329, 0.601 },
			PatteAvG = { 0.472, -0.358, 0.123 },
			HancheArG = { 0.401, 1.217, 1.211 },
			GenouArG = { 0.472, 1.36, 0.601 },
			PatteArG = { 0.472, 1.16, 0.123 },
			EpauleAvD = { -0.401, -0.301, 1.211 },
			CoudeAvD = { -0.472, -0.329, 0.601 },
			PatteAvD = { -0.472, -0.358, 0.123 },
			HancheArD = { -0.401, 1.217, 1.211 },
			GenouArD = { -0.472, 1.36, 0.601 },
			PatteArD = { -0.472, 1.16, 0.123 },
		},
		parties = {
			Colonne = {
				corps = { 0, 0.501, 1.326 },
				second = { 0, 0.472, 1.068 },
			},
			Poitrine = {
				corps = { 0, -0.129, 1.397 },
			},
			Cou = {
				corps = { 0, -0.644, 1.489 },
			},
			Tete = {
				corps = { 0, -0.93, 1.977 },
				ivoire = { 0, -1.346, 1.798 },
				second = { 0, -1.314, 1.981 },
				sombre = { 0, -1.472, 1.684 },
			},
			Machoire = {
				second = { -0.002, -1.431, 1.437 },
				sombre = { -0.002, -1.431, 1.212 },
			},
			Queue1 = {
				corps = { 0, 1.636, 1.534 },
			},
			EpauleAvG = {
				corps = { 0.401, -0.301, 0.915 },
			},
			CoudeAvG = {
				corps = { 0.472, -0.329, 0.467 },
			},
			PatteAvG = {
				sombre = { 0.472, -0.458, 0.109 },
			},
			HancheArG = {
				corps = { 0.401, 1.224, 0.923 },
			},
			GenouArG = {
				corps = { 0.472, 1.29, 0.443 },
			},
			PatteArG = {
				sombre = { 0.472, 1.059, 0.109 },
			},
			EpauleAvD = {
				corps = { -0.401, -0.301, 0.914 },
			},
			CoudeAvD = {
				corps = { -0.472, -0.329, 0.467 },
			},
			PatteAvD = {
				sombre = { -0.472, -0.458, 0.109 },
			},
			HancheArD = {
				corps = { -0.401, 1.225, 0.923 },
			},
			GenouArD = {
				corps = { -0.472, 1.29, 0.443 },
			},
			PatteArD = {
				sombre = { -0.472, 1.059, 0.109 },
			},
		},
	},
	ours_de_l_ecume = {
		hauteur = 2.5,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.897, 0.935 },
			Colonne = { 0, 0.623, 1.02 },
			Poitrine = { 0, 0.158, 1.03 },
			Cou = { 0, -0.306, 1.062 },
			Tete = { 0, -0.507, 1.157 },
			Machoire = { 0, -0.876, 1.115 },
			Queue1 = { 0, 1.129, 1.041 },
			Queue2 = { 0, 1.235, 1.157 },
			EpauleAvG = { 0.296, -0.222, 0.893 },
			CoudeAvG = { 0.348, -0.243, 0.443 },
			PatteAvG = { 0.348, -0.264, 0.091 },
			HancheArG = { 0.296, 0.897, 0.893 },
			GenouArG = { 0.348, 1.003, 0.443 },
			PatteArG = { 0.348, 0.855, 0.091 },
			EpauleAvD = { -0.296, -0.222, 0.893 },
			CoudeAvD = { -0.348, -0.243, 0.443 },
			PatteAvD = { -0.348, -0.264, 0.091 },
			HancheArD = { -0.296, 0.897, 0.893 },
			GenouArD = { -0.348, 1.003, 0.443 },
			PatteArD = { -0.348, 0.855, 0.091 },
		},
		parties = {
			Colonne = {
				corps = { 0, 0.369, 0.977 },
				detail = { -0.004, 0.668, 1.521 },
				second = { 0, 0.348, 1.109 },
			},
			Poitrine = {
				corps = { 0, -0.095, 1.03 },
				detail = { -0.005, 0.034, 1.571 },
				second = { 0, 0.055, 1.508 },
			},
			Cou = {
				corps = { 0, -0.475, 1.098 },
				second = { 0, -0.307, 1.487 },
			},
			Tete = {
				corps = { 0, -0.686, 1.231 },
				detail = { 0, -0.992, 1.326 },
				second = { 0, -0.847, 1.807 },
				sombre = { -0.002, -1.085, 1.185 },
			},
			Machoire = {
				second = { -0.002, -1.055, 1.06 },
				sombre = { -0.002, -1.055, 1.115 },
			},
			Queue1 = {
				corps = { 0, 1.206, 1.131 },
			},
			EpauleAvG = {
				corps = { 0.296, -0.222, 0.674 },
			},
			CoudeAvG = {
				corps = { 0.348, -0.243, 0.344 },
			},
			PatteAvG = {
				sombre = { 0.348, -0.338, 0.08 },
			},
			HancheArG = {
				corps = { 0.296, 0.903, 0.68 },
			},
			GenouArG = {
				corps = { 0.348, 0.951, 0.327 },
			},
			PatteArG = {
				sombre = { 0.348, 0.781, 0.08 },
			},
			EpauleAvD = {
				corps = { -0.296, -0.222, 0.674 },
			},
			CoudeAvD = {
				corps = { -0.348, -0.243, 0.344 },
			},
			PatteAvD = {
				sombre = { -0.348, -0.338, 0.08 },
			},
			HancheArD = {
				corps = { -0.296, 0.903, 0.681 },
			},
			GenouArD = {
				corps = { -0.348, 0.951, 0.327 },
			},
			PatteArD = {
				sombre = { -0.348, 0.781, 0.08 },
			},
		},
	},
	rainette_du_phare = {
		hauteur = 2.9,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 1.009, 1.052 },
			Colonne = { 0, 0.701, 1.147 },
			Poitrine = { 0, 0.178, 1.159 },
			Cou = { 0, -0.344, 1.195 },
			Tete = { 0, -0.57, 1.302 },
			Machoire = { 0, -0.986, 1.254 },
			Queue1 = { 0, 1.271, 1.171 },
			Queue2 = { 0, 1.389, 1.302 },
			EpauleAvG = { 0.333, -0.249, 1.005 },
			CoudeAvG = { 0.392, -0.273, 0.499 },
			PatteAvG = { 0.392, -0.297, 0.102 },
			HancheArG = { 0.333, 1.009, 1.005 },
			GenouArG = { 0.392, 1.128, 0.499 },
			PatteArG = { 0.392, 0.962, 0.102 },
			EpauleAvD = { -0.333, -0.249, 1.005 },
			CoudeAvD = { -0.392, -0.273, 0.499 },
			PatteAvD = { -0.392, -0.297, 0.102 },
			HancheArD = { -0.333, 1.009, 1.005 },
			GenouArD = { -0.392, 1.128, 0.499 },
			PatteArD = { -0.392, 0.962, 0.102 },
		},
		parties = {
			Colonne = {
				corps = { 0, 0.416, 1.1 },
				detail = { 0, 0.692, 1.552 },
				second = { 0, 0.392, 0.886 },
			},
			Poitrine = {
				corps = { 0, -0.107, 1.159 },
				detail = { 0, 0.039, 1.58 },
			},
			Cou = {
				corps = { 0, -0.534, 1.235 },
			},
			Tete = {
				corps = { 0, -0.772, 1.385 },
				detail = { 0, -0.906, 2.165 },
				second = { 0, -0.954, 2.033 },
				sombre = { -0.002, -1.221, 1.334 },
			},
			Machoire = {
				second = { -0.002, -1.188, 1.192 },
				sombre = { -0.002, -1.188, 1.254 },
			},
			Queue1 = {
				corps = { 0, 1.357, 1.272 },
			},
			EpauleAvG = {
				corps = { 0.333, -0.249, 0.759 },
			},
			CoudeAvG = {
				corps = { 0.392, -0.273, 0.387 },
			},
			PatteAvG = {
				sombre = { 0.392, -0.38, 0.09 },
			},
			HancheArG = {
				corps = { 0.333, 1.016, 0.765 },
			},
			GenouArG = {
				corps = { 0.392, 1.07, 0.368 },
			},
			PatteArG = {
				sombre = { 0.392, 0.879, 0.09 },
			},
			EpauleAvD = {
				corps = { -0.333, -0.249, 0.758 },
			},
			CoudeAvD = {
				corps = { -0.392, -0.273, 0.387 },
			},
			PatteAvD = {
				sombre = { -0.392, -0.38, 0.09 },
			},
			HancheArD = {
				corps = { -0.333, 1.016, 0.766 },
			},
			GenouArD = {
				corps = { -0.392, 1.07, 0.368 },
			},
			PatteArD = {
				sombre = { -0.392, 0.879, 0.09 },
			},
		},
	},
	chat_des_marees = {
		hauteur = 2.7,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.63, 1.236 },
			Colonne = { 0, 0.268, 1.348 },
			Poitrine = { 0, -0.346, 1.362 },
			Cou = { 0, -0.96, 1.404 },
			Tete = { 0, -1.225, 1.529 },
			Machoire = { 0, -1.714, 1.473 },
			Queue1 = { 0, 0.937, 1.376 },
			Queue2 = { 0.14, 1.607, 1.097 },
			EpauleAvG = { 0.391, -0.849, 1.18 },
			CoudeAvG = { 0.46, -0.877, 0.586 },
			PatteAvG = { 0.46, -0.904, 0.12 },
			HancheArG = { 0.391, 0.63, 1.18 },
			GenouArG = { 0.46, 0.77, 0.586 },
			PatteArG = { 0.46, 0.575, 0.12 },
			EpauleAvD = { -0.391, -0.849, 1.18 },
			CoudeAvD = { -0.46, -0.877, 0.586 },
			PatteAvD = { -0.46, -0.904, 0.12 },
			HancheArD = { -0.391, 0.63, 1.18 },
			GenouArD = { -0.46, 0.77, 0.586 },
			PatteArD = { -0.46, 0.575, 0.12 },
		},
		parties = {
			Colonne = {
				corps = { 0, -0.067, 1.292 },
				detail = { 0.047, 0.493, 2.097 },
				second = { 0, -0.095, 1.041 },
			},
			Poitrine = {
				corps = { 0, -0.681, 1.362 },
				detail = { -0.006, -0.592, 2.219 },
			},
			Cou = {
				corps = { 0, -1.183, 1.452 },
			},
			Tete = {
				corps = { 0, -1.463, 1.627 },
				detail = { 0, -1.867, 1.753 },
				second = { 0, -1.951, 1.602 },
				sombre = { -0.002, -1.991, 1.567 },
			},
			Machoire = {
				second = { -0.002, -1.951, 1.401 },
				sombre = { -0.002, -1.951, 1.473 },
			},
			Queue1 = {
				second = { 0.054, 1.265, 1.251 },
			},
			Queue2 = {
				second = { 0.281, 1.938, 1.445 },
			},
			EpauleAvG = {
				corps = { 0.391, -0.849, 0.889 },
			},
			CoudeAvG = {
				corps = { 0.46, -0.877, 0.423 },
			},
			PatteAvG = {
				sombre = { 0.46, -1.002, 0.106 },
			},
			HancheArG = {
				corps = { 0.391, 0.657, 0.894 },
			},
			GenouArG = {
				corps = { 0.46, 0.692, 0.407 },
			},
			PatteArG = {
				sombre = { 0.46, 0.477, 0.106 },
			},
			EpauleAvD = {
				corps = { -0.391, -0.849, 0.888 },
			},
			CoudeAvD = {
				corps = { -0.46, -0.877, 0.423 },
			},
			PatteAvD = {
				sombre = { -0.46, -1.002, 0.106 },
			},
			HancheArD = {
				corps = { -0.391, 0.658, 0.895 },
			},
			GenouArD = {
				corps = { -0.46, 0.692, 0.407 },
			},
			PatteArD = {
				sombre = { -0.46, 0.477, 0.106 },
			},
		},
	},
	cerf_du_phare = {
		hauteur = 2.7,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 1.217, 1.268 },
			Colonne = { 0, 0.845, 1.383 },
			Poitrine = { 0, 0.215, 1.397 },
			Cou = { 0, -0.415, 1.44 },
			Tete = { 0, -0.687, 1.569 },
			Machoire = { 0, -1.188, 1.512 },
			Queue1 = { 0, 1.532, 1.411 },
			Queue2 = { 0, 1.675, 1.569 },
			EpauleAvG = { 0.401, -0.301, 1.211 },
			CoudeAvG = { 0.472, -0.329, 0.601 },
			PatteAvG = { 0.472, -0.358, 0.123 },
			HancheArG = { 0.401, 1.217, 1.211 },
			GenouArG = { 0.472, 1.36, 0.601 },
			PatteArG = { 0.472, 1.16, 0.123 },
			EpauleAvD = { -0.401, -0.301, 1.211 },
			CoudeAvD = { -0.472, -0.329, 0.601 },
			PatteAvD = { -0.472, -0.358, 0.123 },
			HancheArD = { -0.401, 1.217, 1.211 },
			GenouArD = { -0.472, 1.36, 0.601 },
			PatteArD = { -0.472, 1.16, 0.123 },
		},
		parties = {
			Colonne = {
				corps = { 0, 0.501, 1.326 },
				second = { 0, 0.472, 1.504 },
			},
			Poitrine = {
				corps = { 0, -0.129, 1.397 },
				second = { 0, 0.075, 2.045 },
			},
			Cou = {
				corps = { 0, -0.644, 1.489 },
				second = { 0, -0.417, 2.017 },
			},
			Tete = {
				corps = { 0, -0.93, 1.977 },
				ivoire = { 0, -0.721, 2.163 },
				second = { 0, -1.149, 1.981 },
				sombre = { 0, -1.472, 1.684 },
			},
			Machoire = {
				second = { -0.002, -1.431, 1.437 },
				sombre = { -0.002, -1.431, 1.512 },
			},
			Queue1 = {
				corps = { 0, 1.636, 1.534 },
			},
			EpauleAvG = {
				corps = { 0.401, -0.301, 0.915 },
			},
			CoudeAvG = {
				corps = { 0.472, -0.329, 0.467 },
			},
			PatteAvG = {
				sombre = { 0.472, -0.458, 0.109 },
			},
			HancheArG = {
				corps = { 0.401, 1.224, 0.923 },
			},
			GenouArG = {
				corps = { 0.472, 1.29, 0.443 },
			},
			PatteArG = {
				sombre = { 0.472, 1.059, 0.109 },
			},
			EpauleAvD = {
				corps = { -0.401, -0.301, 0.914 },
			},
			CoudeAvD = {
				corps = { -0.472, -0.329, 0.467 },
			},
			PatteAvD = {
				sombre = { -0.472, -0.458, 0.109 },
			},
			HancheArD = {
				corps = { -0.401, 1.225, 0.923 },
			},
			GenouArD = {
				corps = { -0.472, 1.29, 0.443 },
			},
			PatteArD = {
				sombre = { -0.472, 1.059, 0.109 },
			},
		},
	},
	singe_des_recifs = {
		hauteur = 2.6,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 1.142, 1.19 },
			Colonne = { 0, 0.793, 1.298 },
			Poitrine = { 0, 0.202, 1.311 },
			Cou = { 0, -0.39, 1.352 },
			Tete = { 0, -0.645, 1.473 },
			Machoire = { 0, -1.115, 1.419 },
			Queue1 = { 0, 1.438, 1.325 },
			Queue2 = { 0, 1.572, 1.473 },
			EpauleAvG = { 0.376, -0.282, 1.137 },
			CoudeAvG = { 0.443, -0.309, 0.564 },
			PatteAvG = { 0.443, -0.336, 0.116 },
			HancheArG = { 0.376, 1.142, 1.137 },
			GenouArG = { 0.443, 1.277, 0.564 },
			PatteArG = { 0.443, 1.088, 0.116 },
			EpauleAvD = { -0.376, -0.282, 1.137 },
			CoudeAvD = { -0.443, -0.309, 0.564 },
			PatteAvD = { -0.443, -0.336, 0.116 },
			HancheArD = { -0.376, 1.142, 1.137 },
			GenouArD = { -0.443, 1.277, 0.564 },
			PatteArD = { -0.443, 1.088, 0.116 },
		},
		parties = {
			Colonne = {
				corps = { 0, 0.47, 1.244 },
				detail = { 0.045, 1.02, 2.019 },
				second = { 0, 0.443, 1.002 },
			},
			Poitrine = {
				corps = { 0, -0.121, 1.311 },
				detail = { 0.023, -0.047, 2.161 },
			},
			Cou = {
				corps = { 0, -0.604, 1.398 },
			},
			Tete = {
				corps = { 0, -0.873, 1.856 },
				detail = { 0, -1.263, 1.688 },
				second = { 0, -1.234, 1.859 },
				sombre = { -0.002, -1.382, 1.509 },
			},
			Machoire = {
				second = { -0.002, -1.344, 1.349 },
				sombre = { -0.002, -1.344, 1.138 },
			},
			Queue1 = {
				corps = { 0, 1.536, 1.439 },
			},
			EpauleAvG = {
				corps = { 0.376, -0.282, 0.858 },
			},
			CoudeAvG = {
				corps = { 0.443, -0.309, 0.438 },
			},
			PatteAvG = {
				sombre = { 0.443, -0.43, 0.102 },
			},
			HancheArG = {
				corps = { 0.376, 1.149, 0.866 },
			},
			GenouArG = {
				corps = { 0.443, 1.211, 0.416 },
			},
			PatteArG = {
				sombre = { 0.443, 0.994, 0.102 },
			},
			EpauleAvD = {
				corps = { -0.376, -0.282, 0.858 },
			},
			CoudeAvD = {
				corps = { -0.443, -0.309, 0.438 },
			},
			PatteAvD = {
				sombre = { -0.443, -0.43, 0.102 },
			},
			HancheArD = {
				corps = { -0.376, 1.15, 0.866 },
			},
			GenouArD = {
				corps = { -0.443, 1.211, 0.416 },
			},
			PatteArD = {
				sombre = { -0.443, 0.994, 0.102 },
			},
		},
	},
	loup_gris = {
		hauteur = 3.4,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.882, 1.808 },
			Colonne = { 0, 0.351, 1.971 },
			Poitrine = { 0, -0.547, 1.991 },
			Cou = { 0, -1.444, 2.053 },
			Tete = { 0, -1.832, 2.236 },
			Machoire = { 0, -2.546, 2.155 },
			Queue1 = { 0, 1.33, 2.012 },
			Queue2 = { 0, 2.024, 2.318 },
			EpauleAvG = { 0.571, -1.281, 1.726 },
			CoudeAvG = { 0.673, -1.322, 0.857 },
			PatteAvG = { 0.673, -1.363, 0.175 },
			HancheArG = { 0.571, 0.882, 1.726 },
			GenouArG = { 0.673, 1.086, 0.857 },
			PatteArG = { 0.673, 0.8, 0.175 },
			EpauleAvD = { -0.571, -1.281, 1.726 },
			CoudeAvD = { -0.673, -1.322, 0.857 },
			PatteAvD = { -0.673, -1.363, 0.175 },
			HancheArD = { -0.571, 0.882, 1.726 },
			GenouArD = { -0.673, 1.086, 0.857 },
			PatteArD = { -0.673, 0.8, 0.175 },
		},
		parties = {
			Colonne = {
				corps = { 0, -0.139, 1.889 },
				second = { 0, -0.179, 2.144 },
			},
			Poitrine = {
				corps = { 0, -1.036, 1.991 },
				second = { 0, -0.746, 2.914 },
			},
			Cou = {
				corps = { 0, -1.77, 2.123 },
				second = { 0, -1.447, 2.876 },
			},
			Tete = {
				corps = { 0, -2.179, 2.594 },
				ivoire = { 0, -2.771, 2.563 },
				second = { 0, -2.49, 2.703 },
				sombre = { 0, -2.951, 2.4 },
			},
			Machoire = {
				second = { -0.003, -2.893, 2.049 },
				sombre = { -0.003, -2.893, 2.155 },
			},
			Queue1 = {
				corps = { 0, 1.774, 2.275 },
			},
			Queue2 = {
				corps = { -0.018, 2.534, 2.62 },
				second = { -0.011, 3.056, 2.866 },
			},
			EpauleAvG = {
				corps = { 0.571, -1.281, 1.304 },
			},
			CoudeAvG = {
				corps = { 0.673, -1.322, 0.665 },
			},
			PatteAvG = {
				sombre = { 0.673, -1.506, 0.155 },
			},
			HancheArG = {
				corps = { 0.571, 0.892, 1.315 },
			},
			GenouArG = {
				corps = { 0.673, 0.985, 0.632 },
			},
			PatteArG = {
				sombre = { 0.673, 0.657, 0.155 },
			},
			EpauleAvD = {
				corps = { -0.571, -1.281, 1.303 },
			},
			CoudeAvD = {
				corps = { -0.673, -1.322, 0.665 },
			},
			PatteAvD = {
				sombre = { -0.673, -1.506, 0.155 },
			},
			HancheArD = {
				corps = { -0.571, 0.893, 1.316 },
			},
			GenouArD = {
				corps = { -0.673, 0.985, 0.632 },
			},
			PatteArD = {
				sombre = { -0.673, 0.657, 0.155 },
			},
		},
	},
	mulot_meunier = {
		hauteur = 2.2,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.597, 1.163 },
			Colonne = { 0, 0.255, 1.268 },
			Poitrine = { 0, -0.322, 1.281 },
			Cou = { 0, -0.9, 1.321 },
			Tete = { 0, -1.149, 1.439 },
			Machoire = { 0, -1.608, 1.386 },
			Queue1 = { 0, 0.886, 1.294 },
			Queue2 = { 0.131, 1.516, 1.032 },
			EpauleAvG = { 0.368, -0.795, 1.111 },
			CoudeAvG = { 0.433, -0.821, 0.551 },
			PatteAvG = { 0.433, -0.847, 0.113 },
			HancheArG = { 0.368, 0.597, 1.111 },
			GenouArG = { 0.433, 0.728, 0.551 },
			PatteArG = { 0.433, 0.544, 0.113 },
			EpauleAvD = { -0.368, -0.795, 1.111 },
			CoudeAvD = { -0.433, -0.821, 0.551 },
			PatteAvD = { -0.433, -0.847, 0.113 },
			HancheArD = { -0.368, 0.597, 1.111 },
			GenouArD = { -0.433, 0.728, 0.551 },
			PatteArD = { -0.433, 0.544, 0.113 },
		},
		parties = {
			Colonne = {
				corps = { 0, -0.06, 1.216 },
				second = { 0, -0.086, 0.979 },
			},
			Poitrine = {
				corps = { 0, -0.637, 1.281 },
			},
			Cou = {
				corps = { 0, -1.109, 1.366 },
			},
			Tete = {
				corps = { 0, -1.372, 1.531 },
				ivoire = { 0, -1.753, 1.649 },
				second = { 0, -1.7, 1.793 },
				sombre = { 0, -1.869, 1.544 },
			},
			Machoire = {
				ivoire = { -0.003, -2.036, 1.489 },
				second = { -0.002, -1.832, 1.318 },
				sombre = { -0.002, -1.832, 1.386 },
			},
			Queue1 = {
				second = { 0.051, 1.194, 1.177 },
			},
			Queue2 = {
				second = { 0.264, 1.827, 1.36 },
			},
			EpauleAvG = {
				corps = { 0.368, -0.795, 0.836 },
			},
			CoudeAvG = {
				corps = { 0.433, -0.821, 0.398 },
			},
			PatteAvG = {
				sombre = { 0.433, -0.939, 0.1 },
			},
			HancheArG = {
				corps = { 0.368, 0.622, 0.841 },
			},
			GenouArG = {
				corps = { 0.433, 0.655, 0.383 },
			},
			PatteArG = {
				sombre = { 0.433, 0.452, 0.1 },
			},
			EpauleAvD = {
				corps = { -0.368, -0.795, 0.836 },
			},
			CoudeAvD = {
				corps = { -0.433, -0.821, 0.398 },
			},
			PatteAvD = {
				sombre = { -0.433, -0.939, 0.1 },
			},
			HancheArD = {
				corps = { -0.368, 0.623, 0.842 },
			},
			GenouArD = {
				corps = { -0.433, 0.655, 0.383 },
			},
			PatteArD = {
				sombre = { -0.433, 0.452, 0.1 },
			},
		},
	},
	marmotte_blanche = {
		hauteur = 2.3,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 1.04, 1.08 },
			Colonne = { 0, 0.723, 1.178 },
			Poitrine = { 0, 0.186, 1.19 },
			Cou = { 0, -0.35, 1.227 },
			Tete = { 0, -0.582, 1.336 },
			Machoire = { 0, -1.009, 1.288 },
			Queue1 = { 0, 1.308, 1.202 },
			Queue2 = { 0, 1.43, 1.336 },
			EpauleAvG = { 0.341, -0.253, 1.032 },
			CoudeAvG = { 0.402, -0.277, 0.512 },
			PatteAvG = { 0.402, -0.301, 0.105 },
			HancheArG = { 0.341, 1.04, 1.032 },
			GenouArG = { 0.402, 1.162, 0.512 },
			PatteArG = { 0.402, 0.991, 0.105 },
			EpauleAvD = { -0.341, -0.253, 1.032 },
			CoudeAvD = { -0.402, -0.277, 0.512 },
			PatteAvD = { -0.402, -0.301, 0.105 },
			HancheArD = { -0.341, 1.04, 1.032 },
			GenouArD = { -0.402, 1.162, 0.512 },
			PatteArD = { -0.402, 0.991, 0.105 },
		},
		parties = {
			Colonne = {
				corps = { 0, 0.43, 1.129 },
				second = { 0, 0.406, 0.91 },
			},
			Poitrine = {
				corps = { 0, -0.106, 1.19 },
			},
			Cou = {
				corps = { 0, -0.545, 1.269 },
			},
			Tete = {
				corps = { 0, -0.789, 1.684 },
				ivoire = { 0, -1.143, 1.532 },
				second = { 0, -1.116, 1.687 },
				sombre = { 0, -1.251, 1.435 },
			},
			Machoire = {
				ivoire = { -0.003, -1.406, 1.383 },
				second = { -0.002, -1.216, 1.224 },
				sombre = { -0.002, -1.216, 1.288 },
			},
			Queue1 = {
				corps = { 0, 1.397, 1.306 },
			},
			EpauleAvG = {
				corps = { 0.341, -0.253, 0.779 },
			},
			CoudeAvG = {
				corps = { 0.402, -0.277, 0.398 },
			},
			PatteAvG = {
				sombre = { 0.402, -0.387, 0.093 },
			},
			HancheArG = {
				corps = { 0.341, 1.046, 0.786 },
			},
			GenouArG = {
				corps = { 0.402, 1.102, 0.378 },
			},
			PatteArG = {
				sombre = { 0.402, 0.906, 0.093 },
			},
			EpauleAvD = {
				corps = { -0.341, -0.253, 0.779 },
			},
			CoudeAvD = {
				corps = { -0.402, -0.277, 0.398 },
			},
			PatteAvD = {
				sombre = { -0.402, -0.387, 0.093 },
			},
			HancheArD = {
				corps = { -0.341, 1.047, 0.786 },
			},
			GenouArD = {
				corps = { -0.402, 1.102, 0.378 },
			},
			PatteArD = {
				sombre = { -0.402, 0.906, 0.093 },
			},
		},
	},
	tapir_des_digues = {
		hauteur = 2.8,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.874, 1.704 },
			Colonne = { 0, 0.374, 1.858 },
			Poitrine = { 0, -0.472, 1.877 },
			Cou = { 0, -1.318, 1.935 },
			Tete = { 0, -1.683, 2.108 },
			Machoire = { 0, -2.356, 2.031 },
			Queue1 = { 0, 1.297, 1.896 },
			Queue2 = { 0.192, 2.22, 1.512 },
			EpauleAvG = { 0.538, -1.164, 1.627 },
			CoudeAvG = { 0.635, -1.203, 0.808 },
			PatteAvG = { 0.635, -1.241, 0.165 },
			HancheArG = { 0.538, 0.874, 1.627 },
			GenouArG = { 0.635, 1.067, 0.808 },
			PatteArG = { 0.635, 0.797, 0.165 },
			EpauleAvD = { -0.538, -1.164, 1.627 },
			CoudeAvD = { -0.635, -1.203, 0.808 },
			PatteAvD = { -0.635, -1.241, 0.165 },
			HancheArD = { -0.538, 0.874, 1.627 },
			GenouArD = { -0.635, 1.067, 0.808 },
			PatteArD = { -0.635, 0.797, 0.165 },
		},
		parties = {
			Colonne = {
				corps = { 0, -0.087, 1.781 },
				second = { 0, -0.126, 1.435 },
			},
			Poitrine = {
				corps = { 0, -0.933, 1.877 },
			},
			Cou = {
				corps = { 0, -1.625, 2.001 },
			},
			Tete = {
				corps = { 0, -2.01, 2.242 },
				ivoire = { 0, -2.568, 2.415 },
				second = { 0, -2.683, 2.208 },
				sombre = { 0, -2.738, 2.262 },
			},
			Machoire = {
				ivoire = { -0.005, -2.983, 2.182 },
				second = { -0.003, -2.683, 1.931 },
				sombre = { -0.003, -2.683, 2.031 },
			},
			Queue1 = {
				second = { 0.074, 1.749, 1.724 },
			},
			Queue2 = {
				second = { 0.387, 2.676, 1.992 },
			},
			EpauleAvG = {
				corps = { 0.538, -1.164, 1.225 },
			},
			CoudeAvG = {
				corps = { 0.635, -1.203, 0.583 },
			},
			PatteAvG = {
				sombre = { 0.635, -1.376, 0.146 },
			},
			HancheArG = {
				corps = { 0.538, 0.912, 1.232 },
			},
			GenouArG = {
				corps = { 0.635, 0.96, 0.561 },
			},
			PatteArG = {
				sombre = { 0.635, 0.663, 0.146 },
			},
			EpauleAvD = {
				corps = { -0.538, -1.164, 1.225 },
			},
			CoudeAvD = {
				corps = { -0.635, -1.203, 0.583 },
			},
			PatteAvD = {
				sombre = { -0.635, -1.376, 0.146 },
			},
			HancheArD = {
				corps = { -0.538, 0.912, 1.233 },
			},
			GenouArD = {
				corps = { -0.635, 0.96, 0.561 },
			},
			PatteArD = {
				sombre = { -0.635, 0.663, 0.146 },
			},
		},
	},
	mouflon_des_bassins = {
		hauteur = 3.1,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 1.437, 1.498 },
			Colonne = { 0, 0.997, 1.633 },
			Poitrine = { 0, 0.254, 1.65 },
			Cou = { 0, -0.49, 1.701 },
			Tete = { 0, -0.811, 1.853 },
			Machoire = { 0, -1.403, 1.785 },
			Queue1 = { 0, 1.809, 1.667 },
			Queue2 = { 0, 1.978, 1.853 },
			EpauleAvG = { 0.473, -0.355, 1.43 },
			CoudeAvG = { 0.558, -0.389, 0.71 },
			PatteAvG = { 0.558, -0.423, 0.145 },
			HancheArG = { 0.473, 1.437, 1.43 },
			GenouArG = { 0.558, 1.606, 0.71 },
			PatteArG = { 0.558, 1.369, 0.145 },
			EpauleAvD = { -0.473, -0.355, 1.43 },
			CoudeAvD = { -0.558, -0.389, 0.71 },
			PatteAvD = { -0.558, -0.423, 0.145 },
			HancheArD = { -0.473, 1.437, 1.43 },
			GenouArD = { -0.558, 1.606, 0.71 },
			PatteArD = { -0.558, 1.369, 0.145 },
		},
		parties = {
			Colonne = {
				corps = { 0, 0.592, 1.565 },
				detail = { 0, 0.811, 1.751 },
				second = { 0, 0.558, 1.261 },
			},
			Poitrine = {
				corps = { 0, -0.152, 1.65 },
				detail = { 0, 0.051, 1.667 },
			},
			Cou = {
				corps = { 0, -0.76, 1.759 },
			},
			Tete = {
				corps = { 0, -1.099, 2.149 },
				detail = { 0, -1.589, 2.123 },
				ivoire = { 0, -0.653, 2.659 },
				second = { 0, -1.552, 2.22 },
				sombre = { -0.003, -1.738, 1.898 },
			},
			Machoire = {
				second = { -0.003, -1.69, 1.697 },
				sombre = { -0.003, -1.69, 1.785 },
			},
			Queue1 = {
				corps = { 0, 1.932, 1.811 },
			},
			EpauleAvG = {
				corps = { 0.473, -0.355, 1.08 },
			},
			CoudeAvG = {
				corps = { 0.558, -0.389, 0.551 },
			},
			PatteAvG = {
				sombre = { 0.558, -0.541, 0.128 },
			},
			HancheArG = {
				corps = { 0.473, 1.446, 1.089 },
			},
			GenouArG = {
				corps = { 0.558, 1.523, 0.524 },
			},
			PatteArG = {
				sombre = { 0.558, 1.251, 0.128 },
			},
			EpauleAvD = {
				corps = { -0.473, -0.355, 1.079 },
			},
			CoudeAvD = {
				corps = { -0.558, -0.389, 0.551 },
			},
			PatteAvD = {
				sombre = { -0.558, -0.541, 0.128 },
			},
			HancheArD = {
				corps = { -0.473, 1.446, 1.09 },
			},
			GenouArD = {
				corps = { -0.558, 1.523, 0.524 },
			},
			PatteArD = {
				sombre = { -0.558, 1.251, 0.128 },
			},
		},
	},
	crapaud_cristallin = {
		hauteur = 2.4,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.55, 1.127 },
			Colonne = { 0, 0.219, 1.229 },
			Poitrine = { 0, -0.341, 1.242 },
			Cou = { 0, -0.901, 1.28 },
			Tete = { 0, -1.143, 1.395 },
			Machoire = { 0, -1.588, 1.344 },
			Queue1 = { 0, 0.83, 1.255 },
			Queue2 = { 0, 1.262, 1.445 },
			EpauleAvG = { 0.356, -0.799, 1.076 },
			CoudeAvG = { 0.42, -0.824, 0.534 },
			PatteAvG = { 0.42, -0.85, 0.109 },
			HancheArG = { 0.356, 0.55, 1.076 },
			GenouArG = { 0.42, 0.677, 0.534 },
			PatteArG = { 0.42, 0.499, 0.109 },
			EpauleAvD = { -0.356, -0.799, 1.076 },
			CoudeAvD = { -0.42, -0.824, 0.534 },
			PatteAvD = { -0.42, -0.85, 0.109 },
			HancheArD = { -0.356, 0.55, 1.076 },
			GenouArD = { -0.42, 0.677, 0.534 },
			PatteArD = { -0.42, 0.499, 0.109 },
		},
		parties = {
			Colonne = {
				corps = { 0, -0.086, 1.178 },
				second = { 0, -0.112, 0.949 },
			},
			Poitrine = {
				corps = { 0, -0.646, 1.242 },
			},
			Cou = {
				corps = { 0, -1.104, 1.324 },
			},
			Tete = {
				corps = { 0, -1.359, 1.757 },
				ivoire = { 0, -1.172, 1.923 },
				second = { 0, -1.7, 1.761 },
				sombre = { 0, -1.84, 1.497 },
			},
			Machoire = {
				second = { -0.002, -1.804, 1.278 },
				sombre = { -0.002, -1.804, 1.344 },
			},
			Queue1 = {
				corps = { 0, 1.107, 1.419 },
			},
			Queue2 = {
				corps = { -0.011, 1.58, 1.634 },
				second = { -0.007, 1.906, 1.787 },
			},
			EpauleAvG = {
				corps = { 0.356, -0.799, 0.813 },
			},
			CoudeAvG = {
				corps = { 0.42, -0.824, 0.415 },
			},
			PatteAvG = {
				sombre = { 0.42, -0.939, 0.097 },
			},
			HancheArG = {
				corps = { 0.356, 0.556, 0.82 },
			},
			GenouArG = {
				corps = { 0.42, 0.615, 0.394 },
			},
			PatteArG = {
				sombre = { 0.42, 0.41, 0.097 },
			},
			EpauleAvD = {
				corps = { -0.356, -0.799, 0.812 },
			},
			CoudeAvD = {
				corps = { -0.42, -0.824, 0.415 },
			},
			PatteAvD = {
				sombre = { -0.42, -0.939, 0.097 },
			},
			HancheArD = {
				corps = { -0.356, 0.557, 0.821 },
			},
			GenouArD = {
				corps = { -0.42, 0.615, 0.394 },
			},
			PatteArD = {
				sombre = { -0.42, 0.41, 0.097 },
			},
		},
	},
	herisson_des_digues = {
		hauteur = 3.3,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.249, 1 },
			Colonne = { 0, -0.211, 1.141 },
			Poitrine = { 0, -0.988, 1.158 },
			Cou = { 0, -1.765, 1.211 },
			Tete = { 0, -2.1, 1.053 },
			Machoire = { 0, -2.718, 0.982 },
			Queue1 = { 0, 0.637, 1.176 },
			Queue2 = { 0.353, 1.767, 0.717 },
			EpauleAvG = { 0.494, -1.623, 1.07 },
			CoudeAvG = { 1.166, -1.729, 0.858 },
			PatteAvG = { 1.236, -1.906, 0.134 },
			HancheArG = { 0.494, 0.249, 1.07 },
			GenouArG = { 1.166, 0.143, 0.858 },
			PatteArG = { 1.236, -0.034, 0.134 },
			EpauleAvD = { -0.494, -1.623, 1.07 },
			CoudeAvD = { -1.166, -1.729, 0.858 },
			PatteAvD = { -1.236, -1.906, 0.134 },
			HancheArD = { -0.494, 0.249, 1.07 },
			GenouArD = { -1.166, 0.143, 0.858 },
			PatteArD = { -1.236, -0.034, 0.134 },
		},
		parties = {
			Colonne = {
				corps = { 0, -0.634, 1.07 },
				second = { 0, -0.67, 0.752 },
			},
			Poitrine = {
				corps = { 0, -1.411, 1.158 },
			},
			Cou = {
				corps = { 0, -2.078, 1.211 },
			},
			Tete = {
				corps = { 0, -2.4, 1.362 },
				ivoire = { 0, -2.912, 1.335 },
				second = { 0, -2.672, 2.141 },
				sombre = { 0, -3.069, 1.194 },
			},
			Machoire = {
				second = { -0.003, -3.018, 0.89 },
				sombre = { -0.003, -3.018, 0.982 },
			},
			Queue1 = {
				corps = { 0.117, 1.165, 1.014 },
			},
			Queue2 = {
				corps = { 0.141, 2.413, 0.724 },
				detail = { 0.205, 3.326, 1.345 },
			},
			EpauleAvG = {
				corps = { 0.819, -1.642, 0.997 },
			},
			CoudeAvG = {
				corps = { 1.175, -1.793, 0.582 },
			},
			PatteAvG = {
				sombre = { 1.236, -1.977, 0.134 },
			},
			HancheArG = {
				corps = { 0.819, 0.23, 0.997 },
			},
			GenouArG = {
				corps = { 1.175, 0.079, 0.582 },
			},
			PatteArG = {
				sombre = { 1.236, -0.105, 0.134 },
			},
			EpauleAvD = {
				corps = { -0.819, -1.642, 0.997 },
			},
			CoudeAvD = {
				corps = { -1.175, -1.793, 0.584 },
			},
			PatteAvD = {
				sombre = { -1.236, -1.977, 0.134 },
			},
			HancheArD = {
				corps = { -0.819, 0.23, 0.997 },
			},
			GenouArD = {
				corps = { -1.175, 0.079, 0.584 },
			},
			PatteArD = {
				sombre = { -1.236, -0.105, 0.134 },
			},
		},
	},
	rainette_cristalline = {
		hauteur = 2.7,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 1.217, 1.268 },
			Colonne = { 0, 0.845, 1.383 },
			Poitrine = { 0, 0.215, 1.397 },
			Cou = { 0, -0.415, 1.44 },
			Tete = { 0, -0.687, 1.569 },
			Machoire = { 0, -1.188, 1.512 },
			Queue1 = { 0, 1.532, 1.411 },
			Queue2 = { 0, 1.675, 1.569 },
			EpauleAvG = { 0.401, -0.301, 1.211 },
			CoudeAvG = { 0.472, -0.329, 0.601 },
			PatteAvG = { 0.472, -0.358, 0.123 },
			HancheArG = { 0.401, 1.217, 1.211 },
			GenouArG = { 0.472, 1.36, 0.601 },
			PatteArG = { 0.472, 1.16, 0.123 },
			EpauleAvD = { -0.401, -0.301, 1.211 },
			CoudeAvD = { -0.472, -0.329, 0.601 },
			PatteAvD = { -0.472, -0.358, 0.123 },
			HancheArD = { -0.401, 1.217, 1.211 },
			GenouArD = { -0.472, 1.36, 0.601 },
			PatteArD = { -0.472, 1.16, 0.123 },
		},
		parties = {
			Colonne = {
				corps = { 0, 0.501, 1.326 },
				detail = { 0, 0.687, 1.483 },
				second = { 0, 0.472, 1.068 },
			},
			Poitrine = {
				corps = { 0, -0.129, 1.397 },
				detail = { 0, 0.043, 1.411 },
			},
			Cou = {
				corps = { 0, -0.644, 1.489 },
			},
			Tete = {
				corps = { 0, -0.93, 1.977 },
				detail = { 0, -1.346, 1.798 },
				second = { 0, -1.314, 1.981 },
				sombre = { -0.002, -1.472, 1.608 },
			},
			Machoire = {
				second = { -0.002, -1.431, 1.437 },
				sombre = { -0.002, -1.431, 1.512 },
			},
			Queue1 = {
				corps = { 0, 1.636, 1.534 },
			},
			EpauleAvG = {
				corps = { 0.401, -0.301, 0.915 },
			},
			CoudeAvG = {
				corps = { 0.472, -0.329, 0.467 },
			},
			PatteAvG = {
				sombre = { 0.472, -0.458, 0.109 },
			},
			HancheArG = {
				corps = { 0.401, 1.224, 0.923 },
			},
			GenouArG = {
				corps = { 0.472, 1.29, 0.443 },
			},
			PatteArG = {
				sombre = { 0.472, 1.059, 0.109 },
			},
			EpauleAvD = {
				corps = { -0.401, -0.301, 0.914 },
			},
			CoudeAvD = {
				corps = { -0.472, -0.329, 0.467 },
			},
			PatteAvD = {
				sombre = { -0.472, -0.458, 0.109 },
			},
			HancheArD = {
				corps = { -0.401, 1.225, 0.923 },
			},
			GenouArD = {
				corps = { -0.472, 1.29, 0.443 },
			},
			PatteArD = {
				sombre = { -0.472, 1.059, 0.109 },
			},
		},
	},
	sanglier_cuirasse = {
		hauteur = 3.6,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 1.901, 1.975 },
			Colonne = { 0, 1.321, 2.153 },
			Poitrine = { 0, 0.341, 2.175 },
			Cou = { 0, -0.64, 2.242 },
			Tete = { 0, -1.063, 2.443 },
			Machoire = { 0, -1.843, 2.353 },
			Queue1 = { 0, 2.391, 2.197 },
			Queue2 = { 0, 2.614, 2.443 },
			EpauleAvG = { 0.624, -0.462, 1.885 },
			CoudeAvG = { 0.735, -0.506, 0.936 },
			PatteAvG = { 0.735, -0.551, 0.192 },
			HancheArG = { 0.624, 1.901, 1.885 },
			GenouArG = { 0.735, 2.124, 0.936 },
			PatteArG = { 0.735, 1.812, 0.192 },
			EpauleAvD = { -0.624, -0.462, 1.885 },
			CoudeAvD = { -0.735, -0.506, 0.936 },
			PatteAvD = { -0.735, -0.551, 0.192 },
			HancheArD = { -0.624, 1.901, 1.885 },
			GenouArD = { -0.735, 2.124, 0.936 },
			PatteArD = { -0.735, 1.812, 0.192 },
		},
		parties = {
			Colonne = {
				corps = { 0, 0.786, 2.064 },
				second = { 0, 0.742, 2.342 },
			},
			Poitrine = {
				corps = { 0, -0.194, 2.175 },
				second = { 0, -0.06, 2.868 },
			},
			Cou = {
				corps = { 0, -0.996, 2.319 },
				second = { 0, -0.643, 3.141 },
			},
			Tete = {
				corps = { 0, -1.442, 2.599 },
				ivoire = { 0, -2.088, 2.799 },
				second = { 0, -1.782, 2.952 },
				sombre = { 0, -2.285, 2.622 },
			},
			Machoire = {
				ivoire = { -0.005, -2.569, 2.528 },
				second = { -0.004, -2.222, 2.237 },
				sombre = { -0.004, -2.222, 2.353 },
			},
			Queue1 = {
				corps = { 0, 2.553, 2.388 },
			},
			EpauleAvG = {
				corps = { 0.624, -0.462, 1.424 },
			},
			CoudeAvG = {
				corps = { 0.735, -0.506, 0.726 },
			},
			PatteAvG = {
				sombre = { 0.735, -0.707, 0.169 },
			},
			HancheArG = {
				corps = { 0.624, 1.913, 1.436 },
			},
			GenouArG = {
				corps = { 0.735, 2.014, 0.69 },
			},
			PatteArG = {
				sombre = { 0.735, 1.656, 0.169 },
			},
			EpauleAvD = {
				corps = { -0.624, -0.462, 1.423 },
			},
			CoudeAvD = {
				corps = { -0.735, -0.506, 0.726 },
			},
			PatteAvD = {
				sombre = { -0.735, -0.707, 0.169 },
			},
			HancheArD = {
				corps = { -0.624, 1.913, 1.437 },
			},
			GenouArD = {
				corps = { -0.735, 2.014, 0.69 },
			},
			PatteArD = {
				sombre = { -0.735, 1.656, 0.169 },
			},
		},
	},
	cerf_spectre = {
		hauteur = 5.6,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 1.553, 1.99 },
			Colonne = { 0, 1.109, 2.126 },
			Poitrine = { 0, 0.358, 2.143 },
			Cou = { 0, -0.392, 2.331 },
			Tete = { 0, -1.007, 3.286 },
			Machoire = { 0, -1.519, 3.235 },
			Queue1 = { 0, 1.928, 2.16 },
			Queue2 = { 0, 2.099, 2.348 },
			EpauleAvG = { 0.478, -0.256, 1.921 },
			CoudeAvG = { 0.563, -0.29, 0.932 },
			PatteAvG = { 0.563, -0.324, 0.147 },
			HancheArG = { 0.478, 1.553, 1.921 },
			GenouArG = { 0.563, 1.723, 0.932 },
			PatteArG = { 0.563, 1.485, 0.147 },
			EpauleAvD = { -0.478, -0.256, 1.921 },
			CoudeAvD = { -0.563, -0.29, 0.932 },
			PatteAvD = { -0.563, -0.324, 0.147 },
			HancheArD = { -0.478, 1.553, 1.921 },
			GenouArD = { -0.563, 1.723, 0.932 },
			PatteArD = { -0.563, 1.485, 0.147 },
		},
		parties = {
			Colonne = {
				corps = { 0, 0.7, 2.058 },
				detail = { 0, 0.921, 2.245 },
				second = { 0, 0.666, 1.751 },
			},
			Poitrine = {
				corps = { 0, -0.051, 2.143 },
				detail = { 0, 0.154, 2.16 },
			},
			Cou = {
				corps = { 0, -0.607, 2.749 },
			},
			Tete = {
				corps = { 0, -1.211, 3.423 },
				detail = { 0, -1.404, 4.545 },
				second = { 0, -1.474, 4.355 },
				sombre = { -0.003, -1.857, 3.349 },
			},
			Machoire = {
				second = { -0.003, -1.809, 3.146 },
				sombre = { -0.003, -1.809, 3.235 },
			},
			Queue1 = {
				corps = { 0, 2.052, 2.306 },
			},
			EpauleAvG = {
				corps = { 0.478, -0.256, 1.432 },
			},
			CoudeAvG = {
				corps = { 0.563, -0.29, 0.625 },
			},
			PatteAvG = {
				sombre = { 0.563, -0.444, 0.13 },
			},
			HancheArG = {
				corps = { 0.478, 1.585, 1.436 },
			},
			GenouArG = {
				corps = { 0.563, 1.629, 0.611 },
			},
			PatteArG = {
				sombre = { 0.563, 1.365, 0.13 },
			},
			EpauleAvD = {
				corps = { -0.478, -0.256, 1.431 },
			},
			CoudeAvD = {
				corps = { -0.563, -0.29, 0.625 },
			},
			PatteAvD = {
				sombre = { -0.563, -0.444, 0.13 },
			},
			HancheArD = {
				corps = { -0.478, 1.585, 1.437 },
			},
			GenouArD = {
				corps = { -0.563, 1.629, 0.611 },
			},
			PatteArD = {
				sombre = { -0.563, 1.365, 0.13 },
			},
		},
	},
	ours_des_fougeres = {
		hauteur = 2.3,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 1.01, 1.053 },
			Colonne = { 0, 0.701, 1.148 },
			Poitrine = { 0, 0.178, 1.16 },
			Cou = { 0, -0.345, 1.196 },
			Tete = { 0, -0.57, 1.303 },
			Machoire = { 0, -0.987, 1.255 },
			Queue1 = { 0, 1.272, 1.172 },
			Queue2 = { 0, 1.391, 1.303 },
			EpauleAvG = { 0.333, -0.25, 1.006 },
			CoudeAvG = { 0.392, -0.273, 0.499 },
			PatteAvG = { 0.392, -0.297, 0.102 },
			HancheArG = { 0.333, 1.01, 1.006 },
			GenouArG = { 0.392, 1.129, 0.499 },
			PatteArG = { 0.392, 0.963, 0.102 },
			EpauleAvD = { -0.333, -0.25, 1.006 },
			CoudeAvD = { -0.392, -0.273, 0.499 },
			PatteAvD = { -0.392, -0.297, 0.102 },
			HancheArD = { -0.333, 1.01, 1.006 },
			GenouArD = { -0.392, 1.129, 0.499 },
			PatteArD = { -0.392, 0.963, 0.102 },
		},
		parties = {
			Colonne = {
				corps = { 0, 0.416, 1.101 },
				detail = { 0.04, 0.903, 1.786 },
				second = { 0, 0.392, 0.887 },
			},
			Poitrine = {
				corps = { 0, -0.107, 1.16 },
				detail = { 0.02, -0.041, 1.912 },
			},
			Cou = {
				corps = { 0, -0.534, 1.237 },
			},
			Tete = {
				corps = { 0, -0.773, 1.386 },
				detail = { 0, -1.117, 1.493 },
				ivoire = { 0, -0.459, 1.87 },
				second = { 0, -1.189, 1.365 },
				sombre = { -0.002, -1.222, 1.335 },
			},
			Machoire = {
				second = { -0.002, -1.189, 1.193 },
				sombre = { -0.002, -1.189, 1.255 },
			},
			Queue1 = {
				corps = { 0, 1.358, 1.273 },
			},
			EpauleAvG = {
				corps = { 0.333, -0.25, 0.759 },
			},
			CoudeAvG = {
				corps = { 0.392, -0.273, 0.387 },
			},
			PatteAvG = {
				sombre = { 0.392, -0.38, 0.09 },
			},
			HancheArG = {
				corps = { 0.333, 1.017, 0.766 },
			},
			GenouArG = {
				corps = { 0.392, 1.071, 0.368 },
			},
			PatteArG = {
				sombre = { 0.392, 0.88, 0.09 },
			},
			EpauleAvD = {
				corps = { -0.333, -0.25, 0.759 },
			},
			CoudeAvD = {
				corps = { -0.392, -0.273, 0.387 },
			},
			PatteAvD = {
				sombre = { -0.392, -0.38, 0.09 },
			},
			HancheArD = {
				corps = { -0.333, 1.017, 0.766 },
			},
			GenouArD = {
				corps = { -0.392, 1.071, 0.368 },
			},
			PatteArD = {
				sombre = { -0.392, 0.88, 0.09 },
			},
		},
	},
	panthere_des_chenes = {
		hauteur = 2.4,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.458, 0.898 },
			Colonne = { 0, 0.194, 0.979 },
			Poitrine = { 0, -0.252, 0.989 },
			Cou = { 0, -0.697, 1.019 },
			Tete = { 0, -0.89, 1.11 },
			Machoire = { 0, -1.244, 1.07 },
			Queue1 = { 0, 0.681, 0.999 },
			Queue2 = { 0.101, 1.167, 0.796 },
			EpauleAvG = { 0.284, -0.616, 0.857 },
			CoudeAvG = { 0.334, -0.637, 0.426 },
			PatteAvG = { 0.334, -0.657, 0.087 },
			HancheArG = { 0.284, 0.458, 0.857 },
			GenouArG = { 0.334, 0.559, 0.426 },
			PatteArG = { 0.334, 0.417, 0.087 },
			EpauleAvD = { -0.284, -0.616, 0.857 },
			CoudeAvD = { -0.334, -0.637, 0.426 },
			PatteAvD = { -0.334, -0.657, 0.087 },
			HancheArD = { -0.284, 0.458, 0.857 },
			GenouArD = { -0.334, 0.559, 0.426 },
			PatteArD = { -0.334, 0.417, 0.087 },
		},
		parties = {
			Colonne = {
				corps = { 0, -0.049, 0.938 },
				second = { 0, -0.069, 0.756 },
			},
			Poitrine = {
				corps = { 0, -0.495, 0.989 },
			},
			Cou = {
				corps = { 0, -0.859, 1.054 },
			},
			Tete = {
				corps = { 0, -1.062, 1.288 },
				ivoire = { 0, -1.356, 1.273 },
				second = { 0, -1.218, 1.735 },
				sombre = { 0, -1.446, 1.192 },
			},
			Machoire = {
				second = { -0.002, -1.417, 1.017 },
				sombre = { -0.002, -1.417, 1.07 },
			},
			Queue1 = {
				second = { 0.039, 0.919, 0.908 },
			},
			Queue2 = {
				second = { 0.204, 1.407, 1.05 },
			},
			EpauleAvG = {
				corps = { 0.284, -0.616, 0.645 },
			},
			CoudeAvG = {
				corps = { 0.334, -0.637, 0.307 },
			},
			PatteAvG = {
				sombre = { 0.334, -0.728, 0.077 },
			},
			HancheArG = {
				corps = { 0.284, 0.477, 0.649 },
			},
			GenouArG = {
				corps = { 0.334, 0.503, 0.296 },
			},
			PatteArG = {
				sombre = { 0.334, 0.346, 0.077 },
			},
			EpauleAvD = {
				corps = { -0.284, -0.616, 0.645 },
			},
			CoudeAvD = {
				corps = { -0.334, -0.637, 0.307 },
			},
			PatteAvD = {
				sombre = { -0.334, -0.728, 0.077 },
			},
			HancheArD = {
				corps = { -0.284, 0.478, 0.65 },
			},
			GenouArD = {
				corps = { -0.334, 0.503, 0.296 },
			},
			PatteArD = {
				sombre = { -0.334, 0.346, 0.077 },
			},
		},
	},
	yack_moussu = {
		hauteur = 3.5,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 1.719, 1.791 },
			Colonne = { 0, 1.193, 1.953 },
			Poitrine = { 0, 0.303, 1.973 },
			Cou = { 0, -0.586, 2.034 },
			Tete = { 0, -0.97, 2.216 },
			Machoire = { 0, -1.678, 2.135 },
			Queue1 = { 0, 2.163, 1.993 },
			Queue2 = { 0, 2.365, 2.216 },
			EpauleAvG = { 0.566, -0.424, 1.71 },
			CoudeAvG = { 0.667, -0.465, 0.849 },
			PatteAvG = { 0.667, -0.505, 0.174 },
			HancheArG = { 0.566, 1.719, 1.71 },
			GenouArG = { 0.667, 1.921, 0.849 },
			PatteArG = { 0.667, 1.638, 0.174 },
			EpauleAvD = { -0.566, -0.424, 1.71 },
			CoudeAvD = { -0.667, -0.465, 0.849 },
			PatteAvD = { -0.667, -0.505, 0.174 },
			HancheArD = { -0.566, 1.719, 1.71 },
			GenouArD = { -0.667, 1.921, 0.849 },
			PatteArD = { -0.667, 1.638, 0.174 },
		},
		parties = {
			Colonne = {
				corps = { 0, 0.708, 1.872 },
				detail = { -0.008, 1.28, 2.913 },
				second = { 0, 0.667, 1.508 },
			},
			Poitrine = {
				corps = { 0, -0.182, 1.973 },
				detail = { -0.009, 0.066, 3.009 },
			},
			Cou = {
				corps = { 0, -0.909, 2.103 },
			},
			Tete = {
				corps = { 0, -1.314, 2.357 },
				detail = { 0, -1.9, 2.539 },
				second = { 0, -2.022, 2.321 },
				sombre = { -0.003, -2.079, 2.27 },
			},
			Machoire = {
				second = { -0.003, -2.022, 2.03 },
				sombre = { -0.003, -2.022, 1.712 },
			},
			Queue1 = {
				corps = { 0, 2.311, 2.166 },
			},
			EpauleAvG = {
				corps = { 0.566, -0.424, 1.292 },
			},
			CoudeAvG = {
				corps = { 0.667, -0.465, 0.659 },
			},
			PatteAvG = {
				sombre = { 0.667, -0.647, 0.154 },
			},
			HancheArG = {
				corps = { 0.566, 1.729, 1.303 },
			},
			GenouArG = {
				corps = { 0.667, 1.821, 0.626 },
			},
			PatteArG = {
				sombre = { 0.667, 1.496, 0.154 },
			},
			EpauleAvD = {
				corps = { -0.566, -0.424, 1.291 },
			},
			CoudeAvD = {
				corps = { -0.667, -0.465, 0.659 },
			},
			PatteAvD = {
				sombre = { -0.667, -0.647, 0.154 },
			},
			HancheArD = {
				corps = { -0.566, 1.73, 1.304 },
			},
			GenouArD = {
				corps = { -0.667, 1.821, 0.626 },
			},
			PatteArD = {
				sombre = { -0.667, 1.496, 0.154 },
			},
		},
	},
	antilope_des_chenes = {
		hauteur = 3.1,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 1.581, 1.648 },
			Colonne = { 0, 1.098, 1.797 },
			Poitrine = { 0, 0.279, 1.816 },
			Cou = { 0, -0.539, 1.872 },
			Tete = { 0, -0.893, 2.039 },
			Machoire = { 0, -1.544, 1.965 },
			Queue1 = { 0, 1.991, 1.834 },
			Queue2 = { 0, 2.177, 2.039 },
			EpauleAvG = { 0.521, -0.391, 1.574 },
			CoudeAvG = { 0.614, -0.428, 0.781 },
			PatteAvG = { 0.614, -0.465, 0.16 },
			HancheArG = { 0.521, 1.581, 1.574 },
			GenouArG = { 0.614, 1.767, 0.781 },
			PatteArG = { 0.614, 1.507, 0.16 },
			EpauleAvD = { -0.521, -0.391, 1.574 },
			CoudeAvD = { -0.614, -0.428, 0.781 },
			PatteAvD = { -0.614, -0.465, 0.16 },
			HancheArD = { -0.521, 1.581, 1.574 },
			GenouArD = { -0.614, 1.767, 0.781 },
			PatteArD = { -0.614, 1.507, 0.16 },
		},
		parties = {
			Colonne = {
				corps = { 0, 0.651, 1.723 },
				second = { 0, 0.614, 1.388 },
			},
			Poitrine = {
				corps = { 0, -0.167, 1.816 },
			},
			Cou = {
				corps = { 0, -0.837, 1.935 },
			},
			Tete = {
				corps = { 0, -1.209, 2.365 },
				ivoire = { 0, -1.749, 2.337 },
				second = { 0, -1.708, 2.443 },
				sombre = { 0, -1.913, 2.189 },
			},
			Machoire = {
				second = { -0.003, -1.86, 1.868 },
				sombre = { -0.003, -1.86, 1.965 },
			},
			Queue1 = {
				corps = { 0, 2.126, 1.993 },
			},
			EpauleAvG = {
				corps = { 0.521, -0.391, 1.189 },
			},
			CoudeAvG = {
				corps = { 0.614, -0.428, 0.606 },
			},
			PatteAvG = {
				sombre = { 0.614, -0.595, 0.141 },
			},
			HancheArG = {
				corps = { 0.521, 1.591, 1.199 },
			},
			GenouArG = {
				corps = { 0.614, 1.676, 0.576 },
			},
			PatteArG = {
				sombre = { 0.614, 1.377, 0.141 },
			},
			EpauleAvD = {
				corps = { -0.521, -0.391, 1.188 },
			},
			CoudeAvD = {
				corps = { -0.614, -0.428, 0.606 },
			},
			PatteAvD = {
				sombre = { -0.614, -0.595, 0.141 },
			},
			HancheArD = {
				corps = { -0.521, 1.592, 1.2 },
			},
			GenouArD = {
				corps = { -0.614, 1.676, 0.576 },
			},
			PatteArD = {
				sombre = { -0.614, 1.377, 0.141 },
			},
		},
	},
	chacal_des_fougeres = {
		hauteur = 3.3,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.756, 1.55 },
			Colonne = { 0, 0.301, 1.69 },
			Poitrine = { 0, -0.469, 1.708 },
			Cou = { 0, -1.239, 1.76 },
			Tete = { 0, -1.571, 1.918 },
			Machoire = { 0, -2.183, 1.848 },
			Queue1 = { 0, 1.141, 1.725 },
			Queue2 = { 0, 1.736, 1.988 },
			EpauleAvG = { 0.49, -1.099, 1.48 },
			CoudeAvG = { 0.577, -1.134, 0.735 },
			PatteAvG = { 0.577, -1.169, 0.15 },
			HancheArG = { 0.49, 0.756, 1.48 },
			GenouArG = { 0.577, 0.931, 0.735 },
			PatteArG = { 0.577, 0.686, 0.15 },
			EpauleAvD = { -0.49, -1.099, 1.48 },
			CoudeAvD = { -0.577, -1.134, 0.735 },
			PatteAvD = { -0.577, -1.169, 0.15 },
			HancheArD = { -0.49, 0.756, 1.48 },
			GenouArD = { -0.577, 0.931, 0.735 },
			PatteArD = { -0.577, 0.686, 0.15 },
		},
		parties = {
			Colonne = {
				corps = { 0, -0.119, 1.62 },
				second = { 0, -0.154, 1.305 },
			},
			Poitrine = {
				corps = { 0, -0.889, 1.708 },
			},
			Cou = {
				corps = { 0, -1.518, 1.82 },
			},
			Tete = {
				corps = { 0, -1.868, 2.416 },
				ivoire = { 0, -2.376, 2.198 },
				second = { 0, -2.338, 2.421 },
				sombre = { 0, -2.531, 2.058 },
			},
			Machoire = {
				second = { -0.003, -2.481, 1.757 },
				sombre = { -0.003, -2.481, 1.848 },
			},
			Queue1 = {
				corps = { 0, 1.522, 1.951 },
			},
			Queue2 = {
				corps = { -0.016, 2.173, 2.246 },
				second = { -0.01, 2.621, 2.458 },
			},
			EpauleAvG = {
				corps = { 0.49, -1.099, 1.118 },
			},
			CoudeAvG = {
				corps = { 0.577, -1.134, 0.57 },
			},
			PatteAvG = {
				sombre = { 0.577, -1.291, 0.133 },
			},
			HancheArG = {
				corps = { 0.49, 0.765, 1.128 },
			},
			GenouArG = {
				corps = { 0.577, 0.845, 0.542 },
			},
			PatteArG = {
				sombre = { 0.577, 0.563, 0.133 },
			},
			EpauleAvD = {
				corps = { -0.49, -1.099, 1.117 },
			},
			CoudeAvD = {
				corps = { -0.577, -1.134, 0.57 },
			},
			PatteAvD = {
				sombre = { -0.577, -1.291, 0.133 },
			},
			HancheArD = {
				corps = { -0.49, 0.766, 1.128 },
			},
			GenouArD = {
				corps = { -0.577, 0.845, 0.542 },
			},
			PatteArD = {
				sombre = { -0.577, 0.563, 0.133 },
			},
		},
	},
	taureau_des_racines = {
		hauteur = 2.3,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.313, 1.233 },
			Colonne = { 0, -0.253, 1.407 },
			Poitrine = { 0, -1.212, 1.429 },
			Cou = { 0, -2.17, 1.494 },
			Tete = { 0, -2.584, 1.298 },
			Machoire = { 0, -3.346, 1.211 },
			Queue1 = { 0, 0.792, 1.451 },
			Queue2 = { 0.436, 2.186, 0.884 },
			EpauleAvG = { 0.61, -1.996, 1.32 },
			CoudeAvG = { 1.438, -2.127, 1.059 },
			PatteAvG = { 1.525, -2.344, 0.166 },
			HancheArG = { 0.61, 0.313, 1.32 },
			GenouArG = { 1.438, 0.182, 1.059 },
			PatteArG = { 1.525, -0.036, 0.166 },
			EpauleAvD = { -0.61, -1.996, 1.32 },
			CoudeAvD = { -1.438, -2.127, 1.059 },
			PatteAvD = { -1.525, -2.344, 0.166 },
			HancheArD = { -0.61, 0.313, 1.32 },
			GenouArD = { -1.438, 0.182, 1.059 },
			PatteArD = { -1.525, -0.036, 0.166 },
		},
		parties = {
			Colonne = {
				corps = { 0, -0.776, 1.32 },
				second = { 0, -0.82, 0.928 },
			},
			Poitrine = {
				corps = { 0, -1.735, 1.429 },
			},
			Cou = {
				corps = { 0, -2.556, 1.494 },
			},
			Tete = {
				corps = { 0, -2.954, 1.451 },
				ivoire = { 0, -3.586, 1.647 },
				second = { 0, -3.717, 1.411 },
				sombre = { 0, -3.778, 1.473 },
			},
			Machoire = {
				ivoire = { -0.005, -4.056, 1.382 },
				second = { -0.004, -3.717, 1.098 },
				sombre = { -0.004, -3.717, 1.211 },
			},
			Queue1 = {
				corps = { 0.144, 1.443, 1.251 },
			},
			Queue2 = {
				corps = { 0.174, 2.982, 0.892 },
				detail = { 0.253, 4.108, 1.659 },
			},
			EpauleAvG = {
				corps = { 1.01, -2.019, 1.229 },
			},
			CoudeAvG = {
				corps = { 1.45, -2.205, 0.718 },
			},
			PatteAvG = {
				sombre = { 1.525, -2.431, 0.166 },
			},
			HancheArG = {
				corps = { 1.01, 0.29, 1.229 },
			},
			GenouArG = {
				corps = { 1.45, 0.104, 0.718 },
			},
			PatteArG = {
				sombre = { 1.525, -0.123, 0.166 },
			},
			EpauleAvD = {
				corps = { -1.01, -2.019, 1.229 },
			},
			CoudeAvD = {
				corps = { -1.449, -2.205, 0.72 },
			},
			PatteAvD = {
				sombre = { -1.525, -2.431, 0.166 },
			},
			HancheArD = {
				corps = { -1.01, 0.29, 1.229 },
			},
			GenouArD = {
				corps = { -1.449, 0.104, 0.72 },
			},
			PatteArD = {
				sombre = { -1.525, -0.123, 0.166 },
			},
		},
	},
	pangolin_enchante = {
		hauteur = 2.9,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.557, 1.085 },
			Colonne = { 0, 0.238, 1.183 },
			Poitrine = { 0, -0.3, 1.195 },
			Cou = { 0, -0.839, 1.232 },
			Tete = { 0, -1.072, 1.342 },
			Machoire = { 0, -1.5, 1.293 },
			Queue1 = { 0, 0.826, 1.207 },
			Queue2 = { 0.122, 1.414, 0.962 },
			EpauleAvG = { 0.343, -0.741, 1.036 },
			CoudeAvG = { 0.404, -0.766, 0.514 },
			PatteAvG = { 0.404, -0.79, 0.105 },
			HancheArG = { 0.343, 0.557, 1.036 },
			GenouArG = { 0.404, 0.679, 0.514 },
			PatteArG = { 0.404, 0.508, 0.105 },
			EpauleAvD = { -0.343, -0.741, 1.036 },
			CoudeAvD = { -0.404, -0.766, 0.514 },
			PatteAvD = { -0.404, -0.79, 0.105 },
			HancheArD = { -0.343, 0.557, 1.036 },
			GenouArD = { -0.404, 0.679, 0.514 },
			PatteArD = { -0.404, 0.508, 0.105 },
		},
		parties = {
			Colonne = {
				corps = { 0, -0.056, 1.134 },
				second = { 0, -0.08, 0.913 },
			},
			Poitrine = {
				corps = { 0, -0.594, 1.195 },
			},
			Cou = {
				corps = { 0, -1.035, 1.274 },
			},
			Tete = {
				corps = { 0, -1.28, 1.428 },
				ivoire = { 0, -1.635, 1.538 },
				second = { 0, -1.468, 2.096 },
				sombre = { 0, -1.743, 1.44 },
			},
			Machoire = {
				ivoire = { -0.003, -1.899, 1.389 },
				second = { -0.002, -1.708, 1.229 },
				sombre = { -0.002, -1.708, 1.293 },
			},
			Queue1 = {
				second = { 0.047, 1.114, 1.098 },
			},
			Queue2 = {
				second = { 0.246, 1.704, 1.268 },
			},
			EpauleAvG = {
				corps = { 0.343, -0.741, 0.78 },
			},
			CoudeAvG = {
				corps = { 0.404, -0.766, 0.371 },
			},
			PatteAvG = {
				sombre = { 0.404, -0.876, 0.093 },
			},
			HancheArG = {
				corps = { 0.343, 0.58, 0.785 },
			},
			GenouArG = {
				corps = { 0.404, 0.611, 0.357 },
			},
			PatteArG = {
				sombre = { 0.404, 0.422, 0.093 },
			},
			EpauleAvD = {
				corps = { -0.343, -0.741, 0.78 },
			},
			CoudeAvD = {
				corps = { -0.404, -0.766, 0.371 },
			},
			PatteAvD = {
				sombre = { -0.404, -0.876, 0.093 },
			},
			HancheArD = {
				corps = { -0.343, 0.581, 0.785 },
			},
			GenouArD = {
				corps = { -0.404, 0.611, 0.357 },
			},
			PatteArD = {
				sombre = { -0.404, 0.422, 0.093 },
			},
		},
	},
	cerf_blanc_des_brumes = {
		hauteur = 10.1,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 2.406, 3.083 },
			Colonne = { 0, 1.719, 3.294 },
			Poitrine = { 0, 0.555, 3.321 },
			Cou = { 0, -0.608, 3.612 },
			Tete = { 0, -1.56, 5.092 },
			Machoire = { 0, -2.353, 5.013 },
			Queue1 = { 0, 2.988, 3.347 },
			Queue2 = { 0, 3.252, 3.638 },
			EpauleAvG = { 0.74, -0.397, 2.977 },
			CoudeAvG = { 0.873, -0.449, 1.444 },
			PatteAvG = { 0.873, -0.502, 0.227 },
			HancheArG = { 0.74, 2.406, 2.977 },
			GenouArG = { 0.873, 2.671, 1.444 },
			PatteArG = { 0.873, 2.3, 0.227 },
			EpauleAvD = { -0.74, -0.397, 2.977 },
			CoudeAvD = { -0.873, -0.449, 1.444 },
			PatteAvD = { -0.873, -0.502, 0.227 },
			HancheArD = { -0.74, 2.406, 2.977 },
			GenouArD = { -0.873, 2.671, 1.444 },
			PatteArD = { -0.873, 2.3, 0.227 },
		},
		parties = {
			Colonne = {
				corps = { 0, 1.084, 3.189 },
				detail = { 0, 1.428, 3.479 },
				second = { 0, 1.031, 3.62 },
			},
			Poitrine = {
				corps = { 0, -0.079, 3.321 },
				detail = { 0, 0.238, 3.347 },
				second = { 0.001, 0.373, 5.079 },
			},
			Cou = {
				corps = { 0, -0.94, 4.259 },
				second = { 0.001, -0.661, 5.558 },
			},
			Tete = {
				corps = { 0, -1.877, 5.304 },
				detail = { 0, -2.147, 7.753 },
				["or"] = { 0, -1.578, 7.748 },
				second = { 0.001, -2.281, 5.724 },
				sombre = { -0.004, -2.878, 5.19 },
			},
			Machoire = {
				second = { -0.004, -2.803, 4.875 },
				sombre = { -0.004, -2.803, 5.013 },
			},
			Queue1 = {
				corps = { 0, 3.18, 3.573 },
			},
			EpauleAvG = {
				corps = { 0.74, -0.397, 2.218 },
			},
			CoudeAvG = {
				corps = { 0.873, -0.449, 0.969 },
			},
			PatteAvG = {
				sombre = { 0.873, -0.687, 0.201 },
			},
			HancheArG = {
				corps = { 0.74, 2.456, 2.226 },
			},
			GenouArG = {
				corps = { 0.873, 2.525, 0.947 },
			},
			PatteArG = {
				sombre = { 0.873, 2.115, 0.201 },
			},
			EpauleAvD = {
				corps = { -0.74, -0.397, 2.218 },
			},
			CoudeAvD = {
				corps = { -0.873, -0.449, 0.969 },
			},
			PatteAvD = {
				sombre = { -0.873, -0.687, 0.201 },
			},
			HancheArD = {
				corps = { -0.74, 2.457, 2.226 },
			},
			GenouArD = {
				corps = { -0.873, 2.525, 0.947 },
			},
			PatteArD = {
				sombre = { -0.873, 2.115, 0.201 },
			},
		},
	},
	lemur_des_marecages = {
		hauteur = 2.1,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.49, 0.962 },
			Colonne = { 0, 0.208, 1.048 },
			Poitrine = { 0, -0.269, 1.059 },
			Cou = { 0, -0.747, 1.092 },
			Tete = { 0, -0.953, 1.189 },
			Machoire = { 0, -1.333, 1.146 },
			Queue1 = { 0, 0.729, 1.07 },
			Queue2 = { 0.109, 1.25, 0.853 },
			EpauleAvG = { 0.304, -0.66, 0.918 },
			CoudeAvG = { 0.358, -0.682, 0.456 },
			PatteAvG = { 0.358, -0.703, 0.093 },
			HancheArG = { 0.304, 0.49, 0.918 },
			GenouArG = { 0.358, 0.599, 0.456 },
			PatteArG = { 0.358, 0.447, 0.093 },
			EpauleAvD = { -0.304, -0.66, 0.918 },
			CoudeAvD = { -0.358, -0.682, 0.456 },
			PatteAvD = { -0.358, -0.703, 0.093 },
			HancheArD = { -0.304, 0.49, 0.918 },
			GenouArD = { -0.358, 0.599, 0.456 },
			PatteArD = { -0.358, 0.447, 0.093 },
		},
		parties = {
			Colonne = {
				corps = { 0, -0.052, 1.005 },
				detail = { 0.037, 0.392, 1.631 },
				second = { 0, -0.074, 0.81 },
			},
			Poitrine = {
				corps = { 0, -0.53, 1.059 },
				detail = { 0.018, -0.47, 1.745 },
			},
			Cou = {
				corps = { 0, -0.92, 1.129 },
			},
			Tete = {
				corps = { 0, -1.138, 1.499 },
				detail = { 0, -1.452, 1.363 },
				second = { 0, -1.429, 1.502 },
				sombre = { -0.002, -1.548, 1.219 },
			},
			Machoire = {
				second = { -0.002, -1.517, 1.09 },
				sombre = { -0.002, -1.517, 1.146 },
			},
			Queue1 = {
				second = { 0.042, 0.984, 0.973 },
			},
			Queue2 = {
				second = { 0.218, 1.507, 1.124 },
			},
			EpauleAvG = {
				corps = { 0.304, -0.66, 0.691 },
			},
			CoudeAvG = {
				corps = { 0.358, -0.682, 0.329 },
			},
			PatteAvG = {
				sombre = { 0.358, -0.779, 0.082 },
			},
			HancheArG = {
				corps = { 0.304, 0.511, 0.695 },
			},
			GenouArG = {
				corps = { 0.358, 0.538, 0.317 },
			},
			PatteArG = {
				sombre = { 0.358, 0.371, 0.082 },
			},
			EpauleAvD = {
				corps = { -0.304, -0.66, 0.691 },
			},
			CoudeAvD = {
				corps = { -0.358, -0.682, 0.329 },
			},
			PatteAvD = {
				sombre = { -0.358, -0.779, 0.082 },
			},
			HancheArD = {
				corps = { -0.304, 0.512, 0.696 },
			},
			GenouArD = {
				corps = { -0.358, 0.538, 0.317 },
			},
			PatteArD = {
				sombre = { -0.358, 0.371, 0.082 },
			},
		},
	},
	antilope_des_tourbieres = {
		hauteur = 3.3,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 1.45, 1.511 },
			Colonne = { 0, 1.006, 1.647 },
			Poitrine = { 0, 0.256, 1.664 },
			Cou = { 0, -0.495, 1.716 },
			Tete = { 0, -0.819, 1.869 },
			Machoire = { 0, -1.415, 1.801 },
			Queue1 = { 0, 1.825, 1.682 },
			Queue2 = { 0, 1.995, 1.869 },
			EpauleAvG = { 0.478, -0.358, 1.443 },
			CoudeAvG = { 0.563, -0.392, 0.716 },
			PatteAvG = { 0.563, -0.426, 0.147 },
			HancheArG = { 0.478, 1.45, 1.443 },
			GenouArG = { 0.563, 1.62, 0.716 },
			PatteArG = { 0.563, 1.381, 0.147 },
			EpauleAvD = { -0.478, -0.358, 1.443 },
			CoudeAvD = { -0.563, -0.392, 0.716 },
			PatteAvD = { -0.563, -0.426, 0.147 },
			HancheArD = { -0.478, 1.45, 1.443 },
			GenouArD = { -0.563, 1.62, 0.716 },
			PatteArD = { -0.563, 1.381, 0.147 },
		},
		parties = {
			Colonne = {
				corps = { 0, 0.597, 1.579 },
				detail = { 0.058, 1.295, 2.563 },
				second = { 0, 0.563, 1.272 },
			},
			Poitrine = {
				corps = { 0, -0.153, 1.664 },
				detail = { 0.029, -0.059, 2.743 },
			},
			Cou = {
				corps = { 0, -0.767, 1.774 },
			},
			Tete = {
				corps = { 0, -1.108, 1.988 },
				detail = { 0, -1.603, 2.142 },
				ivoire = { 0, -0.659, 2.683 },
				second = { 0, -1.705, 1.958 },
				sombre = { -0.003, -1.754, 1.915 },
			},
			Machoire = {
				second = { -0.003, -1.705, 1.712 },
				sombre = { -0.003, -1.705, 1.801 },
			},
			Queue1 = {
				corps = { 0, 1.949, 1.827 },
			},
			EpauleAvG = {
				corps = { 0.478, -0.358, 1.09 },
			},
			CoudeAvG = {
				corps = { 0.563, -0.392, 0.556 },
			},
			PatteAvG = {
				sombre = { 0.563, -0.546, 0.13 },
			},
			HancheArG = {
				corps = { 0.478, 1.459, 1.099 },
			},
			GenouArG = {
				corps = { 0.563, 1.536, 0.528 },
			},
			PatteArG = {
				sombre = { 0.563, 1.262, 0.13 },
			},
			EpauleAvD = {
				corps = { -0.478, -0.358, 1.089 },
			},
			CoudeAvD = {
				corps = { -0.563, -0.392, 0.556 },
			},
			PatteAvD = {
				sombre = { -0.563, -0.546, 0.13 },
			},
			HancheArD = {
				corps = { -0.478, 1.459, 1.1 },
			},
			GenouArD = {
				corps = { -0.563, 1.536, 0.528 },
			},
			PatteArD = {
				sombre = { -0.563, 1.262, 0.13 },
			},
		},
	},
	chevre_egaree = {
		hauteur = 2.5,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 1.127, 1.174 },
			Colonne = { 0, 0.782, 1.28 },
			Poitrine = { 0, 0.199, 1.294 },
			Cou = { 0, -0.384, 1.333 },
			Tete = { 0, -0.636, 1.453 },
			Machoire = { 0, -1.1, 1.4 },
			Queue1 = { 0, 1.418, 1.307 },
			Queue2 = { 0, 1.551, 1.453 },
			EpauleAvG = { 0.371, -0.278, 1.121 },
			CoudeAvG = { 0.437, -0.305, 0.557 },
			PatteAvG = { 0.437, -0.331, 0.114 },
			HancheArG = { 0.371, 1.127, 1.121 },
			GenouArG = { 0.437, 1.259, 0.557 },
			PatteArG = { 0.437, 1.074, 0.114 },
			EpauleAvD = { -0.371, -0.278, 1.121 },
			CoudeAvD = { -0.437, -0.305, 0.557 },
			PatteAvD = { -0.437, -0.331, 0.114 },
			HancheArD = { -0.371, 1.127, 1.121 },
			GenouArD = { -0.437, 1.259, 0.557 },
			PatteArD = { -0.437, 1.074, 0.114 },
		},
		parties = {
			Colonne = {
				corps = { 0, 0.464, 1.227 },
				detail = { 0, 0.636, 1.373 },
				second = { 0, 0.437, 0.989 },
			},
			Poitrine = {
				corps = { 0, -0.119, 1.294 },
				detail = { 0, 0.04, 1.307 },
			},
			Cou = {
				corps = { 0, -0.596, 1.379 },
			},
			Tete = {
				corps = { 0, -0.862, 1.831 },
				detail = { 0, -1.246, 1.665 },
				second = { 0, -1.217, 1.834 },
				sombre = { -0.002, -1.363, 1.488 },
			},
			Machoire = {
				second = { -0.002, -1.325, 1.331 },
				sombre = { -0.002, -1.325, 1.4 },
			},
			Queue1 = {
				corps = { 0, 1.515, 1.42 },
			},
			EpauleAvG = {
				corps = { 0.371, -0.278, 0.847 },
			},
			CoudeAvG = {
				corps = { 0.437, -0.305, 0.432 },
			},
			PatteAvG = {
				sombre = { 0.437, -0.424, 0.101 },
			},
			HancheArG = {
				corps = { 0.371, 1.134, 0.854 },
			},
			GenouArG = {
				corps = { 0.437, 1.194, 0.411 },
			},
			PatteArG = {
				sombre = { 0.437, 0.981, 0.101 },
			},
			EpauleAvD = {
				corps = { -0.371, -0.278, 0.846 },
			},
			CoudeAvD = {
				corps = { -0.437, -0.305, 0.432 },
			},
			PatteAvD = {
				sombre = { -0.437, -0.424, 0.101 },
			},
			HancheArD = {
				corps = { -0.371, 1.134, 0.855 },
			},
			GenouArD = {
				corps = { -0.437, 1.194, 0.411 },
			},
			PatteArD = {
				sombre = { -0.437, 0.981, 0.101 },
			},
		},
	},
	renard_luisant = {
		hauteur = 2.1,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.754, 0.786 },
			Colonne = { 0, 0.523, 0.856 },
			Poitrine = { 0, 0.133, 0.865 },
			Cou = { 0, -0.257, 0.892 },
			Tete = { 0, -0.426, 0.972 },
			Machoire = { 0, -0.736, 0.936 },
			Queue1 = { 0, 0.949, 0.874 },
			Queue2 = { 0, 1.037, 0.972 },
			EpauleAvG = { 0.248, -0.186, 0.75 },
			CoudeAvG = { 0.293, -0.204, 0.372 },
			PatteAvG = { 0.293, -0.222, 0.076 },
			HancheArG = { 0.248, 0.754, 0.75 },
			GenouArG = { 0.293, 0.842, 0.372 },
			PatteArG = { 0.293, 0.718, 0.076 },
			EpauleAvD = { -0.248, -0.186, 0.75 },
			CoudeAvD = { -0.293, -0.204, 0.372 },
			PatteAvD = { -0.293, -0.222, 0.076 },
			HancheArD = { -0.248, 0.754, 0.75 },
			GenouArD = { -0.293, 0.842, 0.372 },
			PatteArD = { -0.293, 0.718, 0.076 },
		},
		parties = {
			Colonne = {
				corps = { 0, 0.31, 0.821 },
				second = { 0, 0.293, 0.932 },
			},
			Poitrine = {
				corps = { 0, -0.08, 0.865 },
				second = { 0, 0.046, 1.266 },
			},
			Cou = {
				corps = { 0, -0.399, 0.922 },
				second = { 0, -0.258, 1.249 },
			},
			Tete = {
				corps = { 0, -0.576, 1.034 },
				ivoire = { 0, -0.833, 1.114 },
				second = { 0, -0.712, 1.518 },
				sombre = { 0, -0.912, 1.043 },
			},
			Machoire = {
				second = { -0.001, -0.887, 0.89 },
				sombre = { -0.001, -0.887, 0.936 },
			},
			Queue1 = {
				corps = { 0, 1.013, 0.95 },
			},
			EpauleAvG = {
				corps = { 0.248, -0.186, 0.566 },
			},
			CoudeAvG = {
				corps = { 0.293, -0.204, 0.289 },
			},
			PatteAvG = {
				sombre = { 0.293, -0.284, 0.067 },
			},
			HancheArG = {
				corps = { 0.248, 0.758, 0.571 },
			},
			GenouArG = {
				corps = { 0.293, 0.799, 0.275 },
			},
			PatteArG = {
				sombre = { 0.293, 0.656, 0.067 },
			},
			EpauleAvD = {
				corps = { -0.248, -0.186, 0.566 },
			},
			CoudeAvD = {
				corps = { -0.293, -0.204, 0.289 },
			},
			PatteAvD = {
				sombre = { -0.293, -0.284, 0.067 },
			},
			HancheArD = {
				corps = { -0.248, 0.759, 0.572 },
			},
			GenouArD = {
				corps = { -0.293, 0.799, 0.275 },
			},
			PatteArD = {
				sombre = { -0.293, 0.656, 0.067 },
			},
		},
	},
	chacal_des_brumes = {
		hauteur = 2.6,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.807, 1.582 },
			Colonne = { 0, 0.342, 1.725 },
			Poitrine = { 0, -0.443, 1.743 },
			Cou = { 0, -1.229, 1.796 },
			Tete = { 0, -1.568, 1.957 },
			Machoire = { 0, -2.193, 1.886 },
			Queue1 = { 0, 1.2, 1.761 },
			Queue2 = { 0.179, 2.057, 1.404 },
			EpauleAvG = { 0.5, -1.086, 1.511 },
			CoudeAvG = { 0.589, -1.122, 0.75 },
			PatteAvG = { 0.589, -1.158, 0.154 },
			HancheArG = { 0.5, 0.807, 1.511 },
			GenouArG = { 0.589, 0.985, 0.75 },
			PatteArG = { 0.589, 0.735, 0.154 },
			EpauleAvD = { -0.5, -1.086, 1.511 },
			CoudeAvD = { -0.589, -1.122, 0.75 },
			PatteAvD = { -0.589, -1.158, 0.154 },
			HancheArD = { -0.5, 0.807, 1.511 },
			GenouArD = { -0.589, 0.985, 0.75 },
			PatteArD = { -0.589, 0.735, 0.154 },
		},
		parties = {
			Colonne = {
				corps = { 0, -0.086, 1.654 },
				detail = { 0, 0.146, 1.85 },
				second = { 0, -0.122, 1.332 },
			},
			Poitrine = {
				corps = { 0, -0.872, 1.743 },
				detail = { 0, -0.658, 1.761 },
			},
			Cou = {
				corps = { 0, -1.514, 1.858 },
			},
			Tete = {
				corps = { 0, -1.872, 2.082 },
				detail = { 0, -2.39, 2.243 },
				second = { 0, -2.497, 2.05 },
				sombre = { -0.003, -2.548, 2.005 },
			},
			Machoire = {
				second = { -0.003, -2.497, 1.793 },
				sombre = { -0.003, -2.497, 1.886 },
			},
			Queue1 = {
				second = { 0.069, 1.619, 1.601 },
			},
			Queue2 = {
				second = { 0.359, 2.48, 1.85 },
			},
			EpauleAvG = {
				corps = { 0.5, -1.086, 1.138 },
			},
			CoudeAvG = {
				corps = { 0.589, -1.122, 0.541 },
			},
			PatteAvG = {
				sombre = { 0.589, -1.283, 0.136 },
			},
			HancheArG = {
				corps = { 0.5, 0.841, 1.144 },
			},
			GenouArG = {
				corps = { 0.589, 0.886, 0.521 },
			},
			PatteArG = {
				sombre = { 0.589, 0.61, 0.136 },
			},
			EpauleAvD = {
				corps = { -0.5, -1.086, 1.137 },
			},
			CoudeAvD = {
				corps = { -0.589, -1.122, 0.541 },
			},
			PatteAvD = {
				sombre = { -0.589, -1.283, 0.136 },
			},
			HancheArD = {
				corps = { -0.5, 0.842, 1.145 },
			},
			GenouArD = {
				corps = { -0.589, 0.886, 0.521 },
			},
			PatteArD = {
				sombre = { -0.589, 0.61, 0.136 },
			},
		},
	},
	lemur_des_tourbieres = {
		hauteur = 2.4,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 1.054, 1.099 },
			Colonne = { 0, 0.732, 1.198 },
			Poitrine = { 0, 0.186, 1.211 },
			Cou = { 0, -0.36, 1.248 },
			Tete = { 0, -0.595, 1.359 },
			Machoire = { 0, -1.029, 1.31 },
			Queue1 = { 0, 1.327, 1.223 },
			Queue2 = { 0, 1.451, 1.359 },
			EpauleAvG = { 0.347, -0.26, 1.049 },
			CoudeAvG = { 0.409, -0.285, 0.521 },
			PatteAvG = { 0.409, -0.31, 0.107 },
			HancheArG = { 0.347, 1.054, 1.049 },
			GenouArG = { 0.409, 1.178, 0.521 },
			PatteArG = { 0.409, 1.005, 0.107 },
			EpauleAvD = { -0.347, -0.26, 1.049 },
			CoudeAvD = { -0.409, -0.285, 0.521 },
			PatteAvD = { -0.409, -0.31, 0.107 },
			HancheArD = { -0.347, 1.054, 1.049 },
			GenouArD = { -0.409, 1.178, 0.521 },
			PatteArD = { -0.409, 1.005, 0.107 },
		},
		parties = {
			Colonne = {
				corps = { 0, 0.434, 1.149 },
				detail = { 0.042, 0.942, 1.864 },
				second = { 0, 0.409, 0.925 },
			},
			Poitrine = {
				corps = { 0, -0.112, 1.211 },
				detail = { 0.021, -0.043, 1.995 },
			},
			Cou = {
				corps = { 0, -0.558, 1.29 },
			},
			Tete = {
				corps = { 0, -0.806, 1.446 },
				detail = { 0, -1.166, 1.558 },
				second = { 0, -1.24, 1.424 },
				sombre = { -0.002, -1.275, 1.393 },
			},
			Machoire = {
				second = { -0.002, -1.24, 1.245 },
				sombre = { -0.002, -1.24, 1.31 },
			},
			Queue1 = {
				corps = { 0, 1.418, 1.329 },
			},
			EpauleAvG = {
				corps = { 0.347, -0.26, 0.792 },
			},
			CoudeAvG = {
				corps = { 0.409, -0.285, 0.404 },
			},
			PatteAvG = {
				sombre = { 0.409, -0.397, 0.094 },
			},
			HancheArG = {
				corps = { 0.347, 1.061, 0.799 },
			},
			GenouArG = {
				corps = { 0.409, 1.117, 0.384 },
			},
			PatteArG = {
				sombre = { 0.409, 0.918, 0.094 },
			},
			EpauleAvD = {
				corps = { -0.347, -0.26, 0.792 },
			},
			CoudeAvD = {
				corps = { -0.409, -0.285, 0.404 },
			},
			PatteAvD = {
				sombre = { -0.409, -0.397, 0.094 },
			},
			HancheArD = {
				corps = { -0.347, 1.061, 0.8 },
			},
			GenouArD = {
				corps = { -0.409, 1.117, 0.384 },
			},
			PatteArD = {
				sombre = { -0.409, 0.918, 0.094 },
			},
		},
	},
	cerf_des_nenuphars = {
		hauteur = 2.5,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.897, 0.935 },
			Colonne = { 0, 0.623, 1.02 },
			Poitrine = { 0, 0.158, 1.03 },
			Cou = { 0, -0.306, 1.062 },
			Tete = { 0, -0.507, 1.157 },
			Machoire = { 0, -0.876, 1.115 },
			Queue1 = { 0, 1.129, 1.041 },
			Queue2 = { 0, 1.235, 1.157 },
			EpauleAvG = { 0.296, -0.222, 0.893 },
			CoudeAvG = { 0.348, -0.243, 0.443 },
			PatteAvG = { 0.348, -0.264, 0.091 },
			HancheArG = { 0.296, 0.897, 0.893 },
			GenouArG = { 0.348, 1.003, 0.443 },
			PatteArG = { 0.348, 0.855, 0.091 },
			EpauleAvD = { -0.296, -0.222, 0.893 },
			CoudeAvD = { -0.348, -0.243, 0.443 },
			PatteAvD = { -0.348, -0.264, 0.091 },
			HancheArD = { -0.296, 0.897, 0.893 },
			GenouArD = { -0.348, 1.003, 0.443 },
			PatteArD = { -0.348, 0.855, 0.091 },
		},
		parties = {
			Colonne = {
				corps = { 0, 0.369, 0.977 },
				detail = { -0.004, 0.668, 1.521 },
				second = { 0, 0.348, 1.109 },
			},
			Poitrine = {
				corps = { 0, -0.095, 1.03 },
				detail = { -0.005, 0.034, 1.571 },
				second = { 0, 0.055, 1.508 },
			},
			Cou = {
				corps = { 0, -0.475, 1.098 },
				second = { 0, -0.307, 1.487 },
			},
			Tete = {
				corps = { 0, -0.686, 1.231 },
				detail = { 0, -0.992, 1.326 },
				second = { 0, -0.847, 1.807 },
				sombre = { -0.002, -1.085, 1.185 },
			},
			Machoire = {
				second = { -0.002, -1.055, 1.06 },
				sombre = { -0.002, -1.055, 1.115 },
			},
			Queue1 = {
				corps = { 0, 1.206, 1.131 },
			},
			EpauleAvG = {
				corps = { 0.296, -0.222, 0.674 },
			},
			CoudeAvG = {
				corps = { 0.348, -0.243, 0.344 },
			},
			PatteAvG = {
				sombre = { 0.348, -0.338, 0.08 },
			},
			HancheArG = {
				corps = { 0.296, 0.903, 0.68 },
			},
			GenouArG = {
				corps = { 0.348, 0.951, 0.327 },
			},
			PatteArG = {
				sombre = { 0.348, 0.781, 0.08 },
			},
			EpauleAvD = {
				corps = { -0.296, -0.222, 0.674 },
			},
			CoudeAvD = {
				corps = { -0.348, -0.243, 0.344 },
			},
			PatteAvD = {
				sombre = { -0.348, -0.338, 0.08 },
			},
			HancheArD = {
				corps = { -0.296, 0.903, 0.681 },
			},
			GenouArD = {
				corps = { -0.348, 0.951, 0.327 },
			},
			PatteArD = {
				sombre = { -0.348, 0.781, 0.08 },
			},
		},
	},
	tapir_fantomatique = {
		hauteur = 2.1,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.754, 0.786 },
			Colonne = { 0, 0.523, 0.856 },
			Poitrine = { 0, 0.133, 0.865 },
			Cou = { 0, -0.257, 0.892 },
			Tete = { 0, -0.426, 0.972 },
			Machoire = { 0, -0.736, 0.936 },
			Queue1 = { 0, 0.949, 0.874 },
			Queue2 = { 0, 1.037, 0.972 },
			EpauleAvG = { 0.248, -0.186, 0.75 },
			CoudeAvG = { 0.293, -0.204, 0.372 },
			PatteAvG = { 0.293, -0.222, 0.076 },
			HancheArG = { 0.248, 0.754, 0.75 },
			GenouArG = { 0.293, 0.842, 0.372 },
			PatteArG = { 0.293, 0.718, 0.076 },
			EpauleAvD = { -0.248, -0.186, 0.75 },
			CoudeAvD = { -0.293, -0.204, 0.372 },
			PatteAvD = { -0.293, -0.222, 0.076 },
			HancheArD = { -0.248, 0.754, 0.75 },
			GenouArD = { -0.293, 0.842, 0.372 },
			PatteArD = { -0.293, 0.718, 0.076 },
		},
		parties = {
			Colonne = {
				corps = { 0, 0.31, 0.821 },
				detail = { -0.003, 0.561, 1.278 },
				second = { 0, 0.293, 0.661 },
			},
			Poitrine = {
				corps = { 0, -0.08, 0.865 },
				detail = { -0.004, 0.029, 1.319 },
			},
			Cou = {
				corps = { 0, -0.399, 0.922 },
			},
			Tete = {
				corps = { 0, -0.576, 1.034 },
				detail = { 0, -0.833, 1.114 },
				second = { 0, -0.713, 1.518 },
				sombre = { -0.001, -0.912, 0.996 },
			},
			Machoire = {
				second = { -0.001, -0.887, 0.89 },
				sombre = { -0.001, -0.887, 0.936 },
			},
			Queue1 = {
				corps = { 0, 1.013, 0.95 },
			},
			EpauleAvG = {
				corps = { 0.248, -0.186, 0.566 },
			},
			CoudeAvG = {
				corps = { 0.293, -0.204, 0.289 },
			},
			PatteAvG = {
				sombre = { 0.293, -0.284, 0.067 },
			},
			HancheArG = {
				corps = { 0.248, 0.758, 0.571 },
			},
			GenouArG = {
				corps = { 0.293, 0.799, 0.275 },
			},
			PatteArG = {
				sombre = { 0.293, 0.656, 0.067 },
			},
			EpauleAvD = {
				corps = { -0.248, -0.186, 0.566 },
			},
			CoudeAvD = {
				corps = { -0.293, -0.204, 0.289 },
			},
			PatteAvD = {
				sombre = { -0.293, -0.284, 0.067 },
			},
			HancheArD = {
				corps = { -0.248, 0.759, 0.572 },
			},
			GenouArD = {
				corps = { -0.293, 0.799, 0.275 },
			},
			PatteArD = {
				sombre = { -0.293, 0.656, 0.067 },
			},
		},
	},
	bouquetin_ferreux = {
		hauteur = 4.2,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 1.947, 2.029 },
			Colonne = { 0, 1.351, 2.212 },
			Poitrine = { 0, 0.344, 2.235 },
			Cou = { 0, -0.664, 2.304 },
			Tete = { 0, -1.099, 2.51 },
			Machoire = { 0, -1.901, 2.419 },
			Queue1 = { 0, 2.451, 2.258 },
			Queue2 = { 0, 2.68, 2.51 },
			EpauleAvG = { 0.641, -0.481, 1.938 },
			CoudeAvG = { 0.756, -0.527, 0.962 },
			PatteAvG = { 0.756, -0.572, 0.197 },
			HancheArG = { 0.641, 1.947, 1.938 },
			GenouArG = { 0.756, 2.176, 0.962 },
			PatteArG = { 0.756, 1.855, 0.197 },
			EpauleAvD = { -0.641, -0.481, 1.938 },
			CoudeAvD = { -0.756, -0.527, 0.962 },
			PatteAvD = { -0.756, -0.572, 0.197 },
			HancheArD = { -0.641, 1.947, 1.938 },
			GenouArD = { -0.756, 2.176, 0.962 },
			PatteArD = { -0.756, 1.855, 0.197 },
		},
		parties = {
			Colonne = {
				corps = { 0, 0.802, 2.121 },
				second = { 0, 0.756, 1.709 },
			},
			Poitrine = {
				corps = { 0, -0.206, 2.235 },
			},
			Cou = {
				corps = { 0, -1.03, 2.383 },
			},
			Tete = {
				corps = { 0, -1.489, 2.67 },
				ivoire = { 0, -1.153, 3.46 },
				second = { 0, -2.29, 2.629 },
				sombre = { 0, -2.355, 2.694 },
			},
			Machoire = {
				second = { -0.004, -2.29, 2.299 },
				sombre = { -0.004, -2.29, 1.939 },
			},
			Queue1 = {
				corps = { 0, 2.618, 2.454 },
			},
			EpauleAvG = {
				corps = { 0.641, -0.481, 1.463 },
			},
			CoudeAvG = {
				corps = { 0.756, -0.527, 0.747 },
			},
			PatteAvG = {
				sombre = { 0.756, -0.733, 0.174 },
			},
			HancheArG = {
				corps = { 0.641, 1.959, 1.476 },
			},
			GenouArG = {
				corps = { 0.756, 2.063, 0.709 },
			},
			PatteArG = {
				sombre = { 0.756, 1.695, 0.174 },
			},
			EpauleAvD = {
				corps = { -0.641, -0.481, 1.462 },
			},
			CoudeAvD = {
				corps = { -0.756, -0.527, 0.747 },
			},
			PatteAvD = {
				sombre = { -0.756, -0.733, 0.174 },
			},
			HancheArD = {
				corps = { -0.641, 1.96, 1.477 },
			},
			GenouArD = {
				corps = { -0.756, 2.063, 0.709 },
			},
			PatteArD = {
				sombre = { -0.756, 1.695, 0.174 },
			},
		},
	},
	yack_blanc = {
		hauteur = 4.6,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 2.132, 2.222 },
			Colonne = { 0, 1.48, 2.423 },
			Poitrine = { 0, 0.376, 2.448 },
			Cou = { 0, -0.727, 2.523 },
			Tete = { 0, -1.204, 2.749 },
			Machoire = { 0, -2.082, 2.649 },
			Queue1 = { 0, 2.684, 2.473 },
			Queue2 = { 0, 2.935, 2.749 },
			EpauleAvG = { 0.702, -0.527, 2.122 },
			CoudeAvG = { 0.828, -0.577, 1.054 },
			PatteAvG = { 0.828, -0.627, 0.216 },
			HancheArG = { 0.702, 2.132, 2.122 },
			GenouArG = { 0.828, 2.383, 1.054 },
			PatteArG = { 0.828, 2.032, 0.216 },
			EpauleAvD = { -0.702, -0.527, 2.122 },
			CoudeAvD = { -0.828, -0.577, 1.054 },
			PatteAvD = { -0.828, -0.627, 0.216 },
			HancheArD = { -0.702, 2.132, 2.122 },
			GenouArD = { -0.828, 2.383, 1.054 },
			PatteArD = { -0.828, 2.032, 0.216 },
		},
		parties = {
			Colonne = {
				corps = { 0, 0.878, 2.323 },
				second = { 0, 0.828, 2.636 },
			},
			Poitrine = {
				corps = { 0, -0.226, 2.448 },
				second = { 0.001, 0.132, 3.583 },
			},
			Cou = {
				corps = { 0, -1.128, 2.61 },
				second = { 0.001, -0.731, 3.535 },
			},
			Tete = {
				corps = { 0, -1.63, 2.925 },
				ivoire = { 0, -1.263, 3.79 },
				second = { 0.001, -2.013, 3.323 },
				sombre = { 0, -2.58, 2.951 },
			},
			Machoire = {
				second = { -0.004, -2.508, 2.518 },
				sombre = { -0.004, -2.508, 2.649 },
			},
			Queue1 = {
				corps = { 0, 2.867, 2.687 },
			},
			EpauleAvG = {
				corps = { 0.702, -0.527, 1.603 },
			},
			CoudeAvG = {
				corps = { 0.828, -0.577, 0.818 },
			},
			PatteAvG = {
				sombre = { 0.828, -0.803, 0.191 },
			},
			HancheArG = {
				corps = { 0.702, 2.145, 1.617 },
			},
			GenouArG = {
				corps = { 0.828, 2.26, 0.777 },
			},
			PatteArG = {
				sombre = { 0.828, 1.856, 0.191 },
			},
			EpauleAvD = {
				corps = { -0.702, -0.527, 1.602 },
			},
			CoudeAvD = {
				corps = { -0.828, -0.577, 0.818 },
			},
			PatteAvD = {
				sombre = { -0.828, -0.803, 0.191 },
			},
			HancheArD = {
				corps = { -0.702, 2.146, 1.618 },
			},
			GenouArD = {
				corps = { -0.828, 2.26, 0.777 },
			},
			PatteArD = {
				sombre = { -0.828, 1.856, 0.191 },
			},
		},
	},
	tamanoir_alpin = {
		hauteur = 3.2,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 1.41, 1.465 },
			Colonne = { 0, 0.98, 1.597 },
			Poitrine = { 0, 0.253, 1.614 },
			Cou = { 0, -0.475, 1.664 },
			Tete = { 0, -0.789, 1.812 },
			Machoire = { 0, -1.368, 1.746 },
			Queue1 = { 0, 1.774, 1.631 },
			Queue2 = { 0, 1.94, 1.812 },
			EpauleAvG = { 0.463, -0.342, 1.399 },
			CoudeAvG = { 0.546, -0.376, 0.695 },
			PatteAvG = { 0.546, -0.409, 0.142 },
			HancheArG = { 0.463, 1.41, 1.399 },
			GenouArG = { 0.546, 1.576, 0.695 },
			PatteArG = { 0.546, 1.344, 0.142 },
			EpauleAvD = { -0.463, -0.342, 1.399 },
			CoudeAvD = { -0.546, -0.376, 0.695 },
			PatteAvD = { -0.546, -0.409, 0.142 },
			HancheArD = { -0.463, 1.41, 1.399 },
			GenouArD = { -0.546, 1.576, 0.695 },
			PatteArD = { -0.546, 1.344, 0.142 },
		},
		parties = {
			Colonne = {
				corps = { 0, 0.584, 1.531 },
				detail = { 0.056, 1.26, 2.485 },
				second = { 0, 0.551, 1.234 },
			},
			Poitrine = {
				corps = { 0, -0.144, 1.614 },
				detail = { 0.028, -0.053, 2.66 },
			},
			Cou = {
				corps = { 0, -0.739, 1.72 },
			},
			Tete = {
				corps = { 0, -1.07, 1.928 },
				detail = { 0, -1.55, 2.077 },
				ivoire = { 0, -0.634, 2.601 },
				second = { 0, -1.649, 1.898 },
				sombre = { -0.003, -1.696, 1.857 },
			},
			Machoire = {
				ivoire = { -0.004, -1.906, 1.876 },
				second = { -0.003, -1.649, 1.66 },
				sombre = { -0.003, -1.649, 1.746 },
			},
			Queue1 = {
				corps = { 0, 1.895, 1.772 },
			},
			EpauleAvG = {
				corps = { 0.463, -0.342, 1.057 },
			},
			CoudeAvG = {
				corps = { 0.546, -0.376, 0.539 },
			},
			PatteAvG = {
				sombre = { 0.546, -0.524, 0.126 },
			},
			HancheArG = {
				corps = { 0.463, 1.419, 1.066 },
			},
			GenouArG = {
				corps = { 0.546, 1.495, 0.512 },
			},
			PatteArG = {
				sombre = { 0.546, 1.229, 0.126 },
			},
			EpauleAvD = {
				corps = { -0.463, -0.342, 1.056 },
			},
			CoudeAvD = {
				corps = { -0.546, -0.376, 0.539 },
			},
			PatteAvD = {
				sombre = { -0.546, -0.524, 0.126 },
			},
			HancheArD = {
				corps = { -0.463, 1.42, 1.066 },
			},
			GenouArD = {
				corps = { -0.546, 1.495, 0.512 },
			},
			PatteArD = {
				sombre = { -0.546, 1.229, 0.126 },
			},
		},
	},
	rat_des_pics = {
		hauteur = 2,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.535, 1.097 },
			Colonne = { 0, 0.213, 1.196 },
			Poitrine = { 0, -0.332, 1.208 },
			Cou = { 0, -0.877, 1.246 },
			Tete = { 0, -1.112, 1.357 },
			Machoire = { 0, -1.545, 1.307 },
			Queue1 = { 0, 0.807, 1.221 },
			Queue2 = { 0, 1.228, 1.406 },
			EpauleAvG = { 0.347, -0.777, 1.047 },
			CoudeAvG = { 0.409, -0.802, 0.52 },
			PatteAvG = { 0.409, -0.827, 0.106 },
			HancheArG = { 0.347, 0.535, 1.047 },
			GenouArG = { 0.409, 0.659, 0.52 },
			PatteArG = { 0.409, 0.485, 0.106 },
			EpauleAvD = { -0.347, -0.777, 1.047 },
			CoudeAvD = { -0.409, -0.802, 0.52 },
			PatteAvD = { -0.409, -0.827, 0.106 },
			HancheArD = { -0.347, 0.535, 1.047 },
			GenouArD = { -0.409, 0.659, 0.52 },
			PatteArD = { -0.409, 0.485, 0.106 },
		},
		parties = {
			Colonne = {
				corps = { 0, -0.084, 1.146 },
				second = { 0, -0.109, 1.301 },
			},
			Poitrine = {
				corps = { 0, -0.629, 1.208 },
				second = { 0, -0.453, 1.768 },
			},
			Cou = {
				corps = { 0, -1.074, 1.288 },
				second = { 0, -0.878, 1.745 },
			},
			Tete = {
				corps = { 0, -1.322, 1.444 },
				ivoire = { 0, -1.681, 1.555 },
				second = { 0, -1.511, 1.64 },
				sombre = { 0, -1.791, 1.457 },
			},
			Machoire = {
				second = { -0.002, -1.756, 1.243 },
				sombre = { -0.002, -1.756, 1.307 },
			},
			Queue1 = {
				corps = { 0, 1.077, 1.381 },
			},
			Queue2 = {
				corps = { -0.011, 1.538, 1.59 },
				second = { -0.007, 1.855, 1.739 },
			},
			EpauleAvG = {
				corps = { 0.347, -0.777, 0.791 },
			},
			CoudeAvG = {
				corps = { 0.409, -0.802, 0.404 },
			},
			PatteAvG = {
				sombre = { 0.409, -0.914, 0.094 },
			},
			HancheArG = {
				corps = { 0.347, 0.541, 0.798 },
			},
			GenouArG = {
				corps = { 0.409, 0.598, 0.383 },
			},
			PatteArG = {
				sombre = { 0.409, 0.399, 0.094 },
			},
			EpauleAvD = {
				corps = { -0.347, -0.777, 0.791 },
			},
			CoudeAvD = {
				corps = { -0.409, -0.802, 0.404 },
			},
			PatteAvD = {
				sombre = { -0.409, -0.914, 0.094 },
			},
			HancheArD = {
				corps = { -0.347, 0.542, 0.798 },
			},
			GenouArD = {
				corps = { -0.409, 0.598, 0.383 },
			},
			PatteArD = {
				sombre = { -0.409, 0.399, 0.094 },
			},
		},
	},
	lemur_des_eboulis = {
		hauteur = 2.3,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 1.01, 1.053 },
			Colonne = { 0, 0.701, 1.148 },
			Poitrine = { 0, 0.178, 1.16 },
			Cou = { 0, -0.345, 1.196 },
			Tete = { 0, -0.57, 1.303 },
			Machoire = { 0, -0.987, 1.255 },
			Queue1 = { 0, 1.272, 1.172 },
			Queue2 = { 0, 1.391, 1.303 },
			EpauleAvG = { 0.333, -0.25, 1.006 },
			CoudeAvG = { 0.392, -0.273, 0.499 },
			PatteAvG = { 0.392, -0.297, 0.102 },
			HancheArG = { 0.333, 1.01, 1.006 },
			GenouArG = { 0.392, 1.129, 0.499 },
			PatteArG = { 0.392, 0.963, 0.102 },
			EpauleAvD = { -0.333, -0.25, 1.006 },
			CoudeAvD = { -0.392, -0.273, 0.499 },
			PatteAvD = { -0.392, -0.297, 0.102 },
			HancheArD = { -0.333, 1.01, 1.006 },
			GenouArD = { -0.392, 1.129, 0.499 },
			PatteArD = { -0.392, 0.963, 0.102 },
		},
		parties = {
			Colonne = {
				corps = { 0, 0.416, 1.101 },
				detail = { 0.04, 0.903, 1.786 },
				second = { 0, 0.392, 1.249 },
			},
			Poitrine = {
				corps = { 0, -0.107, 1.16 },
				detail = { 0.02, -0.041, 1.912 },
				second = { 0, 0.062, 1.698 },
			},
			Cou = {
				corps = { 0, -0.534, 1.237 },
				second = { 0, -0.346, 1.675 },
			},
			Tete = {
				corps = { 0, -0.773, 1.642 },
				detail = { 0, -1.117, 1.493 },
				second = { 0, -0.954, 1.645 },
				sombre = { -0.002, -1.222, 1.335 },
			},
			Machoire = {
				second = { -0.002, -1.189, 1.193 },
				sombre = { -0.002, -1.189, 1.255 },
			},
			Queue1 = {
				corps = { 0, 1.358, 1.273 },
			},
			EpauleAvG = {
				corps = { 0.333, -0.25, 0.759 },
			},
			CoudeAvG = {
				corps = { 0.392, -0.273, 0.387 },
			},
			PatteAvG = {
				sombre = { 0.392, -0.38, 0.09 },
			},
			HancheArG = {
				corps = { 0.333, 1.017, 0.766 },
			},
			GenouArG = {
				corps = { 0.392, 1.071, 0.368 },
			},
			PatteArG = {
				sombre = { 0.392, 0.88, 0.09 },
			},
			EpauleAvD = {
				corps = { -0.333, -0.25, 0.759 },
			},
			CoudeAvD = {
				corps = { -0.392, -0.273, 0.387 },
			},
			PatteAvD = {
				sombre = { -0.392, -0.38, 0.09 },
			},
			HancheArD = {
				corps = { -0.333, 1.017, 0.766 },
			},
			GenouArD = {
				corps = { -0.392, 1.071, 0.368 },
			},
			PatteArD = {
				sombre = { -0.392, 0.88, 0.09 },
			},
		},
	},
	loup_des_cimes = {
		hauteur = 3,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.687, 1.409 },
			Colonne = { 0, 0.274, 1.536 },
			Poitrine = { 0, -0.426, 1.552 },
			Cou = { 0, -1.126, 1.6 },
			Tete = { 0, -1.428, 1.743 },
			Machoire = { 0, -1.985, 1.68 },
			Queue1 = { 0, 1.037, 1.568 },
			Queue2 = { 0, 1.578, 1.807 },
			EpauleAvG = { 0.445, -0.999, 1.346 },
			CoudeAvG = { 0.525, -1.031, 0.668 },
			PatteAvG = { 0.525, -1.062, 0.137 },
			HancheArG = { 0.445, 0.687, 1.346 },
			GenouArG = { 0.525, 0.846, 0.668 },
			PatteArG = { 0.525, 0.624, 0.137 },
			EpauleAvD = { -0.445, -0.999, 1.346 },
			CoudeAvD = { -0.525, -1.031, 0.668 },
			PatteAvD = { -0.525, -1.062, 0.137 },
			HancheArD = { -0.445, 0.687, 1.346 },
			GenouArD = { -0.525, 0.846, 0.668 },
			PatteArD = { -0.525, 0.624, 0.137 },
		},
		parties = {
			Colonne = {
				corps = { 0, -0.108, 1.473 },
				second = { 0, -0.14, 1.187 },
			},
			Poitrine = {
				corps = { 0, -0.808, 1.552 },
			},
			Cou = {
				corps = { 0, -1.38, 1.655 },
			},
			Tete = {
				corps = { 0, -1.699, 2.197 },
				ivoire = { 0, -2.16, 1.998 },
				second = { 0, -2.125, 2.201 },
				sombre = { 0, -2.301, 1.871 },
			},
			Machoire = {
				second = { -0.003, -2.255, 1.597 },
				sombre = { -0.003, -2.255, 1.68 },
			},
			Queue1 = {
				corps = { 0, 1.383, 1.774 },
			},
			Queue2 = {
				corps = { -0.014, 1.976, 2.042 },
				second = { -0.009, 2.383, 2.234 },
			},
			EpauleAvG = {
				corps = { 0.445, -0.999, 1.016 },
			},
			CoudeAvG = {
				corps = { 0.525, -1.031, 0.518 },
			},
			PatteAvG = {
				sombre = { 0.525, -1.174, 0.121 },
			},
			HancheArG = {
				corps = { 0.445, 0.696, 1.025 },
			},
			GenouArG = {
				corps = { 0.525, 0.768, 0.493 },
			},
			PatteArG = {
				sombre = { 0.525, 0.512, 0.121 },
			},
			EpauleAvD = {
				corps = { -0.445, -0.999, 1.016 },
			},
			CoudeAvD = {
				corps = { -0.525, -1.031, 0.518 },
			},
			PatteAvD = {
				sombre = { -0.525, -1.174, 0.121 },
			},
			HancheArD = {
				corps = { -0.445, 0.696, 1.026 },
			},
			GenouArD = {
				corps = { -0.525, 0.768, 0.493 },
			},
			PatteArD = {
				sombre = { -0.525, 0.512, 0.121 },
			},
		},
	},
	grenouille_alpine = {
		hauteur = 3.5,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 1.543, 1.603 },
			Colonne = { 0, 1.072, 1.747 },
			Poitrine = { 0, 0.277, 1.765 },
			Cou = { 0, -0.519, 1.82 },
			Tete = { 0, -0.863, 1.982 },
			Machoire = { 0, -1.496, 1.91 },
			Queue1 = { 0, 1.941, 1.783 },
			Queue2 = { 0, 2.121, 1.982 },
			EpauleAvG = { 0.506, -0.375, 1.53 },
			CoudeAvG = { 0.597, -0.411, 0.76 },
			PatteAvG = { 0.597, -0.447, 0.156 },
			HancheArG = { 0.506, 1.543, 1.53 },
			GenouArG = { 0.597, 1.724, 0.76 },
			PatteArG = { 0.597, 1.47, 0.156 },
			EpauleAvD = { -0.506, -0.375, 1.53 },
			CoudeAvD = { -0.597, -0.411, 0.76 },
			PatteAvD = { -0.597, -0.447, 0.156 },
			HancheArD = { -0.506, 1.543, 1.53 },
			GenouArD = { -0.597, 1.724, 0.76 },
			PatteArD = { -0.597, 1.47, 0.156 },
		},
		parties = {
			Colonne = {
				corps = { 0, 0.638, 1.675 },
				detail = { 0.061, 1.379, 2.718 },
				second = { 0, 0.602, 1.349 },
			},
			Poitrine = {
				corps = { 0, -0.158, 1.765 },
				detail = { 0.031, -0.057, 2.909 },
			},
			Cou = {
				corps = { 0, -0.808, 1.882 },
			},
			Tete = {
				corps = { 0, -1.17, 2.299 },
				detail = { 0, -1.695, 2.272 },
				second = { 0, -1.655, 2.375 },
				sombre = { -0.003, -1.855, 2.031 },
			},
			Machoire = {
				ivoire = { -0.004, -2.085, 2.052 },
				second = { -0.003, -1.803, 1.816 },
				sombre = { -0.003, -1.803, 1.91 },
			},
			Queue1 = {
				corps = { 0, 2.072, 1.938 },
			},
			EpauleAvG = {
				corps = { 0.506, -0.375, 1.156 },
			},
			CoudeAvG = {
				corps = { 0.597, -0.411, 0.59 },
			},
			PatteAvG = {
				sombre = { 0.597, -0.574, 0.137 },
			},
			HancheArG = {
				corps = { 0.506, 1.552, 1.166 },
			},
			GenouArG = {
				corps = { 0.597, 1.635, 0.56 },
			},
			PatteArG = {
				sombre = { 0.597, 1.344, 0.137 },
			},
			EpauleAvD = {
				corps = { -0.506, -0.375, 1.155 },
			},
			CoudeAvD = {
				corps = { -0.597, -0.411, 0.59 },
			},
			PatteAvD = {
				sombre = { -0.597, -0.574, 0.137 },
			},
			HancheArD = {
				corps = { -0.506, 1.553, 1.166 },
			},
			GenouArD = {
				corps = { -0.597, 1.635, 0.56 },
			},
			PatteArD = {
				sombre = { -0.597, 1.344, 0.137 },
			},
		},
	},
	rat_des_glaciers = {
		hauteur = 2.5,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.897, 0.935 },
			Colonne = { 0, 0.623, 1.02 },
			Poitrine = { 0, 0.158, 1.03 },
			Cou = { 0, -0.306, 1.062 },
			Tete = { 0, -0.507, 1.157 },
			Machoire = { 0, -0.876, 1.115 },
			Queue1 = { 0, 1.129, 1.041 },
			Queue2 = { 0, 1.235, 1.157 },
			EpauleAvG = { 0.296, -0.222, 0.893 },
			CoudeAvG = { 0.348, -0.243, 0.443 },
			PatteAvG = { 0.348, -0.264, 0.091 },
			HancheArG = { 0.296, 0.897, 0.893 },
			GenouArG = { 0.348, 1.003, 0.443 },
			PatteArG = { 0.348, 0.855, 0.091 },
			EpauleAvD = { -0.296, -0.222, 0.893 },
			CoudeAvD = { -0.348, -0.243, 0.443 },
			PatteAvD = { -0.348, -0.264, 0.091 },
			HancheArD = { -0.296, 0.897, 0.893 },
			GenouArD = { -0.348, 1.003, 0.443 },
			PatteArD = { -0.348, 0.855, 0.091 },
		},
		parties = {
			Colonne = {
				corps = { 0, 0.369, 0.977 },
				second = { 0, 0.348, 0.787 },
			},
			Poitrine = {
				corps = { 0, -0.095, 1.03 },
			},
			Cou = {
				corps = { 0, -0.475, 1.098 },
			},
			Tete = {
				corps = { 0, -0.686, 1.458 },
				ivoire = { 0, -0.992, 1.326 },
				second = { 0, -0.848, 1.807 },
				sombre = { 0, -1.085, 1.242 },
			},
			Machoire = {
				second = { -0.002, -1.055, 1.06 },
				sombre = { -0.002, -1.055, 1.115 },
			},
			Queue1 = {
				corps = { 0, 1.206, 1.131 },
			},
			EpauleAvG = {
				corps = { 0.296, -0.222, 0.674 },
			},
			CoudeAvG = {
				corps = { 0.348, -0.243, 0.344 },
			},
			PatteAvG = {
				sombre = { 0.348, -0.338, 0.08 },
			},
			HancheArG = {
				corps = { 0.296, 0.903, 0.68 },
			},
			GenouArG = {
				corps = { 0.348, 0.951, 0.327 },
			},
			PatteArG = {
				sombre = { 0.348, 0.781, 0.08 },
			},
			EpauleAvD = {
				corps = { -0.296, -0.222, 0.674 },
			},
			CoudeAvD = {
				corps = { -0.348, -0.243, 0.344 },
			},
			PatteAvD = {
				sombre = { -0.348, -0.338, 0.08 },
			},
			HancheArD = {
				corps = { -0.296, 0.903, 0.681 },
			},
			GenouArD = {
				corps = { -0.348, 0.951, 0.327 },
			},
			PatteArD = {
				sombre = { -0.348, 0.781, 0.08 },
			},
		},
	},
	pangolin_des_gorges = {
		hauteur = 2.3,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.307, 1.233 },
			Colonne = { 0, -0.26, 1.407 },
			Poitrine = { 0, -1.218, 1.429 },
			Cou = { 0, -2.176, 1.494 },
			Tete = { 0, -2.59, 1.298 },
			Machoire = { 0, -3.353, 1.211 },
			Queue1 = { 0, 0.786, 1.451 },
			Queue2 = { 0.436, 2.18, 0.884 },
			EpauleAvG = { 0.61, -2.002, 1.32 },
			CoudeAvG = { 1.438, -2.133, 1.059 },
			PatteAvG = { 1.525, -2.351, 0.166 },
			HancheArG = { 0.61, 0.307, 1.32 },
			GenouArG = { 1.438, 0.176, 1.059 },
			PatteArG = { 1.525, -0.042, 0.166 },
			EpauleAvD = { -0.61, -2.002, 1.32 },
			CoudeAvD = { -1.438, -2.133, 1.059 },
			PatteAvD = { -1.525, -2.351, 0.166 },
			HancheArD = { -0.61, 0.307, 1.32 },
			GenouArD = { -1.438, 0.176, 1.059 },
			PatteArD = { -1.525, -0.042, 0.166 },
		},
		parties = {
			Colonne = {
				corps = { 0, -0.782, 1.32 },
				second = { 0, -0.826, 0.928 },
			},
			Poitrine = {
				corps = { 0, -1.741, 1.429 },
			},
			Cou = {
				corps = { 0, -2.562, 1.494 },
			},
			Tete = {
				corps = { 0, -2.96, 1.451 },
				ivoire = { 0, -3.592, 1.647 },
				second = { 0, -3.723, 1.411 },
				sombre = { 0, -3.785, 1.473 },
			},
			Machoire = {
				second = { -0.004, -3.723, 1.098 },
				sombre = { -0.004, -3.723, 1.211 },
			},
			Queue1 = {
				corps = { 0.144, 1.437, 1.251 },
			},
			Queue2 = {
				corps = { 0.174, 2.975, 0.892 },
				detail = { 0.253, 4.102, 1.659 },
			},
			EpauleAvG = {
				corps = { 1.01, -2.025, 1.229 },
			},
			CoudeAvG = {
				corps = { 1.45, -2.211, 0.718 },
			},
			PatteAvG = {
				sombre = { 1.525, -2.438, 0.166 },
			},
			HancheArG = {
				corps = { 1.01, 0.283, 1.229 },
			},
			GenouArG = {
				corps = { 1.45, 0.097, 0.718 },
			},
			PatteArG = {
				sombre = { 1.525, -0.129, 0.166 },
			},
			EpauleAvD = {
				corps = { -1.01, -2.025, 1.229 },
			},
			CoudeAvD = {
				corps = { -1.449, -2.211, 0.72 },
			},
			PatteAvD = {
				sombre = { -1.525, -2.438, 0.166 },
			},
			HancheArD = {
				corps = { -1.01, 0.283, 1.229 },
			},
			GenouArD = {
				corps = { -1.449, 0.098, 0.72 },
			},
			PatteArD = {
				sombre = { -1.525, -0.129, 0.166 },
			},
		},
	},
	mangouste_des_neiges = {
		hauteur = 3,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.311, 1.225 },
			Colonne = { 0, -0.252, 1.398 },
			Poitrine = { 0, -1.204, 1.42 },
			Cou = { 0, -2.156, 1.485 },
			Tete = { 0, -2.568, 1.29 },
			Machoire = { 0, -3.325, 1.203 },
			Queue1 = { 0, 0.787, 1.441 },
			Queue2 = { 0.433, 2.172, 0.879 },
			EpauleAvG = { 0.606, -1.983, 1.312 },
			CoudeAvG = { 1.428, -2.113, 1.052 },
			PatteAvG = { 1.515, -2.33, 0.164 },
			HancheArG = { 0.606, 0.311, 1.312 },
			GenouArG = { 1.428, 0.181, 1.052 },
			PatteArG = { 1.515, -0.035, 0.164 },
			EpauleAvD = { -0.606, -1.983, 1.312 },
			CoudeAvD = { -1.428, -2.113, 1.052 },
			PatteAvD = { -1.515, -2.33, 0.164 },
			HancheArD = { -0.606, 0.311, 1.312 },
			GenouArD = { -1.428, 0.181, 1.052 },
			PatteArD = { -1.515, -0.035, 0.164 },
		},
		parties = {
			Colonne = {
				corps = { 0, -0.771, 1.312 },
				second = { 0, -0.815, 0.922 },
			},
			Poitrine = {
				corps = { 0, -1.724, 1.42 },
			},
			Cou = {
				corps = { 0, -2.54, 1.485 },
			},
			Tete = {
				corps = { 0, -2.936, 1.907 },
				ivoire = { 0, -3.563, 1.636 },
				second = { 0, -3.516, 1.912 },
				sombre = { 0, -3.755, 1.464 },
			},
			Machoire = {
				ivoire = { -0.005, -4.03, 1.373 },
				second = { -0.003, -3.693, 1.091 },
				sombre = { -0.003, -3.693, 1.203 },
			},
			Queue1 = {
				corps = { 0.143, 1.434, 1.243 },
			},
			Queue2 = {
				corps = { 0.173, 2.963, 0.887 },
				detail = { 0.251, 4.082, 1.649 },
			},
			EpauleAvG = {
				corps = { 1.003, -2.006, 1.222 },
			},
			CoudeAvG = {
				corps = { 1.44, -2.191, 0.713 },
			},
			PatteAvG = {
				sombre = { 1.515, -2.416, 0.164 },
			},
			HancheArG = {
				corps = { 1.003, 0.288, 1.222 },
			},
			GenouArG = {
				corps = { 1.44, 0.103, 0.713 },
			},
			PatteArG = {
				sombre = { 1.515, -0.122, 0.164 },
			},
			EpauleAvD = {
				corps = { -1.003, -2.006, 1.222 },
			},
			CoudeAvD = {
				corps = { -1.44, -2.191, 0.715 },
			},
			PatteAvD = {
				sombre = { -1.515, -2.416, 0.164 },
			},
			HancheArD = {
				corps = { -1.003, 0.288, 1.222 },
			},
			GenouArD = {
				corps = { -1.44, 0.103, 0.715 },
			},
			PatteArD = {
				sombre = { -1.515, -0.122, 0.164 },
			},
		},
	},
	chacal_vitreux = {
		hauteur = 3.4,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.759, 1.557 },
			Colonne = { 0, 0.302, 1.697 },
			Poitrine = { 0, -0.471, 1.715 },
			Cou = { 0, -1.244, 1.768 },
			Tete = { 0, -1.578, 1.926 },
			Machoire = { 0, -2.193, 1.855 },
			Queue1 = { 0, 1.146, 1.732 },
			Queue2 = { 0, 1.743, 1.996 },
			EpauleAvG = { 0.492, -1.103, 1.486 },
			CoudeAvG = { 0.58, -1.138, 0.738 },
			PatteAvG = { 0.58, -1.174, 0.151 },
			HancheArG = { 0.492, 0.759, 1.486 },
			GenouArG = { 0.58, 0.935, 0.738 },
			PatteArG = { 0.58, 0.689, 0.151 },
			EpauleAvD = { -0.492, -1.103, 1.486 },
			CoudeAvD = { -0.58, -1.138, 0.738 },
			PatteAvD = { -0.58, -1.174, 0.151 },
			HancheArD = { -0.492, 0.759, 1.486 },
			GenouArD = { -0.58, 0.935, 0.738 },
			PatteArD = { -0.58, 0.689, 0.151 },
		},
		parties = {
			Colonne = {
				corps = { 0, -0.119, 1.627 },
				detail = { 0.059, 0.6, 2.641 },
				second = { 0, -0.155, 1.311 },
			},
			Poitrine = {
				corps = { 0, -0.892, 1.715 },
				detail = { 0.03, -0.795, 2.826 },
			},
			Cou = {
				corps = { 0, -1.525, 1.828 },
			},
			Tete = {
				corps = { 0, -1.876, 2.427 },
				detail = { 0, -2.386, 2.207 },
				second = { 0, -2.348, 2.431 },
				sombre = { -0.003, -2.541, 1.973 },
			},
			Machoire = {
				second = { -0.003, -2.491, 1.764 },
				sombre = { -0.003, -2.491, 1.855 },
			},
			Queue1 = {
				corps = { 0, 1.528, 1.959 },
			},
			Queue2 = {
				corps = { -0.016, 2.182, 2.256 },
				second = { -0.01, 2.632, 2.468 },
			},
			EpauleAvG = {
				corps = { 0.492, -1.103, 1.123 },
			},
			CoudeAvG = {
				corps = { 0.58, -1.138, 0.573 },
			},
			PatteAvG = {
				sombre = { 0.58, -1.297, 0.134 },
			},
			HancheArG = {
				corps = { 0.492, 0.768, 1.132 },
			},
			GenouArG = {
				corps = { 0.58, 0.849, 0.544 },
			},
			PatteArG = {
				sombre = { 0.58, 0.566, 0.134 },
			},
			EpauleAvD = {
				corps = { -0.492, -1.103, 1.122 },
			},
			CoudeAvD = {
				corps = { -0.58, -1.138, 0.573 },
			},
			PatteAvD = {
				sombre = { -0.58, -1.297, 0.134 },
			},
			HancheArD = {
				corps = { -0.492, 0.769, 1.133 },
			},
			GenouArD = {
				corps = { -0.58, 0.849, 0.544 },
			},
			PatteArD = {
				sombre = { -0.58, 0.566, 0.134 },
			},
		},
	},
	renard_flamboyant = {
		hauteur = 2.6,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.649, 1.331 },
			Colonne = { 0, 0.258, 1.451 },
			Poitrine = { 0, -0.402, 1.466 },
			Cou = { 0, -1.063, 1.511 },
			Tete = { 0, -1.349, 1.646 },
			Machoire = { 0, -1.874, 1.586 },
			Queue1 = { 0, 0.979, 1.481 },
			Queue2 = { 0, 1.49, 1.706 },
			EpauleAvG = { 0.421, -0.943, 1.271 },
			CoudeAvG = { 0.496, -0.973, 0.631 },
			PatteAvG = { 0.496, -1.003, 0.129 },
			HancheArG = { 0.421, 0.649, 1.271 },
			GenouArG = { 0.496, 0.799, 0.631 },
			PatteArG = { 0.496, 0.589, 0.129 },
			EpauleAvD = { -0.421, -0.943, 1.271 },
			CoudeAvD = { -0.496, -0.973, 0.631 },
			PatteAvD = { -0.496, -1.003, 0.129 },
			HancheArD = { -0.421, 0.649, 1.271 },
			GenouArD = { -0.496, 0.799, 0.631 },
			PatteArD = { -0.496, 0.589, 0.129 },
		},
		parties = {
			Colonne = {
				corps = { 0, -0.102, 1.391 },
				detail = { -0.006, 0.323, 2.164 },
				second = { 0, -0.132, 1.12 },
			},
			Poitrine = {
				corps = { 0, -0.763, 1.466 },
				detail = { -0.007, -0.579, 2.235 },
			},
			Cou = {
				corps = { 0, -1.303, 1.562 },
			},
			Tete = {
				corps = { 0, -1.604, 1.909 },
				detail = { 0, -2.039, 1.886 },
				second = { 0, -2.007, 1.972 },
				sombre = { -0.002, -2.172, 1.687 },
			},
			Machoire = {
				second = { -0.002, -2.13, 1.508 },
				sombre = { -0.002, -2.13, 1.586 },
			},
			Queue1 = {
				corps = { 0, 1.306, 1.675 },
			},
			Queue2 = {
				corps = { -0.013, 1.865, 1.928 },
				second = { -0.008, 2.25, 2.11 },
			},
			EpauleAvG = {
				corps = { 0.421, -0.943, 0.96 },
			},
			CoudeAvG = {
				corps = { 0.496, -0.973, 0.49 },
			},
			PatteAvG = {
				sombre = { 0.496, -1.108, 0.114 },
			},
			HancheArG = {
				corps = { 0.421, 0.657, 0.968 },
			},
			GenouArG = {
				corps = { 0.496, 0.725, 0.465 },
			},
			PatteArG = {
				sombre = { 0.496, 0.484, 0.114 },
			},
			EpauleAvD = {
				corps = { -0.421, -0.943, 0.959 },
			},
			CoudeAvD = {
				corps = { -0.496, -0.973, 0.49 },
			},
			PatteAvD = {
				sombre = { -0.496, -1.108, 0.114 },
			},
			HancheArD = {
				corps = { -0.421, 0.657, 0.968 },
			},
			GenouArD = {
				corps = { -0.496, 0.725, 0.465 },
			},
			PatteArD = {
				sombre = { -0.496, 0.484, 0.114 },
			},
		},
	},
	singe_runique = {
		hauteur = 3.6,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 1.768, 1.842 },
			Colonne = { 0, 1.227, 2.009 },
			Poitrine = { 0, 0.312, 2.03 },
			Cou = { 0, -0.603, 2.092 },
			Tete = { 0, -0.998, 2.279 },
			Machoire = { 0, -1.726, 2.196 },
			Queue1 = { 0, 2.225, 2.05 },
			Queue2 = { 0, 2.433, 2.279 },
			EpauleAvG = { 0.582, -0.437, 1.759 },
			CoudeAvG = { 0.686, -0.478, 0.873 },
			PatteAvG = { 0.686, -0.52, 0.179 },
			HancheArG = { 0.582, 1.768, 1.759 },
			GenouArG = { 0.686, 1.976, 0.873 },
			PatteArG = { 0.686, 1.684, 0.179 },
			EpauleAvD = { -0.582, -0.437, 1.759 },
			CoudeAvD = { -0.686, -0.478, 0.873 },
			PatteAvD = { -0.686, -0.52, 0.179 },
			HancheArD = { -0.582, 1.768, 1.759 },
			GenouArD = { -0.686, 1.976, 0.873 },
			PatteArD = { -0.686, 1.684, 0.179 },
		},
		parties = {
			Colonne = {
				corps = { 0, 0.728, 1.926 },
				detail = { -0.008, 1.316, 2.997 },
				second = { 0, 0.686, 2.185 },
			},
			Poitrine = {
				corps = { 0, -0.187, 2.03 },
				detail = { -0.009, 0.068, 3.095 },
				second = { 0, 0.109, 2.97 },
			},
			Cou = {
				corps = { 0, -0.935, 2.163 },
				second = { 0, -0.606, 2.931 },
			},
			Tete = {
				corps = { 0, -1.352, 2.425 },
				detail = { 0, -1.955, 2.612 },
				second = { 0, -1.669, 2.755 },
				sombre = { -0.003, -2.139, 2.335 },
			},
			Machoire = {
				second = { -0.003, -2.079, 2.088 },
				sombre = { -0.003, -2.079, 2.196 },
			},
			Queue1 = {
				corps = { 0, 2.377, 2.228 },
			},
			EpauleAvG = {
				corps = { 0.582, -0.437, 1.329 },
			},
			CoudeAvG = {
				corps = { 0.686, -0.478, 0.678 },
			},
			PatteAvG = {
				sombre = { 0.686, -0.665, 0.158 },
			},
			HancheArG = {
				corps = { 0.582, 1.779, 1.34 },
			},
			GenouArG = {
				corps = { 0.686, 1.874, 0.644 },
			},
			PatteArG = {
				sombre = { 0.686, 1.539, 0.158 },
			},
			EpauleAvD = {
				corps = { -0.582, -0.437, 1.328 },
			},
			CoudeAvD = {
				corps = { -0.686, -0.478, 0.678 },
			},
			PatteAvD = {
				sombre = { -0.686, -0.665, 0.158 },
			},
			HancheArD = {
				corps = { -0.582, 1.779, 1.341 },
			},
			GenouArD = {
				corps = { -0.686, 1.874, 0.644 },
			},
			PatteArD = {
				sombre = { -0.686, 1.539, 0.158 },
			},
		},
	},
	antilope_de_l_ergs = {
		hauteur = 2.1,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.544, 1.117 },
			Colonne = { 0, 0.217, 1.217 },
			Poitrine = { 0, -0.338, 1.23 },
			Cou = { 0, -0.892, 1.268 },
			Tete = { 0, -1.132, 1.381 },
			Machoire = { 0, -1.573, 1.331 },
			Queue1 = { 0, 0.822, 1.243 },
			Queue2 = { 0, 1.25, 1.432 },
			EpauleAvG = { 0.353, -0.791, 1.066 },
			CoudeAvG = { 0.416, -0.817, 0.529 },
			PatteAvG = { 0.416, -0.842, 0.108 },
			HancheArG = { 0.353, 0.544, 1.066 },
			GenouArG = { 0.416, 0.671, 0.529 },
			PatteArG = { 0.416, 0.494, 0.108 },
			EpauleAvD = { -0.353, -0.791, 1.066 },
			CoudeAvD = { -0.416, -0.817, 0.529 },
			PatteAvD = { -0.416, -0.842, 0.108 },
			HancheArD = { -0.353, 0.544, 1.066 },
			GenouArD = { -0.416, 0.671, 0.529 },
			PatteArD = { -0.416, 0.494, 0.108 },
		},
		parties = {
			Colonne = {
				corps = { 0, -0.086, 1.167 },
				second = { 0, -0.111, 1.324 },
			},
			Poitrine = {
				corps = { 0, -0.64, 1.23 },
				second = { 0, -0.461, 1.8 },
			},
			Cou = {
				corps = { 0, -1.093, 1.311 },
				second = { 0, -0.894, 1.776 },
			},
			Tete = {
				corps = { 0, -1.346, 1.602 },
				ivoire = { 0, -1.711, 1.583 },
				second = { 0, -1.538, 1.669 },
				sombre = { 0, -1.823, 1.483 },
			},
			Machoire = {
				second = { -0.002, -1.787, 1.265 },
				sombre = { -0.002, -1.787, 1.331 },
			},
			Queue1 = {
				corps = { 0, 1.096, 1.405 },
			},
			Queue2 = {
				corps = { -0.011, 1.565, 1.618 },
				second = { -0.007, 1.888, 1.77 },
			},
			EpauleAvG = {
				corps = { 0.353, -0.791, 0.805 },
			},
			CoudeAvG = {
				corps = { 0.416, -0.817, 0.411 },
			},
			PatteAvG = {
				sombre = { 0.416, -0.93, 0.096 },
			},
			HancheArG = {
				corps = { 0.353, 0.551, 0.812 },
			},
			GenouArG = {
				corps = { 0.416, 0.609, 0.39 },
			},
			PatteArG = {
				sombre = { 0.416, 0.406, 0.096 },
			},
			EpauleAvD = {
				corps = { -0.353, -0.791, 0.805 },
			},
			CoudeAvD = {
				corps = { -0.416, -0.817, 0.411 },
			},
			PatteAvD = {
				sombre = { -0.416, -0.93, 0.096 },
			},
			HancheArD = {
				corps = { -0.353, 0.552, 0.813 },
			},
			GenouArD = {
				corps = { -0.416, 0.609, 0.39 },
			},
			PatteArD = {
				sombre = { -0.416, 0.406, 0.096 },
			},
		},
	},
	cerf_des_tombes = {
		hauteur = 3.1,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.84, 1.648 },
			Colonne = { 0, 0.357, 1.797 },
			Poitrine = { 0, -0.462, 1.816 },
			Cou = { 0, -1.28, 1.872 },
			Tete = { 0, -1.634, 2.039 },
			Machoire = { 0, -2.285, 1.965 },
			Queue1 = { 0, 1.25, 1.834 },
			Queue2 = { 0.186, 2.143, 1.462 },
			EpauleAvG = { 0.521, -1.132, 1.574 },
			CoudeAvG = { 0.614, -1.169, 0.781 },
			PatteAvG = { 0.614, -1.206, 0.16 },
			HancheArG = { 0.521, 0.84, 1.574 },
			GenouArG = { 0.614, 1.026, 0.781 },
			PatteArG = { 0.614, 0.766, 0.16 },
			EpauleAvD = { -0.521, -1.132, 1.574 },
			CoudeAvD = { -0.614, -1.169, 0.781 },
			PatteAvD = { -0.614, -1.206, 0.16 },
			HancheArD = { -0.521, 0.84, 1.574 },
			GenouArD = { -0.614, 1.026, 0.781 },
			PatteArD = { -0.614, 0.766, 0.16 },
		},
		parties = {
			Colonne = {
				corps = { 0, -0.09, 1.723 },
				second = { 0, -0.127, 1.388 },
			},
			Poitrine = {
				corps = { 0, -0.908, 1.816 },
			},
			Cou = {
				corps = { 0, -1.577, 1.935 },
			},
			Tete = {
				corps = { 0, -1.95, 2.365 },
				ivoire = { 0, -2.49, 2.337 },
				second = { 0, -2.449, 2.443 },
				sombre = { 0, -2.654, 2.189 },
			},
			Machoire = {
				second = { -0.003, -2.601, 1.868 },
				sombre = { -0.003, -2.601, 1.575 },
			},
			Queue1 = {
				second = { 0.072, 1.687, 1.668 },
			},
			Queue2 = {
				second = { 0.374, 2.584, 1.927 },
			},
			EpauleAvG = {
				corps = { 0.521, -1.132, 1.185 },
			},
			CoudeAvG = {
				corps = { 0.614, -1.169, 0.564 },
			},
			PatteAvG = {
				sombre = { 0.614, -1.336, 0.141 },
			},
			HancheArG = {
				corps = { 0.521, 0.877, 1.192 },
			},
			GenouArG = {
				corps = { 0.614, 0.923, 0.543 },
			},
			PatteArG = {
				sombre = { 0.614, 0.636, 0.141 },
			},
			EpauleAvD = {
				corps = { -0.521, -1.132, 1.185 },
			},
			CoudeAvD = {
				corps = { -0.614, -1.169, 0.564 },
			},
			PatteAvD = {
				sombre = { -0.614, -1.336, 0.141 },
			},
			HancheArD = {
				corps = { -0.521, 0.877, 1.193 },
			},
			GenouArD = {
				corps = { -0.614, 0.923, 0.543 },
			},
			PatteArD = {
				sombre = { -0.614, 0.636, 0.141 },
			},
		},
	},
	antilope_solaire = {
		hauteur = 2.4,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 1.178, 1.228 },
			Colonne = { 0, 0.818, 1.339 },
			Poitrine = { 0, 0.208, 1.353 },
			Cou = { 0, -0.402, 1.395 },
			Tete = { 0, -0.665, 1.519 },
			Machoire = { 0, -1.151, 1.464 },
			Queue1 = { 0, 1.483, 1.367 },
			Queue2 = { 0, 1.622, 1.519 },
			EpauleAvG = { 0.388, -0.291, 1.173 },
			CoudeAvG = { 0.457, -0.319, 0.582 },
			PatteAvG = { 0.457, -0.347, 0.119 },
			HancheArG = { 0.388, 1.178, 1.173 },
			GenouArG = { 0.457, 1.317, 0.582 },
			PatteArG = { 0.457, 1.123, 0.119 },
			EpauleAvD = { -0.388, -0.291, 1.173 },
			CoudeAvD = { -0.457, -0.319, 0.582 },
			PatteAvD = { -0.457, -0.347, 0.119 },
			HancheArD = { -0.388, 1.178, 1.173 },
			GenouArD = { -0.457, 1.317, 0.582 },
			PatteArD = { -0.457, 1.123, 0.119 },
		},
		parties = {
			Colonne = {
				corps = { 0, 0.485, 1.284 },
				detail = { -0.005, 0.877, 1.998 },
				second = { 0, 0.458, 1.457 },
			},
			Poitrine = {
				corps = { 0, -0.125, 1.353 },
				detail = { -0.006, 0.045, 2.063 },
				second = { 0, 0.073, 1.98 },
			},
			Cou = {
				corps = { 0, -0.623, 1.442 },
				second = { 0, -0.404, 1.954 },
			},
			Tete = {
				corps = { 0, -0.901, 1.762 },
				detail = { 0, -1.303, 1.741 },
				second = { 0, -1.113, 1.837 },
				sombre = { -0.002, -1.426, 1.557 },
			},
			Machoire = {
				second = { -0.002, -1.386, 1.392 },
				sombre = { -0.002, -1.386, 1.464 },
			},
			Queue1 = {
				corps = { 0, 1.584, 1.485 },
			},
			EpauleAvG = {
				corps = { 0.388, -0.291, 0.886 },
			},
			CoudeAvG = {
				corps = { 0.457, -0.319, 0.452 },
			},
			PatteAvG = {
				sombre = { 0.457, -0.444, 0.105 },
			},
			HancheArG = {
				corps = { 0.388, 1.186, 0.893 },
			},
			GenouArG = {
				corps = { 0.457, 1.249, 0.429 },
			},
			PatteArG = {
				sombre = { 0.457, 1.026, 0.105 },
			},
			EpauleAvD = {
				corps = { -0.388, -0.291, 0.885 },
			},
			CoudeAvD = {
				corps = { -0.457, -0.319, 0.452 },
			},
			PatteAvD = {
				sombre = { -0.457, -0.444, 0.105 },
			},
			HancheArD = {
				corps = { -0.388, 1.186, 0.894 },
			},
			GenouArD = {
				corps = { -0.457, 1.249, 0.429 },
			},
			PatteArD = {
				sombre = { -0.457, 1.026, 0.105 },
			},
		},
	},
	mouflon_des_dunes = {
		hauteur = 2.2,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.991, 1.033 },
			Colonne = { 0, 0.688, 1.127 },
			Poitrine = { 0, 0.175, 1.138 },
			Cou = { 0, -0.338, 1.173 },
			Tete = { 0, -0.56, 1.278 },
			Machoire = { 0, -0.968, 1.232 },
			Queue1 = { 0, 1.248, 1.15 },
			Queue2 = { 0, 1.365, 1.278 },
			EpauleAvG = { 0.327, -0.245, 0.987 },
			CoudeAvG = { 0.385, -0.268, 0.49 },
			PatteAvG = { 0.385, -0.292, 0.1 },
			HancheArG = { 0.327, 0.991, 0.987 },
			GenouArG = { 0.385, 1.108, 0.49 },
			PatteArG = { 0.385, 0.945, 0.1 },
			EpauleAvD = { -0.327, -0.245, 0.987 },
			CoudeAvD = { -0.385, -0.268, 0.49 },
			PatteAvD = { -0.385, -0.292, 0.1 },
			HancheArD = { -0.327, 0.991, 0.987 },
			GenouArD = { -0.385, 1.108, 0.49 },
			PatteArD = { -0.385, 0.945, 0.1 },
		},
		parties = {
			Colonne = {
				corps = { 0, 0.408, 1.08 },
				second = { 0, 0.385, 0.87 },
			},
			Poitrine = {
				corps = { 0, -0.105, 1.138 },
			},
			Cou = {
				corps = { 0, -0.525, 1.213 },
			},
			Tete = {
				corps = { 0, -0.758, 1.611 },
				ivoire = { 0, -1.096, 1.465 },
				second = { 0, -1.071, 1.614 },
				sombre = { 0, -1.2, 1.372 },
			},
			Machoire = {
				second = { -0.002, -1.166, 1.171 },
				sombre = { -0.002, -1.166, 0.988 },
			},
			Queue1 = {
				corps = { 0, 1.333, 1.25 },
			},
			EpauleAvG = {
				corps = { 0.327, -0.245, 0.745 },
			},
			CoudeAvG = {
				corps = { 0.385, -0.268, 0.38 },
			},
			PatteAvG = {
				sombre = { 0.385, -0.373, 0.089 },
			},
			HancheArG = {
				corps = { 0.327, 0.998, 0.752 },
			},
			GenouArG = {
				corps = { 0.385, 1.051, 0.361 },
			},
			PatteArG = {
				sombre = { 0.385, 0.863, 0.089 },
			},
			EpauleAvD = {
				corps = { -0.327, -0.245, 0.745 },
			},
			CoudeAvD = {
				corps = { -0.385, -0.268, 0.38 },
			},
			PatteAvD = {
				sombre = { -0.385, -0.373, 0.089 },
			},
			HancheArD = {
				corps = { -0.327, 0.998, 0.752 },
			},
			GenouArD = {
				corps = { -0.385, 1.051, 0.361 },
			},
			PatteArD = {
				sombre = { -0.385, 0.863, 0.089 },
			},
		},
	},
	buffle_des_canyons = {
		hauteur = 2.1,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.656, 1.278 },
			Colonne = { 0, 0.281, 1.393 },
			Poitrine = { 0, -0.354, 1.408 },
			Cou = { 0, -0.989, 1.451 },
			Tete = { 0, -1.263, 1.581 },
			Machoire = { 0, -1.767, 1.523 },
			Queue1 = { 0, 0.973, 1.422 },
			Queue2 = { 0.144, 1.665, 1.134 },
			EpauleAvG = { 0.404, -0.873, 1.22 },
			CoudeAvG = { 0.476, -0.902, 0.606 },
			PatteAvG = { 0.476, -0.931, 0.124 },
			HancheArG = { 0.404, 0.656, 1.22 },
			GenouArG = { 0.476, 0.8, 0.606 },
			PatteArG = { 0.476, 0.598, 0.124 },
			EpauleAvD = { -0.404, -0.873, 1.22 },
			CoudeAvD = { -0.476, -0.902, 0.606 },
			PatteAvD = { -0.476, -0.931, 0.124 },
			HancheArD = { -0.404, 0.656, 1.22 },
			GenouArD = { -0.476, 0.8, 0.606 },
			PatteArD = { -0.476, 0.598, 0.124 },
		},
		parties = {
			Colonne = {
				corps = { 0, -0.065, 1.336 },
				second = { 0, -0.094, 1.076 },
			},
			Poitrine = {
				corps = { 0, -0.7, 1.408 },
			},
			Cou = {
				corps = { 0, -1.219, 1.501 },
			},
			Tete = {
				corps = { 0, -1.508, 1.682 },
				ivoire = { 0, -1.926, 1.812 },
				second = { 0, -2.013, 1.656 },
				sombre = { 0, -2.054, 1.697 },
			},
			Machoire = {
				ivoire = { -0.004, -2.237, 1.636 },
				second = { -0.002, -2.013, 1.448 },
				sombre = { -0.002, -2.013, 1.523 },
			},
			Queue1 = {
				second = { 0.056, 1.312, 1.293 },
			},
			Queue2 = {
				second = { 0.29, 2.007, 1.494 },
			},
			EpauleAvG = {
				corps = { 0.404, -0.873, 0.919 },
			},
			CoudeAvG = {
				corps = { 0.476, -0.902, 0.437 },
			},
			PatteAvG = {
				sombre = { 0.476, -1.032, 0.11 },
			},
			HancheArG = {
				corps = { 0.404, 0.684, 0.924 },
			},
			GenouArG = {
				corps = { 0.476, 0.72, 0.421 },
			},
			PatteArG = {
				sombre = { 0.476, 0.497, 0.11 },
			},
			EpauleAvD = {
				corps = { -0.404, -0.873, 0.918 },
			},
			CoudeAvD = {
				corps = { -0.476, -0.902, 0.437 },
			},
			PatteAvD = {
				sombre = { -0.476, -1.032, 0.11 },
			},
			HancheArD = {
				corps = { -0.404, 0.684, 0.925 },
			},
			GenouArD = {
				corps = { -0.476, 0.72, 0.421 },
			},
			PatteArD = {
				sombre = { -0.476, 0.497, 0.11 },
			},
		},
	},
	lezard_des_canyons = {
		hauteur = 2.9,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 1.274, 1.328 },
			Colonne = { 0, 0.884, 1.448 },
			Poitrine = { 0, 0.225, 1.463 },
			Cou = { 0, -0.435, 1.508 },
			Tete = { 0, -0.719, 1.643 },
			Machoire = { 0, -1.244, 1.583 },
			Queue1 = { 0, 1.604, 1.478 },
			Queue2 = { 0, 1.753, 1.643 },
			EpauleAvG = { 0.42, -0.315, 1.268 },
			CoudeAvG = { 0.495, -0.345, 0.629 },
			PatteAvG = { 0.495, -0.375, 0.129 },
			HancheArG = { 0.42, 1.274, 1.268 },
			GenouArG = { 0.495, 1.424, 0.629 },
			PatteArG = { 0.495, 1.214, 0.129 },
			EpauleAvD = { -0.42, -0.315, 1.268 },
			CoudeAvD = { -0.495, -0.345, 0.629 },
			PatteAvD = { -0.495, -0.375, 0.129 },
			HancheArD = { -0.42, 1.274, 1.268 },
			GenouArD = { -0.495, 1.424, 0.629 },
			PatteArD = { -0.495, 1.214, 0.129 },
		},
		parties = {
			Colonne = {
				corps = { 0, 0.525, 1.388 },
				detail = { 0, 1.051, 2.09 },
				second = { 0, 0.495, 1.118 },
			},
			Poitrine = {
				corps = { 0, -0.135, 1.463 },
				detail = { 0, -0.039, 2.147 },
			},
			Cou = {
				corps = { 0, -0.674, 1.559 },
			},
			Tete = {
				corps = { 0, -0.974, 1.747 },
				detail = { 0, -1.409, 1.882 },
				second = { 0, -1.499, 1.72 },
				sombre = { -0.002, -1.541, 1.683 },
			},
			Machoire = {
				second = { -0.002, -1.499, 1.505 },
				sombre = { -0.002, -1.499, 1.583 },
			},
			Queue1 = {
				corps = { 0, 1.713, 1.606 },
			},
			EpauleAvG = {
				corps = { 0.42, -0.315, 0.958 },
			},
			CoudeAvG = {
				corps = { 0.495, -0.345, 0.489 },
			},
			PatteAvG = {
				sombre = { 0.495, -0.48, 0.114 },
			},
			HancheArG = {
				corps = { 0.42, 1.282, 0.966 },
			},
			GenouArG = {
				corps = { 0.495, 1.35, 0.464 },
			},
			PatteArG = {
				sombre = { 0.495, 1.109, 0.114 },
			},
			EpauleAvD = {
				corps = { -0.42, -0.315, 0.957 },
			},
			CoudeAvD = {
				corps = { -0.495, -0.345, 0.489 },
			},
			PatteAvD = {
				sombre = { -0.495, -0.48, 0.114 },
			},
			HancheArD = {
				corps = { -0.42, 1.282, 0.966 },
			},
			GenouArD = {
				corps = { -0.495, 1.35, 0.464 },
			},
			PatteArD = {
				sombre = { -0.495, 1.109, 0.114 },
			},
		},
	},
	tamanoir_des_tombes = {
		hauteur = 3.6,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 1.581, 1.648 },
			Colonne = { 0, 1.098, 1.797 },
			Poitrine = { 0, 0.279, 1.816 },
			Cou = { 0, -0.539, 1.872 },
			Tete = { 0, -0.893, 2.039 },
			Machoire = { 0, -1.544, 1.965 },
			Queue1 = { 0, 1.991, 1.834 },
			Queue2 = { 0, 2.177, 2.039 },
			EpauleAvG = { 0.521, -0.391, 1.574 },
			CoudeAvG = { 0.614, -0.428, 0.781 },
			PatteAvG = { 0.614, -0.465, 0.16 },
			HancheArG = { 0.521, 1.581, 1.574 },
			GenouArG = { 0.614, 1.767, 0.781 },
			PatteArG = { 0.614, 1.507, 0.16 },
			EpauleAvD = { -0.521, -0.391, 1.574 },
			CoudeAvD = { -0.614, -0.428, 0.781 },
			PatteAvD = { -0.614, -0.465, 0.16 },
			HancheArD = { -0.521, 1.581, 1.574 },
			GenouArD = { -0.614, 1.767, 0.781 },
			PatteArD = { -0.614, 1.507, 0.16 },
		},
		parties = {
			Colonne = {
				corps = { 0, 0.651, 1.723 },
				detail = { 0, 1.305, 2.595 },
				second = { 0, 0.614, 1.388 },
			},
			Poitrine = {
				corps = { 0, -0.167, 1.816 },
				detail = { 0, -0.064, 2.665 },
			},
			Cou = {
				corps = { 0, -0.837, 1.936 },
			},
			Tete = {
				corps = { 0, -1.209, 2.169 },
				detail = { 0, -1.749, 2.337 },
				second = { 0, -1.86, 2.136 },
				sombre = { -0.003, -1.913, 2.089 },
			},
			Machoire = {
				second = { -0.003, -1.86, 1.868 },
				sombre = { -0.003, -1.86, 1.965 },
			},
			Queue1 = {
				corps = { 0, 2.126, 1.993 },
			},
			EpauleAvG = {
				corps = { 0.521, -0.391, 1.189 },
			},
			CoudeAvG = {
				corps = { 0.614, -0.428, 0.606 },
			},
			PatteAvG = {
				sombre = { 0.614, -0.595, 0.141 },
			},
			HancheArG = {
				corps = { 0.521, 1.591, 1.199 },
			},
			GenouArG = {
				corps = { 0.614, 1.676, 0.576 },
			},
			PatteArG = {
				sombre = { 0.614, 1.377, 0.141 },
			},
			EpauleAvD = {
				corps = { -0.521, -0.391, 1.188 },
			},
			CoudeAvD = {
				corps = { -0.614, -0.428, 0.606 },
			},
			PatteAvD = {
				sombre = { -0.614, -0.595, 0.141 },
			},
			HancheArD = {
				corps = { -0.521, 1.592, 1.2 },
			},
			GenouArD = {
				corps = { -0.614, 1.676, 0.576 },
			},
			PatteArD = {
				sombre = { -0.614, 1.377, 0.141 },
			},
		},
	},
	loup_blanc = {
		hauteur = 3.8,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.985, 2.02 },
			Colonne = { 0, 0.392, 2.203 },
			Poitrine = { 0, -0.611, 2.226 },
			Cou = { 0, -1.614, 2.294 },
			Tete = { 0, -2.048, 2.499 },
			Machoire = { 0, -2.846, 2.408 },
			Queue1 = { 0, 1.487, 2.248 },
			Queue2 = { 0, 2.262, 2.591 },
			EpauleAvG = { 0.639, -1.432, 1.929 },
			CoudeAvG = { 0.753, -1.478, 0.958 },
			PatteAvG = { 0.753, -1.523, 0.196 },
			HancheArG = { 0.639, 0.985, 1.929 },
			GenouArG = { 0.753, 1.213, 0.958 },
			PatteArG = { 0.753, 0.894, 0.196 },
			EpauleAvD = { -0.639, -1.432, 1.929 },
			CoudeAvD = { -0.753, -1.478, 0.958 },
			PatteAvD = { -0.753, -1.523, 0.196 },
			HancheArD = { -0.639, 0.985, 1.929 },
			GenouArD = { -0.753, 1.213, 0.958 },
			PatteArD = { -0.753, 0.894, 0.196 },
		},
		parties = {
			Colonne = {
				corps = { 0, -0.155, 2.112 },
				second = { 0, -0.201, 2.396 },
			},
			Poitrine = {
				corps = { 0, -1.158, 2.226 },
				second = { 0, -0.834, 3.257 },
			},
			Cou = {
				corps = { 0, -1.979, 2.372 },
				second = { 0, -1.617, 3.214 },
			},
			Tete = {
				corps = { 0.001, -2.435, 2.899 },
				ivoire = { 0, -3.097, 2.864 },
				second = { 0, -2.783, 3.021 },
				sombre = { 0, -3.298, 2.683 },
			},
			Machoire = {
				second = { -0.004, -3.234, 2.29 },
				sombre = { -0.004, -3.234, 2.408 },
			},
			Queue1 = {
				corps = { 0, 1.983, 2.543 },
			},
			Queue2 = {
				corps = { -0.02, 2.832, 2.928 },
				second = { -0.013, 3.416, 3.203 },
			},
			EpauleAvG = {
				corps = { 0.639, -1.432, 1.457 },
			},
			CoudeAvG = {
				corps = { 0.753, -1.478, 0.743 },
			},
			PatteAvG = {
				sombre = { 0.753, -1.683, 0.173 },
			},
			HancheArG = {
				corps = { 0.639, 0.997, 1.47 },
			},
			GenouArG = {
				corps = { 0.753, 1.101, 0.706 },
			},
			PatteArG = {
				sombre = { 0.753, 0.734, 0.173 },
			},
			EpauleAvD = {
				corps = { -0.639, -1.432, 1.456 },
			},
			CoudeAvD = {
				corps = { -0.753, -1.478, 0.743 },
			},
			PatteAvD = {
				sombre = { -0.753, -1.683, 0.173 },
			},
			HancheArD = {
				corps = { -0.639, 0.998, 1.47 },
			},
			GenouArD = {
				corps = { -0.753, 1.101, 0.706 },
			},
			PatteArD = {
				sombre = { -0.753, 0.734, 0.173 },
			},
		},
	},
	lion_de_cristal = {
		hauteur = 4,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 1.757, 1.831 },
			Colonne = { 0, 1.22, 1.997 },
			Poitrine = { 0, 0.31, 2.018 },
			Cou = { 0, -0.599, 2.08 },
			Tete = { 0, -0.992, 2.266 },
			Machoire = { 0, -1.716, 2.183 },
			Queue1 = { 0, 2.212, 2.038 },
			Queue2 = { 0, 2.419, 2.266 },
			EpauleAvG = { 0.579, -0.434, 1.749 },
			CoudeAvG = { 0.682, -0.475, 0.868 },
			PatteAvG = { 0.682, -0.517, 0.178 },
			HancheArG = { 0.579, 1.757, 1.749 },
			GenouArG = { 0.682, 1.964, 0.868 },
			PatteArG = { 0.682, 1.674, 0.178 },
			EpauleAvD = { -0.579, -0.434, 1.749 },
			CoudeAvD = { -0.682, -0.475, 0.868 },
			PatteAvD = { -0.682, -0.517, 0.178 },
			HancheArD = { -0.579, 1.757, 1.749 },
			GenouArD = { -0.682, 1.964, 0.868 },
			PatteArD = { -0.682, 1.674, 0.178 },
		},
		parties = {
			Colonne = {
				corps = { 0, 0.724, 1.914 },
				detail = { 0.07, 1.57, 3.107 },
				second = { 0, 0.682, 2.172 },
			},
			Poitrine = {
				corps = { 0, -0.186, 2.018 },
				detail = { 0.035, -0.072, 3.325 },
				second = { 0, 0.108, 2.953 },
			},
			Cou = {
				corps = { 0, -0.93, 2.151 },
				second = { 0, -0.602, 2.913 },
			},
			Tete = {
				corps = { 0, -1.344, 2.41 },
				detail = { 0, -1.943, 2.596 },
				second = { 0, -1.659, 2.738 },
				sombre = { -0.003, -2.126, 2.321 },
			},
			Machoire = {
				second = { -0.003, -2.067, 2.075 },
				sombre = { -0.003, -2.067, 2.183 },
			},
			Queue1 = {
				corps = { 0, 2.363, 2.215 },
			},
			EpauleAvG = {
				corps = { 0.579, -0.434, 1.321 },
			},
			CoudeAvG = {
				corps = { 0.682, -0.475, 0.674 },
			},
			PatteAvG = {
				sombre = { 0.682, -0.661, 0.157 },
			},
			HancheArG = {
				corps = { 0.579, 1.768, 1.332 },
			},
			GenouArG = {
				corps = { 0.682, 1.862, 0.64 },
			},
			PatteArG = {
				sombre = { 0.682, 1.53, 0.157 },
			},
			EpauleAvD = {
				corps = { -0.579, -0.434, 1.32 },
			},
			CoudeAvD = {
				corps = { -0.682, -0.475, 0.674 },
			},
			PatteAvD = {
				sombre = { -0.682, -0.661, 0.157 },
			},
			HancheArD = {
				corps = { -0.579, 1.769, 1.333 },
			},
			GenouArD = {
				corps = { -0.682, 1.862, 0.64 },
			},
			PatteArD = {
				sombre = { -0.682, 1.53, 0.157 },
			},
		},
	},
	fennec_de_glace = {
		hauteur = 3.4,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.814, 1.597 },
			Colonne = { 0, 0.346, 1.741 },
			Poitrine = { 0, -0.447, 1.759 },
			Cou = { 0, -1.241, 1.813 },
			Tete = { 0, -1.583, 1.976 },
			Machoire = { 0, -2.214, 1.904 },
			Queue1 = { 0, 1.211, 1.777 },
			Queue2 = { 0.18, 2.076, 1.417 },
			EpauleAvG = { 0.505, -1.096, 1.525 },
			CoudeAvG = { 0.595, -1.132, 0.757 },
			PatteAvG = { 0.595, -1.169, 0.155 },
			HancheArG = { 0.505, 0.814, 1.525 },
			GenouArG = { 0.595, 0.995, 0.757 },
			PatteArG = { 0.595, 0.742, 0.155 },
			EpauleAvD = { -0.505, -1.096, 1.525 },
			CoudeAvD = { -0.595, -1.132, 0.757 },
			PatteAvD = { -0.595, -1.169, 0.155 },
			HancheArD = { -0.505, 0.814, 1.525 },
			GenouArD = { -0.595, 0.995, 0.757 },
			PatteArD = { -0.595, 0.742, 0.155 },
		},
		parties = {
			Colonne = {
				corps = { 0, -0.087, 1.669 },
				second = { 0, -0.123, 1.345 },
			},
			Poitrine = {
				corps = { 0, -0.88, 1.759 },
			},
			Cou = {
				corps = { 0, -1.529, 1.875 },
			},
			Tete = {
				corps = { 0, -1.89, 2.49 },
				ivoire = { 0, -2.412, 2.264 },
				second = { 0, -2.373, 2.494 },
				sombre = { 0, -2.572, 2.121 },
			},
			Machoire = {
				second = { -0.003, -2.52, 1.81 },
				sombre = { -0.003, -2.52, 1.904 },
			},
			Queue1 = {
				second = { 0.07, 1.635, 1.616 },
			},
			Queue2 = {
				second = { 0.363, 2.503, 1.867 },
			},
			EpauleAvG = {
				corps = { 0.505, -1.096, 1.148 },
			},
			CoudeAvG = {
				corps = { 0.595, -1.132, 0.546 },
			},
			PatteAvG = {
				sombre = { 0.595, -1.295, 0.137 },
			},
			HancheArG = {
				corps = { 0.505, 0.849, 1.155 },
			},
			GenouArG = {
				corps = { 0.595, 0.894, 0.526 },
			},
			PatteArG = {
				sombre = { 0.595, 0.616, 0.137 },
			},
			EpauleAvD = {
				corps = { -0.505, -1.096, 1.148 },
			},
			CoudeAvD = {
				corps = { -0.595, -1.132, 0.546 },
			},
			PatteAvD = {
				sombre = { -0.595, -1.295, 0.137 },
			},
			HancheArD = {
				corps = { -0.505, 0.85, 1.156 },
			},
			GenouArD = {
				corps = { -0.595, 0.894, 0.526 },
			},
			PatteArD = {
				sombre = { -0.595, 0.616, 0.137 },
			},
		},
	},
	antilope_des_neiges = {
		hauteur = 2.6,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 1.368, 1.426 },
			Colonne = { 0, 0.95, 1.555 },
			Poitrine = { 0, 0.241, 1.571 },
			Cou = { 0, -0.467, 1.619 },
			Tete = { 0, -0.773, 1.764 },
			Machoire = { 0, -1.336, 1.7 },
			Queue1 = { 0, 1.722, 1.587 },
			Queue2 = { 0, 1.883, 1.764 },
			EpauleAvG = { 0.451, -0.338, 1.362 },
			CoudeAvG = { 0.531, -0.37, 0.676 },
			PatteAvG = { 0.531, -0.402, 0.138 },
			HancheArG = { 0.451, 1.368, 1.362 },
			GenouArG = { 0.531, 1.529, 0.676 },
			PatteArG = { 0.531, 1.304, 0.138 },
			EpauleAvD = { -0.451, -0.338, 1.362 },
			CoudeAvD = { -0.531, -0.37, 0.676 },
			PatteAvD = { -0.531, -0.402, 0.138 },
			HancheArD = { -0.451, 1.368, 1.362 },
			GenouArD = { -0.531, 1.529, 0.676 },
			PatteArD = { -0.531, 1.304, 0.138 },
		},
		parties = {
			Colonne = {
				corps = { 0, 0.563, 1.49 },
				second = { 0, 0.531, 1.691 },
			},
			Poitrine = {
				corps = { 0, -0.145, 1.571 },
				second = { 0, 0.084, 2.299 },
			},
			Cou = {
				corps = { 0, -0.724, 1.674 },
				second = { 0, -0.469, 2.268 },
			},
			Tete = {
				corps = { 0, -1.046, 1.877 },
				ivoire = { 0, -1.513, 2.022 },
				second = { 0, -1.292, 2.132 },
				sombre = { 0, -1.655, 1.893 },
			},
			Machoire = {
				second = { -0.003, -1.609, 1.616 },
				sombre = { -0.003, -1.609, 1.7 },
			},
			Queue1 = {
				corps = { 0, 1.84, 1.724 },
			},
			EpauleAvG = {
				corps = { 0.451, -0.338, 1.028 },
			},
			CoudeAvG = {
				corps = { 0.531, -0.37, 0.525 },
			},
			PatteAvG = {
				sombre = { 0.531, -0.515, 0.122 },
			},
			HancheArG = {
				corps = { 0.451, 1.377, 1.037 },
			},
			GenouArG = {
				corps = { 0.531, 1.45, 0.498 },
			},
			PatteArG = {
				sombre = { 0.531, 1.191, 0.122 },
			},
			EpauleAvD = {
				corps = { -0.451, -0.338, 1.028 },
			},
			CoudeAvD = {
				corps = { -0.531, -0.37, 0.525 },
			},
			PatteAvD = {
				sombre = { -0.531, -0.515, 0.122 },
			},
			HancheArD = {
				corps = { -0.451, 1.377, 1.038 },
			},
			GenouArD = {
				corps = { -0.531, 1.45, 0.498 },
			},
			PatteArD = {
				sombre = { -0.531, 1.191, 0.122 },
			},
		},
	},
	blaireau_scintillant = {
		hauteur = 3.5,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 1.622, 1.691 },
			Colonne = { 0, 1.126, 1.844 },
			Poitrine = { 0, 0.286, 1.863 },
			Cou = { 0, -0.553, 1.92 },
			Tete = { 0, -0.916, 2.092 },
			Machoire = { 0, -1.584, 2.015 },
			Queue1 = { 0, 2.042, 1.882 },
			Queue2 = { 0, 2.233, 2.092 },
			EpauleAvG = { 0.534, -0.401, 1.615 },
			CoudeAvG = { 0.63, -0.439, 0.802 },
			PatteAvG = { 0.63, -0.477, 0.164 },
			HancheArG = { 0.534, 1.622, 1.615 },
			GenouArG = { 0.63, 1.813, 0.802 },
			PatteArG = { 0.63, 1.546, 0.164 },
			EpauleAvD = { -0.534, -0.401, 1.615 },
			CoudeAvD = { -0.63, -0.439, 0.802 },
			PatteAvD = { -0.63, -0.477, 0.164 },
			HancheArD = { -0.534, 1.622, 1.615 },
			GenouArD = { -0.63, 1.813, 0.802 },
			PatteArD = { -0.63, 1.546, 0.164 },
		},
		parties = {
			Colonne = {
				corps = { 0, 0.668, 1.767 },
				detail = { 0, 0.916, 1.977 },
				second = { 0, 0.63, 1.424 },
			},
			Poitrine = {
				corps = { 0, -0.172, 1.863 },
				detail = { 0, 0.057, 1.882 },
			},
			Cou = {
				corps = { 0, -0.858, 1.986 },
			},
			Tete = {
				corps = { 0, -1.241, 2.426 },
				detail = { 0, -1.794, 2.397 },
				ivoire = { 0, -0.738, 3.002 },
				second = { 0, -1.752, 2.506 },
				sombre = { -0.003, -1.963, 2.143 },
			},
			Machoire = {
				second = { -0.003, -1.909, 1.916 },
				sombre = { -0.003, -1.909, 2.015 },
			},
			Queue1 = {
				corps = { 0, 2.181, 2.045 },
			},
			EpauleAvG = {
				corps = { 0.534, -0.401, 1.219 },
			},
			CoudeAvG = {
				corps = { 0.63, -0.439, 0.622 },
			},
			PatteAvG = {
				sombre = { 0.63, -0.611, 0.145 },
			},
			HancheArG = {
				corps = { 0.534, 1.632, 1.23 },
			},
			GenouArG = {
				corps = { 0.63, 1.72, 0.591 },
			},
			PatteArG = {
				sombre = { 0.63, 1.412, 0.145 },
			},
			EpauleAvD = {
				corps = { -0.534, -0.401, 1.219 },
			},
			CoudeAvD = {
				corps = { -0.63, -0.439, 0.622 },
			},
			PatteAvD = {
				sombre = { -0.63, -0.611, 0.145 },
			},
			HancheArD = {
				corps = { -0.534, 1.633, 1.231 },
			},
			GenouArD = {
				corps = { -0.63, 1.72, 0.591 },
			},
			PatteArD = {
				sombre = { -0.63, 1.412, 0.145 },
			},
		},
	},
	ours_des_igloos = {
		hauteur = 2.9,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 1.274, 1.328 },
			Colonne = { 0, 0.884, 1.448 },
			Poitrine = { 0, 0.225, 1.463 },
			Cou = { 0, -0.435, 1.508 },
			Tete = { 0, -0.719, 1.643 },
			Machoire = { 0, -1.244, 1.583 },
			Queue1 = { 0, 1.604, 1.478 },
			Queue2 = { 0, 1.753, 1.643 },
			EpauleAvG = { 0.42, -0.315, 1.268 },
			CoudeAvG = { 0.495, -0.345, 0.629 },
			PatteAvG = { 0.495, -0.375, 0.129 },
			HancheArG = { 0.42, 1.274, 1.268 },
			GenouArG = { 0.495, 1.424, 0.629 },
			PatteArG = { 0.495, 1.214, 0.129 },
			EpauleAvD = { -0.42, -0.315, 1.268 },
			CoudeAvD = { -0.495, -0.345, 0.629 },
			PatteAvD = { -0.495, -0.375, 0.129 },
			HancheArD = { -0.42, 1.274, 1.268 },
			GenouArD = { -0.495, 1.424, 0.629 },
			PatteArD = { -0.495, 1.214, 0.129 },
		},
		parties = {
			Colonne = {
				corps = { 0, 0.525, 1.388 },
				detail = { 0.051, 1.138, 2.252 },
				second = { 0, 0.495, 1.118 },
			},
			Poitrine = {
				corps = { 0, -0.135, 1.463 },
				detail = { 0.026, -0.052, 2.41 },
			},
			Cou = {
				corps = { 0, -0.674, 1.559 },
			},
			Tete = {
				corps = { 0, -0.974, 1.905 },
				detail = { 0, -1.409, 1.882 },
				second = { 0, -1.376, 1.968 },
				sombre = { -0.002, -1.541, 1.683 },
			},
			Machoire = {
				second = { -0.002, -1.499, 1.505 },
				sombre = { -0.002, -1.499, 1.269 },
			},
			Queue1 = {
				corps = { 0, 1.713, 1.606 },
			},
			EpauleAvG = {
				corps = { 0.42, -0.315, 0.958 },
			},
			CoudeAvG = {
				corps = { 0.495, -0.345, 0.489 },
			},
			PatteAvG = {
				sombre = { 0.495, -0.48, 0.114 },
			},
			HancheArG = {
				corps = { 0.42, 1.282, 0.966 },
			},
			GenouArG = {
				corps = { 0.495, 1.35, 0.464 },
			},
			PatteArG = {
				sombre = { 0.495, 1.109, 0.114 },
			},
			EpauleAvD = {
				corps = { -0.42, -0.315, 0.957 },
			},
			CoudeAvD = {
				corps = { -0.495, -0.345, 0.489 },
			},
			PatteAvD = {
				sombre = { -0.495, -0.48, 0.114 },
			},
			HancheArD = {
				corps = { -0.42, 1.282, 0.966 },
			},
			GenouArD = {
				corps = { -0.495, 1.35, 0.464 },
			},
			PatteArD = {
				sombre = { -0.495, 1.109, 0.114 },
			},
		},
	},
	mouflon_cristallin = {
		hauteur = 3.6,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.391, 1.573 },
			Colonne = { 0, -0.331, 1.795 },
			Poitrine = { 0, -1.554, 1.823 },
			Cou = { 0, -2.777, 1.906 },
			Tete = { 0, -3.305, 1.656 },
			Machoire = { 0, -4.278, 1.545 },
			Queue1 = { 0, 1.003, 1.851 },
			Queue2 = { 0.556, 2.781, 1.128 },
			EpauleAvG = { 0.778, -2.555, 1.684 },
			CoudeAvG = { 1.834, -2.721, 1.351 },
			PatteAvG = { 1.945, -2.999, 0.211 },
			HancheArG = { 0.778, 0.391, 1.684 },
			GenouArG = { 1.834, 0.224, 1.351 },
			PatteArG = { 1.945, -0.053, 0.211 },
			EpauleAvD = { -0.778, -2.555, 1.684 },
			CoudeAvD = { -1.834, -2.721, 1.351 },
			PatteAvD = { -1.945, -2.999, 0.211 },
			HancheArD = { -0.778, 0.391, 1.684 },
			GenouArD = { -1.834, 0.224, 1.351 },
			PatteArD = { -1.945, -0.053, 0.211 },
		},
		parties = {
			Colonne = {
				corps = { 0, -0.998, 1.684 },
				detail = { 0, -0.637, 1.99 },
				second = { 0, -1.054, 2.031 },
			},
			Poitrine = {
				corps = { 0, -2.221, 1.823 },
				detail = { 0, -1.888, 1.851 },
				second = { 0.001, -1.825, 2.866 },
			},
			Cou = {
				corps = { 0, -3.27, 1.906 },
				second = { 0.001, -2.781, 2.634 },
			},
			Tete = {
				corps = { 0, -3.777, 1.851 },
				detail = { 0, -4.583, 2.101 },
				second = { 0.001, -4.201, 2.292 },
				sombre = { -0.004, -4.829, 1.731 },
			},
			Machoire = {
				second = { -0.004, -4.75, 1.401 },
				sombre = { -0.004, -4.75, 1.545 },
			},
			Queue1 = {
				corps = { 0.184, 1.834, 1.596 },
			},
			Queue2 = {
				corps = { 0.223, 3.797, 1.139 },
				detail = { 0.323, 5.233, 2.117 },
			},
			EpauleAvG = {
				corps = { 1.289, -2.584, 1.569 },
			},
			CoudeAvG = {
				corps = { 1.85, -2.821, 0.916 },
			},
			PatteAvG = {
				sombre = { 1.945, -3.11, 0.211 },
			},
			HancheArG = {
				corps = { 1.289, 0.361, 1.569 },
			},
			GenouArG = {
				corps = { 1.85, 0.124, 0.916 },
			},
			PatteArG = {
				sombre = { 1.945, -0.165, 0.211 },
			},
			EpauleAvD = {
				corps = { -1.289, -2.584, 1.569 },
			},
			CoudeAvD = {
				corps = { -1.849, -2.821, 0.918 },
			},
			PatteAvD = {
				sombre = { -1.945, -3.11, 0.211 },
			},
			HancheArD = {
				corps = { -1.289, 0.361, 1.569 },
			},
			GenouArD = {
				corps = { -1.849, 0.125, 0.918 },
			},
			PatteArD = {
				sombre = { -1.945, -0.165, 0.211 },
			},
		},
	},
	grenouille_des_neiges = {
		hauteur = 3.4,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.893, 1.74 },
			Colonne = { 0, 0.382, 1.897 },
			Poitrine = { 0, -0.482, 1.917 },
			Cou = { 0, -1.346, 1.976 },
			Tete = { 0, -1.719, 2.153 },
			Machoire = { 0, -2.407, 2.074 },
			Queue1 = { 0, 1.325, 1.936 },
			Queue2 = { 0.196, 2.268, 1.544 },
			EpauleAvG = { 0.55, -1.189, 1.662 },
			CoudeAvG = { 0.648, -1.228, 0.825 },
			PatteAvG = { 0.648, -1.267, 0.169 },
			HancheArG = { 0.55, 0.893, 1.662 },
			GenouArG = { 0.648, 1.089, 0.825 },
			PatteArG = { 0.648, 0.814, 0.169 },
			EpauleAvD = { -0.55, -1.189, 1.662 },
			CoudeAvD = { -0.648, -1.228, 0.825 },
			PatteAvD = { -0.648, -1.267, 0.169 },
			HancheArD = { -0.55, 0.893, 1.662 },
			GenouArD = { -0.648, 1.089, 0.825 },
			PatteArD = { -0.648, 0.814, 0.169 },
		},
		parties = {
			Colonne = {
				corps = { 0, -0.089, 1.819 },
				detail = { -0.007, 0.467, 2.83 },
				second = { 0, -0.128, 1.465 },
			},
			Poitrine = {
				corps = { 0, -0.953, 1.917 },
				detail = { -0.009, -0.713, 2.923 },
			},
			Cou = {
				corps = { 0, -1.66, 2.043 },
			},
			Tete = {
				corps = { 0, -2.053, 2.29 },
				detail = { 0, -2.623, 2.467 },
				second = { 0, -2.74, 2.255 },
				sombre = { -0.003, -2.796, 2.206 },
			},
			Machoire = {
				ivoire = { -0.005, -3.046, 2.228 },
				second = { -0.003, -2.74, 1.972 },
				sombre = { -0.003, -2.74, 2.074 },
			},
			Queue1 = {
				second = { 0.076, 1.787, 1.761 },
			},
			Queue2 = {
				second = { 0.395, 2.733, 2.034 },
			},
			EpauleAvG = {
				corps = { 0.55, -1.189, 1.251 },
			},
			CoudeAvG = {
				corps = { 0.648, -1.228, 0.595 },
			},
			PatteAvG = {
				sombre = { 0.648, -1.405, 0.149 },
			},
			HancheArG = {
				corps = { 0.55, 0.931, 1.259 },
			},
			GenouArG = {
				corps = { 0.648, 0.98, 0.573 },
			},
			PatteArG = {
				sombre = { 0.648, 0.677, 0.149 },
			},
			EpauleAvD = {
				corps = { -0.55, -1.189, 1.251 },
			},
			CoudeAvD = {
				corps = { -0.648, -1.228, 0.595 },
			},
			PatteAvD = {
				sombre = { -0.648, -1.405, 0.149 },
			},
			HancheArD = {
				corps = { -0.55, 0.931, 1.259 },
			},
			GenouArD = {
				corps = { -0.648, 0.98, 0.573 },
			},
			PatteArD = {
				sombre = { -0.648, 0.677, 0.149 },
			},
		},
	},
	lionne_de_la_couronne = {
		hauteur = 2.1,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.922, 0.962 },
			Colonne = { 0, 0.64, 1.048 },
			Poitrine = { 0, 0.163, 1.059 },
			Cou = { 0, -0.315, 1.092 },
			Tete = { 0, -0.521, 1.189 },
			Machoire = { 0, -0.901, 1.146 },
			Queue1 = { 0, 1.161, 1.07 },
			Queue2 = { 0, 1.27, 1.189 },
			EpauleAvG = { 0.304, -0.228, 0.918 },
			CoudeAvG = { 0.358, -0.25, 0.456 },
			PatteAvG = { 0.358, -0.271, 0.093 },
			HancheArG = { 0.304, 0.922, 0.918 },
			GenouArG = { 0.358, 1.031, 0.456 },
			PatteArG = { 0.358, 0.879, 0.093 },
			EpauleAvD = { -0.304, -0.228, 0.918 },
			CoudeAvD = { -0.358, -0.25, 0.456 },
			PatteAvD = { -0.358, -0.271, 0.093 },
			HancheArD = { -0.304, 0.922, 0.918 },
			GenouArD = { -0.358, 1.031, 0.456 },
			PatteArD = { -0.358, 0.879, 0.093 },
		},
		parties = {
			Colonne = {
				corps = { 0, 0.38, 1.005 },
				detail = { 0.037, 0.815, 1.631 },
				second = { 0, 0.358, 0.81 },
			},
			Poitrine = {
				corps = { 0, -0.098, 1.059 },
				detail = { -0.005, -0.028, 1.726 },
			},
			Cou = {
				corps = { 0, -0.488, 1.129 },
			},
			Tete = {
				corps = { 0, -0.705, 1.38 },
				detail = { 0, -1.02, 1.363 },
				second = { 0, -0.996, 1.425 },
				sombre = { -0.002, -1.116, 1.219 },
			},
			Machoire = {
				second = { -0.002, -1.085, 1.09 },
				sombre = { -0.002, -1.085, 1.146 },
			},
			Queue1 = {
				corps = { 0, 1.24, 1.163 },
			},
			EpauleAvG = {
				corps = { 0.304, -0.228, 0.693 },
			},
			CoudeAvG = {
				corps = { 0.358, -0.25, 0.354 },
			},
			PatteAvG = {
				sombre = { 0.358, -0.347, 0.082 },
			},
			HancheArG = {
				corps = { 0.304, 0.928, 0.699 },
			},
			GenouArG = {
				corps = { 0.358, 0.978, 0.336 },
			},
			PatteArG = {
				sombre = { 0.358, 0.803, 0.082 },
			},
			EpauleAvD = {
				corps = { -0.304, -0.228, 0.693 },
			},
			CoudeAvD = {
				corps = { -0.358, -0.25, 0.354 },
			},
			PatteAvD = {
				sombre = { -0.358, -0.347, 0.082 },
			},
			HancheArD = {
				corps = { -0.304, 0.929, 0.7 },
			},
			GenouArD = {
				corps = { -0.358, 0.978, 0.336 },
			},
			PatteArD = {
				sombre = { -0.358, 0.803, 0.082 },
			},
		},
	},
	lynx_des_congeres = {
		hauteur = 2.7,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.492, 1.01 },
			Colonne = { 0, 0.196, 1.101 },
			Poitrine = { 0, -0.305, 1.113 },
			Cou = { 0, -0.807, 1.147 },
			Tete = { 0, -1.024, 1.249 },
			Machoire = { 0, -1.423, 1.204 },
			Queue1 = { 0, 0.743, 1.124 },
			Queue2 = { 0, 1.131, 1.295 },
			EpauleAvG = { 0.319, -0.716, 0.964 },
			CoudeAvG = { 0.376, -0.739, 0.479 },
			PatteAvG = { 0.376, -0.761, 0.098 },
			HancheArG = { 0.319, 0.492, 0.964 },
			GenouArG = { 0.376, 0.606, 0.479 },
			PatteArG = { 0.376, 0.447, 0.098 },
			EpauleAvD = { -0.319, -0.716, 0.964 },
			CoudeAvD = { -0.376, -0.739, 0.479 },
			PatteAvD = { -0.376, -0.761, 0.098 },
			HancheArD = { -0.319, 0.492, 0.964 },
			GenouArD = { -0.376, 0.606, 0.479 },
			PatteArD = { -0.376, 0.447, 0.098 },
		},
		parties = {
			Colonne = {
				corps = { 0, -0.077, 1.056 },
				second = { 0, -0.1, 0.85 },
			},
			Poitrine = {
				corps = { 0, -0.579, 1.113 },
			},
			Cou = {
				corps = { 0, -0.989, 1.186 },
			},
			Tete = {
				corps = { 0, -1.217, 1.574 },
				ivoire = { 0, -1.548, 1.432 },
				second = { 0, -1.393, 1.952 },
				sombre = { 0, -1.649, 1.341 },
			},
			Machoire = {
				second = { -0.002, -1.616, 1.144 },
				sombre = { -0.002, -1.616, 1.204 },
			},
			Queue1 = {
				corps = { 0, 0.991, 1.271 },
			},
			Queue2 = {
				corps = { -0.01, 1.416, 1.463 },
				second = { -0.006, 1.707, 1.601 },
			},
			EpauleAvG = {
				corps = { 0.319, -0.716, 0.728 },
			},
			CoudeAvG = {
				corps = { 0.376, -0.739, 0.372 },
			},
			PatteAvG = {
				sombre = { 0.376, -0.841, 0.087 },
			},
			HancheArG = {
				corps = { 0.319, 0.499, 0.735 },
			},
			GenouArG = {
				corps = { 0.376, 0.551, 0.353 },
			},
			PatteArG = {
				sombre = { 0.376, 0.367, 0.087 },
			},
			EpauleAvD = {
				corps = { -0.319, -0.716, 0.728 },
			},
			CoudeAvD = {
				corps = { -0.376, -0.739, 0.372 },
			},
			PatteAvD = {
				sombre = { -0.376, -0.841, 0.087 },
			},
			HancheArD = {
				corps = { -0.319, 0.499, 0.735 },
			},
			GenouArD = {
				corps = { -0.376, 0.551, 0.353 },
			},
			PatteArD = {
				sombre = { -0.376, 0.367, 0.087 },
			},
		},
	},
	salamandre = {
		hauteur = 2.8,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.279, 1.123 },
			Colonne = { 0, -0.237, 1.282 },
			Poitrine = { 0, -1.11, 1.302 },
			Cou = { 0, -1.983, 1.361 },
			Tete = { 0, -2.36, 1.183 },
			Machoire = { 0, -3.054, 1.103 },
			Queue1 = { 0, 0.716, 1.321 },
			Queue2 = { 0.397, 1.986, 0.806 },
			EpauleAvG = { 0.556, -1.824, 1.202 },
			CoudeAvG = { 1.31, -1.943, 0.964 },
			PatteAvG = { 1.389, -2.141, 0.151 },
			HancheArG = { 0.556, 0.279, 1.202 },
			GenouArG = { 1.31, 0.16, 0.964 },
			PatteArG = { 1.389, -0.038, 0.151 },
			EpauleAvD = { -0.556, -1.824, 1.202 },
			CoudeAvD = { -1.31, -1.943, 0.964 },
			PatteAvD = { -1.389, -2.141, 0.151 },
			HancheArD = { -0.556, 0.279, 1.202 },
			GenouArD = { -1.31, 0.16, 0.964 },
			PatteArD = { -1.389, -0.038, 0.151 },
		},
		parties = {
			Colonne = {
				corps = { 0, -0.713, 1.202 },
				detail = { -0.007, -0.151, 2.224 },
				second = { 0, -0.752, 0.845 },
				sombre = { 0, -0.102, 2.112 },
			},
			Poitrine = {
				corps = { 0, -1.586, 1.302 },
				detail = { -0.009, -1.343, 2.318 },
				sombre = { 0, -1.471, 2.112 },
			},
			Cou = {
				corps = { 0, -2.334, 1.361 },
			},
			Tete = {
				corps = { 0, -2.697, 1.321 },
				detail = { 0, -3.272, 1.5 },
				second = { 0, -3.391, 1.286 },
				sombre = { -0.003, -3.448, 1.236 },
			},
			Machoire = {
				second = { -0.003, -3.391, 1 },
				sombre = { -0.003, -3.391, 1.103 },
			},
			Queue1 = {
				corps = { 0.131, 1.309, 1.139 },
			},
			Queue2 = {
				corps = { 0.159, 2.711, 0.813 },
				detail = { 0.23, 3.736, 1.512 },
			},
			EpauleAvG = {
				corps = { 0.92, -1.845, 1.12 },
			},
			CoudeAvG = {
				corps = { 1.321, -2.014, 0.654 },
			},
			PatteAvG = {
				sombre = { 1.389, -2.221, 0.151 },
			},
			HancheArG = {
				corps = { 0.92, 0.258, 1.12 },
			},
			GenouArG = {
				corps = { 1.321, 0.089, 0.654 },
			},
			PatteArG = {
				sombre = { 1.389, -0.118, 0.151 },
			},
			EpauleAvD = {
				corps = { -0.92, -1.845, 1.12 },
			},
			CoudeAvD = {
				corps = { -1.32, -2.014, 0.656 },
			},
			PatteAvD = {
				sombre = { -1.389, -2.221, 0.151 },
			},
			HancheArD = {
				corps = { -0.92, 0.258, 1.12 },
			},
			GenouArD = {
				corps = { -1.32, 0.089, 0.656 },
			},
			PatteArD = {
				sombre = { -1.389, -0.118, 0.151 },
			},
		},
	},
	loup_rose = {
		hauteur = 3,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.778, 1.595 },
			Colonne = { 0, 0.31, 1.739 },
			Poitrine = { 0, -0.482, 1.757 },
			Cou = { 0, -1.275, 1.811 },
			Tete = { 0, -1.617, 1.973 },
			Machoire = { 0, -2.247, 1.901 },
			Queue1 = { 0, 1.174, 1.775 },
			Queue2 = { 0, 1.786, 2.045 },
			EpauleAvG = { 0.504, -1.131, 1.523 },
			CoudeAvG = { 0.594, -1.167, 0.756 },
			PatteAvG = { 0.594, -1.203, 0.155 },
			HancheArG = { 0.504, 0.778, 1.523 },
			GenouArG = { 0.594, 0.958, 0.756 },
			PatteArG = { 0.594, 0.706, 0.155 },
			EpauleAvD = { -0.504, -1.131, 1.523 },
			CoudeAvD = { -0.594, -1.167, 0.756 },
			PatteAvD = { -0.594, -1.203, 0.155 },
			HancheArD = { -0.504, 0.778, 1.523 },
			GenouArD = { -0.594, 0.958, 0.756 },
			PatteArD = { -0.594, 0.706, 0.155 },
		},
		parties = {
			Colonne = {
				corps = { 0, -0.122, 1.667 },
				second = { 0, -0.158, 1.343 },
			},
			Poitrine = {
				corps = { 0, -0.914, 1.757 },
			},
			Cou = {
				corps = { 0, -1.562, 1.873 },
			},
			Tete = {
				corps = { 0, -1.923, 2.289 },
				ivoire = { 0, -2.445, 2.261 },
				second = { 0, -2.405, 2.364 },
				sombre = { 0, -2.604, 2.118 },
			},
			Machoire = {
				second = { -0.003, -2.553, 1.808 },
				sombre = { -0.003, -2.553, 1.901 },
			},
			Queue1 = {
				corps = { 0, 1.566, 2.008 },
			},
			Queue2 = {
				corps = { -0.016, 2.236, 2.311 },
				second = { -0.01, 2.697, 2.529 },
			},
			EpauleAvG = {
				corps = { 0.504, -1.131, 1.15 },
			},
			CoudeAvG = {
				corps = { 0.594, -1.167, 0.587 },
			},
			PatteAvG = {
				sombre = { 0.594, -1.329, 0.137 },
			},
			HancheArG = {
				corps = { 0.504, 0.787, 1.16 },
			},
			GenouArG = {
				corps = { 0.594, 0.87, 0.558 },
			},
			PatteArG = {
				sombre = { 0.594, 0.58, 0.137 },
			},
			EpauleAvD = {
				corps = { -0.504, -1.131, 1.149 },
			},
			CoudeAvD = {
				corps = { -0.594, -1.167, 0.587 },
			},
			PatteAvD = {
				sombre = { -0.594, -1.329, 0.137 },
			},
			HancheArD = {
				corps = { -0.504, 0.788, 1.161 },
			},
			GenouArD = {
				corps = { -0.594, 0.87, 0.558 },
			},
			PatteArD = {
				sombre = { -0.594, 0.58, 0.137 },
			},
		},
	},
	pangolin_des_forges = {
		hauteur = 2.5,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.652, 1.279 },
			Colonne = { 0, 0.277, 1.395 },
			Poitrine = { 0, -0.358, 1.409 },
			Cou = { 0, -0.994, 1.453 },
			Tete = { 0, -1.268, 1.583 },
			Machoire = { 0, -1.774, 1.525 },
			Queue1 = { 0, 0.97, 1.424 },
			Queue2 = { 0.144, 1.663, 1.135 },
			EpauleAvG = { 0.404, -0.878, 1.222 },
			CoudeAvG = { 0.477, -0.907, 0.607 },
			PatteAvG = { 0.477, -0.936, 0.124 },
			HancheArG = { 0.404, 0.652, 1.222 },
			GenouArG = { 0.477, 0.797, 0.607 },
			PatteArG = { 0.477, 0.595, 0.124 },
			EpauleAvD = { -0.404, -0.878, 1.222 },
			CoudeAvD = { -0.477, -0.907, 0.607 },
			PatteAvD = { -0.477, -0.936, 0.124 },
			HancheArD = { -0.404, 0.652, 1.222 },
			GenouArD = { -0.477, 0.797, 0.607 },
			PatteArD = { -0.477, 0.595, 0.124 },
		},
		parties = {
			Colonne = {
				corps = { 0, -0.07, 1.337 },
				detail = { -0.005, 0.339, 2.081 },
				second = { 0, -0.099, 1.077 },
			},
			Poitrine = {
				corps = { 0, -0.705, 1.409 },
				detail = { -0.006, -0.528, 2.149 },
			},
			Cou = {
				corps = { 0, -1.225, 1.502 },
			},
			Tete = {
				corps = { 0, -1.514, 1.684 },
				detail = { 0, -1.933, 1.814 },
				second = { 0, -2.019, 1.658 },
				sombre = { -0.002, -2.06, 1.622 },
			},
			Machoire = {
				second = { -0.002, -2.019, 1.45 },
				sombre = { -0.002, -2.019, 1.525 },
			},
			Queue1 = {
				second = { 0.056, 1.309, 1.295 },
			},
			Queue2 = {
				second = { 0.291, 2.005, 1.496 },
			},
			EpauleAvG = {
				corps = { 0.404, -0.878, 0.92 },
			},
			CoudeAvG = {
				corps = { 0.477, -0.907, 0.437 },
			},
			PatteAvG = {
				sombre = { 0.477, -1.037, 0.11 },
			},
			HancheArG = {
				corps = { 0.404, 0.68, 0.925 },
			},
			GenouArG = {
				corps = { 0.477, 0.716, 0.421 },
			},
			PatteArG = {
				sombre = { 0.477, 0.494, 0.11 },
			},
			EpauleAvD = {
				corps = { -0.404, -0.878, 0.92 },
			},
			CoudeAvD = {
				corps = { -0.477, -0.907, 0.437 },
			},
			PatteAvD = {
				sombre = { -0.477, -1.037, 0.11 },
			},
			HancheArD = {
				corps = { -0.404, 0.681, 0.926 },
			},
			GenouArD = {
				corps = { -0.477, 0.716, 0.421 },
			},
			PatteArD = {
				sombre = { -0.477, 0.494, 0.11 },
			},
		},
	},
	loutre_incandescente = {
		hauteur = 3.1,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 1.402, 1.456 },
			Colonne = { 0, 0.974, 1.588 },
			Poitrine = { 0, 0.251, 1.604 },
			Cou = { 0, -0.472, 1.653 },
			Tete = { 0, -0.784, 1.801 },
			Machoire = { 0, -1.359, 1.736 },
			Queue1 = { 0, 1.763, 1.621 },
			Queue2 = { 0, 1.928, 1.801 },
			EpauleAvG = { 0.46, -0.34, 1.39 },
			CoudeAvG = { 0.542, -0.373, 0.69 },
			PatteAvG = { 0.542, -0.406, 0.141 },
			HancheArG = { 0.46, 1.402, 1.39 },
			GenouArG = { 0.542, 1.566, 0.69 },
			PatteArG = { 0.542, 1.336, 0.141 },
			EpauleAvD = { -0.46, -0.34, 1.39 },
			CoudeAvD = { -0.542, -0.373, 0.69 },
			PatteAvD = { -0.542, -0.406, 0.141 },
			HancheArD = { -0.46, 1.402, 1.39 },
			GenouArD = { -0.542, 1.566, 0.69 },
			PatteArD = { -0.542, 1.336, 0.141 },
		},
		parties = {
			Colonne = {
				corps = { 0, 0.58, 1.522 },
				second = { 0, 0.547, 1.226 },
			},
			Poitrine = {
				corps = { 0, -0.143, 1.604 },
			},
			Cou = {
				corps = { 0, -0.734, 1.71 },
			},
			Tete = {
				corps = { 0, -1.064, 2.27 },
				ivoire = { 0, -1.54, 2.064 },
				second = { 0, -1.504, 2.274 },
				sombre = { 0, -1.686, 1.933 },
			},
			Machoire = {
				ivoire = { -0.004, -1.895, 1.865 },
				second = { -0.003, -1.639, 1.65 },
				sombre = { -0.003, -1.639, 1.736 },
			},
			Queue1 = {
				corps = { 0, 1.883, 1.761 },
			},
			EpauleAvG = {
				corps = { 0.46, -0.34, 1.05 },
			},
			CoudeAvG = {
				corps = { 0.542, -0.373, 0.536 },
			},
			PatteAvG = {
				sombre = { 0.542, -0.521, 0.125 },
			},
			HancheArG = {
				corps = { 0.46, 1.41, 1.059 },
			},
			GenouArG = {
				corps = { 0.542, 1.485, 0.509 },
			},
			PatteArG = {
				sombre = { 0.542, 1.221, 0.125 },
			},
			EpauleAvD = {
				corps = { -0.46, -0.34, 1.049 },
			},
			CoudeAvD = {
				corps = { -0.542, -0.373, 0.536 },
			},
			PatteAvD = {
				sombre = { -0.542, -0.521, 0.125 },
			},
			HancheArD = {
				corps = { -0.46, 1.411, 1.06 },
			},
			GenouArD = {
				corps = { -0.542, 1.485, 0.509 },
			},
			PatteArD = {
				sombre = { -0.542, 1.221, 0.125 },
			},
		},
	},
	chat_incandescent = {
		hauteur = 2.1,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.253, 1.019 },
			Colonne = { 0, -0.215, 1.163 },
			Poitrine = { 0, -1.007, 1.181 },
			Cou = { 0, -1.799, 1.235 },
			Tete = { 0, -2.141, 1.073 },
			Machoire = { 0, -2.771, 1.001 },
			Queue1 = { 0, 0.65, 1.199 },
			Queue2 = { 0.36, 1.802, 0.731 },
			EpauleAvG = { 0.504, -1.655, 1.091 },
			CoudeAvG = { 1.188, -1.763, 0.875 },
			PatteAvG = { 1.26, -1.943, 0.137 },
			HancheArG = { 0.504, 0.253, 1.091 },
			GenouArG = { 1.188, 0.145, 0.875 },
			PatteArG = { 1.26, -0.035, 0.137 },
			EpauleAvD = { -0.504, -1.655, 1.091 },
			CoudeAvD = { -1.188, -1.763, 0.875 },
			PatteAvD = { -1.26, -1.943, 0.137 },
			HancheArD = { -0.504, 0.253, 1.091 },
			GenouArD = { -1.188, 0.145, 0.875 },
			PatteArD = { -1.26, -0.035, 0.137 },
		},
		parties = {
			Colonne = {
				corps = { 0, -0.647, 1.091 },
				second = { 0, -0.683, 0.767 },
			},
			Poitrine = {
				corps = { 0, -1.439, 1.181 },
			},
			Cou = {
				corps = { 0, -2.118, 1.235 },
			},
			Tete = {
				corps = { 0, -2.447, 1.388 },
				ivoire = { 0, -2.969, 1.361 },
				second = { 0, -2.93, 1.464 },
				sombre = { 0, -3.129, 1.218 },
			},
			Machoire = {
				second = { -0.003, -3.077, 0.907 },
				sombre = { -0.003, -3.077, 1.001 },
			},
			Queue1 = {
				corps = { 0.119, 1.188, 1.034 },
			},
			Queue2 = {
				corps = { 0.144, 2.46, 0.738 },
				detail = { 0.209, 3.391, 1.372 },
			},
			EpauleAvG = {
				corps = { 0.835, -1.674, 1.016 },
			},
			CoudeAvG = {
				corps = { 1.198, -1.828, 0.593 },
			},
			PatteAvG = {
				sombre = { 1.26, -2.015, 0.137 },
			},
			HancheArG = {
				corps = { 0.835, 0.234, 1.016 },
			},
			GenouArG = {
				corps = { 1.198, 0.081, 0.593 },
			},
			PatteArG = {
				sombre = { 1.26, -0.107, 0.137 },
			},
			EpauleAvD = {
				corps = { -0.835, -1.674, 1.016 },
			},
			CoudeAvD = {
				corps = { -1.198, -1.828, 0.595 },
			},
			PatteAvD = {
				sombre = { -1.26, -2.015, 0.137 },
			},
			HancheArD = {
				corps = { -0.835, 0.234, 1.016 },
			},
			GenouArD = {
				corps = { -1.198, 0.081, 0.595 },
			},
			PatteArD = {
				sombre = { -1.26, -0.107, 0.137 },
			},
		},
	},
	crapaud_des_cendres = {
		hauteur = 2.3,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 1.066, 1.111 },
			Colonne = { 0, 0.74, 1.212 },
			Poitrine = { 0, 0.188, 1.224 },
			Cou = { 0, -0.364, 1.262 },
			Tete = { 0, -0.602, 1.375 },
			Machoire = { 0, -1.041, 1.324 },
			Queue1 = { 0, 1.342, 1.237 },
			Queue2 = { 0, 1.467, 1.375 },
			EpauleAvG = { 0.351, -0.263, 1.061 },
			CoudeAvG = { 0.414, -0.288, 0.527 },
			PatteAvG = { 0.414, -0.314, 0.108 },
			HancheArG = { 0.351, 1.066, 1.061 },
			GenouArG = { 0.414, 1.192, 0.527 },
			PatteArG = { 0.414, 1.016, 0.108 },
			EpauleAvD = { -0.351, -0.263, 1.061 },
			CoudeAvD = { -0.414, -0.288, 0.527 },
			PatteAvD = { -0.414, -0.314, 0.108 },
			HancheArD = { -0.351, 1.066, 1.061 },
			GenouArD = { -0.414, 1.192, 0.527 },
			PatteArD = { -0.414, 1.016, 0.108 },
		},
		parties = {
			Colonne = {
				corps = { 0, 0.439, 1.161 },
				second = { 0, 0.414, 0.936 },
			},
			Poitrine = {
				corps = { 0, -0.113, 1.224 },
			},
			Cou = {
				corps = { 0, -0.564, 1.305 },
			},
			Tete = {
				corps = { 0, -0.815, 1.462 },
				ivoire = { 0, -0.631, 1.895 },
				second = { 0, -1.254, 1.44 },
				sombre = { 0, -1.29, 1.475 },
			},
			Machoire = {
				second = { -0.002, -1.254, 1.259 },
				sombre = { -0.002, -1.254, 1.062 },
			},
			Queue1 = {
				corps = { 0, 1.433, 1.344 },
			},
			EpauleAvG = {
				corps = { 0.351, -0.263, 0.801 },
			},
			CoudeAvG = {
				corps = { 0.414, -0.288, 0.409 },
			},
			PatteAvG = {
				sombre = { 0.414, -0.401, 0.095 },
			},
			HancheArG = {
				corps = { 0.351, 1.073, 0.808 },
			},
			GenouArG = {
				corps = { 0.414, 1.13, 0.388 },
			},
			PatteArG = {
				sombre = { 0.414, 0.928, 0.095 },
			},
			EpauleAvD = {
				corps = { -0.351, -0.263, 0.801 },
			},
			CoudeAvD = {
				corps = { -0.414, -0.288, 0.409 },
			},
			PatteAvD = {
				sombre = { -0.414, -0.401, 0.095 },
			},
			HancheArD = {
				corps = { -0.351, 1.073, 0.809 },
			},
			GenouArD = {
				corps = { -0.414, 1.13, 0.388 },
			},
			PatteArD = {
				sombre = { -0.414, 0.928, 0.095 },
			},
		},
	},
	lezard_du_magma = {
		hauteur = 2.9,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.301, 1.184 },
			Colonne = { 0, -0.243, 1.352 },
			Poitrine = { 0, -1.164, 1.372 },
			Cou = { 0, -2.085, 1.435 },
			Tete = { 0, -2.482, 1.247 },
			Machoire = { 0, -3.214, 1.163 },
			Queue1 = { 0, 0.761, 1.393 },
			Queue2 = { 0.418, 2.1, 0.849 },
			EpauleAvG = { 0.586, -1.917, 1.268 },
			CoudeAvG = { 1.381, -2.043, 1.017 },
			PatteAvG = { 1.465, -2.252, 0.159 },
			HancheArG = { 0.586, 0.301, 1.268 },
			GenouArG = { 1.381, 0.175, 1.017 },
			PatteArG = { 1.465, -0.034, 0.159 },
			EpauleAvD = { -0.586, -1.917, 1.268 },
			CoudeAvD = { -1.381, -2.043, 1.017 },
			PatteAvD = { -1.465, -2.252, 0.159 },
			HancheArD = { -0.586, 0.301, 1.268 },
			GenouArD = { -1.381, 0.175, 1.017 },
			PatteArD = { -1.465, -0.034, 0.159 },
		},
		parties = {
			Colonne = {
				corps = { 0, -0.746, 1.268 },
				second = { 0, -0.787, 0.891 },
			},
			Poitrine = {
				corps = { 0, -1.666, 1.372 },
			},
			Cou = {
				corps = { 0, -2.455, 1.435 },
			},
			Tete = {
				corps = { 0, -2.838, 1.843 },
				ivoire = { 0, -3.444, 1.582 },
				second = { 0, -3.399, 1.849 },
				sombre = { 0, -3.629, 1.415 },
			},
			Machoire = {
				ivoire = { -0.005, -3.896, 1.327 },
				second = { -0.003, -3.57, 1.054 },
				sombre = { -0.003, -3.57, 1.163 },
			},
			Queue1 = {
				corps = { 0.139, 1.386, 1.201 },
			},
			Queue2 = {
				corps = { 0.168, 2.864, 0.857 },
				detail = { 0.243, 3.946, 1.594 },
			},
			EpauleAvG = {
				corps = { 0.97, -1.94, 1.181 },
			},
			CoudeAvG = {
				corps = { 1.392, -2.118, 0.69 },
			},
			PatteAvG = {
				sombre = { 1.465, -2.336, 0.159 },
			},
			HancheArG = {
				corps = { 0.97, 0.278, 1.181 },
			},
			GenouArG = {
				corps = { 1.392, 0.1, 0.69 },
			},
			PatteArG = {
				sombre = { 1.465, -0.118, 0.159 },
			},
			EpauleAvD = {
				corps = { -0.97, -1.94, 1.181 },
			},
			CoudeAvD = {
				corps = { -1.392, -2.118, 0.691 },
			},
			PatteAvD = {
				sombre = { -1.465, -2.336, 0.159 },
			},
			HancheArD = {
				corps = { -0.97, 0.278, 1.181 },
			},
			GenouArD = {
				corps = { -1.392, 0.1, 0.691 },
			},
			PatteArD = {
				sombre = { -1.465, -0.118, 0.159 },
			},
		},
	},
	lion_de_braise = {
		hauteur = 2.7,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 1.186, 1.236 },
			Colonne = { 0, 0.823, 1.348 },
			Poitrine = { 0, 0.209, 1.362 },
			Cou = { 0, -0.405, 1.404 },
			Tete = { 0, -0.67, 1.529 },
			Machoire = { 0, -1.158, 1.473 },
			Queue1 = { 0, 1.493, 1.376 },
			Queue2 = { 0, 1.633, 1.529 },
			EpauleAvG = { 0.391, -0.293, 1.18 },
			CoudeAvG = { 0.46, -0.321, 0.586 },
			PatteAvG = { 0.46, -0.349, 0.12 },
			HancheArG = { 0.391, 1.186, 1.18 },
			GenouArG = { 0.46, 1.326, 0.586 },
			PatteArG = { 0.46, 1.13, 0.12 },
			EpauleAvD = { -0.391, -0.293, 1.18 },
			CoudeAvD = { -0.46, -0.321, 0.586 },
			PatteAvD = { -0.46, -0.349, 0.12 },
			HancheArD = { -0.391, 1.186, 1.18 },
			GenouArD = { -0.46, 1.326, 0.586 },
			PatteArD = { -0.46, 1.13, 0.12 },
		},
		parties = {
			Colonne = {
				corps = { 0, 0.488, 1.292 },
				detail = { 0.047, 1.06, 2.097 },
				second = { 0, 0.461, 1.466 },
			},
			Poitrine = {
				corps = { 0, -0.126, 1.362 },
				detail = { 0.024, -0.048, 2.244 },
				second = { 0, 0.073, 1.993 },
			},
			Cou = {
				corps = { 0, -0.627, 1.452 },
				second = { 0, -0.406, 1.966 },
			},
			Tete = {
				corps = { 0, -0.907, 1.774 },
				detail = { 0, -1.312, 1.753 },
				second = { 0, -1.12, 1.848 },
				sombre = { -0.002, -1.435, 1.567 },
			},
			Machoire = {
				second = { -0.002, -1.395, 1.401 },
				sombre = { -0.002, -1.395, 1.473 },
			},
			Queue1 = {
				corps = { 0, 1.595, 1.495 },
			},
			EpauleAvG = {
				corps = { 0.391, -0.293, 0.891 },
			},
			CoudeAvG = {
				corps = { 0.46, -0.321, 0.455 },
			},
			PatteAvG = {
				sombre = { 0.46, -0.446, 0.106 },
			},
			HancheArG = {
				corps = { 0.391, 1.193, 0.899 },
			},
			GenouArG = {
				corps = { 0.46, 1.257, 0.432 },
			},
			PatteArG = {
				sombre = { 0.46, 1.033, 0.106 },
			},
			EpauleAvD = {
				corps = { -0.391, -0.293, 0.891 },
			},
			CoudeAvD = {
				corps = { -0.46, -0.321, 0.455 },
			},
			PatteAvD = {
				sombre = { -0.46, -0.446, 0.106 },
			},
			HancheArD = {
				corps = { -0.391, 1.194, 0.9 },
			},
			GenouArD = {
				corps = { -0.46, 1.257, 0.432 },
			},
			PatteArD = {
				sombre = { -0.46, 1.033, 0.106 },
			},
		},
	},
	tigre_du_magma = {
		hauteur = 2.4,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.861, 0.898 },
			Colonne = { 0, 0.598, 0.979 },
			Poitrine = { 0, 0.152, 0.989 },
			Cou = { 0, -0.294, 1.019 },
			Tete = { 0, -0.486, 1.11 },
			Machoire = { 0, -0.841, 1.07 },
			Queue1 = { 0, 1.084, 0.999 },
			Queue2 = { 0, 1.186, 1.11 },
			EpauleAvG = { 0.284, -0.213, 0.857 },
			CoudeAvG = { 0.334, -0.233, 0.426 },
			PatteAvG = { 0.334, -0.253, 0.087 },
			HancheArG = { 0.284, 0.861, 0.857 },
			GenouArG = { 0.334, 0.963, 0.426 },
			PatteArG = { 0.334, 0.821, 0.087 },
			EpauleAvD = { -0.284, -0.213, 0.857 },
			CoudeAvD = { -0.334, -0.233, 0.426 },
			PatteAvD = { -0.334, -0.253, 0.087 },
			HancheArD = { -0.284, 0.861, 0.857 },
			GenouArD = { -0.334, 0.963, 0.426 },
			PatteArD = { -0.334, 0.821, 0.087 },
		},
		parties = {
			Colonne = {
				corps = { 0, 0.355, 0.938 },
				second = { 0, 0.334, 0.756 },
			},
			Poitrine = {
				corps = { 0, -0.091, 0.989 },
			},
			Cou = {
				corps = { 0, -0.456, 1.054 },
			},
			Tete = {
				corps = { 0, -0.659, 1.181 },
				ivoire = { 0, -0.952, 1.273 },
				second = { 0, -0.814, 1.735 },
				sombre = { 0, -1.042, 1.192 },
			},
			Machoire = {
				second = { -0.002, -1.013, 1.017 },
				sombre = { -0.002, -1.013, 1.07 },
			},
			Queue1 = {
				corps = { 0, 1.158, 1.085 },
			},
			EpauleAvG = {
				corps = { 0.284, -0.213, 0.647 },
			},
			CoudeAvG = {
				corps = { 0.334, -0.233, 0.33 },
			},
			PatteAvG = {
				sombre = { 0.334, -0.324, 0.077 },
			},
			HancheArG = {
				corps = { 0.284, 0.867, 0.653 },
			},
			GenouArG = {
				corps = { 0.334, 0.913, 0.314 },
			},
			PatteArG = {
				sombre = { 0.334, 0.75, 0.077 },
			},
			EpauleAvD = {
				corps = { -0.284, -0.213, 0.647 },
			},
			CoudeAvD = {
				corps = { -0.334, -0.233, 0.33 },
			},
			PatteAvD = {
				sombre = { -0.334, -0.324, 0.077 },
			},
			HancheArD = {
				corps = { -0.284, 0.867, 0.653 },
			},
			GenouArD = {
				corps = { -0.334, 0.913, 0.314 },
			},
			PatteArD = {
				sombre = { -0.334, 0.75, 0.077 },
			},
		},
	},
	tapir_des_crateres = {
		hauteur = 2.5,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 1.275, 1.329 },
			Colonne = { 0, 0.885, 1.449 },
			Poitrine = { 0, 0.225, 1.464 },
			Cou = { 0, -0.435, 1.509 },
			Tete = { 0, -0.72, 1.644 },
			Machoire = { 0, -1.245, 1.584 },
			Queue1 = { 0, 1.605, 1.479 },
			Queue2 = { 0, 1.755, 1.644 },
			EpauleAvG = { 0.42, -0.315, 1.269 },
			CoudeAvG = { 0.495, -0.345, 0.63 },
			PatteAvG = { 0.495, -0.375, 0.129 },
			HancheArG = { 0.42, 1.275, 1.269 },
			GenouArG = { 0.495, 1.425, 0.63 },
			PatteArG = { 0.495, 1.215, 0.129 },
			EpauleAvD = { -0.42, -0.315, 1.269 },
			CoudeAvD = { -0.495, -0.345, 0.63 },
			PatteAvD = { -0.495, -0.375, 0.129 },
			HancheArD = { -0.42, 1.275, 1.269 },
			GenouArD = { -0.495, 1.425, 0.63 },
			PatteArD = { -0.495, 1.215, 0.129 },
		},
		parties = {
			Colonne = {
				corps = { 0, 0.525, 1.389 },
				detail = { 0, 0.72, 1.554 },
				second = { 0, 0.495, 1.119 },
			},
			Poitrine = {
				corps = { 0, -0.135, 1.464 },
				detail = { 0, 0.045, 1.479 },
			},
			Cou = {
				corps = { 0, -0.675, 1.561 },
			},
			Tete = {
				corps = { 0, -0.975, 1.907 },
				detail = { 0, -1.41, 1.884 },
				second = { 0, -1.377, 1.97 },
				sombre = { -0.002, -1.543, 1.685 },
			},
			Machoire = {
				second = { -0.002, -1.5, 1.506 },
				sombre = { -0.002, -1.5, 1.584 },
			},
			Queue1 = {
				corps = { 0, 1.715, 1.607 },
			},
			EpauleAvG = {
				corps = { 0.42, -0.315, 0.959 },
			},
			CoudeAvG = {
				corps = { 0.495, -0.345, 0.489 },
			},
			PatteAvG = {
				sombre = { 0.495, -0.48, 0.114 },
			},
			HancheArG = {
				corps = { 0.42, 1.283, 0.967 },
			},
			GenouArG = {
				corps = { 0.495, 1.352, 0.465 },
			},
			PatteArG = {
				sombre = { 0.495, 1.11, 0.114 },
			},
			EpauleAvD = {
				corps = { -0.42, -0.315, 0.958 },
			},
			CoudeAvD = {
				corps = { -0.495, -0.345, 0.489 },
			},
			PatteAvD = {
				sombre = { -0.495, -0.48, 0.114 },
			},
			HancheArD = {
				corps = { -0.42, 1.284, 0.967 },
			},
			GenouArD = {
				corps = { -0.495, 1.352, 0.465 },
			},
			PatteArD = {
				sombre = { -0.495, 1.11, 0.114 },
			},
		},
	},
	limier_de_marbre = {
		hauteur = 4,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 1.084, 2.127 },
			Colonne = { 0, 0.46, 2.319 },
			Poitrine = { 0, -0.596, 2.343 },
			Cou = { 0, -1.652, 2.415 },
			Tete = { 0, -2.108, 2.631 },
			Machoire = { 0, -2.948, 2.535 },
			Queue1 = { 0, 1.613, 2.367 },
			Queue2 = { 0.24, 2.765, 1.887 },
			EpauleAvG = { 0.672, -1.46, 2.031 },
			CoudeAvG = { 0.792, -1.508, 1.008 },
			PatteAvG = { 0.792, -1.556, 0.206 },
			HancheArG = { 0.672, 1.084, 2.031 },
			GenouArG = { 0.792, 1.324, 1.008 },
			PatteArG = { 0.792, 0.988, 0.206 },
			EpauleAvD = { -0.672, -1.46, 2.031 },
			CoudeAvD = { -0.792, -1.508, 1.008 },
			PatteAvD = { -0.792, -1.556, 0.206 },
			HancheArD = { -0.672, 1.084, 2.031 },
			GenouArD = { -0.792, 1.324, 1.008 },
			PatteArD = { -0.792, 0.988, 0.206 },
		},
		parties = {
			Colonne = {
				corps = { 0, -0.116, 2.223 },
				detail = { 0, 0.507, 2.817 },
				second = { 0, -0.164, 1.791 },
			},
			Poitrine = {
				corps = { 0, -1.172, 2.343 },
				detail = { 0, -1.052, 2.845 },
			},
			Cou = {
				corps = { 0, -2.035, 2.497 },
			},
			Tete = {
				corps = { 0.001, -2.516, 3.051 },
				detail = { 0, -3.212, 3.015 },
				second = { 0, -3.16, 3.152 },
				sombre = { -0.004, -3.425, 2.696 },
			},
			Machoire = {
				second = { -0.004, -3.356, 2.41 },
				sombre = { -0.004, -3.356, 2.535 },
			},
			Queue1 = {
				second = { 0.093, 2.177, 2.152 },
			},
			Queue2 = {
				second = { 0.483, 3.334, 2.487 },
			},
			EpauleAvG = {
				corps = { 0.672, -1.46, 1.529 },
			},
			CoudeAvG = {
				corps = { 0.792, -1.508, 0.727 },
			},
			PatteAvG = {
				sombre = { 0.792, -1.724, 0.182 },
			},
			HancheArG = {
				corps = { 0.672, 1.131, 1.538 },
			},
			GenouArG = {
				corps = { 0.792, 1.191, 0.7 },
			},
			PatteArG = {
				sombre = { 0.792, 0.82, 0.182 },
			},
			EpauleAvD = {
				corps = { -0.672, -1.46, 1.528 },
			},
			CoudeAvD = {
				corps = { -0.792, -1.508, 0.727 },
			},
			PatteAvD = {
				sombre = { -0.792, -1.724, 0.182 },
			},
			HancheArD = {
				corps = { -0.672, 1.132, 1.539 },
			},
			GenouArD = {
				corps = { -0.792, 1.191, 0.7 },
			},
			PatteArD = {
				sombre = { -0.792, 0.82, 0.182 },
			},
		},
	},
	marmotte_des_ruines = {
		hauteur = 2.5,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.333, 1.34 },
			Colonne = { 0, -0.282, 1.529 },
			Poitrine = { 0, -1.324, 1.553 },
			Cou = { 0, -2.366, 1.624 },
			Tete = { 0, -2.815, 1.411 },
			Machoire = { 0, -3.644, 1.316 },
			Queue1 = { 0, 0.854, 1.577 },
			Queue2 = { 0.473, 2.369, 0.961 },
			EpauleAvG = { 0.663, -2.176, 1.435 },
			CoudeAvG = { 1.562, -2.318, 1.151 },
			PatteAvG = { 1.657, -2.555, 0.18 },
			HancheArG = { 0.663, 0.333, 1.435 },
			GenouArG = { 1.562, 0.191, 1.151 },
			PatteArG = { 1.657, -0.046, 0.18 },
			EpauleAvD = { -0.663, -2.176, 1.435 },
			CoudeAvD = { -1.562, -2.318, 1.151 },
			PatteAvD = { -1.657, -2.555, 0.18 },
			HancheArD = { -0.663, 0.333, 1.435 },
			GenouArD = { -1.562, 0.191, 1.151 },
			PatteArD = { -1.657, -0.046, 0.18 },
		},
		parties = {
			Colonne = {
				corps = { 0, -0.85, 1.435 },
				second = { 0, -0.898, 1.009 },
			},
			Poitrine = {
				corps = { 0, -1.892, 1.553 },
			},
			Cou = {
				corps = { 0, -2.785, 1.624 },
			},
			Tete = {
				corps = { 0, -3.218, 1.577 },
				ivoire = { 0, -3.904, 1.79 },
				second = { 0, -4.046, 1.534 },
				sombre = { 0, -4.114, 1.601 },
			},
			Machoire = {
				second = { -0.004, -4.046, 1.193 },
				sombre = { -0.004, -4.046, 0.821 },
			},
			Queue1 = {
				corps = { 0.157, 1.562, 1.359 },
			},
			Queue2 = {
				corps = { 0.19, 3.234, 0.97 },
				detail = { 0.275, 4.458, 1.804 },
			},
			EpauleAvG = {
				corps = { 1.098, -2.202, 1.336 },
			},
			CoudeAvG = {
				corps = { 1.576, -2.404, 0.78 },
			},
			PatteAvG = {
				sombre = { 1.657, -2.65, 0.18 },
			},
			HancheArG = {
				corps = { 1.098, 0.308, 1.336 },
			},
			GenouArG = {
				corps = { 1.576, 0.106, 0.78 },
			},
			PatteArG = {
				sombre = { 1.657, -0.14, 0.18 },
			},
			EpauleAvD = {
				corps = { -1.098, -2.202, 1.336 },
			},
			CoudeAvD = {
				corps = { -1.575, -2.403, 0.782 },
			},
			PatteAvD = {
				sombre = { -1.657, -2.65, 0.18 },
			},
			HancheArD = {
				corps = { -1.098, 0.308, 1.336 },
			},
			GenouArD = {
				corps = { -1.575, 0.106, 0.782 },
			},
			PatteArD = {
				sombre = { -1.657, -0.14, 0.18 },
			},
		},
	},
	chevre_royale = {
		hauteur = 3.4,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 1.224, 1.272 },
			Colonne = { 0, 0.851, 1.387 },
			Poitrine = { 0, 0.219, 1.401 },
			Cou = { 0, -0.412, 1.444 },
			Tete = { 0, -0.685, 1.573 },
			Machoire = { 0, -1.187, 1.516 },
			Queue1 = { 0, 1.54, 1.415 },
			Queue2 = { 0, 1.684, 1.573 },
			EpauleAvG = { 0.402, -0.297, 1.214 },
			CoudeAvG = { 0.474, -0.326, 0.603 },
			PatteAvG = { 0.474, -0.355, 0.123 },
			HancheArG = { 0.402, 1.224, 1.214 },
			GenouArG = { 0.474, 1.368, 0.603 },
			PatteArG = { 0.474, 1.167, 0.123 },
			EpauleAvD = { -0.402, -0.297, 1.214 },
			CoudeAvD = { -0.474, -0.326, 0.603 },
			PatteAvD = { -0.474, -0.355, 0.123 },
			HancheArD = { -0.402, 1.224, 1.214 },
			GenouArD = { -0.474, 1.368, 0.603 },
			PatteArD = { -0.474, 1.167, 0.123 },
		},
		parties = {
			Colonne = {
				corps = { 0, 0.507, 1.329 },
				second = { 0, 0.478, 1.071 },
			},
			Poitrine = {
				corps = { 0, -0.125, 1.401 },
			},
			Cou = {
				corps = { 0, -0.641, 1.493 },
			},
			Tete = {
				corps = { 0, -0.929, 1.825 },
				ivoire = { 0, -1.345, 1.803 },
				second = { 0, -1.15, 2.458 },
				sombre = { 0, -1.472, 1.689 },
			},
			Machoire = {
				ivoire = { -0.003, -1.655, 1.628 },
				second = { -0.002, -1.431, 1.441 },
				sombre = { -0.002, -1.431, 1.516 },
			},
			Queue1 = {
				corps = { 0, 1.645, 1.538 },
			},
			EpauleAvG = {
				corps = { 0.402, -0.297, 0.917 },
			},
			CoudeAvG = {
				corps = { 0.474, -0.326, 0.468 },
			},
			PatteAvG = {
				sombre = { 0.474, -0.455, 0.109 },
			},
			HancheArG = {
				corps = { 0.402, 1.232, 0.925 },
			},
			GenouArG = {
				corps = { 0.474, 1.297, 0.445 },
			},
			PatteArG = {
				sombre = { 0.474, 1.066, 0.109 },
			},
			EpauleAvD = {
				corps = { -0.402, -0.297, 0.916 },
			},
			CoudeAvD = {
				corps = { -0.474, -0.326, 0.468 },
			},
			PatteAvD = {
				sombre = { -0.474, -0.455, 0.109 },
			},
			HancheArD = {
				corps = { -0.402, 1.232, 0.926 },
			},
			GenouArD = {
				corps = { -0.474, 1.297, 0.445 },
			},
			PatteArD = {
				sombre = { -0.474, 1.066, 0.109 },
			},
		},
	},
	gazelle_des_colonnes = {
		hauteur = 2.8,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 1.428, 1.489 },
			Colonne = { 0, 0.991, 1.623 },
			Poitrine = { 0, 0.252, 1.64 },
			Cou = { 0, -0.487, 1.69 },
			Tete = { 0, -0.806, 1.842 },
			Machoire = { 0, -1.395, 1.774 },
			Queue1 = { 0, 1.798, 1.657 },
			Queue2 = { 0, 1.966, 1.842 },
			EpauleAvG = { 0.47, -0.353, 1.422 },
			CoudeAvG = { 0.555, -0.386, 0.706 },
			PatteAvG = { 0.555, -0.42, 0.145 },
			HancheArG = { 0.47, 1.428, 1.422 },
			GenouArG = { 0.555, 1.596, 0.706 },
			PatteArG = { 0.555, 1.361, 0.145 },
			EpauleAvD = { -0.47, -0.353, 1.422 },
			CoudeAvD = { -0.555, -0.386, 0.706 },
			PatteAvD = { -0.555, -0.42, 0.145 },
			HancheArD = { -0.47, 1.428, 1.422 },
			GenouArD = { -0.555, 1.596, 0.706 },
			PatteArD = { -0.555, 1.361, 0.145 },
		},
		parties = {
			Colonne = {
				corps = { 0, 0.588, 1.556 },
				second = { 0, 0.555, 1.254 },
			},
			Poitrine = {
				corps = { 0, -0.151, 1.64 },
			},
			Cou = {
				corps = { 0, -0.756, 1.748 },
			},
			Tete = {
				corps = { 0, -1.092, 2.136 },
				ivoire = { 0, -1.579, 2.11 },
				second = { 0, -1.543, 2.207 },
				sombre = { 0, -1.728, 1.977 },
			},
			Machoire = {
				second = { -0.003, -1.68, 1.687 },
				sombre = { -0.003, -1.68, 1.774 },
			},
			Queue1 = {
				corps = { 0, 1.92, 1.8 },
			},
			EpauleAvG = {
				corps = { 0.47, -0.353, 1.074 },
			},
			CoudeAvG = {
				corps = { 0.555, -0.386, 0.548 },
			},
			PatteAvG = {
				sombre = { 0.555, -0.538, 0.128 },
			},
			HancheArG = {
				corps = { 0.47, 1.437, 1.083 },
			},
			GenouArG = {
				corps = { 0.555, 1.514, 0.52 },
			},
			PatteArG = {
				sombre = { 0.555, 1.243, 0.128 },
			},
			EpauleAvD = {
				corps = { -0.47, -0.353, 1.073 },
			},
			CoudeAvD = {
				corps = { -0.555, -0.386, 0.548 },
			},
			PatteAvD = {
				sombre = { -0.555, -0.538, 0.128 },
			},
			HancheArD = {
				corps = { -0.47, 1.438, 1.084 },
			},
			GenouArD = {
				corps = { -0.555, 1.514, 0.52 },
			},
			PatteArD = {
				sombre = { -0.555, 1.243, 0.128 },
			},
		},
	},
	marmotte_des_arenes = {
		hauteur = 1.9,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.253, 1.018 },
			Colonne = { 0, -0.215, 1.162 },
			Poitrine = { 0, -1.006, 1.18 },
			Cou = { 0, -1.798, 1.234 },
			Tete = { 0, -2.14, 1.072 },
			Machoire = { 0, -2.769, 1 },
			Queue1 = { 0, 0.649, 1.198 },
			Queue2 = { 0.36, 1.801, 0.73 },
			EpauleAvG = { 0.504, -1.654, 1.09 },
			CoudeAvG = { 1.188, -1.762, 0.874 },
			PatteAvG = { 1.259, -1.942, 0.137 },
			HancheArG = { 0.504, 0.253, 1.09 },
			GenouArG = { 1.188, 0.145, 0.874 },
			PatteArG = { 1.259, -0.035, 0.137 },
			EpauleAvD = { -0.504, -1.654, 1.09 },
			CoudeAvD = { -1.188, -1.762, 0.874 },
			PatteAvD = { -1.259, -1.942, 0.137 },
			HancheArD = { -0.504, 0.253, 1.09 },
			GenouArD = { -1.188, 0.145, 0.874 },
			PatteArD = { -1.259, -0.035, 0.137 },
		},
		parties = {
			Colonne = {
				corps = { 0, -0.646, 1.09 },
				detail = { 0, -0.412, 1.288 },
				second = { 0, -0.682, 0.766 },
			},
			Poitrine = {
				corps = { 0, -1.438, 1.18 },
				detail = { 0, -1.222, 1.198 },
			},
			Cou = {
				corps = { 0, -2.117, 1.234 },
			},
			Tete = {
				corps = { 0, -2.446, 1.198 },
				detail = { 0, -2.967, 1.36 },
				second = { 0, -3.075, 1.166 },
				sombre = { -0.003, -3.126, 1.121 },
			},
			Machoire = {
				second = { -0.003, -3.075, 0.907 },
				sombre = { -0.003, -3.075, 1 },
			},
			Queue1 = {
				corps = { 0.119, 1.187, 1.033 },
			},
			Queue2 = {
				corps = { 0.144, 2.458, 0.737 },
				detail = { 0.209, 3.388, 1.371 },
			},
			EpauleAvG = {
				corps = { 0.834, -1.673, 1.016 },
			},
			CoudeAvG = {
				corps = { 1.198, -1.827, 0.593 },
			},
			PatteAvG = {
				sombre = { 1.259, -2.014, 0.137 },
			},
			HancheArG = {
				corps = { 0.834, 0.234, 1.016 },
			},
			GenouArG = {
				corps = { 1.198, 0.081, 0.593 },
			},
			PatteArG = {
				sombre = { 1.259, -0.107, 0.137 },
			},
			EpauleAvD = {
				corps = { -0.834, -1.673, 1.016 },
			},
			CoudeAvD = {
				corps = { -1.197, -1.827, 0.595 },
			},
			PatteAvD = {
				sombre = { -1.259, -2.014, 0.137 },
			},
			HancheArD = {
				corps = { -0.834, 0.234, 1.016 },
			},
			GenouArD = {
				corps = { -1.197, 0.081, 0.595 },
			},
			PatteArD = {
				sombre = { -1.259, -0.107, 0.137 },
			},
		},
	},
	taureau_des_mosaiques = {
		hauteur = 1.9,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.969, 1.01 },
			Colonne = { 0, 0.673, 1.101 },
			Poitrine = { 0, 0.171, 1.113 },
			Cou = { 0, -0.331, 1.147 },
			Tete = { 0, -0.547, 1.25 },
			Machoire = { 0, -0.946, 1.204 },
			Queue1 = { 0, 1.22, 1.124 },
			Queue2 = { 0, 1.334, 1.25 },
			EpauleAvG = { 0.319, -0.239, 0.965 },
			CoudeAvG = { 0.376, -0.262, 0.479 },
			PatteAvG = { 0.376, -0.285, 0.098 },
			HancheArG = { 0.319, 0.969, 0.965 },
			GenouArG = { 0.376, 1.083, 0.479 },
			PatteArG = { 0.376, 0.924, 0.098 },
			EpauleAvD = { -0.319, -0.239, 0.965 },
			CoudeAvD = { -0.376, -0.262, 0.479 },
			PatteAvD = { -0.376, -0.285, 0.098 },
			HancheArD = { -0.319, 0.969, 0.965 },
			GenouArD = { -0.376, 1.083, 0.479 },
			PatteArD = { -0.376, 0.924, 0.098 },
		},
		parties = {
			Colonne = {
				corps = { 0, 0.399, 1.056 },
				second = { 0, 0.376, 0.851 },
			},
			Poitrine = {
				corps = { 0, -0.103, 1.113 },
			},
			Cou = {
				corps = { 0, -0.513, 1.186 },
			},
			Tete = {
				corps = { 0, -0.741, 1.449 },
				ivoire = { 0, -1.072, 1.432 },
				second = { 0, -1.047, 1.497 },
				sombre = { 0, -1.173, 1.341 },
			},
			Machoire = {
				second = { -0.002, -1.14, 1.145 },
				sombre = { -0.002, -1.14, 0.965 },
			},
			Queue1 = {
				corps = { 0, 1.303, 1.222 },
			},
			EpauleAvG = {
				corps = { 0.319, -0.239, 0.728 },
			},
			CoudeAvG = {
				corps = { 0.376, -0.262, 0.372 },
			},
			PatteAvG = {
				sombre = { 0.376, -0.365, 0.087 },
			},
			HancheArG = {
				corps = { 0.319, 0.975, 0.735 },
			},
			GenouArG = {
				corps = { 0.376, 1.027, 0.353 },
			},
			PatteArG = {
				sombre = { 0.376, 0.844, 0.087 },
			},
			EpauleAvD = {
				corps = { -0.319, -0.239, 0.728 },
			},
			CoudeAvD = {
				corps = { -0.376, -0.262, 0.372 },
			},
			PatteAvD = {
				sombre = { -0.376, -0.365, 0.087 },
			},
			HancheArD = {
				corps = { -0.319, 0.976, 0.735 },
			},
			GenouArD = {
				corps = { -0.376, 1.027, 0.353 },
			},
			PatteArD = {
				sombre = { -0.376, 0.844, 0.087 },
			},
		},
	},
	lezard_des_mosaiques = {
		hauteur = 2,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.904, 0.939 },
			Colonne = { 0, 0.629, 1.024 },
			Poitrine = { 0, 0.162, 1.035 },
			Cou = { 0, -0.304, 1.067 },
			Tete = { 0, -0.506, 1.162 },
			Machoire = { 0, -0.877, 1.12 },
			Queue1 = { 0, 1.138, 1.046 },
			Queue2 = { 0, 1.244, 1.162 },
			EpauleAvG = { 0.297, -0.22, 0.897 },
			CoudeAvG = { 0.35, -0.241, 0.445 },
			PatteAvG = { 0.35, -0.262, 0.091 },
			HancheArG = { 0.297, 0.904, 0.897 },
			GenouArG = { 0.35, 1.01, 0.445 },
			PatteArG = { 0.35, 0.862, 0.091 },
			EpauleAvD = { -0.297, -0.22, 0.897 },
			CoudeAvD = { -0.35, -0.241, 0.445 },
			PatteAvD = { -0.35, -0.262, 0.091 },
			HancheArD = { -0.297, 0.904, 0.897 },
			GenouArD = { -0.35, 1.01, 0.445 },
			PatteArD = { -0.35, 0.862, 0.091 },
		},
		parties = {
			Colonne = {
				corps = { 0, 0.374, 0.982 },
				second = { 0, 0.353, 1.114 },
			},
			Poitrine = {
				corps = { 0, -0.092, 1.035 },
				second = { 0, 0.059, 1.515 },
			},
			Cou = {
				corps = { 0, -0.474, 1.103 },
				second = { 0, -0.306, 1.494 },
			},
			Tete = {
				corps = { 0, -0.686, 1.464 },
				ivoire = { 0, -0.994, 1.332 },
				second = { 0, -0.848, 1.467 },
				sombre = { 0, -1.087, 1.247 },
			},
			Machoire = {
				ivoire = { -0.003, -1.222, 1.203 },
				second = { -0.002, -1.057, 1.065 },
				sombre = { -0.002, -1.057, 1.12 },
			},
			Queue1 = {
				corps = { 0, 1.215, 1.136 },
			},
			EpauleAvG = {
				corps = { 0.297, -0.22, 0.677 },
			},
			CoudeAvG = {
				corps = { 0.35, -0.241, 0.346 },
			},
			PatteAvG = {
				sombre = { 0.35, -0.336, 0.081 },
			},
			HancheArG = {
				corps = { 0.297, 0.91, 0.683 },
			},
			GenouArG = {
				corps = { 0.35, 0.958, 0.328 },
			},
			PatteArG = {
				sombre = { 0.35, 0.788, 0.081 },
			},
			EpauleAvD = {
				corps = { -0.297, -0.22, 0.677 },
			},
			CoudeAvD = {
				corps = { -0.35, -0.241, 0.346 },
			},
			PatteAvD = {
				sombre = { -0.35, -0.336, 0.081 },
			},
			HancheArD = {
				corps = { -0.297, 0.91, 0.684 },
			},
			GenouArD = {
				corps = { -0.35, 0.958, 0.328 },
			},
			PatteArD = {
				sombre = { -0.35, 0.788, 0.081 },
			},
		},
	},
	renard_des_mosaiques = {
		hauteur = 2.8,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.625, 1.282 },
			Colonne = { 0, 0.249, 1.398 },
			Poitrine = { 0, -0.388, 1.412 },
			Cou = { 0, -1.024, 1.456 },
			Tete = { 0, -1.299, 1.586 },
			Machoire = { 0, -1.806, 1.528 },
			Queue1 = { 0, 0.944, 1.427 },
			Queue2 = { 0, 1.436, 1.644 },
			EpauleAvG = { 0.405, -0.909, 1.224 },
			CoudeAvG = { 0.478, -0.938, 0.608 },
			PatteAvG = { 0.478, -0.967, 0.124 },
			HancheArG = { 0.405, 0.625, 1.224 },
			GenouArG = { 0.478, 0.77, 0.608 },
			PatteArG = { 0.478, 0.567, 0.124 },
			EpauleAvD = { -0.405, -0.909, 1.224 },
			CoudeAvD = { -0.478, -0.938, 0.608 },
			PatteAvD = { -0.478, -0.967, 0.124 },
			HancheArD = { -0.405, 0.625, 1.224 },
			GenouArD = { -0.478, 0.77, 0.608 },
			PatteArD = { -0.478, 0.567, 0.124 },
		},
		parties = {
			Colonne = {
				corps = { 0, -0.098, 1.34 },
				detail = { 0.049, 0.494, 2.175 },
				second = { 0, -0.127, 1.079 },
			},
			Poitrine = {
				corps = { 0, -0.735, 1.412 },
				detail = { 0.025, -0.655, 2.327 },
			},
			Cou = {
				corps = { 0, -1.255, 1.505 },
			},
			Tete = {
				corps = { 0, -1.545, 1.687 },
				detail = { 0, -1.965, 1.817 },
				second = { 0, -2.052, 1.661 },
				sombre = { -0.002, -2.093, 1.625 },
			},
			Machoire = {
				second = { -0.002, -2.052, 1.453 },
				sombre = { -0.002, -2.052, 1.528 },
			},
			Queue1 = {
				corps = { 0, 1.258, 1.614 },
			},
			Queue2 = {
				corps = { -0.013, 1.797, 1.858 },
				second = { -0.008, 2.167, 2.033 },
			},
			EpauleAvG = {
				corps = { 0.405, -0.909, 0.925 },
			},
			CoudeAvG = {
				corps = { 0.478, -0.938, 0.472 },
			},
			PatteAvG = {
				sombre = { 0.478, -1.068, 0.11 },
			},
			HancheArG = {
				corps = { 0.405, 0.633, 0.933 },
			},
			GenouArG = {
				corps = { 0.478, 0.699, 0.448 },
			},
			PatteArG = {
				sombre = { 0.478, 0.466, 0.11 },
			},
			EpauleAvD = {
				corps = { -0.405, -0.909, 0.924 },
			},
			CoudeAvD = {
				corps = { -0.478, -0.938, 0.472 },
			},
			PatteAvD = {
				sombre = { -0.478, -1.068, 0.11 },
			},
			HancheArD = {
				corps = { -0.405, 0.633, 0.933 },
			},
			GenouArD = {
				corps = { -0.478, 0.699, 0.448 },
			},
			PatteArD = {
				sombre = { -0.478, 0.466, 0.11 },
			},
		},
	},
	tortue_des_catacombes = {
		hauteur = 3,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 1.391, 1.449 },
			Colonne = { 0, 0.965, 1.58 },
			Poitrine = { 0, 0.245, 1.597 },
			Cou = { 0, -0.474, 1.646 },
			Tete = { 0, -0.785, 1.793 },
			Machoire = { 0, -1.358, 1.728 },
			Queue1 = { 0, 1.75, 1.613 },
			Queue2 = { 0, 1.914, 1.793 },
			EpauleAvG = { 0.458, -0.343, 1.384 },
			CoudeAvG = { 0.54, -0.376, 0.687 },
			PatteAvG = { 0.54, -0.409, 0.141 },
			HancheArG = { 0.458, 1.391, 1.384 },
			GenouArG = { 0.54, 1.554, 0.687 },
			PatteArG = { 0.54, 1.325, 0.141 },
			EpauleAvD = { -0.458, -0.343, 1.384 },
			CoudeAvD = { -0.54, -0.376, 0.687 },
			PatteAvD = { -0.54, -0.409, 0.141 },
			HancheArD = { -0.458, 1.391, 1.384 },
			GenouArD = { -0.54, 1.554, 0.687 },
			PatteArD = { -0.54, 1.325, 0.141 },
		},
		parties = {
			Colonne = {
				corps = { 0, 0.573, 1.515 },
				second = { 0, 0.54, 1.22 },
			},
			Poitrine = {
				corps = { 0, -0.147, 1.597 },
			},
			Cou = {
				corps = { 0, -0.736, 1.702 },
			},
			Tete = {
				corps = { 0, -1.063, 2.08 },
				ivoire = { 0, -0.824, 2.472 },
				second = { 0, -1.502, 2.148 },
				sombre = { 0, -1.682, 1.924 },
			},
			Machoire = {
				second = { -0.003, -1.636, 1.642 },
				sombre = { -0.003, -1.636, 1.728 },
			},
			Queue1 = {
				corps = { 0, 1.87, 1.753 },
			},
			EpauleAvG = {
				corps = { 0.458, -0.343, 1.045 },
			},
			CoudeAvG = {
				corps = { 0.54, -0.376, 0.533 },
			},
			PatteAvG = {
				sombre = { 0.54, -0.523, 0.124 },
			},
			HancheArG = {
				corps = { 0.458, 1.399, 1.054 },
			},
			GenouArG = {
				corps = { 0.54, 1.474, 0.507 },
			},
			PatteArG = {
				sombre = { 0.54, 1.211, 0.124 },
			},
			EpauleAvD = {
				corps = { -0.458, -0.343, 1.045 },
			},
			CoudeAvD = {
				corps = { -0.54, -0.376, 0.533 },
			},
			PatteAvD = {
				sombre = { -0.54, -0.523, 0.124 },
			},
			HancheArD = {
				corps = { -0.458, 1.4, 1.055 },
			},
			GenouArD = {
				corps = { -0.54, 1.474, 0.507 },
			},
			PatteArD = {
				sombre = { -0.54, 1.211, 0.124 },
			},
		},
	},
}

return Rigs
