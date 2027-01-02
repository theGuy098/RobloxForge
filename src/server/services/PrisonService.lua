--!strict
-- La prison de la cathédrale (PD §14.3) : cellule, peine en temps de jeu, travail, évasion, sortie. Les règles sont
-- dans logic/Prison ; ce service tient les cellules, les ouvrages en cours, et déplace les personnages.
--
-- La cathédrale n'est pas posée : les cellules sont des pièces étiquetées `CellulePrison` qui portent leur nom. Sans
-- elles la peine court quand même, mais personne n'est déplacé.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Crime = require(Shared.logic.Crime)
local Prison = require(Shared.logic.Prison)
local CrimeData = require(Shared.data.CrimeData)
local PrisonData = require(Shared.data.PrisonData)
local RegionMap = require(Shared.data.RegionMap)
local AuditLog = require(script.Parent.AuditLog)
local PlayerService = require(script.Parent.PlayerService)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)

export type Deps = {
	getData: ((player: Player) -> any)?,
	onChanged: ((player: Player) -> ())?,
	now: (() -> number)?,
	-- Déplace un personnage au point donné (cellule, sortie d'égout).
	moveTo: ((player: Player, position: Vector3) -> ())?,
	-- Déplace un personnage dans la ville de sortie.
	moveToTown: ((player: Player, x: number, z: number) -> ())?,
}

local PrisonService = {}

PrisonService.CELL_TAG = "CellulePrison"
PrisonService.EXIT_TAG = "SortieEgout"

local RESPAWN_DELAY = 1
local MOVED_STUDS = 2

local deps: Deps = {}
local started = false
local rng = Random.new()

local cellOf: { [number]: string } = {}
local works: { [number]: Prison.Work } = {}
local lastSpot: { [number]: Vector3 } = {}
local acted: { [number]: boolean } = {}
local escape = Prison.newEscape()
local escapeAt = 0
local closedUntil = 0
local listeners: { (player: Player) -> () } = {}
local exitHandler: ((player: Player) -> boolean)? = nil

local function currentTime(): number
	local now = deps.now
	return if now then now() else os.clock()
end

local function dataOf(player: Player): any
	local getData = deps.getData
	return getData and getData(player)
end

local function isPrisoner(data: any): boolean
	return data ~= nil and Crime.read(data).state == "prison"
end

local function rootOf(player: Player): BasePart?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return root :: BasePart?
end

local function changed(player: Player)
	for _, listener in listeners do
		(pcall :: any)(listener, player)
	end
	if deps.onChanged then
		(pcall :: any)(deps.onChanged, player)
	end
end

local function push(player: Player, event: string?)
	local data = dataOf(player)
	if data == nil then
		return
	end
	local record = Crime.read(data)
	local jailed = record.state == "prison"
	local members = 0
	for _ in escape.members do
		members += 1
	end
	local work = works[player.UserId]
	RemoteService.push(player, "PrisonState", {
		cell = if jailed then cellOf[player.UserId] or "" else "",
		sentence = if jailed then record.sentence else 0,
		sentenceTotal = if jailed then record.sentenceTotal else 0,
		worked = if jailed then record.worked else 0,
		work = work and work.id,
		escapeStage = escape.stage,
		escapeMembers = members,
		event = event,
	})
end

local function taggedPosition(tag: string, name: string?): Vector3?
	for _, part in CollectionService:GetTagged(tag) do
		if part:IsA("BasePart") and (name == nil or part.Name == name) then
			return part.Position
		end
	end
	return nil
end

local function move(player: Player, position: Vector3?)
	if position and deps.moveTo then
		local ok, err = (pcall :: any)(deps.moveTo, player, position)
		if not ok then
			AuditLog.record("prison_move_error", { error = tostring(err) }, "warn")
		end
	end
end

local function forgetPrisoner(userId: number)
	cellOf[userId], works[userId] = nil, nil
end

-- Met le prisonnier dans sa cellule (arrivée, capture, réapparition). Sans effet pour un homme libre.
function PrisonService.place(player: Player)
	if not started then
		return
	end
	local data = dataOf(player)
	if not isPrisoner(data) then
		return
	end
	local userId = player.UserId
	if cellOf[userId] == nil then
		local occupied: { [string]: boolean } = {}
		for _, cell in cellOf do
			occupied[cell] = true
		end
		local record = Crime.read(data)
		cellOf[userId] = Prison.assignCell(occupied, record.owed, record.level, userId)
	end
	move(player, taggedPosition(PrisonService.CELL_TAG, cellOf[userId]))
	changed(player)
	push(player)
end

local function free(player: Player)
	forgetPrisoner(player.UserId)
	for _, town in RegionMap.towns do
		if town.id == PrisonData.releaseTown and deps.moveToTown then
			(pcall :: any)(deps.moveToTown, player, town.x, town.z)
		end
	end
	AuditLog.record("prison_freed", { userId = player.UserId })
	changed(player)
	push(player, "freed")
end

local function startWork(player: Player, id: string): any
	local data = dataOf(player)
	if data == nil then
		return { ok = false, reason = "unavailable" }
	end
	local work, reason = Prison.startWork(data, id, currentTime())
	if work == nil then
		return { ok = false, reason = reason }
	end
	works[player.UserId] = work
	acted[player.UserId] = true
	push(player)
	return { ok = true, seconds = PrisonData.activities[id].seconds }
end

local function finishWork(player: Player): any
	local data = dataOf(player)
	if data == nil then
		return { ok = false, reason = "unavailable" }
	end
	local cut, freed, reason = Prison.finishWork(data, works[player.UserId], currentTime())
	if cut == nil then
		return { ok = false, reason = reason }
	end
	acted[player.UserId] = true
	if freed then
		free(player)
	else
		push(player)
	end
	return { ok = true, cut = cut, freed = freed }
end

-- Une évasion dont les complices sont partis repart du début.
local function refreshEscape(now: number)
	if escape.stage == 1 and not escape.done then
		-- Un essai abandonné ne garde pas sa place : sinon quatre départs ferment l'Égout à tous.
		for userId in table.clone(escape.members) do
			local player = Players:GetPlayerByUserId(userId)
			local at = escape.pushed[userId]
			if
				not (player and isPrisoner(dataOf(player)))
				or at == nil
				or now - at > PrisonData.escape.windowSeconds
			then
				escape.members[userId], escape.pushed[userId] = nil, nil
			end
		end
		return
	end
	local present = 0
	for userId in escape.members do
		local player = Players:GetPlayerByUserId(userId)
		if player and isPrisoner(dataOf(player)) then
			present += 1
		end
	end
	if
		present < PrisonData.escape.minPlayers
		or now - escapeAt > PrisonData.escape.cooldownSeconds
	then
		escape = Prison.newEscape()
	end
end

local function escapeStep(player: Player, stage: string): any
	local data = dataOf(player)
	if not isPrisoner(data) then
		return { ok = false, reason = "not_prisoner" }
	end
	local now = currentTime()
	if now < closedUntil then
		return { ok = false, reason = "cooldown" }
	end
	refreshEscape(now)
	local outcome, reason = Prison.escapeStep(escape, player.UserId, data, stage, now, function()
		return rng:NextNumber()
	end)
	if outcome == nil then
		return { ok = false, reason = reason }
	end
	escapeAt = now
	acted[player.UserId] = true
	local current = escape
	if outcome == "caught" or outcome == "escaped" then
		escape = Prison.newEscape()
		closedUntil = now + PrisonData.escape.cooldownSeconds
		for _, userId in current.last do
			local member = Players:GetPlayerByUserId(userId)
			local theirs = member and dataOf(member)
			if member == nil or theirs == nil then
				continue
			end
			if outcome == "caught" then
				Prison.caught(theirs)
				move(member, taggedPosition(PrisonService.CELL_TAG, cellOf[userId]))
			elseif Prison.escaped(theirs, theirs.level) then
				forgetPrisoner(userId)
				local handled = false
				if exitHandler then
					local ok, done = (pcall :: any)(exitHandler, member)
					handled = ok and done == true
				end
				if not handled then
					move(member, taggedPosition(PrisonService.EXIT_TAG))
				end
			end
			AuditLog.record("prison_" .. outcome, { userId = userId })
			changed(member)
			push(member, outcome)
		end
	else
		for userId in current.members do
			local member = Players:GetPlayerByUserId(userId)
			if member then
				push(member, outcome)
			end
		end
	end
	return { ok = true, step = outcome }
end

local function step()
	for _, player in Players:GetPlayers() do
		local userId = player.UserId
		local data = dataOf(player)
		if not isPrisoner(data) then
			if cellOf[userId] then
				forgetPrisoner(userId)
				push(player)
			end
			continue
		end
		if cellOf[userId] == nil then
			PrisonService.place(player)
		end
		Prison.stamp(data, os.time())
		local root = rootOf(player)
		local before = lastSpot[userId]
		local here = root and root.Position
		lastSpot[userId] = here :: any
		-- Temps de jeu : il faut avoir bougé ou agi.
		local active = acted[userId]
			or (before and here and (here - before).Magnitude > MOVED_STUDS)
		acted[userId] = nil
		if active then
			if Prison.tick(data, CrimeData.tickSeconds) then
				free(player)
				continue
			end
			push(player)
		end
		local cell = taggedPosition(PrisonService.CELL_TAG, cellOf[userId])
		if cell and here and (here - cell).Magnitude > PrisonData.leashStuds then
			move(player, cell)
		end
	end
end

local function watch(player: Player)
	player.CharacterAdded:Connect(function()
		task.delay(RESPAWN_DELAY, PrisonService.place, player)
	end)
end

function PrisonService.isStarted(): boolean
	return started
end

-- Remplace le trajet vers la pièce `SortieEgout` à l'évasion (GardesService). Faux : la pièce sert.
function PrisonService.setExit(handler: (player: Player) -> boolean)
	exitHandler = handler
end

-- Prévenu quand l'état de crime d'un joueur change ici (libération, évasion).
function PrisonService.onChanged(listener: (player: Player) -> ())
	table.insert(listeners, listener)
end

function PrisonService.start(injected: Deps?)
	if started then
		return
	end
	deps = if injected then table.clone(injected) else {}
	if deps.getData == nil then
		local DataService = require(script.Parent.Parent.persistence.DataService)
		deps.getData = DataService.get
	end
	if deps.moveTo == nil then
		local AntiCheatService = require(script.Parent.AntiCheatService)
		deps.moveTo = function(player: Player, position: Vector3)
			local character = player.Character
			if character then
				AntiCheatService.grantGrace(player, 5)
				character:PivotTo(CFrame.new(position + Vector3.new(0, 3, 0)))
			end
		end
	end
	if deps.moveToTown == nil then
		local SafeTeleport = require(script.Parent.SafeTeleport)
		deps.moveToTown = function(player: Player, x: number, z: number)
			SafeTeleport.move(player, x, z)
		end
	end
	started = true

	RemoteService.on("PrisonWork", startWork)
	RemoteService.on("PrisonWorkDone", finishWork)
	RemoteService.on("PrisonEscape", escapeStep)
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	PlayerService.onReady(function(player: Player)
		local data = dataOf(player)
		if data ~= nil and Prison.absence(data, os.time()) then
			free(player)
		else
			PrisonService.place(player)
		end
	end)
	PlayerService.onLeaving(function(player: Player)
		local userId = player.UserId
		local data = dataOf(player)
		if data ~= nil then
			Prison.stamp(data, os.time())
		end
		forgetPrisoner(userId)
		lastSpot[userId], acted[userId] = nil, nil
	end)
	task.spawn(function()
		while started do
			task.wait(CrimeData.tickSeconds)
			local ok, err = (pcall :: any)(step)
			if not ok then
				AuditLog.record("prison_watch_error", { error = tostring(err) }, "warn")
			end
		end
	end)
	AuditLog.record("prison_ready", {})
end

return PrisonService
