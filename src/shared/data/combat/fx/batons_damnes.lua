--!strict
-- Bâtons damnés : ombre, malédiction, vide. Traits noirs (dark) et flashs blancs, invocation au sol.
-- Forme de référence : epees.lua. Méthode : docs/vfx_sfx/fx_directions.md.

local FxDsl = require("../FxDsl")
local L, P = FxDsl.L, FxDsl.P

return {
	-- Coup 1 : trait d'ombre diagonal.
	m1_1 = {
		swing = P(nil, {
			L("projectile", 0, { at = "tip", range = 20 }),
			L(
				"slash",
				0,
				{ at = "front", n = 3, length = 6, width = 0.2, roll = 35, life = 0.16, c = "dark" }
			),
			L("flash", 0, { at = "tip", size = 3, life = 0.08, c = "white" }),
			L("sparks", 0.02, {
				at = "tip",
				count = 6,
				speed = 30,
				spread = 50,
				life = 0.18,
				size = 0.6,
				c = "glow",
				c2 = "primary",
			}),
		}),
		hit = P(nil, {
			L("flash", 0, { at = "target", size = 4, life = 0.1, c = "white" }),
			L(
				"slash",
				0,
				{ at = "target", length = 4, width = 0.2, roll = 30, life = 0.14, c = "dark" }
			),
			L("sparks", 0, {
				at = "target",
				count = 10,
				speed = 36,
				spread = 60,
				life = 0.22,
				c = "glow",
				c2 = "primary",
			}),
			L(
				"shards",
				0,
				{ at = "target", count = 4, length = 3, speed = 34, life = 0.4, c = "dark" }
			),
		}),
	},
	-- Coup 2 : revers, traînées sombres.
	m1_2 = {
		swing = P(nil, {
			L("slash", 0, {
				at = "front",
				n = 3,
				length = 6,
				width = 0.2,
				roll = -35,
				life = 0.16,
				c = "dark",
			}),
			L("projectile", 0, { at = "tip", range = 20 }),
			L("flash", 0, { at = "tip", size = 3, life = 0.08, c = "white" }),
			L("sparks", 0.02, {
				at = "tip",
				count = 6,
				speed = 30,
				spread = 50,
				life = 0.18,
				size = 0.6,
				c = "glow",
				c2 = "primary",
			}),
			L(
				"shards",
				0.03,
				{ at = "front", n = 3, count = 6, length = 3, speed = 34, life = 0.4, c = "dark" }
			),
			L("streaks", 0.02, {
				at = "front",
				n = 2,
				count = 5,
				length = 3,
				spread = 25,
				speed = 70,
				life = 0.14,
				c = "dark",
			}),
		}),
		hit = P(nil, {
			L("flash", 0, { at = "target", size = 5, life = 0.1, c = "white" }),
			L("cross", 0, { at = "target", length = 5, width = 0.2, life = 0.14, c = "dark" }),
			L("sparks", 0, {
				at = "target",
				count = 12,
				speed = 36,
				spread = 60,
				life = 0.22,
				c = "glow",
				c2 = "primary",
			}),
			L(
				"dust",
				0.05,
				{ at = "target", count = 3, size = 2, speed = 6, life = 0.4, c = "dark" }
			),
		}),
	},
	-- Coup 3 : projectile lourd et anneau d'ombre.
	m1_3 = {
		swing = P(nil, {
			L("projectile", 0, { at = "tip", range = 26, heavy = 1 }),
			L("ring", 0, { at = "front", n = 2, radius = 3, life = 0.2, flat = 0 }),
			L(
				"shards",
				0,
				{ at = "front", n = 3, count = 10, length = 3, speed = 30, life = 0.35, c = "dark" }
			),
		}),
		hit = P(nil, {
			L("flash", 0, { at = "target", size = 6, life = 0.12, c = "white" }),
			L("cross", 0, { at = "target", length = 7, width = 0.26, life = 0.2 }),
			L(
				"shards",
				0,
				{ at = "target", count = 10, length = 3, speed = 34, life = 0.45, c = "dark" }
			),
			L("ring", 0, { at = "target", radius = 3, life = 0.2, flat = 0 }),
			L(
				"dust",
				0.05,
				{ at = "target", count = 6, size = 3, speed = 9, life = 0.6, c = "dark" }
			),
			L("shake", 0, { power = 0.12, life = 0.1 }),
			L("tint", 0, { strength = 0.15, life = 0.25, c = "dark" }),
		}),
	},
	-- Coup 4 (finisher) : charge du vide, croix sombre, éruption.
	m1_4 = {
		swing = P(nil, {
			L("charge", 0, { life = 0.6 }),
			L("vignette", 0, { strength = 0.4, life = 0.5 }),
			L("flash", 0, { at = "tip", size = 7, life = 0.16, c = "white" }),
			L("projectile", 0, { at = "tip", range = 34, heavy = 1 }),
			L("ring", 0.04, { at = "ground_front", n = 1, radius = 6, life = 0.35, flat = 1 }),
			L(
				"cross",
				0,
				{ at = "front", n = 3, length = 10, width = 0.3, lift = 1.5, life = 0.26 }
			),
		}),
		hit = P(nil, {
			L("flash", 0, { at = "target", size = 10, life = 0.16, c = "white" }),
			L("cross", 0, { at = "target", length = 12, width = 0.32, life = 0.3, c = "dark" }),
			L(
				"shards",
				0,
				{ at = "target", count = 20, length = 4, speed = 50, life = 0.5, c = "dark" }
			),
			L("shock", 0.02, { at = "ground_target", radius = 8 }),
			L(
				"dust",
				0.1,
				{ at = "target", count = 12, size = 4, speed = 12, life = 0.9, c = "dark" }
			),
			L("sparks", 0, { at = "target", count = 22, speed = 60, spread = 110, life = 0.3 }),
			L("light", 0, { at = "target", range = 22, brightness = 4, life = 0.2 }),
			L("shake", 0, { power = 0.28, life = 0.18 }),
			L("hitstop", 0, { life = 0.07 }),
			L("vignette", 0, { strength = 0.6, life = 0.7 }),
		}),
	},
	-- Brique bolt : éclairs d'ombre.
	bolt = {
		cast = P(nil, {
			L("charge", 0, { life = 0.6 }),
			L(
				"shards",
				0.05,
				{ at = "self", count = 6, length = 3, speed = 20, life = 0.35, c = "dark" }
			),
			L("circle", 0, { at = "ground_front", n = 0, radius = 4, life = 0.5 }),
		}),
		release = P(nil, {
			L("projectile", 0, { at = "tip", range = 30 }),
			L("bolt", 0, {
				at = "tip",
				count = 3,
				length = 14,
				jitter = 0.22,
				width = 0.25,
				life = 0.18,
				spread = 40,
				c = "dark",
			}),
			L("flash", 0, { at = "tip", size = 6, life = 0.1, c = "white" }),
			L("streaks", 0.02, {
				at = "front",
				n = 1,
				count = 10,
				length = 4,
				spread = 20,
				speed = 90,
				life = 0.2,
				c = "dark",
			}),
		}),
		impact = P(nil, {
			L("flash", 0, { at = "target", size = 5, life = 0.1, c = "white" }),
			L(
				"shards",
				0,
				{ at = "target", count = 12, length = 3, speed = 40, life = 0.45, c = "dark" }
			),
			L("sparks", 0, { at = "target", count = 14, speed = 50, spread = 70, life = 0.26 }),
			L("cross", 0, { at = "target", length = 6, width = 0.22, life = 0.22 }),
			L(
				"dust",
				0.1,
				{ at = "target", count = 8, size = 3, speed = 8, life = 0.6, c = "dark" }
			),
			L("shake", 0, { power = 0.15, life = 0.12 }),
		}),
	},
	-- Brique channel : canalisation d'ombre en cône.
	channel = {
		cast = P(nil, {
			L("charge", 0, { life = 0.9 }),
			L("circle", 0, { at = "ground_front", n = 0, radius = 6, life = 1 }),
			L("vignette", 0, { strength = 0.4, life = 0.5 }),
			L("light", 0, { at = "tip", range = 12, brightness = 2, life = 0.3 }),
		}),
		release = P(nil, {
			L("cone", 0, { at = "front", n = 1, length = 10, angle = 60 }),
			L(
				"shards",
				0,
				{ at = "front", n = 1, count = 16, length = 4, speed = 40, life = 0.5, c = "dark" }
			),
			L("dust", 0.05, {
				at = "ground_front",
				n = 1,
				count = 12,
				size = 4,
				speed = 10,
				life = 0.7,
				c = "dark",
			}),
			L("flash", 0, { at = "tip", size = 7, life = 0.12, c = "white" }),
			L("tint", 0, { strength = 0.25, life = 0.3, c = "dark" }),
		}),
		impact = P(nil, {
			L("ring", 0, { at = "ground_target", radius = 8, life = 0.35, flat = 1 }),
			L(
				"shards",
				0,
				{ at = "target", count = 16, length = 4, speed = 44, life = 0.5, c = "dark" }
			),
			L(
				"dust",
				0.1,
				{ at = "ground_target", count = 10, size = 4, speed = 10, life = 0.8, c = "dark" }
			),
			L("flash", 0, { at = "target", size = 6, life = 0.12, c = "white" }),
			L("sparks", 0.02, { at = "target", count = 16, speed = 46, spread = 80, life = 0.3 }),
			L("shake", 0, { power = 0.2, life = 0.14 }),
		}),
	},
	-- Brique nova : onde d'ombre circulaire.
	nova = {
		cast = P(nil, {
			L("circle", 0, { at = "ground_front", n = 0, radius = 9, life = 1 }),
			L("charge", 0, { life = 0.5 }),
			L("fov", 0, { amount = -4, life = 0.2 }),
			L("vignette", 0, { strength = 0.3, life = 0.4 }),
		}),
		release = P(nil, {
			L("flash", 0, { at = "self", size = 8, life = 0.1, c = "white" }),
			L(
				"ring",
				0,
				{ at = "ground_front", n = 0, radius = 9, life = 0.3, flat = 1, c = "dark" }
			),
			L(
				"cross",
				0,
				{ at = "front", n = 2, length = 10, width = 0.26, life = 0.26, c = "dark" }
			),
			L("fov", 0, { amount = 6, life = 0.25 }),
		}),
		impact = P(nil, {
			L("nova", 0, { at = "ground_target", radius = 10 }),
			L("shock", 0.02, { at = "ground_target", radius = 11 }),
			L(
				"shards",
				0,
				{ at = "target", count = 28, length = 5, speed = 50, life = 0.6, c = "dark" }
			),
			L(
				"dust",
				0.1,
				{ at = "ground_target", count = 16, size = 5, speed = 12, life = 0.9, c = "dark" }
			),
			L("flash", 0, { at = "target", size = 12, life = 0.16, c = "white" }),
			L("shake", 0, { power = 0.4, life = 0.3 }),
			L("hitstop", 0, { life = 0.08 }),
		}),
	},
	-- Brique meteor : chute d'une masse sombre.
	meteor = {
		cast = P(nil, {
			L("circle", 0, { at = "ground_target", radius = 8, life = 1.2 }),
			L("vignette", 0, { strength = 0.5, life = 0.5 }),
			L("light", 0, { at = "tip", range = 14, brightness = 2, life = 0.3 }),
		}),
		release = P(nil, {
			L("meteor", 0, { at = "target", radius = 7, fall = 0.6 }),
			L("flash", 0, { at = "self", size = 6, life = 0.1, c = "white" }),
			L("tint", 0, { strength = 0.3, life = 0.4, c = "dark" }),
			L("streaks", 0.02, {
				at = "self",
				count = 10,
				length = 3,
				spread = 40,
				speed = 60,
				life = 0.2,
				c = "dark",
			}),
		}),
		impact = P(nil, {
			L("shock", 0, { at = "ground_target", radius = 12 }),
			L(
				"shards",
				0,
				{ at = "target", count = 30, length = 5, speed = 52, life = 0.6, c = "dark" }
			),
			L("debris", 0, { at = "ground_target", count = 14, power = 26 }),
			L(
				"dust",
				0.1,
				{ at = "ground_target", count = 18, size = 5, speed = 12, life = 1, c = "dark" }
			),
			L("flash", 0, { at = "target", size = 14, life = 0.16, c = "white" }),
			L("cross", 0, { at = "target", length = 14, width = 0.3, life = 0.32, c = "dark" }),
			L("light", 0, { at = "ground_target", range = 30, brightness = 4, life = 0.3 }),
			L(
				"sparks",
				0.05,
				{ at = "ground_target", count = 26, speed = 60, spread = 120, life = 0.3 }
			),
			L(
				"ring",
				0.05,
				{ at = "ground_target", radius = 10, life = 0.4, flat = 1, c = "dark" }
			),
			L("shake", 0, { power = 0.5, life = 0.3 }),
			L("hitstop", 0, { life = 0.1 }),
			L("vignette", 0, { strength = 0.6, life = 0.6 }),
		}),
	},
	-- Brique beam : faisceau d'ombre.
	beam = {
		cast = P(nil, {
			L("charge", 0, { life = 0.6 }),
			L("circle", 0, { at = "ground_front", n = 0, radius = 6, life = 0.8 }),
			L("vignette", 0, { strength = 0.3, life = 0.4 }),
		}),
		release = P(nil, {
			L("beam", 0, { at = "tip", range = 34, width = 3, life = 0.35 }),
			L("flash", 0, { at = "tip", size = 8, life = 0.12, c = "white" }),
			L("fov", 0, { amount = 6, life = 0.25 }),
			L(
				"shards",
				0.02,
				{ at = "front", n = 2, count = 8, length = 3, speed = 60, life = 0.3, c = "dark" }
			),
		}),
		impact = P(nil, {
			L("flash", 0, { at = "target", size = 7, life = 0.12, c = "white" }),
			L("shock", 0, { at = "ground_target", radius = 9 }),
			L(
				"shards",
				0,
				{ at = "target", count = 24, length = 4, speed = 44, life = 0.5, c = "dark" }
			),
			L(
				"dust",
				0.1,
				{ at = "ground_target", count = 8, size = 3, speed = 8, life = 0.6, c = "dark" }
			),
			L("cross", 0, { at = "target", length = 10, width = 0.26, life = 0.28 }),
			L("shake", 0, { power = 0.3, life = 0.2 }),
		}),
	},
	-- Brique whirl : tourbillon de traits sombres.
	whirl = {
		cast = P(nil, {
			L("ring", 0, { at = "ground_front", n = 0, radius = 5, life = 0.35 }),
			L(
				"shards",
				0,
				{ at = "self", count = 8, length = 3, speed = 30, life = 0.35, c = "dark" }
			),
			L("sparks", 0, { at = "self", count = 10, speed = 20, spread = 90, life = 0.25 }),
		}),
		release = P(nil, {
			L(
				"ring",
				0,
				{ at = "ground_front", n = 0, radius = 5, life = 0.3, flat = 1, c = "dark" }
			),
			L(
				"ring",
				0.1,
				{ at = "ground_front", n = 0, radius = 7, life = 0.3, flat = 1, c = "dark" }
			),
			L(
				"ring",
				0.2,
				{ at = "ground_front", n = 0, radius = 9, life = 0.3, flat = 1, c = "dark" }
			),
			L("slash", 0, {
				at = "self",
				length = 12,
				width = 0.3,
				roll = 90,
				life = 0.2,
				c = "dark",
				c2 = "white",
				lift = 1.2,
			}),
			L("slash", 0.1, {
				at = "self",
				length = 12,
				width = 0.3,
				roll = 70,
				life = 0.2,
				c = "dark",
				c2 = "white",
				lift = 1.4,
			}),
			L("slash", 0.2, {
				at = "self",
				length = 12,
				width = 0.3,
				roll = -70,
				life = 0.2,
				c = "dark",
				c2 = "white",
				lift = 1,
			}),
			L("streaks", 0, {
				at = "self",
				count = 20,
				length = 4,
				spread = 170,
				speed = 80,
				life = 0.3,
				c = "dark",
			}),
			L("afterimage", 0, {}),
		}),
		impact = P(nil, {
			L("nova", 0, { at = "ground_front", n = 0, radius = 8 }),
			L(
				"shards",
				0,
				{ at = "self", count = 20, length = 4, speed = 50, life = 0.5, c = "dark" }
			),
			L("dust", 0.1, {
				at = "ground_front",
				n = 0,
				count = 14,
				size = 4,
				speed = 12,
				life = 0.8,
				c = "dark",
			}),
			L("flash", 0, { at = "self", size = 8, life = 0.14, c = "white" }),
			L("ring", 0.05, { at = "self", radius = 8, life = 0.35, flat = 0, c = "dark" }),
			L("shake", 0, { power = 0.3, life = 0.2 }),
		}),
	},
	-- Brique leap_cast : bond puis sort d'ombre.
	leap_cast = {
		cast = P(nil, {
			L("charge", 0, { life = 0.5 }),
			L("dust", 0, { at = "self", count = 8, size = 3, speed = 6, life = 0.5, c = "dark" }),
			L("streaks", 0.02, {
				at = "self",
				count = 8,
				length = 3,
				spread = 60,
				speed = 40,
				life = 0.25,
				c = "dark",
			}),
		}),
		release = P(nil, {
			L("streaks", 0, {
				at = "self",
				count = 16,
				length = 5,
				spread = 60,
				speed = 100,
				life = 0.22,
				c = "dark",
			}),
			L("flash", 0, { at = "self", size = 6, life = 0.1, c = "white" }),
			L("fov", 0, { amount = 6, life = 0.25 }),
			L("ring", 0.02, { at = "ground_front", n = 0, radius = 6, life = 0.3, flat = 0 }),
		}),
		impact = P(nil, {
			L("shock", 0, { at = "ground_target", radius = 10 }),
			L(
				"shards",
				0,
				{ at = "target", count = 22, length = 4, speed = 44, life = 0.5, c = "dark" }
			),
			L(
				"dust",
				0.1,
				{ at = "ground_target", count = 14, size = 4, speed = 10, life = 0.9, c = "dark" }
			),
			L("flash", 0, { at = "target", size = 10, life = 0.14, c = "white" }),
			L("cross", 0, { at = "target", length = 10, width = 0.26, life = 0.24, c = "dark" }),
			L("shake", 0, { power = 0.35, life = 0.22 }),
		}),
	},
	-- Brique summon : cercle maudit puis invocation.
	summon = {
		cast = P(nil, {
			L("circle", 0, { at = "ground_front", n = 0, radius = 9, life = 1.5, c = "dark" }),
			L("charge", 0, { life = 1 }),
			L("vignette", 0, { strength = 0.5, life = 0.6 }),
			L("light", 0, { at = "self", range = 16, brightness = 2, life = 0.3 }),
			L("shards", 0.2, {
				at = "ground_front",
				n = 0,
				count = 10,
				length = 3,
				speed = 20,
				life = 0.5,
				c = "dark",
			}),
		}),
		release = P(nil, {
			L("summon", 0, { at = "ground_front", n = 0, radius = 9, count = 8 }),
			L("flash", 0, { at = "self", size = 9, life = 0.12, c = "white" }),
			L(
				"ring",
				0,
				{ at = "ground_front", n = 0, radius = 8, life = 0.35, flat = 1, c = "dark" }
			),
			L(
				"cross",
				0,
				{ at = "front", n = 2, length = 12, width = 0.28, life = 0.3, c = "dark" }
			),
			L("tint", 0, { strength = 0.3, life = 0.4, c = "dark" }),
		}),
		impact = P(nil, {
			L("shock", 0, { at = "ground_target", radius = 10 }),
			L(
				"shards",
				0,
				{ at = "target", count = 28, length = 5, speed = 50, life = 0.6, c = "dark" }
			),
			L(
				"dust",
				0.1,
				{ at = "ground_target", count = 16, size = 5, speed = 12, life = 0.9, c = "dark" }
			),
			L("flash", 0, { at = "target", size = 13, life = 0.16, c = "white" }),
			L("cross", 0, { at = "target", length = 14, width = 0.3, life = 0.3, c = "dark" }),
			L("light", 0, { at = "target", range = 22, brightness = 3, life = 0.3 }),
			L("shake", 0, { power = 0.4, life = 0.3 }),
			L("hitstop", 0, { life = 0.08 }),
			L("vignette", 0, { strength = 0.6, life = 0.8 }),
		}),
	},
}
