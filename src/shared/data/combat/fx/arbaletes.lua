--!strict
-- Arbalètes : tir sec et mécanique. Éclat net au bout de l'arme, étincelles serrées, recul (fov négatif),
-- carreaux lourds en faisceau étroit. Méthode : docs/vfx_sfx/fx_directions.md.

local FxDsl = require("../FxDsl")
local L, P = FxDsl.L, FxDsl.P

return {
	-- Coup 1 : tir net, recul léger.
	m1_1 = {
		swing = P(nil, {
			L("flash", 0, { at = "tip", size = 3, life = 0.08, c = "white", c2 = "glow" }),
			L("sparks", 0.02, {
				at = "tip",
				count = 8,
				speed = 50,
				spread = 25,
				life = 0.16,
				size = 0.5,
				c = "glow",
				c2 = "primary",
			}),
			L("streaks", 0.02, {
				at = "front",
				n = 1,
				count = 5,
				length = 3,
				spread = 20,
				speed = 90,
				life = 0.1,
				c = "glow",
			}),
			L("fov", 0, { amount = -2, life = 0.08 }),
		}),
		hit = P(nil, {
			L("flash", 0, { at = "target", size = 3.5, life = 0.1, c = "white", c2 = "glow" }),
			L("sparks", 0, {
				at = "target",
				count = 10,
				speed = 40,
				spread = 40,
				life = 0.2,
				c = "glow",
				c2 = "primary",
			}),
			L(
				"shards",
				0,
				{ at = "target", count = 6, length = 2.5, speed = 34, life = 0.3, c = "primary" }
			),
			L("slash", 0, {
				at = "target",
				length = 4,
				width = 0.2,
				roll = 0,
				life = 0.12,
				c = "primary",
				c2 = "white",
			}),
		}),
	},
	-- Coup 2 : tir plus large, anneau au bout de la lame.
	m1_2 = {
		swing = P(nil, {
			L("flash", 0, { at = "tip", size = 3.5, life = 0.09, c = "white", c2 = "glow" }),
			L("sparks", 0, {
				at = "tip",
				count = 10,
				speed = 60,
				spread = 22,
				life = 0.15,
				size = 0.5,
				c = "glow",
				c2 = "primary",
			}),
			L("streaks", 0.02, {
				at = "front",
				n = 1.5,
				count = 6,
				length = 2,
				spread = 18,
				speed = 80,
				life = 0.12,
				c = "glow",
			}),
			L(
				"ring",
				0,
				{ at = "tip", radius = 2, life = 0.14, flat = 0, c = "glow", c2 = "white" }
			),
		}),
		hit = P(nil, {
			L("flash", 0, { at = "target", c = "white", c2 = "glow" }),
			L("sparks", 0, {
				at = "target",
				count = 12,
				speed = 40,
				spread = 50,
				life = 0.2,
				c = "glow",
				c2 = "primary",
			}),
			L(
				"shards",
				0,
				{ at = "target", count = 8, length = 3, speed = 30, life = 0.32, c = "primary" }
			),
			L("shake", 0, { power = 0.1, life = 0.1 }),
		}),
	},
	-- Coup 3 : tir appuyé, anneau élargi, recul marqué.
	m1_3 = {
		swing = P(nil, {
			L("flash", 0, { at = "tip", size = 4, life = 0.1, c = "white", c2 = "glow" }),
			L("sparks", 0, {
				at = "tip",
				count = 12,
				speed = 60,
				spread = 28,
				life = 0.18,
				size = 0.6,
				c = "glow",
				c2 = "primary",
			}),
			L("streaks", 0.02, {
				at = "front",
				n = 2,
				count = 8,
				length = 4,
				spread = 20,
				speed = 100,
				life = 0.14,
				c = "glow",
			}),
			L(
				"ring",
				0,
				{ at = "tip", radius = 5, life = 0.2, flat = 0, c = "glow", c2 = "primary" }
			),
			L("fov", 0, { amount = -3, life = 0.1 }),
		}),
		hit = P(nil, {
			L("flash", 0, { at = "target", size = 5, life = 0.12, c = "white", c2 = "glow" }),
			L(
				"shards",
				0,
				{ at = "target", count = 10, length = 4, speed = 40, life = 0.4, c = "primary" }
			),
			L("sparks", 0, {
				at = "target",
				count = 14,
				speed = 50,
				spread = 60,
				life = 0.24,
				c = "glow",
				c2 = "primary",
			}),
			L(
				"ring",
				0,
				{ at = "target", radius = 3, life = 0.2, flat = 0, c = "glow", c2 = "white" }
			),
			L("shake", 0, { power = 0.13, life = 0.12 }),
		}),
	},
	-- Coup 4 (finisher) : carreau d'acier, double anneau, impact en croix.
	m1_4 = {
		swing = P(nil, {
			L("flash", 0, { at = "tip", size = 6, life = 0.12, c = "white", c2 = "glow" }),
			L("slash", 0, {
				at = "front",
				n = 3,
				length = 16,
				width = 0.2,
				roll = 0,
				life = 0.22,
				lift = 1.2,
				c = "primary",
				c2 = "white",
			}),
			L(
				"ring",
				0,
				{ at = "tip", radius = 4, life = 0.25, flat = 1, c = "glow", c2 = "primary" }
			),
			L(
				"ring",
				0.04,
				{ at = "front", n = 2, radius = 7, life = 0.3, flat = 0, c = "glow", c2 = "white" }
			),
			L("streaks", 0.02, {
				at = "self",
				count = 12,
				length = 4,
				spread = 90,
				speed = 90,
				life = 0.2,
				c = "glow",
			}),
			L("sparks", 0, {
				at = "tip",
				count = 16,
				speed = 50,
				spread = 40,
				size = 0.7,
				life = 0.26,
				c = "glow",
				c2 = "primary",
			}),
			L("fov", 0, { amount = -4, life = 0.14 }),
			L("shake", 0, { power = 0.2, life = 0.14 }),
		}),
		hit = P(nil, {
			L("flash", 0, { at = "target", size = 8, life = 0.16, c = "white", c2 = "glow" }),
			L(
				"shards",
				0,
				{ at = "target", count = 14, length = 5, speed = 50, life = 0.5, c = "primary" }
			),
			L("cross", 0, {
				at = "target",
				length = 9,
				width = 0.3,
				lift = 0.5,
				life = 0.3,
				c = "primary",
				c2 = "white",
			}),
			L("shock", 0.02, { at = "ground_target", radius = 7 }),
			L("sparks", 0, {
				at = "target",
				count = 22,
				speed = 70,
				spread = 120,
				life = 0.32,
				c = "glow",
				c2 = "primary",
			}),
			L("light", 0, { at = "target", range = 20, brightness = 3, life = 0.2, c = "glow" }),
			L("shake", 0, { power = 0.28, life = 0.18 }),
			L("hitstop", 0, { life = 0.07 }),
		}),
	},
	-- Salve (volley) : quatre lames de tir successives, impact en étincelles.
	volley = {
		cast = P(nil, {
			L("sparks", 0, {
				at = "tip",
				count = 10,
				speed = 24,
				spread = 30,
				size = 0.5,
				life = 0.2,
				c = "glow",
				c2 = "primary",
			}),
			L(
				"ring",
				0,
				{ at = "ground_front", n = 0, radius = 4, life = 0.25, c = "glow", c2 = "primary" }
			),
			L("light", 0, { at = "tip", range = 10, brightness = 2, life = 0.25, c = "glow" }),
		}),
		release = P(nil, {
			L("slash", 0, {
				at = "front",
				n = 2,
				length = 12,
				width = 0.15,
				roll = 0,
				life = 0.12,
				lift = 0.4,
				c = "primary",
				c2 = "white",
			}),
			L("slash", 0.06, {
				at = "front",
				n = 2,
				length = 12,
				width = 0.15,
				roll = 0,
				life = 0.12,
				lift = 0.9,
				c = "primary",
				c2 = "white",
			}),
			L("slash", 0.12, {
				at = "front",
				n = 2,
				length = 12,
				width = 0.15,
				roll = 0,
				life = 0.12,
				lift = 1.4,
				c = "primary",
				c2 = "white",
			}),
			L("slash", 0.18, {
				at = "front",
				n = 2,
				length = 12,
				width = 0.15,
				roll = 0,
				life = 0.12,
				lift = 1.9,
				c = "primary",
				c2 = "white",
			}),
			L("streaks", 0, {
				at = "front",
				n = 2,
				count = 8,
				length = 4,
				spread = 15,
				speed = 110,
				life = 0.16,
				c = "glow",
			}),
		}),
		impact = P(nil, {
			L("flash", 0, { at = "target", size = 6, life = 0.12, c = "white", c2 = "glow" }),
			L("sparks", 0.05, {
				at = "target",
				count = 22,
				speed = 60,
				spread = 90,
				life = 0.3,
				c = "glow",
				c2 = "primary",
			}),
			L(
				"shards",
				0,
				{ at = "target", count = 10, length = 3, speed = 40, life = 0.4, c = "primary" }
			),
			L("shock", 0, { at = "ground_target", radius = 6 }),
			L("shake", 0, { power = 0.2, life = 0.16 }),
			L("light", 0, { at = "target", range = 18, brightness = 3, life = 0.2, c = "glow" }),
		}),
	},
	-- Carreau lourd (charged_shot) : charge, faisceau étroit, impact en croix.
	charged_shot = {
		cast = P(nil, {
			L("charge", 0, { life = 0.5 }),
			L("circle", 0, { at = "ground_front", n = 0, radius = 6, life = 0.8, c = "primary" }),
			L("light", 0, { at = "tip", range = 14, brightness = 2, life = 0.3, c = "glow" }),
			L("vignette", 0, { strength = 0.3, life = 0.5 }),
		}),
		release = P(nil, {
			L("flash", 0, { at = "tip", size = 7, life = 0.14, c = "white", c2 = "glow" }),
			L("beam", 0, { at = "tip", range = 34, width = 2, life = 0.22, c = "primary" }),
			L("fov", 0, { amount = -3, life = 0.2 }),
			L("shake", 0, { power = 0.25, life = 0.14 }),
			L("streaks", 0.02, {
				at = "front",
				n = 1,
				count = 10,
				length = 5,
				spread = 14,
				speed = 120,
				life = 0.2,
				c = "glow",
			}),
		}),
		impact = P(nil, {
			L("flash", 0, { at = "target", size = 9, life = 0.16, c = "white", c2 = "glow" }),
			L("shock", 0, { at = "ground_target", radius = 9 }),
			L(
				"shards",
				0,
				{ at = "target", count = 16, length = 4, speed = 50, life = 0.5, c = "primary" }
			),
			L(
				"cross",
				0,
				{
					at = "target",
					length = 9,
					width = 0.25,
					life = 0.26,
					c = "primary",
					c2 = "white",
				}
			),
			L("sparks", 0.05, {
				at = "target",
				count = 14,
				speed = 60,
				spread = 80,
				life = 0.3,
				c = "glow",
				c2 = "primary",
			}),
			L("light", 0, { at = "target", range = 24, brightness = 4, life = 0.25, c = "glow" }),
			L("shake", 0, { power = 0.35, life = 0.2 }),
			L("hitstop", 0, { life = 0.07 }),
		}),
	},
	-- Saut arrière (backflip_shot) : traits de vitesse, afterimage, impact en éclats.
	backflip_shot = {
		cast = P(nil, {
			L("afterimage", 0, {}),
			L(
				"dust",
				0,
				{ at = "self", count = 6, size = 3, speed = 8, life = 0.5, c = "secondary" }
			),
			L(
				"ring",
				0,
				{ at = "ground_front", n = 0, radius = 5, life = 0.3, c = "glow", c2 = "primary" }
			),
		}),
		release = P(nil, {
			L("streaks", 0, {
				at = "self",
				count = 22,
				length = 6,
				spread = 40,
				speed = 120,
				life = 0.24,
				c = "glow",
			}),
			L("slash", 0, {
				at = "front",
				n = 3,
				length = 14,
				width = 0.3,
				roll = 90,
				life = 0.2,
				lift = 1,
				c = "primary",
				c2 = "white",
			}),
			L("ring", 0, { at = "self", radius = 8, life = 0.3, c = "glow", c2 = "primary" }),
			L("fov", 0, { amount = -4, life = 0.2 }),
		}),
		impact = P(nil, {
			L("flash", 0, { at = "target", size = 5, life = 0.12, c = "white", c2 = "glow" }),
			L("sparks", 0.05, {
				at = "target",
				count = 18,
				speed = 56,
				spread = 100,
				life = 0.3,
				c = "glow",
				c2 = "primary",
			}),
			L(
				"shards",
				0,
				{ at = "target", count = 10, length = 3, speed = 42, life = 0.4, c = "primary" }
			),
			L("shock", 0, { at = "ground_target", radius = 6 }),
			L("light", 0, { at = "target", range = 16, brightness = 3, life = 0.2, c = "glow" }),
			L(
				"dust",
				0.05,
				{
					at = "ground_target",
					count = 8,
					size = 3,
					speed = 9,
					life = 0.6,
					c = "secondary",
				}
			),
		}),
	},
	-- Pluie de carreaux (rain) : cercle au sol, averse, impact au sol.
	rain = {
		cast = P(nil, {
			L("circle", 0, { at = "ground_front", n = 0, radius = 8, life = 1, c = "primary" }),
			L("light", 0, { at = "tip", range = 10, brightness = 2, life = 0.25, c = "glow" }),
			L("sparks", 0, {
				at = "tip",
				count = 6,
				speed = 20,
				spread = 60,
				life = 0.2,
				c = "glow",
				c2 = "primary",
			}),
		}),
		release = P(nil, {
			L("rain", 0, { at = "ground_front", n = 2, radius = 8, count = 16 }),
			L(
				"ring",
				0,
				{ at = "ground_front", n = 2, radius = 6, life = 0.3, c = "primary", c2 = "glow" }
			),
			L("streaks", 0, {
				at = "self",
				count = 14,
				length = 4,
				spread = 120,
				speed = 90,
				life = 0.22,
				c = "glow",
			}),
			L("flash", 0, { at = "tip", size = 4, life = 0.1, c = "white", c2 = "glow" }),
		}),
		impact = P(nil, {
			L("shock", 0, { at = "ground_target", radius = 8 }),
			L("dust", 0.05, {
				at = "ground_target",
				count = 8,
				size = 3.5,
				speed = 9,
				life = 0.6,
				c = "secondary",
			}),
			L("sparks", 0.05, {
				at = "target",
				count = 24,
				speed = 60,
				spread = 90,
				life = 0.3,
				c = "glow",
				c2 = "primary",
			}),
			L("flash", 0, { at = "target", size = 6, life = 0.12, c = "white", c2 = "glow" }),
			L(
				"shards",
				0,
				{ at = "target", count = 12, length = 3, speed = 40, life = 0.4, c = "primary" }
			),
			L("debris", 0.1, { at = "ground_target", count = 14, power = 26 }),
		}),
	},
	-- Salve en éventail (fan_shot) : cinq lames à angles, traînée de vitesse, impact léger.
	fan_shot = {
		cast = P(nil, {
			L("light", 0, { at = "tip", range = 10, brightness = 2, life = 0.25, c = "glow" }),
			L("sparks", 0, {
				at = "tip",
				count = 8,
				speed = 20,
				spread = 60,
				life = 0.2,
				c = "glow",
				c2 = "primary",
			}),
			L(
				"ring",
				0,
				{ at = "ground_front", n = 0, radius = 4, life = 0.22, c = "glow", c2 = "primary" }
			),
		}),
		release = P(nil, {
			L("slash", 0, {
				at = "front",
				n = 3,
				length = 13,
				width = 0.15,
				roll = -40,
				life = 0.18,
				c = "primary",
				c2 = "white",
			}),
			L("slash", 0, {
				at = "front",
				n = 3,
				length = 13,
				width = 0.15,
				roll = -20,
				life = 0.18,
				c = "primary",
				c2 = "white",
			}),
			L("slash", 0, {
				at = "front",
				n = 3,
				length = 13,
				width = 0.15,
				roll = 0,
				life = 0.18,
				c = "primary",
				c2 = "white",
			}),
			L("slash", 0, {
				at = "front",
				n = 3,
				length = 13,
				width = 0.15,
				roll = 20,
				life = 0.18,
				c = "primary",
				c2 = "white",
			}),
			L("slash", 0, {
				at = "front",
				n = 3,
				length = 13,
				width = 0.15,
				roll = 40,
				life = 0.18,
				c = "primary",
				c2 = "white",
			}),
			L("streaks", 0, {
				at = "front",
				n = 2,
				count = 16,
				length = 3,
				spread = 40,
				speed = 100,
				life = 0.2,
				c = "glow",
			}),
		}),
		impact = P(nil, {
			L("flash", 0, { at = "target", size = 6, life = 0.12, c = "white", c2 = "glow" }),
			L("sparks", 0.05, {
				at = "target",
				count = 24,
				speed = 50,
				spread = 120,
				life = 0.28,
				c = "glow",
				c2 = "primary",
			}),
			L(
				"shards",
				0,
				{ at = "target", count = 12, length = 4, speed = 45, life = 0.4, c = "primary" }
			),
			L("shock", 0, { at = "ground_target", radius = 7 }),
			L("light", 0, { at = "target", range = 16, brightness = 3, life = 0.18, c = "glow" }),
			L("shake", 0, { power = 0.15, life = 0.12 }),
		}),
	},
	-- Tir à genoux (kneel_shot) : charge lente, faisceau large, impact lourd.
	kneel_shot = {
		cast = P(nil, {
			L("charge", 0, { life = 0.6 }),
			L("circle", 0, { at = "ground_front", n = 0, radius = 7, life = 1, c = "primary" }),
			L("vignette", 0, { strength = 0.4, life = 0.5 }),
		}),
		release = P(nil, {
			L("flash", 0, { at = "tip", size = 8, life = 0.14, c = "white", c2 = "glow" }),
			L("beam", 0, { at = "tip", range = 38, width = 2.5, life = 0.3, c = "primary" }),
			L("fov", 0, { amount = -4, life = 0.22 }),
			L("shake", 0, { power = 0.25, life = 0.14 }),
		}),
		impact = P(nil, {
			L("flash", 0, { at = "target", size = 10, life = 0.16, c = "white", c2 = "glow" }),
			L("shock", 0, { at = "ground_target", radius = 10 }),
			L(
				"shards",
				0,
				{ at = "target", count = 18, length = 4, speed = 50, life = 0.5, c = "primary" }
			),
			L(
				"cross",
				0,
				{ at = "target", length = 10, width = 0.3, life = 0.3, c = "primary", c2 = "white" }
			),
			L("sparks", 0.05, {
				at = "target",
				count = 16,
				speed = 65,
				spread = 90,
				life = 0.3,
				c = "glow",
				c2 = "primary",
			}),
			L("shake", 0, { power = 0.4, life = 0.2 }),
			L("hitstop", 0, { life = 0.1 }),
		}),
	},
	-- Tir tournoyant (spin_shot) : anneaux et traits à 360°, impact en éclats.
	spin_shot = {
		cast = P(nil, {
			L(
				"ring",
				0,
				{ at = "ground_front", n = 0, radius = 5, life = 0.35, c = "glow", c2 = "primary" }
			),
			L("afterimage", 0, {}),
			L("streaks", 0, {
				at = "self",
				count = 8,
				length = 3,
				spread = 120,
				speed = 40,
				life = 0.25,
				c = "glow",
			}),
		}),
		release = P(nil, {
			L(
				"ring",
				0,
				{ at = "self", radius = 6, life = 0.3, flat = 0, c = "glow", c2 = "primary" }
			),
			L(
				"ring",
				0.08,
				{ at = "self", radius = 9, life = 0.3, flat = 1, c = "primary", c2 = "white" }
			),
			L("streaks", 0, {
				at = "self",
				count = 22,
				length = 4,
				spread = 170,
				speed = 80,
				life = 0.3,
				c = "glow",
			}),
			L("slash", 0, {
				at = "self",
				length = 12,
				width = 0.25,
				roll = 90,
				life = 0.22,
				lift = 1.2,
				c = "primary",
				c2 = "white",
			}),
			L("afterimage", 0, {}),
		}),
		impact = P(nil, {
			L(
				"ring",
				0,
				{ at = "self", radius = 8, life = 0.3, flat = 0, c = "glow", c2 = "primary" }
			),
			L("sparks", 0.05, {
				at = "self",
				count = 26,
				speed = 50,
				spread = 170,
				life = 0.3,
				c = "glow",
				c2 = "primary",
			}),
			L("flash", 0, { at = "self", size = 7, life = 0.14, c = "white", c2 = "glow" }),
			L(
				"shards",
				0,
				{ at = "target", count = 12, length = 3, speed = 40, life = 0.4, c = "primary" }
			),
			L("shock", 0, { at = "ground_front", n = 0, radius = 7 }),
			L("dust", 0.1, {
				at = "ground_front",
				n = 0,
				count = 10,
				size = 3,
				speed = 8,
				life = 0.6,
				c = "secondary",
			}),
		}),
	},
	-- Tir au sol (ground_shot) : onde au sol, fissure, débris, poussière.
	ground_shot = {
		cast = P(nil, {
			L("circle", 0, { at = "ground_front", n = 0, radius = 6, life = 0.8, c = "primary" }),
			L(
				"dust",
				0,
				{ at = "self", count = 6, size = 3, speed = 8, life = 0.5, c = "secondary" }
			),
			L(
				"light",
				0,
				{ at = "ground_front", n = 0, range = 14, brightness = 2, life = 0.3, c = "glow" }
			),
		}),
		release = P(nil, {
			L("streaks", 0, {
				at = "self",
				count = 10,
				length = 4,
				spread = 60,
				speed = 90,
				life = 0.2,
				c = "glow",
			}),
			L(
				"flash",
				0,
				{ at = "ground_front", n = 0, size = 5, life = 0.1, c = "white", c2 = "glow" }
			),
			L("ring", 0, {
				at = "ground_front",
				n = 0,
				radius = 6,
				life = 0.3,
				flat = 1,
				c = "primary",
				c2 = "glow",
			}),
			L("dust", 0.02, {
				at = "ground_front",
				n = 0,
				count = 8,
				size = 3,
				speed = 8,
				life = 0.5,
				c = "secondary",
			}),
		}),
		impact = P(nil, {
			L("shock", 0, { at = "ground_target", radius = 10 }),
			L("fissure", 0, { at = "ground_front", n = 0, length = 12, branches = 4 }),
			L("debris", 0, { at = "ground_front", n = 0, count = 18, power = 30 }),
			L("dust", 0.05, {
				at = "ground_target",
				count = 12,
				size = 4,
				speed = 10,
				life = 0.9,
				c = "secondary",
			}),
			L(
				"flash",
				0,
				{ at = "ground_front", n = 0, size = 9, life = 0.16, c = "white", c2 = "glow" }
			),
			L(
				"light",
				0,
				{ at = "ground_front", n = 0, range = 26, brightness = 4, life = 0.25, c = "glow" }
			),
			L("shake", 0, { power = 0.35, life = 0.2 }),
		}),
	},
}
