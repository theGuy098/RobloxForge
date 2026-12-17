--!strict
-- Signature des touches R, F et G de la catégorie arcs : ouverture (cast) avant la chaîne de briques,
-- finale (impact) après la dernière. Généré par tools/vfx/slots.py ; palette de l'arme au rendu.
local FxDsl = require("../../FxDsl")
local P, L = FxDsl.P, FxDsl.L

return {
	slot_r = {
		cast = P(nil, {
			L("circle", 0, { at = "ground_target", radius = 7.6, life = 0.8, c = "primary" }),
			L(
				"streaks",
				0,
				{
					at = "tip",
					count = 10,
					length = 5,
					spread = 18,
					speed = 110,
					life = 0.2,
					c = "glow",
				}
			),
			L(
				"ring",
				0.05,
				{ at = "tip", radius = 4.8, life = 0.25, flat = 0, c = "glow", c2 = "white" }
			),
			L("light", 0, { at = "self", range = 16, brightness = 3, life = 0.25, c = "glow" }),
		}),
		impact = P(nil, {
			L("flash", 0, { at = "target", size = 8.7, life = 0.16, c = "white", c2 = "glow" }),
			L(
				"ring",
				0,
				{
					at = "ground_target",
					radius = 9.6,
					life = 0.45,
					flat = 1,
					c = "primary",
					c2 = "glow",
				}
			),
			L("shock", 0.03, { at = "ground_target", radius = 7.68 }),
			L(
				"shards",
				0.02,
				{
					at = "ground_target",
					count = 20,
					length = 4,
					speed = 40,
					life = 0.45,
					c = "primary",
				}
			),
			L(
				"streaks",
				0,
				{
					at = "target",
					count = 16,
					length = 6,
					spread = 60,
					speed = 100,
					life = 0.22,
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
		}),
	},
	slot_f = {
		cast = P(nil, {
			L("circle", 0, { at = "ground_front", n = 4, radius = 8.05, life = 0.9, c = "glow" }),
			L("charge", 0, { life = 0.7 }),
			L("fov", 0, { amount = -6, life = 0.3 }),
			L(
				"dust",
				0.1,
				{
					at = "ground_front",
					n = 0,
					count = 10,
					size = 3.9,
					speed = 10,
					life = 0.7,
					c = "secondary",
				}
			),
			L(
				"light",
				0.1,
				{ at = "self", range = 23.2, brightness = 3.9, life = 0.35, c = "primary" }
			),
		}),
		impact = P(nil, {
			L("flash", 0, { at = "target", size = 8.7, life = 0.16, c = "white", c2 = "glow" }),
			L(
				"cross",
				0,
				{ at = "target", length = 19.2, life = 0.3, c = "primary", c2 = "white" }
			),
			L(
				"slash",
				0,
				{
					at = "target",
					length = 21.2,
					width = 0.35,
					roll = 10,
					life = 0.2,
					c = "glow",
					c2 = "white",
				}
			),
			L(
				"shards",
				0.02,
				{ at = "target", count = 18, length = 4.9, speed = 44, life = 0.4, c = "primary" }
			),
			L(
				"sparks",
				0.03,
				{
					at = "target",
					count = 29,
					speed = 56,
					spread = 75,
					life = 0.35,
					c = "primary",
					c2 = "glow",
				}
			),
			L("light", 0, { at = "target", range = 27.2, brightness = 5, life = 0.3, c = "glow" }),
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
		}),
	},
	slot_g = {
		cast = P(nil, {
			L("circle", 0, { at = "ground_target", radius = 11.05, life = 0.8, c = "primary" }),
			L(
				"streaks",
				0,
				{
					at = "tip",
					count = 10,
					length = 5,
					spread = 18,
					speed = 110,
					life = 0.2,
					c = "glow",
				}
			),
			L(
				"ring",
				0.05,
				{ at = "tip", radius = 4.8, life = 0.25, flat = 0, c = "glow", c2 = "white" }
			),
			L("light", 0, { at = "self", range = 16, brightness = 3, life = 0.25, c = "glow" }),
			L("vignette", 0, { strength = 0.4, life = 0.7 }),
			L(
				"ring",
				0.12,
				{
					at = "self",
					n = 0,
					radius = 13.26,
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
				{
					at = "ground_target",
					radius = 14.4,
					life = 0.45,
					flat = 1,
					c = "primary",
					c2 = "glow",
				}
			),
			L("shock", 0.03, { at = "ground_target", radius = 11.52 }),
			L(
				"shards",
				0.02,
				{
					at = "ground_target",
					count = 20,
					length = 4,
					speed = 40,
					life = 0.45,
					c = "primary",
				}
			),
			L(
				"streaks",
				0,
				{
					at = "target",
					count = 16,
					length = 6,
					spread = 60,
					speed = 100,
					life = 0.22,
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
		}),
	},
}
