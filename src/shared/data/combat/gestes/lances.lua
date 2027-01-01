--!strict
-- Lances, gestes refaits : estoc bas, estoc haut porté de l'épaule, fauchage, puis grande fente.
-- La main gauche reste devant la droite sur la hampe : elle ne saute plus d'un bout à l'autre.

local Temps = require("./Temps")

return {
	poses = {
		w1 = {
			hips = { yaw = -36, lean = -2, y = -0.5, z = 0.28 },
			chest = { yaw = -20, lean = 0 },
			hand = { 1.0, -0.95, 0.4 },
			blade = { -0.1, 0.06, -1 },
			off = { grip = 1.2 },
			feet = { L = { -0.52, -0.65, 0, 0.45 }, R = { 0.72, 0.72, -48, 0 } },
		},
		s1 = {
			hips = { yaw = -4, lean = 20, y = -0.95, z = -0.35 },
			chest = { yaw = 2, lean = 16 },
			hand = { 0.5, -0.65, -1.15 },
			blade = { -0.05, 0.06, -1 },
			off = { grip = 0.4 },
			feet = { L = { -0.55, -1.6, 0, 0 }, R = { 0.72, 1.05, -50, 0 } },
		},
		f1 = {
			hand = { 0.48, -0.6, -1.25 },
			off = { grip = 0.3 },
			feet = { L = { -0.55, -1.45, 0 } },
		},
		T1 = {
			hips = { yaw = -26, lean = 8, y = -0.55, z = 0 },
			chest = { yaw = -16, lean = 6 },
			hand = { 0.9, -0.9, -0.15 },
			blade = { -0.15, 0.1, -1 },
			off = { grip = 1.0 },
			feet = { L = { -0.55, -1.0, 0 }, R = { 0.7, 0.72, -40 } },
		},
		-- Coup 2 : la lance monte à l'épaule et pique vers le bas.
		w2 = {
			hips = { yaw = -36, lean = -6, y = -0.3, z = 0.22 },
			chest = { yaw = -36, lean = -8 },
			hand = { 1.15, 0.45, 0.2 },
			blade = { -0.12, -0.12, -1 },
			off = { grip = 1.0 },
			feet = { L = { -0.5, -0.75, 0, 0.4 }, R = { 0.7, 0.72, -45, 0 } },
		},
		s2 = {
			hips = { yaw = -6, lean = 16, y = -0.65, z = -0.3 },
			chest = { yaw = -2, lean = 14 },
			hand = { 0.6, 0.1, -1.1 },
			blade = { -0.05, -0.28, -1 },
			off = { grip = 0.45 },
			feet = { L = { -0.52, -1.4, 0, 0 }, R = { 0.7, 0.95, -48, 0 } },
		},
		f2 = {
			hand = { 0.56, 0, -1.22 },
			blade = { -0.03, -0.32, -1 },
			feet = { L = { -0.52, -1.3, 0 } },
		},
		T2 = {
			hips = { yaw = -30, lean = 8, y = -0.6, z = 0 },
			chest = { yaw = -20, lean = 10 },
			hand = { 0.65, -0.95, -0.55 },
			blade = { 0.55, -0.1, -0.8 },
			off = { grip = 0.45 },
			feet = { L = { -0.55, -0.95, 0 }, R = { 0.7, 0.7, -40 } },
		},
		w3 = {
			hips = { yaw = -44, lean = 8, y = -0.92, z = 0.12 },
			chest = { yaw = -34, lean = 14 },
			hand = { 0.75, -1.05, -0.55 },
			blade = { 0.93, -0.2, -0.3 },
			off = { grip = 0.35 },
			feet = { L = { -0.6, -0.6, 0, 0.35 }, R = { 0.82, 0.6, -45, 0 } },
		},
		s3 = {
			hips = { yaw = 0, lean = 18, y = -1.08, z = -0.2 },
			chest = { yaw = 4, lean = 20 },
			hand = { 0.45, -1.1, -1.0 },
			blade = { 0.3, -0.25, -0.92 },
			off = { grip = 0.45 },
			feet = { L = { -0.7, -1.15, 5, 0 }, R = { 0.88, 0.7, -40, 0 } },
		},
		f3 = {
			hips = { yaw = 34, lean = 12, y = -1.0 },
			chest = { yaw = 34, lean = 14 },
			hand = { -0.1, -0.95, -1.0 },
			blade = { -0.94, -0.12, -0.3 },
			off = { grip = 0.5 },
			feet = { L = { -0.7, -1.05, 5 } },
		},
		T3 = {
			hips = { yaw = -12, lean = 8, y = -0.65, z = 0 },
			chest = { yaw = -8, lean = 8 },
			hand = { 0.7, -1.0, -0.3 },
			blade = { -0.35, 0.02, -0.93 },
			off = { grip = 0.9 },
			feet = { L = { -0.55, -0.95, 0 }, R = { 0.7, 0.7, -40 } },
		},
		w4 = {
			hips = { yaw = -38, lean = 6, y = -0.9, z = 0.3 },
			chest = { yaw = -22, lean = 2 },
			hand = { 1.05, -0.8, 0.5 },
			blade = { -0.1, 0.08, -1 },
			off = { grip = 1.25 },
			feet = { L = { -0.5, -0.65, 0, 0.15 }, R = { 0.72, 0.75, -50, 0 } },
		},
		m4 = {
			air = 0.12,
			hips = { yaw = -34, lean = 18, y = -0.8, z = 0 },
			feet = { L = { -0.48, -1.15, 0, 0.6 }, R = { 0.6, 0.85, -35, 0.1 } },
		},
		s4 = {
			air = 0,
			hips = { yaw = -2, lean = 26, y = -1.15, z = -0.4 },
			chest = { yaw = 8, lean = 18 },
			hand = { 0.45, -0.45, -1.3 },
			blade = { 0, 0.05, -1 },
			off = { grip = 0.2 },
			feet = { L = { -0.55, -1.7, 0, 0.2 }, R = { 0.7, 1.15, -55, 0 } },
		},
		h4 = { hand = { 0.42, -0.42, -1.4 }, feet = { L = { -0.55, -1.7, 0, 0 } } },
	},
	combo = {
		Temps.vif(0.40, 0.16, "guard", "w1", "s1", "f1", "T1"),
		Temps.vif(0.38, 0.14, "T1", "w2", "s2", "f2", "T2"),
		Temps.vif(0.44, 0.20, "T2", "w3", "s3", "f3", "T3"),
		Temps.trajets({
			{ t = 0, pose = "T3" },
			{ t = 0.15, pose = "w4", ease = { "Sine", "Out" } },
			{ t = 0.23, pose = "m4", ease = { "Sine", "InOut" } },
			{ t = 0.30, pose = "s4", ease = { "Quad", "In" } },
			{ t = 0.35, pose = "h4", ease = { "Quad", "Out" } },
			{ t = 0.45, pose = "h4", ease = { "Linear", "InOut" }, tenir = true },
			{ t = 0.60, pose = "guard", ease = { "Sine", "InOut" } },
		}),
	},
}
