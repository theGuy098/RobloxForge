--!strict
-- Masses : « Martèlement » (§16.6). Deux mains, tête de la masse basse, corps ancré et lourd.

local Keys = require("../Keys")

local poses = {
	guard = {
		hips = { yaw = -14, lean = 10, roll = 0, x = 0, y = -0.6, z = 0 },
		chest = { yaw = -10, lean = 12, tilt = 0 },
		head = "target",
		space = "world",
		air = 0,
		hand = { 0.55, -1.2, -0.75 },
		blade = { 0.12, -0.42, -0.9 },
		off = { grip = -0.6 },
		feet = { L = { -0.85, -0.45, 8, 0 }, R = { 0.9, 0.45, -30, 0 } },
	},
	-- 1 : balancement latéral, le corps est entraîné par le poids.
	w1 = {
		hips = { yaw = -36, x = 0.25, lean = 6 },
		chest = { yaw = -45, lean = 6 },
		hand = { 1.05, -0.9, 0.1 },
		blade = { 0.65, -0.25, 0.72 },
	},
	s1 = {
		hips = { yaw = 0, x = 0, y = -0.7, lean = 12 },
		chest = { yaw = 0, lean = 16 },
		hand = { 0.35, -1.05, -1.2 },
		blade = { 0, -0.18, -1 },
	},
	f1 = {
		hips = { yaw = 32, x = -0.3, y = -0.66, roll = 6 },
		chest = { yaw = 45, lean = 14, tilt = -8 },
		hand = { -0.65, -0.95, -0.65 },
		blade = { -0.8, -0.12, 0.58 },
		feet = { R = { 0.55, -0.15, 0 } },
	},
	T1 = {
		hips = { yaw = 24, x = -0.2, roll = 0 },
		chest = { yaw = 30, lean = 14, tilt = 0 },
		hand = { -0.55, -1.05, -0.55 },
		blade = { -0.7, -0.55, 0.45 },
	},
	-- 2 : revers montant bas gauche → haut droite.
	w2 = {
		hips = { yaw = 28, y = -0.82, lean = 14 },
		chest = { yaw = 40, lean = 18 },
		hand = { -0.65, -1.3, -0.45 },
		blade = { -0.7, -0.55, 0.45 },
	},
	s2 = {
		hips = { yaw = 0, x = 0, y = -0.55, lean = 6 },
		chest = { yaw = -4, lean = 8 },
		hand = { 0.2, -0.6, -1.35 },
		blade = { 0.05, -0.05, -1 },
		feet = { R = { 0.9, 0.45, -30 }, L = { -0.8, -0.7, 5 } },
	},
	f2 = {
		hips = { yaw = -26, y = -0.32, lean = -4 },
		chest = { yaw = -36, lean = -8 },
		hand = { 1.0, 0.45, -0.4 },
		blade = { 0.55, 0.8, 0.2 },
	},
	T2 = {
		hips = { yaw = -18, y = -0.45 },
		chest = { yaw = -20, lean = 0 },
		hand = { 0.75, 0.15, -0.5 },
		blade = { 0.35, 0.9, 0.25 },
		feet = { L = { -0.85, -0.45, 8 } },
	},
	-- 3 : petit saut et fracas au sol.
	c3 = {
		hips = { y = -0.95, lean = 10 },
		chest = { lean = 14 },
		hand = { 0.55, -0.4, -0.7 },
		blade = { 0.2, 0.7, 0.6 },
	},
	w3 = {
		air = 1.2,
		hips = { yaw = 0, y = -0.2, lean = -10 },
		chest = { yaw = 0, lean = -18 },
		hand = { 0.15, 0.95, 0.1 },
		blade = { 0.05, 0.55, 0.83 },
		off = { grip = -0.55 },
		feet = { R = { 0.6, 0.5, -20, 0.8 }, L = { -0.55, -0.2, 10, 0.5 } },
	},
	w3b = { air = 1.1, hand = { 0.15, 1.0, 0.05 }, blade = { 0, 0.9, 0.4 } },
	s3 = {
		air = 0,
		hips = { y = -1.15, lean = 24, z = -0.2 },
		chest = { lean = 34 },
		hand = { 0.15, -1.25, -1.25 },
		blade = { 0, -0.85, -0.52 },
		feet = { R = { 0.85, 0.45, -25, 0 }, L = { -0.8, -0.85, 10, 0 } },
	},
	h3 = { chest = { lean = 36 } },
	-- Vocabulaire des briques.
	windR = {
		hips = { yaw = -36, x = 0.2, lean = 8, y = -0.75 },
		chest = { yaw = -45, lean = 8 },
		hand = { 1.05, -0.8, 0.15 },
		blade = { 0.65, -0.1, 0.75 },
		off = { grip = -0.6 },
	},
	windL = {
		hips = { yaw = 30, x = -0.2, lean = 8, y = -0.75 },
		chest = { yaw = 40, lean = 12 },
		hand = { -0.55, -1.0, -0.5 },
		blade = { -0.75, -0.2, 0.63 },
		off = { grip = -0.6 },
	},
	windUp = {
		hips = { yaw = 0, lean = -10, y = -0.45 },
		chest = { yaw = 0, lean = -16 },
		hand = { 0.15, 0.95, 0.1 },
		blade = { 0.05, 0.6, 0.8 },
		off = { grip = -0.55 },
	},
	front = {
		hips = { yaw = 0, lean = 14, y = -0.72 },
		chest = { yaw = 0, lean = 16 },
		hand = { 0.35, -0.9, -1.25 },
		blade = { 0, -0.1, -1 },
		off = { grip = -0.6 },
	},
	throughL = {
		hips = { yaw = 32, x = -0.25, y = -0.66, lean = 12 },
		chest = { yaw = 45, lean = 14 },
		hand = { -0.65, -0.9, -0.65 },
		blade = { -0.8, -0.1, 0.58 },
		off = { grip = -0.6 },
	},
	throughR = {
		hips = { yaw = -26, y = -0.4, lean = -4 },
		chest = { yaw = -36, lean = -6 },
		hand = { 1.0, 0.4, -0.4 },
		blade = { 0.55, 0.8, 0.2 },
		off = { grip = -0.6 },
	},
	thrustWind = {
		hips = { yaw = -30, lean = 12, y = -0.8 },
		chest = { yaw = -30, lean = 12 },
		hand = { 0.95, -0.8, 0.4 },
		blade = { 0.05, 0.05, -1 },
		off = { grip = -0.6 },
	},
	thrust = {
		hips = { yaw = 2, lean = 18, y = -0.85 },
		chest = { yaw = 6, lean = 20 },
		hand = { 0.4, -0.7, -1.35 },
		blade = { 0, 0.02, -1 },
		off = { grip = -0.55 },
		feet = { L = { -0.65, -1.15, 5 }, R = { 0.75, 0.75, -35 } },
	},
	low = {
		hips = { yaw = 0, lean = 20, y = -1.0 },
		chest = { yaw = 0, lean = 24 },
		hand = { 0.45, -1.35, -0.95 },
		blade = { 0, -0.45, -0.9 },
		off = { grip = -0.6 },
	},
	slam = {
		hips = { yaw = 0, lean = 24, y = -1.15 },
		chest = { yaw = 0, lean = 34 },
		hand = { 0.15, -1.25, -1.25 },
		blade = { 0, -0.85, -0.52 },
		off = { grip = -0.55 },
		feet = { R = { 0.85, 0.45, -25 }, L = { -0.8, -0.85, 10 } },
	},
	side = {
		space = "body",
		head = "follow",
		hips = { lean = 10, y = -0.75 },
		chest = { yaw = -12, lean = 12 },
		hand = { 1.35, -0.7, -0.5 },
		blade = { 1, -0.1, -0.15 },
		off = { grip = -0.6 },
		feet = { R = { 0.8, 0.2, -15, 0 }, L = { -0.8, -0.25, 15, 0 } },
	},
	block = {
		hips = { yaw = -12, lean = 12, y = -0.75 },
		chest = { yaw = -4, lean = 10 },
		hand = { 0.6, -0.5, -0.95 },
		blade = { -0.85, 0.5, -0.15 },
		off = { grip = -0.95 },
	},
}

return {
	id = "masses",
	prefix = "MAS",
	family = "melee",
	weaponSide = "Right",
	weaponLength = 3.1,
	poses = poses,
	combo = {
		{
			duration = 0.60,
			hits = { 0.28 },
			advance = 1.0,
			keys = Keys.swing(0.60, 0.28, "guard", "w1", "s1", "f1", "T1"),
		},
		{
			duration = 0.62,
			hits = { 0.30 },
			advance = 1.0,
			keys = Keys.swing(0.62, 0.30, "T1", "w2", "s2", "f2", "T2"),
		},
		{
			duration = 0.90,
			hits = { 0.50 },
			advance = 2.0,
			finisher = true,
			keys = {
				{ t = 0, pose = "T2" },
				{ t = 0.20, pose = "c3", ease = { "Sine", "Out" } },
				{ t = 0.34, pose = "w3", ease = { "Quad", "Out" } },
				{ t = 0.43, pose = "w3b", ease = { "Sine", "InOut" } },
				{ t = 0.50, pose = "s3", ease = { "Cubic", "In" } },
				{ t = 0.66, pose = "h3", ease = { "Quad", "Out" } },
				{ t = 0.90, pose = "guard", ease = { "Sine", "InOut" } },
			},
		},
	},
	skills = {
		{
			id = "onde",
			name = "Onde de choc",
			steps = {
				{ brick = "leap_slam", params = { distance = 6, radius = 11, fissures = 8 } },
			},
		},
		{
			id = "balayage",
			name = "Balayage titanesque",
			steps = { { brick = "charged_strike", params = { charge = 0.4, radius = 9 } } },
		},
	} :: { any },
}
