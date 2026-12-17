--!strict
-- Mises en scène des compétences de classe : une entrée par famille de motif (VfxMotifs), et
-- « famille_big » pour les compétences lourdes et les ultimes. cast = préparation (sur le lanceur),
-- impact = arrivée (sur la cible). Généré par tools/vfx/classes_fx.py puis retravaillé.
local FxDsl = require("../../FxDsl")
local P, L = FxDsl.P, FxDsl.L

return {
	soin = {
		cast = P(nil, {
			L("circle", 0, { at = "ground_front", n = 3, radius = 8.35, life = 1.1, c = "glow" }),
			L("summon", 0.1, { radius = 8.35, count = 5 }),
			L("vignette", 0, { strength = 0.25, life = 0.5 }),
			L(
				"sparks",
				0.1,
				{
					at = "ground_front",
					n = 3,
					count = 14,
					speed = 20,
					spread = 90,
					life = 0.5,
					gravity = -10,
					c = "primary",
					c2 = "white",
				}
			),
		}),
		impact = P(nil, {
			L("flash", 0, { at = "target", size = 9, life = 0.16, c = "white", c2 = "glow" }),
			L("shock", 0, { at = "ground_target", radius = 10 }),
			L("fissure", 0, { at = "ground_target", length = 18, branches = 5 }),
			L("debris", 0.03, { at = "ground_target", count = 18, power = 38 }),
			L(
				"ring",
				0.05,
				{
					at = "ground_target",
					radius = 8,
					life = 0.4,
					flat = 1,
					c = "primary",
					c2 = "glow",
				}
			),
			L(
				"sparks",
				0.03,
				{
					at = "target",
					count = 26,
					speed = 50,
					spread = 60,
					life = 0.35,
					c = "primary",
					c2 = "glow",
				}
			),
			L("light", 0, { at = "target", range = 28, brightness = 4, life = 0.3, c = "glow" }),
			L(
				"dust",
				0.08,
				{
					at = "ground_target",
					count = 10,
					size = 4.5,
					speed = 12,
					life = 0.7,
					c = "secondary",
				}
			),
			L("shake", 0, { power = 0.28, life = 0.22 }),
			L("hitstop", 0, { life = 0.06 }),
			L(
				"sparks",
				0.05,
				{
					at = "target",
					count = 22,
					speed = 18,
					spread = 120,
					life = 0.7,
					gravity = -18,
					c = "glow",
					c2 = "white",
				}
			),
		}),
	},
	soin_big = {
		cast = P(nil, {
			L("circle", 0, { at = "ground_front", n = 3, radius = 10.855, life = 1.1, c = "glow" }),
			L("summon", 0.1, { radius = 10.855, count = 5 }),
			L("vignette", 0, { strength = 0.25, life = 0.5 }),
			L(
				"sparks",
				0.1,
				{
					at = "ground_front",
					n = 3,
					count = 14,
					speed = 20,
					spread = 90,
					life = 0.5,
					gravity = -10,
					c = "primary",
					c2 = "white",
				}
			),
			L("tint", 0, { strength = 0.2, life = 0.5 }),
			L(
				"ring",
				0.12,
				{
					at = "self",
					n = 0,
					radius = 13.026,
					life = 0.6,
					flat = 1,
					c = "glow",
					c2 = "white",
				}
			),
			L(
				"light",
				0.05,
				{ at = "self", range = 34, brightness = 5, life = 0.5, c = "primary" }
			),
		}),
		impact = P(nil, {
			L("flash", 0, { at = "target", size = 13, life = 0.16, c = "white", c2 = "glow" }),
			L("shock", 0, { at = "ground_target", radius = 15 }),
			L("fissure", 0, { at = "ground_target", length = 18, branches = 7 }),
			L("debris", 0.03, { at = "ground_target", count = 26, power = 38 }),
			L(
				"ring",
				0.05,
				{
					at = "ground_target",
					radius = 12,
					life = 0.4,
					flat = 1,
					c = "primary",
					c2 = "glow",
				}
			),
			L(
				"sparks",
				0.03,
				{
					at = "target",
					count = 34,
					speed = 62,
					spread = 90,
					life = 0.35,
					c = "primary",
					c2 = "glow",
				}
			),
			L("light", 0, { at = "target", range = 38, brightness = 6, life = 0.3, c = "glow" }),
			L(
				"dust",
				0.08,
				{
					at = "ground_target",
					count = 10,
					size = 4.5,
					speed = 12,
					life = 0.7,
					c = "secondary",
				}
			),
			L("shake", 0, { power = 0.46, life = 0.22 }),
			L("hitstop", 0, { life = 0.1 }),
			L("fov", 0, { amount = 7, life = 0.3 }),
			L(
				"ring",
				0.14,
				{ at = "ground_target", radius = 18, life = 0.6, flat = 1, c = "glow", c2 = "white" }
			),
			L(
				"sparks",
				0.05,
				{
					at = "target",
					count = 22,
					speed = 18,
					spread = 120,
					life = 0.7,
					gravity = -18,
					c = "glow",
					c2 = "white",
				}
			),
		}),
	},
	trait = {
		cast = P(nil, {
			L("flash", 0, { at = "tip", size = 4.8, life = 0.14, c = "white", c2 = "glow" }),
			L(
				"sparks",
				0,
				{
					at = "tip",
					count = 14,
					speed = 40,
					spread = 75,
					life = 0.25,
					c = "primary",
					c2 = "glow",
					gravity = -6,
				}
			),
			L(
				"circle",
				0.03,
				{ at = "ground_front", n = 2, radius = 6.56, life = 0.6, c = "glow" }
			),
			L(
				"streaks",
				0.05,
				{
					at = "front",
					n = 3,
					count = 8,
					length = 3.9,
					spread = 22,
					speed = 100,
					life = 0.2,
					c = "primary",
				}
			),
		}),
		impact = P(nil, {
			L("flash", 0, { at = "target", size = 8.7, life = 0.16, c = "white", c2 = "glow" }),
			L(
				"ring",
				0,
				{ at = "target", radius = 9.6, life = 0.4, flat = 1, c = "primary", c2 = "glow" }
			),
			L(
				"ring",
				0.07,
				{ at = "target", radius = 6.72, life = 0.35, flat = 0, c = "glow", c2 = "white" }
			),
			L(
				"streaks",
				0,
				{
					at = "target",
					count = 22,
					length = 5,
					spread = 120,
					speed = 85,
					life = 0.25,
					c = "glow",
				}
			),
			L(
				"sparks",
				0.03,
				{
					at = "target",
					count = 25,
					speed = 50,
					spread = 60,
					life = 0.35,
					c = "primary",
					c2 = "glow",
				}
			),
			L("light", 0, { at = "target", range = 27.2, brightness = 4, life = 0.3, c = "glow" }),
			L(
				"dust",
				0.08,
				{
					at = "ground_target",
					count = 10,
					size = 4.4,
					speed = 12,
					life = 0.7,
					c = "secondary",
				}
			),
			L("shake", 0, { power = 0.274, life = 0.22 }),
			L("hitstop", 0, { life = 0.06 }),
			L(
				"slash",
				0,
				{
					at = "target",
					length = 20,
					width = 0.3,
					roll = 0,
					life = 0.2,
					c = "white",
					c2 = "primary",
				}
			),
		}),
	},
	trait_big = {
		cast = P(nil, {
			L("flash", 0, { at = "tip", size = 4.8, life = 0.14, c = "white", c2 = "glow" }),
			L(
				"sparks",
				0,
				{
					at = "tip",
					count = 14,
					speed = 40,
					spread = 75,
					life = 0.25,
					c = "primary",
					c2 = "glow",
					gravity = -6,
				}
			),
			L(
				"circle",
				0.03,
				{ at = "ground_front", n = 2, radius = 8.528, life = 0.6, c = "glow" }
			),
			L(
				"streaks",
				0.05,
				{
					at = "front",
					n = 3,
					count = 8,
					length = 3.9,
					spread = 22,
					speed = 100,
					life = 0.2,
					c = "primary",
				}
			),
			L("vignette", 0, { strength = 0.4, life = 0.7 }),
			L(
				"ring",
				0.12,
				{
					at = "front",
					n = 0,
					radius = 12.792,
					life = 0.6,
					flat = 1,
					c = "glow",
					c2 = "white",
				}
			),
			L(
				"light",
				0.05,
				{ at = "self", range = 34, brightness = 5, life = 0.5, c = "primary" }
			),
		}),
		impact = P(nil, {
			L("flash", 0, { at = "target", size = 12.7, life = 0.16, c = "white", c2 = "glow" }),
			L(
				"ring",
				0,
				{ at = "target", radius = 14.4, life = 0.4, flat = 1, c = "primary", c2 = "glow" }
			),
			L(
				"ring",
				0.07,
				{ at = "target", radius = 10.08, life = 0.35, flat = 0, c = "glow", c2 = "white" }
			),
			L(
				"streaks",
				0,
				{
					at = "target",
					count = 22,
					length = 5,
					spread = 160,
					speed = 85,
					life = 0.25,
					c = "glow",
				}
			),
			L(
				"sparks",
				0.03,
				{
					at = "target",
					count = 33,
					speed = 62,
					spread = 90,
					life = 0.35,
					c = "primary",
					c2 = "glow",
				}
			),
			L("light", 0, { at = "target", range = 37.2, brightness = 6, life = 0.3, c = "glow" }),
			L(
				"dust",
				0.08,
				{
					at = "ground_target",
					count = 10,
					size = 4.4,
					speed = 12,
					life = 0.7,
					c = "secondary",
				}
			),
			L("shake", 0, { power = 0.454, life = 0.22 }),
			L("hitstop", 0, { life = 0.1 }),
			L("vignette", 0.05, { strength = 0.45, life = 0.6 }),
			L(
				"ring",
				0.14,
				{
					at = "ground_target",
					radius = 17.28,
					life = 0.6,
					flat = 1,
					c = "glow",
					c2 = "white",
				}
			),
			L(
				"slash",
				0,
				{
					at = "target",
					length = 20,
					width = 0.3,
					roll = 0,
					life = 0.2,
					c = "white",
					c2 = "primary",
				}
			),
		}),
	},
	egide = {
		cast = P(nil, {
			L(
				"ring",
				0,
				{ at = "self", radius = 8.65, life = 0.5, flat = 1, c = "primary", c2 = "glow" }
			),
			L(
				"ring",
				0.1,
				{ at = "self", radius = 6.055, life = 0.45, flat = 0, c = "secondary", c2 = "white" }
			),
			L(
				"streaks",
				0.04,
				{
					at = "self",
					count = 18,
					length = 5,
					spread = 170,
					speed = 70,
					life = 0.3,
					c = "glow",
				}
			),
			L(
				"dust",
				0.05,
				{
					at = "ground_front",
					n = 0,
					count = 11,
					size = 4,
					speed = 12,
					life = 0.6,
					c = "secondary",
				}
			),
		}),
		impact = P(nil, {
			L("flash", 0, { at = "target", size = 9, life = 0.16, c = "white", c2 = "glow" }),
			L(
				"ring",
				0,
				{ at = "target", radius = 10, life = 0.4, flat = 1, c = "primary", c2 = "glow" }
			),
			L(
				"ring",
				0.07,
				{ at = "target", radius = 7, life = 0.35, flat = 0, c = "secondary", c2 = "white" }
			),
			L(
				"streaks",
				0,
				{
					at = "target",
					count = 22,
					length = 5,
					spread = 120,
					speed = 85,
					life = 0.25,
					c = "glow",
				}
			),
			L(
				"sparks",
				0.03,
				{
					at = "target",
					count = 26,
					speed = 50,
					spread = 60,
					life = 0.35,
					c = "primary",
					c2 = "glow",
				}
			),
			L("light", 0, { at = "target", range = 28, brightness = 4, life = 0.3, c = "glow" }),
			L(
				"dust",
				0.08,
				{
					at = "ground_target",
					count = 10,
					size = 4.5,
					speed = 12,
					life = 0.7,
					c = "secondary",
				}
			),
			L("shake", 0, { power = 0.28, life = 0.22 }),
			L("hitstop", 0, { life = 0.06 }),
			L(
				"ring",
				0.04,
				{ at = "self", radius = 9, life = 0.5, flat = 0, c = "secondary", c2 = "white" }
			),
		}),
	},
	egide_big = {
		cast = P(nil, {
			L(
				"ring",
				0,
				{ at = "self", radius = 11.245, life = 0.5, flat = 1, c = "primary", c2 = "glow" }
			),
			L(
				"ring",
				0.1,
				{ at = "self", radius = 7.872, life = 0.45, flat = 0, c = "secondary", c2 = "white" }
			),
			L(
				"streaks",
				0.04,
				{
					at = "self",
					count = 18,
					length = 5,
					spread = 170,
					speed = 70,
					life = 0.3,
					c = "glow",
				}
			),
			L(
				"dust",
				0.05,
				{
					at = "ground_front",
					n = 0,
					count = 11,
					size = 4,
					speed = 12,
					life = 0.6,
					c = "secondary",
				}
			),
			L("vignette", 0, { strength = 0.4, life = 0.7 }),
			L(
				"ring",
				0.12,
				{
					at = "self",
					n = 0,
					radius = 13.494,
					life = 0.6,
					flat = 1,
					c = "secondary",
					c2 = "white",
				}
			),
			L(
				"light",
				0.05,
				{ at = "self", range = 34, brightness = 5, life = 0.5, c = "primary" }
			),
		}),
		impact = P(nil, {
			L("flash", 0, { at = "target", size = 13, life = 0.16, c = "white", c2 = "glow" }),
			L(
				"ring",
				0,
				{ at = "target", radius = 15, life = 0.4, flat = 1, c = "primary", c2 = "glow" }
			),
			L(
				"ring",
				0.07,
				{
					at = "target",
					radius = 10.5,
					life = 0.35,
					flat = 0,
					c = "secondary",
					c2 = "white",
				}
			),
			L(
				"streaks",
				0,
				{
					at = "target",
					count = 22,
					length = 5,
					spread = 160,
					speed = 85,
					life = 0.25,
					c = "glow",
				}
			),
			L(
				"sparks",
				0.03,
				{
					at = "target",
					count = 34,
					speed = 62,
					spread = 90,
					life = 0.35,
					c = "primary",
					c2 = "glow",
				}
			),
			L("light", 0, { at = "target", range = 38, brightness = 6, life = 0.3, c = "glow" }),
			L(
				"dust",
				0.08,
				{
					at = "ground_target",
					count = 10,
					size = 4.5,
					speed = 12,
					life = 0.7,
					c = "secondary",
				}
			),
			L("shake", 0, { power = 0.46, life = 0.22 }),
			L("hitstop", 0, { life = 0.1 }),
			L("vignette", 0.05, { strength = 0.45, life = 0.6 }),
			L(
				"ring",
				0.14,
				{
					at = "ground_target",
					radius = 18,
					life = 0.6,
					flat = 1,
					c = "secondary",
					c2 = "white",
				}
			),
			L(
				"ring",
				0.04,
				{ at = "self", radius = 9, life = 0.5, flat = 0, c = "secondary", c2 = "white" }
			),
		}),
	},
}
