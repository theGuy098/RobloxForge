--!strict
-- Page des grands chantiers : étapes, besoins, dons, travail, caisses et plaque. Le serveur décide de tout ; la
-- page n'envoie que des intentions. Un don demande deux appuis (il retire des objets du sac).
-- Branchement : controllers/ChantierController.start().

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ChantierData = require(Shared.data.ChantierData)
local CookingData = require(Shared.data.CookingData)
local Strings = require(Shared.data.Strings)
local Textes = require(Shared.data.textes.Chantier)
local Monde = require(Shared.data.textes.Monde)
local ItemIcon = require(script.Parent.Parent.ItemIcon)
local RemoteClient = require(script.Parent.Parent.Parent.controllers.RemoteClient)
local PageManager = require(script.Parent.Parent.PageManager)
local Theme = require(script.Parent.Parent.Theme)

local ChantierPage = {}

ChantierPage.id = "chantier"
ChantierPage.titleKey = "chantier_titre"

local TOP_SHOWN = 5

local selected: string = ChantierData.list[1].id
local state: any = nil
local failed = false
local message = ""
local thanked = false -- le message est un remerciement, pas un refus
local armed = ""
local waiting = false
local names: { [string]: string } = {}

local function T(key: string, ...: any): string
	local english = Strings.getLanguage() == "en"
	local pack: { [string]: string } = if english then Textes.en else Textes.fr
	local world: { [string]: string } = if english then Monde.en else Monde.fr
	local template = pack[key] or world[key] or key
	return if select("#", ...) == 0 then template else string.format(template, ...)
end

local function number(value: number): string
	local text = tostring(math.floor(value))
	local separator = if Strings.getLanguage() == "en" then "," else " "
	local out = string.reverse((string.gsub(string.reverse(text), "(%d%d%d)", "%1" .. separator)))
	return if string.sub(out, 1, 1) == separator then string.sub(out, 2) else out
end

local function itemName(id: string): string
	if Strings.has("consumable_" .. id) then
		return Strings.get("consumable_" .. id)
	end
	-- Les plats cuisinés au feu s'appellent « plat_<plat> », nommés par les textes de la cuisine.
	local dish = "cuisine_plat_" .. string.sub(id, 6)
	if string.sub(id, 1, 5) == "plat_" and Strings.has(dish) then
		return Strings.get(dish)
	end
	for _, recipe in CookingData.recipes do
		if recipe.id == id then
			return recipe.name
		end
	end
	return ItemIcon.materialName(id)
end

local function refusal(reason: any): string
	for _, key in { "chantier_refus_" .. tostring(reason), "monde_refus_" .. tostring(reason) } do
		if Textes.fr[key] or Monde.fr[key] then
			return T(key)
		end
	end
	return T("chantier_refus_autre")
end

local function redraw()
	if PageManager.current() == ChantierPage.id then
		PageManager.refresh()
	end
end

local function fetch()
	local asked = selected
	local ok, reply = RemoteClient.invoke("ChantierInfo", asked)
	if asked ~= selected then
		return
	end
	failed = not ok or type(reply) ~= "table" or reply.ok ~= true
	-- Un refus passager (limite de cadence) ne doit pas effacer ce qui est déjà affiché.
	if not failed then
		state = reply
	end
	redraw()
end

local function send(remote: string, ...: any)
	if waiting then
		return
	end
	waiting = true
	armed = ""
	local args = table.pack(...)
	task.spawn(function()
		local ok, reply = RemoteClient.invoke(remote, table.unpack(args, 1, args.n))
		waiting = false
		thanked = ok and type(reply) == "table" and reply.ok == true
		if not ok or type(reply) ~= "table" then
			message = T("chantier_refus_autre")
		elseif not reply.ok then
			message = refusal(reply.reason)
		elseif reply.accepted ~= nil then
			message = T("chantier_merci", reply.accepted)
		else
			message = ""
		end
		fetch()
	end)
end

-- Choisit le chantier montré (avant ou après l'ouverture de la page).
function ChantierPage.select(chantierId: string)
	if chantierId == selected then
		return
	end
	selected = chantierId
	state, failed, message, armed = nil, false, "", ""
end

local function playerName(userId: string): string
	local known = names[userId]
	if known ~= nil then
		return known
	end
	names[userId] = "…"
	-- Différé : la réponse peut être immédiate, et la page est en train de se construire.
	task.defer(function()
		local ok, name = pcall(function()
			return Players:GetNameFromUserIdAsync(tonumber(userId) or 0)
		end)
		names[userId] = if ok and type(name) == "string" then name else "?"
		redraw()
	end)
	return names[userId]
end

function ChantierPage.build(content: ScrollingFrame)
	Theme.clear(content)
	if content:FindFirstChildOfClass("UIListLayout") == nil then
		Theme.listLayout(content, Theme.gap)
	end
	local order = 0
	local function add(item: GuiObject)
		order += 1
		item.LayoutOrder = order
	end
	local function say(text: string, color: Color3?, size: number?)
		add(Theme.label(content, text, size or 15, color))
	end
	local function button(caption: string, color: Color3?, parent: Instance?): TextButton
		local made = Theme.button(
			parent or content,
			caption,
			color or Theme.colors.accent,
			UDim2.new(1, 0, 0, Theme.touchSize)
		)
		made.TextWrapped = true
		if parent == nil then
			add(made)
		end
		return made
	end

	-- Choix du chantier : une rangée de quatre boutons.
	local tabs = Instance.new("Frame")
	tabs.Name = "Choix"
	tabs.BackgroundTransparency = 1
	tabs.Size = UDim2.new(1, 0, 0, Theme.touchSize)
	tabs.Parent = content
	add(tabs)
	Theme.listLayout(tabs, Theme.gap, true)
	local count = #ChantierData.list
	for index, chantier in ChantierData.list do
		local tab = button(
			T("monde_chantier_" .. chantier.id),
			if chantier.id == selected then Theme.colors.accentDeep else Theme.colors.accent,
			tabs
		)
		tab.Name = "Choix_" .. chantier.id
		tab.LayoutOrder = index
		tab.TextSize = 15
		tab.Size = UDim2.new(1 / count, -math.ceil(Theme.gap * (count - 1) / count), 1, 0)
		tab.Activated:Connect(function()
			if chantier.id ~= selected then
				ChantierPage.select(chantier.id)
				redraw()
				task.spawn(fetch)
			end
		end)
	end

	if state == nil then
		if failed then
			add(PageManager.stateCard(content, "error", T("chantier_erreur"), nil))
			button(T("chantier_reessayer")).Activated:Connect(function()
				failed = false
				redraw()
				task.spawn(fetch)
			end)
		else
			add(PageManager.stateCard(content, "loading", T("chantier_charge"), nil))
		end
		return
	end

	local progress, mine = state.progress, state.mine or {}
	local percent = math.floor(progress.fraction * 100)
	add(
		Theme.title(
			content,
			if progress.done
				then T("chantier_fini")
				else T("chantier_etape", progress.tier, percent)
		)
	)
	local total, setTotal = Theme.bar(content, Theme.colors.good, 14)
	setTotal(progress.fraction)
	add(total)
	if message ~= "" then
		say(message, if thanked then Theme.colors.good else Theme.colors.warn)
	end
	if mine.open == false then
		say(T("chantier_ferme"), Theme.colors.bad)
	elseif not progress.done then
		if mine.crate then
			say(T("chantier_caisse"))
		end
		if not mine.here then
			say(T("chantier_loin"), Theme.colors.muted)
		end
		if mine.canTake and not mine.crate then
			local take = button(T("chantier_prendre"))
			take.Activated:Connect(function()
				send("ChantierCrate", selected, "prendre")
			end)
		end
		if mine.here and mine.crate then
			local deliver = button(T("chantier_livrer"), Theme.colors.good)
			deliver.Activated:Connect(function()
				send("ChantierCrate", selected, "livrer")
			end)
		end
	end

	local chantier: any = nil
	for _, entry in ChantierData.list do
		if entry.id == selected then
			chantier = entry
		end
	end
	local offered = 0
	for _, need in chantier.needs do
		local got = progress.got[need.key] or 0
		say(T("chantier_besoin", T("monde_besoin_" .. need.key), number(got), number(need.target)))
		local bar, set = Theme.bar(content, Theme.colors.accent, 8)
		set(got / need.target)
		add(bar)
		if mine.open and mine.here then
			if need.key == "travail" and got < need.target then
				button(T("chantier_travail")).Activated:Connect(function()
					send("ChantierWork", selected)
				end)
			end
			for _, offer in mine.offers or {} do
				if offer.need == need.key then
					offered += 1
					local key = `{need.key}|{offer.item}`
					local confirm = armed == key
					local give = button(
						T(
							if confirm then "chantier_confirmer" else "chantier_donner",
							offer.amount,
							itemName(offer.item)
						),
						if confirm then Theme.colors.good else nil
					)
					give.Name = "Don_" .. offer.item
					give.Activated:Connect(function()
						if armed == key then
							send("ChantierGive", selected, need.key, offer.item, offer.amount)
						else
							armed = key
							redraw()
						end
					end)
				end
			end
		end
	end
	if mine.open and mine.here and offered == 0 and not progress.done then
		say(T("chantier_rien"), Theme.colors.muted)
	end

	add(Theme.title(content, T("chantier_plaque")))
	local plaque = state.plaque or { top = {}, others = {} }
	for index, entry in plaque.top do
		if index <= TOP_SHOWN then
			say(T("chantier_plaque_ligne", index, playerName(entry.userId), entry.points))
		end
	end
	local rest = math.max(0, #plaque.top - TOP_SHOWN) + #plaque.others
	if #plaque.top == 0 then
		say(T("chantier_plaque_vide"), Theme.colors.muted)
	elseif rest > 0 then
		say(T("chantier_plaque_autres", rest), Theme.colors.muted)
	end
end

function ChantierPage.open(chantierId: string?)
	if chantierId ~= nil then
		ChantierPage.select(chantierId)
	end
	PageManager.open(ChantierPage.id)
end

function ChantierPage.hook()
	PageManager.onChange(function(id: string?)
		if id == ChantierPage.id then
			failed, message, armed = false, "", ""
			task.spawn(fetch)
		end
	end)
end

return ChantierPage
