--!strict
-- Signature des touches R, F et G de la catégorie fleaux : ouverture (cast) avant la chaîne de briques,
-- finale (impact) après la dernière. Généré par tools/vfx/slots.py ; palette de l'arme au rendu.
local FxDsl = require("../../FxDsl")
local P, L = FxDsl.P, FxDsl.L

return {
	-- R « Tempête de chaînes » : 3 tours autour de soi (anneaux verticaux et horizontaux), traits à 360°.
	slot_r = {
		cast = P(nil, {
			L("streaks", 0, {
				at = "self",
				count = 22,
				length = 6,
				spread = 180,
				speed = 85,
				life = 0.3,
				c = "primary",
			}),
			L(
				"ring",
				0,
				{ at = "self", radius = 8, life = 0.42, flat = 0, c = "primary", c2 = "glow" }
			),
			L(
				"ring",
				0.15,
				{ at = "self", radius = 11, life = 0.45, flat = 1, c = "secondary", c2 = "white" }
			),
			L(
				"ring",
				0.3,
				{ at = "self", radius = 8.5, life = 0.4, flat = 0, c = "glow", c2 = "white" }
			),
			L("circle", 0.18, { at = "self", radius = 9, life = 0.8, c = "secondary" }),
			L("debris", 0.1, { at = "ground_front", count = 8, power = 16, c = "secondary" }),
		}),
		impact = P(nil, {
			L("flash", 0, { at = "target", size = 8, life = 0.14, c = "white", c2 = "glow" }),
			L("slash", 0, {
				at = "target",
				length = 16,
				width = 0.3,
				roll = 62,
				life = 0.16,
				lift = 1.2,
				c = "primary",
				c2 = "white",
			}),
			L(
				"ring",
				0.08,
				{ at = "target", radius = 10, life = 0.34, flat = 0, c = "secondary", c2 = "white" }
			),
			L("streaks", 0.1, {
				at = "target",
				count = 18,
				length = 5,
				spread = 150,
				speed = 80,
				life = 0.24,
				c = "glow",
			}),
			L("sparks", 0.12, {
				at = "target",
				count = 18,
				speed = 42,
				spread = 90,
				life = 0.32,
				gravity = 35,
				c = "primary",
				c2 = "glow",
			}),
			L("light", 0, { at = "target", range = 24, brightness = 3, life = 0.3, c = "glow" }),
			L("fissure", 0.2, { at = "ground_target", length = 14, branches = 4, c = "secondary" }),
			L("debris", 0.22, { at = "ground_target", count = 16, power = 24, c = "secondary" }),
			L(
				"dust",
				0.35,
				{ at = "ground_target", count = 12, size = 4, speed = 10, life = 0.8, c = "dark" }
			),
			L("shake", 0, { power = 0.25, life = 0.2 }),
		}),
	},
	-- F « Lancer de boule » : onde projetée étroite (slash long), boule = flash au bout, impact écrasant.
	slot_f = {
		cast = P(nil, {
			L("streaks", 0, {
				at = "front",
				n = 2,
				count = 8,
				length = 6,
				spread = 12,
				speed = 110,
				life = 0.18,
				c = "primary",
			}),
			L("charge", 0, { at = "tip", life = 0.4, c = "glow" }),
			L("slash", 0.02, {
				at = "front",
				n = 2,
				length = 16,
				width = 0.3,
				roll = 0,
				life = 0.18,
				c = "primary",
				c2 = "white",
			}),
			L("light", 0.15, { at = "tip", range = 18, brightness = 2, life = 0.22, c = "glow" }),
			L("flash", 0.2, { at = "tip", size = 5, life = 0.14, c = "white", c2 = "glow" }),
		}),
		impact = P(nil, {
			L("flash", 0, { at = "target", size = 10, life = 0.14, c = "white", c2 = "glow" }),
			L("cross", 0, {
				at = "target",
				length = 20,
				width = 0.3,
				life = 0.3,
				lift = 2,
				c = "primary",
				c2 = "white",
			}),
			L("shock", 0.06, { at = "ground_target", radius = 13, c = "secondary" }),
			L("streaks", 0.07, {
				at = "target",
				count = 14,
				length = 5,
				spread = 45,
				speed = 90,
				life = 0.22,
				c = "glow",
			}),
			L("fissure", 0.2, { at = "ground_target", length = 18, branches = 5, c = "dark" }),
			L("debris", 0.22, { at = "ground_target", count = 14, power = 34, c = "secondary" }),
			L("dust", 0.4, {
				at = "ground_target",
				count = 12,
				size = 5,
				speed = 12,
				life = 0.8,
				c = "secondary",
			}),
			L("light", 0, { at = "target", range = 28, brightness = 4, life = 0.3, c = "glow" }),
			L("fov", 0, { amount = -5, life = 0.2 }),
			L("shake", 0, { power = 0.35, life = 0.2 }),
		}),
	},
	-- G « Ouragan de chaînes » : ultime, 3 anneaux verticaux/horizontaux alternés, debris, vignette + fov.
	slot_g = {
		cast = P(nil, {
			L("streaks", 0, {
				at = "self",
				count = 26,
				length = 6,
				spread = 180,
				speed = 95,
				life = 0.34,
				c = "primary",
			}),
			L(
				"ring",
				0,
				{ at = "self", radius = 11, life = 0.5, flat = 0, c = "primary", c2 = "glow" }
			),
			L(
				"ring",
				0.08,
				{ at = "self", radius = 15, life = 0.5, flat = 1, c = "secondary", c2 = "white" }
			),
			L(
				"ring",
				0.16,
				{ at = "self", radius = 19, life = 0.5, flat = 0, c = "glow", c2 = "primary" }
			),
			L("circle", 0.2, { at = "self", radius = 12, life = 1, c = "secondary" }),
			L("dust", 0.05, {
				at = "ground_front",
				n = 0,
				count = 14,
				size = 5,
				speed = 12,
				life = 0.6,
				c = "secondary",
			}),
			L("debris", 0.1, { at = "ground_front", count = 14, power = 28, c = "dark" }),
			L("vignette", 0, { strength = 0.4, life = 0.8 }),
			L("fov", 0.05, { amount = -3, life = 0.5 }),
			L(
				"light",
				0.15,
				{ at = "self", range = 34, brightness = 5, life = 0.5, c = "primary" }
			),
		}),
		impact = P(nil, {
			L("flash", 0, { at = "target", size = 14, life = 0.16, c = "white", c2 = "glow" }),
			L(
				"ring",
				0,
				{ at = "target", radius = 16, life = 0.42, flat = 0, c = "primary", c2 = "glow" }
			),
			L("slash", 0, {
				at = "target",
				length = 26,
				width = 0.4,
				roll = 80,
				life = 0.2,
				c = "primary",
				c2 = "white",
			}),
			L(
				"ring",
				0.07,
				{ at = "target", radius = 13, life = 0.38, flat = 1, c = "secondary", c2 = "white" }
			),
			L("streaks", 0.06, {
				at = "target",
				count = 26,
				length = 6,
				spread = 180,
				speed = 100,
				life = 0.28,
				c = "glow",
			}),
			L(
				"ring",
				0.14,
				{ at = "target", radius = 10, life = 0.35, flat = 0, c = "secondary", c2 = "glow" }
			),
			L("sparks", 0.1, {
				at = "target",
				count = 34,
				speed = 60,
				spread = 120,
				life = 0.4,
				gravity = 30,
				c = "primary",
				c2 = "glow",
			}),
			L("debris", 0.2, { at = "ground_target", count = 30, power = 45, c = "secondary" }),
			L("dust", 0.3, {
				at = "ground_target",
				count = 16,
				size = 6,
				speed = 14,
				life = 0.9,
				c = "secondary",
			}),
			L("fissure", 0.25, { at = "ground_target", length = 24, branches = 7, c = "dark" }),
			L("light", 0, { at = "target", range = 40, brightness = 6, life = 0.36, c = "glow" }),
			L("shake", 0, { power = 0.5, life = 0.3 }),
		}),
	},
}
