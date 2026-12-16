--!strict
-- Rig R15 à articulations AnimationConstraint, relevé en jeu le 2026-12-13 (Attachment0 / Attachment1
-- de chaque joint, sans rotation). Sert à la cinématique directe et à la résolution inverse.
-- Origine du personnage : HumanoidRootPart.

export type Joint = { part: string, parent: string, a0: { number }, a1: { number } }

local joints: { [string]: Joint } = {
	Root = {
		parent = "HumanoidRootPart",
		part = "LowerTorso",
		a0 = { 0, -1.05, 0 },
		a1 = { 0, -0.367, -0.02 },
	},
	Waist = {
		parent = "LowerTorso",
		part = "UpperTorso",
		a0 = { 0, 0.08, -0.02 },
		a1 = { 0, -0.81, 0.019 },
	},
	Neck = {
		parent = "UpperTorso",
		part = "Head",
		a0 = { 0, 1.183, 0.019 },
		a1 = { 0, -0.444, 0.005 },
	},
	RightShoulder = {
		parent = "UpperTorso",
		part = "RightUpperArm",
		a0 = { 0.765, 0.752, 0.019 },
		a1 = { -0.21, 0.425, -0.072 },
	},
	RightElbow = {
		parent = "RightUpperArm",
		part = "RightLowerArm",
		a0 = { 0.096, -0.3, -0.072 },
		a1 = { -0.126, 0.371, 0.001 },
	},
	RightWrist = {
		parent = "RightLowerArm",
		part = "RightHand",
		a0 = { 0.062, -0.566, -0.198 },
		a1 = { -0.038, 0.279, 0.129 },
	},
	LeftShoulder = {
		parent = "UpperTorso",
		part = "LeftUpperArm",
		a0 = { -0.765, 0.752, 0.019 },
		a1 = { 0.21, 0.425, -0.072 },
	},
	LeftElbow = {
		parent = "LeftUpperArm",
		part = "LeftLowerArm",
		a0 = { -0.097, -0.3, -0.072 },
		a1 = { 0.126, 0.371, 0.001 },
	},
	LeftWrist = {
		parent = "LeftLowerArm",
		part = "LeftHand",
		a0 = { -0.062, -0.566, -0.198 },
		a1 = { 0.038, 0.28, 0.129 },
	},
	RightHip = {
		parent = "LowerTorso",
		part = "RightUpperLeg",
		a0 = { 0.439, -0.367, -0.02 },
		a1 = { 0.096, 0.616, -0.009 },
	},
	RightKnee = {
		parent = "RightUpperLeg",
		part = "RightLowerLeg",
		a0 = { 0.096, -0.739, -0.009 },
		a1 = { 0.07, 0.383, -0.009 },
	},
	RightAnkle = {
		parent = "RightLowerLeg",
		part = "RightFoot",
		a0 = { 0.07, -0.384, -0.009 },
		a1 = { 0.073, 0.073, 0.178 },
	},
	LeftHip = {
		parent = "LowerTorso",
		part = "LeftUpperLeg",
		a0 = { -0.439, -0.367, -0.02 },
		a1 = { -0.096, 0.616, -0.009 },
	},
	LeftKnee = {
		parent = "LeftUpperLeg",
		part = "LeftLowerLeg",
		a0 = { -0.096, -0.739, -0.009 },
		a1 = { -0.07, 0.382, -0.009 },
	},
	LeftAnkle = {
		parent = "LeftLowerLeg",
		part = "LeftFoot",
		a0 = { -0.07, -0.384, -0.009 },
		a1 = { -0.073, 0.073, 0.178 },
	},
}

return {
	joints = joints,
	-- Ordre parent avant enfant.
	order = {
		"Root",
		"Waist",
		"Neck",
		"RightShoulder",
		"RightElbow",
		"RightWrist",
		"LeftShoulder",
		"LeftElbow",
		"LeftWrist",
		"RightHip",
		"RightKnee",
		"RightAnkle",
		"LeftHip",
		"LeftKnee",
		"LeftAnkle",
	},
	upperBody = {
		Waist = true,
		Neck = true,
		RightShoulder = true,
		RightElbow = true,
		RightWrist = true,
		LeftShoulder = true,
		LeftElbow = true,
		LeftWrist = true,
	},
	-- Hauteur du sol et de la cheville au repos, par rapport au HumanoidRootPart (HipHeight 2,68).
	floorY = -3.733,
	ankleHeight = 0.561,
}
