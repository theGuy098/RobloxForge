--!strict
-- Page du passeur : les villes connues, leur prix et la durée du trajet. Le serveur décide de tout ; la page n'envoie
-- que des intentions (ville de départ affichée, destination).
-- Branchement : PageManager.register(gui, PasseurPage.id, PasseurPage.titleKey, PasseurPage.build), puis start().

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CarteNoms = require(Shared.data.carte.CarteNoms)
local PasseursData = require(Shared.data.PasseursData)
local Strings = require(Shared.data.Strings)
local Textes = require(Shared.data.textes.Marche)
local RemoteClient = require(script.Parent.Parent.Parent.controllers.RemoteClient)
local PageManager = require(script.Parent.Parent.PageManager)
local Theme = require(script.Parent.Parent.Theme)

local PasseurPage = {}

PasseurPage.id = "passeur"
PasseurPage.titleKey = "passeur_titre"

local BUTTON_WIDTH = 100
local PROMPT_DISTANCE = 10

local state: any = nil
local message = ""
local waiting = false

local function T(key: string, ...: any): string
	local pack: { [string]: string } = if Strings.getLanguage() == "en"
		then Textes.en
		else Textes.fr
	local template = pack[key] or key
	return if select("#", ...) == 0 then template else string.format(template, ...)
end

local function refusal(reason: any): string
	local key = "passeur_refus_" .. tostring(reason)
	return if Textes.fr[key] then T(key) else T("passeur_refus_autre")
end

local function townName(id: string): string
	for _, place in CarteNoms.villes do
		if place.id == id then
			return if Strings.getLanguage() == "en" then place.en else place.fr
		end
	end
	return id
end

local function redraw()
	if PageManager.current() == PasseurPage.id then
		PageManager.refresh()
	end
end

local function fetch()
	local ok, reply = RemoteClient.invoke("PasseurEtat")
	state = if ok then reply else nil
	redraw()
end

local function send(remote: string, ...: any)
	if waiting then
		return
	end
	waiting = true
	local args = table.pack(...)
	task.spawn(function()
		local ok, reply = RemoteClient.invoke(remote, table.unpack(args, 1, args.n))
		waiting = false
		if not ok then
			message = T("passeur_refus_autre")
		else
			message = if reply.reason ~= nil then refusal(reply.reason) else ""
			state = reply.state
		end
		redraw()
	end)
end

function PasseurPage.build(content: ScrollingFrame)
	Theme.clear(content)
	if content:FindFirstChildOfClass("UIListLayout") == nil then
		Theme.listLayout(content, Theme.gap)
	end
	if state == nil then
		PageManager.stateCard(content, "loading", T("coffre_charge"), nil, 1)
		return
	end
	local order = 0
	local function add(label: TextLabel)
		order += 1
		label.LayoutOrder = order
	end
	if message ~= "" then
		add(Theme.label(content, message, 15, Theme.colors.warn))
	end
	if state.trip ~= nil then
		add(Theme.title(content, T("passeur_en_route", townName(state.trip.to))))
		order += 1
		local cancel = Theme.button(
			content,
			T("passeur_annuler"),
			Theme.colors.accent,
			UDim2.new(1, 0, 0, Theme.touchSize)
		)
		cancel.LayoutOrder = order
		cancel.Activated:Connect(function()
			send("PasseurAnnuler")
		end)
		return
	end
	if not state.inTown then
		add(Theme.label(content, T("passeur_refus_not_here"), 15, Theme.colors.bad))
		return
	end
	add(Theme.title(content, T("passeur_entete", townName(state.town), state.load, state.capacity)))
	add(Theme.label(content, T("passeur_note"), 15, Theme.colors.muted))
	if state.blocked ~= nil then
		add(Theme.label(content, refusal(state.blocked), 15, Theme.colors.bad))
	elseif #state.destinations == 0 then
		add(Theme.label(content, T("passeur_aucune"), 15, Theme.colors.muted))
	end
	for _, destination in state.destinations do
		order += 1
		local row = Instance.new("Frame")
		row.BackgroundTransparency = 1
		row.Size = UDim2.new(1, 0, 0, Theme.touchSize)
		row.LayoutOrder = order
		row.Parent = content
		local label = Theme.label(
			row,
			T("passeur_ligne", townName(destination.to), destination.cost, destination.seconds),
			15
		)
		label.AutomaticSize = Enum.AutomaticSize.None
		label.Size = UDim2.new(1, -(BUTTON_WIDTH + Theme.gap), 1, 0)
		local go = Theme.button(
			row,
			T("passeur_partir"),
			Theme.colors.accent,
			UDim2.fromOffset(BUTTON_WIDTH, Theme.touchSize)
		)
		go.AnchorPoint = Vector2.new(1, 0)
		go.Position = UDim2.fromScale(1, 0)
		PageManager.setInactive(go, state.ecus < destination.cost)
		go.Activated:Connect(function()
			send("PasseurPartir", state.town, destination.to)
		end)
	end
end

local function addPrompt(part: Instance)
	if not part:IsA("BasePart") or part:FindFirstChild("PasseurPrompt") then
		return
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "PasseurPrompt"
	prompt.ActionText = T("passeur_titre")
	prompt.MaxActivationDistance = PROMPT_DISTANCE
	prompt.RequiresLineOfSight = false
	prompt.Triggered:Connect(function()
		PageManager.open(PasseurPage.id)
	end)
	prompt.Parent = part
end

function PasseurPage.start()
	for _, part in CollectionService:GetTagged(PasseursData.tag) do
		addPrompt(part)
	end
	CollectionService:GetInstanceAddedSignal(PasseursData.tag):Connect(addPrompt)
	PageManager.onChange(function(id: string?)
		if id == PasseurPage.id then
			state = nil
			message = ""
			task.spawn(fetch)
		end
	end)
	task.spawn(function()
		RemoteClient.listen("PasseurFin", function(payload: any)
			message = if payload.ok
				then T("passeur_arrive", townName(payload.to), payload.cost)
				else refusal(payload.reason)
			task.spawn(fetch)
		end)
	end)
end

return PasseurPage
