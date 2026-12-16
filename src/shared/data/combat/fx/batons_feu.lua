--!strict
-- Bâtons de feu : brasier, traits de feu, éruption. Couleurs : flammes (primary), braise (secondary), jaune (glow).
-- Forme et densité : même méthode que epees.lua (docs/vfx_sfx/fx_directions.md).

local FxDsl = require("../FxDsl")
local L, P = FxDsl.L, FxDsl.P

return {
	-- Coup 1 : petit trait de feu.
	m1_1 = {
		swing = P(nil, {
			L("flash", 0, { at = "tip", size = 3, c = "white", c2 = "glow" }),
			L("sparks", 0.02, { count = 8, gravity = -12, c = "glow", c2 = "primary" }),
			L("projectile", 0, { range = 18, speed = 120, c = "primary" }),
			L("light", 0, { brightness = 4, c = "glow" }),
		}),
		hit = P(nil, {
			L("flash", 0, { size = 4, c = "white", c2 = "glow" }),
			L("sparks", 0, { count = 12, gravity = -10, c = "glow", c2 = "primary" }),
			L("dust", 0.02, { count = 3, c = "secondary" }),
			L("light", 0, { brightness = 4, c = "glow" }),
		}),
	},
	-- Coup 2 : coup 1 + anneau et étincelles en plus.
	m1_2 = {
		swing = P(nil, {
			L("flash", 0, { at = "tip", size = 3, c = "white", c2 = "glow" }),
			L("sparks", 0.02, { count = 8, gravity = -12, c = "glow", c2 = "primary" }),
			L("projectile", 0, { range = 18, speed = 120, c = "primary" }),
			L("light", 0, { brightness = 4, c = "glow" }),
			L("ring", 0.03, { radius = 2.5, c = "primary", c2 = "glow" }),
			L("sparks", 0.04, { count = 10, gravity = -12, c = "glow", c2 = "primary" }),
		}),
		hit = P(nil, {
			L("flash", 0, { size = 5, c = "white", c2 = "glow" }),
			L("sparks", 0, { count = 16, gravity = -12, c = "glow", c2 = "primary" }),
			L("dust", 0.02, { count = 5, c = "secondary" }),
			L("scorch", 0, { radius = 2.5 }),
		}),
	},
	-- Coup 3 : projectile lourd, double éclair.
	m1_3 = {
		swing = P(nil, {
			L("projectile", 0, { heavy = 1, c = "primary" }),
			L("flash", 0, { size = 3, c = "white", c2 = "glow" }),
			L("flash", 0.03, { size = 5, c = "white", c2 = "glow" }),
			L("sparks", 0.02, { count = 14, gravity = -12, c = "glow", c2 = "primary" }),
		}),
		hit = P(nil, {
			L("flash", 0, { size = 6, c = "white", c2 = "glow" }),
			L("ring", 0, { radius = 4, c = "primary", c2 = "glow" }),
			L("dust", 0.03, { count = 8, c = "secondary" }),
			L("sparks", 0, { count = 20, gravity = -12, c = "glow", c2 = "primary" }),
			L("scorch", 0.02, { radius = 3 }),
			L("shake", 0, { power = 0.12 }),
			L("light", 0, { brightness = 5, c = "glow" }),
		}),
	},
	-- Coup 4 (finisher) : charge, projectile lourd rapide, éruption.
	m1_4 = {
		swing = P(nil, {
			L("charge", 0),
			L("flash", 0.02, { size = 7, c = "white", c2 = "glow" }),
			L("projectile", 0.04, { heavy = 1, speed = 90, c = "primary" }),
			L("ring", 0.05, { c = "primary", c2 = "glow" }),
			L("sparks", 0.02, { count = 20, gravity = -12, c = "glow", c2 = "primary" }),
			L("fov", 0, { amount = 4 }),
		}),
		hit = P(nil, {
			L("flash", 0, { size = 10, c = "white", c2 = "glow" }),
			L("shock", 0.02, { radius = 8 }),
			L("dust", 0.03, { count = 12, c = "secondary" }),
			L("sparks", 0, { count = 28, gravity = -10, c = "glow", c2 = "primary" }),
			L("streaks", 0.02, { count = 12, length = 4, c = "glow" }),
			L("scorch", 0.04, { radius = 5 }),
			L("light", 0, { brightness = 6, c = "glow" }),
			L("shake", 0, { power = 0.3 }),
			L("hitstop", 0, { life = 0.07 }),
		}),
	},
	-- Traits de feu.
	bolt = {
		cast = P(nil, {
			L("charge", 0),
			L("sparks", 0.02, { count = 8, gravity = -12, c = "glow", c2 = "primary" }),
			L("light", 0.05, { brightness = 2, c = "glow" }),
		}),
		release = P(nil, {
			L("projectile", 0, { range = 28, c = "primary" }),
			L("cone", 0, { length = 8, angle = 40, c = "primary" }),
			L("flash", 0.02, { size = 4, c = "white", c2 = "glow" }),
			L("streaks", 0.02, { count = 10, length = 3, c = "glow" }),
		}),
		impact = P(nil, {
			L("flash", 0, { size = 5, c = "white", c2 = "glow" }),
			L("dust", 0.05, { count = 10, c = "secondary" }),
			L("sparks", 0.02, { count = 16, gravity = -12, c = "glow", c2 = "primary" }),
			L("scorch", 0, { radius = 4 }),
			L("light", 0, { brightness = 4, c = "glow" }),
			L("shake", 0, { power = 0.15 }),
		}),
	},
	-- Brasier canalisé.
	channel = {
		cast = P(nil, {
			L("charge", 0, { life = 0.9 }),
			L("circle", 0, { radius = 6, life = 1.2, c = "primary" }),
			L("light", 0, { c = "glow" }),
			L("vignette", 0, { strength = 0.3 }),
		}),
		release = P(nil, {
			L("cone", 0, { length = 10, angle = 60, c = "primary" }),
			L("sparks", 0.02, { count = 20, gravity = -12, c = "glow", c2 = "primary" }),
			L("dust", 0.05, { count = 8, c = "secondary" }),
			L("flash", 0, { size = 5, c = "white", c2 = "glow" }),
			L("tint", 0, { c = "primary" }),
		}),
		impact = P(nil, {
			L("scorch", 0, { radius = 6 }),
			L("dust", 0.05, { count = 14, c = "secondary" }),
			L("sparks", 0.02, { count = 22, gravity = -12, c = "glow", c2 = "primary" }),
			L("flash", 0, { size = 6, c = "white", c2 = "glow" }),
			L("light", 0, { brightness = 5, c = "glow" }),
			L("shake", 0, { power = 0.2 }),
			L("ring", 0.05, { radius = 6, c = "primary", c2 = "glow" }),
		}),
	},
	-- Onde de nova.
	nova = {
		cast = P(nil, {
			L("circle", 0, { radius = 9, c = "primary" }),
			L("charge", 0.05),
			L("fov", 0.1, { amount = -4 }),
		}),
		release = P(nil, {
			L("flash", 0, { size = 8, c = "white", c2 = "glow" }),
			L("ring", 0.02, { radius = 9, flat = 1, c = "primary", c2 = "glow" }),
			L("fov", 0.05, { amount = 6 }),
			L("light", 0, { brightness = 3, c = "glow" }),
		}),
		impact = P(nil, {
			L("nova", 0, { radius = 10, c = "primary" }),
			L("shock", 0.02, { radius = 11 }),
			L("scorch", 0, { radius = 7 }),
			L("dust", 0.05, { count = 16, c = "secondary" }),
			L("sparks", 0.03, { count = 30, gravity = -12, c = "glow", c2 = "primary" }),
			L("flash", 0, { size = 12, c = "white", c2 = "glow" }),
			L("light", 0, { brightness = 6, c = "glow" }),
			L("shake", 0, { power = 0.4 }),
			L("hitstop", 0, { life = 0.08 }),
		}),
	},
	-- Pilier de feu (météore).
	meteor = {
		cast = P(nil, {
			L("circle", 0, { radius = 8, c = "primary" }),
			L("vignette", 0, { strength = 0.4 }),
			L("light", 0, { c = "glow" }),
		}),
		release = P(nil, {
			L("meteor", 0, { radius = 7, fall = 0.6, c = "primary" }),
			L("flash", 0, { c = "white", c2 = "glow" }),
			L("tint", 0, { c = "primary" }),
			L("sparks", 0.1, { count = 14, gravity = -12, c = "glow", c2 = "primary" }),
		}),
		impact = P(nil, {
			L("shock", 0, { radius = 12 }),
			L("scorch", 0, { radius = 8 }),
			L("dust", 0.05, { count = 20, c = "secondary" }),
			L("debris", 0.05, { count = 18 }),
			L("sparks", 0.02, { count = 30, gravity = -12, c = "glow", c2 = "primary" }),
			L("flash", 0, { size = 14, c = "white", c2 = "glow" }),
			L("light", 0, { brightness = 7, c = "glow" }),
			L("shake", 0, { power = 0.5 }),
			L("hitstop", 0, { life = 0.1 }),
			L("fissure", 0.02, { length = 14, branches = 5 }),
			L("ring", 0.03, { radius = 10, c = "primary", c2 = "glow" }),
		}),
	},
	-- Trait de feu tenu (faisceau).
	beam = {
		cast = P(nil, {
			L("charge", 0),
			L("light", 0, { c = "glow" }),
			L("circle", 0, { c = "primary" }),
		}),
		release = P(nil, {
			L("beam", 0, { range = 34, width = 3.5, c = "primary" }),
			L("flash", 0, { size = 7, c = "white", c2 = "glow" }),
			L("fov", 0.02, { amount = 6 }),
			L("sparks", 0.02, { count = 14, gravity = -12, c = "glow", c2 = "primary" }),
		}),
		impact = P(nil, {
			L("flash", 0, { size = 6, c = "white", c2 = "glow" }),
			L("shock", 0.02, { radius = 9 }),
			L("scorch", 0.03, { radius = 6 }),
			L("dust", 0.05, { count = 8, c = "secondary" }),
			L("sparks", 0.04, { count = 26, gravity = -12, c = "glow", c2 = "primary" }),
			L("light", 0, { brightness = 5, c = "glow" }),
			L("shake", 0, { power = 0.3 }),
		}),
	},
	-- Tourbillon de flammes.
	whirl = {
		cast = P(nil, {
			L("ring", 0, { c = "primary", c2 = "glow" }),
			L("sparks", 0.02, { count = 10, gravity = -12, c = "glow", c2 = "primary" }),
			L("light", 0.05, { brightness = 2, c = "glow" }),
		}),
		release = P(nil, {
			L("afterimage", 0),
			L("ring", 0, { radius = 5, flat = 1, c = "primary", c2 = "glow" }),
			L("ring", 0.1, { radius = 7, flat = 1, c = "primary", c2 = "glow" }),
			L("ring", 0.2, { radius = 9, flat = 1, c = "primary", c2 = "glow" }),
			L("streaks", 0, { spread = 170, c = "glow" }),
			L("sparks", 0.02, { count = 24, gravity = -12, c = "glow", c2 = "primary" }),
			L("flash", 0, { size = 6, c = "white", c2 = "glow" }),
		}),
		impact = P(nil, {
			L("nova", 0, { radius = 8, c = "primary" }),
			L("scorch", 0.02, { radius = 5 }),
			L("dust", 0.04, { count = 12, c = "secondary" }),
			L("flash", 0, { size = 8, c = "white", c2 = "glow" }),
			L("sparks", 0.02, { count = 20, gravity = -12, c = "glow", c2 = "primary" }),
			L("shake", 0, { power = 0.3 }),
		}),
	},
	-- Bond de feu puis sort.
	leap_cast = {
		cast = P(nil, {
			L("charge", 0),
			L("dust", 0.02, { count = 6, c = "secondary" }),
			L("circle", 0, { radius = 5, c = "primary" }),
		}),
		release = P(nil, {
			L("streaks", 0, { at = "self", count = 12, length = 5, c = "glow" }),
			L("flash", 0, { size = 6, c = "white", c2 = "glow" }),
			L("fov", 0, { amount = 6 }),
			L("ring", 0.03, { radius = 7, c = "primary", c2 = "glow" }),
		}),
		impact = P(nil, {
			L("shock", 0, { radius = 10 }),
			L("scorch", 0.02, { radius = 6 }),
			L("dust", 0.05, { count = 14, c = "secondary" }),
			L("sparks", 0.03, { count = 26, gravity = -12, c = "glow", c2 = "primary" }),
			L("flash", 0, { size = 10, c = "white", c2 = "glow" }),
			L("light", 0.02, { brightness = 4, c = "glow" }),
			L("shake", 0, { power = 0.35 }),
		}),
	},
	-- Invocation ardente.
	summon = {
		cast = P(nil, {
			L("circle", 0, { radius = 8, life = 1.2, c = "primary" }),
			L("charge", 0.05),
			L("light", 0, { brightness = 3, c = "glow" }),
			L("vignette", 0, { strength = 0.3 }),
		}),
		release = P(nil, {
			L("summon", 0, { radius = 8, count = 6, c = "primary" }),
			L("flash", 0, { size = 7, c = "white", c2 = "glow" }),
			L("ring", 0.02, { c = "primary", c2 = "glow" }),
			L("sparks", 0.02, { count = 20, gravity = -12, c = "glow", c2 = "primary" }),
		}),
		impact = P(nil, {
			L("shock", 0, { radius = 9 }),
			L("scorch", 0.02, { radius = 7 }),
			L("dust", 0.05, { count = 14, c = "secondary" }),
			L("sparks", 0.03, { count = 26, gravity = -12, c = "glow", c2 = "primary" }),
			L("flash", 0, { size = 11, c = "white", c2 = "glow" }),
			L("light", 0.01, { brightness = 6, c = "glow" }),
			L("shake", 0, { power = 0.35 }),
		}),
	},
}
