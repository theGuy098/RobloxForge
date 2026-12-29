--!strict
-- La marque dans la paume gauche : la prendre, la sentir piquer, mourir et revenir.
-- Rien de violent : on plie, on s'allonge, la main se lève seule. Aucun texte, aucun secret ici.

local Base = require("./Base")

local SORTIE, CHUTE, DOUX = Base.SORTIE, Base.CHUTE, Base.DOUX
local pose, repos = Base.pose, Base.repos

local gestes: { [string]: Base.Geste } = {}

-- L'ÉCLAT : la main se tend sans qu'on le veuille, tremble, puis se ferme.
do
	local tendue = {
		t = 0.7,
		ease = DOUX,
		hips = { y = -0.08 },
		chest = { lean = 2, yaw = -4 },
		head = { lean = 8, yaw = 6 },
		L = { -0.34, -0.3, -1.36, f = { 0.05, 0.12, -1 }, p = { 0.1, 0.98, 0.12 } },
		R = { 0.9, -1.5, -0.55, f = { 0.05, -0.75, -0.6 }, p = { -0.9, -0.2, 0.2 } },
		feet = { R = { 0.55, 0.32, -14, 0, 0 }, L = { -0.5, -0.28, 8, 0, 0 } },
	}
	gestes.eclat_attendre = {
		id = "eclat_attendre",
		duree = 3.1,
		boucle = 0.7,
		vers = "eclat_fermer",
		objets = {},
		keys = {
			{ t = 0 },
			{
				t = 0.22,
				ease = SORTIE,
				chest = { lean = 5, yaw = 6 },
				head = { lean = 14, yaw = 4 },
				L = { -0.78, -1.3, -0.62, f = { 0.15, -0.5, -0.9 }, p = { 0.75, 0.4, 0 } },
			},
			tendue,
			{ t = 1.5, chest = { lean = 0 }, L = { -0.34, -0.24, -1.38 } },
			{ t = 1.62, L = { -0.32, -0.27, -1.36 } },
			{ t = 1.74, L = { -0.35, -0.23, -1.38 } },
			{ t = 2.4, chest = { lean = 3 }, head = { lean = 10 }, L = { -0.34, -0.33, -1.34 } },
			pose(tendue, 3.1),
		},
	}
	gestes.eclat_fermer = {
		id = "eclat_fermer",
		duree = 3.3,
		impact = 1.4, -- comme la tenue demandée au joueur (OuvertureData : tenir 1,4 s)
		depuis = "eclat_attendre",
		objets = { "eclat" },
		keys = {
			pose(tendue, 0),
			{
				t = 0.25,
				ease = SORTIE,
				chest = { lean = 6 },
				L = { -0.34, -0.42, -1.26 },
				R = { 0.62, -1.05, -0.95, f = { -0.3, 0, -0.95 }, p = { -0.8, -0.5, 0.2 } },
			},
			-- La droite vient couvrir la gauche ; les deux tirent l'éclat vers la poitrine.
			{
				t = 0.8,
				ease = DOUX,
				hips = { y = -0.16 },
				chest = { lean = 14, yaw = 0 },
				head = { lean = 20, yaw = 2 },
				L = { -0.14, -0.62, -1.12, f = { 0.55, 0.25, -0.8 }, p = { 0.25, 0.85, 0.45 } },
				R = { 0.16, -0.38, -1.14, f = { -0.6, 0.1, -0.8 }, p = { -0.15, -0.97, 0 } },
			},
			{
				t = 1.32,
				ease = CHUTE,
				hips = { y = -0.3 },
				chest = { lean = 22 },
				head = { lean = 24 },
				L = { -0.12, -0.6, -0.98, f = { 0.75, 0.4, -0.5 }, p = { 0.2, 0.6, 0.78 } },
				R = { 0.14, -0.44, -1.06 },
			},
			-- La marque prend : tout le corps recule, le poing part loin devant.
			{
				t = 1.48,
				ease = SORTIE,
				hips = { y = -0.16, z = 0.2 },
				chest = { lean = -16, yaw = 14 },
				head = { lean = -14, yaw = 6 },
				L = { -0.5, 0.05, -1.6, f = { 0.1, 0.35, -0.9 }, p = { 0.9, 0.1, 0.2 } },
				R = { 1.05, -0.75, -0.55, f = { 0.35, -0.1, -0.9 }, p = { -0.6, -0.7, 0 } },
				feet = { R = { 0.6, 0.72, -20, 0, 0 }, L = { -0.5, -0.28, 8, 0, 0 } },
			},
			{ t = 1.85, ease = DOUX, chest = { lean = -10 }, L = { -0.48, -0.02, -1.54 } },
			-- On ramène le poing et on le regarde.
			{
				t = 2.5,
				ease = DOUX,
				hips = { y = -0.12, z = 0.05 },
				chest = { lean = 8, yaw = 2 },
				head = { lean = 20, yaw = 8 },
				L = { -0.26, -0.5, -1.12, f = { 0.25, 0.75, -0.55 }, p = { 0.3, 0.4, 0.86 } },
				R = { 0.9, -1.5, -0.4, f = { 0.05, -0.85, -0.45 }, p = { -1, 0, 0.1 } },
				feet = { R = { 0.55, 0.32, -14, 0, 0 }, L = { -0.5, -0.28, 8, 0, 0 } },
			},
			{ t = 2.75, L = { -0.26, -0.46, -1.12 } },
			repos(3.3),
		},
	}
end

-- La marque PIQUE une fois : on passe d'une terre gardée à une terre sauvage.
gestes.marque_pique = {
	id = "marque_pique",
	duree = 1.15,
	impact = 0.1,
	objets = { "lueur" },
	keys = {
		{ t = 0 },
		{
			t = 0.14,
			ease = SORTIE,
			hips = { y = -0.16 },
			chest = { lean = 10, yaw = -10, tilt = 3 },
			head = { lean = 12, yaw = 14 },
			L = { -0.6, -1.0, -0.75, f = { 0.35, -0.1, -0.95 }, p = { 0.5, 0.8, 0.2 } },
		},
		{
			t = 0.42,
			ease = DOUX,
			hips = { y = -0.08 },
			chest = { lean = 6, yaw = -4, tilt = 0 },
			head = { lean = 20, yaw = 10 },
			L = { -0.36, -0.78, -1.0, f = { 0.2, 0.4, -0.9 }, p = { 0.2, 0.85, 0.45 } },
		},
		{ t = 0.72, ease = DOUX, head = { lean = 16 } },
		repos(1.15),
	},
}

-- MOURIR, puis REVENIR.
do
	local gisant = {
		t = 1.7,
		ease = { "Quad", "In" },
		hips = { y = -2.42, z = 0.1, lean = -84, yaw = 0 },
		chest = { lean = -2, yaw = 0, tilt = 0 },
		head = { lean = -4, yaw = -14, tilt = 0 },
		R = { 1.25, -0.02, -1.35, f = { 0.35, -0.05, -0.95 }, p = { -0.1, 1, 0 } },
		L = { -1.3, 0, -1.2, f = { -0.4, -0.05, -0.9 }, p = { 0.1, 1, 0 } },
		feet = { R = { 0.6, -1.98, -26, 0.1, -12 }, L = { -0.55, -1.95, 24, 0.1, -12 } },
	}
	gestes.mort = {
		id = "mort",
		duree = 4.0,
		impact = 2.65, -- la marque tire
		vers = "revenir",
		tenu = true,
		entier = true,
		objets = { "lueur_mort" },
		keys = {
			{ t = 0 },
			{
				t = 0.16,
				ease = SORTIE,
				hips = { y = -0.16, z = 0.14 },
				chest = { lean = -10, yaw = 10 },
				head = { lean = -8, yaw = -6 },
				R = { 1.15, -1.1, -0.65, f = { 0.2, -0.3, -0.9 }, p = { -0.8, -0.5, 0 } },
				L = { -1.05, -1.2, -0.55, f = { -0.2, -0.4, -0.85 }, p = { 0.8, -0.5, 0 } },
				feet = { R = { 0.58, 0.45, -16, 0, 0 } },
			},
			-- Les genoux lâchent.
			{
				t = 0.62,
				ease = CHUTE,
				hips = { y = -1.3, z = 0.42, lean = 4 },
				chest = { lean = 26, yaw = 2 },
				head = { lean = 26, yaw = 0 },
				R = { 0.95, -1.3, -0.62, f = { 0.05, -0.85, -0.45 }, p = { -0.7, -0.3, 0.4 } },
				L = { -0.95, -1.3, -0.62, f = { -0.05, -0.85, -0.45 }, p = { 0.7, -0.3, 0.4 } },
				feet = { R = { 0.58, -0.55, -14, 0, 0 }, L = { -0.52, -0.72, 10, 0, 0 } },
			},
			{
				t = 1.12,
				ease = CHUTE,
				hips = { y = -2.28, z = 0.42, lean = -26 },
				chest = { lean = 20, yaw = 0 },
				head = { lean = 22 },
				R = { 1.2, -0.95, -0.55, f = { 0.3, -0.8, -0.5 }, p = { -0.5, -0.4, 0.7 } },
				L = { -1.2, -0.95, -0.55, f = { -0.3, -0.8, -0.5 }, p = { 0.5, -0.4, 0.7 } },
				feet = { R = { 0.58, -1.5, -18, 0, 0 }, L = { -0.52, -1.6, 14, 0, 0 } },
			},
			gisant,
			{ t = 1.82, ease = SORTIE, chest = { lean = 2 }, head = { lean = 0 } },
			{ t = 2.3, ease = DOUX, chest = { lean = -2 }, head = { lean = -4 } },
			-- La marque tire, une seule fois : la paume d'abord, l'épaule suit, le reste pend.
			{
				t = 2.65,
				ease = SORTIE,
				chest = { lean = 10, yaw = -12 },
				head = { lean = -16, yaw = -4 },
				L = { -0.72, 1.62, -0.42, f = { -0.1, 0.9, 0.35 }, p = { 0.2, 0.35, -0.9 } },
			},
			{ t = 2.95, ease = DOUX, L = { -0.72, 1.56, -0.46 } },
			pose(gisant, 3.5, { ease = CHUTE }),
			pose(gisant, 4.0, { ease = DOUX }),
		},
	}
	gestes.revenir = {
		id = "revenir",
		duree = 3.8,
		impact = 0.45,
		depuis = "mort",
		entier = true,
		objets = { "lueur" },
		keys = {
			pose(gisant, 0),
			-- La même main, tirée vers le haut, relève le buste.
			{
				t = 0.45,
				ease = SORTIE,
				chest = { lean = 14, yaw = -10 },
				head = { lean = -8, yaw = 0 },
				L = { -0.6, 1.5, -0.8, f = { 0, 0.9, -0.4 }, p = { 0.2, -0.35, -0.9 } },
			},
			{
				t = 1.15,
				ease = DOUX,
				hips = { y = -2.28, z = 0.42, lean = -16 },
				chest = { lean = 18, yaw = 0 },
				head = { lean = 6, yaw = 6 },
				R = { world = { 1.05, 0.5, 1.0 }, f = { 0.35, -0.5, 0.65 }, p = { 0, -1, 0 } },
				L = { -0.34, -0.3, -1.3, f = { 0.05, 0.5, -0.85 }, p = { 0.2, 0.8, 0.5 } },
				feet = { R = { 0.55, -1.35, -10, 0, 0 }, L = { -0.52, -1.5, 10, 0, 0 } },
			},
			{ t = 1.6, ease = DOUX, chest = { lean = 22 }, head = { lean = 16, yaw = 4 } },
			-- Les pieds sous soi, une poussée de la main au sol, puis les mains sur les genoux.
			{
				t = 1.95,
				ease = DOUX,
				hips = { y = -2.0, z = 0.34, lean = 6 },
				chest = { lean = 34 },
				head = { lean = 4, yaw = 2 },
				R = {
					world = { 0.95, 0.9, 0.12 },
					f = { 0.3, -0.7, 0.45 },
					p = { -0.1, -0.55, -0.85 },
				},
				L = {
					world = { -0.6, 1.72, -1.5 },
					f = { 0.15, -0.4, -0.9 },
					p = { 0.1, -0.9, 0.4 },
				},
				feet = { R = { 0.56, -0.7, -12, 0, 0 }, L = { -0.52, -0.9, 10, 0, 0 } },
			},
			{
				t = 2.35,
				ease = DOUX,
				hips = { y = -1.05, z = 0.3, lean = 14 },
				chest = { lean = 30 },
				head = { lean = -2, yaw = 0 },
				R = {
					world = { 0.64, 1.62, -1.35 },
					f = { -0.1, -0.55, -0.8 },
					p = { -0.2, -0.8, 0.55 },
				},
				L = {
					world = { -0.62, 1.62, -1.4 },
					f = { 0.1, -0.55, -0.8 },
					p = { 0.2, -0.8, 0.55 },
				},
				feet = { R = { 0.54, -0.35, -10, 0, 0 }, L = { -0.52, -0.6, 8, 0, 0 } },
			},
			{
				t = 2.85,
				ease = DOUX,
				hips = { y = -0.14, z = 0, lean = 0 },
				chest = { lean = 10, yaw = 4 },
				head = { lean = 16, yaw = 6 },
				L = { -0.4, -0.85, -1.0, f = { 0.2, 0.3, -0.95 }, p = { 0.25, 0.9, 0.3 } },
				R = { 0.95, -1.7, -0.25, f = { 0.05, -1, -0.2 }, p = { -1, 0, 0.1 } },
				feet = { R = { 0.5, 0.1, -8, 0, 0 }, L = { -0.5, -0.22, 8, 0, 0 } },
			},
			{ t = 3.2, ease = DOUX, head = { lean = 18 }, chest = { lean = 7 } },
			repos(3.8),
		},
	}
end

return gestes
