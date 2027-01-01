--!strict
-- Cuisine et repas partagé côté client : reçoit l'état du serveur, envoie des intentions, pose une invite sur les
-- tables et les foyers étiquetés. Aucune règle ici : le serveur décide (portée, sac, places, bonus).
-- Démarrage : CuisineController.start() quand le drapeau « cuisine » est allumé (voir docs/reprise/branchement/recolte.md).

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AnimVieData = require(Shared.data.AnimVieData)
local CuisineData = require(Shared.data.CuisineData)
local ServerConfig = require(Shared.data.ServerConfig)
local Strings = require(Shared.data.Strings)
local Textes = require(Shared.data.textes.Cuisine)
local RemoteClient = require(script.Parent.RemoteClient)

-- Drapeau `gestesVie` : le corps cuisine, pose le plat, mange. Éteint, rien n'est chargé et rien ne change.
local Geste = if (ServerConfig.features :: any).gestesVie == true
	then require(script.Parent.GesteVieController)
	else nil

export type Listener = () -> ()

local CuisineController = {}

CuisineController.pageId = "cuisine"
CuisineController.titleKey = "cuisine_titre"

-- Invite posée sur une table ou un foyer : distance d'activation (studs).
local PROMPT_DISTANCE = 12
-- Si la fin de cuisson est refusée « trop tôt » (écart d'horloge), on réessaie une fois après ce délai (secondes).
local RETRY_DELAY = 1.5

local started = false
local state: any = nil
local tableView: any = nil
local meal: any = nil
local message = ""
local cookingUntil = 0
local selection: { [string]: string } = table.clone(CuisineData.defaults)
local useBasket = false
local listeners: { Listener } = {}
local soundListeners: { (name: string, gesture: string?) -> () } = {}
local gestureListeners: { (id: string) -> () } = {}
local openPage: (() -> ())? = nil

-- Texte du jeu : Strings si la clé y est inscrite (StringsExtra), sinon le module de textes de la cuisine.
function CuisineController.text(key: string, ...: any): string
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

local function changed()
	for _, listener in listeners do
		listener()
	end
end

function CuisineController.onChange(listener: Listener): () -> ()
	table.insert(listeners, listener)
	return function()
		local position = table.find(listeners, listener)
		if position ~= nil then
			table.remove(listeners, position)
		end
	end
end

function CuisineController.onSound(callback: (name: string, gesture: string?) -> ())
	table.insert(soundListeners, callback)
end

function CuisineController.onGesture(callback: (id: string) -> ())
	table.insert(gestureListeners, callback)
end

function CuisineController.state(): any
	return state
end

function CuisineController.table(): any
	return tableView
end

function CuisineController.meal(): any
	return meal
end

function CuisineController.message(): string
	return message
end

function CuisineController.selection(): { [string]: string }
	return selection
end

function CuisineController.basket(): boolean
	return useBasket
end

-- Instant (os.clock) où la cuisson en cours se termine ; 0 sans cuisson.
function CuisineController.cookingUntil(): number
	return cookingUntil
end

function CuisineController.choose(step: string, id: string)
	if CuisineData.choice(step, id) ~= nil then
		selection[step] = id
		changed()
	end
end

function CuisineController.setBasket(value: boolean)
	useBasket = value
	changed()
end

local function say(reply: any)
	if type(reply) == "table" and reply.ok == false and type(reply.text) == "string" then
		message = CuisineController.text(reply.text)
	elseif type(reply) == "table" and reply.ok == false then
		message = CuisineController.text("cuisine_refus_indisponible")
	else
		message = ""
	end
end

-- Le serveur assoit le corps : on lui laisse ce temps avant le geste à table (secondes).
local SEAT_DELAY = 0.4

-- Table ou foyer étiqueté le plus proche : le corps s'y tourne.
local function nearestSpot(tag: string): Vector3?
	local character = Players.LocalPlayer.Character
	local root = character and character.PrimaryPart
	local best, reach = nil :: Vector3?, PROMPT_DISTANCE * 1.5
	if root == nil then
		return nil
	end
	for _, part in CollectionService:GetTagged(tag) do
		if part:IsA("BasePart") then
			local distance = (part.Position - root.Position).Magnitude
			if distance < reach then
				best, reach = part.Position, distance
			end
		end
	end
	return best
end

-- Le corps suit la cuisine et le repas. `seconds` : durée de la cuisson, remplie en tours entiers.
local function bodyGesture(id: string, seconds: number?)
	if Geste == nil then
		return
	end
	local geste = AnimVieData.parCuisine[id] or id
	local data = AnimVieData.gestes[geste]
	if data == nil then
		return
	end
	if data.assise ~= true then
		local tag = if seconds ~= nil then CuisineData.fireTag else CuisineData.tableTag
		Geste.jouer(geste, { duree = seconds, face = nearestSpot(tag) })
		return
	end
	task.delay(SEAT_DELAY, function()
		local character = Players.LocalPlayer.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid ~= nil and humanoid.Sit then
			Geste.jouer(geste)
		end
	end)
end

local finish: (retry: boolean) -> ()
-- Délai minimal avant de redemander un plat dont la fin n'est pas passée (secondes).
local RESUME_DELAY = 5

function CuisineController.refresh()
	local ok, reply = RemoteClient.invoke("CuisineEtat")
	if ok and type(reply) == "table" and reply.ok then
		state = reply
		-- Un plat resté au feu (fin perdue) est repris : sinon la cuisine resterait bloquée.
		if reply.cooking ~= nil and cookingUntil <= os.clock() then
			local wait = math.max(reply.cooking.left or 0, RESUME_DELAY)
			cookingUntil = os.clock() + wait
			task.delay(wait, function()
				finish(true)
			end)
		end
		changed()
	end
end

function finish(retry: boolean)
	local ok, reply = RemoteClient.invoke("CuisineFinir")
	cookingUntil = 0
	if ok and type(reply) == "table" and reply.ok then
		local key = if reply.new then "cuisine_decouvert" else "cuisine_pret"
		message = CuisineController.text(
			key,
			CuisineController.text("cuisine_plat_" .. tostring(reply.dish))
		)
	elseif retry and ok and type(reply) == "table" and reply.reason == "too_early" then
		cookingUntil = os.clock() + RETRY_DELAY
		task.delay(RETRY_DELAY, function()
			finish(false)
		end)
		return
	else
		say(if ok then reply else nil)
	end
	CuisineController.refresh()
end

-- Commence le plat choisi ; à la fin du temps de cuisson, demande le plat prêt.
function CuisineController.cook()
	if cookingUntil > os.clock() then
		return
	end
	local ok, reply = RemoteClient.invoke(
		"CuisineCommencer",
		selection.base,
		selection.garniture,
		selection.cuisson,
		selection.touche,
		useBasket
	)
	if not ok or type(reply) ~= "table" or not reply.ok then
		say(if ok then reply else nil)
		changed()
		return
	end
	message = CuisineController.text("cuisine_cuisson_en_cours")
	cookingUntil = os.clock() + (reply.seconds or 10)
	if type(reply.gesture) == "string" then
		for _, callback in gestureListeners do
			callback(reply.gesture)
		end
		bodyGesture(reply.gesture, reply.seconds or 10)
	end
	changed()
	task.delay(reply.seconds or 10, function()
		finish(true)
	end)
end

local function simple(remote: string, ...: any)
	local ok, reply = RemoteClient.invoke(remote, ...)
	say(if ok then reply else nil)
	CuisineController.refresh()
end

function CuisineController.place(n: number)
	simple("RepasPoser", n)
end

function CuisineController.sit()
	simple("RepasAsseoir")
end

function CuisineController.stand()
	simple("RepasLever")
end

function CuisineController.serve()
	simple("RepasServir")
end

-- Ouvre la page de la cuisine (branchée par le menu : voir branchement).
function CuisineController.open()
	CuisineController.refresh()
	if openPage ~= nil then
		openPage()
	end
end

function CuisineController.setOpener(callback: () -> ())
	openPage = callback
end

local function addPrompt(part: Instance, kind: string)
	if not part:IsA("BasePart") or part:FindFirstChild("CuisinePrompt") then
		return
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "CuisinePrompt"
	prompt.ActionText =
		CuisineController.text(if kind == "table" then "cuisine_assoir" else "cuisine_cuisiner")
	prompt.ObjectText = CuisineController.text("cuisine_titre")
	prompt.MaxActivationDistance = PROMPT_DISTANCE
	prompt.RequiresLineOfSight = false
	prompt.HoldDuration = 0
	-- Les points de l'histoire sont aux mêmes endroits : cette invite a sa touche et sa place à elle.
	prompt.KeyboardKeyCode = Enum.KeyCode.U
	prompt.Exclusivity = Enum.ProximityPromptExclusivity.AlwaysShow
	prompt.UIOffset = Vector2.new(0, 80)
	prompt.Triggered:Connect(function()
		CuisineController.open()
	end)
	prompt.Parent = part
end

local function watch(tag: string, kind: string)
	for _, part in CollectionService:GetTagged(tag) do
		addPrompt(part, kind)
	end
	CollectionService:GetInstanceAddedSignal(tag):Connect(function(part: Instance)
		addPrompt(part, kind)
	end)
end

function CuisineController.start()
	if started then
		return
	end
	started = true
	RemoteClient.listen("CuisineChanged", function(payload: any)
		if type(payload) == "table" and payload.ok then
			state = payload
			changed()
		end
	end)
	RemoteClient.listen("RepasTable", function(payload: any)
		tableView = payload
		changed()
	end)
	RemoteClient.listen("RepasMeal", function(payload: any)
		meal = payload
		if type(payload) == "table" then
			if payload.stage == "start" and type(payload.line) == "string" then
				message = CuisineController.text(payload.line)
			elseif payload.stage == "end" then
				message = CuisineController.text(
					"cuisine_manger_fini",
					CuisineController.text("cuisine_plat_" .. tostring(payload.dish))
				)
			end
		end
		changed()
	end)
	RemoteClient.listen("CuisineSon", function(payload: any)
		if type(payload) ~= "table" then
			return
		end
		for _, callback in soundListeners do
			callback(tostring(payload.name), payload.gesture)
		end
		if type(payload.gesture) == "string" then
			for _, callback in gestureListeners do
				callback(payload.gesture)
			end
			-- Le geste de cuisson part déjà avec la réponse, qui connaît sa durée.
			local cooking = false
			for _, id in CuisineData.cookGesture do
				cooking = cooking or id == payload.gesture
			end
			if not cooking then
				bodyGesture(payload.gesture)
			end
		end
	end)
	watch(CuisineData.tableTag, "table")
	watch(CuisineData.fireTag, "feu")
	CuisineController.refresh()
end

return CuisineController
