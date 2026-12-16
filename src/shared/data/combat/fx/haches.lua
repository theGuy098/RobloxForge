--!strict
-- Haches : lourdes, larges, brutales (motif Crimson Rend) : éclats rouges, onde projetée, rubans sombres, sol fendu.
local FxDsl = require("../FxDsl")
local L, P = FxDsl.L, FxDsl.P

return {
	-- Coup 1 : taille large, diagonale de bas en haut.
	m1_1 = {
		swing = P("dechire", {
			L(
				"slash",
				0,
				{
					at = "front",
					n = 2.5,
					length = 10,
					width = 0.6,
					roll = 70,
					life = 0.2,
					c = "primary",
					c2 = "white",
				}
			),
			L(
				"dust",
				0.03,
				{
					at = "ground_front",
					n = 1,
					count = 7,
					size = 3.5,
					speed = 9,
					life = 0.55,
					c = "secondary",
				}
			),
			L(
				"sparks",
				0.02,
				{
					at = "tip",
					count = 9,
					speed = 40,
					spread = 70,
					life = 0.24,
					size = 0.8,
					c = "glow",
					c2 = "primary",
				}
			),
		}),
		hit = P(nil, {
			L("flash", 0, { at = "target", size = 5, life = 0.12, c = "white", c2 = "glow" }),
			L(
				"shards",
				0,
				{ at = "target", count = 8, length = 4, speed = 36, life = 0.42, c = "dark" }
			),
			L(
				"dust",
				0.02,
				{ at = "target", count = 6, size = 4, speed = 8, life = 0.5, c = "secondary" }
			),
			L("shake", 0, { power = 0.16, life = 0.12 }),
			L("hitstop", 0, { life = 0.06 }),
		}),
	},
	-- Coup 2 : revers, traits larges et éclats.
	m1_2 = {
		swing = P("eclats", {
			L(
				"slash",
				0,
				{
					at = "front",
					n = 3,
					length = 11,
					width = 0.7,
					roll = -70,
					life = 0.2,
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
					count = 18,
					length = 6,
					spread = 45,
					speed = 90,
					life = 0.22,
					c = "glow",
				}
			),
			L(
				"sparks",
				0.03,
				{
					at = "tip",
					count = 10,
					speed = 44,
					spread = 60,
					life = 0.26,
					size = 0.9,
					c = "glow",
					c2 = "secondary",
				}
			),
		}),
		hit = P(nil, {
			L("flash", 0, { at = "target", size = 5, life = 0.12, c = "white", c2 = "glow" }),
			L(
				"shards",
				0,
				{ at = "target", count = 10, length = 5, speed = 44, life = 0.44, c = "primary" }
			),
			L("debris", 0, { at = "target", count = 8, power = 30 }),
			L("shake", 0, { power = 0.2, life = 0.14 }),
			L("hitstop", 0, { life = 0.07 }),
		}),
	},
	-- Coup 3 (finisher) : coup du dessus, onde au sol.
	m1_3 = {
		swing = P("dechire", {
			L(
				"slash",
				0,
				{
					at = "front",
					n = 3.4,
					length = 14,
					width = 1,
					roll = 90,
					lift = 3.5,
					life = 0.24,
					c = "primary",
					c2 = "white",
				}
			),
			L(
				"ring",
				0.02,
				{
					at = "ground_front",
					n = 5,
					radius = 9,
					life = 0.45,
					flat = 1,
					c = "dark",
					c2 = "secondary",
				}
			),
			L("afterimage", 0, {}),
		}),
		hit = P(nil, {
			L("flash", 0, { at = "target", size = 9, life = 0.2, c = "white", c2 = "glow" }),
			L("shock", 0, { at = "ground_target", radius = 9 }),
			L("fissure", 0.02, { at = "ground_target", length = 12, branches = 4 }),
			L("debris", 0.03, { at = "target", count = 22, power = 40 }),
			L(
				"shards",
				0.02,
				{ at = "target", count = 16, length = 5, speed = 50, life = 0.6, c = "dark" }
			),
			L(
				"dust",
				0.04,
				{
					at = "ground_target",
					count = 14,
					size = 6,
					speed = 12,
					life = 0.8,
					c = "secondary",
				}
			),
			L("light", 0, { at = "target", range = 22, brightness = 3.5, life = 0.25, c = "glow" }),
			L("shake", 0, { power = 0.45, life = 0.3 }),
			L("hitstop", 0, { life = 0.12 }),
		}),
	},
	-- Percée lourde : ruée avec traînée et sol soulevé.
	dash_slash = {
		cast = P(nil, {
			L("afterimage", 0, {}),
			L(
				"dust",
				0,
				{ at = "self", count = 6, size = 3, speed = 8, life = 0.45, c = "secondary" }
			),
			L(
				"sparks",
				0.02,
				{
					at = "tip",
					count = 7,
					speed = 26,
					spread = 70,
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
					count = 20,
					length = 6,
					spread = 20,
					speed = 110,
					life = 0.24,
					c = "primary",
				}
			),
			L(
				"slash",
				0,
				{
					at = "front",
					n = 3,
					length = 16,
					width = 0.9,
					roll = 0,
					life = 0.22,
					c = "primary",
					c2 = "white",
				}
			),
			L(
				"dust",
				0.02,
				{
					at = "ground_front",
					n = 1,
					count = 10,
					size = 3.5,
					speed = 10,
					life = 0.5,
					c = "secondary",
				}
			),
			L("fov", 0, { amount = 6, life = 0.26 }),
		}),
		impact = P(nil, {
			L("flash", 0, { at = "target", size = 7, life = 0.14, c = "white", c2 = "glow" }),
			L(
				"shards",
				0,
				{ at = "target", count = 16, length = 4, speed = 42, life = 0.46, c = "dark" }
			),
			L("debris", 0.03, { at = "target", count = 14, power = 28 }),
			L("shock", 0.02, { at = "ground_target", radius = 8 }),
			L("shake", 0, { power = 0.3, life = 0.2 }),
			L("hitstop", 0, { life = 0.1 }),
		}),
	},
	-- Fracas en saut : impact au sol, fissures et poussière.
	leap_slam = {
		cast = P(nil, {
			L("circle", 0, { at = "ground_front", n = 4, radius = 6, life = 0.9, c = "primary" }),
			L(
				"dust",
				0,
				{ at = "self", count = 8, size = 4, speed = 9, life = 0.6, c = "secondary" }
			),
			L("charge", 0, { life = 0.55 }),
		}),
		release = P(nil, {
			L(
				"streaks",
				0,
				{
					at = "self",
					count = 14,
					length = 5,
					spread = 70,
					speed = 85,
					life = 0.2,
					c = "primary",
				}
			),
			L("fov", 0, { amount = -5, life = 0.22 }),
			L(
				"ring",
				0.05,
				{ at = "ground_front", n = 4, radius = 6, life = 0.34, c = "primary", c2 = "glow" }
			),
			L("flash", 0, { at = "self", size = 6, life = 0.12, c = "white", c2 = "glow" }),
		}),
		impact = P(nil, {
			L("shock", 0, { at = "ground_front", n = 4, radius = 13 }),
			L("fissure", 0, { at = "ground_front", n = 2, length = 16, branches = 8 }),
			L("debris", 0.02, { at = "ground_front", n = 5, count = 30, power = 34 }),
			L(
				"dust",
				0.03,
				{
					at = "ground_front",
					n = 5,
					count = 20,
					size = 5,
					speed = 16,
					life = 0.9,
					c = "secondary",
				}
			),
			L(
				"flash",
				0,
				{ at = "ground_front", n = 4, size = 10, life = 0.18, c = "white", c2 = "glow" }
			),
			L(
				"light",
				0,
				{ at = "ground_front", n = 4, range = 30, brightness = 4.5, life = 0.3, c = "glow" }
			),
			L("scorch", 0, { at = "ground_front", n = 3, radius = 5 }),
			L("shake", 0, { power = 0.5, life = 0.26 }),
			L("hitstop", 0, { life = 0.12 }),
			L("vignette", 0, { strength = 0.3, life = 0.35 }),
		}),
	},
	-- Fendoir tournoyant : trois passes circulaires.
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
			L("charge", 0.05, { life = 0.3 }),
		}),
		release = P(nil, {
			L("afterimage", 0, {}),
			L(
				"slash",
				0,
				{
					at = "self",
					length = 14,
					width = 0.8,
					roll = 90,
					life = 0.2,
					c = "primary",
					c2 = "white",
					lift = 1.2,
				}
			),
			L(
				"slash",
				0.1,
				{
					at = "self",
					length = 13,
					width = 0.8,
					roll = 70,
					life = 0.2,
					c = "primary",
					c2 = "white",
					lift = 1.2,
				}
			),
			L(
				"slash",
				0.2,
				{
					at = "self",
					length = 12,
					width = 0.8,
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
					count = 22,
					length = 5,
					spread = 170,
					speed = 80,
					life = 0.3,
					c = "glow",
				}
			),
			L(
				"dust",
				0.04,
				{
					at = "ground_front",
					n = 0,
					count = 12,
					size = 4,
					speed = 10,
					life = 0.6,
					c = "secondary",
				}
			),
		}),
		impact = P(nil, {
			L("flash", 0, { at = "self", size = 7, life = 0.12, c = "white", c2 = "glow" }),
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
					count = 28,
					speed = 50,
					spread = 160,
					life = 0.32,
					c = "glow",
					c2 = "primary",
				}
			),
			L(
				"shards",
				0.02,
				{ at = "self", count = 12, length = 3, speed = 40, life = 0.4, c = "dark" }
			),
			L("shake", 0, { power = 0.3, life = 0.2 }),
			L("shock", 0.05, { at = "ground_front", n = 0, radius = 9 }),
			L("debris", 0.05, { at = "ground_front", n = 0, count = 12, power = 26 }),
		}),
	},
	-- Rafale : quatre entailles lourdes alternées.
	flurry = {
		cast = P(nil, {
			L(
				"sparks",
				0,
				{
					at = "tip",
					count = 7,
					speed = 24,
					spread = 60,
					life = 0.2,
					c = "glow",
					c2 = "primary",
				}
			),
			L(
				"ring",
				0,
				{ at = "ground_front", n = 0, radius = 4, life = 0.22, c = "glow", c2 = "primary" }
			),
			L("light", 0, { at = "tip", range = 12, brightness = 2.2, life = 0.25, c = "glow" }),
			L("charge", 0, { life = 0.25 }),
		}),
		release = P(nil, {
			L(
				"slash",
				0,
				{
					at = "front",
					n = 2.5,
					length = 10,
					width = 0.6,
					roll = 60,
					life = 0.14,
					c = "primary",
					c2 = "white",
				}
			),
			L(
				"slash",
				0.07,
				{
					at = "front",
					n = 2.5,
					length = 11,
					width = 0.6,
					roll = -60,
					life = 0.14,
					c = "primary",
					c2 = "white",
				}
			),
			L(
				"slash",
				0.14,
				{
					at = "front",
					n = 2.5,
					length = 12,
					width = 0.6,
					roll = 60,
					life = 0.14,
					c = "primary",
					c2 = "white",
				}
			),
			L(
				"slash",
				0.21,
				{
					at = "front",
					n = 2.5,
					length = 13,
					width = 0.6,
					roll = -60,
					life = 0.14,
					c = "primary",
					c2 = "white",
				}
			),
			L(
				"sparks",
				0.1,
				{
					at = "front",
					n = 2.5,
					count = 12,
					speed = 50,
					spread = 60,
					life = 0.2,
					c = "glow",
					c2 = "primary",
				}
			),
		}),
		impact = P(nil, {
			L("flash", 0, { at = "target", size = 6, life = 0.12, c = "white", c2 = "glow" }),
			L(
				"shards",
				0,
				{ at = "target", count = 14, length = 4, speed = 44, life = 0.4, c = "dark" }
			),
			L(
				"sparks",
				0,
				{
					at = "target",
					count = 24,
					speed = 52,
					spread = 110,
					life = 0.28,
					c = "glow",
					c2 = "primary",
				}
			),
			L("debris", 0.03, { at = "target", count = 8, power = 26 }),
			L(
				"cross",
				0,
				{ at = "target", length = 12, width = 0.5, life = 0.24, c = "primary", c2 = "white" }
			),
			L("shake", 0, { power = 0.25, life = 0.12 }),
		}),
	},
	-- Onde de hache : lame projetée au sol.
	wave = {
		cast = P(nil, {
			L(
				"sparks",
				0,
				{
					at = "tip",
					count = 9,
					speed = 20,
					spread = 70,
					life = 0.22,
					c = "glow",
					c2 = "primary",
				}
			),
			L("charge", 0, { life = 0.35 }),
			L("light", 0, { at = "tip", range = 11, brightness = 2, life = 0.25, c = "glow" }),
			L(
				"ring",
				0.05,
				{
					at = "ground_front",
					n = 0,
					radius = 4,
					life = 0.24,
					flat = 1,
					c = "glow",
					c2 = "primary",
				}
			),
		}),
		release = P(nil, {
			L("wave", 0, { at = "front", n = 1.5, range = 20, width = 8, speed = 70, cross = 0 }),
			L(
				"slash",
				0,
				{
					at = "front",
					n = 1.5,
					length = 14,
					width = 1,
					roll = 0,
					life = 0.3,
					c = "primary",
					c2 = "white",
				}
			),
			L("debris", 0.02, { at = "ground_front", n = 1, count = 8, power = 30 }),
			L(
				"dust",
				0.03,
				{
					at = "ground_front",
					n = 1,
					count = 8,
					size = 4,
					speed = 10,
					life = 0.5,
					c = "secondary",
				}
			),
		}),
		impact = P(nil, {
			L("shock", 0.02, { at = "ground_target", radius = 8 }),
			L(
				"shards",
				0,
				{ at = "target", count = 16, length = 3, speed = 42, life = 0.4, c = "primary" }
			),
			L("flash", 0, { at = "target", size = 7, life = 0.14, c = "white", c2 = "glow" }),
			L(
				"sparks",
				0,
				{
					at = "target",
					count = 18,
					speed = 52,
					spread = 100,
					life = 0.28,
					c = "glow",
					c2 = "primary",
				}
			),
			L("shake", 0, { power = 0.3, life = 0.14 }),
			L(
				"dust",
				0,
				{
					at = "ground_target",
					count = 10,
					size = 4,
					speed = 10,
					life = 0.6,
					c = "secondary",
				}
			),
		}),
	},
	-- Frappe chargée : éruption au sol après la charge.
	charged_strike = {
		cast = P(nil, {
			L("charge", 0, { life = 0.45 }),
			L("circle", 0, { at = "ground_front", n = 1.5, radius = 5, life = 0.7, c = "primary" }),
			L("vignette", 0, { strength = 0.4, life = 0.5 }),
			L("light", 0, { at = "tip", range = 14, brightness = 2.5, life = 0.4, c = "glow" }),
			L("fov", 0, { amount = -5, life = 0.3 }),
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
					width = 1.1,
					roll = 90,
					lift = 3.5,
					life = 0.24,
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
					count = 10,
					length = 4,
					spread = 25,
					speed = 100,
					life = 0.2,
					c = "glow",
				}
			),
		}),
		impact = P(nil, {
			L("shock", 0, { at = "ground_front", n = 5, radius = 14 }),
			L("fissure", 0, { at = "ground_front", n = 5, length = 18, branches = 6 }),
			L("debris", 0, { at = "ground_front", n = 5, count = 34, power = 40 }),
			L(
				"dust",
				0.02,
				{
					at = "ground_front",
					n = 5,
					count = 20,
					size = 7,
					speed = 15,
					life = 1,
					c = "secondary",
				}
			),
			L(
				"flash",
				0,
				{ at = "ground_front", n = 5, size = 11, life = 0.18, c = "white", c2 = "glow" }
			),
			L(
				"light",
				0,
				{ at = "ground_front", n = 5, range = 32, brightness = 5, life = 0.26, c = "glow" }
			),
			L(
				"sparks",
				0,
				{
					at = "target",
					count = 18,
					speed = 60,
					spread = 90,
					life = 0.3,
					c = "glow",
					c2 = "primary",
				}
			),
			L(
				"cross",
				0,
				{ at = "target", length = 14, width = 0.8, life = 0.3, c = "primary", c2 = "white" }
			),
			L(
				"shards",
				0.02,
				{ at = "target", count = 16, length = 4, speed = 44, life = 0.42, c = "dark" }
			),
			L("shake", 0, { power = 0.55, life = 0.26 }),
			L("hitstop", 0, { life = 0.12 }),
		}),
	},
	-- Estoc montant : trait ascendant et étincelles qui retombent.
	rising = {
		cast = P(nil, {
			L(
				"sparks",
				0,
				{
					at = "tip",
					count = 8,
					speed = 24,
					spread = 50,
					life = 0.22,
					c = "glow",
					c2 = "primary",
				}
			),
			L(
				"ring",
				0,
				{ at = "ground_front", n = 0, radius = 4, life = 0.22, c = "glow", c2 = "primary" }
			),
			L("light", 0, { at = "tip", range = 12, brightness = 2.2, life = 0.25, c = "glow" }),
			L(
				"dust",
				0,
				{ at = "self", count = 5, size = 3, speed = 6, life = 0.4, c = "secondary" }
			),
		}),
		release = P(nil, {
			L(
				"slash",
				0,
				{
					at = "front",
					n = 2,
					length = 11,
					width = 0.8,
					roll = 80,
					lift = 2,
					life = 0.2,
					c = "primary",
					c2 = "white",
				}
			),
			L(
				"streaks",
				0,
				{
					at = "front",
					n = 1.5,
					count = 13,
					length = 4.5,
					spread = 30,
					speed = 95,
					life = 0.2,
					c = "glow",
				}
			),
			L("debris", 0.05, { at = "ground_front", n = 1.5, count = 6, power = 26 }),
			L(
				"sparks",
				0,
				{
					at = "tip",
					count = 16,
					speed = 44,
					spread = 46,
					gravity = 10,
					life = 0.3,
					c = "glow",
					c2 = "primary",
				}
			),
		}),
		impact = P(nil, {
			L("flash", 0, { at = "target", size = 6, life = 0.14, c = "white", c2 = "glow" }),
			L(
				"sparks",
				0,
				{
					at = "target",
					count = 22,
					speed = 58,
					spread = 55,
					gravity = 10,
					life = 0.36,
					c = "glow",
					c2 = "primary",
				}
			),
			L(
				"shards",
				0,
				{ at = "target", count = 14, length = 3.5, speed = 38, life = 0.42, c = "dark" }
			),
			L(
				"dust",
				0.05,
				{
					at = "ground_target",
					count = 10,
					size = 4,
					speed = 12,
					life = 0.6,
					c = "secondary",
				}
			),
			L("shake", 0, { power = 0.22, life = 0.14 }),
			L(
				"ring",
				0,
				{ at = "target", radius = 4.5, flat = 0, life = 0.25, c = "primary", c2 = "glow" }
			),
		}),
	},
	-- Percée de pointe : estoc net et anneau en tête.
	pierce = {
		cast = P(nil, {
			L(
				"sparks",
				0,
				{
					at = "tip",
					count = 9,
					speed = 20,
					spread = 30,
					life = 0.22,
					c = "glow",
					c2 = "primary",
				}
			),
			L("charge", 0, { life = 0.35 }),
			L("light", 0, { at = "tip", range = 11, brightness = 2.2, life = 0.26, c = "glow" }),
		}),
		release = P(nil, {
			L(
				"slash",
				0,
				{
					at = "front",
					n = 4,
					length = 12,
					width = 0.5,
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
					count = 12,
					length = 4,
					spread = 10,
					speed = 130,
					life = 0.18,
					c = "glow",
				}
			),
			L(
				"dust",
				0.02,
				{
					at = "ground_front",
					n = 1,
					count = 8,
					size = 3,
					speed = 8,
					life = 0.5,
					c = "secondary",
				}
			),
			L("fov", 0, { amount = 5, life = 0.2 }),
		}),
		impact = P(nil, {
			L("flash", 0, { at = "target", size = 7, life = 0.14, c = "white", c2 = "glow" }),
			L(
				"shards",
				0,
				{ at = "target", count = 15, length = 4, speed = 44, life = 0.42, c = "dark" }
			),
			L("debris", 0.03, { at = "target", count = 10, power = 24 }),
			L("shock", 0.02, { at = "ground_target", radius = 7 }),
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
			L("shake", 0, { power = 0.3, life = 0.16 }),
			L("hitstop", 0, { life = 0.09 }),
			L("light", 0, { at = "target", range = 16, brightness = 3, life = 0.18, c = "glow" }),
		}),
	},
}
