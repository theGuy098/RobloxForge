--!strict
-- Hôtel des ventes : la salle de la ville, mes lots, ce qui m'attend, et la mise en vente. Le serveur décide de tout ; la
-- page n'envoie que des intentions.
-- Branchement : PageManager.register(gui, Page.id, Page.titleKey, Page.build) puis Page.start().

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ArmorData = require(Shared.data.ArmorData)
local MarketData = require(Shared.data.MarketData)
local Strings = require(Shared.data.Strings)
local Textes = require(Shared.data.textes.Encheres)
local Encheres = require(Shared.logic.Encheres)
local RemoteClient = require(script.Parent.Parent.Parent.controllers.RemoteClient)
local ItemIcon = require(script.Parent.Parent.ItemIcon)
local PageListeFiche = require(script.Parent.Parent.PageListeFiche)
local PageManager = require(script.Parent.Parent.PageManager)
local Theme = require(script.Parent.Parent.Theme)

local Page = {}

Page.id = "encheres"
Page.titleKey = "encheres_titre"

local TAG = "EnchereVille"
local PROMPT_DISTANCE = 10
local PAGE_SIZE = 10

local state: any = nil
local message = ""
local waiting = false
local view = PageListeFiche.newView()
local raises: { [string]: number } = {} -- lot -> mise choisie au-dessus du minimum

-- Mise en vente en cours.
local form = {
	open = false,
	step = "form", -- "form" | "goods"
	key = nil :: string?,
	page = 1,
	quantity = 1,
	price = 10,
	duration = 2,
}

local function T(key: string, ...: any): string
	local pack: { [string]: string } = if Strings.getLanguage() == "en"
		then Textes.en
		else Textes.fr
	local template = pack[key] or key
	return if select("#", ...) == 0 then template else string.format(template, ...)
end

local function refusal(reason: any): string
	local key = "encheres_refus_" .. tostring(reason)
	return if Textes.fr[key] then T(key) else T("encheres_refus_autre")
end

-- Nom d'une clé « genre:identifiant » du sac, d'un lot ou du dépôt.
local function keyName(itemKey: string, detail: any): string
	local kind, id = string.match(itemKey, "^(%a+):(.+)$")
	if kind == "material" then
		return ItemIcon.materialName(id :: string)
	elseif kind == "consumable" then
		return Strings.get("consumable_" .. (id :: string))
	elseif kind == "book" and detail ~= nil then
		return Strings.get("class_" .. detail.classId)
	elseif detail ~= nil then
		local armor = ArmorData.byId[detail.defId]
		local name = if armor then armor.name else Strings.get("weapon_" .. detail.defId)
		return detail.givenName or name
	end
	return itemKey
end

local function durationText(seconds: number): string
	if seconds >= 2 * 86400 then
		return T("encheres_jours", math.ceil(seconds / 86400))
	elseif seconds >= 3600 then
		return T("encheres_heures", math.floor(seconds / 3600))
	end
	return T("encheres_minutes", math.max(1, math.floor(seconds / 60)))
end

local function iconOf(itemKey: string): ((parent: Instance, size: number) -> GuiObject)?
	local kind, id = string.match(itemKey, "^(%a+):(.+)$")
	if kind ~= "material" and kind ~= "consumable" then
		return nil
	end
	return function(parent: Instance, size: number): GuiObject
		return ItemIcon.create(parent, { kind = kind :: string, id = id :: string }, size)
	end
end

local function redraw()
	if PageManager.current() == Page.id then
		PageManager.refresh()
	end
end

local function fetch()
	local ok, reply = RemoteClient.invoke("EncheresEtat")
	state = if ok then reply else nil
	redraw()
end

-- Un seul envoi à la fois : un double appui n'envoie pas deux demandes.
local function send(done: string, remote: string, ...: any)
	if waiting or state == nil or not state.inTown then
		return
	end
	waiting = true
	local args = table.pack(state.town, ...)
	task.spawn(function()
		local ok, reply = RemoteClient.invoke(remote, table.unpack(args, 1, args.n))
		waiting = false
		if not ok or reply == nil then
			message = T("encheres_refus_autre")
		else
			message = if reply.ok then T(done) else refusal(reply.reason)
			state = reply.state
			if reply.ok and remote == "EnchereVendre" then
				form.open, form.key = false, nil
				view.selected = nil
			end
		end
		redraw()
	end)
end

---------------------------------------------------------------------------------------- Liste et fiches

local function lotFiche(lot: any): PageListeFiche.Fiche
	local notes = {
		T(if lot.hasBid then "encheres_meilleure" else "encheres_depart", lot.price),
		T("encheres_fin", durationText(lot.expiresIn)),
	}
	local fiche: PageListeFiche.Fiche = {
		title = T("encheres_ligne", keyName(lot.itemKey, lot.detail), lot.quantity),
		icon = iconOf(lot.itemKey),
		notes = notes,
	}
	if lot.mine then
		table.insert(notes, T("encheres_annuler_note"))
		fiche.action = {
			caption = T("encheres_annuler"),
			hold = true,
			blocked = lot.hasBid,
			how = if lot.hasBid then T("encheres_refus_has_bid") else nil,
			run = function()
				send("encheres_annule", "EnchereAnnuler", lot.id)
			end,
		}
		return fiche
	end
	if lot.leading then
		table.insert(notes, 1, T("encheres_tu_menes"))
	end
	table.insert(notes, T("encheres_sans_retour"))
	local amount = math.min(Encheres.rules.maxPrice, lot.minimum + (raises[lot.id] or 0))
	fiche.action = {
		caption = T("encheres_miser", amount),
		blocked = amount > state.ecus or amount < lot.minimum,
		how = if amount > state.ecus then T("encheres_refus_not_enough_ecus") else nil,
		run = function()
			raises[lot.id] = nil
			send("encheres_mise", "EnchereMiser", lot.id, amount)
		end,
	}
	fiche.more = function(parent: Instance)
		local step = math.max(1, lot.minimum // 10)
		for index, times in { 1, 5, 10 } do
			local button = Theme.button(
				parent,
				string.format("+%d", step * times),
				Theme.colors.accent,
				UDim2.new(1, 0, 0, Theme.touchSize)
			)
			button.LayoutOrder = index
			button.Activated:Connect(function()
				raises[lot.id] = (raises[lot.id] or 0) + step * times
				view.more = false
				redraw()
			end)
		end
	end
	return fiche
end

local function depotFiche(entry: any): PageListeFiche.Fiche
	return {
		title = T("encheres_ligne", keyName(entry.itemKey, entry.detail), entry.count),
		subtitle = T("encheres_depot"),
		icon = iconOf(entry.itemKey),
		action = {
			caption = T("encheres_retirer", entry.room),
			blocked = entry.room < 1,
			how = if entry.room < 1 then T("encheres_refus_too_heavy") else nil,
			run = function()
				send("encheres_retire", "EnchereRetirer", entry.itemKey, entry.room)
			end,
		},
	}
end

local function openForm()
	form.open, form.step, message = true, "form", ""
	redraw()
end

local function buildList(content: ScrollingFrame)
	local rows: { PageListeFiche.Row } = {}
	local fiches: { [string]: () -> PageListeFiche.Fiche } = {}
	for _, entry in state.depot do
		local id = "depot:" .. entry.itemKey
		table.insert(rows, {
			id = id,
			title = T("encheres_ligne", keyName(entry.itemKey, entry.detail), entry.count),
			note = T("encheres_depot"),
			tone = "positif",
			filter = "depot",
		})
		fiches[id] = function()
			return depotFiche(entry)
		end
	end
	for _, lot in state.lots do
		local left = durationText(lot.expiresIn)
		table.insert(rows, {
			id = lot.id,
			title = T("encheres_ligne", keyName(lot.itemKey, lot.detail), lot.quantity),
			note = if lot.mine
				then T("encheres_note_mien", left)
				elseif lot.leading then T("encheres_note_mene", left)
				else T("encheres_note_autre", lot.price, left),
			tone = if lot.leading then "positif" else nil,
			filter = if lot.mine then "mine" else "hall",
		})
		fiches[lot.id] = function()
			return lotFiche(lot)
		end
	end
	table.insert(rows, {
		id = "new",
		title = T("encheres_vendre"),
		note = T("encheres_vendre_note"),
		filter = "mine",
	})
	fiches.new = function()
		return {
			title = T("encheres_vendre"),
			notes = { T("encheres_vendre_note"), T("encheres_aide") },
			action = { caption = T("encheres_vendre"), run = openForm },
		}
	end
	PageListeFiche.build(content, {
		help = if message ~= "" then message else T("encheres_aide"),
		money = T("encheres_argent", state.ecus),
		empty = T("encheres_vide"),
		filters = {
			{ id = "hall", label = T("encheres_salle") },
			{ id = "mine", label = T("encheres_miens") },
			{ id = "depot", label = T("encheres_depot") },
		},
		rows = rows,
		fiche = function(id: string)
			local make = fiches[id]
			return if make then make() else nil
		end,
	}, view)
end

---------------------------------------------------------------------------------- Mise en vente

local function formButton(
	parent: Instance,
	order: number,
	caption: string,
	run: () -> (),
	color: Color3?
): TextButton
	local button = Theme.button(
		parent,
		caption,
		color or Theme.colors.accent,
		UDim2.new(1, -12, 0, Theme.touchSize)
	)
	button.LayoutOrder = order
	button.TextSize = 15
	button.TextWrapped = true
	button.Activated:Connect(run)
	return button
end

local function text(parent: Instance, order: number, value: string, color: Color3?)
	local label = Theme.label(parent, value, 15, color)
	label.Size = UDim2.new(1, -12, 0, 0)
	label.LayoutOrder = order
end

-- Valeur et ses boutons.
local function stepper(
	parent: Instance,
	order: number,
	caption: string,
	steps: { number },
	apply: (number) -> ()
)
	text(parent, order, caption)
	local row = Theme.frame(parent, nil, UDim2.new(1, -12, 0, Theme.touchSize))
	row.BackgroundTransparency = 1
	row.LayoutOrder = order + 1
	local n = #steps
	for index, step in steps do
		local button = Theme.button(
			row,
			string.format("%+d", step),
			Theme.colors.accent,
			UDim2.new(1 / n, -8, 1, 0)
		)
		button.Position = UDim2.new((index - 1) / n, 4, 0, 0)
		button.TextSize = 15
		button.Activated:Connect(function()
			apply(step)
			redraw()
		end)
	end
end

local function chosen(): any
	for _, entry in state.goods do
		if entry.itemKey == form.key then
			return entry
		end
	end
	return nil
end

local function buildForm(content: ScrollingFrame)
	local entry = chosen()
	text(content, 1, if message ~= "" then message else T("encheres_aide"))
	formButton(content, 2, T("encheres_retour"), function()
		form.open, message = false, ""
		redraw()
	end)
	formButton(
		content,
		3,
		T("encheres_choix", if entry then keyName(entry.itemKey, entry.detail) else "?"),
		function()
			form.step, form.page = "goods", 1
			redraw()
		end,
		Theme.colors.good
	)
	local most = if entry then entry.count else 1
	form.quantity = math.clamp(form.quantity, 1, most)
	if most > 1 then
		stepper(
			content,
			4,
			T("encheres_quantite", form.quantity),
			{ -100, -10, -1, 1, 10, 100 },
			function(step)
				form.quantity = math.clamp(form.quantity + step, 1, most)
			end
		)
	end
	stepper(
		content,
		6,
		T("encheres_prix", form.price),
		{ -100, -10, -1, 1, 10, 100 },
		function(step)
			form.price = math.clamp(form.price + step, 1, Encheres.rules.maxPrice)
		end
	)
	local hours = Encheres.rules.durations[form.duration] // 3600
	formButton(content, 8, T("encheres_duree", hours), function()
		form.duration = form.duration % #Encheres.rules.durations + 1
		redraw()
	end)
	local fee = Encheres.listingFee(form.price, state.vip)
	local tax = if state.vip then MarketData.rates.vip else MarketData.rates.standard
	text(content, 9, T("encheres_frais", fee, math.floor(tax.saleTax * 100 + 0.5)))
	local why: string? = nil
	if entry == nil then
		why = T(if #state.goods == 0 then "encheres_rien" else "encheres_choisir")
	elseif fee > state.ecus then
		why = T("encheres_refus_not_enough_ecus")
	end
	if why then
		text(content, 10, why, Theme.colors.bad)
	end
	local publish = formButton(content, 11, T("encheres_publier"), function()
		local key = form.key
		if why ~= nil or key == nil then
			return
		end
		send("encheres_publie", "EnchereVendre", key, form.quantity, form.price, form.duration)
	end, Theme.colors.good)
	publish.Name = "Publish"
	if why then
		PageManager.setInactive(publish, true)
	end
end

local function buildGoods(content: ScrollingFrame)
	local list = state.goods
	local pages = math.max(1, math.ceil(#list / PAGE_SIZE))
	form.page = math.min(form.page, pages)
	formButton(content, 1, T("encheres_retour"), function()
		form.step = "form"
		redraw()
	end)
	text(content, 2, T("encheres_page", form.page, pages))
	for index = (form.page - 1) * PAGE_SIZE + 1, math.min(#list, form.page * PAGE_SIZE) do
		local entry = list[index]
		local caption = T("encheres_ligne", keyName(entry.itemKey, entry.detail), entry.count)
		formButton(content, 2 + index, caption, function()
			form.key, form.step, form.quantity = entry.itemKey, "form", 1
			redraw()
		end)
	end
	if pages > 1 then
		formButton(content, 10000, T("encheres_suite"), function()
			form.page = form.page % pages + 1
			content.CanvasPosition = Vector2.new()
			redraw()
		end)
	end
end

----------------------------------------------------------------------------------------------- Page

function Page.build(content: ScrollingFrame)
	Theme.clear(content)
	if content:FindFirstChildOfClass("UIListLayout") == nil then
		Theme.listLayout(content, Theme.gap)
	end
	content.ScrollingEnabled = true
	if state == nil then
		PageManager.stateCard(content, "loading", T("encheres_charge"), nil, 1)
	elseif not state.inTown then
		PageManager.stateCard(content, "error", T("encheres_hors_ville"), nil, 1)
	elseif state.offline then
		PageManager.stateCard(content, "error", T("encheres_refus_autre"), nil, 1)
	elseif not form.open then
		buildList(content)
	elseif form.step == "goods" then
		buildGoods(content)
	else
		buildForm(content)
	end
end

local function addPrompt(part: Instance)
	if not part:IsA("BasePart") or part:FindFirstChild("EncherePrompt") then
		return
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "EncherePrompt"
	prompt.ActionText = T("encheres_ouvrir")
	prompt.MaxActivationDistance = PROMPT_DISTANCE
	prompt.RequiresLineOfSight = false
	prompt.Triggered:Connect(function()
		PageManager.open(Page.id)
	end)
	prompt.Parent = part
end

function Page.start()
	for _, part in CollectionService:GetTagged(TAG) do
		addPrompt(part)
	end
	CollectionService:GetInstanceAddedSignal(TAG):Connect(addPrompt)
	PageManager.onChange(function(id: string?)
		if id == Page.id then
			state, message = nil, ""
			form.open = false
			view = PageListeFiche.newView()
			task.spawn(fetch)
		end
	end)
	RemoteClient.listen("EnchereNouvelle", function()
		message = T("encheres_nouvelle")
		if PageManager.current() == Page.id then
			task.spawn(fetch)
		end
	end)
end

return Page
