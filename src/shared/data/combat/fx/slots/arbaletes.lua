--!strict
-- Signature des touches R, F et G de la catégorie arbaletes : ouverture (cast) avant la chaîne de briques,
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
					count = 17,
					length = 5.9,
					spread = 35,
					speed = 95,
					life = 0.18,
					c = "glow",
				}
			),
			L(
				"circle",
				0.02,
				{ at = "ground_front", n = 0, radius = 5.53, life = 0.5, c = "primary" }
			),
			L("light", 0, { at = "self", range = 19.7, brightness = 3, life = 0.2, c = "glow" }),
		}),
		impact = P(nil, {
			L("flash", 0, { at = "target", size = 8.85, life = 0.16, c = "white", c2 = "glow" }),
			L(
				"cross",
				0,
				{ at = "target", length = 19.6, life = 0.3, c = "primary", c2 = "white" }
			),
			L(
				"slash",
				0,
				{
					at = "target",
					length = 21.6,
					width = 0.35,
					roll = -50,
					life = 0.2,
					c = "secondary",
					c2 = "white",
				}
			),
			L(
				"shards",
				0.02,
				{ at = "target", count = 14, length = 4.95, speed = 44, life = 0.4, c = "primary" }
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
			L("light", 0, { at = "target", range = 27.6, brightness = 4, life = 0.3, c = "glow" }),
			L(
				"dust",
				0.08,
				{
					at = "ground_target",
					count = 10,
					size = 4.45,
					speed = 12,
					life = 0.7,
					c = "secondary",
				}
			),
			L("shake", 0, { power = 0.277, life = 0.22 }),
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
					count = 20,
					length = 5.9,
					spread = 44,
					speed = 95,
					life = 0.18,
					c = "glow",
				}
			),
			L(
				"circle",
				0.02,
				{ at = "ground_front", n = 0, radius = 5.845, life = 0.5, c = "primary" }
			),
			L("light", 0, { at = "self", range = 19.7, brightness = 3, life = 0.2, c = "glow" }),
			L(
				"sparks",
				0.05,
				{
					at = "tip",
					count = 12,
					speed = 60,
					spread = 40,
					life = 0.2,
					c = "secondary",
					c2 = "white",
				}
			),
		}),
		impact = P(nil, {
			L("flash", 0, { at = "target", size = 8.85, life = 0.16, c = "white", c2 = "glow" }),
			L(
				"cross",
				0,
				{ at = "target", length = 19.6, life = 0.3, c = "primary", c2 = "white" }
			),
			L(
				"slash",
				0,
				{
					at = "target",
					length = 21.6,
					width = 0.35,
					roll = -20,
					life = 0.2,
					c = "secondary",
					c2 = "white",
				}
			),
			L(
				"shards",
				0.02,
				{ at = "target", count = 18, length = 4.95, speed = 44, life = 0.4, c = "primary" }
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
			L("light", 0, { at = "target", range = 27.6, brightness = 5, life = 0.3, c = "glow" }),
			L(
				"dust",
				0.08,
				{
					at = "ground_target",
					count = 10,
					size = 4.45,
					speed = 12,
					life = 0.7,
					c = "secondary",
				}
			),
			L("shake", 0, { power = 0.277, life = 0.22 }),
			L("hitstop", 0, { life = 0.06 }),
		}),
	},
	slot_g = {
		cast = P(nil, {
			L(
				"circle",
				0,
				{ at = "ground_front", n = 4, radius = 11.44, life = 0.9, c = "secondary" }
			),
			L("charge", 0, { life = 0.7 }),
			L("fov", 0, { amount = -7, life = 0.3 }),
			L(
				"dust",
				0.1,
				{
					at = "ground_front",
					n = 0,
					count = 10,
					size = 3.95,
					speed = 10,
					life = 0.7,
					c = "secondary",
				}
			),
			L(
				"light",
				0.1,
				{ at = "self", range = 23.6, brightness = 3.95, life = 0.35, c = "primary" }
			),
			L("vignette", 0, { strength = 0.4, life = 0.7 }),
			L(
				"ring",
				0.12,
				{
					at = "self",
					n = 0,
					radius = 13.728,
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
			L("flash", 0, { at = "target", size = 12.85, life = 0.16, c = "white", c2 = "glow" }),
			L(
				"cross",
				0,
				{ at = "target", length = 19.6, life = 0.3, c = "primary", c2 = "white" }
			),
			L(
				"slash",
				0,
				{
					at = "target",
					length = 21.6,
					width = 0.35,
					roll = 10,
					life = 0.2,
					c = "secondary",
					c2 = "white",
				}
			),
			L(
				"shards",
				0.02,
				{ at = "target", count = 22, length = 4.95, speed = 44, life = 0.4, c = "primary" }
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
			L("light", 0, { at = "target", range = 37.6, brightness = 6, life = 0.3, c = "glow" }),
			L(
				"dust",
				0.08,
				{
					at = "ground_target",
					count = 10,
					size = 4.45,
					speed = 12,
					life = 0.7,
					c = "secondary",
				}
			),
			L("shake", 0, { power = 0.457, life = 0.22 }),
			L("hitstop", 0, { life = 0.1 }),
			L("vignette", 0.05, { strength = 0.45, life = 0.6 }),
			L(
				"ring",
				0.14,
				{
					at = "ground_target",
					radius = 17.64,
					life = 0.6,
					flat = 1,
					c = "secondary",
					c2 = "white",
				}
			),
		}),
	},
}
