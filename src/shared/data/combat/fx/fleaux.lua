--!strict
-- Fléaux : boule cloutée au bout de chaînes, en inertie et en tournoiement. Traits fins, poussière,
-- anneaux verticaux qui simulent l'orbite de la boule, étincelles de métal. Méthode : fx_directions.md.

local FxDsl = require("../FxDsl")
local L, P = FxDsl.L, FxDsl.P

return {
	-- Coup 1 : orbite horizontale, la boule part.
	m1_1 = {
		swing = P("onde", {
			L(
				"slash",
				0,
				{
					at = "front",
					n = 3,
					length = 11,
					width = 0.3,
					roll = 80,
					life = 0.18,
					c = "primary",
					c2 = "white",
				}
			),
			L(
				"ring",
				0.02,
				{
					at = "front",
					n = 2.5,
					radius = 3,
					flat = 0,
					life = 0.26,
					c = "glow",
					c2 = "primary",
				}
			),
			L(
				"streaks",
				0.02,
				{
					at = "front",
					n = 2,
					count = 8,
					length = 3,
					spread = 80,
					speed = 70,
					life = 0.16,
					c = "glow",
				}
			),
			L("flash", 0, { at = "tip", size = 2.5, life = 0.08, c = "white", c2 = "glow" }),
		}),
		hit = P(nil, {
			L("flash", 0, { at = "target", size = 5, life = 0.1, c = "white", c2 = "glow" }),
			L(
				"sparks",
				0,
				{
					at = "target",
					count = 14,
					speed = 40,
					spread = 70,
					size = 0.7,
					life = 0.22,
					gravity = 40,
					c = "primary",
					c2 = "white",
				}
			),
			L("debris", 0, { at = "ground_target", count = 6, power = 20 }),
			L("shake", 0, { power = 0.16, life = 0.1 }),
			L("hitstop", 0, { life = 0.06 }),
		}),
	},
	-- Coup 2 : orbite inverse, la boule revient.
	m1_2 = {
		swing = P("onde", {
			L(
				"slash",
				0,
				{
					at = "front",
					n = 3,
					length = 11,
					width = 0.3,
					roll = -80,
					lift = 0.5,
					life = 0.18,
					c = "primary",
					c2 = "white",
				}
			),
			L(
				"ring",
				0.02,
				{
					at = "front",
					n = 2.5,
					radius = 3.5,
					flat = 0,
					life = 0.26,
					c = "glow",
					c2 = "primary",
				}
			),
			L(
				"streaks",
				0.02,
				{
					at = "front",
					n = 2,
					count = 8,
					length = 3,
					spread = 80,
					speed = 70,
					life = 0.16,
					c = "glow",
				}
			),
			L("flash", 0, { at = "tip", size = 2.5, life = 0.08, c = "white", c2 = "glow" }),
		}),
		hit = P(nil, {
			L("flash", 0, { at = "target", size = 5, life = 0.1, c = "white", c2 = "glow" }),
			L(
				"sparks",
				0,
				{
					at = "target",
					count = 16,
					speed = 46,
					spread = 80,
					size = 0.7,
					life = 0.24,
					gravity = 40,
					c = "primary",
					c2 = "white",
				}
			),
			L(
				"dust",
				0,
				{
					at = "ground_target",
					count = 6,
					size = 3.5,
					speed = 9,
					life = 0.6,
					c = "secondary",
				}
			),
			L("debris", 0, { at = "ground_target", count = 8, power = 22 }),
			L("shake", 0, { power = 0.18, life = 0.12 }),
		}),
	},
	-- Coup 3 : moulinet vertical, éclats.
	m1_3 = {
		swing = P("eclats", {
			L(
				"slash",
				0,
				{
					at = "front",
					n = 3.2,
					length = 12,
					width = 0.34,
					roll = 20,
					lift = 3,
					life = 0.18,
					c = "primary",
					c2 = "white",
				}
			),
			L(
				"ring",
				0,
				{
					at = "front",
					n = 3,
					radius = 3.5,
					flat = 0,
					life = 0.24,
					c = "glow",
					c2 = "primary",
				}
			),
			L(
				"ring",
				0.05,
				{
					at = "front",
					n = 3,
					radius = 5,
					flat = 0,
					life = 0.24,
					c = "glow",
					c2 = "primary",
				}
			),
			L(
				"sparks",
				0.02,
				{
					at = "tip",
					count = 10,
					speed = 40,
					spread = 60,
					size = 0.7,
					life = 0.2,
					c = "glow",
					c2 = "primary",
				}
			),
		}),
		hit = P(nil, {
			L("flash", 0, { at = "target", size = 6, life = 0.12, c = "white", c2 = "glow" }),
			L(
				"ring",
				0,
				{ at = "target", radius = 4, flat = 0, life = 0.22, c = "primary", c2 = "white" }
			),
			L("debris", 0, { at = "ground_target", count = 12, power = 26 }),
			L(
				"sparks",
				0,
				{
					at = "target",
					count = 20,
					speed = 50,
					spread = 90,
					size = 0.8,
					life = 0.28,
					c = "primary",
					c2 = "white",
				}
			),
			L("shock", 0, { at = "ground_target", radius = 7 }),
			L("shake", 0, { power = 0.25, life = 0.14 }),
			L("hitstop", 0, { life = 0.08 }),
		}),
	},
	-- Coup 4 (finisher) : grand moulinet, la boule décrit le tour complet.
	m1_4 = {
		swing = P("dechire", {
			L(
				"slash",
				0,
				{
					at = "front",
					n = 3.6,
					length = 15,
					width = 0.42,
					roll = 90,
					life = 0.22,
					c = "primary",
					c2 = "white",
				}
			),
			L(
				"ring",
				0,
				{
					at = "front",
					n = 3,
					radius = 4,
					flat = 0,
					life = 0.28,
					c = "glow",
					c2 = "primary",
				}
			),
			L(
				"ring",
				0.05,
				{ at = "front", n = 3, radius = 6, flat = 0, life = 0.3, c = "glow", c2 = "primary" }
			),
			L(
				"ring",
				0.1,
				{
					at = "front",
					n = 3,
					radius = 8,
					flat = 0,
					life = 0.32,
					c = "glow",
					c2 = "primary",
				}
			),
			L("afterimage", 0, {}),
			L(
				"streaks",
				0.02,
				{
					at = "self",
					count = 16,
					length = 4.5,
					spread = 90,
					speed = 90,
					life = 0.2,
					c = "glow",
				}
			),
		}),
		hit = P(nil, {
			L("flash", 0, { at = "target", size = 10, life = 0.18, c = "white", c2 = "glow" }),
			L("shock", 0.02, { at = "ground_target", radius = 11 }),
			L("debris", 0, { at = "ground_target", count = 24, power = 44 }),
			L(
				"dust",
				0,
				{
					at = "ground_target",
					count = 14,
					size = 5,
					speed = 14,
					life = 0.9,
					c = "secondary",
				}
			),
			L(
				"ring",
				0.03,
				{ at = "target", radius = 9, flat = 0, life = 0.3, c = "primary", c2 = "white" }
			),
			L(
				"sparks",
				0,
				{
					at = "target",
					count = 28,
					speed = 66,
					spread = 130,
					size = 1,
					life = 0.34,
					gravity = 20,
					c = "primary",
					c2 = "white",
				}
			),
			L("light", 0, { at = "target", range = 24, brightness = 4, life = 0.22, c = "glow" }),
			L("shake", 0, { power = 0.45, life = 0.2 }),
			L("hitstop", 0, { life = 0.11 }),
			L("fov", 0, { amount = 5, life = 0.24 }),
		}),
	},
	-- Tempête de lames : la boule décrit un cercle, la brique la plus riche.
	whirlwind = {
		cast = P(nil, {
			L(
				"ring",
				0,
				{ at = "self", radius = 6, flat = 0, life = 0.35, c = "glow", c2 = "primary" }
			),
			L(
				"streaks",
				0,
				{
					at = "self",
					count = 10,
					length = 3,
					spread = 170,
					speed = 40,
					life = 0.25,
					c = "glow",
				}
			),
			L(
				"dust",
				0,
				{
					at = "ground_front",
					n = 0,
					count = 6,
					size = 3,
					speed = 6,
					life = 0.6,
					c = "secondary",
				}
			),
		}),
		release = P(nil, {
			L(
				"ring",
				0,
				{ at = "self", radius = 5, flat = 0, life = 0.3, c = "glow", c2 = "primary" }
			),
			L(
				"ring",
				0.08,
				{ at = "self", radius = 7, flat = 0, life = 0.3, c = "glow", c2 = "primary" }
			),
			L(
				"ring",
				0.16,
				{ at = "self", radius = 9, flat = 0, life = 0.3, c = "glow", c2 = "primary" }
			),
			L(
				"slash",
				0,
				{
					at = "self",
					length = 14,
					width = 0.3,
					roll = 90,
					life = 0.2,
					c = "primary",
					c2 = "white",
					lift = 1.5,
				}
			),
			L(
				"slash",
				0.1,
				{
					at = "self",
					length = 12.5,
					width = 0.3,
					roll = 70,
					life = 0.2,
					c = "primary",
					c2 = "white",
					lift = 1.7,
				}
			),
			L(
				"slash",
				0.2,
				{
					at = "self",
					length = 13.5,
					width = 0.3,
					roll = -70,
					life = 0.2,
					c = "primary",
					c2 = "white",
					lift = 1.1,
				}
			),
			L(
				"streaks",
				0,
				{
					at = "self",
					count = 30,
					length = 5,
					spread = 170,
					speed = 80,
					life = 0.3,
					c = "glow",
				}
			),
			L(
				"dust",
				0,
				{
					at = "ground_front",
					n = 0,
					count = 10,
					size = 4,
					speed = 9,
					life = 0.7,
					c = "secondary",
				}
			),
		}),
		impact = P(nil, {
			L(
				"ring",
				0,
				{ at = "self", radius = 10, flat = 0, life = 0.35, c = "glow", c2 = "primary" }
			),
			L(
				"sparks",
				0,
				{
					at = "self",
					count = 32,
					speed = 58,
					spread = 160,
					life = 0.36,
					c = "primary",
					c2 = "white",
				}
			),
			L("flash", 0, { at = "self", size = 9, life = 0.15, c = "white", c2 = "glow" }),
			L("shake", 0, { power = 0.4, life = 0.22 }),
			L("shock", 0.03, { at = "ground_front", n = 0, radius = 11 }),
			L("debris", 0.05, { at = "ground_front", n = 0, count = 20, power = 30 }),
			L(
				"ring",
				0.06,
				{ at = "self", radius = 6, flat = 0, life = 0.3, c = "secondary", c2 = "white" }
			),
			L(
				"streaks",
				0.02,
				{
					at = "self",
					count = 20,
					length = 4,
					spread = 170,
					speed = 70,
					life = 0.3,
					c = "glow",
				}
			),
			L(
				"dust",
				0.08,
				{
					at = "ground_front",
					n = 0,
					count = 14,
					size = 4.5,
					speed = 12,
					life = 1,
					c = "secondary",
				}
			),
			L("light", 0.02, { at = "self", range = 14, brightness = 3, life = 0.3, c = "glow" }),
			L("tint", 0, { strength = 0.2, life = 0.3, c = "primary" }),
		}),
	},
	-- Rafale : cinq coups croisés en éventail.
	flurry = {
		cast = P(nil, {
			L(
				"sparks",
				0,
				{
					at = "tip",
					count = 9,
					speed = 22,
					spread = 75,
					life = 0.22,
					c = "glow",
					c2 = "primary",
				}
			),
			L(
				"ring",
				0,
				{
					at = "front",
					n = 0,
					radius = 4,
					flat = 0,
					life = 0.22,
					c = "glow",
					c2 = "primary",
				}
			),
			L("light", 0, { at = "tip", range = 11, brightness = 2.2, life = 0.26, c = "glow" }),
		}),
		release = P(nil, {
			L(
				"slash",
				0,
				{
					at = "front",
					n = 3,
					length = 10,
					width = 0.24,
					roll = 40,
					life = 0.13,
					c = "primary",
					c2 = "white",
				}
			),
			L(
				"slash",
				0.07,
				{
					at = "front",
					n = 3,
					length = 10,
					width = 0.24,
					roll = -40,
					life = 0.13,
					c = "primary",
					c2 = "white",
				}
			),
			L(
				"slash",
				0.14,
				{
					at = "front",
					n = 3,
					length = 10,
					width = 0.24,
					roll = 75,
					life = 0.13,
					c = "primary",
					c2 = "white",
				}
			),
			L(
				"slash",
				0.21,
				{
					at = "front",
					n = 3,
					length = 10,
					width = 0.24,
					roll = -75,
					life = 0.13,
					c = "primary",
					c2 = "white",
				}
			),
			L(
				"slash",
				0.28,
				{
					at = "front",
					n = 3,
					length = 11.5,
					width = 0.28,
					roll = 40,
					life = 0.15,
					c = "primary",
					c2 = "white",
				}
			),
			L(
				"sparks",
				0,
				{
					at = "tip",
					count = 12,
					speed = 56,
					spread = 70,
					life = 0.22,
					c = "primary",
					c2 = "white",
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
					c = "primary",
					c2 = "white",
				}
			),
			L("debris", 0, { at = "ground_target", count = 10, power = 22 }),
			L("shock", 0.04, { at = "ground_target", radius = 7 }),
			L("shake", 0, { power = 0.25, life = 0.12 }),
			L("light", 0, { at = "target", range = 18, brightness = 3.2, life = 0.2, c = "glow" }),
		}),
	},
	-- Lancer de boule : onde projetée au sol.
	wave = {
		cast = P(nil, {
			L(
				"sparks",
				0,
				{
					at = "tip",
					count = 11,
					speed = 24,
					spread = 85,
					life = 0.24,
					c = "glow",
					c2 = "primary",
				}
			),
			L("charge", 0, { life = 0.4 }),
			L("light", 0, { at = "tip", range = 11, brightness = 2.2, life = 0.27, c = "glow" }),
		}),
		release = P(nil, {
			L("wave", 0, { range = 22, width = 5, speed = 80 }),
			L(
				"slash",
				0,
				{
					at = "front",
					n = 4,
					length = 14,
					width = 0.34,
					roll = 0,
					life = 0.24,
					c = "primary",
					c2 = "white",
				}
			),
			L(
				"ring",
				0.04,
				{ at = "front", n = 2, radius = 5, flat = 0, life = 0.3, c = "glow", c2 = "primary" }
			),
			L("debris", 0.03, { at = "ground_front", n = 1, count = 12, power = 22 }),
		}),
		impact = P(nil, {
			L("flash", 0, { at = "target", size = 9, life = 0.15, c = "white", c2 = "glow" }),
			L("shock", 0, { at = "ground_target", radius = 10 }),
			L("debris", 0, { at = "ground_target", count = 18, power = 28 }),
			L(
				"ring",
				0.02,
				{ at = "target", radius = 5.5, flat = 0, life = 0.32, c = "secondary", c2 = "glow" }
			),
			L(
				"sparks",
				0,
				{
					at = "target",
					count = 24,
					speed = 58,
					spread = 100,
					life = 0.32,
					c = "primary",
					c2 = "white",
				}
			),
			L("shake", 0, { power = 0.35, life = 0.16 }),
			L("hitstop", 0, { life = 0.1 }),
		}),
	},
	-- Frappe chargée : la boule est ramenée en arrière, puis s'écrase.
	charged_strike = {
		cast = P(nil, {
			L("charge", 0, { life = 0.5 }),
			L("circle", 0, { at = "ground_front", n = 5, radius = 6, life = 0.75, c = "primary" }),
			L("vignette", 0, { strength = 0.32, life = 0.55 }),
			L("light", 0, { at = "tip", range = 13, brightness = 2.6, life = 0.42, c = "glow" }),
			L("fov", 0, { amount = -5, life = 0.3 }),
		}),
		release = P(nil, {
			L("flash", 0, { at = "tip", size = 8, life = 0.15, c = "white", c2 = "glow" }),
			L("fov", 0, { amount = 8, life = 0.26 }),
			L(
				"ring",
				0,
				{ at = "front", n = 1, radius = 4, flat = 0, life = 0.25, c = "glow", c2 = "white" }
			),
			L(
				"ring",
				0.06,
				{
					at = "front",
					n = 1,
					radius = 7,
					flat = 0,
					life = 0.28,
					c = "glow",
					c2 = "primary",
				}
			),
			L(
				"slash",
				0,
				{
					at = "front",
					n = 4.2,
					length = 15,
					width = 0.42,
					roll = 90,
					life = 0.26,
					c = "primary",
					c2 = "white",
					lift = 2.8,
				}
			),
		}),
		impact = P(nil, {
			L("shock", 0, { at = "ground_front", n = 5, radius = 13 }),
			L("fissure", 0, { at = "ground_front", n = 4, length = 17, branches = 8 }),
			L("debris", 0, { at = "ground_front", n = 5, count = 32, power = 36 }),
			L(
				"dust",
				0,
				{
					at = "ground_front",
					n = 5,
					count = 20,
					size = 6,
					speed = 15,
					life = 1,
					c = "secondary",
				}
			),
			L(
				"flash",
				0,
				{ at = "ground_front", n = 5, size = 12, life = 0.19, c = "white", c2 = "glow" }
			),
			L(
				"light",
				0,
				{ at = "ground_front", n = 5, range = 32, brightness = 5, life = 0.3, c = "glow" }
			),
			L("shake", 0, { power = 0.5, life = 0.28 }),
			L("hitstop", 0, { life = 0.12 }),
		}),
	},
	-- Relevé : la boule remonte en diagonale, traînée ascendante.
	rising = {
		cast = P(nil, {
			L(
				"sparks",
				0,
				{
					at = "tip",
					count = 7,
					speed = 22,
					spread = 65,
					life = 0.22,
					c = "glow",
					c2 = "primary",
				}
			),
			L(
				"ring",
				0,
				{
					at = "front",
					n = 0,
					radius = 4,
					flat = 0,
					life = 0.22,
					c = "glow",
					c2 = "primary",
				}
			),
			L("light", 0, { at = "tip", range = 12, brightness = 2.2, life = 0.28, c = "glow" }),
		}),
		release = P(nil, {
			L(
				"slash",
				0,
				{
					at = "front",
					n = 2.8,
					length = 12,
					width = 0.34,
					roll = 80,
					lift = 2.4,
					life = 0.21,
					c = "primary",
					c2 = "white",
				}
			),
			L(
				"ring",
				0.02,
				{
					at = "front",
					n = 1,
					radius = 5,
					flat = 0,
					life = 0.26,
					c = "glow",
					c2 = "primary",
				}
			),
			L(
				"sparks",
				0,
				{
					at = "tip",
					count = 16,
					speed = 42,
					spread = 42,
					gravity = 10,
					life = 0.3,
					c = "glow",
					c2 = "primary",
				}
			),
			L("flash", 0, { at = "tip", size = 4, life = 0.09, c = "white", c2 = "glow" }),
		}),
		impact = P(nil, {
			L("flash", 0, { at = "target", size = 6.5, life = 0.15, c = "white", c2 = "glow" }),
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
					c = "primary",
					c2 = "white",
				}
			),
			L("debris", 0, { at = "ground_target", count = 8, power = 20 }),
			L("shock", 0, { at = "ground_target", radius = 6 }),
			L("shake", 0, { power = 0.2, life = 0.15 }),
			L(
				"dust",
				0,
				{ at = "ground_target", count = 6, size = 3, speed = 6, life = 0.5, c = "secondary" }
			),
		}),
	},
	-- Percée : estoc droit, la boule file dans l'axe.
	pierce = {
		cast = P(nil, {
			L(
				"sparks",
				0,
				{
					at = "tip",
					count = 9,
					speed = 20,
					spread = 45,
					life = 0.22,
					c = "glow",
					c2 = "primary",
				}
			),
			L("charge", 0, { life = 0.34 }),
			L("light", 0, { at = "tip", range = 11, brightness = 2.2, life = 0.27, c = "glow" }),
		}),
		release = P(nil, {
			L(
				"slash",
				0,
				{
					at = "front",
					n = 4.5,
					length = 13,
					width = 0.2,
					roll = 0,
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
					n = 1,
					count = 16,
					length = 5,
					spread = 12,
					speed = 120,
					life = 0.22,
					c = "glow",
				}
			),
			L(
				"ring",
				0.1,
				{
					at = "front",
					n = 8,
					radius = 3.5,
					flat = 0,
					life = 0.24,
					c = "glow",
					c2 = "primary",
				}
			),
			L("flash", 0, { at = "tip", size = 3, life = 0.08, c = "white", c2 = "glow" }),
		}),
		impact = P(nil, {
			L("flash", 0, { at = "target", size = 7.5, life = 0.15, c = "white", c2 = "glow" }),
			L(
				"shards",
				0,
				{ at = "target", count = 12, length = 3.5, speed = 40, life = 0.4, c = "glow" }
			),
			L("debris", 0, { at = "ground_target", count = 10, power = 24 }),
			L("shock", 0.02, { at = "ground_target", radius = 7 }),
			L(
				"sparks",
				0,
				{
					at = "target",
					count = 16,
					speed = 54,
					spread = 44,
					life = 0.28,
					c = "primary",
					c2 = "white",
				}
			),
			L("shake", 0, { power = 0.3, life = 0.15 }),
			L("hitstop", 0, { life = 0.09 }),
		}),
	},
}
