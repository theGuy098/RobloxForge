--!strict
-- Signature des touches R, F et G de la catégorie dagues : ouverture (cast) avant la chaîne de briques,
-- finale (impact) après la dernière. Généré par tools/vfx/slots.py ; palette de l'arme au rendu.
local FxDsl = require("../../FxDsl")
local P, L = FxDsl.P, FxDsl.L

return {
	slot_r = {
		cast = P(nil, {
			L("afterimage", 0, {}),
			L("afterimage", 0.06, {}),
			L("streaks", 0, {
				at = "self",
				count = 8,
				length = 4.5,
				spread = 12,
				speed = 120,
				life = 0.14,
				c = "glow",
			}),
			L("streaks", 0.04, {
				at = "self",
				count = 6,
				length = 5,
				spread = 8,
				speed = 110,
				life = 0.16,
				c = "primary",
			}),
			L("fov", 0.02, { amount = -2, life = 0.15 }),
			L("circle", 0.18, { at = "ground_front", n = 0, radius = 3.6, life = 0.4, c = "dark" }),
		}),
		impact = P(nil, {
			L("flash", 0, { at = "target", size = 7, life = 0.12, c = "white", c2 = "glow" }),
			L("cross", 0, {
				at = "target",
				length = 16,
				width = 0.2,
				life = 0.22,
				lift = 1,
				c = "dark",
				c2 = "white",
			}),
			L("slash", 0, {
				at = "target",
				length = 13,
				width = 0.3,
				roll = 35,
				life = 0.18,
				c = "primary",
				c2 = "white",
			}),
			L(
				"ring",
				0.08,
				{ at = "target", radius = 5, life = 0.25, flat = 1, c = "primary", c2 = "glow" }
			),
			L("streaks", 0.07, {
				at = "target",
				count = 8,
				length = 5,
				spread = 25,
				speed = 90,
				life = 0.16,
				c = "glow",
			}),
			L(
				"shards",
				0.2,
				{ at = "target", count = 8, length = 2.5, speed = 40, life = 0.4, c = "dark" }
			),
			L("sparks", 0.25, {
				at = "target",
				count = 14,
				speed = 35,
				spread = 60,
				gravity = 40,
				life = 0.35,
				c = "primary",
				c2 = "glow",
			}),
			L("dust", 0.3, {
				at = "ground_target",
				count = 6,
				size = 3,
				speed = 8,
				life = 0.6,
				c = "secondary",
			}),
			L("shake", 0, { power = 0.1, life = 0.15 }),
			L("hitstop", 0, { life = 0.05 }),
		}),
	},
	slot_f = {
		cast = P(nil, {
			L("flash", 0, { at = "tip", size = 4, life = 0.1, c = "white", c2 = "glow" }),
			L("streaks", 0, {
				at = "front",
				n = 1,
				count = 6,
				length = 4.5,
				spread = 10,
				speed = 100,
				life = 0.14,
				c = "dark",
			}),
			L("sparks", 0.02, {
				at = "tip",
				count = 10,
				speed = 45,
				spread = 20,
				life = 0.2,
				c = "primary",
				c2 = "white",
			}),
			L("tint", 0.01, { strength = 0.18, life = 0.2 }),
			L(
				"circle",
				0.16,
				{ at = "ground_front", n = 1, radius = 4, life = 0.4, c = "secondary" }
			),
		}),
		impact = P(nil, {
			L("flash", 0, { at = "target", size = 7, life = 0.12, c = "white", c2 = "glow" }),
			L("slash", 0, {
				at = "target",
				length = 14,
				width = 0.28,
				roll = -60,
				life = 0.16,
				c = "primary",
				c2 = "white",
			}),
			L("slash", 0.035, {
				at = "target",
				length = 13,
				width = 0.26,
				roll = 60,
				life = 0.16,
				c = "primary",
				c2 = "white",
			}),
			L("slash", 0.07, {
				at = "target",
				length = 14,
				width = 0.28,
				roll = -60,
				life = 0.16,
				c = "primary",
				c2 = "white",
			}),
			L("slash", 0.105, {
				at = "target",
				length = 13,
				width = 0.26,
				roll = 60,
				life = 0.16,
				c = "primary",
				c2 = "white",
			}),
			L("slash", 0.14, {
				at = "target",
				length = 15,
				width = 0.3,
				roll = -60,
				life = 0.18,
				c = "dark",
				c2 = "white",
			}),
			L("sparks", 0.03, {
				at = "target",
				count = 26,
				speed = 60,
				spread = 22,
				gravity = 30,
				life = 0.3,
				c = "primary",
				c2 = "glow",
			}),
			L("sparks", 0.12, {
				at = "target",
				count = 14,
				speed = 40,
				spread = 18,
				gravity = 50,
				life = 0.25,
				c = "glow",
			}),
			L("dust", 0.25, {
				at = "ground_target",
				count = 8,
				size = 3,
				speed = 7,
				life = 0.6,
				c = "secondary",
			}),
			L("shake", 0, { power = 0.12, life = 0.15 }),
		}),
	},
	slot_g = {
		cast = P(nil, {
			L(
				"ring",
				0,
				{ at = "self", radius = 8, life = 0.5, flat = 1, c = "dark", c2 = "white" }
			),
			L(
				"ring",
				0.07,
				{ at = "self", radius = 6, life = 0.45, flat = 0, c = "white", c2 = "dark" }
			),
			L("streaks", 0, {
				at = "self",
				count = 20,
				length = 6,
				spread = 180,
				speed = 70,
				life = 0.3,
				c = "dark",
			}),
			L("vignette", 0, { strength = 0.5, life = 0.8 }),
			L("fov", 0.02, { amount = -4, life = 0.3 }),
			L("sparks", 0.05, {
				at = "self",
				count = 16,
				speed = 30,
				spread = 170,
				gravity = -10,
				life = 0.35,
				c = "glow",
			}),
			L(
				"circle",
				0.15,
				{ at = "ground_front", n = 0, radius = 9, life = 1, c = "secondary" }
			),
			L("light", 0.1, { at = "self", range = 30, brightness = 5, life = 0.4, c = "dark" }),
			L(
				"ring",
				0.12,
				{ at = "self", radius = 12, life = 0.6, flat = 0, c = "white", c2 = "glow" }
			),
		}),
		impact = P(nil, {
			L("flash", 0, { at = "target", size = 13, life = 0.2, c = "white", c2 = "dark" }),
			L(
				"ring",
				0,
				{ at = "target", radius = 14, life = 0.45, flat = 1, c = "dark", c2 = "white" }
			),
			L("cross", 0, {
				at = "target",
				length = 22,
				width = 0.35,
				life = 0.35,
				c = "primary",
				c2 = "white",
			}),
			L(
				"ring",
				0.06,
				{ at = "target", radius = 10, life = 0.4, flat = 0, c = "white", c2 = "glow" }
			),
			L(
				"ring",
				0.13,
				{ at = "target", radius = 16, life = 0.55, flat = 1, c = "dark", c2 = "white" }
			),
			L("streaks", 0.07, {
				at = "target",
				count = 24,
				length = 7,
				spread = 170,
				speed = 90,
				life = 0.3,
				c = "glow",
			}),
			L("sparks", 0.09, {
				at = "target",
				count = 30,
				speed = 60,
				spread = 110,
				gravity = 20,
				life = 0.35,
				c = "secondary",
				c2 = "white",
			}),
			L(
				"shards",
				0.22,
				{ at = "target", count = 16, length = 6, speed = 40, life = 0.6, c = "dark" }
			),
			L("debris", 0.25, { at = "ground_target", count = 14, power = 30 }),
			L("light", 0, { at = "target", range = 36, brightness = 6, life = 0.35, c = "glow" }),
			L(
				"fissure",
				0.2,
				{ at = "ground_front", n = 2, length = 20, branches = 5, c = "dark" }
			),
			L("vignette", 0.05, { strength = 0.6, life = 0.9 }),
			L("shake", 0, { power = 0.5, life = 0.35 }),
			L("hitstop", 0, { life = 0.1 }),
		}),
	},
}
