--!strict
-- Mises en scène des compétences de classe : une entrée par famille de motif (VfxMotifs), et
-- « famille_big » pour les compétences lourdes et les ultimes. cast = préparation (sur le lanceur),
-- impact = arrivée (sur la cible). Généré par tools/vfx/classes_fx.py puis retravaillé.
local FxDsl = require("../../FxDsl")
local P, L = FxDsl.P, FxDsl.L

return {
	flammes = {
		cast = P(nil, {
			L(
				"circle",
				0,
				{ at = "ground_front", n = 0, radius = 8.5, life = 0.9, c = "secondary" }
			),
			L("charge", 0, { life = 0.7 }),
			L("fov", 0, { amount = -6, life = 0.3 }),
			L(
				"dust",
				0.1,
				{
					at = "ground_front",
					n = 0,
					count = 10,
					size = 4.2,
					speed = 10,
					life = 0.7,
					c = "secondary",
				}
			),
			L(
				"light",
				0.1,
				{ at = "self", range = 25.6, brightness = 4.2, life = 0.35, c = "primary" }
			),
		}),
		impact = P(nil, {
			L("flash", 0, { at = "target", size = 9.6, life = 0.16, c = "white", c2 = "glow" }),
			L("shock", 0, { at = "ground_target", radius = 10.8 }),
			L("fissure", 0, { at = "ground_target", length = 19.2, branches = 5 }),
			L("debris", 0.03, { at = "ground_target", count = 18, power = 39.6 }),
			L(
				"ring",
				0.05,
				{
					at = "ground_target",
					radius = 8.64,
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
					count = 27,
					speed = 50,
					spread = 60,
					life = 0.35,
					c = "primary",
					c2 = "glow",
				}
			),
			L("light", 0, { at = "target", range = 29.6, brightness = 4, life = 0.3, c = "glow" }),
			L(
				"dust",
				0.08,
				{
					at = "ground_target",
					count = 10,
					size = 4.7,
					speed = 12,
					life = 0.7,
					c = "secondary",
				}
			),
			L("shake", 0, { power = 0.292, life = 0.22 }),
			L("hitstop", 0, { life = 0.06 }),
			L("scorch", 0.05, { at = "ground_target", radius = 6 }),
			L(
				"sparks",
				0.1,
				{
					at = "target",
					count = 18,
					speed = 26,
					spread = 100,
					life = 0.6,
					gravity = -14,
					c = "secondary",
					c2 = "white",
				}
			),
		}),
	},
	flammes_big = {
		cast = P(nil, {
			L(
				"circle",
				0,
				{ at = "ground_front", n = 0, radius = 11.05, life = 0.9, c = "secondary" }
			),
			L("charge", 0, { life = 0.7 }),
			L("fov", 0, { amount = -6, life = 0.3 }),
			L(
				"dust",
				0.1,
				{
					at = "ground_front",
					n = 0,
					count = 10,
					size = 4.2,
					speed = 10,
					life = 0.7,
					c = "secondary",
				}
			),
			L(
				"light",
				0.1,
				{ at = "self", range = 25.6, brightness = 4.2, life = 0.35, c = "primary" }
			),
			L("vignette", 0, { strength = 0.4, life = 0.7 }),
			L(
				"ring",
				0.12,
				{
					at = "ground_front",
					n = 0,
					radius = 13.26,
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
			L("flash", 0, { at = "target", size = 13.6, life = 0.16, c = "white", c2 = "glow" }),
			L("shock", 0, { at = "ground_target", radius = 16.2 }),
			L("fissure", 0, { at = "ground_target", length = 19.2, branches = 7 }),
			L("debris", 0.03, { at = "ground_target", count = 26, power = 39.6 }),
			L(
				"ring",
				0.05,
				{
					at = "ground_target",
					radius = 12.96,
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
					count = 35,
					speed = 62,
					spread = 90,
					life = 0.35,
					c = "primary",
					c2 = "glow",
				}
			),
			L("light", 0, { at = "target", range = 39.6, brightness = 6, life = 0.3, c = "glow" }),
			L(
				"dust",
				0.08,
				{
					at = "ground_target",
					count = 10,
					size = 4.7,
					speed = 12,
					life = 0.7,
					c = "secondary",
				}
			),
			L("shake", 0, { power = 0.472, life = 0.22 }),
			L("hitstop", 0, { life = 0.1 }),
			L("vignette", 0.05, { strength = 0.45, life = 0.6 }),
			L(
				"ring",
				0.14,
				{
					at = "ground_target",
					radius = 19.44,
					life = 0.6,
					flat = 1,
					c = "secondary",
					c2 = "white",
				}
			),
			L("scorch", 0.05, { at = "ground_target", radius = 6 }),
			L(
				"sparks",
				0.1,
				{
					at = "target",
					count = 18,
					speed = 26,
					spread = 100,
					life = 0.6,
					gravity = -14,
					c = "secondary",
					c2 = "white",
				}
			),
		}),
	},
	vide = {
		cast = P(nil, {
			L("circle", 0, { at = "ground_front", n = 3, radius = 8.65, life = 1.1, c = "dark" }),
			L("summon", 0.1, { radius = 8.65, count = 7 }),
			L("vignette", 0, { strength = 0.3, life = 0.5 }),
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
			L("flash", 0, { at = "target", size = 9.6, life = 0.16, c = "white", c2 = "glow" }),
			L("shock", 0, { at = "ground_target", radius = 10.8 }),
			L("fissure", 0, { at = "ground_target", length = 19.2, branches = 5 }),
			L("debris", 0.03, { at = "ground_target", count = 18, power = 39.6 }),
			L(
				"ring",
				0.05,
				{
					at = "ground_target",
					radius = 8.64,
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
					count = 27,
					speed = 50,
					spread = 60,
					life = 0.35,
					c = "primary",
					c2 = "glow",
				}
			),
			L("light", 0, { at = "target", range = 29.6, brightness = 4, life = 0.3, c = "glow" }),
			L(
				"dust",
				0.08,
				{
					at = "ground_target",
					count = 10,
					size = 4.7,
					speed = 12,
					life = 0.7,
					c = "secondary",
				}
			),
			L("shake", 0, { power = 0.292, life = 0.22 }),
			L("hitstop", 0, { life = 0.06 }),
			L("circle", 0, { at = "ground_target", radius = 8, life = 0.8, c = "dark" }),
		}),
	},
	vide_big = {
		cast = P(nil, {
			L("circle", 0, { at = "ground_front", n = 3, radius = 11.245, life = 1.1, c = "dark" }),
			L("summon", 0.1, { radius = 11, count = 7 }),
			L("vignette", 0, { strength = 0.3, life = 0.5 }),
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
					radius = 13.494,
					life = 0.6,
					flat = 1,
					c = "dark",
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
			L("flash", 0, { at = "target", size = 13.6, life = 0.16, c = "white", c2 = "glow" }),
			L("shock", 0, { at = "ground_target", radius = 16.2 }),
			L("fissure", 0, { at = "ground_target", length = 19.2, branches = 7 }),
			L("debris", 0.03, { at = "ground_target", count = 26, power = 39.6 }),
			L(
				"ring",
				0.05,
				{
					at = "ground_target",
					radius = 12.96,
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
					count = 35,
					speed = 62,
					spread = 90,
					life = 0.35,
					c = "primary",
					c2 = "glow",
				}
			),
			L("light", 0, { at = "target", range = 39.6, brightness = 6, life = 0.3, c = "glow" }),
			L(
				"dust",
				0.08,
				{
					at = "ground_target",
					count = 10,
					size = 4.7,
					speed = 12,
					life = 0.7,
					c = "secondary",
				}
			),
			L("shake", 0, { power = 0.472, life = 0.22 }),
			L("hitstop", 0, { life = 0.1 }),
			L("vignette", 0.05, { strength = 0.45, life = 0.6 }),
			L(
				"ring",
				0.14,
				{
					at = "ground_target",
					radius = 19.44,
					life = 0.6,
					flat = 1,
					c = "dark",
					c2 = "white",
				}
			),
			L("circle", 0, { at = "ground_target", radius = 8, life = 0.8, c = "dark" }),
		}),
	},
	vent = {
		cast = P(nil, {
			L(
				"ring",
				0,
				{ at = "self", radius = 7.9, life = 0.5, flat = 1, c = "primary", c2 = "glow" }
			),
			L(
				"ring",
				0.1,
				{ at = "self", radius = 5.53, life = 0.45, flat = 0, c = "glow", c2 = "white" }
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
					size = 3.7,
					speed = 12,
					life = 0.6,
					c = "secondary",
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
				"streaks",
				0,
				{
					at = "target",
					count = 26,
					length = 6,
					spread = 170,
					speed = 90,
					life = 0.3,
					c = "glow",
				}
			),
		}),
	},
	vent_big = {
		cast = P(nil, {
			L(
				"ring",
				0,
				{ at = "self", radius = 10.27, life = 0.5, flat = 1, c = "primary", c2 = "glow" }
			),
			L(
				"ring",
				0.1,
				{ at = "self", radius = 7.189, life = 0.45, flat = 0, c = "glow", c2 = "white" }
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
					size = 3.7,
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
					radius = 12.324,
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
			L("fov", 0, { amount = 7, life = 0.3 }),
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
				"streaks",
				0,
				{
					at = "target",
					count = 26,
					length = 6,
					spread = 170,
					speed = 90,
					life = 0.3,
					c = "glow",
				}
			),
		}),
	},
}
