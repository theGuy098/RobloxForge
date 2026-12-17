--!strict
-- Signature des touches R, F et G de la catégorie haches : ouverture (cast) avant la chaîne de briques,
-- finale (impact) après la dernière. Généré par tools/vfx/slots.py ; palette de l'arme au rendu.
local FxDsl = require("../../FxDsl")
local P, L = FxDsl.P, FxDsl.L

return {
	slot_r = {
		cast = P(nil, {
			L("streaks", 0, {
				at = "self",
				count = 16,
				length = 5,
				spread = 170,
				speed = 70,
				life = 0.3,
				c = "glow",
			}),
			L(
				"ring",
				0.1,
				{ at = "self", radius = 6, life = 0.4, flat = 1, c = "primary", c2 = "glow" }
			),
			L("dust", 0.05, {
				at = "ground_front",
				n = 0,
				count = 9,
				size = 4,
				speed = 12,
				life = 0.6,
				c = "dark",
			}),
			L(
				"light",
				0.2,
				{ at = "self", range = 22, brightness = 3.5, life = 0.3, c = "primary" }
			),
		}),
		impact = P(nil, {
			L("flash", 0, { at = "target", size = 8, life = 0.16, c = "white", c2 = "glow" }),
			L("slash", 0, {
				at = "target",
				length = 16,
				width = 0.4,
				roll = 80,
				life = 0.22,
				c = "primary",
				c2 = "white",
			}),
			L("shake", 0, { power = 0.3, life = 0.22 }),
			L("hitstop", 0, { life = 0.07 }),
			L("slash", 0.06, {
				at = "target",
				length = 16,
				width = 0.4,
				roll = -80,
				life = 0.22,
				c = "secondary",
				c2 = "white",
			}),
			L("streaks", 0.06, {
				at = "self",
				count = 20,
				length = 6,
				spread = 180,
				speed = 80,
				life = 0.25,
				c = "glow",
			}),
			L(
				"ring",
				0.07,
				{ at = "self", radius = 9, life = 0.35, flat = 1, c = "secondary", c2 = "white" }
			),
			L(
				"shards",
				0.1,
				{ at = "target", count = 18, length = 4.5, speed = 40, life = 0.4, c = "primary" }
			),
			L("fissure", 0.25, { at = "ground_target", length = 14, branches = 4 }),
			L("debris", 0.3, { at = "ground_target", count = 14, power = 30 }),
		}),
	},
	slot_f = {
		cast = P(nil, {
			L(
				"circle",
				0,
				{ at = "ground_front", n = 0, radius = 8.65, life = 0.9, c = "secondary" }
			),
			L("charge", 0, { life = 0.6 }),
			L("fov", 0, { amount = -6, life = 0.3 }),
			L("dust", 0.1, {
				at = "ground_front",
				n = 0,
				count = 8,
				size = 4,
				speed = 10,
				life = 0.7,
				c = "dark",
			}),
			L(
				"light",
				0.15,
				{ at = "self", range = 24, brightness = 3.5, life = 0.35, c = "primary" }
			),
		}),
		impact = P(nil, {
			L("flash", 0, { at = "target", size = 9, life = 0.16, c = "white", c2 = "glow" }),
			L("shock", 0, { at = "ground_target", radius = 12 }),
			L("ring", 0.07, {
				at = "ground_target",
				radius = 9,
				life = 0.4,
				flat = 1,
				c = "primary",
				c2 = "glow",
			}),
			L("sparks", 0.06, {
				at = "target",
				count = 28,
				speed = 54,
				spread = 70,
				life = 0.35,
				c = "primary",
				c2 = "glow",
			}),
			L("debris", 0.12, { at = "ground_target", count = 20, power = 40 }),
			L("fissure", 0.25, { at = "ground_target", length = 22, branches = 6 }),
			L("light", 0, { at = "target", range = 30, brightness = 5, life = 0.3, c = "glow" }),
			L("dust", 0.4, {
				at = "ground_target",
				count = 10,
				size = 5,
				speed = 12,
				life = 0.7,
				c = "secondary",
			}),
			L("sparks", 0.3, {
				at = "ground_target",
				count = 14,
				speed = 30,
				spread = 60,
				gravity = 25,
				life = 0.5,
				c = "secondary",
			}),
			L("hitstop", 0, { life = 0.08 }),
		}),
	},
	slot_g = {
		cast = P(nil, {
			L(
				"circle",
				0,
				{ at = "ground_front", n = 4, radius = 12, life = 0.9, c = "secondary" }
			),
			L("charge", 0, { life = 0.9 }),
			L("fov", 0, { amount = -9, life = 0.4 }),
			L("streaks", 0, {
				at = "self",
				count = 14,
				length = 6,
				spread = 170,
				speed = 60,
				life = 0.25,
				c = "glow",
			}),
			L("dust", 0.1, {
				at = "ground_front",
				n = 0,
				count = 10,
				size = 4.5,
				speed = 10,
				life = 0.8,
				c = "dark",
			}),
			L("debris", 0.12, { at = "ground_front", n = 0, count = 12, power = 20 }),
			L(
				"light",
				0.15,
				{ at = "self", range = 30, brightness = 4.5, life = 0.4, c = "primary" }
			),
		}),
		impact = P(nil, {
			L("flash", 0, { at = "target", size = 12, life = 0.16, c = "white", c2 = "glow" }),
			L("cross", 0, { at = "target", length = 24, life = 0.3, c = "primary", c2 = "white" }),
			L("slash", 0, {
				at = "target",
				length = 26,
				width = 0.4,
				roll = 85,
				life = 0.22,
				c = "secondary",
				c2 = "white",
			}),
			L("ring", 0, {
				at = "ground_target",
				radius = 14,
				life = 0.5,
				flat = 1,
				c = "primary",
				c2 = "glow",
			}),
			L("light", 0, { at = "target", range = 40, brightness = 5.5, life = 0.3, c = "glow" }),
			L("sparks", 0.06, {
				at = "target",
				count = 34,
				speed = 62,
				spread = 90,
				life = 0.35,
				c = "primary",
				c2 = "glow",
			}),
			L("ring", 0.07, {
				at = "ground_target",
				radius = 19,
				life = 0.55,
				flat = 1,
				c = "secondary",
				c2 = "white",
			}),
			L(
				"shards",
				0.08,
				{ at = "target", count = 24, length = 6, speed = 46, life = 0.4, c = "primary" }
			),
			L(
				"ring",
				0.14,
				{
					at = "ground_target",
					radius = 25,
					life = 0.6,
					flat = 1,
					c = "glow",
					c2 = "white",
				}
			),
			L("vignette", 0.05, { strength = 0.45, life = 0.6 }),
			L("shake", 0, { power = 0.5, life = 0.4 }),
			L("fissure", 0.25, { at = "ground_target", length = 30, branches = 8 }),
			L("debris", 0.3, { at = "ground_target", count = 30, power = 50 }),
			L("dust", 0.45, {
				at = "ground_target",
				n = 0,
				count = 16,
				size = 6,
				speed = 14,
				life = 0.9,
				c = "secondary",
			}),
		}),
	},
}
