--!strict
-- Combat d'un boss de donjon (logique pure) : phases (BossPhases), annonces au sol (BossTelegraphPlan), coups
-- (Telegraph), déplacement et chancellement. Le temps et les positions viennent de l'appelant, qui applique les
-- évènements rendus.
--
-- Une seule attaque à la fois, toujours annoncée par un geste, un son et une zone au sol ; puis un temps mort où le
-- boss est vulnérable. Une attaque marquée `parry` se pare : l'appelant signale la parade par `stagger`.

local function sibling(name: string): any
	return (require :: any)(
		if game ~= nil
			then game:GetService("ReplicatedStorage")
				:WaitForChild("Shared")
				:WaitForChild("logic")
				:WaitForChild(name)
			else `./{name}`
	)
end
local BossPhases = sibling("BossPhases")
local BossScaling = sibling("BossScaling")
local BossTelegraphPlan = sibling("BossTelegraphPlan")
local Telegraph = sibling("Telegraph")

export type Point = { x: number, z: number }
export type Target = { userId: number, x: number, z: number }
export type Event = { kind: string, [string]: any }
export type Fight = {
	def: any,
	machine: any,
	health: number,
	maxHealth: number,
	soloHealth: number,
	players: number,
	damageMul: number,
	state: string, -- paisible, eveille, calme
	x: number,
	z: number,
	dirX: number,
	dirZ: number,
	bounds: { minX: number, maxX: number, minZ: number, maxZ: number }?,
	readyAt: number,
	cursor: number,
	turn: number,
	zones: { any }, -- zones annoncées qui n'ont pas encore frappé
	skill: any?,
	lastTick: number,
}

local DungeonBoss = {}

-- Laisse le temps de voir la bête se lever avant la première annonce.
local WAKE_SECONDS = 3
-- Une parade réussie ouvre la garde du boss ce temps-là.
DungeonBoss.PARRY_STAGGER = 2.5
-- Part maximale des PV qu'un coup de boss peut retirer.
local MAX_HIT = 0.6
-- Le boss s'arrête à cette distance de sa cible.
local KEEP_DISTANCE = 14

export type Options = {
	players: number,
	health: number, -- PV pour un joueur seul
	damage: number, -- multiplicateur de difficulté
	x: number,
	z: number,
	bounds: { minX: number, maxX: number, minZ: number, maxZ: number }?,
}

function DungeonBoss.new(def: any, options: Options, now: number): Fight
	local factors = BossScaling.factors(options.players)
	local health = math.max(1, math.floor(options.health * factors.hpMul + 0.5))
	return {
		def = def,
		machine = BossPhases.new({ id = def.id, phases = def.phases }),
		health = health,
		maxHealth = health,
		soloHealth = options.health,
		players = options.players,
		damageMul = options.damage,
		state = "paisible",
		x = options.x,
		z = options.z,
		dirX = 0,
		dirZ = -1,
		bounds = options.bounds,
		readyAt = now,
		cursor = 0,
		turn = 0,
		zones = {},
		skill = nil,
		lastTick = now,
	}
end

function DungeonBoss.wake(fight: Fight, now: number): { Event }
	if fight.state ~= "paisible" then
		return {}
	end
	fight.state = "eveille"
	fight.readyAt = now + WAKE_SECONDS
	fight.lastTick = now
	return {
		{ kind = "reveil" },
		{ kind = "phase", phase = 1, text = fight.def.phases[1].announce },
	}
end

-- Un joueur quitte le combat pour de bon : le boss s'allège. Il ne se renforce jamais en cours de route.
function DungeonBoss.lighten(fight: Fight, players: number)
	local count = math.max(1, players)
	if count >= fight.players then
		return
	end
	local ratio = fight.health / fight.maxHealth
	fight.players = count
	fight.maxHealth =
		math.max(1, math.floor(fight.soloHealth * BossScaling.factors(count).hpMul + 0.5))
	fight.health = math.max(1, math.floor(fight.maxHealth * ratio + 0.5))
end

-- Dégâts reçus. Renvoie les PV vraiment retirés et les évènements. Le boss n'est jamais tué ici : il se calme.
function DungeonBoss.hurt(fight: Fight, amount: number, now: number): (number, { Event })
	if type(amount) ~= "number" or amount ~= amount or amount <= 0 or fight.state == "calme" then
		return 0, {}
	end
	if fight.state == "paisible" then
		-- Le premier coup réveille, il ne blesse pas.
		return 0, DungeonBoss.wake(fight, now)
	end
	if fight.machine:modifiers(now).damageTaken <= 0 then
		return 0, {}
	end
	local floorHealth = math.max(1, math.ceil(fight.maxHealth * (fight.def.calmAt or 0)))
	local taken = math.min(math.floor(amount + 0.5), fight.health - floorHealth)
	fight.health -= math.max(0, taken)
	if fight.health <= floorHealth then
		fight.state = "calme"
		fight.zones = {}
		fight.skill = nil
		return math.max(0, taken), { { kind = "calme" } }
	end
	local events: { Event } = {}
	for _, event in fight.machine:onHealth(fight.health / fight.maxHealth, now) do
		-- Nouvelle phase : les zones en attente s'effacent, personne n'est frappé pendant l'annonce.
		fight.zones = {}
		fight.skill = nil
		fight.readyAt = math.max(fight.readyAt, event.endsAt + 0.5)
		table.insert(events, { kind = "phase", phase = event.phase, text = event.text })
	end
	return math.max(0, taken), events
end

-- Parade ou étourdissement : l'attaque en cours est coupée, le boss reste ouvert `seconds` secondes.
function DungeonBoss.stagger(fight: Fight, now: number, seconds: number?): { Event }
	if fight.state ~= "eveille" then
		return {}
	end
	local length = seconds or DungeonBoss.PARRY_STAGGER
	fight.zones = {}
	fight.skill = nil
	fight.readyAt = math.max(fight.readyAt, now + length)
	return { { kind = "chancelle", seconds = length } }
end

local function face(fight: Fight, target: Target): number
	local dx, dz = target.x - fight.x, target.z - fight.z
	local length = math.sqrt(dx * dx + dz * dz)
	if length > 0.1 then
		fight.dirX, fight.dirZ = dx / length, dz / length
	end
	return length
end

local function move(fight: Fight, distance: number, dt: number)
	local travel = math.min((fight.def.speed or 0) * dt, math.max(0, distance - KEEP_DISTANCE))
	fight.x += fight.dirX * travel
	fight.z += fight.dirZ * travel
	local bounds = fight.bounds
	if bounds ~= nil then
		fight.x = math.clamp(fight.x, bounds.minX, bounds.maxX)
		fight.z = math.clamp(fight.z, bounds.minZ, bounds.maxZ)
	end
end

local function announce(fight: Fight, target: Target, now: number): Event?
	local names = fight.machine:currentAttacks()
	fight.cursor += 1
	local skill = fight.def.skills[names[(fight.cursor - 1) % #names + 1]]
	local plan = BossTelegraphPlan.build(skill, fight.machine.index, {
		boss = { x = fight.x, z = fight.z },
		target = { x = target.x, z = target.z },
		forward = { x = fight.dirX, z = fight.dirZ },
	}, now, skill.danger)
	if plan == nil then
		return nil
	end
	fight.skill = skill
	fight.zones = table.clone(plan.zones)
	local modifiers = fight.machine:modifiers(now)
	local rest = fight.def.rest[fight.machine.index] or 2
	fight.readyAt = plan.endsAt + rest / modifiers.attackSpeed
	return {
		kind = "annonce",
		skill = skill.id,
		name = skill.name,
		gesture = skill.gesture,
		sound = skill.sound,
		parry = skill.parry == true,
		danger = plan.danger,
		startedAt = now,
		endsAt = plan.endsAt,
		zones = plan.zones,
	}
end

-- Un battement. `targets` : joueurs debout dans la salle. Les coups visent la position à l'instant de l'impact.
function DungeonBoss.tick(fight: Fight, now: number, targets: { Target }): { Event }
	local events: { Event } = {}
	local dt = math.clamp(now - fight.lastTick, 0, 0.5)
	fight.lastTick = now
	if fight.state ~= "eveille" then
		return events
	end
	for _, event in fight.machine:onTick(now, 0) do
		if event.kind == "enrage" then
			table.insert(events, { kind = "colere" })
		end
	end
	-- Zones arrivées à terme.
	local waiting: { any } = {}
	for _, zone in fight.zones do
		if now < zone.startedAt + zone.windup then
			table.insert(waiting, zone)
			continue
		end
		local skill = fight.skill
		local hits: { number } = {}
		for _, target in targets do
			if Telegraph.contains(zone.shape, target) then
				table.insert(hits, target.userId)
			end
		end
		table.insert(events, {
			kind = "coup",
			skill = skill.id,
			parry = skill.parry == true,
			push = skill.push,
			hits = hits,
			damage = math.min(
				MAX_HIT,
				skill.damage
					* fight.damageMul
					* BossScaling.factors(fight.players).damageMul
					* fight.machine:modifiers(now).damageDealt
			),
		})
	end
	fight.zones = waiting
	if #targets == 0 then
		return events
	end
	-- Chacun son tour d'être visé : le boss ne s'acharne pas sur le plus proche.
	local target = targets[fight.turn % #targets + 1]
	if #fight.zones == 0 then
		local distance = face(fight, target)
		if now >= fight.readyAt then
			local event = announce(fight, target, now)
			if event ~= nil then
				event.targetId = target.userId
				table.insert(events, event)
			end
			fight.turn += 1
		else
			move(fight, distance, dt)
		end
	end
	return events
end

return DungeonBoss
