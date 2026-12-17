--!strict
-- Signature des touches R, F et G de la catégorie dagues : ouverture (cast) avant la chaîne de briques,
-- finale (impact) après la dernière. Généré par tools/vfx/slots.py ; palette de l'arme au rendu.
local FxDsl = require("../../FxDsl")
local P, L = FxDsl.P, FxDsl.L

return {
	slot_r = {
		cast = P(nil, {
			L("afterimage", 0, {}),
			L(
				"streaks",
				0,
				{
					at = "self",
					count = 11,
					length = 5.4,
					spread = 17,
					speed = 95,
					life = 0.18,
					c = "glow",
				}
			),
			L(
				"circle",
				0.02,
				{ at = "ground_front", n = 0, radius = 4.375, life = 0.5, c = "primary" }
			),
			L("light", 0, { at = "self", range = 18.2, brightness = 3, life = 0.2, c = "glow" }),
		}),
		impact = P(nil, {
			L("flash", 0, { at = "target", size = 8.1, life = 0.16, c = "white", c2 = "glow" }),
			L(
				"cross",
				0,
				{ at = "target", length = 17.6, life = 0.3, c = "primary", c2 = "white" }
			),
			L(
				"slash",
				0,
				{
					at = "target",
					length = 19.6,
					width = 0.35,
					roll = -5,
					life = 0.2,
					c = "dark",
					c2 = "white",
				}
			),
			L(
				"shards",
				0.02,
				{ at = "target", count = 14, length = 4.7, speed = 44, life = 0.4, c = "primary" }
			),
			L(
				"sparks",
				0.03,
				{
					at = "target",
					count = 24,
					speed = 50,
					spread = 60,
					life = 0.35,
					c = "primary",
					c2 = "glow",
				}
			),
			L("light", 0, { at = "target", range = 25.6, brightness = 4, life = 0.3, c = "glow" }),
			L(
				"dust",
				0.08,
				{
					at = "ground_target",
					count = 10,
					size = 4.2,
					speed = 12,
					life = 0.7,
					c = "secondary",
				}
			),
			L("shake", 0, { power = 0.262, life = 0.22 }),
			L("hitstop", 0, { life = 0.06 }),
		}),
	},
	slot_f = {
		cast = P(nil, {
			L("afterimage", 0, {}),
			L(
				"streaks",
				0,
				{
					at = "self",
					count = 14,
					length = 5.4,
					spread = 26,
					speed = 95,
					life = 0.18,
					c = "glow",
				}
			),
			L(
				"circle",
				0.02,
				{ at = "ground_front", n = 0, radius = 4.69, life = 0.5, c = "primary" }
			),
			L("light", 0, { at = "self", range = 18.2, brightness = 3, life = 0.2, c = "glow" }),
			L(
				"sparks",
				0.05,
				{
					at = "tip",
					count = 12,
					speed = 60,
					spread = 40,
					life = 0.2,
					c = "dark",
					c2 = "white",
				}
			),
		}),
		impact = P(nil, {
			L("flash", 0, { at = "target", size = 8.1, life = 0.16, c = "white", c2 = "glow" }),
			L(
				"cross",
				0,
				{ at = "target", length = 17.6, life = 0.3, c = "primary", c2 = "white" }
			),
			L(
				"slash",
				0,
				{
					at = "target",
					length = 19.6,
					width = 0.35,
					roll = 25,
					life = 0.2,
					c = "dark",
					c2 = "white",
				}
			),
			L(
				"shards",
				0.02,
				{ at = "target", count = 18, length = 4.7, speed = 44, life = 0.4, c = "primary" }
			),
			L(
				"sparks",
				0.03,
				{
					at = "target",
					count = 28,
					speed = 56,
					spread = 75,
					life = 0.35,
					c = "primary",
					c2 = "glow",
				}
			),
			L("light", 0, { at = "target", range = 25.6, brightness = 5, life = 0.3, c = "glow" }),
			L(
				"dust",
				0.08,
				{
					at = "ground_target",
					count = 10,
					size = 4.2,
					speed = 12,
					life = 0.7,
					c = "secondary",
				}
			),
			L("shake", 0, { power = 0.262, life = 0.22 }),
			L("hitstop", 0, { life = 0.06 }),
		}),
	},
	slot_g = {
		cast = P(nil, {
			L(
				"ring",
				0,
				{ at = "self", radius = 9.295, life = 0.5, flat = 1, c = "primary", c2 = "glow" }
			),
			L(
				"ring",
				0.1,
				{ at = "self", radius = 6.506, life = 0.45, flat = 0, c = "dark", c2 = "white" }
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
					size = 3.1,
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
					radius = 11.154,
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
			L("flash", 0, { at = "target", size = 12.1, life = 0.16, c = "white", c2 = "glow" }),
			L(
				"ring",
				0,
				{ at = "target", radius = 13.2, life = 0.4, flat = 1, c = "primary", c2 = "glow" }
			),
			L(
				"ring",
				0.07,
				{ at = "target", radius = 9.24, life = 0.35, flat = 0, c = "dark", c2 = "white" }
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
					count = 32,
					speed = 62,
					spread = 90,
					life = 0.35,
					c = "primary",
					c2 = "glow",
				}
			),
			L("light", 0, { at = "target", range = 35.6, brightness = 6, life = 0.3, c = "glow" }),
			L(
				"dust",
				0.08,
				{
					at = "ground_target",
					count = 10,
					size = 4.2,
					speed = 12,
					life = 0.7,
					c = "secondary",
				}
			),
			L("shake", 0, { power = 0.442, life = 0.22 }),
			L("hitstop", 0, { life = 0.1 }),
			L("vignette", 0.05, { strength = 0.45, life = 0.6 }),
			L(
				"ring",
				0.14,
				{
					at = "ground_target",
					radius = 15.84,
					life = 0.6,
					flat = 1,
					c = "dark",
					c2 = "white",
				}
			),
		}),
	},
}
