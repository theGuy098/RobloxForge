--!strict
-- Atelier côté client : objet choisi, devis du serveur, confirmation en deux temps et demandes entre joueurs.
-- Aucune règle ici : prix, chances et résultats viennent de RepairService.
-- Démarré par AtelierPage.start, quand le drapeau « atelier » est allumé.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Strings = require(Shared.data.Strings)
local RemoteClient = require(script.Parent.RemoteClient)
local State = require(script.Parent.State)
local ServerConfig = require(Shared.data.ServerConfig)

-- Drapeau `gestesVie` : le corps répare. Éteint, rien n'est chargé et rien ne change.
local Geste = if (ServerConfig.features :: any).gestesVie == true
	then require(script.Parent.GesteVieController)
	else nil

export type Confirm = { action: string, itemId: string, target: number? }

local AtelierController = {}

AtelierController.pageId = "atelier"
AtelierController.titleKey = "atelier_titre"

-- Invite posée sur une enclume (studs), et portée d'une demande à un autre artisan (voir RepairService).
local PROMPT_DISTANCE = 10
local ARTISAN_RANGE = 24
-- Une demande reçue reste valable ce temps (secondes, voir RepairService).
local REQUEST_SECONDS = 60

local started = false
local selected: string? = nil
local quote: any = nil
local quoteRefusal: string? = nil
local confirm: Confirm? = nil
local message = ""
local draft = ""
local busy = false
local asked: any = nil
local lastAutoOpen = -REQUEST_SECONDS
local listeners: { () -> () } = {}
local openPage: (() -> ())? = nil

-- Texte avec arguments {1}, {2} (format de textes/Atelier).
function AtelierController.text(key: string, ...: any): string
	local args = { ... }
	return (
		string.gsub(Strings.get(key), "{(%d)}", function(index: string): string
			return tostring(args[tonumber(index) :: number] or "")
		end)
	)
end

local T = AtelierController.text

local function changed()
	for _, listener in listeners do
		listener()
	end
end

function AtelierController.onChange(listener: () -> ())
	table.insert(listeners, listener)
end

function AtelierController.setOpener(callback: () -> ())
	openPage = callback
end

-- Objet du sac, tel que la forge l'a envoyé.
function AtelierController.item(itemId: string?): any
	local forge = State.forge
	if forge == nil or itemId == nil then
		return nil
	end
	for _, item in forge.items do
		if item.id == itemId then
			return item
		end
	end
	return nil
end

function AtelierController.selected(): string?
	return selected
end

function AtelierController.quote(): (any, string?)
	return quote, quoteRefusal
end

function AtelierController.confirmation(): Confirm?
	return confirm
end

function AtelierController.message(): string
	return message
end

function AtelierController.draft(): string
	return draft
end

function AtelierController.setDraft(value: string)
	draft = value
end

function AtelierController.request(): any
	if asked ~= nil and os.clock() - asked.at > REQUEST_SECONDS then
		asked = nil
	end
	return asked
end

-- Message clair pour chaque refus du serveur.
local function refusal(reply: any): string
	local reason = if type(reply) == "table" then reply.reason else nil
	local key = "atelier_refus_" .. tostring(reason)
	return if Strings.has(key) then T(key) else T("atelier_refus_indisponible")
end

function AtelierController.refresh()
	local itemId = selected
	quote, quoteRefusal = nil, nil
	if itemId == nil then
		changed()
		return
	end
	local ok, reply = RemoteClient.invoke("AtelierQuote", itemId)
	-- Le joueur a pu changer d'objet pendant l'attente.
	if selected ~= itemId then
		return
	end
	if ok and type(reply) == "table" and reply.ok then
		quote = reply
	else
		quoteRefusal = refusal(if ok then reply else nil)
	end
	changed()
end

function AtelierController.select(itemId: string?)
	selected, confirm, message, draft = itemId, nil, "", ""
	quote, quoteRefusal = nil, nil
	changed()
	AtelierController.refresh()
end

function AtelierController.open()
	confirm, message = nil, ""
	if openPage ~= nil then
		openPage()
	end
	AtelierController.refresh()
end

-- Envoie une intention, une seule à la fois ; renvoie la réponse si elle est acceptée.
local function send(remote: string, ...: any): any
	if busy then
		return nil
	end
	busy = true
	confirm, message = nil, ""
	local ok, reply = RemoteClient.invoke(remote, ...)
	busy = false
	if ok and type(reply) == "table" and reply.ok then
		return reply
	end
	message = refusal(if ok then reply else nil)
	return nil
end

function AtelierController.repair(kind: string)
	local itemId = selected
	if itemId == nil then
		return
	end
	local reply = send("AtelierRepair", itemId, kind)
	if reply ~= nil then
		message = T("atelier_repare_fait", reply.durability, reply.price)
		if Geste ~= nil then
			Geste.jouer("reparer", { tours = 1 })
		end
	end
	AtelierController.refresh()
end

-- Premier temps : ne fait qu'ouvrir la confirmation.
function AtelierController.ask(action: string, target: number?)
	if selected ~= nil then
		confirm = { action = action, itemId = selected, target = target }
		message = ""
		changed()
	end
end

function AtelierController.cancel()
	confirm = nil
	changed()
end

function AtelierController.upgrade(target: number)
	local itemId = selected
	if itemId == nil then
		return
	end
	local reply = send("AtelierUpgrade", itemId, target)
	if reply ~= nil then
		message = if reply.success
			then T("atelier_ameliore_reussi", reply.upgrade)
			else T("atelier_ameliore_rate")
	end
	AtelierController.refresh()
end

local function melt(itemId: string)
	local reply = send("AtelierMelt", itemId)
	if reply == nil then
		AtelierController.refresh()
		return
	end
	local parts = {}
	for material, count in reply.materials do
		table.insert(parts, string.format("%s x%d", Strings.get("material_" .. material), count))
	end
	table.sort(parts)
	selected, quote, draft = nil, nil, ""
	message = T("atelier_fondu", table.concat(parts, ", "))
	changed()
end

-- Second temps : fait l'action confirmée.
function AtelierController.confirm()
	local pending = confirm
	if pending == nil or pending.itemId ~= selected then
		return
	end
	if pending.action == "melt" then
		melt(pending.itemId)
	elseif pending.action == "upgrade" and pending.target ~= nil then
		AtelierController.upgrade(pending.target)
	end
end

function AtelierController.rename()
	local itemId = selected
	if itemId == nil or draft == "" then
		return
	end
	local reply = send("AtelierName", itemId, string.sub(draft, 1, 64))
	if reply ~= nil then
		draft = ""
		message = T("atelier_nomme_fait", reply.name)
	end
	AtelierController.refresh()
end

-- Joueurs assez proches pour réparer : { userId, name }.
function AtelierController.neighbours(): { { userId: number, name: string } }
	local result = {}
	local me = Players.LocalPlayer
	local mine = me.Character and me.Character:FindFirstChild("HumanoidRootPart")
	if mine == nil or not mine:IsA("BasePart") then
		return result
	end
	for _, other in Players:GetPlayers() do
		local root = other ~= me
			and other.Character
			and other.Character:FindFirstChild("HumanoidRootPart")
		if
			root
			and root:IsA("BasePart")
			and (root.Position - mine.Position).Magnitude <= ARTISAN_RANGE
		then
			table.insert(result, { userId = other.UserId, name = other.DisplayName })
		end
	end
	return result
end

function AtelierController.askArtisan(userId: number, name: string)
	local itemId = selected
	if itemId == nil then
		return
	end
	local reply = send("AtelierAsk", userId, itemId)
	if reply ~= nil then
		message = T("atelier_demande_envoyee", name, reply.price)
	end
	changed()
end

function AtelierController.accept()
	local request = AtelierController.request()
	if request == nil then
		return
	end
	asked = nil
	local reply = send("AtelierAccept", request.userId)
	if reply ~= nil then
		message = T("atelier_accepte_fait", reply.earned)
	end
	changed()
end

function AtelierController.decline()
	asked = nil
	changed()
end

local function received(payload: any)
	if type(payload) ~= "table" or type(payload.userId) ~= "number" then
		return
	end
	asked = table.clone(payload)
	asked.at = os.clock()
	-- La page ne s'ouvre d'elle-même qu'une fois par minute, pour qu'on ne puisse pas harceler un artisan.
	if openPage ~= nil and os.clock() - lastAutoOpen >= REQUEST_SECONDS then
		lastAutoOpen = os.clock()
		openPage()
	end
	changed()
end

local function addPrompt(anvil: Instance)
	if
		not (anvil:IsA("BasePart") or anvil:IsA("Attachment"))
		or anvil:FindFirstChild("AtelierPrompt")
	then
		return
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "AtelierPrompt"
	prompt.ActionText = T("atelier_ouvrir")
	prompt.ObjectText = T("atelier_titre")
	prompt.MaxActivationDistance = PROMPT_DISTANCE
	prompt.RequiresLineOfSight = false
	prompt.HoldDuration = 0
	-- L'enclume porte déjà l'invite de la forge : sans cela Roblox n'en montre qu'une des deux.
	prompt.Exclusivity = Enum.ProximityPromptExclusivity.AlwaysShow
	prompt.UIOffset = Vector2.new(0, -90)
	prompt.KeyboardKeyCode = Enum.KeyCode.P -- E : la forge ; N : le Destin
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonY
	prompt.Triggered:Connect(AtelierController.open)
	prompt.Parent = anvil
end

local function watch(tag: string, name: string?)
	local function consider(instance: Instance)
		if name == nil or instance.Name == name then
			addPrompt(instance)
		end
	end
	for _, instance in CollectionService:GetTagged(tag) do
		consider(instance)
	end
	CollectionService:GetInstanceAddedSignal(tag):Connect(consider)
end

function AtelierController.start()
	if started then
		return
	end
	started = true
	RemoteClient.listen("AtelierAsked", received)
	-- Mêmes enclumes que ForgeService.
	watch("Forge")
	watch("PointCarte", "enclume")
end

return AtelierController
