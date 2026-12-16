--!strict
-- Bâtons de lumière : rayons, colonnes et halo dorés. Coups d'enchaînement en projectiles et anneaux,
-- briques en colonnes, faisceaux et invocations. Teinte : or (primary), crème (secondary), blanc doré (glow).

local FxDsl = require("../FxDsl")
local L, P = FxDsl.L, FxDsl.P

return {
	-- Coup 1 : éclat doré.
	m1_1 = {
		swing = P(nil, {
			L("flash", 0, { at = "tip", size = 4, life = 0.12, c = "white", c2 = "glow" }),
			L("sparks", 0.02, {
				at = "tip",
				count = 8,
				speed = 30,
				spread = 50,
				gravity = -8,
				life = 0.22,
				c = "glow",
				c2 = "primary",
			}),
			L("projectile", 0, { at = "tip", range = 20, c = "primary", c2 = "white" }),
			L("light", 0, { at = "tip", range = 30, brightness = 6, life = 0.2, c = "glow" }),
		}),
		hit = P(nil, {
			L("flash", 0, { at = "target", size = 5, life = 0.12, c = "white", c2 = "glow" }),
			L(
				"ring",
				0,
				{ at = "target", radius = 2.5, flat = 0, life = 0.2, c = "primary", c2 = "white" }
			),
			L("sparks", 0, {
				at = "target",
				count = 12,
				speed = 36,
				spread = 70,
				life = 0.24,
				c = "glow",
				c2 = "primary",
			}),
			L("light", 0, { at = "target", range = 30, brightness = 6, life = 0.2, c = "glow" }),
		}),
	},
	-- Coup 2 : éclat, anneau et trait vertical.
	m1_2 = {
		swing = P(nil, {
			L("flash", 0, { at = "tip", size = 4, life = 0.12, c = "white", c2 = "glow" }),
			L("sparks", 0.02, {
				at = "tip",
				count = 8,
				speed = 30,
				spread = 50,
				gravity = -8,
				life = 0.22,
				c = "glow",
				c2 = "primary",
			}),
			L("projectile", 0, { at = "tip", range = 20, c = "primary", c2 = "white" }),
			L("light", 0, { at = "tip", range = 30, brightness = 6, life = 0.2, c = "glow" }),
			L("ring", 0.02, {
				at = "front",
				n = 3,
				radius = 4,
				flat = 0,
				life = 0.18,
				c = "primary",
				c2 = "white",
			}),
			L("slash", 0.02, {
				at = "front",
				n = 3,
				length = 5,
				width = 0.2,
				roll = 90,
				lift = 3,
				life = 0.16,
				c = "primary",
				c2 = "white",
			}),
		}),
		hit = P(nil, {
			L("flash", 0, { at = "target", size = 6, life = 0.12, c = "white", c2 = "glow" }),
			L(
				"ring",
				0,
				{ at = "target", radius = 3, flat = 0, life = 0.22, c = "primary", c2 = "white" }
			),
			L("sparks", 0, {
				at = "target",
				count = 14,
				speed = 40,
				spread = 80,
				life = 0.26,
				c = "glow",
				c2 = "primary",
			}),
			L("slash", 0, {
				at = "target",
				length = 6,
				width = 0.2,
				roll = 90,
				lift = 3,
				life = 0.16,
				c = "primary",
				c2 = "white",
			}),
			L("light", 0, { at = "target", range = 30, brightness = 6, life = 0.2, c = "glow" }),
		}),
	},
	-- Coup 3 : projectile lourd et double anneau.
	m1_3 = {
		swing = P(nil, {
			L("projectile", 0, { at = "tip", heavy = 1, c = "primary", c2 = "white" }),
			L("ring", 0, {
				at = "front",
				n = 3,
				radius = 4,
				flat = 0,
				life = 0.2,
				c = "primary",
				c2 = "white",
			}),
			L("ring", 0.08, {
				at = "front",
				n = 3,
				radius = 6,
				flat = 0,
				life = 0.22,
				c = "glow",
				c2 = "primary",
			}),
			L("flash", 0, { at = "tip", size = 5, life = 0.14, c = "white", c2 = "glow" }),
		}),
		hit = P(nil, {
			L("flash", 0, { at = "target", size = 7, life = 0.14, c = "white", c2 = "glow" }),
			L(
				"ring",
				0,
				{ at = "target", radius = 4, flat = 0, life = 0.22, c = "primary", c2 = "white" }
			),
			L(
				"ring",
				0.08,
				{ at = "target", radius = 6, flat = 0, life = 0.24, c = "glow", c2 = "primary" }
			),
			L("sparks", 0, {
				at = "target",
				count = 16,
				speed = 44,
				spread = 80,
				life = 0.28,
				c = "glow",
				c2 = "primary",
			}),
			L("slash", 0, {
				at = "target",
				length = 8,
				width = 0.25,
				roll = 90,
				lift = 3,
				life = 0.2,
				c = "primary",
				c2 = "white",
			}),
			L("shake", 0, { power = 0.12, life = 0.1 }),
			L("light", 0, { at = "target", range = 32, brightness = 6, life = 0.22, c = "glow" }),
		}),
	},
	-- Coup 4 (finisher) : charge solaire, trois anneaux, colonne de lumière.
	m1_4 = {
		swing = P(nil, {
			L("flash", 0, { at = "tip", size = 8, life = 0.16, c = "white", c2 = "glow" }),
			L("projectile", 0, { at = "tip", heavy = 1, c = "primary", c2 = "white" }),
			L("ring", 0, {
				at = "front",
				n = 3,
				radius = 5,
				flat = 0,
				life = 0.22,
				c = "primary",
				c2 = "white",
			}),
			L("ring", 0.08, {
				at = "front",
				n = 3,
				radius = 7,
				flat = 0,
				life = 0.24,
				c = "glow",
				c2 = "primary",
			}),
			L("ring", 0.16, {
				at = "front",
				n = 3,
				radius = 9,
				flat = 0,
				life = 0.26,
				c = "primary",
				c2 = "white",
			}),
			L("fov", 0, { amount = 5, life = 0.2 }),
		}),
		hit = P(nil, {
			L("flash", 0, { at = "target", size = 12, life = 0.2, c = "white", c2 = "glow" }),
			L(
				"ring",
				0,
				{ at = "target", radius = 6, flat = 0, life = 0.26, c = "primary", c2 = "white" }
			),
			L(
				"ring",
				0.06,
				{ at = "target", radius = 9, flat = 0, life = 0.28, c = "glow", c2 = "primary" }
			),
			L(
				"ring",
				0.12,
				{ at = "target", radius = 12, flat = 0, life = 0.3, c = "primary", c2 = "white" }
			),
			L("slash", 0, {
				at = "target",
				length = 14,
				width = 0.3,
				roll = 90,
				lift = 4,
				life = 0.24,
				c = "primary",
				c2 = "white",
			}),
			L("shock", 0.02, { at = "ground_target", radius = 8, c = "glow" }),
			L("sparks", 0, {
				at = "target",
				count = 26,
				speed = 60,
				spread = 120,
				life = 0.32,
				c = "glow",
				c2 = "primary",
			}),
			L("light", 0, { at = "target", range = 36, brightness = 7, life = 0.3, c = "glow" }),
			L("shake", 0, { power = 0.28, life = 0.18 }),
			L("hitstop", 0, { life = 0.07 }),
		}),
	},
	-- Foudre dorée (bolt) : trait lumineux lancé, éclair à l'arrivée.
	bolt = {
		cast = P(nil, {
			L("charge", 0, { c = "glow" }),
			L("sparks", 0, {
				at = "tip",
				count = 10,
				speed = 24,
				spread = 60,
				life = 0.2,
				c = "glow",
				c2 = "primary",
			}),
			L("light", 0, { at = "tip", range = 24, brightness = 5, life = 0.2, c = "glow" }),
		}),
		release = P(nil, {
			L("projectile", 0, { at = "tip", range = 30, c = "primary", c2 = "white" }),
			L("bolt", 0, {
				at = "front",
				n = 3,
				count = 3,
				length = 14,
				width = 0.25,
				c = "primary",
				c2 = "white",
			}),
			L("flash", 0, { at = "tip", size = 8, life = 0.14, c = "white", c2 = "glow" }),
			L("light", 0, { at = "tip", range = 30, brightness = 6, life = 0.2, c = "glow" }),
		}),
		impact = P(nil, {
			L("flash", 0, { at = "target", size = 7, life = 0.14, c = "white", c2 = "glow" }),
			L(
				"ring",
				0,
				{ at = "target", radius = 5, flat = 0, life = 0.26, c = "primary", c2 = "white" }
			),
			L("sparks", 0, {
				at = "target",
				count = 18,
				speed = 54,
				spread = 90,
				life = 0.3,
				c = "glow",
				c2 = "primary",
			}),
			L("slash", 0, {
				at = "target",
				length = 12,
				width = 0.25,
				roll = 90,
				lift = 3,
				life = 0.2,
				c = "primary",
				c2 = "white",
			}),
			L("light", 0, { at = "target", range = 28, brightness = 6, life = 0.2, c = "glow" }),
			L("shake", 0, { power = 0.15, life = 0.12 }),
		}),
	},
	-- Canalisation (channel) : cercle au sol, cône de lumière, trois rayons montants.
	channel = {
		cast = P(nil, {
			L("charge", 0, { life = 0.9, c = "glow" }),
			L("circle", 0, { at = "ground_front", n = 0, radius = 6, life = 0.9, c = "primary" }),
			L("light", 0, { at = "self", range = 30, brightness = 6, life = 0.4, c = "glow" }),
			L("vignette", 0, { strength = 0.2, life = 0.5 }),
		}),
		release = P(nil, {
			L(
				"cone",
				0,
				{ at = "front", n = 2, length = 10, angle = 50, c = "primary", c2 = "white" }
			),
			L("slash", 0, {
				at = "self",
				length = 14,
				width = 0.2,
				roll = 90,
				lift = 3,
				life = 0.22,
				c = "primary",
				c2 = "white",
			}),
			L("slash", 0.1, {
				at = "self",
				length = 12,
				width = 0.2,
				roll = 90,
				lift = 4,
				life = 0.22,
				c = "primary",
				c2 = "white",
			}),
			L("slash", 0.2, {
				at = "self",
				length = 10,
				width = 0.2,
				roll = 90,
				lift = 5,
				life = 0.22,
				c = "primary",
				c2 = "white",
			}),
			L("flash", 0, { at = "self", size = 9, life = 0.14, c = "white", c2 = "glow" }),
			L("fov", 0, { amount = 5, life = 0.24 }),
		}),
		impact = P(nil, {
			L(
				"ring",
				0,
				{ at = "target", radius = 5, flat = 0, life = 0.26, c = "primary", c2 = "white" }
			),
			L(
				"ring",
				0.04,
				{ at = "target", radius = 8, flat = 0, life = 0.3, c = "glow", c2 = "primary" }
			),
			L(
				"ring",
				0.08,
				{ at = "target", radius = 11, flat = 0, life = 0.34, c = "primary", c2 = "white" }
			),
			L("sparks", 0, {
				at = "target",
				count = 20,
				speed = 56,
				spread = 100,
				life = 0.32,
				c = "glow",
				c2 = "primary",
			}),
			L("flash", 0, { at = "target", size = 10, life = 0.16, c = "white", c2 = "glow" }),
			L("light", 0, { at = "target", range = 28, brightness = 6, life = 0.22, c = "glow" }),
			L("shake", 0, { power = 0.2, life = 0.14 }),
		}),
	},
	-- Nova (nova) : cercle solaire, trois anneaux, onde de choc.
	nova = {
		cast = P(nil, {
			L("circle", 0, { at = "ground_front", n = 0, radius = 9, life = 1, c = "primary" }),
			L("charge", 0, { life = 0.6, c = "glow" }),
			L("fov", 0, { amount = -4, life = 0.2 }),
		}),
		release = P(nil, {
			L("flash", 0, { at = "self", size = 10, life = 0.16, c = "white", c2 = "glow" }),
			L("ring", 0, {
				at = "ground_front",
				n = 0,
				radius = 5,
				flat = 0,
				life = 0.3,
				c = "primary",
				c2 = "white",
			}),
			L("ring", 0.05, {
				at = "ground_front",
				n = 0,
				radius = 7,
				flat = 0,
				life = 0.32,
				c = "glow",
				c2 = "primary",
			}),
			L("ring", 0.1, {
				at = "ground_front",
				n = 0,
				radius = 9,
				flat = 0,
				life = 0.34,
				c = "primary",
				c2 = "white",
			}),
			L("fov", 0, { amount = 7, life = 0.24 }),
		}),
		impact = P(nil, {
			L("nova", 0, { at = "ground_target", radius = 11, c = "primary", c2 = "white" }),
			L("shock", 0, { at = "ground_target", radius = 11, c = "glow" }),
			L("sparks", 0, {
				at = "target",
				count = 30,
				speed = 60,
				spread = 170,
				life = 0.36,
				c = "glow",
				c2 = "primary",
			}),
			L("flash", 0, { at = "target", size = 14, life = 0.18, c = "white", c2 = "glow" }),
			L("light", 0, { at = "target", range = 36, brightness = 7, life = 0.28, c = "glow" }),
			L("slash", 0, {
				at = "target",
				length = 12,
				width = 0.3,
				roll = 90,
				lift = 3,
				life = 0.24,
				c = "primary",
				c2 = "white",
			}),
			L("shake", 0, { power = 0.4, life = 0.22 }),
			L("hitstop", 0, { life = 0.08 }),
		}),
	},
	-- Colonne céleste (meteor) : cercle et voile lumineux, colonne qui tombe, onde à l'impact.
	meteor = {
		cast = P(nil, {
			L("circle", 0, { at = "ground_target", radius = 8, life = 1, c = "primary" }),
			L("vignette", 0, { strength = 0.3, life = 0.5 }),
			L(
				"light",
				0,
				{ at = "ground_target", range = 30, brightness = 5, life = 0.4, c = "glow" }
			),
		}),
		release = P(nil, {
			L(
				"meteor",
				0,
				{ at = "target", radius = 6, fall = 0.5, c = "primary", c2 = "secondary" }
			),
			L("flash", 0.5, { at = "target", size = 8, life = 0.16, c = "white", c2 = "glow" }),
			L("fov", 0.5, { amount = 5, life = 0.2 }),
			L("sparks", 0.5, {
				at = "target",
				count = 12,
				speed = 40,
				spread = 60,
				life = 0.26,
				c = "glow",
				c2 = "primary",
			}),
		}),
		impact = P(nil, {
			L("shock", 0, { at = "ground_target", radius = 12, c = "glow" }),
			L("ring", 0, {
				at = "ground_target",
				radius = 6,
				flat = 0,
				life = 0.3,
				c = "primary",
				c2 = "white",
			}),
			L("ring", 0.04, {
				at = "ground_target",
				radius = 9,
				flat = 0,
				life = 0.34,
				c = "glow",
				c2 = "primary",
			}),
			L("ring", 0.08, {
				at = "ground_target",
				radius = 12,
				flat = 0,
				life = 0.38,
				c = "primary",
				c2 = "white",
			}),
			L("slash", 0, {
				at = "target",
				length = 16,
				width = 0.36,
				roll = 90,
				lift = 5,
				life = 0.26,
				c = "primary",
				c2 = "white",
			}),
			L("flash", 0, { at = "target", size = 14, life = 0.2, c = "white", c2 = "glow" }),
			L("sparks", 0, {
				at = "target",
				count = 30,
				speed = 60,
				spread = 120,
				life = 0.34,
				c = "glow",
				c2 = "primary",
			}),
			L("light", 0, { at = "target", range = 36, brightness = 7, life = 0.3, c = "glow" }),
			L("shake", 0, { power = 0.5, life = 0.26 }),
			L("hitstop", 0, { life = 0.1 }),
		}),
	},
	-- Rayon d'aube (beam) : faisceau doré tenu, éruption à l'arrivée.
	beam = {
		cast = P(nil, {
			L("charge", 0, { life = 0.6, c = "glow" }),
			L("light", 0, { at = "tip", range = 28, brightness = 6, life = 0.3, c = "glow" }),
			L("circle", 0, { at = "ground_front", n = 0, radius = 7, life = 1, c = "primary" }),
		}),
		release = P(nil, {
			L(
				"beam",
				0,
				{ at = "tip", range = 36, width = 3, life = 0.4, c = "primary", c2 = "white" }
			),
			L("flash", 0, { at = "tip", size = 9, life = 0.14, c = "white", c2 = "glow" }),
			L("fov", 0, { amount = 7, life = 0.26 }),
			L("sparks", 0, {
				at = "tip",
				count = 14,
				speed = 40,
				spread = 50,
				life = 0.24,
				c = "glow",
				c2 = "primary",
			}),
		}),
		impact = P(nil, {
			L("flash", 0, { at = "target", size = 12, life = 0.18, c = "white", c2 = "glow" }),
			L("shock", 0, { at = "ground_target", radius = 9, c = "glow" }),
			L(
				"ring",
				0,
				{ at = "target", radius = 5, flat = 0, life = 0.24, c = "primary", c2 = "white" }
			),
			L(
				"ring",
				0.04,
				{ at = "target", radius = 8, flat = 0, life = 0.28, c = "glow", c2 = "primary" }
			),
			L(
				"ring",
				0.08,
				{ at = "target", radius = 11, flat = 0, life = 0.32, c = "primary", c2 = "white" }
			),
			L("sparks", 0, {
				at = "target",
				count = 26,
				speed = 60,
				spread = 120,
				life = 0.32,
				c = "glow",
				c2 = "primary",
			}),
			L("light", 0, { at = "target", range = 32, brightness = 7, life = 0.26, c = "glow" }),
			L("shake", 0, { power = 0.3, life = 0.18 }),
		}),
	},
	-- Tourbillon d'or (whirl) : trois anneaux à plat, traits circulaires, onde au sol.
	whirl = {
		cast = P(nil, {
			L("ring", 0, {
				at = "ground_front",
				n = 0,
				radius = 5,
				flat = 1,
				life = 0.35,
				c = "glow",
				c2 = "primary",
			}),
			L("sparks", 0, {
				at = "self",
				count = 10,
				speed = 24,
				spread = 120,
				life = 0.22,
				c = "glow",
				c2 = "primary",
			}),
			L("light", 0, { at = "self", range = 26, brightness = 5, life = 0.3, c = "glow" }),
		}),
		release = P(nil, {
			L(
				"ring",
				0,
				{ at = "self", radius = 5, flat = 1, life = 0.3, c = "primary", c2 = "white" }
			),
			L(
				"ring",
				0.1,
				{ at = "self", radius = 7, flat = 1, life = 0.3, c = "glow", c2 = "primary" }
			),
			L(
				"ring",
				0.2,
				{ at = "self", radius = 9, flat = 1, life = 0.3, c = "primary", c2 = "white" }
			),
			L("streaks", 0, {
				at = "self",
				count = 24,
				length = 5,
				spread = 170,
				speed = 50,
				life = 0.3,
				c = "glow",
			}),
			L("sparks", 0, {
				at = "self",
				count = 24,
				speed = 54,
				spread = 150,
				gravity = -8,
				life = 0.3,
				c = "glow",
				c2 = "primary",
			}),
			L("afterimage", 0, {}),
		}),
		impact = P(nil, {
			L("nova", 0, { at = "ground_target", radius = 8, c = "primary", c2 = "white" }),
			L("flash", 0, { at = "self", size = 10, life = 0.16, c = "white", c2 = "glow" }),
			L(
				"ring",
				0,
				{ at = "self", radius = 8, flat = 0, life = 0.3, c = "primary", c2 = "white" }
			),
			L("sparks", 0, {
				at = "self",
				count = 28,
				speed = 50,
				spread = 170,
				life = 0.34,
				c = "glow",
				c2 = "primary",
			}),
			L("light", 0, { at = "self", range = 30, brightness = 6, life = 0.24, c = "glow" }),
			L("shake", 0, { power = 0.3, life = 0.18 }),
		}),
	},
	-- Bond solaire (leap_cast) : poussière et cercle à la réception, trait et anneau au saut.
	leap_cast = {
		cast = P(nil, {
			L("charge", 0, { life = 0.5, c = "glow" }),
			L(
				"dust",
				0,
				{ at = "self", count = 8, size = 3.5, speed = 9, life = 0.6, c = "secondary" }
			),
			L("ring", 0, {
				at = "ground_front",
				n = 0,
				radius = 4,
				flat = 0,
				life = 0.25,
				c = "glow",
				c2 = "primary",
			}),
		}),
		release = P(nil, {
			L("streaks", 0, {
				at = "self",
				count = 12,
				length = 5,
				spread = 60,
				speed = 55,
				life = 0.2,
				c = "glow",
			}),
			L("flash", 0, { at = "self", size = 8, life = 0.14, c = "white", c2 = "glow" }),
			L("fov", 0, { amount = 7, life = 0.24 }),
			L("ring", 0.04, {
				at = "ground_front",
				n = 0,
				radius = 6,
				flat = 0,
				life = 0.3,
				c = "primary",
				c2 = "white",
			}),
		}),
		impact = P(nil, {
			L("shock", 0, { at = "ground_target", radius = 10, c = "glow" }),
			L("ring", 0, {
				at = "ground_target",
				radius = 6,
				flat = 0,
				life = 0.3,
				c = "primary",
				c2 = "white",
			}),
			L("ring", 0.04, {
				at = "ground_target",
				radius = 9,
				flat = 0,
				life = 0.34,
				c = "glow",
				c2 = "primary",
			}),
			L("sparks", 0, {
				at = "target",
				count = 26,
				speed = 60,
				spread = 110,
				life = 0.34,
				c = "glow",
				c2 = "primary",
			}),
			L("flash", 0, { at = "target", size = 12, life = 0.18, c = "white", c2 = "glow" }),
			L("slash", 0, {
				at = "target",
				length = 12,
				width = 0.3,
				roll = 90,
				lift = 3,
				life = 0.24,
				c = "primary",
				c2 = "white",
			}),
			L("light", 0, { at = "target", range = 30, brightness = 6, life = 0.24, c = "glow" }),
			L("shake", 0, { power = 0.35, life = 0.2 }),
		}),
	},
	-- Jugement (summon) : cercle d'invocation, six colonnes, trois anneaux, éclat à l'impact.
	summon = {
		cast = P(nil, {
			L("circle", 0, { at = "ground_front", n = 0, radius = 8, life = 1.2, c = "primary" }),
			L("charge", 0, { life = 0.6, c = "glow" }),
			L("light", 0, { at = "self", range = 30, brightness = 6, life = 0.4, c = "glow" }),
			L("vignette", 0, { strength = 0.3, life = 0.5 }),
		}),
		release = P(nil, {
			L(
				"summon",
				0,
				{ at = "ground_front", n = 0, radius = 8, count = 6, c = "primary", c2 = "glow" }
			),
			L("flash", 0, { at = "self", size = 9, life = 0.16, c = "white", c2 = "glow" }),
			L("ring", 0, {
				at = "ground_front",
				n = 0,
				radius = 6,
				flat = 0,
				life = 0.3,
				c = "primary",
				c2 = "white",
			}),
			L("ring", 0.08, {
				at = "ground_front",
				n = 0,
				radius = 8,
				flat = 0,
				life = 0.32,
				c = "glow",
				c2 = "primary",
			}),
			L("ring", 0.16, {
				at = "ground_front",
				n = 0,
				radius = 10,
				flat = 0,
				life = 0.34,
				c = "primary",
				c2 = "white",
			}),
			L("slash", 0, {
				at = "self",
				length = 3,
				width = 0.2,
				roll = 90,
				lift = 3,
				life = 0.2,
				c = "primary",
				c2 = "white",
			}),
		}),
		impact = P(nil, {
			L("shock", 0, { at = "ground_target", radius = 9, c = "glow" }),
			L("sparks", 0, {
				at = "target",
				count = 26,
				speed = 56,
				spread = 120,
				life = 0.34,
				c = "glow",
				c2 = "primary",
			}),
			L("flash", 0, { at = "target", size = 13, life = 0.18, c = "white", c2 = "glow" }),
			L("light", 0, { at = "target", range = 36, brightness = 7, life = 0.28, c = "glow" }),
			L("slash", 0, {
				at = "target",
				length = 14,
				width = 0.3,
				roll = 90,
				lift = 3,
				life = 0.26,
				c = "primary",
				c2 = "white",
			}),
			L("shake", 0, { power = 0.35, life = 0.2 }),
		}),
	},
}
