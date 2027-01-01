--!strict
-- Crime, amendes, primes et chasseurs (PD §14.3). Les règles sont dans logic/Crime et logic/Bounty. Le client ne
-- demande que des gestes ; le lieu, le droit et le prix sont vérifiés ici. PvpService annonce les agressions.
--
-- Guichets : les gardes sont en ville (ou à une pièce `PosteDeGarde`), le tableau des primes est à la Tour de la
-- Guilde (ou à une pièce `TableauDesPrimes`).

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Bounty = require(Shared.logic.Bounty)
local Crime = require(Shared.logic.Crime)
local Prison = require(Shared.logic.Prison)
local Region = require(Shared.logic.Region)
local CrimeData = require(Shared.data.CrimeData)
local ServerConfig = require(Shared.data.ServerConfig)
local Strings = require(Shared.data.Strings)
local AuditLog = require(script.Parent.AuditLog)
local PlayerService = require(script.Parent.PlayerService)
local PrisonService = require(script.Parent.PrisonService)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)

export type Deps = {
	getData: ((player: Player) -> any)?,
	onChanged: ((player: Player) -> ())?,
}

local CrimeService = {}

CrimeService.GUARD_TAG = "PosteDeGarde"
CrimeService.BOARD_TAG = "TableauDesPrimes"

local MOVED_STUDS = 2

local deps: Deps = {}
local started = false
local lastSpot: { [number]: Vector3 } = {}
local inCombat: ((player: Player) -> boolean)? = nil

local function dataOf(player: Player): any
	local getData = deps.getData
	return getData and getData(player)
end

local function today(): number
	return os.time() // 86400
end

local function rootOf(player: Player): BasePart?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return root :: BasePart?
end

local function groupOf(userId: number): any
	if not ServerConfig.features.social then
		return nil
	end
	local PartyService = require(script.Parent.PartyService)
	return PartyService.groupIdOf(userId)
end

local function personOf(player: Player, data: any): Bounty.Person
	return {
		userId = player.UserId,
		level = data.level,
		partyId = groupOf(player.UserId),
		guildId = data.guildId,
	}
end

local function nearTag(position: Vector3, tag: string): boolean
	for _, part in CollectionService:GetTagged(tag) do
		if
			part:IsA("BasePart")
			and (part.Position - position).Magnitude <= CrimeData.postRadius
		then
			return true
		end
	end
	return false
end

local function atGuard(player: Player): boolean
	local root = rootOf(player)
	if root == nil then
		return false
	end
	local here = root.Position
	return Region.townAt(here.X, here.Z) ~= nil or nearTag(here, CrimeService.GUARD_TAG)
end

local function atBoard(player: Player): boolean
	local root = rootOf(player)
	if root == nil then
		return false
	end
	local here = root.Position
	local spot = CrimeData.boardSpot
	local dx, dz = here.X - spot.x, here.Z - spot.z
	return dx * dx + dz * dz <= CrimeData.boardRadius ^ 2 or nearTag(here, CrimeService.BOARD_TAG)
end

-- L'écran du joueur. `notice` : « paie » ou « sans_paie » après une capture ; « sommation », « poursuite »,
-- « abandon » ou « arrestation » venant des gardes.
function CrimeService.push(player: Player, notice: string?, amount: number?)
	local data = dataOf(player)
	if not started or data == nil then
		return
	end
	local record = Crime.read(data)
	local effects = Crime.effects(data)
	local victims = {}
	for key in record.victims do
		local userId = tonumber(key)
		local other = userId and Players:GetPlayerByUserId(userId)
		if other then
			table.insert(victims, { userId = userId, name = other.DisplayName })
		end
	end
	RemoteService.push(player, "CrimeState", {
		state = record.state,
		bounty = record.bounty,
		deposit = record.deposit,
		fine = (Crime.quoteFine(data)),
		suspectLeft = record.suspectLeft,
		guardsHostile = effects.guardsHostile,
		pricesRefused = effects.pricesRefused,
		victims = victims,
		notice = notice,
		amount = amount,
	})
end

local function changed(player: Player)
	if deps.onChanged then
		(pcall :: any)(deps.onChanged, player)
	end
	CrimeService.push(player)
end

-- Pour les gardes et les boutiques : voir Crime.effects. Rien tant que le service est éteint.
function CrimeService.effects(player: Player): {
	guardsWatch: boolean,
	guardsHostile: boolean,
	pricesRefused: boolean,
}
	return Crime.effects(if started then dataOf(player) else nil)
end

-- Appelé par GardesService : un garde a rattrapé un criminel. Faux sans prison pour compter la peine.
function CrimeService.arrest(player: Player): boolean
	local data = dataOf(player)
	if not started or data == nil or not PrisonService.isStarted() then
		return false
	end
	local seconds = Prison.jail(data, "capture")
	if seconds == nil then
		return false
	end
	AuditLog.record("crime_arrest", { userId = player.UserId, seconds = seconds })
	PrisonService.place(player)
	changed(player)
	return true
end

-- Appelé par PvpService --------------------------------------------------------

function CrimeService.setInCombat(lookup: (player: Player) -> boolean)
	inCombat = lookup
end

function CrimeService.aggression(player: Player)
	local data = dataOf(player)
	if not started or data == nil then
		return
	end
	local before = Crime.read(data).state
	if Crime.aggression(data, data.level) ~= before then
		changed(player)
	end
end

function CrimeService.murder(killer: Player?, killerData: any, victimId: number, witnesses: number)
	if not started or killerData == nil then
		return
	end
	local added = Crime.murder(killerData, {
		victimId = victimId,
		level = killerData.level,
		witnesses = witnesses,
		day = today(),
	})
	AuditLog.record("crime_murder", { victim = victimId, witnesses = witnesses, added = added })
	if killer then
		changed(killer)
	end
end

-- Un joueur vient de faire tomber `targetData` : s'il avait un contrat, la cible va en prison et il est payé.
function CrimeService.claim(
	hunter: Player,
	targetData: any,
	target: Bounty.Person,
	targetPlayer: Player?
)
	local data = dataOf(hunter)
	if not started or data == nil or targetData == nil then
		return
	end
	local claim = Bounty.claim(data, personOf(hunter, data), targetData, target, os.time(), today())
	if claim == nil then
		return
	end
	AuditLog.record("bounty_claimed", {
		hunter = hunter.UserId,
		target = target.userId,
		paid = claim.paid,
		refusal = claim.refusal,
		cut = claim.cut,
	})
	if deps.onChanged then
		(pcall :: any)(deps.onChanged, hunter)
	end
	CrimeService.push(hunter, if claim.paid > 0 then "paie" else "sans_paie", claim.paid)
	if targetPlayer then
		changed(targetPlayer)
	end
end

-- Gestes du joueur -------------------------------------------------------------

local function refuse(reason: string?): any
	return { ok = false, reason = reason }
end

local function fine(player: Player): any
	local data = dataOf(player)
	if data == nil then
		return refuse("unavailable")
	end
	if inCombat and inCombat(player) then
		return refuse("in_combat")
	end
	if not atGuard(player) then
		return refuse("too_far")
	end
	local paid, reason = Crime.payFine(data)
	if paid == nil then
		return refuse(reason)
	end
	AuditLog.record("crime_fine", { userId = player.UserId, paid = paid })
	changed(player)
	return { ok = true, paid = paid }
end

local function surrender(player: Player): any
	local data = dataOf(player)
	-- Sans prison pour compter la peine, pas de reddition.
	if data == nil or not PrisonService.isStarted() then
		return refuse("unavailable")
	end
	if inCombat and inCombat(player) then
		return refuse("in_combat")
	end
	if not atGuard(player) then
		return refuse("too_far")
	end
	local seconds, _, reason = Prison.jail(data, "reddition")
	if seconds == nil then
		return refuse(reason)
	end
	AuditLog.record("crime_surrender", { userId = player.UserId, seconds = seconds })
	PrisonService.place(player)
	changed(player)
	return { ok = true, seconds = seconds }
end

local function other(player: Player, userId: number): (Player?, any)
	local target = Players:GetPlayerByUserId(userId)
	if target == nil or target == player then
		return nil, nil
	end
	return target, dataOf(target)
end

local function repair(player: Player, victimId: number, amount: number): any
	local data = dataOf(player)
	local victim, victimData = other(player, victimId)
	if data == nil or victim == nil or victimData == nil then
		return refuse("absent")
	end
	local paid, reason = Crime.repair(data, victimData, victimId, amount)
	if paid == nil then
		return refuse(reason)
	end
	changed(player)
	changed(victim)
	return { ok = true, paid = paid }
end

local function deposit(player: Player, criminalId: number, amount: number): any
	local data = dataOf(player)
	local criminal, criminalData = other(player, criminalId)
	if data == nil or criminal == nil or criminalData == nil then
		return refuse("absent")
	end
	local paid, reason = Crime.deposit(criminalData, data, player.UserId, amount)
	if paid == nil then
		return refuse(reason)
	end
	changed(player)
	changed(criminal)
	return { ok = true, paid = paid }
end

local function board(player: Player): any
	if not atBoard(player) then
		return refuse("too_far")
	end
	local people = {}
	for _, each in Players:GetPlayers() do
		local data = dataOf(each)
		if data ~= nil then
			table.insert(people, { userId = each.UserId, level = data.level, data = data })
		end
	end
	local entries: { any } = {}
	for _, entry in Bounty.board(people) do
		local who = Players:GetPlayerByUserId(entry.userId)
		table.insert(entries, {
			userId = entry.userId,
			level = entry.level,
			bounty = entry.bounty,
			name = if who then who.DisplayName else "",
		})
	end
	return { ok = true, entries = entries }
end

local function take(player: Player, targetId: number): any
	if not atBoard(player) then
		return refuse("too_far")
	end
	local data = dataOf(player)
	local target = Players:GetPlayerByUserId(targetId)
	local targetData = target and dataOf(target)
	if data == nil or target == nil or targetData == nil then
		return refuse("absent")
	end
	local ok, reason = Bounty.take(
		data,
		personOf(player, data),
		targetData,
		personOf(target, targetData),
		os.time(),
		today()
	)
	return if ok then { ok = true } else refuse(reason)
end

-- Temps de jeu -----------------------------------------------------------------

local function step()
	for _, player in Players:GetPlayers() do
		local data = dataOf(player)
		local root = rootOf(player)
		local before = lastSpot[player.UserId]
		local here = root and root.Position
		lastSpot[player.UserId] = here :: any
		if not (data and before and here) or (here - before).Magnitude <= MOVED_STUDS then
			continue
		end
		local record = Crime.read(data)
		if record.state == "prison" then
			-- Prison éteinte : la peine court quand même, personne n'y reste pour toujours.
			if not PrisonService.isStarted() and Prison.tick(data, CrimeData.tickSeconds) then
				changed(player)
			end
		elseif record.state ~= "innocent" then
			local turned = Crime.tick(data, CrimeData.tickSeconds)
			if turned or Crime.read(data).bounty ~= record.bounty then
				changed(player)
			end
		end
	end
end

-- Une invite sur chaque guichet posé dans le monde ; le client ouvre alors son panneau.
local function prompts()
	for _, tag in { CrimeService.GUARD_TAG, CrimeService.BOARD_TAG, PrisonService.CELL_TAG } do
		for _, part in CollectionService:GetTagged(tag) do
			if part:FindFirstChildOfClass("ProximityPrompt") == nil then
				local prompt = Instance.new("ProximityPrompt")
				prompt.ActionText = Strings.get(
					if tag == CrimeService.BOARD_TAG then "crime_tableau" else "crime_parler"
				)
				prompt.MaxActivationDistance = CrimeData.postRadius - 4
				prompt.RequiresLineOfSight = false
				prompt.Parent = part
			end
		end
	end
end

function CrimeService.isStarted(): boolean
	return started
end

function CrimeService.start(injected: Deps?)
	if started then
		return
	end
	deps = if injected then table.clone(injected) else {}
	if deps.getData == nil then
		local DataService = require(script.Parent.Parent.persistence.DataService)
		deps.getData = DataService.get
		if deps.onChanged == nil then
			local ProgressionService = require(script.Parent.ProgressionService)
			deps.onChanged = ProgressionService.pushInitial
		end
	end
	started = true

	RemoteService.on("CrimeFine", fine)
	RemoteService.on("CrimeSurrender", surrender)
	RemoteService.on("CrimeRepair", repair)
	RemoteService.on("CrimeDeposit", deposit)
	RemoteService.on("BountyBoard", board)
	RemoteService.on("BountyTake", take)
	prompts()
	PrisonService.onChanged(function(player: Player)
		CrimeService.push(player)
	end)
	PlayerService.onReady(function(player: Player)
		CrimeService.push(player)
	end)
	PlayerService.onLeaving(function(player: Player)
		lastSpot[player.UserId] = nil
	end)
	task.spawn(function()
		while started do
			task.wait(CrimeData.tickSeconds)
			local ok, err = (pcall :: any)(step)
			if not ok then
				AuditLog.record("crime_watch_error", { error = tostring(err) }, "warn")
			end
		end
	end)
	AuditLog.record("crime_ready", {})
end

return CrimeService
