--!strict
-- Signature des touches R, F et G de la catégorie batons_damnes : ouverture (cast) avant la chaîne de briques,
-- finale (impact) après la dernière. Généré par tools/vfx/slots.py ; palette de l'arme au rendu.
local FxDsl = require("../../FxDsl")
local P, L = FxDsl.P, FxDsl.L

return {
	-- R « Cercle maudit » : invocation. Grand cercle au sol, summon, vignette.
	slot_r = {
		cast = P(nil, {
			L("circle", 0, { at = "ground_front", n = 3, radius = 9.4, life = 1.1, c = "dark" }),
			L("vignette", 0, { strength = 0.35, life = 0.5 }),
			L("summon", 0.1, { radius = 9.4, count = 7, c = "dark" }),
			L("sparks", 0.12, {
				at = "ground_front",
				n = 3,
				count = 14,
				speed = 20,
				spread = 90,
				life = 0.5,
				gravity = -10,
				c = "primary",
				c2 = "white",
			}),
			L(
				"circle",
				0.2,
				{ at = "ground_front", n = 3, radius = 12, life = 0.8, c = "primary" }
			),
		}),
		impact = P(nil, {
			L("flash", 0, { at = "target", size = 8, life = 0.1, c = "white", c2 = "glow" }),
			L("shock", 0, { at = "ground_target", radius = 11, c = "dark" }),
			L("ring", 0.08, {
				at = "ground_target",
				radius = 9,
				life = 0.4,
				flat = 1,
				c = "primary",
				c2 = "glow",
			}),
			L("sparks", 0.1, {
				at = "target",
				count = 24,
				speed = 50,
				spread = 60,
				life = 0.35,
				c = "primary",
				c2 = "glow",
			}),
			L(
				"shards",
				0.06,
				{ at = "target", count = 14, length = 3.5, speed = 34, life = 0.45, c = "dark" }
			),
			L("fissure", 0.2, { at = "ground_target", length = 19.5, branches = 5, c = "dark" }),
			L("debris", 0.25, { at = "ground_target", count = 18, power = 40 }),
			L("dust", 0.3, {
				at = "ground_target",
				count = 10,
				size = 4.75,
				speed = 12,
				life = 0.7,
				c = "secondary",
			}),
			L("vignette", 0, { strength = 0.6, life = 0.8 }),
			L("shake", 0, { power = 0.3, life = 0.22 }),
		}),
	},
	-- F « Éclair sombre » : traits sombres rapides, bolt, slash croisés, flash blanc.
	slot_f = {
		cast = P(nil, {
			L("afterimage", 0, { at = "self" }),
			L("flash", 0, { at = "tip", size = 5.5, life = 0.14, c = "white", c2 = "glow" }),
			L("bolt", 0.03, {
				at = "tip",
				length = 14,
				count = 3,
				jitter = 0.22,
				width = 0.25,
				life = 0.18,
				spread = 40,
				c = "dark",
			}),
			L("streaks", 0.05, {
				at = "front",
				n = 3,
				count = 8,
				length = 4.25,
				spread = 22,
				speed = 100,
				life = 0.2,
				c = "dark",
			}),
			L("charge", 0.2, { at = "self", life = 0.5, c = "primary" }),
		}),
		impact = P(nil, {
			L("flash", 0, { at = "target", size = 7, life = 0.1, c = "white", c2 = "glow" }),
			L("slash", 0, {
				at = "target",
				length = 16,
				width = 0.3,
				roll = 45,
				life = 0.2,
				c = "dark",
				c2 = "white",
			}),
			L("slash", 0.07, {
				at = "target",
				length = 14,
				width = 0.25,
				roll = -45,
				life = 0.18,
				c = "primary",
				c2 = "white",
			}),
			L("bolt", 0.1, {
				at = "target",
				length = 14,
				count = 4,
				jitter = 0.3,
				width = 0.2,
				life = 0.2,
				spread = 90,
				c = "dark",
			}),
			L("streaks", 0.08, {
				at = "target",
				count = 16,
				length = 6,
				spread = 120,
				speed = 90,
				life = 0.2,
				c = "glow",
			}),
			L("sparks", 0.25, {
				at = "target",
				count = 14,
				speed = 30,
				spread = 70,
				life = 0.5,
				gravity = 40,
				c = "primary",
				c2 = "glow",
			}),
			L(
				"dust",
				0.4,
				{
					at = "ground_target",
					count = 6,
					size = 3,
					speed = 8,
					life = 0.6,
					c = "secondary",
				}
			),
			L("light", 0, { at = "target", range = 28, brightness = 5, life = 0.25, c = "glow" }),
			L("shake", 0, { power = 0.25, life = 0.18 }),
			L("hitstop", 0, { life = 0.06 }),
		}),
	},
	-- G « Rituel du vide » : ultime. Cercle géant, 3 anneaux dark/white, vignette + tint + shake.
	slot_g = {
		cast = P(nil, {
			L("circle", 0, { at = "ground_front", n = 3, radius = 14, life = 1.2, c = "dark" }),
			L("vignette", 0, { strength = 0.4, life = 0.6 }),
			L("summon", 0.1, { radius = 11, count = 5, c = "dark" }),
			L("sparks", 0.1, {
				at = "ground_front",
				n = 3,
				count = 18,
				speed = 24,
				spread = 100,
				life = 0.5,
				gravity = -14,
				c = "primary",
				c2 = "white",
			}),
			L("tint", 0, { strength = 0.2, life = 0.5 }),
			L("ring", 0.12, {
				at = "ground_front",
				n = 0,
				radius = 14,
				life = 0.6,
				flat = 1,
				c = "dark",
				c2 = "white",
			}),
			L(
				"light",
				0.15,
				{ at = "self", range = 34, brightness = 5, life = 0.5, c = "primary" }
			),
		}),
		impact = P(nil, {
			L("flash", 0, { at = "target", size = 13, life = 0.1, c = "white", c2 = "glow" }),
			L("shock", 0, { at = "ground_target", radius = 16, c = "dark" }),
			L("ring", 0.06, {
				at = "ground_target",
				radius = 13,
				life = 0.4,
				flat = 1,
				c = "primary",
				c2 = "glow",
			}),
			L(
				"ring",
				0.14,
				{
					at = "ground_target",
					radius = 18,
					life = 0.5,
					flat = 1,
					c = "dark",
					c2 = "white",
				}
			),
			L(
				"ring",
				0.22,
				{
					at = "ground_target",
					radius = 22,
					life = 0.6,
					flat = 1,
					c = "dark",
					c2 = "white",
				}
			),
			L("sparks", 0.08, {
				at = "target",
				count = 35,
				speed = 62,
				spread = 90,
				life = 0.35,
				c = "primary",
				c2 = "glow",
			}),
			L(
				"shards",
				0.06,
				{ at = "target", count = 20, length = 4, speed = 40, life = 0.5, c = "dark" }
			),
			L("light", 0, { at = "target", range = 40, brightness = 6, life = 0.3, c = "glow" }),
			L("fissure", 0.2, { at = "ground_target", length = 26, branches = 7, c = "dark" }),
			L("debris", 0.25, { at = "ground_target", count = 26, power = 40 }),
			L("dust", 0.3, {
				at = "ground_target",
				count = 14,
				size = 5.5,
				speed = 12,
				life = 0.9,
				c = "secondary",
			}),
			L("tint", 0, { strength = 0.3, life = 0.6 }),
			L("vignette", 0.05, { strength = 0.5, life = 0.8 }),
			L("shake", 0, { power = 0.5, life = 0.3 }),
		}),
	},
}
