--!strict
-- Signature des touches R, F et G de la catégorie batons_givre : ouverture (cast) avant la chaîne de briques,
-- finale (impact) après la dernière. Généré par tools/vfx/slots.py ; palette de l'arme au rendu.
local FxDsl = require("../../FxDsl")
local P, L = FxDsl.P, FxDsl.L

return {
	slot_r = {
		cast = P(nil, {
			L("circle", 0, { at = "self", radius = 5, life = 0.5, c = "glow" }),
			L(
				"light",
				0.18,
				{ at = "self", range = 20, brightness = 3, life = 0.3, c = "primary" }
			),
			L(
				"shards",
				0.12,
				{ at = "self", count = 12, length = 2.5, speed = 16, life = 0.35, c = "glow" }
			),
			L("ring", 0.22, {
				at = "ground_front",
				n = 0,
				radius = 6,
				life = 0.4,
				flat = 1,
				c = "primary",
				c2 = "white",
			}),
			L("dust", 0.25, {
				at = "ground_front",
				n = 0,
				count = 7,
				size = 3,
				speed = 8,
				life = 0.6,
				c = "secondary",
			}),
		}),
		impact = P(nil, {
			L("flash", 0, { at = "target", size = 7, life = 0.1, c = "white", c2 = "glow" }),
			L("nova", 0, { at = "self", radius = 9, c = "primary", c2 = "glow" }),
			L(
				"shards",
				0.06,
				{ at = "self", count = 28, length = 5, speed = 48, life = 0.45, c = "glow" }
			),
			L(
				"ring",
				0.07,
				{ at = "self", radius = 8, life = 0.35, flat = 1, c = "glow", c2 = "white" }
			),
			L("sparks", 0.09, {
				at = "self",
				count = 14,
				speed = 22,
				spread = 180,
				life = 0.45,
				size = 0.7,
				c = "primary",
				c2 = "white",
				gravity = 25,
			}),
			L("dust", 0.22, {
				at = "ground_target",
				count = 12,
				size = 5,
				speed = 6,
				life = 0.7,
				c = "secondary",
			}),
			L("sparks", 0.25, {
				at = "self",
				count = 10,
				speed = 14,
				spread = 180,
				life = 0.6,
				size = 0.7,
				c = "glow",
				gravity = 30,
			}),
			L("debris", 0.3, { at = "ground_target", count = 16, power = 20 }),
			L("shake", 0, { power = 0.3, life = 0.2 }),
			L("hitstop", 0, { life = 0.06 }),
		}),
	},
	slot_f = {
		cast = P(nil, {
			L("flash", 0, { at = "tip", size = 4, life = 0.1, c = "white", c2 = "glow" }),
			L("charge", 0, { life = 0.4, c = "glow" }),
			L("streaks", 0.05, {
				at = "front",
				n = 2,
				count = 8,
				length = 5,
				spread = 10,
				speed = 90,
				life = 0.2,
				c = "primary",
			}),
			L(
				"light",
				0.18,
				{ at = "self", range = 18, brightness = 3, life = 0.25, c = "primary" }
			),
			L(
				"circle",
				0.12,
				{ at = "ground_front", n = 1, radius = 5, life = 0.5, c = "secondary" }
			),
		}),
		impact = P(nil, {
			L("flash", 0, { at = "target", size = 6, life = 0.1, c = "white", c2 = "glow" }),
			L(
				"beam",
				0,
				{ at = "target", range = 30, width = 2, life = 0.15, c = "primary", c2 = "white" }
			),
			L(
				"cross",
				0.06,
				{
					at = "target",
					length = 14,
					width = 0.3,
					life = 0.25,
					c = "white",
					c2 = "primary",
				}
			),
			L(
				"shards",
				0.06,
				{ at = "target", count = 24, length = 6, speed = 50, life = 0.4, c = "glow" }
			),
			L("sparks", 0.09, {
				at = "target",
				count = 12,
				speed = 22,
				spread = 120,
				life = 0.45,
				size = 0.8,
				c = "primary",
				c2 = "glow",
				gravity = 20,
			}),
			L("shards", 0.25, {
				at = "ground_target",
				count = 14,
				length = 3,
				speed = 18,
				life = 0.6,
				c = "secondary",
			}),
			L("dust", 0.3, {
				at = "ground_target",
				count = 9,
				size = 3.5,
				speed = 6,
				life = 0.7,
				c = "secondary",
			}),
			L("sparks", 0.28, {
				at = "target",
				count = 10,
				speed = 16,
				spread = 90,
				life = 0.5,
				size = 0.6,
				c = "glow",
				gravity = 30,
			}),
			L("shake", 0, { power = 0.22, life = 0.18 }),
		}),
	},
	slot_g = {
		cast = P(nil, {
			L("circle", 0, { at = "ground_front", n = 0, radius = 14, life = 1, c = "glow" }),
			L("charge", 0, { life = 0.8, c = "primary" }),
			L("vignette", 0, { strength = 0.45, life = 0.8, c = "dark" }),
			L("streaks", 0.05, {
				at = "self",
				count = 14,
				length = 5,
				spread = 180,
				speed = 40,
				life = 0.3,
				c = "glow",
			}),
			L(
				"light",
				0.18,
				{ at = "self", range = 30, brightness = 5, life = 0.4, c = "primary" }
			),
			L("dust", 0.15, {
				at = "ground_front",
				n = 0,
				count = 12,
				size = 4,
				speed = 8,
				life = 0.8,
				c = "secondary",
			}),
			L("ring", 0.2, {
				at = "ground_front",
				n = 0,
				radius = 12,
				life = 0.6,
				flat = 1,
				c = "primary",
				c2 = "white",
			}),
			L(
				"shards",
				0.12,
				{ at = "self", count = 18, length = 4, speed = 20, life = 0.6, c = "glow" }
			),
		}),
		impact = P(nil, {
			L("flash", 0, { at = "target", size = 13, life = 0.1, c = "white", c2 = "glow" }),
			L("ring", 0, {
				at = "ground_target",
				radius = 16,
				life = 0.6,
				flat = 1,
				c = "primary",
				c2 = "glow",
			}),
			L("shock", 0, { at = "ground_target", radius = 18 }),
			L("light", 0, { at = "target", range = 40, brightness = 6, life = 0.35, c = "glow" }),
			L(
				"shards",
				0.06,
				{ at = "self", count = 40, length = 6, speed = 60, life = 0.5, c = "glow" }
			),
			L("ring", 0.07, {
				at = "ground_target",
				radius = 22,
				life = 0.6,
				flat = 1,
				c = "glow",
				c2 = "white",
			}),
			L("streaks", 0.06, {
				at = "self",
				count = 20,
				length = 6,
				spread = 180,
				speed = 90,
				life = 0.25,
				c = "white",
			}),
			L("ring", 0.14, {
				at = "ground_target",
				radius = 28,
				life = 0.7,
				flat = 1,
				c = "secondary",
				c2 = "white",
			}),
			L("sparks", 0.25, {
				at = "target",
				count = 30,
				speed = 24,
				spread = 180,
				life = 0.7,
				size = 0.9,
				c = "primary",
				c2 = "white",
				gravity = 40,
			}),
			L("debris", 0.3, { at = "ground_target", count = 24, power = 30 }),
			L("fissure", 0.28, { at = "ground_target", length = 22, branches = 7 }),
			L("dust", 0.35, {
				at = "ground_target",
				count = 14,
				size = 5,
				speed = 6,
				life = 0.9,
				c = "secondary",
			}),
			L("tint", 0.05, { at = "self", strength = 0.35, life = 0.7, c = "glow" }),
			L("shake", 0, { power = 0.45, life = 0.3 }),
		}),
	},
}
