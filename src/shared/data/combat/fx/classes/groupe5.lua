--!strict
-- Mises en scène des compétences de classe : une entrée par famille de motif (VfxMotifs), et
-- « famille_big » pour les compétences lourdes et les ultimes. cast = préparation (sur le lanceur),
-- impact = arrivée (sur la cible). Généré par tools/vfx/classes_fx.py puis retravaillé.
local FxDsl = require("../../FxDsl")
local P, L = FxDsl.P, FxDsl.L

return {
	chaines = {
		cast = P(nil, {
			L(
				"ring",
				0,
				{ at = "self", radius = 9.1, life = 0.5, flat = 1, c = "primary", c2 = "glow" }
			),
			L(
				"ring",
				0.1,
				{ at = "self", radius = 6.37, life = 0.45, flat = 0, c = "secondary", c2 = "white" }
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
					count = 8,
					size = 4.3,
					speed = 12,
					life = 0.6,
					c = "secondary",
				}
			),
		}),
		impact = P(nil, {
			L("flash", 0, { at = "target", size = 9.3, life = 0.16, c = "white", c2 = "glow" }),
			L(
				"ring",
				0,
				{ at = "target", radius = 10.4, life = 0.4, flat = 1, c = "primary", c2 = "glow" }
			),
			L(
				"ring",
				0.07,
				{
					at = "target",
					radius = 7.28,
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
			L("light", 0, { at = "target", range = 28.8, brightness = 4, life = 0.3, c = "glow" }),
			L(
				"dust",
				0.08,
				{
					at = "ground_target",
					count = 10,
					size = 4.6,
					speed = 12,
					life = 0.7,
					c = "secondary",
				}
			),
			L("shake", 0, { power = 0.286, life = 0.22 }),
			L("hitstop", 0, { life = 0.06 }),
			L(
				"ring",
				0.03,
				{ at = "target", radius = 8, life = 0.4, flat = 0, c = "secondary", c2 = "white" }
			),
		}),
	},
	chaines_big = {
		cast = P(nil, {
			L(
				"ring",
				0,
				{ at = "self", radius = 11.83, life = 0.5, flat = 1, c = "primary", c2 = "glow" }
			),
			L(
				"ring",
				0.1,
				{ at = "self", radius = 8.281, life = 0.45, flat = 0, c = "secondary", c2 = "white" }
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
					count = 8,
					size = 4.3,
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
					radius = 14.196,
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
			L("flash", 0, { at = "target", size = 13.3, life = 0.16, c = "white", c2 = "glow" }),
			L(
				"ring",
				0,
				{ at = "target", radius = 15.6, life = 0.4, flat = 1, c = "primary", c2 = "glow" }
			),
			L(
				"ring",
				0.07,
				{
					at = "target",
					radius = 10.92,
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
			L("light", 0, { at = "target", range = 38.8, brightness = 6, life = 0.3, c = "glow" }),
			L(
				"dust",
				0.08,
				{
					at = "ground_target",
					count = 10,
					size = 4.6,
					speed = 12,
					life = 0.7,
					c = "secondary",
				}
			),
			L("shake", 0, { power = 0.466, life = 0.22 }),
			L("hitstop", 0, { life = 0.1 }),
			L("vignette", 0.05, { strength = 0.45, life = 0.6 }),
			L(
				"ring",
				0.14,
				{
					at = "ground_target",
					radius = 18.72,
					life = 0.6,
					flat = 1,
					c = "secondary",
					c2 = "white",
				}
			),
			L(
				"ring",
				0.03,
				{ at = "target", radius = 8, life = 0.4, flat = 0, c = "secondary", c2 = "white" }
			),
		}),
	},
	estoc = {
		cast = P(nil, {
			L("afterimage", 0, {}),
			L(
				"streaks",
				0,
				{
					at = "self",
					count = 23,
					length = 6,
					spread = 53,
					speed = 95,
					life = 0.18,
					c = "glow",
				}
			),
			L(
				"circle",
				0.02,
				{ at = "ground_front", n = 0, radius = 6.265, life = 0.5, c = "primary" }
			),
			L("light", 0, { at = "self", range = 20, brightness = 3, life = 0.2, c = "glow" }),
		}),
		impact = P(nil, {
			L("flash", 0, { at = "target", size = 9, life = 0.16, c = "white", c2 = "glow" }),
			L("cross", 0, { at = "target", length = 20, life = 0.3, c = "primary", c2 = "white" }),
			L(
				"slash",
				0,
				{
					at = "target",
					length = 22,
					width = 0.35,
					roll = -30,
					life = 0.2,
					c = "glow",
					c2 = "white",
				}
			),
			L(
				"shards",
				0.02,
				{ at = "target", count = 14, length = 5, speed = 44, life = 0.4, c = "primary" }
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
				"streaks",
				0,
				{
					at = "front",
					n = 4,
					count = 10,
					length = 7,
					spread = 8,
					speed = 130,
					life = 0.2,
					c = "white",
				}
			),
		}),
	},
	estoc_big = {
		cast = P(nil, {
			L("afterimage", 0, {}),
			L(
				"streaks",
				0,
				{
					at = "self",
					count = 23,
					length = 6,
					spread = 53,
					speed = 95,
					life = 0.18,
					c = "glow",
				}
			),
			L(
				"circle",
				0.02,
				{ at = "ground_front", n = 0, radius = 8.144, life = 0.5, c = "primary" }
			),
			L("light", 0, { at = "self", range = 20, brightness = 3, life = 0.2, c = "glow" }),
			L("vignette", 0, { strength = 0.4, life = 0.7 }),
			L(
				"ring",
				0.12,
				{
					at = "front",
					n = 0,
					radius = 13.962,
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
			L("cross", 0, { at = "target", length = 20, life = 0.3, c = "primary", c2 = "white" }),
			L(
				"slash",
				0,
				{
					at = "target",
					length = 22,
					width = 0.35,
					roll = 30,
					life = 0.2,
					c = "glow",
					c2 = "white",
				}
			),
			L(
				"shards",
				0.02,
				{ at = "target", count = 22, length = 5, speed = 44, life = 0.4, c = "primary" }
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
				{ at = "ground_target", radius = 18, life = 0.6, flat = 1, c = "glow", c2 = "white" }
			),
			L(
				"streaks",
				0,
				{
					at = "front",
					n = 4,
					count = 10,
					length = 7,
					spread = 8,
					speed = 130,
					life = 0.2,
					c = "white",
				}
			),
		}),
	},
	runes = {
		cast = P(nil, {
			L(
				"circle",
				0,
				{ at = "ground_front", n = 3, radius = 9.4, life = 1.1, c = "secondary" }
			),
			L("summon", 0.1, { radius = 9.4, count = 6 }),
			L("vignette", 0, { strength = 0.35, life = 0.5 }),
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
			L("flash", 0, { at = "target", size = 9.3, life = 0.16, c = "white", c2 = "glow" }),
			L("shock", 0, { at = "ground_target", radius = 10.4 }),
			L("fissure", 0, { at = "ground_target", length = 18.6, branches = 5 }),
			L("debris", 0.03, { at = "ground_target", count = 18, power = 38.8 }),
			L(
				"ring",
				0.05,
				{
					at = "ground_target",
					radius = 8.32,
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
			L("light", 0, { at = "target", range = 28.8, brightness = 4, life = 0.3, c = "glow" }),
			L(
				"dust",
				0.08,
				{
					at = "ground_target",
					count = 10,
					size = 4.6,
					speed = 12,
					life = 0.7,
					c = "secondary",
				}
			),
			L("shake", 0, { power = 0.286, life = 0.22 }),
			L("hitstop", 0, { life = 0.06 }),
			L(
				"cross",
				0.02,
				{ at = "ground_target", length = 18, life = 0.45, c = "secondary", c2 = "white" }
			),
		}),
	},
	runes_big = {
		cast = P(nil, {
			L(
				"circle",
				0,
				{ at = "ground_front", n = 3, radius = 12.22, life = 1.1, c = "secondary" }
			),
			L("summon", 0.1, { radius = 11, count = 6 }),
			L("vignette", 0, { strength = 0.35, life = 0.5 }),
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
					at = "ground_front",
					n = 0,
					radius = 14.664,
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
			L("flash", 0, { at = "target", size = 13.3, life = 0.16, c = "white", c2 = "glow" }),
			L("shock", 0, { at = "ground_target", radius = 15.6 }),
			L("fissure", 0, { at = "ground_target", length = 18.6, branches = 7 }),
			L("debris", 0.03, { at = "ground_target", count = 26, power = 38.8 }),
			L(
				"ring",
				0.05,
				{
					at = "ground_target",
					radius = 12.48,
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
			L("light", 0, { at = "target", range = 38.8, brightness = 6, life = 0.3, c = "glow" }),
			L(
				"dust",
				0.08,
				{
					at = "ground_target",
					count = 10,
					size = 4.6,
					speed = 12,
					life = 0.7,
					c = "secondary",
				}
			),
			L("shake", 0, { power = 0.466, life = 0.22 }),
			L("hitstop", 0, { life = 0.1 }),
			L("vignette", 0.05, { strength = 0.45, life = 0.6 }),
			L(
				"ring",
				0.14,
				{
					at = "ground_target",
					radius = 18.72,
					life = 0.6,
					flat = 1,
					c = "secondary",
					c2 = "white",
				}
			),
			L(
				"cross",
				0.02,
				{ at = "ground_target", length = 18, life = 0.45, c = "secondary", c2 = "white" }
			),
		}),
	},
}
