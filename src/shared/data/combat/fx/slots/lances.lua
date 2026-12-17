--!strict
-- Signature des touches R, F et G de la catégorie lances : ouverture (cast) avant la chaîne de briques,
-- finale (impact) après la dernière. Généré par tools/vfx/slots.py ; palette de l'arme au rendu.
local FxDsl = require("../../FxDsl")
local P, L = FxDsl.P, FxDsl.L

return {
	slot_r = {
		cast = P(nil, {
			L("afterimage", 0, {}),
			L("streaks", 0, {
				at = "self",
				count = 14,
				length = 7,
				spread = 10,
				speed = 110,
				life = 0.2,
				c = "glow",
			}),
			L("charge", 0.04, { life = 0.5 }),
			L(
				"light",
				0.18,
				{ at = "self", range = 22, brightness = 3.4, life = 0.25, c = "glow" }
			),
			L("ring", 0.2, {
				at = "front",
				n = 2,
				radius = 6,
				life = 0.45,
				flat = 1,
				c = "primary",
				c2 = "glow",
			}),
		}),
		impact = P(nil, {
			L("flash", 0, { at = "target", size = 9, life = 0.16, c = "white", c2 = "glow" }),
			L("slash", 0, {
				at = "target",
				length = 24,
				width = 0.3,
				roll = 0,
				life = 0.22,
				c = "primary",
				c2 = "white",
			}),
			L("shake", 0, { power = 0.3, life = 0.22 }),
			L("hitstop", 0, { life = 0.06 }),
			L(
				"ring",
				0.07,
				{ at = "target", radius = 7, life = 0.4, flat = 0, c = "primary", c2 = "glow" }
			),
			L(
				"shards",
				0.08,
				{ at = "target", count = 14, length = 5, speed = 44, life = 0.4, c = "primary" }
			),
			L("streaks", 0.1, {
				at = "target",
				count = 8,
				length = 5,
				spread = 8,
				speed = 90,
				life = 0.18,
				c = "glow",
			}),
			L("dust", 0.25, {
				at = "ground_target",
				count = 10,
				size = 4.6,
				speed = 12,
				life = 0.7,
				c = "secondary",
			}),
			L("sparks", 0.3, {
				at = "target",
				count = 22,
				speed = 40,
				spread = 50,
				gravity = 40,
				life = 0.35,
				c = "primary",
				c2 = "glow",
			}),
			L("debris", 0.35, { at = "ground_target", count = 8, power = 20 }),
		}),
	},
	slot_f = {
		cast = P(nil, {
			L("circle", 0, { at = "self", radius = 7, life = 0.6, c = "primary" }),
			L("slash", 0.02, {
				at = "self",
				length = 16,
				width = 0.3,
				roll = -45,
				life = 0.3,
				c = "glow",
				c2 = "white",
			}),
			L("slash", 0.02, {
				at = "self",
				length = 16,
				width = 0.3,
				roll = 45,
				life = 0.3,
				c = "glow",
				c2 = "white",
			}),
			L(
				"ring",
				0.1,
				{ at = "self", radius = 5, life = 0.45, flat = 0, c = "glow", c2 = "white" }
			),
			L(
				"ring",
				0.12,
				{ at = "self", radius = 9, life = 0.5, flat = 1, c = "primary", c2 = "glow" }
			),
			L("light", 0.2, { at = "self", range = 20, brightness = 3, life = 0.3, c = "primary" }),
		}),
		impact = P(nil, {
			L("flash", 0, { at = "target", size = 7, life = 0.14, c = "white", c2 = "glow" }),
			L("slash", 0, {
				at = "target",
				length = 18,
				width = 0.35,
				roll = 0,
				life = 0.2,
				c = "glow",
				c2 = "white",
			}),
			L("shake", 0, { power = 0.25, life = 0.2 }),
			L("hitstop", 0, { life = 0.07 }),
			L(
				"ring",
				0.07,
				{ at = "self", radius = 9, life = 0.4, flat = 0, c = "primary", c2 = "glow" }
			),
			L(
				"ring",
				0.12,
				{ at = "self", radius = 5, life = 0.35, flat = 1, c = "glow", c2 = "white" }
			),
			L(
				"shards",
				0.08,
				{ at = "target", count = 10, length = 4, speed = 36, life = 0.4, c = "primary" }
			),
			L("sparks", 0.25, {
				at = "self",
				count = 24,
				speed = 36,
				spread = 180,
				gravity = 40,
				life = 0.4,
				c = "primary",
				c2 = "glow",
			}),
			L("dust", 0.3, {
				at = "ground_front",
				n = 2,
				count = 8,
				size = 3.5,
				speed = 8,
				life = 0.6,
				c = "secondary",
			}),
			L("debris", 0.4, { at = "ground_front", n = 2, count = 6, power = 24 }),
		}),
	},
	slot_g = {
		cast = P(nil, {
			L("circle", 0, { at = "ground_front", n = 4, radius = 10, life = 0.8, c = "primary" }),
			L("charge", 0, { life = 0.7 }),
			L("fov", 0, { amount = -6, life = 0.35 }),
			L("vignette", 0.05, { strength = 0.4, life = 0.7 }),
			L("ring", 0, {
				at = "front",
				n = 4,
				radius = 7,
				life = 0.5,
				flat = 0,
				c = "primary",
				c2 = "glow",
			}),
			L(
				"ring",
				0.07,
				{ at = "front", n = 10, radius = 9, life = 0.5, flat = 0, c = "glow", c2 = "white" }
			),
			L("ring", 0.14, {
				at = "front",
				n = 16,
				radius = 11,
				life = 0.5,
				flat = 0,
				c = "primary",
				c2 = "white",
			}),
			L(
				"light",
				0.15,
				{ at = "self", range = 30, brightness = 5, life = 0.4, c = "primary" }
			),
			L("dust", 0.1, {
				at = "ground_front",
				n = 6,
				count = 10,
				size = 4.1,
				speed = 10,
				life = 0.7,
				c = "secondary",
			}),
		}),
		impact = P(nil, {
			L("flash", 0, { at = "target", size = 13, life = 0.16, c = "white", c2 = "glow" }),
			L(
				"beam",
				0,
				{ at = "target", range = 30, width = 1.5, life = 0.3, c = "primary", c2 = "white" }
			),
			L(
				"cross",
				0,
				{ at = "target", length = 26, width = 0.2, life = 0.35, c = "glow", c2 = "white" }
			),
			L("slash", 0, {
				at = "target",
				length = 26,
				width = 0.28,
				roll = 0,
				life = 0.24,
				c = "primary",
				c2 = "white",
			}),
			L("shake", 0, { power = 0.5, life = 0.25 }),
			L("hitstop", 0, { life = 0.1 }),
			L("ring", 0.07, {
				at = "ground_target",
				radius = 16,
				life = 0.55,
				flat = 1,
				c = "glow",
				c2 = "white",
			}),
			L(
				"ring",
				0.12,
				{ at = "target", radius = 9, life = 0.4, flat = 0, c = "primary", c2 = "glow" }
			),
			L(
				"shards",
				0.08,
				{ at = "target", count = 22, length = 5, speed = 48, life = 0.4, c = "primary" }
			),
			L("sparks", 0.25, {
				at = "target",
				count = 34,
				speed = 62,
				spread = 90,
				gravity = 50,
				life = 0.35,
				c = "primary",
				c2 = "glow",
			}),
			L("fissure", 0.35, { at = "ground_target", length = 24, branches = 5 }),
			L("dust", 0.3, {
				at = "ground_target",
				count = 12,
				size = 5,
				speed = 12,
				life = 0.8,
				c = "secondary",
			}),
			L("debris", 0.45, { at = "ground_target", count = 16, power = 30 }),
			L("light", 0, { at = "target", range = 38, brightness = 6, life = 0.3, c = "glow" }),
		}),
	},
}
