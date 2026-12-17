--!strict
-- Signature des touches R, F et G de la catégorie masses : ouverture (cast) avant la chaîne de briques,
-- finale (impact) après la dernière. Généré par tools/vfx/slots.py ; palette de l'arme au rendu.
local FxDsl = require("../../FxDsl")
local P, L = FxDsl.P, FxDsl.L

return {
	slot_r = {
		cast = P(nil, {
			L("circle", 0, { at = "ground_front", n = 0, radius = 9.1, life = 0.9, c = "dark" }),
			L("charge", 0, { life = 0.7 }),
			L("fov", 0, { amount = -7, life = 0.3 }),
			L(
				"dust",
				0.1,
				{
					at = "ground_front",
					n = 0,
					count = 10,
					size = 4.5,
					speed = 10,
					life = 0.7,
					c = "secondary",
				}
			),
			L(
				"light",
				0.1,
				{ at = "self", range = 28, brightness = 4.5, life = 0.35, c = "primary" }
			),
		}),
		impact = P(nil, {
			L("flash", 0, { at = "target", size = 10.5, life = 0.16, c = "white", c2 = "glow" }),
			L("shock", 0, { at = "ground_target", radius = 12 }),
			L("fissure", 0, { at = "ground_target", length = 21, branches = 5 }),
			L("debris", 0.03, { at = "ground_target", count = 18, power = 42 }),
			L(
				"ring",
				0.05,
				{
					at = "ground_target",
					radius = 9.6,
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
					count = 29,
					speed = 50,
					spread = 60,
					life = 0.35,
					c = "primary",
					c2 = "glow",
				}
			),
			L("light", 0, { at = "target", range = 32, brightness = 4, life = 0.3, c = "glow" }),
			L(
				"dust",
				0.08,
				{
					at = "ground_target",
					count = 10,
					size = 5,
					speed = 12,
					life = 0.7,
					c = "secondary",
				}
			),
			L("shake", 0, { power = 0.31, life = 0.22 }),
			L("hitstop", 0, { life = 0.06 }),
		}),
	},
	slot_f = {
		cast = P(nil, {
			L("circle", 0, { at = "ground_front", n = 4, radius = 9.55, life = 0.9, c = "dark" }),
			L("charge", 0, { life = 0.7 }),
			L("fov", 0, { amount = -7, life = 0.3 }),
			L(
				"dust",
				0.1,
				{
					at = "ground_front",
					n = 0,
					count = 10,
					size = 4.5,
					speed = 10,
					life = 0.7,
					c = "secondary",
				}
			),
			L(
				"light",
				0.1,
				{ at = "self", range = 28, brightness = 4.5, life = 0.35, c = "primary" }
			),
		}),
		impact = P(nil, {
			L("flash", 0, { at = "target", size = 10.5, life = 0.16, c = "white", c2 = "glow" }),
			L("cross", 0, { at = "target", length = 24, life = 0.3, c = "primary", c2 = "white" }),
			L(
				"slash",
				0,
				{
					at = "target",
					length = 26,
					width = 0.35,
					roll = 0,
					life = 0.2,
					c = "dark",
					c2 = "white",
				}
			),
			L(
				"shards",
				0.02,
				{ at = "target", count = 18, length = 5.5, speed = 44, life = 0.4, c = "primary" }
			),
			L(
				"sparks",
				0.03,
				{
					at = "target",
					count = 33,
					speed = 56,
					spread = 75,
					life = 0.35,
					c = "primary",
					c2 = "glow",
				}
			),
			L("light", 0, { at = "target", range = 32, brightness = 5, life = 0.3, c = "glow" }),
			L(
				"dust",
				0.08,
				{
					at = "ground_target",
					count = 10,
					size = 5,
					speed = 12,
					life = 0.7,
					c = "secondary",
				}
			),
			L("shake", 0, { power = 0.31, life = 0.22 }),
			L("hitstop", 0, { life = 0.06 }),
		}),
	},
	slot_g = {
		cast = P(nil, {
			L("circle", 0, { at = "ground_front", n = 0, radius = 13, life = 0.9, c = "dark" }),
			L("charge", 0, { life = 0.7 }),
			L("fov", 0, { amount = -7, life = 0.3 }),
			L(
				"dust",
				0.1,
				{
					at = "ground_front",
					n = 0,
					count = 10,
					size = 4.5,
					speed = 10,
					life = 0.7,
					c = "secondary",
				}
			),
			L(
				"light",
				0.1,
				{ at = "self", range = 28, brightness = 4.5, life = 0.35, c = "primary" }
			),
			L("vignette", 0, { strength = 0.4, life = 0.7 }),
			L(
				"ring",
				0.12,
				{
					at = "ground_front",
					n = 0,
					radius = 15.6,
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
			L("shock", 0, { at = "ground_target", radius = 18 }),
			L("fissure", 0, { at = "ground_target", length = 21, branches = 7 }),
			L("debris", 0.03, { at = "ground_target", count = 26, power = 42 }),
			L(
				"ring",
				0.05,
				{
					at = "ground_target",
					radius = 14.4,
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
					count = 37,
					speed = 62,
					spread = 90,
					life = 0.35,
					c = "primary",
					c2 = "glow",
				}
			),
			L("light", 0, { at = "target", range = 42, brightness = 6, life = 0.3, c = "glow" }),
			L(
				"dust",
				0.08,
				{
					at = "ground_target",
					count = 10,
					size = 5,
					speed = 12,
					life = 0.7,
					c = "secondary",
				}
			),
			L("shake", 0, { power = 0.49, life = 0.22 }),
			L("hitstop", 0, { life = 0.1 }),
			L("vignette", 0.05, { strength = 0.45, life = 0.6 }),
			L(
				"ring",
				0.14,
				{
					at = "ground_target",
					radius = 21.6,
					life = 0.6,
					flat = 1,
					c = "dark",
					c2 = "white",
				}
			),
		}),
	},
}
