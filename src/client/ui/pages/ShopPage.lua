--!strict
-- Page Boutique d'un PNJ marchand : son stock (offres fixes et offres du jour), les limites d'achat
-- PERSONNELLES du jour, le temps avant le renouvellement, et la vente de matériaux. Le serveur décide
-- de tout ; la page n'envoie que des intentions.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ArmorData = require(Shared.data.ArmorData)
local Noms = require(Shared.data.noms.Noms)
local ItemCompare = require(Shared.logic.ItemCompare)
local PageListe = require(Shared.logic.PageListe)
local ServerConfig = require(Shared.data.ServerConfig)
local Strings = require(Shared.data.Strings)
local WeaponCatalog = require(Shared.data.WeaponCatalog)
local RemoteClient = require(script.Parent.Parent.Parent.controllers.RemoteClient)
local State = require(script.Parent.Parent.Parent.controllers.State)
local ItemDetail = require(script.Parent.Parent.ItemDetail)
local ItemIcon = require(script.Parent.Parent.ItemIcon)
local PageListeFiche = require(script.Parent.Parent.PageListeFiche)
local PageManager = require(script.Parent.Parent.PageManager)
local RarityFrame = require(script.Parent.Parent.RarityFrame)
local Theme = require(script.Parent.Parent.Theme)

local ShopPage = {}

-- Au doigt : cartes plus hautes pour des boutons de 44 px sous le texte, et texte arrêté avant les boutons.
local TOUCH = PageManager.touch
local BUTTON_HEIGHT = if TOUCH then Theme.touchSize else 30
local CARD_HEIGHT = if TOUCH then 98 else 78
-- Carte tactile : colonne de texte à côté de l'icône (60 px + 12 px d'écart), rangée de boutons dessous.
local ICON_SIZE = 60 -- px
local TEXT_INDENT = 72 -- px : icône plus écart
local CARD_PAD = 10 -- px
local CARD_BAND_INDENT = 20 -- px : bande de rareté (6) plus marges
local LIMIT_WIDTH = 130 -- px : « Restant : 12 / 12 »
local BUY_WIDTH = 120 -- px
local BUY_FIVE_WIDTH = 76 -- px
local TWO_COLUMN_MIN_WIDTH = 700 -- points de contenu : deux colonnes au-dessus (largeur utile > 700), sinon une seule (décision du pilote)
local COLUMN_GAP = 8 -- px entre les deux colonnes

local KIND_KEY = {
	consumable = "ui_boutique_type_consommable",
	material = "ui_boutique_type_materiau",
	armor = "ui_boutique_type_armure",
	weapon = "ui_boutique_type_arme",
}

local tab = "buy"
local detailOfferId: string? = nil
local message = ""
local messageIsError = false
local receivedAt = os.clock()
local tick: RBXScriptConnection? = nil
-- Page unique : ligne choisie, quantité choisie, et la ligne que concerne le dernier message.
local view = PageListeFiche.newView()
view.filter = "buy"
local quantity = 1
local messageFor = ""

local weaponById: { [string]: any } = {}
for _, weapon in WeaponCatalog.weapons do
	weaponById[weapon.id] = weapon
end

local function nameOf(offer: any): string
	if offer.kind == "consumable" then
		return Noms.dire(Strings.get("consumable_" .. offer.ref))
	elseif offer.kind == "material" then
		return ItemIcon.materialName(offer.ref)
	elseif offer.kind == "armor" then
		local piece = ArmorData.byId[offer.ref]
		return if piece then Noms.dire(piece.name) else offer.ref
	end
	local weapon = weaponById[offer.ref]
	return if weapon then Noms.dire(weapon.name) else offer.ref
end

local function subtitle(offer: any): string
	local text = if KIND_KEY[offer.kind] then Strings.get(KIND_KEY[offer.kind]) else offer.kind
	if offer.kind == "armor" then
		local piece = ArmorData.byId[offer.ref]
		if piece then
			local slotKey = "ui_destin_nom_" .. piece.slot
			local slotName = if Strings.has(slotKey) then Strings.get(slotKey) else piece.slot
			text = Strings.get(
				"ui_boutique_armure_sous_titre",
				slotName,
				piece.material,
				Noms.dire(piece.skillName)
			)
		end
	end
	if offer.itemLevel then
		text ..= "  ·  " .. Strings.get("ui_boutique_niveau", offer.itemLevel)
	end
	if offer.rarity then
		text ..= `  ·  {Strings.get("item_rarity_" .. offer.rarity)}`
	end
	return text
end

local function clock(seconds: number): string
	seconds = math.max(0, math.floor(seconds))
	return string.format("%02d:%02d:%02d", seconds // 3600, (seconds % 3600) // 60, seconds % 60)
end

local function apply(result: any)
	if result and result.shop then
		State.shop = result.shop
		receivedAt = os.clock()
	end
end

local function buy(offer: any, count: number)
	local shop = State.shop
	messageFor = "buy:" .. offer.id
	local ok, result = RemoteClient.invoke("ShopBuy", shop.npcId, offer.id, count)
	if not ok or result == nil then
		message, messageIsError = Strings.get("forge_err_generic"), true
	else
		apply(result)
		if result.ok then
			message, messageIsError = Strings.get("ui_boutique_achete", nameOf(offer)), false
		else
			message, messageIsError = Strings.get("shop_err_" .. tostring(result.reason)), true
		end
	end
	PageManager.refresh()
end

local function sell(materialId: string, count: number)
	messageFor = "sell:" .. materialId
	local ok, result = RemoteClient.invoke("SellMaterial", materialId, count)
	if ok and result ~= nil and result.ok then
		message, messageIsError = Strings.get("ui_boutique_vendu"), false
	else
		message, messageIsError =
			Strings.get("shop_err_" .. tostring(result and result.reason or "generic")), true
	end
	PageManager.refresh()
end

-- Carte tactile : l'icône et le texte en haut (le sous-titre a toute la largeur), les boutons dessous, à droite.
-- Hauteur automatique : un sous-titre de quatre lignes pousse la carte au lieu de passer sous les boutons.
local function offerCardTouch(parent: Instance, offer: any, order: number, compact: boolean)
	local left = offer.limit - offer.bought
	local soldOut = left < 1
	local card = Theme.frame(
		parent,
		if soldOut then Theme.colors.panelAlt else Theme.colors.panel,
		UDim2.new(1, 0, 0, CARD_HEIGHT)
	)
	card.AutomaticSize = Enum.AutomaticSize.Y
	card.LayoutOrder = order
	Theme.corner(card, 8)
	Theme.stroke(card, Theme.colors.accent, 1.5)
	RarityFrame.band(card, offer.rarity or "commun", CARD_PAD)

	local column = Theme.frame(card, Theme.colors.panel, UDim2.fromScale(1, 0))
	column.BackgroundTransparency = 1
	column.AutomaticSize = Enum.AutomaticSize.Y
	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0, CARD_PAD)
	padding.PaddingBottom = UDim.new(0, CARD_PAD)
	padding.PaddingLeft = UDim.new(0, CARD_BAND_INDENT)
	padding.PaddingRight = UDim.new(0, CARD_PAD)
	padding.Parent = column
	Theme.listLayout(column, 6)

	local top = Theme.frame(column, Theme.colors.panel, UDim2.new(1, 0, 0, ICON_SIZE))
	top.BackgroundTransparency = 1
	top.AutomaticSize = Enum.AutomaticSize.Y
	top.LayoutOrder = 1
	local icon = ItemIcon.create(top, {
		kind = offer.kind,
		id = offer.ref,
		rarity = offer.rarity,
		itemLevel = offer.itemLevel,
	}, ICON_SIZE)
	local hit = Instance.new("TextButton")
	hit.BackgroundTransparency = 1
	hit.Text = ""
	hit.Size = UDim2.fromScale(1, 1)
	hit.ZIndex = 30
	hit.Parent = icon
	hit.Activated:Connect(function()
		detailOfferId = if detailOfferId == offer.id then nil else offer.id
		PageManager.refresh()
	end)

	local text = Theme.frame(top, Theme.colors.panel, UDim2.new(1, -TEXT_INDENT, 0, 0))
	text.BackgroundTransparency = 1
	text.AutomaticSize = Enum.AutomaticSize.Y
	text.Position = UDim2.fromOffset(TEXT_INDENT, 0)
	Theme.listLayout(text, 2)
	local limitText = if soldOut
		then Strings.get("ui_boutique_epuise")
		else Strings.get("ui_boutique_restant", left, offer.limit)
	local limitColor = if soldOut then Theme.colors.bad else Theme.colors.text
	if compact then
		-- Carte étroite (deux colonnes) : le nom a toute la largeur et passe à la ligne, la limite vient dessous.
		local title = Theme.label(
			text,
			nameOf(offer),
			17,
			if soldOut then Theme.colors.muted else Theme.colors.text
		)
		title.Font = Theme.fonts.title
		title.LayoutOrder = 1
		local limit = Theme.label(text, limitText, 15, limitColor)
		limit.LayoutOrder = 2
	else
		local nameRow = Theme.frame(text, Theme.colors.panel, UDim2.new(1, 0, 0, 24))
		nameRow.BackgroundTransparency = 1
		nameRow.LayoutOrder = 1
		local title = Theme.label(
			nameRow,
			nameOf(offer),
			17,
			if soldOut then Theme.colors.muted else Theme.colors.text
		)
		title.Font = Theme.fonts.title
		title.Size = UDim2.new(1, -LIMIT_WIDTH, 1, 0)
		title.AutomaticSize = Enum.AutomaticSize.None
		title.TextYAlignment = Enum.TextYAlignment.Center
		title.TextTruncate = Enum.TextTruncate.AtEnd
		local limit = Theme.label(nameRow, limitText, 15, limitColor)
		limit.AnchorPoint = Vector2.new(1, 0)
		limit.Position = UDim2.fromScale(1, 0)
		limit.Size = UDim2.new(0, LIMIT_WIDTH, 1, 0)
		limit.AutomaticSize = Enum.AutomaticSize.None
		limit.TextXAlignment = Enum.TextXAlignment.Right
		limit.TextYAlignment = Enum.TextYAlignment.Center
	end
	local sub = Theme.label(text, subtitle(offer), 15, Theme.colors.text)
	sub.LayoutOrder = 3

	-- Une offre épuisée et sans pastille n'a rien à mettre dans la rangée du bas : elle n'est pas créée.
	if soldOut and not offer.rotating then
		return
	end
	local bottom = Theme.frame(column, Theme.colors.panel, UDim2.new(1, 0, 0, BUTTON_HEIGHT))
	bottom.BackgroundTransparency = 1
	bottom.LayoutOrder = 2
	if offer.rotating then
		-- Pastille (encre sur ambre, 5 : 1) : un texte ambre sur papier ne se lit pas (2,4 : 1).
		-- En deux colonnes, elle prend sa propre ligne sous le sous-titre : la rangée du bas ne garde que les boutons.
		local tag = Theme.label(
			if compact then text else bottom,
			Strings.get("ui_boutique_offre_jour"),
			15,
			Theme.colors.text
		)
		tag.AutomaticSize = Enum.AutomaticSize.XY
		tag.Size = UDim2.new()
		tag.BackgroundTransparency = 0
		tag.BackgroundColor3 = Theme.colors.warn
		tag.TextXAlignment = Enum.TextXAlignment.Center
		if compact then
			tag.LayoutOrder = 4
		else
			tag.AnchorPoint = Vector2.new(0, 0.5)
			tag.Position = UDim2.fromScale(0, 0.5)
		end
		Theme.corner(tag, 6)
		Theme.padding(tag, 6)
	end
	if soldOut then
		if compact then
			bottom:Destroy() -- la pastille est dans le texte : la rangée du bas serait vide
		end
		return
	end
	local buttons = Theme.frame(bottom, Theme.colors.panel, UDim2.fromScale(1, 1))
	buttons.BackgroundTransparency = 1
	local layout = Theme.listLayout(buttons, Theme.gap, true)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Right
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	local canBuyFive = left >= 5 and offer.kind ~= "armor" and offer.kind ~= "weapon"
	if canBuyFive then
		local five = Theme.button(
			buttons,
			"×5",
			Theme.colors.accent,
			UDim2.fromOffset(BUY_FIVE_WIDTH, BUTTON_HEIGHT)
		)
		five.LayoutOrder = 1
		PageManager.setInactive(five, State.shop.ecus < offer.price * 5)
		five.Activated:Connect(function()
			buy(offer, 5)
		end)
	end
	local affordable = State.shop.ecus >= offer.price
	local one = Theme.button(
		buttons,
		Strings.get("ui_boutique_acheter_prix", offer.price),
		if affordable then Theme.colors.good else Theme.colors.muted,
		UDim2.fromOffset(BUY_WIDTH, BUTTON_HEIGHT)
	)
	one.LayoutOrder = 2
	-- Trop cher : le bouton garde son action (le serveur répond « pas assez d'écus ») mais ne donne plus le
	-- retour d'un bouton utilisable.
	PageManager.setInactive(one, not affordable)
	one.Activated:Connect(function()
		buy(offer, 1)
	end)
end

local function offerCard(parent: Instance, offer: any, order: number, compact: boolean?)
	if TOUCH then
		offerCardTouch(parent, offer, order, compact == true)
		return
	end
	local left = offer.limit - offer.bought
	local soldOut = left < 1
	local card = Theme.frame(
		parent,
		if soldOut then Theme.colors.panelAlt else Theme.colors.panel,
		UDim2.new(1, 0, 0, CARD_HEIGHT)
	)
	card.LayoutOrder = order
	Theme.corner(card, 8)
	Theme.stroke(card, Theme.colors.accent, 1.5)

	local icon = ItemIcon.create(card, {
		kind = offer.kind,
		id = offer.ref,
		rarity = offer.rarity,
		itemLevel = offer.itemLevel,
	}, 60)
	icon.Position = UDim2.fromOffset(10, 9)
	local hit = Instance.new("TextButton")
	hit.BackgroundTransparency = 1
	hit.Text = ""
	hit.Size = UDim2.fromScale(1, 1)
	hit.ZIndex = 30
	hit.Parent = icon
	hit.Activated:Connect(function()
		detailOfferId = if detailOfferId == offer.id then nil else offer.id
		PageManager.refresh()
	end)

	local title = Theme.label(
		card,
		nameOf(offer),
		17,
		if soldOut then Theme.colors.muted else Theme.colors.text
	)
	title.Font = Theme.fonts.title
	title.Position = UDim2.fromOffset(76, 8)
	title.Size = UDim2.new(1, -250, 0, 22)
	title.AutomaticSize = Enum.AutomaticSize.None
	title.TextTruncate = Enum.TextTruncate.AtEnd
	local sub = Theme.label(card, subtitle(offer), 13, Theme.colors.muted)
	sub.Position = UDim2.fromOffset(76, 31)
	-- Les boutons Acheter / ×5 occupent le bas droit : le sous-titre s'arrête avant eux.
	sub.Size = if TOUCH then UDim2.new(1, -300, 0, 60) else UDim2.new(1, -250, 0, 34)
	sub.AutomaticSize = Enum.AutomaticSize.None
	sub.TextYAlignment = Enum.TextYAlignment.Top

	local limit = Theme.label(
		card,
		if soldOut
			then Strings.get("ui_boutique_epuise_jour")
			else Strings.get("ui_boutique_restant", left, offer.limit),
		13,
		if soldOut then Theme.colors.bad else Theme.colors.good
	)
	limit.TextXAlignment = Enum.TextXAlignment.Right
	limit.AnchorPoint = Vector2.new(1, 0)
	limit.Position = UDim2.new(1, -12, 0, 6)
	limit.Size = UDim2.fromOffset(150, 16)
	limit.AutomaticSize = Enum.AutomaticSize.None
	if offer.rotating then
		local tag = Theme.label(card, Strings.get("ui_boutique_offre_jour"), 12, Theme.colors.warn)
		tag.TextXAlignment = Enum.TextXAlignment.Right
		tag.AnchorPoint = Vector2.new(1, 0)
		tag.Position = UDim2.new(1, -12, 0, 22)
		tag.Size = UDim2.fromOffset(150, 16)
		tag.AutomaticSize = Enum.AutomaticSize.None
	end

	if not soldOut then
		local ecus = State.shop.ecus
		local one = Theme.button(
			card,
			Strings.get("ui_boutique_acheter_prix", offer.price),
			if ecus >= offer.price then Theme.colors.good else Theme.colors.muted,
			UDim2.fromOffset(110, BUTTON_HEIGHT)
		)
		one.AnchorPoint = Vector2.new(1, 1)
		one.Position = UDim2.new(
			1,
			if left >= 5 and offer.kind ~= "armor" and offer.kind ~= "weapon" then -100 else -10,
			1,
			-8
		)
		one.TextSize = 14
		PageManager.setInactive(one, ecus < offer.price)
		one.Activated:Connect(function()
			buy(offer, 1)
		end)
		if left >= 5 and offer.kind ~= "armor" and offer.kind ~= "weapon" then
			local five =
				Theme.button(card, "×5", Theme.colors.accent, UDim2.fromOffset(80, BUTTON_HEIGHT))
			five.AnchorPoint = Vector2.new(1, 1)
			five.Position = UDim2.new(1, -10, 1, -8)
			five.TextSize = 14
			PageManager.setInactive(five, ecus < offer.price * 5)
			five.Activated:Connect(function()
				buy(offer, 5)
			end)
		end
	end
end

local function tabButton(parent: Instance, caption: string, id: string)
	local button = Theme.button(
		parent,
		caption,
		if tab == id then Theme.colors.accent else Theme.colors.muted,
		UDim2.fromOffset(140, if TOUCH then Theme.touchSize else 34)
	)
	button.Activated:Connect(function()
		tab = id
		PageManager.refresh()
	end)
end

-- ───── Page unique (drapeau pageUnique) : liste, fiche, un seul bouton ─────

local VERDICT = {
	better = { "pageunique_meilleur", "positif" },
	worse = { "pageunique_moins_bon", "negatif" },
	same = { "pageunique_pareil", "neutre" },
	mixed = { "pageunique_mitige", "neutre" },
	empty = { "pageunique_libre", "positif" },
}

local function iconOf(spec: ItemIcon.Spec): (Instance, number) -> GuiObject
	return function(parent: Instance, size: number): GuiObject
		local icon = ItemIcon.create(parent, spec, size)
		icon.Active = false
		return icon
	end
end

-- Avant et après : l'offre contre ce que le joueur porte au même emplacement.
local function compareOffer(offer: any): (any, number?)
	local forge = State.forge
	local piece = ArmorData.byId[offer.ref]
	if forge == nil or (offer.kind ~= "weapon" and offer.kind ~= "armor") then
		return nil, nil
	end
	local weapon = weaponById[offer.ref]
	local itemLevel = offer.itemLevel
		or (if piece then piece.level elseif weapon then weapon.itemLevel else 1)
	local wornId = if piece
		then (forge.equipment or {})[piece.slot]
		else forge.equippedWeaponId
	local worn: PageListe.Gear? = nil
	for _, item in forge.items or {} do
		if item.id == wornId then
			worn = {
				kind = offer.kind,
				id = item.defId,
				itemLevel = item.itemLevel,
				rarity = item.rarity,
				damaged = item.damaged,
				upgrade = item.upgrade,
				smithName = item.smithName,
				quality = item.quality,
			}
		end
	end
	local result = PageListe.compare(worn, {
		kind = offer.kind,
		id = offer.ref,
		itemLevel = itemLevel,
		rarity = offer.rarity or "commun",
	}, forge.playerLevel or 1)
	return result, itemLevel
end

local function number(value: number): string
	local out = ItemCompare.formatNumber(value)
	if Strings.getLanguage() == "en" then
		out = (string.gsub(out, ",", "."))
	end
	return out
end

local function offerFiche(offer: any): PageListeFiche.Fiche
	local text = PageListeFiche.text
	local shop = State.shop
	local rowId = "buy:" .. offer.id
	local left = offer.limit - offer.bought
	local many = left >= 5 and offer.kind ~= "armor" and offer.kind ~= "weapon"
	local count = if many then quantity else 1
	if count ~= 1 and count ~= 5 then
		count = 1
	end
	local total = offer.price * count
	local comparison, itemLevel = compareOffer(offer)
	local changes = {}
	local verdict = nil
	if comparison then
		local judged = VERDICT[comparison.verdict]
		verdict = { text = text(judged[1]), tone = judged[2] }
		for _, change in comparison.lines do
			local name = text("pageunique_stat_" .. change.stat)
			table.insert(changes, {
				text = `{name} : {number(change.from)} → {number(change.to)}`,
				tone = ItemCompare.format(change).tone,
			})
		end
	end
	local notes = {}
	if left >= 1 then
		table.insert(notes, text("pages_restant", left, offer.limit))
	end
	if offer.rotating then
		table.insert(notes, text("pages_offre_jour"))
	end
	local forge = State.forge
	if itemLevel and forge then
		local state = PageListe.equipState(itemLevel, forge.playerLevel or 1, false)
		if state.blocked then
			table.insert(notes, text("pageunique_niveau_requis", state.need))
		end
	end
	local action: PageListeFiche.Action = {
		caption = text("pages_acheter", total),
		run = function()
			buy(offer, count)
		end,
	}
	if left < 1 then
		action.caption, action.blocked = text("pages_epuise"), true
		action.how = text("pages_epuise_comment")
	elseif shop.ecus < total then
		action.caption, action.blocked = text("pages_il_manque_ecus", total - shop.ecus), true
		action.how = text("pages_gagner_ecus")
	elseif messageIsError and messageFor == rowId then
		action.how = message
	end
	return {
		title = nameOf(offer),
		subtitle = subtitle(offer),
		icon = iconOf({
			kind = offer.kind,
			id = offer.ref,
			rarity = offer.rarity,
			itemLevel = offer.itemLevel,
		}),
		verdict = verdict,
		changes = changes,
		notes = notes,
		choices = if many
			then {
				{
					label = text("pages_quantite", 1),
					selected = count == 1,
					run = function()
						quantity = 1
						PageManager.refresh()
					end,
				},
				{
					label = text("pages_quantite", 5),
					selected = count == 5,
					run = function()
						quantity = 5
						PageManager.refresh()
					end,
				},
			}
			else nil,
		more = if offer.kind == "armor" or offer.kind == "weapon"
			then function(parent: Instance)
				ItemDetail.build(parent, {
					kind = offer.kind,
					id = offer.ref,
					rarity = offer.rarity,
					itemLevel = offer.itemLevel,
					playerLevel = if State.player then State.player.level else 1,
				}).LayoutOrder =
					1
			end
			else nil,
		action = action,
	}
end

local function sellFiche(material: any): PageListeFiche.Fiche
	local text = PageListeFiche.text
	local rowId = "sell:" .. material.id
	local all = math.min(material.count, 999)
	local count = if quantity == 1 then 1 else all
	local action: PageListeFiche.Action = {
		caption = text("pages_vendre", count, material.sellValue * count),
		hold = true,
		how = if messageIsError and messageFor == rowId then message else nil,
		run = function()
			sell(material.id, count)
		end,
	}
	local function choice(label: string, value: number): any
		return {
			label = label,
			selected = (quantity == 1) == (value == 1),
			run = function()
				quantity = value
				PageManager.refresh()
			end,
		}
	end
	return {
		title = ItemIcon.materialName(material.id),
		subtitle = text("pages_vente_piece", material.sellValue),
		icon = iconOf({ kind = "material", id = material.id }),
		notes = { text("pages_tu_en_as", material.count) },
		choices = if all > 1
			then { choice(text("pages_vendre_un"), 1), choice(text("pages_vendre_tout", all), 999) }
			else nil,
		action = action,
	}
end

local function helpText(): string
	if message ~= "" and not messageIsError then
		return message
	end
	local remaining = State.shop.restockSeconds - (os.clock() - receivedAt)
	if remaining <= 0 then
		return PageListeFiche.text("pages_boutique_aide_fini")
	end
	return PageListeFiche.text("pages_boutique_aide", clock(remaining))
end

local function buildUnique(content: ScrollingFrame)
	local text = PageListeFiche.text
	local shop = State.shop
	local rows: { PageListeFiche.Row } = {}
	local fiches: { [string]: () -> PageListeFiche.Fiche } = {}
	if view.filter == "sell" then
		local materials = if State.crafting then State.crafting.materials else {}
		for _, material in materials do
			local id = "sell:" .. material.id
			table.insert(rows, {
				id = id,
				title = `{ItemIcon.materialName(material.id)} ×{material.count}`,
				note = text("pages_vente_piece", material.sellValue),
				filter = "sell",
				icon = iconOf({ kind = "material", id = material.id }),
			})
			fiches[id] = function()
				return sellFiche(material)
			end
		end
	else
		view.filter = "buy"
		for _, offer in shop.offers do
			local id = "buy:" .. offer.id
			local note, tone = text("pages_prix", offer.price), nil
			if offer.limit - offer.bought < 1 then
				note, tone = text("pages_epuise"), "negatif"
			elseif shop.ecus < offer.price then
				note, tone = text("pages_il_manque_ecus", offer.price - shop.ecus), "negatif"
			end
			table.insert(rows, {
				id = id,
				title = nameOf(offer),
				note = note,
				tone = tone,
				filter = "buy",
				icon = iconOf({
					kind = offer.kind,
					id = offer.ref,
					rarity = offer.rarity,
					itemLevel = offer.itemLevel,
				}),
			})
			fiches[id] = function()
				return offerFiche(offer)
			end
		end
	end
	local help = PageListeFiche.build(content, {
		help = helpText(),
		money = Strings.get("hud_ecus_short", shop.ecus),
		empty = text(
			if view.filter == "sell" then "pages_boutique_sac_vide" else "pages_boutique_vide"
		),
		filters = {},
		tabs = {
			{ id = "buy", label = Strings.get("ui_boutique_onglet_acheter") },
			{ id = "sell", label = Strings.get("ui_boutique_onglet_vendre") },
		},
		rows = rows,
		fiche = function(id: string)
			local make = fiches[id]
			return if make then make() else nil
		end,
	}, view)
	local last = 0
	tick = RunService.Heartbeat:Connect(function()
		if help.Parent == nil then
			if tick then
				tick:Disconnect()
				tick = nil
			end
			return
		end
		local now = os.clock()
		if now - last >= 1 then
			last = now
			help.Text = helpText()
		end
	end)
end

function ShopPage.build(content: ScrollingFrame)
	if tick then
		tick:Disconnect()
		tick = nil
	end
	Theme.clear(content)
	local window = content.Parent
	if window ~= nil and window:IsA("Frame") then
		window.BackgroundColor3 = Theme.colors.panel
	end
	content.BackgroundTransparency = 1
	if content:FindFirstChildOfClass("UIListLayout") == nil then
		Theme.listLayout(content, 8)
	end
	local shop = State.shop
	if shop == nil then
		PageManager.stateCard(
			content,
			"empty",
			Strings.get("ui_boutique_vide"),
			Strings.get("ui_boutique_vide_indice")
		)
		return
	end

	if (ServerConfig.features :: any).pageUnique == true then
		buildUnique(content)
		return
	end

	local head = Theme.title(content, `{shop.name}  ·  {shop.profile}`)
	head.TextSize = 24
	head.LayoutOrder = 0
	local money =
		Theme.label(content, Strings.get("hud_ecus_short", shop.ecus), 17, Theme.colors.text)
	money.Font = Theme.fonts.title
	money.LayoutOrder = 1
	local timer = Theme.label(content, "", 14, Theme.colors.muted)
	timer.LayoutOrder = 2
	local function updateTimer()
		local remaining = shop.restockSeconds - (os.clock() - receivedAt)
		if remaining <= 0 then
			timer.Text = Strings.get("ui_boutique_renouvellement_proche")
		else
			timer.Text = Strings.get("ui_boutique_renouvellement", clock(remaining))
		end
	end
	updateTimer()
	local last = 0
	tick = RunService.Heartbeat:Connect(function()
		if timer.Parent == nil then
			if tick then
				tick:Disconnect()
				tick = nil
			end
			return
		end
		local now = os.clock()
		if now - last >= 1 then
			last = now
			updateTimer()
		end
	end)

	if message ~= "" then
		local note = Theme.label(
			content,
			message,
			15,
			if messageIsError then Theme.colors.bad else Theme.colors.good
		)
		note.LayoutOrder = 3
	end

	local tabs =
		Theme.frame(content, nil, UDim2.new(1, 0, 0, if TOUCH then Theme.touchSize else 36))
	tabs.BackgroundTransparency = 1
	tabs.LayoutOrder = 4
	Theme.listLayout(tabs, 8, true)
	tabButton(tabs, Strings.get("ui_boutique_onglet_acheter"), "buy")
	tabButton(tabs, Strings.get("ui_boutique_onglet_vendre"), "sell")

	if tab == "buy" then
		-- Deux colonnes en paysage sur téléphone : on voit quatre offres au lieu de deux sans défiler.
		-- Les offres sont réparties une sur deux ; la fiche détaillée s'ouvre dans la colonne de son offre.
		local twoColumns = TOUCH and PageManager.contentWidth() > TWO_COLUMN_MIN_WIDTH
		local targets: { Instance } = { content, content }
		if twoColumns then
			local holder = Theme.frame(content, nil, UDim2.fromScale(1, 0))
			holder.BackgroundTransparency = 1
			holder.AutomaticSize = Enum.AutomaticSize.Y
			holder.LayoutOrder = 10
			local rowLayout = Theme.listLayout(holder, COLUMN_GAP, true)
			rowLayout.VerticalAlignment = Enum.VerticalAlignment.Top
			for column = 1, 2 do
				local frame = Theme.frame(holder, nil, UDim2.new(0.5, -COLUMN_GAP / 2, 0, 0))
				frame.BackgroundTransparency = 1
				frame.AutomaticSize = Enum.AutomaticSize.Y
				frame.LayoutOrder = column
				Theme.listLayout(frame, 8)
				targets[column] = frame
			end
		end
		for index, offer in shop.offers do
			local target = if twoColumns then targets[(index - 1) % 2 + 1] else content
			offerCard(target, offer, 10 + index * 2, twoColumns)
			if detailOfferId == offer.id then
				local detail = ItemDetail.build(target, {
					kind = offer.kind,
					id = offer.ref,
					rarity = offer.rarity,
					itemLevel = offer.itemLevel,
					playerLevel = if State.player then State.player.level else 1,
				})
				detail.LayoutOrder = 11 + index * 2
			end
		end
	else
		local materials = if State.crafting then State.crafting.materials else {}
		if #materials == 0 then
			PageManager.stateCard(
				content,
				"empty",
				Strings.get("ui_boutique_rien_a_vendre"),
				Strings.get("ui_boutique_rien_a_vendre_indice"),
				10
			)
		end
		for index, material in materials do
			local line = Theme.frame(
				content,
				Theme.colors.panel,
				UDim2.new(1, 0, 0, if TOUCH then 56 else 46)
			)
			line.LayoutOrder = 10 + index
			Theme.corner(line, 8)
			Theme.stroke(line, Theme.colors.accent, 1)
			local label = Theme.label(
				line,
				`{ItemIcon.materialName(material.id)}  ×{material.count}`,
				16,
				Theme.colors.text
			)
			local mIcon = ItemIcon.create(line, { kind = "material", id = material.id }, 40)
			mIcon.Position = UDim2.fromOffset(4, 3)
			label.Position = UDim2.fromOffset(52, 0)
			label.Size = UDim2.new(1, -302, 1, 0)
			label.AutomaticSize = Enum.AutomaticSize.None
			label.TextYAlignment = Enum.TextYAlignment.Center
			PageManager.growRow(line, label)
			local one = Theme.button(
				line,
				Strings.get("ui_boutique_vendre_prix", material.sellValue),
				Theme.colors.good,
				UDim2.fromOffset(120, if TOUCH then Theme.touchSize else 34)
			)
			one.AnchorPoint = Vector2.new(1, 0.5)
			one.Position = UDim2.new(1, -100, 0.5, 0)
			one.Activated:Connect(function()
				sell(material.id, 1)
			end)
			local all = Theme.button(
				line,
				Strings.get("ui_boutique_tout"),
				Theme.colors.accent,
				UDim2.fromOffset(80, if TOUCH then Theme.touchSize else 34)
			)
			all.AnchorPoint = Vector2.new(1, 0.5)
			all.Position = UDim2.new(1, -10, 0.5, 0)
			all.Activated:Connect(function()
				sell(material.id, math.min(material.count, 999))
			end)
		end
	end
end

-- Ouvre la boutique d'un marchand (appelée par le dialogue) : charge son stock, puis affiche la page.
function ShopPage.open(npcId: string)
	local ok, result = RemoteClient.invoke("ShopOpen", npcId)
	if not ok or result == nil or not result.ok then
		message = Strings.get("shop_err_" .. tostring(result and result.reason or "generic"))
		messageIsError = true
		State.shop = nil
	else
		message = ""
		apply(result)
	end
	tab = "buy"
	view = PageListeFiche.newView()
	view.filter = "buy"
	quantity, messageFor = 1, ""
	PageManager.open("shop")
end

return ShopPage
