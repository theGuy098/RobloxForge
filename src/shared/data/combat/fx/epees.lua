--!strict
-- Épées : lames fines et nettes. Une épée = traits blancs effilés qui ressortent en couleur d'arme,
-- impacts secs (étincelles, croix de lumière), finisher en croix. Référence de la méthode :
-- docs/vfx_sfx/fx_directions.md.

local FxDsl = require("../FxDsl")
local L, P = FxDsl.L, FxDsl.P

return {
	-- Coup 1 : diagonale haut droite → bas gauche.
	m1_1 = {
		swing = P("net", {
			L(
				"slash",
				0,
				{
					at = "front",
					n = 3,
					length = 9,
					width = 0.28,
					roll = 38,
					life = 0.16,
					c = "primary",
					c2 = "white",
				}
			),
			L(
				"sparks",
				0.02,
				{
					at = "tip",
					count = 6,
					speed = 30,
					spread = 40,
					life = 0.18,
					size = 0.6,
					c = "glow",
					c2 = "primary",
				}
			),
			L("flash", 0, { at = "tip", size = 2.5, life = 0.08, c = "white", c2 = "glow" }),
		}),
		hit = P(nil, {
			L("flash", 0, { at = "target", size = 3.5, life = 0.1, c = "white", c2 = "glow" }),
			L(
				"slash",
				0,
				{
					at = "target",
					length = 5,
					width = 0.2,
					roll = 38,
					life = 0.14,
					c = "primary",
					c2 = "white",
				}
			),
			L(
				"sparks",
				0,
				{
					at = "target",
					count = 10,
					speed = 36,
					spread = 60,
					life = 0.22,
					c = "glow",
					c2 = "primary",
				}
			),
			L("shake", 0, { power = 0.1, life = 0.08 }),
		}),
	},
	-- Coup 2 : revers haut gauche → bas droite.
	m1_2 = {
		swing = P("net", {
			L(
				"slash",
				0,
				{
					at = "front",
					n = 3,
					length = 9,
					width = 0.28,
					roll = -38,
					life = 0.16,
					c = "primary",
					c2 = "white",
				}
			),
			L(
				"streaks",
				0.02,
				{
					at = "front",
					n = 2,
					count = 6,
					length = 3,
					spread = 25,
					speed = 70,
					life = 0.14,
					c = "glow",
				}
			),
			L("flash", 0, { at = "tip", size = 2.5, life = 0.08, c = "white", c2 = "glow" }),
		}),
		hit = P(nil, {
			L("flash", 0, { at = "target", size = 3.5, life = 0.1, c = "white", c2 = "glow" }),
			L(
				"slash",
				0,
				{
					at = "target",
					length = 5,
					width = 0.2,
					roll = -38,
					life = 0.14,
					c = "primary",
					c2 = "white",
				}
			),
			L(
				"sparks",
				0,
				{
					at = "target",
					count = 10,
					speed = 36,
					spread = 60,
					life = 0.22,
					c = "glow",
					c2 = "primary",
				}
			),
			L("shake", 0, { power = 0.1, life = 0.08 }),
		}),
	},
	-- Coup 3 : taille horizontale large.
	m1_3 = {
		swing = P("onde", {
			L(
				"slash",
				0,
				{
					at = "front",
					n = 3.2,
					length = 12,
					width = 0.34,
					roll = 90,
					life = 0.18,
					c = "primary",
					c2 = "white",
				}
			),
			L(
				"slash",
				0.03,
				{
					at = "front",
					n = 3.2,
					length = 8,
					width = 0.18,
					roll = 90,
					life = 0.14,
					c = "glow",
					c2 = "white",
					lift = 0.6,
				}
			),
			L(
				"streaks",
				0.02,
				{
					at = "front",
					n = 2,
					count = 8,
					length = 4,
					spread = 30,
					speed = 80,
					life = 0.16,
					c = "glow",
				}
			),
		}),
		hit = P(nil, {
			L("flash", 0, { at = "target", size = 4.5, life = 0.12, c = "white", c2 = "glow" }),
			L(
				"ring",
				0,
				{ at = "target", radius = 3.5, life = 0.2, flat = 0, c = "glow", c2 = "primary" }
			),
			L(
				"sparks",
				0,
				{
					at = "target",
					count = 16,
					speed = 44,
					spread = 80,
					life = 0.26,
					c = "glow",
					c2 = "primary",
				}
			),
			L("shake", 0, { power = 0.14, life = 0.1 }),
			L("hitstop", 0, { life = 0.05 }),
		}),
	},
	-- Coup 4 (finisher) : tour complet, croix d'acier.
	m1_4 = {
		swing = P("onde", {
			L("afterimage", 0, {}),
			L(
				"slash",
				0,
				{
					at = "front",
					n = 3.4,
					length = 14,
					width = 0.4,
					roll = 90,
					life = 0.2,
					c = "primary",
					c2 = "white",
				}
			),
			L(
				"ring",
				0.04,
				{ at = "ground_front", n = 0, radius = 7, life = 0.3, c = "glow", c2 = "primary" }
			),
			L(
				"streaks",
				0.02,
				{
					at = "self",
					count = 14,
					length = 4.5,
					spread = 90,
					speed = 90,
					life = 0.2,
					c = "glow",
				}
			),
		}),
		hit = P(nil, {
			L("flash", 0, { at = "target", size = 8, life = 0.16, c = "white", c2 = "glow" }),
			L(
				"cross",
				0,
				{ at = "target", length = 12, width = 0.32, life = 0.3, c = "primary", c2 = "white" }
			),
			L("shock", 0.02, { at = "ground_target", radius = 8 }),
			L(
				"sparks",
				0,
				{
					at = "target",
					count = 26,
					speed = 60,
					spread = 120,
					life = 0.32,
					c = "glow",
					c2 = "primary",
				}
			),
			L("light", 0, { at = "target", range = 22, brightness = 4, life = 0.2, c = "glow" }),
			L("shake", 0, { power = 0.3, life = 0.18 }),
			L("hitstop", 0, { life = 0.09 }),
			L("fov", 0, { amount = 5, life = 0.22 }),
		}),
	},
	-- Percée fulgurante (dash_slash) : la ruée de la vidéo « Phantom Rush ».
	dash_slash = {
		cast = P(nil, {
			L("afterimage", 0, {}),
			L(
				"ring",
				0,
				{ at = "ground_front", n = 0, radius = 4, life = 0.25, c = "glow", c2 = "primary" }
			),
			L(
				"sparks",
				0,
				{
					at = "tip",
					count = 8,
					speed = 24,
					spread = 90,
					life = 0.2,
					c = "glow",
					c2 = "primary",
				}
			),
		}),
		release = P(nil, {
			L(
				"streaks",
				0,
				{
					at = "self",
					count = 22,
					length = 6,
					spread = 14,
					speed = 120,
					life = 0.26,
					c = "primary",
				}
			),
			L(
				"slash",
				0,
				{
					at = "front",
					n = 4,
					length = 20,
					width = 0.3,
					roll = 0,
					life = 0.22,
					c = "primary",
					c2 = "white",
				}
			),
			L("fov", 0, { amount = 7, life = 0.3 }),
			L("tint", 0, { strength = 0.18, life = 0.25, c = "primary" }),
			L(
				"dust",
				0.02,
				{
					at = "ground_front",
					n = 0,
					count = 8,
					size = 3,
					speed = 10,
					life = 0.5,
					c = "secondary",
				}
			),
		}),
		impact = P(nil, {
			L("flash", 0, { at = "target", size = 7, life = 0.14, c = "white", c2 = "glow" }),
			L(
				"cross",
				0,
				{
					at = "target",
					length = 10,
					width = 0.28,
					life = 0.26,
					c = "primary",
					c2 = "white",
				}
			),
			L(
				"shards",
				0,
				{ at = "target", count = 14, length = 3, speed = 40, life = 0.4, c = "glow" }
			),
			L("shock", 0.02, { at = "ground_target", radius = 7 }),
			L("shake", 0, { power = 0.26, life = 0.16 }),
			L("hitstop", 0, { life = 0.08 }),
		}),
	},
	-- Fracas en saut (leap_slam).
	leap_slam = {
		cast = P(nil, {
			L("circle", 0, { at = "ground_front", n = 6, radius = 6, life = 0.9, c = "primary" }),
			L(
				"dust",
				0,
				{ at = "self", count = 6, size = 3, speed = 8, life = 0.5, c = "secondary" }
			),
			L("charge", 0, { life = 0.5 }),
		}),
		release = P(nil, {
			L(
				"streaks",
				0,
				{
					at = "self",
					count = 12,
					length = 5,
					spread = 60,
					speed = 80,
					life = 0.2,
					c = "glow",
				}
			),
			L("fov", 0, { amount = -5, life = 0.2 }),
			L(
				"ring",
				0.05,
				{ at = "ground_front", n = 5, radius = 5, life = 0.3, c = "glow", c2 = "primary" }
			),
			L("flash", 0, { at = "self", size = 5, life = 0.1, c = "white", c2 = "glow" }),
		}),
		impact = P(nil, {
			L("shock", 0, { at = "ground_front", n = 7, radius = 11 }),
			L("fissure", 0, { at = "ground_front", n = 2, length = 14, branches = 6 }),
			L("debris", 0, { at = "ground_front", n = 5, count = 24, power = 34 }),
			L(
				"dust",
				0,
				{
					at = "ground_front",
					n = 5,
					count = 18,
					size = 6,
					speed = 14,
					life = 0.9,
					c = "secondary",
				}
			),
			L(
				"flash",
				0,
				{ at = "ground_front", n = 5, size = 9, life = 0.16, c = "white", c2 = "glow" }
			),
			L(
				"light",
				0,
				{ at = "ground_front", n = 5, range = 28, brightness = 4, life = 0.25, c = "glow" }
			),
			L("shake", 0, { power = 0.45, life = 0.25 }),
			L("hitstop", 0, { life = 0.1 }),
			L("vignette", 0, { strength = 0.3, life = 0.35 }),
		}),
	},
	-- Tempête de lames (whirlwind).
	whirlwind = {
		cast = P(nil, {
			L(
				"ring",
				0,
				{ at = "ground_front", n = 0, radius = 5, life = 0.35, c = "glow", c2 = "primary" }
			),
			L(
				"streaks",
				0,
				{
					at = "self",
					count = 10,
					length = 3,
					spread = 120,
					speed = 40,
					life = 0.25,
					c = "glow",
				}
			),
			L("light", 0, { at = "tip", range = 10, brightness = 2, life = 0.25, c = "glow" }),
		}),
		release = P(nil, {
			L("afterimage", 0, {}),
			L(
				"slash",
				0,
				{
					at = "self",
					length = 13,
					width = 0.32,
					roll = 90,
					life = 0.2,
					c = "primary",
					c2 = "white",
					lift = 1.4,
				}
			),
			L(
				"slash",
				0.1,
				{
					at = "self",
					length = 13,
					width = 0.32,
					roll = 70,
					life = 0.2,
					c = "primary",
					c2 = "white",
					lift = 1.6,
				}
			),
			L(
				"slash",
				0.2,
				{
					at = "self",
					length = 13,
					width = 0.32,
					roll = -70,
					life = 0.2,
					c = "primary",
					c2 = "white",
					lift = 1.2,
				}
			),
			L(
				"streaks",
				0,
				{
					at = "self",
					count = 24,
					length = 5,
					spread = 170,
					speed = 80,
					life = 0.3,
					c = "glow",
				}
			),
			L("shock", 0.12, { at = "ground_front", n = 0, radius = 8 }),
		}),
		impact = P(nil, {
			L(
				"ring",
				0,
				{ at = "self", radius = 9, life = 0.35, flat = 0, c = "glow", c2 = "primary" }
			),
			L(
				"sparks",
				0,
				{
					at = "self",
					count = 30,
					speed = 54,
					spread = 170,
					life = 0.34,
					c = "glow",
					c2 = "primary",
				}
			),
			L("flash", 0, { at = "self", size = 8, life = 0.14, c = "white", c2 = "glow" }),
			L("shake", 0, { power = 0.28, life = 0.2 }),
			L("shock", 0.05, { at = "ground_front", n = 0, radius = 9 }),
			L("debris", 0.05, { at = "ground_front", n = 0, count = 10, power = 24 }),
		}),
	},
	-- Rafale (flurry) : six coups rapides.
	flurry = {
		cast = P(nil, {
			L(
				"sparks",
				0,
				{
					at = "tip",
					count = 8,
					speed = 20,
					spread = 70,
					life = 0.2,
					c = "glow",
					c2 = "primary",
				}
			),
			L(
				"ring",
				0,
				{ at = "ground_front", n = 0, radius = 3.5, life = 0.2, c = "glow", c2 = "primary" }
			),
			L("light", 0, { at = "tip", range = 10, brightness = 2, life = 0.25, c = "glow" }),
		}),
		release = P(nil, {
			L(
				"slash",
				0,
				{
					at = "front",
					n = 3,
					length = 9,
					width = 0.22,
					roll = 35,
					life = 0.12,
					c = "primary",
					c2 = "white",
				}
			),
			L(
				"slash",
				0.06,
				{
					at = "front",
					n = 3,
					length = 9,
					width = 0.22,
					roll = -35,
					life = 0.12,
					c = "primary",
					c2 = "white",
				}
			),
			L(
				"slash",
				0.12,
				{
					at = "front",
					n = 3,
					length = 9,
					width = 0.22,
					roll = 60,
					life = 0.12,
					c = "primary",
					c2 = "white",
				}
			),
			L(
				"slash",
				0.18,
				{
					at = "front",
					n = 3,
					length = 9,
					width = 0.22,
					roll = -60,
					life = 0.12,
					c = "primary",
					c2 = "white",
				}
			),
			L(
				"slash",
				0.24,
				{
					at = "front",
					n = 3,
					length = 12,
					width = 0.3,
					roll = 0,
					life = 0.16,
					c = "glow",
					c2 = "white",
				}
			),
			L(
				"streaks",
				0,
				{
					at = "front",
					n = 2,
					count = 16,
					length = 3,
					spread = 40,
					speed = 100,
					life = 0.2,
					c = "glow",
				}
			),
		}),
		impact = P(nil, {
			L("flash", 0, { at = "target", size = 6, life = 0.12, c = "white", c2 = "glow" }),
			L(
				"sparks",
				0,
				{
					at = "target",
					count = 24,
					speed = 50,
					spread = 120,
					life = 0.28,
					c = "glow",
					c2 = "primary",
				}
			),
			L(
				"cross",
				0,
				{ at = "target", length = 8, width = 0.22, life = 0.22, c = "primary", c2 = "white" }
			),
			L("shake", 0, { power = 0.2, life = 0.12 }),
			L("shock", 0.04, { at = "ground_target", radius = 6 }),
			L("light", 0, { at = "target", range = 16, brightness = 3, life = 0.18, c = "glow" }),
		}),
	},
	-- Croix d'acier (wave).
	wave = {
		cast = P(nil, {
			L(
				"sparks",
				0,
				{
					at = "tip",
					count = 10,
					speed = 22,
					spread = 80,
					life = 0.22,
					c = "glow",
					c2 = "primary",
				}
			),
			L("charge", 0, { life = 0.35 }),
			L("light", 0, { at = "tip", range = 10, brightness = 2, life = 0.25, c = "glow" }),
		}),
		release = P(nil, {
			L("wave", 0, { range = 22, width = 6, speed = 90, cross = 1 }),
			L(
				"cross",
				0,
				{
					at = "front",
					n = 5,
					length = 16,
					width = 0.4,
					life = 0.32,
					c = "primary",
					c2 = "white",
				}
			),
			L(
				"streaks",
				0,
				{
					at = "front",
					n = 1,
					count = 14,
					length = 5,
					spread = 20,
					speed = 120,
					life = 0.24,
					c = "glow",
				}
			),
			L("fov", 0, { amount = 5, life = 0.24 }),
		}),
		impact = P(nil, {
			L("flash", 0, { at = "target", size = 7, life = 0.14, c = "white", c2 = "glow" }),
			L(
				"ring",
				0,
				{ at = "target", radius = 5, life = 0.3, flat = 0, c = "glow", c2 = "primary" }
			),
			L(
				"sparks",
				0,
				{
					at = "target",
					count = 22,
					speed = 56,
					spread = 110,
					life = 0.3,
					c = "glow",
					c2 = "primary",
				}
			),
			L("shake", 0, { power = 0.24, life = 0.15 }),
			L("shock", 0.04, { at = "ground_target", radius = 8 }),
			L("shards", 0, { at = "target", count = 12, length = 3, speed = 40, life = 0.4, c = "glow" }),
		}),
	},
	-- Frappe chargée (charged_strike).
	charged_strike = {
		cast = P(nil, {
			L("charge", 0, { life = 0.45 }),
			L("circle", 0, { at = "ground_front", n = 0, radius = 5, life = 0.7, c = "primary" }),
			L("vignette", 0, { strength = 0.3, life = 0.5 }),
			L("light", 0, { at = "tip", range = 14, brightness = 2.5, life = 0.4, c = "glow" }),
		}),
		release = P(nil, {
			L("flash", 0, { at = "tip", size = 7, life = 0.14, c = "white", c2 = "glow" }),
			L("fov", 0, { amount = 8, life = 0.25 }),
			L(
				"slash",
				0,
				{
					at = "front",
					n = 4,
					length = 16,
					width = 0.45,
					roll = 90,
					life = 0.24,
					c = "primary",
					c2 = "white",
					lift = 3,
				}
			),
			L("shake", 0, { power = 0.2, life = 0.12 }),
		}),
		impact = P(nil, {
			L("shock", 0, { at = "ground_front", n = 5, radius = 12 }),
			L("fissure", 0, { at = "ground_front", n = 3, length = 16, branches = 7 }),
			L("debris", 0, { at = "ground_front", n = 5, count = 22, power = 34 }),
			L(
				"flash",
				0,
				{ at = "ground_front", n = 5, size = 10, life = 0.18, c = "white", c2 = "glow" }
			),
			L(
				"light",
				0,
				{ at = "ground_front", n = 5, range = 30, brightness = 5, life = 0.28, c = "glow" }
			),
			L("shake", 0, { power = 0.5, life = 0.26 }),
			L("hitstop", 0, { life = 0.12 }),
		}),
	},
	-- Estoc montant (rising).
	rising = {
		cast = P(nil, {
			L(
				"sparks",
				0,
				{
					at = "tip",
					count = 6,
					speed = 20,
					spread = 60,
					life = 0.2,
					c = "glow",
					c2 = "primary",
				}
			),
			L(
				"ring",
				0,
				{ at = "ground_front", n = 0, radius = 3.5, life = 0.2, c = "glow", c2 = "primary" }
			),
			L("light", 0, { at = "tip", range = 10, brightness = 2, life = 0.25, c = "glow" }),
		}),
		release = P(nil, {
			L(
				"slash",
				0,
				{
					at = "front",
					n = 2.5,
					length = 11,
					width = 0.36,
					roll = 80,
					life = 0.2,
					c = "primary",
					c2 = "white",
					lift = 2.2,
				}
			),
			L(
				"streaks",
				0,
				{
					at = "front",
					n = 1.5,
					count = 12,
					length = 4,
					spread = 25,
					speed = 90,
					life = 0.2,
					c = "glow",
				}
			),
			L("fov", 0, { amount = 4, life = 0.2 }),
			L("sparks", 0, { at = "tip", count = 14, speed = 40, spread = 40, gravity = 10, life = 0.28, c = "glow", c2 = "primary" }),
		}),
		impact = P(nil, {
			L("flash", 0, { at = "target", size = 6, life = 0.14, c = "white", c2 = "glow" }),
			L(
				"sparks",
				0,
				{
					at = "target",
					count = 20,
					speed = 56,
					spread = 50,
					gravity = 10,
					life = 0.34,
					c = "glow",
					c2 = "primary",
				}
			),
			L(
				"shards",
				0,
				{ at = "target", count = 12, length = 3, speed = 36, life = 0.4, c = "glow" }
			),
			L("shake", 0, { power = 0.22, life = 0.14 }),
			L("hitstop", 0, { life = 0.07 }),
			L("light", 0, { at = "target", range = 16, brightness = 3, life = 0.18, c = "glow" }),
		}),
	},
	-- Percée de pointe (pierce).
	pierce = {
		cast = P(nil, {
			L(
				"sparks",
				0,
				{
					at = "tip",
					count = 8,
					speed = 18,
					spread = 40,
					life = 0.2,
					c = "glow",
					c2 = "primary",
				}
			),
			L("charge", 0, { life = 0.3 }),
			L("light", 0, { at = "tip", range = 10, brightness = 2, life = 0.25, c = "glow" }),
		}),
		release = P(nil, {
			L(
				"slash",
				0,
				{
					at = "front",
					n = 5,
					length = 18,
					width = 0.18,
					roll = 0,
					life = 0.18,
					c = "primary",
					c2 = "white",
				}
			),
			L(
				"streaks",
				0,
				{
					at = "front",
					n = 1,
					count = 18,
					length = 6,
					spread = 8,
					speed = 140,
					life = 0.2,
					c = "glow",
				}
			),
			L("fov", 0, { amount = 6, life = 0.22 }),
			L("ring", 0.1, { at = "front", n = 8, radius = 3, life = 0.22, flat = 0, c = "glow", c2 = "primary" }),
		}),
		impact = P(nil, {
			L("flash", 0, { at = "target", size = 7, life = 0.14, c = "white", c2 = "glow" }),
			L(
				"shards",
				0,
				{ at = "target", count = 16, length = 4, speed = 44, life = 0.42, c = "glow" }
			),
			L(
				"sparks",
				0,
				{
					at = "target",
					count = 18,
					speed = 60,
					spread = 40,
					life = 0.3,
					c = "glow",
					c2 = "primary",
				}
			),
			L("shock", 0.02, { at = "ground_target", radius = 6 }),
			L("shake", 0, { power = 0.3, life = 0.16 }),
			L("hitstop", 0, { life = 0.09 }),
			L("light", 0, { at = "target", range = 16, brightness = 3, life = 0.18, c = "glow" }),
		}),
	},
}
