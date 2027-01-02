--!strict
-- Actions de combat côté serveur. Le client n'envoie qu'une intention (quoi, orientation, point
-- visé) ; le serveur valide arme, état et recharge, puis calcule lui-même les impacts aux
-- instants lus dans les données. Il n'attend jamais les marqueurs d'animation du client.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CombatConfig = require(Shared.data.CombatConfig)
local Balance = require(Shared.data.combat.Balance)
local ProgressionData = require(Shared.data.ProgressionData)
local Bricks = require(Shared.data.combat.Bricks)
local Categories = require(Shared.data.combat.Categories)
local ComboMachine = require(Shared.logic.combat.ComboMachine)
local Hitbox = require(Shared.logic.combat.Hitbox)
local Profiles = require(Shared.logic.combat.Profiles)
local ServerConfig = require(Shared.data.ServerConfig)
local Statuts = require(Shared.logic.combat.Statuts)
local AuditLog = require(script.Parent.AuditLog)
local CombatService = require(script.Parent.CombatService)
local GameEvents = require(script.Parent.GameEvents)
local LoadoutService = require(script.Parent.LoadoutService)
local ProgressionService = require(script.Parent.ProgressionService)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)
local SuccesEnvois = require(script.Parent.SuccesEnvois)

local HEIGHT = 14 -- écart vertical maximal entre l'attaquant et sa cible
local VIEW = 240 -- distance de diffusion des effets aux autres joueurs
local GUARD_MIN_INTERVAL = 0.15 -- délai minimal entre deux changements de garde d'un joueur

type State = {
	machine: ComboMachine.Machine,
	weaponId: string?,
	token: number, -- change à chaque interruption : les impacts programmés sont alors ignorés
	busyUntil: number,
	ready: { [string]: number },
	guarding: boolean,
	guardSince: number,
	invulnerableUntil: number,
	lastCombat: number, -- dernier geste de combat ou coup reçu : l'arme reste en main ensuite
}

type Actor = {
	player: Player,
	character: Model,
	root: BasePart,
	humanoid: Humanoid,
	category: string,
	weaponId: string?,
	state: State,
}

local CombatActionService = {}

local states: { [Player]: State } = {}
local guardChanged: { [Player]: number } = {}
local random = Random.new()

-- Statuts des finishers sur les monstres : éteint tant que le drapeau `statuts` n'est pas allumé.
local STATUS_PERIOD = 0.25
local statusBoard = Statuts.new()

local function newState(): State
	return {
		machine = ComboMachine.new(),
		weaponId = nil,
		token = 0,
		busyUntil = 0,
		ready = {},
		guarding = false,
		guardSince = 0,
		invulnerableUntil = 0,
		lastCombat = os.clock(),
	}
end

local function actorOf(player: Player): Actor?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not root or not humanoid or humanoid.Health <= 0 then
		return nil
	end
	local state = states[player]
	if not state then
		state = newState()
		states[player] = state
	end
	local category = LoadoutService.weaponCategory(player)
	local weaponId = character:GetAttribute("WeaponId")
	local id = if type(weaponId) == "string" then weaponId else nil
	if state.weaponId ~= id then
		state.weaponId = id
		state.token += 1
		state.busyUntil = 0
		ComboMachine.reset(state.machine)
	end
	return {
		player = player,
		character = character,
		root = root :: BasePart,
		humanoid = humanoid,
		category = category,
		weaponId = id,
		state = state,
	}
end

-- Dégaine tout de suite ; le rengainage attend que la main atteigne le dos.
local function setSheathed(character: Model, sheathed: boolean)
	-- Rien de posé au début de la vie : le premier geste compte aussi comme un changement.
	if character:GetAttribute("Sheathed") == sheathed then
		return
	end
	character:SetAttribute("Sheathed", sheathed)
	if not sheathed then
		LoadoutService.carry(character)
		return
	end
	task.delay(Balance.sheathe.delay, LoadoutService.carry, character)
end

local function inCombat(player: Player, state: State)
	state.lastCombat = os.clock()
	local character = player.Character
	if character then
		setSheathed(character, false)
	end
end

local function direction(yaw: number): Vector3
	return Vector3.new(-math.sin(yaw), 0, -math.cos(yaw))
end

-- Envoie un événement aux joueurs proches (avec ou sans l'auteur).
local function broadcast(actor: Actor, payload: any, includeSelf: boolean)
	local origin = actor.root.Position
	for _, player in Players:GetPlayers() do
		if player == actor.player then
			if includeSelf then
				RemoteService.push(player, "CombatEvent", payload)
			end
		else
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if not root or ((root :: BasePart).Position - origin).Magnitude <= VIEW then
				RemoteService.push(player, "CombatEvent", payload)
			end
		end
	end
end

local function alive(actor: Actor, token: number): boolean
	return actor.state.token == token
		and actor.player.Character == actor.character
		and actor.humanoid.Health > 0
		and actor.root.Parent ~= nil
end

local function push(foe: CombatService.Foe, from: Vector3, distance: number)
	local offset = foe.part.Position - from
	local flat = Vector3.new(offset.X, 0, offset.Z)
	if flat.Magnitude < 0.1 then
		return
	end
	-- Les gros monstres bougent moins.
	local scale = math.min(1, 4 / math.max(1, foe.part.Size.X))
	foe.part:PivotTo(foe.part:GetPivot() + flat.Unit * distance * scale)
end

type Strike = {
	shape: any,
	units: number, -- dégâts en « coups de base »
	origin: Vector3,
	look: Vector3,
	aim: Vector3,
	knockback: number,
	stun: number,
	finisher: boolean,
	combo: boolean?, -- dernier coup d'un enchaînement d'attaques (succès)
}

local function statusesOn(): boolean
	return (ServerConfig.features :: any).statuts == true
end

local function tickStatuses()
	local now = os.clock()
	local reports = Statuts.avancer(statusBoard, now, function(foe: CombatService.Foe): boolean
		return foe.alive()
	end)
	for _, state in reports do
		local foe: CombatService.Foe = state.cible
		for _, hurt in state.degats do
			if hurt.auteur.Parent == Players and foe.alive() then
				CombatService.pulse(foe)
				foe.damage(hurt.montant, hurt.auteur)
			end
		end
		if state.lenteur > 0 and foe.alive() then
			Statuts.ralentir(foe.effects :: any, state.lenteur, now, STATUS_PERIOD * 2)
		end
	end
end

local function apply(actor: Actor, strike: Strike, targets: { CombatService.Foe })
	if #targets == 0 then
		return
	end
	-- Les qualités de la lame : tranchant (critique), poids (recul), éclat (étourdissement du coup final).
	local lame = ProgressionService.weaponEffects(actor.player)
	local critical = random:NextNumber() < Balance.critical.chance + lame.critique
	local stun = strike.stun * if strike.finisher then lame.eblouir else 1
	local base = ProgressionService.damageOf(actor.player)
		* strike.units
		* (1 + ProgressionService.destinyBonus(actor.player, "degats", actor.category))
		-- Maîtrise d'arme (drapeau `maitriseArmes`) : absent, le facteur vaut 1.
		* (1 + (tonumber(actor.player:GetAttribute("MaitriseDegats_" .. actor.category)) or 0))
		-- Blessure longue (drapeau `hospice` : l'attribut n'existe pas sinon).
		* (1 - (tonumber(actor.player:GetAttribute("BlessureLongue")) or 0))
		* ProgressionService.weaponFactor(actor.player)
	local hits = {}
	for index, foe in targets do
		if not foe.alive() then
			continue
		end
		local isCritical = critical and index == 1
		local amount = base * if isCritical then Balance.critical.multiplier else 1
		-- Éveil (drapeau `eveil`) : contre les monstres seulement ; attribut absent, rien ne change.
		if not foe.player then
			amount *= 1 + (tonumber(actor.player:GetAttribute("EveilDegats_" .. actor.category)) or 0)
		end
		-- Tir à distance sur un monstre qui n'a rien remarqué : attaque surprise, dégâts doublés.
		if strike.shape.kind == "Target" and foe.engaged and not foe.engaged() then
			amount *= Balance.surpriseMultiplier
		end
		local at = foe.part.Position
		if strike.knockback > 0 and foe.player == nil then
			push(foe, strike.origin, strike.knockback * lame.recul)
		end
		if stun > 0 then
			table.insert(
				foe.effects,
				{ type = "stun", expiresAt = os.clock() + stun, magnitude = 1 } :: any
			)
		end
		foe.damage(amount, actor.player)
		-- Drapeau `ressentiCombat` : signale au client la cible abattue par ce coup (aucun effet sur le jeu).
		local killed = (ServerConfig.features :: any).ressentiCombat == true and not foe.alive()
		pcall(SuccesEnvois.degats, actor.player, foe, amount)
		if statusesOn() and not foe.player and foe.alive() then
			Statuts.frapper(statusBoard, foe.key, foe, {
				category = actor.category,
				finisher = strike.finisher,
				boss = foe.part:GetAttribute("Boss") == true,
				now = os.clock(),
				auteur = actor.player,
				coup = ProgressionService.damageOf(actor.player),
			})
		end
		table.insert(hits, {
			position = at,
			size = foe.part.Size.X,
			amount = amount,
			critical = isCritical,
			killed = killed or nil,
		})
	end
	if strike.combo and #hits > 0 then
		pcall(SuccesEnvois.combo, actor.player, targets)
	end
	if #hits > 0 then
		broadcast(actor, {
			type = "hits",
			user = actor.player.UserId,
			category = actor.category,
			weaponId = actor.weaponId,
			finisher = strike.finisher,
			hits = hits,
		}, true)
	end
end

-- Cible d'un projectile : la plus proche du point visé, sinon la plus proche devant.
local function target(strike: Strike, candidates: { CombatService.Foe }): CombatService.Foe?
	local range = strike.shape.range or 40
	local best: CombatService.Foe? = nil
	local bestGap = Balance.aimAssist
	for _, foe in candidates do
		local offset = foe.part.Position - strike.origin
		if Vector3.new(offset.X, 0, offset.Z).Magnitude > range + foe.part.Size.X / 2 then
			continue
		end
		local gap = (foe.part.Position - strike.aim).Magnitude - foe.part.Size.X / 2
		if gap < bestGap then
			best, bestGap = foe, gap
		end
	end
	-- Pas de repli automatique : il faut que le viseur soit sur le monstre (visée manuelle).
	return best
end

local function resolve(actor: Actor, token: number, strike: Strike)
	if not alive(actor, token) then
		return
	end
	local shape = strike.shape
	local reach = (shape.range or shape.radius or 8) + (shape.offset or 0) + 2
	local center = strike.origin
	if shape.kind == "Area" then
		center = strike.aim
		reach = shape.radius
	end
	local candidates = CombatService.foesNear(center, reach, actor.player)
	local height = if shape.kind == "Area" then strike.aim.Y else strike.origin.Y

	if shape.kind == "Target" then
		local foe = target(strike, candidates)
		if not foe then
			return
		end
		-- Le projectile met du temps à arriver ; la cible a été choisie au lâcher.
		local speed = if actor.category == "arcs"
			then Balance.projectileSpeed.arrow
			elseif actor.category == "arbaletes" then Balance.projectileSpeed.bolt
			else Balance.projectileSpeed.magic
		local travel = (foe.part.Position - strike.origin).Magnitude / speed
		task.delay(travel, function()
			if actor.player.Parent and foe.alive() then
				apply(actor, strike, { foe })
			end
		end)
		return
	end

	local query = {
		x = strike.origin.X,
		z = strike.origin.Z,
		dirX = strike.look.X,
		dirZ = strike.look.Z,
		aimX = strike.aim.X,
		aimZ = strike.aim.Z,
	}
	local targets: { CombatService.Foe } = {}
	for _, foe in candidates do
		local position = foe.part.Position
		if
			math.abs(position.Y - height) <= HEIGHT
			and Hitbox.test(shape, query, position.X, position.Z, foe.part.Size.X / 2)
		then
			table.insert(targets, foe)
		end
	end
	table.sort(targets, function(a, b)
		return (a.part.Position - strike.origin).Magnitude
			< (b.part.Position - strike.origin).Magnitude
	end)
	apply(actor, strike, targets)
end

-- Point visé ramené à la portée utile.
local function aimPoint(actor: Actor, aim: Vector3, range: number): Vector3
	local origin = actor.root.Position
	local x, z = Hitbox.clampAim(origin.X, origin.Z, aim.X, aim.Z, range)
	return Vector3.new(x, math.clamp(aim.Y, origin.Y - HEIGHT, origin.Y + HEIGHT), z)
end

local function stunned(actor: Actor): boolean
	return CombatService.skills.isStunned(CombatService.effectsOf(actor.player), os.clock())
end

-- Contrôle du déplacement pendant une action (l'élan est joué par le client).
local function watchMovement(actor: Actor, expected: number, duration: number)
	local from = actor.root.Position
	task.delay(duration + 0.1, function()
		if actor.player.Character ~= actor.character or not actor.root.Parent then
			return
		end
		local moved = actor.root.Position - from
		local distance = Vector3.new(moved.X, 0, moved.Z).Magnitude
		local allowed = expected + Balance.rootMotionMargin + actor.humanoid.WalkSpeed * duration
		if distance > allowed then
			AuditLog.record("combat_displacement", {
				userId = actor.player.UserId,
				distance = math.floor(distance),
				allowed = math.floor(allowed),
			}, "warn")
		end
	end)
end

local function attack(actor: Actor, yaw: number, aim: Vector3)
	local state = actor.state
	local now = os.clock()
	if state.guarding or now < state.busyUntil - Balance.combo.tolerance then
		return
	end
	local category = Categories.get(actor.category)
	local steps = category.moveset.combo
	local index = ComboMachine.peek(
		state.machine,
		steps,
		now,
		Balance.combo.resetAfter,
		Balance.combo.tolerance
	)
	if not index then
		return
	end
	local profile = Profiles.get(actor.weaponId, category.id)
	local speed = profile.speed
	ComboMachine.commit(state.machine, steps, index, now, speed, Balance.combo.cancelAt)

	local step = steps[index]
	local data = Balance.categories[category.id]
	local token = state.token
	-- Dégâts : à cadence maximale, le combo inflige autant que l'ancienne attaque simple.
	local cycle, weights = 0, 0
	for i, other in steps do
		cycle += other.duration * if i < #steps then Balance.combo.cancelAt else 1
		weights += data.weights[i]
	end
	local autoCooldown = (CombatConfig.autoAttack[category.id] or CombatConfig.autoAttack.epees).cooldown
	local units = cycle / autoCooldown * data.weights[index] / weights / #step.hits / speed
	-- Contrepartie de la visée manuelle : +15 % de dégâts sur les attaques normales à distance.
	if data.steps[index].kind == "Target" then
		units *= Balance.rangedBonus
	end

	local shape = data.steps[index]
	local look = direction(yaw)
	local clamped = aimPoint(actor, aim, shape.range or 30)
	local finisher = step.finisher == true
	for _, at in step.hits do
		task.delay(at / speed, function()
			resolve(actor, token, {
				shape = shape,
				units = units,
				origin = actor.root.Position,
				look = look,
				aim = clamped,
				knockback = data.knockback[index],
				stun = if finisher then 0.35 else 0,
				finisher = finisher,
				combo = finisher,
			})
		end)
	end
	watchMovement(actor, math.abs(step.advance or 0), step.duration / speed)
	broadcast(actor, {
		type = "action",
		user = actor.player.UserId,
		kind = "combo",
		category = category.id,
		weaponId = actor.weaponId,
		step = index,
		speed = speed,
		yaw = yaw,
		aim = clamped,
	}, false)
end

-- Capacité ou ultime : une suite de briques jouées l'une après l'autre.
local function sequence(actor: Actor, slot: string, yaw: number, aim: Vector3)
	local state = actor.state
	local now = os.clock()
	if state.guarding or now < (state.ready[slot] or 0) or now < state.busyUntil then
		return
	end
	local category = Categories.get(actor.category)
	local profile = Profiles.get(actor.weaponId, category.id)
	local steps: any -- briques : { brick, params?, speedMult? }
	local cooldown, total
	if slot == "ultimate" then
		steps = Profiles.ultimate(actor.weaponId, category.id).steps
		cooldown, total = Balance.ultimate.cooldown, Balance.ultimate.total
	else
		local skill = category.skills[if slot == "skill1" then 1 else 2]
		if not skill then
			return
		end
		steps = skill.steps
		cooldown, total = Balance.skill.cooldown, Balance.skill.total
	end

	local family = category.moveset.family
	local speed = profile.speed
	local built = {}
	local count = 0
	for _, step in steps :: { any } do
		local brick = Bricks.build(family, step.brick, step.params)
		table.insert(built, {
			brick = brick,
			params = step.params or {},
			name = step.brick,
			speed = speed * (step.speedMult or 1),
		})
		count += #brick.hits
	end

	state.ready[slot] = now + cooldown
	state.token += 1
	ComboMachine.reset(state.machine)
	local token = state.token
	local look = direction(yaw)
	local origin = actor.root.Position
	local offset = 0 -- secondes écoulées depuis le début de la suite
	local travel = 0
	local relayed = aimPoint(actor, aim, 36) -- visée recalée, diffusée aux autres joueurs
	for _, item in built do
		local brick = item.brick
		if brick.move then
			travel += math.abs(brick.move.distance)
		end
		for _, hit in brick.hits do
			local shape: { [string]: any } = table.clone(Balance.bricks[hit.kind] :: any)
			for field in shape do
				local value = item.params[field]
				if type(value) == "number" then
					shape[field] = value
				end
			end
			local clamped = aimPoint(actor, aim, shape.range or 36)
			relayed = clamped
			local dash = shape.behind == true
			if dash then
				shape.range = (brick.move and brick.move.distance or 12) + 5
			end
			task.delay(offset + hit.t / item.speed, function()
				resolve(actor, token, {
					shape = shape,
					units = total / count,
					-- Une taille en ruée couvre le chemin parcouru depuis le départ.
					origin = if dash then origin else actor.root.Position,
					look = look,
					aim = clamped,
					knockback = if slot == "ultimate" then 3 else 1,
					stun = if slot == "ultimate" then 0.5 else 0.2,
					finisher = slot == "ultimate",
				})
			end)
		end
		offset += brick.duration / item.speed
	end
	state.busyUntil = now + offset * 0.9
	watchMovement(actor, travel, offset)

	local sent = {}
	for index, item in built do
		sent[index] = { brick = item.name, params = item.params, speed = item.speed }
	end
	broadcast(actor, {
		type = "action",
		user = actor.player.UserId,
		kind = slot,
		category = category.id,
		weaponId = actor.weaponId,
		steps = sent,
		speed = speed,
		yaw = yaw,
		aim = relayed,
	}, false)
	RemoteService.push(
		actor.player,
		"CombatEvent",
		{ type = "cooldown", slot = slot, duration = cooldown }
	)
end

local function dodge(actor: Actor, yaw: number, way: string, roll: boolean)
	local state = actor.state
	local now = os.clock()
	if now < (state.ready.dodge or 0) then
		return
	end
	-- Arbre de la marque : l'esquive revient plus vite (ou plus lentement, selon la clef).
	local cooldown = Balance.dodge.cooldown
		* (1 - (tonumber(actor.player:GetAttribute("ArbreEsquive")) or 0))
	state.ready.dodge = now + cooldown
	state.invulnerableUntil = now + Balance.dodge.invulnerable
	state.token += 1
	state.busyUntil = now + Balance.dodge.duration
	state.guarding = false
	ComboMachine.reset(state.machine)
	watchMovement(actor, Balance.dodge.maxDistance, 0.35)
	broadcast(actor, {
		type = "action",
		user = actor.player.UserId,
		kind = if roll then "roll" else "dodge",
		category = actor.category,
		weaponId = actor.weaponId,
		direction = way,
		yaw = yaw,
	}, false)
	RemoteService.push(
		actor.player,
		"CombatEvent",
		{ type = "cooldown", slot = "dodge", duration = cooldown }
	)
end

local function guard(actor: Actor, on: boolean, yaw: number)
	local state = actor.state
	local family = Categories.get(actor.category).moveset.family
	if family == "bow" or family == "crossbow" then
		if on then
			dodge(actor, yaw, "front", true)
		end
		return
	end
	if state.guarding == on then
		return
	end
	local now = os.clock()
	local last = guardChanged[actor.player]
	-- Seule la mise en garde est limitée : le relâchement passe toujours,
	-- sinon un appui très court laisserait le serveur en garde.
	if on and last and now - last < GUARD_MIN_INTERVAL then
		return
	end
	guardChanged[actor.player] = now
	state.guarding = on
	if on then
		state.guardSince = os.clock()
		state.token += 1
		state.busyUntil = 0
		ComboMachine.reset(state.machine)
	end
	broadcast(actor, {
		type = "action",
		user = actor.player.UserId,
		kind = "guard",
		category = actor.category,
		weaponId = actor.weaponId,
		active = on,
		yaw = yaw,
	}, false)
end

local function onIntent(
	player: Player,
	action: string,
	yaw: number,
	x: number,
	y: number,
	z: number,
	way: string
)
	local actor = actorOf(player)
	if not actor then
		return
	end
	if action == "guardStop" then
		guard(actor, false, yaw)
		return
	end
	if stunned(actor) then
		return
	end
	inCombat(player, actor.state)
	local aim = Vector3.new(x, y, z)
	if action == "attack" then
		attack(actor, yaw, aim)
		pcall(GameEvents.quest, player, "attacked")
	elseif action == "skill1" or action == "skill2" or action == "ultimate" then
		sequence(actor, action, yaw, aim)
		pcall(GameEvents.quest, player, "skillUsed")
	elseif action == "dodge" then
		dodge(actor, yaw, way, false)
		pcall(GameEvents.quest, player, "dodged")
	elseif action == "guardStart" then
		guard(actor, true, yaw)
	end
end

-- Coup reçu : esquive, parade ou garde.
local function defend(player: Player, source: { part: BasePart, effects: any }?): number
	local state = states[player]
	if not state then
		state = newState()
		states[player] = state
	end
	inCombat(player, state)
	local now = os.clock()
	if now < state.invulnerableUntil then
		pcall(SuccesEnvois.esquive, player, source, state.invulnerableUntil)
		if (ServerConfig.features :: any).ressentiCombat == true then
			RemoteService.push(player, "CombatEvent", { type = "dodged" })
		end
		return 0
	end
	if not state.guarding then
		return 1
	end
	local reduction = math.clamp(
		Balance.guard.reduction + (tonumber(player:GetAttribute("ArbreGarde")) or 0),
		0,
		0.9
	)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not root or not source then
		return 1 - reduction
	end
	local offset = source.part.Position - (root :: BasePart).Position
	local flat = Vector3.new(offset.X, 0, offset.Z)
	if flat.Magnitude > 0.5 and (root :: BasePart).CFrame.LookVector:Dot(flat.Unit) < -0.2 then
		return 1
	end
	local parried = now - state.guardSince <= Balance.guard.parryWindow
	if parried then
		pcall(SuccesEnvois.parade, player, source, state.guardSince)
		table.insert(
			source.effects,
			{ type = "stun", expiresAt = now + Balance.guard.parryStun, magnitude = 1 }
		)
	end
	RemoteService.push(
		player,
		"CombatEvent",
		{ type = "blocked", parry = parried, position = source.part.Position }
	)
	return if parried then 0 else 1 - reduction
end

-- Arbre de la marque (Esprit) : un peu de vie rendue hors combat ; une clef en garde une part en combat.
local function regenerate(player: Player, state: State, elapsed: number)
	local rate = tonumber(player:GetAttribute("ArbreRegen"))
	if rate == nil then
		return
	end
	local rules = ProgressionData.arbre.regen
	if os.clock() - state.lastCombat < rules.delai then
		rate *= tonumber(player:GetAttribute("ArbreRegenCombat")) or 0
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid and rate > 0 and humanoid.Health < humanoid.MaxHealth then
		local units = CombatService.healthPool(player) * rate * elapsed / rules.periode
		CombatService.heal(player, humanoid, units)
	end
end

function CombatActionService.start()
	RemoteService.on("CombatIntent", onIntent :: any)
	CombatService.setDefense(defend)
	Players.PlayerRemoving:Connect(function(player: Player)
		states[player] = nil
		guardChanged[player] = nil
	end)
	local function watch(player: Player)
		player.CharacterAdded:Connect(function()
			states[player] = nil
		end)
	end
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	local elapsed, statusElapsed = 0, 0
	RunService.Heartbeat:Connect(function(dt: number)
		statusElapsed += dt
		if statusElapsed >= STATUS_PERIOD then
			statusElapsed = 0
			-- Sans statut posé (drapeau éteint), la table est vide : rien à faire.
			tickStatuses()
		end
		elapsed += dt
		if elapsed < 0.5 then
			return
		end
		local step = elapsed
		elapsed = 0
		local now = os.clock()
		for _, player in Players:GetPlayers() do
			local character = player.Character
			if not character then
				continue
			end
			local state = states[player]
			if not state then
				state = newState()
				states[player] = state
			end
			regenerate(player, state, step)
			if not state.guarding and now - state.lastCombat >= Balance.sheathe.after then
				setSheathed(character, true)
			end
		end
	end)
end

return CombatActionService
