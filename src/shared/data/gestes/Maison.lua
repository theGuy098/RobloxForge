--!strict
-- Cuisine, atelier, mains de tous les jours (ramasser, ouvrir un coffre) et repos.
-- Plan de travail et établi : 2,75 studs du sol. Assise d'un banc : 1,6.

local Base = require("./Base")

local SORTIE, CHUTE, DOUX, RESSORT = Base.SORTIE, Base.CHUTE, Base.DOUX, Base.RESSORT
local outil, pose, repos = Base.outil, Base.pose, Base.repos

-- Un corps couché : les mains restent mesurées selon le monde (y en haut), pas selon le dos.
local gestes: { [string]: Base.Geste } = {}

local PIEDS = { R = { 0.52, 0.12, -10, 0, 0 }, L = { -0.52, -0.18, 8, 0, 0 } }

-- COUPER sur la planche : la gauche tient et recule, le couteau bascule deux fois par tour.
do
	local function lame(x: number, y: number): any
		return outil(1, { x, y, -1.18 }, { -0.35, -0.5, -0.8 }, { -0.35, 0.05, -1 }, true)
	end
	local function tient(x: number): any
		return { world = { x, 3.12, -1.5 }, f = { 0.5, -0.45, -0.75 }, p = { 0.35, -0.9, 0.2 } }
	end
	local garde = {
		t = 0.4,
		ease = SORTIE,
		hips = { y = -0.12 },
		chest = { lean = 16, yaw = -4 },
		head = { lean = 20, yaw = 2 },
		R = lame(0.42, 3.55),
		L = tient(-0.22),
		feet = PIEDS,
	}
	gestes.cuisine_couper = {
		id = "cuisine_couper",
		duree = 1.2,
		boucle = 0.4,
		impact = 0.14,
		autres = { 0.46 },
		objets = { "couteau" },
		decor = { "plan", "legume" },
		keys = {
			{ t = 0 },
			garde,
			{
				t = 0.54,
				ease = CHUTE,
				hips = { y = -0.15 },
				chest = { lean = 18 },
				R = lame(0.38, 3.08),
			},
			{
				t = 0.72,
				ease = SORTIE,
				chest = { lean = 16 },
				R = lame(0.36, 3.5),
				L = tient(-0.29),
			},
			{ t = 0.86, ease = CHUTE, chest = { lean = 18 }, R = lame(0.32, 3.08) },
			pose(garde, 1.2, { ease = DOUX }),
		},
	}
end

-- REMUER : la cuillère fait un vrai cercle, l'épaule et le buste suivent.
do
	local function cuillere(x: number, z: number): any
		return outil(1, { x, 3.85, z }, { -0.3, -0.05, -1 }, { 0.05, 1, 0.12 }, true)
	end
	local debut = {
		t = 0.45,
		ease = SORTIE,
		hips = { y = -0.14 },
		chest = { lean = 14, yaw = -4 },
		head = { lean = 18, yaw = 4 },
		R = cuillere(0.62, -1.35),
		L = { -0.86, -1.12, -0.62, f = { 0.3, -0.6, -0.75 }, p = { 0.7, -0.6, 0.1 } },
		feet = PIEDS,
	}
	gestes.cuisine_remuer = {
		id = "cuisine_remuer",
		duree = 2.05,
		boucle = 0.45,
		objets = { "cuillere" },
		decor = { "chaudron" },
		keys = {
			{ t = 0 },
			debut,
			{ t = 0.85, chest = { lean = 18, yaw = 2 }, R = cuillere(0.32, -1.66) },
			{
				t = 1.25,
				chest = { lean = 16, yaw = 6 },
				head = { yaw = -2 },
				R = cuillere(0.02, -1.38),
			},
			{ t = 1.65, chest = { lean = 13, yaw = 1 }, R = cuillere(0.32, -1.08) },
			pose(debut, 2.05, { ease = DOUX }),
		},
	}
end

-- GRILLER : la broche tourne par quarts, l'autre main se protège du feu.
do
	local function broche(f: Base.Point, y: number): any
		return outil(1, { 0.86, y, -1.32 }, f, { -1, 0.02, -0.1 }, true)
	end
	local debut = {
		t = 0.5,
		ease = SORTIE,
		hips = { y = -0.55, lean = 8, z = 0.1 },
		chest = { lean = 20, yaw = 4 },
		head = { lean = 14, yaw = -6 },
		R = broche({ 0, 0.1, -1 }, 2.5),
		L = { -0.55, -0.42, -0.98, f = { 0.2, 0.75, -0.6 }, p = { 0.3, -0.3, -0.9 } },
		feet = { R = { 0.6, 0.45, -16, 0, 0 }, L = { -0.55, -0.5, 8, 0, 0 } },
	}
	gestes.cuisine_griller = {
		id = "cuisine_griller",
		duree = 2.5,
		boucle = 0.5,
		objets = { "broche" },
		decor = { "braises" },
		keys = {
			{ t = 0 },
			debut,
			{ t = 0.9, ease = DOUX, R = broche({ 0, -0.7, -0.7 }, 2.52), chest = { lean = 22 } },
			-- Une bouffée de chaleur : la tête se détourne.
			{
				t = 1.35,
				ease = SORTIE,
				chest = { lean = 15, yaw = 0 },
				head = { lean = 4, yaw = 18, tilt = -6 },
				L = { -0.4, -0.12, -0.96 },
			},
			{
				t = 1.95,
				ease = DOUX,
				R = broche({ 0, 0.1, -1 }, 2.56),
				chest = { lean = 18 },
				head = { lean = 10, yaw = 2, tilt = 0 },
			},
			pose(debut, 2.5, { ease = DOUX }),
		},
	}
end

-- ASSAISONNER : la touche finale, une pincée frottée de haut.
gestes.cuisine_assaisonner = {
	id = "cuisine_assaisonner",
	duree = 1.7,
	impact = 0.62,
	objets = { "sel" },
	decor = { "chaudron" },
	keys = {
		{ t = 0 },
		{
			t = 0.24,
			ease = SORTIE,
			hips = { y = -0.1 },
			chest = { lean = 10, yaw = 8 },
			head = { lean = 16, yaw = 6 },
			R = { 0.3, -1.05, -0.95, f = { -0.3, -0.7, -0.6 }, p = { -0.8, 0, 0.4 } },
		},
		{
			t = 0.52,
			ease = SORTIE,
			chest = { lean = 7, yaw = -4 },
			head = { lean = 14, yaw = 0 },
			R = { 0.36, -0.06, -1.42, f = { -0.15, -0.55, -0.85 }, p = { -0.5, -0.8, 0.3 } },
		},
		{ t = 0.66, R = { 0.3, -0.12, -1.42 } },
		{ t = 0.8, R = { 0.42, -0.08, -1.42 } },
		{ t = 0.94, R = { 0.32, -0.12, -1.42 } },
		{
			t = 1.18,
			ease = SORTIE,
			chest = { lean = 4 },
			head = { lean = 8 },
			R = { 0.5, -0.45, -1.2, f = { -0.1, -0.3, -0.95 } },
		},
		repos(1.7),
	},
}

-- POSER UN PLAT : porté à deux mains, descendu sans bruit, un léger recul pour le regarder.
gestes.cuisine_poser_plat = {
	id = "cuisine_poser_plat",
	duree = 1.9,
	impact = 0.85,
	objets = { "plat" },
	decor = { "table" },
	keys = {
		{ t = 0 },
		{
			t = 0.35,
			ease = SORTIE,
			hips = { y = -0.02 },
			chest = { lean = -4 },
			head = { lean = 10 },
			R = { 0.44, -0.72, -1.18, f = { -0.35, 0.1, -0.95 }, p = { -0.55, 0.83, 0 } },
			L = { -0.44, -0.72, -1.18, f = { 0.35, 0.1, -0.95 }, p = { 0.55, 0.83, 0 } },
			feet = { R = { 0.5, 0.2, -8, 0, 0 }, L = { -0.5, -0.45, 8, 0, 0 } },
		},
		{
			t = 0.85,
			ease = { "Cubic", "InOut" },
			hips = { y = -0.32, lean = 8, z = -0.1 },
			chest = { lean = 26 },
			head = { lean = 4 },
			R = { world = { 0.46, 2.82, -1.92 } },
			L = { world = { -0.46, 2.82, -1.92 } },
		},
		{
			t = 1.1,
			ease = SORTIE,
			chest = { lean = 20 },
			R = { world = { 0.8, 2.95, -1.75 } },
			L = { world = { -0.8, 2.95, -1.75 } },
		},
		{
			t = 1.45,
			ease = DOUX,
			hips = { y = -0.05, lean = 0, z = 0.04 },
			chest = { lean = -2 },
			head = { lean = 12 },
			R = { 0.85, -1.45, -0.55, f = { 0, -0.7, -0.7 }, p = { -1, 0, 0 } },
			L = { -0.85, -1.45, -0.55, f = { 0, -0.7, -0.7 }, p = { 1, 0, 0 } },
		},
		repos(1.9),
	},
}

-- Assis sur un banc : cuisses à plat, pieds sous les genoux.
local BANC = { y = -1.18, z = 0.62, lean = 0 }
local ASSISE = { R = { 0.5, -0.62, -6, 0, 0 }, L = { -0.5, -0.72, 6, 0, 0 } }

-- MANGER à table : la cuillère descend au bol, remonte, la tête vient à sa rencontre.
do
	local function cuillere(x: number, y: number, z: number, d: Base.Point): any
		return outil(1, { x, y, z }, { -0.5, -0.1, -0.85 }, d, false)
	end
	local debut = {
		t = 0.55,
		ease = SORTIE,
		hips = BANC,
		chest = { lean = 10 },
		head = { lean = 14 },
		R = cuillere(0.42, -0.72, -1.18, { -0.75, -0.35, -0.3 }),
		L = { -0.46, -0.92, -1.14, f = { 0.45, 0, -0.9 }, p = { 0.6, 0.2, 0.6 } },
		feet = ASSISE,
	}
	gestes.cuisine_manger = {
		id = "cuisine_manger",
		duree = 2.95,
		boucle = 0.55,
		impact = 0.95,
		entier = true,
		assise = true,
		objets = { "couvert" },
		decor = { "banc", "table_haute", "bol" },
		keys = {
			{ t = 0 },
			debut,
			{
				t = 0.85,
				ease = DOUX,
				chest = { lean = 14 },
				R = cuillere(0.32, -0.86, -1.24, { -0.75, -0.45, -0.3 }),
			},
			{
				t = 1.5,
				ease = SORTIE,
				chest = { lean = 7 },
				head = { lean = 8 },
				R = cuillere(0.42, 0.2, -1.05, { -0.8, 0.1, 0.45 }),
			},
			{ t = 1.7, ease = DOUX, head = { lean = 12 } },
			{
				t = 2.3,
				ease = DOUX,
				chest = { lean = 6 },
				head = { lean = 2, yaw = 12 },
				R = cuillere(0.5, -0.5, -1.16, { -0.75, -0.2, -0.3 }),
			},
			pose(debut, 2.95, { ease = DOUX, head = { lean = 14, yaw = 0 } }),
		},
	}
end

-- TRINQUER assis : le verre part vers les voisins, choque, revient à la bouche.
gestes.cuisine_trinquer = {
	id = "cuisine_trinquer",
	duree = 2.6,
	impact = 0.72,
	depuis = "assis_banc",
	vers = "assis_banc",
	entier = true,
	assise = true,
	objets = { "gobelet" },
	decor = { "banc" },
	keys = {}, -- remplis plus bas : même pose de départ que assis_banc
}

-- RÉPARER à l'établi : deux petits coups précis, puis on tourne la pièce à la lumière.
do
	local function marteau(y: number, d: Base.Point): any
		return outil(1, { 0.34, y, -1.02 }, { -0.45, -0.25, -0.85 }, d, true)
	end
	local tient =
		{ world = { -0.42, 3.05, -1.3 }, f = { 0.45, -0.3, -0.85 }, p = { 0.6, -0.75, 0.2 } }
	local garde = {
		t = 0.45,
		ease = SORTIE,
		hips = { y = -0.16 },
		chest = { lean = 18, yaw = -4 },
		head = { lean = 20, yaw = 4 },
		R = marteau(3.75, { -0.35, 0.85, -0.45 }),
		L = tient,
		feet = PIEDS,
	}
	gestes.reparer = {
		id = "reparer",
		duree = 2.55,
		boucle = 0.45,
		impact = 0.16,
		autres = { 0.54 },
		objets = { "marteau_fin", "piece" },
		decor = { "plan" },
		keys = {
			{ t = 0 },
			garde,
			{
				t = 0.61,
				ease = CHUTE,
				hips = { y = -0.19 },
				chest = { lean = 21 },
				R = marteau(3.3, { -0.45, -0.05, -0.8 }),
			},
			{
				t = 0.8,
				ease = SORTIE,
				chest = { lean = 18 },
				R = marteau(3.8, { -0.35, 0.85, -0.45 }),
			},
			{
				t = 0.99,
				ease = CHUTE,
				chest = { lean = 21 },
				R = marteau(3.3, { -0.45, -0.05, -0.8 }),
			},
			{ t = 1.12, ease = SORTIE, R = marteau(3.5, { -0.4, 0.4, -0.7 }) },
			-- La pièce monte vers les yeux, on cherche la fêlure.
			{
				t = 1.55,
				ease = DOUX,
				hips = { y = -0.08 },
				chest = { lean = 8, yaw = 4 },
				head = { lean = 14, yaw = 8, tilt = 5 },
				R = marteau(3.35, { -0.35, 0.6, -0.6 }),
				L = {
					world = { -0.32, 3.95, -1.3 },
					f = { 0.45, 0.3, -0.85 },
					p = { 0.75, -0.2, 0.6 },
				},
			},
			{
				t = 1.95,
				ease = DOUX,
				head = { tilt = -5, yaw = 6 },
				L = { world = { -0.32, 3.98, -1.28 }, p = { 0.9, 0.3, 0.4 } },
			},
			pose(garde, 2.55, { ease = DOUX, head = { lean = 20, yaw = 4, tilt = 0 } }),
		},
	}
end

-- RAMASSER : vite fait, un genou qui plie, la main fauche l'objet et le glisse à la ceinture.
gestes.ramasser = {
	id = "ramasser",
	duree = 1.05,
	impact = 0.4,
	objets = {},
	decor = { "butin" },
	keys = {
		{ t = 0 },
		{
			t = 0.13,
			ease = SORTIE,
			hips = { y = -0.3, lean = 4 },
			chest = { lean = 12, yaw = 6 },
			head = { lean = 20, yaw = -6 },
			R = { 0.95, -1.4, -0.7, f = { 0, -0.7, -0.7 }, p = { -1, 0, 0.1 } },
			feet = { L = { -0.48, -0.55, 8, 0, 0 } },
		},
		{
			t = 0.4,
			ease = DOUX,
			hips = { y = -1.22, lean = 18, z = 0.14 },
			chest = { lean = 40, yaw = 14 },
			head = { lean = -6, yaw = -8 },
			R = {
				world = { 0.38, 0.74, -1.45 },
				f = { -0.15, -0.85, -0.5 },
				p = { -0.6, -0.2, 0.75 },
			},
			L = { world = { -0.62, 1.9, -1.35 }, f = { 0.2, -0.5, -0.85 }, p = { 0.3, -0.9, 0 } },
			feet = { R = { 0.55, 0.78, -14, 0.02, 44 }, L = { -0.5, -0.6, 8, 0, 0 } },
		},
		{ t = 0.5, ease = DOUX, R = { world = { 0.38, 0.9, -1.4 } } },
		{
			t = 0.82,
			ease = SORTIE,
			hips = { y = -0.02, lean = 0, z = 0 },
			chest = { lean = 4, yaw = -8 },
			head = { lean = 14, yaw = -10 },
			R = { 0.78, -1.45, -0.5, f = { -0.3, -0.85, -0.3 }, p = { -0.7, 0, 0.7 } },
			L = { -0.92, -1.8, -0.2, f = { 0, -1, -0.15 }, p = { 1, 0, 0.1 } },
			feet = { R = { 0.5, 0.05, -8, 0, 0 }, L = { -0.5, -0.12, 8, 0, 0 } },
		},
		repos(1.05),
	},
}

-- OUVRIR UN COFFRE : à genoux, les doigts sous le couvercle, il résiste, puis il cède d'un coup.
gestes.ouvrir_coffre = {
	id = "ouvrir_coffre",
	duree = 2.1,
	impact = 0.78,
	objets = {},
	decor = { "coffre" },
	keys = {
		{ t = 0 },
		{
			t = 0.4,
			ease = DOUX,
			hips = { y = -1.3, lean = 12, z = 0.2 },
			chest = { lean = 26 },
			head = { lean = 10 },
			R = { world = { 0.55, 1.78, -1.5 }, f = { -0.1, 0, -1 }, p = { -0.2, 0.97, 0 } },
			L = { world = { -0.55, 1.78, -1.5 }, f = { 0.1, 0, -1 }, p = { 0.2, 0.97, 0 } },
			feet = { R = { 0.55, 1.02, -14, 0.02, 48 }, L = { -0.55, -0.6, 8, 0, 0 } },
		},
		-- Il résiste : le dos se tend, les bras restent bas.
		{
			t = 0.7,
			ease = SORTIE,
			hips = { y = -1.36, z = 0.28 },
			chest = { lean = 32 },
			head = { lean = 2 },
			R = { world = { 0.55, 1.84, -1.48 } },
			L = { world = { -0.55, 1.84, -1.48 } },
		},
		{
			t = 1.0,
			ease = { "Cubic", "Out" },
			hips = { y = -1.12, z = 0.18, lean = 4 },
			chest = { lean = 6 },
			head = { lean = 4 },
			R = { world = { 0.62, 3.5, -1.72 }, f = { -0.1, 0.55, -0.85 }, p = { -0.2, 0.83, 0.5 } },
			L = { world = { -0.62, 3.5, -1.72 }, f = { 0.1, 0.55, -0.85 }, p = { 0.2, 0.83, 0.5 } },
		},
		-- La lueur du dedans : on se penche.
		{
			t = 1.4,
			ease = DOUX,
			hips = { y = -1.2, lean = 10 },
			chest = { lean = 24 },
			head = { lean = 14 },
			R = { world = { 0.66, 2.2, -1.5 }, f = { -0.2, -0.3, -0.95 }, p = { -0.3, -0.9, 0 } },
			L = { world = { -0.66, 2.2, -1.5 }, f = { 0.2, -0.3, -0.95 }, p = { 0.3, -0.9, 0 } },
		},
		{ t = 1.62, ease = DOUX, chest = { lean = 26, yaw = 4 }, head = { yaw = -8 } },
		repos(2.1),
	},
}

---------------------------------------------------------------------------------------------------
-- Repos

-- Assis sur un banc : mains sur les cuisses, le poids va et vient, le regard se promène.
do
	local assis = {
		t = 0.8,
		ease = DOUX,
		hips = BANC,
		chest = { lean = 6, yaw = 0, tilt = 0 },
		head = { lean = 2, yaw = 0, tilt = 0 },
		R = { 0.5, -1.3, -0.98, f = { -0.25, -0.35, -0.9 }, p = { -0.1, -0.95, 0.3 } },
		L = { -0.5, -1.3, -0.98, f = { 0.25, -0.35, -0.9 }, p = { 0.1, -0.95, 0.3 } },
		feet = ASSISE,
	}
	gestes.assis_banc = {
		id = "assis_banc",
		duree = 7.2,
		boucle = 0.8,
		entier = true,
		assise = true,
		objets = {},
		decor = { "banc" },
		keys = {
			{ t = 0 },
			{
				t = 0.45,
				ease = CHUTE,
				hips = { y = -0.72, z = 0.42, lean = 16 },
				chest = { lean = 26 },
				head = { lean = -8 },
				R = { 0.62, -1.28, -0.82, f = { -0.1, -0.5, -0.85 }, p = { -0.2, -0.9, 0.3 } },
				L = { -0.62, -1.28, -0.82, f = { 0.1, -0.5, -0.85 }, p = { 0.2, -0.9, 0.3 } },
				feet = ASSISE,
			},
			assis,
			{ t = 2.4, chest = { lean = 3 }, head = { lean = -4, yaw = 22 } },
			{ t = 3.8, chest = { lean = 5, yaw = 4 }, head = { lean = 0, yaw = 16 } },
			-- On s'accoude un moment.
			{
				t = 5.2,
				chest = { lean = 20, yaw = 0 },
				head = { lean = 6, yaw = -10 },
				R = { 0.36, -0.98, -1.16, f = { -0.45, -0.4, -0.8 }, p = { -0.5, -0.8, 0.3 } },
				L = { -0.36, -0.98, -1.16, f = { 0.45, -0.4, -0.8 }, p = { 0.5, -0.8, 0.3 } },
			},
			pose(assis, 7.2),
		},
	}
	local function verre(at: Base.Point, d: Base.Point): any
		return outil(1, at, { -0.45, 0, -0.9 }, d, false)
	end
	local droit = { 0, 1, 0 }
	gestes.cuisine_trinquer.keys = {
		pose(assis, 0),
		{
			t = 0.28,
			ease = SORTIE,
			chest = { lean = 10, yaw = -8 },
			head = { lean = 8, yaw = 4 },
			R = verre({ 0.55, -0.82, -1.0 }, droit),
		},
		{
			t = 0.66,
			ease = RESSORT,
			chest = { lean = 4, yaw = 10, tilt = 3 },
			head = { lean = -4, yaw = -14 },
			R = verre({ 0.72, 0.34, -1.5 }, { -0.1, 1, -0.1 }),
		},
		{ t = 0.78, ease = SORTIE, R = verre({ 0.7, 0.28, -1.38 }, droit) },
		{
			t = 1.2,
			ease = DOUX,
			chest = { lean = 0, yaw = 0, tilt = 0 },
			head = { lean = -4, yaw = 0 },
			R = verre({ 0.36, 0.14, -1.08 }, { -0.25, 0.95, 0.15 }),
		},
		{
			t = 1.5,
			ease = DOUX,
			chest = { lean = -7 },
			head = { lean = -16 },
			R = verre({ 0.36, 0.42, -1.04 }, { -0.35, 0.7, 0.6 }),
		},
		{ t = 1.8, ease = DOUX, chest = { lean = -8 } },
		{
			t = 2.15,
			ease = DOUX,
			chest = { lean = 6 },
			head = { lean = 8 },
			R = verre({ 0.56, -0.85, -1.05 }, droit),
		},
		pose(assis, 2.6),
	}
end

-- AU FEU : accroupi, les mains tendues vers les flammes, qu'on frotte de temps en temps.
do
	local devant = {
		t = 0.7,
		ease = DOUX,
		hips = { y = -1.38, z = 0.3, lean = 10 },
		chest = { lean = 22, yaw = 0 },
		head = { lean = 2, yaw = 0 },
		R = { 0.4, -0.66, -1.28, f = { -0.1, 0.35, -0.95 }, p = { -0.1, -0.93, -0.35 } },
		L = { -0.4, -0.66, -1.28, f = { 0.1, 0.35, -0.95 }, p = { 0.1, -0.93, -0.35 } },
		feet = { R = { 0.58, 1.08, -14, 0.02, 48 }, L = { -0.55, -0.5, 10, 0, 0 } },
	}
	local function frotte(z: number): (any, any)
		return { 0.1, -0.7, -1.12 + z, f = { -0.3, 0.45, -0.85 }, p = { -1, -0.1, 0.3 } }, {
			-0.1,
			-0.7,
			-1.12 - z,
			f = { 0.3, 0.45, -0.85 },
			p = { 1, -0.1, 0.3 },
		}
	end
	local ra, la = frotte(0.12)
	local rb, lb = frotte(-0.12)
	gestes.repos_feu = {
		id = "repos_feu",
		duree = 6.4,
		boucle = 0.7,
		entier = true,
		objets = {},
		decor = { "braises" },
		keys = {
			{ t = 0 },
			devant,
			{ t = 2.2, chest = { lean = 25 }, head = { lean = 6, yaw = 6 } },
			{ t = 3.3, chest = { lean = 21 }, head = { lean = 0, yaw = -8 } },
			{ t = 3.8, ease = DOUX, head = { lean = 10, yaw = 0 }, R = ra, L = la },
			{ t = 4.1, R = rb, L = lb },
			{ t = 4.4, R = ra, L = la },
			{ t = 4.7, R = rb, L = lb },
			{ t = 5.4, R = devant.R, L = devant.L, chest = { lean = 24 } },
			pose(devant, 6.4),
		},
	}
end

-- DORMIR sur le dos, une main sur le ventre : la poitrine se lève à peine.
do
	local couche = {
		t = 1.7,
		ease = DOUX,
		hips = { y = -2.42, z = 0.1, lean = -84, yaw = 0 },
		chest = { lean = -2, yaw = 0, tilt = 0 },
		head = { lean = 10, yaw = 12, tilt = 0 },
		R = { 0.12, 0.42, -1.12, f = { -0.75, -0.1, -0.6 }, p = { 0, -1, 0.1 } },
		L = { -1.05, 0.02, -1.72, f = { -0.15, -0.05, -1 }, p = { 0.2, -1, 0 } },
		feet = { R = { 0.42, -2.02, -10, 0.1, -12 }, L = { -0.46, -2.02, 12, 0.1, -12 } },
	}
	gestes.dormir = {
		id = "dormir",
		duree = 6.5,
		boucle = 1.7,
		entier = true,
		objets = {},
		keys = {
			{ t = 0 },
			{
				t = 0.45,
				ease = CHUTE,
				hips = { y = -1.35, z = 0.5, lean = 6 },
				chest = { lean = 24 },
				head = { lean = -4 },
				R = { 0.95, -1.0, -0.5, f = { 0, -0.6, -0.8 }, p = { -0.4, -0.8, 0 } },
				L = { -0.95, -1.0, -0.5, f = { 0, -0.6, -0.8 }, p = { 0.4, -0.8, 0 } },
				feet = { R = { 0.5, -0.7, -10, 0, 0 }, L = { -0.5, -0.8, 10, 0, 0 } },
			},
			{
				t = 0.95,
				ease = SORTIE,
				hips = { y = -2.3, z = 0.45, lean = -24 },
				chest = { lean = 18 },
				head = { lean = 4 },
				R = { world = { 1.05, 0.5, 1.15 }, f = { 0.3, -0.5, 0.7 }, p = { 0, -1, 0 } },
				L = { world = { -1.05, 0.5, 1.15 }, f = { -0.3, -0.5, 0.7 }, p = { 0, -1, 0 } },
				feet = { R = { 0.5, -1.35, -8, 0, 0 }, L = { -0.5, -1.45, 8, 0, 0 } },
			},
			couche,
			{ t = 3.8, chest = { lean = -7 }, R = { 0.12, 0.5, -1.12 } },
			pose(couche, 6.5),
		},
	}
end

-- S'ÉTIRER : le geste du réveil et de l'attente.
gestes.etirer = {
	id = "etirer",
	duree = 2.6,
	impact = 1.05,
	objets = {},
	keys = {
		{ t = 0 },
		{
			t = 0.35,
			ease = SORTIE,
			hips = { y = -0.16 },
			chest = { lean = 14 },
			head = { lean = 14 },
			R = { 0.32, -0.95, -0.95, f = { -0.8, -0.2, -0.5 }, p = { -0.2, 0, 1 } },
			L = { -0.32, -0.95, -0.95, f = { 0.8, -0.2, -0.5 }, p = { 0.2, 0, 1 } },
		},
		{
			t = 1.05,
			ease = { "Cubic", "Out" },
			hips = { y = 0.04, z = -0.08 },
			chest = { lean = -15, tilt = 4 },
			head = { lean = -20 },
			R = { 0.55, 1.56, -0.28, f = { -0.35, 0.9, 0.1 }, p = { -0.2, 0.1, -1 } },
			L = { -0.55, 1.56, -0.28, f = { 0.35, 0.9, 0.1 }, p = { 0.2, 0.1, -1 } },
			feet = { R = { 0.5, 0.05, -8, 0.12, 18 }, L = { -0.5, -0.12, 8, 0.12, 18 } },
		},
		{
			t = 1.5,
			ease = DOUX,
			chest = { lean = -17, tilt = -5 },
			head = { lean = -18, yaw = -8 },
		},
		{
			t = 2.0,
			ease = DOUX,
			hips = { y = -0.1, z = 0 },
			chest = { lean = 6, tilt = 0 },
			head = { lean = 8, yaw = 0 },
			R = { 1.35, -0.9, -0.35, f = { 0.35, -0.8, -0.3 }, p = { -0.6, -0.5, 0.4 } },
			L = { -1.35, -0.9, -0.35, f = { -0.35, -0.8, -0.3 }, p = { 0.6, -0.5, 0.4 } },
			feet = { R = { 0.5, 0.05, -8, 0, 0 }, L = { -0.5, -0.12, 8, 0, 0 } },
		},
		repos(2.6),
	},
}

return gestes
