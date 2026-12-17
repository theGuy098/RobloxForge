--!strict
-- Chargement, verrouillage de session, migration, validation et libération des profils joueurs.
-- S'appuie sur ProfileStore (verrou de session entre serveurs, nouvelles tentatives, sauvegarde
-- automatique, sauvegarde finale à la fermeture du serveur via BindToClose).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local DataSchema = require(Shared.logic.DataSchema)
local DataHealth = require(Shared.logic.DataHealth)
local SessionRegistry = require(Shared.logic.SessionRegistry)
local PlayerDefaults = require(Shared.data.PlayerDefaults)
local ServerConfig = require(Shared.data.ServerConfig)
local ProfileStore =
	require(ServerScriptService:WaitForChild("ServerPackages"):WaitForChild("ProfileStore"))
local AuditLog = require(script.Parent.Parent.services.AuditLog)

export type PlayerData = DataSchema.PlayerData

local DataService = {}

local schema = DataSchema.new(PlayerDefaults)
local registry = SessionRegistry.new()

local liveStore = ProfileStore.New(ServerConfig.storeName, schema.default(0))
-- En Studio on n'écrit jamais sur les clés réelles : un store simulé est utilisé.
local store = if RunService:IsStudio() and not ServerConfig.useLiveStoreInStudio
	then liveStore.Mock
	else liveStore

local profiles: { [Player]: any } = {}

local function kickIfPresent(player: Player, message: string)
	if player.Parent == Players then
		player:Kick(message)
	end
end

local function replaceContents(target: { [any]: any }, source: { [any]: any })
	for key in target do
		target[key] = nil
	end
	for key, value in source do
		target[key] = value
	end
end

-- Répare les valeurs corrompues AVANT la validation : sans cela, un seul champ abîmé (NaN, négatif)
-- renverrait le joueur à chaque connexion. Travaille sur une copie ; une erreur ne bloque pas la
-- connexion, les données sont alors validées telles quelles.
local function repairLoaded(userId: number, data: any): (any, { string })
	local ok, repaired, repairs = pcall(DataHealth.repair, data)
	if not ok then
		AuditLog.record(
			"data_repair_failed",
			{ userId = userId, error = tostring(repaired) },
			"warn"
		)
		return data, {}
	end
	if #repairs > 0 then
		AuditLog.record("data_repaired", { userId = userId, repairs = repairs }, "warn")
	end
	return repaired, repairs
end

-- Charge le profil du joueur. Renvoie nil si le joueur doit être refusé (il est alors expulsé
-- et aucune donnée n'a été modifiée).
function DataService.loadAsync(player: Player): PlayerData?
	local userId = player.UserId
	if not registry:begin(userId) then
		AuditLog.record("session_duplicate_local", { userId = userId }, "warn")
		kickIfPresent(player, ServerConfig.kickMessages.sessionEnded)
		return nil
	end

	local profile = store:StartSessionAsync(ServerConfig.sessionKeyPrefix .. tostring(userId), {
		Cancel = function()
			return player.Parent ~= Players
		end,
	})

	if profile == nil then
		registry:release(userId)
		AuditLog.record("session_start_failed", { userId = userId }, "warn")
		kickIfPresent(player, ServerConfig.kickMessages.sessionStartFailed)
		return nil
	end

	if player.Parent ~= Players then
		profile:EndSession()
		registry:release(userId)
		return nil
	end

	profile:AddUserId(userId)

	local migrated, steps, migrationError = schema.migrate(profile.Data, os.time())
	local reason = migrationError
	local repairs: { string } = {}
	if migrated ~= nil then
		migrated, repairs = repairLoaded(userId, migrated)
		local valid, validationError = schema.validate(migrated)
		if not valid then
			migrated = nil
			reason = validationError
		end
	end
	if migrated == nil then
		-- Aucune écriture n'a été faite : on termine la session sans toucher aux données.
		AuditLog.record("data_rejected", { userId = userId, reason = reason }, "warn")
		profile:EndSession()
		registry:release(userId)
		kickIfPresent(player, ServerConfig.kickMessages.dataInvalid)
		return nil
	end

	if #steps > 0 or #repairs > 0 then
		replaceContents(profile.Data, migrated)
	end
	if #steps > 0 then
		AuditLog.record("data_migrated", { userId = userId, steps = steps })
	end
	profile.Data.lastSeen = os.time()

	profile.OnSessionEnd:Connect(function()
		profiles[player] = nil
		registry:release(userId)
		-- La session est reprise par un autre serveur : on évite toute écriture concurrente.
		kickIfPresent(player, ServerConfig.kickMessages.sessionEnded)
	end)

	profiles[player] = profile
	registry:activate(userId)
	return profile.Data
end

function DataService.get(player: Player): PlayerData?
	local profile = profiles[player]
	if profile == nil then
		return nil
	end
	return profile.Data
end

function DataService.release(player: Player)
	local profile = profiles[player]
	if profile == nil then
		-- Chargement en cours : la fonction Cancel de StartSessionAsync s'en occupe.
		return
	end
	profile.Data.lastSeen = os.time()
	profile:EndSession()
end

function DataService.loadedCount(): number
	return registry:count()
end

return DataService
