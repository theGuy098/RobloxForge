--!strict
-- Marche et repos des PNJ : poses du cycle, squelette, rondes et trajet dans le temps. Logique pure
-- et déterministe ; les réglages sont dans shared/data/NpcMarcheData, passés en paramètre.
--
-- Le trajet ne dépend que de l'heure du serveur : le serveur et chaque client trouvent la même
-- position sans rien échanger. Lacets en radians (comme CFrame.Angles), poses en degrés.

local Marche = {}

export type Pose = { [string]: number }
export type Rig = { thigh: number, shin: number, hipHalf: number }
export type Waypoint = { x: number, z: number, pause: number }
export type Variation = {
	speed: number,
	arms: number,
	lean: number,
	breathPeriod: number,
	-- Départ du cycle de marche (0 à 1) et du trajet (s) : pas de foule synchronisée.
	phase: number,
	offset: number,
	-- Jambe d'appui au repos : -1 gauche, 1 droite.
	side: number,
}
export type Sample = { x: number, z: number, yaw: number, walking: boolean, distance: number }
-- Tronçon du trajet : une pause (demi-tour à la fin) ou une ligne droite.
type Step = {
	walking: boolean,
	start: number,
	duration: number,
	x: number,
	z: number,
	dx: number,
	dz: number,
	yaw: number,
	turn: number,
	turnTime: number,
	distance: number,
}
export type Route = { steps: { Step }, duration: number, length: number, speed: number }
export type Person = {
	id: string,
	role: string,
	x: number,
	z: number,
	faceX: number,
	faceZ: number,
	-- Reste à son poste quoi qu'il arrive.
	fixed: boolean?,
}

-- Paires échangées pour obtenir le pas droit, et angles qui changent de signe.
local PAIRS = { "hip", "knee", "ankle", "shoulder", "elbow", "wrist", "armOut" }
local SIGNED = { "pelvisYaw", "pelvisRoll", "torsoYaw", "torsoRoll", "side" }
local SAMPLE_SPACING = 0.5

-- Suite pseudo-aléatoire (0 à 1) propre à une clé.
function Marche.random(key: string): () -> number
	local h = 5381
	for i = 1, #key do
		h = (h * 33 + string.byte(key, i)) % 2147483647
	end
	local state = h % 2147483646 + 1
	local function step(): number
		state = (state * 48271) % 2147483647
		return state / 2147483647
	end
	step()
	step()
	step()
	return step
end

local function between(range: { number }, value: number): number
	return range[1] + (range[2] - range[1]) * value
end

function Marche.variation(id: string, data: any): Variation
	local ranges = data.variation
	-- Deux gardes qui patrouillent ensemble marchent du même pas : ils partagent la démarche du premier.
	local seed = if ranges.sameAs then ranges.sameAs[id] or id else id
	local random = Marche.random(seed .. ":marche")
	return {
		speed = between(ranges.speed, random()),
		arms = between(ranges.arms, random()),
		lean = between(ranges.lean, random()),
		breathPeriod = between(ranges.breathPeriod, random()),
		phase = random(),
		offset = random() * 600,
		side = if random() < 0.5 then -1 else 1,
	}
end

---------------------------------------------------------------------------------------- Poses

-- Réduit l'ouverture des jambes (hanche, genou, cheville) d'une pose de marche : jupe longue. `factor` entre 0 et 1.
function Marche.limitLegs(pose: Pose, factor: number)
	for _, joint in { "hip", "knee", "ankle" } do
		for _, side in { "L", "R" } do
			local key = joint .. side
			if pose[key] ~= nil then
				pose[key] *= factor
			end
		end
	end
end

local function mirror(pose: Pose): Pose
	local result = table.clone(pose)
	for _, name in PAIRS do
		result[name .. "L"], result[name .. "R"] = pose[name .. "R"], pose[name .. "L"]
	end
	for _, name in SIGNED do
		local value = pose[name]
		if value ~= nil then
			result[name] = -value
		end
	end
	return result
end

function Marche.blend(a: Pose, b: Pose, weight: number): Pose
	local result: Pose = {}
	for name, value in a do
		result[name] = value + ((b[name] or 0) - value) * weight
	end
	return result
end

local function ease(kind: string, a: number): number
	if kind == "quad" then
		return 1 - (1 - a) * (1 - a)
	end
	return (1 - math.cos(math.pi * a)) / 2
end

-- La tête annule une partie du balancement du buste et regarde dans la direction de marche.
local function steadyHead(data: any, pose: Pose)
	local counter = data.headCounter
	pose.headYaw = -counter * (pose.pelvisYaw + pose.torsoYaw)
	pose.headRoll = -counter * (pose.pelvisRoll + pose.torsoRoll)
	pose.headPitch = -counter * pose.torsoLean
end

-- Pose de marche à `phase` du cycle (0 : contact gauche, 0,5 : contact droit).
function Marche.walkPose(data: any, phase: number, variation: Variation): Pose
	local keys = data.keys
	local wrapped = phase % 1
	local time = wrapped % 0.5
	local index = 1
	while index < #keys and time >= keys[index + 1].time do
		index += 1
	end
	local from = keys[index]
	local nextKey = keys[index + 1]
	local to = if nextKey then nextKey.pose else mirror(keys[1].pose)
	local finish = if nextKey then nextKey.time else 0.5
	local kind = if nextKey then nextKey.ease else keys[1].ease
	local pose = Marche.blend(from.pose, to, ease(kind, (time - from.time) / (finish - from.time)))
	if wrapped >= 0.5 then
		pose = mirror(pose)
	end
	for _, side in { "L", "R" } do
		pose["shoulder" .. side] *= variation.arms
		pose["elbow" .. side] *= variation.arms
		pose["wrist" .. side] = data.wrist
		pose["armOut" .. side] = data.armOut
	end
	pose.side = 0
	pose.torsoRoll = 0
	pose.torsoLean = variation.lean
	steadyHead(data, pose)
	return pose
end

-- Pose de repos : respiration, poids sur une jambe et regard qui balaie. `listening` : la tête
-- reste droite, le PNJ écoute celui qui lui parle.
function Marche.restPose(data: any, time: number, variation: Variation, listening: boolean): Pose
	local rest = data.rest
	local t = time + variation.offset
	local breath = math.sin(t / variation.breathPeriod * 2 * math.pi)
	local sway = math.sin(t * 0.9) * rest.armSway
	-- Appui à gauche : la hanche droite descend et le genou droit se fléchit.
	local side = variation.side
	local freeLeft = side == 1
	local hipL = if freeLeft then rest.freeHip else 0
	local hipR = if freeLeft then 0 else rest.freeHip
	local kneeL = if freeLeft then rest.freeKnee else 0
	local kneeR = if freeLeft then 0 else rest.freeKnee
	local pose: Pose = {
		hipL = hipL,
		hipR = hipR,
		kneeL = kneeL,
		kneeR = kneeR,
		-- Pieds à plat.
		ankleL = kneeL - hipL,
		ankleR = kneeR - hipR,
		shoulderL = sway,
		shoulderR = sway * 0.3,
		elbowL = rest.elbow,
		elbowR = rest.elbow,
		wristL = data.wrist,
		wristR = data.wrist,
		armOutL = data.armOut + breath * 0.6,
		armOutR = data.armOut + breath * 0.4,
		pelvisYaw = 0,
		pelvisRoll = -side * rest.pelvisRoll,
		side = side * rest.side,
		height = 0,
		torsoYaw = 0,
		torsoRoll = side * rest.pelvisRoll,
		torsoLean = variation.lean + breath * rest.breath,
	}
	steadyHead(data, pose)
	if not listening then
		-- La puissance impaire laisse la tête immobile un moment avant de tourner.
		pose.headYaw += math.sin(t * 0.43) ^ 3 * rest.headTurn
		pose.headPitch += math.sin(t * 0.8) * rest.headNod
	end
	return pose
end

------------------------------------------------------------------------------------ Squelette

-- Cheville par rapport à la hanche : avancée, hauteur au-dessus de sa hauteur debout, et angle
-- du pied (pointe relevée positive). `side` : "L" ou "R".
function Marche.foot(pose: Pose, rig: Rig, side: string): (number, number, number)
	local hip = math.rad(pose["hip" .. side])
	local shin = hip - math.rad(pose["knee" .. side])
	local turn = math.sin(math.rad(pose.pelvisYaw)) * rig.hipHalf
	local forward = rig.thigh * math.sin(hip)
		+ rig.shin * math.sin(shin)
		+ (if side == "L" then turn else -turn)
	local lift = pose.height + rig.thigh * (1 - math.cos(hip)) + rig.shin * (1 - math.cos(shin))
	return forward, lift, pose["hip" .. side] - pose["knee" .. side] + pose["ankle" .. side]
end

-- Longueur d'un pas : écart des deux chevilles au contact. Un cycle en couvre deux.
function Marche.stepLength(data: any, rig: Rig): number
	local contact = data.keys[1].pose
	local front = Marche.foot(contact, rig, "L")
	local back = Marche.foot(contact, rig, "R")
	return front - back
end

--------------------------------------------------------------------------------------- Lacets

function Marche.yawToward(dx: number, dz: number): number
	return math.atan2(-dx, -dz)
end

function Marche.angleDifference(from: number, to: number): number
	return (to - from + math.pi) % (2 * math.pi) - math.pi
end

function Marche.turnToward(current: number, target: number, maxStep: number): number
	return current + math.clamp(Marche.angleDifference(current, target), -maxStep, maxStep)
end

--------------------------------------------------------------------------------------- Trajet

function Marche.encode(points: { Waypoint }): string
	local parts = {}
	for i, point in points do
		parts[i] = string.format("%.2f,%.2f,%.2f", point.x, point.z, point.pause)
	end
	return table.concat(parts, ";")
end

function Marche.decode(text: string): { Waypoint }
	local points: { Waypoint } = {}
	for entry in string.gmatch(text, "[^;]+") do
		local values = string.split(entry, ",")
		table.insert(points, {
			x = tonumber(values[1]) or 0,
			z = tonumber(values[2]) or 0,
			pause = tonumber(values[3]) or 0,
		})
	end
	return points
end

-- Boucle fermée sur les points : pause, demi-tour, marche jusqu'au suivant. `turnRate` en degrés/s.
function Marche.compile(points: { Waypoint }, speed: number, turnRate: number): Route
	local count = #points
	local function heading(i: number): number
		local a, b = points[i], points[i % count + 1]
		return Marche.yawToward(b.x - a.x, b.z - a.z)
	end
	local steps: { Step } = {}
	local time, distance = 0, 0
	local function push(step: Step)
		step.start, step.distance = time, distance
		table.insert(steps, step)
		time += step.duration
	end
	for i, a in points do
		local b = points[i % count + 1]
		local yaw = heading(i)
		local before = heading((i - 2) % count + 1)
		local turn = Marche.angleDifference(before, yaw)
		local turnTime = math.abs(turn) / math.rad(turnRate)
		push({
			walking = false,
			start = 0,
			duration = math.max(a.pause, turnTime + 0.1),
			x = a.x,
			z = a.z,
			dx = 0,
			dz = 0,
			yaw = before,
			turn = turn,
			turnTime = turnTime,
			distance = 0,
		})
		local dx, dz = b.x - a.x, b.z - a.z
		local length = math.sqrt(dx * dx + dz * dz)
		push({
			walking = true,
			start = 0,
			duration = length / speed,
			x = a.x,
			z = a.z,
			dx = dx,
			dz = dz,
			yaw = yaw,
			turn = 0,
			turnTime = 0,
			distance = 0,
		})
		distance += length
	end
	return { steps = steps, duration = time, length = distance, speed = speed }
end

-- Position à l'instant `time` du trajet. `distance` ne fait que croître : elle cadence les pas.
function Marche.sample(route: Route, time: number): Sample
	local loops = math.floor(time / route.duration)
	local u = time - loops * route.duration
	local step = route.steps[1]
	for _, candidate in route.steps do
		if candidate.start > u then
			break
		end
		step = candidate
	end
	local elapsed = u - step.start
	local distance = loops * route.length + step.distance
	if step.walking then
		local a = if step.duration > 0 then math.clamp(elapsed / step.duration, 0, 1) else 1
		return {
			x = step.x + step.dx * a,
			z = step.z + step.dz * a,
			yaw = step.yaw,
			walking = true,
			distance = distance + elapsed * route.speed,
		}
	end
	local yaw = step.yaw
	if step.turnTime > 0 then
		local late = elapsed - (step.duration - step.turnTime)
		yaw += step.turn * math.clamp(late / step.turnTime, 0, 1)
	end
	return { x = step.x, z = step.z, yaw = yaw, walking = false, distance = distance }
end

-- Instant du trajet à l'heure `now` : figé à `haltAt` tant qu'on parle au PNJ, immobile jusqu'à
-- `resumeAt` (le temps de se retourner), puis décalé de `shift`.
function Marche.pathTime(now: number, shift: number, haltAt: number?, resumeAt: number?): number
	return haltAt or (math.max(now, resumeAt or now) + shift)
end

--------------------------------------------------------------------------------------- Rondes

type Segment = { ax: number, az: number, bx: number, bz: number }

local function pointDistance(px: number, pz: number, s: Segment): number
	local dx, dz = s.bx - s.ax, s.bz - s.az
	local squared = dx * dx + dz * dz
	local a = if squared > 0
		then math.clamp(((px - s.ax) * dx + (pz - s.az) * dz) / squared, 0, 1)
		else 0
	return math.sqrt((s.ax + dx * a - px) ^ 2 + (s.az + dz * a - pz) ^ 2)
end

function Marche.segmentDistance(a: Segment, b: Segment): number
	local function side(s: Segment, x: number, z: number): number
		return (s.bx - s.ax) * (z - s.az) - (s.bz - s.az) * (x - s.ax)
	end
	if
		side(a, b.ax, b.az) * side(a, b.bx, b.bz) < 0
		and side(b, a.ax, a.az) * side(b, a.bx, a.bz) < 0
	then
		return 0
	end
	return math.min(
		pointDistance(a.ax, a.az, b),
		pointDistance(a.bx, a.bz, b),
		pointDistance(b.ax, b.az, a),
		pointDistance(b.bx, b.bz, a)
	)
end

local function clearGround(free: (number, number) -> boolean, s: Segment): boolean
	local length = math.sqrt((s.bx - s.ax) ^ 2 + (s.bz - s.az) ^ 2)
	local count = math.max(1, math.ceil(length / SAMPLE_SPACING))
	for i = 0, count do
		local a = i / count
		if not free(s.ax + (s.bx - s.ax) * a, s.az + (s.bz - s.az) * a) then
			return false
		end
	end
	return true
end

-- Rondes d'un lieu, le long de la rue (ou de la place) devant le poste de chacun. Deux rondes ne
-- se touchent jamais et aucune ne passe sur le poste d'un autre. `free` : sol praticable.
-- `settings` : NpcMarcheData.rounds.
function Marche.planRounds(
	people: { Person },
	free: (number, number) -> boolean,
	settings: any
): { [string]: { Waypoint } }
	local rounds: { [string]: { Waypoint } } = {}
	local taken: { Segment } = {}
	local clearance = settings.clearance

	local function valid(person: Person, points: { { x: number, z: number } }): { Segment }?
		local reach = settings.reach[person.role]
		for _, point in points do
			if math.sqrt((point.x - person.x) ^ 2 + (point.z - person.z) ^ 2) > reach then
				return nil
			end
		end
		local segments: { Segment } = {}
		for i, a in points do
			local b = points[i % #points + 1]
			local segment = { ax = a.x, az = a.z, bx = b.x, bz = b.z }
			if not clearGround(free, segment) then
				return nil
			end
			for _, other in people do
				if
					other.id ~= person.id
					and pointDistance(other.x, other.z, segment) < clearance
				then
					return nil
				end
			end
			for _, other in taken do
				if Marche.segmentDistance(segment, other) < clearance then
					return nil
				end
			end
			table.insert(segments, segment)
		end
		return segments
	end

	for _, person in people do
		local random = Marche.random(person.id .. ":ronde")
		if person.fixed or random() >= (settings.share[person.role] or 0) then
			continue
		end
		local fx, fz = person.faceX - person.x, person.faceZ - person.z
		local facing = math.sqrt(fx * fx + fz * fz)
		if facing < 0.01 then
			continue
		end
		-- n : vers la rue ; t : le long de la rue.
		local nx, nz = fx / facing, fz / facing
		local tx, tz = -nz, nx
		local reach = settings.reach[person.role]
		for attempt = 1, settings.attempts do
			-- Les essais suivants sont plus courts : les coins étroits gardent une petite ronde.
			local span = reach - (reach - settings.minLeg) * (attempt - 1) / settings.attempts
			local side = if random() < 0.5 then -1 else 1
			local ahead = settings.minLeg + random() * math.max(0, span - settings.minLeg)
			local out = random() * 1.2
			local back = random() * span
			local points = {
				{ x = person.x, z = person.z },
				{
					x = person.x + tx * side * ahead + nx * out,
					z = person.z + tz * side * ahead + nz * out,
				},
			}
			if back >= settings.minLeg then
				table.insert(points, {
					x = person.x - tx * side * back,
					z = person.z - tz * side * back,
				})
			end
			local segments = valid(person, points)
			if segments ~= nil then
				local round: { Waypoint } = {}
				for i, point in points do
					round[i] = {
						x = point.x,
						z = point.z,
						pause = between(settings.pause, random()),
					}
				end
				rounds[person.id] = round
				for _, segment in segments do
					table.insert(taken, segment)
				end
				break
			end
		end
	end
	return rounds
end

return Marche
