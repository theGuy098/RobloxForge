--!strict
-- Bâtons de givre : cristaux et onde froide. Teinte primary bleu glace, accent secondary bleu profond, cœur glow / white.
-- Méthode et bornes : docs/vfx_sfx/fx_directions.md et FxSpec.lua.

local FxDsl = require("../FxDsl")
local L, P = FxDsl.L, FxDsl.P

return {
	-- Coup 1 : éclat de givre, projectile fin vers l'avant.
	m1_1 = {
		swing = P(nil, {
			L("flash", 0, { at = "tip", size = 3, life = 0.08, c = "white", c2 = "glow" }),
			L("shards", 0.01, {
				at = "tip",
				count = 8,
				length = 2,
				speed = 40,
				life = 0.25,
				c = "glow",
				c2 = "primary",
			}),
			L(
				"projectile",
				0.02,
				{ at = "front", n = 1, range = 20, speed = 100, c = "primary", c2 = "glow" }
			),
			L("sparks", 0.02, {
				at = "tip",
				count = 6,
				speed = 20,
				gravity = 5,
				spread = 50,
				life = 0.2,
				size = 0.6,
				c = "glow",
				c2 = "primary",
			}),
		}),
		hit = P(nil, {
			L("flash", 0, { at = "target", size = 4, life = 0.12, c = "white", c2 = "glow" }),
			L("shards", 0, {
				at = "target",
				count = 10,
				length = 3,
				speed = 46,
				life = 0.4,
				c = "glow",
				c2 = "primary",
			}),
			L("sparks", 0, {
				at = "target",
				count = 10,
				speed = 26,
				spread = 70,
				gravity = 10,
				life = 0.3,
				c = "primary",
				c2 = "glow",
			}),
			L("ring", 0, {
				at = "ground_target",
				radius = 2,
				flat = 1,
				life = 0.3,
				c = "primary",
				c2 = "white",
			}),
		}),
	},
	-- Coup 2 : deux groupes d'éclats et traînée, puis givre pâle à l'impact.
	m1_2 = {
		swing = P(nil, {
			L("flash", 0, { at = "tip", size = 3, life = 0.08, c = "white", c2 = "glow" }),
			L("shards", 0.01, {
				at = "front",
				n = 2,
				count = 8,
				length = 2,
				speed = 40,
				life = 0.25,
				c = "glow",
				c2 = "primary",
			}),
			L("shards", 0.03, {
				at = "front",
				n = 3,
				count = 6,
				length = 1.5,
				speed = 55,
				life = 0.22,
				c = "glow",
				c2 = "primary",
			}),
			L(
				"projectile",
				0.02,
				{ at = "front", n = 1, range = 22, speed = 100, c = "primary", c2 = "glow" }
			),
			L("sparks", 0.03, {
				at = "tip",
				count = 8,
				speed = 20,
				gravity = 5,
				spread = 60,
				life = 0.2,
				size = 0.6,
				c = "glow",
				c2 = "primary",
			}),
			L("streaks", 0.02, {
				at = "tip",
				count = 5,
				length = 3,
				spread = 30,
				speed = 60,
				life = 0.14,
				c = "glow",
			}),
		}),
		hit = P(nil, {
			L("flash", 0, { at = "target", size = 5, life = 0.12, c = "white", c2 = "glow" }),
			L("shards", 0, {
				at = "target",
				count = 12,
				length = 3,
				speed = 46,
				life = 0.4,
				c = "glow",
				c2 = "primary",
			}),
			L("sparks", 0, {
				at = "target",
				count = 12,
				speed = 30,
				spread = 70,
				gravity = 10,
				life = 0.3,
				c = "primary",
				c2 = "glow",
			}),
			L(
				"dust",
				0.05,
				{ at = "ground_target", count = 4, size = 3, speed = 8, life = 0.5, c = "glow" }
			),
		}),
	},
	-- Coup 3 : projectile lourd, anneau au sol, éclats larges.
	m1_3 = {
		swing = P(nil, {
			L("projectile", 0, {
				at = "front",
				n = 1,
				range = 28,
				speed = 100,
				heavy = 1,
				c = "primary",
				c2 = "white",
			}),
			L("ring", 0.02, {
				at = "ground_front",
				n = 1,
				radius = 6,
				flat = 1,
				life = 0.35,
				c = "primary",
				c2 = "white",
			}),
			L("shards", 0.02, {
				at = "front",
				n = 2,
				count = 12,
				length = 3,
				speed = 50,
				life = 0.4,
				c = "glow",
				c2 = "primary",
			}),
		}),
		hit = P(nil, {
			L("flash", 0, { at = "target", size = 6, life = 0.14, c = "white", c2 = "glow" }),
			L("shards", 0, {
				at = "target",
				count = 16,
				length = 4,
				speed = 50,
				life = 0.5,
				c = "glow",
				c2 = "primary",
			}),
			L("ring", 0, {
				at = "ground_target",
				radius = 4,
				flat = 1,
				life = 0.4,
				c = "primary",
				c2 = "white",
			}),
			L(
				"dust",
				0.05,
				{ at = "ground_target", count = 6, size = 3.5, speed = 9, life = 0.6, c = "glow" }
			),
			L("sparks", 0, {
				at = "target",
				count = 14,
				speed = 32,
				spread = 80,
				gravity = 15,
				life = 0.3,
				c = "glow",
				c2 = "primary",
			}),
			L("shake", 0, { power = 0.12, life = 0.1 }),
			L("tint", 0, { strength = 0.15, life = 0.25 }),
		}),
	},
	-- Coup 4 (finisher) : charge, éclat lourd, nova de givre à l'impact.
	m1_4 = {
		swing = P(nil, {
			L("charge", 0, { at = "self" }),
			L("flash", 0.12, { at = "tip", size = 7, life = 0.12, c = "white", c2 = "glow" }),
			L("projectile", 0.12, {
				at = "front",
				n = 1,
				range = 34,
				speed = 110,
				heavy = 1,
				c = "primary",
				c2 = "glow",
			}),
			L("ring", 0.14, {
				at = "ground_front",
				n = 1,
				radius = 7,
				flat = 1,
				life = 0.45,
				c = "primary",
				c2 = "white",
			}),
			L("shards", 0.14, {
				at = "front",
				n = 2,
				count = 18,
				length = 4,
				speed = 50,
				life = 0.45,
				c = "glow",
				c2 = "primary",
			}),
			L("fov", 0.14, { amount = 4, life = 0.2 }),
		}),
		hit = P(nil, {
			L("flash", 0, { at = "target", size = 10, life = 0.18, c = "white", c2 = "glow" }),
			L("nova", 0.02, { at = "ground_target", radius = 8, c = "primary", c2 = "white" }),
			L("shock", 0.02, { at = "ground_target", radius = 9 }),
			L("shards", 0, {
				at = "target",
				count = 28,
				length = 5,
				speed = 60,
				life = 0.7,
				c = "glow",
				c2 = "primary",
			}),
			L(
				"dust",
				0.1,
				{ at = "ground_target", count = 12, size = 4, speed = 12, life = 0.9, c = "glow" }
			),
			L("sparks", 0, {
				at = "target",
				count = 22,
				speed = 50,
				spread = 120,
				gravity = 20,
				life = 0.4,
				c = "glow",
				c2 = "primary",
			}),
			L("light", 0, { at = "target", brightness = 5, c = "glow" }),
			L("shake", 0, { power = 0.28, life = 0.2 }),
			L("hitstop", 0, { life = 0.07 }),
		}),
	},

	-- Javelots glacés : éclats puis traits cristallins fins vers la cible.
	bolt = {
		cast = P(nil, {
			L("charge", 0, { at = "self" }),
			L("shards", 0.05, {
				at = "self",
				count = 6,
				length = 2,
				speed = 20,
				life = 0.3,
				c = "glow",
				c2 = "primary",
			}),
			L("sparks", 0.1, {
				at = "self",
				count = 8,
				speed = 15,
				gravity = 5,
				spread = 60,
				life = 0.3,
				size = 0.6,
				c = "glow",
				c2 = "primary",
			}),
		}),
		release = P(nil, {
			L("projectile", 0, { at = "tip", range = 30, speed = 120, c = "primary", c2 = "glow" }),
			L(
				"bolt",
				0.02,
				{ at = "tip", count = 3, width = 0.12, length = 12, c = "glow", c2 = "primary" }
			),
			L("flash", 0, { at = "tip", size = 5, life = 0.1, c = "white", c2 = "glow" }),
			L("streaks", 0.02, {
				at = "tip",
				count = 8,
				length = 3,
				spread = 30,
				speed = 80,
				life = 0.14,
				c = "glow",
			}),
		}),
		impact = P(nil, {
			L("flash", 0, { at = "target", size = 6, life = 0.14, c = "white", c2 = "glow" }),
			L("shards", 0, {
				at = "target",
				count = 14,
				length = 3,
				speed = 40,
				life = 0.45,
				c = "glow",
				c2 = "primary",
			}),
			L("ring", 0, {
				at = "ground_target",
				radius = 6,
				flat = 1,
				life = 0.35,
				c = "primary",
				c2 = "white",
			}),
			L(
				"dust",
				0.05,
				{ at = "ground_target", count = 6, size = 3, speed = 8, life = 0.6, c = "glow" }
			),
			L("sparks", 0.05, {
				at = "target",
				count = 12,
				speed = 30,
				spread = 80,
				gravity = 12,
				life = 0.3,
				c = "glow",
				c2 = "primary",
			}),
			L("shake", 0, { power = 0.15, life = 0.12 }),
		}),
	},

	-- Canalisation : cercle de givre sous le lanceur, cône froid, anneau à la fin.
	channel = {
		cast = P(nil, {
			L("charge", 0, { at = "self", life = 0.9 }),
			L("circle", 0.02, { at = "self", radius = 6 }),
			L("light", 0.04, { at = "self", c = "glow" }),
			L("tint", 0.1, { strength = 0.2 }),
		}),
		release = P(nil, {
			L(
				"cone",
				0,
				{ at = "front", n = 1, length = 10, angle = 50, c = "primary", c2 = "white" }
			),
			L("shards", 0.02, {
				at = "front",
				n = 2,
				count = 14,
				length = 3,
				speed = 40,
				life = 0.45,
				c = "glow",
				c2 = "primary",
			}),
			L(
				"dust",
				0.04,
				{ at = "front", n = 2, count = 10, size = 3, speed = 9, life = 0.6, c = "glow" }
			),
			L("sparks", 0.03, {
				at = "front",
				n = 2,
				count = 12,
				speed = 26,
				spread = 90,
				gravity = 10,
				life = 0.3,
				c = "glow",
				c2 = "primary",
			}),
			L("flash", 0, { at = "front", n = 2, size = 6, life = 0.1, c = "white", c2 = "glow" }),
		}),
		impact = P(nil, {
			L("ring", 0, {
				at = "ground_target",
				radius = 7,
				flat = 1,
				life = 0.4,
				c = "primary",
				c2 = "white",
			}),
			L("shards", 0, {
				at = "target",
				count = 16,
				length = 3.5,
				speed = 40,
				life = 0.5,
				c = "glow",
				c2 = "primary",
			}),
			L(
				"dust",
				0.05,
				{ at = "ground_target", count = 12, size = 4, speed = 10, life = 0.8, c = "glow" }
			),
			L("flash", 0, { at = "target", size = 7, life = 0.12, c = "white", c2 = "glow" }),
			L("tint", 0),
			L("shake", 0, { power = 0.2, life = 0.15 }),
		}),
	},

	-- Cercle de pics : cercle au sol, onde de givre projetée, nova à l'impact.
	nova = {
		cast = P(nil, {
			L("circle", 0, { at = "self", radius = 9 }),
			L("charge", 0.05, { at = "self" }),
			L("fov", 0.05, { amount = -4 }),
		}),
		release = P(nil, {
			L("flash", 0, { at = "self", size = 8, life = 0.12, c = "white", c2 = "glow" }),
			L("ring", 0, {
				at = "ground_front",
				n = 0,
				radius = 9,
				flat = 1,
				life = 0.45,
				c = "primary",
				c2 = "white",
			}),
			L("shards", 0.02, {
				at = "self",
				count = 12,
				length = 3,
				speed = 45,
				life = 0.45,
				c = "glow",
				c2 = "primary",
			}),
			L("fov", 0, { amount = 6, life = 0.2 }),
		}),
		impact = P(nil, {
			L("nova", 0, { at = "ground_target", radius = 11, c = "primary", c2 = "white" }),
			L("shock", 0.02, { at = "ground_target", radius = 11 }),
			L("shards", 0.03, {
				at = "target",
				count = 30,
				length = 6,
				speed = 60,
				life = 0.7,
				c = "glow",
				c2 = "primary",
			}),
			L(
				"dust",
				0.06,
				{ at = "ground_target", count = 16, size = 4.5, speed = 14, life = 0.9, c = "glow" }
			),
			L("flash", 0, { at = "target", size = 12, life = 0.16, c = "white", c2 = "glow" }),
			L("light", 0, { at = "target", brightness = 5, c = "glow" }),
			L("tint", 0, { strength = 0.3 }),
			L("shake", 0, { power = 0.4, life = 0.25 }),
			L("hitstop", 0, { life = 0.08 }),
		}),
	},

	-- Blocs de glace : cercle d'impact, chute de bloc, éclats et débris au sol.
	meteor = {
		cast = P(nil, {
			L("circle", 0, { at = "ground_target", radius = 8 }),
			L("vignette", 0.02, { strength = 0.4 }),
			L("light", 0.04, { at = "self" }),
		}),
		release = P(nil, {
			L(
				"meteor",
				0,
				{ at = "ground_target", radius = 7, fall = 0.6, c = "primary", c2 = "white" }
			),
			L("flash", 0, { at = "self", size = 6, life = 0.1, c = "white", c2 = "glow" }),
			L("tint", 0.05, { strength = 0.25 }),
			L("sparks", 0.1, {
				at = "self",
				count = 12,
				speed = 20,
				gravity = 5,
				spread = 120,
				life = 0.4,
				c = "glow",
				c2 = "primary",
			}),
		}),
		impact = P(nil, {
			L("shock", 0, { at = "ground_target", radius = 12, c = "primary" }),
			L("shards", 0, {
				at = "target",
				count = 30,
				length = 5,
				speed = 55,
				life = 0.7,
				c = "glow",
				c2 = "primary",
			}),
			L("debris", 0.02, { at = "ground_target", count = 14 }),
			L(
				"dust",
				0.05,
				{ at = "ground_target", count = 18, size = 4.5, speed = 14, life = 0.9, c = "glow" }
			),
			L("flash", 0, { at = "target", size = 14, life = 0.16, c = "white", c2 = "glow" }),
			L("ring", 0, {
				at = "ground_target",
				radius = 10,
				flat = 1,
				life = 0.4,
				c = "primary",
				c2 = "white",
			}),
			L("light", 0, { at = "target", brightness = 6, c = "glow" }),
			L("shake", 0, { power = 0.5, life = 0.3 }),
			L("hitstop", 0, { life = 0.1 }),
		}),
	},

	-- Javelot de glace : faisceau fin tenu, éclat final sur la cible.
	beam = {
		cast = P(nil, {
			L("charge", 0, { at = "self" }),
			L("light", 0.05, { at = "self" }),
			L("circle", 0.05, { at = "ground_front", n = 1 }),
		}),
		release = P(nil, {
			L(
				"beam",
				0,
				{ at = "front", n = 1, range = 34, width = 3, c = "primary", c2 = "white" }
			),
			L("flash", 0, { at = "tip", size = 7, life = 0.12, c = "white", c2 = "glow" }),
			L("fov", 0.02, { amount = 6 }),
			L("shards", 0.03, {
				at = "front",
				n = 4,
				count = 10,
				length = 3,
				speed = 50,
				life = 0.4,
				c = "glow",
				c2 = "primary",
			}),
		}),
		impact = P(nil, {
			L("flash", 0, { at = "target", size = 9, life = 0.14, c = "white", c2 = "glow" }),
			L("shock", 0.02, { at = "ground_target", radius = 9 }),
			L("shards", 0.03, {
				at = "target",
				count = 24,
				length = 4,
				speed = 60,
				life = 0.6,
				c = "glow",
				c2 = "primary",
			}),
			L("ring", 0, {
				at = "ground_target",
				radius = 8,
				flat = 1,
				life = 0.4,
				c = "primary",
				c2 = "white",
			}),
			L(
				"dust",
				0.05,
				{ at = "ground_target", count = 12, size = 4, speed = 10, life = 0.8, c = "glow" }
			),
			L("light", 0, { at = "target" }),
			L("shake", 0, { power = 0.3, life = 0.2 }),
			L("tint", 0, { strength = 0.2 }),
		}),
	},

	-- Tourbillon : anneaux au sol qui s'élargissent, traits circulaires, puis onde.
	whirl = {
		cast = P(nil, {
			L(
				"ring",
				0,
				{ at = "self", radius = 6, flat = 1, life = 0.3, c = "primary", c2 = "white" }
			),
			L("shards", 0.04, {
				at = "self",
				count = 6,
				length = 2,
				speed = 25,
				life = 0.3,
				c = "glow",
				c2 = "primary",
			}),
			L("charge", 0.05, { at = "self", life = 0.5 }),
		}),
		release = P(nil, {
			L(
				"ring",
				0,
				{ at = "self", radius = 5, flat = 1, life = 0.35, c = "primary", c2 = "white" }
			),
			L(
				"ring",
				0.1,
				{ at = "self", radius = 7, flat = 1, life = 0.35, c = "primary", c2 = "white" }
			),
			L(
				"ring",
				0.2,
				{ at = "self", radius = 9, flat = 1, life = 0.35, c = "primary", c2 = "white" }
			),
			L("streaks", 0.02, {
				at = "self",
				count = 14,
				length = 4,
				spread = 170,
				speed = 90,
				life = 0.2,
				c = "glow",
				c2 = "primary",
			}),
			L("shards", 0.02, {
				at = "self",
				count = 20,
				length = 3,
				speed = 40,
				life = 0.4,
				c = "glow",
				c2 = "primary",
			}),
			L("afterimage", 0),
		}),
		impact = P(nil, {
			L("nova", 0, { at = "ground_target", radius = 8, c = "primary", c2 = "white" }),
			L("shards", 0.02, {
				at = "target",
				count = 20,
				length = 4,
				speed = 50,
				life = 0.6,
				c = "glow",
				c2 = "primary",
			}),
			L(
				"dust",
				0.05,
				{ at = "ground_target", count = 12, size = 4, speed = 12, life = 0.9, c = "glow" }
			),
			L("flash", 0, { at = "target", size = 8, life = 0.12, c = "white", c2 = "glow" }),
			L("sparks", 0.1, {
				at = "target",
				count = 14,
				speed = 28,
				spread = 110,
				gravity = 12,
				life = 0.35,
				c = "glow",
				c2 = "primary",
			}),
			L("shake", 0, { power = 0.3, life = 0.2 }),
		}),
	},

	-- Bond de givre : aspiration au sol, déclenchement en traînée, retombée sur le sol.
	leap_cast = {
		cast = P(nil, {
			L("charge", 0, { at = "self" }),
			L(
				"dust",
				0.04,
				{ at = "self", count = 8, size = 3.5, speed = 9, life = 0.6, c = "glow" }
			),
			L("ring", 0.05, {
				at = "ground_front",
				n = 0,
				radius = 4,
				flat = 1,
				life = 0.3,
				c = "primary",
				c2 = "white",
			}),
		}),
		release = P(nil, {
			L("streaks", 0, {
				at = "self",
				count = 12,
				length = 4,
				spread = 60,
				speed = 90,
				life = 0.2,
				c = "glow",
				c2 = "primary",
			}),
			L("flash", 0.02, { at = "self", size = 6, life = 0.12, c = "white", c2 = "glow" }),
			L("fov", 0.02, { amount = 6, life = 0.2 }),
			L("ring", 0.02, {
				at = "ground_front",
				n = 0,
				radius = 8,
				flat = 1,
				life = 0.4,
				c = "primary",
				c2 = "white",
			}),
		}),
		impact = P(nil, {
			L("shock", 0, { at = "ground_target", radius = 10 }),
			L("shards", 0.02, {
				at = "target",
				count = 22,
				length = 4,
				speed = 55,
				life = 0.6,
				c = "glow",
				c2 = "primary",
			}),
			L(
				"dust",
				0.04,
				{ at = "ground_target", count = 14, size = 4.5, speed = 12, life = 0.9, c = "glow" }
			),
			L("flash", 0, { at = "target", size = 10, life = 0.14, c = "white", c2 = "glow" }),
			L("ring", 0, {
				at = "ground_target",
				radius = 9,
				flat = 1,
				life = 0.4,
				c = "primary",
				c2 = "white",
			}),
			L("light", 0, { at = "target" }),
			L("shake", 0, { power = 0.35, life = 0.2 }),
		}),
	},

	-- Colonnes de glace : cercle d'invocation, colonnes qui surgissent, éclats à la chute.
	summon = {
		cast = P(nil, {
			L("circle", 0, { at = "ground_target", radius = 8, life = 1.2 }),
			L("charge", 0.02, { at = "self" }),
			L("light", 0.04, { at = "self" }),
			L("vignette", 0.05, { strength = 0.3 }),
		}),
		release = P(nil, {
			L(
				"summon",
				0,
				{ at = "ground_target", radius = 8, count = 7, c = "primary", c2 = "white" }
			),
			L(
				"flash",
				0,
				{ at = "ground_target", size = 7, life = 0.12, c = "white", c2 = "glow" }
			),
			L("ring", 0, {
				at = "ground_target",
				radius = 7,
				flat = 1,
				life = 0.4,
				c = "primary",
				c2 = "white",
			}),
			L("shards", 0.02, {
				at = "ground_target",
				count = 12,
				length = 3,
				speed = 40,
				life = 0.5,
				c = "glow",
				c2 = "primary",
			}),
		}),
		impact = P(nil, {
			L("shock", 0, { at = "ground_target", radius = 9, c = "primary", c2 = "white" }),
			L("shards", 0.02, {
				at = "target",
				count = 26,
				length = 4,
				speed = 55,
				life = 0.6,
				c = "glow",
				c2 = "primary",
			}),
			L(
				"dust",
				0.04,
				{ at = "ground_target", count = 14, size = 4.5, speed = 12, life = 0.9, c = "glow" }
			),
			L("flash", 0, { at = "target", size = 11, life = 0.14, c = "white", c2 = "glow" }),
			L("light", 0, { at = "target", brightness = 5 }),
			L("tint", 0, { strength = 0.25 }),
			L("shake", 0, { power = 0.35, life = 0.2 }),
		}),
	},
}
