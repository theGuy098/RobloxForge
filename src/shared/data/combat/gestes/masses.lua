--!strict
-- Masses, gestes refaits : grands balanciers, bassin qui descend, fracas qui s'arrête net et reste au sol.

local Temps = require("./Temps")

return {
	poses = {
		-- Mains plus loin du ventre : la main gauche ne passe plus dans le buste au repos.
		guard = {
			hips = { yaw = -14, lean = 10, roll = 0, x = 0, y = -0.6, z = 0 },
			chest = { yaw = -10, lean = 10, tilt = 0 },
			head = "target",
			space = "world",
			air = 0,
			hand = { 0.6, -1.0, -1.2 },
			blade = { 0.15, -0.45, -0.88 },
			off = { grip = -0.55 },
			feet = { L = { -0.85, -0.45, 8, 0 }, R = { 0.9, 0.45, -30, 0 } },
		},
		w1 = {
			hips = { yaw = -38, x = 0.2, lean = 4, y = -0.72, z = 0.18 },
			chest = { yaw = -42, lean = 4 },
			hand = { 1.25, -0.7, -0.6 },
			blade = { 0.75, -0.15, 0.6 },
			feet = { L = { -0.8, -0.4, 0, 0.4 }, R = { 0.9, 0.55, -45, 0 } },
		},
		c1 = { chest = { yaw = -50 }, hand = { 1.3, -0.65, -0.5 }, blade = { 0.65, -0.05, 0.75 } },
		s1 = {
			hips = { yaw = 2, x = 0, y = -0.95, lean = 14, z = -0.22 },
			chest = { yaw = 4, lean = 18 },
			hand = { 0.35, -0.85, -1.4 },
			blade = { -0.2, -0.12, -0.97 },
			feet = { L = { -0.85, -1.2, 5, 0 }, R = { 0.9, 0.8, -45, 0 } },
		},
		f1 = {
			hips = { yaw = 36, x = -0.25, y = -0.9, roll = 5 },
			chest = { yaw = 46, lean = 16, tilt = -8 },
			hand = { -0.7, -0.7, -1.05 },
			blade = { -0.88, 0.05, 0.45 },
			feet = { L = { -0.85, -1.05, 5 } },
		},
		T1 = {
			hips = { yaw = 24, x = -0.15, y = -0.72, roll = 0, lean = 12, z = -0.05 },
			chest = { yaw = 32, lean = 14, tilt = 0 },
			hand = { -0.65, -0.85, -1.05 },
			blade = { -0.8, -0.45, 0.35 },
			feet = { L = { -0.85, -0.7, 5 }, R = { 0.9, 0.55, -35 } },
		},
		w2 = {
			hips = { yaw = 34, x = 0, y = -1.05, lean = 14, z = 0.1 },
			chest = { yaw = 42, lean = 20 },
			hand = { -0.8, -1.05, -1.05 },
			blade = { -0.8, -0.5, 0.2 },
			feet = { R = { 0.8, 0.1, -25, 0.35 }, L = { -0.85, -0.6, 12, 0 } },
		},
		c2 = { hips = { y = -1.12 }, chest = { yaw = 48 }, blade = { -0.75, -0.55, 0.3 } },
		s2 = {
			hips = { yaw = -4, y = -0.6, lean = 4, z = -0.25 },
			chest = { yaw = -6, lean = 4 },
			hand = { 0.3, -0.5, -1.4 },
			blade = { 0.2, 0, -0.97 },
			feet = { R = { 0.85, -0.9, -15, 0 }, L = { -0.8, 0.35, 20, 0 } },
		},
		f2 = {
			hips = { yaw = -30, y = -0.3, lean = -5 },
			chest = { yaw = -38, lean = -10 },
			hand = { 1.1, 0.5, -0.65 },
			blade = { 0.55, 0.82, 0.15 },
			feet = { R = { 0.85, -0.75, -15 }, L = { -0.8, 0.5, 25 } },
		},
		T2 = {
			hips = { yaw = -18, y = -0.45, lean = 0, z = 0 },
			chest = { yaw = -22, lean = 0 },
			hand = { 0.9, 0.15, -0.8 },
			blade = { 0.4, 0.88, 0.2 },
			feet = { R = { 0.9, 0.1, -25 }, L = { -0.85, -0.15, 10 } },
		},
		c3 = {
			hips = { yaw = -10, y = -1.2, lean = 14, z = 0.1 },
			chest = { yaw = -10, lean = 14 },
			hand = { 0.8, -0.35, -0.95 },
			blade = { 0.35, 0.8, 0.45 },
			feet = { R = { 0.85, 0.45, -30, 0 }, L = { -0.8, -0.45, 10, 0 } },
		},
		w3 = {
			air = 1.2,
			hips = { yaw = 0, y = -0.15, lean = -10, z = 0.1 },
			chest = { yaw = 0, lean = -14 },
			hand = { 0.4, 1.35, -0.6 },
			blade = { 0.05, 0.65, 0.72 },
			off = { grip = -0.5 },
			feet = { R = { 0.6, 0.6, -20, 0.9 }, L = { -0.55, 0.1, 10, 0.7 } },
		},
		w3b = {
			air = 1.15,
			hips = { lean = -14 },
			hand = { 0.4, 1.5, -0.4 },
			blade = { 0.05, 0.3, 0.95 },
		},
		s3 = {
			air = 0,
			hips = { y = -1.2, lean = 24, z = -0.25 },
			chest = { lean = 34 },
			hand = { 0.15, -1.2, -1.35 },
			blade = { 0, -0.85, -0.52 },
			feet = { R = { 0.9, 0.7, -35, 0 }, L = { -0.85, -1.05, 10, 0 } },
		},
		h3 = { hips = { y = -1.3 }, chest = { lean = 38 }, hand = { 0.15, -1.25, -1.25 } },
	},
	combo = {
		Temps.lourd(0.60, 0.28, "guard", "w1", "c1", "s1", "f1", "T1"),
		Temps.lourd(0.62, 0.30, "T1", "w2", "c2", "s2", "f2", "T2"),
		{
			{ t = 0, pose = "T2" },
			{ t = 0.17, pose = "c3", ease = { "Sine", "Out" } },
			{ t = 0.33, pose = "w3", ease = { "Quad", "Out" } },
			{ t = 0.42, pose = "w3b", ease = { "Sine", "InOut" } },
			{ t = 0.50, pose = "s3", ease = { "Cubic", "In" } },
			{ t = 0.55, pose = "h3", ease = { "Quad", "Out" } },
			{ t = 0.70, pose = "h3", ease = { "Linear", "InOut" } },
			{ t = 0.90, pose = "guard", ease = { "Sine", "InOut" } },
		},
	},
}
