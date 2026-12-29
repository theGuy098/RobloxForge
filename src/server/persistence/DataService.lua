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
local FlushPolicy = require(Shared.logic.FlushPolicy)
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

-- Délai maximal d'attente de l'accusé de sauvegarde de ProfileStore. Au-delà, flush renvoie false : un reçu
-- d'achat reste alors en attente côté Roblox, ce qui est sans risque. Avec l'attente éventuelle de
-- FlushPolicy (au plus MIN_INTERVAL_SECONDS), un flush dure donc au plus ~16 secondes.
local FLUSH_CONFIRM_TIMEOUT_SECONDS = 10
-- Période d'interrogation de l'accusé. Court, mais sans charge notable pour le serveur.
local FLUSH_POLL_SECONDS = 0.1
-- Horloge (os.clock) de la dernière écriture forcée par joueur, clé userId. Sert à espacer les flushs.
local lastFlushAt: { [number]: number } = {}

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
	local ok, repaired, repairs = pcall(DataHealth.repair, data, PlayerDefaults)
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
		lastFlushAt[userId] = nil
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

-- Lance une sauvegarde par le chemin normal de ProfileStore (celui de la sauvegarde automatique, avec son
-- verrou de session et ses nouvelles tentatives) et attend l'accusé OnAfterSave dont le contenu est celui du
-- profil. Renvoie false si l'accusé n'arrive pas dans le délai ou si la session se termine avant.
local function saveAndConfirm(profile: any): boolean
	local confirmed = false
	local connection = profile.OnAfterSave:Connect(function(savedData)
		-- Un accusé peut venir d'une sauvegarde automatique déjà en cours, antérieure à nos modifications :
		-- seul un contenu identique au profil prouve que nos données sont bien écrites.
		if FlushPolicy.sameContent(profile.Data, savedData) then
			confirmed = true
		end
	end)

	profile:Save()

	local startedAt = os.clock()
	while
		not confirmed
		and profile:IsActive()
		and os.clock() - startedAt < FLUSH_CONFIRM_TIMEOUT_SECONDS
	do
		task.wait(FLUSH_POLL_SECONDS)
	end
	connection:Disconnect()
	return confirmed
end

-- État du profil vis-à-vis de la politique d'écriture, à l'instant présent.
local function flushInput(profile: any, userId: number)
	return {
		dirty = not FlushPolicy.sameContent(profile.Data, profile.LastSavedData),
		lastWriteAt = lastFlushAt[userId],
		now = os.clock(),
	}
end

-- Rend durable le profil du joueur immédiatement. Renvoie true UNIQUEMENT si l'écriture est confirmée par
-- ProfileStore : c'est le seul cas où un achat peut être considéré comme sauvegardé. Ne lève jamais d'erreur.
-- Délai maximal : une attente de FlushPolicy (au plus MIN_INTERVAL_SECONDS) puis FLUSH_CONFIRM_TIMEOUT_SECONDS.
function DataService.flush(player: Player): boolean
	local userId = player.UserId
	local profile = profiles[player]
	if profile == nil or not profile:IsActive() then
		-- Profil non chargé ici, ou session déjà perdue au profit d'un autre serveur : rien ne peut être confirmé.
		return false
	end

	local plan = FlushPolicy.decide(flushInput(profile, userId))
	if plan.decision == "wait" then
		task.wait(plan.waitSeconds)
		-- Le profil a pu changer ou être libéré pendant l'attente : on relit tout avant de décider.
		if profiles[player] ~= profile or not profile:IsActive() then
			return false
		end
		plan = FlushPolicy.decide(flushInput(profile, userId))
	end

	if plan.decision == "skip" then
		-- Profil identique à la dernière sauvegarde confirmée : déjà durable, rien à écrire.
		return true
	end
	if plan.decision ~= "write" then
		AuditLog.record("flush_refused", { userId = userId, decision = plan.decision }, "warn")
		return false
	end

	-- Même validation qu'au chargement : on n'écrit jamais un profil que le schéma refuserait à la connexion suivante.
	local valid, reason = schema.validate(profile.Data)
	if not valid then
		AuditLog.record("flush_refused", { userId = userId, reason = reason }, "warn")
		return false
	end

	lastFlushAt[userId] = os.clock()
	local confirmed = saveAndConfirm(profile)
	if not confirmed then
		AuditLog.record("flush_unconfirmed", { userId = userId }, "warn")
	end
	return confirmed
end

return DataService
