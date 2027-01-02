--!strict
-- Gestes du joueur qui manquaient hors du combat (drapeau `animMetiers`) : boire, manger debout, mélanger une potion,
-- saluer et parler à un habitant, encaisser une chute, ligne de pêche qui casse. Même format que les autres familles.
-- `impact` est l'instant du son : controllers/GestesMetiers le joue à ce moment-là, pas avant.

local Base = require("./Base")

local SORTIE, CHUTE, DOUX, RESSORT = Base.SORTIE, Base.CHUTE, Base.DOUX, Base.RESSORT
local manche, outil, pose, repos = Base.manche, Base.outil, Base.pose, Base.repos

local gestes: { [string]: Base.Geste } = {}

-- Fiole ou pain tenu par le flanc ; `d` : vers où regarde le goulot.
local function tenu(at: Base.Point, d: Base.Point): any
	return outil(1, at, { -0.55, 0, -0.85 }, d)
end

local APPUIS = { R = { 0.52, 0.16, -12, 0, 0 }, L = { -0.52, -0.22, 10, 0, 0 } }

-- BOIRE UNE POTION : la fiole sort de la ceinture, le pouce gauche fait sauter le bouchon, tête en arrière d'un trait.
gestes.boire_potion = {
	id = "boire_potion",
	duree = 1.55,
	impact = 0.46, -- première gorgée
	objets = { "fiole" },
	keys = {
		{ t = 0 },
		{
			t = 0.12,
			ease = SORTIE,
			hips = { y = -0.1, yaw = -4 },
			chest = { lean = 7, yaw = -8 },
			head = { lean = 12, yaw = -6 },
			R = { 0.92, -1.5, -0.35, f = { -0.1, -0.9, -0.3 }, p = { -0.8, 0, 0.5 } },
			feet = APPUIS,
		},
		{
			t = 0.3,
			ease = SORTIE,
			hips = { y = -0.12, yaw = 0 },
			chest = { lean = 8, yaw = 2 },
			head = { lean = 16, yaw = 0 },
			R = tenu({ 0.36, -0.5, -1.05 }, { -0.1, 0.98, 0.1 }),
			L = { -0.16, 0, -1.08, f = { 0.75, 0.1, -0.65 }, p = { 0.2, -0.95, 0.1 } },
		},
		{
			t = 0.46,
			ease = SORTIE,
			hips = { y = -0.06, z = 0.04 },
			chest = { lean = -6, yaw = 4 },
			head = { lean = -14 },
			R = tenu({ 0.36, 0.4, -1.04 }, { -0.35, 0.72, 0.58 }),
			L = { -0.75, -0.75, -0.85, f = { 0.2, -0.3, -0.9 }, p = { 0.8, -0.5, 0 } },
		},
		-- Le fond de la fiole monte : tout y passe.
		{
			t = 0.9,
			ease = DOUX,
			hips = { z = 0.08 },
			chest = { lean = -11 },
			head = { lean = -24 },
			R = tenu({ 0.38, 0.62, -0.98 }, { -0.35, 0.3, 0.88 }),
			L = { -0.95, -1.35, -0.4, f = { 0, -0.85, -0.45 }, p = { 1, 0, 0.1 } },
		},
		{
			t = 1.16,
			ease = CHUTE,
			hips = { y = -0.12, z = -0.02 },
			chest = { lean = 9, yaw = -4 },
			head = { lean = 10, yaw = -4 },
			R = tenu({ 0.72, -0.85, -0.95 }, { 0.1, 0.95, -0.2 }),
		},
		repos(1.55),
	},
}

-- MANGER DU PAIN : on mord, on arrache d'un coup de tête, on mâche, on remord.
gestes.manger_pain = {
	id = "manger_pain",
	duree = 2.0,
	impact = 0.42,
	autres = { 1.14 },
	objets = { "pain" },
	keys = {
		{ t = 0 },
		{
			t = 0.16,
			ease = SORTIE,
			chest = { lean = 7, yaw = -6 },
			head = { lean = 12 },
			R = tenu({ 0.66, -0.9, -0.9 }, { -0.5, 0.8, 0 }),
			feet = APPUIS,
		},
		{
			t = 0.42,
			ease = SORTIE,
			hips = { y = -0.08 },
			chest = { lean = 5, yaw = 4 },
			head = { lean = 9, yaw = 4 },
			R = tenu({ 0.36, 0.2, -1.1 }, { -0.75, 0.55, 0.35 }),
			L = { -0.3, -0.62, -1.02, f = { 0.5, 0.1, -0.85 }, p = { 0.2, 0.97, 0.1 } },
		},
		-- Le pain s'éloigne pendant que la tête tire de l'autre côté.
		{
			t = 0.58,
			ease = SORTIE,
			chest = { lean = 0, yaw = -6 },
			head = { lean = -6, yaw = -12, tilt = 6 },
			R = tenu({ 0.66, -0.16, -1.24 }, { -0.5, 0.8, 0.1 }),
		},
		{
			t = 0.9,
			ease = DOUX,
			chest = { lean = 4, yaw = -2 },
			head = { lean = 5, yaw = 10, tilt = 0 },
			R = tenu({ 0.66, -0.4, -1.16 }, { -0.5, 0.8, 0.1 }),
		},
		{
			t = 1.14,
			ease = SORTIE,
			chest = { lean = 6, yaw = 4 },
			head = { lean = 10, yaw = 4 },
			R = tenu({ 0.36, 0.18, -1.1 }, { -0.75, 0.55, 0.35 }),
		},
		{
			t = 1.32,
			ease = SORTIE,
			chest = { lean = 1, yaw = -6 },
			head = { lean = -4, yaw = -10, tilt = 5 },
			R = tenu({ 0.68, -0.25, -1.2 }, { -0.5, 0.8, 0.1 }),
		},
		{
			t = 1.6,
			ease = DOUX,
			chest = { lean = 5, yaw = -4 },
			head = { lean = 6, yaw = 0, tilt = 0 },
			R = tenu({ 0.85, -1.2, -0.7 }, { -0.1, 0.9, -0.3 }),
			L = { -0.9, -1.55, -0.4, f = { 0, -0.9, -0.4 }, p = { 1, 0, 0.1 } },
		},
		repos(2.0),
	},
}

-- MANGER UN PLAT debout : le bol sur la paume gauche, deux cuillerées, la tête vient au-dessus.
do
	local bol = { -0.3, -0.72, -1.08, f = { 0.5, 0, -0.85 }, p = { 0.05, 0.99, 0.1 } }
	local function cuillere(x: number, y: number, z: number, d: Base.Point): any
		return outil(1, { x, y, z }, { -0.5, -0.1, -0.85 }, d)
	end
	local function plonge(t: number): any
		return {
			t = t,
			ease = DOUX,
			hips = { y = -0.1 },
			chest = { lean = 10, yaw = 0 },
			head = { lean = 20, yaw = 4 },
			R = cuillere(0.36, 0.02, -1.22, { -0.8, -0.5, 0.05 }),
			L = bol,
		}
	end
	local function bouche(t: number): any
		return {
			t = t,
			ease = SORTIE,
			chest = { lean = 7, yaw = 2 },
			head = { lean = 8, yaw = 2 },
			R = cuillere(0.46, 0.34, -1.06, { -0.8, 0.1, 0.45 }),
		}
	end
	gestes.manger_plat = {
		id = "manger_plat",
		duree = 2.5,
		impact = 0.72,
		autres = { 1.52 },
		objets = { "bol_main", "couvert_debout" },
		keys = {
			{ t = 0 },
			{
				t = 0.22,
				ease = SORTIE,
				chest = { lean = 6 },
				head = { lean = 14 },
				R = cuillere(0.62, -0.4, -1.1, { -0.6, 0.2, -0.5 }),
				L = bol,
				feet = APPUIS,
			},
			plonge(0.44),
			bouche(0.72),
			{
				t = 1.0,
				ease = DOUX,
				head = { lean = 2, yaw = 14 },
				R = cuillere(0.56, 0.08, -1.16, { -0.75, -0.1, -0.1 }),
			},
			plonge(1.24),
			bouche(1.52),
			{
				t = 1.9,
				ease = DOUX,
				chest = { lean = 2 },
				head = { lean = -2, yaw = 0 },
				R = cuillere(0.7, -0.5, -1.05, { -0.6, 0.2, -0.5 }),
			},
			repos(2.5),
		},
	}
end

-- MÉLANGER UNE POTION : la fiole secouée à deux mains près de l'oreille, puis levée à la lumière.
do
	local function secoue(t: number, y: number, z: number, ease: { string }): any
		return {
			t = t,
			ease = ease,
			R = tenu({ 0.52, y, z }, { -0.2, 0.9, 0.35 }),
			L = { 0.02, y + 0.42, z + 0.08, f = { 0.8, 0.1, -0.55 }, p = { 0.25, -0.95, 0.1 } },
		}
	end
	local garde = secoue(0.26, 0.12, -1.0, SORTIE)
	garde.hips = { y = -0.14 }
	garde.chest = { lean = 6, yaw = -10 }
	garde.head = { lean = 8, yaw = -4, tilt = -6 }
	garde.feet = APPUIS
	gestes.melanger = {
		id = "melanger",
		duree = 2.1,
		impact = 0.38,
		autres = { 0.62, 0.86 },
		objets = { "fiole_melange" },
		keys = {
			{ t = 0 },
			garde,
			pose(secoue(0.38, -0.36, -1.18, CHUTE), 0.38, { hips = { y = -0.2 } }),
			pose(secoue(0.5, 0.12, -1.0, SORTIE), 0.5, { hips = { y = -0.12 } }),
			pose(secoue(0.62, -0.36, -1.18, CHUTE), 0.62, { hips = { y = -0.2 } }),
			pose(secoue(0.74, 0.12, -1.0, SORTIE), 0.74, { hips = { y = -0.12 } }),
			pose(secoue(0.86, -0.3, -1.16, CHUTE), 0.86, { hips = { y = -0.18 } }),
			-- Le mélange a pris : on le mire contre le ciel.
			{
				t = 1.24,
				ease = RESSORT,
				hips = { y = -0.04 },
				chest = { lean = -5, yaw = 8 },
				head = { lean = -16, yaw = -14, tilt = 0 },
				R = tenu({ 0.72, 1.02, -1.2 }, { -0.05, 1, 0.05 }),
				L = { -0.85, -1.15, -0.55, f = { 0.1, -0.7, -0.65 }, p = { 0.95, -0.2, 0 } },
			},
			{ t = 1.58, ease = DOUX, head = { lean = -18, yaw = -10, tilt = 5 } },
			repos(2.1),
		},
	}
end

-- MATIÈRES. Un atelier devant soi (plan de travail à 2,75 studs du sol).
-- RABOTER une planche : deux poussées longues, les jambes donnent la force, le rabot revient levé.
do
	local function rabot(t: number, z: number, y: number, ease: { string }, lean: number): any
		return {
			t = t,
			ease = ease,
			hips = { y = -0.3, z = (z + 1.3) * 0.45, lean = 4 },
			chest = { lean = lean },
			head = { lean = 16 },
			R = {
				world = { 0.3, y, z + 0.24 },
				f = { -0.25, -0.35, -0.9 },
				p = { -0.25, -0.9, 0.35 },
			},
			L = {
				world = { -0.16, y + 0.06, z - 0.3 },
				f = { 0.45, -0.4, -0.8 },
				p = { 0.1, -0.9, 0.4 },
			},
			feet = { R = { 0.56, 0.62, -18, 0, 0 }, L = { -0.52, -0.5, 8, 0, 0 } },
		}
	end
	gestes.raboter = {
		id = "raboter",
		duree = 2.0,
		impact = 0.34,
		autres = { 1.0 },
		objets = { "rabot" },
		decor = { "plan" },
		keys = {
			{ t = 0 },
			rabot(0.3, -1.05, 3.22, SORTIE, 12),
			rabot(0.66, -1.72, 3.22, CHUTE, 30),
			rabot(0.96, -1.05, 3.5, DOUX, 12),
			rabot(1.06, -1.05, 3.22, DOUX, 14),
			rabot(1.42, -1.72, 3.22, CHUTE, 30),
			{
				t = 1.7,
				ease = SORTIE,
				hips = { y = -0.12, z = -0.04, lean = 2 },
				chest = { lean = 10 },
				head = { lean = 8 },
				R = { 0.85, -1.35, -0.75, f = { 0, -0.6, -0.8 }, p = { -0.8, -0.5, 0.35 } },
				L = { -0.85, -1.35, -0.75, f = { 0, -0.6, -0.8 }, p = { 0.8, -0.5, 0.35 } },
			},
			repos(2.0),
		},
	}
end

-- COULER un lingot : le creuset porté à bout de bras, versé lentement, le visage détourné de la chaleur.
do
	local function creuset(y: number, z: number, verse: number): (any, any)
		return { 0.5, y, z, f = { -0.35, -verse, -0.95 }, p = { -0.95, 0.1, 0.3 } }, {
			-0.5,
			y,
			z,
			f = { 0.35, -verse, -0.95 },
			p = { 0.95, 0.1, 0.3 },
		}
	end
	local r1, l1 = creuset(-0.85, -0.9, -0.1)
	local r2, l2 = creuset(-0.35, -1.25, 0)
	local r3, l3 = creuset(-0.28, -1.3, 0.75)
	local r4, l4 = creuset(-0.6, -1.15, -0.1)
	gestes.couler = {
		id = "couler",
		duree = 2.3,
		impact = 0.95,
		objets = { "creuset" },
		decor = { "plan" },
		keys = {
			{ t = 0 },
			{
				t = 0.25,
				ease = SORTIE,
				hips = { y = -0.3, lean = 4 },
				chest = { lean = 14 },
				head = { lean = 16 },
				R = r1,
				L = l1,
				feet = APPUIS,
			},
			{
				t = 0.6,
				ease = DOUX,
				hips = { y = -0.12, z = 0.1, lean = 0 },
				chest = { lean = -4 },
				head = { lean = 10 },
				R = r2,
				L = l2,
			},
			{
				t = 0.95,
				ease = DOUX,
				chest = { lean = 4, yaw = -4 },
				head = { lean = 12, yaw = 16, tilt = -5 },
				R = r3,
				L = l3,
			},
			{ t = 1.5, ease = DOUX, chest = { lean = 7 }, head = { lean = 16, yaw = 12 } },
			{
				t = 1.8,
				ease = SORTIE,
				hips = { y = -0.16 },
				chest = { lean = 4, yaw = 0 },
				head = { lean = 8, yaw = 0, tilt = 0 },
				R = r4,
				L = l4,
			},
			repos(2.3),
		},
	}
end

-- TISSER : la navette passe d'une main à l'autre, deux fois, puis les deux mains tassent vers soi.
do
	local function fil(t: number, d: number, g: number, ease: { string }, yaw: number): any
		return {
			t = t,
			ease = ease,
			hips = { y = -0.1, x = yaw * 0.006 },
			chest = { lean = 12, yaw = yaw },
			head = { lean = 16, yaw = -yaw * 1.4 },
			R = { d, -0.62, -1.2, f = { -0.75, 0, -0.65 }, p = { -0.3, -0.85, 0.4 } },
			L = { g, -0.62, -1.2, f = { 0.75, 0, -0.65 }, p = { 0.3, -0.85, 0.4 } },
			feet = APPUIS,
		}
	end
	gestes.tisser = {
		id = "tisser",
		duree = 2.0,
		impact = 0.46,
		autres = { 0.82, 1.36 },
		objets = { "navette" },
		keys = {
			{ t = 0 },
			fil(0.24, 1.25, -0.3, SORTIE, -10),
			fil(0.46, 0.14, -0.14, CHUTE, 0),
			fil(0.62, 0.3, -1.25, SORTIE, 10),
			fil(0.82, 0.14, -0.14, CHUTE, 0),
			{
				t = 1.1,
				ease = SORTIE,
				chest = { lean = 18, yaw = 0 },
				R = { 0.5, -0.25, -1.45, f = { 0, 0.55, -0.85 }, p = { 0, -0.85, -0.55 } },
				L = { -0.5, -0.25, -1.45, f = { 0, 0.55, -0.85 }, p = { 0, -0.85, -0.55 } },
			},
			{
				t = 1.36,
				ease = CHUTE,
				hips = { z = 0.1 },
				chest = { lean = 3 },
				R = { 0.5, -0.75, -0.92, f = { 0, 0.25, -0.95 }, p = { 0, -0.95, -0.25 } },
				L = { -0.5, -0.75, -0.92, f = { 0, 0.25, -0.95 }, p = { 0, -0.95, -0.25 } },
			},
			repos(2.0),
		},
	}
end

-- TANNER : on tend la peau sur le chevalet et on racle vers le bas, de tout son poids.
do
	local function racle(t: number, y: number, z: number, lean: number, ease: { string }): any
		return {
			t = t,
			ease = ease,
			hips = { y = -0.16 - lean * 0.006, lean = 4, z = 0.08 },
			chest = { lean = lean },
			head = { lean = 12 },
			R = { world = { 0.55, y, z }, f = { 0, -0.55, -0.85 }, p = { 0, -0.85, 0.55 } },
			L = { world = { -0.55, y, z }, f = { 0, -0.55, -0.85 }, p = { 0, -0.85, 0.55 } },
			feet = { R = { 0.56, 0.5, -16, 0, 0 }, L = { -0.52, -0.4, 8, 0, 0 } },
		}
	end
	gestes.tanner = {
		id = "tanner",
		duree = 1.9,
		impact = 0.42,
		autres = { 1.0 },
		objets = { "racloir" },
		keys = {
			{ t = 0 },
			racle(0.3, 3.75, -1.3, 10, SORTIE),
			racle(0.62, 2.35, -1.62, 32, CHUTE),
			racle(0.9, 3.7, -1.25, 10, DOUX),
			racle(1.22, 2.35, -1.62, 32, CHUTE),
			repos(1.9),
		},
	}
end

-- PARLER : trois temps. On salue, on écoute appuyé sur une jambe, on répond d'une main ouverte.
do
	local ecoute = {
		t = 0,
		ease = DOUX,
		hips = { y = -0.1, yaw = 6, x = 0.1, z = 0, roll = -3, lean = 0 },
		chest = { lean = 3, yaw = -6, tilt = 3 },
		head = { lean = 4, yaw = 0, tilt = -4 },
		R = { 0.95, -1.9, -0.2, f = { 0.02, -1, -0.16 }, p = { -1, 0, 0.1 } },
		-- Le poing gauche sur la hanche, coude au large.
		L = { -0.92, -1.3, -0.3, f = { 0.7, -0.62, 0.25 }, p = { 0.45, 0.1, 0.9 } },
		feet = { R = { 0.5, 0.06, -12, 0, 0 }, L = { -0.58, -0.3, 22, 0, 0 } },
	}
	gestes.saluer_pnj = {
		id = "saluer_pnj",
		duree = 1.3,
		impact = 0.42,
		vers = "ecouter",
		objets = {},
		keys = {
			{ t = 0 },
			{
				t = 0.16,
				ease = SORTIE,
				hips = { y = -0.1 },
				chest = { lean = 5, yaw = -6 },
				head = { lean = 4 },
				R = { 1.0, -1.35, -0.55, f = { 0.05, -0.6, -0.8 }, p = { -0.9, -0.3, 0.1 } },
			},
			{
				t = 0.42,
				ease = RESSORT,
				hips = { y = -0.02 },
				chest = { lean = -3, yaw = 8, tilt = 3 },
				head = { lean = -6, yaw = -6, tilt = -5 },
				R = { 1.42, 0.38, -0.85, f = { 0.25, 0.95, -0.1 }, p = { -0.1, 0.1, -1 } },
			},
			-- Le menton descend pendant que la main retombe : bonjour.
			{
				t = 0.78,
				ease = DOUX,
				hips = { y = -0.08 },
				chest = { lean = 11, yaw = 2, tilt = 0 },
				head = { lean = 20, yaw = 0, tilt = 0 },
				R = { 1.02, -0.55, -1.0, f = { 0.1, 0.2, -0.95 }, p = { -0.5, 0.2, -0.8 } },
				feet = ecoute.feet,
			},
			pose(ecoute, 1.3),
		},
	}
	gestes.ecouter = {
		id = "ecouter",
		duree = 5.2,
		boucle = 0,
		objets = {},
		keys = {
			ecoute,
			{ t = 1.1, chest = { lean = 5, yaw = -5 }, head = { lean = 7, yaw = 4, tilt = 2 } },
			-- Il acquiesce, deux fois, la seconde plus petite.
			{ t = 1.42, ease = SORTIE, head = { lean = 19 } },
			{ t = 1.68, ease = DOUX, head = { lean = 5 } },
			{ t = 1.92, ease = SORTIE, head = { lean = 13 } },
			{ t = 2.3, ease = DOUX, head = { lean = 4 }, chest = { lean = 4, yaw = -3 } },
			{
				t = 3.7,
				hips = { y = -0.12, yaw = 3, x = 0.04, roll = -1 },
				chest = { lean = 2, yaw = -1, tilt = 1 },
				head = { lean = 3, yaw = -6, tilt = 5 },
				R = { 0.95, -1.84, -0.32, f = { 0, -0.97, -0.25 }, p = { -1, 0, 0.1 } },
			},
			pose(ecoute, 5.2),
		},
	}
	gestes.repondre = {
		id = "repondre",
		duree = 1.5,
		impact = 0.36,
		depuis = "ecouter",
		vers = "ecouter",
		objets = {},
		keys = {
			ecoute,
			{
				t = 0.14,
				ease = SORTIE,
				chest = { lean = 6, yaw = -10 },
				head = { lean = 8, yaw = 4, tilt = 0 },
				R = { 0.85, -1.25, -0.7, f = { -0.2, -0.4, -0.9 }, p = { -0.7, 0.6, 0.2 } },
			},
			{
				t = 0.36,
				ease = RESSORT,
				hips = { y = -0.08, z = -0.06 },
				chest = { lean = 9, yaw = 6, tilt = 0 },
				head = { lean = -2, yaw = -4, tilt = 4 },
				R = { 0.92, -0.62, -1.42, f = { 0.25, 0.1, -0.95 }, p = { -0.15, 0.98, 0.1 } },
			},
			{
				t = 0.66,
				ease = DOUX,
				chest = { lean = 6, yaw = 10 },
				head = { lean = 4, yaw = -2, tilt = -3 },
				R = { 1.3, -0.66, -1.22, f = { 0.55, 0.05, -0.85 }, p = { -0.1, 0.98, 0.05 } },
			},
			{
				t = 0.95,
				ease = DOUX,
				head = { lean = 9, tilt = 0 },
				R = { 1.1, -0.95, -1.1, f = { 0.3, -0.2, -0.95 }, p = { -0.5, 0.8, 0 } },
			},
			pose(ecoute, 1.5),
		},
	}
end

-- ENCAISSER UNE CHUTE. Haute : les genoux boivent le choc. Très haute : un genou et une main à terre, puis on se relève.
gestes.reception = {
	id = "reception",
	duree = 0.7,
	impact = 0.1,
	objets = {},
	keys = {
		{ t = 0 },
		{
			t = 0.1,
			ease = SORTIE,
			hips = { y = -0.95, z = 0.22, lean = 10 },
			chest = { lean = 24 },
			head = { lean = -12 },
			R = { 1.25, -1.05, 0.25, f = { 0.5, -0.75, 0.3 }, p = { -0.7, -0.6, 0 } },
			L = { -1.25, -1.05, 0.25, f = { -0.5, -0.75, 0.3 }, p = { 0.7, -0.6, 0 } },
			feet = { R = { 0.66, 0.1, -20, 0.03, 14 }, L = { -0.66, -0.24, 18, 0, 0 } },
		},
		{ t = 0.2, ease = SORTIE, hips = { y = -1.06 }, chest = { lean = 28 } },
		{
			t = 0.46,
			ease = DOUX,
			hips = { y = -0.14, z = 0.02, lean = 0 },
			chest = { lean = 7 },
			head = { lean = 2 },
			R = { 1.05, -1.65, -0.2, f = { 0.15, -0.95, -0.15 }, p = { -1, 0, 0.1 } },
			L = { -1.05, -1.65, -0.2, f = { -0.15, -0.95, -0.15 }, p = { 1, 0, 0.1 } },
			feet = { R = { 0.56, 0.08, -12, 0, 0 }, L = { -0.56, -0.16, 12, 0, 0 } },
		},
		repos(0.7),
	},
}

do
	local terre = {
		t = 0.11,
		ease = SORTIE,
		hips = { y = -1.4, z = 0.16, lean = 16 },
		chest = { lean = 40, yaw = 10 },
		head = { lean = 12, yaw = -4 },
		R = { world = { 0.46, 0.5, -1.32 }, f = { -0.1, -0.8, -0.6 }, p = { -0.25, -0.55, 0.8 } },
		L = { -1.35, -0.55, 0.35, f = { -0.7, -0.45, 0.45 }, p = { 0.3, -0.85, 0.3 } },
		feet = { R = { 0.58, 1.0, -14, 0.02, 48 }, L = { -0.56, -0.66, 12, 0, 0 } },
	}
	gestes.relever_chute = {
		id = "relever_chute",
		duree = 2.0,
		impact = 0.11,
		objets = {},
		keys = {
			{ t = 0 },
			terre,
			pose(terre, 0.24, {
				ease = SORTIE,
				hips = { y = -1.5, z = 0.16, lean = 18 },
				chest = { lean = 44, yaw = 10 },
				head = { lean = 24, yaw = -4 },
			}),
			-- Un souffle, puis les yeux remontent avant le corps.
			{
				t = 0.72,
				ease = DOUX,
				hips = { y = -1.42 },
				chest = { lean = 36, yaw = 6 },
				head = { lean = -18, yaw = 0 },
				R = { world = { 0.46, 0.66, -1.3 } },
				L = {
					world = { -0.62, 1.95, -1.4 },
					f = { 0.15, -0.45, -0.9 },
					p = { 0.25, -0.9, 0.3 },
				},
			},
			-- La main gauche pousse sur le genou.
			{
				t = 1.12,
				ease = DOUX,
				hips = { y = -0.72, z = 0.12, lean = 10 },
				chest = { lean = 28, yaw = 4 },
				head = { lean = -8 },
				R = { 0.95, -1.35, -0.6, f = { 0, -0.85, -0.45 }, p = { -0.9, 0, 0.35 } },
				L = {
					world = { -0.6, 2.1, -1.12 },
					f = { 0.1, -0.55, -0.8 },
					p = { 0.2, -0.85, 0.4 },
				},
				feet = { R = { 0.54, 0.45, -12, 0.02, 24 }, L = { -0.54, -0.5, 10, 0, 0 } },
			},
			-- Debout, une épaule roulée pour chasser la douleur.
			{
				t = 1.5,
				ease = DOUX,
				hips = { y = -0.06, z = 0, lean = 0 },
				chest = { lean = 2, yaw = -8, tilt = -5 },
				head = { lean = 6, yaw = 8, tilt = 6 },
				R = { 1.02, -1.6, -0.1, f = { 0.1, -0.98, 0 }, p = { -1, 0, 0.1 } },
				L = { -0.98, -1.6, -0.35, f = { 0, -0.9, -0.35 }, p = { 1, 0, 0.1 } },
				feet = { R = { 0.5, 0.05, -8, 0, 0 }, L = { -0.5, -0.12, 8, 0, 0 } },
			},
			repos(2.0),
		},
	}
end

-- LA LIGNE CASSE : plus rien ne retient le pêcheur, il part en arrière, se rattrape, et regarde sa canne.
do
	local r0, l0 = manche(
		{ 0.36, -0.1, -1.1 },
		{ -0.04, -0.78, -0.78 },
		false,
		{ -0.3, 0.1, -0.95 }
	)
	local r1, l1 = manche(
		{ 0.5, 0.62, -0.66 },
		{ 0.06, -0.1, -0.8 },
		false,
		{ -0.2, 0.6, -0.8 },
		{ 0.3, 0.3, -0.9 }
	)
	local r2, l2 = manche({ 0.36, -0.72, -1.3 }, { -0.04, -1.08, -0.74 })
	gestes.pecher_casse = {
		id = "pecher_casse",
		duree = 1.9,
		impact = 0.14,
		depuis = "pecher_ferrer",
		objets = { "canne_lachee" },
		keys = {
			{
				t = 0,
				hips = { y = -0.32, yaw = 0, z = 0.16 },
				chest = { lean = -6, yaw = -4, tilt = 0 },
				head = { lean = 8, yaw = 2 },
				R = r0,
				L = l0,
				feet = { R = { 0.66, 0.55, -24, 0, 0 }, L = { -0.55, -0.72, 6, 0, 0 } },
			},
			{
				t = 0.22,
				ease = SORTIE,
				hips = { y = -0.3, z = 0.56, lean = -8 },
				chest = { lean = -16, yaw = -12, tilt = -4 },
				head = { lean = 14, yaw = 8 },
				R = r1,
				L = l1,
				feet = { R = { 0.72, 1.3, -24, 0, 0 }, L = { -0.55, -0.55, 6, 0.1, -14 } },
			},
			{
				t = 0.55,
				ease = DOUX,
				hips = { y = -0.4, z = 0.42, lean = 2 },
				chest = { lean = 12, yaw = -2, tilt = 0 },
				head = { lean = 2, yaw = 0 },
				R = r2,
				L = l2,
				feet = { R = { 0.66, 0.9, -20, 0, 0 }, L = { -0.55, -0.4, 6, 0, 0 } },
			},
			-- Les épaules tombent.
			{
				t = 1.0,
				ease = DOUX,
				hips = { y = -0.12, z = 0.12, lean = 0 },
				chest = { lean = 13 },
				head = { lean = 24, yaw = -6 },
				feet = { R = { 0.55, 0.3, -12, 0, 0 }, L = { -0.52, -0.25, 8, 0, 0 } },
			},
			{ t = 1.32, ease = DOUX, head = { yaw = 10 } },
			repos(1.9),
		},
	}
end

return gestes
