--!strict
-- Animations communes à toutes les catégories (§5.1) : attente, marche, course, dégainer,
-- rengainer, garde, roulade, esquives et réactions aux coups. Toutes partent de la garde de la
-- catégorie et ne surchargent que ce qui bouge.

export type Spec = {
	duration: number,
	looped: boolean?,
	priority: string?,
	upperOnly: boolean?, -- ne garde que le haut du corps (les jambes suivent la locomotion)
	keys: { any },
}

local function add(v: { number }, x: number, y: number, z: number): { number }
	return { v[1] + x, v[2] + y, v[3] + z }
end

local function key(t: number, extra: { [string]: any }?, style: string?, direction: string?): any
	local k: { [string]: any } =
		{ t = t, pose = "guard", ease = { style or "Sine", direction or "InOut" } }
	if extra then
		for name, value in extra do
			k[name] = value
		end
	end
	return k
end

local TUCK = {
	RightHip = { 105, 0, 6 },
	LeftHip = { 105, 0, -6 },
	RightKnee = { -125, 0, 0 },
	LeftKnee = { -125, 0, 0 },
	RightAnkle = { 20, 0, 0 },
	LeftAnkle = { 20, 0, 0 },
}

return function(moveset: any): { [string]: Spec }
	local guard = moveset.poses.guard
	local side = if moveset.weaponSide == "Left" then -1 else 1
	local hand = guard.hand
	local chestYaw = guard.chest.yaw or 0
	local chestLean = guard.chest.lean or 0
	local hipsY = guard.hips.y or 0
	local hipsYaw = guard.hips.yaw or 0

	-- Roulade : l'arme part sur le côté, dans l'axe de la rotation. Elle reste à hauteur de main
	-- au lieu de balayer le corps et le sol quand le buste passe tête en bas.
	local weapon = if side > 0 then "Right" else "Left"
	local function rolled(extra: { [string]: any }): { [string]: any }
		extra.hand = { 1.55 * side, -0.55, -0.35 }
		extra.blade = { side, 0.12, -0.1 }
		extra.edge = { 0, 1, 0 }
		extra.off = "rest"
		-- Bras tendu sur le côté et arme dans l'axe, figés par rapport au buste pendant la boule.
		local raw = if extra.raw then table.clone(extra.raw) else {}
		raw[weapon .. "Shoulder"] = { 0, 0, 88 * side }
		raw[weapon .. "Elbow"] = { 8, 0, 0 }
		raw[weapon .. "Wrist"] = { -90, 0, 0 }
		extra.raw = raw
		-- Buste de face (les arcs sont de profil) : l'arme reste dans l'axe de rotation.
		extra.chest = table.clone(extra.chest or {})
		extra.chest.yaw = 0
		extra.chest.tilt = 0
		extra.hips = table.clone(extra.hips or {})
		extra.hips.yaw = 0
		extra.hips.roll = 0
		return extra
	end

	local specs: { [string]: Spec } = {
		idle = {
			duration = 2.4,
			looped = true,
			priority = "Idle",
			keys = {
				key(0),
				key(1.2, {
					chest = { lean = chestLean + 2.5 },
					hips = { y = hipsY - 0.035 },
					hand = add(hand, 0, -0.04, 0),
				}),
				key(2.4),
			},
		},
		walk = {
			duration = 0.9,
			looped = true,
			priority = "Movement",
			upperOnly = true,
			keys = {
				key(0, { chest = { yaw = chestYaw + 4 } }),
				key(0.225, {
					chest = { yaw = chestYaw, lean = chestLean + 2 },
					hand = add(hand, 0, -0.07, 0),
				}, "Sine", "Out"),
				key(0.45, { chest = { yaw = chestYaw - 4, lean = chestLean } }),
				key(0.675, {
					chest = { yaw = chestYaw, lean = chestLean + 2 },
					hand = add(hand, 0, -0.07, 0),
				}, "Sine", "Out"),
				key(0.9, { chest = { yaw = chestYaw + 4, lean = chestLean } }),
			},
		},
		run = {
			duration = 0.6,
			looped = true,
			priority = "Movement",
			upperOnly = true,
			keys = {
				key(0, {
					chest = { yaw = chestYaw * 0.5 + 10, lean = chestLean + 12 },
					hand = add(hand, 0, 0.05, 0.35),
				}),
				key(0.15, {
					chest = { yaw = chestYaw * 0.5, lean = chestLean + 15 },
					hand = add(hand, 0, -0.1, 0.45),
				}, "Sine", "Out"),
				key(0.3, {
					chest = { yaw = chestYaw * 0.5 - 10, lean = chestLean + 12 },
					hand = add(hand, 0, 0.05, 0.55),
				}),
				key(0.45, {
					chest = { yaw = chestYaw * 0.5, lean = chestLean + 15 },
					hand = add(hand, 0, -0.1, 0.45),
				}, "Sine", "Out"),
				key(0.6, {
					chest = { yaw = chestYaw * 0.5 + 10, lean = chestLean + 12 },
					hand = add(hand, 0, 0.05, 0.35),
				}),
			},
		},
		draw = {
			duration = 0.35,
			keys = {
				key(0, {
					hand = if side > 0 then { 1.0, -0.7, 0.45 } else { -0.7, 0.35, 0.55 },
					chest = { yaw = chestYaw - 22 * side },
				}),
				key(0.2, {
					hand = add(hand, 0.2 * side, 0.45, 0.3),
					chest = { yaw = chestYaw - 8 * side },
				}, "Sine", "In"),
				key(0.35, nil, "Back", "Out"),
			},
		},
		sheath = {
			duration = 0.4,
			keys = {
				key(0),
				key(0.18, {
					hand = add(hand, 0.2 * side, 0.45, 0.3),
					chest = { yaw = chestYaw - 8 * side },
				}, "Sine", "Out"),
				key(0.4, {
					hand = if side > 0 then { 1.0, -0.7, 0.45 } else { -0.7, 0.35, 0.55 },
					chest = { yaw = chestYaw - 22 * side },
				}),
			},
		},
		block = {
			duration = 1.0,
			looped = true,
			keys = {
				{ t = 0, pose = "block", ease = { "Sine", "InOut" } },
				{
					t = 0.5,
					pose = "block",
					ease = { "Sine", "InOut" },
					hips = { y = (moveset.poses.block.hips.y or -0.55) - 0.05 },
				},
				{ t = 1.0, pose = "block", ease = { "Sine", "InOut" } },
			},
		},
		roll = {
			duration = 0.45,
			keys = {
				key(0),
				key(
					0.08,
					rolled({
						hips = { lean = 35, y = -0.9 },
						chest = { lean = 45 },
					}),
					"Sine",
					"Out"
				),
				key(
					0.17,
					rolled({
						hips = { lean = 130, y = 0.4 },
						chest = { lean = 60 },
						head = { lean = 30 },
						raw = TUCK,
					}),
					"Linear"
				),
				key(
					0.25,
					rolled({
						hips = { lean = 235, y = -0.55 },
						chest = { lean = 60 },
						head = { lean = 30 },
						raw = TUCK,
					}),
					"Linear"
				),
				key(
					0.33,
					rolled({
						hips = { lean = 325, y = -1.45 },
						chest = { lean = 40 },
						head = { lean = 10 },
						raw = TUCK,
					}),
					"Linear"
				),
				key(0.45, {
					hips = { lean = 360 + (guard.hips.lean or 0), y = hipsY },
					chest = { lean = chestLean },
					head = guard.head,
				}, "Sine", "Out"),
			},
		},
		dodge_front = {
			duration = 0.35,
			keys = {
				key(0),
				key(0.08, {
					hips = { lean = 30, y = -1.0 },
					chest = { lean = chestLean + 16 },
					feet = { L = { -0.5, -1.15, 0, 0 }, R = { 0.55, 0.9, -15, 0.15 } },
				}, "Quad", "Out"),
				key(0.22, {
					hips = { lean = 26, y = -0.95 },
					chest = { lean = chestLean + 12 },
					feet = { L = { -0.5, -1.0, 0, 0 }, R = { 0.55, 0.6, -20, 0 } },
				}, "Linear"),
				key(0.35),
			},
		},
		dodge_back = {
			duration = 0.35,
			keys = {
				key(0),
				key(0.1, {
					air = 0.55,
					hips = { lean = -12, y = -0.55 },
					chest = { lean = chestLean - 10 },
					feet = { L = { -0.5, -0.2, 0, 0.35 }, R = { 0.6, 0.5, -20, 0.2 } },
				}, "Quad", "Out"),
				key(0.24, {
					air = 0,
					hips = { lean = 16, y = -1.05 },
					chest = { lean = chestLean + 8 },
					feet = { L = { -0.6, -0.5, 0, 0 }, R = { 0.7, 0.85, -30, 0 } },
				}, "Quad", "In"),
				key(0.35),
			},
		},
		dodge_right = {
			duration = 0.35,
			keys = {
				key(0),
				key(0.09, {
					hips = { roll = -18, x = 0.25, y = -0.85 },
					chest = { tilt = 6 },
					feet = { L = { -0.35, -0.2, 0, 0.25 }, R = { 1.15, 0.2, -35, 0 } },
				}, "Quad", "Out"),
				key(0.22, {
					hips = { roll = -10, x = 0.15, y = -0.9 },
					feet = { L = { -0.25, -0.2, 0, 0 }, R = { 1.05, 0.25, -30, 0 } },
				}, "Linear"),
				key(0.35),
			},
		},
		dodge_left = {
			duration = 0.35,
			keys = {
				key(0),
				key(0.09, {
					hips = { roll = 18, x = -0.25, y = -0.85 },
					chest = { tilt = -6 },
					feet = { L = { -1.15, -0.2, 20, 0 }, R = { 0.35, 0.3, -20, 0.25 } },
				}, "Quad", "Out"),
				key(0.22, {
					hips = { roll = 10, x = -0.15, y = -0.9 },
					feet = { L = { -1.05, -0.25, 18, 0 }, R = { 0.3, 0.3, -20, 0 } },
				}, "Linear"),
				key(0.35),
			},
		},
		hit_light = {
			duration = 0.28,
			keys = {
				key(0),
				key(0.06, {
					chest = { lean = chestLean - 14, yaw = chestYaw + 12 },
					hips = { lean = (guard.hips.lean or 0) - 4 },
					head = { lean = -10, yaw = 8 },
					hand = add(hand, 0.1 * side, 0.05, 0.15),
				}, "Quad", "Out"),
				key(0.28),
			},
		},
		hit_heavy = {
			duration = 0.5,
			keys = {
				key(0),
				key(0.1, {
					chest = { lean = chestLean - 26, yaw = chestYaw - 18 },
					hips = { lean = -12, z = 0.35, y = hipsY - 0.3, yaw = hipsYaw - 10 },
					head = { lean = -18, yaw = -10 },
					hand = add(hand, 0.2 * side, -0.1, 0.35),
					feet = { R = { 0.8, 1.05, -35, 0 } },
				}, "Quad", "Out"),
				key(0.24, {
					chest = { lean = chestLean - 18 },
					hips = { lean = -4, z = 0.25, y = hipsY - 0.45 },
					head = { lean = 6 },
					feet = { R = { 0.8, 1.05, -35, 0 } },
				}, "Sine", "InOut"),
				key(0.5),
			},
		},
		knockback = {
			duration = 0.9,
			keys = {
				key(0),
				key(0.14, {
					air = 0.9,
					blade = { 0.75 * side, 0.45, -0.5 },
					hips = { lean = -38, z = 0.3, y = -0.4 },
					chest = { lean = -24 },
					head = { lean = -20 },
					hand = add(hand, 0.45 * side, 0.3, 0.6),
					feet = { L = { -0.55, -1.0, 0, 0.8 }, R = { 0.6, -0.5, -20, 0.5 } },
				}, "Quad", "Out"),
				key(0.32, {
					air = 0,
					hips = { lean = -30, z = 0.25, y = -1.55 },
					blade = { 0.8 * side, 0.3, -0.5 },
					chest = { lean = -4 },
					head = { lean = 10 },
					hand = add(hand, 0.3 * side, -0.2, 0.4),
					feet = { L = { -0.6, -0.9, 0, 0 }, R = { 0.7, -0.6, -20, 0 } },
				}, "Quad", "In"),
				key(0.46, {
					hips = { lean = -4, y = -1.45, z = 0.12 },
					chest = { lean = chestLean + 6 },
					feet = { L = { -0.58, -0.86, 0, 0 }, R = { 0.66, 0.15, -22, 0.55 } },
				}, "Sine", "InOut"),
				key(0.6, {
					hips = { lean = 18, y = -1.45, z = 0 },
					chest = { lean = chestLean + 16 },
					head = { lean = 14 },
					feet = { L = { -0.55, -0.8, 0, 0 }, R = { 0.6, 0.85, -25, 0 } },
				}, "Sine", "Out"),
				key(0.9),
			},
		},
	}
	return specs
end
