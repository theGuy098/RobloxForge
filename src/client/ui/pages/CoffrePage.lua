--!strict
-- Page du coffre de la ville : ranger ce qu'on porte, reprendre ce qu'on a laissé. Le serveur décide de tout ; la
-- page n'envoie que des intentions (ville affichée, objet, quantité).
-- Branchement : PageManager.register(gui, CoffrePage.id, CoffrePage.titleKey, CoffrePage.build) puis CoffrePage.start().

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ArmorData = require(Shared.data.ArmorData)
local CoffresData = require(Shared.data.CoffresData)
local CarteNoms = require(Shared.data.carte.CarteNoms)
local ServerConfig = require(Shared.data.ServerConfig)
local Strings = require(Shared.data.Strings)
local Noms = require(Shared.data.noms.Noms)
local Textes = require(Shared.data.textes.Marche)
local RemoteClient = require(script.Parent.Parent.Parent.controllers.RemoteClient)
local ItemIcon = require(script.Parent.Parent.ItemIcon)
local PageManager = require(script.Parent.Parent.PageManager)
local Theme = require(script.Parent.Parent.Theme)

-- Drapeau `gestesVie` : le corps ouvre le coffre pendant que la page paraît.
local Geste = if (ServerConfig.features :: any).gestesVie == true
	then require(script.Parent.Parent.Parent.controllers.GesteVieController)
	else nil

local CoffrePage = {}

CoffrePage.id = "coffre"
CoffrePage.titleKey = "coffre_titre"

local BUTTON_WIDTH = 88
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

local function nameOf(itemKey: string, detail: any): string
	local kind, id = string.match(itemKey, "^(%a+):(.+)$")
	if kind == "material" then
		return ItemIcon.materialName(id :: string)
	elseif kind == "consumable" then
		return Noms.dire(Strings.get("consumable_" .. (id :: string)))
	elseif kind == "item" and detail ~= nil then
		local armor = ArmorData.byId[detail.defId]
		return Noms.dire(if armor then armor.name else Strings.get("weapon_" .. detail.defId))
	end
	return itemKey
end

local function redraw()
	if PageManager.current() == CoffrePage.id then
		PageManager.refresh()
	end
end

local function fetch()
	local ok, reply = RemoteClient.invoke("CoffreEtat")
	state = if ok then reply else nil
	redraw()
end

-- Un seul envoi à la fois : un double appui n'envoie pas deux demandes.
local function send(remote: string, itemKey: string, quantity: number)
	if waiting or state == nil or not state.inTown then
		return
	end
	waiting = true
	task.spawn(function()
		local ok, reply = RemoteClient.invoke(remote, state.town, itemKey, quantity)
		waiting = false
		if not ok then
			message = T("coffre_refus_autre")
		elseif reply.ok then
			message = ""
			state = reply.state
		else
			local key = "coffre_refus_" .. tostring(reply.reason)
			message = if Textes.fr[key] then T(key) else T("coffre_refus_autre")
			state = reply.state
		end
		redraw()
	end)
end

local function line(content: Instance, order: number, entry: any, remote: string, verb: string)
	local row = Instance.new("Frame")
	row.BackgroundTransparency = 1
	row.Size = UDim2.new(1, 0, 0, Theme.touchSize)
	row.LayoutOrder = order
	row.Parent = content
	local label =
		Theme.label(row, T("coffre_ligne", nameOf(entry.itemKey, entry.detail), entry.count), 15)
	label.AutomaticSize = Enum.AutomaticSize.None
	label.Size = UDim2.new(1, -(BUTTON_WIDTH + Theme.gap) * 2, 1, 0)
	local function button(position: number, caption: string, quantity: number)
		local b = Theme.button(
			row,
			caption,
			Theme.colors.accent,
			UDim2.fromOffset(BUTTON_WIDTH, Theme.touchSize)
		)
		b.AnchorPoint = Vector2.new(1, 0)
		b.Position = UDim2.new(1, -position * (BUTTON_WIDTH + Theme.gap), 0, 0)
		b.TextSize = 15
		b.Activated:Connect(function()
			send(remote, entry.itemKey, quantity)
		end)
	end
	if entry.count > 1 then
		button(1, verb .. " " .. T("coffre_un"), 1)
		button(0, verb .. " " .. T("coffre_tout"), entry.count)
	else
		button(0, verb, 1)
	end
end

function CoffrePage.build(content: ScrollingFrame)
	Theme.clear(content)
	if content:FindFirstChildOfClass("UIListLayout") == nil then
		Theme.listLayout(content, Theme.gap)
	end
	if state == nil then
		PageManager.stateCard(content, "loading", T("coffre_charge"), nil, 1)
		return
	end
	if not state.inTown then
		PageManager.stateCard(content, "error", T("coffre_refus_not_here"), nil, 1)
		return
	end
	local town = state.town
	for _, place in CarteNoms.villes do
		if place.id == state.town then
			town = if Strings.getLanguage() == "en" then place.en else place.fr
		end
	end
	local order = 0
	local function add(label: TextLabel)
		order += 1
		label.LayoutOrder = order
	end
	add(Theme.title(content, T("coffre_entete", town, state.used, state.slots)))
	add(Theme.label(content, T("coffre_note"), 15, Theme.colors.muted))
	if message ~= "" then
		add(Theme.label(content, message, 15, Theme.colors.bad))
	end
	add(Theme.title(content, T("coffre_dans_coffre")))
	if #state.chest == 0 then
		add(Theme.label(content, T("coffre_vide"), 15, Theme.colors.muted))
	end
	for _, entry in state.chest do
		order += 1
		line(content, order, entry, "CoffreRetirer", T("coffre_retirer"))
	end
	add(Theme.title(content, T("coffre_dans_sac")))
	if #state.bag == 0 then
		add(Theme.label(content, T("coffre_sac_vide"), 15, Theme.colors.muted))
	end
	for _, entry in state.bag do
		order += 1
		line(content, order, entry, "CoffreDeposer", T("coffre_deposer"))
	end
end

local function addPrompt(part: Instance)
	if not part:IsA("BasePart") or part:FindFirstChild("CoffrePrompt") then
		return
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "CoffrePrompt"
	prompt.ActionText = T("coffre_titre")
	prompt.MaxActivationDistance = PROMPT_DISTANCE
	prompt.RequiresLineOfSight = false
	prompt.Triggered:Connect(function()
		if Geste ~= nil then
			Geste.jouer("ouvrir_coffre", { face = part.Position })
		end
		PageManager.open(CoffrePage.id)
	end)
	prompt.Parent = part
end

function CoffrePage.start()
	for _, part in CollectionService:GetTagged(CoffresData.tag) do
		addPrompt(part)
	end
	CollectionService:GetInstanceAddedSignal(CoffresData.tag):Connect(addPrompt)
	PageManager.onChange(function(id: string?)
		if id == CoffrePage.id then
			state = nil
			message = ""
			task.spawn(fetch)
		end
	end)
end

return CoffrePage
