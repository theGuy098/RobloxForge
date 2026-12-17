--!strict
-- Signature des touches R, F et G de la catégorie epees : ouverture (cast) avant la chaîne de briques,
-- finale (impact) après la dernière. Généré par tools/vfx/slots.py ; palette de l'arme au rendu.
local FxDsl = require("../../FxDsl")
local P, L = FxDsl.P, FxDsl.L

return {
	-- R « Percée fulgurante » : ruée en ligne, traînée + afterimage, trait long et croix à l'arrivée.
	slot_r = {
		cast = P(nil, {
			L("afterimage", 0, {}),
			L("streaks", 0, {
				at = "self",
				count = 12,
				length = 7,
				spread = 12,
				speed = 110,
				life = 0.2,
				c = "glow",
			}),
			L("circle", 0, { at = "ground_front", n = 0, radius = 4.9, life = 0.5, c = "primary" }),
			L("sparks", 0.05, {
				at = "tip",
				count = 8,
				speed = 40,
				spread = 40,
				life = 0.2,
				c = "primary",
				c2 = "glow",
			}),
			L("light", 0.16, { at = "self", range = 22, brightness = 3, life = 0.25, c = "glow" }),
		}),
		impact = P(nil, {
			L("flash", 0, { at = "target", size = 8, life = 0.14, c = "white", c2 = "glow" }),
			L("slash", 0, {
				at = "target",
				length = 22,
				width = 0.35,
				roll = 0,
				life = 0.24,
				c = "primary",
				c2 = "white",
			}),
			L(
				"cross",
				0,
				{
					at = "target",
					length = 14,
					width = 0.3,
					life = 0.26,
					c = "primary",
					c2 = "white",
				}
			),
			L("light", 0, { at = "target", range = 28, brightness = 4, life = 0.25, c = "glow" }),
			L(
				"ring",
				0.06,
				{ at = "target", radius = 6, life = 0.3, flat = 1, c = "primary", c2 = "glow" }
			),
			L("sparks", 0.1, {
				at = "target",
				count = 22,
				speed = 55,
				spread = 70,
				life = 0.3,
				c = "glow",
				c2 = "primary",
			}),
			L("dust", 0.25, {
				at = "ground_target",
				count = 10,
				size = 4,
				speed = 10,
				life = 0.6,
				c = "secondary",
			}),
			L("fissure", 0.3, { at = "ground_target", length = 16, branches = 4, c = "dark" }),
			L("shake", 0, { power = 0.3, life = 0.2 }),
			L("fov", 0, { amount = 5, life = 0.22 }),
		}),
	},
	-- F « Croix d'acier » : onde projetée, deux lames croisées à +45 et −45 à l'arrivée.
	slot_f = {
		cast = P(nil, {
			L("flash", 0, { at = "tip", size = 5, life = 0.14, c = "white", c2 = "glow" }),
			L("sparks", 0, {
				at = "tip",
				count = 12,
				speed = 40,
				spread = 50,
				life = 0.22,
				c = "primary",
				c2 = "glow",
				gravity = -6,
			}),
			L("circle", 0, { at = "ground_front", n = 2, radius = 6, life = 0.6, c = "secondary" }),
			L("streaks", 0.05, {
				at = "front",
				n = 3,
				count = 8,
				length = 4,
				spread = 22,
				speed = 100,
				life = 0.2,
				c = "primary",
			}),
			L(
				"light",
				0.18,
				{ at = "self", range = 20, brightness = 3, life = 0.25, c = "primary" }
			),
		}),
		impact = P(nil, {
			L("flash", 0, { at = "target", size = 9, life = 0.16, c = "white", c2 = "glow" }),
			L("wave", 0, {
				at = "front",
				n = 2,
				range = 20,
				width = 5,
				speed = 85,
				cross = 1,
				c = "primary",
				c2 = "white",
			}),
			L("slash", 0, {
				at = "target",
				length = 16,
				width = 0.4,
				roll = 45,
				life = 0.22,
				c = "primary",
				c2 = "white",
			}),
			L("slash", 0, {
				at = "target",
				length = 16,
				width = 0.4,
				roll = -45,
				life = 0.22,
				c = "secondary",
				c2 = "white",
			}),
			L(
				"ring",
				0.07,
				{ at = "target", radius = 8, life = 0.35, flat = 0, c = "secondary", c2 = "white" }
			),
			L("sparks", 0.08, {
				at = "target",
				count = 24,
				speed = 56,
				spread = 75,
				life = 0.3,
				c = "primary",
				c2 = "glow",
			}),
			L("dust", 0.25, {
				at = "ground_target",
				count = 10,
				size = 4,
				speed = 12,
				life = 0.7,
				c = "secondary",
			}),
			L("debris", 0.3, { at = "ground_target", count = 14, power = 30, c = "dark" }),
			L("shake", 0, { power = 0.34, life = 0.24 }),
			L("hitstop", 0, { life = 0.08 }),
		}),
	},
	-- G « Tempête de lames » : lames qui montent, trois anneaux, croix géante, vignette et fov.
	slot_g = {
		cast = P(nil, {
			L(
				"circle",
				0,
				{ at = "ground_front", n = 4, radius = 10.27, life = 0.9, c = "secondary" }
			),
			L("charge", 0, { life = 0.7 }),
			L("fov", 0, { amount = -6, life = 0.3 }),
			L("streaks", 0.05, {
				at = "self",
				count = 16,
				length = 5,
				spread = 120,
				speed = 90,
				life = 0.25,
				c = "glow",
			}),
			L("dust", 0.1, {
				at = "ground_front",
				n = 0,
				count = 10,
				size = 4,
				speed = 10,
				life = 0.7,
				c = "secondary",
			}),
			L("vignette", 0.05, { strength = 0.4, life = 0.7 }),
			L("slash", 0.1, {
				at = "front",
				n = 2,
				length = 16,
				width = 0.4,
				roll = 0,
				life = 0.2,
				c = "primary",
				c2 = "white",
			}),
			L("ring", 0.12, {
				at = "front",
				n = 0,
				radius = 12,
				life = 0.6,
				flat = 1,
				c = "secondary",
				c2 = "white",
			}),
			L("slash", 0.14, {
				at = "front",
				n = 2,
				length = 14,
				width = 0.35,
				roll = 80,
				life = 0.2,
				c = "primary",
				c2 = "white",
			}),
			L("sparks", 0.12, {
				at = "self",
				count = 20,
				speed = 40,
				spread = 180,
				life = 0.3,
				c = "primary",
				c2 = "glow",
			}),
			L(
				"light",
				0.15,
				{ at = "self", range = 34, brightness = 5, life = 0.5, c = "primary" }
			),
		}),
		impact = P(nil, {
			L("flash", 0, { at = "target", size = 13, life = 0.16, c = "white", c2 = "glow" }),
			L(
				"cross",
				0,
				{ at = "target", length = 34, width = 0.6, life = 0.5, c = "primary", c2 = "white" }
			),
			L("slash", 0, {
				at = "target",
				length = 30,
				width = 0.3,
				roll = 15,
				life = 0.26,
				c = "primary",
				c2 = "white",
			}),
			L("light", 0, { at = "target", range = 40, brightness = 6, life = 0.3, c = "glow" }),
			L(
				"ring",
				0.06,
				{ at = "target", radius = 14, life = 0.4, flat = 1, c = "primary", c2 = "glow" }
			),
			L("slash", 0.06, {
				at = "target",
				length = 26,
				width = 0.35,
				roll = -50,
				life = 0.22,
				c = "secondary",
				c2 = "white",
			}),
			L(
				"shards",
				0.06,
				{ at = "target", count = 28, length = 6, speed = 55, life = 0.45, c = "primary" }
			),
			L(
				"ring",
				0.12,
				{ at = "target", radius = 20, life = 0.45, flat = 0, c = "secondary", c2 = "white" }
			),
			L("slash", 0.12, {
				at = "target",
				length = 24,
				width = 0.3,
				roll = 70,
				life = 0.2,
				c = "primary",
				c2 = "white",
			}),
			L("sparks", 0.08, {
				at = "target",
				count = 36,
				speed = 70,
				spread = 120,
				life = 0.35,
				c = "primary",
				c2 = "glow",
			}),
			L(
				"ring",
				0.18,
				{
					at = "ground_target",
					radius = 24,
					life = 0.5,
					flat = 1,
					c = "glow",
					c2 = "white",
				}
			),
			L("dust", 0.25, {
				at = "ground_target",
				count = 14,
				size = 5,
				speed = 14,
				life = 0.7,
				c = "secondary",
			}),
			L("shake", 0, { power = 0.55, life = 0.3 }),
			L("vignette", 0.05, { strength = 0.45, life = 0.6 }),
		}),
	},
}
