--!strict
-- Le corps qui se déplace (drapeau `animDeplacement`) : nage, escalade, saut, chute, atterrissage, flanc blessé.
-- Poses écrites debout, au même format que les autres gestes. La nage est couchée ensuite par logic/Deplacement :
-- « en haut » est alors le sens de la marche, « devant » le fond de l'eau.
-- Une boucle dure un cycle ; logic/Deplacement la fait avancer avec la vitesse du corps, jamais avec l'horloge seule.

local Base = require("./Base")

local DOUX, SORTIE = Base.DOUX, Base.SORTIE
local DROIT = { "Linear", "InOut" }

local Deplacement = {}

export type Cycle = { id: string, duree: number, boucle: boolean, keys: { any } }

local cycles: { [string]: Cycle } = {}
Deplacement.cycles = cycles

-- Même main de l'autre côté.
local function miroir(main: any): any
	return {
		-main[1],
		main[2],
		main[3],
		f = { -main.f[1], main.f[2], main.f[3] },
		p = { -main.p[1], main.p[2], main.p[3] },
	}
end

-- NAGE EN SURFACE : le crawl. Une main entre loin devant pendant que l'autre finit de pousser ; les épaules roulent.
do
	local bras = {
		{ 0.62, 1.66, -0.42, f = { 0, 0.93, -0.35 }, p = { -0.1, -0.35, -0.93 } }, -- entre dans l'eau
		{ 0.7, 1.0, -1.25, f = { -0.05, 0.45, -0.9 }, p = { -0.05, -0.9, -0.45 } }, -- prend appui
		{ 0.72, 0, -1.4, f = { -0.1, -0.15, -0.98 }, p = { 0, -0.98, 0.15 } }, -- tire sous le corps
		{ 0.85, -0.95, -1.05, f = { -0.1, -0.7, -0.7 }, p = { -0.05, -0.7, 0.7 } }, -- pousse
		{ 0.98, -1.5, -0.35, f = { 0, -0.97, -0.2 }, p = { -0.15, -0.1, 0.98 } }, -- finit à la cuisse
		{ 1.4, -0.85, 0.3, f = { 0.3, -0.75, -0.6 }, p = { -0.5, -0.6, 0.6 } }, -- sort, coude en premier
		{ 1.55, 0.1, 0.3, f = { 0.35, 0.45, -0.8 }, p = { -0.4, -0.8, -0.45 } }, -- revient par-dessus
		{ 1.2, 1.1, 0.02, f = { 0, 0.85, -0.5 }, p = { -0.2, -0.5, -0.85 } }, -- s'allonge devant
	}
	local function battement(s: number): any
		return {
			R = { 0.42, -0.42 * s, -4, 0.14, 52 },
			L = { -0.42, 0.42 * s, 4, 0.14, 52 },
		}
	end
	local keys = {}
	for i = 0, 8 do
		local k = i % 8
		local s = math.cos(k * math.pi / 4) -- 1 : la main droite entre dans l'eau
		local roule = 16 * math.cos((k - 0.6) * math.pi / 4)
		keys[i + 1] = {
			t = i * 0.17,
			ease = { "Linear", "InOut" },
			hips = { y = 0, yaw = roule * 0.3, lean = 0, roll = 0, x = 0, z = 0 },
			chest = { lean = -6, yaw = roule, tilt = -5 * s },
			head = { lean = -32, yaw = -roule * 0.8, tilt = 0 },
			R = bras[k + 1],
			L = miroir(bras[(k + 4) % 8 + 1]),
			feet = battement(math.cos(k * math.pi / 2)), -- deux battements par cycle de bras
		}
	end
	cycles.nage_surface = { id = "nage_surface", duree = 1.36, boucle = true, keys = keys }
end

-- PLONGÉE : la brasse coulée. Les bras ouvrent, le corps se ramasse, puis tout s'allonge et glisse longtemps.
do
	local function mains(r: any): (any, any)
		return r, miroir(r)
	end
	local function pieds(x: number, z: number, haut: number, talon: number): any
		return { R = { x, z, -10, haut, talon }, L = { -x, z, 10, haut, talon } }
	end
	local r0, l0 =
		mains({ 0.3, 1.66, -0.4, f = { -0.05, 0.96, -0.25 }, p = { -0.1, -0.25, -0.96 } })
	local r1, l1 = mains({ 1.45, 0.75, -0.75, f = { 0.55, 0.6, -0.55 }, p = { 0.3, -0.8, -0.5 } })
	local r2, l2 =
		mains({ 0.36, -0.28, -1.15, f = { -0.35, 0.55, -0.75 }, p = { -0.6, -0.7, -0.2 } })
	local glisse = {
		t = 0,
		ease = DOUX,
		hips = { y = 0, lean = 0, yaw = 0, roll = 0, x = 0, z = 0 },
		chest = { lean = -4, yaw = 0, tilt = 0 },
		head = { lean = -10, yaw = 0, tilt = 0 },
		R = r0,
		L = l0,
		feet = pieds(0.26, 0.12, 0.12, 62),
	}
	cycles.nage_plongee = {
		id = "nage_plongee",
		duree = 1.9,
		boucle = true,
		keys = {
			glisse,
			{
				t = 0.42,
				ease = DOUX,
				chest = { lean = -10 },
				head = { lean = -26 },
				R = r1,
				L = l1,
				feet = pieds(0.3, 0.2, 0.14, 58),
			},
			{
				t = 0.78,
				ease = DOUX,
				hips = { lean = 6 },
				chest = { lean = 8 },
				head = { lean = -34 },
				R = r2,
				L = l2,
				feet = pieds(0.62, 0.45, 1.05, 30),
			},
			-- Le coup de pied écarte puis referme pendant que les mains filent devant.
			{
				t = 1.08,
				ease = DOUX,
				hips = { lean = 0 },
				chest = { lean = 0 },
				head = { lean = -18 },
				R = { 0.3, 0.95, -1.05, f = { -0.1, 0.85, -0.5 }, p = { -0.2, -0.5, -0.85 } },
				L = { -0.3, 0.95, -1.05, f = { 0.1, 0.85, -0.5 }, p = { 0.2, -0.5, -0.85 } },
				feet = pieds(0.95, 0.1, 0.35, 20),
			},
			Base.pose(glisse, 1.38, { ease = SORTIE }),
			Base.pose(glisse, 1.9, { ease = DOUX }),
		},
	}
end

-- SUR PLACE : droit dans l'eau, les mains godillent, les jambes pédalent l'une après l'autre.
do
	local dehors = { 1.42, -0.5, -0.72, f = { 0.5, -0.1, -0.85 }, p = { -0.25, -0.95, -0.1 } }
	local dedans = { 0.72, -0.62, -1.15, f = { -0.25, -0.1, -0.95 }, p = { 0.3, -0.92, 0.05 } }
	local function pedale(s: number): any
		return {
			R = { 0.58, -0.34 * s, -14, 0.5 + 0.24 * s, 32 },
			L = { -0.58, 0.34 * s, 14, 0.5 - 0.24 * s, 32 },
		}
	end
	local function cle(t: number, main: any, s: number, y: number, lean: number): any
		return {
			t = t,
			ease = DOUX,
			hips = { y = y, lean = 4, yaw = 5 * s, roll = 2 * s, x = 0, z = 0.05 },
			chest = { lean = lean, yaw = -5 * s, tilt = 0 },
			head = { lean = -10, yaw = 0, tilt = 0 },
			R = main,
			L = miroir(main),
			feet = pedale(s),
		}
	end
	cycles.nage_place = {
		id = "nage_place",
		duree = 1.8,
		boucle = true,
		keys = {
			cle(0, dehors, 1, -0.05, 8),
			cle(0.45, dedans, 0, 0.04, 5),
			cle(0.9, dehors, -1, -0.05, 8),
			cle(1.35, dedans, 0, 0.04, 5),
			cle(1.8, dehors, 1, -0.05, 8),
		},
	}
end

-- ESCALADE. Une main tient et descend le long du corps pendant que l'autre remonte ; le pied opposé pousse.
-- `course` : hauteur gagnée pendant un cycle entier (studs). La prise ne glisse donc pas (voir le test).
Deplacement.course = { escalade_echelle = 2.4, escalade_paroi = 2.0 }

local function grimper(id: string, opt: any)
	local demi = Deplacement.course[id] / 2
	local function main(cote: number, y: number, z: number): any
		local r = { opt.main, y, z, f = opt.f, p = opt.p }
		return if cote > 0 then r else miroir(r)
	end
	local function pied(cote: number, haut: number, z: number): any
		return { opt.pied * cote, z, -opt.lacet * cote, haut, opt.talon }
	end
	-- Hauteur (0 à 1) et recul d'un membre dont l'appui commence à la phase 0.
	local function membre(phase: number): (number, number)
		local p = phase % 1
		if p <= 0.5 then
			return 1 - p * 2, 0
		end
		return (p - 0.5) * 2, if p == 0.75 then opt.recul else 0
	end
	local keys = {}
	for i = 0, 4 do
		local p = i / 4
		local hd, rd = membre(p)
		local hg, rg = membre(p + 0.5)
		local s = math.cos(p * math.pi * 2) -- 1 : la main droite est en haut
		keys[i + 1] = {
			t = p,
			ease = DROIT,
			hips = {
				y = 0,
				lean = 2,
				yaw = 0,
				roll = opt.hanche * s,
				x = -0.06 * s,
				z = opt.hancheZ,
			},
			-- Buste immobile pendant la prise : c'est le corps entier qui monte.
			chest = { lean = opt.penche, yaw = 0, tilt = 0 },
			head = { lean = opt.tete, yaw = -8 * s, tilt = 0 },
			R = main(1, opt.bas + hd * demi, opt.mur + rd),
			L = main(-1, opt.bas + hg * demi, opt.mur + rg),
			feet = {
				R = pied(1, opt.piedBas + hg * demi, opt.murPied + rg),
				L = pied(-1, opt.piedBas + hd * demi, opt.murPied + rd),
			},
		}
	end
	cycles[id] = { id = id, duree = 1, boucle = true, keys = keys }
end

grimper("escalade_echelle", {
	main = 0.42,
	f = { 0, 0.55, -0.83 },
	p = { 0, -0.83, -0.55 },
	bas = -0.2,
	mur = -1.08,
	recul = 0.22,
	pied = 0.3,
	lacet = 4,
	talon = 0,
	piedBas = 0.28,
	murPied = -0.62,
	hanche = 3,
	hancheZ = 0.12,
	penche = 3,
	tete = -14,
})
grimper("escalade_paroi", {
	main = 0.95,
	f = { 0.15, 0.96, -0.15 },
	p = { 0, -0.15, -0.98 },
	bas = 0.1,
	mur = -0.98,
	recul = 0.16,
	pied = 0.72,
	lacet = 34,
	talon = 16,
	piedBas = 0.38,
	murPied = -0.6,
	hanche = 6,
	hancheZ = -0.04,
	penche = 4,
	tete = -24,
})

-- SAUT, CHUTE, ATTERRISSAGE : trois façons de porter son poids.
-- `plie` : genoux ramassés en l'air ; `ouvre` : bras écartés ; `creuse` : hauteur perdue à l'arrivée (studs).
Deplacement.styles = {
	leger = { plie = 1.05, ouvre = 1.25, creuse = 0.5, penche = 16, duree = 0.3 },
	moyen = { plie = 0.8, ouvre = 1.35, creuse = 0.72, penche = 22, duree = 0.36 },
	lourd = { plie = 0.5, ouvre = 1.45, creuse = 0.88, penche = 30, duree = 0.46 },
} :: { [string]: { [string]: number } }

for nom, s in Deplacement.styles do
	local function saut(t: number, d: number): any
		return {
			t = t,
			ease = DOUX,
			hips = { y = 0, lean = -2, yaw = -6, roll = 0, x = 0, z = 0 },
			chest = { lean = 4 + d, yaw = 12, tilt = 0 },
			head = { lean = -8, yaw = -4, tilt = 0 },
			R = { 0.95, -0.95, 0.4 * s.ouvre, f = { 0.15, -0.9, 0.35 }, p = { -0.95, 0, 0.2 } },
			L = { -0.75, 0.15 + d * 0.02, -1.1, f = { 0.1, 0.5, -0.85 }, p = { 0.9, 0.1, 0.1 } },
			feet = {
				R = { 0.46, -0.55, -6, s.plie, 18 },
				L = { -0.46, 0.52, 6, s.plie * 0.42, 46 },
			},
		}
	end
	cycles["saut_" .. nom] = {
		id = "saut_" .. nom,
		duree = 0.8,
		boucle = true,
		keys = { saut(0, 0), saut(0.4, 3), saut(0.8, 0) },
	}
	local function tombe(t: number, d: number): any
		return {
			t = t,
			ease = DOUX,
			hips = { y = 0, lean = 6, yaw = 0, roll = d * 0.8, x = 0, z = 0.06 },
			chest = { lean = 10, yaw = d, tilt = 0 },
			head = { lean = 18, yaw = -d, tilt = 0 },
			R = {
				1.2 * s.ouvre,
				0.25 + d * 0.04,
				-0.35,
				f = { 0.85, 0.35, -0.35 },
				p = { 0.2, -0.9, -0.3 },
			},
			L = {
				-1.2 * s.ouvre,
				0.25 - d * 0.04,
				-0.35,
				f = { -0.85, 0.35, -0.35 },
				p = { -0.2, -0.9, -0.3 },
			},
			feet = {
				R = { 0.5, -0.32 + d * 0.02, -8, s.plie * 0.62, 34 },
				L = { -0.5, 0.2 - d * 0.02, 8, s.plie * 0.45, 38 },
			},
		}
	end
	cycles["chute_" .. nom] = {
		id = "chute_" .. nom,
		duree = 0.7,
		boucle = true,
		keys = { tombe(0, 4), tombe(0.35, -4), tombe(0.7, 4) },
	}
	cycles["arrivee_" .. nom] = {
		id = "arrivee_" .. nom,
		duree = s.duree,
		boucle = false,
		keys = {
			{
				t = 0,
				hips = { y = -0.3, lean = 5, z = 0.06 },
				chest = { lean = 10 },
				head = { lean = 4 },
				R = { 1.28, -0.9, -0.2, f = { 0.5, -0.7, -0.3 }, p = { -0.7, -0.6, 0 } },
				L = { -1.28, -0.9, -0.2, f = { -0.5, -0.7, -0.3 }, p = { 0.7, -0.6, 0 } },
				feet = { R = { 0.56, -0.18, -14, 0, 0 }, L = { -0.56, 0.1, 12, 0, 0 } },
			},
			{
				t = s.duree * 0.28,
				ease = SORTIE,
				hips = { y = -s.creuse, lean = 9, z = 0.2 * s.creuse },
				chest = { lean = s.penche },
				head = { lean = -s.penche * 0.5 },
				R = { 1.15, -1.25, 0.15, f = { 0.3, -0.9, 0.2 }, p = { -0.9, -0.3, 0 } },
				L = { -1.15, -1.25, 0.15, f = { -0.3, -0.9, 0.2 }, p = { 0.9, -0.3, 0 } },
				feet = {
					R = { 0.56, -0.18, -14, 0, 8 * s.creuse },
					L = { -0.56, 0.1, 12, 0, 12 * s.creuse },
				},
			},
			Base.repos(s.duree),
		},
	}
end

-- BLESSÉ : la main gauche serre les côtes. Seul ce bras est repris ; le buste voûté vient de logic/Deplacement.
do
	local function serre(t: number, d: number): any
		return {
			t = t,
			ease = DOUX,
			chest = { lean = 14 + d },
			L = {
				-0.52,
				-1.05 + d * 0.01,
				-0.56,
				f = { 0.88, -0.25, -0.1 },
				p = { 0.1, 0.1, 0.98 },
			},
		}
	end
	cycles.blesse = {
		id = "blesse",
		duree = 1.6,
		boucle = true,
		keys = { serre(0, 0), serre(0.7, 4), serre(1.6, 0) },
	}
end

-- Ce que l'arme change à la course, en degrés : buste penché, roulis et torsion à chaque foulée ; et la façon de sauter.
Deplacement.armes = {
	dagues = { style = "leger", penche = 9, roulis = 1.5, lacet = 4 },
	arcs = { style = "leger", penche = 4, roulis = 2, lacet = 3 },
	epees = { style = "moyen", penche = 4, roulis = 2.5, lacet = 5 },
	lances = { style = "moyen", penche = 2, roulis = 3, lacet = 2 },
	batons = { style = "moyen", penche = 1, roulis = 2, lacet = 4 },
	arbaletes = { style = "lourd", penche = 6, roulis = 3, lacet = 2 },
	fleaux = { style = "lourd", penche = 5, roulis = 5, lacet = 7 },
	haches = { style = "lourd", penche = 7, roulis = 5, lacet = 6 },
	masses = { style = "lourd", penche = 8, roulis = 6.5, lacet = 5 },
	aucune = { style = "moyen", penche = 0, roulis = 0, lacet = 0 },
} :: { [string]: { style: string, penche: number, roulis: number, lacet: number } }

return Deplacement
