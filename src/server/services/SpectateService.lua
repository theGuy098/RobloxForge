--!strict
-- Mode spectateur côté serveur : un joueur mort peut regarder un membre vivant de son groupe. Ce service
-- ne fait que lire l'état Roblox (vie, groupe, donjon privé) et appliquer les décisions de TrainingFlow :
-- la demande est refusée avec une raison, ou acceptée puis arrêtée dès que la situation change.
-- Les intentions passent par RemoteService (forme, cadence) ; ici on vérifie la relation entre les joueurs.
-- Désactivé par défaut (ServerConfig.features.training) : rien ne démarre sans un appel à start().

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local TrainingFlow = require(Shared.logic.TrainingFlow)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)
local PartyService = require(script.Parent.PartyService)

local SpectateService = {}

local CHECK_INTERVAL = 1 -- secondes entre deux contrôles des spectateurs en cours
-- Attribut posé sur un joueur qui se trouve dans un donjon privé. Aucun service de donjon ne le pose
-- encore : tant qu'il est absent, aucun joueur n'est considéré en donjon privé (voir la documentation).
local DUNGEON_ATTRIBUTE = "InPrivateDungeon"

local started = false
-- Spectateur (identifiant) -> cible (identifiant), pour les spectateurs actifs seulement.
local watching: { [number]: number } = {}

local function isAlive(player: Player): boolean
	local character = player.Character
	local humanoid = if character ~= nil then character:FindFirstChildOfClass("Humanoid") else nil
	return humanoid ~= nil and humanoid.Health > 0
end

-- Même groupe : deux identifiants ayant le même identifiant de groupe. Hors groupe, l'identifiant est nil.
local function sameGroup(a: number, b: number): boolean
	local group = PartyService.groupIdOf(a)
	return group ~= nil and group == PartyService.groupIdOf(b)
end

local function inPrivateDungeon(player: Player): boolean
	return player:GetAttribute(DUNGEON_ATTRIBUTE) == true
end

-- Lecture de la situation réelle du spectateur et de sa cible (nil si la cible n'est plus sur le serveur).
local function situation(spectator: Player, target: Player?): TrainingFlow.SpectateState
	return {
		requesterDead = not isAlive(spectator),
		targetFound = target ~= nil,
		targetAlive = target ~= nil and isAlive(target),
		sameGroup = target ~= nil and sameGroup(spectator.UserId, target.UserId),
		targetInPrivateDungeon = target ~= nil and inPrivateDungeon(target),
	}
end

-- Envoie l'état du mode spectateur au joueur. `reason` n'est présent qu'à un refus ou à un arrêt.
local function push(player: Player, active: boolean, targetUserId: number?, reason: string?)
	RemoteService.push(player, "SpectateState", {
		active = active,
		targetUserId = targetUserId,
		reason = reason,
	})
end

local function onRequest(player: Player, targetUserId: number)
	local target = Players:GetPlayerByUserId(targetUserId)
	local state = situation(player, target)
	local ok, reason = TrainingFlow.canSpectate({
		requesterId = player.UserId,
		targetId = targetUserId,
		requesterDead = state.requesterDead,
		targetFound = state.targetFound,
		targetAlive = state.targetAlive,
		sameGroup = state.sameGroup,
		targetInPrivateDungeon = state.targetInPrivateDungeon,
	})
	if not ok then
		-- Un refus arrête aussi un éventuel spectateur déjà actif : on ne garde jamais deux états.
		watching[player.UserId] = nil
		push(player, false, nil, reason)
		return
	end
	watching[player.UserId] = targetUserId
	push(player, true, targetUserId, nil)
end

local function onStop(player: Player)
	watching[player.UserId] = nil
	push(player, false, nil, TrainingFlow.REASONS.stopped)
end

-- Arrête chaque spectateur dont la situation n'est plus valable (relance, cible partie ou morte, etc.).
local function checkAll()
	for spectatorId, targetId in watching do
		local spectator = Players:GetPlayerByUserId(spectatorId)
		if spectator == nil then
			watching[spectatorId] = nil
		else
			local target = Players:GetPlayerByUserId(targetId)
			local reason = TrainingFlow.endReason(situation(spectator, target))
			if reason ~= nil then
				watching[spectatorId] = nil
				push(spectator, false, nil, reason)
			end
		end
	end
end

-- Cible actuelle d'un spectateur, ou nil. Utile aux autres services (tests, interface serveur).
function SpectateService.targetOf(userId: number): number?
	return watching[userId]
end

function SpectateService.start()
	assert(not started, "SpectateService already started")
	started = true

	RemoteService.on("SpectateRequest", onRequest)
	RemoteService.on("SpectateStop", onStop)

	task.spawn(function()
		while true do
			task.wait(CHECK_INTERVAL)
			checkAll()
		end
	end)

	Players.PlayerRemoving:Connect(function(player: Player)
		watching[player.UserId] = nil
	end)
end

return SpectateService
