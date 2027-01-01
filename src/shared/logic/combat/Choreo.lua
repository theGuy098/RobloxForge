--!strict
--!native
--!optimize 2
-- Compile une chorégraphie lisible (position de la main, direction de la lame, appuis, buste) en
-- AnimDef. La résolution inverse se fait ici : les données restent compréhensibles et les appuis
-- ne glissent pas.
--
-- Positions des mains : relatives au milieu des épaules, orientation du personnage (x droite,
-- y haut, avant = -z). `space = "body"` les fait tourner avec les hanches (tours sur soi).

local Vec = require("./Vec")
local Ik = require("./Ik")
local AnimDef = require("./AnimDef")
local Rig = require("../../data/combat/Rig")

export type Pose = {
	hips: { yaw: number?, lean: number?, roll: number?, x: number?, y: number?, z: number? }?,
	chest: { yaw: number?, lean: number?, tilt: number? }?,
	head: any?, -- "target" (regard devant), "follow" (suit le buste) ou { yaw, lean }
	hand: { number }?,
	blade: { number }?,
	edge: { number }?,
	off: any?, -- { x, y, z }, { grip = distance le long de l'arme } ou "rest"
	offBlade: { number }?,
	feet: { L: { number }?, R: { number }? }?, -- { x, z, lacet, hauteur }
	space: string?,
	air: number?,
}

export type Key = any -- Pose + { t = number, ease = { nom, sens }, pose = "nom du vocabulaire" }

export type Options = {
	vocabulary: { [string]: Pose },
	base: Pose,
	weaponSide: string?, -- "Right" (défaut) ou "Left"
	weaponLength: number,
	-- Dernière pose de l'animation précédente : la nouvelle en repart sans saut.
	previous: { joints: { [string]: any }, edge: vector }?,
	-- Appelé en cours de route quand des trajets sont subdivisés : étale le calcul sur plusieurs images.
	pause: (() -> ())?,
}

export type Report = { handError: number, offError: number, footError: number, edge: vector }

local Choreo = {}

local FIELDS =
	{ "hips", "chest", "head", "hand", "blade", "edge", "off", "offBlade", "feet", "space", "air" }

local function merge(into: any, from: any)
	for _, field in FIELDS do
		local value = from[field]
		if value == nil then
			continue
		end
		if (field == "hips" or field == "chest" or field == "feet") and type(value) == "table" then
			local target = into[field] and table.clone(into[field]) or {}
			for k, v in value do
				target[k] = v
			end
			into[field] = target
		else
			into[field] = value
		end
	end
end

local function v3(t: { number }): vector
	return vector.create(t[1], t[2], t[3])
end

local function copy(t: { number }): { number }
	return { t[1], t[2], t[3] }
end

local A0 = {}
for name, joint in Rig.joints do
	A0[name] = v3(joint.a0)
end

local function lerp(a: number, b: number, w: number): number
	return a + (b - a) * w
end

-- Direction et longueur passent de l'une à l'autre en arc : la main contourne le corps.
local function swingBetween(a: { number }, b: { number }, w: number): { number }
	local va, vb = v3(a), v3(b)
	local la, lb = vector.magnitude(va), vector.magnitude(vb)
	local ua, ub = Vec.unit(va), Vec.unit(vb)
	local angle = math.acos(math.clamp(vector.dot(ua, ub), -1, 1))
	local v
	if angle < 0.01 or angle > 3.1 then
		v = va * (1 - w) + vb * w
	else
		local s = math.sin(angle)
		v = (ua * (math.sin((1 - w) * angle) / s) + ub * (math.sin(w * angle) / s))
			* lerp(la, lb, w)
	end
	return { v.x, v.y, v.z }
end

local function fieldsBetween(a: any, b: any, w: number): any
	local mixed = {}
	for name, value in b do
		mixed[name] = lerp((a or {})[name] or 0, value, w)
	end
	return mixed
end

local function footBetween(a: { number }?, b: { number }?, w: number): { number }?
	if not a or not b then
		return b
	end
	local mixed = {}
	for i = 1, 4 do
		mixed[i] = lerp(a[i] or 0, b[i] or 0, w)
	end
	return mixed
end

-- Pose située à la fraction `w` entre deux états complets.
local function stateBetween(a: any, b: any, w: number): any
	local mixed: any = table.clone(b)
	mixed.hips = fieldsBetween(a.hips, b.hips or {}, w)
	mixed.chest = fieldsBetween(a.chest, b.chest or {}, w)
	mixed.air = lerp(a.air or 0, b.air or 0, w)
	if a.hand and b.hand then
		mixed.hand = swingBetween(a.hand, b.hand, w)
	end
	if a.blade and b.blade then
		mixed.blade = swingBetween(a.blade, b.blade, w)
	end
	if a.edge and b.edge then
		mixed.edge = swingBetween(a.edge, b.edge, w)
	end
	local from: any, to: any = a.off, b.off
	if type(from) == "table" and type(to) == "table" then
		if from.grip and to.grip then
			mixed.off = { grip = lerp(from.grip, to.grip, w) }
		elseif not from.grip and not to.grip then
			mixed.off = swingBetween(from, to, w)
		end
	end
	if a.feet and b.feet then
		mixed.feet =
			{ L = footBetween(a.feet.L, b.feet.L, w), R = footBetween(a.feet.R, b.feet.R, w) }
	end
	return mixed
end

-- `pas = n` sur une pose clé : le trajet qui y mène est résolu en n étapes. Interpoler seulement les angles
-- entre deux poses éloignées fait passer la lame n'importe où et décolle la seconde main de la hampe.
local function subdivide(keys: { any }, states: { any }): ({ any }, { any })
	local outKeys, outStates = {}, {}
	for i, key in keys do
		local count = if i > 1 then key.pas or 1 else 1
		if count > 1 and (states[i].space or "world") == (states[i - 1].space or "world") then
			local before = keys[i - 1].t
			local ease = key.ease or { "Sine", "InOut" }
			for step = 1, count do
				local a = step / count
				local last = step == count
				table.insert(outKeys, {
					t = if last then key.t else lerp(before, key.t, a),
					pose = if last then key.pose else nil,
					raw = if last then key.raw else nil,
					ease = { "Linear", "InOut" },
				})
				table.insert(
					outStates,
					if last
						then states[i]
						else stateBetween(
							states[i - 1],
							states[i],
							AnimDef.ease(ease[1], ease[2], a)
						)
				)
			end
		else
			table.insert(outKeys, key)
			table.insert(outStates, states[i])
		end
	end
	return outKeys, outStates
end

function Choreo.compile(spec: any, options: Options): (AnimDef.AnimDef, Report)
	local side = if options.weaponSide == "Left" then -1 else 1
	local weapon = if side > 0 then "Right" else "Left"
	local other = if side > 0 then "Left" else "Right"

	-- 1) États complets de chaque pose clé (chaque pose hérite de la précédente).
	local states: { any } = {}
	local current: any = {}
	merge(current, options.base)
	local keys = spec.keys
	for i, key in keys do
		if key.pose then
			local named = options.vocabulary[key.pose]
			assert(named, "pose inconnue : " .. tostring(key.pose) .. " (" .. spec.id .. ")")
			merge(current, named)
		end
		merge(current, key)
		states[i] = table.clone(current)
	end
	keys, states = subdivide(keys, states)

	-- 2) Cibles dans le repère du personnage, pour en déduire le fil de la lame.
	local frames: { any } = {}
	for i, state in states do
		local hips = state.hips or {}
		local chest = state.chest or {}
		local air = state.air or 0
		local hipsRot = Vec.euler(-(hips.lean or 0), hips.yaw or 0, hips.roll or 0)
		local offset = vector.create(hips.x or 0, (hips.y or 0) + air, hips.z or 0)
		local pelvis = Ik.child(Ik.origin, "Root", hipsRot, offset)
		local chestRot = Vec.euler(-(chest.lean or 0), chest.yaw or 0, chest.tilt or 0)
		local torso = Ik.child(pelvis, "Waist", chestRot)
		local mid = torso.pos + Vec.apply(torso.rot, (A0.RightShoulder + A0.LeftShoulder) * 0.5)
		local space = if state.space == "body"
			then Vec.euler(0, hips.yaw or 0, 0)
			else Ik.origin.rot
		local hand = mid + Vec.apply(space, v3(state.hand or { 0.8 * side, -1.2, -0.3 }))
		local blade = Vec.unit(Vec.apply(space, v3(state.blade or { 0, 0, -1 })))
		frames[i] = {
			hips = hips,
			chest = chest,
			pelvis = pelvis,
			torso = torso,
			mid = mid,
			space = space,
			hand = hand,
			blade = blade,
			tip = hand + blade * options.weaponLength,
			air = air,
		}
	end

	local from = options.previous
	local previousEdge = if from then from.edge else vector.create(0, 1, 0)
	for i, frame in frames do
		local state = states[i]
		if from and i == 1 then
			frame.edge = previousEdge
			continue
		end
		local edge
		if state.edge then
			edge = Vec.apply(frame.space, v3(state.edge))
		else
			local motion = frames[math.min(i + 1, #frames)].tip - frames[math.max(i - 1, 1)].tip
			motion = motion - frame.blade * vector.dot(motion, frame.blade)
			edge = if vector.magnitude(motion) > 0.4 then motion else previousEdge
		end
		if vector.dot(edge, previousEdge) < 0 then
			edge = -edge
		end
		previousEdge = Vec.unit(edge)
		frame.edge = previousEdge
	end

	-- 3) Résolution inverse, pose clé par pose clé, en gardant la continuité.
	local report = { handError = 0, offError = 0, footError = 0, edge = previousEdge }
	local keyposes = {}
	local memory: { [string]: { number } } = {}
	local seeds: { [string]: { number } } = {}
	if from then
		local function seed(name: string, root: string, bend: string)
			local a, b = from.joints[root], from.joints[bend]
			if a and b then
				seeds[name] = { a.rot[1], a.rot[2], a.rot[3], b.rot[1] }
			end
		end
		seed("Right", "RightShoulder", "RightElbow")
		seed("Left", "LeftShoulder", "LeftElbow")
		seed("RightLeg", "RightHip", "RightKnee")
		seed("LeftLeg", "LeftHip", "LeftKnee")
		for name, joint in from.joints do
			memory[name] = joint.rot
		end
	end

	local function smooth(name: string, rot: { number }): { number }
		local previous = memory[name]
		if previous then
			local x, y, z =
				Vec.continuous(rot[1], rot[2], rot[3], previous[1], previous[2], previous[3])
			rot = { x, y, z }
		end
		memory[name] = rot
		return rot
	end

	for i, frame in frames do
		local state = states[i]
		local key = keys[i]
		local hips, chest = frame.hips, frame.chest
		local joints: { [string]: AnimDef.JointPose } = {}
		local ease = key.ease or { "Sine", "InOut" }
		if key.tenir and i > 1 then
			-- Pose tenue : exactement la précédente, sans nouvelle résolution.
			for name, joint in keyposes[i - 1].joints do
				joints[name] = { rot = joint.rot, pos = joint.pos, ease = ease[1], dir = ease[2] }
			end
			keyposes[i] = { t = key.t, joints = joints }
			continue
		end
		local function put(name: string, rot: { number }, pos: { number }?)
			joints[name] = { rot = rot, pos = pos, ease = ease[1], dir = ease[2] }
		end

		-- La racine garde ses angles tels quels (les tours complets sont voulus).
		put(
			"Root",
			{ -(hips.lean or 0), hips.yaw or 0, hips.roll or 0 },
			{ hips.x or 0, (hips.y or 0) + frame.air, hips.z or 0 }
		)
		put("Waist", { -(chest.lean or 0), chest.yaw or 0, chest.tilt or 0 })

		local head = state.head or "target"
		if head == "follow" then
			put("Neck", { 0, 0, 0 })
		elseif type(head) == "table" then
			put("Neck", { -(head.lean or 0), head.yaw or 0, 0 })
		else
			local yaw = Vec.near((hips.yaw or 0) + (chest.yaw or 0), 0)
			local lean = (hips.lean or 0) + (chest.lean or 0)
			put("Neck", { math.clamp(lean * 0.6, -25, 30), math.clamp(-yaw * 0.85, -70, 70), 0 })
		end

		-- Bras armé.
		local handRot = Vec.basis(frame.blade, frame.edge)
		local arm = Ik.arm(frame.torso, side, frame.hand, handRot, seeds[weapon])
		report.handError = math.max(report.handError, arm.error)
		seeds[weapon] = { arm.shoulder[1], arm.shoulder[2], arm.shoulder[3], arm.elbow }
		put(weapon .. "Shoulder", smooth(weapon .. "Shoulder", copy(arm.shoulder)))
		put(weapon .. "Elbow", { arm.elbow, 0, 0 })
		put(weapon .. "Wrist", smooth(weapon .. "Wrist", copy(arm.wrist)))

		-- Autre bras : prise à deux mains, position libre, ou repos.
		local off = state.off or "rest"
		if off == "rest" then
			put(other .. "Shoulder", smooth(other .. "Shoulder", { 10, 0, -12 * side }))
			put(other .. "Elbow", { 30, 0, 0 })
			put(other .. "Wrist", smooth(other .. "Wrist", { 0, 0, 0 }))
			seeds[other] = { 10, 0, -12 * side, 30 }
		else
			local target, rot
			if off.grip then
				target, rot = frame.hand + frame.blade * off.grip, handRot
			else
				target = frame.mid + Vec.apply(frame.space, v3(off))
				if state.offBlade then
					rot = Vec.basis(
						Vec.apply(frame.space, v3(state.offBlade)),
						vector.create(0, 1, 0)
					)
				end
			end
			local result = Ik.arm(frame.torso, -side, target, rot, seeds[other])
			report.offError = math.max(report.offError, result.error)
			seeds[other] =
				{ result.shoulder[1], result.shoulder[2], result.shoulder[3], result.elbow }
			put(other .. "Shoulder", smooth(other .. "Shoulder", copy(result.shoulder)))
			put(other .. "Elbow", { result.elbow, 0, 0 })
			put(other .. "Wrist", smooth(other .. "Wrist", copy(result.wrist)))
		end

		-- Appuis.
		local feet = state.feet or {}
		local legs: { { any } } = {
			{ "Right", 1, feet.R or { 0.5, 0, 0 } },
			{ "Left", -1, feet.L or { -0.5, 0, 0 } },
		}
		for _, leg in legs do
			local prefix: string, legSide: number, foot: { number } = leg[1], leg[2], leg[3]
			local at = vector.create(foot[1], 0, foot[2])
			local yaw = foot[3] or 0
			if state.space == "body" then
				at = Vec.apply(frame.space, at) + vector.create(hips.x or 0, 0, hips.z or 0)
				yaw += hips.yaw or 0
			end
			local lift = foot[4] or 0
			local ankle = vector.create(at.x, Rig.floorY + Rig.ankleHeight + lift + frame.air, at.z)
			local result = Ik.leg(
				frame.pelvis,
				legSide,
				ankle,
				yaw,
				lift == 0 and frame.air == 0,
				seeds[prefix .. "Leg"]
			)
			report.footError = math.max(report.footError, result.error)
			seeds[prefix .. "Leg"] = { result.hip[1], result.hip[2], result.hip[3], result.knee }
			put(prefix .. "Hip", smooth(prefix .. "Hip", copy(result.hip)))
			put(prefix .. "Knee", { result.knee, 0, 0 })
			put(prefix .. "Ankle", smooth(prefix .. "Ankle", copy(result.ankle)))
		end

		-- Angles imposés (roulades, repliement des jambes) : non hérités d'une pose à l'autre.
		local named = if key.pose then options.vocabulary[key.pose] else nil
		for _, raw in { named and (named :: any).raw, key.raw } do
			for name, rot in raw :: { [string]: { number } } do
				-- Même rotation, écrite au plus près de la pose clé précédente : pas de grand détour.
				local last = if i > 1 then keyposes[i - 1].joints[name] else nil
				local r = copy(rot)
				if last then
					local x, y, z =
						Vec.continuous(r[1], r[2], r[3], last.rot[1], last.rot[2], last.rot[3])
					r = { x, y, z }
				end
				memory[name] = r
				joints[name] = {
					rot = r,
					pos = joints[name] and joints[name].pos,
					ease = ease[1],
					dir = ease[2],
				}
			end
		end

		if from and i == 1 then
			for name, joint in joints do
				local last = from.joints[name]
				if last then
					local x, y, z = Vec.continuous(
						last.rot[1],
						last.rot[2],
						last.rot[3],
						joint.rot[1],
						joint.rot[2],
						joint.rot[3]
					)
					joint.rot = { x, y, z }
					if last.pos then
						joint.pos = copy(last.pos)
					end
					memory[name] = joint.rot
				end
			end
		end

		keyposes[i] = { t = key.t, joints = joints }
		if options.pause and #keys > #spec.keys and i % 3 == 0 then
			options.pause()
		end
	end
	report.edge = frames[#frames].edge

	local markers = table.clone(spec.markers or {})
	table.sort(markers, function(a: any, b: any)
		return a.t < b.t
	end)

	return {
		id = spec.id,
		duration = spec.duration,
		looped = spec.looped == true,
		priority = spec.priority or "Action",
		keyposes = keyposes,
		markers = markers,
	},
		report
end

return Choreo
