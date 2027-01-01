--!strict
-- Contrats entre joueurs : le tableau de la ville, mes commandes, ce qui m'attend, et le modèle de commande (aucun
-- texte libre). Le serveur décide de tout ; la page n'envoie que des intentions.
-- Branchement : PageManager.register(gui, Page.id, Page.titleKey, Page.build) puis Page.start().

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ArmorData = require(Shared.data.ArmorData)
local ConsumableData = require(Shared.data.ConsumableData)
local MaterialData = require(Shared.data.MaterialData)
local Strings = require(Shared.data.Strings)
local Textes = require(Shared.data.textes.ContratsJoueurs)
local ContratJoueur = require(Shared.logic.ContratJoueur)
local ItemStats = require(Shared.logic.ItemStats)
local RemoteClient = require(script.Parent.Parent.Parent.controllers.RemoteClient)
local ItemIcon = require(script.Parent.Parent.ItemIcon)
local PageListeFiche = require(script.Parent.Parent.PageListeFiche)
local PageManager = require(script.Parent.Parent.PageManager)
local Theme = require(script.Parent.Parent.Theme)

local Page = {}

Page.id = "contrats_joueurs"
Page.titleKey = "contratj_titre"

local TAG = "ContratVille"
local PROMPT_DISTANCE = 10
local PAGE_SIZE = 10
local ARMOR_SLOTS = { "casque", "plastron", "bottes" }
local KINDS = { "material", "consumable", "item" }

local state: any = nil
local message = ""
local waiting = false
local view = PageListeFiche.newView()
local picked: { [string]: string } = {} -- contrat -> objet à livrer

-- Modèle de commande en cours.
local form = {
	open = false,
	step = "form", -- "form" | "group" | "items"
	kind = "material",
	id = nil :: string?, -- matériau (sans rareté), consommable ou famille d'objet
	family = "",
	page = 1,
	rarity = "commun",
	level = 0,
	quantity = 10,
	price = 5,
	duration = 1,
}

local function T(key: string, ...: any): string
	local pack: { [string]: string } = if Strings.getLanguage() == "en"
		then Textes.en
		else Textes.fr
	local template = pack[key] or key
	return if select("#", ...) == 0 then template else string.format(template, ...)
end

local function refusal(reason: any): string
	local key = "contratj_refus_" .. tostring(reason)
	return if Textes.fr[key] then T(key) else T("contratj_refus_autre")
end

local function familyName(family: string): string
	local slot = string.match(family, "^armure_(.+)$")
	return if slot then T("contratj_armure_" .. slot) else Strings.get("category_" .. family)
end

local function rarityName(rarity: string): string
	return Strings.get("item_rarity_" .. rarity)
end

-- Nom d'une clé « genre:identifiant » du sac ou du dépôt.
local function keyName(itemKey: string, detail: any): string
	local kind, id = string.match(itemKey, "^(%a+):(.+)$")
	if kind == "material" then
		return ItemIcon.materialName(id :: string)
	elseif kind == "consumable" then
		return Strings.get("consumable_" .. (id :: string))
	elseif detail ~= nil then
		local armor = ArmorData.byId[detail.defId]
		return if armor then armor.name else Strings.get("weapon_" .. detail.defId)
	end
	return itemKey
end

local function wantName(want: any): string
	if want.kind == "item" then
		return familyName(want.id)
	end
	return keyName(want.kind .. ":" .. want.id, nil)
end

local function durationText(seconds: number): string
	if seconds >= 86400 then
		return T("contratj_jours", math.ceil(seconds / 86400))
	elseif seconds >= 3600 then
		return T("contratj_heures", math.floor(seconds / 3600))
	end
	return T("contratj_minutes", math.max(1, math.floor(seconds / 60)))
end

local function iconOf(want: any): ((parent: Instance, size: number) -> GuiObject)?
	if want.kind == "item" then
		return nil
	end
	return function(parent: Instance, size: number): GuiObject
		return ItemIcon.create(parent, { kind = want.kind, id = want.id }, size)
	end
end

local function redraw()
	if PageManager.current() == Page.id then
		PageManager.refresh()
	end
end

local function fetch()
	local ok, reply = RemoteClient.invoke("ContratsJoueursEtat")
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
			message = T("contratj_refus_autre")
		else
			message = if reply.ok then T(done) else refusal(reply.reason)
			state = reply.state
			if reply.ok and remote == "ContratPoster" then
				form.open = false
				view.selected = nil
			end
		end
		redraw()
	end)
end

---------------------------------------------------------------------------------------- Liste et fiches

local function openForm()
	form.open, form.step, message = true, "form", ""
	redraw()
end

local function contractFiche(contract: any): PageListeFiche.Fiche
	local want = contract.want
	local notes = {
		T("contratj_reste", contract.remaining, contract.total),
		T("contratj_echeance", durationText(contract.expiresIn)),
	}
	if want.kind == "item" then
		table.insert(
			notes,
			T("contratj_exige", rarityName(want.minRarity or "commun"), want.minLevel or 0)
		)
		table.insert(notes, T("contratj_neuf"))
	end
	local fiche: PageListeFiche.Fiche = {
		title = T("contratj_ligne", wantName(want), contract.remaining),
		subtitle = T("contratj_prix", contract.unitPrice, contract.unitPrice * contract.remaining),
		icon = iconOf(want),
		notes = notes,
	}
	if contract.mine then
		table.insert(notes, T("contratj_annuler_note"))
		fiche.action = {
			caption = T("contratj_annuler"),
			hold = true,
			run = function()
				send("contratj_annule", "ContratAnnuler", contract.id)
			end,
		}
		return fiche
	end

	local quantity = math.min(contract.have, contract.remaining)
	local chosen: any = nil
	if want.kind == "item" then
		quantity = math.min(quantity, 1)
		for _, item in contract.items do
			if item.uid == picked[contract.id] then
				chosen = item
			end
		end
		chosen = chosen or contract.items[1]
		if chosen then
			table.insert(
				notes,
				1,
				T(
					"contratj_objet_choisi",
					chosen.detail.itemLevel,
					rarityName(chosen.detail.rarity)
				)
			)
		end
		if #contract.items > 1 then
			fiche.more = function(parent: Instance)
				for index, item in contract.items do
					local button = Theme.button(
						parent,
						T(
							"contratj_objet",
							keyName("item:" .. item.uid, item.detail),
							item.detail.itemLevel
						),
						Theme.colors.accent,
						UDim2.new(1, 0, 0, Theme.touchSize)
					)
					button.TextSize = 15
					button.TextWrapped = true
					button.LayoutOrder = index
					button.Activated:Connect(function()
						picked[contract.id] = item.uid
						view.more = false
						redraw()
					end)
				end
			end
		end
	else
		table.insert(notes, T("contratj_tu_as", contract.have))
	end
	local pay = contract.unitPrice * math.max(1, quantity)
	local fee = ContratJoueur.feeOf(pay, state.vip)
	if quantity > 0 then
		table.insert(notes, 1, T("contratj_tu_recois", pay - fee, fee))
	end
	fiche.action = {
		caption = if want.kind == "item"
			then T("contratj_livrer_objet")
			else T("contratj_livrer", quantity),
		blocked = quantity < 1,
		how = if quantity < 1 then T("contratj_rien_a_livrer") else nil,
		run = function()
			send(
				"contratj_livre",
				"ContratRemplir",
				contract.id,
				quantity,
				if chosen then chosen.uid else ""
			)
		end,
	}
	return fiche
end

local function depotFiche(entry: any): PageListeFiche.Fiche
	return {
		title = T("contratj_ligne", keyName(entry.itemKey, entry.detail), entry.count),
		subtitle = T("contratj_depot"),
		action = {
			caption = T("contratj_retirer", entry.room),
			blocked = entry.room < 1,
			how = if entry.room < 1 then T("contratj_refus_too_heavy") else nil,
			run = function()
				send("contratj_retire", "ContratRetirer", entry.itemKey, entry.room)
			end,
		},
	}
end

local function buildList(content: ScrollingFrame)
	local rows: { PageListeFiche.Row } = {}
	local fiches: { [string]: () -> PageListeFiche.Fiche } = {}
	for _, entry in state.depot do
		local id = "depot:" .. entry.itemKey
		table.insert(rows, {
			id = id,
			title = T("contratj_ligne", keyName(entry.itemKey, entry.detail), entry.count),
			note = T("contratj_depot"),
			tone = "positif",
			filter = "depot",
		})
		fiches[id] = function()
			return depotFiche(entry)
		end
	end
	table.insert(rows, {
		id = "new",
		title = T("contratj_nouveau"),
		note = T("contratj_nouveau_note"),
		filter = "mine",
	})
	fiches.new = function()
		return {
			title = T("contratj_nouveau"),
			notes = { T("contratj_nouveau_note"), T("contratj_aide") },
			action = { caption = T("contratj_nouveau"), run = openForm },
		}
	end
	for _, contract in state.contracts do
		local left = durationText(contract.expiresIn)
		table.insert(rows, {
			id = contract.id,
			title = T("contratj_ligne", wantName(contract.want), contract.remaining),
			note = if contract.mine
				then T("contratj_note_mien", left)
				else T("contratj_note_autre", contract.unitPrice * contract.remaining, left),
			tone = if not contract.mine and contract.have > 0 then "positif" else nil,
			filter = if contract.mine then "mine" else "board",
		})
		fiches[contract.id] = function()
			return contractFiche(contract)
		end
	end
	PageListeFiche.build(content, {
		help = if message ~= "" then message else T("contratj_aide"),
		money = T("contratj_argent", state.ecus),
		empty = T("contratj_vide"),
		filters = {
			{ id = "board", label = T("contratj_tableau") },
			{ id = "mine", label = T("contratj_miens") },
			{ id = "depot", label = T("contratj_depot") },
		},
		rows = rows,
		fiche = function(id: string)
			local make = fiches[id]
			return if make then make() else nil
		end,
	}, view)
end

---------------------------------------------------------------------------------- Modèle de commande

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

-- Valeur et ses boutons : -100 -10 -1 +1 +10 +100.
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

local function nextOf(list: { any }, current: any): any
	return list[(table.find(list, current) or 0) % #list + 1]
end

local function idName(): string
	local id = form.id
	if id == nil then
		return "?"
	end
	return wantName({ kind = form.kind, id = id })
end

local function buildForm(content: ScrollingFrame)
	text(content, 1, if message ~= "" then message else T("contratj_aide"))
	formButton(content, 2, T("contratj_retour"), function()
		form.open, message = false, ""
		redraw()
	end)
	formButton(content, 3, T("contratj_genre", T("contratj_genre_" .. form.kind)), function()
		form.kind = nextOf(KINDS, form.kind)
		form.id, form.rarity, form.level = nil, "commun", 0
		form.quantity = if form.kind == "item" then 1 else 10
		redraw()
	end)
	formButton(content, 4, T("contratj_choix", idName()), function()
		form.step, form.page = "group", 1
		redraw()
	end, Theme.colors.good)
	if form.kind ~= "consumable" then
		formButton(content, 5, T("contratj_rarete", rarityName(form.rarity)), function()
			form.rarity = nextOf(ItemStats.rarityOrder, form.rarity)
			redraw()
		end)
	end
	if form.kind == "item" then
		stepper(
			content,
			6,
			T("contratj_niveau", form.level),
			{ -10, -5, -1, 1, 5, 10 },
			function(step)
				form.level = math.clamp(form.level + step, 0, 1000)
			end
		)
	else
		stepper(
			content,
			6,
			T("contratj_quantite", form.quantity),
			{ -100, -10, -1, 1, 10, 100 },
			function(step)
				form.quantity = math.clamp(form.quantity + step, 1, ContratJoueur.rules.maxQuantity)
			end
		)
	end
	stepper(
		content,
		8,
		T("contratj_prix_unite", form.price),
		{ -100, -10, -1, 1, 10, 100 },
		function(step)
			form.price = math.clamp(form.price + step, 1, ContratJoueur.rules.maxUnitPrice)
		end
	)
	local days = ContratJoueur.rules.durations[form.duration] // 86400
	formButton(
		content,
		10,
		if days == 1 then T("contratj_duree_un") else T("contratj_duree", days),
		function()
			form.duration = form.duration % #ContratJoueur.rules.durations + 1
			redraw()
		end
	)
	local total = form.price * form.quantity
	text(content, 11, T("contratj_total", total))
	local why: string? = nil
	if total > state.ecus then
		why = T("contratj_refus_not_enough_ecus")
	elseif total > ContratJoueur.rules.maxValue then
		why = T("contratj_trop_cher")
	elseif form.id == nil then
		why = T("contratj_choisir")
	end
	if why then
		text(content, 12, why, Theme.colors.bad)
	end
	local publish = formButton(content, 13, T("contratj_publier", total), function()
		local id = form.id
		if why ~= nil or id == nil then
			return
		end
		if form.kind == "material" then
			id = ItemStats.materialKey(id, form.rarity)
		end
		send(
			"contratj_publie",
			"ContratPoster",
			form.kind,
			id,
			form.quantity,
			form.price,
			form.duration,
			if form.kind == "item" then form.rarity else "",
			form.level
		)
	end, Theme.colors.good)
	publish.Name = "Publish"
	if why then
		PageManager.setInactive(publish, true)
	end
end

local function choose(id: string)
	form.id, form.step = id, "form"
	redraw()
end

local function buildGroups(content: ScrollingFrame)
	formButton(content, 1, T("contratj_retour_commande"), function()
		form.step = "form"
		redraw()
	end)
	if form.kind == "consumable" then
		for index, consumable in ConsumableData.consumables do
			formButton(content, 1 + index, Strings.get("consumable_" .. consumable.id), function()
				choose(consumable.id)
			end)
		end
		return
	end
	local families: { string } = {}
	if form.kind == "item" then
		for _, category in ContratJoueur.weaponFamilies do
			table.insert(families, category)
		end
		for _, slot in ARMOR_SLOTS do
			table.insert(families, "armure_" .. slot)
		end
	else
		local seen: { [string]: boolean } = {}
		for _, material in MaterialData.materials do
			if not seen[material.family] then
				seen[material.family] = true
				table.insert(families, material.family)
			end
		end
		table.sort(families)
	end
	for index, family in families do
		local caption = if form.kind == "item"
			then familyName(family)
			else T("contratj_famille_" .. family)
		formButton(content, 1 + index, caption, function()
			if form.kind == "item" then
				choose(family)
			else
				form.family, form.page, form.step = family, 1, "items"
				redraw()
			end
		end)
	end
end

local function buildItems(content: ScrollingFrame)
	local list: { any } = {}
	for _, material in MaterialData.materials do
		if material.family == form.family then
			table.insert(list, material)
		end
	end
	table.sort(list, function(a: any, b: any): boolean
		if a.level ~= b.level then
			return a.level < b.level
		end
		return a.id < b.id
	end)
	local pages = math.max(1, math.ceil(#list / PAGE_SIZE))
	formButton(content, 1, T("contratj_retour_commande"), function()
		form.step = "group"
		redraw()
	end)
	text(content, 2, T("contratj_page", form.page, pages))
	for index = (form.page - 1) * PAGE_SIZE + 1, math.min(#list, form.page * PAGE_SIZE) do
		local material = list[index]
		formButton(content, 2 + index, ItemIcon.materialName(material.id), function()
			choose(material.id)
		end)
	end
	if pages > 1 then
		formButton(content, 10000, T("contratj_suite"), function()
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
		PageManager.stateCard(content, "loading", T("contratj_charge"), nil, 1)
	elseif not state.inTown then
		PageManager.stateCard(content, "error", T("contratj_hors_ville"), nil, 1)
	elseif state.offline then
		PageManager.stateCard(content, "error", T("contratj_refus_autre"), nil, 1)
	elseif not form.open then
		buildList(content)
	elseif form.step == "group" then
		buildGroups(content)
	elseif form.step == "items" then
		buildItems(content)
	else
		buildForm(content)
	end
end

local function addPrompt(part: Instance)
	if not part:IsA("BasePart") or part:FindFirstChild("ContratPrompt") then
		return
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "ContratPrompt"
	prompt.ActionText = T("contratj_ouvrir")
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
	RemoteClient.listen("ContratNouvelle", function()
		message = T("contratj_nouvelle")
		if PageManager.current() == Page.id then
			task.spawn(fetch)
		end
	end)
end

return Page
