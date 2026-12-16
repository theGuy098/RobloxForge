--!strict
-- Lances : portée et estoc. Traits longs et fins, anneau en tête de pointe, éclats à l'impact.
-- Référence de méthode : epees.lua et docs/vfx_sfx/fx_directions.md.

local FxDsl = require("../FxDsl")
local L, P = FxDsl.L, FxDsl.P

return {
	-- Coup 1 : estoc droit.
	m1_1 = {
		swing = P("net", {
			L(
				"slash",
				0,
				{
					at = "front",
					n = 3,
					length = 14,
					width = 0.22,
					roll = 0,
					life = 0.2,
					c = "primary",
					c2 = "white",
				}
			),
			L(
				"ring",
				0,
				{
					at = "front",
					n = 6,
					radius = 2.5,
					flat = 0,
					life = 0.3,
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
					count = 6,
					length = 4,
					spread = 10,
					speed = 70,
					life = 0.14,
					c = "glow",
				}
			),
		}),
		hit = P(nil, {
			L("flash", 0, { at = "target", size = 4, life = 0.12, c = "white", c2 = "glow" }),
			L(
				"slash",
				0,
				{
					at = "target",
					length = 5,
					width = 0.16,
					roll = 0,
					life = 0.14,
					c = "primary",
					c2 = "white",
				}
			),
			L(
				"shards",
				0,
				{
					at = "target",
					count = 8,
					length = 3.5,
					speed = 34,
					life = 0.4,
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
					spread = 30,
					life = 0.22,
					c = "glow",
					c2 = "primary",
				}
			),
		}),
	},
	-- Coup 2 : estoc rapide, un peu plus bas.
	m1_2 = {
		swing = P("net", {
			L(
				"slash",
				0,
				{
					at = "front",
					n = 3,
					length = 13,
					width = 0.22,
					roll = 6,
					lift = 0.6,
					life = 0.18,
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
					count = 8,
					length = 4,
					spread = 10,
					speed = 80,
					life = 0.14,
					c = "glow",
				}
			),
			L("flash", 0, { at = "tip", size = 2.5, life = 0.08, c = "white", c2 = "glow" }),
		}),
		hit = P(nil, {
			L("flash", 0, { at = "target", size = 3.5, life = 0.1, c = "white", c2 = "glow" }),
			L(
				"sparks",
				0,
				{ at = "target", count = 12, spread = 30, life = 0.22, c = "glow", c2 = "primary" }
			),
			L(
				"slash",
				0,
				{
					at = "target",
					length = 5,
					width = 0.16,
					roll = 6,
					life = 0.14,
					c = "primary",
					c2 = "white",
				}
			),
			L("shake", 0, { power = 0.08, life = 0.08 }),
		}),
	},
	-- Coup 3 : balayage latéral.
	m1_3 = {
		swing = P("onde", {
			L(
				"slash",
				0,
				{
					at = "front",
					n = 3,
					length = 14,
					width = 0.22,
					roll = 60,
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
					n = 4,
					radius = 5,
					flat = 0,
					life = 0.25,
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
					count = 6,
					length = 4,
					spread = 10,
					speed = 80,
					life = 0.16,
					c = "glow",
				}
			),
		}),
		hit = P(nil, {
			L("flash", 0, { at = "target", size = 4, life = 0.12, c = "white", c2 = "glow" }),
			L(
				"ring",
				0,
				{ at = "target", radius = 3.5, flat = 0, life = 0.2, c = "primary", c2 = "white" }
			),
			L(
				"sparks",
				0,
				{
					at = "target",
					count = 16,
					speed = 44,
					spread = 30,
					life = 0.26,
					c = "glow",
					c2 = "primary",
				}
			),
			L("shake", 0, { power = 0.14, life = 0.1 }),
			L("hitstop", 0, { life = 0.05 }),
		}),
	},
	-- Coup 4 (finisher) : grande percée.
	m1_4 = {
		swing = P("eclats", {
			L("afterimage", 0, {}),
			L(
				"slash",
				0,
				{
					at = "front",
					n = 3,
					length = 22,
					width = 0.3,
					roll = 0,
					life = 0.22,
					c = "primary",
					c2 = "white",
				}
			),
			L(
				"ring",
				0,
				{ at = "front", n = 6, radius = 4, flat = 0, life = 0.3, c = "glow", c2 = "primary" }
			),
			L(
				"ring",
				0.05,
				{
					at = "front",
					n = 12,
					radius = 6,
					flat = 0,
					life = 0.34,
					c = "primary",
					c2 = "glow",
				}
			),
			L(
				"streaks",
				0.02,
				{
					at = "front",
					n = 2,
					count = 14,
					length = 5,
					spread = 10,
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
				{ at = "target", length = 12, width = 0.3, life = 0.3, c = "primary", c2 = "white" }
			),
			L(
				"shards",
				0,
				{
					at = "target",
					count = 16,
					length = 4,
					speed = 40,
					life = 0.5,
					c = "primary",
					c2 = "white",
				}
			),
			L("shock", 0.02, { at = "ground_target", radius = 8 }),
			L(
				"sparks",
				0,
				{
					at = "target",
					count = 24,
					speed = 60,
					spread = 60,
					life = 0.32,
					c = "glow",
					c2 = "primary",
				}
			),
			L("light", 0, { at = "target", range = 22, brightness = 4, life = 0.2, c = "glow" }),
			L("shake", 0, { power = 0.3, life = 0.18 }),
			L("hitstop", 0, { life = 0.09 }),
		}),
	},
	-- Charge du héraut (dash_slash) : ruée en ligne droite.
	dash_slash = {
		cast = P(nil, {
			L("afterimage", 0, {}),
			L(
				"ring",
				0,
				{ at = "ground_front", n = 0, radius = 6, life = 0.3, c = "glow", c2 = "primary" }
			),
			L(
				"sparks",
				0,
				{
					at = "self",
					count = 14,
					speed = 30,
					spread = 60,
					life = 0.3,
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
					at = "front",
					n = 2,
					count = 26,
					length = 8,
					spread = 8,
					speed = 100,
					life = 0.2,
					c = "glow",
				}
			),
			L(
				"slash",
				0,
				{
					at = "front",
					n = 3,
					length = 22,
					width = 0.25,
					roll = 0,
					life = 0.22,
					c = "primary",
					c2 = "white",
				}
			),
			L(
				"ring",
				0,
				{ at = "front", n = 8, radius = 8, flat = 0, life = 0.3, c = "glow", c2 = "primary" }
			),
			L("fov", 0, { amount = 8, life = 0.2 }),
			L("tint", 0, { strength = 0.25, life = 0.25 }),
		}),
		impact = P(nil, {
			L("flash", 0, { at = "target", size = 6, life = 0.18, c = "white", c2 = "glow" }),
			L(
				"shards",
				0,
				{
					at = "target",
					count = 18,
					length = 4,
					speed = 40,
					life = 0.5,
					c = "primary",
					c2 = "white",
				}
			),
			L("shock", 0.02, { at = "ground_target", radius = 8 }),
			L(
				"cross",
				0,
				{ at = "target", length = 16, width = 0.3, life = 0.3, c = "primary", c2 = "white" }
			),
			L("shake", 0, { power = 0.3, life = 0.18 }),
			L("hitstop", 0, { life = 0.09 }),
		}),
	},
	-- Javeline plantée (leap_slam) : saut puis choc au sol.
	leap_slam = {
		cast = P(nil, {
			L(
				"circle",
				0,
				{ at = "ground_front", n = 0, radius = 7, life = 0.9, c = "glow", c2 = "primary" }
			),
			L(
				"dust",
				0,
				{
					at = "ground_front",
					count = 8,
					size = 3.5,
					speed = 9,
					life = 0.6,
					c = "secondary",
				}
			),
			L("charge", 0, { at = "self", life = 0.6, c = "glow" }),
		}),
		release = P(nil, {
			L(
				"streaks",
				0,
				{
					at = "self",
					count = 14,
					length = 4,
					spread = 10,
					speed = 90,
					life = 0.2,
					c = "glow",
				}
			),
			L("fov", 0, { amount = -4, life = 0.2 }),
			L(
				"ring",
				0,
				{ at = "ground_front", n = 0, radius = 6, life = 0.4, c = "primary", c2 = "white" }
			),
			L(
				"flash",
				0,
				{ at = "front", n = 3, size = 5, life = 0.14, c = "white", c2 = "primary" }
			),
		}),
		impact = P(nil, {
			L("shock", 0, { at = "ground_target", radius = 10 }),
			L(
				"fissure",
				0.02,
				{ at = "ground_target", length = 16, branches = 4, c = "primary", c2 = "white" }
			),
			L("debris", 0, { at = "ground_target", count = 20, power = 26, c = "primary" }),
			L(
				"dust",
				0.05,
				{
					at = "ground_target",
					count = 10,
					size = 4,
					speed = 12,
					life = 0.8,
					c = "secondary",
				}
			),
			L("flash", 0, { at = "target", size = 5, life = 0.16, c = "white", c2 = "glow" }),
			L("light", 0, { at = "target", range = 20, brightness = 3, life = 0.2, c = "glow" }),
			L("shake", 0, { power = 0.4, life = 0.2 }),
			L("hitstop", 0, { life = 0.06 }),
		}),
	},
	-- Cercle de garde (whirlwind) : trois passes de lame en rotation.
	whirlwind = {
		cast = P(nil, {
			L(
				"ring",
				0,
				{ at = "ground_front", n = 0, radius = 5, life = 0.4, c = "glow", c2 = "primary" }
			),
			L(
				"dust",
				0,
				{
					at = "ground_front",
					count = 8,
					size = 3.5,
					speed = 9,
					life = 0.6,
					c = "secondary",
				}
			),
			L(
				"sparks",
				0,
				{
					at = "self",
					count = 12,
					spread = 90,
					speed = 40,
					life = 0.28,
					c = "glow",
					c2 = "primary",
				}
			),
		}),
		release = P(nil, {
			L(
				"slash",
				0,
				{
					at = "front",
					n = 3,
					length = 15,
					width = 0.22,
					roll = 90,
					lift = 1.2,
					life = 0.2,
					c = "primary",
					c2 = "white",
				}
			),
			L(
				"slash",
				0.1,
				{
					at = "front",
					n = 3,
					length = 15,
					width = 0.22,
					roll = -90,
					lift = 1.2,
					life = 0.2,
					c = "primary",
					c2 = "white",
				}
			),
			L(
				"slash",
				0.2,
				{
					at = "front",
					n = 3,
					length = 15,
					width = 0.22,
					roll = 90,
					lift = 1.2,
					life = 0.2,
					c = "primary",
					c2 = "white",
				}
			),
			L(
				"streaks",
				0,
				{
					at = "self",
					count = 14,
					length = 4,
					spread = 170,
					speed = 90,
					life = 0.2,
					c = "glow",
				}
			),
			L("afterimage", 0, {}),
		}),
		impact = P(nil, {
			L(
				"ring",
				0,
				{ at = "target", radius = 10, flat = 0, life = 0.4, c = "primary", c2 = "glow" }
			),
			L(
				"sparks",
				0,
				{
					at = "target",
					count = 28,
					speed = 50,
					spread = 120,
					life = 0.3,
					c = "glow",
					c2 = "primary",
				}
			),
			L("shock", 0, { at = "ground_target", radius = 9 }),
			L("flash", 0, { at = "target", size = 6, life = 0.16, c = "white", c2 = "glow" }),
			L(
				"cross",
				0,
				{ at = "target", length = 14, width = 0.28, life = 0.3, c = "primary", c2 = "white" }
			),
			L(
				"shards",
				0.04,
				{
					at = "target",
					count = 10,
					length = 3,
					speed = 30,
					life = 0.4,
					c = "primary",
					c2 = "white",
				}
			),
		}),
	},
	-- Estoc en rafale (flurry) : six passes croisées.
	flurry = {
		cast = P(nil, {
			L(
				"streaks",
				0,
				{
					at = "self",
					count = 8,
					length = 3,
					spread = 10,
					speed = 60,
					life = 0.12,
					c = "glow",
				}
			),
			L(
				"sparks",
				0,
				{
					at = "tip",
					count = 6,
					spread = 30,
					speed = 30,
					life = 0.16,
					c = "glow",
					c2 = "primary",
				}
			),
			L("flash", 0, { at = "tip", size = 3, life = 0.08, c = "white", c2 = "glow" }),
		}),
		release = P(nil, {
			L(
				"slash",
				0,
				{
					at = "front",
					n = 3,
					length = 12,
					width = 0.16,
					roll = 0,
					lift = -0.5,
					life = 0.16,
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
					length = 12,
					width = 0.16,
					roll = 0,
					lift = 1.5,
					life = 0.16,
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
					length = 12,
					width = 0.16,
					roll = 0,
					lift = -0.5,
					life = 0.16,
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
					length = 12,
					width = 0.16,
					roll = 0,
					lift = 1.5,
					life = 0.16,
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
					width = 0.16,
					roll = 0,
					lift = -0.5,
					life = 0.16,
					c = "primary",
					c2 = "white",
				}
			),
			L(
				"slash",
				0.3,
				{
					at = "front",
					n = 3,
					length = 12,
					width = 0.16,
					roll = 0,
					lift = 1.5,
					life = 0.16,
					c = "primary",
					c2 = "white",
				}
			),
			L(
				"streaks",
				0,
				{
					at = "front",
					n = 2,
					count = 10,
					length = 4,
					spread = 10,
					speed = 90,
					life = 0.16,
					c = "glow",
				}
			),
		}),
		impact = P(nil, {
			L("flash", 0, { at = "target", size = 5, life = 0.14, c = "white", c2 = "glow" }),
			L(
				"sparks",
				0,
				{
					at = "target",
					count = 22,
					speed = 40,
					spread = 80,
					life = 0.3,
					c = "glow",
					c2 = "primary",
				}
			),
			L(
				"cross",
				0,
				{ at = "target", length = 8, width = 0.2, life = 0.22, c = "primary", c2 = "white" }
			),
			L(
				"shards",
				0,
				{
					at = "target",
					count = 10,
					length = 3,
					speed = 34,
					life = 0.4,
					c = "primary",
					c2 = "white",
				}
			),
			L(
				"ring",
				0.03,
				{ at = "target", radius = 4, flat = 0, life = 0.25, c = "glow", c2 = "primary" }
			),
			L(
				"streaks",
				0.02,
				{
					at = "target",
					count = 10,
					length = 4,
					spread = 10,
					speed = 70,
					life = 0.18,
					c = "glow",
				}
			),
		}),
	},
	-- Javeline lancée (wave) : onde étroite projetée vers l'avant.
	wave = {
		cast = P(nil, {
			L(
				"ring",
				0,
				{ at = "ground_front", n = 0, radius = 5, life = 0.3, c = "glow", c2 = "primary" }
			),
			L(
				"dust",
				0,
				{ at = "ground_front", count = 6, size = 3, speed = 8, life = 0.5, c = "secondary" }
			),
			L("charge", 0, { at = "self", life = 0.3, c = "glow" }),
		}),
		release = P(nil, {
			L(
				"wave",
				0,
				{
					at = "front",
					n = 2,
					range = 26,
					width = 3,
					speed = 110,
					c = "primary",
					c2 = "white",
				}
			),
			L(
				"slash",
				0,
				{
					at = "front",
					n = 3,
					length = 18,
					width = 0.2,
					roll = 0,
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
					count = 16,
					length = 4,
					spread = 10,
					speed = 90,
					life = 0.18,
					c = "glow",
				}
			),
			L("fov", 0, { amount = 5, life = 0.2 }),
		}),
		impact = P(nil, {
			L(
				"ring",
				0,
				{ at = "target", radius = 6, flat = 0, life = 0.3, c = "primary", c2 = "glow" }
			),
			L("flash", 0, { at = "target", size = 5, life = 0.14, c = "white", c2 = "glow" }),
			L(
				"shards",
				0,
				{
					at = "target",
					count = 14,
					length = 3.5,
					speed = 34,
					life = 0.45,
					c = "primary",
					c2 = "white",
				}
			),
			L(
				"sparks",
				0,
				{
					at = "target",
					count = 16,
					speed = 40,
					spread = 50,
					life = 0.3,
					c = "glow",
					c2 = "primary",
				}
			),
			L(
				"cross",
				0,
				{
					at = "target",
					length = 12,
					width = 0.22,
					life = 0.26,
					c = "primary",
					c2 = "white",
				}
			),
			L(
				"dust",
				0.05,
				{
					at = "ground_target",
					count = 8,
					size = 3.5,
					speed = 9,
					life = 0.6,
					c = "secondary",
				}
			),
		}),
	},
	-- Frappe chargée (charged_strike) : charge, puis coupe lourde et éruption au sol.
	charged_strike = {
		cast = P(nil, {
			L("charge", 0, { at = "self", life = 0.6, c = "glow" }),
			L(
				"circle",
				0,
				{ at = "ground_front", n = 0, radius = 7, life = 1, c = "glow", c2 = "primary" }
			),
			L("vignette", 0, { strength = 0.3, life = 0.5 }),
			L("light", 0, { at = "self", c = "glow" }),
		}),
		release = P(nil, {
			L("flash", 0, { at = "tip", size = 8, life = 0.16, c = "white", c2 = "glow" }),
			L("fov", 0, { amount = 8, life = 0.22 }),
			L(
				"slash",
				0,
				{
					at = "front",
					n = 3,
					length = 20,
					width = 0.22,
					roll = 80,
					lift = 3,
					life = 0.22,
					c = "primary",
					c2 = "white",
				}
			),
			L(
				"ring",
				0,
				{ at = "front", n = 4, radius = 5, flat = 0, life = 0.3, c = "glow", c2 = "primary" }
			),
		}),
		impact = P(nil, {
			L("shock", 0, { at = "ground_target", radius = 12 }),
			L(
				"fissure",
				0.02,
				{ at = "ground_target", length = 18, branches = 5, c = "primary", c2 = "white" }
			),
			L("debris", 0, { at = "ground_target", count = 18, power = 26, c = "primary" }),
			L("flash", 0, { at = "target", size = 10, life = 0.18, c = "white", c2 = "glow" }),
			L("light", 0, { at = "target", brightness = 5, life = 0.2, c = "glow" }),
			L("shake", 0, { power = 0.45, life = 0.22 }),
			L("hitstop", 0, { life = 0.12 }),
		}),
	},
	-- Coup ascendant (rising) : trait qui remonte, éclats qui retombent.
	rising = {
		cast = P(nil, {
			L(
				"dust",
				0,
				{ at = "ground_front", count = 8, size = 3, speed = 8, life = 0.6, c = "secondary" }
			),
			L(
				"sparks",
				0,
				{
					at = "self",
					count = 10,
					speed = 25,
					spread = 40,
					gravity = -10,
					life = 0.3,
					c = "glow",
					c2 = "primary",
				}
			),
			L(
				"circle",
				0,
				{ at = "ground_front", n = 0, radius = 4, life = 0.5, c = "glow", c2 = "primary" }
			),
		}),
		release = P(nil, {
			L(
				"slash",
				0,
				{
					at = "front",
					n = 3,
					length = 12,
					width = 0.2,
					roll = 80,
					lift = 2.2,
					life = 0.2,
					c = "primary",
					c2 = "white",
				}
			),
			L(
				"sparks",
				0,
				{
					at = "self",
					count = 14,
					speed = 40,
					spread = 40,
					gravity = 10,
					life = 0.3,
					c = "glow",
					c2 = "primary",
				}
			),
			L(
				"streaks",
				0.02,
				{
					at = "self",
					count = 12,
					length = 4,
					spread = 10,
					speed = 80,
					life = 0.2,
					c = "glow",
				}
			),
			L(
				"flash",
				0.02,
				{ at = "front", n = 2, size = 4, life = 0.12, c = "white", c2 = "glow" }
			),
		}),
		impact = P(nil, {
			L("flash", 0, { at = "target", size = 5, life = 0.14, c = "white", c2 = "glow" }),
			L(
				"sparks",
				0,
				{
					at = "target",
					count = 20,
					speed = 40,
					spread = 50,
					life = 0.3,
					c = "glow",
					c2 = "primary",
				}
			),
			L(
				"shards",
				0,
				{
					at = "target",
					count = 12,
					length = 3.5,
					speed = 34,
					life = 0.4,
					c = "primary",
					c2 = "white",
				}
			),
			L(
				"cross",
				0,
				{ at = "target", length = 12, width = 0.3, life = 0.24, c = "primary", c2 = "white" }
			),
			L(
				"ring",
				0,
				{ at = "target", radius = 4, flat = 0, life = 0.25, c = "glow", c2 = "primary" }
			),
			L("shake", 0, { power = 0.2, life = 0.18 }),
		}),
	},
	-- Estoc perçant (pierce) : pointe fine, anneau en tête, impact sec.
	pierce = {
		cast = P(nil, {
			L("charge", 0, { at = "self", life = 0.4, c = "glow" }),
			L(
				"ring",
				0,
				{ at = "front", n = 4, radius = 3, flat = 0, life = 0.2, c = "glow", c2 = "primary" }
			),
			L(
				"streaks",
				0,
				{
					at = "self",
					count = 10,
					length = 3,
					spread = 8,
					speed = 50,
					life = 0.14,
					c = "glow",
				}
			),
		}),
		release = P(nil, {
			L(
				"slash",
				0,
				{
					at = "front",
					n = 3,
					length = 20,
					width = 0.14,
					roll = 0,
					life = 0.22,
					c = "primary",
					c2 = "white",
				}
			),
			L(
				"streaks",
				0,
				{
					at = "front",
					n = 2,
					count = 20,
					length = 4,
					spread = 6,
					speed = 100,
					life = 0.18,
					c = "glow",
				}
			),
			L(
				"ring",
				0,
				{
					at = "front",
					n = 10,
					radius = 4,
					flat = 0,
					life = 0.3,
					c = "glow",
					c2 = "primary",
				}
			),
			L("fov", 0, { amount = 6, life = 0.2 }),
		}),
		impact = P(nil, {
			L("flash", 0, { at = "target", size = 7, life = 0.14, c = "white", c2 = "glow" }),
			L(
				"shards",
				0,
				{
					at = "target",
					count = 18,
					length = 3.5,
					speed = 36,
					life = 0.45,
					c = "primary",
					c2 = "white",
				}
			),
			L(
				"sparks",
				0,
				{
					at = "target",
					count = 18,
					speed = 40,
					spread = 40,
					life = 0.28,
					c = "glow",
					c2 = "primary",
				}
			),
			L("shock", 0, { at = "ground_target", radius = 6 }),
			L("shake", 0, { power = 0.3, life = 0.18 }),
			L("hitstop", 0, { life = 0.09 }),
		}),
	},
}
