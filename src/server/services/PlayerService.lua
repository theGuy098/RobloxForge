--!strict
-- Orchestration du cycle de vie d'un joueur : chargement des données, puis "prêt", puis libération.

local Players = game:GetService("Players")

local DataService = require(script.Parent.Parent.persistence.DataService)
local AuditLog = require(script.Parent.AuditLog)

export type PlayerData = DataService.PlayerData

local PlayerService = {}

local readyCallbacks: { (player: Player, data: PlayerData) -> () } = {}
local leavingCallbacks: { (player: Player) -> () } = {}
local started = false

function PlayerService.onReady(callback: (player: Player, data: PlayerData) -> ())
	table.insert(readyCallbacks, callback)
end

function PlayerService.onLeaving(callback: (player: Player) -> ())
	table.insert(leavingCallbacks, callback)
end

local function handleJoin(player: Player)
	task.spawn(function()
		local data = DataService.loadAsync(player)
		if data == nil or player.Parent ~= Players then
			return
		end
		AuditLog.record("player_ready", { userId = player.UserId })
		for _, callback in readyCallbacks do
			local ok, err = pcall(function()
				callback(player, data)
				return nil
			end)
			if not ok then
				AuditLog.record(
					"ready_callback_error",
					{ userId = player.UserId, error = tostring(err) },
					"warn"
				)
			end
		end
	end)
end

local function handleLeave(player: Player)
	for _, callback in leavingCallbacks do
		pcall(callback, player)
	end
	DataService.release(player)
end

function PlayerService.start()
	assert(not started, "PlayerService already started")
	started = true
	Players.PlayerAdded:Connect(handleJoin)
	Players.PlayerRemoving:Connect(handleLeave)
	for _, player in Players:GetPlayers() do
		handleJoin(player)
	end
end

return PlayerService
