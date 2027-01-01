--!strict
-- Haches, gestes refaits : la lame monte, se suspend, puis tombe ; les deux mains restent devant le buste.

local Temps = require("./Temps")

return {
	poses = {
		w1 = {
			hips = { yaw = -34, lean = -6, y = -0.42, z = 0.28 },
			chest = { yaw = -42, lean = -8, tilt = 8 },
			hand = { 1.15, 0.5, -0.35 },
			blade = { 0.4, 0.85, 0.25 },
			off = { grip = -0.65 },
			feet = { L = { -0.6, -0.6, 5, 0.45 }, R = { 0.8, 0.7, -40, 0 } },
		},
		c1 = {
			hips = { lean = -8, z = 0.34 },
			hand = { 1.15, 0.7, -0.2 },
			blade = { 0.4, 0.75, 0.5 },
		},
		s1 = {
			hips = { yaw = 8, lean = 18, y = -0.92, z = -0.28 },
			chest = { yaw = 10, lean = 24, tilt = -10 },
			hand = { 0.5, -0.4, -1.35 },
			blade = { 0.35, 0.3, -0.89 },
			feet = { L = { -0.65, -1.4, 5, 0 }, R = { 0.8, 1.0, -45, 0 } },
		},
		f1 = {
			hips = { yaw = 24 },
			chest = { yaw = 20, lean = 26 },
			hand = { -0.75, -1.05, -1.1 },
			blade = { -0.8, -0.5, -0.1 },
			feet = { L = { -0.65, -1.25, 5 } },
		},
		T1 = {
			hips = { yaw = 16, lean = 12, y = -0.7, z = -0.1 },
			chest = { yaw = 16, lean = 18, tilt = 0 },
			hand = { -0.65, -0.95, -1.1 },
			blade = { -0.75, -0.3, -0.5 },
			feet = { L = { -0.6, -0.95, 5 }, R = { 0.75, 0.7, -35 } },
		},
		w2 = {
			hips = { yaw = 30, lean = 8, y = -0.72, z = 0.15 },
			chest = { yaw = 26, lean = 8 },
			hand = { -0.75, -0.4, -1.0 },
			blade = { -0.8, 0.1, 0.5 },
			feet = { R = { 0.7, 0.1, -25, 0.4 }, L = { -0.6, -0.7, 12, 0 } },
			off = { grip = -0.4 },
		},
		c2 = { chest = { yaw = 32 }, hand = { -0.85, -0.35, -0.9 }, blade = { -0.75, 0.12, 0.65 } },
		s2 = {
			hips = { yaw = -8, lean = 14, y = -0.88, z = -0.28 },
			chest = { yaw = -8, lean = 16 },
			hand = { 0.4, -0.45, -1.35 },
			blade = { 0.25, 0, -0.97 },
			feet = { R = { 0.75, -1.05, -10, 0 }, L = { -0.65, 0.35, 25, 0 } },
			off = { grip = -0.45 },
		},
		f2 = {
			hips = { yaw = -28 },
			chest = { yaw = -32, lean = 12 },
			hand = { 1.1, -0.45, -0.9 },
			blade = { 0.8, 0.05, 0.55 },
			feet = { R = { 0.75, -0.9, -10 }, L = { -0.65, 0.55, 30 } },
		},
		T2 = {
			hips = { yaw = -24, lean = 8, y = -0.6, z = 0 },
			chest = { yaw = -28, lean = 6 },
			hand = { 1.1, -0.4, -0.7 },
			blade = { 0.6, 0.45, 0.55 },
			feet = { R = { 0.75, 0.15, -25 }, L = { -0.62, -0.2, 12 } },
		},
		-- Coup 3 : la hache passe au-dessus de la tête, jamais dedans, et s'enfonce devant.
		w3 = {
			hips = { yaw = -4, lean = -12, y = -0.22, z = 0.22 },
			chest = { yaw = -6, lean = -16 },
			hand = { 0.4, 1.3, -0.65 },
			blade = { 0.05, 0.75, 0.6 },
			off = { grip = -0.55 },
			feet = { L = { -0.62, -0.5, 5, 0.5 }, R = { 0.8, 0.7, -35, 0 } },
			edge = { 0, -0.6, 0.75 },
		},
		w3h = {
			hips = { lean = -15, z = 0.28 },
			hand = { 0.4, 1.45, -0.45 },
			blade = { 0.05, 0.35, 0.93 },
			edge = { 0, -0.93, 0.35 },
		},
		m3 = {
			hips = { yaw = 0, lean = 4, y = -0.55, z = 0 },
			chest = { yaw = 0, lean = 6 },
			hand = { 0.35, 0.95, -1.2 },
			blade = { 0.02, 0.8, -0.6 },
			off = { grip = -0.55 },
			edge = { 0, 0.6, 0.8 },
		},
		s3 = {
			hips = { yaw = 0, lean = 24, y = -1.12, z = -0.3 },
			chest = { yaw = 0, lean = 34 },
			hand = { 0.2, -1.1, -1.4 },
			blade = { 0, -0.75, -0.66 },
			feet = { L = { -0.7, -1.3, 5, 0 }, R = { 0.8, 0.95, -40, 0 } },
			edge = { 0, 0.66, -0.75 },
		},
		f3 = { hips = { y = -1.2 }, chest = { lean = 38 }, hand = { 0.2, -1.2, -1.3 } },
	},
	combo = {
		Temps.lourd(0.52, 0.24, "guard", "w1", "c1", "s1", "f1", "T1"),
		Temps.lourd(0.56, 0.26, "T1", "w2", "c2", "s2", "f2", "T2"),
		Temps.trajets({
			{ t = 0, pose = "T2" },
			{ t = 0.22, pose = "w3", ease = { "Sine", "Out" } },
			{ t = 0.33, pose = "w3h", ease = { "Sine", "InOut" } },
			{ t = 0.385, pose = "m3", ease = { "Quad", "In" } },
			{ t = 0.42, pose = "s3", ease = { "Linear", "InOut" } },
			{ t = 0.47, pose = "f3", ease = { "Quad", "Out" } },
			{ t = 0.58, pose = "f3", ease = { "Linear", "InOut" }, tenir = true },
			{ t = 0.80, pose = "guard", ease = { "Sine", "InOut" } },
		}),
	},
}
