--!strict
-- Mises en scène des compétences de classe : une entrée par famille de motif (VfxMotifs), et
-- « famille_big » pour les compétences lourdes et les ultimes. cast = préparation (sur le lanceur),
-- impact = arrivée (sur la cible). Généré par tools/vfx/classes_fx.py puis retravaillé.
local FxDsl = require("../../FxDsl")
local P, L = FxDsl.P, FxDsl.L

return {
	chaines = {
		cast = P(nil, {
			L("streaks", 0, {
				at = "self",
				count = 12,
				length = 5,
				spread = 60,
				speed = 70,
				life = 0.25,
				c = "glow",
			}),
			L(
				"ring",
				0,
				{ at = "self", radius = 7, life = 0.45, flat = 0, c = "primary", c2 = "glow" }
			),
			L(
				"light",
				0.05,
				{ at = "self", range = 16, brightness = 2, life = 0.3, c = "primary" }
			),
			L(
				"ring",
				0.15,
				{ at = "self", radius = 5, life = 0.4, flat = 0, c = "secondary", c2 = "white" }
			),
			L("sparks", 0.2, {
				at = "self",
				count = 10,
				speed = 20,
				spread = 40,
				gravity = -15,
				life = 0.4,
				c = "glow",
				c2 = "primary",
			}),
		}),
		impact = P(nil, {
			L("flash", 0, { at = "target", size = 7, life = 0.16, c = "white", c2 = "glow" }),
			L(
				"ring",
				0,
				{ at = "target", radius = 8, life = 0.4, flat = 0, c = "primary", c2 = "glow" }
			),
			L("light", 0, { at = "target", range = 24, brightness = 3, life = 0.25, c = "glow" }),
			L(
				"ring",
				0.08,
				{
					at = "target",
					radius = 6.5,
					life = 0.35,
					flat = 1,
					c = "secondary",
					c2 = "white",
				}
			),
			L(
				"shards",
				0.1,
				{ at = "target", count = 10, length = 3, speed = 34, life = 0.35, c = "primary" }
			),
			L("sparks", 0.25, {
				at = "target",
				count = 14,
				speed = 30,
				spread = 80,
				gravity = 40,
				life = 0.4,
				c = "secondary",
				c2 = "glow",
			}),
			L("dust", 0.3, {
				at = "ground_target",
				count = 8,
				size = 3.5,
				speed = 9,
				life = 0.6,
				c = "secondary",
			}),
			L("debris", 0.35, { at = "ground_target", count = 8, power = 20 }),
			L("shake", 0, { power = 0.25, life = 0.18 }),
			L("hitstop", 0, { life = 0.05 }),
		}),
	},
	chaines_big = {
		cast = P(nil, {
			L(
				"ring",
				0,
				{ at = "self", radius = 10, life = 0.5, flat = 0, c = "primary", c2 = "glow" }
			),
			L(
				"ring",
				0.08,
				{ at = "self", radius = 7, life = 0.45, flat = 0, c = "secondary", c2 = "white" }
			),
			L("streaks", 0, {
				at = "self",
				count = 16,
				length = 5,
				spread = 90,
				speed = 70,
				life = 0.28,
				c = "glow",
			}),
			L("vignette", 0, { strength = 0.35, life = 0.6 }),
			L(
				"light",
				0.05,
				{ at = "self", range = 30, brightness = 5, life = 0.5, c = "primary" }
			),
			L("sparks", 0.2, {
				at = "self",
				count = 16,
				speed = 24,
				spread = 50,
				gravity = -20,
				life = 0.45,
				c = "glow",
				c2 = "primary",
			}),
			L(
				"ring",
				0.2,
				{ at = "self", radius = 12, life = 0.5, flat = 0, c = "secondary", c2 = "white" }
			),
		}),
		impact = P(nil, {
			L("flash", 0, { at = "target", size = 12, life = 0.18, c = "white", c2 = "glow" }),
			L(
				"ring",
				0,
				{ at = "target", radius = 14, life = 0.45, flat = 0, c = "primary", c2 = "glow" }
			),
			L(
				"cross",
				0,
				{ at = "target", length = 18, width = 0.3, life = 0.3, c = "primary", c2 = "white" }
			),
			L("light", 0, { at = "target", range = 38, brightness = 6, life = 0.3, c = "glow" }),
			L(
				"ring",
				0.08,
				{ at = "target", radius = 9, life = 0.4, flat = 0, c = "secondary", c2 = "white" }
			),
			L(
				"shards",
				0.1,
				{ at = "target", count = 18, length = 4, speed = 44, life = 0.4, c = "primary" }
			),
			L("sparks", 0.12, {
				at = "target",
				count = 30,
				speed = 60,
				spread = 90,
				gravity = 30,
				life = 0.35,
				c = "primary",
				c2 = "glow",
			}),
			L("fissure", 0.2, { at = "ground_target", length = 18, branches = 5 }),
			L("dust", 0.25, {
				at = "ground_target",
				count = 14,
				size = 4.6,
				speed = 12,
				life = 0.7,
				c = "secondary",
			}),
			L("debris", 0.3, { at = "ground_target", count = 22, power = 38 }),
			L("shake", 0, { power = 0.45, life = 0.22 }),
			L("hitstop", 0, { life = 0.1 }),
			L("vignette", 0.05, { strength = 0.4, life = 0.6 }),
		}),
	},
	estoc = {
		cast = P(nil, {
			L("afterimage", 0, {}),
			L("streaks", 0, {
				at = "self",
				count = 14,
				length = 6,
				spread = 10,
				speed = 95,
				life = 0.18,
				c = "glow",
			}),
			L(
				"circle",
				0.02,
				{ at = "ground_front", n = 0, radius = 6, life = 0.5, c = "primary" }
			),
			L("ring", 0.15, {
				at = "front",
				n = 3,
				radius = 5,
				life = 0.3,
				flat = 0,
				c = "secondary",
				c2 = "white",
			}),
			L("light", 0, { at = "self", range = 18, brightness = 3, life = 0.2, c = "glow" }),
		}),
		impact = P(nil, {
			L("flash", 0, { at = "target", size = 7, life = 0.14, c = "white", c2 = "glow" }),
			L("slash", 0, {
				at = "target",
				length = 14,
				width = 0.35,
				roll = -30,
				life = 0.2,
				c = "glow",
				c2 = "white",
			}),
			L(
				"ring",
				0,
				{ at = "target", radius = 8, life = 0.35, flat = 1, c = "primary", c2 = "glow" }
			),
			L("light", 0, { at = "target", range = 24, brightness = 4, life = 0.25, c = "glow" }),
			L(
				"shards",
				0.08,
				{ at = "target", count = 10, length = 4, speed = 40, life = 0.35, c = "primary" }
			),
			L(
				"ring",
				0.07,
				{ at = "target", radius = 6, life = 0.3, flat = 0, c = "secondary", c2 = "white" }
			),
			L("sparks", 0.22, {
				at = "target",
				count = 14,
				speed = 30,
				spread = 70,
				gravity = 35,
				life = 0.4,
				c = "secondary",
				c2 = "glow",
			}),
			L("dust", 0.3, {
				at = "ground_target",
				count = 8,
				size = 3.5,
				speed = 9,
				life = 0.6,
				c = "secondary",
			}),
			L("shake", 0, { power = 0.26, life = 0.2 }),
			L("hitstop", 0, { life = 0.05 }),
		}),
	},
	estoc_big = {
		cast = P(nil, {
			L("afterimage", 0, {}),
			L("streaks", 0, {
				at = "self",
				count = 20,
				length = 7,
				spread = 12,
				speed = 110,
				life = 0.2,
				c = "glow",
			}),
			L(
				"circle",
				0.02,
				{ at = "ground_front", n = 0, radius = 8, life = 0.55, c = "primary" }
			),
			L(
				"ring",
				0.12,
				{
					at = "front",
					n = 2,
					radius = 10,
					life = 0.45,
					flat = 0,
					c = "glow",
					c2 = "white",
				}
			),
			L("ring", 0.2, {
				at = "front",
				n = 2,
				radius = 8,
				life = 0.4,
				flat = 0,
				c = "secondary",
				c2 = "white",
			}),
			L(
				"light",
				0.05,
				{ at = "self", range = 34, brightness = 5, life = 0.5, c = "primary" }
			),
			L("vignette", 0, { strength = 0.4, life = 0.6 }),
		}),
		impact = P(nil, {
			L("flash", 0, { at = "target", size = 13, life = 0.16, c = "white", c2 = "glow" }),
			L("slash", 0, {
				at = "target",
				length = 16,
				width = 0.4,
				roll = 30,
				life = 0.25,
				c = "glow",
				c2 = "white",
			}),
			L(
				"cross",
				0,
				{ at = "target", length = 20, width = 0.3, life = 0.3, c = "primary", c2 = "white" }
			),
			L(
				"ring",
				0,
				{ at = "target", radius = 14, life = 0.4, flat = 1, c = "primary", c2 = "glow" }
			),
			L("light", 0, { at = "target", range = 38, brightness = 6, life = 0.3, c = "glow" }),
			L(
				"shards",
				0.08,
				{ at = "target", count = 20, length = 5, speed = 44, life = 0.4, c = "primary" }
			),
			L(
				"ring",
				0.07,
				{ at = "target", radius = 10, life = 0.35, flat = 0, c = "secondary", c2 = "white" }
			),
			L("sparks", 0.1, {
				at = "target",
				count = 30,
				speed = 62,
				spread = 90,
				gravity = 30,
				life = 0.35,
				c = "primary",
				c2 = "glow",
			}),
			L("dust", 0.3, {
				at = "ground_target",
				count = 14,
				size = 4.6,
				speed = 12,
				life = 0.7,
				c = "secondary",
			}),
			L("debris", 0.35, { at = "ground_target", count = 20, power = 38 }),
			L("shake", 0, { power = 0.46, life = 0.22 }),
			L("hitstop", 0, { life = 0.1 }),
			L("vignette", 0.05, { strength = 0.45, life = 0.6 }),
		}),
	},
	runes = {
		cast = P(nil, {
			L("circle", 0, { at = "ground_front", n = 2, radius = 8, life = 1.1, c = "secondary" }),
			L("vignette", 0, { strength = 0.3, life = 0.5 }),
			L(
				"light",
				0.05,
				{ at = "self", range = 16, brightness = 2, life = 0.4, c = "primary" }
			),
			L("cross", 0.2, {
				at = "ground_front",
				n = 2,
				length = 12,
				lift = 0,
				life = 0.5,
				c = "glow",
				c2 = "white",
			}),
			L("sparks", 0.2, {
				at = "ground_front",
				n = 3,
				count = 12,
				speed = 20,
				spread = 90,
				gravity = -10,
				life = 0.5,
				c = "primary",
				c2 = "white",
			}),
		}),
		impact = P(nil, {
			L("flash", 0, { at = "target", size = 8, life = 0.16, c = "white", c2 = "glow" }),
			L("shock", 0, { at = "ground_target", radius = 9 }),
			L("cross", 0, {
				at = "ground_target",
				length = 16,
				lift = 0,
				life = 0.4,
				c = "primary",
				c2 = "white",
			}),
			L("ring", 0.07, {
				at = "ground_target",
				radius = 8,
				life = 0.4,
				flat = 1,
				c = "primary",
				c2 = "glow",
			}),
			L(
				"shards",
				0.09,
				{ at = "target", count = 10, length = 3, speed = 34, life = 0.35, c = "secondary" }
			),
			L("fissure", 0.25, { at = "ground_target", length = 16, branches = 4 }),
			L("debris", 0.3, { at = "ground_target", count = 16, power = 30 }),
			L("dust", 0.35, {
				at = "ground_target",
				count = 8,
				size = 3.5,
				speed = 9,
				life = 0.6,
				c = "secondary",
			}),
			L("shake", 0, { power = 0.26, life = 0.2 }),
			L("hitstop", 0, { life = 0.05 }),
		}),
	},
	runes_big = {
		cast = P(nil, {
			L(
				"circle",
				0,
				{ at = "ground_front", n = 3, radius = 11, life = 1.2, c = "secondary" }
			),
			L("cross", 0, {
				at = "ground_front",
				n = 2,
				length = 20,
				width = 0.3,
				lift = 0,
				life = 0.6,
				c = "primary",
				c2 = "white",
			}),
			L("vignette", 0, { strength = 0.35, life = 0.5 }),
			L("tint", 0, { strength = 0.2, life = 0.5 }),
			L("sparks", 0.2, {
				at = "ground_front",
				n = 3,
				count = 18,
				speed = 24,
				spread = 90,
				gravity = -12,
				life = 0.6,
				c = "primary",
				c2 = "white",
			}),
			L("ring", 0.12, {
				at = "ground_front",
				n = 0,
				radius = 12,
				life = 0.6,
				flat = 1,
				c = "secondary",
				c2 = "white",
			}),
			L("ring", 0.2, {
				at = "ground_front",
				n = 0,
				radius = 14,
				life = 0.6,
				flat = 1,
				c = "glow",
				c2 = "white",
			}),
			L(
				"light",
				0.05,
				{ at = "self", range = 34, brightness = 5, life = 0.5, c = "primary" }
			),
		}),
		impact = P(nil, {
			L("flash", 0, { at = "target", size = 13, life = 0.16, c = "white", c2 = "glow" }),
			L("shock", 0, { at = "ground_target", radius = 16 }),
			L("cross", 0, {
				at = "ground_target",
				length = 22,
				lift = 0,
				life = 0.45,
				c = "primary",
				c2 = "white",
			}),
			L("ring", 0, {
				at = "ground_target",
				radius = 14,
				life = 0.4,
				flat = 1,
				c = "primary",
				c2 = "glow",
			}),
			L("light", 0, { at = "target", range = 38, brightness = 6, life = 0.3, c = "glow" }),
			L("ring", 0.08, {
				at = "ground_target",
				radius = 12,
				life = 0.35,
				flat = 1,
				c = "secondary",
				c2 = "white",
			}),
			L(
				"shards",
				0.07,
				{ at = "target", count = 20, length = 4, speed = 44, life = 0.4, c = "primary" }
			),
			L("sparks", 0.1, {
				at = "target",
				count = 30,
				speed = 60,
				spread = 90,
				gravity = 25,
				life = 0.35,
				c = "primary",
				c2 = "glow",
			}),
			L("fissure", 0.25, { at = "ground_target", length = 22, branches = 7 }),
			L("debris", 0.3, { at = "ground_target", count = 26, power = 38 }),
			L("dust", 0.4, {
				at = "ground_target",
				count = 14,
				size = 4.6,
				speed = 12,
				life = 0.7,
				c = "secondary",
			}),
			L("shake", 0, { power = 0.46, life = 0.22 }),
			L("hitstop", 0, { life = 0.1 }),
			L("vignette", 0.05, { strength = 0.45, life = 0.6 }),
		}),
	},
}
