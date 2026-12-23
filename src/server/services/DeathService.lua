--!strict
-- Mort du personnage (serveur) : applique le prix décidé par logic/DeathFlow (PD §14.1) au profil, prévient
-- le joueur et le fait réapparaître au dernier endroit sûr. Aucun objet ne tombe face à un monstre.
--
-- `DeathService.start()` suffit : chaque dépendance a une valeur par défaut (profil de DataService,
-- apparition de la carte). Les tests et les autres services peuvent les remplacer.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local DeathFlow = require(Shared.logic.DeathFlow)
local Progression = require(Shared.logic.Progression)
local PlayerDefaults = require(Shared.data.PlayerDefaults)
local ProgressionData = require(Shared.data.ProgressionData)
local AuditLog = require(script.Parent.AuditLog)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)

export type Position = DeathFlow.Position

export type Deps = {
	-- Profil vivant du joueur (modifié sur place), nil s'il n'est pas chargé.
	getData: ((player: Player) -> any)?,
	-- Appelé après une mort appliquée, pour rafraîchir la fiche du joueur.
	onChanged: ((player: Player) -> ())?,
	-- Appelé quand un objet tombe (mort causée par un joueur).
	onDropped: ((player: Player, drops: { any }, position: Position) -> ())?,
	-- Place le personnage réapparu au point donné.
	respawn: ((player: Player, position: Position) -> ())?,
	-- Point de repli si le joueur ne s'est encore reposé nulle part.
	spawnPoint: Position?,
	-- Horloge en secondes. Par défaut os.clock.
	now: (() -> number)?,
}

local DeathService = {}

local deps: Deps = {}
local started = false
local curve = Progression.new(ProgressionData.xp)
local rng = Random.new()

-- Toutes les tables sont indexées par userId et vidées à la sortie du joueur.
local lastPenaltyAt: { [number]: number } = {}
local pendingRespawn: { [number]: Position } = {}
-- Agresseur annoncé par le combat entre joueurs (aucun service ne le fait encore).
local killers: { [number]: { userId: number, level: number, at: number } } = {}
-- Nombre de fois où chaque agresseur a tué chaque victime, le temps que la victime reste connectée.
local killCounts: { [number]: { [number]: number } } = {}

local KILLER_MEMORY_SECONDS = 10

local function currentTime(): number
	local now = deps.now
	return if now then now() else os.clock()
end

-- À appeler par le combat entre joueurs quand `killer` blesse mortellement `victim`.
function DeathService.reportPlayerKill(victim: Player, killerUserId: number, killerLevel: number)
	killers[victim.UserId] = { userId = killerUserId, level = killerLevel, at = currentTime() }
end

-- Retient le dernier endroit sûr du joueur (auberge, camp, village).
function DeathService.rest(player: Player, position: Vector3, place: string?): boolean
	local getData = deps.getData
	local data = getData and getData(player)
	if data == nil then
		return false
	end
	return DeathFlow.setLastSafe(data, { x = position.X, y = position.Y, z = position.Z }, place)
end

local function positionOf(character: Model): Position
	local origin = character:GetPivot().Position
	return { x = origin.X, y = origin.Y, z = origin.Z }
end

local function onDeath(player: Player, character: Model)
	local getData = deps.getData
	local data = getData and getData(player)
	if data == nil then
		AuditLog.record("death_no_profile", { userId = player.UserId }, "warn")
		return
	end
	local userId = player.UserId
	local now = currentTime()
	local allowed, reason = DeathFlow.canPenalize(lastPenaltyAt[userId], now)
	if not allowed then
		AuditLog.record("death_penalty_skipped", { userId = userId, reason = reason }, "info")
		return
	end

	local reported = killers[userId]
	killers[userId] = nil
	local killer = if reported ~= nil and now - reported.at <= KILLER_MEMORY_SECONDS
		then reported
		else nil
	local counts = killCounts[userId] or {}
	killCounts[userId] = counts

	local where = positionOf(character)
	local report, refusal = DeathFlow.apply(data, {
		cause = if killer then "player" else "monster",
		killerLevel = killer and killer.level,
		previousKills = killer and counts[killer.userId],
		rng = function()
			return rng:NextNumber()
		end,
	}, {
		xpRequired = curve.xpRequired,
		stats = PlayerDefaults,
	})
	if report == nil then
		AuditLog.record("death_penalty_refused", { userId = userId, reason = refusal }, "warn")
		return
	end
	lastPenaltyAt[userId] = now
	if killer then
		counts[killer.userId] = (counts[killer.userId] or 0) + 1
	end

	local fallback = deps.spawnPoint or { x = 0, y = 10, z = 0 }
	local spawnLocation = Workspace:FindFirstChildWhichIsA("SpawnLocation", true)
	if deps.spawnPoint == nil and spawnLocation ~= nil then
		local top = spawnLocation.Position
		fallback = { x = top.X, y = top.Y + 4, z = top.Z }
	end
	pendingRespawn[userId] = DeathFlow.respawnPoint(data.lastSafe, fallback) :: Position

	if deps.onDropped and #report.dropped > 0 then
		deps.onDropped(player, report.dropped, where)
	end
	if deps.onChanged then
		deps.onChanged(player)
	end
	RemoteService.push(player, "DeathState", {
		cause = report.cause,
		xpLost = report.xpLost,
		levelsLost = report.levelsLost,
		durabilityLossPct = report.durabilityLossPct,
		damagedItems = report.damagedItems,
		brokenItems = report.brokenItems,
		droppedItems = #report.dropped,
	})
	AuditLog.record("death_penalty", {
		userId = userId,
		cause = report.cause,
		level = report.level,
		xpLost = report.xpLost,
		levelsLost = report.levelsLost,
		damagedItems = report.damagedItems,
		droppedItems = #report.dropped,
	})
end

local function onCharacterAdded(player: Player, character: Model)
	local userId = player.UserId
	local point = pendingRespawn[userId]
	pendingRespawn[userId] = nil

	local humanoid = character:WaitForChild("Humanoid", 10)
	if humanoid == nil or not humanoid:IsA("Humanoid") then
		return
	end
	humanoid.Died:Connect(function()
		local ok, err = (pcall :: any)(onDeath, player, character)
		if not ok then
			AuditLog.record("death_error", { userId = userId, error = tostring(err) }, "warn")
		end
	end)
	if point ~= nil then
		-- Après la pose par Roblox au SpawnLocation.
		task.defer(function()
			local ok, err = (pcall :: any)(function()
				local respawn = deps.respawn
				if respawn then
					respawn(player, point)
				else
					character:PivotTo(CFrame.new(point.x, point.y, point.z))
				end
			end)
			if not ok then
				AuditLog.record("respawn_error", { userId = userId, error = tostring(err) }, "warn")
			end
		end)
	end
end

local function watch(player: Player)
	player.CharacterAdded:Connect(function(character: Model)
		task.spawn(onCharacterAdded, player, character)
	end)
	local existing = player.Character
	if existing ~= nil then
		task.spawn(onCharacterAdded, player, existing)
	end
end

local function forget(player: Player)
	local userId = player.UserId
	lastPenaltyAt[userId] = nil
	pendingRespawn[userId] = nil
	killers[userId] = nil
	killCounts[userId] = nil
end

function DeathService.start(injected: Deps?)
	if started then
		return
	end
	started = true
	deps = if injected then table.clone(injected) else {}
	if deps.getData == nil then
		local DataService = require(script.Parent.Parent.persistence.DataService)
		deps.getData = DataService.get
		if deps.onChanged == nil then
			local ProgressionService = require(script.Parent.ProgressionService)
			deps.onChanged = function(player: Player)
				local snapshot = ProgressionService.snapshotOf(player)
				if snapshot then
					RemoteService.push(player, "StateChanged", snapshot)
				end
			end
		end
	end

	Players.PlayerAdded:Connect(watch)
	Players.PlayerRemoving:Connect(forget)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	AuditLog.record("death_ready", { cooldown = DeathFlow.COOLDOWN_SECONDS })
end

return DeathService
