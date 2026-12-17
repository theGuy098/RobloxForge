--!strict
-- Signature des touches R, F et G de la catégorie batons_lumiere : ouverture (cast) avant la chaîne de briques,
-- finale (impact) après la dernière. Généré par tools/vfx/slots.py ; palette de l'arme au rendu.
local FxDsl = require("../../FxDsl")
local P, L = FxDsl.P, FxDsl.L

return {
	-- R : Colonne céleste. Cercle au sol, lumière qui monte, puis trois colonnes qui tombent.
	slot_r = {
		cast = P(nil, {
			L("circle", 0, { at = "ground_front", n = 0, radius = 9, life = 0.9, c = "primary" }),
			L("light", 0.15, { at = "self", range = 22, brightness = 3, life = 0.35, c = "glow" }),
			L("sparks", 0.18, {
				at = "ground_front",
				n = 0,
				count = 12,
				speed = 16,
				spread = 80,
				life = 0.45,
				gravity = -12,
				c = "primary",
				c2 = "white",
			}),
			L("circle", 0.22, { at = "ground_front", n = 0, radius = 5, life = 0.6, c = "white" }),
		}),
		impact = P(nil, {
			L("flash", 0, { at = "target", size = 14, life = 0.2, c = "white", c2 = "glow" }),
			L("shock", 0, { at = "ground_target", radius = 12 }),
			L(
				"meteor",
				0,
				{ at = "ground_target", radius = 4.5, fall = 0.3, c = "primary", c2 = "secondary" }
			),
			L(
				"meteor",
				0.04,
				{ at = "ground_target", radius = 4.5, fall = 0.35, c = "primary", c2 = "secondary" }
			),
			L(
				"meteor",
				0.08,
				{ at = "ground_target", radius = 4.5, fall = 0.4, c = "primary", c2 = "secondary" }
			),
			L("ring", 0.08, {
				at = "ground_target",
				radius = 12,
				life = 0.4,
				flat = 1,
				c = "glow",
				c2 = "primary",
			}),
			L("sparks", 0.1, {
				at = "target",
				count = 20,
				speed = 50,
				spread = 70,
				life = 0.3,
				c = "primary",
				c2 = "white",
			}),
			L("debris", 0.25, { at = "ground_target", count = 14, power = 30 }),
			L("fissure", 0.2, { at = "ground_target", length = 16, branches = 4 }),
			L("shake", 0, { power = 0.35, life = 0.25 }),
		}),
	},
	-- F : Rayon d'aube. Étincelles qui montent au bout du bâton, puis un rayon fin et long.
	slot_f = {
		cast = P(nil, {
			L("flash", 0, { at = "tip", size = 5, life = 0.14, c = "white", c2 = "glow" }),
			L("charge", 0, { life = 0.5 }),
			L("light", 0.15, { at = "self", range = 26, brightness = 4, life = 0.3, c = "glow" }),
			L("sparks", 0.18, {
				at = "tip",
				count = 10,
				speed = 30,
				spread = 60,
				life = 0.25,
				gravity = -8,
				c = "primary",
				c2 = "white",
			}),
		}),
		impact = P(nil, {
			L("flash", 0, { at = "target", size = 9, life = 0.16, c = "white", c2 = "glow" }),
			L("cross", 0, {
				at = "target",
				length = 16,
				width = 0.3,
				life = 0.3,
				lift = 1,
				c = "primary",
				c2 = "white",
			}),
			L("beam", 0, { range = 36, width = 1.5, life = 0.4, c = "primary", c2 = "white" }),
			L(
				"ring",
				0.08,
				{ at = "target", radius = 7, life = 0.35, flat = 1, c = "glow", c2 = "primary" }
			),
			L("sparks", 0.1, {
				at = "target",
				count = 18,
				speed = 55,
				spread = 80,
				life = 0.3,
				c = "primary",
				c2 = "white",
			}),
			L("light", 0, { at = "target", range = 24, brightness = 4, life = 0.3, c = "glow" }),
			L("sparks", 0.3, {
				at = "target",
				count = 12,
				speed = 14,
				spread = 90,
				life = 0.5,
				gravity = 30,
				c = "secondary",
				c2 = "glow",
			}),
			L(
				"shards",
				0.25,
				{ at = "ground_target", count = 10, length = 3, speed = 28, life = 0.5, c = "glow" }
			),
			L("dust", 0.35, {
				at = "ground_target",
				count = 8,
				size = 3.5,
				speed = 9,
				life = 0.6,
				c = "secondary",
			}),
			L("shake", 0, { power = 0.2, life = 0.2 }),
		}),
	},
	-- G : Jugement solaire. Halo qui se charge, trois anneaux espacés de 0,08 s, lumière 7, fov et tint.
	slot_g = {
		cast = P(nil, {
			L("circle", 0, { at = "self", radius = 12, life = 1, c = "glow" }),
			L("charge", 0, { life = 1 }),
			L("sparks", 0.1, {
				at = "ground_front",
				n = 2,
				count = 16,
				speed = 22,
				spread = 90,
				life = 0.5,
				gravity = -12,
				c = "primary",
				c2 = "white",
			}),
			L(
				"ring",
				0.12,
				{ at = "self", radius = 14, life = 0.6, flat = 1, c = "glow", c2 = "white" }
			),
			L(
				"light",
				0.15,
				{ at = "self", range = 34, brightness = 5, life = 0.5, c = "primary" }
			),
			L("streaks", 0.16, {
				at = "self",
				count = 12,
				length = 5,
				spread = 180,
				speed = 40,
				life = 0.3,
				c = "glow",
			}),
			L("tint", 0, { strength = 0.2, life = 0.5 }),
		}),
		impact = P(nil, {
			L("flash", 0, { at = "target", size = 14, life = 0.2, c = "white", c2 = "glow" }),
			L("cross", 0, {
				at = "target",
				length = 30,
				width = 0.25,
				life = 0.45,
				lift = 1,
				c = "primary",
				c2 = "white",
			}),
			L("shock", 0, { at = "ground_target", radius = 16 }),
			L("ring", 0.06, {
				at = "ground_target",
				radius = 12,
				life = 0.5,
				flat = 1,
				c = "primary",
				c2 = "glow",
			}),
			L("ring", 0.14, {
				at = "ground_target",
				radius = 18,
				life = 0.55,
				flat = 1,
				c = "glow",
				c2 = "white",
			}),
			L(
				"ring",
				0.22,
				{ at = "target", radius = 22, life = 0.6, flat = 0, c = "secondary", c2 = "glow" }
			),
			L("sparks", 0.1, {
				at = "target",
				count = 30,
				speed = 60,
				spread = 90,
				life = 0.35,
				c = "primary",
				c2 = "white",
			}),
			L("debris", 0.25, { at = "ground_target", count = 22, power = 40 }),
			L("dust", 0.3, {
				at = "ground_target",
				count = 12,
				size = 5,
				speed = 12,
				life = 0.7,
				c = "secondary",
			}),
			L("fissure", 0.2, { at = "ground_target", length = 24, branches = 7 }),
			L("sparks", 0.3, {
				at = "target",
				count = 18,
				speed = 14,
				spread = 110,
				life = 0.6,
				gravity = 30,
				c = "glow",
				c2 = "primary",
			}),
			L("light", 0, { at = "target", range = 44, brightness = 7, life = 0.4, c = "glow" }),
			L("fov", 0, { amount = 7, life = 0.3 }),
			L("shake", 0, { power = 0.45, life = 0.25 }),
		}),
	},
}
