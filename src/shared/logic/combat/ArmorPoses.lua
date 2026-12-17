--!strict
-- Postures des compétences d'armure : indépendantes de l'arme (elles marchent aussi à mains nues).
-- Ne touchent que le haut du corps ; les jambes suivent la marche. Angles en degrés (X, Y, Z), ordre YXZ :
-- X positif lève un bras vers l'avant, Z écarte vers le côté, coude X positif = bras plié.

local AnimDef = require("./AnimDef")

local ArmorPoses = {}

type Joints = { [string]: { number } }

local function key(t: number, joints: Joints, style: string?, direction: string?): AnimDef.KeyPose
	local built: { [string]: AnimDef.JointPose } = {}
	for name, rot in joints do
		built[name] =
			{ rot = rot, ease = (style or "Sine") :: any, dir = (direction or "Out") :: any }
	end
	return { t = t, joints = built }
end

local REST: Joints = {
	Waist = { 0, 0, 0 },
	Neck = { 0, 0, 0 },
	RightShoulder = { 0, 0, 8 },
	LeftShoulder = { 0, 0, -8 },
	RightElbow = { 0, 0, 0 },
	LeftElbow = { 0, 0, 0 },
}

-- Chaque posture : suite de (part de la préparation, articulations). Les autres sont au repos.
local SHAPES: { [string]: { { number | Joints } } } = {
	cast = {
		{
			0.6,
			{
				RightShoulder = { 105, 0, 22 },
				LeftShoulder = { 105, 0, -22 },
				RightElbow = { 40, 0, 0 },
				LeftElbow = { 40, 0, 0 },
				Waist = { -6, 0, 0 },
				Neck = { -8, 0, 0 },
			},
		},
		{
			1,
			{
				RightShoulder = { 128, 0, 30 },
				LeftShoulder = { 128, 0, -30 },
				RightElbow = { 15, 0, 0 },
				LeftElbow = { 15, 0, 0 },
				Waist = { -10, 0, 0 },
				Neck = { -12, 0, 0 },
			},
		},
	},
	raise = {
		{
			1,
			{
				RightShoulder = { 170, 0, 14 },
				LeftShoulder = { 170, 0, -14 },
				RightElbow = { 6, 0, 0 },
				LeftElbow = { 6, 0, 0 },
				Waist = { -14, 0, 0 },
				Neck = { -14, 0, 0 },
			},
		},
	},
	slam = {
		{
			0.7,
			{
				RightShoulder = { 172, 0, 12 },
				LeftShoulder = { 172, 0, -12 },
				Waist = { -18, 0, 0 },
				Neck = { -10, 0, 0 },
			},
		},
		{
			1,
			{
				RightShoulder = { 30, 0, 10 },
				LeftShoulder = { 30, 0, -10 },
				RightElbow = { 10, 0, 0 },
				LeftElbow = { 10, 0, 0 },
				Waist = { 32, 0, 0 },
				Neck = { 12, 0, 0 },
			},
		},
	},
	guard = {
		{
			1,
			{
				RightShoulder = { 62, 0, -38 },
				LeftShoulder = { 62, 0, 38 },
				RightElbow = { 105, 0, 0 },
				LeftElbow = { 105, 0, 0 },
				Waist = { 8, 0, 0 },
				Neck = { 6, 0, 0 },
			},
		},
	},
	thrust = {
		{
			0.7,
			{
				RightShoulder = { 40, -25, 12 },
				LeftShoulder = { 70, 0, -30 },
				RightElbow = { 120, 0, 0 },
				LeftElbow = { 40, 0, 0 },
				Waist = { 0, 22, 0 },
			},
		},
		{
			1,
			{
				RightShoulder = { 92, 12, 4 },
				LeftShoulder = { 20, 0, -28 },
				RightElbow = { 4, 0, 0 },
				LeftElbow = { 20, 0, 0 },
				Waist = { 8, -18, 0 },
			},
		},
	},
}

ArmorPoses.names = { "cast", "raise", "slam", "guard", "thrust" }

-- Animation tenue jusqu'à `windup` puis relâchée en `release` secondes ; nil si la posture est inconnue.
function ArmorPoses.build(pose: string, windup: number, release: number): AnimDef.AnimDef?
	local shape = SHAPES[pose]
	if shape == nil then
		return nil
	end
	windup = math.max(0.15, windup)
	local keys: { AnimDef.KeyPose } = { key(0, REST, "Sine", "Out") }
	for _, step in shape do
		keys[#keys + 1] = key(windup * (step[1] :: number), step[2] :: Joints, "Sine", "Out")
	end
	-- Maintien puis retour au repos.
	local last = keys[#keys]
	local held: { [string]: AnimDef.JointPose } = {}
	for name, joint in last.joints do
		held[name] = { rot = joint.rot, ease = "Sine", dir = "InOut" }
	end
	keys[#keys + 1] = { t = windup + release * 0.3, joints = held }
	keys[#keys + 1] = key(windup + release, REST, "Sine", "InOut")
	return {
		id = "armor_" .. pose,
		duration = windup + release,
		looped = false,
		priority = "Action",
		keyposes = keys,
		markers = {},
	}
end

return ArmorPoses
