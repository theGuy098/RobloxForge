--!strict
-- Les habitants au travail. Les familles de logic/npc/Gestures (marteau, écriture, pétrissage, canne, présentation)
-- restent celles des corps vus de loin ; celles-ci demandent les deux mains, un outil ou les jambes.
-- Toutes sont des boucles calmes : un village où tout le monde s'agite fatigue l'oeil.

local Base = require("./Base")

local SORTIE, CHUTE, DOUX = Base.SORTIE, Base.CHUTE, Base.DOUX
local manche, outil, pose = Base.manche, Base.outil, Base.pose

local gestes: { [string]: Base.Geste } = {}

-- BALAYER : le balai pend entre les mains, trois traits puis un regard.
do
	-- La main droite tient bas, la gauche haut : la tête de l'outil est au sol.
	local function balai(x: number): (any, any)
		return manche(
			{ 0.35 + x * 0.4, 3.08, -1.55 },
			{ -0.1 - x * 0.12, 3.95, -1.25 },
			true,
			{ -0.4, -0.35, -0.8 },
			{ 0.55, 0.2, -0.8 },
			true
		)
	end
	local r1, l1 = balai(0.9)
	local r2, l2 = balai(-0.7)
	local debut = {
		t = 0.5,
		ease = DOUX,
		hips = { y = -0.14, yaw = -6 },
		chest = { lean = 21, yaw = -14 },
		head = { lean = 18, yaw = 8 },
		R = r1,
		L = l1,
		feet = { R = { 0.6, 0.3, -18, 0, 0 }, L = { -0.52, -0.42, 8, 0, 0 } },
	}
	local fin = {
		t = 0.95,
		ease = { "Quad", "InOut" },
		hips = { y = -0.18, yaw = 6 },
		chest = { lean = 24, yaw = 12 },
		head = { lean = 18, yaw = -4 },
		R = r2,
		L = l2,
	}
	gestes.balayer = {
		id = "balayer",
		duree = 4.6,
		boucle = 0.5,
		objets = { "balai" },
		keys = {
			{ t = 0 },
			debut,
			fin,
			pose(debut, 1.55, { ease = DOUX }),
			pose(fin, 2.0),
			pose(debut, 2.6, { ease = DOUX }),
			pose(fin, 3.05),
			{
				t = 3.7,
				ease = DOUX,
				hips = { y = -0.06 },
				chest = { lean = 20, yaw = 0 },
				head = { lean = 0, yaw = 20 },
			},
			pose(debut, 4.6),
		},
	}
end

-- BÊCHER : le pied enfonce, le dos lève, la terre bascule à gauche.
do
	-- La gauche coiffe la poignée en T, paume dessus ; la droite glisse sur le manche.
	local function beche(
		rx: number,
		ry: number,
		rz: number,
		lx: number,
		ly: number,
		lz: number
	): (any, any)
		local droite = manche({ rx, ry, rz }, { lx, ly, lz }, true, { -0.5, -0.1, -0.85 })
		return droite,
			{ world = { lx, ly, lz }, f = { 0.45, -0.25, -0.85 }, p = { 0.1, -0.95, 0.25 } }
	end
	local r1, l1 = beche(0.44, 2.98, -1.6, 0.06, 3.8, -1.35)
	local r2, l2 = beche(0.44, 2.5, -1.7, 0.06, 3.3, -1.45)
	local r3, l3 = beche(0.3, 2.6, -1.85, -0.05, 2.9, -1.1)
	local r5, l5 = beche(0.42, 2.95, -1.7, 0, 3.55, -1.15)
	local r4, l4 = beche(-0.1, 3.1, -1.7, 0.1, 3.3, -0.95)
	local debut = {
		t = 0.5,
		ease = SORTIE,
		hips = { y = -0.12 },
		chest = { lean = 20, yaw = 0 },
		head = { lean = 14, yaw = 0 },
		R = r1,
		L = l1,
		feet = { R = { 0.42, -0.85, -8, 0.5, 0 }, L = { -0.55, 0.12, 10, 0, 0 } },
	}
	gestes.becher = {
		id = "becher",
		duree = 3.2,
		boucle = 0.5,
		impact = 0.35,
		objets = { "beche" },
		keys = {
			{ t = 0 },
			debut,
			{
				t = 0.85,
				ease = CHUTE,
				hips = { y = -0.36, z = -0.12 },
				chest = { lean = 28 },
				R = r2,
				L = l2,
				feet = { R = { 0.42, -0.85, -8, 0.08, 0 } },
			},
			{ t = 1.1, ease = DOUX, chest = { lean = 26 } },
			{
				t = 1.6,
				ease = DOUX,
				hips = { y = -0.42, z = 0.12 },
				chest = { lean = 26, yaw = 0 },
				head = { lean = 10 },
				R = r3,
				L = l3,
				feet = { R = { 0.6, -0.35, -12, 0, 0 } },
			},
			{
				t = 2.05,
				ease = SORTIE,
				hips = { y = -0.2, yaw = 12, z = 0 },
				chest = { lean = 14, yaw = 24 },
				head = { lean = 12, yaw = 10 },
				R = r4,
				L = l4,
			},
			{ t = 2.4, ease = DOUX, chest = { yaw = 20 } },
			{
				t = 2.8,
				ease = DOUX,
				hips = { y = -0.16, yaw = 4 },
				chest = { lean = 18, yaw = 8 },
				R = r5,
				L = l5,
			},
			pose(debut, 3.2, { hips = { y = -0.12, yaw = 0, z = 0 }, ease = DOUX }),
		},
	}
end

-- SEMER : une poignée prise au tablier, jetée en éventail.
do
	local tablier = { -0.38, -1.12, -0.78, f = { 0.6, -0.1, -0.8 }, p = { 0.2, 0.95, 0.1 } }
	local debut = {
		t = 0.45,
		ease = DOUX,
		hips = { y = -0.08, yaw = 0 },
		chest = { lean = 6, yaw = 12 },
		head = { lean = 14, yaw = 0 },
		R = { -0.06, -0.98, -0.95, f = { -0.5, -0.65, -0.55 }, p = { -0.4, -0.5, 0.75 } },
		L = tablier,
	}
	gestes.semer = {
		id = "semer",
		duree = 2.45,
		boucle = 0.45,
		impact = 0.72,
		objets = { "besace" },
		keys = {
			{ t = 0 },
			debut,
			{
				t = 0.8,
				ease = SORTIE,
				chest = { yaw = 18 },
				R = { -0.12, -0.7, -1.05, f = { -0.6, -0.1, -0.8 } },
			},
			{
				t = 1.22,
				ease = { "Quad", "InOut" },
				hips = { y = -0.12, yaw = -6 },
				chest = { lean = 8, yaw = -20 },
				head = { lean = 6, yaw = -10 },
				R = { 1.5, -0.42, -0.85, f = { 0.75, 0.05, -0.65 }, p = { -0.2, 0.85, -0.4 } },
			},
			{ t = 1.5, ease = SORTIE, chest = { yaw = -24 }, R = { 1.58, -0.52, -0.6 } },
			pose(debut, 2.45),
		},
	}
end

-- LAVER : à genoux au lavoir, le linge va et vient, puis on l'essore.
do
	local function linge(z: number, y: number): (any, any)
		return { world = { 0.3, y, z }, f = { -0.25, -0.55, -0.8 }, p = { -0.2, -0.85, 0.5 } }, {
			world = { -0.3, y, z },
			f = { 0.25, -0.55, -0.8 },
			p = { 0.2, -0.85, 0.5 },
		}
	end
	local r1, l1 = linge(-1.35, 1.5)
	local r2, l2 = linge(-2.05, 1.25)
	local debut = {
		t = 0.6,
		ease = DOUX,
		hips = { y = -1.36, z = 0.3, lean = 10 },
		chest = { lean = 28, yaw = 0 },
		head = { lean = 4 },
		R = r1,
		L = l1,
		feet = { R = { 0.5, 1.12, -8, 0.02, 48 }, L = { -0.5, 1.12, 8, 0.02, 48 } },
	}
	local loin = {
		t = 0.95,
		ease = { "Quad", "InOut" },
		hips = { z = 0.12, lean = 18, y = -1.38 },
		chest = { lean = 40 },
		head = { lean = -8 },
		R = r2,
		L = l2,
	}
	gestes.laver = {
		id = "laver",
		duree = 4.4,
		boucle = 0.6,
		objets = { "linge" },
		decor = { "lavoir" },
		keys = {
			{ t = 0 },
			debut,
			loin,
			pose(debut, 1.4),
			pose(loin, 1.75),
			pose(debut, 2.2),
			-- Essorer : les poings tournent l'un contre l'autre.
			{
				t = 2.8,
				ease = DOUX,
				chest = { lean = 16 },
				head = { lean = 14 },
				R = {
					world = { 0.36, 2.6, -1.45 },
					f = { -0.35, 0, -0.95 },
					p = { -0.1, -0.97, 0 },
				},
				L = { world = { -0.36, 2.6, -1.45 }, f = { 0.35, 0, -0.95 }, p = { 0.1, -0.97, 0 } },
			},
			{
				t = 3.4,
				ease = DOUX,
				chest = { lean = 19, tilt = 4 },
				R = {
					world = { 0.36, 2.66, -1.45 },
					f = { -0.35, 0.45, -0.8 },
					p = { -0.1, -0.85, -0.45 },
				},
				L = {
					world = { -0.36, 2.54, -1.45 },
					f = { 0.35, -0.65, -0.7 },
					p = { 0.1, -0.7, 0.7 },
				},
			},
			pose(debut, 4.4, { chest = { lean = 28, yaw = 0, tilt = 0 } }),
		},
	}
end

-- SCIER : un genou sur la planche, le bras tire long, pousse court.
do
	local function scie(z: number, y: number): any
		return outil(1, { 0.42, y, z }, { -0.1, -0.35, -0.95 }, { 0, 0.93, -0.35 }, true)
	end
	local debut = {
		t = 0.55,
		ease = DOUX,
		hips = { y = -0.3, lean = 6 },
		chest = { lean = 26, yaw = -10 },
		head = { lean = 14, yaw = 8 },
		R = scie(-0.85, 3.05),
		L = { world = { -0.42, 2.45, -1.55 }, f = { 0.2, -0.7, -0.7 }, p = { 0.1, -0.7, 0.7 } },
		feet = { R = { 0.62, 0.6, -22, 0, 0 }, L = { -0.5, -0.5, 6, 0, 0 } },
	}
	local pousse = {
		t = 0.9,
		ease = { "Quad", "InOut" },
		chest = { lean = 32, yaw = 6 },
		head = { lean = 12, yaw = -4 },
		R = scie(-1.6, 2.72),
	}
	gestes.scier = {
		id = "scier",
		duree = 3.6,
		boucle = 0.55,
		impact = 0.35,
		autres = { 1.2, 2.05 },
		objets = { "scie" },
		decor = { "treteau" },
		keys = {
			{ t = 0 },
			debut,
			pousse,
			pose(debut, 1.4, { ease = DOUX }),
			pose(pousse, 1.75),
			pose(debut, 2.25, { ease = DOUX }),
			pose(pousse, 2.6),
			-- On souffle sur la sciure.
			{
				t = 3.05,
				ease = DOUX,
				chest = { lean = 34, yaw = -2 },
				head = { lean = 20 },
				R = scie(-1.0, 3.1),
			},
			pose(debut, 3.6),
		},
	}
end

-- COUDRE, assis : l'aiguille pique, le fil se tire loin sur le côté.
do
	local debut = {
		t = 0.8,
		ease = DOUX,
		hips = { y = -1.18, z = 0.62, lean = 0 },
		chest = { lean = 13, yaw = 0 },
		head = { lean = 24, yaw = 0 },
		L = { -0.24, -0.82, -1.06, f = { 0.55, 0.1, -0.8 }, p = { 0.3, 0.85, 0.4 } },
		R = { 0.16, -0.7, -1.12, f = { -0.6, -0.25, -0.75 }, p = { -0.3, -0.8, 0.5 } },
		feet = { R = { 0.5, -0.62, -6, 0, 0 }, L = { -0.5, -0.72, 6, 0, 0 } },
	}
	gestes.coudre = {
		id = "coudre",
		duree = 3.4,
		boucle = 0.8,
		entier = true,
		assise = true,
		objets = { "etoffe" },
		decor = { "banc" },
		keys = {
			{ t = 0 },
			debut,
			{ t = 1.05, ease = CHUTE, R = { 0.06, -0.78, -1.1 } },
			{
				t = 1.7,
				ease = SORTIE,
				chest = { lean = 10, yaw = -6 },
				head = { yaw = -8 },
				R = { 0.85, -0.12, -1.0, f = { -0.15, 0.4, -0.9 }, p = { -0.8, -0.2, 0.4 } },
			},
			{ t = 2.0, R = { 0.88, -0.1, -0.98 } },
			{
				t = 2.7,
				ease = DOUX,
				R = { 0.3, -0.58, -1.12, f = { -0.6, -0.25, -0.75 }, p = { -0.3, -0.8, 0.5 } },
			},
			pose(debut, 3.4),
		},
	}
end

-- PUISER : tirer la corde du puits, une main après l'autre, et tout le dos avec.
do
	local function mains(rh: number, lh: number): (any, any)
		return { world = { 0.1, rh, -1.48 }, f = { -0.35, 0.35, -0.85 }, p = { -0.95, 0, 0.3 } }, {
			world = { -0.08, lh, -1.44 },
			f = { 0.35, 0.35, -0.85 },
			p = { 0.95, 0, 0.3 },
		}
	end
	local r1, l1 = mains(4.6, 3.7)
	local r2, l2 = mains(3.62, 4.55)
	local debut = {
		t = 0.5,
		ease = SORTIE,
		hips = { y = -0.12, z = 0 },
		chest = { lean = 4, yaw = 10 },
		head = { lean = 4, yaw = -8 },
		R = r1,
		L = l1,
		feet = { R = { 0.6, 0.42, -18, 0, 0 }, L = { -0.52, -0.42, 8, 0, 0 } },
	}
	gestes.puiser = {
		id = "puiser",
		duree = 2.3,
		boucle = 0.5,
		impact = 0.45,
		autres = { 1.35 },
		objets = {},
		decor = { "puits" },
		keys = {
			{ t = 0 },
			debut,
			-- La droite tire, la gauche monte chercher plus haut.
			{
				t = 0.95,
				ease = { "Quad", "InOut" },
				hips = { y = -0.32, z = 0.14 },
				chest = { lean = 14, yaw = -10 },
				R = r2,
				L = l2,
			},
			{
				t = 1.4,
				ease = DOUX,
				hips = { y = -0.12, z = 0 },
				chest = { lean = 4, yaw = -12 },
				head = { yaw = 8 },
			},
			{
				t = 1.85,
				ease = { "Quad", "InOut" },
				hips = { y = -0.32, z = 0.14 },
				chest = { lean = 14, yaw = 8 },
				R = r1,
				L = l1,
			},
			pose(debut, 2.3, { ease = DOUX }),
		},
	}
end

-- TRAIRE, sur un tabouret bas : une main, l'autre, sans jamais s'arrêter.
do
	local function main(cote: number, y: number): any
		return {
			world = { 0.24 * cote, y, -1.5 },
			f = { -0.35 * cote, -0.1, -0.9 },
			p = { -0.95 * cote, 0, 0.35 },
		}
	end
	local debut = {
		t = 0.7,
		ease = DOUX,
		hips = { y = -1.5, z = 0.5, lean = 6 },
		chest = { lean = 24, yaw = 0 },
		head = { lean = 4, yaw = 24 },
		R = main(1, 2.2),
		L = main(-1, 1.85),
		feet = { R = { 0.72, -0.62, -22, 0, 0 }, L = { -0.72, -0.62, 22, 0, 0 } },
	}
	gestes.traire = {
		id = "traire",
		duree = 1.7,
		boucle = 0.7,
		impact = 0.45,
		autres = { 0.95 },
		entier = true,
		objets = { "seau_bas" },
		decor = { "tabouret" },
		keys = {
			{ t = 0 },
			debut,
			{ t = 1.2, chest = { lean = 25, yaw = 3 }, R = main(1, 1.85), L = main(-1, 2.2) },
			pose(debut, 1.7),
		},
	}
end

-- SERVIR : le plateau à plat sur la main gauche, un signe de tête, la droite pose la chope.
do
	local plateau = { -0.76, -0.62, -1.0, f = { 0.15, 0.1, -1 }, p = { 0.05, 1, 0.1 } }
	local debut = {
		t = 0.5,
		ease = SORTIE,
		hips = { y = -0.06, x = 0, roll = 0 },
		chest = { lean = 0, yaw = 4, tilt = 0 },
		head = { lean = 2, yaw = 0, tilt = 0 },
		L = plateau,
		R = { 0.95, -1.7, -0.3, f = { 0.05, -0.95, -0.25 }, p = { -1, 0, 0.1 } },
	}
	gestes.servir = {
		id = "servir",
		duree = 5.4,
		boucle = 0.5,
		impact = 1.7,
		objets = { "plateau" },
		keys = {
			{ t = 0 },
			debut,
			{
				t = 1.3,
				ease = DOUX,
				chest = { yaw = 14 },
				head = { lean = 10, yaw = 10 },
				R = { -0.3, -0.05, -1.12, f = { -0.4, -0.35, -0.8 }, p = { -0.7, 0, 0.7 } },
			},
			{
				t = 2.2,
				ease = DOUX,
				hips = { y = -0.2 },
				chest = { lean = 18, yaw = -8, tilt = -2 },
				head = { lean = 8, yaw = -4 },
				R = { 0.55, -0.75, -1.45, f = { -0.1, 0, -1 }, p = { -1, 0, 0 } },
				L = { -0.8, -0.45, -0.98 },
			},
			{ t = 2.45, ease = DOUX, R = { 0.58, -0.7, -1.35 } },
			-- On se redresse, on salue la table.
			{
				t = 3.2,
				ease = DOUX,
				hips = { y = -0.04 },
				chest = { lean = -2, yaw = 0, tilt = 0 },
				head = { lean = -2, yaw = -14 },
				R = debut.R,
				L = plateau,
			},
			{ t = 3.6, ease = DOUX, head = { lean = 12, yaw = -14 } },
			{ t = 4.0, ease = DOUX, head = { lean = 0, yaw = -10 } },
			pose(debut, 5.4),
		},
	}
end

-- GARDER : la hampe plantée, le poids change de jambe, les yeux font le tour.
do
	local hampe = outil(1, { 1.18, -0.62, -0.74 }, { -0.1, -0.1, -1 }, { 0, 1, 0 })
	local debut = {
		t = 0.6,
		ease = DOUX,
		hips = { y = -0.05, x = 0.08, roll = -3 },
		chest = { lean = -2, yaw = 0, tilt = 3 },
		head = { lean = 0, yaw = 0 },
		R = hampe,
		L = { -0.86, -1.36, 0.08, f = { 0.5, -0.8, 0.2 }, p = { 0.75, 0.3, 0.5 } },
		feet = { R = { 0.52, 0.05, -14, 0, 0 }, L = { -0.62, -0.16, 18, 0, 0 } },
	}
	gestes.garder = {
		id = "garder",
		duree = 9.6,
		boucle = 0.6,
		objets = { "hampe" },
		keys = {
			{ t = 0 },
			debut,
			{ t = 2.4, chest = { lean = -1, yaw = 8 }, head = { yaw = 32 } },
			{ t = 3.8, head = { yaw = 30, lean = 3 } },
			{
				t = 5.0,
				hips = { x = -0.06, roll = 3 },
				chest = { yaw = 0, tilt = -3 },
				head = { yaw = 0, lean = 0 },
			},
			{ t = 6.4, chest = { yaw = -8 }, head = { yaw = -32 } },
			{ t = 7.8, head = { yaw = -28, lean = 3 } },
			pose(debut, 9.6),
		},
	}
end

-- ALLUMER LE FEU : accroupi, on souffle long, on ajoute une bûche.
do
	local debut = {
		t = 0.7,
		ease = DOUX,
		hips = { y = -1.34, lean = 14, z = 0.2 },
		chest = { lean = 30, yaw = 0 },
		head = { lean = -2, yaw = 0 },
		R = { world = { 0.62, 1.45, -1.45 }, f = { -0.2, -0.45, -0.85 }, p = { -0.2, -0.9, 0.4 } },
		L = { world = { -0.62, 1.95, -1.5 }, f = { 0.2, -0.45, -0.85 }, p = { 0.2, -0.9, 0.4 } },
		feet = { R = { 0.55, 1.0, -14, 0.02, 48 }, L = { -0.55, -0.6, 8, 0, 0 } },
	}
	gestes.allumer = {
		id = "allumer",
		duree = 5.0,
		boucle = 0.7,
		impact = 1.1,
		entier = true,
		objets = {},
		decor = { "braises" },
		keys = {
			{ t = 0 },
			debut,
			{ t = 1.3, ease = DOUX, chest = { lean = 22 }, head = { lean = -8 } },
			{ t = 1.8, ease = SORTIE, chest = { lean = 40 }, head = { lean = -14 } },
			{ t = 2.6, ease = DOUX, chest = { lean = 42 }, head = { lean = -12 } },
			{
				t = 3.3,
				ease = DOUX,
				chest = { lean = 28 },
				head = { lean = 0, yaw = -6 },
				R = {
					world = { 0.7, 1.2, -1.4 },
					f = { 0, -0.8, -0.6 },
					p = { -0.8, -0.2, 0.3 },
				},
			},
			{
				t = 4.0,
				ease = DOUX,
				chest = { lean = 36, yaw = 8 },
				R = { world = { 0.24, 1.12, -1.68 }, f = { -0.2, -0.5, -0.85 } },
			},
			pose(debut, 5.0, { ease = DOUX }),
		},
	}
end

return gestes
