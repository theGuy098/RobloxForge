--!strict
-- Page Liens côté client : demande l'état au serveur, envoie des intentions. Aucune règle ici, et aucun texte
-- réservé : ce qui ne regarde que certains joueurs arrive déjà écrit dans l'état.
-- Démarrage : ReputationController.start() quand le drapeau « reputation » est allumé.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Strings = require(Shared.data.Strings)
local Textes = require(Shared.data.textes.Reputation)
local RemoteClient = require(script.Parent.RemoteClient)

local ReputationController = {}

ReputationController.pageId = "liens"
ReputationController.titleKey = "liens_titre"

local started = false
local state: any = nil
local message = ""
local listeners: { () -> () } = {}
local openPage: (() -> ())? = nil

-- Texte du jeu : Strings si la clé y est inscrite (StringsExtra), sinon le module de textes des liens.
function ReputationController.text(key: string, ...: any): string
	if Strings.has(key) then
		return Strings.get(key, ...)
	end
	local pack: { [string]: string } = if Strings.getLanguage() == "en"
		then Textes.en
		else Textes.fr
	local template = pack[key]
	if template == nil then
		return key
	end
	if select("#", ...) == 0 then
		return template
	end
	local ok, text = pcall(string.format, template, ...)
	return if ok then text else template
end

local T = ReputationController.text

local function lang(): string
	return if Strings.getLanguage() == "en" then "en" else "fr"
end

local function changed()
	for _, listener in listeners do
		listener()
	end
end

function ReputationController.onChange(listener: () -> ())
	table.insert(listeners, listener)
end

function ReputationController.state(): any
	return state
end

function ReputationController.message(): string
	return message
end

function ReputationController.refresh()
	local ok, reply = RemoteClient.invoke("LiensEtat", lang())
	if ok and type(reply) == "table" and reply.ok then
		state = reply.view
		changed()
	end
end

-- Une intention : envoie, note la réponse à afficher, puis relit l'état.
local function send(say: (reply: any) -> string, remote: string, ...: any)
	local ok, reply = RemoteClient.invoke(remote, ...)
	message = if ok and type(reply) == "table" then say(reply) else T("liens_indisponible")
	ReputationController.refresh()
end

local function refusal(reply: any, who: string?): string
	if reply.reason == "far" and who ~= nil then
		return T("liens_refus_far", who)
	end
	return T("liens_refus_" .. tostring(reply.reason or "unknown"))
end

function ReputationController.faction(action: string, factionId: string)
	send(function(reply: any): string
		return if reply.ok then "" else refusal(reply, T("fac_" .. factionId .. "_maitre"))
	end, "LiensFaction", action, factionId)
end

function ReputationController.gift(npcId: string, itemId: string, name: string)
	send(function(reply: any): string
		return if reply.ok
			then T("liens_cadeau_" .. tostring(reply.reaction))
			else refusal(reply, name)
	end, "LiensCadeau", npcId, itemId)
end

function ReputationController.answer(cardId: string, choiceId: string)
	send(function(reply: any): string
		if not reply.ok then
			return refusal(reply)
		end
		return if type(reply.text) == "string" then reply.text else ""
	end, "LiensRepondre", cardId, choiceId, lang())
end

function ReputationController.setOpener(callback: () -> ())
	openPage = callback
end

function ReputationController.open()
	message = ""
	ReputationController.refresh()
	if openPage ~= nil then
		openPage()
	end
end

function ReputationController.start()
	if started then
		return
	end
	started = true
	RemoteClient.listen("LiensChange", function()
		-- Seulement si la page a déjà servi : sinon elle demandera son état en s'ouvrant.
		if state ~= nil then
			task.spawn(ReputationController.refresh)
		end
	end)
	task.spawn(ReputationController.refresh)
end

return ReputationController
