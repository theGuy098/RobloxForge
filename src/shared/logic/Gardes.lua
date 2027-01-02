--!strict
-- Ce que fait un garde (PD §14.3) : ronde, repérage d'un criminel, sommation, poursuite courte, arrestation.
-- Logique pure. Un garde ne frappe jamais ; seul l'état « criminel » l'intéresse (un suspect n'est que regardé) et
-- rien ne se passe hors du disque de sa ville.

export type Town = { id: string, x: number, z: number, radius: number }
export type Rules = { [string]: number }
export type Target = {
	userId: number,
	x: number,
	z: number,
	-- État de crime : voir Crime.read(data).state.
	state: string,
	alive: boolean,
	arrivedAt: number?,
}
export type Guard = {
	town: Town,
	homeX: number,
	homeZ: number,
	x: number,
	z: number,
	faceX: number,
	faceZ: number,
	-- « ronde », « sommation » ou « poursuite ».
	mode: string,
	target: number?,
	since: number,
	angle: number,
}
export type Watch = { calm: { [number]: number } }
export type Event = { kind: string, userId: number }

local Gardes = {}

local function finite(value: number): boolean
	return value == value and math.abs(value) < math.huge
end

local function distance(ax: number, az: number, bx: number, bz: number): number
	return math.sqrt((ax - bx) ^ 2 + (az - bz) ^ 2)
end

function Gardes.inTown(town: Town, x: number, z: number): boolean
	return finite(x) and finite(z) and distance(x, z, town.x, town.z) <= town.radius
end

function Gardes.newWatch(): Watch
	return { calm = {} }
end

-- `index` sur `count` : les gardes d'un même poste se répartissent sur la ronde.
function Gardes.newGuard(
	town: Town,
	homeX: number,
	homeZ: number,
	index: number,
	count: number,
	rules: Rules
): Guard
	local angle = (index - 1) / math.max(1, count) * 2 * math.pi
	local x = homeX + math.cos(angle) * rules.rondeRayon
	local z = homeZ + math.sin(angle) * rules.rondeRayon
	if not Gardes.inTown(town, x, z) then
		x, z = homeX, homeZ
	end
	return {
		town = town,
		homeX = homeX,
		homeZ = homeZ,
		x = x,
		z = z,
		faceX = homeX,
		faceZ = homeZ,
		mode = "ronde",
		target = nil,
		since = 0,
		angle = angle,
	}
end

-- Avance vers un point sans dépasser ; la position reste dans la ville.
local function walk(guard: Guard, x: number, z: number, step: number)
	local far = distance(guard.x, guard.z, x, z)
	if far <= 0 then
		return
	end
	local share = math.min(1, step / far)
	local nx, nz = guard.x + (x - guard.x) * share, guard.z + (z - guard.z) * share
	guard.faceX, guard.faceZ = x, z
	if Gardes.inTown(guard.town, nx, nz) then
		guard.x, guard.z = nx, nz
	end
end

local function patrol(guard: Guard, dt: number, rules: Rules)
	local radius = rules.rondeRayon
	local goalX = guard.homeX + math.cos(guard.angle) * radius
	local goalZ = guard.homeZ + math.sin(guard.angle) * radius
	-- Le point visé n'avance que si le garde le suit (retour de poursuite en marchant).
	if distance(guard.x, guard.z, goalX, goalZ) <= 2 then
		guard.angle = (guard.angle + rules.rondeVitesse / math.max(1, radius) * dt) % (2 * math.pi)
	end
	walk(guard, goalX, goalZ, rules.rondeVitesse * dt)
end

local function arrestable(guard: Guard, target: Target, now: number, rules: Rules): boolean
	return target.state == "criminel"
		and target.alive
		and Gardes.inTown(guard.town, target.x, target.z)
		and (target.arrivedAt == nil or now - target.arrivedAt >= rules.grace)
end

local function rest(guard: Guard)
	guard.mode, guard.target = "ronde", nil
end

-- Un pas pour les gardes d'UN poste. Événements : « sommation », « poursuite », « arrestation », « abandon » (parti
-- ou semé), « fin » (plus rien à lui reprocher).
function Gardes.step(
	watch: Watch,
	guards: { Guard },
	targets: { Target },
	now: number,
	dt: number,
	rules: Rules
): { Event }
	local events: { Event } = {}
	local byId: { [number]: Target } = {}
	for _, target in targets do
		byId[target.userId] = target
	end
	for userId, at in watch.calm do
		if now >= at then
			watch.calm[userId] = nil
		end
	end
	local claimed: { [number]: boolean } = {}
	for _, guard in guards do
		if guard.target then
			claimed[guard.target] = true
		end
	end

	for _, guard in guards do
		local userId = guard.target
		if userId == nil then
			local nearest: Target? = nil
			local best = rules.vue
			local watched: Target? = nil
			for _, target in targets do
				local far = distance(guard.x, guard.z, target.x, target.z)
				if
					far <= best
					and not claimed[target.userId]
					and watch.calm[target.userId] == nil
					and arrestable(guard, target, now, rules)
					and distance(guard.homeX, guard.homeZ, target.x, target.z) <= rules.laisse
				then
					nearest, best = target, far
				elseif target.state == "suspect" and far <= rules.regard then
					watched = target
				end
			end
			if nearest then
				guard.mode, guard.target, guard.since = "sommation", nearest.userId, now
				guard.faceX, guard.faceZ = nearest.x, nearest.z
				claimed[nearest.userId] = true
				table.insert(events, { kind = "sommation", userId = nearest.userId })
			elseif watched then
				guard.faceX, guard.faceZ = watched.x, watched.z
			else
				patrol(guard, dt, rules)
			end
			continue
		end

		local target = byId[userId]
		if target == nil or target.state ~= "criminel" or not target.alive then
			rest(guard)
			table.insert(events, { kind = "fin", userId = userId })
			continue
		end
		local gone = not arrestable(guard, target, now, rules)
			or distance(guard.homeX, guard.homeZ, target.x, target.z) > rules.laisse
		if guard.mode == "sommation" then
			guard.faceX, guard.faceZ = target.x, target.z
			-- Qui s'éloigne pendant la sommation est laissé partir.
			if gone or distance(guard.x, guard.z, target.x, target.z) > rules.vue * 1.5 then
				rest(guard)
				watch.calm[userId] = now + rules.repit
				table.insert(events, { kind = "abandon", userId = userId })
			elseif now - guard.since >= rules.sommation then
				guard.mode, guard.since = "poursuite", now
				table.insert(events, { kind = "poursuite", userId = userId })
			end
		elseif gone or now - guard.since > rules.poursuite then
			rest(guard)
			watch.calm[userId] = now + rules.repit
			table.insert(events, { kind = "abandon", userId = userId })
		else
			walk(guard, target.x, target.z, rules.vitesse * dt)
			if distance(guard.x, guard.z, target.x, target.z) <= rules.portee then
				rest(guard)
				-- Si l'arrestation est refusée, on ne le harcèle pas aussitôt.
				watch.calm[userId] = now + rules.repit
				table.insert(events, { kind = "arrestation", userId = userId })
			end
		end
	end
	return events
end

return Gardes
