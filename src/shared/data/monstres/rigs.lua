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
			Bassin = { 0, 0.531, 1.058 },
			Colonne = { 0, 0.228, 1.151 },
			Poitrine = { 0, -0.287, 1.163 },
			Cou = { 0, -0.801, 1.198 },
			Tete = { 0, -1.023, 1.303 },
			Machoire = { 0, -1.432, 1.256 },
			Queue1 = { 0, 0.788, 1.175 },
			Queue2 = { 0.117, 1.349, 0.941 },
			EpauleAvG = { 0.327, -0.707, 1.011 },
			CoudeAvG = { 0.386, -0.731, 0.513 },
			PatteAvG = { 0.386, -0.754, 0.123 },
			HancheArG = { 0.327, 0.531, 1.011 },
			GenouArG = { 0.386, 0.648, 0.513 },
			PatteArG = { 0.386, 0.485, 0.123 },
			EpauleAvD = { -0.327, -0.707, 1.011 },
			CoudeAvD = { -0.386, -0.731, 0.513 },
			PatteAvD = { -0.386, -0.754, 0.123 },
			HancheArD = { -0.327, 0.531, 1.011 },
			GenouArD = { -0.386, 0.648, 0.513 },
			PatteArD = { -0.386, 0.485, 0.123 },
		},
		parties = {
			Bassin = {
				corps = { 0, 0.461, 1.181 },
			},
			Colonne = {
				corps = { 0, 0.094, 1.219 },
				second = { 0, -0.049, 0.822 },
			},
			Poitrine = {
				corps = { 0, -0.521, 1.149 },
			},
			Cou = {
				corps = { 0, -0.838, 1.203 },
				second = { 0, -1.242, 0.997 },
			},
			Tete = {
				corps = { 0, -1.254, 1.49 },
				ivoire = { 0, -1.56, 1.49 },
				second = { 0, -1.389, 1.529 },
				sombre = { 0, -1.753, 1.372 },
			},
			Machoire = {
				second = { 0.003, -1.509, 1.217 },
			},
			Queue1 = {
				second = { 0.041, 0.977, 1.092 },
			},
			Queue2 = {
				second = { 0.199, 1.527, 1.243 },
			},
			EpauleAvG = {
				corps = { 0.387, -0.709, 0.842 },
			},
			CoudeAvG = {
				corps = { 0.39, -0.727, 0.416 },
			},
			PatteAvG = {
				corps = { 0.389, -0.705, 0.111 },
				ivoire = { 0.385, -0.93, 0.06 },
				sombre = { 0.386, -0.766, 0.141 },
			},
			HancheArG = {
				corps = { 0.374, 0.592, 0.851 },
			},
			GenouArG = {
				corps = { 0.39, 0.615, 0.401 },
			},
			PatteArG = {
				corps = { 0.385, 0.547, 0.108 },
				ivoire = { 0.385, 0.309, 0.06 },
				sombre = { 0.386, 0.487, 0.138 },
			},
			EpauleAvD = {
				corps = { -0.387, -0.709, 0.842 },
			},
			CoudeAvD = {
				corps = { -0.39, -0.727, 0.416 },
			},
			PatteAvD = {
				corps = { -0.389, -0.705, 0.111 },
				ivoire = { -0.386, -0.93, 0.06 },
				sombre = { -0.386, -0.766, 0.141 },
			},
			HancheArD = {
				corps = { -0.374, 0.592, 0.851 },
			},
			GenouArD = {
				corps = { -0.39, 0.615, 0.401 },
			},
			PatteArD = {
				corps = { -0.385, 0.547, 0.108 },
				ivoire = { -0.386, 0.309, 0.06 },
				sombre = { -0.386, 0.487, 0.138 },
			},
		},
	},
	rainette_perlee = {
		hauteur = 1.8,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.914, 0.968 },
			Colonne = { 0, 0.636, 1.054 },
			Poitrine = { 0, 0.166, 1.064 },
			Cou = { 0, -0.304, 1.096 },
			Tete = { 0, -0.507, 1.193 },
			Machoire = { 0, -0.881, 1.15 },
			Queue1 = { 0, 1.149, 1.075 },
			Queue2 = { 0, 1.255, 1.193 },
			EpauleAvG = { 0.299, -0.218, 0.926 },
			CoudeAvG = { 0.352, -0.24, 0.471 },
			PatteAvG = { 0.352, -0.261, 0.114 },
			HancheArG = { 0.299, 0.914, 0.926 },
			GenouArG = { 0.352, 1.02, 0.471 },
			PatteArG = { 0.352, 0.871, 0.114 },
			EpauleAvD = { -0.299, -0.218, 0.926 },
			CoudeAvD = { -0.352, -0.24, 0.471 },
			PatteAvD = { -0.352, -0.261, 0.114 },
			HancheArD = { -0.299, 0.914, 0.926 },
			GenouArD = { -0.352, 1.02, 0.471 },
			PatteArD = { -0.352, 0.871, 0.114 },
		},
		parties = {
			Bassin = {
				corps = { 0, 0.849, 1.081 },
			},
			Colonne = {
				corps = { 0, 0.514, 1.116 },
				second = { 0, 0.383, 0.753 },
			},
			Poitrine = {
				corps = { 0, -0.048, 1.051 },
			},
			Cou = {
				corps = { 0, -0.338, 1.101 },
				second = { 0, -0.707, 0.913 },
			},
			Tete = {
				corps = { 0, -0.735, 1.417 },
				ivoire = { 0, -0.998, 1.363 },
				second = { 0, -0.905, 1.43 },
				sombre = { 0, -1.174, 1.255 },
			},
			Machoire = {
				second = { 0.003, -0.952, 1.1 },
			},
			Queue1 = {
				corps = { 0, 1.246, 1.186 },
			},
			EpauleAvG = {
				corps = { 0.354, -0.219, 0.771 },
			},
			CoudeAvG = {
				corps = { 0.347, -0.234, 0.359 },
			},
			PatteAvG = {
				corps = { 0.351, -0.211, 0.117 },
				ivoire = { 0.352, -0.422, 0.056 },
				sombre = { 0.352, -0.287, 0.12 },
			},
			HancheArG = {
				corps = { 0.344, 0.973, 0.779 },
			},
			GenouArG = {
				corps = { 0.347, 1.001, 0.348 },
			},
			PatteArG = {
				corps = { 0.352, 0.923, 0.117 },
				ivoire = { 0.352, 0.71, 0.056 },
				sombre = { 0.352, 0.836, 0.129 },
			},
			EpauleAvD = {
				corps = { -0.354, -0.219, 0.771 },
			},
			CoudeAvD = {
				corps = { -0.347, -0.234, 0.359 },
			},
			PatteAvD = {
				corps = { -0.351, -0.211, 0.117 },
				ivoire = { -0.353, -0.422, 0.056 },
				sombre = { -0.352, -0.287, 0.12 },
			},
			HancheArD = {
				corps = { -0.344, 0.973, 0.779 },
			},
			GenouArD = {
				corps = { -0.347, 1.001, 0.348 },
			},
			PatteArD = {
				corps = { -0.352, 0.923, 0.117 },
				ivoire = { -0.353, 0.71, 0.056 },
				sombre = { -0.352, 0.836, 0.129 },
			},
		},
	},
	tamanoir_des_marees = {
		hauteur = 3.3,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.446, 1.89 },
			Colonne = { 0, -0.417, 2.155 },
			Poitrine = { 0, -1.877, 2.188 },
			Cou = { 0, -3.338, 2.288 },
			Tete = { 0, -3.968, 1.989 },
			Machoire = { 0, -5.13, 1.856 },
			Queue1 = { 0, 1.176, 2.222 },
			Queue2 = { 0.664, 3.3, 1.359 },
			EpauleAvG = { 0.929, -3.072, 2.022 },
			CoudeAvG = { 2.19, -3.271, 1.624 },
			PatteAvG = { 2.323, -3.603, 0.263 },
			HancheArG = { 0.929, 0.446, 2.022 },
			GenouArG = { 2.19, 0.247, 1.624 },
			PatteArG = { 2.323, -0.085, 0.263 },
			EpauleAvD = { -0.929, -3.072, 2.022 },
			CoudeAvD = { -2.19, -3.271, 1.624 },
			PatteAvD = { -2.323, -3.603, 0.263 },
			HancheArD = { -0.929, 0.446, 2.022 },
			GenouArD = { -2.19, 0.247, 1.624 },
			PatteArD = { -2.323, -0.085, 0.263 },
		},
		parties = {
			Bassin = {
				corps = { 0, 0.283, 2.196 },
			},
			Colonne = {
				corps = { 0, -0.645, 2.32 },
				second = { 0, -1.146, 1.388 },
			},
			Poitrine = {
				corps = { 0, -2.328, 2.173 },
			},
			Cou = {
				corps = { 0, -3.243, 2.218 },
				second = { 0, -4.591, 1.717 },
			},
			Tete = {
				corps = { 0, -4.763, 2.2 },
				ivoire = { 0, -5.361, 2.036 },
				second = { 0, -5.567, 2.096 },
				sombre = { 0, -6.043, 2.184 },
			},
			Machoire = {
				ivoire = { 0.004, -5.867, 2.11 },
				second = { 0.009, -5.351, 1.741 },
			},
			Queue1 = {
				corps = { 0.275, 1.991, 1.855 },
			},
			Queue2 = {
				corps = { 0.259, 4.121, 1.542 },
				detail = { 0.386, 6.264, 2.54 },
			},
			EpauleAvG = {
				corps = { 1.54, -3.152, 1.832 },
			},
			CoudeAvG = {
				corps = { 2.166, -3.305, 1.33 },
			},
			PatteAvG = {
				ivoire = { 2.323, -4.003, 0.117 },
				sombre = { 2.32, -3.531, 0.377 },
			},
			HancheArG = {
				corps = { 1.587, 0.457, 1.857 },
			},
			GenouArG = {
				corps = { 2.145, 0.227, 1.33 },
			},
			PatteArG = {
				ivoire = { 2.323, -0.485, 0.117 },
				sombre = { 2.32, -0.013, 0.376 },
			},
			EpauleAvD = {
				corps = { -1.54, -3.152, 1.832 },
			},
			CoudeAvD = {
				corps = { -2.166, -3.305, 1.33 },
			},
			PatteAvD = {
				ivoire = { -2.323, -4.003, 0.117 },
				sombre = { -2.32, -3.531, 0.377 },
			},
			HancheArD = {
				corps = { -1.587, 0.457, 1.857 },
			},
			GenouArD = {
				corps = { -2.145, 0.227, 1.33 },
			},
			PatteArD = {
				ivoire = { -2.323, -0.485, 0.117 },
				sombre = { -2.32, -0.013, 0.376 },
			},
		},
	},
	ours_brumeux = {
		hauteur = 2.7,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 1.37, 1.452 },
			Colonne = { 0, 0.954, 1.581 },
			Poitrine = { 0, 0.249, 1.597 },
			Cou = { 0, -0.456, 1.645 },
			Tete = { 0, -0.76, 1.789 },
			Machoire = { 0, -1.321, 1.725 },
			Queue1 = { 0, 1.723, 1.613 },
			Queue2 = { 0, 1.883, 1.789 },
			EpauleAvG = { 0.449, -0.328, 1.388 },
			CoudeAvG = { 0.529, -0.36, 0.706 },
			PatteAvG = { 0.529, -0.392, 0.171 },
			HancheArG = { 0.449, 1.37, 1.388 },
			GenouArG = { 0.529, 1.531, 0.706 },
			PatteArG = { 0.529, 1.306, 0.171 },
			EpauleAvD = { -0.449, -0.328, 1.388 },
			CoudeAvD = { -0.529, -0.36, 0.706 },
			PatteAvD = { -0.529, -0.392, 0.171 },
			HancheArD = { -0.449, 1.37, 1.388 },
			GenouArD = { -0.529, 1.531, 0.706 },
			PatteArD = { -0.529, 1.306, 0.171 },
		},
		parties = {
			Bassin = {
				corps = { 0, 1.274, 1.621 },
			},
			Colonne = {
				corps = { 0, 0.771, 1.674 },
				second = { 0, 0.575, 1.13 },
			},
			Poitrine = {
				corps = { 0, -0.072, 1.577 },
			},
			Cou = {
				corps = { 0, -0.508, 1.652 },
				second = { 0, -1.061, 1.369 },
			},
			Tete = {
				corps = { 0, -1.102, 2.126 },
				ivoire = { 0, -1.497, 2.045 },
				second = { 0, -1.357, 2.145 },
				sombre = { 0, -1.762, 1.883 },
			},
			Machoire = {
				second = { 0.004, -1.427, 1.649 },
			},
			Queue1 = {
				corps = { 0, 1.87, 1.778 },
			},
			EpauleAvG = {
				corps = { 0.531, -0.329, 1.156 },
			},
			CoudeAvG = {
				corps = { 0.521, -0.352, 0.539 },
			},
			PatteAvG = {
				corps = { 0.527, -0.317, 0.175 },
				ivoire = { 0.529, -0.633, 0.084 },
				sombre = { 0.529, -0.43, 0.179 },
			},
			HancheArG = {
				corps = { 0.515, 1.46, 1.168 },
			},
			GenouArG = {
				corps = { 0.52, 1.501, 0.521 },
			},
			PatteArG = {
				corps = { 0.529, 1.384, 0.176 },
				ivoire = { 0.529, 1.065, 0.084 },
				sombre = { 0.529, 1.254, 0.194 },
			},
			EpauleAvD = {
				corps = { -0.531, -0.329, 1.156 },
			},
			CoudeAvD = {
				corps = { -0.521, -0.352, 0.539 },
			},
			PatteAvD = {
				corps = { -0.527, -0.317, 0.175 },
				ivoire = { -0.529, -0.633, 0.084 },
				sombre = { -0.529, -0.43, 0.179 },
			},
			HancheArD = {
				corps = { -0.515, 1.46, 1.168 },
			},
			GenouArD = {
				corps = { -0.52, 1.501, 0.521 },
			},
			PatteArD = {
				corps = { -0.529, 1.384, 0.176 },
				ivoire = { -0.529, 1.065, 0.084 },
				sombre = { -0.529, 1.254, 0.194 },
			},
		},
	},
	mangouste_salee = {
		hauteur = 2.7,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 1.213, 1.285 },
			Colonne = { 0, 0.844, 1.399 },
			Poitrine = { 0, 0.22, 1.413 },
			Cou = { 0, -0.403, 1.455 },
			Tete = { 0, -0.673, 1.583 },
			Machoire = { 0, -1.169, 1.526 },
			Queue1 = { 0, 1.525, 1.427 },
			Queue2 = { 0, 1.666, 1.583 },
			EpauleAvG = { 0.397, -0.29, 1.228 },
			CoudeAvG = { 0.468, -0.318, 0.625 },
			PatteAvG = { 0.468, -0.347, 0.151 },
			HancheArG = { 0.397, 1.213, 1.228 },
			GenouArG = { 0.468, 1.354, 0.625 },
			PatteArG = { 0.468, 1.156, 0.151 },
			EpauleAvD = { -0.397, -0.29, 1.228 },
			CoudeAvD = { -0.468, -0.318, 0.625 },
			PatteAvD = { -0.468, -0.347, 0.151 },
			HancheArD = { -0.397, 1.213, 1.228 },
			GenouArD = { -0.468, 1.354, 0.625 },
			PatteArD = { -0.468, 1.156, 0.151 },
		},
		parties = {
			Bassin = {
				corps = { 0, 1.127, 1.435 },
			},
			Colonne = {
				corps = { 0, 0.682, 1.481 },
				second = { 0, 0.509, 1 },
			},
			Poitrine = {
				corps = { 0, -0.064, 1.395 },
			},
			Cou = {
				corps = { 0, -0.449, 1.461 },
				second = { 0, -0.939, 1.212 },
			},
			Tete = {
				corps = { 0, -0.975, 2.027 },
				ivoire = { 0, -1.325, 1.81 },
				second = { 0, -1.2, 2.053 },
				sombre = { 0, -1.559, 1.666 },
			},
			Machoire = {
				second = { 0.003, -1.263, 1.459 },
				sombre = { -0.003, -1.385, 1.193 },
			},
			Queue1 = {
				corps = { 0, 1.654, 1.574 },
			},
			EpauleAvG = {
				corps = { 0.47, -0.291, 1.023 },
			},
			CoudeAvG = {
				corps = { 0.461, -0.311, 0.477 },
			},
			PatteAvG = {
				corps = { 0.466, -0.28, 0.155 },
				ivoire = { 0.468, -0.56, 0.074 },
				sombre = { 0.468, -0.38, 0.159 },
			},
			HancheArG = {
				corps = { 0.456, 1.292, 1.034 },
			},
			GenouArG = {
				corps = { 0.46, 1.328, 0.461 },
			},
			PatteArG = {
				corps = { 0.468, 1.225, 0.156 },
				ivoire = { 0.468, 0.943, 0.074 },
				sombre = { 0.468, 1.11, 0.171 },
			},
			EpauleAvD = {
				corps = { -0.47, -0.291, 1.023 },
			},
			CoudeAvD = {
				corps = { -0.461, -0.311, 0.477 },
			},
			PatteAvD = {
				corps = { -0.466, -0.28, 0.155 },
				ivoire = { -0.468, -0.56, 0.074 },
				sombre = { -0.468, -0.38, 0.159 },
			},
			HancheArD = {
				corps = { -0.456, 1.292, 1.034 },
			},
			GenouArD = {
				corps = { -0.46, 1.328, 0.461 },
			},
			PatteArD = {
				corps = { -0.468, 1.225, 0.156 },
				ivoire = { -0.468, 0.943, 0.074 },
				sombre = { -0.468, 1.11, 0.171 },
			},
		},
	},
	ours_de_l_ecume = {
		hauteur = 2.5,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.895, 0.949 },
			Colonne = { 0, 0.623, 1.032 },
			Poitrine = { 0, 0.163, 1.043 },
			Cou = { 0, -0.298, 1.074 },
			Tete = { 0, -0.497, 1.168 },
			Machoire = { 0, -0.863, 1.127 },
			Queue1 = { 0, 1.125, 1.053 },
			Queue2 = { 0, 1.23, 1.168 },
			EpauleAvG = { 0.293, -0.214, 0.907 },
			CoudeAvG = { 0.345, -0.235, 0.461 },
			PatteAvG = { 0.345, -0.256, 0.112 },
			HancheArG = { 0.293, 0.895, 0.907 },
			GenouArG = { 0.345, 1, 0.461 },
			PatteArG = { 0.345, 0.853, 0.112 },
			EpauleAvD = { -0.293, -0.214, 0.907 },
			CoudeAvD = { -0.345, -0.235, 0.461 },
			PatteAvD = { -0.345, -0.256, 0.112 },
			HancheArD = { -0.293, 0.895, 0.907 },
			GenouArD = { -0.345, 1, 0.461 },
			PatteArD = { -0.345, 0.853, 0.112 },
		},
		parties = {
			Bassin = {
				corps = { 0, 0.832, 1.059 },
			},
			Colonne = {
				corps = { 0, 0.504, 1.093 },
				detail = { -0.004, 0.677, 1.529 },
				second = { 0, 0.376, 1.173 },
			},
			Poitrine = {
				corps = { 0, -0.047, 1.03 },
				detail = { -0.004, 0.053, 1.579 },
				second = { 0, 0.055, 1.516 },
			},
			Cou = {
				corps = { 0, -0.332, 1.079 },
				second = { 0, -0.411, 1.268 },
			},
			Tete = {
				corps = { 0, -0.747, 1.235 },
				detail = { 0, -0.978, 1.336 },
				second = { 0, -0.79, 1.769 },
				sombre = { 0, -1.151, 1.179 },
			},
			Machoire = {
				second = { 0.003, -0.932, 1.09 },
			},
			Queue1 = {
				corps = { 0, 1.221, 1.161 },
			},
			EpauleAvG = {
				corps = { 0.347, -0.215, 0.755 },
			},
			CoudeAvG = {
				corps = { 0.34, -0.23, 0.352 },
			},
			PatteAvG = {
				corps = { 0.344, -0.207, 0.114 },
				ivoire = { 0.345, -0.413, 0.055 },
				sombre = { 0.345, -0.281, 0.117 },
			},
			HancheArG = {
				corps = { 0.337, 0.953, 0.763 },
			},
			GenouArG = {
				corps = { 0.34, 0.98, 0.34 },
			},
			PatteArG = {
				corps = { 0.345, 0.904, 0.115 },
				ivoire = { 0.345, 0.696, 0.055 },
				sombre = { 0.345, 0.819, 0.126 },
			},
			EpauleAvD = {
				corps = { -0.347, -0.215, 0.755 },
			},
			CoudeAvD = {
				corps = { -0.34, -0.23, 0.352 },
			},
			PatteAvD = {
				corps = { -0.344, -0.207, 0.114 },
				ivoire = { -0.345, -0.413, 0.055 },
				sombre = { -0.345, -0.281, 0.117 },
			},
			HancheArD = {
				corps = { -0.337, 0.953, 0.763 },
			},
			GenouArD = {
				corps = { -0.34, 0.98, 0.34 },
			},
			PatteArD = {
				corps = { -0.345, 0.904, 0.115 },
				ivoire = { -0.345, 0.696, 0.055 },
				sombre = { -0.345, 0.819, 0.126 },
			},
		},
	},
	rainette_du_phare = {
		hauteur = 2.9,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 1.007, 1.068 },
			Colonne = { 0, 0.701, 1.162 },
			Poitrine = { 0, 0.183, 1.174 },
			Cou = { 0, -0.335, 1.209 },
			Tete = { 0, -0.559, 1.315 },
			Machoire = { 0, -0.971, 1.268 },
			Queue1 = { 0, 1.266, 1.185 },
			Queue2 = { 0, 1.384, 1.315 },
			EpauleAvG = { 0.33, -0.241, 1.021 },
			CoudeAvG = { 0.389, -0.264, 0.519 },
			PatteAvG = { 0.389, -0.288, 0.126 },
			HancheArG = { 0.33, 1.007, 1.021 },
			GenouArG = { 0.389, 1.125, 0.519 },
			PatteArG = { 0.389, 0.96, 0.126 },
			EpauleAvD = { -0.33, -0.241, 1.021 },
			CoudeAvD = { -0.389, -0.264, 0.519 },
			PatteAvD = { -0.389, -0.288, 0.126 },
			HancheArD = { -0.33, 1.007, 1.021 },
			GenouArD = { -0.389, 1.125, 0.519 },
			PatteArD = { -0.389, 0.96, 0.126 },
		},
		parties = {
			Bassin = {
				corps = { 0, 0.936, 1.192 },
			},
			Colonne = {
				corps = { 0, 0.567, 1.231 },
				detail = { 0, 0.7, 1.564 },
				second = { 0, 0.423, 0.83 },
			},
			Poitrine = {
				corps = { 0, -0.053, 1.159 },
				detail = { 0, 0.059, 1.591 },
			},
			Cou = {
				corps = { 0, -0.373, 1.214 },
				second = { 0, -0.78, 1.007 },
			},
			Tete = {
				corps = { 0, -0.841, 1.39 },
				detail = { 0, -0.892, 2.172 },
				second = { 0, -0.89, 1.991 },
				sombre = { 0, -1.295, 1.327 },
			},
			Machoire = {
				second = { 0.003, -1.049, 1.227 },
			},
			Queue1 = {
				corps = { 0, 1.374, 1.307 },
			},
			EpauleAvG = {
				corps = { 0.39, -0.242, 0.85 },
			},
			CoudeAvG = {
				corps = { 0.383, -0.258, 0.396 },
			},
			PatteAvG = {
				corps = { 0.387, -0.233, 0.129 },
				ivoire = { 0.389, -0.465, 0.062 },
				sombre = { 0.389, -0.316, 0.132 },
			},
			HancheArG = {
				corps = { 0.379, 1.073, 0.859 },
			},
			GenouArG = {
				corps = { 0.383, 1.103, 0.383 },
			},
			PatteArG = {
				corps = { 0.389, 1.017, 0.13 },
				ivoire = { 0.389, 0.783, 0.062 },
				sombre = { 0.389, 0.922, 0.142 },
			},
			EpauleAvD = {
				corps = { -0.39, -0.242, 0.85 },
			},
			CoudeAvD = {
				corps = { -0.383, -0.258, 0.396 },
			},
			PatteAvD = {
				corps = { -0.387, -0.233, 0.129 },
				ivoire = { -0.389, -0.465, 0.062 },
				sombre = { -0.389, -0.316, 0.132 },
			},
			HancheArD = {
				corps = { -0.379, 1.073, 0.859 },
			},
			GenouArD = {
				corps = { -0.383, 1.103, 0.383 },
			},
			PatteArD = {
				corps = { -0.389, 1.017, 0.13 },
				ivoire = { -0.389, 0.783, 0.062 },
				sombre = { -0.389, 0.922, 0.142 },
			},
		},
	},
	chat_des_marees = {
		hauteur = 2.7,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.628, 1.251 },
			Colonne = { 0, 0.269, 1.361 },
			Poitrine = { 0, -0.339, 1.375 },
			Cou = { 0, -0.947, 1.416 },
			Tete = { 0, -1.209, 1.541 },
			Machoire = { 0, -1.693, 1.486 },
			Queue1 = { 0, 0.932, 1.389 },
			Queue2 = { 0.138, 1.595, 1.113 },
			EpauleAvG = { 0.387, -0.836, 1.195 },
			CoudeAvG = { 0.456, -0.864, 0.607 },
			PatteAvG = { 0.456, -0.891, 0.146 },
			HancheArG = { 0.387, 0.628, 1.195 },
			GenouArG = { 0.456, 0.766, 0.607 },
			PatteArG = { 0.456, 0.573, 0.146 },
			EpauleAvD = { -0.387, -0.836, 1.195 },
			CoudeAvD = { -0.456, -0.864, 0.607 },
			PatteAvD = { -0.456, -0.891, 0.146 },
			HancheArD = { -0.387, 0.628, 1.195 },
			GenouArD = { -0.456, 0.766, 0.607 },
			PatteArD = { -0.456, 0.573, 0.146 },
		},
		parties = {
			Bassin = {
				corps = { 0, 0.545, 1.396 },
			},
			Colonne = {
				corps = { 0, 0.112, 1.442 },
				detail = { 0.05, 0.495, 2.101 },
				second = { 0, -0.058, 0.972 },
			},
			Poitrine = {
				corps = { 0, -0.616, 1.358 },
				detail = { -0.006, -0.567, 2.223 },
			},
			Cou = {
				corps = { 0, -0.991, 1.423 },
				second = { 0, -1.468, 1.179 },
			},
			Tete = {
				corps = { 0, -1.54, 1.628 },
				detail = { 0, -1.845, 1.762 },
				second = { 0, -1.874, 1.585 },
				sombre = { 0, -2.073, 1.555 },
			},
			Machoire = {
				second = { 0.004, -1.785, 1.437 },
			},
			Queue1 = {
				second = { 0.048, 1.155, 1.291 },
			},
			Queue2 = {
				second = { 0.236, 1.806, 1.47 },
			},
			EpauleAvG = {
				corps = { 0.458, -0.838, 0.996 },
			},
			CoudeAvG = {
				corps = { 0.461, -0.86, 0.492 },
			},
			PatteAvG = {
				corps = { 0.46, -0.833, 0.132 },
				ivoire = { 0.456, -1.099, 0.071 },
				sombre = { 0.456, -0.906, 0.167 },
			},
			HancheArG = {
				corps = { 0.443, 0.701, 1.006 },
			},
			GenouArG = {
				corps = { 0.461, 0.727, 0.474 },
			},
			PatteArG = {
				corps = { 0.455, 0.647, 0.128 },
				ivoire = { 0.456, 0.365, 0.071 },
				sombre = { 0.456, 0.576, 0.163 },
			},
			EpauleAvD = {
				corps = { -0.458, -0.838, 0.996 },
			},
			CoudeAvD = {
				corps = { -0.461, -0.86, 0.492 },
			},
			PatteAvD = {
				corps = { -0.46, -0.833, 0.132 },
				ivoire = { -0.456, -1.099, 0.071 },
				sombre = { -0.456, -0.906, 0.167 },
			},
			HancheArD = {
				corps = { -0.443, 0.701, 1.006 },
			},
			GenouArD = {
				corps = { -0.461, 0.727, 0.474 },
			},
			PatteArD = {
				corps = { -0.455, 0.647, 0.128 },
				ivoire = { -0.456, 0.365, 0.071 },
				sombre = { -0.456, 0.576, 0.163 },
			},
		},
	},
	cerf_du_phare = {
		hauteur = 2.7,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 1.213, 1.285 },
			Colonne = { 0, 0.844, 1.399 },
			Poitrine = { 0, 0.22, 1.413 },
			Cou = { 0, -0.403, 1.455 },
			Tete = { 0, -0.673, 1.583 },
			Machoire = { 0, -1.169, 1.526 },
			Queue1 = { 0, 1.525, 1.427 },
			Queue2 = { 0, 1.666, 1.583 },
			EpauleAvG = { 0.397, -0.29, 1.228 },
			CoudeAvG = { 0.468, -0.318, 0.625 },
			PatteAvG = { 0.468, -0.347, 0.151 },
			HancheArG = { 0.397, 1.213, 1.228 },
			GenouArG = { 0.468, 1.354, 0.625 },
			PatteArG = { 0.468, 1.156, 0.151 },
			EpauleAvD = { -0.397, -0.29, 1.228 },
			CoudeAvD = { -0.468, -0.318, 0.625 },
			PatteAvD = { -0.468, -0.347, 0.151 },
			HancheArD = { -0.397, 1.213, 1.228 },
			GenouArD = { -0.468, 1.354, 0.625 },
			PatteArD = { -0.468, 1.156, 0.151 },
		},
		parties = {
			Bassin = {
				corps = { 0, 1.127, 1.435 },
			},
			Colonne = {
				corps = { 0, 0.682, 1.481 },
				second = { 0, 0.509, 1.59 },
			},
			Poitrine = {
				corps = { 0, -0.064, 1.395 },
				second = { 0, 0.075, 2.053 },
			},
			Cou = {
				corps = { 0, -0.449, 1.461 },
				second = { 0, -0.557, 1.718 },
			},
			Tete = {
				corps = { 0, -0.975, 2.027 },
				ivoire = { 0, -0.706, 2.171 },
				second = { 0, -1.07, 2.053 },
				sombre = { 0, -1.559, 1.666 },
			},
			Machoire = {
				second = { 0.003, -1.263, 1.459 },
			},
			Queue1 = {
				corps = { 0, 1.654, 1.574 },
			},
			EpauleAvG = {
				corps = { 0.47, -0.291, 1.023 },
			},
			CoudeAvG = {
				corps = { 0.461, -0.311, 0.477 },
			},
			PatteAvG = {
				corps = { 0.466, -0.28, 0.155 },
				ivoire = { 0.468, -0.56, 0.074 },
				sombre = { 0.468, -0.38, 0.159 },
			},
			HancheArG = {
				corps = { 0.456, 1.292, 1.034 },
			},
			GenouArG = {
				corps = { 0.46, 1.328, 0.461 },
			},
			PatteArG = {
				corps = { 0.468, 1.225, 0.156 },
				ivoire = { 0.468, 0.943, 0.074 },
				sombre = { 0.468, 1.11, 0.171 },
			},
			EpauleAvD = {
				corps = { -0.47, -0.291, 1.023 },
			},
			CoudeAvD = {
				corps = { -0.461, -0.311, 0.477 },
			},
			PatteAvD = {
				corps = { -0.466, -0.28, 0.155 },
				ivoire = { -0.468, -0.56, 0.074 },
				sombre = { -0.468, -0.38, 0.159 },
			},
			HancheArD = {
				corps = { -0.456, 1.292, 1.034 },
			},
			GenouArD = {
				corps = { -0.46, 1.328, 0.461 },
			},
			PatteArD = {
				corps = { -0.468, 1.225, 0.156 },
				ivoire = { -0.468, 0.943, 0.074 },
				sombre = { -0.468, 1.11, 0.171 },
			},
		},
	},
	singe_des_recifs = {
		hauteur = 2.6,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 1.137, 1.205 },
			Colonne = { 0, 0.792, 1.312 },
			Poitrine = { 0, 0.207, 1.325 },
			Cou = { 0, -0.378, 1.365 },
			Tete = { 0, -0.631, 1.484 },
			Machoire = { 0, -1.096, 1.431 },
			Queue1 = { 0, 1.43, 1.338 },
			Queue2 = { 0, 1.563, 1.484 },
			EpauleAvG = { 0.372, -0.272, 1.152 },
			CoudeAvG = { 0.439, -0.299, 0.586 },
			PatteAvG = { 0.439, -0.325, 0.142 },
			HancheArG = { 0.372, 1.137, 1.152 },
			GenouArG = { 0.439, 1.27, 0.586 },
			PatteArG = { 0.439, 1.084, 0.142 },
			EpauleAvD = { -0.372, -0.272, 1.152 },
			CoudeAvD = { -0.439, -0.299, 0.586 },
			PatteAvD = { -0.439, -0.325, 0.142 },
			HancheArD = { -0.372, 1.137, 1.152 },
			GenouArD = { -0.439, 1.27, 0.586 },
			PatteArD = { -0.439, 1.084, 0.142 },
		},
		parties = {
			Bassin = {
				corps = { 0, 1.057, 1.345 },
			},
			Colonne = {
				corps = { 0, 0.64, 1.389 },
				detail = { 0.049, 1.018, 2.023 },
				second = { 0, 0.477, 0.937 },
			},
			Poitrine = {
				corps = { 0, -0.06, 1.309 },
				detail = { 0.03, -0.032, 2.165 },
			},
			Cou = {
				corps = { 0, -0.421, 1.371 },
				second = { 0, -0.88, 1.136 },
			},
			Tete = {
				corps = { 0, -0.915, 1.901 },
				detail = { 0, -1.242, 1.697 },
				second = { 0, -1.126, 1.926 },
				sombre = { 0, -1.462, 1.498 },
			},
			Machoire = {
				second = { 0.003, -1.184, 1.369 },
				sombre = { -0.003, -1.298, 1.119 },
			},
			Queue1 = {
				corps = { 0, 1.551, 1.476 },
			},
			EpauleAvG = {
				corps = { 0.441, -0.273, 0.959 },
			},
			CoudeAvG = {
				corps = { 0.432, -0.292, 0.447 },
			},
			PatteAvG = {
				corps = { 0.437, -0.263, 0.145 },
				ivoire = { 0.439, -0.525, 0.07 },
				sombre = { 0.439, -0.357, 0.149 },
			},
			HancheArG = {
				corps = { 0.428, 1.211, 0.969 },
			},
			GenouArG = {
				corps = { 0.432, 1.246, 0.433 },
			},
			PatteArG = {
				corps = { 0.439, 1.149, 0.146 },
				ivoire = { 0.439, 0.884, 0.07 },
				sombre = { 0.439, 1.041, 0.161 },
			},
			EpauleAvD = {
				corps = { -0.441, -0.273, 0.959 },
			},
			CoudeAvD = {
				corps = { -0.432, -0.292, 0.447 },
			},
			PatteAvD = {
				corps = { -0.437, -0.263, 0.145 },
				ivoire = { -0.439, -0.525, 0.07 },
				sombre = { -0.439, -0.357, 0.149 },
			},
			HancheArD = {
				corps = { -0.428, 1.211, 0.969 },
			},
			GenouArD = {
				corps = { -0.432, 1.246, 0.433 },
			},
			PatteArD = {
				corps = { -0.439, 1.149, 0.146 },
				ivoire = { -0.439, 0.884, 0.07 },
				sombre = { -0.439, 1.041, 0.161 },
			},
		},
	},
	loup_gris = {
		hauteur = 3.4,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 1.086, 1.829 },
			Colonne = { 0, 0.562, 1.99 },
			Poitrine = { 0, -0.326, 2.011 },
			Cou = { 0, -1.214, 2.071 },
			Tete = { 0, -1.597, 2.253 },
			Machoire = { 0, -2.303, 2.172 },
			Queue1 = { 0, 1.53, 2.031 },
			Queue2 = { 0, 2.216, 2.333 },
			EpauleAvG = { 0.565, -1.052, 1.748 },
			CoudeAvG = { 0.666, -1.093, 0.889 },
			PatteAvG = { 0.666, -1.133, 0.215 },
			HancheArG = { 0.565, 1.086, 1.748 },
			GenouArG = { 0.666, 1.288, 0.889 },
			PatteArG = { 0.666, 1.006, 0.215 },
			EpauleAvD = { -0.565, -1.052, 1.748 },
			CoudeAvD = { -0.666, -1.093, 0.889 },
			PatteAvD = { -0.666, -1.133, 0.215 },
			HancheArD = { -0.565, 1.086, 1.748 },
			GenouArD = { -0.666, 1.288, 0.889 },
			PatteArD = { -0.666, 1.006, 0.215 },
		},
		parties = {
			Bassin = {
				corps = { 0, 0.965, 2.042 },
			},
			Colonne = {
				corps = { 0, 0.332, 2.108 },
				second = { 0, 0.085, 2.262 },
			},
			Poitrine = {
				corps = { 0, -0.73, 1.986 },
				second = { 0, -0.533, 2.922 },
			},
			Cou = {
				corps = { 0, -1.279, 2.08 },
				second = { 0, -1.432, 2.445 },
			},
			Tete = {
				corps = { 0, -2.028, 2.677 },
				ivoire = { 0, -2.525, 2.575 },
				second = { 0, -2.162, 2.701 },
				sombre = { 0, -2.858, 2.371 },
			},
			Machoire = {
				second = { 0.005, -2.437, 2.077 },
			},
			Queue1 = {
				corps = { 0, 2.122, 2.371 },
			},
			Queue2 = {
				corps = { 0, 2.758, 2.6 },
				second = { 0, 3.104, 2.779 },
			},
			EpauleAvG = {
				corps = { 0.669, -1.053, 1.456 },
			},
			CoudeAvG = {
				corps = { 0.656, -1.082, 0.678 },
			},
			PatteAvG = {
				corps = { 0.663, -1.038, 0.221 },
				ivoire = { 0.666, -1.436, 0.106 },
				sombre = { 0.666, -1.181, 0.226 },
			},
			HancheArG = {
				corps = { 0.649, 1.199, 1.471 },
			},
			GenouArG = {
				corps = { 0.655, 1.251, 0.656 },
			},
			PatteArG = {
				corps = { 0.666, 1.104, 0.222 },
				ivoire = { 0.666, 0.702, 0.106 },
				sombre = { 0.666, 0.94, 0.244 },
			},
			EpauleAvD = {
				corps = { -0.669, -1.053, 1.456 },
			},
			CoudeAvD = {
				corps = { -0.656, -1.082, 0.678 },
			},
			PatteAvD = {
				corps = { -0.663, -1.038, 0.221 },
				ivoire = { -0.666, -1.436, 0.106 },
				sombre = { -0.666, -1.181, 0.226 },
			},
			HancheArD = {
				corps = { -0.649, 1.199, 1.471 },
			},
			GenouArD = {
				corps = { -0.655, 1.251, 0.656 },
			},
			PatteArD = {
				corps = { -0.666, 1.104, 0.222 },
				ivoire = { -0.666, 0.702, 0.106 },
				sombre = { -0.666, 0.94, 0.244 },
			},
		},
	},
	mulot_meunier = {
		hauteur = 2.2,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.618, 1.225 },
			Colonne = { 0, 0.266, 1.333 },
			Poitrine = { 0, -0.329, 1.347 },
			Cou = { 0, -0.925, 1.387 },
			Tete = { 0, -1.182, 1.509 },
			Machoire = { 0, -1.655, 1.455 },
			Queue1 = { 0, 0.915, 1.36 },
			Queue2 = { 0.135, 1.565, 1.09 },
			EpauleAvG = { 0.379, -0.816, 1.171 },
			CoudeAvG = { 0.446, -0.843, 0.594 },
			PatteAvG = { 0.446, -0.871, 0.143 },
			HancheArG = { 0.379, 0.618, 1.171 },
			GenouArG = { 0.446, 0.753, 0.594 },
			PatteArG = { 0.446, 0.563, 0.143 },
			EpauleAvD = { -0.379, -0.816, 1.171 },
			CoudeAvD = { -0.446, -0.843, 0.594 },
			PatteAvD = { -0.446, -0.871, 0.143 },
			HancheArD = { -0.379, 0.618, 1.171 },
			GenouArD = { -0.446, 0.753, 0.594 },
			PatteArD = { -0.446, 0.563, 0.143 },
		},
		parties = {
			Bassin = {
				corps = { 0, 0.536, 1.367 },
			},
			Colonne = {
				corps = { 0, 0.112, 1.412 },
				second = { 0, -0.054, 0.952 },
			},
			Poitrine = {
				corps = { 0, -0.601, 1.33 },
			},
			Cou = {
				corps = { 0, -0.968, 1.393 },
				second = { 0, -1.436, 1.155 },
			},
			Tete = {
				corps = { 0, -1.45, 1.725 },
				ivoire = { 0, -1.804, 1.725 },
				second = { 0, -1.606, 1.771 },
				sombre = { 0, -2.027, 1.588 },
			},
			Machoire = {
				ivoire = { 0.002, -2.094, 1.558 },
				second = { 0.003, -1.745, 1.409 },
			},
			Queue1 = {
				second = { 0.047, 1.134, 1.264 },
			},
			Queue2 = {
				second = { 0.231, 1.771, 1.44 },
			},
			EpauleAvG = {
				corps = { 0.448, -0.818, 0.975 },
			},
			CoudeAvG = {
				corps = { 0.452, -0.84, 0.482 },
			},
			PatteAvG = {
				corps = { 0.451, -0.814, 0.129 },
				ivoire = { 0.446, -1.074, 0.069 },
				sombre = { 0.446, -0.885, 0.163 },
			},
			HancheArG = {
				corps = { 0.434, 0.688, 0.985 },
			},
			GenouArG = {
				corps = { 0.452, 0.714, 0.465 },
			},
			PatteArG = {
				corps = { 0.446, 0.636, 0.126 },
				ivoire = { 0.446, 0.36, 0.069 },
				sombre = { 0.446, 0.567, 0.16 },
			},
			EpauleAvD = {
				corps = { -0.448, -0.818, 0.975 },
			},
			CoudeAvD = {
				corps = { -0.452, -0.84, 0.482 },
			},
			PatteAvD = {
				corps = { -0.451, -0.814, 0.129 },
				ivoire = { -0.447, -1.074, 0.069 },
				sombre = { -0.446, -0.885, 0.163 },
			},
			HancheArD = {
				corps = { -0.434, 0.688, 0.985 },
			},
			GenouArD = {
				corps = { -0.452, 0.714, 0.465 },
			},
			PatteArD = {
				corps = { -0.446, 0.636, 0.126 },
				ivoire = { -0.447, 0.36, 0.069 },
				sombre = { -0.446, 0.567, 0.16 },
			},
		},
	},
	marmotte_blanche = {
		hauteur = 2.3,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 1.035, 1.095 },
			Colonne = { 0, 0.721, 1.191 },
			Poitrine = { 0, 0.19, 1.203 },
			Cou = { 0, -0.341, 1.24 },
			Tete = { 0, -0.571, 1.348 },
			Machoire = { 0, -0.994, 1.3 },
			Queue1 = { 0, 1.301, 1.216 },
			Queue2 = { 0, 1.422, 1.348 },
			EpauleAvG = { 0.338, -0.245, 1.046 },
			CoudeAvG = { 0.398, -0.269, 0.532 },
			PatteAvG = { 0.398, -0.293, 0.129 },
			HancheArG = { 0.338, 1.035, 1.046 },
			GenouArG = { 0.398, 1.156, 0.532 },
			PatteArG = { 0.398, 0.987, 0.129 },
			EpauleAvD = { -0.338, -0.245, 1.046 },
			CoudeAvD = { -0.398, -0.269, 0.532 },
			PatteAvD = { -0.398, -0.293, 0.129 },
			HancheArD = { -0.338, 1.035, 1.046 },
			GenouArD = { -0.398, 1.156, 0.532 },
			PatteArD = { -0.398, 0.987, 0.129 },
		},
		parties = {
			Bassin = {
				corps = { 0, 0.962, 1.222 },
			},
			Colonne = {
				corps = { 0, 0.584, 1.262 },
				second = { 0, 0.436, 0.852 },
			},
			Poitrine = {
				corps = { 0, -0.052, 1.189 },
			},
			Cou = {
				corps = { 0, -0.381, 1.245 },
				second = { 0, -0.798, 1.032 },
			},
			Tete = {
				corps = { 0, -0.829, 1.727 },
				ivoire = { 0, -1.126, 1.542 },
				second = { 0, -1.02, 1.749 },
				sombre = { 0, -1.326, 1.419 },
			},
			Machoire = {
				ivoire = { 0.001, -1.385, 1.392 },
				second = { 0.003, -1.074, 1.243 },
			},
			Queue1 = {
				corps = { 0, 1.411, 1.34 },
			},
			EpauleAvG = {
				corps = { 0.4, -0.246, 0.871 },
			},
			CoudeAvG = {
				corps = { 0.392, -0.263, 0.406 },
			},
			PatteAvG = {
				corps = { 0.397, -0.237, 0.132 },
				ivoire = { 0.398, -0.475, 0.063 },
				sombre = { 0.398, -0.322, 0.135 },
			},
			HancheArG = {
				corps = { 0.388, 1.102, 0.88 },
			},
			GenouArG = {
				corps = { 0.392, 1.133, 0.393 },
			},
			PatteArG = {
				corps = { 0.398, 1.045, 0.133 },
				ivoire = { 0.398, 0.805, 0.063 },
				sombre = { 0.398, 0.948, 0.146 },
			},
			EpauleAvD = {
				corps = { -0.4, -0.246, 0.871 },
			},
			CoudeAvD = {
				corps = { -0.392, -0.263, 0.406 },
			},
			PatteAvD = {
				corps = { -0.397, -0.237, 0.132 },
				ivoire = { -0.399, -0.475, 0.063 },
				sombre = { -0.398, -0.322, 0.135 },
			},
			HancheArD = {
				corps = { -0.388, 1.102, 0.88 },
			},
			GenouArD = {
				corps = { -0.392, 1.133, 0.393 },
			},
			PatteArD = {
				corps = { -0.398, 1.045, 0.133 },
				ivoire = { -0.399, 0.805, 0.063 },
				sombre = { -0.398, 0.948, 0.146 },
			},
		},
	},
	tapir_des_digues = {
		hauteur = 2.8,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.927, 1.838 },
			Colonne = { 0, 0.399, 2 },
			Poitrine = { 0, -0.494, 2.02 },
			Cou = { 0, -1.387, 2.081 },
			Tete = { 0, -1.773, 2.264 },
			Machoire = { 0, -2.483, 2.183 },
			Queue1 = { 0, 1.373, 2.041 },
			Queue2 = { 0.203, 2.347, 1.635 },
			EpauleAvG = { 0.568, -1.225, 1.756 },
			CoudeAvG = { 0.67, -1.266, 0.892 },
			PatteAvG = { 0.67, -1.306, 0.214 },
			HancheArG = { 0.568, 0.927, 1.756 },
			GenouArG = { 0.67, 1.13, 0.892 },
			PatteArG = { 0.67, 0.845, 0.214 },
			EpauleAvD = { -0.568, -1.225, 1.756 },
			CoudeAvD = { -0.67, -1.266, 0.892 },
			PatteAvD = { -0.67, -1.306, 0.214 },
			HancheArD = { -0.568, 0.927, 1.756 },
			GenouArD = { -0.67, 1.13, 0.892 },
			PatteArD = { -0.67, 0.845, 0.214 },
		},
		parties = {
			Bassin = {
				corps = { 0, 0.804, 2.052 },
			},
			Colonne = {
				corps = { 0, 0.167, 2.119 },
				second = { 0, -0.081, 1.429 },
			},
			Poitrine = {
				corps = { 0, -0.901, 1.996 },
			},
			Cou = {
				corps = { 0, -1.453, 2.09 },
				second = { 0, -2.154, 1.732 },
			},
			Tete = {
				corps = { 0, -2.259, 2.393 },
				ivoire = { 0, -2.625, 2.292 },
				second = { 0, -2.751, 2.329 },
				sombre = { 0, -3.042, 2.383 },
			},
			Machoire = {
				ivoire = { 0.002, -2.934, 2.338 },
				second = { 0.005, -2.618, 2.112 },
			},
			Queue1 = {
				second = { 0.071, 1.701, 1.897 },
			},
			Queue2 = {
				second = { 0.346, 2.657, 2.16 },
			},
			EpauleAvG = {
				corps = { 0.672, -1.227, 1.463 },
			},
			CoudeAvG = {
				corps = { 0.678, -1.26, 0.723 },
			},
			PatteAvG = {
				corps = { 0.676, -1.221, 0.194 },
				ivoire = { 0.67, -1.611, 0.104 },
				sombre = { 0.67, -1.327, 0.245 },
			},
			HancheArG = {
				corps = { 0.65, 1.033, 1.478 },
			},
			GenouArG = {
				corps = { 0.678, 1.071, 0.697 },
			},
			PatteArG = {
				corps = { 0.669, 0.954, 0.188 },
				ivoire = { 0.67, 0.54, 0.104 },
				sombre = { 0.67, 0.85, 0.24 },
			},
			EpauleAvD = {
				corps = { -0.672, -1.227, 1.463 },
			},
			CoudeAvD = {
				corps = { -0.678, -1.26, 0.723 },
			},
			PatteAvD = {
				corps = { -0.676, -1.221, 0.194 },
				ivoire = { -0.67, -1.611, 0.104 },
				sombre = { -0.67, -1.327, 0.245 },
			},
			HancheArD = {
				corps = { -0.65, 1.033, 1.478 },
			},
			GenouArD = {
				corps = { -0.678, 1.071, 0.697 },
			},
			PatteArD = {
				corps = { -0.669, 0.954, 0.188 },
				ivoire = { -0.67, 0.54, 0.104 },
				sombre = { -0.67, 0.85, 0.24 },
			},
		},
	},
	mouflon_des_bassins = {
		hauteur = 3.1,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 1.43, 1.515 },
			Colonne = { 0, 0.995, 1.649 },
			Poitrine = { 0, 0.26, 1.666 },
			Cou = { 0, -0.476, 1.716 },
			Tete = { 0, -0.793, 1.866 },
			Machoire = { 0, -1.378, 1.799 },
			Queue1 = { 0, 1.797, 1.682 },
			Queue2 = { 0, 1.964, 1.866 },
			EpauleAvG = { 0.468, -0.342, 1.448 },
			CoudeAvG = { 0.551, -0.375, 0.736 },
			PatteAvG = { 0.551, -0.409, 0.178 },
			HancheArG = { 0.468, 1.43, 1.448 },
			GenouArG = { 0.551, 1.597, 0.736 },
			PatteArG = { 0.551, 1.363, 0.178 },
			EpauleAvD = { -0.468, -0.342, 1.448 },
			CoudeAvD = { -0.551, -0.375, 0.736 },
			PatteAvD = { -0.551, -0.409, 0.178 },
			HancheArD = { -0.468, 1.43, 1.448 },
			GenouArD = { -0.551, 1.597, 0.736 },
			PatteArD = { -0.551, 1.363, 0.178 },
		},
		parties = {
			Bassin = {
				corps = { 0, 1.329, 1.691 },
			},
			Colonne = {
				corps = { 0, 0.805, 1.746 },
				detail = { 0, 0.811, 1.766 },
				second = { 0, 0.6, 1.178 },
			},
			Poitrine = {
				corps = { 0, -0.075, 1.645 },
				detail = { 0, 0.059, 1.682 },
			},
			Cou = {
				corps = { 0, -0.53, 1.723 },
				second = { 0, -1.107, 1.428 },
			},
			Tete = {
				corps = { 0, -1.15, 2.218 },
				detail = { 0, -1.562, 2.133 },
				ivoire = { 0, -0.638, 2.664 },
				second = { 0, -1.416, 2.238 },
				sombre = { 0, -1.838, 1.883 },
			},
			Machoire = {
				second = { 0.004, -1.489, 1.721 },
			},
			Queue1 = {
				corps = { 0, 1.95, 1.855 },
			},
			EpauleAvG = {
				corps = { 0.554, -0.343, 1.206 },
			},
			CoudeAvG = {
				corps = { 0.543, -0.367, 0.562 },
			},
			PatteAvG = {
				corps = { 0.55, -0.33, 0.183 },
				ivoire = { 0.551, -0.66, 0.088 },
				sombre = { 0.551, -0.448, 0.187 },
			},
			HancheArG = {
				corps = { 0.538, 1.523, 1.218 },
			},
			GenouArG = {
				corps = { 0.543, 1.566, 0.544 },
			},
			PatteArG = {
				corps = { 0.551, 1.444, 0.184 },
				ivoire = { 0.551, 1.111, 0.088 },
				sombre = { 0.551, 1.309, 0.202 },
			},
			EpauleAvD = {
				corps = { -0.554, -0.343, 1.206 },
			},
			CoudeAvD = {
				corps = { -0.543, -0.367, 0.562 },
			},
			PatteAvD = {
				corps = { -0.55, -0.33, 0.183 },
				ivoire = { -0.552, -0.66, 0.088 },
				sombre = { -0.551, -0.448, 0.187 },
			},
			HancheArD = {
				corps = { -0.538, 1.523, 1.218 },
			},
			GenouArD = {
				corps = { -0.543, 1.566, 0.544 },
			},
			PatteArD = {
				corps = { -0.551, 1.444, 0.184 },
				ivoire = { -0.552, 1.111, 0.088 },
				sombre = { -0.551, 1.309, 0.202 },
			},
		},
	},
	crapaud_cristallin = {
		hauteur = 2.4,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.678, 1.142 },
			Colonne = { 0, 0.351, 1.243 },
			Poitrine = { 0, -0.204, 1.256 },
			Cou = { 0, -0.758, 1.294 },
			Tete = { 0, -0.997, 1.407 },
			Machoire = { 0, -1.438, 1.357 },
			Queue1 = { 0, 0.956, 1.268 },
			Queue2 = { 0, 1.384, 1.457 },
			EpauleAvG = { 0.353, -0.657, 1.092 },
			CoudeAvG = { 0.416, -0.682, 0.555 },
			PatteAvG = { 0.416, -0.708, 0.134 },
			HancheArG = { 0.353, 0.678, 1.092 },
			GenouArG = { 0.416, 0.804, 0.555 },
			PatteArG = { 0.416, 0.628, 0.134 },
			EpauleAvD = { -0.353, -0.657, 1.092 },
			CoudeAvD = { -0.416, -0.682, 0.555 },
			PatteAvD = { -0.416, -0.708, 0.134 },
			HancheArD = { -0.353, 0.678, 1.092 },
			GenouArD = { -0.416, 0.804, 0.555 },
			PatteArD = { -0.416, 0.628, 0.134 },
		},
		parties = {
			Bassin = {
				corps = { 0, 0.603, 1.275 },
			},
			Colonne = {
				corps = { 0, 0.207, 1.317 },
				second = { 0, 0.053, 0.889 },
			},
			Poitrine = {
				corps = { 0, -0.456, 1.24 },
			},
			Cou = {
				corps = { 0, -0.799, 1.299 },
				second = { 0, -1.234, 1.077 },
			},
			Tete = {
				corps = { 0, -1.266, 1.802 },
				ivoire = { 0, -1.027, 1.93 },
				second = { 0, -1.466, 1.825 },
				sombre = { 0, -1.785, 1.481 },
			},
			Machoire = {
				second = { 0.003, -1.522, 1.297 },
			},
			Queue1 = {
				corps = { 0, 1.326, 1.481 },
			},
			Queue2 = {
				corps = { 0, 1.723, 1.624 },
				second = { 0, 1.938, 1.736 },
			},
			EpauleAvG = {
				corps = { 0.418, -0.658, 0.909 },
			},
			CoudeAvG = {
				corps = { 0.41, -0.676, 0.424 },
			},
			PatteAvG = {
				corps = { 0.414, -0.648, 0.138 },
				ivoire = { 0.416, -0.897, 0.066 },
				sombre = { 0.416, -0.738, 0.141 },
			},
			HancheArG = {
				corps = { 0.405, 0.749, 0.919 },
			},
			GenouArG = {
				corps = { 0.409, 0.781, 0.41 },
			},
			PatteArG = {
				corps = { 0.416, 0.689, 0.139 },
				ivoire = { 0.416, 0.439, 0.066 },
				sombre = { 0.416, 0.587, 0.152 },
			},
			EpauleAvD = {
				corps = { -0.418, -0.658, 0.909 },
			},
			CoudeAvD = {
				corps = { -0.41, -0.676, 0.424 },
			},
			PatteAvD = {
				corps = { -0.414, -0.648, 0.138 },
				ivoire = { -0.416, -0.897, 0.066 },
				sombre = { -0.416, -0.738, 0.141 },
			},
			HancheArD = {
				corps = { -0.405, 0.749, 0.919 },
			},
			GenouArD = {
				corps = { -0.409, 0.781, 0.41 },
			},
			PatteArD = {
				corps = { -0.416, 0.689, 0.139 },
				ivoire = { -0.416, 0.439, 0.066 },
				sombre = { -0.416, 0.587, 0.152 },
			},
		},
	},
	herisson_des_digues = {
		hauteur = 3.3,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.234, 1.004 },
			Colonne = { 0, -0.225, 1.145 },
			Poitrine = { 0, -1, 1.162 },
			Cou = { 0, -1.776, 1.215 },
			Tete = { 0, -2.111, 1.057 },
			Machoire = { 0, -2.728, 0.986 },
			Queue1 = { 0, 0.621, 1.18 },
			Queue2 = { 0.353, 1.75, 0.722 },
			EpauleAvG = { 0.494, -1.635, 1.074 },
			CoudeAvG = { 1.163, -1.741, 0.863 },
			PatteAvG = { 1.234, -1.917, 0.14 },
			HancheArG = { 0.494, 0.234, 1.074 },
			GenouArG = { 1.163, 0.128, 0.863 },
			PatteArG = { 1.234, -0.048, 0.14 },
			EpauleAvD = { -0.494, -1.635, 1.074 },
			CoudeAvD = { -1.163, -1.741, 0.863 },
			PatteAvD = { -1.234, -1.917, 0.14 },
			HancheArD = { -0.494, 0.234, 1.074 },
			GenouArD = { -1.163, 0.128, 0.863 },
			PatteArD = { -1.234, -0.048, 0.14 },
		},
		parties = {
			Bassin = {
				corps = { 0, 0.147, 1.166 },
			},
			Colonne = {
				corps = { 0, -0.346, 1.232 },
				second = { 0, -0.612, 0.737 },
			},
			Poitrine = {
				corps = { 0, -1.24, 1.154 },
			},
			Cou = {
				corps = { 0, -1.726, 1.178 },
				second = { 0, -2.442, 0.912 },
			},
			Tete = {
				corps = { 0, -2.487, 1.427 },
				ivoire = { 0, -2.922, 1.339 },
				second = { 0, -2.607, 2.069 },
				sombre = { 0, -3.213, 1.16 },
			},
			Machoire = {
				second = { 0.004, -2.845, 0.903 },
			},
			Queue1 = {
				corps = { 0.146, 1.054, 0.985 },
			},
			Queue2 = {
				corps = { 0.137, 2.186, 0.819 },
				detail = { 0.205, 3.324, 1.349 },
			},
			EpauleAvG = {
				corps = { 0.818, -1.677, 0.973 },
			},
			CoudeAvG = {
				corps = { 1.15, -1.759, 0.706 },
			},
			PatteAvG = {
				ivoire = { 1.234, -2.129, 0.062 },
				sombre = { 1.232, -1.879, 0.2 },
			},
			HancheArG = {
				corps = { 0.843, 0.24, 0.986 },
			},
			GenouArG = {
				corps = { 1.139, 0.118, 0.707 },
			},
			PatteArG = {
				ivoire = { 1.234, -0.261, 0.062 },
				sombre = { 1.232, -0.01, 0.2 },
			},
			EpauleAvD = {
				corps = { -0.818, -1.677, 0.973 },
			},
			CoudeAvD = {
				corps = { -1.15, -1.759, 0.706 },
			},
			PatteAvD = {
				ivoire = { -1.234, -2.129, 0.062 },
				sombre = { -1.232, -1.879, 0.2 },
			},
			HancheArD = {
				corps = { -0.843, 0.24, 0.986 },
			},
			GenouArD = {
				corps = { -1.139, 0.118, 0.707 },
			},
			PatteArD = {
				ivoire = { -1.234, -0.261, 0.062 },
				sombre = { -1.232, -0.01, 0.2 },
			},
		},
	},
	rainette_cristalline = {
		hauteur = 2.7,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 1.213, 1.285 },
			Colonne = { 0, 0.844, 1.399 },
			Poitrine = { 0, 0.22, 1.413 },
			Cou = { 0, -0.403, 1.455 },
			Tete = { 0, -0.673, 1.583 },
			Machoire = { 0, -1.169, 1.526 },
			Queue1 = { 0, 1.525, 1.427 },
			Queue2 = { 0, 1.666, 1.583 },
			EpauleAvG = { 0.397, -0.29, 1.228 },
			CoudeAvG = { 0.468, -0.318, 0.625 },
			PatteAvG = { 0.468, -0.347, 0.151 },
			HancheArG = { 0.397, 1.213, 1.228 },
			GenouArG = { 0.468, 1.354, 0.625 },
			PatteArG = { 0.468, 1.156, 0.151 },
			EpauleAvD = { -0.397, -0.29, 1.228 },
			CoudeAvD = { -0.468, -0.318, 0.625 },
			PatteAvD = { -0.468, -0.347, 0.151 },
			HancheArD = { -0.397, 1.213, 1.228 },
			GenouArD = { -0.468, 1.354, 0.625 },
			PatteArD = { -0.468, 1.156, 0.151 },
		},
		parties = {
			Bassin = {
				corps = { 0, 1.127, 1.435 },
			},
			Colonne = {
				corps = { 0, 0.682, 1.481 },
				detail = { 0, 0.688, 1.498 },
				second = { 0, 0.509, 1 },
			},
			Poitrine = {
				corps = { 0, -0.064, 1.395 },
				detail = { 0, 0.05, 1.427 },
			},
			Cou = {
				corps = { 0, -0.449, 1.461 },
				second = { 0, -0.939, 1.212 },
			},
			Tete = {
				corps = { 0, -0.975, 2.027 },
				detail = { 0, -1.325, 1.81 },
				second = { 0, -1.2, 2.053 },
				sombre = { 0, -1.559, 1.597 },
			},
			Machoire = {
				second = { 0.003, -1.263, 1.459 },
			},
			Queue1 = {
				corps = { 0, 1.654, 1.574 },
			},
			EpauleAvG = {
				corps = { 0.47, -0.291, 1.023 },
			},
			CoudeAvG = {
				corps = { 0.461, -0.311, 0.477 },
			},
			PatteAvG = {
				corps = { 0.466, -0.28, 0.155 },
				ivoire = { 0.468, -0.56, 0.074 },
				sombre = { 0.468, -0.38, 0.159 },
			},
			HancheArG = {
				corps = { 0.456, 1.292, 1.034 },
			},
			GenouArG = {
				corps = { 0.46, 1.328, 0.461 },
			},
			PatteArG = {
				corps = { 0.468, 1.225, 0.156 },
				ivoire = { 0.468, 0.943, 0.074 },
				sombre = { 0.468, 1.11, 0.171 },
			},
			EpauleAvD = {
				corps = { -0.47, -0.291, 1.023 },
			},
			CoudeAvD = {
				corps = { -0.461, -0.311, 0.477 },
			},
			PatteAvD = {
				corps = { -0.466, -0.28, 0.155 },
				ivoire = { -0.468, -0.56, 0.074 },
				sombre = { -0.468, -0.38, 0.159 },
			},
			HancheArD = {
				corps = { -0.456, 1.292, 1.034 },
			},
			GenouArD = {
				corps = { -0.46, 1.328, 0.461 },
			},
			PatteArD = {
				corps = { -0.468, 1.225, 0.156 },
				ivoire = { -0.468, 0.943, 0.074 },
				sombre = { -0.468, 1.11, 0.171 },
			},
		},
	},
	sanglier_cuirasse = {
		hauteur = 3.6,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 1.886, 1.995 },
			Colonne = { 0, 1.314, 2.171 },
			Poitrine = { 0, 0.346, 2.193 },
			Cou = { 0, -0.622, 2.259 },
			Tete = { 0, -1.04, 2.457 },
			Machoire = { 0, -1.81, 2.369 },
			Queue1 = { 0, 2.37, 2.215 },
			Queue2 = { 0, 2.59, 2.457 },
			EpauleAvG = { 0.616, -0.446, 1.907 },
			CoudeAvG = { 0.726, -0.49, 0.969 },
			PatteAvG = { 0.726, -0.534, 0.235 },
			HancheArG = { 0.616, 1.886, 1.907 },
			GenouArG = { 0.726, 2.106, 0.969 },
			PatteArG = { 0.726, 1.798, 0.235 },
			EpauleAvD = { -0.616, -0.446, 1.907 },
			CoudeAvD = { -0.726, -0.49, 0.969 },
			PatteAvD = { -0.726, -0.534, 0.235 },
			HancheArD = { -0.616, 1.886, 1.907 },
			GenouArD = { -0.726, 2.106, 0.969 },
			PatteArD = { -0.726, 1.798, 0.235 },
		},
		parties = {
			Bassin = {
				corps = { 0, 1.753, 2.226 },
			},
			Colonne = {
				corps = { 0, 1.063, 2.299 },
				second = { 0, 1.201, 2.467 },
			},
			Poitrine = {
				corps = { 0, -0.095, 2.166 },
				second = { 0, -0.045, 2.886 },
			},
			Cou = {
				corps = { 0, -0.693, 2.268 },
				second = { 0, -0.861, 2.666 },
			},
			Tete = {
				corps = { 0, -1.567, 2.596 },
				ivoire = { 0, -2.052, 2.809 },
				second = { 0, -1.656, 2.868 },
				sombre = { 0, -2.415, 2.586 },
			},
			Machoire = {
				ivoire = { 0.003, -2.524, 2.537 },
				second = { 0.006, -1.956, 2.292 },
			},
			Queue1 = {
				corps = { 0, 2.571, 2.442 },
			},
			EpauleAvG = {
				corps = { 0.729, -0.448, 1.588 },
			},
			CoudeAvG = {
				corps = { 0.715, -0.479, 0.74 },
			},
			PatteAvG = {
				corps = { 0.724, -0.431, 0.241 },
				ivoire = { 0.726, -0.865, 0.116 },
				sombre = { 0.726, -0.586, 0.246 },
			},
			HancheArG = {
				corps = { 0.708, 2.009, 1.604 },
			},
			GenouArG = {
				corps = { 0.715, 2.065, 0.716 },
			},
			PatteArG = {
				corps = { 0.726, 1.905, 0.242 },
				ivoire = { 0.726, 1.467, 0.116 },
				sombre = { 0.726, 1.726, 0.266 },
			},
			EpauleAvD = {
				corps = { -0.729, -0.448, 1.588 },
			},
			CoudeAvD = {
				corps = { -0.715, -0.479, 0.74 },
			},
			PatteAvD = {
				corps = { -0.724, -0.431, 0.241 },
				ivoire = { -0.726, -0.865, 0.116 },
				sombre = { -0.726, -0.586, 0.246 },
			},
			HancheArD = {
				corps = { -0.708, 2.009, 1.604 },
			},
			GenouArD = {
				corps = { -0.715, 2.065, 0.716 },
			},
			PatteArD = {
				corps = { -0.726, 1.905, 0.242 },
				ivoire = { -0.726, 1.467, 0.116 },
				sombre = { -0.726, 1.726, 0.266 },
			},
		},
	},
	cerf_spectre = {
		hauteur = 5.6,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 1.553, 2.01 },
			Colonne = { 0, 1.112, 2.146 },
			Poitrine = { 0, 0.366, 2.163 },
			Cou = { 0, -0.381, 2.349 },
			Tete = { 0, -0.992, 3.299 },
			Machoire = { 0, -1.501, 3.249 },
			Queue1 = { 0, 1.926, 2.18 },
			Queue2 = { 0, 2.096, 2.366 },
			EpauleAvG = { 0.475, -0.245, 1.942 },
			CoudeAvG = { 0.56, -0.279, 0.958 },
			PatteAvG = { 0.56, -0.313, 0.178 },
			HancheArG = { 0.475, 1.553, 1.942 },
			GenouArG = { 0.56, 1.723, 0.958 },
			PatteArG = { 0.56, 1.485, 0.178 },
			EpauleAvD = { -0.475, -0.245, 1.942 },
			CoudeAvD = { -0.56, -0.279, 0.958 },
			PatteAvD = { -0.56, -0.313, 0.178 },
			HancheArD = { -0.475, 1.553, 1.942 },
			GenouArD = { -0.56, 1.723, 0.958 },
			PatteArD = { -0.56, 1.485, 0.178 },
		},
		parties = {
			Bassin = {
				corps = { 0, 1.451, 2.189 },
			},
			Colonne = {
				corps = { 0, 0.919, 2.245 },
				detail = { 0, 0.925, 2.265 },
				second = { 0, 0.709, 1.668 },
			},
			Poitrine = {
				corps = { 0, 0.009, 2.143 },
				detail = { 0, 0.162, 2.18 },
			},
			Cou = {
				corps = { 0, -0.492, 2.499 },
				second = { 0, -0.903, 2.092 },
			},
			Tete = {
				corps = { 0, -1.324, 3.432 },
				detail = { 0, -1.387, 4.551 },
				second = { 0, -1.384, 4.291 },
				sombre = { 0, -1.967, 3.334 },
			},
			Machoire = {
				second = { 0.007, -1.591, 3.171 },
			},
			Queue1 = {
				corps = { 0, 2.082, 2.355 },
			},
			EpauleAvG = {
				corps = { 0.569, -0.246, 1.602 },
			},
			CoudeAvG = {
				corps = { 0.567, -0.273, 0.778 },
			},
			PatteAvG = {
				corps = { 0.546, -0.24, 0.176 },
				ivoire = { 0.56, -0.568, 0.086 },
				sombre = { 0.56, -0.331, 0.242 },
			},
			HancheArG = {
				corps = { 0.559, 1.642, 1.61 },
			},
			GenouArG = {
				corps = { 0.567, 1.68, 0.762 },
			},
			PatteArG = {
				corps = { 0.552, 1.57, 0.162 },
				ivoire = { 0.56, 1.23, 0.086 },
				sombre = { 0.56, 1.489, 0.227 },
			},
			EpauleAvD = {
				corps = { -0.569, -0.246, 1.602 },
			},
			CoudeAvD = {
				corps = { -0.567, -0.273, 0.778 },
			},
			PatteAvD = {
				corps = { -0.546, -0.24, 0.176 },
				ivoire = { -0.56, -0.568, 0.086 },
				sombre = { -0.56, -0.331, 0.242 },
			},
			HancheArD = {
				corps = { -0.559, 1.642, 1.61 },
			},
			GenouArD = {
				corps = { -0.567, 1.68, 0.762 },
			},
			PatteArD = {
				corps = { -0.552, 1.57, 0.162 },
				ivoire = { -0.56, 1.23, 0.086 },
				sombre = { -0.56, 1.489, 0.227 },
			},
		},
	},
	ours_des_fougeres = {
		hauteur = 2.3,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 1.006, 1.066 },
			Colonne = { 0, 0.7, 1.16 },
			Poitrine = { 0, 0.183, 1.172 },
			Cou = { 0, -0.335, 1.207 },
			Tete = { 0, -0.558, 1.313 },
			Machoire = { 0, -0.97, 1.266 },
			Queue1 = { 0, 1.265, 1.184 },
			Queue2 = { 0, 1.382, 1.313 },
			EpauleAvG = { 0.329, -0.241, 1.019 },
			CoudeAvG = { 0.388, -0.264, 0.518 },
			PatteAvG = { 0.388, -0.288, 0.125 },
			HancheArG = { 0.329, 1.006, 1.019 },
			GenouArG = { 0.388, 1.124, 0.518 },
			PatteArG = { 0.388, 0.959, 0.125 },
			EpauleAvD = { -0.329, -0.241, 1.019 },
			CoudeAvD = { -0.388, -0.264, 0.518 },
			PatteAvD = { -0.388, -0.288, 0.125 },
			HancheArD = { -0.329, 1.006, 1.019 },
			GenouArD = { -0.388, 1.124, 0.518 },
			PatteArD = { -0.388, 0.959, 0.125 },
		},
		parties = {
			Bassin = {
				corps = { 0, 0.935, 1.19 },
			},
			Colonne = {
				corps = { 0, 0.566, 1.229 },
				detail = { 0.043, 0.9, 1.79 },
				second = { 0, 0.422, 0.829 },
			},
			Poitrine = {
				corps = { 0, -0.053, 1.158 },
				detail = { 0.026, -0.029, 1.915 },
			},
			Cou = {
				corps = { 0, -0.373, 1.212 },
				second = { 0, -0.779, 1.005 },
			},
			Tete = {
				corps = { 0, -0.84, 1.388 },
				detail = { 0, -1.099, 1.501 },
				ivoire = { 0, -0.449, 1.875 },
				second = { 0, -1.124, 1.351 },
				sombre = { 0, -1.293, 1.325 },
			},
			Machoire = {
				second = { 0.003, -1.048, 1.225 },
			},
			Queue1 = {
				corps = { 0, 1.372, 1.305 },
			},
			EpauleAvG = {
				corps = { 0.39, -0.241, 0.849 },
			},
			CoudeAvG = {
				corps = { 0.382, -0.258, 0.395 },
			},
			PatteAvG = {
				corps = { 0.387, -0.232, 0.129 },
				ivoire = { 0.388, -0.464, 0.062 },
				sombre = { 0.388, -0.316, 0.132 },
			},
			HancheArG = {
				corps = { 0.378, 1.072, 0.857 },
			},
			GenouArG = {
				corps = { 0.382, 1.102, 0.383 },
			},
			PatteArG = {
				corps = { 0.388, 1.016, 0.129 },
				ivoire = { 0.388, 0.782, 0.062 },
				sombre = { 0.388, 0.921, 0.142 },
			},
			EpauleAvD = {
				corps = { -0.39, -0.241, 0.849 },
			},
			CoudeAvD = {
				corps = { -0.382, -0.258, 0.395 },
			},
			PatteAvD = {
				corps = { -0.387, -0.232, 0.129 },
				ivoire = { -0.388, -0.464, 0.062 },
				sombre = { -0.388, -0.316, 0.132 },
			},
			HancheArD = {
				corps = { -0.378, 1.072, 0.857 },
			},
			GenouArD = {
				corps = { -0.382, 1.102, 0.383 },
			},
			PatteArD = {
				corps = { -0.388, 1.016, 0.129 },
				ivoire = { -0.388, 0.782, 0.062 },
				sombre = { -0.388, 0.921, 0.142 },
			},
		},
	},
	panthere_des_chenes = {
		hauteur = 2.4,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.457, 0.91 },
			Colonne = { 0, 0.196, 0.99 },
			Poitrine = { 0, -0.246, 1 },
			Cou = { 0, -0.689, 1.031 },
			Tete = { 0, -0.88, 1.121 },
			Machoire = { 0, -1.231, 1.081 },
			Queue1 = { 0, 0.678, 1.01 },
			Queue2 = { 0.101, 1.161, 0.809 },
			EpauleAvG = { 0.281, -0.608, 0.87 },
			CoudeAvG = { 0.332, -0.628, 0.442 },
			PatteAvG = { 0.332, -0.648, 0.106 },
			HancheArG = { 0.281, 0.457, 0.87 },
			GenouArG = { 0.332, 0.558, 0.442 },
			PatteArG = { 0.332, 0.417, 0.106 },
			EpauleAvD = { -0.281, -0.608, 0.87 },
			CoudeAvD = { -0.332, -0.628, 0.442 },
			PatteAvD = { -0.332, -0.648, 0.106 },
			HancheArD = { -0.281, 0.457, 0.87 },
			GenouArD = { -0.332, 0.558, 0.442 },
			PatteArD = { -0.332, 0.417, 0.106 },
		},
		parties = {
			Bassin = {
				corps = { 0, 0.396, 1.016 },
			},
			Colonne = {
				corps = { 0, 0.081, 1.049 },
				second = { 0, -0.042, 0.707 },
			},
			Poitrine = {
				corps = { 0, -0.448, 0.988 },
			},
			Cou = {
				corps = { 0, -0.721, 1.035 },
				second = { 0, -1.068, 0.858 },
			},
			Tete = {
				corps = { 0, -1.094, 1.332 },
				ivoire = { 0, -1.342, 1.282 },
				second = { 0, -1.162, 1.698 },
				sombre = { 0, -1.508, 1.18 },
			},
			Machoire = {
				second = { 0.002, -1.298, 1.033 },
			},
			Queue1 = {
				second = { 0.035, 0.841, 0.939 },
			},
			Queue2 = {
				second = { 0.172, 1.314, 1.07 },
			},
			EpauleAvG = {
				corps = { 0.333, -0.609, 0.724 },
			},
			CoudeAvG = {
				corps = { 0.335, -0.626, 0.358 },
			},
			PatteAvG = {
				corps = { 0.335, -0.606, 0.096 },
				ivoire = { 0.332, -0.8, 0.052 },
				sombre = { 0.332, -0.659, 0.121 },
			},
			HancheArG = {
				corps = { 0.322, 0.51, 0.732 },
			},
			GenouArG = {
				corps = { 0.335, 0.529, 0.345 },
			},
			PatteArG = {
				corps = { 0.331, 0.471, 0.093 },
				ivoire = { 0.332, 0.266, 0.052 },
				sombre = { 0.332, 0.419, 0.119 },
			},
			EpauleAvD = {
				corps = { -0.333, -0.609, 0.724 },
			},
			CoudeAvD = {
				corps = { -0.335, -0.626, 0.358 },
			},
			PatteAvD = {
				corps = { -0.335, -0.606, 0.096 },
				ivoire = { -0.332, -0.8, 0.052 },
				sombre = { -0.332, -0.659, 0.121 },
			},
			HancheArD = {
				corps = { -0.322, 0.51, 0.732 },
			},
			GenouArD = {
				corps = { -0.335, 0.529, 0.345 },
			},
			PatteArD = {
				corps = { -0.331, 0.471, 0.093 },
				ivoire = { -0.332, 0.266, 0.052 },
				sombre = { -0.332, 0.419, 0.119 },
			},
		},
	},
	yack_moussu = {
		hauteur = 3.5,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 1.709, 1.811 },
			Colonne = { 0, 1.19, 1.971 },
			Poitrine = { 0, 0.311, 1.991 },
			Cou = { 0, -0.569, 2.051 },
			Tete = { 0, -0.948, 2.231 },
			Machoire = { 0, -1.647, 2.151 },
			Queue1 = { 0, 2.149, 2.011 },
			Queue2 = { 0, 2.348, 2.231 },
			EpauleAvG = { 0.559, -0.409, 1.731 },
			CoudeAvG = { 0.659, -0.449, 0.88 },
			PatteAvG = { 0.659, -0.489, 0.213 },
			HancheArG = { 0.559, 1.709, 1.731 },
			GenouArG = { 0.659, 1.909, 0.88 },
			PatteArG = { 0.659, 1.629, 0.213 },
			EpauleAvD = { -0.559, -0.409, 1.731 },
			CoudeAvD = { -0.659, -0.449, 0.88 },
			PatteAvD = { -0.659, -0.489, 0.213 },
			HancheArD = { -0.559, 1.709, 1.731 },
			GenouArD = { -0.659, 1.909, 0.88 },
			PatteArD = { -0.659, 1.629, 0.213 },
		},
		parties = {
			Bassin = {
				corps = { 0, 1.589, 2.022 },
			},
			Colonne = {
				corps = { 0, 0.962, 2.088 },
				detail = { -0.007, 1.293, 2.92 },
				second = { 0, 0.717, 1.409 },
			},
			Poitrine = {
				corps = { 0, -0.09, 1.967 },
				detail = { -0.009, 0.101, 3.015 },
			},
			Cou = {
				corps = { 0, -0.633, 2.06 },
				second = { 0, -1.323, 1.708 },
			},
			Tete = {
				corps = { 0, -1.426, 2.358 },
				detail = { 0, -1.867, 2.551 },
				ivoire = { 0, -1.757, 1.931 },
				second = { 0, -1.91, 2.295 },
				sombre = { 0, -2.197, 2.251 },
			},
			Machoire = {
				ivoire = { 0, -1.757, 2.071 },
				second = { 0.005, -1.78, 2.081 },
				sombre = { -0.005, -1.951, 1.682 },
			},
			Queue1 = {
				corps = { 0, 2.331, 2.218 },
			},
			EpauleAvG = {
				corps = { 0.662, -0.41, 1.442 },
			},
			CoudeAvG = {
				corps = { 0.649, -0.438, 0.672 },
			},
			PatteAvG = {
				corps = { 0.657, -0.395, 0.219 },
				ivoire = { 0.659, -0.789, 0.105 },
				sombre = { 0.659, -0.536, 0.224 },
			},
			HancheArG = {
				corps = { 0.643, 1.82, 1.457 },
			},
			GenouArG = {
				corps = { 0.649, 1.872, 0.65 },
			},
			PatteArG = {
				corps = { 0.659, 1.726, 0.22 },
				ivoire = { 0.659, 1.329, 0.105 },
				sombre = { 0.659, 1.564, 0.242 },
			},
			EpauleAvD = {
				corps = { -0.662, -0.41, 1.442 },
			},
			CoudeAvD = {
				corps = { -0.649, -0.438, 0.672 },
			},
			PatteAvD = {
				corps = { -0.657, -0.395, 0.219 },
				ivoire = { -0.659, -0.789, 0.105 },
				sombre = { -0.659, -0.536, 0.224 },
			},
			HancheArD = {
				corps = { -0.643, 1.82, 1.457 },
			},
			GenouArD = {
				corps = { -0.649, 1.872, 0.65 },
			},
			PatteArD = {
				corps = { -0.659, 1.726, 0.22 },
				ivoire = { -0.659, 1.329, 0.105 },
				sombre = { -0.659, 1.564, 0.242 },
			},
		},
	},
	antilope_des_chenes = {
		hauteur = 3.1,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 1.573, 1.668 },
			Colonne = { 0, 1.095, 1.815 },
			Poitrine = { 0, 0.286, 1.833 },
			Cou = { 0, -0.523, 1.888 },
			Tete = { 0, -0.873, 2.054 },
			Machoire = { 0, -1.517, 1.98 },
			Queue1 = { 0, 1.978, 1.852 },
			Queue2 = { 0, 2.162, 2.054 },
			EpauleAvG = { 0.515, -0.376, 1.594 },
			CoudeAvG = { 0.607, -0.413, 0.81 },
			PatteAvG = { 0.607, -0.45, 0.196 },
			HancheArG = { 0.515, 1.573, 1.594 },
			GenouArG = { 0.607, 1.757, 0.81 },
			PatteArG = { 0.607, 1.5, 0.196 },
			EpauleAvD = { -0.515, -0.376, 1.594 },
			CoudeAvD = { -0.607, -0.413, 0.81 },
			PatteAvD = { -0.607, -0.45, 0.196 },
			HancheArD = { -0.515, 1.573, 1.594 },
			GenouArD = { -0.607, 1.757, 0.81 },
			PatteArD = { -0.607, 1.5, 0.196 },
		},
		parties = {
			Bassin = {
				corps = { 0, 1.463, 1.861 },
			},
			Colonne = {
				corps = { 0, 0.886, 1.922 },
				second = { 0, 0.66, 1.297 },
			},
			Poitrine = {
				corps = { 0, -0.083, 1.811 },
			},
			Cou = {
				corps = { 0, -0.583, 1.896 },
				second = { 0, -1.218, 1.572 },
			},
			Tete = {
				corps = { 0, -1.266, 2.441 },
				ivoire = { 0, -1.645, 2.08 },
				second = { 0, -1.558, 2.463 },
				sombre = { 0, -2.023, 2.162 },
			},
			Machoire = {
				ivoire = { 0, -1.618, 1.907 },
				second = { 0.004, -1.639, 1.894 },
			},
			Queue1 = {
				corps = { 0, 2.146, 2.042 },
			},
			EpauleAvG = {
				corps = { 0.61, -0.377, 1.327 },
			},
			CoudeAvG = {
				corps = { 0.598, -0.404, 0.618 },
			},
			PatteAvG = {
				corps = { 0.605, -0.364, 0.201 },
				ivoire = { 0.607, -0.726, 0.097 },
				sombre = { 0.607, -0.494, 0.206 },
			},
			HancheArG = {
				corps = { 0.592, 1.676, 1.341 },
			},
			GenouArG = {
				corps = { 0.597, 1.723, 0.599 },
			},
			PatteArG = {
				corps = { 0.607, 1.589, 0.202 },
				ivoire = { 0.607, 1.223, 0.097 },
				sombre = { 0.607, 1.44, 0.222 },
			},
			EpauleAvD = {
				corps = { -0.61, -0.377, 1.327 },
			},
			CoudeAvD = {
				corps = { -0.598, -0.404, 0.618 },
			},
			PatteAvD = {
				corps = { -0.605, -0.364, 0.201 },
				ivoire = { -0.607, -0.726, 0.097 },
				sombre = { -0.607, -0.494, 0.206 },
			},
			HancheArD = {
				corps = { -0.592, 1.676, 1.341 },
			},
			GenouArD = {
				corps = { -0.597, 1.723, 0.599 },
			},
			PatteArD = {
				corps = { -0.607, 1.589, 0.202 },
				ivoire = { -0.607, 1.223, 0.097 },
				sombre = { -0.607, 1.44, 0.222 },
			},
		},
	},
	chacal_des_fougeres = {
		hauteur = 3.3,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.933, 1.571 },
			Colonne = { 0, 0.482, 1.709 },
			Poitrine = { 0, -0.28, 1.727 },
			Cou = { 0, -1.042, 1.779 },
			Tete = { 0, -1.371, 1.935 },
			Machoire = { 0, -1.978, 1.865 },
			Queue1 = { 0, 1.314, 1.744 },
			Queue2 = { 0, 1.903, 2.004 },
			EpauleAvG = { 0.485, -0.904, 1.501 },
			CoudeAvG = { 0.572, -0.938, 0.763 },
			PatteAvG = { 0.572, -0.973, 0.185 },
			HancheArG = { 0.485, 0.933, 1.501 },
			GenouArG = { 0.572, 1.106, 0.763 },
			PatteArG = { 0.572, 0.864, 0.185 },
			EpauleAvD = { -0.485, -0.904, 1.501 },
			CoudeAvD = { -0.572, -0.938, 0.763 },
			PatteAvD = { -0.572, -0.973, 0.185 },
			HancheArD = { -0.485, 0.933, 1.501 },
			GenouArD = { -0.572, 1.106, 0.763 },
			PatteArD = { -0.572, 0.864, 0.185 },
		},
		parties = {
			Bassin = {
				corps = { 0, 0.829, 1.753 },
			},
			Colonne = {
				corps = { 0, 0.285, 1.811 },
				second = { 0, 0.073, 1.222 },
			},
			Poitrine = {
				corps = { 0, -0.627, 1.706 },
			},
			Cou = {
				corps = { 0, -1.098, 1.786 },
				second = { 0, -1.697, 1.481 },
			},
			Tete = {
				corps = { 0, -1.741, 2.478 },
				ivoire = { 0, -2.098, 1.959 },
				second = { 0, -2.016, 2.51 },
				sombre = { 0, -2.454, 2.036 },
			},
			Machoire = {
				ivoire = { 0, -2.073, 1.796 },
				second = { 0.004, -2.093, 1.784 },
			},
			Queue1 = {
				corps = { 0, 1.823, 2.036 },
			},
			Queue2 = {
				corps = { 0, 2.368, 2.233 },
				second = { 0, 2.665, 2.387 },
			},
			EpauleAvG = {
				corps = { 0.574, -0.905, 1.25 },
			},
			CoudeAvG = {
				corps = { 0.563, -0.929, 0.582 },
			},
			PatteAvG = {
				corps = { 0.57, -0.892, 0.19 },
				ivoire = { 0.572, -1.233, 0.091 },
				sombre = { 0.572, -1.014, 0.194 },
			},
			HancheArG = {
				corps = { 0.557, 1.029, 1.263 },
			},
			GenouArG = {
				corps = { 0.563, 1.074, 0.564 },
			},
			PatteArG = {
				corps = { 0.572, 0.948, 0.191 },
				ivoire = { 0.572, 0.603, 0.091 },
				sombre = { 0.572, 0.807, 0.209 },
			},
			EpauleAvD = {
				corps = { -0.574, -0.905, 1.25 },
			},
			CoudeAvD = {
				corps = { -0.563, -0.929, 0.582 },
			},
			PatteAvD = {
				corps = { -0.57, -0.892, 0.19 },
				ivoire = { -0.572, -1.233, 0.091 },
				sombre = { -0.572, -1.014, 0.194 },
			},
			HancheArD = {
				corps = { -0.557, 1.029, 1.263 },
			},
			GenouArD = {
				corps = { -0.563, 1.074, 0.564 },
			},
			PatteArD = {
				corps = { -0.572, 0.948, 0.191 },
				ivoire = { -0.572, 0.603, 0.091 },
				sombre = { -0.572, 0.807, 0.209 },
			},
		},
	},
	taureau_des_racines = {
		hauteur = 2.3,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.311, 1.317 },
			Colonne = { 0, -0.291, 1.502 },
			Poitrine = { 0, -1.309, 1.525 },
			Cou = { 0, -2.326, 1.595 },
			Tete = { 0, -2.766, 1.386 },
			Machoire = { 0, -3.575, 1.294 },
			Queue1 = { 0, 0.82, 1.548 },
			Queue2 = { 0.463, 2.3, 0.947 },
			EpauleAvG = { 0.648, -2.141, 1.41 },
			CoudeAvG = { 1.527, -2.28, 1.132 },
			PatteAvG = { 1.619, -2.511, 0.184 },
			HancheArG = { 0.648, 0.311, 1.41 },
			GenouArG = { 1.527, 0.172, 1.132 },
			PatteArG = { 1.619, -0.059, 0.184 },
			EpauleAvD = { -0.648, -2.141, 1.41 },
			CoudeAvD = { -1.527, -2.28, 1.132 },
			PatteAvD = { -1.619, -2.511, 0.184 },
			HancheArD = { -0.648, 0.311, 1.41 },
			GenouArD = { -1.527, 0.172, 1.132 },
			PatteArD = { -1.619, -0.059, 0.184 },
		},
		parties = {
			Bassin = {
				corps = { 0, 0.198, 1.53 },
			},
			Colonne = {
				corps = { 0, -0.45, 1.617 },
				second = { 0, -0.799, 0.968 },
			},
			Poitrine = {
				corps = { 0, -1.623, 1.514 },
			},
			Cou = {
				corps = { 0, -2.26, 1.546 },
				second = { 0, -3.2, 1.197 },
			},
			Tete = {
				corps = { 0, -3.32, 1.533 },
				ivoire = { 0, -3.736, 1.419 },
				second = { 0, -3.88, 1.461 },
				sombre = { 0, -4.212, 1.522 },
			},
			Machoire = {
				ivoire = { 0.003, -4.089, 1.471 },
				second = { 0.006, -3.729, 1.213 },
			},
			Queue1 = {
				corps = { 0.192, 1.388, 1.293 },
			},
			Queue2 = {
				corps = { 0.18, 2.872, 1.074 },
				detail = { 0.269, 4.366, 1.77 },
			},
			EpauleAvG = {
				corps = { 1.073, -2.197, 1.277 },
			},
			CoudeAvG = {
				corps = { 1.51, -2.304, 0.927 },
			},
			PatteAvG = {
				ivoire = { 1.619, -2.79, 0.082 },
				sombre = { 1.617, -2.461, 0.263 },
			},
			HancheArG = {
				corps = { 1.106, 0.319, 1.294 },
			},
			GenouArG = {
				corps = { 1.495, 0.159, 0.927 },
			},
			PatteArG = {
				ivoire = { 1.619, -0.338, 0.082 },
				sombre = { 1.617, -0.009, 0.262 },
			},
			EpauleAvD = {
				corps = { -1.073, -2.197, 1.277 },
			},
			CoudeAvD = {
				corps = { -1.51, -2.304, 0.927 },
			},
			PatteAvD = {
				ivoire = { -1.619, -2.79, 0.082 },
				sombre = { -1.617, -2.461, 0.263 },
			},
			HancheArD = {
				corps = { -1.106, 0.319, 1.294 },
			},
			GenouArD = {
				corps = { -1.495, 0.159, 0.927 },
			},
			PatteArD = {
				ivoire = { -1.619, -0.338, 0.082 },
				sombre = { -1.617, -0.009, 0.262 },
			},
		},
	},
	pangolin_enchante = {
		hauteur = 2.9,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.554, 1.099 },
			Colonne = { 0, 0.239, 1.197 },
			Poitrine = { 0, -0.296, 1.209 },
			Cou = { 0, -0.83, 1.245 },
			Tete = { 0, -1.061, 1.354 },
			Machoire = { 0, -1.486, 1.306 },
			Queue1 = { 0, 0.822, 1.221 },
			Queue2 = { 0.121, 1.404, 0.978 },
			EpauleAvG = { 0.34, -0.733, 1.051 },
			CoudeAvG = { 0.401, -0.757, 0.534 },
			PatteAvG = { 0.401, -0.781, 0.128 },
			HancheArG = { 0.34, 0.554, 1.051 },
			GenouArG = { 0.401, 0.676, 0.534 },
			PatteArG = { 0.401, 0.506, 0.128 },
			EpauleAvD = { -0.34, -0.733, 1.051 },
			CoudeAvD = { -0.401, -0.757, 0.534 },
			PatteAvD = { -0.401, -0.781, 0.128 },
			HancheArD = { -0.34, 0.554, 1.051 },
			GenouArD = { -0.401, 0.676, 0.534 },
			PatteArD = { -0.401, 0.506, 0.128 },
		},
		parties = {
			Bassin = {
				corps = { 0, 0.481, 1.227 },
			},
			Colonne = {
				corps = { 0, 0.1, 1.268 },
				second = { 0, -0.049, 0.855 },
			},
			Poitrine = {
				corps = { 0, -0.539, 1.194 },
			},
			Cou = {
				corps = { 0, -0.869, 1.251 },
				second = { 0, -1.289, 1.036 },
			},
			Tete = {
				corps = { 0, -1.351, 1.432 },
				ivoire = { 0, -1.619, 1.549 },
				second = { 0, -1.402, 2.052 },
				sombre = { 0, -1.82, 1.426 },
			},
			Machoire = {
				ivoire = { 0.001, -1.88, 1.399 },
				second = { 0.003, -1.567, 1.264 },
			},
			Queue1 = {
				second = { 0.042, 1.018, 1.135 },
			},
			Queue2 = {
				second = { 0.207, 1.59, 1.292 },
			},
			EpauleAvG = {
				corps = { 0.402, -0.734, 0.875 },
			},
			CoudeAvG = {
				corps = { 0.405, -0.754, 0.432 },
			},
			PatteAvG = {
				corps = { 0.405, -0.73, 0.116 },
				ivoire = { 0.401, -0.964, 0.062 },
				sombre = { 0.401, -0.794, 0.147 },
			},
			HancheArG = {
				corps = { 0.389, 0.618, 0.884 },
			},
			GenouArG = {
				corps = { 0.405, 0.641, 0.417 },
			},
			PatteArG = {
				corps = { 0.4, 0.571, 0.113 },
				ivoire = { 0.401, 0.323, 0.062 },
				sombre = { 0.401, 0.509, 0.144 },
			},
			EpauleAvD = {
				corps = { -0.402, -0.734, 0.875 },
			},
			CoudeAvD = {
				corps = { -0.405, -0.754, 0.432 },
			},
			PatteAvD = {
				corps = { -0.405, -0.73, 0.116 },
				ivoire = { -0.401, -0.964, 0.062 },
				sombre = { -0.401, -0.794, 0.147 },
			},
			HancheArD = {
				corps = { -0.389, 0.618, 0.884 },
			},
			GenouArD = {
				corps = { -0.405, 0.641, 0.417 },
			},
			PatteArD = {
				corps = { -0.4, 0.571, 0.113 },
				ivoire = { -0.401, 0.323, 0.062 },
				sombre = { -0.401, 0.509, 0.144 },
			},
		},
	},
	cerf_blanc_des_brumes = {
		hauteur = 10.1,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 2.409, 3.117 },
			Colonne = { 0, 1.725, 3.328 },
			Poitrine = { 0, 0.567, 3.354 },
			Cou = { 0, -0.591, 3.643 },
			Tete = { 0, -1.538, 5.117 },
			Machoire = { 0, -2.327, 5.038 },
			Queue1 = { 0, 2.987, 3.38 },
			Queue2 = { 0, 3.251, 3.67 },
			EpauleAvG = { 0.737, -0.38, 3.012 },
			CoudeAvG = { 0.868, -0.433, 1.486 },
			PatteAvG = { 0.868, -0.486, 0.276 },
			HancheArG = { 0.737, 2.409, 3.012 },
			GenouArG = { 0.868, 2.672, 1.486 },
			PatteArG = { 0.868, 2.303, 0.276 },
			EpauleAvD = { -0.737, -0.38, 3.012 },
			CoudeAvD = { -0.868, -0.433, 1.486 },
			PatteAvD = { -0.868, -0.486, 0.276 },
			HancheArD = { -0.737, 2.409, 3.012 },
			GenouArD = { -0.868, 2.672, 1.486 },
			PatteArD = { -0.868, 2.303, 0.276 },
		},
		parties = {
			Bassin = {
				corps = { 0, 2.25, 3.394 },
			},
			Colonne = {
				corps = { 0, 1.425, 3.481 },
				detail = { 0, 1.435, 3.512 },
				second = { 0, 1.1, 3.784 },
			},
			Poitrine = {
				corps = { 0, 0.014, 3.323 },
				detail = { 0, 0.251, 3.38 },
				second = { 0.004, 0.372, 5.103 },
			},
			Cou = {
				corps = { 0, -0.762, 3.876 },
				second = { 0, -0.698, 4.679 },
			},
			Tete = {
				corps = { 0, -2.053, 5.322 },
				detail = { 0, -2.122, 7.765 },
				["or"] = { 0, -1.556, 7.76 },
				second = { 0, -2.143, 5.635 },
				sombre = { 0, -3.051, 5.17 },
			},
			Machoire = {
				second = { 0.011, -2.467, 4.917 },
			},
			Queue1 = {
				corps = { 0, 3.228, 3.652 },
			},
			EpauleAvG = {
				corps = { 0.882, -0.382, 2.484 },
			},
			CoudeAvG = {
				corps = { 0.879, -0.423, 1.206 },
			},
			PatteAvG = {
				corps = { 0.846, -0.372, 0.274 },
				ivoire = { 0.868, -0.881, 0.133 },
				sombre = { 0.868, -0.513, 0.376 },
			},
			HancheArG = {
				corps = { 0.867, 2.546, 2.497 },
			},
			GenouArG = {
				corps = { 0.879, 2.605, 1.182 },
			},
			PatteArG = {
				corps = { 0.856, 2.435, 0.251 },
				ivoire = { 0.868, 1.908, 0.133 },
				sombre = { 0.868, 2.31, 0.352 },
			},
			EpauleAvD = {
				corps = { -0.882, -0.382, 2.484 },
			},
			CoudeAvD = {
				corps = { -0.879, -0.423, 1.206 },
			},
			PatteAvD = {
				corps = { -0.846, -0.372, 0.274 },
				ivoire = { -0.868, -0.881, 0.133 },
				sombre = { -0.868, -0.513, 0.376 },
			},
			HancheArD = {
				corps = { -0.867, 2.546, 2.497 },
			},
			GenouArD = {
				corps = { -0.879, 2.605, 1.182 },
			},
			PatteArD = {
				corps = { -0.856, 2.435, 0.251 },
				ivoire = { -0.868, 1.908, 0.133 },
				sombre = { -0.868, 2.31, 0.352 },
			},
		},
	},
	lemur_des_marecages = {
		hauteur = 2.1,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.489, 0.973 },
			Colonne = { 0, 0.209, 1.059 },
			Poitrine = { 0, -0.264, 1.069 },
			Cou = { 0, -0.736, 1.102 },
			Tete = { 0, -0.94, 1.198 },
			Machoire = { 0, -1.316, 1.155 },
			Queue1 = { 0, 0.725, 1.08 },
			Queue2 = { 0.107, 1.241, 0.865 },
			EpauleAvG = { 0.301, -0.65, 0.93 },
			CoudeAvG = { 0.355, -0.672, 0.472 },
			PatteAvG = { 0.355, -0.693, 0.113 },
			HancheArG = { 0.301, 0.489, 0.93 },
			GenouArG = { 0.355, 0.596, 0.472 },
			PatteArG = { 0.355, 0.446, 0.113 },
			EpauleAvD = { -0.301, -0.65, 0.93 },
			CoudeAvD = { -0.355, -0.672, 0.472 },
			PatteAvD = { -0.355, -0.693, 0.113 },
			HancheArD = { -0.301, 0.489, 0.93 },
			GenouArD = { -0.355, 0.596, 0.472 },
			PatteArD = { -0.355, 0.446, 0.113 },
		},
		parties = {
			Bassin = {
				corps = { 0, 0.424, 1.086 },
			},
			Colonne = {
				corps = { 0, 0.087, 1.121 },
				detail = { 0.039, 0.392, 1.634 },
				second = { 0, -0.045, 0.756 },
			},
			Poitrine = {
				corps = { 0, -0.479, 1.056 },
				detail = { 0.024, -0.457, 1.749 },
			},
			Cou = {
				corps = { 0, -0.771, 1.106 },
				second = { 0, -1.142, 0.917 },
			},
			Tete = {
				corps = { 0, -1.17, 1.535 },
				detail = { 0, -1.435, 1.37 },
				second = { 0, -1.34, 1.555 },
				sombre = { 0, -1.612, 1.209 },
			},
			Machoire = {
				second = { 0.003, -1.388, 1.105 },
			},
			Queue1 = {
				second = { 0.038, 0.899, 1.004 },
			},
			Queue2 = {
				second = { 0.183, 1.405, 1.143 },
			},
			EpauleAvG = {
				corps = { 0.356, -0.652, 0.774 },
			},
			CoudeAvG = {
				corps = { 0.359, -0.669, 0.383 },
			},
			PatteAvG = {
				corps = { 0.358, -0.648, 0.102 },
				ivoire = { 0.354, -0.855, 0.055 },
				sombre = { 0.355, -0.704, 0.13 },
			},
			HancheArG = {
				corps = { 0.344, 0.545, 0.782 },
			},
			GenouArG = {
				corps = { 0.359, 0.565, 0.369 },
			},
			PatteArG = {
				corps = { 0.354, 0.503, 0.1 },
				ivoire = { 0.354, 0.284, 0.055 },
				sombre = { 0.355, 0.448, 0.127 },
			},
			EpauleAvD = {
				corps = { -0.356, -0.652, 0.774 },
			},
			CoudeAvD = {
				corps = { -0.359, -0.669, 0.383 },
			},
			PatteAvD = {
				corps = { -0.358, -0.648, 0.102 },
				ivoire = { -0.355, -0.855, 0.055 },
				sombre = { -0.355, -0.704, 0.13 },
			},
			HancheArD = {
				corps = { -0.344, 0.545, 0.782 },
			},
			GenouArD = {
				corps = { -0.359, 0.565, 0.369 },
			},
			PatteArD = {
				corps = { -0.354, 0.503, 0.1 },
				ivoire = { -0.355, 0.284, 0.055 },
				sombre = { -0.355, 0.448, 0.127 },
			},
		},
	},
	antilope_des_tourbieres = {
		hauteur = 3.3,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 1.443, 1.53 },
			Colonne = { 0, 1.005, 1.665 },
			Poitrine = { 0, 0.262, 1.682 },
			Cou = { 0, -0.48, 1.732 },
			Tete = { 0, -0.801, 1.884 },
			Machoire = { 0, -1.391, 1.817 },
			Queue1 = { 0, 1.815, 1.699 },
			Queue2 = { 0, 1.983, 1.884 },
			EpauleAvG = { 0.472, -0.345, 1.462 },
			CoudeAvG = { 0.557, -0.379, 0.743 },
			PatteAvG = { 0.557, -0.413, 0.18 },
			HancheArG = { 0.472, 1.443, 1.462 },
			GenouArG = { 0.557, 1.612, 0.743 },
			PatteArG = { 0.557, 1.376, 0.18 },
			EpauleAvD = { -0.472, -0.345, 1.462 },
			CoudeAvD = { -0.557, -0.379, 0.743 },
			PatteAvD = { -0.557, -0.413, 0.18 },
			HancheArD = { -0.472, 1.443, 1.462 },
			GenouArD = { -0.557, 1.612, 0.743 },
			PatteArD = { -0.557, 1.376, 0.18 },
		},
		parties = {
			Bassin = {
				corps = { 0, 1.342, 1.708 },
			},
			Colonne = {
				corps = { 0, 0.812, 1.763 },
				detail = { 0.062, 1.292, 2.568 },
				second = { 0, 0.606, 1.19 },
			},
			Poitrine = {
				corps = { 0, -0.076, 1.661 },
				detail = { 0.038, -0.041, 2.748 },
			},
			Cou = {
				corps = { 0, -0.535, 1.74 },
				second = { 0, -1.117, 1.442 },
			},
			Tete = {
				corps = { 0, -1.205, 1.991 },
				detail = { 0, -1.577, 2.154 },
				ivoire = { 0, -0.644, 2.69 },
				second = { 0, -1.613, 1.939 },
				sombre = { 0, -1.855, 1.901 },
			},
			Machoire = {
				second = { 0.004, -1.504, 1.758 },
			},
			Queue1 = {
				corps = { 0, 1.969, 1.873 },
			},
			EpauleAvG = {
				corps = { 0.559, -0.346, 1.218 },
			},
			CoudeAvG = {
				corps = { 0.548, -0.37, 0.567 },
			},
			PatteAvG = {
				corps = { 0.555, -0.334, 0.185 },
				ivoire = { 0.557, -0.666, 0.089 },
				sombre = { 0.557, -0.453, 0.189 },
			},
			HancheArG = {
				corps = { 0.543, 1.537, 1.23 },
			},
			GenouArG = {
				corps = { 0.548, 1.581, 0.549 },
			},
			PatteArG = {
				corps = { 0.557, 1.458, 0.186 },
				ivoire = { 0.557, 1.122, 0.089 },
				sombre = { 0.557, 1.321, 0.204 },
			},
			EpauleAvD = {
				corps = { -0.559, -0.346, 1.218 },
			},
			CoudeAvD = {
				corps = { -0.548, -0.37, 0.567 },
			},
			PatteAvD = {
				corps = { -0.555, -0.334, 0.185 },
				ivoire = { -0.557, -0.666, 0.089 },
				sombre = { -0.557, -0.453, 0.189 },
			},
			HancheArD = {
				corps = { -0.543, 1.537, 1.23 },
			},
			GenouArD = {
				corps = { -0.548, 1.581, 0.549 },
			},
			PatteArD = {
				corps = { -0.557, 1.458, 0.186 },
				ivoire = { -0.557, 1.122, 0.089 },
				sombre = { -0.557, 1.321, 0.204 },
			},
		},
	},
	chevre_egaree = {
		hauteur = 2.5,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 1.123, 1.19 },
			Colonne = { 0, 0.782, 1.295 },
			Poitrine = { 0, 0.204, 1.308 },
			Cou = { 0, -0.373, 1.348 },
			Tete = { 0, -0.623, 1.466 },
			Machoire = { 0, -1.082, 1.413 },
			Queue1 = { 0, 1.412, 1.321 },
			Queue2 = { 0, 1.543, 1.466 },
			EpauleAvG = { 0.368, -0.268, 1.137 },
			CoudeAvG = { 0.433, -0.295, 0.578 },
			PatteAvG = { 0.433, -0.321, 0.14 },
			HancheArG = { 0.368, 1.123, 1.137 },
			GenouArG = { 0.433, 1.254, 0.578 },
			PatteArG = { 0.433, 1.07, 0.14 },
			EpauleAvD = { -0.368, -0.268, 1.137 },
			CoudeAvD = { -0.433, -0.295, 0.578 },
			PatteAvD = { -0.433, -0.321, 0.14 },
			HancheArD = { -0.368, 1.123, 1.137 },
			GenouArD = { -0.433, 1.254, 0.578 },
			PatteArD = { -0.433, 1.07, 0.14 },
		},
		parties = {
			Bassin = {
				corps = { 0, 1.044, 1.328 },
			},
			Colonne = {
				corps = { 0, 0.632, 1.372 },
				detail = { 0, 0.637, 1.387 },
				second = { 0, 0.471, 0.926 },
			},
			Poitrine = {
				corps = { 0, -0.059, 1.292 },
				detail = { 0, 0.047, 1.321 },
			},
			Cou = {
				corps = { 0, -0.416, 1.353 },
				second = { 0, -0.869, 1.122 },
			},
			Tete = {
				corps = { 0, -0.903, 1.877 },
				detail = { 0, -1.227, 1.676 },
				second = { 0, -1.112, 1.901 },
				sombre = { 0, -1.443, 1.479 },
			},
			Machoire = {
				second = { 0.003, -1.169, 1.351 },
			},
			Queue1 = {
				corps = { 0, 1.532, 1.457 },
			},
			EpauleAvG = {
				corps = { 0.435, -0.269, 0.947 },
			},
			CoudeAvG = {
				corps = { 0.427, -0.288, 0.441 },
			},
			PatteAvG = {
				corps = { 0.432, -0.259, 0.144 },
				ivoire = { 0.433, -0.518, 0.069 },
				sombre = { 0.433, -0.352, 0.147 },
			},
			HancheArG = {
				corps = { 0.422, 1.196, 0.957 },
			},
			GenouArG = {
				corps = { 0.426, 1.23, 0.427 },
			},
			PatteArG = {
				corps = { 0.433, 1.134, 0.144 },
				ivoire = { 0.433, 0.873, 0.069 },
				sombre = { 0.433, 1.028, 0.159 },
			},
			EpauleAvD = {
				corps = { -0.435, -0.269, 0.947 },
			},
			CoudeAvD = {
				corps = { -0.427, -0.288, 0.441 },
			},
			PatteAvD = {
				corps = { -0.432, -0.259, 0.144 },
				ivoire = { -0.433, -0.518, 0.069 },
				sombre = { -0.433, -0.352, 0.147 },
			},
			HancheArD = {
				corps = { -0.422, 1.196, 0.957 },
			},
			GenouArD = {
				corps = { -0.426, 1.23, 0.427 },
			},
			PatteArD = {
				corps = { -0.433, 1.134, 0.144 },
				ivoire = { -0.433, 0.873, 0.069 },
				sombre = { -0.433, 1.028, 0.159 },
			},
		},
	},
	renard_luisant = {
		hauteur = 2.1,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.752, 0.797 },
			Colonne = { 0, 0.523, 0.867 },
			Poitrine = { 0, 0.137, 0.876 },
			Cou = { 0, -0.25, 0.902 },
			Tete = { 0, -0.417, 0.981 },
			Machoire = { 0, -0.725, 0.946 },
			Queue1 = { 0, 0.945, 0.885 },
			Queue2 = { 0, 1.033, 0.981 },
			EpauleAvG = { 0.246, -0.18, 0.762 },
			CoudeAvG = { 0.29, -0.197, 0.387 },
			PatteAvG = { 0.29, -0.215, 0.094 },
			HancheArG = { 0.246, 0.752, 0.762 },
			GenouArG = { 0.29, 0.84, 0.387 },
			PatteArG = { 0.29, 0.717, 0.094 },
			EpauleAvD = { -0.246, -0.18, 0.762 },
			CoudeAvD = { -0.29, -0.197, 0.387 },
			PatteAvD = { -0.29, -0.215, 0.094 },
			HancheArD = { -0.246, 0.752, 0.762 },
			GenouArD = { -0.29, 0.84, 0.387 },
			PatteArD = { -0.29, 0.717, 0.094 },
		},
		parties = {
			Bassin = {
				corps = { 0, 0.699, 0.889 },
			},
			Colonne = {
				corps = { 0, 0.423, 0.918 },
				second = { 0, 0.316, 0.986 },
			},
			Poitrine = {
				corps = { 0, -0.04, 0.865 },
				second = { 0, 0.046, 1.273 },
			},
			Cou = {
				corps = { 0, -0.279, 0.906 },
				second = { 0, -0.345, 1.065 },
			},
			Tete = {
				corps = { 0, -0.627, 1.037 },
				ivoire = { 0, -0.821, 1.122 },
				second = { 0, -0.663, 1.486 },
				sombre = { 0, -0.966, 1.033 },
			},
			Machoire = {
				second = { 0.002, -0.783, 0.916 },
			},
			Queue1 = {
				corps = { 0, 1.026, 0.976 },
			},
			EpauleAvG = {
				corps = { 0.291, -0.18, 0.634 },
			},
			CoudeAvG = {
				corps = { 0.286, -0.193, 0.295 },
			},
			PatteAvG = {
				corps = { 0.289, -0.174, 0.096 },
				ivoire = { 0.29, -0.347, 0.046 },
				sombre = { 0.29, -0.236, 0.098 },
			},
			HancheArG = {
				corps = { 0.283, 0.801, 0.641 },
			},
			GenouArG = {
				corps = { 0.285, 0.823, 0.286 },
			},
			PatteArG = {
				corps = { 0.29, 0.759, 0.097 },
				ivoire = { 0.29, 0.585, 0.046 },
				sombre = { 0.29, 0.688, 0.106 },
			},
			EpauleAvD = {
				corps = { -0.291, -0.18, 0.634 },
			},
			CoudeAvD = {
				corps = { -0.286, -0.193, 0.295 },
			},
			PatteAvD = {
				corps = { -0.289, -0.174, 0.096 },
				ivoire = { -0.29, -0.347, 0.046 },
				sombre = { -0.29, -0.236, 0.098 },
			},
			HancheArD = {
				corps = { -0.283, 0.801, 0.641 },
			},
			GenouArD = {
				corps = { -0.285, 0.823, 0.286 },
			},
			PatteArD = {
				corps = { -0.29, 0.759, 0.097 },
				ivoire = { -0.29, 0.585, 0.046 },
				sombre = { -0.29, 0.688, 0.106 },
			},
		},
	},
	chacal_des_brumes = {
		hauteur = 2.6,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.857, 1.706 },
			Colonne = { 0, 0.367, 1.857 },
			Poitrine = { 0, -0.462, 1.876 },
			Cou = { 0, -1.292, 1.933 },
			Tete = { 0, -1.65, 2.102 },
			Machoire = { 0, -2.309, 2.027 },
			Queue1 = { 0, 1.272, 1.895 },
			Queue2 = { 0.188, 2.176, 1.518 },
			EpauleAvG = { 0.528, -1.141, 1.631 },
			CoudeAvG = { 0.622, -1.178, 0.828 },
			PatteAvG = { 0.622, -1.216, 0.199 },
			HancheArG = { 0.528, 0.857, 1.631 },
			GenouArG = { 0.622, 1.046, 0.828 },
			PatteArG = { 0.622, 0.782, 0.199 },
			EpauleAvD = { -0.528, -1.141, 1.631 },
			CoudeAvD = { -0.622, -1.178, 0.828 },
			PatteAvD = { -0.622, -1.216, 0.199 },
			HancheArD = { -0.528, 0.857, 1.631 },
			GenouArD = { -0.622, 1.046, 0.828 },
			PatteArD = { -0.622, 0.782, 0.199 },
		},
		parties = {
			Bassin = {
				corps = { 0, 0.744, 1.905 },
			},
			Colonne = {
				corps = { 0, 0.152, 1.967 },
				detail = { 0, 0.16, 1.989 },
				second = { 0, -0.079, 1.327 },
			},
			Poitrine = {
				corps = { 0, -0.84, 1.853 },
				detail = { 0, -0.688, 1.895 },
			},
			Cou = {
				corps = { 0, -1.353, 1.941 },
				second = { 0, -2.003, 1.609 },
			},
			Tete = {
				corps = { 0, -2.101, 2.222 },
				detail = { 0, -2.517, 2.404 },
				ivoire = { 0, -2.413, 1.819 },
				second = { 0, -2.557, 2.163 },
				sombre = { 0, -2.828, 2.121 },
			},
			Machoire = {
				ivoire = { 0, -2.413, 1.951 },
				second = { 0.005, -2.435, 1.961 },
			},
			Queue1 = {
				second = { 0.066, 1.576, 1.761 },
			},
			Queue2 = {
				second = { 0.322, 2.464, 2.006 },
			},
			EpauleAvG = {
				corps = { 0.624, -1.143, 1.358 },
			},
			CoudeAvG = {
				corps = { 0.629, -1.173, 0.671 },
			},
			PatteAvG = {
				corps = { 0.628, -1.137, 0.18 },
				ivoire = { 0.622, -1.5, 0.097 },
				sombre = { 0.622, -1.236, 0.228 },
			},
			HancheArG = {
				corps = { 0.604, 0.956, 1.372 },
			},
			GenouArG = {
				corps = { 0.629, 0.991, 0.647 },
			},
			PatteArG = {
				corps = { 0.621, 0.882, 0.175 },
				ivoire = { 0.622, 0.498, 0.097 },
				sombre = { 0.622, 0.786, 0.223 },
			},
			EpauleAvD = {
				corps = { -0.624, -1.143, 1.358 },
			},
			CoudeAvD = {
				corps = { -0.629, -1.173, 0.671 },
			},
			PatteAvD = {
				corps = { -0.628, -1.137, 0.18 },
				ivoire = { -0.622, -1.5, 0.097 },
				sombre = { -0.622, -1.236, 0.228 },
			},
			HancheArD = {
				corps = { -0.604, 0.956, 1.372 },
			},
			GenouArD = {
				corps = { -0.629, 0.991, 0.647 },
			},
			PatteArD = {
				corps = { -0.621, 0.882, 0.175 },
				ivoire = { -0.622, 0.498, 0.097 },
				sombre = { -0.622, 0.786, 0.223 },
			},
		},
	},
	lemur_des_tourbieres = {
		hauteur = 2.4,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 1.05, 1.113 },
			Colonne = { 0, 0.731, 1.211 },
			Poitrine = { 0, 0.191, 1.223 },
			Cou = { 0, -0.349, 1.26 },
			Tete = { 0, -0.582, 1.37 },
			Machoire = { 0, -1.012, 1.321 },
			Queue1 = { 0, 1.32, 1.235 },
			Queue2 = { 0, 1.442, 1.37 },
			EpauleAvG = { 0.344, -0.251, 1.063 },
			CoudeAvG = { 0.405, -0.276, 0.541 },
			PatteAvG = { 0.405, -0.3, 0.131 },
			HancheArG = { 0.344, 1.05, 1.063 },
			GenouArG = { 0.405, 1.172, 0.541 },
			PatteArG = { 0.405, 1.001, 0.131 },
			EpauleAvD = { -0.344, -0.251, 1.063 },
			CoudeAvD = { -0.405, -0.276, 0.541 },
			PatteAvD = { -0.405, -0.3, 0.131 },
			HancheArD = { -0.344, 1.05, 1.063 },
			GenouArD = { -0.405, 1.172, 0.541 },
			PatteArD = { -0.405, 1.001, 0.131 },
		},
		parties = {
			Bassin = {
				corps = { 0, 0.976, 1.242 },
			},
			Colonne = {
				corps = { 0, 0.591, 1.282 },
				detail = { 0.045, 0.94, 1.868 },
				second = { 0, 0.441, 0.865 },
			},
			Poitrine = {
				corps = { 0, -0.055, 1.208 },
				detail = { 0.027, -0.03, 1.999 },
			},
			Cou = {
				corps = { 0, -0.389, 1.265 },
				second = { 0, -0.813, 1.049 },
			},
			Tete = {
				corps = { 0, -0.876, 1.448 },
				detail = { 0, -1.147, 1.567 },
				ivoire = { 0, -1.079, 1.186 },
				second = { 0, -1.173, 1.41 },
				sombre = { 0, -1.349, 1.383 },
			},
			Machoire = {
				ivoire = { 0, -1.079, 1.272 },
				second = { 0.003, -1.093, 1.278 },
			},
			Queue1 = {
				corps = { 0, 1.432, 1.362 },
			},
			EpauleAvG = {
				corps = { 0.407, -0.252, 0.886 },
			},
			CoudeAvG = {
				corps = { 0.399, -0.269, 0.413 },
			},
			PatteAvG = {
				corps = { 0.404, -0.243, 0.134 },
				ivoire = { 0.405, -0.485, 0.064 },
				sombre = { 0.405, -0.329, 0.137 },
			},
			HancheArG = {
				corps = { 0.395, 1.118, 0.895 },
			},
			GenouArG = {
				corps = { 0.399, 1.15, 0.399 },
			},
			PatteArG = {
				corps = { 0.405, 1.06, 0.135 },
				ivoire = { 0.405, 0.816, 0.064 },
				sombre = { 0.405, 0.961, 0.148 },
			},
			EpauleAvD = {
				corps = { -0.407, -0.252, 0.886 },
			},
			CoudeAvD = {
				corps = { -0.399, -0.269, 0.413 },
			},
			PatteAvD = {
				corps = { -0.404, -0.243, 0.134 },
				ivoire = { -0.405, -0.485, 0.064 },
				sombre = { -0.405, -0.329, 0.137 },
			},
			HancheArD = {
				corps = { -0.395, 1.118, 0.895 },
			},
			GenouArD = {
				corps = { -0.399, 1.15, 0.399 },
			},
			PatteArD = {
				corps = { -0.405, 1.06, 0.135 },
				ivoire = { -0.405, 0.816, 0.064 },
				sombre = { -0.405, 0.961, 0.148 },
			},
		},
	},
	cerf_des_nenuphars = {
		hauteur = 2.5,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.895, 0.949 },
			Colonne = { 0, 0.623, 1.032 },
			Poitrine = { 0, 0.163, 1.043 },
			Cou = { 0, -0.298, 1.074 },
			Tete = { 0, -0.497, 1.168 },
			Machoire = { 0, -0.863, 1.127 },
			Queue1 = { 0, 1.125, 1.053 },
			Queue2 = { 0, 1.23, 1.168 },
			EpauleAvG = { 0.293, -0.214, 0.907 },
			CoudeAvG = { 0.345, -0.235, 0.461 },
			PatteAvG = { 0.345, -0.256, 0.112 },
			HancheArG = { 0.293, 0.895, 0.907 },
			GenouArG = { 0.345, 1, 0.461 },
			PatteArG = { 0.345, 0.853, 0.112 },
			EpauleAvD = { -0.293, -0.214, 0.907 },
			CoudeAvD = { -0.345, -0.235, 0.461 },
			PatteAvD = { -0.345, -0.256, 0.112 },
			HancheArD = { -0.293, 0.895, 0.907 },
			GenouArD = { -0.345, 1, 0.461 },
			PatteArD = { -0.345, 0.853, 0.112 },
		},
		parties = {
			Bassin = {
				corps = { 0, 0.832, 1.059 },
			},
			Colonne = {
				corps = { 0, 0.504, 1.093 },
				detail = { -0.004, 0.677, 1.529 },
				second = { 0, 0.376, 1.173 },
			},
			Poitrine = {
				corps = { 0, -0.047, 1.03 },
				detail = { -0.004, 0.053, 1.579 },
				second = { 0, 0.055, 1.516 },
			},
			Cou = {
				corps = { 0, -0.332, 1.079 },
				second = { 0, -0.411, 1.268 },
			},
			Tete = {
				corps = { 0, -0.747, 1.235 },
				detail = { 0, -0.978, 1.336 },
				second = { 0, -0.79, 1.769 },
				sombre = { 0, -1.151, 1.179 },
			},
			Machoire = {
				second = { 0.003, -0.932, 1.09 },
			},
			Queue1 = {
				corps = { 0, 1.221, 1.161 },
			},
			EpauleAvG = {
				corps = { 0.347, -0.215, 0.755 },
			},
			CoudeAvG = {
				corps = { 0.34, -0.23, 0.352 },
			},
			PatteAvG = {
				corps = { 0.344, -0.207, 0.114 },
				ivoire = { 0.345, -0.413, 0.055 },
				sombre = { 0.345, -0.281, 0.117 },
			},
			HancheArG = {
				corps = { 0.337, 0.953, 0.763 },
			},
			GenouArG = {
				corps = { 0.34, 0.98, 0.34 },
			},
			PatteArG = {
				corps = { 0.345, 0.904, 0.115 },
				ivoire = { 0.345, 0.696, 0.055 },
				sombre = { 0.345, 0.819, 0.126 },
			},
			EpauleAvD = {
				corps = { -0.347, -0.215, 0.755 },
			},
			CoudeAvD = {
				corps = { -0.34, -0.23, 0.352 },
			},
			PatteAvD = {
				corps = { -0.344, -0.207, 0.114 },
				ivoire = { -0.345, -0.413, 0.055 },
				sombre = { -0.345, -0.281, 0.117 },
			},
			HancheArD = {
				corps = { -0.337, 0.953, 0.763 },
			},
			GenouArD = {
				corps = { -0.34, 0.98, 0.34 },
			},
			PatteArD = {
				corps = { -0.345, 0.904, 0.115 },
				ivoire = { -0.345, 0.696, 0.055 },
				sombre = { -0.345, 0.819, 0.126 },
			},
		},
	},
	tapir_fantomatique = {
		hauteur = 2.1,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.752, 0.797 },
			Colonne = { 0, 0.523, 0.867 },
			Poitrine = { 0, 0.137, 0.876 },
			Cou = { 0, -0.25, 0.902 },
			Tete = { 0, -0.417, 0.981 },
			Machoire = { 0, -0.725, 0.946 },
			Queue1 = { 0, 0.945, 0.885 },
			Queue2 = { 0, 1.033, 0.981 },
			EpauleAvG = { 0.246, -0.18, 0.762 },
			CoudeAvG = { 0.29, -0.197, 0.387 },
			PatteAvG = { 0.29, -0.215, 0.094 },
			HancheArG = { 0.246, 0.752, 0.762 },
			GenouArG = { 0.29, 0.84, 0.387 },
			PatteArG = { 0.29, 0.717, 0.094 },
			EpauleAvD = { -0.246, -0.18, 0.762 },
			CoudeAvD = { -0.29, -0.197, 0.387 },
			PatteAvD = { -0.29, -0.215, 0.094 },
			HancheArD = { -0.246, 0.752, 0.762 },
			GenouArD = { -0.29, 0.84, 0.387 },
			PatteArD = { -0.29, 0.717, 0.094 },
		},
		parties = {
			Bassin = {
				corps = { 0, 0.699, 0.889 },
			},
			Colonne = {
				corps = { 0, 0.423, 0.918 },
				detail = { -0.003, 0.569, 1.285 },
				second = { 0, 0.316, 0.62 },
			},
			Poitrine = {
				corps = { 0, -0.04, 0.865 },
				detail = { -0.004, 0.044, 1.326 },
			},
			Cou = {
				corps = { 0, -0.279, 0.906 },
				second = { 0, -0.582, 0.751 },
			},
			Tete = {
				corps = { 0, -0.627, 1.037 },
				detail = { 0, -0.821, 1.122 },
				second = { 0, -0.664, 1.486 },
				sombre = { 0, -0.966, 0.99 },
			},
			Machoire = {
				second = { 0.002, -0.783, 0.916 },
			},
			Queue1 = {
				corps = { 0, 1.026, 0.976 },
			},
			EpauleAvG = {
				corps = { 0.291, -0.18, 0.634 },
			},
			CoudeAvG = {
				corps = { 0.286, -0.193, 0.295 },
			},
			PatteAvG = {
				corps = { 0.289, -0.174, 0.096 },
				ivoire = { 0.29, -0.347, 0.046 },
				sombre = { 0.29, -0.236, 0.098 },
			},
			HancheArG = {
				corps = { 0.283, 0.801, 0.641 },
			},
			GenouArG = {
				corps = { 0.285, 0.823, 0.286 },
			},
			PatteArG = {
				corps = { 0.29, 0.759, 0.097 },
				ivoire = { 0.29, 0.585, 0.046 },
				sombre = { 0.29, 0.688, 0.106 },
			},
			EpauleAvD = {
				corps = { -0.291, -0.18, 0.634 },
			},
			CoudeAvD = {
				corps = { -0.286, -0.193, 0.295 },
			},
			PatteAvD = {
				corps = { -0.289, -0.174, 0.096 },
				ivoire = { -0.29, -0.347, 0.046 },
				sombre = { -0.29, -0.236, 0.098 },
			},
			HancheArD = {
				corps = { -0.283, 0.801, 0.641 },
			},
			GenouArD = {
				corps = { -0.285, 0.823, 0.286 },
			},
			PatteArD = {
				corps = { -0.29, 0.759, 0.097 },
				ivoire = { -0.29, 0.585, 0.046 },
				sombre = { -0.29, 0.688, 0.106 },
			},
		},
	},
	bouquetin_ferreux = {
		hauteur = 4.2,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 1.937, 2.053 },
			Colonne = { 0, 1.348, 2.234 },
			Poitrine = { 0, 0.352, 2.257 },
			Cou = { 0, -0.644, 2.324 },
			Tete = { 0, -1.074, 2.528 },
			Machoire = { 0, -1.867, 2.438 },
			Queue1 = { 0, 2.435, 2.279 },
			Queue2 = { 0, 2.661, 2.528 },
			EpauleAvG = { 0.634, -0.463, 1.962 },
			CoudeAvG = { 0.747, -0.508, 0.998 },
			PatteAvG = { 0.747, -0.554, 0.241 },
			HancheArG = { 0.634, 1.937, 1.962 },
			GenouArG = { 0.747, 2.163, 0.998 },
			PatteArG = { 0.747, 1.846, 0.241 },
			EpauleAvD = { -0.634, -0.463, 1.962 },
			CoudeAvD = { -0.747, -0.508, 0.998 },
			PatteAvD = { -0.747, -0.554, 0.241 },
			HancheArD = { -0.634, 1.937, 1.962 },
			GenouArD = { -0.747, 2.163, 0.998 },
			PatteArD = { -0.747, 1.846, 0.241 },
		},
		parties = {
			Bassin = {
				corps = { 0, 1.801, 2.291 },
			},
			Colonne = {
				corps = { 0, 1.09, 2.366 },
				second = { 0, 0.813, 1.597 },
			},
			Poitrine = {
				corps = { 0, -0.102, 2.229 },
			},
			Cou = {
				corps = { 0, -0.718, 2.334 },
				second = { 0, -1.499, 1.935 },
			},
			Tete = {
				corps = { 0, -1.616, 2.672 },
				ivoire = { 0, -1.128, 3.468 },
				second = { 0, -2.165, 2.601 },
				sombre = { 0, -2.49, 2.661 },
			},
			Machoire = {
				second = { 0.006, -2.018, 2.359 },
				sombre = { -0.005, -2.212, 1.906 },
			},
			Queue1 = {
				corps = { 0, 2.642, 2.513 },
			},
			EpauleAvG = {
				corps = { 0.75, -0.465, 1.634 },
			},
			CoudeAvG = {
				corps = { 0.736, -0.497, 0.761 },
			},
			PatteAvG = {
				corps = { 0.745, -0.448, 0.248 },
				ivoire = { 0.747, -0.894, 0.119 },
				sombre = { 0.747, -0.608, 0.253 },
			},
			HancheArG = {
				corps = { 0.728, 2.063, 1.651 },
			},
			GenouArG = {
				corps = { 0.735, 2.121, 0.737 },
			},
			PatteArG = {
				corps = { 0.747, 1.956, 0.249 },
				ivoire = { 0.747, 1.506, 0.119 },
				sombre = { 0.747, 1.773, 0.274 },
			},
			EpauleAvD = {
				corps = { -0.75, -0.465, 1.634 },
			},
			CoudeAvD = {
				corps = { -0.736, -0.497, 0.761 },
			},
			PatteAvD = {
				corps = { -0.745, -0.448, 0.248 },
				ivoire = { -0.747, -0.894, 0.119 },
				sombre = { -0.747, -0.608, 0.253 },
			},
			HancheArD = {
				corps = { -0.728, 2.063, 1.651 },
			},
			GenouArD = {
				corps = { -0.735, 2.121, 0.737 },
			},
			PatteArD = {
				corps = { -0.747, 1.956, 0.249 },
				ivoire = { -0.747, 1.506, 0.119 },
				sombre = { -0.747, 1.773, 0.274 },
			},
		},
	},
	yack_blanc = {
		hauteur = 4.6,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 2.121, 2.248 },
			Colonne = { 0, 1.477, 2.447 },
			Poitrine = { 0, 0.385, 2.471 },
			Cou = { 0, -0.706, 2.546 },
			Tete = { 0, -1.177, 2.769 },
			Machoire = { 0, -2.045, 2.67 },
			Queue1 = { 0, 2.667, 2.496 },
			Queue2 = { 0, 2.915, 2.769 },
			EpauleAvG = { 0.694, -0.507, 2.149 },
			CoudeAvG = { 0.818, -0.557, 1.093 },
			PatteAvG = { 0.818, -0.606, 0.264 },
			HancheArG = { 0.694, 2.121, 2.149 },
			GenouArG = { 0.818, 2.369, 1.093 },
			PatteArG = { 0.818, 2.022, 0.264 },
			EpauleAvD = { -0.694, -0.507, 2.149 },
			CoudeAvD = { -0.818, -0.557, 1.093 },
			PatteAvD = { -0.818, -0.606, 0.264 },
			HancheArD = { -0.694, 2.121, 2.149 },
			GenouArD = { -0.818, 2.369, 1.093 },
			PatteArD = { -0.818, 2.022, 0.264 },
		},
		parties = {
			Bassin = {
				corps = { 0, 1.972, 2.51 },
			},
			Colonne = {
				corps = { 0, 1.194, 2.591 },
				second = { 0, 0.89, 2.781 },
			},
			Poitrine = {
				corps = { 0, -0.112, 2.441 },
				second = { 0, 0.131, 3.592 },
			},
			Cou = {
				corps = { 0, -0.786, 2.557 },
				second = { 0, -0.975, 3.005 },
			},
			Tete = {
				corps = { 0, -1.77, 2.926 },
				ivoire = { 0, -1.235, 3.799 },
				second = { 0, -1.872, 3.232 },
				sombre = { 0, -2.727, 2.914 },
			},
			Machoire = {
				second = { 0.006, -2.21, 2.584 },
			},
			Queue1 = {
				corps = { 0, 2.894, 2.753 },
			},
			EpauleAvG = {
				corps = { 0.822, -0.509, 1.79 },
			},
			CoudeAvG = {
				corps = { 0.806, -0.544, 0.834 },
			},
			PatteAvG = {
				corps = { 0.816, -0.49, 0.271 },
				ivoire = { 0.818, -0.979, 0.13 },
				sombre = { 0.818, -0.665, 0.278 },
			},
			HancheArG = {
				corps = { 0.798, 2.26, 1.808 },
			},
			GenouArG = {
				corps = { 0.805, 2.323, 0.807 },
			},
			PatteArG = {
				corps = { 0.818, 2.143, 0.273 },
				ivoire = { 0.818, 1.649, 0.13 },
				sombre = { 0.818, 1.942, 0.3 },
			},
			EpauleAvD = {
				corps = { -0.822, -0.509, 1.79 },
			},
			CoudeAvD = {
				corps = { -0.806, -0.544, 0.834 },
			},
			PatteAvD = {
				corps = { -0.816, -0.49, 0.271 },
				ivoire = { -0.819, -0.979, 0.13 },
				sombre = { -0.818, -0.665, 0.278 },
			},
			HancheArD = {
				corps = { -0.798, 2.26, 1.808 },
			},
			GenouArD = {
				corps = { -0.805, 2.323, 0.807 },
			},
			PatteArD = {
				corps = { -0.818, 2.143, 0.273 },
				ivoire = { -0.819, 1.649, 0.13 },
				sombre = { -0.818, 1.942, 0.3 },
			},
		},
	},
	tamanoir_alpin = {
		hauteur = 3.2,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 1.403, 1.483 },
			Colonne = { 0, 0.977, 1.614 },
			Poitrine = { 0, 0.257, 1.631 },
			Cou = { 0, -0.463, 1.68 },
			Tete = { 0, -0.774, 1.827 },
			Machoire = { 0, -1.346, 1.762 },
			Queue1 = { 0, 1.763, 1.647 },
			Queue2 = { 0, 1.926, 1.827 },
			EpauleAvG = { 0.458, -0.332, 1.418 },
			CoudeAvG = { 0.54, -0.365, 0.721 },
			PatteAvG = { 0.54, -0.397, 0.174 },
			HancheArG = { 0.458, 1.403, 1.418 },
			GenouArG = { 0.54, 1.566, 0.721 },
			PatteArG = { 0.54, 1.337, 0.174 },
			EpauleAvD = { -0.458, -0.332, 1.418 },
			CoudeAvD = { -0.54, -0.365, 0.721 },
			PatteAvD = { -0.54, -0.397, 0.174 },
			HancheArD = { -0.458, 1.403, 1.418 },
			GenouArD = { -0.54, 1.566, 0.721 },
			PatteArD = { -0.54, 1.337, 0.174 },
		},
		parties = {
			Bassin = {
				corps = { 0, 1.304, 1.656 },
			},
			Colonne = {
				corps = { 0, 0.791, 1.71 },
				detail = { 0.06, 1.256, 2.49 },
				second = { 0, 0.59, 1.154 },
			},
			Poitrine = {
				corps = { 0, -0.071, 1.611 },
				detail = { 0.036, -0.037, 2.665 },
			},
			Cou = {
				corps = { 0, -0.516, 1.687 },
				second = { 0, -1.081, 1.399 },
			},
			Tete = {
				corps = { 0, -1.165, 1.931 },
				detail = { 0, -1.526, 2.089 },
				ivoire = { 0, -0.622, 2.608 },
				second = { 0, -1.562, 1.88 },
				sombre = { 0, -1.796, 1.844 },
			},
			Machoire = {
				ivoire = { 0.002, -1.877, 1.887 },
				second = { 0.004, -1.455, 1.705 },
			},
			Queue1 = {
				corps = { 0, 1.912, 1.816 },
			},
			EpauleAvG = {
				corps = { 0.542, -0.333, 1.181 },
			},
			CoudeAvG = {
				corps = { 0.532, -0.356, 0.55 },
			},
			PatteAvG = {
				corps = { 0.538, -0.321, 0.179 },
				ivoire = { 0.54, -0.643, 0.086 },
				sombre = { 0.54, -0.436, 0.183 },
			},
			HancheArG = {
				corps = { 0.526, 1.494, 1.193 },
			},
			GenouArG = {
				corps = { 0.531, 1.536, 0.532 },
			},
			PatteArG = {
				corps = { 0.54, 1.417, 0.18 },
				ivoire = { 0.54, 1.091, 0.086 },
				sombre = { 0.54, 1.284, 0.198 },
			},
			EpauleAvD = {
				corps = { -0.542, -0.333, 1.181 },
			},
			CoudeAvD = {
				corps = { -0.532, -0.356, 0.55 },
			},
			PatteAvD = {
				corps = { -0.538, -0.321, 0.179 },
				ivoire = { -0.54, -0.643, 0.086 },
				sombre = { -0.54, -0.436, 0.183 },
			},
			HancheArD = {
				corps = { -0.526, 1.494, 1.193 },
			},
			GenouArD = {
				corps = { -0.531, 1.536, 0.532 },
			},
			PatteArD = {
				corps = { -0.54, 1.417, 0.18 },
				ivoire = { -0.54, 1.091, 0.086 },
				sombre = { -0.54, 1.284, 0.198 },
			},
		},
	},
	rat_des_pics = {
		hauteur = 2,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.658, 1.108 },
			Colonne = { 0, 0.34, 1.206 },
			Poitrine = { 0, -0.197, 1.218 },
			Cou = { 0, -0.735, 1.255 },
			Tete = { 0, -0.967, 1.365 },
			Machoire = { 0, -1.395, 1.316 },
			Queue1 = { 0, 0.927, 1.23 },
			Queue2 = { 0, 1.343, 1.414 },
			EpauleAvG = { 0.342, -0.637, 1.059 },
			CoudeAvG = { 0.403, -0.662, 0.539 },
			PatteAvG = { 0.403, -0.686, 0.13 },
			HancheArG = { 0.342, 0.658, 1.059 },
			GenouArG = { 0.403, 0.78, 0.539 },
			PatteArG = { 0.403, 0.609, 0.13 },
			EpauleAvD = { -0.342, -0.637, 1.059 },
			CoudeAvD = { -0.403, -0.662, 0.539 },
			PatteAvD = { -0.403, -0.686, 0.13 },
			HancheArD = { -0.342, 0.658, 1.059 },
			GenouArD = { -0.403, 0.78, 0.539 },
			PatteArD = { -0.403, 0.609, 0.13 },
		},
		parties = {
			Bassin = {
				corps = { 0, 0.584, 1.237 },
			},
			Colonne = {
				corps = { 0, 0.201, 1.277 },
				second = { 0, 0.051, 1.371 },
			},
			Poitrine = {
				corps = { 0, -0.442, 1.203 },
				second = { 0, -0.323, 1.77 },
			},
			Cou = {
				corps = { 0, -0.775, 1.26 },
				second = { 0, -0.868, 1.481 },
			},
			Tete = {
				corps = { 0, -1.26, 1.442 },
				ivoire = { 0, -1.48, 1.382 },
				second = { 0, -1.31, 1.593 },
				sombre = { 0, -1.731, 1.436 },
			},
			Machoire = {
				ivoire = { 0, -1.462, 1.267 },
				second = { 0.003, -1.477, 1.273 },
			},
			Queue1 = {
				corps = { 0, 1.286, 1.436 },
			},
			Queue2 = {
				corps = { 0, 1.671, 1.575 },
				second = { 0, 1.88, 1.684 },
			},
			EpauleAvG = {
				corps = { 0.405, -0.638, 0.882 },
			},
			CoudeAvG = {
				corps = { 0.397, -0.656, 0.411 },
			},
			PatteAvG = {
				corps = { 0.402, -0.629, 0.134 },
				ivoire = { 0.403, -0.87, 0.064 },
				sombre = { 0.403, -0.715, 0.137 },
			},
			HancheArG = {
				corps = { 0.393, 0.726, 0.891 },
			},
			GenouArG = {
				corps = { 0.397, 0.758, 0.398 },
			},
			PatteArG = {
				corps = { 0.403, 0.669, 0.134 },
				ivoire = { 0.403, 0.425, 0.064 },
				sombre = { 0.403, 0.57, 0.148 },
			},
			EpauleAvD = {
				corps = { -0.405, -0.638, 0.882 },
			},
			CoudeAvD = {
				corps = { -0.397, -0.656, 0.411 },
			},
			PatteAvD = {
				corps = { -0.402, -0.629, 0.134 },
				ivoire = { -0.403, -0.87, 0.064 },
				sombre = { -0.403, -0.715, 0.137 },
			},
			HancheArD = {
				corps = { -0.393, 0.726, 0.891 },
			},
			GenouArD = {
				corps = { -0.397, 0.758, 0.398 },
			},
			PatteArD = {
				corps = { -0.403, 0.669, 0.134 },
				ivoire = { -0.403, 0.425, 0.064 },
				sombre = { -0.403, 0.57, 0.148 },
			},
		},
	},
	lemur_des_eboulis = {
		hauteur = 2.3,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 1.006, 1.066 },
			Colonne = { 0, 0.7, 1.16 },
			Poitrine = { 0, 0.183, 1.172 },
			Cou = { 0, -0.335, 1.207 },
			Tete = { 0, -0.558, 1.313 },
			Machoire = { 0, -0.97, 1.266 },
			Queue1 = { 0, 1.265, 1.184 },
			Queue2 = { 0, 1.382, 1.313 },
			EpauleAvG = { 0.329, -0.241, 1.019 },
			CoudeAvG = { 0.388, -0.264, 0.518 },
			PatteAvG = { 0.388, -0.288, 0.125 },
			HancheArG = { 0.329, 1.006, 1.019 },
			GenouArG = { 0.388, 1.124, 0.518 },
			PatteArG = { 0.388, 0.959, 0.125 },
			EpauleAvD = { -0.329, -0.241, 1.019 },
			CoudeAvD = { -0.388, -0.264, 0.518 },
			PatteAvD = { -0.388, -0.288, 0.125 },
			HancheArD = { -0.329, 1.006, 1.019 },
			GenouArD = { -0.388, 1.124, 0.518 },
			PatteArD = { -0.388, 0.959, 0.125 },
		},
		parties = {
			Bassin = {
				corps = { 0, 0.935, 1.19 },
			},
			Colonne = {
				corps = { 0, 0.566, 1.229 },
				detail = { 0.043, 0.9, 1.79 },
				second = { 0, 0.422, 1.319 },
			},
			Poitrine = {
				corps = { 0, -0.053, 1.158 },
				detail = { 0.026, -0.029, 1.915 },
				second = { 0, 0.062, 1.703 },
			},
			Cou = {
				corps = { 0, -0.373, 1.212 },
				second = { 0, -0.462, 1.425 },
			},
			Tete = {
				corps = { 0, -0.809, 1.682 },
				detail = { 0, -1.099, 1.501 },
				second = { 0, -0.888, 1.704 },
				sombre = { 0, -1.293, 1.325 },
			},
			Machoire = {
				second = { 0.003, -1.048, 1.211 },
			},
			Queue1 = {
				corps = { 0, 1.372, 1.305 },
			},
			EpauleAvG = {
				corps = { 0.39, -0.241, 0.849 },
			},
			CoudeAvG = {
				corps = { 0.382, -0.258, 0.395 },
			},
			PatteAvG = {
				corps = { 0.387, -0.232, 0.129 },
				ivoire = { 0.388, -0.464, 0.062 },
				sombre = { 0.388, -0.316, 0.132 },
			},
			HancheArG = {
				corps = { 0.378, 1.072, 0.857 },
			},
			GenouArG = {
				corps = { 0.382, 1.102, 0.383 },
			},
			PatteArG = {
				corps = { 0.388, 1.016, 0.129 },
				ivoire = { 0.388, 0.782, 0.062 },
				sombre = { 0.388, 0.921, 0.142 },
			},
			EpauleAvD = {
				corps = { -0.39, -0.241, 0.849 },
			},
			CoudeAvD = {
				corps = { -0.382, -0.258, 0.395 },
			},
			PatteAvD = {
				corps = { -0.387, -0.232, 0.129 },
				ivoire = { -0.388, -0.464, 0.062 },
				sombre = { -0.388, -0.316, 0.132 },
			},
			HancheArD = {
				corps = { -0.378, 1.072, 0.857 },
			},
			GenouArD = {
				corps = { -0.382, 1.102, 0.383 },
			},
			PatteArD = {
				corps = { -0.388, 1.016, 0.129 },
				ivoire = { -0.388, 0.782, 0.062 },
				sombre = { -0.388, 0.921, 0.142 },
			},
		},
	},
	loup_des_cimes = {
		hauteur = 3,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.848, 1.428 },
			Colonne = { 0, 0.439, 1.554 },
			Poitrine = { 0, -0.254, 1.57 },
			Cou = { 0, -0.947, 1.617 },
			Tete = { 0, -1.247, 1.759 },
			Machoire = { 0, -1.798, 1.696 },
			Queue1 = { 0, 1.195, 1.586 },
			Queue2 = { 0, 1.73, 1.822 },
			EpauleAvG = { 0.441, -0.821, 1.365 },
			CoudeAvG = { 0.52, -0.853, 0.694 },
			PatteAvG = { 0.52, -0.884, 0.168 },
			HancheArG = { 0.441, 0.848, 1.365 },
			GenouArG = { 0.52, 1.006, 0.694 },
			PatteArG = { 0.52, 0.785, 0.168 },
			EpauleAvD = { -0.441, -0.821, 1.365 },
			CoudeAvD = { -0.52, -0.853, 0.694 },
			PatteAvD = { -0.52, -0.884, 0.168 },
			HancheArD = { -0.441, 0.848, 1.365 },
			GenouArD = { -0.52, 1.006, 0.694 },
			PatteArD = { -0.52, 0.785, 0.168 },
		},
		parties = {
			Bassin = {
				corps = { 0, 0.753, 1.594 },
			},
			Colonne = {
				corps = { 0, 0.259, 1.646 },
				second = { 0, 0.066, 1.111 },
			},
			Poitrine = {
				corps = { 0, -0.57, 1.55 },
			},
			Cou = {
				corps = { 0, -0.998, 1.624 },
				second = { 0, -1.542, 1.346 },
			},
			Tete = {
				corps = { 0, -1.583, 2.253 },
				ivoire = { 0, -1.971, 2.011 },
				second = { 0, -1.833, 2.282 },
				sombre = { 0, -2.231, 1.851 },
			},
			Machoire = {
				second = { 0.004, -1.903, 1.622 },
			},
			Queue1 = {
				corps = { 0, 1.657, 1.851 },
			},
			Queue2 = {
				corps = { 0, 2.153, 2.03 },
				second = { 0, 2.423, 2.17 },
			},
			EpauleAvG = {
				corps = { 0.522, -0.822, 1.137 },
			},
			CoudeAvG = {
				corps = { 0.512, -0.845, 0.53 },
			},
			PatteAvG = {
				corps = { 0.518, -0.811, 0.172 },
				ivoire = { 0.52, -1.121, 0.083 },
				sombre = { 0.52, -0.922, 0.176 },
			},
			HancheArG = {
				corps = { 0.507, 0.936, 1.148 },
			},
			GenouArG = {
				corps = { 0.512, 0.976, 0.513 },
			},
			PatteArG = {
				corps = { 0.52, 0.862, 0.173 },
				ivoire = { 0.52, 0.548, 0.083 },
				sombre = { 0.52, 0.734, 0.19 },
			},
			EpauleAvD = {
				corps = { -0.522, -0.822, 1.137 },
			},
			CoudeAvD = {
				corps = { -0.512, -0.845, 0.53 },
			},
			PatteAvD = {
				corps = { -0.518, -0.811, 0.172 },
				ivoire = { -0.52, -1.121, 0.083 },
				sombre = { -0.52, -0.922, 0.176 },
			},
			HancheArD = {
				corps = { -0.507, 0.936, 1.148 },
			},
			GenouArD = {
				corps = { -0.512, 0.976, 0.513 },
			},
			PatteArD = {
				corps = { -0.52, 0.862, 0.173 },
				ivoire = { -0.52, 0.548, 0.083 },
				sombre = { -0.52, 0.734, 0.19 },
			},
		},
	},
	grenouille_alpine = {
		hauteur = 3.5,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 1.534, 1.622 },
			Colonne = { 0, 1.069, 1.766 },
			Poitrine = { 0, 0.281, 1.784 },
			Cou = { 0, -0.506, 1.837 },
			Tete = { 0, -0.846, 1.998 },
			Machoire = { 0, -1.472, 1.927 },
			Queue1 = { 0, 1.928, 1.801 },
			Queue2 = { 0, 2.107, 1.998 },
			EpauleAvG = { 0.501, -0.363, 1.551 },
			CoudeAvG = { 0.591, -0.399, 0.789 },
			PatteAvG = { 0.591, -0.434, 0.191 },
			HancheArG = { 0.501, 1.534, 1.551 },
			GenouArG = { 0.591, 1.713, 0.789 },
			PatteArG = { 0.591, 1.462, 0.191 },
			EpauleAvD = { -0.501, -0.363, 1.551 },
			CoudeAvD = { -0.591, -0.399, 0.789 },
			PatteAvD = { -0.591, -0.434, 0.191 },
			HancheArD = { -0.501, 1.534, 1.551 },
			GenouArD = { -0.591, 1.713, 0.789 },
			PatteArD = { -0.591, 1.462, 0.191 },
		},
		parties = {
			Bassin = {
				corps = { 0, 1.426, 1.811 },
			},
			Colonne = {
				corps = { 0, 0.865, 1.87 },
				detail = { 0.065, 1.373, 2.723 },
				second = { 0, 0.646, 1.262 },
			},
			Poitrine = {
				corps = { 0, -0.077, 1.762 },
				detail = { 0.04, -0.041, 2.915 },
			},
			Cou = {
				corps = { 0, -0.564, 1.845 },
				second = { 0, -1.182, 1.53 },
			},
			Tete = {
				corps = { 0, -1.228, 2.375 },
				detail = { 0, -1.669, 2.285 },
				second = { 0, -1.513, 2.396 },
				sombre = { 0, -1.965, 2.017 },
			},
			Machoire = {
				ivoire = { 0.002, -2.053, 2.063 },
				second = { 0.004, -1.591, 1.842 },
			},
			Queue1 = {
				corps = { 0, 2.092, 1.986 },
			},
			EpauleAvG = {
				corps = { 0.593, -0.364, 1.292 },
			},
			CoudeAvG = {
				corps = { 0.582, -0.39, 0.602 },
			},
			PatteAvG = {
				corps = { 0.589, -0.351, 0.196 },
				ivoire = { 0.59, -0.704, 0.094 },
				sombre = { 0.591, -0.477, 0.2 },
			},
			HancheArG = {
				corps = { 0.576, 1.634, 1.305 },
			},
			GenouArG = {
				corps = { 0.581, 1.68, 0.582 },
			},
			PatteArG = {
				corps = { 0.591, 1.549, 0.197 },
				ivoire = { 0.59, 1.193, 0.094 },
				sombre = { 0.591, 1.404, 0.216 },
			},
			EpauleAvD = {
				corps = { -0.593, -0.364, 1.292 },
			},
			CoudeAvD = {
				corps = { -0.582, -0.39, 0.602 },
			},
			PatteAvD = {
				corps = { -0.589, -0.351, 0.196 },
				ivoire = { -0.591, -0.704, 0.094 },
				sombre = { -0.591, -0.477, 0.2 },
			},
			HancheArD = {
				corps = { -0.576, 1.634, 1.305 },
			},
			GenouArD = {
				corps = { -0.581, 1.68, 0.582 },
			},
			PatteArD = {
				corps = { -0.591, 1.549, 0.197 },
				ivoire = { -0.591, 1.193, 0.094 },
				sombre = { -0.591, 1.404, 0.216 },
			},
		},
	},
	rat_des_glaciers = {
		hauteur = 2.5,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.895, 0.949 },
			Colonne = { 0, 0.623, 1.032 },
			Poitrine = { 0, 0.163, 1.043 },
			Cou = { 0, -0.298, 1.074 },
			Tete = { 0, -0.497, 1.168 },
			Machoire = { 0, -0.863, 1.127 },
			Queue1 = { 0, 1.125, 1.053 },
			Queue2 = { 0, 1.23, 1.168 },
			EpauleAvG = { 0.293, -0.214, 0.907 },
			CoudeAvG = { 0.345, -0.235, 0.461 },
			PatteAvG = { 0.345, -0.256, 0.112 },
			HancheArG = { 0.293, 0.895, 0.907 },
			GenouArG = { 0.345, 1, 0.461 },
			PatteArG = { 0.345, 0.853, 0.112 },
			EpauleAvD = { -0.293, -0.214, 0.907 },
			CoudeAvD = { -0.345, -0.235, 0.461 },
			PatteAvD = { -0.345, -0.256, 0.112 },
			HancheArD = { -0.293, 0.895, 0.907 },
			GenouArD = { -0.345, 1, 0.461 },
			PatteArD = { -0.345, 0.853, 0.112 },
		},
		parties = {
			Bassin = {
				corps = { 0, 0.832, 1.059 },
			},
			Colonne = {
				corps = { 0, 0.504, 1.093 },
				second = { 0, 0.376, 0.738 },
			},
			Poitrine = {
				corps = { 0, -0.047, 1.03 },
			},
			Cou = {
				corps = { 0, -0.332, 1.079 },
				second = { 0, -0.693, 0.894 },
			},
			Tete = {
				corps = { 0, -0.72, 1.496 },
				ivoire = { 0, -0.978, 1.336 },
				second = { 0, -0.791, 1.769 },
				sombre = { 0, -1.151, 1.23 },
			},
			Machoire = {
				second = { 0.003, -0.932, 1.077 },
			},
			Queue1 = {
				corps = { 0, 1.221, 1.161 },
			},
			EpauleAvG = {
				corps = { 0.347, -0.215, 0.755 },
			},
			CoudeAvG = {
				corps = { 0.34, -0.23, 0.352 },
			},
			PatteAvG = {
				corps = { 0.344, -0.207, 0.114 },
				ivoire = { 0.345, -0.413, 0.055 },
				sombre = { 0.345, -0.281, 0.117 },
			},
			HancheArG = {
				corps = { 0.337, 0.953, 0.763 },
			},
			GenouArG = {
				corps = { 0.34, 0.98, 0.34 },
			},
			PatteArG = {
				corps = { 0.345, 0.904, 0.115 },
				ivoire = { 0.345, 0.696, 0.055 },
				sombre = { 0.345, 0.819, 0.126 },
			},
			EpauleAvD = {
				corps = { -0.347, -0.215, 0.755 },
			},
			CoudeAvD = {
				corps = { -0.34, -0.23, 0.352 },
			},
			PatteAvD = {
				corps = { -0.344, -0.207, 0.114 },
				ivoire = { -0.345, -0.413, 0.055 },
				sombre = { -0.345, -0.281, 0.117 },
			},
			HancheArD = {
				corps = { -0.337, 0.953, 0.763 },
			},
			GenouArD = {
				corps = { -0.34, 0.98, 0.34 },
			},
			PatteArD = {
				corps = { -0.345, 0.904, 0.115 },
				ivoire = { -0.345, 0.696, 0.055 },
				sombre = { -0.345, 0.819, 0.126 },
			},
		},
	},
	pangolin_des_gorges = {
		hauteur = 2.3,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.307, 1.317 },
			Colonne = { 0, -0.295, 1.502 },
			Poitrine = { 0, -1.313, 1.525 },
			Cou = { 0, -2.33, 1.595 },
			Tete = { 0, -2.77, 1.386 },
			Machoire = { 0, -3.58, 1.294 },
			Queue1 = { 0, 0.815, 1.548 },
			Queue2 = { 0.463, 2.296, 0.947 },
			EpauleAvG = { 0.648, -2.145, 1.41 },
			CoudeAvG = { 1.527, -2.284, 1.132 },
			PatteAvG = { 1.619, -2.515, 0.184 },
			HancheArG = { 0.648, 0.307, 1.41 },
			GenouArG = { 1.527, 0.168, 1.132 },
			PatteArG = { 1.619, -0.064, 0.184 },
			EpauleAvD = { -0.648, -2.145, 1.41 },
			CoudeAvD = { -1.527, -2.284, 1.132 },
			PatteAvD = { -1.619, -2.515, 0.184 },
			HancheArD = { -0.648, 0.307, 1.41 },
			GenouArD = { -1.527, 0.168, 1.132 },
			PatteArD = { -1.619, -0.064, 0.184 },
		},
		parties = {
			Bassin = {
				corps = { 0, 0.193, 1.53 },
			},
			Colonne = {
				corps = { 0, -0.454, 1.617 },
				second = { 0, -0.803, 0.968 },
			},
			Poitrine = {
				corps = { 0, -1.627, 1.514 },
			},
			Cou = {
				corps = { 0, -2.265, 1.546 },
				second = { 0, -3.204, 1.197 },
			},
			Tete = {
				corps = { 0, -3.324, 1.533 },
				ivoire = { 0, -3.74, 1.419 },
				second = { 0, -3.884, 1.461 },
				sombre = { 0, -4.216, 1.522 },
			},
			Machoire = {
				ivoire = { 0, -3.707, 1.201 },
				second = { 0.006, -3.733, 1.213 },
			},
			Queue1 = {
				corps = { 0.192, 1.383, 1.293 },
			},
			Queue2 = {
				corps = { 0.18, 2.868, 1.074 },
				detail = { 0.269, 4.361, 1.77 },
			},
			EpauleAvG = {
				corps = { 1.073, -2.201, 1.277 },
			},
			CoudeAvG = {
				corps = { 1.51, -2.308, 0.927 },
			},
			PatteAvG = {
				ivoire = { 1.619, -2.794, 0.082 },
				sombre = { 1.617, -2.465, 0.263 },
			},
			HancheArG = {
				corps = { 1.106, 0.315, 1.294 },
			},
			GenouArG = {
				corps = { 1.495, 0.154, 0.927 },
			},
			PatteArG = {
				ivoire = { 1.619, -0.342, 0.082 },
				sombre = { 1.617, -0.013, 0.262 },
			},
			EpauleAvD = {
				corps = { -1.073, -2.201, 1.277 },
			},
			CoudeAvD = {
				corps = { -1.51, -2.308, 0.927 },
			},
			PatteAvD = {
				ivoire = { -1.619, -2.794, 0.082 },
				sombre = { -1.617, -2.465, 0.263 },
			},
			HancheArD = {
				corps = { -1.106, 0.315, 1.294 },
			},
			GenouArD = {
				corps = { -1.495, 0.154, 0.927 },
			},
			PatteArD = {
				ivoire = { -1.619, -0.342, 0.082 },
				sombre = { -1.617, -0.013, 0.262 },
			},
		},
	},
	mangouste_des_neiges = {
		hauteur = 3,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.29, 1.231 },
			Colonne = { 0, -0.272, 1.404 },
			Poitrine = { 0, -1.223, 1.426 },
			Cou = { 0, -2.175, 1.491 },
			Tete = { 0, -2.585, 1.296 },
			Machoire = { 0, -3.342, 1.21 },
			Queue1 = { 0, 0.766, 1.447 },
			Queue2 = { 0.432, 2.15, 0.885 },
			EpauleAvG = { 0.605, -2.002, 1.318 },
			CoudeAvG = { 1.427, -2.131, 1.058 },
			PatteAvG = { 1.514, -2.348, 0.172 },
			HancheArG = { 0.605, 0.29, 1.318 },
			GenouArG = { 1.427, 0.161, 1.058 },
			PatteArG = { 1.514, -0.056, 0.172 },
			EpauleAvD = { -0.605, -2.002, 1.318 },
			CoudeAvD = { -1.427, -2.131, 1.058 },
			PatteAvD = { -1.514, -2.348, 0.172 },
			HancheArD = { -0.605, 0.29, 1.318 },
			GenouArD = { -1.427, 0.161, 1.058 },
			PatteArD = { -1.514, -0.056, 0.172 },
		},
		parties = {
			Bassin = {
				corps = { 0, 0.185, 1.431 },
			},
			Colonne = {
				corps = { 0, -0.421, 1.511 },
				second = { 0, -0.747, 0.904 },
			},
			Poitrine = {
				corps = { 0, -1.517, 1.416 },
			},
			Cou = {
				corps = { 0, -2.113, 1.445 },
				second = { 0, -2.991, 1.119 },
			},
			Tete = {
				corps = { 0, -3.047, 1.974 },
				ivoire = { 0, -3.58, 1.642 },
				second = { 0, -3.39, 2.014 },
				sombre = { 0, -3.937, 1.423 },
			},
			Machoire = {
				ivoire = { 0.003, -4.044, 1.375 },
				second = { 0.005, -3.486, 1.108 },
			},
			Queue1 = {
				corps = { 0.179, 1.297, 1.208 },
			},
			Queue2 = {
				corps = { 0.169, 2.685, 1.004 },
				detail = { 0.251, 4.081, 1.655 },
			},
			EpauleAvG = {
				corps = { 1.003, -2.054, 1.193 },
			},
			CoudeAvG = {
				corps = { 1.411, -2.153, 0.866 },
			},
			PatteAvG = {
				ivoire = { 1.513, -2.608, 0.076 },
				sombre = { 1.512, -2.301, 0.246 },
			},
			HancheArG = {
				corps = { 1.034, 0.298, 1.21 },
			},
			GenouArG = {
				corps = { 1.398, 0.148, 0.867 },
			},
			PatteArG = {
				ivoire = { 1.513, -0.316, 0.076 },
				sombre = { 1.512, -0.009, 0.245 },
			},
			EpauleAvD = {
				corps = { -1.003, -2.054, 1.193 },
			},
			CoudeAvD = {
				corps = { -1.411, -2.153, 0.866 },
			},
			PatteAvD = {
				ivoire = { -1.514, -2.608, 0.076 },
				sombre = { -1.512, -2.301, 0.246 },
			},
			HancheArD = {
				corps = { -1.034, 0.298, 1.21 },
			},
			GenouArD = {
				corps = { -1.398, 0.148, 0.867 },
			},
			PatteArD = {
				ivoire = { -1.514, -0.316, 0.076 },
				sombre = { -1.512, -0.009, 0.245 },
			},
		},
	},
	chacal_vitreux = {
		hauteur = 3.4,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.936, 1.576 },
			Colonne = { 0, 0.484, 1.715 },
			Poitrine = { 0, -0.281, 1.733 },
			Cou = { 0, -1.046, 1.785 },
			Tete = { 0, -1.376, 1.941 },
			Machoire = { 0, -1.985, 1.872 },
			Queue1 = { 0, 1.319, 1.75 },
			Queue2 = { 0, 1.91, 2.011 },
			EpauleAvG = { 0.487, -0.907, 1.507 },
			CoudeAvG = { 0.574, -0.941, 0.766 },
			PatteAvG = { 0.574, -0.976, 0.185 },
			HancheArG = { 0.487, 0.936, 1.507 },
			GenouArG = { 0.574, 1.11, 0.766 },
			PatteArG = { 0.574, 0.867, 0.185 },
			EpauleAvD = { -0.487, -0.907, 1.507 },
			CoudeAvD = { -0.574, -0.941, 0.766 },
			PatteAvD = { -0.574, -0.976, 0.185 },
			HancheArD = { -0.487, 0.936, 1.507 },
			GenouArD = { -0.574, 1.11, 0.766 },
			PatteArD = { -0.574, 0.867, 0.185 },
		},
		parties = {
			Bassin = {
				corps = { 0, 0.831, 1.759 },
			},
			Colonne = {
				corps = { 0, 0.286, 1.817 },
				detail = { 0.063, 0.78, 2.646 },
				second = { 0, 0.073, 1.226 },
			},
			Poitrine = {
				corps = { 0, -0.629, 1.711 },
				detail = { 0.039, -0.594, 2.831 },
			},
			Cou = {
				corps = { 0, -1.102, 1.792 },
				second = { 0, -1.702, 1.486 },
			},
			Tete = {
				corps = { 0, -1.747, 2.486 },
				detail = { 0, -2.176, 2.219 },
				second = { 0, -2.023, 2.518 },
				sombre = { 0, -2.463, 1.959 },
			},
			Machoire = {
				second = { 0.004, -2.1, 1.79 },
			},
			Queue1 = {
				corps = { 0, 1.829, 2.043 },
			},
			Queue2 = {
				corps = { 0, 2.377, 2.241 },
				second = { 0, 2.674, 2.395 },
			},
			EpauleAvG = {
				corps = { 0.576, -0.908, 1.255 },
			},
			CoudeAvG = {
				corps = { 0.565, -0.933, 0.584 },
			},
			PatteAvG = {
				corps = { 0.572, -0.895, 0.19 },
				ivoire = { 0.574, -1.238, 0.091 },
				sombre = { 0.574, -1.018, 0.195 },
			},
			HancheArG = {
				corps = { 0.559, 1.033, 1.267 },
			},
			GenouArG = {
				corps = { 0.565, 1.078, 0.566 },
			},
			PatteArG = {
				corps = { 0.574, 0.951, 0.191 },
				ivoire = { 0.574, 0.605, 0.091 },
				sombre = { 0.574, 0.81, 0.21 },
			},
			EpauleAvD = {
				corps = { -0.576, -0.908, 1.255 },
			},
			CoudeAvD = {
				corps = { -0.565, -0.933, 0.584 },
			},
			PatteAvD = {
				corps = { -0.572, -0.895, 0.19 },
				ivoire = { -0.574, -1.238, 0.091 },
				sombre = { -0.574, -1.018, 0.195 },
			},
			HancheArD = {
				corps = { -0.559, 1.033, 1.267 },
			},
			GenouArD = {
				corps = { -0.565, 1.078, 0.566 },
			},
			PatteArD = {
				corps = { -0.574, 0.951, 0.191 },
				ivoire = { -0.574, 0.605, 0.091 },
				sombre = { -0.574, 0.81, 0.21 },
			},
		},
	},
	renard_flamboyant = {
		hauteur = 2.6,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.799, 1.346 },
			Colonne = { 0, 0.413, 1.464 },
			Poitrine = { 0, -0.24, 1.479 },
			Cou = { 0, -0.893, 1.524 },
			Tete = { 0, -1.175, 1.657 },
			Machoire = { 0, -1.694, 1.598 },
			Queue1 = { 0, 1.126, 1.494 },
			Queue2 = { 0, 1.63, 1.717 },
			EpauleAvG = { 0.416, -0.774, 1.286 },
			CoudeAvG = { 0.49, -0.804, 0.654 },
			PatteAvG = { 0.49, -0.833, 0.158 },
			HancheArG = { 0.416, 0.799, 1.286 },
			GenouArG = { 0.49, 0.948, 0.654 },
			PatteArG = { 0.49, 0.74, 0.158 },
			EpauleAvD = { -0.416, -0.774, 1.286 },
			CoudeAvD = { -0.49, -0.804, 0.654 },
			PatteAvD = { -0.49, -0.833, 0.158 },
			HancheArD = { -0.416, 0.799, 1.286 },
			GenouArD = { -0.49, 0.948, 0.654 },
			PatteArD = { -0.49, 0.74, 0.158 },
		},
		parties = {
			Bassin = {
				corps = { 0, 0.71, 1.502 },
			},
			Colonne = {
				corps = { 0, 0.244, 1.551 },
				detail = { -0.005, 0.49, 2.169 },
				second = { 0, 0.062, 1.047 },
			},
			Poitrine = {
				corps = { 0, -0.537, 1.461 },
				detail = { -0.006, -0.396, 2.239 },
			},
			Cou = {
				corps = { 0, -0.941, 1.53 },
				second = { 0, -1.453, 1.269 },
			},
			Tete = {
				corps = { 0, -1.492, 1.969 },
				detail = { 0, -1.857, 1.895 },
				second = { 0, -1.728, 1.987 },
				sombre = { 0, -2.102, 1.672 },
			},
			Machoire = {
				second = { 0.004, -1.793, 1.528 },
			},
			Queue1 = {
				corps = { 0, 1.561, 1.744 },
			},
			Queue2 = {
				corps = { 0, 2.029, 1.913 },
				second = { 0, 2.283, 2.045 },
			},
			EpauleAvG = {
				corps = { 0.492, -0.775, 1.071 },
			},
			CoudeAvG = {
				corps = { 0.482, -0.796, 0.499 },
			},
			PatteAvG = {
				corps = { 0.488, -0.764, 0.162 },
				ivoire = { 0.49, -1.057, 0.078 },
				sombre = { 0.49, -0.869, 0.166 },
			},
			HancheArG = {
				corps = { 0.477, 0.882, 1.082 },
			},
			GenouArG = {
				corps = { 0.482, 0.92, 0.483 },
			},
			PatteArG = {
				corps = { 0.49, 0.812, 0.163 },
				ivoire = { 0.49, 0.517, 0.078 },
				sombre = { 0.49, 0.692, 0.179 },
			},
			EpauleAvD = {
				corps = { -0.492, -0.775, 1.071 },
			},
			CoudeAvD = {
				corps = { -0.482, -0.796, 0.499 },
			},
			PatteAvD = {
				corps = { -0.488, -0.764, 0.162 },
				ivoire = { -0.49, -1.057, 0.078 },
				sombre = { -0.49, -0.869, 0.166 },
			},
			HancheArD = {
				corps = { -0.477, 0.882, 1.082 },
			},
			GenouArD = {
				corps = { -0.482, 0.92, 0.483 },
			},
			PatteArD = {
				corps = { -0.49, 0.812, 0.163 },
				ivoire = { -0.49, 0.517, 0.078 },
				sombre = { -0.49, 0.692, 0.179 },
			},
		},
	},
	singe_runique = {
		hauteur = 3.6,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 1.758, 1.863 },
			Colonne = { 0, 1.224, 2.027 },
			Poitrine = { 0, 0.319, 2.048 },
			Cou = { 0, -0.585, 2.11 },
			Tete = { 0, -0.975, 2.295 },
			Machoire = { 0, -1.694, 2.212 },
			Queue1 = { 0, 2.21, 2.069 },
			Queue2 = { 0, 2.416, 2.295 },
			EpauleAvG = { 0.575, -0.42, 1.781 },
			CoudeAvG = { 0.678, -0.461, 0.905 },
			PatteAvG = { 0.678, -0.503, 0.219 },
			HancheArG = { 0.575, 1.758, 1.781 },
			GenouArG = { 0.678, 1.963, 0.905 },
			PatteArG = { 0.678, 1.676, 0.219 },
			EpauleAvD = { -0.575, -0.42, 1.781 },
			CoudeAvD = { -0.678, -0.461, 0.905 },
			PatteAvD = { -0.678, -0.503, 0.219 },
			HancheArD = { -0.575, 1.758, 1.781 },
			GenouArD = { -0.678, 1.963, 0.905 },
			PatteArD = { -0.678, 1.676, 0.219 },
		},
		parties = {
			Bassin = {
				corps = { 0, 1.634, 2.08 },
			},
			Colonne = {
				corps = { 0, 0.989, 2.147 },
				detail = { -0.007, 1.33, 3.004 },
				second = { 0, 0.738, 2.305 },
			},
			Poitrine = {
				corps = { 0, -0.093, 2.023 },
				detail = { -0.009, 0.104, 3.101 },
				second = { 0, 0.109, 2.977 },
			},
			Cou = {
				corps = { 0, -0.651, 2.119 },
				second = { 0, -0.808, 2.49 },
			},
			Tete = {
				corps = { 0, -1.467, 2.425 },
				detail = { 0, -1.92, 2.623 },
				second = { 0, -1.551, 2.679 },
				sombre = { 0, -2.26, 2.316 },
			},
			Machoire = {
				second = { 0.005, -1.831, 2.141 },
			},
			Queue1 = {
				corps = { 0, 2.398, 2.281 },
			},
			EpauleAvG = {
				corps = { 0.681, -0.422, 1.483 },
			},
			CoudeAvG = {
				corps = { 0.668, -0.451, 0.691 },
			},
			PatteAvG = {
				corps = { 0.676, -0.406, 0.225 },
				ivoire = { 0.678, -0.812, 0.108 },
				sombre = { 0.678, -0.551, 0.23 },
			},
			HancheArG = {
				corps = { 0.661, 1.872, 1.498 },
			},
			GenouArG = {
				corps = { 0.667, 1.925, 0.669 },
			},
			PatteArG = {
				corps = { 0.678, 1.776, 0.226 },
				ivoire = { 0.678, 1.367, 0.108 },
				sombre = { 0.678, 1.609, 0.248 },
			},
			EpauleAvD = {
				corps = { -0.681, -0.422, 1.483 },
			},
			CoudeAvD = {
				corps = { -0.668, -0.451, 0.691 },
			},
			PatteAvD = {
				corps = { -0.676, -0.406, 0.225 },
				ivoire = { -0.678, -0.812, 0.108 },
				sombre = { -0.678, -0.551, 0.23 },
			},
			HancheArD = {
				corps = { -0.661, 1.872, 1.498 },
			},
			GenouArD = {
				corps = { -0.667, 1.925, 0.669 },
			},
			PatteArD = {
				corps = { -0.678, 1.776, 0.226 },
				ivoire = { -0.678, 1.367, 0.108 },
				sombre = { -0.678, 1.609, 0.248 },
			},
		},
	},
	antilope_de_l_ergs = {
		hauteur = 2.1,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.671, 1.13 },
			Colonne = { 0, 0.347, 1.229 },
			Poitrine = { 0, -0.201, 1.242 },
			Cou = { 0, -0.75, 1.279 },
			Tete = { 0, -0.986, 1.391 },
			Machoire = { 0, -1.422, 1.342 },
			Queue1 = { 0, 0.945, 1.254 },
			Queue2 = { 0, 1.369, 1.441 },
			EpauleAvG = { 0.349, -0.65, 1.08 },
			CoudeAvG = { 0.411, -0.675, 0.549 },
			PatteAvG = { 0.411, -0.7, 0.133 },
			HancheArG = { 0.349, 0.671, 1.08 },
			GenouArG = { 0.411, 0.796, 0.549 },
			PatteArG = { 0.411, 0.621, 0.133 },
			EpauleAvD = { -0.349, -0.65, 1.08 },
			CoudeAvD = { -0.411, -0.675, 0.549 },
			PatteAvD = { -0.411, -0.7, 0.133 },
			HancheArD = { -0.349, 0.671, 1.08 },
			GenouArD = { -0.411, 0.796, 0.549 },
			PatteArD = { -0.411, 0.621, 0.133 },
		},
		parties = {
			Bassin = {
				corps = { 0, 0.596, 1.261 },
			},
			Colonne = {
				corps = { 0, 0.205, 1.302 },
				second = { 0, 0.052, 1.397 },
			},
			Poitrine = {
				corps = { 0, -0.451, 1.227 },
				second = { 0, -0.329, 1.805 },
			},
			Cou = {
				corps = { 0, -0.79, 1.285 },
				second = { 0, -0.885, 1.51 },
			},
			Tete = {
				corps = { 0, -1.252, 1.653 },
				ivoire = { 0, -1.559, 1.591 },
				second = { 0, -1.335, 1.668 },
				sombre = { 0, -1.765, 1.464 },
			},
			Machoire = {
				second = { 0.003, -1.505, 1.283 },
			},
			Queue1 = {
				corps = { 0, 1.311, 1.464 },
			},
			Queue2 = {
				corps = { 0, 1.703, 1.606 },
				second = { 0, 1.917, 1.717 },
			},
			EpauleAvG = {
				corps = { 0.413, -0.651, 0.899 },
			},
			CoudeAvG = {
				corps = { 0.405, -0.668, 0.419 },
			},
			PatteAvG = {
				corps = { 0.41, -0.641, 0.136 },
				ivoire = { 0.411, -0.887, 0.065 },
				sombre = { 0.411, -0.729, 0.14 },
			},
			HancheArG = {
				corps = { 0.401, 0.74, 0.908 },
			},
			GenouArG = {
				corps = { 0.405, 0.772, 0.405 },
			},
			PatteArG = {
				corps = { 0.411, 0.682, 0.137 },
				ivoire = { 0.411, 0.434, 0.065 },
				sombre = { 0.411, 0.581, 0.151 },
			},
			EpauleAvD = {
				corps = { -0.413, -0.651, 0.899 },
			},
			CoudeAvD = {
				corps = { -0.405, -0.668, 0.419 },
			},
			PatteAvD = {
				corps = { -0.41, -0.641, 0.136 },
				ivoire = { -0.411, -0.887, 0.065 },
				sombre = { -0.411, -0.729, 0.14 },
			},
			HancheArD = {
				corps = { -0.401, 0.74, 0.908 },
			},
			GenouArD = {
				corps = { -0.405, 0.772, 0.405 },
			},
			PatteArD = {
				corps = { -0.411, 0.682, 0.137 },
				ivoire = { -0.411, 0.434, 0.065 },
				sombre = { -0.411, 0.581, 0.151 },
			},
		},
	},
	cerf_des_tombes = {
		hauteur = 3.1,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.837, 1.667 },
			Colonne = { 0, 0.358, 1.814 },
			Poitrine = { 0, -0.451, 1.832 },
			Cou = { 0, -1.261, 1.887 },
			Tete = { 0, -1.611, 2.053 },
			Machoire = { 0, -2.255, 1.979 },
			Queue1 = { 0, 1.242, 1.851 },
			Queue2 = { 0.184, 2.126, 1.482 },
			EpauleAvG = { 0.515, -1.114, 1.593 },
			CoudeAvG = { 0.607, -1.151, 0.809 },
			PatteAvG = { 0.607, -1.188, 0.194 },
			HancheArG = { 0.515, 0.837, 1.593 },
			GenouArG = { 0.607, 1.021, 0.809 },
			PatteArG = { 0.607, 0.763, 0.194 },
			EpauleAvD = { -0.515, -1.114, 1.593 },
			CoudeAvD = { -0.607, -1.151, 0.809 },
			PatteAvD = { -0.607, -1.188, 0.194 },
			HancheArD = { -0.515, 0.837, 1.593 },
			GenouArD = { -0.607, 1.021, 0.809 },
			PatteArD = { -0.607, 0.763, 0.194 },
		},
		parties = {
			Bassin = {
				corps = { 0, 0.726, 1.861 },
			},
			Colonne = {
				corps = { 0, 0.149, 1.921 },
				second = { 0, -0.077, 1.296 },
			},
			Poitrine = {
				corps = { 0, -0.82, 1.81 },
			},
			Cou = {
				corps = { 0, -1.321, 1.896 },
				second = { 0, -1.957, 1.571 },
			},
			Tete = {
				corps = { 0, -2.004, 2.44 },
				ivoire = { 0, -2.458, 2.348 },
				second = { 0, -2.297, 2.462 },
				sombre = { 0, -2.762, 2.161 },
			},
			Machoire = {
				second = { 0.004, -2.378, 1.893 },
				sombre = { -0.004, -2.536, 1.547 },
			},
			Queue1 = {
				second = { 0.064, 1.54, 1.72 },
			},
			Queue2 = {
				second = { 0.314, 2.406, 1.959 },
			},
			EpauleAvG = {
				corps = { 0.61, -1.116, 1.327 },
			},
			CoudeAvG = {
				corps = { 0.614, -1.146, 0.656 },
			},
			PatteAvG = {
				corps = { 0.613, -1.11, 0.175 },
				ivoire = { 0.607, -1.465, 0.094 },
				sombre = { 0.607, -1.207, 0.222 },
			},
			HancheArG = {
				corps = { 0.59, 0.933, 1.34 },
			},
			GenouArG = {
				corps = { 0.614, 0.968, 0.632 },
			},
			PatteArG = {
				corps = { 0.607, 0.862, 0.171 },
				ivoire = { 0.607, 0.487, 0.094 },
				sombre = { 0.607, 0.768, 0.218 },
			},
			EpauleAvD = {
				corps = { -0.61, -1.116, 1.327 },
			},
			CoudeAvD = {
				corps = { -0.614, -1.146, 0.656 },
			},
			PatteAvD = {
				corps = { -0.613, -1.11, 0.175 },
				ivoire = { -0.608, -1.465, 0.094 },
				sombre = { -0.607, -1.207, 0.222 },
			},
			HancheArD = {
				corps = { -0.59, 0.933, 1.34 },
			},
			GenouArD = {
				corps = { -0.614, 0.968, 0.632 },
			},
			PatteArD = {
				corps = { -0.607, 0.862, 0.171 },
				ivoire = { -0.608, 0.487, 0.094 },
				sombre = { -0.607, 0.768, 0.218 },
			},
		},
	},
	antilope_solaire = {
		hauteur = 2.4,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 1.172, 1.242 },
			Colonne = { 0, 0.816, 1.352 },
			Poitrine = { 0, 0.213, 1.365 },
			Cou = { 0, -0.39, 1.406 },
			Tete = { 0, -0.65, 1.53 },
			Machoire = { 0, -1.13, 1.475 },
			Queue1 = { 0, 1.473, 1.379 },
			Queue2 = { 0, 1.61, 1.53 },
			EpauleAvG = { 0.384, -0.28, 1.187 },
			CoudeAvG = { 0.452, -0.308, 0.604 },
			PatteAvG = { 0.452, -0.335, 0.146 },
			HancheArG = { 0.384, 1.172, 1.187 },
			GenouArG = { 0.452, 1.309, 0.604 },
			PatteArG = { 0.452, 1.117, 0.146 },
			EpauleAvD = { -0.384, -0.28, 1.187 },
			CoudeAvD = { -0.452, -0.308, 0.604 },
			PatteAvD = { -0.452, -0.335, 0.146 },
			HancheArD = { -0.384, 1.172, 1.187 },
			GenouArD = { -0.452, 1.309, 0.604 },
			PatteArD = { -0.452, 1.117, 0.146 },
		},
		parties = {
			Bassin = {
				corps = { 0, 1.089, 1.386 },
			},
			Colonne = {
				corps = { 0, 0.66, 1.432 },
				detail = { -0.005, 0.886, 2.002 },
				second = { 0, 0.492, 1.536 },
			},
			Poitrine = {
				corps = { 0, -0.062, 1.349 },
				detail = { -0.006, 0.069, 2.067 },
				second = { 0, 0.072, 1.984 },
			},
			Cou = {
				corps = { 0, -0.434, 1.412 },
				second = { 0, -0.538, 1.66 },
			},
			Tete = {
				corps = { 0, -0.943, 1.818 },
				detail = { 0, -1.28, 1.749 },
				second = { 0, -1.034, 1.834 },
				sombre = { 0, -1.506, 1.544 },
			},
			Machoire = {
				second = { 0.003, -1.221, 1.41 },
			},
			Queue1 = {
				corps = { 0, 1.599, 1.521 },
			},
			EpauleAvG = {
				corps = { 0.454, -0.281, 0.989 },
			},
			CoudeAvG = {
				corps = { 0.445, -0.301, 0.461 },
			},
			PatteAvG = {
				corps = { 0.451, -0.271, 0.15 },
				ivoire = { 0.452, -0.541, 0.072 },
				sombre = { 0.452, -0.368, 0.153 },
			},
			HancheArG = {
				corps = { 0.441, 1.248, 0.999 },
			},
			GenouArG = {
				corps = { 0.445, 1.284, 0.446 },
			},
			PatteArG = {
				corps = { 0.452, 1.184, 0.151 },
				ivoire = { 0.452, 0.911, 0.072 },
				sombre = { 0.452, 1.073, 0.166 },
			},
			EpauleAvD = {
				corps = { -0.454, -0.281, 0.989 },
			},
			CoudeAvD = {
				corps = { -0.445, -0.301, 0.461 },
			},
			PatteAvD = {
				corps = { -0.451, -0.271, 0.15 },
				ivoire = { -0.452, -0.541, 0.072 },
				sombre = { -0.452, -0.368, 0.153 },
			},
			HancheArD = {
				corps = { -0.441, 1.248, 0.999 },
			},
			GenouArD = {
				corps = { -0.445, 1.284, 0.446 },
			},
			PatteArD = {
				corps = { -0.452, 1.184, 0.151 },
				ivoire = { -0.452, 0.911, 0.072 },
				sombre = { -0.452, 1.073, 0.166 },
			},
		},
	},
	mouflon_des_dunes = {
		hauteur = 2.2,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.988, 1.047 },
			Colonne = { 0, 0.688, 1.14 },
			Poitrine = { 0, 0.18, 1.151 },
			Cou = { 0, -0.329, 1.186 },
			Tete = { 0, -0.548, 1.29 },
			Machoire = { 0, -0.952, 1.244 },
			Queue1 = { 0, 1.242, 1.163 },
			Queue2 = { 0, 1.358, 1.29 },
			EpauleAvG = { 0.323, -0.236, 1.001 },
			CoudeAvG = { 0.381, -0.259, 0.509 },
			PatteAvG = { 0.381, -0.282, 0.123 },
			HancheArG = { 0.323, 0.988, 1.001 },
			GenouArG = { 0.381, 1.104, 0.509 },
			PatteArG = { 0.381, 0.942, 0.123 },
			EpauleAvD = { -0.323, -0.236, 1.001 },
			CoudeAvD = { -0.381, -0.259, 0.509 },
			PatteAvD = { -0.381, -0.282, 0.123 },
			HancheArD = { -0.323, 0.988, 1.001 },
			GenouArD = { -0.381, 1.104, 0.509 },
			PatteArD = { -0.381, 0.942, 0.123 },
		},
		parties = {
			Bassin = {
				corps = { 0, 0.919, 1.169 },
			},
			Colonne = {
				corps = { 0, 0.556, 1.207 },
				second = { 0, 0.415, 0.814 },
			},
			Poitrine = {
				corps = { 0, -0.052, 1.137 },
			},
			Cou = {
				corps = { 0, -0.366, 1.191 },
				second = { 0, -0.765, 0.987 },
			},
			Tete = {
				corps = { 0, -0.795, 1.652 },
				ivoire = { 0, -1.033, 1.306 },
				second = { 0, -0.978, 1.673 },
				sombre = { 0, -1.27, 1.357 },
			},
			Machoire = {
				ivoire = { 0, -1.016, 1.197 },
				second = { 0.003, -1.029, 1.189 },
				sombre = { -0.003, -1.128, 0.972 },
			},
			Queue1 = {
				corps = { 0, 1.348, 1.282 },
			},
			EpauleAvG = {
				corps = { 0.383, -0.237, 0.834 },
			},
			CoudeAvG = {
				corps = { 0.375, -0.253, 0.388 },
			},
			PatteAvG = {
				corps = { 0.38, -0.228, 0.126 },
				ivoire = { 0.381, -0.456, 0.061 },
				sombre = { 0.381, -0.31, 0.129 },
			},
			HancheArG = {
				corps = { 0.372, 1.052, 0.842 },
			},
			GenouArG = {
				corps = { 0.375, 1.082, 0.376 },
			},
			PatteArG = {
				corps = { 0.381, 0.998, 0.127 },
				ivoire = { 0.381, 0.768, 0.061 },
				sombre = { 0.381, 0.904, 0.14 },
			},
			EpauleAvD = {
				corps = { -0.383, -0.237, 0.834 },
			},
			CoudeAvD = {
				corps = { -0.375, -0.253, 0.388 },
			},
			PatteAvD = {
				corps = { -0.38, -0.228, 0.126 },
				ivoire = { -0.381, -0.456, 0.061 },
				sombre = { -0.381, -0.31, 0.129 },
			},
			HancheArD = {
				corps = { -0.372, 1.052, 0.842 },
			},
			GenouArD = {
				corps = { -0.375, 1.082, 0.376 },
			},
			PatteArD = {
				corps = { -0.381, 0.998, 0.127 },
				ivoire = { -0.381, 0.768, 0.061 },
				sombre = { -0.381, 0.904, 0.14 },
			},
		},
	},
	buffle_des_canyons = {
		hauteur = 2.1,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.695, 1.378 },
			Colonne = { 0, 0.299, 1.5 },
			Poitrine = { 0, -0.371, 1.515 },
			Cou = { 0, -1.04, 1.561 },
			Tete = { 0, -1.33, 1.698 },
			Machoire = { 0, -1.863, 1.637 },
			Queue1 = { 0, 1.03, 1.53 },
			Queue2 = { 0.152, 1.761, 1.226 },
			EpauleAvG = { 0.426, -0.919, 1.317 },
			CoudeAvG = { 0.502, -0.949, 0.669 },
			PatteAvG = { 0.502, -0.98, 0.16 },
			HancheArG = { 0.426, 0.695, 1.317 },
			GenouArG = { 0.502, 0.847, 0.669 },
			PatteArG = { 0.502, 0.634, 0.16 },
			EpauleAvD = { -0.426, -0.919, 1.317 },
			CoudeAvD = { -0.502, -0.949, 0.669 },
			PatteAvD = { -0.502, -0.98, 0.16 },
			HancheArD = { -0.426, 0.695, 1.317 },
			GenouArD = { -0.502, 0.847, 0.669 },
			PatteArD = { -0.502, 0.634, 0.16 },
		},
		parties = {
			Bassin = {
				corps = { 0, 0.603, 1.539 },
			},
			Colonne = {
				corps = { 0, 0.126, 1.589 },
				second = { 0, -0.061, 1.072 },
			},
			Poitrine = {
				corps = { 0, -0.676, 1.497 },
			},
			Cou = {
				corps = { 0, -1.09, 1.568 },
				second = { 0, -1.615, 1.299 },
			},
			Tete = {
				corps = { 0, -1.694, 1.794 },
				ivoire = { 0, -2.03, 1.941 },
				second = { 0, -2.063, 1.747 },
				sombre = { 0, -2.281, 1.787 },
			},
			Machoire = {
				ivoire = { 0.002, -2.357, 1.753 },
				second = { 0.004, -1.964, 1.584 },
			},
			Queue1 = {
				second = { 0.053, 1.276, 1.423 },
			},
			Queue2 = {
				second = { 0.26, 1.993, 1.62 },
			},
			EpauleAvG = {
				corps = { 0.504, -0.92, 1.097 },
			},
			CoudeAvG = {
				corps = { 0.508, -0.945, 0.542 },
			},
			PatteAvG = {
				corps = { 0.507, -0.916, 0.145 },
				ivoire = { 0.502, -1.208, 0.078 },
				sombre = { 0.502, -0.995, 0.184 },
			},
			HancheArG = {
				corps = { 0.488, 0.775, 1.108 },
			},
			GenouArG = {
				corps = { 0.508, 0.803, 0.523 },
			},
			PatteArG = {
				corps = { 0.502, 0.715, 0.141 },
				ivoire = { 0.502, 0.405, 0.078 },
				sombre = { 0.502, 0.638, 0.18 },
			},
			EpauleAvD = {
				corps = { -0.504, -0.92, 1.097 },
			},
			CoudeAvD = {
				corps = { -0.508, -0.945, 0.542 },
			},
			PatteAvD = {
				corps = { -0.507, -0.916, 0.145 },
				ivoire = { -0.502, -1.208, 0.078 },
				sombre = { -0.502, -0.995, 0.184 },
			},
			HancheArD = {
				corps = { -0.488, 0.775, 1.108 },
			},
			GenouArD = {
				corps = { -0.508, 0.803, 0.523 },
			},
			PatteArD = {
				corps = { -0.502, 0.715, 0.141 },
				ivoire = { -0.502, 0.405, 0.078 },
				sombre = { -0.502, 0.638, 0.18 },
			},
		},
	},
	lezard_des_canyons = {
		hauteur = 2.9,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 1.268, 1.344 },
			Colonne = { 0, 0.883, 1.463 },
			Poitrine = { 0, 0.23, 1.478 },
			Cou = { 0, -0.422, 1.522 },
			Tete = { 0, -0.704, 1.656 },
			Machoire = { 0, -1.223, 1.596 },
			Queue1 = { 0, 1.595, 1.493 },
			Queue2 = { 0, 1.743, 1.656 },
			EpauleAvG = { 0.415, -0.303, 1.285 },
			CoudeAvG = { 0.489, -0.333, 0.653 },
			PatteAvG = { 0.489, -0.363, 0.158 },
			HancheArG = { 0.415, 1.268, 1.285 },
			GenouArG = { 0.489, 1.417, 0.653 },
			PatteArG = { 0.489, 1.209, 0.158 },
			EpauleAvD = { -0.415, -0.303, 1.285 },
			CoudeAvD = { -0.489, -0.333, 0.653 },
			PatteAvD = { -0.489, -0.363, 0.158 },
			HancheArD = { -0.415, 1.268, 1.285 },
			GenouArD = { -0.489, 1.417, 0.653 },
			PatteArD = { -0.489, 1.209, 0.158 },
		},
		parties = {
			Bassin = {
				corps = { 0, 1.179, 1.501 },
			},
			Colonne = {
				corps = { 0, 0.714, 1.55 },
				detail = { 0, 1.048, 2.099 },
				second = { 0, 0.532, 1.046 },
			},
			Poitrine = {
				corps = { 0, -0.067, 1.46 },
				detail = { 0, -0.015, 2.155 },
			},
			Cou = {
				corps = { 0, -0.47, 1.529 },
				second = { 0, -0.982, 1.267 },
			},
			Tete = {
				corps = { 0, -1.059, 1.75 },
				detail = { 0, -1.386, 1.893 },
				second = { 0, -1.418, 1.704 },
				sombre = { 0, -1.631, 1.671 },
			},
			Machoire = {
				second = { 0.004, -1.321, 1.545 },
			},
			Queue1 = {
				corps = { 0, 1.73, 1.646 },
			},
			EpauleAvG = {
				corps = { 0.491, -0.304, 1.07 },
			},
			CoudeAvG = {
				corps = { 0.482, -0.325, 0.498 },
			},
			PatteAvG = {
				corps = { 0.488, -0.293, 0.162 },
				ivoire = { 0.489, -0.586, 0.078 },
				sombre = { 0.489, -0.398, 0.166 },
			},
			HancheArG = {
				corps = { 0.477, 1.351, 1.081 },
			},
			GenouArG = {
				corps = { 0.482, 1.389, 0.482 },
			},
			PatteArG = {
				corps = { 0.489, 1.281, 0.163 },
				ivoire = { 0.489, 0.986, 0.078 },
				sombre = { 0.489, 1.161, 0.179 },
			},
			EpauleAvD = {
				corps = { -0.491, -0.304, 1.07 },
			},
			CoudeAvD = {
				corps = { -0.482, -0.325, 0.498 },
			},
			PatteAvD = {
				corps = { -0.488, -0.293, 0.162 },
				ivoire = { -0.489, -0.586, 0.078 },
				sombre = { -0.489, -0.398, 0.166 },
			},
			HancheArD = {
				corps = { -0.477, 1.351, 1.081 },
			},
			GenouArD = {
				corps = { -0.482, 1.389, 0.482 },
			},
			PatteArD = {
				corps = { -0.489, 1.281, 0.163 },
				ivoire = { -0.489, 0.986, 0.078 },
				sombre = { -0.489, 1.161, 0.179 },
			},
		},
	},
	tamanoir_des_tombes = {
		hauteur = 3.6,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 1.575, 1.669 },
			Colonne = { 0, 1.096, 1.816 },
			Poitrine = { 0, 0.286, 1.835 },
			Cou = { 0, -0.524, 1.89 },
			Tete = { 0, -0.874, 2.055 },
			Machoire = { 0, -1.518, 1.982 },
			Queue1 = { 0, 1.98, 1.853 },
			Queue2 = { 0, 2.164, 2.055 },
			EpauleAvG = { 0.515, -0.377, 1.595 },
			CoudeAvG = { 0.607, -0.413, 0.811 },
			PatteAvG = { 0.607, -0.45, 0.196 },
			HancheArG = { 0.515, 1.575, 1.595 },
			GenouArG = { 0.607, 1.759, 0.811 },
			PatteArG = { 0.607, 1.501, 0.196 },
			EpauleAvD = { -0.515, -0.377, 1.595 },
			CoudeAvD = { -0.607, -0.413, 0.811 },
			PatteAvD = { -0.607, -0.45, 0.196 },
			HancheArD = { -0.515, 1.575, 1.595 },
			GenouArD = { -0.607, 1.759, 0.811 },
			PatteArD = { -0.607, 1.501, 0.196 },
		},
		parties = {
			Bassin = {
				corps = { 0, 1.464, 1.863 },
			},
			Colonne = {
				corps = { 0, 0.886, 1.924 },
				detail = { 0, 1.301, 2.606 },
				second = { 0, 0.661, 1.298 },
			},
			Poitrine = {
				corps = { 0, -0.083, 1.812 },
				detail = { 0, -0.045, 2.675 },
			},
			Cou = {
				corps = { 0, -0.583, 1.898 },
				second = { 0, -1.219, 1.573 },
			},
			Tete = {
				corps = { 0, -1.314, 2.172 },
				detail = { 0, -1.72, 2.35 },
				second = { 0, -1.76, 2.115 },
				sombre = { 0, -2.024, 2.074 },
			},
			Machoire = {
				second = { 0.005, -1.64, 1.918 },
			},
			Queue1 = {
				corps = { 0, 2.148, 2.043 },
			},
			EpauleAvG = {
				corps = { 0.61, -0.378, 1.328 },
			},
			CoudeAvG = {
				corps = { 0.598, -0.404, 0.619 },
			},
			PatteAvG = {
				corps = { 0.605, -0.364, 0.201 },
				ivoire = { 0.607, -0.727, 0.097 },
				sombre = { 0.607, -0.494, 0.206 },
			},
			HancheArG = {
				corps = { 0.592, 1.677, 1.342 },
			},
			GenouArG = {
				corps = { 0.598, 1.725, 0.599 },
			},
			PatteArG = {
				corps = { 0.607, 1.59, 0.202 },
				ivoire = { 0.607, 1.224, 0.097 },
				sombre = { 0.607, 1.441, 0.223 },
			},
			EpauleAvD = {
				corps = { -0.61, -0.378, 1.328 },
			},
			CoudeAvD = {
				corps = { -0.598, -0.404, 0.619 },
			},
			PatteAvD = {
				corps = { -0.605, -0.364, 0.201 },
				ivoire = { -0.608, -0.727, 0.097 },
				sombre = { -0.607, -0.494, 0.206 },
			},
			HancheArD = {
				corps = { -0.592, 1.677, 1.342 },
			},
			GenouArD = {
				corps = { -0.598, 1.725, 0.599 },
			},
			PatteArD = {
				corps = { -0.607, 1.59, 0.202 },
				ivoire = { -0.608, 1.224, 0.097 },
				sombre = { -0.607, 1.441, 0.223 },
			},
		},
	},
	loup_blanc = {
		hauteur = 3.8,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 1.214, 2.044 },
			Colonne = { 0, 0.628, 2.225 },
			Poitrine = { 0, -0.364, 2.247 },
			Cou = { 0, -1.356, 2.315 },
			Tete = { 0, -1.785, 2.518 },
			Machoire = { 0, -2.574, 2.427 },
			Queue1 = { 0, 1.71, 2.27 },
			Queue2 = { 0, 2.477, 2.608 },
			EpauleAvG = { 0.631, -1.176, 1.954 },
			CoudeAvG = { 0.744, -1.221, 0.993 },
			PatteAvG = { 0.744, -1.266, 0.24 },
			HancheArG = { 0.631, 1.214, 1.954 },
			GenouArG = { 0.744, 1.44, 0.993 },
			PatteArG = { 0.744, 1.124, 0.24 },
			EpauleAvD = { -0.631, -1.176, 1.954 },
			CoudeAvD = { -0.744, -1.221, 0.993 },
			PatteAvD = { -0.744, -1.266, 0.24 },
			HancheArD = { -0.631, 1.214, 1.954 },
			GenouArD = { -0.744, 1.44, 0.993 },
			PatteArD = { -0.744, 1.124, 0.24 },
		},
		parties = {
			Bassin = {
				corps = { 0, 1.078, 2.282 },
			},
			Colonne = {
				corps = { 0, 0.371, 2.356 },
				second = { 0, 0.095, 2.529 },
			},
			Poitrine = {
				corps = { 0, -0.816, 2.22 },
				second = { 0, -0.596, 3.266 },
			},
			Cou = {
				corps = { 0, -1.429, 2.325 },
				second = { 0, -1.601, 2.732 },
			},
			Tete = {
				corps = { 0, -2.266, 2.992 },
				ivoire = { 0, -2.822, 2.878 },
				second = { 0, -2.416, 3.019 },
				sombre = { 0, -3.194, 2.65 },
			},
			Machoire = {
				second = { 0.005, -2.724, 2.321 },
			},
			Queue1 = {
				corps = { 0, 2.372, 2.649 },
			},
			Queue2 = {
				corps = { 0, 3.082, 2.906 },
				second = { 0, 3.469, 3.106 },
			},
			EpauleAvG = {
				corps = { 0.747, -1.177, 1.627 },
			},
			CoudeAvG = {
				corps = { 0.733, -1.209, 0.758 },
			},
			PatteAvG = {
				corps = { 0.742, -1.16, 0.247 },
				ivoire = { 0.744, -1.605, 0.118 },
				sombre = { 0.744, -1.32, 0.252 },
			},
			HancheArG = {
				corps = { 0.725, 1.34, 1.644 },
			},
			GenouArG = {
				corps = { 0.732, 1.398, 0.734 },
			},
			PatteArG = {
				corps = { 0.744, 1.233, 0.248 },
				ivoire = { 0.744, 0.785, 0.118 },
				sombre = { 0.744, 1.051, 0.273 },
			},
			EpauleAvD = {
				corps = { -0.747, -1.177, 1.627 },
			},
			CoudeAvD = {
				corps = { -0.733, -1.209, 0.758 },
			},
			PatteAvD = {
				corps = { -0.742, -1.16, 0.247 },
				ivoire = { -0.744, -1.605, 0.118 },
				sombre = { -0.744, -1.32, 0.252 },
			},
			HancheArD = {
				corps = { -0.725, 1.34, 1.644 },
			},
			GenouArD = {
				corps = { -0.732, 1.398, 0.734 },
			},
			PatteArD = {
				corps = { -0.744, 1.233, 0.248 },
				ivoire = { -0.744, 0.785, 0.118 },
				sombre = { -0.744, 1.051, 0.273 },
			},
		},
	},
	lion_de_cristal = {
		hauteur = 4,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 1.75, 1.854 },
			Colonne = { 0, 1.218, 2.018 },
			Poitrine = { 0, 0.318, 2.038 },
			Cou = { 0, -0.582, 2.1 },
			Tete = { 0, -0.971, 2.284 },
			Machoire = { 0, -1.686, 2.202 },
			Queue1 = { 0, 2.2, 2.059 },
			Queue2 = { 0, 2.404, 2.284 },
			EpauleAvG = { 0.573, -0.418, 1.772 },
			CoudeAvG = { 0.675, -0.459, 0.901 },
			PatteAvG = { 0.675, -0.5, 0.218 },
			HancheArG = { 0.573, 1.75, 1.772 },
			GenouArG = { 0.675, 1.954, 0.901 },
			PatteArG = { 0.675, 1.668, 0.218 },
			EpauleAvD = { -0.573, -0.418, 1.772 },
			CoudeAvD = { -0.675, -0.459, 0.901 },
			PatteAvD = { -0.675, -0.5, 0.218 },
			HancheArD = { -0.573, 1.75, 1.772 },
			GenouArD = { -0.675, 1.954, 0.901 },
			PatteArD = { -0.675, 1.668, 0.218 },
		},
		parties = {
			Bassin = {
				corps = { 0, 1.626, 2.07 },
			},
			Colonne = {
				corps = { 0, 0.985, 2.137 },
				detail = { 0.075, 1.566, 3.113 },
				second = { 0, 0.734, 2.294 },
			},
			Poitrine = {
				corps = { 0, -0.092, 2.013 },
				detail = { 0.046, -0.05, 3.331 },
				second = { 0, 0.108, 2.963 },
			},
			Cou = {
				corps = { 0, -0.648, 2.109 },
				second = { 0, -0.804, 2.478 },
			},
			Tete = {
				corps = { 0, -1.46, 2.414 },
				detail = { 0, -1.911, 2.611 },
				second = { 0, -1.544, 2.666 },
				sombre = { 0, -2.249, 2.305 },
			},
			Machoire = {
				second = { 0.005, -1.822, 2.131 },
			},
			Queue1 = {
				corps = { 0, 2.387, 2.27 },
			},
			EpauleAvG = {
				corps = { 0.678, -0.42, 1.476 },
			},
			CoudeAvG = {
				corps = { 0.665, -0.449, 0.688 },
			},
			PatteAvG = {
				corps = { 0.673, -0.404, 0.224 },
				ivoire = { 0.675, -0.808, 0.107 },
				sombre = { 0.675, -0.549, 0.229 },
			},
			HancheArG = {
				corps = { 0.658, 1.864, 1.491 },
			},
			GenouArG = {
				corps = { 0.664, 1.916, 0.665 },
			},
			PatteArG = {
				corps = { 0.675, 1.767, 0.225 },
				ivoire = { 0.675, 1.36, 0.107 },
				sombre = { 0.675, 1.601, 0.247 },
			},
			EpauleAvD = {
				corps = { -0.678, -0.42, 1.476 },
			},
			CoudeAvD = {
				corps = { -0.665, -0.449, 0.688 },
			},
			PatteAvD = {
				corps = { -0.673, -0.404, 0.224 },
				ivoire = { -0.675, -0.808, 0.107 },
				sombre = { -0.675, -0.549, 0.229 },
			},
			HancheArD = {
				corps = { -0.658, 1.864, 1.491 },
			},
			GenouArD = {
				corps = { -0.664, 1.916, 0.665 },
			},
			PatteArD = {
				corps = { -0.675, 1.767, 0.225 },
				ivoire = { -0.675, 1.36, 0.107 },
				sombre = { -0.675, 1.601, 0.247 },
			},
		},
	},
	fennec_de_glace = {
		hauteur = 3.4,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.812, 1.617 },
			Colonne = { 0, 0.348, 1.76 },
			Poitrine = { 0, -0.438, 1.778 },
			Cou = { 0, -1.224, 1.832 },
			Tete = { 0, -1.563, 1.992 },
			Machoire = { 0, -2.189, 1.921 },
			Queue1 = { 0, 1.205, 1.796 },
			Queue2 = { 0.179, 2.063, 1.439 },
			EpauleAvG = { 0.5, -1.081, 1.546 },
			CoudeAvG = { 0.589, -1.117, 0.785 },
			PatteAvG = { 0.589, -1.153, 0.188 },
			HancheArG = { 0.5, 0.812, 1.546 },
			GenouArG = { 0.589, 0.991, 0.785 },
			PatteArG = { 0.589, 0.741, 0.188 },
			EpauleAvD = { -0.5, -1.081, 1.546 },
			CoudeAvD = { -0.589, -1.117, 0.785 },
			PatteAvD = { -0.589, -1.153, 0.188 },
			HancheArD = { -0.5, 0.812, 1.546 },
			GenouArD = { -0.589, 0.991, 0.785 },
			PatteArD = { -0.589, 0.741, 0.188 },
		},
		parties = {
			Bassin = {
				corps = { 0, 0.705, 1.805 },
			},
			Colonne = {
				corps = { 0, 0.144, 1.864 },
				second = { 0, -0.075, 1.257 },
			},
			Poitrine = {
				corps = { 0, -0.796, 1.756 },
			},
			Cou = {
				corps = { 0, -1.282, 1.839 },
				second = { 0, -1.899, 1.525 },
			},
			Tete = {
				corps = { 0, -1.945, 2.552 },
				ivoire = { 0, -2.385, 2.278 },
				second = { 0, -2.228, 2.585 },
				sombre = { 0, -2.68, 2.097 },
			},
			Machoire = {
				second = { 0.004, -2.307, 1.837 },
			},
			Queue1 = {
				second = { 0.062, 1.494, 1.669 },
			},
			Queue2 = {
				second = { 0.305, 2.335, 1.901 },
			},
			EpauleAvG = {
				corps = { 0.592, -1.083, 1.287 },
			},
			CoudeAvG = {
				corps = { 0.596, -1.112, 0.636 },
			},
			PatteAvG = {
				corps = { 0.595, -1.078, 0.17 },
				ivoire = { 0.589, -1.421, 0.092 },
				sombre = { 0.589, -1.171, 0.216 },
			},
			HancheArG = {
				corps = { 0.572, 0.906, 1.3 },
			},
			GenouArG = {
				corps = { 0.596, 0.94, 0.613 },
			},
			PatteArG = {
				corps = { 0.589, 0.836, 0.166 },
				ivoire = { 0.589, 0.472, 0.092 },
				sombre = { 0.589, 0.745, 0.211 },
			},
			EpauleAvD = {
				corps = { -0.592, -1.083, 1.287 },
			},
			CoudeAvD = {
				corps = { -0.596, -1.112, 0.636 },
			},
			PatteAvD = {
				corps = { -0.595, -1.078, 0.17 },
				ivoire = { -0.59, -1.421, 0.092 },
				sombre = { -0.589, -1.171, 0.216 },
			},
			HancheArD = {
				corps = { -0.572, 0.906, 1.3 },
			},
			GenouArD = {
				corps = { -0.596, 0.94, 0.613 },
			},
			PatteArD = {
				corps = { -0.589, 0.836, 0.166 },
				ivoire = { -0.59, 0.472, 0.092 },
				sombre = { -0.589, 0.745, 0.211 },
			},
		},
	},
	antilope_des_neiges = {
		hauteur = 2.6,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 1.359, 1.441 },
			Colonne = { 0, 0.946, 1.568 },
			Poitrine = { 0, 0.247, 1.584 },
			Cou = { 0, -0.452, 1.631 },
			Tete = { 0, -0.754, 1.774 },
			Machoire = { 0, -1.31, 1.711 },
			Queue1 = { 0, 1.709, 1.599 },
			Queue2 = { 0, 1.868, 1.774 },
			EpauleAvG = { 0.445, -0.325, 1.377 },
			CoudeAvG = { 0.524, -0.357, 0.7 },
			PatteAvG = { 0.524, -0.389, 0.169 },
			HancheArG = { 0.445, 1.359, 1.377 },
			GenouArG = { 0.524, 1.518, 0.7 },
			PatteArG = { 0.524, 1.296, 0.169 },
			EpauleAvD = { -0.445, -0.325, 1.377 },
			CoudeAvD = { -0.524, -0.357, 0.7 },
			PatteAvD = { -0.524, -0.389, 0.169 },
			HancheArD = { -0.445, 1.359, 1.377 },
			GenouArD = { -0.524, 1.518, 0.7 },
			PatteArD = { -0.524, 1.296, 0.169 },
		},
		parties = {
			Bassin = {
				corps = { 0, 1.264, 1.608 },
			},
			Colonne = {
				corps = { 0, 0.765, 1.66 },
				second = { 0, 0.57, 1.782 },
			},
			Poitrine = {
				corps = { 0, -0.072, 1.564 },
				second = { 0, 0.084, 2.302 },
			},
			Cou = {
				corps = { 0, -0.504, 1.638 },
				second = { 0, -0.624, 1.925 },
			},
			Tete = {
				corps = { 0, -1.134, 1.875 },
				ivoire = { 0, -1.421, 1.796 },
				second = { 0, -1.199, 2.071 },
				sombre = { 0, -1.747, 1.867 },
			},
			Machoire = {
				ivoire = { 0, -1.398, 1.647 },
				second = { 0.004, -1.416, 1.655 },
			},
			Queue1 = {
				corps = { 0, 1.854, 1.764 },
			},
			EpauleAvG = {
				corps = { 0.527, -0.326, 1.147 },
			},
			CoudeAvG = {
				corps = { 0.516, -0.349, 0.534 },
			},
			PatteAvG = {
				corps = { 0.523, -0.314, 0.174 },
				ivoire = { 0.524, -0.627, 0.083 },
				sombre = { 0.524, -0.426, 0.178 },
			},
			HancheArG = {
				corps = { 0.511, 1.448, 1.158 },
			},
			GenouArG = {
				corps = { 0.516, 1.489, 0.517 },
			},
			PatteArG = {
				corps = { 0.524, 1.373, 0.175 },
				ivoire = { 0.524, 1.057, 0.083 },
				sombre = { 0.524, 1.244, 0.192 },
			},
			EpauleAvD = {
				corps = { -0.527, -0.326, 1.147 },
			},
			CoudeAvD = {
				corps = { -0.516, -0.349, 0.534 },
			},
			PatteAvD = {
				corps = { -0.523, -0.314, 0.174 },
				ivoire = { -0.524, -0.627, 0.083 },
				sombre = { -0.524, -0.426, 0.178 },
			},
			HancheArD = {
				corps = { -0.511, 1.448, 1.158 },
			},
			GenouArD = {
				corps = { -0.516, 1.489, 0.517 },
			},
			PatteArD = {
				corps = { -0.524, 1.373, 0.175 },
				ivoire = { -0.524, 1.057, 0.083 },
				sombre = { -0.524, 1.244, 0.192 },
			},
		},
	},
	blaireau_scintillant = {
		hauteur = 3.5,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 1.614, 1.711 },
			Colonne = { 0, 1.124, 1.862 },
			Poitrine = { 0, 0.293, 1.88 },
			Cou = { 0, -0.537, 1.937 },
			Tete = { 0, -0.895, 2.107 },
			Machoire = { 0, -1.556, 2.031 },
			Queue1 = { 0, 2.029, 1.899 },
			Queue2 = { 0, 2.218, 2.107 },
			EpauleAvG = { 0.528, -0.386, 1.635 },
			CoudeAvG = { 0.623, -0.424, 0.831 },
			PatteAvG = { 0.623, -0.461, 0.201 },
			HancheArG = { 0.528, 1.614, 1.635 },
			GenouArG = { 0.623, 1.803, 0.831 },
			PatteArG = { 0.623, 1.539, 0.201 },
			EpauleAvD = { -0.528, -0.386, 1.635 },
			CoudeAvD = { -0.623, -0.424, 0.831 },
			PatteAvD = { -0.623, -0.461, 0.201 },
			HancheArD = { -0.528, 1.614, 1.635 },
			GenouArD = { -0.623, 1.803, 0.831 },
			PatteArD = { -0.623, 1.539, 0.201 },
		},
		parties = {
			Bassin = {
				corps = { 0, 1.5, 1.909 },
			},
			Colonne = {
				corps = { 0, 0.908, 1.972 },
				detail = { 0, 0.916, 1.994 },
				second = { 0, 0.677, 1.331 },
			},
			Poitrine = {
				corps = { 0, -0.085, 1.857 },
				detail = { 0, 0.067, 1.899 },
			},
			Cou = {
				corps = { 0, -0.598, 1.945 },
				second = { 0, -1.249, 1.613 },
			},
			Tete = {
				corps = { 0, -1.298, 2.504 },
				detail = { 0, -1.763, 2.409 },
				ivoire = { 0, -0.721, 3.008 },
				second = { 0, -1.599, 2.526 },
				sombre = { 0, -2.075, 2.126 },
			},
			Machoire = {
				second = { 0.005, -1.681, 1.943 },
			},
			Queue1 = {
				corps = { 0, 2.202, 2.094 },
			},
			EpauleAvG = {
				corps = { 0.625, -0.387, 1.362 },
			},
			CoudeAvG = {
				corps = { 0.613, -0.414, 0.634 },
			},
			PatteAvG = {
				corps = { 0.621, -0.373, 0.206 },
				ivoire = { 0.623, -0.745, 0.099 },
				sombre = { 0.623, -0.506, 0.211 },
			},
			HancheArG = {
				corps = { 0.607, 1.719, 1.376 },
			},
			GenouArG = {
				corps = { 0.613, 1.768, 0.614 },
			},
			PatteArG = {
				corps = { 0.623, 1.63, 0.208 },
				ivoire = { 0.623, 1.255, 0.099 },
				sombre = { 0.623, 1.477, 0.228 },
			},
			EpauleAvD = {
				corps = { -0.625, -0.387, 1.362 },
			},
			CoudeAvD = {
				corps = { -0.613, -0.414, 0.634 },
			},
			PatteAvD = {
				corps = { -0.621, -0.373, 0.206 },
				ivoire = { -0.623, -0.745, 0.099 },
				sombre = { -0.623, -0.506, 0.211 },
			},
			HancheArD = {
				corps = { -0.607, 1.719, 1.376 },
			},
			GenouArD = {
				corps = { -0.613, 1.768, 0.614 },
			},
			PatteArD = {
				corps = { -0.623, 1.63, 0.208 },
				ivoire = { -0.623, 1.255, 0.099 },
				sombre = { -0.623, 1.477, 0.228 },
			},
		},
	},
	ours_des_igloos = {
		hauteur = 2.9,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 1.268, 1.344 },
			Colonne = { 0, 0.883, 1.463 },
			Poitrine = { 0, 0.23, 1.478 },
			Cou = { 0, -0.422, 1.522 },
			Tete = { 0, -0.704, 1.656 },
			Machoire = { 0, -1.223, 1.596 },
			Queue1 = { 0, 1.595, 1.493 },
			Queue2 = { 0, 1.743, 1.656 },
			EpauleAvG = { 0.415, -0.303, 1.285 },
			CoudeAvG = { 0.489, -0.333, 0.653 },
			PatteAvG = { 0.489, -0.363, 0.158 },
			HancheArG = { 0.415, 1.268, 1.285 },
			GenouArG = { 0.489, 1.417, 0.653 },
			PatteArG = { 0.489, 1.209, 0.158 },
			EpauleAvD = { -0.415, -0.303, 1.285 },
			CoudeAvD = { -0.489, -0.333, 0.653 },
			PatteAvD = { -0.489, -0.363, 0.158 },
			HancheArD = { -0.415, 1.268, 1.285 },
			GenouArD = { -0.489, 1.417, 0.653 },
			PatteArD = { -0.489, 1.209, 0.158 },
		},
		parties = {
			Bassin = {
				corps = { 0, 1.179, 1.501 },
			},
			Colonne = {
				corps = { 0, 0.714, 1.55 },
				detail = { 0.054, 1.135, 2.257 },
				second = { 0, 0.532, 1.046 },
			},
			Poitrine = {
				corps = { 0, -0.067, 1.46 },
				detail = { 0.033, -0.036, 2.415 },
			},
			Cou = {
				corps = { 0, -0.47, 1.529 },
				second = { 0, -0.982, 1.267 },
			},
			Tete = {
				corps = { 0, -1.02, 1.968 },
				detail = { 0, -1.386, 1.893 },
				second = { 0, -1.256, 1.985 },
				sombre = { 0, -1.631, 1.671 },
			},
			Machoire = {
				second = { 0.004, -1.321, 1.527 },
				sombre = { -0.003, -1.448, 1.248 },
			},
			Queue1 = {
				corps = { 0, 1.73, 1.646 },
			},
			EpauleAvG = {
				corps = { 0.491, -0.304, 1.07 },
			},
			CoudeAvG = {
				corps = { 0.482, -0.325, 0.498 },
			},
			PatteAvG = {
				corps = { 0.488, -0.293, 0.162 },
				ivoire = { 0.489, -0.586, 0.078 },
				sombre = { 0.489, -0.398, 0.166 },
			},
			HancheArG = {
				corps = { 0.477, 1.351, 1.081 },
			},
			GenouArG = {
				corps = { 0.482, 1.389, 0.482 },
			},
			PatteArG = {
				corps = { 0.489, 1.281, 0.163 },
				ivoire = { 0.489, 0.986, 0.078 },
				sombre = { 0.489, 1.161, 0.179 },
			},
			EpauleAvD = {
				corps = { -0.491, -0.304, 1.07 },
			},
			CoudeAvD = {
				corps = { -0.482, -0.325, 0.498 },
			},
			PatteAvD = {
				corps = { -0.488, -0.293, 0.162 },
				ivoire = { -0.489, -0.586, 0.078 },
				sombre = { -0.489, -0.398, 0.166 },
			},
			HancheArD = {
				corps = { -0.477, 1.351, 1.081 },
			},
			GenouArD = {
				corps = { -0.482, 1.389, 0.482 },
			},
			PatteArD = {
				corps = { -0.489, 1.281, 0.163 },
				ivoire = { -0.489, 0.986, 0.078 },
				sombre = { -0.489, 1.161, 0.179 },
			},
		},
	},
	mouflon_cristallin = {
		hauteur = 3.6,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.367, 1.578 },
			Colonne = { 0, -0.353, 1.799 },
			Poitrine = { 0, -1.573, 1.827 },
			Cou = { 0, -2.792, 1.91 },
			Tete = { 0, -3.318, 1.661 },
			Machoire = { 0, -4.288, 1.55 },
			Queue1 = { 0, 0.977, 1.855 },
			Queue2 = { 0.554, 2.75, 1.134 },
			EpauleAvG = { 0.776, -2.57, 1.689 },
			CoudeAvG = { 1.829, -2.736, 1.356 },
			PatteAvG = { 1.94, -3.014, 0.22 },
			HancheArG = { 0.776, 0.367, 1.689 },
			GenouArG = { 1.829, 0.201, 1.356 },
			PatteArG = { 1.94, -0.076, 0.22 },
			EpauleAvD = { -0.776, -2.57, 1.689 },
			CoudeAvD = { -1.829, -2.736, 1.356 },
			PatteAvD = { -1.94, -3.014, 0.22 },
			HancheArD = { -0.776, 0.367, 1.689 },
			GenouArD = { -1.829, 0.201, 1.356 },
			PatteArD = { -1.94, -0.076, 0.22 },
		},
		parties = {
			Bassin = {
				corps = { 0, 0.232, 1.833 },
			},
			Colonne = {
				corps = { 0, -0.544, 1.937 },
				detail = { 0, -0.658, 1.993 },
				second = { 0, -0.962, 2.253 },
			},
			Poitrine = {
				corps = { 0, -1.949, 1.814 },
				detail = { 0, -1.905, 1.855 },
				second = { 0, -1.857, 2.866 },
			},
			Cou = {
				corps = { 0, -2.713, 1.852 },
				second = { 0, -3.092, 2.245 },
			},
			Tete = {
				corps = { 0, -3.982, 1.837 },
				detail = { 0, -4.593, 2.104 },
				second = { 0, -4.095, 2.179 },
				sombre = { 0, -5.051, 1.689 },
			},
			Machoire = {
				second = { 0.007, -4.473, 1.454 },
			},
			Queue1 = {
				corps = { 0.229, 1.657, 1.549 },
			},
			Queue2 = {
				corps = { 0.216, 3.436, 1.287 },
				detail = { 0.322, 5.225, 2.121 },
			},
			EpauleAvG = {
				corps = { 1.286, -2.637, 1.529 },
			},
			CoudeAvG = {
				corps = { 1.808, -2.765, 1.11 },
			},
			PatteAvG = {
				ivoire = { 1.94, -3.347, 0.098 },
				sombre = { 1.937, -2.953, 0.315 },
			},
			HancheArG = {
				corps = { 1.325, 0.377, 1.55 },
			},
			GenouArG = {
				corps = { 1.791, 0.185, 1.111 },
			},
			PatteArG = {
				ivoire = { 1.94, -0.41, 0.098 },
				sombre = { 1.937, -0.016, 0.314 },
			},
			EpauleAvD = {
				corps = { -1.286, -2.637, 1.529 },
			},
			CoudeAvD = {
				corps = { -1.808, -2.765, 1.11 },
			},
			PatteAvD = {
				ivoire = { -1.94, -3.347, 0.098 },
				sombre = { -1.937, -2.953, 0.315 },
			},
			HancheArD = {
				corps = { -1.325, 0.377, 1.55 },
			},
			GenouArD = {
				corps = { -1.791, 0.185, 1.111 },
			},
			PatteArD = {
				ivoire = { -1.94, -0.41, 0.098 },
				sombre = { -1.937, -0.016, 0.314 },
			},
		},
	},
	grenouille_des_neiges = {
		hauteur = 3.4,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.887, 1.758 },
			Colonne = { 0, 0.382, 1.914 },
			Poitrine = { 0, -0.473, 1.933 },
			Cou = { 0, -1.327, 1.991 },
			Tete = { 0, -1.697, 2.166 },
			Machoire = { 0, -2.376, 2.089 },
			Queue1 = { 0, 1.314, 1.953 },
			Queue2 = { 0.194, 2.246, 1.564 },
			EpauleAvG = { 0.544, -1.172, 1.681 },
			CoudeAvG = { 0.641, -1.211, 0.853 },
			PatteAvG = { 0.641, -1.25, 0.205 },
			HancheArG = { 0.544, 0.887, 1.681 },
			GenouArG = { 0.641, 1.081, 0.853 },
			PatteArG = { 0.641, 0.809, 0.205 },
			EpauleAvD = { -0.544, -1.172, 1.681 },
			CoudeAvD = { -0.641, -1.211, 0.853 },
			PatteAvD = { -0.641, -1.25, 0.205 },
			HancheArD = { -0.544, 0.887, 1.681 },
			GenouArD = { -0.641, 1.081, 0.853 },
			PatteArD = { -0.641, 0.809, 0.205 },
		},
		parties = {
			Bassin = {
				corps = { 0, 0.77, 1.963 },
			},
			Colonne = {
				corps = { 0, 0.16, 2.027 },
				detail = { -0.007, 0.482, 2.836 },
				second = { 0, -0.078, 1.367 },
			},
			Poitrine = {
				corps = { 0, -0.862, 1.909 },
				detail = { -0.008, -0.677, 2.928 },
			},
			Cou = {
				corps = { 0, -1.39, 2 },
				second = { 0, -2.061, 1.658 },
			},
			Tete = {
				corps = { 0, -2.161, 2.289 },
				detail = { 0, -2.59, 2.477 },
				second = { 0, -2.632, 2.229 },
				sombre = { 0, -2.91, 2.186 },
			},
			Machoire = {
				ivoire = { 0.002, -3.007, 2.237 },
				second = { 0.005, -2.505, 2.021 },
			},
			Queue1 = {
				second = { 0.068, 1.628, 1.815 },
			},
			Queue2 = {
				second = { 0.332, 2.542, 2.067 },
			},
			EpauleAvG = {
				corps = { 0.643, -1.174, 1.4 },
			},
			CoudeAvG = {
				corps = { 0.648, -1.205, 0.692 },
			},
			PatteAvG = {
				corps = { 0.647, -1.168, 0.185 },
				ivoire = { 0.641, -1.542, 0.1 },
				sombre = { 0.641, -1.27, 0.235 },
			},
			HancheArG = {
				corps = { 0.622, 0.988, 1.414 },
			},
			GenouArG = {
				corps = { 0.648, 1.025, 0.667 },
			},
			PatteArG = {
				corps = { 0.64, 0.913, 0.18 },
				ivoire = { 0.641, 0.517, 0.1 },
				sombre = { 0.641, 0.813, 0.23 },
			},
			EpauleAvD = {
				corps = { -0.643, -1.174, 1.4 },
			},
			CoudeAvD = {
				corps = { -0.648, -1.205, 0.692 },
			},
			PatteAvD = {
				corps = { -0.647, -1.168, 0.185 },
				ivoire = { -0.641, -1.542, 0.1 },
				sombre = { -0.641, -1.27, 0.235 },
			},
			HancheArD = {
				corps = { -0.622, 0.988, 1.414 },
			},
			GenouArD = {
				corps = { -0.648, 1.025, 0.667 },
			},
			PatteArD = {
				corps = { -0.64, 0.913, 0.18 },
				ivoire = { -0.641, 0.517, 0.1 },
				sombre = { -0.641, 0.813, 0.23 },
			},
		},
	},
	lionne_de_la_couronne = {
		hauteur = 2.1,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.919, 0.973 },
			Colonne = { 0, 0.639, 1.059 },
			Poitrine = { 0, 0.167, 1.07 },
			Cou = { 0, -0.306, 1.102 },
			Tete = { 0, -0.51, 1.199 },
			Machoire = { 0, -0.885, 1.156 },
			Queue1 = { 0, 1.155, 1.081 },
			Queue2 = { 0, 1.262, 1.199 },
			EpauleAvG = { 0.301, -0.22, 0.931 },
			CoudeAvG = { 0.354, -0.241, 0.473 },
			PatteAvG = { 0.354, -0.263, 0.114 },
			HancheArG = { 0.301, 0.919, 0.931 },
			GenouArG = { 0.354, 1.026, 0.473 },
			PatteArG = { 0.354, 0.876, 0.114 },
			EpauleAvD = { -0.301, -0.22, 0.931 },
			CoudeAvD = { -0.354, -0.241, 0.473 },
			PatteAvD = { -0.354, -0.263, 0.114 },
			HancheArD = { -0.301, 0.919, 0.931 },
			GenouArD = { -0.354, 1.026, 0.473 },
			PatteArD = { -0.354, 0.876, 0.114 },
		},
		parties = {
			Bassin = {
				corps = { 0, 0.854, 1.087 },
			},
			Colonne = {
				corps = { 0, 0.517, 1.122 },
				detail = { 0.039, 0.815, 1.634 },
				second = { 0, 0.385, 0.757 },
			},
			Poitrine = {
				corps = { 0, -0.048, 1.057 },
				detail = { -0.005, -0.011, 1.73 },
			},
			Cou = {
				corps = { 0, -0.34, 1.107 },
				second = { 0, -0.711, 0.918 },
			},
			Tete = {
				corps = { 0, -0.739, 1.425 },
				detail = { 0, -1.003, 1.371 },
				second = { 0, -0.91, 1.438 },
				sombre = { 0, -1.181, 1.21 },
			},
			Machoire = {
				second = { 0.003, -0.957, 1.105 },
			},
			Queue1 = {
				corps = { 0, 1.253, 1.192 },
			},
			EpauleAvG = {
				corps = { 0.356, -0.22, 0.775 },
			},
			CoudeAvG = {
				corps = { 0.349, -0.236, 0.361 },
			},
			PatteAvG = {
				corps = { 0.353, -0.212, 0.117 },
				ivoire = { 0.354, -0.424, 0.056 },
				sombre = { 0.354, -0.288, 0.12 },
			},
			HancheArG = {
				corps = { 0.345, 0.978, 0.783 },
			},
			GenouArG = {
				corps = { 0.349, 1.006, 0.349 },
			},
			PatteArG = {
				corps = { 0.354, 0.928, 0.118 },
				ivoire = { 0.354, 0.714, 0.056 },
				sombre = { 0.354, 0.841, 0.13 },
			},
			EpauleAvD = {
				corps = { -0.356, -0.22, 0.775 },
			},
			CoudeAvD = {
				corps = { -0.349, -0.236, 0.361 },
			},
			PatteAvD = {
				corps = { -0.353, -0.212, 0.117 },
				ivoire = { -0.354, -0.424, 0.056 },
				sombre = { -0.354, -0.288, 0.12 },
			},
			HancheArD = {
				corps = { -0.345, 0.978, 0.783 },
			},
			GenouArD = {
				corps = { -0.349, 1.006, 0.349 },
			},
			PatteArD = {
				corps = { -0.354, 0.928, 0.118 },
				ivoire = { -0.354, 0.714, 0.056 },
				sombre = { -0.354, 0.841, 0.13 },
			},
		},
	},
	lynx_des_congeres = {
		hauteur = 2.7,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.608, 1.025 },
			Colonne = { 0, 0.315, 1.115 },
			Poitrine = { 0, -0.183, 1.126 },
			Cou = { 0, -0.68, 1.16 },
			Tete = { 0, -0.894, 1.262 },
			Machoire = { 0, -1.29, 1.217 },
			Queue1 = { 0, 0.857, 1.138 },
			Queue2 = { 0, 1.241, 1.307 },
			EpauleAvG = { 0.316, -0.589, 0.979 },
			CoudeAvG = { 0.373, -0.612, 0.498 },
			PatteAvG = { 0.373, -0.635, 0.12 },
			HancheArG = { 0.316, 0.608, 0.979 },
			GenouArG = { 0.373, 0.721, 0.498 },
			PatteArG = { 0.373, 0.563, 0.12 },
			EpauleAvD = { -0.316, -0.589, 0.979 },
			CoudeAvD = { -0.373, -0.612, 0.498 },
			PatteAvD = { -0.373, -0.635, 0.12 },
			HancheArD = { -0.316, 0.608, 0.979 },
			GenouArD = { -0.373, 0.721, 0.498 },
			PatteArD = { -0.373, 0.563, 0.12 },
		},
		parties = {
			Bassin = {
				corps = { 0, 0.54, 1.144 },
			},
			Colonne = {
				corps = { 0, 0.186, 1.181 },
				second = { 0, 0.047, 0.797 },
			},
			Poitrine = {
				corps = { 0, -0.409, 1.112 },
			},
			Cou = {
				corps = { 0, -0.716, 1.165 },
				second = { 0, -1.107, 0.966 },
			},
			Tete = {
				corps = { 0, -1.136, 1.616 },
				ivoire = { 0, -1.414, 1.443 },
				second = { 0, -1.212, 1.911 },
				sombre = { 0, -1.601, 1.328 },
			},
			Machoire = {
				second = { 0.003, -1.365, 1.163 },
			},
			Queue1 = {
				corps = { 0, 1.189, 1.328 },
			},
			Queue2 = {
				corps = { 0, 1.545, 1.456 },
				second = { 0, 1.738, 1.557 },
			},
			EpauleAvG = {
				corps = { 0.374, -0.59, 0.816 },
			},
			CoudeAvG = {
				corps = { 0.367, -0.606, 0.38 },
			},
			PatteAvG = {
				corps = { 0.372, -0.582, 0.124 },
				ivoire = { 0.373, -0.804, 0.059 },
				sombre = { 0.373, -0.661, 0.127 },
			},
			HancheArG = {
				corps = { 0.364, 0.671, 0.824 },
			},
			GenouArG = {
				corps = { 0.367, 0.701, 0.368 },
			},
			PatteArG = {
				corps = { 0.373, 0.618, 0.124 },
				ivoire = { 0.373, 0.393, 0.059 },
				sombre = { 0.373, 0.527, 0.137 },
			},
			EpauleAvD = {
				corps = { -0.374, -0.59, 0.816 },
			},
			CoudeAvD = {
				corps = { -0.367, -0.606, 0.38 },
			},
			PatteAvD = {
				corps = { -0.372, -0.582, 0.124 },
				ivoire = { -0.373, -0.804, 0.059 },
				sombre = { -0.373, -0.661, 0.127 },
			},
			HancheArD = {
				corps = { -0.364, 0.671, 0.824 },
			},
			GenouArD = {
				corps = { -0.367, 0.701, 0.368 },
			},
			PatteArD = {
				corps = { -0.373, 0.618, 0.124 },
				ivoire = { -0.373, 0.393, 0.059 },
				sombre = { -0.373, 0.527, 0.137 },
			},
		},
	},
	salamandre = {
		hauteur = 2.8,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.262, 1.127 },
			Colonne = { 0, -0.252, 1.285 },
			Poitrine = { 0, -1.123, 1.305 },
			Cou = { 0, -1.994, 1.365 },
			Tete = { 0, -2.37, 1.186 },
			Machoire = { 0, -3.063, 1.107 },
			Queue1 = { 0, 0.698, 1.325 },
			Queue2 = { 0.396, 1.965, 0.81 },
			EpauleAvG = { 0.554, -1.836, 1.206 },
			CoudeAvG = { 1.306, -1.955, 0.969 },
			PatteAvG = { 1.386, -2.153, 0.157 },
			HancheArG = { 0.554, 0.262, 1.206 },
			GenouArG = { 1.306, 0.144, 0.969 },
			PatteArG = { 1.386, -0.054, 0.157 },
			EpauleAvD = { -0.554, -1.836, 1.206 },
			CoudeAvD = { -1.306, -1.955, 0.969 },
			PatteAvD = { -1.386, -2.153, 0.157 },
			HancheArD = { -0.554, 0.262, 1.206 },
			GenouArD = { -1.306, 0.144, 0.969 },
			PatteArD = { -1.386, -0.054, 0.157 },
		},
		parties = {
			Bassin = {
				corps = { 0, 0.166, 1.31 },
			},
			Colonne = {
				corps = { 0, -0.388, 1.384 },
				detail = { -0.007, -0.15, 2.226 },
				second = { 0, -0.687, 0.828 },
				sombre = { 0, -0.136, 2.106 },
			},
			Poitrine = {
				corps = { 0, -1.392, 1.296 },
				detail = { -0.009, -1.331, 2.319 },
				sombre = { 0, -1.502, 2.106 },
			},
			Cou = {
				corps = { 0, -1.938, 1.323 },
				second = { 0, -2.742, 1.024 },
			},
			Tete = {
				corps = { 0, -2.844, 1.312 },
				detail = { 0, -3.281, 1.503 },
				second = { 0, -3.324, 1.25 },
				sombre = { 0, -3.607, 1.207 },
			},
			Machoire = {
				second = { 0.005, -3.195, 1.038 },
			},
			Queue1 = {
				corps = { 0.164, 1.184, 1.106 },
			},
			Queue2 = {
				corps = { 0.154, 2.454, 0.919 },
				detail = { 0.23, 3.732, 1.515 },
			},
			EpauleAvG = {
				corps = { 0.918, -1.884, 1.092 },
			},
			CoudeAvG = {
				corps = { 1.292, -1.975, 0.793 },
			},
			PatteAvG = {
				ivoire = { 1.385, -2.391, 0.07 },
				sombre = { 1.384, -2.11, 0.225 },
			},
			HancheArG = {
				corps = { 0.947, 0.269, 1.107 },
			},
			GenouArG = {
				corps = { 1.279, 0.132, 0.793 },
			},
			PatteArG = {
				ivoire = { 1.385, -0.293, 0.07 },
				sombre = { 1.384, -0.011, 0.224 },
			},
			EpauleAvD = {
				corps = { -0.918, -1.884, 1.092 },
			},
			CoudeAvD = {
				corps = { -1.292, -1.975, 0.793 },
			},
			PatteAvD = {
				ivoire = { -1.386, -2.391, 0.07 },
				sombre = { -1.384, -2.11, 0.225 },
			},
			HancheArD = {
				corps = { -0.947, 0.269, 1.107 },
			},
			GenouArD = {
				corps = { -1.279, 0.132, 0.793 },
			},
			PatteArD = {
				ivoire = { -1.386, -0.293, 0.07 },
				sombre = { -1.384, -0.011, 0.224 },
			},
		},
	},
	loup_rose = {
		hauteur = 3,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.958, 1.614 },
			Colonne = { 0, 0.496, 1.756 },
			Poitrine = { 0, -0.288, 1.774 },
			Cou = { 0, -1.071, 1.827 },
			Tete = { 0, -1.409, 1.988 },
			Machoire = { 0, -2.032, 1.916 },
			Queue1 = { 0, 1.35, 1.792 },
			Queue2 = { 0, 1.955, 2.059 },
			EpauleAvG = { 0.498, -0.928, 1.543 },
			CoudeAvG = { 0.587, -0.964, 0.784 },
			PatteAvG = { 0.587, -1, 0.19 },
			HancheArG = { 0.498, 0.958, 1.543 },
			GenouArG = { 0.587, 1.136, 0.784 },
			PatteArG = { 0.587, 0.887, 0.19 },
			EpauleAvD = { -0.498, -0.928, 1.543 },
			CoudeAvD = { -0.587, -0.964, 0.784 },
			PatteAvD = { -0.587, -1, 0.19 },
			HancheArD = { -0.498, 0.958, 1.543 },
			GenouArD = { -0.587, 1.136, 0.784 },
			PatteArD = { -0.587, 0.887, 0.19 },
		},
		parties = {
			Bassin = {
				corps = { 0, 0.851, 1.801 },
			},
			Colonne = {
				corps = { 0, 0.293, 1.86 },
				second = { 0, 0.075, 1.255 },
			},
			Poitrine = {
				corps = { 0, -0.644, 1.752 },
			},
			Cou = {
				corps = { 0, -1.128, 1.835 },
				second = { 0, -1.743, 1.522 },
			},
			Tete = {
				corps = { 0, -1.789, 2.362 },
				ivoire = { 0, -2.156, 2.013 },
				second = { 0, -2.072, 2.383 },
				sombre = { 0, -2.522, 2.092 },
			},
			Machoire = {
				ivoire = { 0, -2.13, 1.845 },
				second = { 0.004, -2.15, 1.833 },
			},
			Queue1 = {
				corps = { 0, 1.873, 2.092 },
			},
			Queue2 = {
				corps = { 0, 2.433, 2.294 },
				second = { 0, 2.738, 2.452 },
			},
			EpauleAvG = {
				corps = { 0.59, -0.93, 1.285 },
			},
			CoudeAvG = {
				corps = { 0.578, -0.955, 0.598 },
			},
			PatteAvG = {
				corps = { 0.585, -0.916, 0.195 },
				ivoire = { 0.587, -1.267, 0.093 },
				sombre = { 0.587, -1.042, 0.199 },
			},
			HancheArG = {
				corps = { 0.573, 1.058, 1.298 },
			},
			GenouArG = {
				corps = { 0.578, 1.103, 0.579 },
			},
			PatteArG = {
				corps = { 0.587, 0.974, 0.196 },
				ivoire = { 0.587, 0.62, 0.093 },
				sombre = { 0.587, 0.829, 0.215 },
			},
			EpauleAvD = {
				corps = { -0.59, -0.93, 1.285 },
			},
			CoudeAvD = {
				corps = { -0.578, -0.955, 0.598 },
			},
			PatteAvD = {
				corps = { -0.585, -0.916, 0.195 },
				ivoire = { -0.588, -1.267, 0.093 },
				sombre = { -0.587, -1.042, 0.199 },
			},
			HancheArD = {
				corps = { -0.573, 1.058, 1.298 },
			},
			GenouArD = {
				corps = { -0.578, 1.103, 0.579 },
			},
			PatteArD = {
				corps = { -0.587, 0.974, 0.196 },
				ivoire = { -0.588, 0.62, 0.093 },
				sombre = { -0.587, 0.829, 0.215 },
			},
		},
	},
	pangolin_des_forges = {
		hauteur = 2.5,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.649, 1.293 },
			Colonne = { 0, 0.278, 1.407 },
			Poitrine = { 0, -0.35, 1.421 },
			Cou = { 0, -0.979, 1.464 },
			Tete = { 0, -1.25, 1.593 },
			Machoire = { 0, -1.75, 1.536 },
			Queue1 = { 0, 0.964, 1.436 },
			Queue2 = { 0.143, 1.649, 1.15 },
			EpauleAvG = { 0.4, -0.864, 1.236 },
			CoudeAvG = { 0.471, -0.893, 0.627 },
			PatteAvG = { 0.471, -0.921, 0.15 },
			HancheArG = { 0.4, 0.649, 1.236 },
			GenouArG = { 0.471, 0.792, 0.627 },
			PatteArG = { 0.471, 0.592, 0.15 },
			EpauleAvD = { -0.4, -0.864, 1.236 },
			CoudeAvD = { -0.471, -0.893, 0.627 },
			PatteAvD = { -0.471, -0.921, 0.15 },
			HancheArD = { -0.4, 0.649, 1.236 },
			GenouArD = { -0.471, 0.792, 0.627 },
			PatteArD = { -0.471, 0.592, 0.15 },
		},
		parties = {
			Bassin = {
				corps = { 0, 0.563, 1.443 },
			},
			Colonne = {
				corps = { 0, 0.115, 1.491 },
				detail = { -0.005, 0.352, 2.086 },
				second = { 0, -0.06, 1.005 },
			},
			Poitrine = {
				corps = { 0, -0.637, 1.404 },
				detail = { -0.006, -0.5, 2.153 },
			},
			Cou = {
				corps = { 0, -1.025, 1.471 },
				second = { 0, -1.518, 1.219 },
			},
			Tete = {
				corps = { 0, -1.592, 1.683 },
				detail = { 0, -1.907, 1.821 },
				ivoire = { 0, -1.828, 1.379 },
				second = { 0, -1.938, 1.639 },
				sombre = { 0, -2.143, 1.607 },
			},
			Machoire = {
				ivoire = { 0, -1.828, 1.479 },
				second = { 0.004, -1.845, 1.486 },
			},
			Queue1 = {
				second = { 0.05, 1.194, 1.335 },
			},
			Queue2 = {
				second = { 0.244, 1.867, 1.52 },
			},
			EpauleAvG = {
				corps = { 0.473, -0.866, 1.029 },
			},
			CoudeAvG = {
				corps = { 0.477, -0.889, 0.509 },
			},
			PatteAvG = {
				corps = { 0.476, -0.862, 0.136 },
				ivoire = { 0.471, -1.136, 0.073 },
				sombre = { 0.471, -0.936, 0.173 },
			},
			HancheArG = {
				corps = { 0.458, 0.724, 1.04 },
			},
			GenouArG = {
				corps = { 0.477, 0.751, 0.49 },
			},
			PatteArG = {
				corps = { 0.471, 0.669, 0.133 },
				ivoire = { 0.471, 0.378, 0.073 },
				sombre = { 0.471, 0.596, 0.169 },
			},
			EpauleAvD = {
				corps = { -0.473, -0.866, 1.029 },
			},
			CoudeAvD = {
				corps = { -0.477, -0.889, 0.509 },
			},
			PatteAvD = {
				corps = { -0.476, -0.862, 0.136 },
				ivoire = { -0.471, -1.136, 0.073 },
				sombre = { -0.471, -0.936, 0.173 },
			},
			HancheArD = {
				corps = { -0.458, 0.724, 1.04 },
			},
			GenouArD = {
				corps = { -0.477, 0.751, 0.49 },
			},
			PatteArD = {
				corps = { -0.471, 0.669, 0.133 },
				ivoire = { -0.471, 0.378, 0.073 },
				sombre = { -0.471, 0.596, 0.169 },
			},
		},
	},
	loutre_incandescente = {
		hauteur = 3.1,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 1.395, 1.476 },
			Colonne = { 0, 0.972, 1.606 },
			Poitrine = { 0, 0.256, 1.622 },
			Cou = { 0, -0.46, 1.671 },
			Tete = { 0, -0.769, 1.817 },
			Machoire = { 0, -1.339, 1.752 },
			Queue1 = { 0, 1.753, 1.638 },
			Queue2 = { 0, 1.916, 1.817 },
			EpauleAvG = { 0.456, -0.33, 1.41 },
			CoudeAvG = { 0.537, -0.363, 0.717 },
			PatteAvG = { 0.537, -0.395, 0.174 },
			HancheArG = { 0.456, 1.395, 1.41 },
			GenouArG = { 0.537, 1.558, 0.717 },
			PatteArG = { 0.537, 1.33, 0.174 },
			EpauleAvD = { -0.456, -0.33, 1.41 },
			CoudeAvD = { -0.537, -0.363, 0.717 },
			PatteAvD = { -0.537, -0.395, 0.174 },
			HancheArD = { -0.456, 1.395, 1.41 },
			GenouArD = { -0.537, 1.558, 0.717 },
			PatteArD = { -0.537, 1.33, 0.174 },
		},
		parties = {
			Bassin = {
				corps = { 0, 1.297, 1.647 },
			},
			Colonne = {
				corps = { 0, 0.786, 1.701 },
				second = { 0, 0.587, 1.148 },
			},
			Poitrine = {
				corps = { 0, -0.07, 1.602 },
			},
			Cou = {
				corps = { 0, -0.513, 1.678 },
				second = { 0, -1.075, 1.391 },
			},
			Tete = {
				corps = { 0, -1.117, 2.328 },
				ivoire = { 0, -1.452, 1.84 },
				second = { 0, -1.375, 2.358 },
				sombre = { 0, -1.787, 1.913 },
			},
			Machoire = {
				ivoire = { 0.002, -1.7, 1.877 },
				second = { 0.004, -1.447, 1.676 },
			},
			Queue1 = {
				corps = { 0, 1.902, 1.807 },
			},
			EpauleAvG = {
				corps = { 0.539, -0.331, 1.175 },
			},
			CoudeAvG = {
				corps = { 0.529, -0.354, 0.547 },
			},
			PatteAvG = {
				corps = { 0.535, -0.319, 0.178 },
				ivoire = { 0.537, -0.64, 0.085 },
				sombre = { 0.537, -0.434, 0.182 },
			},
			HancheArG = {
				corps = { 0.524, 1.486, 1.187 },
			},
			GenouArG = {
				corps = { 0.529, 1.528, 0.53 },
			},
			PatteArG = {
				corps = { 0.537, 1.409, 0.179 },
				ivoire = { 0.537, 1.085, 0.085 },
				sombre = { 0.537, 1.277, 0.197 },
			},
			EpauleAvD = {
				corps = { -0.539, -0.331, 1.175 },
			},
			CoudeAvD = {
				corps = { -0.529, -0.354, 0.547 },
			},
			PatteAvD = {
				corps = { -0.535, -0.319, 0.178 },
				ivoire = { -0.537, -0.64, 0.085 },
				sombre = { -0.537, -0.434, 0.182 },
			},
			HancheArD = {
				corps = { -0.524, 1.486, 1.187 },
			},
			GenouArD = {
				corps = { -0.529, 1.528, 0.53 },
			},
			PatteArD = {
				corps = { -0.537, 1.409, 0.179 },
				ivoire = { -0.537, 1.085, 0.085 },
				sombre = { -0.537, 1.277, 0.197 },
			},
		},
	},
	chat_incandescent = {
		hauteur = 2.1,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.238, 1.024 },
			Colonne = { 0, -0.229, 1.167 },
			Poitrine = { 0, -1.02, 1.185 },
			Cou = { 0, -1.811, 1.239 },
			Tete = { 0, -2.153, 1.078 },
			Machoire = { 0, -2.782, 1.006 },
			Queue1 = { 0, 0.634, 1.203 },
			Queue2 = { 0.36, 1.784, 0.736 },
			EpauleAvG = { 0.503, -1.667, 1.096 },
			CoudeAvG = { 1.187, -1.775, 0.88 },
			PatteAvG = { 1.258, -1.955, 0.143 },
			HancheArG = { 0.503, 0.238, 1.096 },
			GenouArG = { 1.187, 0.13, 0.88 },
			PatteArG = { 1.258, -0.049, 0.143 },
			EpauleAvD = { -0.503, -1.667, 1.096 },
			CoudeAvD = { -1.187, -1.775, 0.88 },
			PatteAvD = { -1.258, -1.955, 0.143 },
			HancheArD = { -0.503, 0.238, 1.096 },
			GenouArD = { -1.187, 0.13, 0.88 },
			PatteArD = { -1.258, -0.049, 0.143 },
		},
		parties = {
			Bassin = {
				corps = { 0, 0.15, 1.189 },
			},
			Colonne = {
				corps = { 0, -0.353, 1.257 },
				second = { 0, -0.624, 0.752 },
			},
			Poitrine = {
				corps = { 0, -1.264, 1.177 },
			},
			Cou = {
				corps = { 0, -1.76, 1.201 },
				second = { 0, -2.49, 0.93 },
			},
			Tete = {
				corps = { 0, -2.537, 1.456 },
				ivoire = { 0, -2.907, 1.103 },
				second = { 0, -2.823, 1.477 },
				sombre = { 0, -3.277, 1.183 },
			},
			Machoire = {
				ivoire = { 0, -2.881, 0.934 },
				second = { 0.004, -2.901, 0.921 },
			},
			Queue1 = {
				corps = { 0.149, 1.075, 1.005 },
			},
			Queue2 = {
				corps = { 0.14, 2.229, 0.835 },
				detail = { 0.209, 3.39, 1.376 },
			},
			EpauleAvG = {
				corps = { 0.834, -1.711, 0.992 },
			},
			CoudeAvG = {
				corps = { 1.173, -1.794, 0.72 },
			},
			PatteAvG = {
				ivoire = { 1.258, -2.171, 0.063 },
				sombre = { 1.257, -1.916, 0.204 },
			},
			HancheArG = {
				corps = { 0.86, 0.245, 1.006 },
			},
			GenouArG = {
				corps = { 1.162, 0.12, 0.721 },
			},
			PatteArG = {
				ivoire = { 1.258, -0.266, 0.063 },
				sombre = { 1.257, -0.01, 0.204 },
			},
			EpauleAvD = {
				corps = { -0.834, -1.711, 0.992 },
			},
			CoudeAvD = {
				corps = { -1.173, -1.794, 0.72 },
			},
			PatteAvD = {
				ivoire = { -1.259, -2.171, 0.063 },
				sombre = { -1.257, -1.916, 0.204 },
			},
			HancheArD = {
				corps = { -0.86, 0.245, 1.006 },
			},
			GenouArD = {
				corps = { -1.162, 0.12, 0.721 },
			},
			PatteArD = {
				ivoire = { -1.259, -0.266, 0.063 },
				sombre = { -1.257, -0.01, 0.204 },
			},
		},
	},
	crapaud_des_cendres = {
		hauteur = 2.3,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 1.061, 1.124 },
			Colonne = { 0, 0.738, 1.223 },
			Poitrine = { 0, 0.193, 1.236 },
			Cou = { 0, -0.353, 1.273 },
			Tete = { 0, -0.588, 1.385 },
			Machoire = { 0, -1.022, 1.335 },
			Queue1 = { 0, 1.333, 1.248 },
			Queue2 = { 0, 1.457, 1.385 },
			EpauleAvG = { 0.347, -0.254, 1.075 },
			CoudeAvG = { 0.409, -0.278, 0.546 },
			PatteAvG = { 0.409, -0.303, 0.132 },
			HancheArG = { 0.347, 1.061, 1.075 },
			GenouArG = { 0.409, 1.185, 0.546 },
			PatteArG = { 0.409, 1.011, 0.132 },
			EpauleAvD = { -0.347, -0.254, 1.075 },
			CoudeAvD = { -0.409, -0.278, 0.546 },
			PatteAvD = { -0.409, -0.303, 0.132 },
			HancheArD = { -0.347, 1.061, 1.075 },
			GenouArD = { -0.409, 1.185, 0.546 },
			PatteArD = { -0.409, 1.011, 0.132 },
		},
		parties = {
			Bassin = {
				corps = { 0, 0.986, 1.255 },
			},
			Colonne = {
				corps = { 0, 0.597, 1.296 },
				second = { 0, 0.445, 0.874 },
			},
			Poitrine = {
				corps = { 0, -0.056, 1.221 },
			},
			Cou = {
				corps = { 0, -0.393, 1.278 },
				second = { 0, -0.821, 1.06 },
			},
			Tete = {
				corps = { 0, -0.885, 1.463 },
				ivoire = { 0, -0.617, 1.899 },
				second = { 0, -1.186, 1.425 },
				sombre = { 0, -1.363, 1.457 },
			},
			Machoire = {
				second = { 0.003, -1.105, 1.292 },
				sombre = { -0.003, -1.211, 1.044 },
			},
			Queue1 = {
				corps = { 0, 1.447, 1.376 },
			},
			EpauleAvG = {
				corps = { 0.411, -0.254, 0.895 },
			},
			CoudeAvG = {
				corps = { 0.403, -0.272, 0.417 },
			},
			PatteAvG = {
				corps = { 0.408, -0.245, 0.136 },
				ivoire = { 0.409, -0.49, 0.065 },
				sombre = { 0.409, -0.333, 0.139 },
			},
			HancheArG = {
				corps = { 0.399, 1.13, 0.904 },
			},
			GenouArG = {
				corps = { 0.403, 1.162, 0.403 },
			},
			PatteArG = {
				corps = { 0.409, 1.071, 0.136 },
				ivoire = { 0.409, 0.825, 0.065 },
				sombre = { 0.409, 0.971, 0.15 },
			},
			EpauleAvD = {
				corps = { -0.411, -0.254, 0.895 },
			},
			CoudeAvD = {
				corps = { -0.403, -0.272, 0.417 },
			},
			PatteAvD = {
				corps = { -0.408, -0.245, 0.136 },
				ivoire = { -0.409, -0.49, 0.065 },
				sombre = { -0.409, -0.333, 0.139 },
			},
			HancheArD = {
				corps = { -0.399, 1.13, 0.904 },
			},
			GenouArD = {
				corps = { -0.403, 1.162, 0.403 },
			},
			PatteArD = {
				corps = { -0.409, 1.071, 0.136 },
				ivoire = { -0.409, 0.825, 0.065 },
				sombre = { -0.409, 0.971, 0.15 },
			},
		},
	},
	lezard_du_magma = {
		hauteur = 2.9,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.281, 1.19 },
			Colonne = { 0, -0.263, 1.357 },
			Poitrine = { 0, -1.182, 1.378 },
			Cou = { 0, -2.102, 1.441 },
			Tete = { 0, -2.499, 1.253 },
			Machoire = { 0, -3.231, 1.169 },
			Queue1 = { 0, 0.741, 1.399 },
			Queue2 = { 0.418, 2.078, 0.856 },
			EpauleAvG = { 0.585, -1.935, 1.274 },
			CoudeAvG = { 1.38, -2.06, 1.023 },
			PatteAvG = { 1.463, -2.269, 0.166 },
			HancheArG = { 0.585, 0.281, 1.274 },
			GenouArG = { 1.38, 0.155, 1.023 },
			PatteArG = { 1.463, -0.054, 0.166 },
			EpauleAvD = { -0.585, -1.935, 1.274 },
			CoudeAvD = { -1.38, -2.06, 1.023 },
			PatteAvD = { -1.463, -2.269, 0.166 },
			HancheArD = { -0.585, 0.281, 1.274 },
			GenouArD = { -1.38, 0.155, 1.023 },
			PatteArD = { -1.463, -0.054, 0.166 },
		},
		parties = {
			Bassin = {
				corps = { 0, 0.179, 1.383 },
			},
			Colonne = {
				corps = { 0, -0.407, 1.461 },
				second = { 0, -0.722, 0.874 },
			},
			Poitrine = {
				corps = { 0, -1.466, 1.368 },
			},
			Cou = {
				corps = { 0, -2.043, 1.397 },
				second = { 0, -2.892, 1.082 },
			},
			Tete = {
				corps = { 0, -2.946, 1.908 },
				ivoire = { 0, -3.461, 1.587 },
				second = { 0, -3.277, 1.947 },
				sombre = { 0, -3.806, 1.375 },
			},
			Machoire = {
				ivoire = { 0.003, -3.909, 1.329 },
				second = { 0.005, -3.37, 1.071 },
			},
			Queue1 = {
				corps = { 0.173, 1.254, 1.168 },
			},
			Queue2 = {
				corps = { 0.163, 2.596, 0.971 },
				detail = { 0.243, 3.945, 1.6 },
			},
			EpauleAvG = {
				corps = { 0.97, -1.985, 1.153 },
			},
			CoudeAvG = {
				corps = { 1.364, -2.082, 0.837 },
			},
			PatteAvG = {
				ivoire = { 1.463, -2.521, 0.074 },
				sombre = { 1.461, -2.224, 0.238 },
			},
			HancheArG = {
				corps = { 1, 0.288, 1.169 },
			},
			GenouArG = {
				corps = { 1.351, 0.143, 0.838 },
			},
			PatteArG = {
				ivoire = { 1.463, -0.305, 0.074 },
				sombre = { 1.461, -0.008, 0.237 },
			},
			EpauleAvD = {
				corps = { -0.97, -1.985, 1.153 },
			},
			CoudeAvD = {
				corps = { -1.364, -2.082, 0.837 },
			},
			PatteAvD = {
				ivoire = { -1.463, -2.521, 0.074 },
				sombre = { -1.461, -2.224, 0.238 },
			},
			HancheArD = {
				corps = { -1, 0.288, 1.169 },
			},
			GenouArD = {
				corps = { -1.351, 0.143, 0.838 },
			},
			PatteArD = {
				ivoire = { -1.463, -0.305, 0.074 },
				sombre = { -1.461, -0.008, 0.237 },
			},
		},
	},
	lion_de_braise = {
		hauteur = 2.7,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 1.181, 1.252 },
			Colonne = { 0, 0.822, 1.362 },
			Poitrine = { 0, 0.215, 1.376 },
			Cou = { 0, -0.393, 1.417 },
			Tete = { 0, -0.655, 1.542 },
			Machoire = { 0, -1.138, 1.486 },
			Queue1 = { 0, 1.485, 1.39 },
			Queue2 = { 0, 1.623, 1.542 },
			EpauleAvG = { 0.387, -0.282, 1.196 },
			CoudeAvG = { 0.456, -0.31, 0.608 },
			PatteAvG = { 0.456, -0.338, 0.147 },
			HancheArG = { 0.387, 1.181, 1.196 },
			GenouArG = { 0.456, 1.319, 0.608 },
			PatteArG = { 0.456, 1.126, 0.147 },
			EpauleAvD = { -0.387, -0.282, 1.196 },
			CoudeAvD = { -0.456, -0.31, 0.608 },
			PatteAvD = { -0.456, -0.338, 0.147 },
			HancheArD = { -0.387, 1.181, 1.196 },
			GenouArD = { -0.456, 1.319, 0.608 },
			PatteArD = { -0.456, 1.126, 0.147 },
		},
		parties = {
			Bassin = {
				corps = { 0, 1.098, 1.397 },
			},
			Colonne = {
				corps = { 0, 0.665, 1.443 },
				detail = { 0.05, 1.057, 2.101 },
				second = { 0, 0.496, 1.548 },
			},
			Poitrine = {
				corps = { 0, -0.062, 1.359 },
				detail = { 0.031, -0.034, 2.249 },
				second = { 0, 0.073, 2 },
			},
			Cou = {
				corps = { 0, -0.438, 1.423 },
				second = { 0, -0.543, 1.673 },
			},
			Tete = {
				corps = { 0, -0.95, 1.832 },
				detail = { 0, -1.29, 1.762 },
				second = { 0, -1.042, 1.848 },
				sombre = { 0, -1.518, 1.556 },
			},
			Machoire = {
				second = { 0.003, -1.23, 1.421 },
			},
			Queue1 = {
				corps = { 0, 1.611, 1.532 },
			},
			EpauleAvG = {
				corps = { 0.458, -0.283, 0.996 },
			},
			CoudeAvG = {
				corps = { 0.449, -0.303, 0.464 },
			},
			PatteAvG = {
				corps = { 0.454, -0.273, 0.151 },
				ivoire = { 0.455, -0.545, 0.072 },
				sombre = { 0.456, -0.37, 0.155 },
			},
			HancheArG = {
				corps = { 0.444, 1.258, 1.007 },
			},
			GenouArG = {
				corps = { 0.448, 1.293, 0.449 },
			},
			PatteArG = {
				corps = { 0.456, 1.193, 0.152 },
				ivoire = { 0.455, 0.918, 0.072 },
				sombre = { 0.456, 1.081, 0.167 },
			},
			EpauleAvD = {
				corps = { -0.458, -0.283, 0.996 },
			},
			CoudeAvD = {
				corps = { -0.449, -0.303, 0.464 },
			},
			PatteAvD = {
				corps = { -0.454, -0.273, 0.151 },
				ivoire = { -0.456, -0.545, 0.072 },
				sombre = { -0.456, -0.37, 0.155 },
			},
			HancheArD = {
				corps = { -0.444, 1.258, 1.007 },
			},
			GenouArD = {
				corps = { -0.448, 1.293, 0.449 },
			},
			PatteArD = {
				corps = { -0.456, 1.193, 0.152 },
				ivoire = { -0.456, 0.918, 0.072 },
				sombre = { -0.456, 1.081, 0.167 },
			},
		},
	},
	tigre_du_magma = {
		hauteur = 2.4,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.859, 0.911 },
			Colonne = { 0, 0.598, 0.991 },
			Poitrine = { 0, 0.156, 1.001 },
			Cou = { 0, -0.286, 1.031 },
			Tete = { 0, -0.477, 1.122 },
			Machoire = { 0, -0.828, 1.081 },
			Queue1 = { 0, 1.08, 1.011 },
			Queue2 = { 0, 1.181, 1.122 },
			EpauleAvG = { 0.281, -0.205, 0.871 },
			CoudeAvG = { 0.331, -0.226, 0.443 },
			PatteAvG = { 0.331, -0.246, 0.107 },
			HancheArG = { 0.281, 0.859, 0.871 },
			GenouArG = { 0.331, 0.96, 0.443 },
			PatteArG = { 0.331, 0.819, 0.107 },
			EpauleAvD = { -0.281, -0.205, 0.871 },
			CoudeAvD = { -0.331, -0.226, 0.443 },
			PatteAvD = { -0.331, -0.246, 0.107 },
			HancheArD = { -0.281, 0.859, 0.871 },
			GenouArD = { -0.331, 0.96, 0.443 },
			PatteArD = { -0.331, 0.819, 0.107 },
		},
		parties = {
			Bassin = {
				corps = { 0, 0.799, 1.017 },
			},
			Colonne = {
				corps = { 0, 0.484, 1.05 },
				second = { 0, 0.361, 0.708 },
			},
			Poitrine = {
				corps = { 0, -0.045, 0.989 },
			},
			Cou = {
				corps = { 0, -0.318, 1.036 },
				second = { 0, -0.665, 0.859 },
			},
			Tete = {
				corps = { 0, -0.717, 1.185 },
				ivoire = { 0, -0.898, 1.136 },
				second = { 0, -0.759, 1.698 },
				sombre = { 0, -1.105, 1.181 },
			},
			Machoire = {
				ivoire = { 0, -0.883, 1.041 },
				second = { 0.003, -0.895, 1.046 },
			},
			Queue1 = {
				corps = { 0, 1.172, 1.115 },
			},
			EpauleAvG = {
				corps = { 0.333, -0.206, 0.725 },
			},
			CoudeAvG = {
				corps = { 0.326, -0.22, 0.338 },
			},
			PatteAvG = {
				corps = { 0.33, -0.199, 0.11 },
				ivoire = { 0.331, -0.397, 0.053 },
				sombre = { 0.331, -0.27, 0.112 },
			},
			HancheArG = {
				corps = { 0.323, 0.915, 0.732 },
			},
			GenouArG = {
				corps = { 0.326, 0.941, 0.327 },
			},
			PatteArG = {
				corps = { 0.331, 0.868, 0.11 },
				ivoire = { 0.331, 0.668, 0.053 },
				sombre = { 0.331, 0.786, 0.121 },
			},
			EpauleAvD = {
				corps = { -0.333, -0.206, 0.725 },
			},
			CoudeAvD = {
				corps = { -0.326, -0.22, 0.338 },
			},
			PatteAvD = {
				corps = { -0.33, -0.199, 0.11 },
				ivoire = { -0.332, -0.397, 0.053 },
				sombre = { -0.331, -0.27, 0.112 },
			},
			HancheArD = {
				corps = { -0.323, 0.915, 0.732 },
			},
			GenouArD = {
				corps = { -0.326, 0.941, 0.327 },
			},
			PatteArD = {
				corps = { -0.331, 0.868, 0.11 },
				ivoire = { -0.332, 0.668, 0.053 },
				sombre = { -0.331, 0.786, 0.121 },
			},
		},
	},
	tapir_des_crateres = {
		hauteur = 2.5,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 1.269, 1.345 },
			Colonne = { 0, 0.883, 1.464 },
			Poitrine = { 0, 0.231, 1.478 },
			Cou = { 0, -0.422, 1.523 },
			Tete = { 0, -0.704, 1.656 },
			Machoire = { 0, -1.223, 1.597 },
			Queue1 = { 0, 1.595, 1.493 },
			Queue2 = { 0, 1.744, 1.656 },
			EpauleAvG = { 0.415, -0.303, 1.286 },
			CoudeAvG = { 0.49, -0.333, 0.654 },
			PatteAvG = { 0.49, -0.363, 0.158 },
			HancheArG = { 0.415, 1.269, 1.286 },
			GenouArG = { 0.49, 1.417, 0.654 },
			PatteArG = { 0.49, 1.21, 0.158 },
			EpauleAvD = { -0.415, -0.303, 1.286 },
			CoudeAvD = { -0.49, -0.333, 0.654 },
			PatteAvD = { -0.49, -0.363, 0.158 },
			HancheArD = { -0.415, 1.269, 1.286 },
			GenouArD = { -0.49, 1.417, 0.654 },
			PatteArD = { -0.49, 1.21, 0.158 },
		},
		parties = {
			Bassin = {
				corps = { 0, 1.18, 1.501 },
			},
			Colonne = {
				corps = { 0, 0.714, 1.55 },
				detail = { 0, 0.72, 1.567 },
				second = { 0, 0.533, 1.046 },
			},
			Poitrine = {
				corps = { 0, -0.067, 1.46 },
				detail = { 0, 0.053, 1.493 },
			},
			Cou = {
				corps = { 0, -0.47, 1.529 },
				second = { 0, -0.982, 1.268 },
			},
			Tete = {
				corps = { 0, -1.021, 1.968 },
				detail = { 0, -1.386, 1.894 },
				ivoire = { 0, -1.305, 1.434 },
				second = { 0, -1.257, 1.986 },
				sombre = { 0, -1.631, 1.672 },
			},
			Machoire = {
				ivoire = { 0, -1.305, 1.538 },
				second = { 0.004, -1.322, 1.527 },
			},
			Queue1 = {
				corps = { 0, 1.731, 1.647 },
			},
			EpauleAvG = {
				corps = { 0.492, -0.304, 1.071 },
			},
			CoudeAvG = {
				corps = { 0.482, -0.325, 0.499 },
			},
			PatteAvG = {
				corps = { 0.488, -0.293, 0.162 },
				ivoire = { 0.489, -0.586, 0.078 },
				sombre = { 0.49, -0.398, 0.166 },
			},
			HancheArG = {
				corps = { 0.477, 1.352, 1.082 },
			},
			GenouArG = {
				corps = { 0.482, 1.39, 0.483 },
			},
			PatteArG = {
				corps = { 0.49, 1.282, 0.163 },
				ivoire = { 0.489, 0.987, 0.078 },
				sombre = { 0.49, 1.161, 0.179 },
			},
			EpauleAvD = {
				corps = { -0.492, -0.304, 1.071 },
			},
			CoudeAvD = {
				corps = { -0.482, -0.325, 0.499 },
			},
			PatteAvD = {
				corps = { -0.488, -0.293, 0.162 },
				ivoire = { -0.49, -0.586, 0.078 },
				sombre = { -0.49, -0.398, 0.166 },
			},
			HancheArD = {
				corps = { -0.477, 1.352, 1.082 },
			},
			GenouArD = {
				corps = { -0.482, 1.39, 0.483 },
			},
			PatteArD = {
				corps = { -0.49, 1.282, 0.163 },
				ivoire = { -0.49, 0.987, 0.078 },
				sombre = { -0.49, 1.161, 0.179 },
			},
		},
	},
	limier_de_marbre = {
		hauteur = 4,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.979, 2.324 },
			Colonne = { 0, 0.419, 2.496 },
			Poitrine = { 0, -0.528, 2.518 },
			Cou = { 0, -1.475, 2.582 },
			Tete = { 0, -1.884, 2.776 },
			Machoire = { 0, -2.637, 2.69 },
			Queue1 = { 0, 1.452, 2.539 },
			Queue2 = { 0.215, 2.485, 2.109 },
			EpauleAvG = { 0.603, -1.303, 2.238 },
			CoudeAvG = { 0.71, -1.346, 1.321 },
			PatteAvG = { 0.71, -1.389, 0.603 },
			HancheArG = { 0.603, 0.979, 2.238 },
			GenouArG = { 0.71, 1.194, 1.321 },
			PatteArG = { 0.71, 0.893, 0.603 },
			EpauleAvD = { -0.603, -1.303, 2.238 },
			CoudeAvD = { -0.71, -1.346, 1.321 },
			PatteAvD = { -0.71, -1.389, 0.603 },
			HancheArD = { -0.603, 0.979, 2.238 },
			GenouArD = { -0.71, 1.194, 1.321 },
			PatteArD = { -0.71, 0.893, 0.603 },
		},
		parties = {
			Bassin = {
				corps = { 0, 0.849, 2.551 },
			},
			Colonne = {
				corps = { 0, 0.174, 2.622 },
				detail = { 0, 0.301, 1.781 },
				second = { 0, -0.09, 1.891 },
			},
			Poitrine = {
				corps = { 0, -0.959, 2.492 },
				detail = { 0, -0.776, 1.755 },
			},
			Cou = {
				corps = { 0, -1.544, 2.592 },
				second = { 0, -2.287, 2.213 },
			},
			Tete = {
				corps = { 0, -2.343, 3.229 },
				detail = { 0, -2.874, 3.12 },
				second = { 0, -2.686, 3.255 },
				sombre = { 0, -3.229, 2.798 },
			},
			Machoire = {
				second = { 0.005, -2.78, 2.589 },
			},
			Queue1 = {
				second = { 0.075, 1.8, 2.387 },
			},
			Queue2 = {
				second = { 0.367, 2.813, 2.666 },
			},
			EpauleAvG = {
				corps = { 0.713, -1.305, 1.927 },
			},
			CoudeAvG = {
				corps = { 0.718, -1.34, 1.142 },
			},
			PatteAvG = {
				corps = { 0.717, -1.298, 0.581 },
				ivoire = { 0.71, -1.712, 0.486 },
				sombre = { 0.71, -1.411, 0.636 },
			},
			HancheArG = {
				corps = { 0.69, 1.091, 1.942 },
			},
			GenouArG = {
				corps = { 0.718, 1.132, 1.115 },
			},
			PatteArG = {
				corps = { 0.709, 1.008, 0.576 },
				ivoire = { 0.71, 0.569, 0.486 },
				sombre = { 0.71, 0.897, 0.63 },
			},
			EpauleAvD = {
				corps = { -0.713, -1.305, 1.927 },
			},
			CoudeAvD = {
				corps = { -0.718, -1.34, 1.142 },
			},
			PatteAvD = {
				corps = { -0.717, -1.298, 0.581 },
				ivoire = { -0.71, -1.712, 0.486 },
				sombre = { -0.71, -1.411, 0.636 },
			},
			HancheArD = {
				corps = { -0.69, 1.091, 1.942 },
			},
			GenouArD = {
				corps = { -0.718, 1.132, 1.115 },
			},
			PatteArD = {
				corps = { -0.709, 1.008, 0.576 },
				ivoire = { -0.71, 0.569, 0.486 },
				sombre = { -0.71, 0.897, 0.63 },
			},
		},
	},
	marmotte_des_ruines = {
		hauteur = 2.5,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.333, 1.432 },
			Colonne = { 0, -0.32, 1.633 },
			Poitrine = { 0, -1.427, 1.658 },
			Cou = { 0, -2.533, 1.733 },
			Tete = { 0, -3.011, 1.507 },
			Machoire = { 0, -3.891, 1.406 },
			Queue1 = { 0, 0.886, 1.683 },
			Queue2 = { 0.503, 2.496, 1.029 },
			EpauleAvG = { 0.704, -2.332, 1.532 },
			CoudeAvG = { 1.659, -2.483, 1.23 },
			PatteAvG = { 1.76, -2.734, 0.2 },
			HancheArG = { 0.704, 0.333, 1.532 },
			GenouArG = { 1.659, 0.182, 1.23 },
			PatteArG = { 1.76, -0.069, 0.2 },
			EpauleAvD = { -0.704, -2.332, 1.532 },
			CoudeAvD = { -1.659, -2.483, 1.23 },
			PatteAvD = { -1.76, -2.734, 0.2 },
			HancheArD = { -0.704, 0.333, 1.532 },
			GenouArD = { -1.659, 0.182, 1.23 },
			PatteArD = { -1.76, -0.069, 0.2 },
		},
		parties = {
			Bassin = {
				corps = { 0, 0.21, 1.663 },
			},
			Colonne = {
				corps = { 0, -0.493, 1.758 },
				second = { 0, -0.873, 1.052 },
			},
			Poitrine = {
				corps = { 0, -1.768, 1.646 },
			},
			Cou = {
				corps = { 0, -2.461, 1.68 },
				second = { 0, -3.483, 1.301 },
			},
			Tete = {
				corps = { 0, -3.613, 1.666 },
				ivoire = { 0, -4.167, 1.909 },
				second = { 0, -4.222, 1.588 },
				sombre = { 0, -4.582, 1.654 },
			},
			Machoire = {
				second = { 0.007, -4.058, 1.319 },
				sombre = { -0.006, -4.273, 0.816 },
			},
			Queue1 = {
				corps = { 0.208, 1.504, 1.405 },
			},
			Queue2 = {
				corps = { 0.196, 3.118, 1.168 },
				detail = { 0.292, 4.741, 1.924 },
			},
			EpauleAvG = {
				corps = { 1.166, -2.393, 1.388 },
			},
			CoudeAvG = {
				corps = { 1.641, -2.508, 1.007 },
			},
			PatteAvG = {
				ivoire = { 1.76, -3.037, 0.089 },
				sombre = { 1.758, -2.68, 0.286 },
			},
			HancheArG = {
				corps = { 1.202, 0.342, 1.407 },
			},
			GenouArG = {
				corps = { 1.625, 0.168, 1.008 },
			},
			PatteArG = {
				ivoire = { 1.76, -0.372, 0.089 },
				sombre = { 1.758, -0.015, 0.285 },
			},
			EpauleAvD = {
				corps = { -1.166, -2.393, 1.388 },
			},
			CoudeAvD = {
				corps = { -1.641, -2.508, 1.007 },
			},
			PatteAvD = {
				ivoire = { -1.76, -3.037, 0.089 },
				sombre = { -1.758, -2.68, 0.286 },
			},
			HancheArD = {
				corps = { -1.202, 0.342, 1.407 },
			},
			GenouArD = {
				corps = { -1.625, 0.168, 1.008 },
			},
			PatteArD = {
				ivoire = { -1.76, -0.372, 0.089 },
				sombre = { -1.758, -0.015, 0.285 },
			},
		},
	},
	chevre_royale = {
		hauteur = 3.4,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 1.22, 1.29 },
			Colonne = { 0, 0.85, 1.404 },
			Poitrine = { 0, 0.224, 1.418 },
			Cou = { 0, -0.402, 1.461 },
			Tete = { 0, -0.673, 1.589 },
			Machoire = { 0, -1.171, 1.532 },
			Queue1 = { 0, 1.533, 1.432 },
			Queue2 = { 0, 1.675, 1.589 },
			EpauleAvG = { 0.398, -0.289, 1.233 },
			CoudeAvG = { 0.47, -0.317, 0.627 },
			PatteAvG = { 0.47, -0.345, 0.152 },
			HancheArG = { 0.398, 1.22, 1.233 },
			GenouArG = { 0.47, 1.362, 0.627 },
			PatteArG = { 0.47, 1.163, 0.152 },
			EpauleAvD = { -0.398, -0.289, 1.233 },
			CoudeAvD = { -0.47, -0.317, 0.627 },
			PatteAvD = { -0.47, -0.345, 0.152 },
			HancheArD = { -0.398, 1.22, 1.233 },
			GenouArD = { -0.47, 1.362, 0.627 },
			PatteArD = { -0.47, 1.163, 0.152 },
		},
		parties = {
			Bassin = {
				corps = { 0, 1.134, 1.44 },
			},
			Colonne = {
				corps = { 0, 0.688, 1.487 },
				second = { 0, 0.513, 1.003 },
			},
			Poitrine = {
				corps = { 0, -0.062, 1.401 },
			},
			Cou = {
				corps = { 0, -0.448, 1.467 },
				second = { 0, -0.94, 1.216 },
			},
			Tete = {
				corps = { 0, -0.977, 1.888 },
				ivoire = { 0, -1.327, 1.817 },
				second = { 0, -1.073, 2.406 },
				sombre = { 0, -1.562, 1.672 },
			},
			Machoire = {
				ivoire = { 0.002, -1.633, 1.641 },
				second = { 0.003, -1.265, 1.465 },
			},
			Queue1 = {
				corps = { 0, 1.663, 1.58 },
			},
			EpauleAvG = {
				corps = { 0.472, -0.289, 1.027 },
			},
			CoudeAvG = {
				corps = { 0.462, -0.31, 0.478 },
			},
			PatteAvG = {
				corps = { 0.468, -0.279, 0.156 },
				ivoire = { 0.469, -0.559, 0.075 },
				sombre = { 0.47, -0.379, 0.159 },
			},
			HancheArG = {
				corps = { 0.458, 1.299, 1.038 },
			},
			GenouArG = {
				corps = { 0.462, 1.336, 0.463 },
			},
			PatteArG = {
				corps = { 0.47, 1.232, 0.156 },
				ivoire = { 0.469, 0.949, 0.075 },
				sombre = { 0.47, 1.117, 0.172 },
			},
			EpauleAvD = {
				corps = { -0.472, -0.289, 1.027 },
			},
			CoudeAvD = {
				corps = { -0.462, -0.31, 0.478 },
			},
			PatteAvD = {
				corps = { -0.468, -0.279, 0.156 },
				ivoire = { -0.47, -0.559, 0.075 },
				sombre = { -0.47, -0.379, 0.159 },
			},
			HancheArD = {
				corps = { -0.458, 1.299, 1.038 },
			},
			GenouArD = {
				corps = { -0.462, 1.336, 0.463 },
			},
			PatteArD = {
				corps = { -0.47, 1.232, 0.156 },
				ivoire = { -0.47, 0.949, 0.075 },
				sombre = { -0.47, 1.117, 0.172 },
			},
		},
	},
	gazelle_des_colonnes = {
		hauteur = 2.8,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 1.421, 1.506 },
			Colonne = { 0, 0.989, 1.639 },
			Poitrine = { 0, 0.258, 1.656 },
			Cou = { 0, -0.473, 1.706 },
			Tete = { 0, -0.788, 1.855 },
			Machoire = { 0, -1.37, 1.789 },
			Queue1 = { 0, 1.787, 1.672 },
			Queue2 = { 0, 1.953, 1.855 },
			EpauleAvG = { 0.465, -0.34, 1.44 },
			CoudeAvG = { 0.548, -0.373, 0.732 },
			PatteAvG = { 0.548, -0.406, 0.177 },
			HancheArG = { 0.465, 1.421, 1.44 },
			GenouArG = { 0.548, 1.587, 0.732 },
			PatteArG = { 0.548, 1.355, 0.177 },
			EpauleAvD = { -0.465, -0.34, 1.44 },
			CoudeAvD = { -0.548, -0.373, 0.732 },
			PatteAvD = { -0.548, -0.406, 0.177 },
			HancheArD = { -0.465, 1.421, 1.44 },
			GenouArD = { -0.548, 1.587, 0.732 },
			PatteArD = { -0.548, 1.355, 0.177 },
		},
		parties = {
			Bassin = {
				corps = { 0, 1.321, 1.681 },
			},
			Colonne = {
				corps = { 0, 0.8, 1.736 },
				second = { 0, 0.596, 1.172 },
			},
			Poitrine = {
				corps = { 0, -0.075, 1.635 },
			},
			Cou = {
				corps = { 0, -0.527, 1.713 },
				second = { 0, -1.1, 1.42 },
			},
			Tete = {
				corps = { 0, -1.143, 2.205 },
				ivoire = { 0, -1.485, 1.878 },
				second = { 0, -1.408, 2.224 },
				sombre = { 0, -1.827, 1.953 },
			},
			Machoire = {
				ivoire = { 0, -1.461, 1.722 },
				second = { 0.004, -1.48, 1.71 },
			},
			Queue1 = {
				corps = { 0, 1.939, 1.844 },
			},
			EpauleAvG = {
				corps = { 0.551, -0.341, 1.199 },
			},
			CoudeAvG = {
				corps = { 0.54, -0.365, 0.559 },
			},
			PatteAvG = {
				corps = { 0.546, -0.328, 0.182 },
				ivoire = { 0.548, -0.656, 0.087 },
				sombre = { 0.548, -0.446, 0.186 },
			},
			HancheArG = {
				corps = { 0.535, 1.514, 1.211 },
			},
			GenouArG = {
				corps = { 0.54, 1.557, 0.541 },
			},
			PatteArG = {
				corps = { 0.548, 1.435, 0.183 },
				ivoire = { 0.548, 1.105, 0.087 },
				sombre = { 0.548, 1.301, 0.201 },
			},
			EpauleAvD = {
				corps = { -0.551, -0.341, 1.199 },
			},
			CoudeAvD = {
				corps = { -0.54, -0.365, 0.559 },
			},
			PatteAvD = {
				corps = { -0.546, -0.328, 0.182 },
				ivoire = { -0.548, -0.656, 0.087 },
				sombre = { -0.548, -0.446, 0.186 },
			},
			HancheArD = {
				corps = { -0.535, 1.514, 1.211 },
			},
			GenouArD = {
				corps = { -0.54, 1.557, 0.541 },
			},
			PatteArD = {
				corps = { -0.548, 1.435, 0.183 },
				ivoire = { -0.548, 1.105, 0.087 },
				sombre = { -0.548, 1.301, 0.201 },
			},
		},
	},
	marmotte_des_arenes = {
		hauteur = 1.9,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.253, 1.088 },
			Colonne = { 0, -0.244, 1.241 },
			Poitrine = { 0, -1.084, 1.26 },
			Cou = { 0, -1.925, 1.317 },
			Tete = { 0, -2.288, 1.145 },
			Machoire = { 0, -2.957, 1.069 },
			Queue1 = { 0, 0.674, 1.279 },
			Queue2 = { 0.382, 1.897, 0.782 },
			EpauleAvG = { 0.535, -1.772, 1.164 },
			CoudeAvG = { 1.261, -1.887, 0.935 },
			PatteAvG = { 1.338, -2.078, 0.152 },
			HancheArG = { 0.535, 0.253, 1.164 },
			GenouArG = { 1.261, 0.139, 0.935 },
			PatteArG = { 1.338, -0.052, 0.152 },
			EpauleAvD = { -0.535, -1.772, 1.164 },
			CoudeAvD = { -1.261, -1.887, 0.935 },
			PatteAvD = { -1.338, -2.078, 0.152 },
			HancheArD = { -0.535, 0.253, 1.164 },
			GenouArD = { -1.261, 0.139, 0.935 },
			PatteArD = { -1.338, -0.052, 0.152 },
		},
		parties = {
			Bassin = {
				corps = { 0, 0.16, 1.264 },
			},
			Colonne = {
				corps = { 0, -0.375, 1.336 },
				detail = { 0, -0.454, 1.375 },
				second = { 0, -0.663, 0.799 },
			},
			Poitrine = {
				corps = { 0, -1.344, 1.251 },
				detail = { 0, -1.314, 1.279 },
			},
			Cou = {
				corps = { 0, -1.871, 1.277 },
				second = { 0, -2.647, 0.989 },
			},
			Tete = {
				corps = { 0, -2.746, 1.267 },
				detail = { 0, -3.167, 1.451 },
				second = { 0, -3.208, 1.207 },
				sombre = { 0, -3.483, 1.165 },
			},
			Machoire = {
				second = { 0.005, -3.084, 1.002 },
			},
			Queue1 = {
				corps = { 0.158, 1.143, 1.068 },
			},
			Queue2 = {
				corps = { 0.149, 2.369, 0.888 },
				detail = { 0.222, 3.603, 1.462 },
			},
			EpauleAvG = {
				corps = { 0.886, -1.818, 1.055 },
			},
			CoudeAvG = {
				corps = { 1.247, -1.906, 0.766 },
			},
			PatteAvG = {
				ivoire = { 1.337, -2.308, 0.067 },
				sombre = { 1.336, -2.037, 0.217 },
			},
			HancheArG = {
				corps = { 0.914, 0.26, 1.069 },
			},
			GenouArG = {
				corps = { 1.235, 0.128, 0.766 },
			},
			PatteArG = {
				ivoire = { 1.337, -0.282, 0.067 },
				sombre = { 1.336, -0.011, 0.216 },
			},
			EpauleAvD = {
				corps = { -0.886, -1.818, 1.055 },
			},
			CoudeAvD = {
				corps = { -1.247, -1.906, 0.766 },
			},
			PatteAvD = {
				ivoire = { -1.338, -2.308, 0.067 },
				sombre = { -1.336, -2.037, 0.217 },
			},
			HancheArD = {
				corps = { -0.914, 0.26, 1.069 },
			},
			GenouArD = {
				corps = { -1.235, 0.128, 0.766 },
			},
			PatteArD = {
				ivoire = { -1.338, -0.282, 0.067 },
				sombre = { -1.336, -0.011, 0.216 },
			},
		},
	},
	taureau_des_mosaiques = {
		hauteur = 1.9,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.964, 1.022 },
			Colonne = { 0, 0.671, 1.112 },
			Poitrine = { 0, 0.175, 1.124 },
			Cou = { 0, -0.321, 1.157 },
			Tete = { 0, -0.535, 1.259 },
			Machoire = { 0, -0.93, 1.214 },
			Queue1 = { 0, 1.212, 1.135 },
			Queue2 = { 0, 1.325, 1.259 },
			EpauleAvG = { 0.316, -0.231, 0.977 },
			CoudeAvG = { 0.372, -0.253, 0.497 },
			PatteAvG = { 0.372, -0.276, 0.12 },
			HancheArG = { 0.316, 0.964, 0.977 },
			GenouArG = { 0.372, 1.077, 0.497 },
			PatteArG = { 0.372, 0.919, 0.12 },
			EpauleAvD = { -0.316, -0.231, 0.977 },
			CoudeAvD = { -0.372, -0.253, 0.497 },
			PatteAvD = { -0.372, -0.276, 0.12 },
			HancheArD = { -0.316, 0.964, 0.977 },
			GenouArD = { -0.372, 1.077, 0.497 },
			PatteArD = { -0.372, 0.919, 0.12 },
		},
		parties = {
			Bassin = {
				corps = { 0, 0.896, 1.141 },
			},
			Colonne = {
				corps = { 0, 0.543, 1.178 },
				second = { 0, 0.405, 0.795 },
			},
			Poitrine = {
				corps = { 0, -0.051, 1.11 },
			},
			Cou = {
				corps = { 0, -0.357, 1.162 },
				second = { 0, -0.747, 0.964 },
			},
			Tete = {
				corps = { 0, -0.776, 1.496 },
				ivoire = { 0, -1.054, 1.439 },
				second = { 0, -0.955, 1.509 },
				sombre = { 0, -1.24, 1.325 },
			},
			Machoire = {
				second = { 0.003, -1.004, 1.161 },
				sombre = { -0.003, -1.101, 0.949 },
			},
			Queue1 = {
				corps = { 0, 1.316, 1.251 },
			},
			EpauleAvG = {
				corps = { 0.374, -0.231, 0.814 },
			},
			CoudeAvG = {
				corps = { 0.366, -0.247, 0.379 },
			},
			PatteAvG = {
				corps = { 0.371, -0.223, 0.123 },
				ivoire = { 0.372, -0.445, 0.059 },
				sombre = { 0.372, -0.303, 0.126 },
			},
			HancheArG = {
				corps = { 0.363, 1.027, 0.822 },
			},
			GenouArG = {
				corps = { 0.366, 1.056, 0.367 },
			},
			PatteArG = {
				corps = { 0.372, 0.974, 0.124 },
				ivoire = { 0.372, 0.75, 0.059 },
				sombre = { 0.372, 0.883, 0.136 },
			},
			EpauleAvD = {
				corps = { -0.374, -0.231, 0.814 },
			},
			CoudeAvD = {
				corps = { -0.366, -0.247, 0.379 },
			},
			PatteAvD = {
				corps = { -0.371, -0.223, 0.123 },
				ivoire = { -0.372, -0.445, 0.059 },
				sombre = { -0.372, -0.303, 0.126 },
			},
			HancheArD = {
				corps = { -0.363, 1.027, 0.822 },
			},
			GenouArD = {
				corps = { -0.366, 1.056, 0.367 },
			},
			PatteArD = {
				corps = { -0.372, 0.974, 0.124 },
				ivoire = { -0.372, 0.75, 0.059 },
				sombre = { -0.372, 0.883, 0.136 },
			},
		},
	},
	lezard_des_mosaiques = {
		hauteur = 2,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.9, 0.952 },
			Colonne = { 0, 0.627, 1.036 },
			Poitrine = { 0, 0.165, 1.047 },
			Cou = { 0, -0.297, 1.078 },
			Tete = { 0, -0.496, 1.173 },
			Machoire = { 0, -0.864, 1.131 },
			Queue1 = { 0, 1.131, 1.057 },
			Queue2 = { 0, 1.236, 1.173 },
			EpauleAvG = { 0.294, -0.213, 0.91 },
			CoudeAvG = { 0.347, -0.234, 0.463 },
			PatteAvG = { 0.347, -0.255, 0.112 },
			HancheArG = { 0.294, 0.9, 0.91 },
			GenouArG = { 0.347, 1.005, 0.463 },
			PatteArG = { 0.347, 0.858, 0.112 },
			EpauleAvD = { -0.294, -0.213, 0.91 },
			CoudeAvD = { -0.347, -0.234, 0.463 },
			PatteAvD = { -0.347, -0.255, 0.112 },
			HancheArD = { -0.294, 0.9, 0.91 },
			GenouArD = { -0.347, 1.005, 0.463 },
			PatteArD = { -0.347, 0.858, 0.112 },
		},
		parties = {
			Bassin = {
				corps = { 0, 0.837, 1.063 },
			},
			Colonne = {
				corps = { 0, 0.507, 1.097 },
				second = { 0, 0.379, 1.178 },
			},
			Poitrine = {
				corps = { 0, -0.045, 1.034 },
				second = { 0, 0.057, 1.521 },
			},
			Cou = {
				corps = { 0, -0.331, 1.083 },
				second = { 0, -0.411, 1.272 },
			},
			Tete = {
				corps = { 0, -0.721, 1.502 },
				ivoire = { 0, -0.979, 1.341 },
				second = { 0, -0.791, 1.521 },
				sombre = { 0, -1.153, 1.234 },
			},
			Machoire = {
				ivoire = { 0.001, -1.205, 1.211 },
				second = { 0.003, -0.934, 1.081 },
			},
			Queue1 = {
				corps = { 0, 1.227, 1.166 },
			},
			EpauleAvG = {
				corps = { 0.348, -0.214, 0.758 },
			},
			CoudeAvG = {
				corps = { 0.341, -0.229, 0.353 },
			},
			PatteAvG = {
				corps = { 0.345, -0.206, 0.115 },
				ivoire = { 0.346, -0.413, 0.055 },
				sombre = { 0.347, -0.28, 0.118 },
			},
			HancheArG = {
				corps = { 0.338, 0.959, 0.766 },
			},
			GenouArG = {
				corps = { 0.341, 0.986, 0.342 },
			},
			PatteArG = {
				corps = { 0.347, 0.909, 0.115 },
				ivoire = { 0.346, 0.7, 0.055 },
				sombre = { 0.347, 0.824, 0.127 },
			},
			EpauleAvD = {
				corps = { -0.348, -0.214, 0.758 },
			},
			CoudeAvD = {
				corps = { -0.341, -0.229, 0.353 },
			},
			PatteAvD = {
				corps = { -0.345, -0.206, 0.115 },
				ivoire = { -0.347, -0.413, 0.055 },
				sombre = { -0.347, -0.28, 0.118 },
			},
			HancheArD = {
				corps = { -0.338, 0.959, 0.766 },
			},
			GenouArD = {
				corps = { -0.341, 0.986, 0.342 },
			},
			PatteArD = {
				corps = { -0.347, 0.909, 0.115 },
				ivoire = { -0.347, 0.7, 0.055 },
				sombre = { -0.347, 0.824, 0.127 },
			},
		},
	},
	renard_des_mosaiques = {
		hauteur = 2.8,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.771, 1.298 },
			Colonne = { 0, 0.399, 1.413 },
			Poitrine = { 0, -0.231, 1.427 },
			Cou = { 0, -0.861, 1.47 },
			Tete = { 0, -1.133, 1.599 },
			Machoire = { 0, -1.634, 1.541 },
			Queue1 = { 0, 1.086, 1.441 },
			Queue2 = { 0, 1.573, 1.656 },
			EpauleAvG = { 0.401, -0.747, 1.241 },
			CoudeAvG = { 0.472, -0.775, 0.631 },
			PatteAvG = { 0.472, -0.804, 0.153 },
			HancheArG = { 0.401, 0.771, 1.241 },
			GenouArG = { 0.472, 0.914, 0.631 },
			PatteArG = { 0.472, 0.714, 0.153 },
			EpauleAvD = { -0.401, -0.747, 1.241 },
			CoudeAvD = { -0.472, -0.775, 0.631 },
			PatteAvD = { -0.472, -0.804, 0.153 },
			HancheArD = { -0.401, 0.771, 1.241 },
			GenouArD = { -0.472, 0.914, 0.631 },
			PatteArD = { -0.472, 0.714, 0.153 },
		},
		parties = {
			Bassin = {
				corps = { 0, 0.685, 1.449 },
			},
			Colonne = {
				corps = { 0, 0.235, 1.496 },
				detail = { 0.052, 0.642, 2.179 },
				second = { 0, 0.06, 1.01 },
			},
			Poitrine = {
				corps = { 0, -0.518, 1.409 },
				detail = { 0.032, -0.489, 2.332 },
			},
			Cou = {
				corps = { 0, -0.908, 1.476 },
				second = { 0, -1.402, 1.224 },
			},
			Tete = {
				corps = { 0, -1.476, 1.689 },
				detail = { 0, -1.792, 1.828 },
				ivoire = { 0, -1.713, 1.384 },
				second = { 0, -1.823, 1.645 },
				sombre = { 0, -2.028, 1.613 },
			},
			Machoire = {
				ivoire = { 0, -1.713, 1.484 },
				second = { 0.004, -1.73, 1.492 },
			},
			Queue1 = {
				corps = { 0, 1.506, 1.682 },
			},
			Queue2 = {
				corps = { 0, 1.957, 1.845 },
				second = { 0, 2.202, 1.973 },
			},
			EpauleAvG = {
				corps = { 0.474, -0.748, 1.033 },
			},
			CoudeAvG = {
				corps = { 0.465, -0.768, 0.481 },
			},
			PatteAvG = {
				corps = { 0.471, -0.737, 0.157 },
				ivoire = { 0.472, -1.019, 0.075 },
				sombre = { 0.472, -0.838, 0.16 },
			},
			HancheArG = {
				corps = { 0.461, 0.851, 1.044 },
			},
			GenouArG = {
				corps = { 0.465, 0.887, 0.466 },
			},
			PatteArG = {
				corps = { 0.472, 0.783, 0.157 },
				ivoire = { 0.472, 0.498, 0.075 },
				sombre = { 0.472, 0.667, 0.173 },
			},
			EpauleAvD = {
				corps = { -0.474, -0.748, 1.033 },
			},
			CoudeAvD = {
				corps = { -0.465, -0.768, 0.481 },
			},
			PatteAvD = {
				corps = { -0.471, -0.737, 0.157 },
				ivoire = { -0.473, -1.019, 0.075 },
				sombre = { -0.472, -0.838, 0.16 },
			},
			HancheArD = {
				corps = { -0.461, 0.851, 1.044 },
			},
			GenouArD = {
				corps = { -0.465, 0.887, 0.466 },
			},
			PatteArD = {
				corps = { -0.472, 0.783, 0.157 },
				ivoire = { -0.473, 0.498, 0.075 },
				sombre = { -0.472, 0.667, 0.173 },
			},
		},
	},
	tortue_des_catacombes = {
		hauteur = 3,
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 1.383, 1.466 },
			Colonne = { 0, 0.963, 1.596 },
			Poitrine = { 0, 0.251, 1.612 },
			Cou = { 0, -0.46, 1.66 },
			Tete = { 0, -0.767, 1.806 },
			Machoire = { 0, -1.334, 1.741 },
			Queue1 = { 0, 1.739, 1.628 },
			Queue2 = { 0, 1.901, 1.806 },
			EpauleAvG = { 0.453, -0.331, 1.402 },
			CoudeAvG = { 0.534, -0.363, 0.713 },
			PatteAvG = { 0.534, -0.396, 0.172 },
			HancheArG = { 0.453, 1.383, 1.402 },
			GenouArG = { 0.534, 1.545, 0.713 },
			PatteArG = { 0.534, 1.319, 0.172 },
			EpauleAvD = { -0.453, -0.331, 1.402 },
			CoudeAvD = { -0.534, -0.363, 0.713 },
			PatteAvD = { -0.534, -0.396, 0.172 },
			HancheArD = { -0.453, 1.383, 1.402 },
			GenouArD = { -0.534, 1.545, 0.713 },
			PatteArD = { -0.534, 1.319, 0.172 },
		},
		parties = {
			Bassin = {
				corps = { 0, 1.286, 1.637 },
			},
			Colonne = {
				corps = { 0, 0.779, 1.69 },
				second = { 0, 0.581, 1.14 },
			},
			Poitrine = {
				corps = { 0, -0.073, 1.592 },
			},
			Cou = {
				corps = { 0, -0.513, 1.667 },
				second = { 0, -1.071, 1.382 },
			},
			Tete = {
				corps = { 0, -1.113, 2.146 },
				ivoire = { 0, -0.805, 2.477 },
				second = { 0, -1.37, 2.165 },
				sombre = { 0, -1.778, 1.901 },
			},
			Machoire = {
				second = { 0.004, -1.441, 1.665 },
			},
			Queue1 = {
				corps = { 0, 1.887, 1.795 },
			},
			EpauleAvG = {
				corps = { 0.536, -0.332, 1.167 },
			},
			CoudeAvG = {
				corps = { 0.526, -0.355, 0.544 },
			},
			PatteAvG = {
				corps = { 0.532, -0.32, 0.177 },
				ivoire = { 0.534, -0.639, 0.085 },
				sombre = { 0.534, -0.434, 0.181 },
			},
			HancheArG = {
				corps = { 0.52, 1.474, 1.179 },
			},
			GenouArG = {
				corps = { 0.525, 1.515, 0.526 },
			},
			PatteArG = {
				corps = { 0.534, 1.397, 0.178 },
				ivoire = { 0.534, 1.076, 0.085 },
				sombre = { 0.534, 1.266, 0.196 },
			},
			EpauleAvD = {
				corps = { -0.536, -0.332, 1.167 },
			},
			CoudeAvD = {
				corps = { -0.526, -0.355, 0.544 },
			},
			PatteAvD = {
				corps = { -0.532, -0.32, 0.177 },
				ivoire = { -0.534, -0.639, 0.085 },
				sombre = { -0.534, -0.434, 0.181 },
			},
			HancheArD = {
				corps = { -0.52, 1.474, 1.179 },
			},
			GenouArD = {
				corps = { -0.525, 1.515, 0.526 },
			},
			PatteArD = {
				corps = { -0.534, 1.397, 0.178 },
				ivoire = { -0.534, 1.076, 0.085 },
				sombre = { -0.534, 1.266, 0.196 },
			},
		},
	},
}

return Rigs
