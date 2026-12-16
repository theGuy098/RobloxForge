--!strict
--!native
--!optimize 2
-- Résolution inverse des bras et des jambes (Levenberg-Marquardt), et cinématique directe.
-- Tout est exprimé dans le repère du HumanoidRootPart.

local Vec = require("./Vec")
local Rig = require("../../data/combat/Rig")

type Mat = Vec.Mat

export type Frame = { pos: vector, rot: Mat }

local Ik = {}

local J = Rig.joints

local function point(name: string, which: "a0" | "a1"): vector
	local joint = J[name]
	local t = if which == "a0" then joint.a0 else joint.a1
	return vector.create(t[1], t[2], t[3])
end

local A0: { [string]: vector } = {}
local A1: { [string]: vector } = {}
for name in J do
	A0[name] = point(name, "a0")
	A1[name] = point(name, "a1")
end

-- Repère de la pièce enfant d'un joint : parent * C0 * T * C1^-1.
function Ik.child(parent: Frame, joint: string, rot: Mat, offset: vector?): Frame
	local r = Vec.mul(parent.rot, rot)
	local at = A0[joint]
	if offset then
		at = at + offset
	end
	return { pos = parent.pos + Vec.apply(parent.rot, at) - Vec.apply(r, A1[joint]), rot = r }
end

Ik.origin = { pos = vector.create(0, 0, 0), rot = Vec.euler(0, 0, 0) } :: Frame

-- Cinématique directe d'une pose { [joint] = {x, y, z, px?, py?, pz?} }.
function Ik.solve(pose: { [string]: { number } }): { [string]: Frame }
	local frames: { [string]: Frame } = { HumanoidRootPart = Ik.origin }
	for _, name in Rig.order do
		local joint = J[name]
		local values = pose[name]
		local rot = if values then Vec.euler(values[1], values[2], values[3]) else Ik.origin.rot
		local offset: vector? = nil
		if values and values[4] then
			offset = vector.create(values[4], values[5], values[6])
		end
		frames[joint.part] = Ik.child(frames[joint.parent], name, rot, offset)
	end
	return frames
end

-- Minimise la somme des carrés des résidus sur quelques variables bornées.
local function minimise(
	start: { number },
	residual: ({ number }) -> { number },
	low: { number },
	high: { number },
	iterations: number
): ({ number }, number)
	local n = #start
	local x = table.clone(start)
	local function cost(r: { number }): number
		local sum = 0
		for _, v in r do
			sum += v * v
		end
		return sum
	end
	local r = residual(x)
	local best = cost(r)
	local lambda = 0.01
	local h = 0.5
	for _ = 1, iterations do
		if best < 1e-5 then
			break
		end
		local jac: { { number } } = {}
		for i = 1, n do
			local probe = table.clone(x)
			probe[i] += h
			local rp = residual(probe)
			local column = {}
			for k, v in rp do
				column[k] = (v - r[k]) / h
			end
			jac[i] = column
		end
		-- (JtJ + lambda I) delta = -Jt r
		local a: { { number } } = {}
		for i = 1, n do
			a[i] = {}
			for j = 1, n do
				local s = 0
				for k = 1, #r do
					s += jac[i][k] * jac[j][k]
				end
				a[i][j] = s
			end
			a[i][i] += lambda * (a[i][i] + 1e-4)
			local g = 0
			for k = 1, #r do
				g += jac[i][k] * r[k]
			end
			a[i][n + 1] = -g
		end
		-- Élimination de Gauss avec pivot partiel.
		local singular = false
		for col = 1, n do
			local pivot = col
			for row = col + 1, n do
				if math.abs(a[row][col]) > math.abs(a[pivot][col]) then
					pivot = row
				end
			end
			a[col], a[pivot] = a[pivot], a[col]
			if math.abs(a[col][col]) < 1e-12 then
				singular = true
				break
			end
			for row = col + 1, n do
				local f = a[row][col] / a[col][col]
				for c = col, n + 1 do
					a[row][c] -= f * a[col][c]
				end
			end
		end
		if singular then
			lambda *= 10
			continue
		end
		local delta: { number } = {}
		for row = n, 1, -1 do
			local s = a[row][n + 1]
			for c = row + 1, n do
				s -= a[row][c] * delta[c]
			end
			delta[row] = s / a[row][row]
		end
		local trial = table.clone(x)
		for i = 1, n do
			trial[i] = math.clamp(x[i] + math.clamp(delta[i], -30, 30), low[i], high[i])
		end
		local rt = residual(trial)
		local c = cost(rt)
		if c < best then
			x, r, best = trial, rt, c
			lambda = math.max(1e-4, lambda * 0.4)
		else
			lambda *= 6
			if lambda > 1e5 then
				break
			end
		end
	end
	return x, best
end

local ARM_SEEDS = {
	{ 10, 0, 10, 30 },
	{ 90, 0, 10, 30 },
	{ 80, 50, 10, 60 },
	{ 80, -50, 20, 60 },
	{ 150, 0, 20, 60 },
	{ -30, 0, 25, 70 },
	{ 40, 30, -20, 100 },
	{ 40, -40, 45, 100 },
}

export type ArmResult = {
	shoulder: { number },
	elbow: number,
	wrist: { number },
	error: number, -- distance entre la main obtenue et la main visée (studs)
}

-- `side` : 1 pour le bras droit, -1 pour le gauche. `hand` : centre de la main visé.
-- `handRot` : orientation voulue de la main (nil = poignet au repos).
function Ik.arm(
	chest: Frame,
	side: number,
	hand: vector,
	handRot: Mat?,
	previous: { number }?
): ArmResult
	local prefix = if side > 0 then "Right" else "Left"
	local shoulderName, elbowName, wristName =
		prefix .. "Shoulder", prefix .. "Elbow", prefix .. "Wrist"
	local low = { -110, -180, if side > 0 then -50 else -160, 2 }
	local high = { 210, 180, if side > 0 then 160 else 50, 148 }
	local shoulderPoint = chest.pos + Vec.apply(chest.rot, A0[shoulderName])
	-- Coude préféré : sous l'épaule, un peu écarté et en arrière.
	local elbowGoal = shoulderPoint + Vec.apply(chest.rot, vector.create(side * 0.45, -0.75, 0.25))
	local wristGoal = if handRot then hand + Vec.apply(handRot, A1[wristName]) else hand

	local function chain(v: { number }): (Frame, Frame, vector)
		local upper = Ik.child(chest, shoulderName, Vec.euler(v[1], v[2], v[3]))
		local lower = Ik.child(upper, elbowName, Vec.euler(v[4], 0, 0))
		local wrist = lower.pos + Vec.apply(lower.rot, A0[wristName])
		return upper, lower, wrist
	end

	local seed = previous or ARM_SEEDS[1]
	local function residual(v: { number }): { number }
		local upper, lower, wrist = chain(v)
		local elbow = upper.pos + Vec.apply(upper.rot, A0[elbowName])
		local end_ = wrist
		if not handRot then
			end_ = wrist - Vec.apply(lower.rot, A1[wristName])
		end
		local bend = 0
		if handRot then
			bend = math.max(0, Vec.angle(Vec.relative(lower.rot, handRot)) - 80) * 0.006
		end
		local d = end_ - wristGoal
		local e = (elbow - elbowGoal) * 0.1
		return {
			d.x,
			d.y,
			d.z,
			e.x,
			e.y,
			e.z,
			bend,
			(v[1] - seed[1]) * 0.0006,
			(v[2] - seed[2]) * 0.0006,
			(v[3] - seed[3]) * 0.0006,
			(v[4] - seed[4]) * 0.0004,
		}
	end

	local x, c = minimise(seed, residual, low, high, 30)
	if c > 0.03 then
		for _, other in ARM_SEEDS do
			local mirrored = if side > 0
				then other
				else { other[1], -other[2], -other[3], other[4] }
			local y, cy = minimise(mirrored, residual, low, high, 30)
			if cy < c then
				x, c = y, cy
			end
		end
	end

	local _, lower, wrist = chain(x)
	local wx, wy, wz = 0, 0, 0
	local handCenter
	if handRot then
		wx, wy, wz = Vec.toEuler(Vec.relative(lower.rot, handRot))
		handCenter = wrist - Vec.apply(handRot, A1[wristName])
	else
		handCenter = wrist - Vec.apply(lower.rot, A1[wristName])
	end
	return {
		shoulder = { x[1], x[2], x[3] },
		elbow = x[4],
		wrist = { wx, wy, wz },
		error = vector.magnitude(handCenter - hand),
	}
end

export type LegResult = {
	hip: { number },
	knee: number,
	ankle: { number },
	error: number,
}

-- `ankle` : position visée de la cheville ; `footYaw` : orientation du pied ; `flat` : pied à plat.
function Ik.leg(
	pelvis: Frame,
	side: number,
	ankle: vector,
	footYaw: number,
	flat: boolean,
	previous: { number }?
): LegResult
	local prefix = if side > 0 then "Right" else "Left"
	local hipName, kneeName, ankleName = prefix .. "Hip", prefix .. "Knee", prefix .. "Ankle"
	local hipPoint = pelvis.pos + Vec.apply(pelvis.rot, A0[hipName])
	local pelvisForward = Vec.apply(pelvis.rot, vector.create(0, 0, -1))
	local pelvisYaw = math.deg(math.atan2(-pelvisForward.x, -pelvisForward.z))
	local relativeYaw = math.clamp(Vec.near(footYaw - pelvisYaw, 0), -70, 70)
	local forward = Vec.apply(Vec.euler(0, footYaw, 0), vector.create(0, 0, -1))
	local kneeGoal = (hipPoint + ankle) * 0.5 + forward * 0.7
	local low = { -70, -90, if side > 0 then -40 else -80, -150 }
	local high = { 140, 90, if side > 0 then 80 else 40, -2 }
	local seed = previous or { 25, relativeYaw, side * 8, -40 }

	local function chain(v: { number }): (Frame, Frame, vector)
		local upper = Ik.child(pelvis, hipName, Vec.euler(v[1], v[2], v[3]))
		local lower = Ik.child(upper, kneeName, Vec.euler(v[4], 0, 0))
		return upper, lower, lower.pos + Vec.apply(lower.rot, A0[ankleName])
	end

	local function residual(v: { number }): { number }
		local upper, _, at = chain(v)
		local knee = upper.pos + Vec.apply(upper.rot, A0[kneeName])
		local d = at - ankle
		local k = (knee - kneeGoal) * 0.12
		return {
			d.x,
			d.y,
			d.z,
			k.x,
			k.y,
			k.z,
			(v[2] - relativeYaw) * 0.002,
			(v[1] - seed[1]) * 0.0004,
			(v[4] - seed[4]) * 0.0004,
		}
	end

	local x, c = minimise(seed, residual, low, high, 30)
	if c > 0.03 then
		for _, other in
			{
				{ 45, relativeYaw, side * 10, -80 },
				{ 80, relativeYaw, side * 20, -120 },
				{ -10, relativeYaw, side * 15, -20 },
			}
		do
			local y, cy = minimise(other, residual, low, high, 30)
			if cy < c then
				x, c = y, cy
			end
		end
	end

	local _, lower, at = chain(x)
	local ax, ay, az = -20, 0, 0
	if flat then
		ax, ay, az = Vec.toEuler(Vec.relative(lower.rot, Vec.euler(0, footYaw, 0)))
	end
	return {
		hip = { x[1], x[2], x[3] },
		knee = x[4],
		ankle = { ax, ay, az },
		error = vector.magnitude(at - ankle),
	}
end

return Ik
