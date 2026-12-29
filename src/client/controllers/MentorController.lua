--!strict
-- Maître et apprenti côté client : demande l'état au serveur, envoie des intentions, annonce les serments reçus.
-- Aucune règle ici. Démarré par MentorPage.start() quand le drapeau « mentor » est allumé.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MentorData = require(Shared.data.MentorData)
local Strings = require(Shared.data.Strings)
local Textes = require(Shared.data.textes.Mentor)
local RemoteClient = require(script.Parent.RemoteClient)
local AvisBulle = require(script.Parent.Parent.ui.AvisBulle)
local PageManager = require(script.Parent.Parent.ui.PageManager)

export type Offer = { userId: number, name: string, expiresAt: number }

local MentorController = {}

MentorController.pageId = "mentor"
MentorController.titleKey = "mentor_titre"

local started = false
local busy = false
local state: any = nil
local message = ""
local offers: { [number]: Offer } = {}
local listeners: { () -> () } = {}

function MentorController.text(key: string, ...: any): string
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

local T = MentorController.text

local function changed()
	for _, listener in listeners do
		listener()
	end
end

function MentorController.onChange(listener: () -> ())
	table.insert(listeners, listener)
end

function MentorController.state(): any
	return state
end

function MentorController.message(): string
	return message
end

-- Serments reçus et encore valables.
function MentorController.offers(): { Offer }
	local result: { Offer } = {}
	for userId, offer in offers do
		if os.clock() >= offer.expiresAt then
			offers[userId] = nil
		else
			table.insert(result, offer)
		end
	end
	table.sort(result, function(a: Offer, b: Offer)
		return a.userId < b.userId
	end)
	return result
end

local function load()
	local ok, result = RemoteClient.invoke("MentorState")
	state = if ok and type(result) == "table" and result.ok then result else nil
	changed()
end

function MentorController.refresh()
	task.spawn(load)
end

-- Une intention à la fois ; le message dit ce qui s'est passé, puis l'état est redemandé.
local function send(name: string, success: string, ...: any)
	if busy then
		return
	end
	busy = true
	local args = table.pack(...)
	task.spawn(function()
		local ok, result = RemoteClient.invoke(name, table.unpack(args, 1, args.n))
		busy = false
		if ok and type(result) == "table" and result.ok then
			message = success
		else
			local reason = if ok and type(result) == "table" then tostring(result.reason) else ""
			local text = T("mentor_refus_" .. reason)
			message = if text == "mentor_refus_" .. reason then T("mentor_refus") else text
		end
		load()
	end)
end

function MentorController.offer(userId: number, name: string)
	send("MentorOffer", T("mentor_envoye", name), userId)
end

function MentorController.accept(userId: number)
	offers[userId] = nil
	AvisBulle.remove("mentor:" .. userId)
	send("MentorAccept", T("mentor_signe"), userId)
end

-- Aucun envoi : sans réponse, le serveur laisse l'offre expirer.
function MentorController.decline(userId: number)
	offers[userId] = nil
	changed()
end

function MentorController.teach(userId: number, technique: string)
	send("MentorTeach", T("mentor_transmis"), userId, technique)
end

function MentorController.finish(userId: number)
	send("MentorEnd", T("mentor_rompu"), userId)
end

local function onOffered(payload: any)
	if type(payload) ~= "table" or type(payload.userId) ~= "number" then
		return
	end
	local userId: number = payload.userId
	local player = Players:GetPlayerByUserId(userId)
	local name = if type(payload.name) == "string"
		then payload.name
		elseif player then player.DisplayName
		else T("mentor_absent")
	offers[userId] =
		{ userId = userId, name = name, expiresAt = os.clock() + MentorData.offerSeconds }
	AvisBulle.push({
		id = "mentor:" .. userId,
		text = T("mentor_avis", name),
		seconds = MentorData.offerSeconds,
		accept = function()
			MentorController.accept(userId)
			-- La page montre le résultat (signé, ou pourquoi pas).
			PageManager.open(MentorController.pageId)
		end,
		refuse = function()
			MentorController.decline(userId)
		end,
	})
	changed()
end

function MentorController.start()
	if started then
		return
	end
	started = true
	task.spawn(function()
		RemoteClient.listen("MentorOffered", onOffered)
	end)
end

return MentorController
