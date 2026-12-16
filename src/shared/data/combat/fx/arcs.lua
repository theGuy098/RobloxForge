--!strict
-- Arcs : tir à l'arc précis. Traits de corde, anneaux en tête, traînées dans l'axe de tir, croix et
-- éclats à l'impact. Peu de secousses (≤ 0,12) sauf tirs lourds. Référence de la méthode :
-- docs/vfx_sfx/fx_directions.md.

local FxDsl = require("../FxDsl")
local L, P = FxDsl.L, FxDsl.P

return {
	-- Coup 1 : tir simple, trait court et net depuis la corde.
	m1_1 = {
		swing = P(nil, {
			L("flash", 0, { at = "tip", size = 2, life = 0.08, c = "white", c2 = "glow" }),
			L(
				"ring",
				0,
				{ at = "tip", radius = 2, flat = 0, life = 0.2, c = "glow", c2 = "primary" }
			),
			L("streaks", 0.02, {
				at = "tip",
				count = 6,
				length = 4,
				spread = 6,
				speed = 110,
				life = 0.14,
				c = "primary",
			}),
			L("sparks", 0.02, {
				at = "tip",
				count = 6,
				speed = 28,
				spread = 30,
				size = 0.7,
				life = 0.2,
				c = "glow",
				c2 = "primary",
			}),
		}),
		hit = P(nil, {
			L("flash", 0, { at = "target", size = 3.5, life = 0.1, c = "white", c2 = "glow" }),
			L("slash", 0, {
				at = "target",
				length = 4,
				width = 0.2,
				roll = 0,
				life = 0.14,
				c = "primary",
				c2 = "white",
			}),
			L("sparks", 0, {
				at = "target",
				count = 10,
				speed = 34,
				spread = 50,
				life = 0.2,
				c = "glow",
				c2 = "primary",
			}),
			L(
				"shards",
				0.01,
				{ at = "target", count = 4, length = 3, speed = 30, life = 0.35, c = "primary" }
			),
		}),
	},
	-- Coup 2 : tir plus fort, traînée plus longue et anneau plus large.
	m1_2 = {
		swing = P(nil, {
			L("flash", 0, { at = "tip", size = 2.5, life = 0.08, c = "white", c2 = "glow" }),
			L(
				"ring",
				0,
				{ at = "tip", radius = 2.4, flat = 0, life = 0.22, c = "glow", c2 = "primary" }
			),
			L("streaks", 0.02, {
				at = "tip",
				count = 8,
				length = 5,
				spread = 8,
				speed = 120,
				life = 0.16,
				c = "glow",
			}),
			L("slash", 0.02, {
				at = "front",
				n = 3,
				length = 8,
				width = 0.26,
				roll = 0,
				life = 0.16,
				c = "primary",
				c2 = "white",
			}),
			L("sparks", 0.03, {
				at = "tip",
				count = 7,
				speed = 32,
				spread = 35,
				size = 0.8,
				life = 0.22,
				c = "glow",
				c2 = "primary",
			}),
		}),
		hit = P(nil, {
			L("flash", 0, { at = "target", size = 4, life = 0.12, c = "white", c2 = "glow" }),
			L("sparks", 0, {
				at = "target",
				count = 12,
				speed = 40,
				spread = 60,
				life = 0.24,
				c = "glow",
				c2 = "primary",
			}),
			L(
				"shards",
				0,
				{ at = "target", count = 6, length = 3.5, speed = 34, life = 0.45, c = "primary" }
			),
			L(
				"ring",
				0,
				{ at = "target", radius = 2.4, flat = 0, life = 0.2, c = "secondary", c2 = "white" }
			),
		}),
	},
	-- Coup 3 : tir lourd, deux anneaux décalés de 0,04 s.
	m1_3 = {
		swing = P(nil, {
			L("flash", 0, { at = "tip", size = 3, life = 0.1, c = "white", c2 = "glow" }),
			L(
				"ring",
				0,
				{ at = "tip", radius = 2.8, flat = 0, life = 0.3, c = "glow", c2 = "primary" }
			),
			L(
				"ring",
				0.04,
				{ at = "tip", radius = 3.5, flat = 0, life = 0.26, c = "primary", c2 = "white" }
			),
			L("streaks", 0.02, {
				at = "tip",
				count = 10,
				length = 6,
				spread = 6,
				speed = 130,
				life = 0.2,
				c = "glow",
			}),
			L("sparks", 0.03, {
				at = "tip",
				count = 8,
				speed = 40,
				spread = 30,
				size = 0.8,
				life = 0.24,
				c = "primary",
				c2 = "glow",
			}),
		}),
		hit = P(nil, {
			L("flash", 0, { at = "target", size = 5, life = 0.12, c = "white", c2 = "glow" }),
			L(
				"ring",
				0,
				{ at = "target", radius = 3, flat = 0, life = 0.22, c = "primary", c2 = "white" }
			),
			L(
				"shards",
				0,
				{ at = "target", count = 10, length = 4, speed = 40, life = 0.5, c = "primary" }
			),
			L("sparks", 0, {
				at = "target",
				count = 14,
				speed = 50,
				spread = 70,
				life = 0.3,
				c = "glow",
				c2 = "primary",
			}),
			L("shake", 0, { power = 0.12, life = 0.1 }),
		}),
	},
	-- Coup 4 (finisher) : tir perforant, trait long, croix et secousse d'impact.
	m1_4 = {
		swing = P(nil, {
			L("slash", 0, {
				at = "tip",
				length = 18,
				width = 0.2,
				roll = 0,
				life = 0.22,
				lift = 0.4,
				c = "primary",
				c2 = "white",
			}),
			L(
				"ring",
				0,
				{ at = "tip", radius = 3, flat = 0, life = 0.3, c = "glow", c2 = "primary" }
			),
			L(
				"ring",
				0.05,
				{ at = "tip", radius = 4.5, flat = 0, life = 0.34, c = "primary", c2 = "white" }
			),
			L("streaks", 0.02, {
				at = "tip",
				count = 14,
				length = 7,
				spread = 6,
				speed = 135,
				life = 0.22,
				c = "glow",
			}),
			L("fov", 0, { amount = 4, life = 0.2 }),
			L("light", 0, { range = 26, brightness = 4, life = 0.2 }),
		}),
		hit = P(nil, {
			L("flash", 0, { at = "target", size = 8, life = 0.14, c = "white", c2 = "glow" }),
			L(
				"shards",
				0,
				{ at = "target", count = 14, length = 5, speed = 50, life = 0.6, c = "primary" }
			),
			L("cross", 0, {
				at = "target",
				length = 9,
				width = 0.25,
				life = 0.3,
				lift = 1,
				c = "primary",
				c2 = "white",
			}),
			L("shock", 0, { at = "target", radius = 7, c = "secondary" }),
			L("sparks", 0, {
				at = "target",
				count = 22,
				speed = 60,
				spread = 90,
				life = 0.32,
				c = "glow",
				c2 = "primary",
			}),
			L(
				"ring",
				0,
				{ at = "target", radius = 4, flat = 0, life = 0.3, c = "primary", c2 = "white" }
			),
			L("light", 0, { at = "target", range = 22, brightness = 4, life = 0.2 }),
			L("shake", 0, { power = 0.28, life = 0.12 }),
			L("hitstop", 0, { life = 0.06 }),
		}),
	},
	-- Salve : trois empennages décalés dans le temps, puis impact groupé.
	volley = {
		cast = P(nil, {
			L(
				"ring",
				0,
				{ at = "tip", radius = 2.6, flat = 0, life = 0.3, c = "glow", c2 = "primary" }
			),
			L("sparks", 0, {
				at = "tip",
				count = 8,
				speed = 26,
				spread = 40,
				life = 0.25,
				c = "glow",
				c2 = "primary",
			}),
			L("flash", 0, { at = "tip", size = 2, life = 0.08, c = "white", c2 = "glow" }),
		}),
		release = P(nil, {
			L("slash", 0, {
				at = "front",
				n = 2,
				length = 14,
				width = 0.22,
				roll = 0,
				lift = -0.5,
				life = 0.25,
				c = "primary",
				c2 = "white",
			}),
			L("slash", 0.05, {
				at = "front",
				n = 2,
				length = 14,
				width = 0.22,
				roll = 0,
				lift = 0.6,
				life = 0.25,
				c = "primary",
				c2 = "white",
			}),
			L("slash", 0.1, {
				at = "front",
				n = 2,
				length = 14,
				width = 0.22,
				roll = 0,
				lift = 1.7,
				life = 0.25,
				c = "primary",
				c2 = "white",
			}),
			L("streaks", 0, {
				at = "front",
				n = 2,
				count = 16,
				length = 5,
				spread = 12,
				speed = 100,
				life = 0.18,
				c = "glow",
			}),
		}),
		impact = P(nil, {
			L("flash", 0, { at = "target", size = 6, life = 0.14, c = "white", c2 = "glow" }),
			L("sparks", 0, {
				at = "target",
				count = 20,
				speed = 56,
				spread = 90,
				life = 0.38,
				c = "glow",
				c2 = "primary",
			}),
			L(
				"shards",
				0,
				{ at = "target", count = 10, length = 4, speed = 44, life = 0.6, c = "primary" }
			),
			L("shock", 0, { at = "target", radius = 6, c = "secondary" }),
			L("shake", 0, { power = 0.2, life = 0.16 }),
			L("light", 0, { at = "target", range = 20, brightness = 3, life = 0.2 }),
		}),
	},
	-- Tir chargé : préparation par cercle et vignette, faisceau, impact lourd.
	charged_shot = {
		cast = P(nil, {
			L("charge", 0, { at = "tip", life = 0.9 }),
			L("circle", 0, { radius = 7, life = 1, c = "glow" }),
			L("light", 0, { range = 14, brightness = 2, life = 0.2 }),
			L("vignette", 0, { strength = 0.3, life = 0.5 }),
		}),
		release = P(nil, {
			L("flash", 0, { at = "tip", size = 7, life = 0.14, c = "white", c2 = "glow" }),
			L(
				"beam",
				0,
				{ at = "tip", range = 30, width = 2, life = 0.3, c = "primary", c2 = "white" }
			),
			L("fov", 0, { amount = 7, life = 0.2 }),
			L("streaks", 0.02, {
				at = "front",
				n = 1,
				count = 12,
				length = 6,
				spread = 10,
				speed = 120,
				life = 0.2,
				c = "glow",
			}),
			L(
				"ring",
				0,
				{ at = "tip", radius = 3, flat = 0, life = 0.25, c = "primary", c2 = "white" }
			),
		}),
		impact = P(nil, {
			L("flash", 0, { at = "target", size = 9, life = 0.18, c = "white", c2 = "glow" }),
			L("shock", 0, { at = "target", radius = 9, c = "primary" }),
			L("shards", 0, {
				at = "target",
				count = 16,
				length = 5,
				speed = 50,
				life = 0.6,
				c = "primary",
				c2 = "white",
			}),
			L("sparks", 0, {
				at = "target",
				count = 16,
				speed = 60,
				spread = 80,
				life = 0.35,
				c = "glow",
				c2 = "primary",
			}),
			L("light", 0, { at = "target", range = 24, brightness = 5, life = 0.25 }),
			L("shake", 0, { power = 0.35, life = 0.25 }),
			L("hitstop", 0, { life = 0.06 }),
		}),
	},
	-- Saut arrière : traînées de vitesse, afterimage, tir en retombant.
	backflip_shot = {
		cast = P(nil, {
			L("afterimage", 0),
			L("dust", 0, {
				at = "ground_front",
				n = 1,
				count = 8,
				size = 3.5,
				speed = 9,
				life = 0.6,
				c = "secondary",
			}),
			L("streaks", 0, {
				at = "self",
				count = 8,
				length = 4,
				spread = 35,
				speed = 90,
				life = 0.2,
				c = "glow",
			}),
		}),
		release = P(nil, {
			L("streaks", 0, {
				at = "self",
				count = 22,
				length = 6,
				spread = 40,
				speed = 120,
				life = 0.22,
				c = "glow",
			}),
			L("slash", 0, {
				at = "front",
				n = 1,
				length = 14,
				width = 0.2,
				roll = -20,
				life = 0.22,
				c = "primary",
				c2 = "white",
			}),
			L("fov", 0, { amount = -5, life = 0.2 }),
			L(
				"ring",
				0,
				{ at = "self", radius = 6, flat = 0, life = 0.3, c = "primary", c2 = "white" }
			),
		}),
		impact = P(nil, {
			L("flash", 0, { at = "target", size = 6, life = 0.14, c = "white", c2 = "glow" }),
			L("sparks", 0, {
				at = "target",
				count = 18,
				speed = 56,
				spread = 90,
				life = 0.36,
				c = "glow",
				c2 = "primary",
			}),
			L(
				"shards",
				0,
				{ at = "target", count = 10, length = 4, speed = 44, life = 0.55, c = "primary" }
			),
			L("shock", 0, { at = "target", radius = 6, c = "secondary" }),
			L(
				"dust",
				0,
				{ at = "ground_target", count = 6, size = 3, speed = 8, life = 0.6, c = "dark" }
			),
			L("light", 0, { at = "target", range = 16, brightness = 2.5, life = 0.15 }),
		}),
	},
	-- Pluie de flèches : cercle au sol, averse sur la zone, impact au sol.
	rain = {
		cast = P(nil, {
			L("circle", 0, { at = "ground_target", radius = 8, life = 1, c = "glow" }),
			L("light", 0, { at = "ground_target", range = 14, brightness = 2, life = 0.25 }),
			L("sparks", 0, {
				at = "ground_target",
				count = 8,
				speed = 20,
				spread = 180,
				life = 0.3,
				c = "glow",
				c2 = "primary",
			}),
		}),
		release = P(nil, {
			L("flash", 0, { at = "ground_target", size = 5, life = 0.1, c = "white", c2 = "glow" }),
			L(
				"rain",
				0,
				{ at = "ground_target", radius = 9, count = 18, c = "primary", c2 = "glow" }
			),
			L("ring", 0, {
				at = "ground_target",
				radius = 9,
				flat = 1,
				life = 0.4,
				c = "primary",
				c2 = "white",
			}),
			L("streaks", 0, {
				at = "ground_target",
				count = 14,
				length = 6,
				spread = 10,
				speed = 130,
				life = 0.22,
				c = "glow",
			}),
			L("fov", 0, { amount = 4, life = 0.2 }),
		}),
		impact = P(nil, {
			L("shock", 0, { at = "ground_target", radius = 8, c = "primary" }),
			L("dust", 0, {
				at = "ground_target",
				count = 8,
				size = 3.5,
				speed = 9,
				life = 0.6,
				c = "secondary",
			}),
			L("sparks", 0, {
				at = "ground_target",
				count = 24,
				speed = 50,
				spread = 120,
				life = 0.35,
				c = "glow",
				c2 = "primary",
			}),
			L(
				"flash",
				0,
				{ at = "ground_target", size = 6, life = 0.12, c = "white", c2 = "glow" }
			),
			L("shards", 0, {
				at = "ground_target",
				count = 12,
				length = 3,
				speed = 40,
				life = 0.5,
				c = "primary",
			}),
			L("debris", 0, { at = "ground_target", count = 8, power = 26, c = "secondary" }),
		}),
	},
	-- Éventail : cinq empennages à angles écartés, traînées larges, impact en gerbe.
	fan_shot = {
		cast = P(nil, {
			L("flash", 0, { at = "tip", size = 2, life = 0.08, c = "white", c2 = "glow" }),
			L(
				"ring",
				0,
				{ at = "tip", radius = 2.2, flat = 0, life = 0.25, c = "primary", c2 = "white" }
			),
			L("streaks", 0, {
				at = "tip",
				count = 6,
				length = 3,
				spread = 30,
				speed = 80,
				life = 0.2,
				c = "glow",
			}),
		}),
		release = P(nil, {
			L("slash", 0, {
				at = "front",
				n = 2,
				length = 14,
				width = 0.16,
				roll = -40,
				life = 0.24,
				c = "primary",
				c2 = "white",
			}),
			L("slash", 0, {
				at = "front",
				n = 2,
				length = 14,
				width = 0.16,
				roll = -20,
				life = 0.24,
				c = "primary",
				c2 = "white",
			}),
			L("slash", 0, {
				at = "front",
				n = 2,
				length = 14,
				width = 0.16,
				roll = 0,
				life = 0.24,
				c = "primary",
				c2 = "white",
			}),
			L("slash", 0, {
				at = "front",
				n = 2,
				length = 14,
				width = 0.16,
				roll = 20,
				life = 0.24,
				c = "primary",
				c2 = "white",
			}),
			L("slash", 0, {
				at = "front",
				n = 2,
				length = 14,
				width = 0.16,
				roll = 40,
				life = 0.24,
				c = "primary",
				c2 = "white",
			}),
			L("streaks", 0, {
				at = "front",
				n = 2,
				count = 18,
				length = 5,
				spread = 40,
				speed = 110,
				life = 0.2,
				c = "glow",
			}),
		}),
		impact = P(nil, {
			L("flash", 0, { at = "target", size = 6, life = 0.12, c = "white", c2 = "glow" }),
			L("sparks", 0, {
				at = "target",
				count = 24,
				speed = 60,
				spread = 110,
				life = 0.35,
				c = "glow",
				c2 = "primary",
			}),
			L(
				"shards",
				0,
				{ at = "target", count = 12, length = 3.5, speed = 40, life = 0.5, c = "primary" }
			),
			L("shock", 0, { at = "target", radius = 7, c = "secondary" }),
			L(
				"ring",
				0,
				{ at = "target", radius = 6, flat = 0, life = 0.3, c = "secondary", c2 = "white" }
			),
			L("light", 0, { at = "target", range = 18, brightness = 3, life = 0.2 }),
		}),
	},
	-- Tir à genoux : préparation lente, vignette forte, tir précis, impact lourd.
	kneel_shot = {
		cast = P(nil, {
			L("charge", 0, { at = "tip", life = 1 }),
			L("circle", 0, { at = "self", radius = 6, life = 1.2, c = "glow" }),
			L("vignette", 0, { strength = 0.4, life = 0.6 }),
			L("light", 0, { at = "tip", range = 14, brightness = 2, life = 0.2 }),
		}),
		release = P(nil, {
			L("flash", 0, { at = "tip", size = 8, life = 0.14, c = "white", c2 = "glow" }),
			L(
				"beam",
				0,
				{ at = "tip", range = 36, width = 2.5, life = 0.35, c = "primary", c2 = "white" }
			),
			L("fov", 0, { amount = 8, life = 0.22 }),
			L("shake", 0, { power = 0.2, life = 0.2 }),
		}),
		impact = P(nil, {
			L("flash", 0, { at = "target", size = 10, life = 0.2, c = "white", c2 = "glow" }),
			L("shock", 0, { at = "target", radius = 10, c = "primary" }),
			L("shards", 0, {
				at = "target",
				count = 18,
				length = 5,
				speed = 50,
				life = 0.6,
				c = "primary",
				c2 = "white",
			}),
			L("cross", 0, {
				at = "target",
				length = 10,
				width = 0.3,
				life = 0.3,
				lift = 1,
				c = "primary",
				c2 = "white",
			}),
			L("sparks", 0, {
				at = "target",
				count = 18,
				speed = 56,
				spread = 90,
				life = 0.36,
				c = "glow",
				c2 = "primary",
			}),
			L("light", 0, { at = "target", range = 22, brightness = 4, life = 0.25 }),
			L("shake", 0, { power = 0.4, life = 0.25 }),
			L("hitstop", 0, { life = 0.1 }),
		}),
	},
	-- Tir tournoyant : deux anneaux, traînées sur 170°, tranche de rotation.
	spin_shot = {
		cast = P(nil, {
			L(
				"ring",
				0,
				{ at = "self", radius = 4, flat = 1, life = 0.3, c = "glow", c2 = "primary" }
			),
			L("afterimage", 0),
			L("flash", 0, { at = "self", size = 2.5, life = 0.1, c = "white", c2 = "glow" }),
		}),
		release = P(nil, {
			L(
				"ring",
				0,
				{ at = "self", radius = 6, flat = 0, life = 0.3, c = "primary", c2 = "white" }
			),
			L(
				"ring",
				0.1,
				{ at = "self", radius = 9, flat = 0, life = 0.34, c = "glow", c2 = "primary" }
			),
			L("streaks", 0, {
				at = "self",
				count = 24,
				length = 4,
				spread = 170,
				speed = 110,
				life = 0.22,
				c = "glow",
			}),
			L("slash", 0, {
				at = "self",
				length = 12,
				width = 0.3,
				roll = 90,
				lift = 1.4,
				life = 0.2,
				c = "primary",
				c2 = "white",
			}),
			L("afterimage", 0.05),
		}),
		impact = P(nil, {
			L(
				"ring",
				0,
				{ at = "target", radius = 8, flat = 0, life = 0.3, c = "glow", c2 = "primary" }
			),
			L("sparks", 0, {
				at = "target",
				count = 26,
				speed = 60,
				spread = 120,
				life = 0.36,
				c = "glow",
				c2 = "primary",
			}),
			L("flash", 0, { at = "target", size = 6, life = 0.12, c = "white", c2 = "glow" }),
			L(
				"shards",
				0,
				{ at = "target", count = 12, length = 3, speed = 40, life = 0.5, c = "primary" }
			),
			L("shock", 0, { at = "target", radius = 7, c = "secondary" }),
			L("dust", 0, { at = "target", count = 8, size = 3, speed = 9, life = 0.6, c = "dark" }),
		}),
	},
	-- Tir au sol : cercle de visée, onde de traînées vers l'avant, fissure et débris à l'impact.
	ground_shot = {
		cast = P(nil, {
			L("circle", 0, { at = "ground_front", n = 3, radius = 6, life = 0.8, c = "glow" }),
			L("dust", 0, {
				at = "ground_front",
				n = 3,
				count = 10,
				size = 4,
				speed = 10,
				life = 0.7,
				c = "secondary",
			}),
			L("light", 0, { at = "ground_front", n = 3, range = 12, brightness = 2, life = 0.2 }),
		}),
		release = P(nil, {
			L("streaks", 0, {
				at = "front",
				n = 2,
				count = 10,
				length = 5,
				spread = 10,
				speed = 120,
				life = 0.2,
				c = "glow",
			}),
			L("flash", 0, { at = "front", n = 2, size = 5, life = 0.1, c = "white", c2 = "glow" }),
			L("ring", 0, {
				at = "ground_front",
				n = 2,
				radius = 6,
				flat = 1,
				life = 0.4,
				c = "primary",
				c2 = "white",
			}),
			L("dust", 0, {
				at = "ground_front",
				n = 2,
				count = 6,
				size = 3,
				speed = 10,
				life = 0.5,
				c = "secondary",
			}),
		}),
		impact = P(nil, {
			L("shock", 0, { at = "ground_target", radius = 10, c = "primary" }),
			L("fissure", 0, { at = "ground_target", length = 12, branches = 4, c = "primary" }),
			L("debris", 0, { at = "ground_target", count = 18, power = 26, c = "secondary" }),
			L("dust", 0, {
				at = "ground_target",
				count = 12,
				size = 4,
				speed = 12,
				life = 0.9,
				c = "secondary",
			}),
			L(
				"flash",
				0,
				{ at = "ground_target", size = 9, life = 0.16, c = "white", c2 = "glow" }
			),
			L("light", 0, { at = "ground_target", range = 20, brightness = 3, life = 0.2 }),
			L("shake", 0, { power = 0.35, life = 0.25 }),
		}),
	},
}
