--!strict
-- Contrôleur client des groupes et du chat. Il écoute PartyState et ChatMessage, garde le dernier
-- état connu et le journal de chat (borné), puis prévient les abonnés. Aucune interface ici : le HUD
-- ou un autre module s'abonne. Le serveur valide toutes les intentions envoyées par ce contrôleur.
-- Toute écoute, tout envoi et tout abonné passent par pcall : une erreur n'en casse aucun autre.

local RemoteClient = require(script.Parent.RemoteClient)

-- health : vie de 0 à 1, nil si le membre n'a pas de personnage.
export type Member = { userId: number, name: string, health: number? }

export type PartyView = {
	inParty: boolean,
	members: { Member },
	leaderId: number,
	lootMode: string,
	-- Identifiant de l'invitant, si une invitation valable est en attente.
	invitedBy: number?,
	-- Raison d'un refus de la dernière action (présente seulement juste après un refus).
	reason: string?,
}

export type ChatLine = {
	channel: string,
	senderId: number,
	senderName: string,
	text: string,
}

-- Journal de chat borné : au-delà, les messages les plus anciens sont oubliés.
local MAX_MESSAGES = 100

local SocialController = {}

local started = false
local party: PartyView = {
	inParty = false,
	members = {},
	leaderId = 0,
	lootMode = "free",
	invitedBy = nil,
	reason = nil,
}
local messages: { ChatLine } = {}
local nextSubscriberId = 0
local partySubscribers: { [number]: (PartyView) -> () } = {}
local chatSubscribers: { [number]: (ChatLine) -> () } = {}

-- Appelle chaque abonné séparément : un abonné fautif ne doit pas empêcher les autres d'être prévenus.
local function dispatch<T>(subscribers: { [number]: (T) -> () }, value: T)
	for _, callback in subscribers do
		local ok, err = pcall(function()
			callback(value)
		end)
		if not ok then
			warn("[RobloxForge] SocialController : abonné en erreur : " .. tostring(err))
		end
	end
end

-- Lit une charge utile PartyState. Renvoie nil si la forme est inattendue (on ignore alors le message).
local function toPartyView(payload: any): PartyView?
	if type(payload) ~= "table" then
		return nil
	end
	local members: { Member } = {}
	if type(payload.members) == "table" then
		for _, entry in payload.members do
			if type(entry) == "table" and type(entry.userId) == "number" then
				table.insert(members, {
					userId = entry.userId,
					name = if type(entry.name) == "string" then entry.name else "",
					health = if type(entry.health) == "number" then entry.health else nil,
				})
			end
		end
	end
	return {
		inParty = payload.inParty == true,
		members = members,
		leaderId = if type(payload.leaderId) == "number" then payload.leaderId else 0,
		lootMode = if type(payload.lootMode) == "string" then payload.lootMode else "free",
		invitedBy = if type(payload.invitedBy) == "number" then payload.invitedBy else nil,
		reason = if type(payload.reason) == "string" then payload.reason else nil,
	}
end

local function onPartyState(payload: any)
	local view = toPartyView(payload)
	if view == nil then
		warn("[RobloxForge] SocialController : PartyState de forme inattendue")
		return
	end
	party = view
	dispatch(partySubscribers, view)
end

local function onChatMessage(payload: any)
	if type(payload) ~= "table" or type(payload.text) ~= "string" then
		warn("[RobloxForge] SocialController : ChatMessage de forme inattendue")
		return
	end
	local line: ChatLine = {
		channel = if type(payload.channel) == "string" then payload.channel else "system",
		senderId = if type(payload.senderId) == "number" then payload.senderId else 0,
		senderName = if type(payload.senderName) == "string" then payload.senderName else "",
		text = payload.text,
	}
	table.insert(messages, line)
	if #messages > MAX_MESSAGES then
		table.remove(messages, 1)
	end
	dispatch(chatSubscribers, line)
end

-- Envoi d'une intention au serveur. Renvoie false si le remote est absent ou si l'envoi échoue.
local function send(name: string, ...: any): boolean
	local ok, sent = pcall(RemoteClient.fire, name, ...)
	return ok and sent == true
end

-- Une invitation de groupe s'annonce par une bulle (accepter, refuser) ; la page Groupe reste là.
local function announceInvites()
	local ok, bubble = pcall(function()
		return require(script.Parent.Parent.ui.AvisBulle)
	end)
	if not ok then
		warn("[RobloxForge] SocialController : " .. tostring(bubble))
		return
	end
	local Players = game:GetService("Players")
	local Strings = require(game:GetService("ReplicatedStorage").Shared.data.Strings)
	local inviter: number? = nil
	SocialController.onPartyChanged(function(view: PartyView)
		if view.invitedBy == inviter then
			return
		end
		if inviter ~= nil then
			bubble.remove("groupe:" .. inviter)
		end
		inviter = view.invitedBy
		if inviter == nil then
			return
		end
		local player = Players:GetPlayerByUserId(inviter)
		local name = if player then player.DisplayName else Strings.get("groupe_joueur")
		bubble.push({
			id = "groupe:" .. inviter,
			text = Strings.get("groupe_invitation", name),
			accept = function()
				SocialController.respond(true)
			end,
			refuse = function()
				SocialController.respond(false)
			end,
		})
	end)
end

-- Écoute les deux remotes serveur. Démarré en tâche séparée : RemoteClient attend le dossier des remotes.
function SocialController.start()
	if started then
		return
	end
	started = true
	announceInvites()
	task.spawn(function()
		local ok, err = pcall(function()
			local partyConnection = RemoteClient.listen("PartyState", onPartyState)
			local chatConnection = RemoteClient.listen("ChatMessage", onChatMessage)
			if partyConnection == nil or chatConnection == nil then
				warn("[RobloxForge] SocialController : remotes de groupe ou de chat absents")
			end
		end)
		if not ok then
			warn("[RobloxForge] SocialController : " .. tostring(err))
		end
	end)
end

-- Abonnement aux changements de groupe. Renvoie une fonction qui annule l'abonnement.
function SocialController.onPartyChanged(callback: (PartyView) -> ()): () -> ()
	nextSubscriberId += 1
	local id = nextSubscriberId
	partySubscribers[id] = callback
	return function()
		partySubscribers[id] = nil
	end
end

-- Abonnement aux nouveaux messages de chat (y compris les messages système). Renvoie l'annulation.
function SocialController.onChatMessage(callback: (ChatLine) -> ()): () -> ()
	nextSubscriberId += 1
	local id = nextSubscriberId
	chatSubscribers[id] = callback
	return function()
		chatSubscribers[id] = nil
	end
end

-- Dernier état de groupe reçu du serveur.
function SocialController.getParty(): PartyView
	return party
end

-- Copie du journal de chat, du plus ancien au plus récent.
function SocialController.getMessages(): { ChatLine }
	return table.clone(messages)
end

function SocialController.invite(targetUserId: number): boolean
	return send("PartyInvite", targetUserId)
end

function SocialController.respond(accept: boolean): boolean
	return send("PartyRespond", accept)
end

function SocialController.leave(): boolean
	return send("PartyLeave")
end

function SocialController.kick(targetUserId: number): boolean
	return send("PartyKick", targetUserId)
end

-- Passe la direction à un membre (réservé au chef).
function SocialController.promote(targetUserId: number): boolean
	return send("PartyPromote", targetUserId)
end

-- Envoie un message de chat. Le texte vide n'est pas envoyé ; le serveur valide et filtre le reste.
function SocialController.sendChat(text: string): boolean
	if type(text) ~= "string" or text == "" then
		return false
	end
	return send("ChatSend", text)
end

return SocialController
