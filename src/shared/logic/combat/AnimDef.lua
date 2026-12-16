--!strict
--!native
--!optimize 2
-- Animations pilotées par les données : types, easing, échantillonnage, miroir et validation.
-- Un angle est interpolé composante par composante : une rotation de 360° reste un tour complet.

local Rig = require("../../data/combat/Rig")

export type EaseName = "Linear" | "Sine" | "Quad" | "Cubic" | "Back" | "Elastic" | "Constant"
export type EaseDir = "In" | "Out" | "InOut"

export type JointPose = {
	rot: { number }, -- degrés (X, Y, Z), ordre YXZ
	pos: { number }?, -- studs, racine uniquement
	ease: EaseName?, -- easing vers cette pose
	dir: EaseDir?,
}

export type KeyPose = { t: number, joints: { [string]: JointPose } }

export type AnimMarker = { t: number, name: string, param: string? }

export type AnimDef = {
	id: string,
	duration: number,
	looped: boolean,
	priority: string,
	keyposes: { KeyPose },
	markers: { AnimMarker },
	assetId: string?,
}

export type Sample = { [string]: { number } }

local AnimDef = {}

AnimDef.markerNames = {
	Hit = true,
	TrailOn = true,
	TrailOff = true,
	SlashVfx = true,
	ImpactVfx = true,
	Sfx = true,
	CameraShake = true,
	CancelWindowOpen = true,
	CancelWindowClose = true,
	RootMotion = true,
}

AnimDef.priorities = { Idle = 1, Movement = 2, Action = 3, Action2 = 4, Action3 = 5, Action4 = 6 }

local curves: { [string]: (number) -> number } = {
	Linear = function(a: number): number
		return a
	end,
	Sine = function(a: number): number
		return 1 - math.cos(a * math.pi / 2)
	end,
	Quad = function(a: number): number
		return a * a
	end,
	Cubic = function(a: number): number
		return a * a * a
	end,
	Back = function(a: number): number
		return a * a * (2.70158 * a - 1.70158)
	end,
	Elastic = function(a: number): number
		if a <= 0 or a >= 1 then
			return a
		end
		return -(2 ^ (10 * a - 10)) * math.sin((10 * a - 10.75) * (2 * math.pi / 3))
	end,
}

function AnimDef.ease(name: string?, direction: string?, a: number): number
	a = math.clamp(a, 0, 1)
	if name == "Constant" then
		return if a >= 1 then 1 else 0
	end
	local curve = curves[name or "Linear"] or curves.Linear
	if direction == "Out" then
		return 1 - curve(1 - a)
	elseif direction == "InOut" then
		if a < 0.5 then
			return curve(2 * a) / 2
		end
		return 1 - curve(2 - 2 * a) / 2
	end
	return curve(a)
end

-- Pose à l'instant t. `out` est réutilisé pour ne rien allouer à chaque image.
function AnimDef.sample(def: AnimDef, t: number, out: Sample?): Sample
	local result: Sample = out or {}
	local keys = def.keyposes
	if def.looped and def.duration > 0 then
		t = t % def.duration
	end
	local from, to = keys[1], keys[1]
	for i = 2, #keys do
		if keys[i].t >= t then
			from, to = keys[i - 1], keys[i]
			break
		end
		from, to = keys[i], keys[i]
	end
	local span = to.t - from.t
	local a = if span > 0 then (t - from.t) / span else 1
	for name, goal in to.joints do
		local start = from.joints[name] or goal
		local w = AnimDef.ease(goal.ease, goal.dir, a)
		local r = result[name]
		if r == nil then
			r = {}
			result[name] = r
		end
		local s, g = start.rot, goal.rot
		r[1] = s[1] + (g[1] - s[1]) * w
		r[2] = s[2] + (g[2] - s[2]) * w
		r[3] = s[3] + (g[3] - s[3]) * w
		if goal.pos then
			local sp = start.pos or goal.pos
			local gp = goal.pos
			r[4] = sp[1] + (gp[1] - sp[1]) * w
			r[5] = sp[2] + (gp[2] - sp[2]) * w
			r[6] = sp[3] + (gp[3] - sp[3]) * w
		else
			r[4], r[5], r[6] = nil, nil, nil
		end
	end
	return result
end

local function mirrorName(name: string): string
	if string.sub(name, 1, 4) == "Left" then
		return "Right" .. string.sub(name, 5)
	elseif string.sub(name, 1, 5) == "Right" then
		return "Left" .. string.sub(name, 6)
	end
	return name
end

-- Durée d'un fondu selon l'écart (degrés) entre la pose affichée et la pose visée : assez long pour
-- ne pas sauter d'une pose à l'autre, borné pour ne pas retarder la frappe.
function AnimDef.blendTime(angle: number, shortest: number, longest: number): number
	return math.clamp(angle / 700, shortest, math.max(shortest, longest))
end

-- Version miroir (gauche et droite échangées).
function AnimDef.mirror(def: AnimDef, id: string?): AnimDef
	local keyposes = {}
	for i, key in def.keyposes do
		local joints: { [string]: JointPose } = {}
		for name, joint in key.joints do
			local p = joint.pos
			joints[mirrorName(name)] = {
				rot = { joint.rot[1], -joint.rot[2], -joint.rot[3] },
				pos = if p then { -p[1], p[2], p[3] } else nil,
				ease = joint.ease,
				dir = joint.dir,
			}
		end
		keyposes[i] = { t = key.t, joints = joints }
	end
	return {
		id = id or (def.id .. ".mirror"),
		duration = def.duration,
		looped = def.looped,
		priority = def.priority,
		keyposes = keyposes,
		markers = table.clone(def.markers),
	}
end

function AnimDef.markerTimes(def: AnimDef, name: string): { number }
	local times = {}
	for _, marker in def.markers do
		if marker.name == name then
			table.insert(times, marker.t)
		end
	end
	table.sort(times)
	return times
end

function AnimDef.validate(def: AnimDef): { string }
	local errors = {}
	local function fail(message: string)
		table.insert(errors, def.id .. " : " .. message)
	end
	if def.duration <= 0 then
		fail("durée nulle")
	end
	if AnimDef.priorities[def.priority] == nil then
		fail("priorité inconnue " .. def.priority)
	end
	local previous = -1
	for i, key in def.keyposes do
		if i == 1 and key.t ~= 0 then
			fail("la première pose doit être à t = 0")
		end
		if key.t <= previous then
			fail("poses non triées à t = " .. key.t)
		end
		if key.t > def.duration + 1e-6 then
			fail("pose après la fin à t = " .. key.t)
		end
		previous = key.t
		for _, name in Rig.order do
			local joint = key.joints[name]
			if def.priority ~= "Movement" and joint == nil then
				fail("articulation manquante " .. name)
			end
		end
	end
	for _, marker in def.markers do
		if not AnimDef.markerNames[marker.name] then
			fail("marqueur inconnu " .. marker.name)
		end
		if marker.t < 0 or marker.t > def.duration + 1e-6 then
			fail("marqueur hors durée " .. marker.name)
		end
	end
	return errors
end

return AnimDef
