--!strict
-- Page Marché, style parchemin : ventes, achats, inventaire, annonces, dépôt.
-- Recherche, filtres imbriqués (Équipement > Armes > catégorie, rareté, niveau), tri par prix ou récent.
-- Le serveur décide de tout ; la page n'envoie que des intentions.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ProximityPromptService = game:GetService("ProximityPromptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ArmorData = require(Shared.data.ArmorData)
local Market = require(Shared.logic.Market)
local MarketData = require(Shared.data.MarketData)
local Strings = require(Shared.data.Strings)
local Noms = require(Shared.data.noms.Noms)
local InviteTextes = require(Shared.data.textes.Marche)
local Texts = require(Shared.data.MarketStrings)
local TextsEn = require(Shared.data.MarketStringsEn)
local WeaponCatalog = require(Shared.data.WeaponCatalog)
local RemoteClient = require(script.Parent.Parent.Parent.controllers.RemoteClient)
local ItemIcon = require(script.Parent.Parent.ItemIcon)
local PageManager = require(script.Parent.Parent.PageManager)
local Theme = require(script.Parent.Parent.Theme)

local rules = Market.new(MarketData)
local MarketPage = {}

-- Rangées de filtres : 34 px à la souris, 44 px (Theme.touchSize) au doigt.
local CHIP_HEIGHT = if PageManager.touch then Theme.touchSize else 34

local TABS = {
	{ "sell", "interfaces_marche_onglet_ventes" },
	{ "buy", "interfaces_marche_onglet_achats" },
	{ "inventory", "interfaces_marche_onglet_inventaire" },
	{ "orders", "interfaces_marche_onglet_annonces" },
	{ "deposit", "interfaces_marche_onglet_depot" },
}
local MAIN_FILTERS = {
	{ "equipment", "interfaces_marche_filtre_equipement" },
	{ "consumable", "interfaces_marche_filtre_consommables" },
	{ "book", "interfaces_marche_filtre_livres" },
	{ "material", "interfaces_marche_filtre_materiaux" },
}
local CATEGORY_NAMES = {
	{ "epees", "category_epees" },
	{ "haches", "category_haches" },
	{ "lances", "category_lances" },
	{ "dagues", "category_dagues" },
	{ "arcs", "category_arcs" },
	{ "arbaletes", "category_arbaletes" },
	{ "masses", "category_masses" },
	{ "fleaux", "category_fleaux" },
	{ "batons_feu", "category_batons_feu" },
	{ "batons_givre", "category_batons_givre" },
	{ "batons_lumiere", "category_batons_lumiere" },
	{ "batons_damnes", "category_batons_damnes" },
}
local RARITIES = {
	{ "commun", "item_rarity_commun" },
	{ "rare", "item_rarity_rare" },
	{ "epique", "item_rarity_epique" },
	{ "legendaire", "item_rarity_legendaire" },
}
local LEVEL_BANDS: { { any } } = {
	{ "10-100", 1, 100 },
	{ "110-200", 101, 200 },
	{ "210-300", 201, 300 },
	{ "310+", 301, 99999 },
}
local SORTS = {
	{ "price_asc", "interfaces_marche_tri_prix_haut" },
	{ "price_desc", "interfaces_marche_tri_prix_bas" },
	{ "recent", "interfaces_marche_tri_recent" },
}

local categoryOf: { [string]: string } = {}
for _, weapon in WeaponCatalog.weapons do
	categoryOf[weapon.id] = weapon.category
end

local snapshot: any = nil
local tab = "sell"
local selected: string? = nil
local quantity = 1
local price = 1
local message = ""
local busy = false
local search = ""
local main: string? = nil
local sub: string? = nil
local category: string? = nil
local rarity: string? = nil
local band: number? = nil
local sort = "price_asc"
local filtersOpen = false
local nextOrder = 0

-- Messages partagés du marché (data/MarketStrings) : en anglais, la table voisine MarketStringsEn.
local function texte(key: string, ...: any): string
	if Strings.getLanguage() == "en" and TextsEn[key] ~= nil then
		return string.format(TextsEn[key], ...)
	end
	return Texts.get(key, ...)
end

local function refresh()
	if PageManager.current() == "market" then
		PageManager.refresh()
	end
end

local function fetch()
	local ok, state = RemoteClient.invoke("GetMarketState")
	if ok then
		snapshot = state
		refresh()
	end
end

local function send(success: ((extra: any) -> string)?, remote: string, ...: any)
	if busy then
		return
	end
	busy = true
	local args = table.pack(...)
	task.spawn(function()
		local ok, result = RemoteClient.invoke(remote, table.unpack(args, 1, args.n))
		busy = false
		if not ok then
			message = texte("err_generic")
		else
			snapshot = result.state
			if result.ok then
				message = if success then success(result.extra) else ""
				selected = nil
			else
				local key = "err_" .. tostring(result.reason)
				message = texte(if Texts.has(key) then key else "err_generic")
			end
		end
		refresh()
	end)
end

local function kindOf(itemKey: string): string
	return string.match(itemKey, "^(%a+):") or ""
end

local function nameOf(itemKey: string, detail: any): string
	local kind, id = string.match(itemKey, "^(%a+):(.+)$")
	if kind == "material" then
		return ItemIcon.materialName(id :: string)
	elseif kind == "consumable" then
		return Noms.dire(Strings.get("consumable_" .. (id :: string)))
	elseif kind == "book" and detail ~= nil then
		return texte("book_name", Strings.get("class_" .. detail.classId))
	elseif kind == "item" and detail ~= nil then
		local text = texte(
			"item_name",
			Noms.dire(
				if ArmorData.byId[detail.defId]
					then ArmorData.byId[detail.defId].name
					else Strings.get("weapon_" .. detail.defId)
			),
			Strings.get("item_rarity_" .. detail.rarity),
			detail.itemLevel
		)
		return if detail.damaged then text .. texte("item_damaged") else text
	end
	return itemKey
end

-- Vrai si l'entrée passe la recherche et les filtres choisis.
local function passes(itemKey: string, detail: any): boolean
	local kind = kindOf(itemKey)
	if
		search ~= ""
		and not string.find(string.lower(nameOf(itemKey, detail)), string.lower(search), 1, true)
	then
		return false
	end
	if main == "equipment" then
		if kind ~= "item" then
			return false
		end
		if sub == "armor" then
			return false -- pas encore de catalogue d'armures
		end
		if category ~= nil and categoryOf[detail and detail.defId or ""] ~= category then
			return false
		end
	elseif main ~= nil and kind ~= main then
		return false
	end
	if rarity ~= nil and (kind ~= "item" or detail == nil or detail.rarity ~= rarity) then
		return false
	end
	if band ~= nil then
		local range = LEVEL_BANDS[band]
		if
			kind ~= "item"
			or detail == nil
			or detail.itemLevel < range[2]
			or detail.itemLevel > range[3]
		then
			return false
		end
	end
	return true
end

-- Filtre puis trie : price = prix unitaire, seq = ordre de publication (plus grand = plus récent).
local function prepare(list: { any }, priceOf: (any) -> number): { any }
	local out = {}
	for _, entry in list do
		if passes(entry.itemKey, entry.detail) then
			table.insert(out, {
				entry = entry,
				name = nameOf(entry.itemKey, entry.detail),
				price = priceOf(entry),
			})
		end
	end
	table.sort(out, function(a, b)
		if sort == "price_desc" then
			return a.price > b.price
		elseif sort == "recent" then
			return (a.entry.seq or 0) > (b.entry.seq or 0)
		end
		return a.price < b.price
	end)
	return out
end

local function nextOrderValue(): number
	nextOrder += 1
	return nextOrder
end

local function place<T>(object: T): T
	(object :: any).LayoutOrder = nextOrderValue()
	return object
end

local function note(content: Instance, text: string, color: Color3?)
	local label = Theme.label(content, text, 16, color or Theme.colors.muted)
	label.Font = Theme.fonts.body
	place(label)
end

-- Rangée de boutons (chips) de largeur égale ; choisir le bouton déjà actif le désactive.
local function chips(
	content: Instance,
	list: { { string } },
	current: string?,
	pick: (string?) -> ()
)
	local line = place(Theme.frame(content, nil, UDim2.new(1, 0, 0, CHIP_HEIGHT)))
	line.BackgroundTransparency = 1
	Theme.listLayout(line, Theme.gap, true)
	local count = #list
	for index, entry in list do
		local active = entry[1] == current
		local button = Theme.button(
			line,
			-- Les tranches de niveau sont des nombres, pas des clés.
			if Strings.has(entry[2]) then Strings.get(entry[2]) else entry[2],
			if active then Theme.colors.good else Theme.colors.accent,
			UDim2.new(1 / count, -Theme.gap, 1, 0)
		)
		button.TextSize = if PageManager.touch then 15 else 14
		button.TextWrapped = true
		button.LayoutOrder = index
		button.Activated:Connect(function()
			pick(if active then nil else entry[1])
			refresh()
		end)
	end
end

local function buttonRow(content: Instance, entries: { { any } })
	local line = place(Theme.frame(content, nil, UDim2.new(1, 0, 0, Theme.touchSize)))
	line.BackgroundTransparency = 1
	Theme.listLayout(line, Theme.gap, true)
	local count = #entries
	for index, entry in entries do
		local button = Theme.button(
			line,
			entry[1],
			entry[2],
			UDim2.new(1 / count, -math.ceil(Theme.gap * (count - 1) / count), 1, 0)
		)
		button.LayoutOrder = index
		button.TextWrapped = true
		button.Activated:Connect(entry[3])
	end
end

-- Saisie d'un nombre : boutons -10, -1, +1, +10 et champ modifiable.
local function stepper(
	content: Instance,
	title: string,
	value: number,
	maximum: number,
	set: (number) -> ()
)
	note(content, title, Theme.colors.text)
	local line = place(Theme.frame(content, nil, UDim2.new(1, 0, 0, Theme.touchSize)))
	line.BackgroundTransparency = 1
	Theme.listLayout(line, Theme.gap, true)
	local function clamp(n: number): number
		return math.clamp(math.floor(n), 1, math.max(1, maximum))
	end
	local function step(order: number, delta: number)
		local caption = if delta > 0 then "+" .. delta else tostring(delta)
		local button =
			Theme.button(line, caption, Theme.colors.accent, UDim2.new(0.18, -Theme.gap, 1, 0))
		button.LayoutOrder = order
		button.Activated:Connect(function()
			set(clamp(value + delta))
			refresh()
		end)
	end
	step(1, -10)
	step(2, -1)
	local box = Instance.new("TextBox")
	box.LayoutOrder = 3
	box.Size = UDim2.fromScale(0.28, 1)
	box.BackgroundColor3 = Theme.colors.panelAlt
	box.TextColor3 = Theme.colors.text
	box.Font = Theme.fonts.body
	box.TextSize = 17
	box.ClearTextOnFocus = false
	box.Text = tostring(value)
	box.Parent = line
	Theme.corner(box, 6)
	Theme.stroke(box, Theme.colors.accent, 1)
	box.FocusLost:Connect(function()
		local typed = tonumber(box.Text)
		if typed ~= nil and typed == typed then
			set(clamp(typed))
		end
		task.delay(0.15, refresh)
	end)
	step(4, 1)
	step(5, 10)
end

-- Une ligne d'objet ou d'annonce : texte à gauche, bouton à droite, et un formulaire si elle est ouverte.
-- Icône d'une marchandise : matériau, consommable, arme ou armure (livre : sans icône).
local function iconSpec(itemKey: string, detail: any): ItemIcon.Spec?
	local kind, id = string.match(itemKey, "^(%a+):(.+)$")
	if kind == "material" or kind == "consumable" then
		return { kind = kind :: string, id = id :: string }
	elseif kind == "item" and detail ~= nil then
		return {
			kind = if ArmorData.byId[detail.defId] then "armor" else "weapon",
			id = detail.defId,
			rarity = detail.rarity,
			itemLevel = detail.itemLevel,
		}
	end
	return nil
end

local function entryRow(
	content: Instance,
	text: string,
	caption: string,
	color: Color3,
	action: () -> (),
	itemKey: string?,
	detail: any?
)
	local line = place(Theme.frame(content, Theme.colors.panelAlt, UDim2.new(1, 0, 0, 62)))
	Theme.corner(line, 8)
	Theme.stroke(line, Theme.colors.accent, 1)
	local indent = 12
	if itemKey ~= nil then
		local spec = iconSpec(itemKey, detail)
		if spec then
			local icon = ItemIcon.create(line, spec, 50)
			icon.Position = UDim2.fromOffset(6, 6)
			indent = 62
		end
	end
	local label = Theme.label(line, text, 16, Theme.colors.text)
	label.Font = Theme.fonts.body
	label.Position = UDim2.fromOffset(indent, 0)
	label.Size = UDim2.new(1, -150 - (indent - 12), 1, 0)
	label.AutomaticSize = Enum.AutomaticSize.None
	label.TextYAlignment = Enum.TextYAlignment.Center
	-- Au doigt, un nom long sur 4 lignes agrandit la ligne au lieu de déborder.
	PageManager.growRow(line, label)
	local button = Theme.button(line, caption, color, UDim2.fromOffset(124, Theme.touchSize))
	button.AnchorPoint = Vector2.new(1, 0.5)
	button.Position = UDim2.new(1, -8, 0.5, 0)
	button.Activated:Connect(action)
end

local function toggle(id: string, startQuantity: number, startPrice: number)
	if selected == id then
		selected = nil
	else
		selected = id
		quantity = startQuantity
		price = startPrice
	end
	message = ""
	refresh()
end

local function traded(extra: any): string
	return texte(if extra.posted then "done_posted" else "done_filled", extra.filled)
end

-- Barre d'outils : recherche, bouton Filtres, tri.
local function toolbar(content: Instance)
	local line = place(Theme.frame(content, nil, UDim2.new(1, 0, 0, Theme.touchSize)))
	line.BackgroundTransparency = 1
	Theme.listLayout(line, Theme.gap, true)
	local box = Instance.new("TextBox")
	box.LayoutOrder = 1
	box.Size = UDim2.new(0.5, -Theme.gap, 1, 0)
	box.BackgroundColor3 = Theme.colors.panelAlt
	box.TextColor3 = Theme.colors.text
	box.PlaceholderText = Strings.get("interfaces_marche_rechercher")
	box.PlaceholderColor3 = Theme.colors.muted
	box.Font = Theme.fonts.body
	box.TextSize = 17
	box.ClearTextOnFocus = false
	box.Text = search
	box.Parent = line
	Theme.corner(box, 8)
	Theme.stroke(box, Theme.colors.accent, 1)
	box.FocusLost:Connect(function()
		search = box.Text
		refresh()
	end)
	local sortLabel = Strings.get("interfaces_marche_tri")
	for _, entry in SORTS do
		if entry[1] == sort then
			sortLabel = Strings.get(entry[2])
		end
	end
	local filters = Theme.button(
		line,
		if filtersOpen
			then Strings.get("interfaces_marche_filtres_ouverts")
			else Strings.get("interfaces_marche_filtres_fermes"),
		Theme.colors.accent,
		UDim2.new(0.25, -Theme.gap, 1, 0)
	)
	filters.LayoutOrder = 2
	filters.Activated:Connect(function()
		filtersOpen = not filtersOpen
		refresh()
	end)
	local sorter = Theme.button(line, sortLabel, Theme.colors.accent, UDim2.fromScale(0.25, 1))
	sorter.LayoutOrder = 3
	sorter.Activated:Connect(function()
		for index, entry in SORTS do
			if entry[1] == sort then
				sort = SORTS[index % #SORTS + 1][1]
				break
			end
		end
		refresh()
	end)
end

-- Filtres imbriqués : Équipement > Armes > catégorie ; puis rareté et niveau.
local function filterPanel(content: Instance)
	if not filtersOpen then
		return
	end
	chips(content, MAIN_FILTERS, main, function(value)
		main = value
		sub = nil
		category = nil
	end)
	if main == "equipment" then
		chips(
			content,
			{
				{ "weapon", "interfaces_marche_filtre_armes" },
				{ "armor", "interfaces_marche_filtre_armures" },
			},
			sub,
			function(value)
				sub = value
				category = nil
			end
		)
		if sub == "weapon" then
			for start = 1, #CATEGORY_NAMES, 4 do
				local group = {}
				for index = start, math.min(start + 3, #CATEGORY_NAMES) do
					table.insert(group, CATEGORY_NAMES[index])
				end
				chips(content, group, category, function(value)
					category = value
				end)
			end
		end
	end
	chips(content, RARITIES, rarity, function(value)
		rarity = value
	end)
	local bands = {}
	for index, range in LEVEL_BANDS do
		table.insert(bands, { tostring(index), range[1] })
	end
	chips(content, bands, if band then tostring(band) else nil, function(value)
		band = if value then tonumber(value) else nil
	end)
end

-- Ventes (annonces d'autres joueurs) : acheter.
local function sellListings(content: Instance, state: any)
	local shown = {}
	for _, listing in state.listings do
		if listing.side == "sell" then
			table.insert(shown, listing)
		end
	end
	local rows = prepare(shown, function(entry)
		return entry.unitPrice
	end)
	if #rows == 0 then
		note(content, Strings.get("interfaces_marche_aucune_vente"))
	end
	for _, row in rows do
		local listing = row.entry
		local unique = kindOf(listing.itemKey) == "item" or kindOf(listing.itemKey) == "book"
		local key = "L" .. listing.id
		local text = Noms.dire(row.name)
			.. "\n"
			.. Strings.get("interfaces_marche_ligne_vente", listing.remaining, listing.unitPrice)
		if listing.owner then
			entryRow(
				content,
				Strings.get("interfaces_marche_ma_vente", text),
				Strings.get("interfaces_marche_retirer"),
				Theme.colors.bad,
				function()
					send(function()
						return Strings.get("interfaces_marche_annonce_retiree")
					end, "MarketCancel", listing.id)
				end,
				listing.itemKey,
				listing.detail
			)
		else
			entryRow(
				content,
				text,
				if selected == key
					then Strings.get("interfaces_marche_fermer")
					else Strings.get("interfaces_marche_acheter"),
				Theme.colors.good,
				function()
					toggle(key, 1, listing.unitPrice)
				end,
				listing.itemKey,
				listing.detail
			)
		end
		if selected == key and not listing.owner then
			if not unique then
				stepper(
					content,
					Strings.get("interfaces_marche_quantite"),
					quantity,
					listing.remaining,
					function(n)
						quantity = n
					end
				)
			end
			local count = if unique then 1 else quantity
			buttonRow(content, {
				{
					Strings.get(
						"interfaces_marche_acheter_total",
						count,
						count * listing.unitPrice
					),
					Theme.colors.good,
					function()
						send(
							traded,
							"MarketTrade",
							"buyNow",
							listing.itemKey,
							count,
							listing.unitPrice
						)
					end,
				},
			})
		end
	end
end

-- Achats (demandes d'autres joueurs) : vendre à ce prix.
local function buyListings(content: Instance, state: any)
	local shown = {}
	for _, listing in state.listings do
		if listing.side == "buy" then
			table.insert(shown, listing)
		end
	end
	local rows = prepare(shown, function(entry)
		return entry.unitPrice
	end)
	if #rows == 0 then
		note(content, Strings.get("interfaces_marche_aucun_achat"))
	end
	for _, row in rows do
		local listing = row.entry
		local unique = kindOf(listing.itemKey) == "item" or kindOf(listing.itemKey) == "book"
		local key = "B" .. listing.id
		local text = Noms.dire(row.name)
			.. "\n"
			.. Strings.get("interfaces_marche_ligne_demande", listing.remaining, listing.unitPrice)
		if listing.owner then
			entryRow(
				content,
				Strings.get("interfaces_marche_ma_demande", text),
				Strings.get("interfaces_marche_retirer"),
				Theme.colors.bad,
				function()
					send(function()
						return Strings.get("interfaces_marche_demande_retiree")
					end, "MarketCancel", listing.id)
				end,
				listing.itemKey,
				listing.detail
			)
		else
			entryRow(
				content,
				text,
				if selected == key
					then Strings.get("interfaces_marche_fermer")
					else Strings.get("interfaces_marche_vendre"),
				Theme.colors.accent,
				function()
					toggle(key, 1, listing.unitPrice)
				end,
				listing.itemKey,
				listing.detail
			)
		end
		if selected == key and not listing.owner then
			if not unique then
				stepper(
					content,
					Strings.get("interfaces_marche_quantite"),
					quantity,
					listing.remaining,
					function(n)
						quantity = n
					end
				)
			end
			local count = if unique then 1 else quantity
			buttonRow(content, {
				{
					Strings.get("interfaces_marche_vendre_total", count, count * listing.unitPrice),
					Theme.colors.accent,
					function()
						send(
							traded,
							"MarketTrade",
							"sellNow",
							listing.itemKey,
							count,
							listing.unitPrice
						)
					end,
				},
			})
		end
	end
end

-- Mon inventaire : mettre en vente ou vendre tout de suite.
local function inventoryTab(content: Instance, state: any)
	if #state.inventory == 0 then
		note(content, Strings.get("interfaces_marche_inventaire_vide"))
		return
	end
	local taxRate, feeRate = rules.rates(state.classId, state.vip)
	local rows = prepare(state.inventory, function(entry)
		return entry.bestSell or entry.bestBuy or 10
	end)
	if #rows == 0 then
		note(content, Strings.get("interfaces_marche_aucun_objet"))
	end
	for _, row in rows do
		local owned = row.entry
		local unique = kindOf(owned.itemKey) == "item" or kindOf(owned.itemKey) == "book"
		local key = "I" .. owned.itemKey
		local text = Noms.dire(row.name)
			.. "\n"
			.. Strings.get("interfaces_marche_possede", owned.count)
		if owned.buyQuantity > 0 then
			text ..= Strings.get("interfaces_marche_demande_prix", owned.bestBuy)
		end
		entryRow(
			content,
			text,
			if selected == key
				then Strings.get("interfaces_marche_fermer")
				else Strings.get("interfaces_marche_vendre"),
			Theme.colors.accent,
			function()
				toggle(key, owned.count, owned.bestSell or owned.bestBuy or 10)
			end,
			owned.itemKey,
			owned.detail
		)
		if selected == key then
			if not unique and owned.count > 1 then
				quantity = math.min(quantity, owned.count)
				stepper(
					content,
					Strings.get("interfaces_marche_quantite"),
					quantity,
					owned.count,
					function(n)
						quantity = n
					end
				)
			end
			stepper(
				content,
				Strings.get("interfaces_marche_prix_unitaire"),
				price,
				MarketData.maxUnitPrice,
				function(n)
					price = n
				end
			)
			local count = if unique then 1 else quantity
			note(
				content,
				texte(
					"sell_hint",
					rules.listingFee(count * price, feeRate),
					math.floor(taxRate * 100 + 0.5)
				)
			)
			local actions: { { any } } = {
				{
					Strings.get("interfaces_marche_mettre_en_vente"),
					Theme.colors.accent,
					function()
						send(traded, "MarketTrade", "sell", owned.itemKey, count, price)
					end,
				},
			}
			if owned.buyQuantity > 0 then
				table.insert(actions, {
					Strings.get("interfaces_marche_vendre_a", owned.bestBuy) :: any,
					Theme.colors.good,
					function()
						send(traded, "MarketTrade", "sellNow", owned.itemKey, count, owned.bestBuy)
					end,
				})
			end
			buttonRow(content, actions)
		end
	end
end

local function ordersTab(content: Instance, state: any)
	note(content, texte("orders_count", state.orderCount, state.maxOrders))
	if #state.orders == 0 then
		note(content, texte("orders_empty"))
	end
	for _, order in state.orders do
		entryRow(
			content,
			texte(
				if order.side == "sell" then "order_sell" else "order_buy",
				nameOf(order.itemKey, order.detail),
				order.remaining,
				order.unitPrice,
				math.ceil(order.expiresIn / 3600)
			),
			texte("cancel"),
			Theme.colors.bad,
			function()
				send(function()
					return texte("done_cancel")
				end, "MarketCancel", order.id)
			end,
			order.itemKey,
			order.detail
		)
	end
end

local function claimed(): string
	return texte("done_claim")
end

local function depositTab(content: Instance, state: any)
	if state.depositEcus == 0 and #state.deposit == 0 then
		note(content, texte("deposit_empty"))
		return
	end
	if state.depositEcus > 0 then
		entryRow(
			content,
			texte("deposit_ecus", state.depositEcus),
			texte("take_ecus"),
			Theme.colors.good,
			function()
				send(claimed, "MarketClaimEcus")
			end
		)
	end
	for _, stored in state.deposit do
		local name = nameOf(stored.itemKey, stored.detail)
		if stored.acceptable > 0 then
			entryRow(
				content,
				texte("deposit_goods", name, stored.count),
				texte("take", stored.acceptable),
				Theme.colors.good,
				function()
					send(claimed, "MarketClaimGoods", stored.itemKey, stored.acceptable)
				end,
				stored.itemKey,
				stored.detail
			)
		else
			note(content, texte("deposit_heavy", name, stored.count))
		end
	end
end

function MarketPage.build(content: ScrollingFrame)
	Theme.clear(content)
	nextOrder = 0
	-- La page est un parchemin : le cadre parent prend la couleur, le contenu reste transparent.
	local window = content.Parent
	if window ~= nil and window:IsA("Frame") then
		window.BackgroundColor3 = Theme.colors.panel
	end
	content.BackgroundTransparency = 1
	if content:FindFirstChildOfClass("UIListLayout") == nil then
		Theme.listLayout(content, 8)
	end
	local state = snapshot
	if state == nil then
		PageManager.stateCard(
			content,
			"loading",
			texte("loading"),
			Strings.get("ui_etat_chargement_indice")
		)
		return
	end
	if not state.inCity then
		PageManager.stateCard(content, "error", texte("not_in_city"), nil, 1)
		buttonRow(content, { { texte("retry"), Theme.colors.accent, fetch } })
		return
	end
	local header = place(
		Theme.title(
			content,
			texte("header", texte("city_" .. state.cityId), state.ecus, state.load, state.capacity)
		)
	)
	header.TextSize = 20
	if message ~= "" then
		note(content, message, Theme.colors.bad)
	end

	local tabs: { { any } } = {}
	for _, entry in TABS do
		local id = entry[1]
		table.insert(tabs, {
			Strings.get(entry[2]) :: any,
			if id == tab then Theme.colors.good else Theme.colors.accent,
			function()
				tab = id
				selected = nil
				message = ""
				refresh()
				task.spawn(fetch)
			end,
		})
	end
	buttonRow(content, tabs)

	if tab == "sell" or tab == "buy" or tab == "inventory" then
		toolbar(content)
		filterPanel(content)
	end
	if tab == "sell" then
		sellListings(content, state)
	elseif tab == "buy" then
		buyListings(content, state)
	elseif tab == "inventory" then
		inventoryTab(content, state)
	elseif tab == "orders" then
		ordersTab(content, state)
	else
		depositTab(content, state)
	end
end

function MarketPage.start()
	-- Le bâtiment du marché (dans chaque ville) ouvre la page.
	ProximityPromptService.PromptTriggered:Connect(function(prompt: ProximityPrompt)
		if prompt.Name == "MarcheOuvrir" then
			PageManager.open("market")
		end
	end)
	-- L'invite est créée en français par le serveur : chaque joueur la lit dans sa langue.
	ProximityPromptService.PromptShown:Connect(function(prompt: ProximityPrompt)
		if prompt.Name == "MarcheOuvrir" then
			local textes = if Strings.getLanguage() == "en"
				then InviteTextes.en
				else InviteTextes.fr
			prompt.ActionText = textes.marche_ouvrir
			prompt.ObjectText = textes.marche_objet
		end
	end)
	PageManager.onChange(function(id: string?)
		if id == "market" then
			snapshot = nil
			selected = nil
			message = ""
			refresh()
			task.spawn(fetch)
		end
	end)
	task.spawn(function()
		RemoteClient.listen("MarketChanged", function(payload: any)
			snapshot = payload
			refresh()
		end)
	end)
end

return MarketPage
