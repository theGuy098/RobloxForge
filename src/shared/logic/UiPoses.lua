--!strict
-- Poses du corps pour les gestes d'ouverture (logic/GesturePlan) : haut du corps seulement, les jambes suivent
-- la marche. Jouées par AnimPlayer et tenues tant que l'écran reste ouvert : une place pleine de gens qui
-- lisent une carte, c'est voulu. Angles en degrés (X, Y, Z), comme les autres AnimDef.

local AnimDef = require("./combat/AnimDef")

local UiPoses = {}

-- Moments du geste (s) : la main part, l'objet s'ouvre, la pose est tenue.
local START, OPEN, HOLD = 0, 0.26, 0.5

type Joints = { [string]: { number } }

local function key(t: number, joints: Joints): AnimDef.KeyPose
	local out: { [string]: AnimDef.JointPose } = {}
	for name, rot in joints do
		out[name] = { rot = rot, ease = "Sine", dir = "InOut" }
	end
	return { t = t, joints = out }
end

local function pose(id: string, opening: Joints, held: Joints): AnimDef.AnimDef
	local rest: Joints = {}
	for name in held do
		rest[name] = { 0, 0, 0 }
	end
	return {
		id = "ui." .. id,
		duration = HOLD,
		looped = false,
		priority = "Movement",
		keyposes = { key(START, rest), key(OPEN, opening), key(HOLD, held) },
		markers = {},
	}
end

local poses: { [string]: AnimDef.AnimDef } = {
	-- Les deux mains se rejoignent, puis s'écartent : le rouleau s'ouvre.
	unroll = pose("unroll", {
		RightShoulder = { 58, 0, -20 },
		RightElbow = { 62, 0, 0 },
		LeftShoulder = { 58, 0, 20 },
		LeftElbow = { 62, 0, 0 },
		Neck = { -6, 0, 0 },
		Waist = { 0, 0, 0 },
	}, {
		RightShoulder = { 60, 0, 10 },
		RightElbow = { 58, 0, 0 },
		LeftShoulder = { 60, 0, -10 },
		LeftElbow = { 58, 0, 0 },
		Neck = { -16, 0, 0 },
		Waist = { -3, 0, 0 },
	}),
	-- La main gauche tient le sac, la droite défait la boucle et soulève le rabat.
	openBag = pose("openBag", {
		RightShoulder = { 34, 0, -22 },
		RightElbow = { 66, 0, 0 },
		LeftShoulder = { 30, 0, 16 },
		LeftElbow = { 74, 0, 0 },
		Neck = { -20, 0, 0 },
		Waist = { -6, 0, 0 },
	}, {
		RightShoulder = { 52, 0, -8 },
		RightElbow = { 78, 0, 0 },
		LeftShoulder = { 30, 0, 16 },
		LeftElbow = { 74, 0, 0 },
		Neck = { -24, 0, 0 },
		Waist = { -8, 0, 0 },
	}),
	-- Le carnet dans la main gauche, la droite cherche la page.
	openBook = pose("openBook", {
		RightShoulder = { 44, 0, -30 },
		RightElbow = { 70, 0, 0 },
		LeftShoulder = { 40, 0, 14 },
		LeftElbow = { 80, 0, 0 },
		Neck = { -16, 8, 0 },
		Waist = { -2, 0, 0 },
	}, {
		RightShoulder = { 46, 0, -8 },
		RightElbow = { 72, 0, 0 },
		LeftShoulder = { 40, 0, 14 },
		LeftElbow = { 80, 0, 0 },
		Neck = { -20, 6, 0 },
		Waist = { -3, 0, 0 },
	}),
	-- La main se lève, paume vers soi : la marque s'allume.
	raiseHand = pose("raiseHand", {
		RightShoulder = { 40, 0, 0 },
		RightElbow = { 70, 0, 0 },
		RightWrist = { 0, 0, 0 },
		Neck = { -4, -8, 0 },
	}, {
		RightShoulder = { 52, 0, 4 },
		RightElbow = { 92, 0, 0 },
		RightWrist = { -12, 0, 0 },
		Neck = { -4, -14, 0 },
	}),
	lookPalm = pose("lookPalm", {
		RightShoulder = { 34, 0, -8 },
		RightElbow = { 64, 0, 0 },
		RightWrist = { 0, 0, 0 },
		Neck = { -10, -6, 0 },
	}, {
		RightShoulder = { 40, 0, -14 },
		RightElbow = { 88, 0, 0 },
		RightWrist = { -18, 0, 0 },
		Neck = { -24, -10, 0 },
	}),
	-- Les mains sur l'établi ou le comptoir.
	bothHands = pose("bothHands", {
		RightShoulder = { 36, 0, -4 },
		RightElbow = { 40, 0, 0 },
		LeftShoulder = { 36, 0, 4 },
		LeftElbow = { 40, 0, 0 },
		Neck = { -10, 0, 0 },
		Waist = { -4, 0, 0 },
	}, {
		RightShoulder = { 54, 0, -8 },
		RightElbow = { 24, 0, 0 },
		LeftShoulder = { 54, 0, 8 },
		LeftElbow = { 24, 0, 0 },
		Neck = { -18, 0, 0 },
		Waist = { -10, 0, 0 },
	}),
}

function UiPoses.get(name: string): AnimDef.AnimDef?
	return poses[name]
end

return UiPoses
