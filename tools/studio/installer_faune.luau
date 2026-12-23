-- Installe les animaux de la faune sauvage (37 especes) comme modeles articules dans ReplicatedStorage.MonsterVisuals.
--
-- Source : art/export/faune/lot_NN.glb (faune_blender.py), a envoyer par le pilote (3D Importer ou Open Cloud) ;
-- les identifiants d'assets se notent dans src/shared/data/FauneModelIds.lua (lots = { lot_01 = "rbxassetid://..." }).
-- Contrat : docs/monstres/contrat_modeles.md (Quadrupede ou Volant de src/shared/data/monstres/squelettes.lua).
--
-- A lancer en mode Edit (barre de commande ou MCP execute_luau). Autonome. Etapes, pour chaque espece :
--   1. cherche les maillages « Monstre_<id>__<Articulation>__<role> » deja importes (Workspace, ServerStorage) ou
--      charges par InsertService depuis FauneModelIds ;
--   2. retrouve la similitude Blender -> Studio par les positions des centres (le GLB range les animaux d'un lot
--      a 40 studs les uns des autres : `dx`) ;
--   3. cree un Part invisible par articulation, les Motor6D (C1 = identite), les soudures, la couleur par role ;
--   4. range l'ancien modele de meme nom dans ServerStorage.MonstresAvantRig et installe le nouveau.
-- Idempotent : relancer remplace le modele, sans doublon. Renvoie un compte rendu texte.
-- Modele installe : PrimaryPart « Racine » (ancree) a l'origine, avant -Z, haut +Y, gauche -X, 1 unite = 1 stud.

local InsertService = game:GetService("InsertService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")
local ChangeHistoryService = game:GetService("ChangeHistoryService")

-- >>> donnees generees par tools/monstres/faune_blender.py : ne pas modifier a la main
local ESPECES: { [string]: any } = {
	faune_aigle = {
		morpho = "Volant",
		dx = 0,
		h = 0.796,
		p = {
			Corps = { 0, -0.521, 0.403 },
			Tete = { 0, -1.248, 0.465 },
			AileG = { 0.228, -0.295, 0.444 },
			BoutAileG = { 1.546, -0.147, 0.5 },
			SerreG = { 0.116, 0.232, 0.196 },
			AileD = { -0.228, -0.295, 0.444 },
			BoutAileD = { -1.546, -0.147, 0.5 },
			SerreD = { -0.116, 0.232, 0.196 },
			Racine = { 0, 0, 0 },
		},
		c = {
			accent = { 200, 154, 84 },
			corne = { 236, 196, 70 },
			corps = { 106, 78, 52 },
			pied = { 236, 196, 70 },
			sombre = { 62, 48, 40 },
			ventre = { 132, 98, 66 },
		},
		m = {
			AileD = {
				corps = { -0.831, -0.25, 0.466 },
				ventre = { -0.883, -0.25, 0.42 },
			},
			AileG = {
				corps = { 0.831, -0.25, 0.466 },
				ventre = { 0.883, -0.25, 0.42 },
			},
			BoutAileD = {
				corps = { -2.298, -0.147, 0.627 },
				sombre = { -2.635, 0.39, 0.637 },
				ventre = { -2.298, -0.147, 0.564 },
			},
			BoutAileG = {
				corps = { 2.298, -0.147, 0.627 },
				sombre = { 2.635, 0.39, 0.637 },
				ventre = { 2.298, -0.147, 0.564 },
			},
			Corps = {
				accent = { 0, 1.063, 0.432 },
				corps = { 0, -0.406, 0.452 },
				ventre = { 0, -0.345, 0.227 },
			},
			SerreD = {
				pied = { -0.122, 0.639, 0.113 },
			},
			SerreG = {
				pied = { 0.122, 0.639, 0.113 },
			},
			Tete = {
				accent = { 0.007, -1.342, 0.588 },
				corne = { 0, -1.672, 0.52 },
				corps = { 0.007, -1.317, 0.467 },
				sombre = { 0, -1.466, 0.657 },
			},
		},
	},
	faune_aurochs = {
		morpho = "Quadrupede",
		dx = 40,
		h = 4.877,
		p = {
			Bassin = { 0.002, 1.493, 3.133 },
			Colonne = { 0.002, 0.63, 3.205 },
			Poitrine = { 0.002, -0.232, 3.402 },
			Cou = { 0.002, -1.313, 3.46 },
			Tete = { 0.002, -2.187, 3.184 },
			Machoire = { 0.002, -2.055, 2.905 },
			EpauleAvG = { 0.462, -0.922, 2.586 },
			CoudeAvG = { 0.439, -0.991, 1.62 },
			PatteAvG = { 0.37, -1.037, 0.792 },
			HancheArG = { 0.508, 2.137, 2.724 },
			GenouArG = { 0.462, 1.769, 1.712 },
			PatteArG = { 0.347, 2.298, 1.045 },
			EpauleAvD = { -0.458, -0.922, 2.586 },
			CoudeAvD = { -0.435, -0.991, 1.62 },
			PatteAvD = { -0.366, -1.037, 0.792 },
			HancheArD = { -0.504, 2.137, 2.724 },
			GenouArD = { -0.458, 1.769, 1.712 },
			PatteArD = { -0.343, 2.298, 1.045 },
			Queue1 = { 0.002, 2.643, 3 },
			Queue2 = { 0.002, 2.804, 2.54 },
			Racine = { 0, 0, 0 },
		},
		c = {
			accent = { 214, 196, 168 },
			corne = { 236, 226, 200 },
			corps = { 84, 66, 56 },
			sombre = { 52, 40, 36 },
			ventre = { 150, 124, 100 },
		},
		m = {
			Bassin = {
				accent = { 0.002, 2.25, 3.24 },
				corps = { 0.002, 2.199, 3.311 },
				ventre = { 0.002, 1.992, 2.405 },
			},
			Colonne = {
				accent = { 0.002, 0.817, 4.277 },
				corps = { 0.002, 0.552, 3.525 },
				ventre = { 0.002, 0.452, 2.465 },
			},
			Cou = {
				accent = { 0.002, -1.973, 4.06 },
				corps = { 0.002, -1.746, 3.457 },
				ventre = { 0.002, -1.526, 2.592 },
			},
			CoudeAvD = {
				corps = { -0.435, -0.991, 1.288 },
			},
			CoudeAvG = {
				corps = { 0.439, -0.991, 1.288 },
			},
			EpauleAvD = {
				corps = { -0.408, -0.924, 2.355 },
			},
			EpauleAvG = {
				corps = { 0.411, -0.924, 2.355 },
			},
			GenouArD = {
				corps = { -0.446, 1.983, 1.442 },
			},
			GenouArG = {
				corps = { 0.449, 1.983, 1.442 },
			},
			HancheArD = {
				corps = { -0.491, 2.105, 2.553 },
			},
			HancheArG = {
				corps = { 0.494, 2.105, 2.553 },
			},
			Machoire = {
				ventre = { 0.002, -2.423, 2.872 },
			},
			PatteArD = {
				sombre = { -0.343, 2.236, 0.113 },
				ventre = { -0.343, 2.27, 0.687 },
			},
			PatteArG = {
				sombre = { 0.347, 2.236, 0.113 },
				ventre = { 0.347, 2.27, 0.687 },
			},
			PatteAvD = {
				sombre = { -0.366, -1.037, 0.113 },
				ventre = { -0.366, -1.037, 0.561 },
			},
			PatteAvG = {
				sombre = { 0.37, -1.037, 0.113 },
				ventre = { 0.37, -1.037, 0.561 },
			},
			Poitrine = {
				accent = { 0.002, -1.06, 3.597 },
				corps = { 0.002, -1.06, 3.803 },
				ventre = { 0.002, -1.023, 2.552 },
			},
			Queue1 = {
				corps = { 0.002, 2.719, 2.775 },
			},
			Queue2 = {
				accent = { 0.002, 2.896, 1.436 },
				corps = { 0.002, 2.83, 2.096 },
			},
			Tete = {
				accent = { 0.002, -2.68, 2.292 },
				corne = { 0, -2.385, 3.657 },
				corps = { 0.002, -2.353, 2.914 },
				sombre = { 0.001, -2.731, 3.728 },
				ventre = { 0.002, -2.486, 2.812 },
			},
		},
	},
	faune_biche = {
		morpho = "Quadrupede",
		dx = 120,
		h = 3.555,
		p = {
			Bassin = { 0, 1.168, 2.355 },
			Colonne = { 0, 0.524, 2.298 },
			Poitrine = { 0, -0.12, 2.306 },
			Cou = { 0, -0.718, 2.47 },
			Tete = { 0, -1.615, 3.183 },
			Machoire = { 0, -1.583, 3.006 },
			EpauleAvG = { 0.253, -0.626, 1.987 },
			CoudeAvG = { 0.23, -0.672, 1.389 },
			PatteAvG = { 0.207, -0.718, 0.791 },
			HancheArG = { 0.299, 1.49, 2.079 },
			GenouArG = { 0.287, 1.122, 1.389 },
			PatteArG = { 0.218, 1.628, 0.837 },
			EpauleAvD = { -0.253, -0.626, 1.987 },
			CoudeAvD = { -0.23, -0.672, 1.389 },
			PatteAvD = { -0.207, -0.718, 0.791 },
			HancheArD = { -0.299, 1.49, 2.079 },
			GenouArD = { -0.287, 1.122, 1.389 },
			PatteArD = { -0.218, 1.628, 0.837 },
			Queue1 = { 0, 1.904, 2.309 },
			Queue2 = { 0, 2.019, 2.263 },
			Racine = { 0, 0, 0 },
		},
		c = {
			accent = { 120, 84, 56 },
			corps = { 176, 124, 82 },
			sombre = { 52, 40, 36 },
			ventre = { 232, 214, 186 },
		},
		m = {
			Bassin = {
				corps = { 0, 1.657, 2.415 },
				ventre = { 0, 1.523, 1.917 },
			},
			Colonne = {
				corps = { 0, 0.517, 2.428 },
				ventre = { 0, 0.513, 1.856 },
			},
			Cou = {
				corps = { 0, -1.064, 2.774 },
				ventre = { 0, -1.344, 2.56 },
			},
			CoudeAvD = {
				corps = { -0.23, -0.672, 1.138 },
			},
			CoudeAvG = {
				corps = { 0.23, -0.672, 1.138 },
			},
			EpauleAvD = {
				corps = { -0.235, -0.626, 1.798 },
			},
			EpauleAvG = {
				corps = { 0.235, -0.626, 1.798 },
			},
			GenouArD = {
				corps = { -0.288, 1.341, 1.153 },
			},
			GenouArG = {
				corps = { 0.288, 1.341, 1.153 },
			},
			HancheArD = {
				corps = { -0.296, 1.428, 1.991 },
			},
			HancheArG = {
				corps = { 0.296, 1.428, 1.991 },
			},
			Machoire = {
				ventre = { 0, -1.815, 2.942 },
			},
			PatteArD = {
				accent = { -0.218, 1.596, 0.536 },
				sombre = { -0.218, 1.546, 0.089 },
			},
			PatteArG = {
				accent = { 0.218, 1.596, 0.536 },
				sombre = { 0.218, 1.546, 0.089 },
			},
			PatteAvD = {
				accent = { -0.207, -0.718, 0.512 },
				sombre = { -0.207, -0.718, 0.09 },
			},
			PatteAvG = {
				accent = { 0.207, -0.718, 0.512 },
				sombre = { 0.207, -0.718, 0.09 },
			},
			Poitrine = {
				corps = { 0, -0.69, 2.426 },
				ventre = { 0, -0.642, 1.906 },
			},
			Queue1 = {
				ventre = { 0, 1.957, 2.291 },
			},
			Queue2 = {
				ventre = { 0, 2.073, 2.221 },
			},
			Tete = {
				corps = { 0, -1.717, 3.044 },
				sombre = { -0, -1.957, 2.759 },
				ventre = { 0, -1.801, 2.994 },
			},
		},
	},
	faune_bison = {
		morpho = "Quadrupede",
		dx = 0,
		h = 4.894,
		p = {
			Bassin = { 0, 1.267, 2.598 },
			Colonne = { 0, 0.372, 2.623 },
			Poitrine = { 0, -0.524, 2.752 },
			Cou = { 0, -1.398, 2.805 },
			Tete = { 0, -2.088, 2.575 },
			Machoire = { 0, -1.922, 2.312 },
			EpauleAvG = { 0.438, -1.267, 1.942 },
			CoudeAvG = { 0.407, -1.324, 1.36 },
			PatteAvG = { 0.36, -1.411, 0.778 },
			HancheArG = { 0.508, 1.748, 2.138 },
			GenouArG = { 0.493, 1.224, 1.443 },
			PatteArG = { 0.375, 1.923, 0.875 },
			EpauleAvD = { -0.438, -1.267, 1.942 },
			CoudeAvD = { -0.407, -1.324, 1.36 },
			PatteAvD = { -0.36, -1.411, 0.778 },
			HancheArD = { -0.508, 1.748, 2.138 },
			GenouArD = { -0.493, 1.224, 1.443 },
			PatteArD = { -0.375, 1.923, 0.875 },
			Queue1 = { 0, 2.298, 2.793 },
			Queue2 = { 0, 2.398, 2.227 },
			Racine = { 0, 0, 0 },
		},
		c = {
			accent = { 60, 42, 34 },
			corne = { 60, 52, 46 },
			corps = { 96, 66, 48 },
			sombre = { 52, 40, 36 },
			ventre = { 126, 90, 66 },
		},
		m = {
			Bassin = {
				corps = { 0, 1.979, 2.736 },
				ventre = { 0, 1.719, 1.765 },
			},
			Colonne = {
				corps = { 0, 0.285, 3.056 },
				ventre = { 0, 0.231, 1.542 },
			},
			Cou = {
				accent = { 0, -1.87, 2.724 },
				corps = { 0, -1.714, 2.977 },
				ventre = { 0, -1.47, 1.869 },
			},
			CoudeAvD = {
				corps = { -0.407, -1.324, 1.193 },
			},
			CoudeAvG = {
				corps = { 0.407, -1.324, 1.193 },
			},
			EpauleAvD = {
				accent = { -0.388, -1.267, 1.904 },
			},
			EpauleAvG = {
				accent = { 0.388, -1.267, 1.904 },
			},
			GenouArD = {
				corps = { -0.493, 1.472, 1.25 },
			},
			GenouArG = {
				corps = { 0.493, 1.472, 1.25 },
			},
			HancheArD = {
				corps = { -0.504, 1.745, 2.314 },
			},
			HancheArG = {
				corps = { 0.504, 1.745, 2.314 },
			},
			Machoire = {
				ventre = { 0, -2.21, 2.161 },
			},
			PatteArD = {
				sombre = { -0.375, 1.811, 0.125 },
				ventre = { -0.375, 1.887, 0.629 },
			},
			PatteArG = {
				sombre = { 0.375, 1.811, 0.125 },
				ventre = { 0.375, 1.887, 0.629 },
			},
			PatteAvD = {
				sombre = { -0.36, -1.411, 0.125 },
				ventre = { -0.36, -1.411, 0.58 },
			},
			PatteAvG = {
				sombre = { 0.36, -1.411, 0.125 },
				ventre = { 0.36, -1.411, 0.58 },
			},
			Poitrine = {
				accent = { 0, -1.256, 3.708 },
				corps = { 0, -1.317, 3.108 },
				ventre = { 0, -1.246, 1.595 },
			},
			Queue1 = {
				corps = { 0, 2.338, 2.523 },
			},
			Queue2 = {
				accent = { 0, 2.344, 1.459 },
				corps = { 0, 2.443, 1.929 },
			},
			Tete = {
				accent = { 0, -2.217, 2.013 },
				corne = { 0, -2.278, 2.971 },
				corps = { 0, -2.088, 2.165 },
				sombre = { -0.001, -2.375, 1.787 },
				ventre = { 0, -2.324, 2.03 },
			},
		},
	},
	faune_blaireau = {
		morpho = "Quadrupede",
		dx = 160,
		h = 1.421,
		p = {
			Bassin = { 0, 0.752, 0.938 },
			Colonne = { 0, 0.323, 0.903 },
			Poitrine = { 0, -0.106, 0.904 },
			Cou = { 0, -0.525, 1.019 },
			Tete = { 0, -0.824, 0.989 },
			Machoire = { 0, -0.892, 0.86 },
			EpauleAvG = { 0.285, -0.462, 0.683 },
			CoudeAvG = { 0.264, -0.489, 0.478 },
			PatteAvG = { 0.234, -0.531, 0.272 },
			HancheArG = { 0.33, 0.982, 0.759 },
			GenouArG = { 0.32, 0.731, 0.512 },
			PatteArG = { 0.244, 1.066, 0.31 },
			EpauleAvD = { -0.285, -0.462, 0.683 },
			CoudeAvD = { -0.264, -0.489, 0.478 },
			PatteAvD = { -0.234, -0.531, 0.272 },
			HancheArD = { -0.33, 0.982, 0.759 },
			GenouArD = { -0.32, 0.731, 0.512 },
			PatteArD = { -0.244, 1.066, 0.31 },
			Queue1 = { 0, 1.183, 0.937 },
			Queue2 = { 0, 1.312, 0.862 },
			Racine = { 0, 0, 0 },
		},
		c = {
			accent = { 176, 176, 184 },
			corps = { 128, 128, 136 },
			sombre = { 58, 56, 62 },
			ventre = { 236, 236, 238 },
		},
		m = {
			Bassin = {
				accent = { 0, 1.099, 0.988 },
				corps = { 0, 1.045, 1.031 },
				ventre = { 0, 1.014, 0.726 },
			},
			Colonne = {
				accent = { 0, 0.328, 1.251 },
				corps = { 0, 0.323, 1.047 },
				ventre = { 0, 0.316, 0.694 },
			},
			Cou = {
				accent = { 0, -0.685, 1.205 },
				ventre = { 0, -0.654, 0.818 },
			},
			CoudeAvD = {
				sombre = { -0.263, -0.492, 0.405 },
			},
			CoudeAvG = {
				sombre = { 0.263, -0.492, 0.405 },
			},
			EpauleAvD = {
				sombre = { -0.27, -0.462, 0.656 },
			},
			EpauleAvG = {
				sombre = { 0.27, -0.462, 0.656 },
			},
			GenouArD = {
				sombre = { -0.307, 0.871, 0.434 },
			},
			GenouArG = {
				sombre = { 0.307, 0.871, 0.434 },
			},
			HancheArD = {
				sombre = { -0.327, 0.954, 0.804 },
			},
			HancheArG = {
				sombre = { 0.327, 0.954, 0.804 },
			},
			Machoire = {
				ventre = { 0, -1.043, 0.949 },
			},
			PatteArD = {
				sombre = { -0.244, 1.04, 0.181 },
			},
			PatteArG = {
				sombre = { 0.244, 1.04, 0.181 },
			},
			PatteAvD = {
				sombre = { -0.234, -0.531, 0.163 },
			},
			PatteAvG = {
				sombre = { 0.234, -0.531, 0.163 },
			},
			Poitrine = {
				accent = { 0, -0.546, 1.003 },
				corps = { 0, -0.457, 1.051 },
				ventre = { 0, -0.485, 0.688 },
			},
			Queue1 = {
				corps = { 0, 1.244, 0.905 },
			},
			Queue2 = {
				corps = { 0, 1.363, 0.834 },
			},
			Tete = {
				sombre = { 0, -1.12, 0.935 },
				ventre = { 0, -1.081, 0.925 },
			},
		},
	},
	faune_bouquetin = {
		morpho = "Quadrupede",
		dx = 80,
		h = 3.671,
		p = {
			Bassin = { 0, 0.934, 1.746 },
			Colonne = { 0, 0.368, 1.706 },
			Poitrine = { 0, -0.198, 1.708 },
			Cou = { 0, -0.75, 1.837 },
			Tete = { 0, -1.325, 2.297 },
			Machoire = { 0, -1.328, 2.181 },
			EpauleAvG = { 0.18, -0.667, 1.458 },
			CoudeAvG = { 0.167, -0.703, 1.016 },
			PatteAvG = { 0.148, -0.758, 0.574 },
			HancheArG = { 0.209, 1.237, 1.544 },
			GenouArG = { 0.203, 0.906, 1.037 },
			PatteArG = { 0.155, 1.348, 0.623 },
			EpauleAvD = { -0.18, -0.667, 1.458 },
			CoudeAvD = { -0.167, -0.703, 1.016 },
			PatteAvD = { -0.148, -0.758, 0.574 },
			HancheArD = { -0.209, 1.237, 1.544 },
			GenouArD = { -0.203, 0.906, 1.037 },
			PatteArD = { -0.155, 1.348, 0.623 },
			Queue1 = { 0, 1.587, 1.849 },
			Queue2 = { 0, 1.693, 1.938 },
			Racine = { 0, 0, 0 },
		},
		c = {
			accent = { 90, 72, 56 },
			corne = { 170, 146, 108 },
			corps = { 150, 126, 96 },
			sombre = { 52, 40, 36 },
			ventre = { 216, 200, 170 },
		},
		m = {
			Bassin = {
				corps = { 0, 1.354, 1.8 },
				ventre = { 0, 1.248, 1.375 },
			},
			Colonne = {
				corps = { 0, 0.364, 1.809 },
				ventre = { 0, 0.361, 1.323 },
			},
			Cou = {
				corps = { 0, -0.951, 2.041 },
				ventre = { 0, -1.217, 1.82 },
			},
			CoudeAvD = {
				ventre = { -0.167, -0.709, 0.835 },
			},
			CoudeAvG = {
				ventre = { 0.167, -0.709, 0.835 },
			},
			EpauleAvD = {
				corps = { -0.165, -0.667, 1.331 },
			},
			EpauleAvG = {
				corps = { 0.165, -0.667, 1.331 },
			},
			GenouArD = {
				ventre = { -0.203, 1.097, 0.861 },
			},
			GenouArG = {
				ventre = { 0.203, 1.097, 0.861 },
			},
			HancheArD = {
				corps = { -0.207, 1.178, 1.504 },
			},
			HancheArG = {
				corps = { 0.207, 1.178, 1.504 },
			},
			Machoire = {
				ventre = { 0, -1.519, 2.148 },
			},
			PatteArD = {
				accent = { -0.155, 1.319, 0.4 },
				sombre = { -0.155, 1.274, 0.066 },
			},
			PatteArG = {
				accent = { 0.155, 1.319, 0.4 },
				sombre = { 0.155, 1.274, 0.066 },
			},
			PatteAvD = {
				accent = { -0.148, -0.758, 0.375 },
				sombre = { -0.148, -0.758, 0.066 },
			},
			PatteAvG = {
				accent = { 0.148, -0.758, 0.375 },
				sombre = { 0.148, -0.758, 0.066 },
			},
			Poitrine = {
				corps = { 0, -0.742, 1.812 },
				ventre = { 0, -0.694, 1.356 },
			},
			Queue1 = {
				accent = { 0, 1.637, 1.89 },
			},
			Queue2 = {
				accent = { 0, 1.749, 1.969 },
			},
			Tete = {
				corne = { 0, -0.75, 3.024 },
				corps = { 0, -1.482, 2.131 },
				sombre = { -0, -1.643, 2.015 },
				ventre = { 0, -1.57, 2.091 },
			},
		},
	},
	faune_buse = {
		morpho = "Volant",
		dx = 120,
		h = 0.757,
		p = {
			Corps = { 0, -0.354, 0.382 },
			Tete = { 0, -0.854, 0.427 },
			AileG = { 0.168, -0.226, 0.412 },
			BoutAileG = { 0.998, -0.089, 0.477 },
			SerreG = { 0.086, 0.096, 0.229 },
			AileD = { -0.168, -0.226, 0.412 },
			BoutAileD = { -0.998, -0.089, 0.477 },
			SerreD = { -0.086, 0.096, 0.229 },
			Racine = { 0, 0, 0 },
		},
		c = {
			accent = { 94, 68, 52 },
			corne = { 232, 190, 60 },
			corps = { 118, 86, 62 },
			pied = { 232, 190, 60 },
			sombre = { 58, 46, 40 },
			ventre = { 228, 214, 194 },
		},
		m = {
			AileD = {
				corps = { -0.554, -0.177, 0.44 },
				ventre = { -0.58, -0.177, 0.408 },
			},
			AileG = {
				corps = { 0.554, -0.177, 0.44 },
				ventre = { 0.58, -0.177, 0.408 },
			},
			BoutAileD = {
				corps = { -1.476, -0.089, 0.617 },
				sombre = { -1.7, 0.293, 0.637 },
				ventre = { -1.476, -0.089, 0.573 },
			},
			BoutAileG = {
				corps = { 1.476, -0.089, 0.617 },
				sombre = { 1.7, 0.293, 0.637 },
				ventre = { 1.476, -0.089, 0.573 },
			},
			Corps = {
				accent = { 0, 0.726, 0.408 },
				corps = { 0, -0.279, 0.418 },
				ventre = { 0, -0.234, 0.251 },
			},
			SerreD = {
				pied = { -0.092, 0.441, 0.131 },
			},
			SerreG = {
				pied = { 0.092, 0.441, 0.131 },
			},
			Tete = {
				corne = { 0, -1.142, 0.46 },
				corps = { 0.006, -0.912, 0.52 },
				sombre = { 0, -1.012, 0.577 },
				ventre = { 0.006, -0.851, 0.387 },
			},
		},
	},
	faune_canard = {
		morpho = "Volant",
		dx = 120,
		h = 0.961,
		p = {
			Corps = { 0, -0.014, 0.444 },
			Tete = { 0, -0.372, 0.527 },
			AileG = { 0.248, -0.207, 0.527 },
			BoutAileG = { 0.268, 0.097, 0.486 },
			SerreG = { 0.124, 0.014, 0.279 },
			AileD = { -0.248, -0.207, 0.527 },
			BoutAileD = { -0.268, 0.097, 0.486 },
			SerreD = { -0.124, 0.014, 0.279 },
			Racine = { 0, 0, 0 },
		},
		c = {
			accent = { 40, 120, 84 },
			corne = { 236, 188, 56 },
			corps = { 150, 128, 108 },
			pied = { 226, 132, 48 },
			sombre = { 52, 40, 36 },
			ventre = { 214, 208, 198 },
		},
		m = {
			AileD = {
				corps = { -0.258, -0.065, 0.5 },
			},
			AileG = {
				corps = { 0.258, -0.065, 0.5 },
			},
			BoutAileD = {
				accent = { -0.203, 0.523, 0.417 },
				corps = { -0.228, 0.45, 0.493 },
				sombre = { -0.166, 0.818, 0.61 },
				ventre = { -0.219, 0.579, 0.462 },
			},
			BoutAileG = {
				accent = { 0.203, 0.523, 0.417 },
				corps = { 0.228, 0.45, 0.493 },
				sombre = { 0.166, 0.818, 0.61 },
				ventre = { 0.219, 0.579, 0.462 },
			},
			Corps = {
				corps = { 0, 0.109, 0.486 },
				ventre = { 0, 0.143, 0.382 },
			},
			SerreD = {
				pied = { -0.13, -0.091, 0.142 },
			},
			SerreG = {
				pied = { 0.13, -0.091, 0.142 },
			},
			Tete = {
				accent = { 0.004, -0.493, 0.699 },
				corne = { 0, -0.808, 0.807 },
				sombre = { 0, -0.65, 0.897 },
				ventre = { 0.005, -0.33, 0.467 },
			},
		},
	},
	faune_cerf = {
		morpho = "Quadrupede",
		dx = 80,
		h = 6.352,
		p = {
			Bassin = { 0, 1.412, 2.586 },
			Colonne = { 0, 0.699, 2.529 },
			Poitrine = { 0, -0.014, 2.536 },
			Cou = { 0, -0.704, 2.724 },
			Tete = { 0, -1.716, 3.529 },
			Machoire = { 0, -1.684, 3.352 },
			EpauleAvG = { 0.299, -0.589, 2.195 },
			CoudeAvG = { 0.276, -0.635, 1.528 },
			PatteAvG = { 0.241, -0.704, 0.861 },
			HancheArG = { 0.345, 1.78, 2.31 },
			GenouArG = { 0.333, 1.366, 1.551 },
			PatteArG = { 0.253, 1.918, 0.93 },
			EpauleAvD = { -0.299, -0.589, 2.195 },
			CoudeAvD = { -0.276, -0.635, 1.528 },
			PatteAvD = { -0.241, -0.704, 0.861 },
			HancheArD = { -0.345, 1.78, 2.31 },
			GenouArD = { -0.333, 1.366, 1.551 },
			PatteArD = { -0.253, 1.918, 0.93 },
			Queue1 = { 0, 2.24, 2.517 },
			Queue2 = { 0, 2.378, 2.471 },
			Racine = { 0, 0, 0 },
		},
		c = {
			accent = { 96, 62, 40 },
			corne = { 222, 204, 170 },
			corps = { 150, 96, 58 },
			sombre = { 52, 40, 36 },
			ventre = { 214, 190, 158 },
		},
		m = {
			Bassin = {
				corps = { 0, 1.96, 2.659 },
				ventre = { 0, 1.806, 2.081 },
			},
			Colonne = {
				corps = { 0, 0.692, 2.67 },
				ventre = { 0, 0.687, 2.007 },
			},
			Cou = {
				corps = { 0, -1.092, 3.06 },
				ventre = { 0, -1.428, 2.795 },
			},
			CoudeAvD = {
				corps = { -0.276, -0.641, 1.251 },
			},
			CoudeAvG = {
				corps = { 0.276, -0.641, 1.251 },
			},
			EpauleAvD = {
				corps = { -0.277, -0.589, 1.996 },
			},
			EpauleAvG = {
				corps = { 0.277, -0.589, 1.996 },
			},
			GenouArD = {
				corps = { -0.333, 1.601, 1.289 },
			},
			GenouArG = {
				corps = { 0.333, 1.601, 1.289 },
			},
			HancheArD = {
				corps = { -0.342, 1.721, 2.241 },
			},
			HancheArG = {
				corps = { 0.342, 1.721, 2.241 },
			},
			Machoire = {
				ventre = { 0, -1.945, 3.253 },
			},
			PatteArD = {
				accent = { -0.253, 1.887, 0.589 },
				sombre = { -0.253, 1.836, 0.09 },
			},
			PatteArG = {
				accent = { 0.253, 1.887, 0.589 },
				sombre = { 0.253, 1.836, 0.09 },
			},
			PatteAvD = {
				accent = { -0.241, -0.704, 0.552 },
				sombre = { -0.241, -0.704, 0.09 },
			},
			PatteAvG = {
				accent = { 0.241, -0.704, 0.552 },
				sombre = { 0.241, -0.704, 0.09 },
			},
			Poitrine = {
				corps = { 0, -0.697, 2.677 },
				ventre = { 0, -0.628, 2.054 },
			},
			Queue1 = {
				ventre = { 0, 2.301, 2.498 },
			},
			Queue2 = {
				ventre = { 0, 2.435, 2.432 },
			},
			Tete = {
				corne = { 0, -2.106, 5.002 },
				corps = { 0, -1.848, 3.38 },
				sombre = { -0, -2.109, 3.042 },
				ventre = { 0, -1.94, 3.322 },
			},
		},
	},
	faune_cheval = {
		morpho = "Quadrupede",
		dx = 40,
		h = 4.118,
		p = {
			Bassin = { 0, 1.236, 2.355 },
			Colonne = { 0, 0.529, 2.3 },
			Poitrine = { 0, -0.178, 2.303 },
			Cou = { 0, -0.868, 2.479 },
			Tete = { 0, -2.018, 3.629 },
			Machoire = { 0, -2.045, 3.437 },
			EpauleAvG = { 0.258, -0.765, 1.962 },
			CoudeAvG = { 0.239, -0.81, 1.366 },
			PatteAvG = { 0.212, -0.879, 0.769 },
			HancheArG = { 0.299, 1.616, 2.079 },
			GenouArG = { 0.29, 1.202, 1.395 },
			PatteArG = { 0.221, 1.698, 0.836 },
			EpauleAvD = { -0.258, -0.765, 1.962 },
			CoudeAvD = { -0.239, -0.81, 1.366 },
			PatteAvD = { -0.212, -0.879, 0.769 },
			HancheArD = { -0.299, 1.616, 2.079 },
			GenouArD = { -0.29, 1.202, 1.395 },
			PatteArD = { -0.221, 1.698, 0.836 },
			Queue1 = { 0, 1.926, 2.353 },
			Queue2 = { 0, 2.727, 1.792 },
			Racine = { 0, 0, 0 },
		},
		c = {
			accent = { 56, 40, 34 },
			corps = { 150, 96, 62 },
			sombre = { 52, 40, 36 },
			ventre = { 186, 132, 92 },
		},
		m = {
			Bassin = {
				corps = { 0, 1.77, 2.43 },
				ventre = { 0, 1.622, 1.85 },
			},
			Colonne = {
				corps = { 0, 0.522, 2.44 },
				ventre = { 0, 0.518, 1.777 },
			},
			Cou = {
				accent = { 0, -1.397, 3.513 },
				corps = { 0, -1.31, 3.021 },
				ventre = { 0, -1.721, 2.749 },
			},
			CoudeAvD = {
				corps = { -0.239, -0.815, 1.122 },
			},
			CoudeAvG = {
				corps = { 0.239, -0.815, 1.122 },
			},
			EpauleAvD = {
				corps = { -0.236, -0.765, 1.792 },
			},
			EpauleAvG = {
				corps = { 0.236, -0.765, 1.792 },
			},
			GenouArD = {
				corps = { -0.29, 1.412, 1.16 },
			},
			GenouArG = {
				corps = { 0.29, 1.412, 1.16 },
			},
			HancheArD = {
				corps = { -0.296, 1.553, 2.031 },
			},
			HancheArG = {
				corps = { 0.296, 1.553, 2.031 },
			},
			Machoire = {
				ventre = { 0, -2.428, 3.377 },
			},
			PatteArD = {
				accent = { -0.221, 1.681, 0.552 },
				sombre = { -0.221, 1.645, 0.099 },
			},
			PatteArG = {
				accent = { 0.221, 1.681, 0.552 },
				sombre = { 0.221, 1.645, 0.099 },
			},
			PatteAvD = {
				accent = { -0.212, -0.879, 0.515 },
				sombre = { -0.212, -0.879, 0.099 },
			},
			PatteAvG = {
				accent = { 0.212, -0.879, 0.515 },
				sombre = { 0.212, -0.879, 0.099 },
			},
			Poitrine = {
				accent = { 0, -0.638, 3.038 },
				corps = { 0, -0.868, 2.445 },
				ventre = { 0, -0.805, 1.823 },
			},
			Queue1 = {
				accent = { 0, 2.341, 2.052 },
			},
			Queue2 = {
				accent = { 0, 2.888, 1.364 },
			},
			Tete = {
				accent = { 0.004, -2.523, 3.348 },
				corps = { 0, -2.418, 3.451 },
				sombre = { -0, -2.71, 3.183 },
				ventre = { 0, -2.078, 3.872 },
			},
		},
	},
	faune_chevre = {
		morpho = "Quadrupede",
		dx = 0,
		h = 2.335,
		p = {
			Bassin = { 0, 0.726, 1.424 },
			Colonne = { 0, 0.286, 1.394 },
			Poitrine = { 0, -0.155, 1.395 },
			Cou = { 0, -0.585, 1.492 },
			Tete = { 0, -1.091, 1.872 },
			Machoire = { 0, -1.095, 1.769 },
			EpauleAvG = { 0.156, -0.521, 1.207 },
			CoudeAvG = { 0.145, -0.549, 0.841 },
			PatteAvG = { 0.128, -0.592, 0.474 },
			HancheArG = { 0.181, 0.963, 1.272 },
			GenouArG = { 0.175, 0.705, 0.854 },
			PatteArG = { 0.134, 1.049, 0.512 },
			EpauleAvD = { -0.156, -0.521, 1.207 },
			CoudeAvD = { -0.145, -0.549, 0.841 },
			PatteAvD = { -0.128, -0.592, 0.474 },
			HancheArD = { -0.181, 0.963, 1.272 },
			GenouArD = { -0.175, 0.705, 0.854 },
			PatteArD = { -0.134, 1.049, 0.512 },
			Queue1 = { 0, 1.263, 1.574 },
			Queue2 = { 0, 1.352, 1.681 },
			Racine = { 0, 0, 0 },
		},
		c = {
			accent = { 122, 96, 70 },
			corne = { 150, 126, 96 },
			corps = { 206, 196, 178 },
			sombre = { 52, 40, 36 },
			ventre = { 236, 230, 216 },
		},
		m = {
			Bassin = {
				accent = { 0, 1.055, 1.463 },
				corps = { 0, 1.031, 1.492 },
				ventre = { 0, 0.973, 1.145 },
			},
			Colonne = {
				accent = { 0, 0.291, 1.753 },
				corps = { 0, 0.282, 1.47 },
				ventre = { 0, 0.28, 1.106 },
			},
			Cou = {
				accent = { 0, -0.696, 1.854 },
				corps = { 0, -0.806, 1.639 },
				ventre = { 0, -0.968, 1.492 },
			},
			CoudeAvD = {
				corps = { -0.145, -0.556, 0.684 },
			},
			CoudeAvG = {
				corps = { 0.145, -0.556, 0.684 },
			},
			EpauleAvD = {
				corps = { -0.146, -0.522, 1.087 },
			},
			EpauleAvG = {
				corps = { 0.146, -0.522, 1.087 },
			},
			GenouArD = {
				corps = { -0.175, 0.857, 0.704 },
			},
			GenouArG = {
				corps = { 0.175, 0.857, 0.704 },
			},
			HancheArD = {
				corps = { -0.179, 0.904, 1.207 },
			},
			HancheArG = {
				corps = { 0.179, 0.904, 1.207 },
			},
			Machoire = {
				ventre = { 0, -1.243, 1.755 },
			},
			PatteArD = {
				accent = { -0.134, 1.026, 0.327 },
				sombre = { -0.134, 0.992, 0.056 },
			},
			PatteArG = {
				accent = { 0.134, 1.026, 0.327 },
				sombre = { 0.134, 0.992, 0.056 },
			},
			PatteAvD = {
				accent = { -0.128, -0.592, 0.308 },
				sombre = { -0.128, -0.592, 0.056 },
			},
			PatteAvG = {
				accent = { 0.128, -0.592, 0.308 },
				sombre = { 0.128, -0.592, 0.056 },
			},
			Poitrine = {
				accent = { 0, -0.581, 1.478 },
				corps = { 0, -0.526, 1.473 },
				ventre = { 0, -0.54, 1.131 },
			},
			Queue1 = {
				accent = { 0, 1.304, 1.625 },
			},
			Queue2 = {
				accent = { 0, 1.399, 1.723 },
			},
			Tete = {
				corne = { 0, -0.629, 2.133 },
				corps = { 0, -1.204, 1.752 },
				sombre = { -0, -1.334, 1.637 },
				ventre = { 0, -1.276, 1.699 },
			},
		},
	},
	faune_cigogne = {
		morpho = "Volant",
		dx = 160,
		h = 1.564,
		p = {
			Corps = { 0, -0.368, 0.348 },
			Tete = { 0, -1.053, 0.393 },
			AileG = { 0.167, -0.159, 0.378 },
			BoutAileG = { 1.518, -0.012, 0.433 },
			SerreG = { 0.085, 0.333, 0.196 },
			AileD = { -0.167, -0.159, 0.378 },
			BoutAileD = { -1.518, -0.012, 0.433 },
			SerreD = { -0.085, 0.333, 0.196 },
			Racine = { 0, 0, 0 },
		},
		c = {
			corne = { 212, 62, 52 },
			corps = { 242, 242, 240 },
			pied = { 212, 72, 62 },
			sombre = { 58, 58, 70 },
			ventre = { 250, 250, 248 },
		},
		m = {
			AileD = {
				corps = { -0.802, -0.106, 0.402 },
			},
			AileG = {
				corps = { 0.802, -0.106, 0.402 },
			},
			BoutAileD = {
				corps = { -1.943, -0.005, 0.466 },
				sombre = { -2.589, 0.313, 0.571 },
			},
			BoutAileG = {
				corps = { 1.943, -0.005, 0.466 },
				sombre = { 2.589, 0.313, 0.571 },
			},
			Corps = {
				corps = { 0, -0.027, 0.384 },
				ventre = { 0, -0.203, 0.219 },
			},
			SerreD = {
				pied = { -0.091, 1.197, 0.113 },
			},
			SerreG = {
				pied = { 0.091, 1.197, 0.113 },
			},
			Tete = {
				corne = { 0, -1.787, 1.408 },
				corps = { 0.003, -1.245, 0.899 },
				sombre = { 0, -1.414, 1.503 },
			},
		},
	},
	faune_corbeau = {
		morpho = "Volant",
		dx = 40,
		h = 0.801,
		p = {
			Corps = { 0, -0.276, 0.39 },
			Tete = { 0, -0.732, 0.429 },
			AileG = { 0.142, -0.173, 0.416 },
			BoutAileG = { 0.92, 0.022, 0.489 },
			SerreG = { 0.072, 0.1, 0.261 },
			AileD = { -0.142, -0.173, 0.416 },
			BoutAileD = { -0.92, 0.022, 0.489 },
			SerreD = { -0.072, 0.1, 0.261 },
			Racine = { 0, 0, 0 },
		},
		c = {
			accent = { 88, 96, 136 },
			corne = { 70, 70, 80 },
			corps = { 66, 66, 84 },
			pied = { 70, 66, 74 },
			sombre = { 54, 54, 68 },
			ventre = { 60, 60, 76 },
		},
		m = {
			AileD = {
				accent = { -0.52, -0.09, 0.45 },
				corps = { -0.527, -0.09, 0.425 },
			},
			AileG = {
				accent = { 0.52, -0.09, 0.45 },
				corps = { 0.527, -0.09, 0.425 },
			},
			BoutAileD = {
				accent = { -1.356, 0.058, 0.645 },
				corps = { -1.356, 0.058, 0.612 },
				sombre = { -1.573, 0.405, 0.673 },
			},
			BoutAileG = {
				accent = { 1.356, 0.058, 0.645 },
				corps = { 1.356, 0.058, 0.612 },
				sombre = { 1.573, 0.405, 0.673 },
			},
			Corps = {
				accent = { 0, -0.203, 0.421 },
				corps = { 0, 0.198, 0.369 },
			},
			SerreD = {
				pied = { -0.077, 0.457, 0.149 },
			},
			SerreG = {
				pied = { 0.077, 0.457, 0.149 },
			},
			Tete = {
				corne = { 0, -1.117, 0.537 },
				corps = { 0.005, -0.801, 0.549 },
				sombre = { 0, -0.902, 0.632 },
				ventre = { 0.006, -0.728, 0.387 },
			},
		},
	},
	faune_daim = {
		morpho = "Quadrupede",
		dx = 120,
		h = 3.655,
		p = {
			Bassin = { 0, 1.183, 1.742 },
			Colonne = { 0, 0.641, 1.705 },
			Poitrine = { 0, 0.099, 1.707 },
			Cou = { 0, -0.43, 1.824 },
			Tete = { 0, -1.212, 2.514 },
			Machoire = { 0, -1.201, 2.394 },
			EpauleAvG = { 0.193, -0.351, 1.479 },
			CoudeAvG = { 0.179, -0.385, 1.03 },
			PatteAvG = { 0.159, -0.438, 0.581 },
			HancheArG = { 0.224, 1.474, 1.558 },
			GenouArG = { 0.217, 1.157, 1.046 },
			PatteArG = { 0.166, 1.58, 0.627 },
			EpauleAvD = { -0.193, -0.351, 1.479 },
			CoudeAvD = { -0.179, -0.385, 1.03 },
			PatteAvD = { -0.159, -0.438, 0.581 },
			HancheArD = { -0.224, 1.474, 1.558 },
			GenouArD = { -0.217, 1.157, 1.046 },
			PatteArD = { -0.166, 1.58, 0.627 },
			Queue1 = { 0, 1.823, 1.801 },
			Queue2 = { 0, 2.052, 1.694 },
			Racine = { 0, 0, 0 },
		},
		c = {
			accent = { 96, 66, 44 },
			corne = { 206, 184, 140 },
			corps = { 176, 124, 72 },
			sombre = { 52, 40, 36 },
			ventre = { 236, 222, 196 },
		},
		m = {
			Bassin = {
				accent = { 0, 1.587, 1.789 },
				corps = { 0, 1.557, 1.825 },
				ventre = { 0, 1.395, 1.661 },
			},
			Colonne = {
				accent = { 0, 0.647, 2.14 },
				corps = { 0, 0.638, 1.798 },
				ventre = { 0, 0.635, 1.604 },
			},
			Cou = {
				accent = { 0, -0.63, 2.365 },
				corps = { 0, -0.778, 2.121 },
				ventre = { 0, -0.994, 1.953 },
			},
			CoudeAvD = {
				corps = { -0.179, -0.393, 0.84 },
			},
			CoudeAvG = {
				corps = { 0.179, -0.393, 0.84 },
			},
			EpauleAvD = {
				corps = { -0.18, -0.351, 1.336 },
			},
			EpauleAvG = {
				corps = { 0.18, -0.351, 1.336 },
			},
			GenouArD = {
				corps = { -0.217, 1.344, 0.864 },
			},
			GenouArG = {
				corps = { 0.217, 1.344, 0.864 },
			},
			HancheArD = {
				corps = { -0.222, 1.406, 1.487 },
			},
			HancheArG = {
				corps = { 0.222, 1.406, 1.487 },
			},
			Machoire = {
				ventre = { 0, -1.385, 2.342 },
			},
			PatteArD = {
				accent = { -0.166, 1.552, 0.397 },
				sombre = { -0.166, 1.509, 0.065 },
			},
			PatteArG = {
				accent = { 0.166, 1.552, 0.397 },
				sombre = { 0.166, 1.509, 0.065 },
			},
			PatteAvD = {
				accent = { -0.159, -0.438, 0.374 },
				sombre = { -0.159, -0.438, 0.065 },
			},
			PatteAvG = {
				accent = { 0.159, -0.438, 0.374 },
				sombre = { 0.159, -0.438, 0.065 },
			},
			Poitrine = {
				accent = { 0, -0.424, 1.808 },
				corps = { 0, -0.356, 1.801 },
				ventre = { 0, -0.36, 1.555 },
			},
			Queue1 = {
				accent = { 0, 1.936, 1.751 },
			},
			Queue2 = {
				accent = { 0, 2.143, 1.616 },
			},
			Tete = {
				corne = { 0, -1.659, 3.093 },
				corps = { 0, -1.339, 2.411 },
				sombre = { -0, -1.495, 2.195 },
				ventre = { 0, -1.45, 2.372 },
			},
		},
	},
	faune_dinde = {
		morpho = "Volant",
		dx = 160,
		h = 1.938,
		p = {
			Corps = { 0, -0.371, 1.014 },
			Tete = { 0, -0.813, 1.183 },
			AileG = { 0.405, -0.457, 1.175 },
			BoutAileG = { 0.451, -0.3, 1.152 },
			SerreG = { 0.175, -0.348, 0.761 },
			AileD = { -0.405, -0.457, 1.175 },
			BoutAileD = { -0.451, -0.3, 1.152 },
			SerreD = { -0.175, -0.348, 0.761 },
			Racine = { 0, 0, 0 },
		},
		c = {
			accent = { 118, 150, 176 },
			corne = { 190, 170, 130 },
			corps = { 112, 80, 54 },
			pied = { 196, 128, 118 },
			queue = { 168, 126, 74 },
			rouge = { 200, 60, 56 },
			sombre = { 52, 40, 36 },
			ventre = { 92, 68, 50 },
		},
		m = {
			AileD = {
				corps = { -0.428, -0.398, 1.152 },
			},
			AileG = {
				corps = { 0.428, -0.398, 1.152 },
			},
			BoutAileD = {
				corps = { -0.398, -0.085, 1.146 },
			},
			BoutAileG = {
				corps = { 0.398, -0.085, 1.146 },
			},
			Corps = {
				accent = { 0, 0.709, 1.347 },
				corps = { 0, -0.331, 1.128 },
				queue = { 0, 0.754, 1.341 },
				ventre = { 0, -0.297, 0.833 },
			},
			SerreD = {
				pied = { -0.184, -0.501, 0.382 },
			},
			SerreG = {
				pied = { 0.184, -0.501, 0.382 },
			},
			Tete = {
				accent = { 0.003, -0.994, 1.49 },
				corne = { 0, -1.262, 1.764 },
				corps = { 0.003, -0.791, 1.153 },
				rouge = { 0, -1.173, 1.771 },
				sombre = { 0, -1.172, 1.813 },
			},
		},
	},
	faune_ecureuil = {
		morpho = "Quadrupede",
		dx = 80,
		h = 1.643,
		p = {
			Bassin = { 0, 0.119, 0.499 },
			Colonne = { 0, -0.028, 0.52 },
			Poitrine = { 0, -0.174, 0.522 },
			Cou = { 0, -0.381, 0.522 },
			Tete = { 0, -0.519, 0.625 },
			Machoire = { 0, -0.567, 0.513 },
			EpauleAvG = { 0.155, -0.312, 0.418 },
			CoudeAvG = { 0.172, -0.347, 0.263 },
			PatteAvG = { 0.172, -0.381, 0.142 },
			HancheArG = { 0.207, 0.171, 0.418 },
			GenouArG = { 0.242, 0.033, 0.28 },
			PatteArG = { 0.172, 0.274, 0.125 },
			EpauleAvD = { -0.155, -0.312, 0.418 },
			CoudeAvD = { -0.172, -0.347, 0.263 },
			PatteAvD = { -0.172, -0.381, 0.142 },
			HancheArD = { -0.207, 0.171, 0.418 },
			GenouArD = { -0.242, 0.033, 0.28 },
			PatteArD = { -0.172, 0.274, 0.125 },
			Queue1 = { 0, 0.309, 0.418 },
			Queue2 = { 0, 0.619, 0.936 },
			Racine = { 0, 0, 0 },
		},
		c = {
			accent = { 140, 70, 38 },
			corps = { 196, 100, 50 },
			sombre = { 52, 40, 36 },
			ventre = { 246, 236, 218 },
		},
		m = {
			Bassin = {
				corps = { 0, 0.266, 0.504 },
				ventre = { 0, 0.197, 0.385 },
			},
			Colonne = {
				corps = { 0, -0.011, 0.628 },
				ventre = { 0, -0.028, 0.396 },
			},
			Cou = {
				corps = { 0, -0.393, 0.635 },
				ventre = { 0, -0.497, 0.497 },
			},
			CoudeAvD = {
				corps = { -0.173, -0.351, 0.227 },
			},
			CoudeAvG = {
				corps = { 0.173, -0.351, 0.227 },
			},
			EpauleAvD = {
				corps = { -0.141, -0.314, 0.41 },
			},
			EpauleAvG = {
				corps = { 0.141, -0.314, 0.41 },
			},
			GenouArD = {
				corps = { -0.23, 0.126, 0.23 },
			},
			GenouArG = {
				corps = { 0.23, 0.126, 0.23 },
			},
			HancheArD = {
				corps = { -0.213, 0.171, 0.468 },
			},
			HancheArG = {
				corps = { 0.213, 0.171, 0.468 },
			},
			Machoire = {
				ventre = { 0, -0.612, 0.597 },
			},
			PatteArD = {
				ventre = { -0.172, 0.18, 0.083 },
			},
			PatteArG = {
				ventre = { 0.172, 0.18, 0.083 },
			},
			PatteAvD = {
				ventre = { -0.173, -0.418, 0.095 },
			},
			PatteAvG = {
				ventre = { 0.173, -0.418, 0.095 },
			},
			Poitrine = {
				corps = { 0, -0.358, 0.535 },
				ventre = { 0, -0.312, 0.41 },
			},
			Queue1 = {
				corps = { 0, 0.531, 0.678 },
			},
			Queue2 = {
				accent = { 0, 0.102, 1.453 },
				corps = { 0, 0.4, 1.256 },
			},
			Tete = {
				accent = { 0, -0.454, 0.931 },
				corps = { 0, -0.604, 0.697 },
				sombre = { -0.001, -0.733, 0.55 },
				ventre = { -0.011, -0.643, 0.517 },
			},
		},
	},
	faune_elan = {
		morpho = "Quadrupede",
		dx = 160,
		h = 4.324,
		p = {
			Bassin = { 0, 1.932, 3.073 },
			Colonne = { 0, 1.083, 3.043 },
			Poitrine = { 0, 0.235, 3.096 },
			Cou = { 0, -0.593, 3.247 },
			Tete = { 0, -1.513, 3.247 },
			Machoire = { 0, -1.429, 3.04 },
			EpauleAvG = { 0.348, -0.469, 2.523 },
			CoudeAvG = { 0.323, -0.523, 1.758 },
			PatteAvG = { 0.286, -0.606, 0.993 },
			HancheArG = { 0.404, 2.387, 2.687 },
			GenouArG = { 0.391, 1.891, 1.805 },
			PatteArG = { 0.298, 2.553, 1.084 },
			EpauleAvD = { -0.348, -0.469, 2.523 },
			CoudeAvD = { -0.323, -0.523, 1.758 },
			PatteAvD = { -0.286, -0.606, 0.993 },
			HancheArD = { -0.404, 2.387, 2.687 },
			GenouArD = { -0.391, 1.891, 1.805 },
			PatteArD = { -0.298, 2.553, 1.084 },
			Queue1 = { 0, 2.958, 3.121 },
			Queue2 = { 0, 3.044, 2.971 },
			Racine = { 0, 0, 0 },
		},
		c = {
			corne = { 206, 184, 140 },
			corps = { 92, 70, 56 },
			sombre = { 52, 40, 36 },
			ventre = { 190, 166, 136 },
		},
		m = {
			Bassin = {
				corps = { 0, 2.588, 3.183 },
				ventre = { 0, 2.377, 2.37 },
			},
			Colonne = {
				corps = { 0, 1.05, 3.317 },
				ventre = { 0, 1.03, 2.225 },
			},
			Cou = {
				corps = { 0, -1.053, 3.393 },
				ventre = { 0, -1.053, 2.551 },
			},
			CoudeAvD = {
				ventre = { -0.323, -0.523, 1.456 },
			},
			CoudeAvG = {
				ventre = { 0.323, -0.523, 1.456 },
			},
			EpauleAvD = {
				corps = { -0.315, -0.469, 2.33 },
			},
			EpauleAvG = {
				corps = { 0.315, -0.469, 2.33 },
			},
			GenouArD = {
				ventre = { -0.391, 2.166, 1.51 },
			},
			GenouArG = {
				ventre = { 0.391, 2.166, 1.51 },
			},
			HancheArD = {
				corps = { -0.4, 2.352, 2.683 },
			},
			HancheArG = {
				corps = { 0.4, 2.352, 2.683 },
			},
			Machoire = {
				ventre = { 0, -1.763, 2.762 },
			},
			PatteArD = {
				sombre = { -0.298, 2.443, 0.119 },
				ventre = { -0.298, 2.513, 0.707 },
			},
			PatteArG = {
				sombre = { 0.298, 2.443, 0.119 },
				ventre = { 0.298, 2.513, 0.707 },
			},
			PatteAvD = {
				sombre = { -0.286, -0.606, 0.119 },
				ventre = { -0.286, -0.606, 0.659 },
			},
			PatteAvG = {
				sombre = { 0.286, -0.606, 0.119 },
				ventre = { 0.286, -0.606, 0.659 },
			},
			Poitrine = {
				corps = { 0, -0.575, 3.343 },
				ventre = { 0, -0.51, 2.279 },
			},
			Queue1 = {
				ventre = { 0, 2.992, 3.051 },
			},
			Queue2 = {
				ventre = { 0, 3.066, 2.89 },
			},
			Tete = {
				corne = { 0, -2.245, 3.7 },
				corps = { 0, -1.708, 2.821 },
				sombre = { -0, -1.989, 2.365 },
				ventre = { 0, -1.943, 2.794 },
			},
		},
	},
	faune_faisan = {
		morpho = "Volant",
		dx = 160,
		h = 1.283,
		p = {
			Corps = { 0, -0.523, 0.686 },
			Tete = { 0, -0.877, 0.863 },
			AileG = { 0.248, -0.7, 0.762 },
			BoutAileG = { 0.263, -0.396, 0.724 },
			SerreG = { 0.114, -0.498, 0.509 },
			AileD = { -0.248, -0.7, 0.762 },
			BoutAileD = { -0.263, -0.396, 0.724 },
			SerreD = { -0.114, -0.498, 0.509 },
			Racine = { 0, 0, 0 },
		},
		c = {
			accent = { 36, 96, 86 },
			corne = { 214, 200, 160 },
			corps = { 170, 92, 44 },
			pied = { 150, 140, 120 },
			queue = { 160, 118, 66 },
			rouge = { 196, 52, 48 },
			sombre = { 52, 40, 36 },
			ventre = { 246, 240, 228 },
		},
		m = {
			AileD = {
				corps = { -0.256, -0.561, 0.736 },
			},
			AileG = {
				corps = { 0.256, -0.561, 0.736 },
			},
			BoutAileD = {
				queue = { -0.233, -0.12, 0.716 },
				sombre = { -0.219, -0.056, 0.621 },
			},
			BoutAileG = {
				queue = { 0.233, -0.12, 0.716 },
				sombre = { 0.219, -0.056, 0.621 },
			},
			Corps = {
				corps = { 0, -0.495, 0.798 },
				queue = { 0, 0.536, 0.563 },
				sombre = { 0, 0.591, 0.576 },
				ventre = { 0, -0.527, 0.605 },
			},
			SerreD = {
				pied = { -0.114, -0.597, 0.257 },
			},
			SerreG = {
				pied = { 0.114, -0.597, 0.257 },
			},
			Tete = {
				accent = { 0.004, -0.924, 0.96 },
				corne = { 0, -1.21, 1.162 },
				rouge = { 0, -1.127, 1.207 },
				sombre = { 0, -1.122, 1.234 },
				ventre = { 0.004, -0.906, 0.944 },
			},
		},
	},
	faune_faucon = {
		morpho = "Volant",
		dx = 160,
		h = 0.759,
		p = {
			Corps = { 0, -0.332, 0.374 },
			Tete = { 0, -0.781, 0.413 },
			AileG = { 0.142, -0.227, 0.4 },
			BoutAileG = { 0.863, 0.101, 0.469 },
			SerreG = { 0.072, 0.046, 0.245 },
			AileD = { -0.142, -0.227, 0.4 },
			BoutAileD = { -0.863, 0.101, 0.469 },
			SerreD = { -0.072, 0.046, 0.245 },
			Racine = { 0, 0, 0 },
		},
		c = {
			accent = { 64, 70, 84 },
			corne = { 232, 190, 60 },
			corps = { 98, 118, 146 },
			pied = { 232, 190, 60 },
			sombre = { 56, 54, 62 },
			ventre = { 232, 224, 210 },
		},
		m = {
			AileD = {
				corps = { -0.497, -0.074, 0.432 },
				ventre = { -0.497, -0.074, 0.413 },
			},
			AileG = {
				corps = { 0.497, -0.074, 0.432 },
				ventre = { 0.497, -0.074, 0.413 },
			},
			BoutAileD = {
				corps = { -1.264, 0.323, 0.614 },
				sombre = { -1.474, 0.612, 0.642 },
				ventre = { -1.264, 0.323, 0.588 },
			},
			BoutAileG = {
				corps = { 1.264, 0.323, 0.614 },
				sombre = { 1.474, 0.612, 0.642 },
				ventre = { 1.264, 0.323, 0.588 },
			},
			Corps = {
				accent = { 0, 0.662, 0.397 },
				corps = { 0, -0.261, 0.402 },
				ventre = { 0, -0.223, 0.264 },
			},
			SerreD = {
				pied = { -0.078, 0.381, 0.14 },
			},
			SerreG = {
				pied = { 0.078, 0.381, 0.14 },
			},
			Tete = {
				accent = { 0, -0.907, 0.503 },
				corne = { 0, -1.045, 0.42 },
				corps = { 0.005, -0.781, 0.451 },
				sombre = { 0, -0.926, 0.537 },
				ventre = { 0.005, -0.818, 0.406 },
			},
		},
	},
	faune_grue = {
		morpho = "Volant",
		dx = 120,
		h = 1.705,
		p = {
			Corps = { 0, -0.435, 0.334 },
			Tete = { 0, -1.119, 0.375 },
			AileG = { 0.152, -0.225, 0.362 },
			BoutAileG = { 1.38, -0.087, 0.417 },
			SerreG = { 0.077, 0.266, 0.196 },
			AileD = { -0.152, -0.225, 0.362 },
			BoutAileD = { -1.38, -0.087, 0.417 },
			SerreD = { -0.077, 0.266, 0.196 },
			Racine = { 0, 0, 0 },
		},
		c = {
			accent = { 64, 68, 78 },
			corne = { 206, 196, 140 },
			corps = { 150, 156, 164 },
			pied = { 66, 62, 66 },
			rouge = { 200, 56, 52 },
			sombre = { 62, 62, 72 },
			ventre = { 214, 218, 222 },
		},
		m = {
			AileD = {
				corps = { -0.729, -0.175, 0.385 },
			},
			AileG = {
				corps = { 0.729, -0.175, 0.385 },
			},
			BoutAileD = {
				corps = { -1.765, -0.081, 0.45 },
				sombre = { -2.353, 0.214, 0.555 },
			},
			BoutAileG = {
				corps = { 1.765, -0.081, 0.45 },
				sombre = { 2.353, 0.214, 0.555 },
			},
			Corps = {
				corps = { 0, -0.118, 0.367 },
				ventre = { 0, -0.269, 0.217 },
			},
			SerreD = {
				pied = { -0.083, 1.061, 0.112 },
			},
			SerreG = {
				pied = { 0.083, 1.061, 0.112 },
			},
			Tete = {
				accent = { 0.003, -1.321, 0.962 },
				corne = { 0, -1.72, 1.55 },
				rouge = { 0, -1.432, 1.678 },
				sombre = { 0, -1.494, 1.623 },
				ventre = { 0.003, -1.311, 0.933 },
			},
		},
	},
	faune_heron = {
		morpho = "Volant",
		dx = 80,
		h = 1.984,
		p = {
			Corps = { 0, -0.284, 0.332 },
			Tete = { 0, -0.84, 0.368 },
			AileG = { 0.132, -0.128, 0.356 },
			BoutAileG = { 1.196, 0.003, 0.416 },
			SerreG = { 0.067, 0.249, 0.212 },
			AileD = { -0.132, -0.128, 0.356 },
			BoutAileD = { -1.196, 0.003, 0.416 },
			SerreD = { -0.067, 0.249, 0.212 },
			Racine = { 0, 0, 0 },
		},
		c = {
			accent = { 56, 62, 78 },
			corne = { 232, 190, 70 },
			corps = { 132, 148, 166 },
			pied = { 150, 134, 84 },
			sombre = { 62, 62, 74 },
			ventre = { 226, 230, 234 },
		},
		m = {
			AileD = {
				corps = { -0.634, -0.079, 0.382 },
			},
			AileG = {
				corps = { 0.634, -0.079, 0.382 },
			},
			BoutAileD = {
				corps = { -1.528, 0.009, 0.454 },
				sombre = { -2.039, 0.261, 0.565 },
			},
			BoutAileG = {
				corps = { 1.528, 0.009, 0.454 },
				sombre = { 2.039, 0.261, 0.565 },
			},
			Corps = {
				corps = { 0, -0.038, 0.36 },
				ventre = { 0, -0.149, 0.23 },
			},
			SerreD = {
				pied = { -0.072, 1.11, 0.122 },
			},
			SerreG = {
				pied = { 0.072, 1.11, 0.122 },
			},
			Tete = {
				accent = { 0, -1.253, 1.867 },
				corne = { 0, -1.749, 1.767 },
				corps = { 0.003, -0.968, 1.051 },
				sombre = { 0, -1.394, 1.861 },
				ventre = { -0.002, -1.135, 1.056 },
			},
		},
	},
	faune_hibou = {
		morpho = "Volant",
		dx = 80,
		h = 0.917,
		p = {
			Corps = { 0, -0.145, 0.436 },
			Tete = { 0, -0.533, 0.489 },
			AileG = { 0.192, -0.068, 0.471 },
			BoutAileG = { 0.846, 0.076, 0.545 },
			SerreG = { 0.098, 0.147, 0.261 },
			AileD = { -0.192, -0.068, 0.471 },
			BoutAileD = { -0.846, 0.076, 0.545 },
			SerreD = { -0.098, 0.147, 0.261 },
			Racine = { 0, 0, 0 },
		},
		c = {
			accent = { 98, 72, 50 },
			corne = { 84, 70, 60 },
			corps = { 166, 126, 82 },
			pied = { 206, 176, 120 },
			sombre = { 56, 44, 38 },
			ventre = { 216, 192, 152 },
		},
		m = {
			AileD = {
				accent = { -0.501, -0.016, 0.504 },
				corps = { -0.515, -0.016, 0.472 },
			},
			AileG = {
				accent = { 0.501, -0.016, 0.504 },
				corps = { 0.515, -0.016, 0.472 },
			},
			BoutAileD = {
				accent = { -1.239, 0.076, 0.703 },
				corps = { -1.239, 0.076, 0.66 },
				sombre = { -1.444, 0.46, 0.728 },
			},
			BoutAileG = {
				accent = { 1.239, 0.076, 0.703 },
				corps = { 1.239, 0.076, 0.66 },
				sombre = { 1.444, 0.46, 0.728 },
			},
			Corps = {
				accent = { 0, 0.64, 0.47 },
				corps = { 0, -0.102, 0.464 },
				ventre = { 0, -0.051, 0.288 },
			},
			SerreD = {
				pied = { -0.105, 0.429, 0.149 },
			},
			SerreG = {
				pied = { 0.105, 0.429, 0.149 },
			},
			Tete = {
				accent = { 0, -0.688, 0.817 },
				corne = { 0, -0.908, 0.487 },
				corps = { 0, -0.701, 0.553 },
				sombre = { 0, -0.74, 0.591 },
				ventre = { 0.006, -0.585, 0.501 },
			},
		},
	},
	faune_lapin = {
		morpho = "Quadrupede",
		dx = 0,
		h = 1.211,
		p = {
			Bassin = { 0, 0.276, 0.533 },
			Colonne = { 0, 0.089, 0.512 },
			Poitrine = { 0, -0.098, 0.475 },
			Cou = { 0, -0.299, 0.45 },
			Tete = { 0, -0.471, 0.594 },
			Machoire = { 0, -0.554, 0.476 },
			EpauleAvG = { 0.187, -0.27, 0.335 },
			CoudeAvG = { 0.201, -0.285, 0.22 },
			PatteAvG = { 0.201, -0.299, 0.122 },
			HancheArG = { 0.273, 0.334, 0.479 },
			GenouArG = { 0.287, 0.19, 0.263 },
			PatteArG = { 0.216, 0.506, 0.134 },
			EpauleAvD = { -0.187, -0.27, 0.335 },
			CoudeAvD = { -0.201, -0.285, 0.22 },
			PatteAvD = { -0.201, -0.299, 0.122 },
			HancheArD = { -0.273, 0.334, 0.479 },
			GenouArD = { -0.287, 0.19, 0.263 },
			PatteArD = { -0.216, 0.506, 0.134 },
			Queue1 = { 0, 0.592, 0.479 },
			Queue2 = { 0, 0.722, 0.522 },
			Racine = { 0, 0, 0 },
		},
		c = {
			accent = { 232, 160, 168 },
			corps = { 150, 128, 106 },
			sombre = { 52, 40, 36 },
			ventre = { 236, 228, 216 },
		},
		m = {
			Bassin = {
				corps = { 0, 0.481, 0.59 },
				ventre = { 0, 0.416, 0.273 },
			},
			Colonne = {
				corps = { 0, 0.067, 0.585 },
				ventre = { 0, 0.103, 0.256 },
			},
			Cou = {
				corps = { 0.009, -0.344, 0.548 },
				ventre = { 0.009, -0.434, 0.447 },
			},
			CoudeAvD = {
				corps = { -0.201, -0.285, 0.206 },
			},
			CoudeAvG = {
				corps = { 0.201, -0.285, 0.206 },
			},
			EpauleAvD = {
				corps = { -0.177, -0.27, 0.344 },
			},
			EpauleAvG = {
				corps = { 0.177, -0.27, 0.344 },
			},
			GenouArD = {
				corps = { -0.283, 0.311, 0.231 },
			},
			GenouArG = {
				corps = { 0.283, 0.311, 0.231 },
			},
			HancheArD = {
				corps = { -0.258, 0.334, 0.583 },
			},
			HancheArG = {
				corps = { 0.258, 0.334, 0.583 },
			},
			Machoire = {
				ventre = { 0, -0.564, 0.573 },
			},
			PatteArD = {
				ventre = { -0.216, 0.379, 0.096 },
			},
			PatteArG = {
				ventre = { 0.216, 0.379, 0.096 },
			},
			PatteAvD = {
				ventre = { -0.201, -0.338, 0.085 },
			},
			PatteAvG = {
				ventre = { 0.201, -0.338, 0.085 },
			},
			Poitrine = {
				corps = { 0, -0.288, 0.487 },
				ventre = { 0, -0.195, 0.24 },
			},
			Queue1 = {
				ventre = { 0, 0.664, 0.513 },
			},
			Queue2 = {
				ventre = { 0, 0.779, 0.551 },
			},
			Tete = {
				accent = { 0, -0.564, 0.778 },
				corps = { 0, -0.524, 0.821 },
				sombre = { -0, -0.614, 0.614 },
				ventre = { 0, -0.64, 0.49 },
			},
		},
	},
	faune_lievre = {
		morpho = "Quadrupede",
		dx = 40,
		h = 1.594,
		p = {
			Bassin = { 0, 0.392, 0.795 },
			Colonne = { 0, 0.177, 0.776 },
			Poitrine = { 0, -0.039, 0.749 },
			Cou = { 0, -0.342, 0.744 },
			Tete = { 0, -0.57, 0.883 },
			Machoire = { 0, -0.653, 0.788 },
			EpauleAvG = { 0.152, -0.266, 0.643 },
			CoudeAvG = { 0.164, -0.292, 0.39 },
			PatteAvG = { 0.164, -0.317, 0.162 },
			HancheArG = { 0.215, 0.493, 0.719 },
			GenouArG = { 0.228, 0.24, 0.403 },
			PatteArG = { 0.164, 0.67, 0.2 },
			EpauleAvD = { -0.152, -0.266, 0.643 },
			CoudeAvD = { -0.164, -0.292, 0.39 },
			PatteAvD = { -0.164, -0.317, 0.162 },
			HancheArD = { -0.215, 0.493, 0.719 },
			GenouArD = { -0.228, 0.24, 0.403 },
			PatteArD = { -0.164, 0.67, 0.2 },
			Queue1 = { 0, 0.796, 0.757 },
			Queue2 = { 0, 0.898, 0.769 },
			Racine = { 0, 0, 0 },
		},
		c = {
			accent = { 224, 150, 100 },
			corps = { 176, 134, 84 },
			sombre = { 40, 32, 30 },
			ventre = { 238, 224, 200 },
		},
		m = {
			Bassin = {
				corps = { 0, 0.596, 0.843 },
				ventre = { 0, 0.552, 0.582 },
			},
			Colonne = {
				corps = { 0, 0.163, 0.834 },
				ventre = { 0, 0.185, 0.552 },
			},
			Cou = {
				corps = { 0.007, -0.423, 0.836 },
				ventre = { 0.007, -0.491, 0.735 },
			},
			CoudeAvD = {
				corps = { -0.164, -0.292, 0.302 },
			},
			CoudeAvG = {
				corps = { 0.164, -0.292, 0.302 },
			},
			EpauleAvD = {
				corps = { -0.145, -0.267, 0.569 },
			},
			EpauleAvG = {
				corps = { 0.145, -0.267, 0.569 },
			},
			GenouArD = {
				corps = { -0.224, 0.424, 0.329 },
			},
			GenouArG = {
				corps = { 0.224, 0.424, 0.329 },
			},
			HancheArD = {
				corps = { -0.214, 0.457, 0.733 },
			},
			HancheArG = {
				corps = { 0.214, 0.457, 0.733 },
			},
			Machoire = {
				ventre = { 0, -0.678, 0.869 },
			},
			PatteArD = {
				ventre = { -0.164, 0.503, 0.122 },
			},
			PatteArG = {
				ventre = { 0.164, 0.503, 0.122 },
			},
			PatteAvD = {
				ventre = { -0.164, -0.367, 0.099 },
			},
			PatteAvG = {
				ventre = { 0.164, -0.367, 0.099 },
			},
			Poitrine = {
				corps = { 0, -0.277, 0.765 },
				ventre = { 0, -0.205, 0.535 },
			},
			Queue1 = {
				ventre = { 0, 0.86, 0.787 },
			},
			Queue2 = {
				sombre = { 0, 0.948, 0.795 },
			},
			Tete = {
				accent = { 0, -0.711, 1.121 },
				corps = { 0, -0.635, 1.166 },
				sombre = { 0, -0.57, 1.238 },
				ventre = { 0, -0.768, 0.783 },
			},
		},
	},
	faune_loup = {
		morpho = "Quadrupede",
		dx = 80,
		h = 2.021,
		p = {
			Bassin = { 0, 0.676, 1.303 },
			Colonne = { 0, 0.183, 1.265 },
			Poitrine = { 0, -0.31, 1.267 },
			Cou = { 0, -0.79, 1.39 },
			Tete = { 0, -1.296, 1.339 },
			Machoire = { 0, -1.381, 1.178 },
			EpauleAvG = { 0.163, -0.718, 1.029 },
			CoudeAvG = { 0.151, -0.749, 0.717 },
			PatteAvG = { 0.134, -0.798, 0.404 },
			HancheArG = { 0.189, 0.94, 1.111 },
			GenouArG = { 0.183, 0.652, 0.746 },
			PatteArG = { 0.14, 0.969, 0.447 },
			EpauleAvD = { -0.163, -0.718, 1.029 },
			CoudeAvD = { -0.151, -0.749, 0.717 },
			PatteAvD = { -0.134, -0.798, 0.404 },
			HancheArD = { -0.189, 0.94, 1.111 },
			GenouArD = { -0.183, 0.652, 0.746 },
			PatteArD = { -0.14, 0.969, 0.447 },
			Queue1 = { 0, 1.167, 1.269 },
			Queue2 = { 0, 1.617, 0.882 },
			Racine = { 0, 0, 0 },
		},
		c = {
			accent = { 84, 82, 86 },
			corps = { 140, 140, 142 },
			sombre = { 52, 40, 36 },
			ventre = { 216, 212, 204 },
		},
		m = {
			Bassin = {
				accent = { 0, 1.045, 1.355 },
				corps = { 0, 1.008, 1.403 },
				ventre = { 0, 0.976, 1.076 },
			},
			Colonne = {
				accent = { 0, 0.188, 1.638 },
				corps = { 0, 0.183, 1.42 },
				ventre = { 0, 0.176, 1.041 },
			},
			Cou = {
				accent = { 0, -1.073, 1.694 },
				corps = { 0, -1.069, 1.44 },
				ventre = { 0, -1.02, 1.154 },
			},
			CoudeAvD = {
				corps = { -0.151, -0.749, 0.62 },
			},
			CoudeAvG = {
				corps = { 0.151, -0.749, 0.62 },
			},
			EpauleAvD = {
				corps = { -0.143, -0.718, 0.977 },
			},
			EpauleAvG = {
				corps = { 0.143, -0.718, 0.977 },
			},
			GenouArD = {
				corps = { -0.183, 0.764, 0.643 },
			},
			GenouArG = {
				corps = { 0.183, 0.764, 0.643 },
			},
			HancheArD = {
				corps = { -0.187, 0.892, 1.136 },
			},
			HancheArG = {
				corps = { 0.187, 0.892, 1.136 },
			},
			Machoire = {
				ventre = { 0, -1.45, 1.314 },
			},
			PatteArD = {
				accent = { -0.14, 0.876, 0.271 },
			},
			PatteArG = {
				accent = { 0.14, 0.876, 0.271 },
			},
			PatteAvD = {
				accent = { -0.134, -0.891, 0.244 },
			},
			PatteAvG = {
				accent = { 0.134, -0.891, 0.244 },
			},
			Poitrine = {
				accent = { 0, -0.788, 1.372 },
				corps = { 0, -0.714, 1.532 },
				ventre = { 0, -0.741, 1.035 },
			},
			Queue1 = {
				corps = { 0, 1.457, 1.085 },
			},
			Queue2 = {
				accent = { 0, 1.646, 0.514 },
			},
			Tete = {
				corps = { 0, -1.444, 1.46 },
				sombre = { -0, -1.613, 1.246 },
				ventre = { 0, -1.457, 1.416 },
			},
		},
	},
	faune_lynx = {
		morpho = "Quadrupede",
		dx = 0,
		h = 1.678,
		p = {
			Bassin = { 0, 0.488, 1.046 },
			Colonne = { 0, 0.125, 1.014 },
			Poitrine = { 0, -0.238, 1.016 },
			Cou = { 0, -0.592, 1.119 },
			Tete = { 0, -0.845, 1.018 },
			Machoire = { 0, -0.93, 0.857 },
			EpauleAvG = { 0.177, -0.539, 0.816 },
			CoudeAvG = { 0.164, -0.562, 0.569 },
			PatteAvG = { 0.145, -0.598, 0.322 },
			HancheArG = { 0.206, 0.683, 0.885 },
			GenouArG = { 0.199, 0.47, 0.595 },
			PatteArG = { 0.152, 0.718, 0.357 },
			EpauleAvD = { -0.177, -0.539, 0.816 },
			CoudeAvD = { -0.164, -0.562, 0.569 },
			PatteAvD = { -0.145, -0.598, 0.322 },
			HancheArD = { -0.206, 0.683, 0.885 },
			GenouArD = { -0.199, 0.47, 0.595 },
			PatteArD = { -0.152, 0.718, 0.357 },
			Queue1 = { 0, 0.903, 0.968 },
			Queue2 = { 0, 1.052, 0.941 },
			Racine = { 0, 0, 0 },
		},
		c = {
			corps = { 186, 150, 104 },
			sombre = { 56, 46, 40 },
			ventre = { 236, 224, 204 },
		},
		m = {
			Bassin = {
				corps = { 0, 0.773, 1.092 },
				ventre = { 0, 0.709, 0.855 },
			},
			Colonne = {
				corps = { 0, 0.125, 1.218 },
				ventre = { 0, 0.118, 0.826 },
			},
			Cou = {
				corps = { 0, -0.766, 1.28 },
				ventre = { 0, -0.634, 0.908 },
			},
			CoudeAvD = {
				corps = { -0.164, -0.562, 0.499 },
			},
			CoudeAvG = {
				corps = { 0.164, -0.562, 0.499 },
			},
			EpauleAvD = {
				corps = { -0.16, -0.539, 0.78 },
			},
			EpauleAvG = {
				corps = { 0.16, -0.539, 0.78 },
			},
			GenouArD = {
				corps = { -0.199, 0.553, 0.518 },
			},
			GenouArG = {
				corps = { 0.199, 0.553, 0.518 },
			},
			HancheArD = {
				corps = { -0.204, 0.651, 0.914 },
			},
			HancheArG = {
				corps = { 0.204, 0.651, 0.914 },
			},
			Machoire = {
				ventre = { 0, -0.952, 1.004 },
			},
			PatteArD = {
				corps = { -0.152, 0.714, 0.221 },
				ventre = { -0.152, 0.613, 0.095 },
			},
			PatteArG = {
				corps = { 0.152, 0.714, 0.221 },
				ventre = { 0.152, 0.613, 0.095 },
			},
			PatteAvD = {
				corps = { -0.145, -0.598, 0.199 },
				ventre = { -0.145, -0.682, 0.101 },
			},
			PatteAvG = {
				corps = { 0.145, -0.598, 0.199 },
				ventre = { 0.145, -0.682, 0.101 },
			},
			Poitrine = {
				corps = { 0, -0.603, 1.105 },
				ventre = { 0, -0.561, 0.821 },
			},
			Queue1 = {
				corps = { 0, 0.959, 0.956 },
			},
			Queue2 = {
				sombre = { 0, 1.16, 0.937 },
			},
			Tete = {
				corps = { 0, -0.948, 1.121 },
				sombre = { 0, -1.083, 1.216 },
				ventre = { 0, -0.972, 1.083 },
			},
		},
	},
	faune_mouette = {
		morpho = "Volant",
		dx = 200,
		h = 0.533,
		p = {
			Corps = { 0, -0.058, 0.266 },
			Tete = { 0, -0.403, 0.369 },
			AileG = { 0.172, -0.127, 0.335 },
			BoutAileG = { 0.759, -0.058, 0.438 },
			SerreG = { 0.086, 0.218, 0.197 },
			AileD = { -0.172, -0.127, 0.335 },
			BoutAileD = { -0.759, -0.058, 0.438 },
			SerreD = { -0.086, 0.218, 0.197 },
			Racine = { 0, 0, 0 },
		},
		c = {
			accent = { 148, 164, 186 },
			corne = { 236, 120, 64 },
			corps = { 244, 246, 248 },
			pied = { 214, 76, 60 },
			sombre = { 52, 40, 36 },
			ventre = { 226, 232, 238 },
		},
		m = {
			AileD = {
				accent = { -0.442, -0.105, 0.381 },
				corps = { -0.464, -0.105, 0.363 },
			},
			AileG = {
				accent = { 0.442, -0.105, 0.381 },
				corps = { 0.464, -0.105, 0.363 },
			},
			BoutAileD = {
				accent = { -1.321, 0.126, 0.383 },
				corps = { -1.291, 0.102, 0.371 },
				sombre = { -1.635, 0.35, 0.34 },
			},
			BoutAileG = {
				accent = { 1.321, 0.126, 0.383 },
				corps = { 1.291, 0.102, 0.371 },
				sombre = { 1.635, 0.35, 0.34 },
			},
			Corps = {
				corps = { 0, 0.17, 0.335 },
				ventre = { 0, 0.071, 0.206 },
			},
			SerreD = {
				pied = { -0.1, 0.371, 0.109 },
			},
			SerreG = {
				pied = { 0.1, 0.371, 0.109 },
			},
			Tete = {
				corne = { 0, -0.82, 0.295 },
				corps = { 0.005, -0.499, 0.354 },
				sombre = { 0, -0.647, 0.425 },
			},
		},
	},
	faune_mouflon = {
		morpho = "Quadrupede",
		dx = 40,
		h = 2.365,
		p = {
			Bassin = { 0, 0.865, 1.462 },
			Colonne = { 0, 0.394, 1.429 },
			Poitrine = { 0, -0.078, 1.43 },
			Cou = { 0, -0.538, 1.536 },
			Tete = { 0, -1.044, 1.858 },
			Machoire = { 0, -1.051, 1.752 },
			EpauleAvG = { 0.161, -0.469, 1.226 },
			CoudeAvG = { 0.149, -0.499, 0.854 },
			PatteAvG = { 0.132, -0.545, 0.482 },
			HancheArG = { 0.187, 1.118, 1.296 },
			GenouArG = { 0.181, 0.842, 0.871 },
			PatteArG = { 0.138, 1.21, 0.523 },
			EpauleAvD = { -0.161, -0.469, 1.226 },
			CoudeAvD = { -0.149, -0.499, 0.854 },
			PatteAvD = { -0.132, -0.545, 0.482 },
			HancheArD = { -0.187, 1.118, 1.296 },
			GenouArD = { -0.181, 0.842, 0.871 },
			PatteArD = { -0.138, 1.21, 0.523 },
			Queue1 = { 0, 1.417, 1.525 },
			Queue2 = { 0, 1.488, 1.466 },
			Racine = { 0, 0, 0 },
		},
		c = {
			accent = { 96, 66, 48 },
			corne = { 186, 160, 118 },
			corps = { 150, 100, 66 },
			sombre = { 52, 40, 36 },
			ventre = { 232, 220, 196 },
		},
		m = {
			Bassin = {
				accent = { 0, 1.216, 1.505 },
				corps = { 0, 1.177, 1.462 },
				ventre = { 0, 1.128, 1.158 },
			},
			Colonne = {
				accent = { 0, 0.397, 1.751 },
				corps = { 0, 0.39, 1.438 },
				ventre = { 0, 0.388, 1.115 },
			},
			Cou = {
				accent = { 0, -0.651, 1.896 },
				corps = { 0, -0.72, 1.759 },
				ventre = { 0, -0.846, 1.54 },
			},
			CoudeAvD = {
				ventre = { -0.149, -0.505, 0.699 },
			},
			CoudeAvG = {
				ventre = { 0.149, -0.505, 0.699 },
			},
			EpauleAvD = {
				corps = { -0.149, -0.469, 1.113 },
			},
			EpauleAvG = {
				corps = { 0.149, -0.469, 1.113 },
			},
			GenouArD = {
				ventre = { -0.181, 1.003, 0.72 },
			},
			GenouArG = {
				ventre = { 0.181, 1.003, 0.72 },
			},
			HancheArD = {
				corps = { -0.185, 1.062, 1.249 },
			},
			HancheArG = {
				corps = { 0.185, 1.062, 1.249 },
			},
			Machoire = {
				ventre = { 0, -1.207, 1.742 },
			},
			PatteArD = {
				sombre = { -0.138, 1.149, 0.058 },
				ventre = { -0.138, 1.186, 0.337 },
			},
			PatteArG = {
				sombre = { 0.138, 1.149, 0.058 },
				ventre = { 0.138, 1.186, 0.337 },
			},
			PatteAvD = {
				sombre = { -0.132, -0.545, 0.059 },
				ventre = { -0.132, -0.545, 0.316 },
			},
			PatteAvG = {
				sombre = { 0.132, -0.545, 0.059 },
				ventre = { 0.132, -0.545, 0.316 },
			},
			Poitrine = {
				accent = { 0, -0.532, 1.521 },
				corps = { 0, -0.476, 1.433 },
				ventre = { 0, -0.49, 1.143 },
			},
			Queue1 = {
				accent = { 0, 1.449, 1.499 },
			},
			Queue2 = {
				accent = { 0, 1.518, 1.442 },
			},
			Tete = {
				corne = { 0, -1.203, 2.043 },
				corps = { 0, -1.173, 1.718 },
				sombre = { -0, -1.31, 1.628 },
				ventre = { 0, -1.251, 1.695 },
			},
		},
	},
	faune_mouton = {
		morpho = "Quadrupede",
		dx = 0,
		h = 2.334,
		p = {
			Bassin = { 0, 0.711, 1.641 },
			Colonne = { 0, 0.32, 1.664 },
			Poitrine = { 0, -0.071, 1.664 },
			Cou = { 0, -0.485, 1.618 },
			Tete = { 0, -0.853, 1.848 },
			Machoire = { 0, -0.87, 1.701 },
			EpauleAvG = { 0.23, -0.439, 1.204 },
			CoudeAvG = { 0.207, -0.462, 0.79 },
			PatteAvG = { 0.161, -0.485, 0.422 },
			HancheArG = { 0.23, 0.895, 1.273 },
			GenouArG = { 0.23, 0.757, 0.836 },
			PatteArG = { 0.172, 0.987, 0.468 },
			EpauleAvD = { -0.23, -0.439, 1.204 },
			CoudeAvD = { -0.207, -0.462, 0.79 },
			PatteAvD = { -0.161, -0.485, 0.422 },
			HancheArD = { -0.23, 0.895, 1.273 },
			GenouArD = { -0.23, 0.757, 0.836 },
			PatteArD = { -0.172, 0.987, 0.468 },
			Queue1 = { 0, 1.171, 1.526 },
			Queue2 = { 0, 1.309, 1.434 },
			Racine = { 0, 0, 0 },
		},
		c = {
			accent = { 160, 128, 98 },
			corne = { 176, 150, 112 },
			corps = { 238, 232, 218 },
			sombre = { 52, 40, 36 },
			ventre = { 214, 204, 186 },
		},
		m = {
			Bassin = {
				corps = { 0, 1.032, 1.727 },
				ventre = { 0, 0.893, 1.166 },
			},
			Colonne = {
				corps = { 0, 0.258, 1.771 },
				ventre = { 0, 0.302, 1.116 },
			},
			Cou = {
				corps = { 0, -0.626, 1.71 },
				ventre = { 0, -0.793, 1.448 },
			},
			CoudeAvD = {
				accent = { -0.199, -0.462, 0.642 },
			},
			CoudeAvG = {
				accent = { 0.199, -0.462, 0.642 },
			},
			EpauleAvD = {
				corps = { -0.207, -0.439, 1.106 },
			},
			EpauleAvG = {
				corps = { 0.207, -0.439, 1.106 },
			},
			GenouArD = {
				accent = { -0.226, 0.85, 0.685 },
			},
			GenouArG = {
				accent = { 0.226, 0.85, 0.685 },
			},
			HancheArD = {
				corps = { -0.23, 0.884, 1.226 },
			},
			HancheArG = {
				corps = { 0.23, 0.884, 1.226 },
			},
			Machoire = {
				accent = { 0, -1.014, 1.75 },
			},
			PatteArD = {
				accent = { -0.173, 0.966, 0.32 },
				sombre = { -0.173, 0.945, 0.065 },
			},
			PatteArG = {
				accent = { 0.173, 0.966, 0.32 },
				sombre = { 0.173, 0.945, 0.065 },
			},
			PatteAvD = {
				accent = { -0.161, -0.485, 0.298 },
				sombre = { -0.161, -0.485, 0.065 },
			},
			PatteAvG = {
				accent = { 0.161, -0.485, 0.298 },
				sombre = { 0.161, -0.485, 0.065 },
			},
			Poitrine = {
				corps = { 0, -0.518, 1.746 },
				ventre = { 0, -0.38, 1.152 },
			},
			Queue1 = {
				corps = { 0, 1.237, 1.484 },
			},
			Queue2 = {
				corps = { 0, 1.355, 1.376 },
			},
			Tete = {
				accent = { 0, -1.021, 1.705 },
				corne = { 0, -1.161, 1.969 },
				sombre = { 0, -1.147, 1.635 },
				ventre = { 0, -0.939, 1.896 },
			},
		},
	},
	faune_oie = {
		morpho = "Volant",
		dx = 120,
		h = 1.71,
		p = {
			Corps = { 0, 0.004, 0.692 },
			Tete = { 0, -0.438, 0.681 },
			AileG = { 0.283, -0.082, 0.805 },
			BoutAileG = { 0.316, 0.075, 0.789 },
			SerreG = { 0.122, 0.027, 0.515 },
			AileD = { -0.283, -0.082, 0.805 },
			BoutAileD = { -0.316, 0.075, 0.789 },
			SerreD = { -0.122, 0.027, 0.515 },
			Racine = { 0, 0, 0 },
		},
		c = {
			accent = { 238, 236, 230 },
			corne = { 238, 150, 60 },
			corps = { 146, 128, 108 },
			pied = { 238, 150, 60 },
			sombre = { 52, 40, 36 },
			ventre = { 204, 194, 180 },
		},
		m = {
			AileD = {
				corps = { -0.299, -0.021, 0.789 },
			},
			AileG = {
				corps = { 0.299, -0.021, 0.789 },
			},
			BoutAileD = {
				corps = { -0.279, 0.296, 0.784 },
			},
			BoutAileG = {
				corps = { 0.279, 0.296, 0.784 },
			},
			Corps = {
				accent = { 0, 0.756, 0.81 },
				corps = { 0, 0.064, 0.718 },
				ventre = { 0, 0.115, 0.594 },
			},
			SerreD = {
				pied = { -0.129, -0.144, 0.259 },
			},
			SerreG = {
				pied = { 0.129, -0.144, 0.259 },
			},
			Tete = {
				corne = { 0, -0.921, 1.589 },
				corps = { 0.003, -0.603, 1.131 },
				sombre = { 0, -0.786, 1.656 },
				ventre = { -0.058, -0.519, 1.12 },
			},
		},
	},
	faune_ours = {
		morpho = "Quadrupede",
		dx = 120,
		h = 3.17,
		p = {
			Bassin = { 0, 1.12, 1.979 },
			Colonne = { 0, 0.389, 1.95 },
			Poitrine = { 0, -0.342, 2.001 },
			Cou = { 0, -1.055, 2.145 },
			Tete = { 0, -1.515, 2.26 },
			Machoire = { 0, -1.537, 1.989 },
			EpauleAvG = { 0.451, -0.948, 1.455 },
			CoudeAvG = { 0.419, -0.994, 1.02 },
			PatteAvG = { 0.37, -1.066, 0.585 },
			HancheArG = { 0.523, 1.512, 1.611 },
			GenouArG = { 0.507, 1.084, 1.089 },
			PatteArG = { 0.386, 1.654, 0.662 },
			EpauleAvD = { -0.451, -0.948, 1.455 },
			CoudeAvD = { -0.419, -0.994, 1.02 },
			PatteAvD = { -0.37, -1.066, 0.585 },
			HancheArD = { -0.523, 1.512, 1.611 },
			GenouArD = { -0.507, 1.084, 1.089 },
			PatteArD = { -0.386, 1.654, 0.662 },
			Queue1 = { 0, 1.916, 1.823 },
			Queue2 = { 0, 2.002, 1.791 },
			Racine = { 0, 0, 0 },
		},
		c = {
			corps = { 104, 70, 48 },
			sombre = { 56, 44, 38 },
			ventre = { 150, 108, 76 },
		},
		m = {
			Bassin = {
				corps = { 0, 1.714, 1.979 },
			},
			Colonne = {
				corps = { 0, 0.333, 2.001 },
			},
			Cou = {
				corps = { 0, -1.231, 2.145 },
			},
			CoudeAvD = {
				corps = { -0.419, -0.994, 0.914 },
			},
			CoudeAvG = {
				corps = { 0.419, -0.994, 0.914 },
			},
			EpauleAvD = {
				corps = { -0.41, -0.948, 1.435 },
			},
			EpauleAvG = {
				corps = { 0.41, -0.948, 1.435 },
			},
			GenouArD = {
				corps = { -0.507, 1.279, 0.963 },
			},
			GenouArG = {
				corps = { 0.507, 1.279, 0.963 },
			},
			HancheArD = {
				corps = { -0.518, 1.488, 1.745 },
			},
			HancheArG = {
				corps = { 0.518, 1.488, 1.745 },
			},
			Machoire = {
				ventre = { 0, -1.768, 2.087 },
			},
			PatteArD = {
				sombre = { -0.386, 1.619, 0.422 },
			},
			PatteArG = {
				sombre = { 0.386, 1.619, 0.422 },
			},
			PatteAvD = {
				sombre = { -0.37, -1.066, 0.383 },
			},
			PatteAvG = {
				sombre = { 0.37, -1.066, 0.383 },
			},
			Poitrine = {
				corps = { 0, -1.061, 2.016 },
			},
			Queue1 = {
				corps = { 0, 1.952, 1.816 },
			},
			Queue2 = {
				corps = { 0, 2.05, 1.785 },
			},
			Tete = {
				corps = { 0, -1.782, 2.106 },
				sombre = { -0.001, -2.002, 1.927 },
				ventre = { 0, -1.932, 2.043 },
			},
		},
	},
	faune_perdrix = {
		morpho = "Volant",
		dx = 80,
		h = 0.775,
		p = {
			Corps = { 0, -0.08, 0.4 },
			Tete = { 0, -0.336, 0.411 },
			AileG = { 0.2, -0.129, 0.48 },
			BoutAileG = { 0.223, -0.038, 0.469 },
			SerreG = { 0.087, -0.045, 0.275 },
			AileD = { -0.2, -0.129, 0.48 },
			BoutAileD = { -0.223, -0.038, 0.469 },
			SerreD = { -0.087, -0.045, 0.275 },
			Racine = { 0, 0, 0 },
		},
		c = {
			accent = { 150, 84, 56 },
			corne = { 190, 130, 90 },
			corps = { 150, 126, 94 },
			pied = { 190, 130, 90 },
			rouge = { 204, 110, 66 },
			sombre = { 52, 40, 36 },
			ventre = { 196, 176, 146 },
		},
		m = {
			AileD = {
				corps = { -0.212, -0.095, 0.469 },
			},
			AileG = {
				corps = { 0.212, -0.095, 0.469 },
			},
			BoutAileD = {
				corps = { -0.197, 0.089, 0.465 },
			},
			BoutAileG = {
				corps = { 0.197, 0.089, 0.465 },
			},
			Corps = {
				accent = { 0, 0.096, 0.458 },
				corps = { 0, -0.051, 0.418 },
				ventre = { 0, -0.015, 0.321 },
			},
			SerreD = {
				pied = { -0.087, -0.127, 0.143 },
			},
			SerreG = {
				pied = { 0.087, -0.127, 0.143 },
			},
			Tete = {
				corne = { 0, -0.534, 0.618 },
				corps = { 0.003, -0.399, 0.58 },
				rouge = { 0, -0.491, 0.666 },
				sombre = { 0, -0.479, 0.701 },
				ventre = { 0.003, -0.377, 0.511 },
			},
		},
	},
	faune_pigeon = {
		morpho = "Volant",
		dx = 0,
		h = 0.801,
		p = {
			Corps = { 0, -0.229, 0.394 },
			Tete = { 0, -0.571, 0.434 },
			AileG = { 0.146, -0.17, 0.42 },
			BoutAileG = { 0.626, -0.022, 0.494 },
			SerreG = { 0.074, 0.006, 0.261 },
			AileD = { -0.146, -0.17, 0.42 },
			BoutAileD = { -0.626, -0.022, 0.494 },
			SerreD = { -0.074, 0.006, 0.261 },
			Racine = { 0, 0, 0 },
		},
		c = {
			accent = { 92, 146, 124 },
			corne = { 220, 200, 190 },
			corps = { 128, 134, 148 },
			pied = { 200, 96, 100 },
			sombre = { 62, 62, 76 },
			ventre = { 150, 156, 168 },
		},
		m = {
			AileD = {
				corps = { -0.382, -0.106, 0.455 },
			},
			AileG = {
				corps = { 0.382, -0.106, 0.455 },
			},
			BoutAileD = {
				corps = { -0.916, -0, 0.629 },
				sombre = { -1.254, 0.154, 0.789 },
			},
			BoutAileG = {
				corps = { 0.916, -0, 0.629 },
				sombre = { 1.254, 0.154, 0.789 },
			},
			Corps = {
				corps = { 0, -0.185, 0.425 },
				sombre = { 0, 0.506, 0.419 },
				ventre = { 0, -0.146, 0.281 },
			},
			SerreD = {
				pied = { -0.079, 0.327, 0.149 },
			},
			SerreG = {
				pied = { 0.079, 0.327, 0.149 },
			},
			Tete = {
				accent = { 0.004, -0.571, 0.513 },
				corne = { 0, -0.8, 0.564 },
				corps = { 0.005, -0.611, 0.516 },
				sombre = { 0, -0.704, 0.637 },
			},
		},
	},
	faune_puma = {
		morpho = "Quadrupede",
		dx = 40,
		h = 1.925,
		p = {
			Bassin = { 0, -0.364, 1.289 },
			Colonne = { 0, -0.835, 1.246 },
			Poitrine = { 0, -1.307, 1.248 },
			Cou = { 0, -1.767, 1.386 },
			Tete = { 0, -2.043, 1.271 },
			Machoire = { 0, -2.137, 1.091 },
			EpauleAvG = { 0.193, -1.698, 0.981 },
			CoudeAvG = { 0.179, -1.727, 0.685 },
			PatteAvG = { 0.159, -1.773, 0.388 },
			HancheArG = { 0.224, -0.111, 1.073 },
			GenouArG = { 0.217, -0.387, 0.722 },
			PatteArG = { 0.166, -0.065, 0.435 },
			EpauleAvD = { -0.193, -1.698, 0.981 },
			CoudeAvD = { -0.179, -1.727, 0.685 },
			PatteAvD = { -0.159, -1.773, 0.388 },
			HancheArD = { -0.224, -0.111, 1.073 },
			GenouArD = { -0.217, -0.387, 0.722 },
			PatteArD = { -0.166, -0.065, 0.435 },
			Queue1 = { 0, 0.142, 1.205 },
			Queue2 = { 0, 1.384, 0.653 },
			Racine = { 0, 0, 0 },
		},
		c = {
			accent = { 84, 62, 46 },
			corps = { 192, 150, 98 },
			sombre = { 52, 40, 36 },
			ventre = { 232, 214, 184 },
		},
		m = {
			Bassin = {
				corps = { 0, 0.001, 1.351 },
				ventre = { 0, -0.076, 1.033 },
			},
			Colonne = {
				corps = { 0, -0.835, 1.518 },
				ventre = { 0, -0.845, 0.995 },
			},
			Cou = {
				corps = { 0, -1.967, 1.598 },
				ventre = { 0, -1.792, 1.117 },
			},
			CoudeAvD = {
				corps = { -0.179, -1.727, 0.611 },
			},
			CoudeAvG = {
				corps = { 0.179, -1.727, 0.611 },
			},
			EpauleAvD = {
				corps = { -0.17, -1.698, 0.949 },
			},
			EpauleAvG = {
				corps = { 0.17, -1.698, 0.949 },
			},
			GenouArD = {
				corps = { -0.217, -0.284, 0.635 },
			},
			GenouArG = {
				corps = { 0.217, -0.284, 0.635 },
			},
			HancheArD = {
				corps = { -0.222, -0.151, 1.122 },
			},
			HancheArG = {
				corps = { 0.222, -0.151, 1.122 },
			},
			Machoire = {
				ventre = { 0, -2.172, 1.253 },
			},
			PatteArD = {
				corps = { -0.166, -0.07, 0.277 },
				ventre = { -0.166, -0.209, 0.133 },
			},
			PatteArG = {
				corps = { 0.166, -0.07, 0.277 },
				ventre = { 0.166, -0.209, 0.133 },
			},
			PatteAvD = {
				corps = { -0.159, -1.773, 0.248 },
				ventre = { -0.159, -1.891, 0.142 },
			},
			PatteAvG = {
				corps = { 0.159, -1.773, 0.248 },
				ventre = { 0.159, -1.891, 0.142 },
			},
			Poitrine = {
				corps = { 0, -1.775, 1.368 },
				ventre = { 0, -1.728, 0.987 },
			},
			Queue1 = {
				corps = { 0, 0.759, 0.943 },
			},
			Queue2 = {
				accent = { 0, 1.949, 0.62 },
			},
			Tete = {
				corps = { 0.002, -2.165, 1.335 },
				sombre = { -0, -2.341, 1.191 },
				ventre = { 0.007, -2.201, 1.303 },
			},
		},
	},
	faune_renard = {
		morpho = "Quadrupede",
		dx = 200,
		h = 1.619,
		p = {
			Bassin = { 0, 0.046, 0.993 },
			Colonne = { 0, -0.207, 0.993 },
			Poitrine = { 0, -0.46, 0.993 },
			Cou = { 0, -0.865, 0.98 },
			Tete = { 0, -1.143, 1.107 },
			Machoire = { 0, -1.224, 0.999 },
			EpauleAvG = { 0.147, -0.713, 0.803 },
			CoudeAvG = { 0.152, -0.738, 0.474 },
			PatteAvG = { 0.139, -0.764, 0.247 },
			HancheArG = { 0.177, 0.198, 0.854 },
			GenouArG = { 0.177, 0.021, 0.525 },
			PatteArG = { 0.139, 0.375, 0.272 },
			EpauleAvD = { -0.147, -0.713, 0.803 },
			CoudeAvD = { -0.152, -0.738, 0.474 },
			PatteAvD = { -0.139, -0.764, 0.247 },
			HancheArD = { -0.177, 0.198, 0.854 },
			GenouArD = { -0.177, 0.021, 0.525 },
			PatteArD = { -0.139, 0.375, 0.272 },
			Queue1 = { 0, 0.501, 0.955 },
			Queue2 = { 0, 1.033, 0.854 },
			Racine = { 0, 0, 0 },
		},
		c = {
			accent = { 60, 46, 40 },
			corps = { 206, 104, 44 },
			sombre = { 52, 40, 36 },
			ventre = { 246, 238, 226 },
		},
		m = {
			Bassin = {
				corps = { 0, 0.361, 1.012 },
				ventre = { 0, 0.312, 0.855 },
			},
			Colonne = {
				corps = { 0, -0.207, 1.14 },
				ventre = { 0, -0.207, 0.846 },
			},
			Cou = {
				corps = { 0, -0.963, 1.114 },
				ventre = { 0, -1.034, 0.918 },
			},
			CoudeAvD = {
				accent = { -0.152, -0.738, 0.39 },
			},
			CoudeAvG = {
				accent = { 0.152, -0.738, 0.39 },
			},
			EpauleAvD = {
				corps = { -0.136, -0.713, 0.706 },
			},
			EpauleAvG = {
				corps = { 0.136, -0.713, 0.706 },
			},
			GenouArD = {
				accent = { -0.177, 0.172, 0.422 },
			},
			GenouArG = {
				accent = { 0.177, 0.172, 0.422 },
			},
			HancheArD = {
				corps = { -0.177, 0.178, 0.839 },
			},
			HancheArG = {
				corps = { 0.177, 0.178, 0.839 },
			},
			Machoire = {
				ventre = { 0, -1.286, 1.085 },
			},
			PatteArD = {
				accent = { -0.139, 0.328, 0.159 },
			},
			PatteArG = {
				accent = { 0.139, 0.328, 0.159 },
			},
			PatteAvD = {
				accent = { -0.139, -0.8, 0.146 },
			},
			PatteAvG = {
				accent = { 0.139, -0.8, 0.146 },
			},
			Poitrine = {
				corps = { 0, -0.811, 1.022 },
				ventre = { 0, -0.764, 0.843 },
			},
			Queue1 = {
				corps = { 0, 0.772, 0.876 },
			},
			Queue2 = {
				corps = { 0, 1.307, 0.796 },
				ventre = { 0, 1.601, 0.626 },
			},
			Tete = {
				accent = { 0, -1.093, 1.411 },
				corps = { 0.005, -1.273, 1.107 },
				sombre = { -0, -1.471, 1.043 },
				ventre = { 0, -1.351, 1.239 },
			},
		},
	},
	faune_sanglier = {
		morpho = "Quadrupede",
		dx = 160,
		h = 2.724,
		p = {
			Bassin = { 0, 1.122, 1.465 },
			Colonne = { 0, 0.57, 1.603 },
			Poitrine = { 0, 0.018, 1.717 },
			Cou = { 0, -0.626, 1.715 },
			Tete = { 0, -1.178, 1.623 },
			Machoire = { 0, -1.201, 1.356 },
			EpauleAvG = { 0.345, -0.396, 1.255 },
			CoudeAvG = { 0.276, -0.442, 0.703 },
			PatteAvG = { 0.23, -0.488, 0.335 },
			HancheArG = { 0.345, 1.49, 1.163 },
			GenouArG = { 0.299, 1.191, 0.749 },
			PatteArG = { 0.23, 1.536, 0.381 },
			EpauleAvD = { -0.345, -0.396, 1.255 },
			CoudeAvD = { -0.276, -0.442, 0.703 },
			PatteAvD = { -0.23, -0.488, 0.335 },
			HancheArD = { -0.345, 1.49, 1.163 },
			GenouArD = { -0.299, 1.191, 0.749 },
			PatteArD = { -0.23, 1.536, 0.381 },
			Queue1 = { 0, 1.904, 1.301 },
			Queue2 = { 0, 2.088, 1.163 },
			Racine = { 0, 0, 0 },
		},
		c = {
			accent = { 52, 42, 38 },
			corne = { 236, 226, 200 },
			corps = { 92, 74, 62 },
			sombre = { 52, 40, 36 },
			ventre = { 126, 100, 80 },
		},
		m = {
			Bassin = {
				corps = { 0, 1.591, 1.488 },
				ventre = { 0, 1.435, 0.953 },
			},
			Colonne = {
				accent = { 0, 0.577, 2.299 },
				corps = { 0, 0.598, 1.781 },
				ventre = { 0, 0.469, 1.053 },
			},
			Cou = {
				corps = { 0, -0.954, 1.816 },
				ventre = { 0, -0.828, 1.161 },
			},
			CoudeAvD = {
				accent = { -0.275, -0.442, 0.567 },
			},
			CoudeAvG = {
				accent = { 0.275, -0.442, 0.567 },
			},
			EpauleAvD = {
				corps = { -0.326, -0.396, 1.097 },
			},
			EpauleAvG = {
				corps = { 0.326, -0.396, 1.097 },
			},
			GenouArD = {
				accent = { -0.297, 1.33, 0.604 },
			},
			GenouArG = {
				accent = { 0.297, 1.33, 0.604 },
			},
			HancheArD = {
				corps = { -0.323, 1.454, 1.181 },
			},
			HancheArG = {
				corps = { 0.323, 1.454, 1.181 },
			},
			Machoire = {
				ventre = { 0, -1.543, 1.456 },
			},
			PatteArD = {
				accent = { -0.23, 1.519, 0.293 },
				sombre = { -0.23, 1.497, 0.075 },
			},
			PatteArG = {
				accent = { 0.23, 1.519, 0.293 },
				sombre = { 0.23, 1.497, 0.075 },
			},
			PatteAvD = {
				accent = { -0.23, -0.488, 0.271 },
				sombre = { -0.23, -0.488, 0.076 },
			},
			PatteAvG = {
				accent = { 0.23, -0.488, 0.271 },
				sombre = { 0.23, -0.488, 0.076 },
			},
			Poitrine = {
				accent = { 0, -0.46, 2.416 },
				corps = { 0, -0.525, 1.815 },
				ventre = { 0, -0.43, 1.117 },
			},
			Queue1 = {
				accent = { 0, 1.993, 1.236 },
			},
			Queue2 = {
				accent = { 0, 2.147, 0.936 },
			},
			Tete = {
				accent = { 0, -1.713, 1.62 },
				corne = { 0.002, -1.887, 1.267 },
				corps = { 0, -1.533, 1.698 },
				sombre = { -0.001, -1.43, 1.615 },
				ventre = { -0.028, -1.463, 1.243 },
			},
		},
	},
	faune_vautour = {
		morpho = "Volant",
		dx = 40,
		h = 1.042,
		p = {
			Corps = { 0, -0.071, 0.433 },
			Tete = { 0, -0.817, 0.501 },
			AileG = { 0.25, 0.166, 0.478 },
			BoutAileG = { 1.644, 0.266, 0.529 },
			SerreG = { 0.128, 0.715, 0.205 },
			AileD = { -0.25, 0.166, 0.478 },
			BoutAileD = { -1.644, 0.266, 0.529 },
			SerreD = { -0.128, 0.715, 0.205 },
			Racine = { 0, 0, 0 },
		},
		c = {
			accent = { 196, 150, 132 },
			corne = { 176, 160, 130 },
			corps = { 88, 68, 54 },
			pied = { 170, 150, 130 },
			sombre = { 58, 46, 40 },
			ventre = { 112, 90, 68 },
		},
		m = {
			AileD = {
				corps = { -0.875, 0.185, 0.497 },
				ventre = { -0.945, 0.185, 0.447 },
			},
			AileG = {
				corps = { 0.875, 0.185, 0.497 },
				ventre = { 0.945, 0.185, 0.447 },
			},
			BoutAileD = {
				corps = { -2.451, 0.266, 0.649 },
				sombre = { -2.805, 0.785, 0.655 },
				ventre = { -2.451, 0.266, 0.58 },
			},
			BoutAileG = {
				corps = { 2.451, 0.266, 0.649 },
				sombre = { 2.805, 0.785, 0.655 },
				ventre = { 2.451, 0.266, 0.58 },
			},
			Corps = {
				corps = { 0, 0.428, 0.487 },
				ventre = { 0, 0.109, 0.239 },
			},
			SerreD = {
				pied = { -0.134, 1.063, 0.129 },
			},
			SerreG = {
				pied = { 0.134, 1.063, 0.129 },
			},
			Tete = {
				accent = { 0, -1.294, 0.713 },
				corne = { 0, -1.852, 0.819 },
				sombre = { 0, -1.669, 0.941 },
				ventre = { 0, -1.156, 0.678 },
			},
		},
	},
}
-- <<< fin des donnees generees

local FICHIER_IDS = "FauneModelIds"
local IMPORT = "_FauneImport"
local TOLERANCE = 0.1 -- ecart maximal (studs) entre une piece et sa place attendue

local SQUELETTES: { [string]: { { string } } } = {}

local function chaine(liste, parent, noms)
	for _, nom in noms do
		table.insert(liste, { nom, parent })
		parent = nom
	end
end

do
	local q = {}
	chaine(q, "Racine", { "Bassin", "Colonne", "Poitrine", "Cou", "Tete", "Machoire" })
	chaine(q, "Bassin", { "Queue1", "Queue2" })
	for _, cote in { "G", "D" } do
		chaine(q, "Poitrine", { "EpauleAv" .. cote, "CoudeAv" .. cote, "PatteAv" .. cote })
		chaine(q, "Bassin", { "HancheAr" .. cote, "GenouAr" .. cote, "PatteAr" .. cote })
	end
	SQUELETTES.Quadrupede = q
	local v = {}
	chaine(v, "Racine", { "Corps", "Tete" })
	for _, cote in { "G", "D" } do
		chaine(v, "Corps", { "Aile" .. cote, "BoutAile" .. cote })
		chaine(v, "Corps", { "Serre" .. cote })
	end
	SQUELETTES.Volant = v
end

local function point(t: { number }): Vector3
	return Vector3.new(t[1], t[2], t[3])
end

-- Repere de Blender (avant -Y, gauche +X) -> repere du jeu (avant -Z, gauche -X).
local function versJeu(v: Vector3): Vector3
	return Vector3.new(-v.X, v.Z, v.Y)
end

local function appliquer(m: { Vector3 }, v: Vector3): Vector3
	return m[1] * v.X + m[2] * v.Y + m[3] * v.Z
end

local function appliquerTransposee(m: { Vector3 }, v: Vector3): Vector3
	return Vector3.new(m[1]:Dot(v), m[2]:Dot(v), m[3]:Dot(v))
end

local function norme(m: { Vector3 }): number
	return math.sqrt(m[1]:Dot(m[1]) + m[2]:Dot(m[2]) + m[3]:Dot(m[3]))
end

-- Similitude studio = cs + k.R.(blender - cb), moindres carres sur des paires { blender, studio }.
local function similitude(paires: { { Vector3 } }): (any, string?)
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
			return nil, "pieces alignees ou confondues"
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
		return nil, "import en miroir (gauche et droite inversees)"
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

-- Charge les lots listes dans FauneModelIds (s'il existe) sous ServerStorage._FauneImport.
local function chargerLots(compte: { charges: number, erreurs: { string } }): Instance?
	local module = ReplicatedStorage:FindFirstChild("Shared")
		and ReplicatedStorage.Shared:FindFirstChild("data")
		and ReplicatedStorage.Shared.data:FindFirstChild(FICHIER_IDS)
	if not module then
		return nil
	end
	local ok, ids = pcall(function()
		return (require(module:Clone() :: any) :: any).lots
	end)
	if not ok or type(ids) ~= "table" then
		return nil
	end
	local dossier = ServerStorage:FindFirstChild(IMPORT) or Instance.new("Folder")
	dossier.Name = IMPORT
	dossier.Parent = ServerStorage
	for lot, assetId in ids do
		local deja = dossier:FindFirstChild(lot)
		if assetId ~= "" and not deja then
			local numero = tonumber(string.match(assetId, "%d+"))
			local charge, modele = pcall(function()
				return InsertService:LoadAsset(numero :: number)
			end)
			if charge then
				modele.Name = lot
				modele.Parent = dossier
				compte.charges += 1
			else
				table.insert(compte.erreurs, lot .. " : " .. tostring(modele))
			end
		end
	end
	return dossier
end

-- Maillages importes par espece : trouve[id]["Articulation__role"] = { MeshPart, ... }.
local function collecter(): { [string]: { [string]: { MeshPart } } }
	local trouve = {}
	local archive = ServerStorage:FindFirstChild("MonstresAvantRig")
	for _, conteneur in { Workspace, ServerStorage } do
		for _, item in conteneur:GetDescendants() do
			if not item:IsA("MeshPart") or item:FindFirstChild("Soudure") then
				continue -- un maillage deja soude appartient a un modele installe
			end
			if archive and item:IsDescendantOf(archive) then
				continue
			end
			local id, art, role = string.match(item.Name, "^Monstre_(.-)__(%w+)__(%a+)")
			if id and ESPECES[id] then
				trouve[id] = trouve[id] or {}
				local cle = (art :: string) .. "__" .. (role :: string)
				trouve[id][cle] = trouve[id][cle] or {}
				table.insert(trouve[id][cle], item)
			end
		end
	end
	return trouve
end

local function hauteur(modele: Instance): number
	local bas, haut = math.huge, -math.huge
	for _, item in modele:GetDescendants() do
		if item:IsA("BasePart") and item.Transparency < 1 then
			local cf, s = item.CFrame, item.Size
			local demi = (
				math.abs(cf.RightVector.Y) * s.X
				+ math.abs(cf.UpVector.Y) * s.Y
				+ math.abs(cf.LookVector.Y) * s.Z
			) / 2
			bas = math.min(bas, cf.Position.Y - demi)
			haut = math.max(haut, cf.Position.Y + demi)
		end
	end
	return haut - bas
end

local function neutraliser(part: BasePart)
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
end

local function construire(id: string, rig: any, trouve: any, sim: any): Model
	local modele = Instance.new("Model")
	modele.Name = id
	local arts = {}
	local function articulation(nom: string): Part
		local part = Instance.new("Part")
		part.Name = nom
		part.Size = Vector3.new(0.1, 0.1, 0.1)
		part.CFrame =
			CFrame.new(if nom == "Racine" then Vector3.zero else versJeu(point(rig.p[nom])))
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
	for _, os_ in SQUELETTES[rig.morpho] do
		local nom, parent = os_[1], os_[2]
		local part = articulation(nom)
		local moteur = Instance.new("Motor6D")
		moteur.Name = nom
		moteur.Part0 = arts[parent]
		moteur.Part1 = part
		moteur.C0 = arts[parent].CFrame:ToObjectSpace(part.CFrame)
		moteur.Parent = part
	end
	for art, parRoles in rig.m do
		for role, centre in parRoles do
			local source: MeshPart = trouve[art .. "__" .. role][1]
			local mesh: MeshPart = source:Clone()
			mesh.Name = source.Name
			mesh:ClearAllChildren()
			local rgb = rig.c[role]
			mesh.Color = Color3.fromRGB(rgb[1], rgb[2], rgb[3])
			mesh.Material = Enum.Material.Plastic
			mesh.Transparency = 0
			mesh.CastShadow = source.Size.Magnitude / sim.k > 0.8 -- pas d'ombre portee pour les petites pieces
			neutraliser(mesh)
			mesh.Anchored = false
			-- rotation importee ramenee dans le repere du jeu : C . R^-1 . rotation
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

local function ranger(ancien: Instance)
	if ancien:FindFirstChildWhichIsA("Motor6D", true) then
		ancien:Destroy() -- un rig precedent est simplement remplace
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

local function installer(id: string, rig: any, trouve: any, visuels: Instance): (boolean, string)
	if not trouve then
		return false, "aucun maillage importe trouve"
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
				table.insert(
					paires,
					{ point(centre) + Vector3.new(rig.dx, 0, 0), liste[1].CFrame.Position }
				)
			end
		end
	end
	if #manquants > 0 then
		table.sort(manquants)
		return false, "maillages manquants : " .. table.concat(manquants, ", ")
	end
	if #doubles > 0 then
		return false, string.format("%d maillages en double (GLB importe deux fois ?)", #doubles)
	end
	local sim, erreur = similitude(paires)
	if not sim then
		return false, erreur or "similitude impossible"
	end
	if sim.residu > TOLERANCE then
		return false, string.format("pieces deplacees ou deformees (ecart %.3f stud)", sim.residu)
	end
	local modele = construire(id, rig, trouve, sim)
	local ancien = visuels:FindFirstChild(id)
	if ancien then
		ranger(ancien)
	end
	modele.Parent = visuels
	local h = hauteur(modele)
	return true,
		string.format(
			"%d maillages, echelle d'import %.4f, ecart %.4f, hauteur %.2f (attendue %.2f)",
			#paires,
			sim.k,
			sim.residu,
			h,
			rig.h
		)
end

local compte: { charges: number, erreurs: { string } } = { charges = 0, erreurs = {} }
local dossierImport = chargerLots(compte)
local visuels = ReplicatedStorage:FindFirstChild("MonsterVisuals")
assert(visuels, "ReplicatedStorage.MonsterVisuals introuvable")
local trouves = collecter()
local ids = {}
for id in ESPECES do
	table.insert(ids, id)
end
table.sort(ids)

local lignes, installes = {}, 0
for _, id in ids do
	if trouves[id] then
		local ok, fait, detail = pcall(installer, id, ESPECES[id], trouves[id], visuels)
		if not ok then
			fait, detail = false, "erreur : " .. tostring(fait)
		end
		if fait then
			installes += 1
		end
		table.insert(lignes, string.format("%s %s : %s", fait and "[ok]" or "[--]", id, detail))
	end
end
if dossierImport and installes > 0 and #lignes == installes then
	dossierImport:Destroy()
end
pcall(function()
	ChangeHistoryService:SetWaypoint("Faune installee")
end)
table.insert(
	lignes,
	1,
	string.format(
		"Faune : %d installees (%d especes connues, %d lots charges)",
		installes,
		#ids,
		compte.charges
	)
)
for _, e in compte.erreurs do
	table.insert(lignes, "[chargement] " .. e)
end
return table.concat(lignes, "\n")
