--!strict
-- Arcs : « Décoche continue » (§16.8). L'arc est tenu main gauche (`hand`), la main droite
-- (`off`) prend la flèche, encoche, bande jusqu'à la joue puis relâche. Buste de profil.

local poses = {
	guard = {
		hips = { yaw = -15, lean = 4, roll = 0, x = 0, y = -0.36, z = 0 },
		chest = { yaw = -55, lean = 4, tilt = 0 },
		head = "target",
		space = "world",
		air = 0,
		hand = { -0.35, -0.55, -1.6 },
		blade = { 0, 0, -1 },
		edge = { 0, 1, 0 },
		off = { 0.25, -0.55, -0.55 },
		feet = { L = { -0.35, -0.75, -10, 0 }, R = { 0.5, 0.65, -60, 0 } },
	},
	quiver = { hand = { -0.3, 0.05, -1.55 }, off = { 0.55, 0.85, 0.75 } },
	nock = { hand = { -0.25, 0.2, -1.45 }, blade = { 0, 0, -1 }, off = { -0.1, 0.2, -1.0 } },
	draw = { chest = { yaw = -62 }, hand = { -0.15, 0.45, -2.25 }, off = { 0.12, 0.55, -0.1 } },
	release = { hand = { -0.15, 0.45, -2.3 }, blade = { 0, -0.05, -1 }, off = { 0.45, 0.65, 0.45 } },
	follow = { hand = { -0.2, 0.3, -2.1 }, blade = { 0, -0.15, -1 }, off = { 0.65, 0.55, 0.65 } },
	ready = {
		chest = { yaw = -55 },
		hand = { -0.25, 0.15, -1.8 },
		blade = { 0, 0, -1 },
		off = { 0.45, 0.2, 0.2 },
	},
	-- Pas latéral pendant le tir 3.
	step = { hips = { x = 0.35 }, feet = { L = { -0.05, -0.75, -10 }, R = { 0.85, 0.65, -60 } } },
	-- Tir chargé, genou fléchi.
	kneel = {
		hips = { y = -1.2, lean = 6 },
		feet = { R = { 0.45, 0.95, -50, 0 }, L = { -0.35, -0.75, -10, 0 } },
	},
	full = {
		chest = { yaw = -66, lean = 6 },
		hand = { -0.1, 0.5, -2.3 },
		off = { 0.2, 0.55, 0.05 },
	},
	recoil = {
		hips = { z = 0.35, y = -1.0 },
		hand = { -0.15, 0.6, -2.15 },
		blade = { 0, 0.1, -1 },
		off = { 0.65, 0.7, 0.55 },
	},
	-- Vocabulaire des briques.
	aimUp = {
		chest = { yaw = -55, lean = -18 },
		hips = { lean = -8 },
		hand = { -0.15, 1.45, -1.35 },
		blade = { 0, 0.7, -0.71 },
		edge = { 0, 0.71, 0.7 },
		off = { 0.15, 0.85, -0.05 },
	},
	releaseUp = {
		chest = { yaw = -55, lean = -20 },
		hand = { -0.15, 1.5, -1.35 },
		blade = { 0, 0.68, -0.73 },
		edge = { 0, 0.73, 0.68 },
		off = { 0.55, 0.95, 0.45 },
	},
	crouch = {
		hips = { y = -0.95, lean = 14 },
		chest = { yaw = -50, lean = 14 },
		hand = { -0.3, -0.45, -1.55 },
		off = { 0.1, -0.4, -0.9 },
	},
	flip = {
		air = 1.6,
		hips = { y = -0.2, lean = -22 },
		chest = { yaw = -55, lean = -10 },
		feet = { L = { -0.35, -0.25, -10, 0.9 }, R = { 0.45, 0.35, -40, 0.6 } },
	},
	side = {
		space = "body",
		head = "follow",
		hips = { lean = 8, y = -0.55 },
		chest = { yaw = -55, lean = 6 },
		hand = { -0.15, 0.3, -2.2 },
		blade = { 0, 0, -1 },
		off = { 0.2, 0.45, -0.15 },
		feet = { L = { -0.45, -0.45, -20, 0 }, R = { 0.5, 0.45, -60, 0 } },
	},
	block = {
		hips = { y = -0.6, lean = 10 },
		hand = { -0.2, -0.35, -1.3 },
		off = { 0.2, -0.45, -0.8 },
	},
}

-- Un tir complet : carquois, encoche, bandé, lâcher.
local function shot(
	duration: number,
	release: number,
	from: string,
	rest: string,
	stepping: boolean?
): { any }
	local keys = {
		{ t = 0, pose = from },
		{ t = release * 0.19, pose = "quiver", ease = { "Quad", "Out" } },
		{ t = release * 0.42, pose = "nock", ease = { "Sine", "InOut" } },
		{ t = release * 0.82, pose = "draw", ease = { "Quad", "Out" } },
		{ t = release, pose = "release", ease = { "Quad", "In" } },
		{ t = release + (duration - release) * 0.45, pose = "follow", ease = { "Quad", "Out" } },
		{ t = duration, pose = rest, ease = { "Sine", "InOut" } },
	}
	if stepping then
		keys[3] = {
			t = release * 0.42,
			pose = "nock",
			ease = { "Sine", "InOut" },
			hips = { x = 0.35 },
			feet = { L = { -0.05, -0.75, -10 }, R = { 0.85, 0.65, -60 } },
		}
	end
	return keys
end

return {
	id = "arcs",
	prefix = "ARC",
	family = "bow",
	weaponSide = "Left",
	weaponLength = 2.4,
	poses = poses,
	combo = {
		{
			duration = 0.40,
			hits = { 0.26 },
			advance = 0,
			keys = shot(0.40, 0.26, "guard", "ready"),
		},
		{
			duration = 0.36,
			hits = { 0.23 },
			advance = 0,
			keys = shot(0.36, 0.23, "ready", "ready"),
		},
		{
			duration = 0.36,
			hits = { 0.23 },
			advance = 0,
			keys = shot(0.36, 0.23, "ready", "ready", true),
		},
		{
			duration = 0.70,
			hits = { 0.52 },
			advance = -1.5,
			finisher = true,
			charge = { 0.30, 0.52 },
			keys = {
				{ t = 0, pose = "ready" },
				{ t = 0.08, pose = "quiver", ease = { "Quad", "Out" }, hips = { x = 0 } },
				{ t = 0.17, pose = "nock", ease = { "Sine", "InOut" } },
				{
					t = 0.30,
					pose = "kneel",
					ease = { "Quad", "Out" },
					hand = { -0.12, 0.48, -2.28 },
					off = { 0.14, 0.55, -0.05 },
					chest = { yaw = -62 },
				},
				{ t = 0.50, pose = "full", ease = { "Sine", "InOut" } },
				{ t = 0.52, pose = "release", ease = { "Quad", "In" } },
				{ t = 0.60, pose = "recoil", ease = { "Quad", "Out" } },
				{ t = 0.70, pose = "guard", ease = { "Sine", "InOut" } },
			},
		},
	},
	skills = {
		{
			id = "pluie",
			name = "Pluie de flèches",
			steps = { { brick = "rain", params = { radius = 9, count = 14 } } },
		},
		{
			id = "perforante",
			name = "Flèche perforante",
			steps = { { brick = "charged_shot", params = { charge = 0.35, range = 55 } } },
		},
	} :: { any },
}
