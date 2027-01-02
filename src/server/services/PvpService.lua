--!strict
-- Combat entre joueurs (PD §14.1 et §14.2). Les zones passent AVANT les dégâts : `PvpService.canHurt` est la seule
-- porte, redemandée à l'instant de chaque coup (projectile en vol, brûlure). Sans le drapeau `pvp`, ou avant
-- `start`, personne ne peut blesser personne. Les règles sont dans logic/Pvp et logic/CombatLogout.
--
-- Branchements : CombatService.setPlayerFoes (cibles humaines), DeathService (mort et fuite), CrimeService (crime,
-- prime), PlayerService.setHolder et setReclaimer (le corps reste 20 secondes quand on part en plein combat).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ArmorDefense = require(Shared.logic.ArmorDefense)
local CombatLogout = require(Shared.logic.CombatLogout)
local Crime = require(Shared.logic.Crime)
local DuelRules = require(Shared.logic.DuelRules)
local Prison = require(Shared.logic.Prison)
local Pvp = require(Shared.logic.Pvp)
local ArmorData = require(Shared.data.ArmorData)
local CombatConfig = require(Shared.data.CombatConfig)
local PvpData = require(Shared.data.PvpData)
local ServerConfig = require(Shared.data.ServerConfig)
local AuditLog = require(script.Parent.AuditLog)
local CombatService = require(script.Parent.CombatService)
local CrimeService = require(script.Parent.CrimeService)
local DeathService = require(script.Parent.DeathService)
local PlayerService = require(script.Parent.PlayerService)
local PrisonService = require(script.Parent.PrisonService)
local ProgressionService = require(script.Parent.ProgressionService)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)

export type Deps = {
	getData: ((player: Player) -> any)?,
	now: (() -> number)?,
	onRoad: ((x: number, z: number) -> boolean)?,
	groupOf: ((userId: number) -> any)?,
	-- Identifiant de l'adversaire de duel, ou nil (aucun service de duel pour l'instant).
	duelOf: ((userId: number) -> number?)?,
}

type Aggressor = { userId: number, level: number, crime: boolean, at: number }
type Held = {
	player: Player,
	data: any,
	release: () -> (),
	model: Model,
	root: BasePart,
	partyId: any,
	name: string,
}

local PvpService = {}

local VERTICAL = 30

local deps: Deps = {}
local started = false
local ledger: Pvp.Aggression = {}
local logout = CombatLogout.new()

-- État de session, par identifiant.
local hostile: { [number]: boolean } = {}
local arrivedAt: { [number]: number } = {}
local enteredAt: { [number]: number } = {}
local zones: { [number]: string } = {}
local aggressors: { [number]: Aggressor } = {}
local incoming: { [number]: { any } } = {}
local shown: { [number]: string } = {}
local refusedAt: { [number]: number } = {}
local held: { [number]: Held } = {}
local returning: { [number]: number } = {}
local fallen: { [Model]: boolean } = setmetatable({}, { __mode = "k" }) :: any

local function currentTime(): number
	local now = deps.now
	return if now then now() else os.clock()
end

local function enabled(): boolean
	return started and ServerConfig.features.pvp == true
end

local function dataOf(player: Player): any
	local getData = deps.getData
	return getData and getData(player)
end

local function aliveParts(player: Player): (BasePart?, Humanoid?)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if root == nil or humanoid == nil or humanoid.Health <= 0 then
		return nil, nil
	end
	return root :: BasePart, humanoid
end

local function groupOf(userId: number): any
	local lookup = deps.groupOf
	return lookup and lookup(userId)
end

local function onRoadAt(x: number, z: number): boolean
	local lookup = deps.onRoad
	return lookup ~= nil and lookup(x, z) == true
end

-- Zone du joueur, et l'instant où il a quitté un lieu sûr.
local function observe(userId: number, x: number, z: number): (string, boolean)
	local road = onRoadAt(x, z)
	local zone = Pvp.zoneAt(x, z, road)
	if zones[userId] == "sure" and zone ~= "sure" then
		enteredAt[userId] = currentTime()
	end
	zones[userId] = zone
	return zone, road
end

local function fighterOf(player: Player): Pvp.Fighter?
	local data = dataOf(player)
	local root, humanoid = aliveParts(player)
	if data == nil or root == nil or humanoid == nil then
		return nil
	end
	local userId = player.UserId
	local x, z = root.Position.X, root.Position.Z
	local _, road = observe(userId, x, z)
	local duelOf = deps.duelOf
	return {
		userId = userId,
		level = data.level,
		x = x,
		z = z,
		health = humanoid.Health,
		partyId = groupOf(userId),
		guildId = data.guildId,
		crime = Crime.read(data).state,
		hostile = hostile[userId] == true,
		arrivedAt = arrivedAt[userId],
		enteredAt = enteredAt[userId],
		onRoad = road,
		duelWith = duelOf and duelOf(userId),
	}
end

-- La porte : (vrai, nil, info) ou (faux, raison). Raisons de Pvp.canHit, plus « disabled ».
function PvpService.canHurt(attacker: Player, target: Player): (boolean, string?, Pvp.Info?)
	if not enabled() then
		return false, "disabled"
	end
	local a, v = fighterOf(attacker), fighterOf(target)
	if a == nil or v == nil then
		return false, "invalid"
	end
	return Pvp.canHit(a, v, { now = currentTime(), aggression = ledger })
end

local function bodyFighter(userId: number): Pvp.Fighter?
	local entry = held[userId]
	local body = entry and CombatLogout.body(logout, userId, currentTime())
	if entry == nil or body == nil then
		return nil
	end
	local x, z = entry.root.Position.X, entry.root.Position.Z
	return {
		userId = userId,
		level = body.level,
		x = x,
		z = z,
		health = body.health,
		partyId = entry.partyId,
		guildId = entry.data.guildId,
		crime = Crime.read(entry.data).state,
		onRoad = onRoadAt(x, z),
	}
end

local function canHurtBody(attacker: Player, userId: number): (boolean, string?, Pvp.Info?)
	local a, v = fighterOf(attacker), bodyFighter(userId)
	if not enabled() or a == nil or v == nil then
		return false, "invalid"
	end
	return Pvp.canHit(a, v, { now = currentTime(), aggression = ledger })
end

function PvpService.inCombat(player: Player): boolean
	return CombatLogout.inCombat(logout, player.UserId, currentTime())
end

-- L'écran : envoyé seulement quand quelque chose change, ou pour dire un refus.
local function pushState(player: Player, refusal: string?)
	local userId = player.UserId
	local root = aliveParts(player)
	local zone = if root
		then (observe(userId, root.Position.X, root.Position.Z))
		else zones[userId] or "sure"
	local attack, fighting = hostile[userId] == true, PvpService.inCombat(player)
	local signature = `{zone}/{attack}/{fighting}`
	if refusal == nil and shown[userId] == signature then
		return
	end
	shown[userId] = signature
	RemoteService.push(player, "PvpState", {
		zone = zone,
		hostile = attack,
		inCombat = fighting,
		refusal = refusal,
	})
end

function PvpService.setHostile(player: Player, value: boolean)
	if not started then
		return
	end
	hostile[player.UserId] = value == true
	pushState(player)
end

-- À appeler après un voyage : 60 secondes de protection (l'apparition du personnage le fait déjà).
function PvpService.arrived(player: Player)
	arrivedAt[player.UserId] = currentTime()
end

-- Mort de la main d'un joueur ----------------------------------------------------

local function presentData(userId: number): (any, Player?)
	local player = Players:GetPlayerByUserId(userId)
	if player then
		return dataOf(player), player
	end
	local entry = held[userId]
	return entry and entry.data, nil
end

local function witnessesOf(
	killer: Player?,
	killerId: number,
	victimId: number,
	where: Vector3
): number
	local others = {}
	for _, player in Players:GetPlayers() do
		local root = aliveParts(player)
		local data = dataOf(player)
		if root then
			table.insert(others, {
				userId = player.UserId,
				x = root.Position.X,
				z = root.Position.Z,
				partyId = groupOf(player.UserId),
				guildId = data and data.guildId,
			})
		end
	end
	local data = killer and dataOf(killer)
	local attacker = {
		userId = killerId,
		x = where.X,
		z = where.Z,
		partyId = groupOf(killerId),
		guildId = data and data.guildId,
	}
	local victim = { userId = victimId, x = where.X, z = where.Z }
	return #Crime.witnesses(attacker, victim, others)
end

-- Crime et prime d'une mise à mort. La peine de la victime est comptée par DeathService.
local function killed(
	killerId: number,
	victimId: number,
	victimData: any,
	victimPlayer: Player?,
	crime: boolean,
	where: Vector3
)
	local killerData, killer = presentData(killerId)
	logout.fought[victimId] = nil
	aggressors[victimId] = nil
	if crime then
		local witnesses = witnessesOf(killer, killerId, victimId, where)
		CrimeService.murder(killer, killerData, victimId, witnesses)
	end
	if killer and victimData then
		CrimeService.claim(killer, victimData, {
			userId = victimId,
			level = victimData.level,
			partyId = groupOf(victimId),
			guildId = victimData.guildId,
		}, victimPlayer)
		if victimPlayer and Crime.read(victimData).state == "prison" then
			-- Le personnage mort sera replacé à sa réapparition ; la cellule est déjà réservée.
			PrisonService.place(victimPlayer)
		elseif victimPlayer == nil then
			-- Pris alors qu'il est parti : sa peine court dès maintenant.
			Prison.stamp(victimData, os.time())
		end
	end
end

-- DeathService demande qui achève un joueur mort en plein combat sans coup mortel (saut dans le vide, départ).
local function contested(victim: Player): (number?, number?)
	local last = aggressors[victim.UserId]
	if last == nil or not PvpService.inCombat(victim) then
		return nil, nil
	end
	local data = dataOf(victim)
	local character = victim.Character
	if character and not fallen[character] then
		fallen[character] = true
		killed(last.userId, victim.UserId, data, victim, last.crime, character:GetPivot().Position)
	end
	return last.userId, last.level
end

-- Ce que tout coup accepté change, avant les dégâts.
local function engage(attacker: Player, victimId: number, info: Pvp.Info)
	if info.duel then
		return
	end
	local now = currentTime()
	CombatLogout.touch(logout, attacker.UserId, now)
	CombatLogout.touch(logout, victimId, now)
	Pvp.record(ledger, attacker.UserId, victimId, now)
	aggressors[victimId] = {
		userId = attacker.UserId,
		level = dataOf(attacker).level,
		crime = info.crime,
		at = now,
	}
	if info.crime then
		CrimeService.aggression(attacker)
	end
end

local function strike(attacker: Player, target: Player, amount: number)
	local ok, _, info = PvpService.canHurt(attacker, target)
	if not ok or info == nil then
		return
	end
	local root, humanoid = aliveParts(target)
	local from = aliveParts(attacker)
	if root == nil or humanoid == nil or from == nil then
		return
	end
	engage(attacker, target.UserId, info)
	local where = root.Position
	local fraction = amount / CombatService.healthPool(target) * DuelRules.pvpFactor()
	CombatService.hitPlayer(
		target,
		humanoid,
		fraction,
		{ part = from, effects = CombatService.effectsOf(attacker) },
		-- Un duel ne tue jamais.
		{ attacker = attacker, floor = if info.duel then 1 else nil }
	)
	local character = target.Character
	if humanoid.Health <= 0 and character and not fallen[character] then
		fallen[character] = true
		DeathService.reportPlayerKill(target, attacker.UserId, dataOf(attacker).level)
		killed(attacker.UserId, target.UserId, dataOf(target), target, info.crime, where)
	end
	pushState(attacker)
	pushState(target)
end

-- Le corps d'un joueur parti en plein combat ------------------------------------

local function closeBody(userId: number)
	local entry = held[userId]
	if entry == nil then
		return
	end
	held[userId] = nil
	logout.bodies[userId] = nil
	entry.model:Destroy()
	local ok, err = (pcall :: any)(entry.release)
	if not ok then
		AuditLog.record("pvp_release_error", { userId = userId, error = tostring(err) }, "warn")
	end
end

local function strikeBody(attacker: Player, userId: number, amount: number)
	local ok, _, info = canHurtBody(attacker, userId)
	local entry = held[userId]
	local body = CombatLogout.body(logout, userId, currentTime())
	if not ok or info == nil or entry == nil or body == nil then
		return
	end
	engage(attacker, userId, info)
	local pool = ProgressionService.referenceDamage(body.level) * CombatConfig.playerHealthInHits
	local fraction = amount
		/ pool
		* DuelRules.pvpFactor()
		* (1 - ArmorDefense.reduction(entry.data, ArmorData.piece))
	if CombatLogout.hit(logout, userId, fraction, currentTime()) ~= "dead" then
		return
	end
	local where = entry.root.Position
	DeathService.settleBody(userId, entry.data, attacker.UserId, dataOf(attacker).level)
	killed(attacker.UserId, userId, entry.data, nil, info.crime, where)
	AuditLog.record("pvp_body_killed", { userId = userId, killer = attacker.UserId })
	closeBody(userId)
end

local function forget(userId: number)
	for _, map in
		{ hostile, arrivedAt, enteredAt, zones, shown, refusedAt, incoming } :: { { [number]: any } }
	do
		map[userId] = nil
	end
end

-- PlayerService : garde le profil ouvert et laisse le corps. Vrai si `release` sera appelé plus tard.
local function hold(player: Player, release: () -> ()): boolean
	local userId = player.UserId
	local data = dataOf(player)
	local character = player.Character
	local root, humanoid = aliveParts(player)
	local body = nil
	if enabled() and data ~= nil and root and humanoid and character then
		local health = humanoid.Health / math.max(1, humanoid.MaxHealth)
		body = CombatLogout.leave(logout, userId, currentTime(), health, data.level)
	end
	local partyId = groupOf(userId)
	forget(userId)
	if body == nil or character == nil then
		logout.fought[userId] = nil
		return false
	end
	character.Archivable = true
	local model = character:Clone()
	local copy = model:FindFirstChild("HumanoidRootPart") :: BasePart
	copy.Anchored = true
	model.Name = "Corps_" .. player.Name
	model.Parent = Workspace
	held[userId] = {
		player = player,
		data = data,
		release = release,
		model = model,
		root = copy,
		partyId = partyId,
		name = player.Name,
	}
	AuditLog.record("pvp_body_left", { userId = userId })
	return true
end

-- PlayerService : avant de charger le profil d'un revenant, on retire le corps et on ferme l'ancien.
local function reclaim(userId: number)
	if held[userId] == nil then
		return
	end
	local health = CombatLogout.rejoin(logout, userId, currentTime())
	if health then
		returning[userId] = health
	end
	closeBody(userId)
end

-- Cibles humaines ----------------------------------------------------------------

local function effectsFor(userId: number): { any }
	local effects = incoming[userId]
	if effects == nil then
		effects = {}
		incoming[userId] = effects
	end
	return effects :: { any }
end

local function reaches(part: BasePart, position: Vector3, radius: number): boolean
	local offset = part.Position - position
	return Vector3.new(offset.X, 0, offset.Z).Magnitude <= radius + part.Size.X / 2
		and math.abs(offset.Y) <= VERTICAL
end

local function foes(attacker: Player, position: Vector3, radius: number): { CombatService.Foe }
	local list: { CombatService.Foe } = {}
	if not enabled() then
		return list
	end
	local function add(
		userId: number,
		part: BasePart,
		player: Player,
		alive: () -> boolean,
		struck: (amount: number, from: Player) -> ()
	)
		local effects = effectsFor(userId)
		table.insert(list, {
			-- Effets à part : un étourdissement posé de l'extérieur n'atteint pas le joueur.
			key = effects,
			effects = effects,
			part = part,
			player = player,
			alive = alive,
			damage = function() end,
			struck = struck,
		})
	end
	for _, target in Players:GetPlayers() do
		local root = aliveParts(target)
		if target == attacker or root == nil or not reaches(root, position, radius) then
			continue
		end
		local ok, reason = PvpService.canHurt(attacker, target)
		if ok then
			add(target.UserId, root, target, function()
				return aliveParts(target) ~= nil
			end, function(amount, from)
				strike(from, target, amount)
			end)
		elseif hostile[attacker.UserId] and reason ~= "invalid" and reason ~= "dead" then
			local now = currentTime()
			if now - (refusedAt[attacker.UserId] or -math.huge) >= PvpData.refusalSeconds then
				refusedAt[attacker.UserId] = now
				pushState(attacker, reason)
			end
		end
	end
	for userId, entry in held do
		if reaches(entry.root, position, radius) and canHurtBody(attacker, userId) then
			add(userId, entry.root, entry.player, function()
				return held[userId] == entry
			end, function(amount, from)
				strikeBody(from, userId, amount)
			end)
		end
	end
	return list
end

-- Cycle de vie -----------------------------------------------------------------

local function onCharacter(player: Player, character: Model)
	local userId = player.UserId
	arrivedAt[userId] = currentTime()
	logout.fought[userId] = nil
	aggressors[userId], incoming[userId], zones[userId], enteredAt[userId] = nil, nil, nil, nil
	local health = returning[userId]
	if health then
		returning[userId] = nil
		task.defer(function()
			local humanoid = character:FindFirstChildOfClass("Humanoid")
			if humanoid then
				humanoid.Health = humanoid.MaxHealth * health
			end
		end)
	end
end

local function watch(player: Player)
	player.CharacterAdded:Connect(function(character: Model)
		onCharacter(player, character)
	end)
	if player.Character then
		onCharacter(player, player.Character)
	end
end

local function step()
	local now = currentTime()
	for _, userId in CombatLogout.expire(logout, now) do
		closeBody(userId)
	end
	Pvp.prune(ledger, now)
	for _, player in Players:GetPlayers() do
		pushState(player)
	end
end

local function defaults()
	if deps.getData == nil then
		local DataService = require(script.Parent.Parent.persistence.DataService)
		deps.getData = DataService.get
	end
	if deps.onRoad == nil then
		deps.onRoad = Pvp.roadFinder(require(Shared.data.carte.Routes) :: any)
	end
	if deps.groupOf == nil and ServerConfig.features.social then
		local PartyService = require(script.Parent.PartyService)
		deps.groupOf = PartyService.groupIdOf
	end
end

function PvpService.isStarted(): boolean
	return started
end

function PvpService.start(injected: Deps?)
	if started or ServerConfig.features.pvp ~= true then
		return
	end
	deps = if injected then table.clone(injected) else {}
	defaults()
	started = true

	RemoteService.on("PvpSetHostile", PvpService.setHostile)
	CombatService.setPlayerFoes(foes)
	DeathService.setContested(contested)
	CrimeService.setInCombat(PvpService.inCombat)
	local holding = PlayerService :: any
	if holding.setHolder and holding.setReclaimer then
		holding.setHolder(hold)
		holding.setReclaimer(reclaim)
	else
		AuditLog.record("pvp_no_holder", {}, "warn")
		PlayerService.onLeaving(function(player: Player)
			forget(player.UserId)
		end)
	end
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	game:BindToClose(function()
		for userId in table.clone(held) do
			closeBody(userId)
		end
	end)
	task.spawn(function()
		while started do
			task.wait(PvpData.watchSeconds)
			local ok, err = (pcall :: any)(step)
			if not ok then
				AuditLog.record("pvp_watch_error", { error = tostring(err) }, "warn")
			end
		end
	end)
	AuditLog.record("pvp_ready", {})
end

return PvpService
