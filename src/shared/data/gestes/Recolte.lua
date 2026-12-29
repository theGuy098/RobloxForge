--!strict
-- Récolte et pêche : le corps devant le gisement. La pierre, le tronc ou la touffe sont droit devant (avant = -z).
-- Un tour a une armée lente, un choc rapide, un rebond, un retour : le poids passe par les hanches avant les bras.

local Base = require("./Base")

local SORTIE, CHUTE, DOUX, RESSORT = Base.SORTIE, Base.CHUTE, Base.DOUX, Base.RESSORT
local manche, outil, pose, repos = Base.manche, Base.outil, Base.pose, Base.repos

local gestes: { [string]: Base.Geste } = {}

-- Un pied devant l'autre, genoux souples.
local APPUIS = { R = { 0.62, 0.5, -20, 0, 0 }, L = { -0.5, -0.6, 8, 0, 0 } }

-- MINER : la pioche passe au-dessus de l'épaule droite et tombe sur le filon.
do
	local r1, l1 = manche({ 0.36, -0.95, -1.24 }, { -0.16, -1.3, -0.72 })
	local r2, l2 = manche(
		{ 0.62, 0.92, -0.3 },
		{ 0.08, 0.26, -0.84 },
		false,
		{ -0.1, 0.9, -0.5 },
		{ 0.3, 0.55, -0.8 }
	)
	local r3, l3 = manche(
		{ 0.66, 0.98, -0.2 },
		{ 0.1, 0.34, -0.78 },
		false,
		{ -0.1, 0.9, -0.5 },
		{ 0.3, 0.55, -0.8 }
	)
	local r4, l4 = manche({ 0.14, 2.6, -1.85 }, { -0.1, 2.62, -1.12 }, true)
	local r5, l5 = manche({ 0.18, 3.1, -1.68 }, { -0.1, 2.78, -1.0 }, true)
	local garde = {
		t = 0.45,
		ease = SORTIE,
		hips = { y = -0.2, yaw = -4 },
		chest = { lean = 12, yaw = -6 },
		head = { lean = 8, yaw = 4 },
		R = r1,
		L = l1,
		feet = APPUIS,
	}
	gestes.miner = {
		id = "miner",
		duree = 1.65,
		boucle = 0.45,
		impact = 0.62,
		objets = { "pioche" },
		decor = { "rocher" },
		keys = {
			{ t = 0 },
			garde,
			{
				t = 0.86,
				ease = SORTIE,
				hips = { y = -0.1, yaw = -10, z = 0.1 },
				chest = { lean = -7, yaw = -20, tilt = -4 },
				head = { lean = 8, yaw = 18 },
				R = r2,
				L = l2,
			},
			-- La retenue : le poids part déjà vers l'avant, la pioche traîne derrière.
			{ t = 0.94, ease = DOUX, hips = { z = 0.02 }, R = r3, L = l3 },
			{
				t = 1.07,
				ease = CHUTE,
				hips = { y = -0.44, yaw = 4, z = -0.16, lean = 8 },
				chest = { lean = 30, yaw = 6, tilt = 2 },
				head = { lean = -6, yaw = -4 },
				R = r4,
				L = l4,
			},
			{
				t = 1.21,
				ease = SORTIE,
				hips = { y = -0.38 },
				chest = { lean = 25 },
				R = r5,
				L = l5,
			},
			pose(garde, 1.65, {
				ease = DOUX,
				hips = { y = -0.2, yaw = -4, z = 0, lean = 0 },
				chest = { lean = 12, yaw = -6, tilt = 0 },
			}),
		},
	}
end

-- COUPER : la cognée part de loin à droite, à plat, et mord le tronc ; il faut l'en arracher.
do
	local r1, l1 = manche({ 0.62, -0.72, -1.1 }, { 0.02, -1.12, -0.86 })
	local r2, l2 = manche(
		{ 1.35, -0.12, -0.12 },
		{ 0.62, -0.5, -0.62 },
		false,
		{ 0.4, -0.1, -0.9 },
		{ 0.8, -0.1, -0.6 }
	)
	local r3, l3 = manche({ 0.16, 2.95, -1.66 }, { 0.42, 3.08, -0.96 }, true)
	local r4, l4 = manche({ 0.2, 2.98, -1.56 }, { 0.48, 3.1, -0.86 }, true)
	local garde = {
		t = 0.45,
		ease = SORTIE,
		hips = { y = -0.18, yaw = -6 },
		chest = { lean = 10, yaw = -12 },
		head = { lean = 6, yaw = 12 },
		R = r1,
		L = l1,
		feet = { R = { 0.72, 0.35, -26, 0, 0 }, L = { -0.62, -0.5, 14, 0, 0 } },
	}
	gestes.couper = {
		id = "couper",
		duree = 1.75,
		boucle = 0.45,
		impact = 0.6,
		objets = { "cognee" },
		decor = { "tronc" },
		keys = {
			{ t = 0 },
			garde,
			{
				t = 0.9,
				ease = SORTIE,
				hips = { y = -0.24, yaw = -20, x = 0.16 },
				chest = { lean = 8, yaw = -34, tilt = -5 },
				head = { lean = 4, yaw = 40 },
				R = r2,
				L = l2,
			},
			{
				t = 1.05,
				ease = CHUTE,
				hips = { y = -0.32, yaw = 12, x = -0.12 },
				chest = { lean = 17, yaw = 16, tilt = 3 },
				head = { lean = 2, yaw = -12 },
				R = r3,
				L = l3,
			},
			-- Le fer reste pris : une secousse, puis on tire.
			{ t = 1.17, ease = SORTIE, chest = { lean = 15, yaw = 13 } },
			{
				t = 1.36,
				ease = DOUX,
				hips = { y = -0.26, yaw = 6, x = 0 },
				chest = { lean = 11 },
				R = r4,
				L = l4,
			},
			pose(garde, 1.75, { ease = DOUX, chest = { lean = 10, yaw = -12, tilt = 0 } }),
		},
	}
end

-- FAUCILLER : plantes et épis. La main gauche rassemble, la lame passe dessous, la poignée remonte.
do
	local bas = {
		t = 0.5,
		ease = SORTIE,
		hips = { y = -1.02, lean = 16, z = 0.1 },
		chest = { lean = 34, yaw = -6 },
		head = { lean = -8 },
		L = { world = { -0.5, 1.75, -1.55 }, f = { 0.3, -0.5, -0.8 }, p = { 0.9, -0.1, 0.4 } },
		R = outil(1, { 0.95, 1.5, -1.2 }, { 0, -0.5, -0.85 }, { -0.5, 0.35, -0.8 }, true),
		feet = { R = { 0.62, 0.72, -18, 0.02, 38 }, L = { -0.55, -0.62, 10, 0, 0 } },
	}
	gestes.faucille = {
		id = "faucille",
		duree = 1.9,
		boucle = 0.5,
		impact = 0.62,
		objets = { "faucille", "gerbe" },
		decor = { "touffe" },
		keys = {
			{ t = 0 },
			bas,
			{
				t = 0.82,
				ease = DOUX,
				hips = { y = -1.1 },
				chest = { lean = 38, yaw = -12 },
				L = { world = { -0.2, 1.5, -1.8 } },
				R = outil(
					1,
					{ 1.12, 1.15, -1.35 },
					{ -0.2, -0.5, -0.85 },
					{ -0.6, 0.1, -0.8 },
					true
				),
			},
			-- La lame revient vers soi, d'un trait.
			{
				t = 1.12,
				ease = CHUTE,
				chest = { lean = 36, yaw = 10 },
				head = { lean = -4, yaw = -4 },
				R = outil(
					1,
					{ 0.22, 1.12, -1.3 },
					{ -0.8, -0.45, -0.4 },
					{ -0.75, 0.1, 0.35 },
					true
				),
			},
			{
				t = 1.45,
				ease = SORTIE,
				hips = { y = -0.98 },
				chest = { lean = 28, yaw = 6 },
				head = { lean = 4, yaw = 6 },
				L = { world = { -0.52, 2.5, -1.3 } },
				R = outil(1, { 0.8, 1.4, -1.05 }, { 0, -0.5, -0.85 }, { -0.5, 0.35, -0.8 }, true),
			},
			pose(bas, 1.9, { ease = DOUX, head = { lean = -8, yaw = 0 } }),
		},
	}
end

-- CUEILLIR AU SOL : champignons. Un genou à terre, on tourne le pied entre les doigts, on pose dans le panier.
do
	local bas = {
		t = 0.55,
		ease = SORTIE,
		hips = { y = -1.34, lean = 14, z = 0.12 },
		chest = { lean = 30, yaw = 4 },
		head = { lean = 0, yaw = -4 },
		R = { world = { 0.5, 1.35, -1.55 }, f = { -0.1, -0.75, -0.65 }, p = { -0.9, -0.2, 0.2 } },
		L = { world = { -0.75, 1.3, -1.05 }, f = { 0, -0.7, -0.7 }, p = { 0.9, -0.3, 0 } },
		feet = { R = { 0.55, 0.92, -14, 0.02, 48 }, L = { -0.55, -0.7, 8, 0, 0 } },
	}
	gestes.cueillir = {
		id = "cueillir",
		duree = 2.05,
		boucle = 0.55,
		impact = 0.62,
		objets = { "panier_sol", "champignon" },
		keys = {
			{ t = 0 },
			bas,
			{
				t = 0.85,
				ease = DOUX,
				chest = { lean = 40, yaw = 10 },
				head = { lean = -4 },
				R = {
					world = { 0.3, 0.72, -1.92 },
					f = { -0.1, -0.85, -0.5 },
					p = { -0.9, 0, 0.2 },
				},
			},
			-- Un quart de tour, puis on tire : le pied cède.
			{ t = 1.05, ease = DOUX, R = { world = { 0.3, 0.74, -1.9 }, p = { -0.3, -0.3, 0.8 } } },
			{
				t = 1.17,
				ease = SORTIE,
				chest = { lean = 35, yaw = 8 },
				R = { world = { 0.3, 1.2, -1.75 } },
			},
			{
				t = 1.55,
				ease = DOUX,
				chest = { lean = 32, yaw = 14 },
				head = { lean = 6, yaw = 14 },
				R = {
					world = { -0.42, 1.35, -1.45 },
					f = { -0.4, -0.8, -0.4 },
					p = { -0.5, -0.4, 0.7 },
				},
			},
			{ t = 1.68, ease = CHUTE, R = { world = { -0.46, 1.16, -1.45 } } },
			pose(bas, 2.05, { ease = DOUX }),
		},
	}
end

-- CUEILLIR EN HAUT : fruits du verger. Sur la pointe des pieds, une torsion, la branche rend la main.
do
	local panier = { -0.62, -1.02, -0.78, f = { 0.35, -0.1, -0.95 }, p = { 0.3, 0.95, 0 } }
	local garde = {
		t = 0.5,
		ease = SORTIE,
		hips = { y = -0.06 },
		chest = { lean = -4, yaw = 4 },
		head = { lean = -18, yaw = -8 },
		R = { 0.72, 0.42, -1.05, f = { -0.1, 0.8, -0.6 }, p = { -0.7, 0.1, -0.5 } },
		L = panier,
		feet = { R = { 0.5, -0.28, -8, 0, 0 }, L = { -0.52, 0.18, 10, 0, 0 } },
	}
	gestes.verger = {
		id = "verger",
		duree = 2.15,
		boucle = 0.5,
		impact = 0.68,
		objets = { "panier_bras", "fruit" },
		decor = { "branche" },
		keys = {
			{ t = 0 },
			garde,
			{
				t = 0.86,
				ease = SORTIE,
				hips = { y = 0.06, x = 0.08 },
				chest = { lean = -7, yaw = 16, tilt = -8 },
				head = { lean = -22, yaw = -12 },
				R = { 0.58, 1.42, -0.86, f = { -0.1, 0.95, -0.3 }, p = { -0.7, 0.1, -0.6 } },
				feet = { R = { 0.5, -0.28, -8, 0.16, 22 }, L = { -0.52, 0.18, 10, 0.2, 28 } },
			},
			{ t = 1.04, ease = DOUX, R = { 0.58, 1.38, -0.84, p = { -0.1, 0.1, -1 } } },
			{
				t = 1.18,
				ease = CHUTE,
				hips = { y = -0.08, x = 0 },
				chest = { lean = -3, yaw = 8, tilt = -3 },
				R = { 0.62, 0.85, -0.98 },
				feet = { R = { 0.5, -0.28, -8, 0, 0 }, L = { -0.52, 0.18, 10, 0, 0 } },
			},
			{
				t = 1.62,
				ease = DOUX,
				hips = { y = -0.12 },
				chest = { lean = 9, yaw = 12, tilt = 0 },
				head = { lean = 18, yaw = 12 },
				R = { -0.36, -0.5, -1.1, f = { -0.5, -0.7, -0.5 }, p = { -0.4, -0.3, 0.8 } },
			},
			{ t = 1.76, ease = CHUTE, R = { -0.4, -0.7, -1.08 } },
			pose(garde, 2.15, {
				ease = DOUX,
				hips = { y = -0.06, x = 0 },
				chest = { lean = -4, yaw = 4, tilt = 0 },
			}),
		},
	}
end

-- PÊCHE : quatre temps qui se suivent, chacun part de la dernière pose du précédent.
do
	local pieds = { R = { 0.6, 0.42, -20, 0, 0 }, L = { -0.5, -0.48, 8, 0, 0 } }
	local ra, la = manche({ 0.26, -0.9, -1.36 }, { -0.06, -1.16, -0.68 })
	local attente = {
		t = 0,
		ease = DOUX,
		hips = { y = -0.12, yaw = 0, x = 0, z = 0, lean = 0 },
		chest = { lean = 4, yaw = -4, tilt = 0 },
		head = { lean = 6, yaw = 0, tilt = 0 },
		R = ra,
		L = la,
		feet = pieds,
	}
	local r1, l1 = manche(
		{ 0.66, 0.62, -0.42 },
		{ 0.22, 0.02, -0.92 },
		false,
		{ -0.1, 0.9, -0.5 },
		{ 0.3, 0.5, -0.8 }
	)
	local r2, l2 = manche({ 0.28, -0.22, -1.62 }, { 0.02, -0.46, -0.96 })
	gestes.pecher_lancer = {
		id = "pecher_lancer",
		duree = 1.6,
		impact = 0.9,
		vers = "pecher_attendre",
		objets = { "canne" },
		keys = {
			{ t = 0 },
			pose(attente, 0.38, { ease = SORTIE }),
			{
				t = 0.72,
				ease = SORTIE,
				hips = { y = -0.14, yaw = -8, z = 0.16 },
				chest = { lean = -8, yaw = -18, tilt = -4 },
				head = { lean = 2, yaw = 18 },
				R = r1,
				L = l1,
			},
			{ t = 0.78, ease = DOUX, hips = { z = 0.08 } },
			{
				t = 0.92,
				ease = CHUTE,
				hips = { y = -0.2, yaw = 4, z = -0.18 },
				chest = { lean = 14, yaw = 4, tilt = 2 },
				head = { lean = -4, yaw = 0 },
				R = r2,
				L = l2,
			},
			{ t = 1.12, ease = SORTIE, chest = { lean = 11 } },
			pose(attente, 1.6),
		},
	}
	local rb, lb = manche({ 0.28, -0.84, -1.38 }, { -0.06, -1.13, -0.72 })
	gestes.pecher_attendre = {
		id = "pecher_attendre",
		duree = 4.8,
		boucle = 0,
		objets = { "canne" },
		keys = {
			attente,
			{
				t = 1.3,
				chest = { lean = 6, yaw = -2 },
				head = { lean = 9, yaw = -5 },
				R = rb,
				L = lb,
			},
			{
				t = 2.6,
				hips = { y = -0.14, x = 0.08, roll = -2 },
				chest = { lean = 3 },
				head = { lean = 3, yaw = 8 },
			},
			{ t = 3.7, hips = { x = 0.04 }, chest = { lean = 5 }, head = { lean = 8, yaw = 2 } },
			pose(attente, 4.8, { hips = { y = -0.12, x = 0, roll = 0 } }),
		},
	}
	local r3, l3 = manche({ 0.34, -0.86, -1.36 }, { -0.06, -1.16, -0.76 })
	local r4, l4 = manche(
		{ 0.42, 0.34, -0.86 },
		{ 0.0, -0.42, -0.78 },
		false,
		{ -0.3, 0.3, -0.9 },
		{ 0.3, 0.1, -0.95 }
	)
	local r5, l5 = manche(
		{ 0.36, -0.1, -1.1 },
		{ -0.04, -0.78, -0.78 },
		false,
		{ -0.3, 0.1, -0.95 }
	)
	local tension = {
		t = 0.75,
		ease = DOUX,
		hips = { y = -0.32, yaw = 0, z = 0.16 },
		chest = { lean = -6, yaw = -4, tilt = 0 },
		head = { lean = 8, yaw = 2 },
		R = r5,
		L = l5,
		feet = { R = { 0.66, 0.55, -24, 0, 0 }, L = { -0.55, -0.72, 6, 0, 0 } },
	}
	gestes.pecher_ferrer = {
		id = "pecher_ferrer",
		duree = 0.75,
		impact = 0.3,
		depuis = "pecher_attendre",
		vers = "pecher_tirer",
		objets = { "canne" },
		keys = {
			attente,
			{
				t = 0.12,
				ease = SORTIE,
				hips = { y = -0.24, z = -0.06 },
				chest = { lean = 12 },
				R = r3,
				L = l3,
			},
			{
				t = 0.3,
				ease = CHUTE,
				hips = { y = -0.2, z = 0.2 },
				chest = { lean = -13, yaw = -10 },
				head = { lean = 10, yaw = 6 },
				R = r4,
				L = l4,
			},
			tension,
		},
	}
	local r6, l6 = manche(
		{ 0.4, 0.22, -0.9 },
		{ 0.0, -0.52, -0.76 },
		false,
		{ -0.3, 0.2, -0.9 },
		{ 0.3, 0.1, -0.95 }
	)
	local r7, l7 = manche({ 0.34, -0.36, -1.3 }, { -0.06, -0.94, -0.84 })
	gestes.pecher_tirer = {
		id = "pecher_tirer",
		duree = 1.5,
		boucle = 0,
		impact = 0.7,
		depuis = "pecher_ferrer",
		objets = { "canne" },
		keys = {
			pose(tension, 0),
			{
				t = 0.7,
				ease = SORTIE,
				hips = { y = -0.4, z = 0.3 },
				chest = { lean = -14, yaw = -8 },
				R = r6,
				L = l6,
			},
			{
				t = 1.05,
				ease = DOUX,
				hips = { y = -0.28, z = 0.02 },
				chest = { lean = 5, yaw = -2 },
				R = r7,
				L = l7,
			},
			pose(tension, 1.5),
		},
	}
	-- La prise : un dernier arrachement, la canne passe dans la main droite, la gauche montre le poisson.
	gestes.pecher_prise = {
		id = "pecher_prise",
		duree = 2.7,
		impact = 0.35,
		depuis = "pecher_tirer",
		objets = { "canne_finie", "poisson" },
		keys = {
			pose(tension, 0),
			{
				t = 0.35,
				ease = SORTIE,
				hips = { y = -0.12, z = 0.12 },
				chest = { lean = -12 },
				head = { lean = -6 },
				R = r4,
				L = l4,
			},
			{
				t = 0.75,
				ease = DOUX,
				hips = { y = -0.08, z = 0 },
				chest = { lean = 0, yaw = 8 },
				head = { lean = 4, yaw = 10 },
				R = outil(1, { 0.95, -0.95, -0.72 }, { 0, -0.3, -0.95 }, { 0.2, 1, -0.3 }),
				L = { -0.55, -0.35, -1.15, f = { 0.2, 0.1, -1 }, p = { 1, 0, 0.2 } },
				feet = { R = { 0.55, 0.15, -14, 0, 0 }, L = { -0.52, -0.3, 10, 0, 0 } },
			},
			{
				t = 1.1,
				ease = RESSORT,
				hips = { y = 0 },
				chest = { lean = -6, yaw = -8 },
				head = { lean = -2, yaw = 22 },
				L = { -0.8, 0.3, -1.2, f = { 0.05, 0.25, -1 }, p = { 1, 0, 0.1 } },
			},
			{ t = 1.7, ease = DOUX, chest = { lean = -4, yaw = -6 }, L = { -0.8, 0.24, -1.2 } },
			{
				t = 2.15,
				ease = DOUX,
				chest = { lean = 6, yaw = 0 },
				head = { lean = 12, yaw = 6 },
				L = { -0.75, -1.3, -0.62, f = { 0, -0.7, -0.7 } },
			},
			repos(2.7),
		},
	}
end

return gestes
