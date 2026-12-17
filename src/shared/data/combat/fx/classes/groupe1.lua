--!strict
-- Mises en scène des compétences de classe : une entrée par famille de motif (VfxMotifs), et
-- « famille_big » pour les compétences lourdes et les ultimes. cast = préparation (sur le lanceur),
-- impact = arrivée (sur la cible). Généré par tools/vfx/classes_fx.py puis retravaillé.
local FxDsl = require("../../FxDsl")
local P, L = FxDsl.P, FxDsl.L

return {
	taille = {
		cast = P(nil, {
			L("afterimage", 0, {}),
			L(
				"streaks",
				0,
				{
					at = "self",
					count = 10,
					length = 6,
					spread = 14,
					speed = 95,
					life = 0.18,
					c = "glow",
				}
			),
			L(
				"circle",
				0.02,
				{ at = "ground_front", n = 0, radius = 4.9, life = 0.5, c = "primary" }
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
					roll = -10,
					life = 0.2,
					c = "secondary",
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
		}),
	},
	taille_big = {
		cast = P(nil, {
			L("afterimage", 0, {}),
			L(
				"streaks",
				0,
				{
					at = "self",
					count = 10,
					length = 6,
					spread = 14,
					speed = 95,
					life = 0.18,
					c = "glow",
				}
			),
			L(
				"circle",
				0.02,
				{ at = "ground_front", n = 0, radius = 6.37, life = 0.5, c = "primary" }
			),
			L("light", 0, { at = "self", range = 20, brightness = 3, life = 0.2, c = "glow" }),
			L("vignette", 0, { strength = 0.4, life = 0.7 }),
			L(
				"ring",
				0.12,
				{
					at = "front",
					n = 0,
					radius = 10.92,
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
			L("cross", 0, { at = "target", length = 20, life = 0.3, c = "primary", c2 = "white" }),
			L(
				"slash",
				0,
				{
					at = "target",
					length = 22,
					width = 0.35,
					roll = 50,
					life = 0.2,
					c = "secondary",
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
				{
					at = "ground_target",
					radius = 18,
					life = 0.6,
					flat = 1,
					c = "secondary",
					c2 = "white",
				}
			),
		}),
	},
	seisme = {
		cast = P(nil, {
			L("circle", 0, { at = "ground_front", n = 0, radius = 8.35, life = 0.9, c = "dark" }),
			L("charge", 0, { life = 0.7 }),
			L("fov", 0, { amount = -7, life = 0.3 }),
			L(
				"dust",
				0.1,
				{
					at = "ground_front",
					n = 0,
					count = 10,
					size = 4.4,
					speed = 10,
					life = 0.7,
					c = "secondary",
				}
			),
			L(
				"light",
				0.1,
				{ at = "self", range = 27.2, brightness = 4.4, life = 0.35, c = "primary" }
			),
		}),
		impact = P(nil, {
			L("flash", 0, { at = "target", size = 10.2, life = 0.16, c = "white", c2 = "glow" }),
			L("shock", 0, { at = "ground_target", radius = 11.6 }),
			L("fissure", 0, { at = "ground_target", length = 20.4, branches = 5 }),
			L("debris", 0.03, { at = "ground_target", count = 18, power = 41.2 }),
			L(
				"ring",
				0.05,
				{
					at = "ground_target",
					radius = 9.28,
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
					count = 28,
					speed = 50,
					spread = 60,
					life = 0.35,
					c = "primary",
					c2 = "glow",
				}
			),
			L("light", 0, { at = "target", range = 31.2, brightness = 4, life = 0.3, c = "glow" }),
			L(
				"dust",
				0.08,
				{
					at = "ground_target",
					count = 10,
					size = 4.9,
					speed = 12,
					life = 0.7,
					c = "secondary",
				}
			),
			L("shake", 0, { power = 0.304, life = 0.22 }),
			L("hitstop", 0, { life = 0.06 }),
		}),
	},
	seisme_big = {
		cast = P(nil, {
			L("circle", 0, { at = "ground_front", n = 0, radius = 10.855, life = 0.9, c = "dark" }),
			L("charge", 0, { life = 0.7 }),
			L("fov", 0, { amount = -7, life = 0.3 }),
			L(
				"dust",
				0.1,
				{
					at = "ground_front",
					n = 0,
					count = 10,
					size = 4.4,
					speed = 10,
					life = 0.7,
					c = "secondary",
				}
			),
			L(
				"light",
				0.1,
				{ at = "self", range = 27.2, brightness = 4.4, life = 0.35, c = "primary" }
			),
			L("vignette", 0, { strength = 0.4, life = 0.7 }),
			L(
				"ring",
				0.12,
				{
					at = "ground_front",
					n = 0,
					radius = 13.026,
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
			L("flash", 0, { at = "target", size = 14, life = 0.16, c = "white", c2 = "glow" }),
			L("shock", 0, { at = "ground_target", radius = 17.4 }),
			L("fissure", 0, { at = "ground_target", length = 20.4, branches = 7 }),
			L("debris", 0.03, { at = "ground_target", count = 26, power = 41.2 }),
			L(
				"ring",
				0.05,
				{
					at = "ground_target",
					radius = 13.92,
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
					count = 36,
					speed = 62,
					spread = 90,
					life = 0.35,
					c = "primary",
					c2 = "glow",
				}
			),
			L("light", 0, { at = "target", range = 41.2, brightness = 6, life = 0.3, c = "glow" }),
			L(
				"dust",
				0.08,
				{
					at = "ground_target",
					count = 10,
					size = 4.9,
					speed = 12,
					life = 0.7,
					c = "secondary",
				}
			),
			L("shake", 0, { power = 0.484, life = 0.22 }),
			L("hitstop", 0, { life = 0.1 }),
			L("vignette", 0.05, { strength = 0.45, life = 0.6 }),
			L(
				"ring",
				0.14,
				{
					at = "ground_target",
					radius = 20.88,
					life = 0.6,
					flat = 1,
					c = "dark",
					c2 = "white",
				}
			),
		}),
	},
	foudre = {
		cast = P(nil, {
			L("flash", 0, { at = "tip", size = 5.2, life = 0.14, c = "white", c2 = "glow" }),
			L(
				"sparks",
				0,
				{
					at = "tip",
					count = 14,
					speed = 40,
					spread = 43,
					life = 0.25,
					c = "primary",
					c2 = "glow",
					gravity = -6,
				}
			),
			L(
				"circle",
				0.03,
				{ at = "ground_front", n = 2, radius = 6.08, life = 0.6, c = "glow" }
			),
			L(
				"streaks",
				0.05,
				{
					at = "front",
					n = 3,
					count = 8,
					length = 4.1,
					spread = 22,
					speed = 100,
					life = 0.2,
					c = "primary",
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
				{ at = "target", radius = 7.28, life = 0.35, flat = 0, c = "glow", c2 = "white" }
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
				"bolt",
				0,
				{
					at = "target",
					length = 22,
					count = 5,
					jitter = 0.3,
					width = 0.3,
					life = 0.2,
					spread = 70,
					c = "white",
					c2 = "primary",
				}
			),
		}),
	},
	foudre_big = {
		cast = P(nil, {
			L("flash", 0, { at = "tip", size = 5.2, life = 0.14, c = "white", c2 = "glow" }),
			L(
				"sparks",
				0,
				{
					at = "tip",
					count = 14,
					speed = 40,
					spread = 43,
					life = 0.25,
					c = "primary",
					c2 = "glow",
					gravity = -6,
				}
			),
			L(
				"circle",
				0.03,
				{ at = "ground_front", n = 2, radius = 7.904, life = 0.6, c = "glow" }
			),
			L(
				"streaks",
				0.05,
				{
					at = "front",
					n = 3,
					count = 8,
					length = 4.1,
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
					radius = 11.856,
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
			L("flash", 0, { at = "target", size = 13.3, life = 0.16, c = "white", c2 = "glow" }),
			L(
				"ring",
				0,
				{ at = "target", radius = 15.6, life = 0.4, flat = 1, c = "primary", c2 = "glow" }
			),
			L(
				"ring",
				0.07,
				{ at = "target", radius = 10.92, life = 0.35, flat = 0, c = "glow", c2 = "white" }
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
			L("fov", 0, { amount = 7, life = 0.3 }),
			L(
				"ring",
				0.14,
				{
					at = "ground_target",
					radius = 18.72,
					life = 0.6,
					flat = 1,
					c = "glow",
					c2 = "white",
				}
			),
			L(
				"bolt",
				0,
				{
					at = "target",
					length = 22,
					count = 5,
					jitter = 0.3,
					width = 0.3,
					life = 0.2,
					spread = 70,
					c = "white",
					c2 = "primary",
				}
			),
		}),
	},
}
