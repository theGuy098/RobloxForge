--!strict
-- Arbalètes : « Tir de suppression » (§16.9). La main gauche (`hand`) soutient l'arbalète,
-- la droite (`off`) tient la détente et recharge. Joue contre la crosse, buste de face.

local poses = {
	guard = {
		hips = { yaw = -6, lean = 6, roll = 0, x = 0, y = -0.42, z = 0 },
		chest = { yaw = -8, lean = 6, tilt = 0 },
		head = { yaw = 10, lean = 8 },
		space = "world",
		air = 0,
		hand = { -0.05, -0.1, -1.5 },
		blade = { 0, 0, -1 },
		edge = { 0, 1, 0 },
		off = { 0.3, 0.05, -0.6 },
		feet = { L = { -0.45, -0.65, 0, 0 }, R = { 0.55, 0.5, -25, 0 } },
	},
	aim = { chest = { lean = 8 }, hand = { -0.05, -0.08, -1.52 } },
	recoil = {
		hips = { z = 0.14 },
		chest = { lean = -3 },
		hand = { -0.05, 0.08, -1.36 },
		blade = { 0, 0.14, -1 },
		off = { 0.32, 0.2, -0.45 },
	},
	shift = { hips = { x = -0.18 } },
	low = {
		chest = { lean = 14 },
		head = { yaw = 0, lean = 18 },
		hand = { -0.05, -0.65, -1.25 },
		blade = { 0, -0.35, -0.94 },
		edge = { 0, 0.94, -0.35 },
		off = { 0.3, -0.45, -0.6 },
	},
	string = { off = { 0.05, -0.6, -0.95 } },
	pull = { off = { 0.3, -0.6, -0.4 }, chest = { lean = 10 } },
	trigger = { off = { 0.32, -0.4, -0.6 } },
	kneel = {
		hips = { y = -1.28, lean = 8 },
		chest = { lean = 6 },
		feet = { R = { 0.5, 0.9, -25, 0 }, L = { -0.4, -0.7, 0, 0 } },
		hand = { -0.05, -0.1, -1.45 },
		blade = { 0, 0, -1 },
		off = { 0.3, 0.05, -0.55 },
	},
	kneelRecoil = {
		hips = { z = 0.45, y = -1.2 },
		chest = { lean = -10 },
		hand = { -0.05, 0.2, -1.2 },
		blade = { 0, 0.25, -0.97 },
		off = { 0.32, 0.3, -0.35 },
	},
	-- Vocabulaire des briques.
	aimUp = {
		chest = { lean = -18 },
		hips = { lean = -8 },
		head = { yaw = 8, lean = -20 },
		hand = { -0.05, 0.85, -1.15 },
		blade = { 0, 0.72, -0.69 },
		edge = { 0, 0.69, 0.72 },
		off = { 0.3, 0.3, -0.55 },
	},
	releaseUp = {
		hips = { lean = -10 },
		hand = { -0.05, 0.95, -1.05 },
		blade = { 0, 0.8, -0.6 },
		edge = { 0, 0.6, 0.8 },
		off = { 0.3, 0.4, -0.45 },
	},
	crouch = {
		hips = { y = -0.95, lean = 16 },
		chest = { lean = 14 },
		hand = { -0.05, -0.5, -1.4 },
		blade = { 0, 0, -1 },
		off = { 0.3, -0.4, -0.6 },
	},
	hip = {
		chest = { lean = 6 },
		head = "target",
		hand = { 0.1, -0.8, -1.3 },
		blade = { 0, 0, -1 },
		off = { 0.45, -0.75, -0.4 },
	},
	flip = {
		air = 1.6,
		hips = { y = -0.2, lean = -22 },
		chest = { lean = -8 },
		feet = { L = { -0.4, -0.2, 0, 0.9 }, R = { 0.45, 0.35, -15, 0.6 } },
	},
	side = {
		space = "body",
		head = "follow",
		hips = { lean = 8, y = -0.55 },
		chest = { yaw = -8, lean = 6 },
		hand = { 0.05, -0.55, -1.4 },
		blade = { 0, 0, -1 },
		off = { 0.4, -0.45, -0.5 },
		feet = { L = { -0.5, -0.45, 0, 0 }, R = { 0.55, 0.45, -30, 0 } },
	},
	block = {
		hips = { y = -0.65, lean = 12 },
		hand = { -0.2, -0.3, -1.2 },
		off = { 0.3, -0.3, -0.6 },
	},
}

local function shot(duration: number, release: number, shift: boolean?): { any }
	return {
		{ t = 0, pose = "guard" },
		{
			t = release * 0.6,
			pose = "aim",
			ease = { "Sine", "Out" },
			hips = { x = if shift then -0.18 else 0 },
		},
		{ t = release, pose = "aim", ease = { "Linear", "InOut" } },
		{ t = release + 0.05, pose = "recoil", ease = { "Quad", "Out" } },
		{ t = duration, pose = "guard", ease = { "Sine", "InOut" }, hips = { x = 0, z = 0 } },
	}
end

return {
	id = "arbaletes",
	prefix = "ARB",
	family = "crossbow",
	weaponSide = "Left",
	weaponLength = 2.2,
	poses = poses,
	combo = {
		{ duration = 0.34, hits = { 0.10 }, advance = 0, keys = shot(0.34, 0.10) },
		{ duration = 0.34, hits = { 0.10 }, advance = 0, keys = shot(0.34, 0.10, true) },
		{
			duration = 0.50,
			hits = { 0.10 },
			advance = 0,
			reload = { 0.15, 0.45 },
			keys = {
				{ t = 0, pose = "guard" },
				{ t = 0.10, pose = "aim", ease = { "Sine", "Out" } },
				{ t = 0.14, pose = "recoil", ease = { "Quad", "Out" } },
				{ t = 0.20, pose = "low", ease = { "Sine", "InOut" }, hips = { z = 0 } },
				{ t = 0.27, pose = "string", ease = { "Quad", "Out" } },
				{ t = 0.38, pose = "pull", ease = { "Quad", "InOut" } },
				{ t = 0.45, pose = "trigger", ease = { "Sine", "InOut" } },
				{ t = 0.50, pose = "guard", ease = { "Sine", "InOut" } },
			},
		},
		{
			duration = 0.75,
			hits = { 0.45 },
			advance = -2.5,
			finisher = true,
			keys = {
				{ t = 0, pose = "guard" },
				{ t = 0.22, pose = "kneel", ease = { "Quad", "Out" } },
				{ t = 0.45, pose = "kneel", ease = { "Linear", "InOut" } },
				{ t = 0.52, pose = "kneelRecoil", ease = { "Quad", "Out" } },
				{ t = 0.62, pose = "kneel", ease = { "Sine", "InOut" }, hips = { z = 0.35 } },
				{ t = 0.75, pose = "guard", ease = { "Sine", "InOut" }, hips = { z = 0 } },
			},
		},
	},
	skills = {
		{
			id = "bond",
			name = "Bond arrière",
			steps = { { brick = "backflip_shot", params = { distance = 12, count = 3 } } },
		},
		{
			id = "salve",
			name = "Salve en éventail",
			steps = { { brick = "fan_shot", params = { count = 5, angle = 40 } } },
		},
	} :: { any },
}
