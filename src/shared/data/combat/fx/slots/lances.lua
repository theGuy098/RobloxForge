--!strict
-- Signature des touches R, F et G de la catégorie lances : ouverture (cast) avant la chaîne de briques,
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
					count = 12,
					length = 6.2,
					spread = 20,
					speed = 95,
					life = 0.18,
					c = "glow",
				}
			),
			L(
				"circle",
				0.02,
				{ at = "ground_front", n = 0, radius = 5.32, life = 0.5, c = "primary" }
			),
			L("light", 0, { at = "self", range = 20.6, brightness = 3, life = 0.2, c = "glow" }),
		}),
		impact = P(nil, {
			L("flash", 0, { at = "target", size = 9.3, life = 0.16, c = "white", c2 = "glow" }),
			L(
				"cross",
				0,
				{ at = "target", length = 20.8, life = 0.3, c = "primary", c2 = "white" }
			),
			L(
				"slash",
				0,
				{
					at = "target",
					length = 22.8,
					width = 0.35,
					roll = -40,
					life = 0.2,
					c = "glow",
					c2 = "white",
				}
			),
			L(
				"shards",
				0.02,
				{ at = "target", count = 14, length = 5.1, speed = 44, life = 0.4, c = "primary" }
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
		}),
	},
	slot_f = {
		cast = P(nil, {
			L(
				"ring",
				0,
				{ at = "self", radius = 8.05, life = 0.5, flat = 1, c = "primary", c2 = "glow" }
			),
			L(
				"ring",
				0.1,
				{ at = "self", radius = 5.635, life = 0.45, flat = 0, c = "glow", c2 = "white" }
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
					count = 9,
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
				{ at = "target", radius = 7.28, life = 0.35, flat = 0, c = "glow", c2 = "white" }
			),
			L(
				"streaks",
				0,
				{
					at = "target",
					count = 22,
					length = 5,
					spread = 140,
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
					count = 30,
					speed = 56,
					spread = 75,
					life = 0.35,
					c = "primary",
					c2 = "glow",
				}
			),
			L("light", 0, { at = "target", range = 28.8, brightness = 5, life = 0.3, c = "glow" }),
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
		}),
	},
	slot_g = {
		cast = P(nil, {
			L("circle", 0, { at = "ground_front", n = 4, radius = 11.05, life = 0.9, c = "glow" }),
			L("charge", 0, { life = 0.7 }),
			L("fov", 0, { amount = -8, life = 0.3 }),
			L(
				"dust",
				0.1,
				{
					at = "ground_front",
					n = 0,
					count = 10,
					size = 4.1,
					speed = 10,
					life = 0.7,
					c = "secondary",
				}
			),
			L(
				"light",
				0.1,
				{ at = "self", range = 24.8, brightness = 4.1, life = 0.35, c = "primary" }
			),
			L("vignette", 0, { strength = 0.4, life = 0.7 }),
			L(
				"ring",
				0.12,
				{
					at = "front",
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
			L("flash", 0, { at = "target", size = 13.3, life = 0.16, c = "white", c2 = "glow" }),
			L(
				"cross",
				0,
				{ at = "target", length = 20.8, life = 0.3, c = "primary", c2 = "white" }
			),
			L(
				"slash",
				0,
				{
					at = "target",
					length = 22.8,
					width = 0.35,
					roll = 20,
					life = 0.2,
					c = "glow",
					c2 = "white",
				}
			),
			L(
				"shards",
				0.02,
				{ at = "target", count = 22, length = 5.1, speed = 44, life = 0.4, c = "primary" }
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
					c = "glow",
					c2 = "white",
				}
			),
		}),
	},
}
