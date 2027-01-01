--!strict
-- Couche Roblox du chat : reçoit ChatSend, applique les règles de shared/logic/ChatChannels (portée,
-- cadence, anti-spam, mute), filtre le texte avec TextService, puis diffuse ChatMessage.
-- EXIGENCE DE SÉCURITÉ : un texte qui n'a pas pu être filtré n'est jamais diffusé, et chaque
-- destinataire reçoit la version filtrée pour lui (GetChatForUserAsync) : le texte brut ne sort pas
-- de ce service.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ServerConfig = require(Shared.data.ServerConfig)
local Strings = require(Shared.data.Strings)
local ChatChannels = require(Shared.logic.ChatChannels)
local AuditLog = require(script.Parent.AuditLog)
local PartyService = require(script.Parent.PartyService)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)

type Message = ChatChannels.Message
type Recipient = ChatChannels.Recipient

local ChatService = {}

local started = false
-- État d'émission de chaque joueur (cadence, mute), indexé par identifiant utilisateur.
local senders: { [number]: ChatChannels.SenderState } = {}

local function now(): number
	return os.clock()
end

-- Partie du joueur qui sert de position pour la portée « local » ; nil si son personnage est absent.
local function rootOf(player: Player): BasePart?
	local character = player.Character
	if character == nil then
		return nil
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	if root ~= nil and root:IsA("BasePart") then
		return root :: BasePart
	end
	return nil
end

-- Guilde de joueurs, seulement si son drapeau est allumé.
local function guildOf(userId: number): any
	if not ServerConfig.features.guildeJoueurs then
		return nil
	end
	return (require(script.Parent.GuildeJoueursService) :: any).guildIdOf(userId)
end

-- Destinataires potentiels : tous les joueurs connectés, avec leur distance et leur groupe. Le
-- routage de ChatChannels décide ensuite qui reçoit réellement le message.
local function recipientsFor(sender: Player): { Recipient }
	local senderRoot = rootOf(sender)
	local recipients: { Recipient } = {}
	for _, other in Players:GetPlayers() do
		local distance: number? = nil
		local root = rootOf(other)
		if senderRoot ~= nil and root ~= nil then
			distance = (root.Position - senderRoot.Position).Magnitude
		end
		table.insert(recipients, {
			userId = other.UserId,
			distance = distance,
			groupId = PartyService.groupIdOf(other.UserId),
			guildId = guildOf(other.UserId),
			blockList = nil,
		})
	end
	return recipients
end

-- Envoie un message du serveur (refus, système) au seul joueur concerné.
local function notify(player: Player, text: string)
	RemoteService.push(player, "ChatMessage", {
		channel = "system",
		senderId = 0,
		senderName = "",
		text = text,
	})
end

-- Filtre le texte au nom de l'émetteur. Renvoie le résultat de Roblox, ou nil en cas d'échec.
-- L'échec n'est pas une erreur silencieuse : il est journalisé, et le message est alors refusé.
local function filterText(senderId: number, body: string): any?
	local ok, result = pcall(function()
		return TextService:FilterStringAsync(body, senderId)
	end)
	if not ok then
		AuditLog.record("chat_filter_failed", { userId = senderId }, "warn")
		return nil
	end
	return result
end

-- Texte filtré pour un destinataire précis. Nil si Roblox ne le fournit pas : le message est alors
-- simplement omis pour ce joueur, jamais diffusé en brut.
local function textFor(filtered: any, recipientId: number): string?
	local ok, text = pcall(function()
		return filtered:GetChatForUserAsync(recipientId)
	end)
	if ok and type(text) == "string" then
		return text
	end
	return nil
end

local function onChatSend(player: Player, text: string)
	local userId = player.UserId
	local instant = now()
	local state = senders[userId] or ChatChannels.newState(instant)

	local message: Message = {
		senderId = userId,
		text = text,
		sentAt = instant,
		groupId = PartyService.groupIdOf(userId),
		guildId = guildOf(userId),
	}
	local delivered, reason, nextState = ChatChannels.route(message, state, recipientsFor(player))
	senders[userId] = nextState
	if reason ~= nil then
		notify(player, reason)
		return
	end

	-- Le canal et le corps sont ceux que ChatChannels a routés : même découpage de la commande.
	local parsedChannel, rawBody = ChatChannels.parse(text)
	local channel: string = parsedChannel or "local"
	local body = ChatChannels.normalize(rawBody)

	local filtered = filterText(userId, body)
	if filtered == nil then
		notify(player, Strings.get("interfaces_chat_filtre"))
		return
	end

	-- L'émetteur reçoit aussi son message, pour que son fil soit complet.
	local targets: { number } = { userId }
	for _, recipientId in delivered do
		table.insert(targets, recipientId)
	end
	for _, targetId in targets do
		local target = Players:GetPlayerByUserId(targetId)
		local displayed = textFor(filtered, targetId)
		if target ~= nil and displayed ~= nil then
			RemoteService.push(target, "ChatMessage", {
				channel = channel,
				senderId = userId,
				senderName = player.Name,
				text = displayed,
			})
		end
	end
end

function ChatService.start()
	assert(not started, "ChatService already started")
	started = true

	RemoteService.on("ChatSend", onChatSend)

	Players.PlayerRemoving:Connect(function(player: Player)
		senders[player.UserId] = nil
	end)
end

return ChatService
