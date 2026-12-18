--!strict
-- Service des commandes d'administration côté serveur. La logique (droits, analyse, cadence, rejeu,
-- journal) est dans shared/logic/AdminFlow.lua ; ce service ne fait que brancher les actions réelles sur
-- les API de service existantes et répondre au remote `AdminCommand`.
--
-- Inactif par défaut : rien ne démarre sans `ServerConfig.features.admin` (voir docs/admin_integration.md),
-- et même démarré, il n'enregistre son remote que si AdminConfig contient au moins un UserId.
-- Un client ne reçoit jamais de réponse détaillée : un non-administrateur n'obtient rien (nil).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AdminFlow = require(Shared.logic.AdminFlow)
local AdminPolicy = require(Shared.logic.AdminPolicy)
local AdminConfig = require(Shared.data.AdminConfig)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)
local AuditLog = require(script.Parent.AuditLog)
local AntiCheatService = require(script.Parent.AntiCheatService)
local ProgressionService = require(script.Parent.ProgressionService)
local ForgeService = require(script.Parent.ForgeService)
local DataService = require(script.Parent.Parent.persistence.DataService)

-- Un téléport légitime est signalé par l'anti-triche comme un déplacement anormal : on lui accorde
-- ce délai avant de déplacer le personnage (même valeur que les autres téléports, voir anticheat_integration).
local TELEPORT_GRACE_SECONDS = 3

-- Identifiant spécial de /give qui désigne les écus plutôt qu'un matériau.
local ECUS_ITEM = "ecus"

local AdminService = {}

local started = false
-- Politique (administrateurs seuls) et mémoire par administrateur, remplies au démarrage.
local policy: AdminPolicy.Config? = nil
local states: { [number]: AdminFlow.State } = {}

-- Joueur présent sur le serveur, par nom (insensible à la casse, comme sur Roblox). nil s'il est absent.
local function findPlayer(name: string?): Player?
	if name == nil then
		return nil
	end
	local wanted = string.lower(name)
	for _, candidate in Players:GetPlayers() do
		if string.lower(candidate.Name) == wanted then
			return candidate
		end
	end
	return nil
end

-- Actions réelles. Une commande absente de cette table répond « unavailable » (voir AdminFlow) :
-- ban, mute, annonce, niveau et apparition n'ont pas encore d'API de service à appeler.
local executors: AdminFlow.Executors = {}

executors.give = function(args: { [string]: any }, actor: any): (boolean, string?)
	local player = actor :: Player
	if DataService.get(player) == nil then
		return false, "no_profile"
	end
	if args.item == ECUS_ITEM then
		ProgressionService.grant(player, 0, args.count)
		return true, nil
	end
	if ForgeService.addMaterial(player, args.item, args.count) then
		return true, nil
	end
	return false, "unknown_item"
end

executors.tp = function(args: { [string]: any }, actor: any): (boolean, string?)
	local character = (actor :: Player).Character
	if character == nil then
		return false, "no_character"
	end
	-- Accorder la marge avant le déplacement : sinon le détecteur ramènerait le joueur en arrière.
	AntiCheatService.grantGrace(actor, TELEPORT_GRACE_SECONDS)
	character:PivotTo(CFrame.new(args.x, args.y, args.z))
	return true, nil
end

executors.kick = function(args: { [string]: any }, _actor: any): (boolean, string?)
	local target = findPlayer(args.player)
	if target == nil then
		return false, "player_not_found"
	end
	-- Un administrateur ne peut pas en expulser un autre : évite les conflits et les abus de la console.
	if policy ~= nil and AdminPolicy.isAdmin(target.UserId, policy) then
		return false, "target_is_admin"
	end
	local message = "Expulsé par un administrateur."
	if args.reason ~= nil then
		message ..= " Raison : " .. args.reason
	end
	target:Kick(message)
	return true, nil
end

executors.heal = function(args: { [string]: any }, actor: any): (boolean, string?)
	local target: Player? = if args.player ~= nil then findPlayer(args.player) else actor
	if target == nil then
		return false, "player_not_found"
	end
	local character = target.Character
	local humanoid = if character ~= nil then character:FindFirstChildOfClass("Humanoid") else nil
	-- Un personnage mort ne se soigne pas : sa réapparition est gérée ailleurs.
	if humanoid == nil or humanoid.Health <= 0 then
		return false, "no_character"
	end
	humanoid.Health = humanoid.MaxHealth
	return true, nil
end

local function onCommand(player: Player, text: any): any
	local outcome = AdminFlow.handle({
		actorId = player.UserId,
		actor = player,
		text = text,
		policy = policy,
		executors = executors,
		state = states[player.UserId],
		now = os.time(),
	})
	states[player.UserId] = outcome.state
	if outcome.auditLine ~= nil then
		AuditLog.record(
			"admin_command",
			{ line = outcome.auditLine },
			if outcome.accepted then "info" else "warn"
		)
	end
	-- Refus silencieux : le client ne saura pas que la console existe.
	if outcome.silent then
		return nil
	end
	return { ok = outcome.accepted, reason = outcome.code }
end

function AdminService.start()
	assert(not started, "AdminService already started")
	started = true

	-- Sans administrateur configuré, aucun remote n'est enregistré : la console reste inactive.
	if not AdminPolicy.commandsEnabled(AdminConfig) then
		AuditLog.record("admin_inactive", { reason = "no_admin_configured" })
		return
	end
	policy = AdminPolicy.fromAdminConfig(AdminConfig)
	RemoteService.on("AdminCommand", onCommand)

	Players.PlayerRemoving:Connect(function(player: Player)
		states[player.UserId] = nil
	end)
end

return AdminService
