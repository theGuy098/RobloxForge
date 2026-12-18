--!strict
-- Serveur des cinématiques : décide qui voit quelle cinématique (profil, combat, groupe), envoie la
-- lecture au client (remote CinematicPlay) et enregistre la fin dans le profil (remote CinematicSeen).
-- Les règles sont dans shared/logic/CinematicFlow.lua. Désactivé par défaut :
-- ServerConfig.features.cinematics (voir docs/cinematiques_integration.md).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CinematicFlow = require(Shared.logic.CinematicFlow)
local AuditLog = require(script.Parent.AuditLog)
local DataService = require(script.Parent.Parent.persistence.DataService)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)

local CinematicService = {}

-- Lectures envoyées à chaque joueur et pas encore signalées comme terminées (correctif M3). Une fin de
-- lecture n'est acceptée que si le serveur a réellement envoyé cette lecture : un client ne peut pas marquer
-- « vues » des cinématiques qu'il n'a jamais reçues. Purgée à la déconnexion.
local pendingPlays: { [Player]: { [string]: boolean } } = {}

local function pendingOf(player: Player): { [string]: boolean }
	local pending = pendingPlays[player]
	if pending == nil then
		pending = {}
		pendingPlays[player] = pending
	end
	return pending
end

-- Position de repli quand l'appelant ne fournit pas d'ancre : la racine du personnage du joueur.
local function characterAnchor(player: Player): Vector3?
	local character = player.Character
	local root = if character ~= nil then character:FindFirstChild("HumanoidRootPart") else nil
	if root ~= nil and root:IsA("BasePart") then
		return root.Position
	end
	return nil
end

-- Demande la lecture de `id` à `player`. `anchor` (centre de la ville ou position du boss) et
-- `yaw` (degrés) placent la trajectoire ; sans ancre, on prend la position du personnage.
-- Renvoie (envoyée, raison en français). L'envoi ne garantit pas la lecture : le client peut encore
-- la refuser (cf. CinematicPlayer.play).
function CinematicService.play(
	player: Player,
	id: string,
	anchor: Vector3?,
	yaw: number?,
	context: any?
): (boolean, string)
	local data = DataService.get(player)
	if data == nil then
		return false, "profil non chargé"
	end
	local allowed, reason = CinematicFlow.decideServerPlay(id, data.cinematicSeen, context)
	if not allowed then
		return false, reason
	end
	local position = anchor or characterAnchor(player)
	if position == nil then
		return false, "personnage absent"
	end
	RemoteService.push(player, "CinematicPlay", {
		id = id,
		anchor = position,
		yaw = if type(yaw) == "number" then yaw else 0,
		-- Contexte nettoyé : le client n'a pas à le voir sous une forme non prévue.
		context = CinematicFlow.parseContext(context),
	})
	CinematicFlow.markPending(pendingOf(player), id)
	return true, reason
end

function CinematicService.start()
	-- Fin de lecture signalée par le client. Seul un identifiant livré est accepté (validé par le
	-- remote), et le texte produit reste dans les limites du profil (cf. CinematicFlow.markSeenText).
	RemoteService.on("CinematicSeen", function(player: Player, id: string): any
		-- Seule une lecture envoyée à ce joueur compte, et une seule fois (correctif M3).
		if not CinematicFlow.consumePending(pendingPlays[player], id) then
			AuditLog.record("cinematic_seen_refused", { userId = player.UserId, id = id }, "warn")
			return nil
		end
		local data = DataService.get(player)
		if data == nil then
			return nil
		end
		local text = CinematicFlow.markSeenText(data.cinematicSeen, id)
		if text ~= nil then
			data.cinematicSeen = text
		end
		return nil
	end)

	-- Un joueur qui quitte ne laisse aucune lecture en attente en mémoire.
	Players.PlayerRemoving:Connect(function(player: Player)
		pendingPlays[player] = nil
	end)
end

return CinematicService
