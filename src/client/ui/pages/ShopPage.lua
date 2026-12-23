--!strict
-- Page Boutique d'un PNJ marchand : son stock (offres fixes et offres du jour), les limites d'achat
-- PERSONNELLES du jour, le temps avant le renouvellement, et la vente de matériaux. Le serveur décide
-- de tout ; la page n'envoie que des intentions.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ArmorData = require(Shared.data.ArmorData)
local Strings = require(Shared.data.Strings)
local WeaponCatalog = require(Shared.data.WeaponCatalog)
local RemoteClient = require(script.Parent.Parent.Parent.controllers.RemoteClient)
local State = require(script.Parent.Parent.Parent.controllers.State)
local ItemDetail = require(script.Parent.Parent.ItemDetail)
local ItemIcon = require(script.Parent.Parent.ItemIcon)
local PageManager = require(script.Parent.Parent.PageManager)
local Theme = require(script.Parent.Parent.Theme)

local ShopPage = {}

local KIND_LABEL = {
	consumable = "Consommable",
	material = "Matériau",
	armor = "Armure",
	weapon = "Arme",
}

local tab = "buy"
local detailOfferId: string? = nil
local message = ""
local messageIsError = false
local receivedAt = os.clock()
local tick: RBXScriptConnection? = nil

local weaponById: { [string]: any } = {}
for _, weapon in WeaponCatalog.weapons do
	weaponById[weapon.id] = weapon
end

local function nameOf(offer: any): string
	if offer.kind == "consumable" then
		return Strings.get("consumable_" .. offer.ref)
	elseif offer.kind == "material" then
		return ItemIcon.materialName(offer.ref)
	elseif offer.kind == "armor" then
		local piece = ArmorData.byId[offer.ref]
		return if piece then piece.name else offer.ref
	end
	local weapon = weaponById[offer.ref]
	return if weapon then weapon.name else offer.ref
end

local function subtitle(offer: any): string
	local text = KIND_LABEL[offer.kind] or offer.kind
	if offer.kind == "armor" then
		local piece = ArmorData.byId[offer.ref]
		if piece then
			text = `{string.gsub(piece.slot, "^%l", string.upper)} en {piece.material}`
			text ..= `  ·  capacité : {piece.skillName}`
		end
	end
	if offer.itemLevel then
		text ..= `  ·  niveau {offer.itemLevel}`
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
	local ok, result = RemoteClient.invoke("ShopBuy", shop.npcId, offer.id, count)
	if not ok or result == nil then
		message, messageIsError = Strings.get("forge_err_generic"), true
	else
		apply(result)
		if result.ok then
			message, messageIsError = `Acheté : {nameOf(offer)}.`, false
		else
			message, messageIsError = Strings.get("shop_err_" .. tostring(result.reason)), true
		end
	end
	PageManager.refresh()
end

local function sell(materialId: string, count: number)
	local ok, result = RemoteClient.invoke("SellMaterial", materialId, count)
	if ok and result ~= nil and result.ok then
		message, messageIsError = "Vendu.", false
	else
		message, messageIsError =
			Strings.get("shop_err_" .. tostring(result and result.reason or "generic")), true
	end
	PageManager.refresh()
end

local function offerCard(parent: Instance, offer: any, order: number)
	local left = offer.limit - offer.bought
	local soldOut = left < 1
	local card = Theme.frame(
		parent,
		if soldOut then Theme.colors.panelAlt else Theme.colors.panel,
		UDim2.new(1, 0, 0, 78)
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
	sub.Size = UDim2.new(1, -250, 0, 34)
	sub.AutomaticSize = Enum.AutomaticSize.None
	sub.TextYAlignment = Enum.TextYAlignment.Top

	local limit = Theme.label(
		card,
		if soldOut then "Épuisé pour aujourd'hui" else `Restant : {left} / {offer.limit}`,
		13,
		if soldOut then Theme.colors.bad else Theme.colors.good
	)
	limit.TextXAlignment = Enum.TextXAlignment.Right
	limit.AnchorPoint = Vector2.new(1, 0)
	limit.Position = UDim2.new(1, -12, 0, 6)
	limit.Size = UDim2.fromOffset(150, 16)
	limit.AutomaticSize = Enum.AutomaticSize.None
	if offer.rotating then
		local tag = Theme.label(card, "Offre du jour", 12, Theme.colors.warn)
		tag.TextXAlignment = Enum.TextXAlignment.Right
		tag.AnchorPoint = Vector2.new(1, 0)
		tag.Position = UDim2.new(1, -12, 0, 22)
		tag.Size = UDim2.fromOffset(150, 14)
		tag.AutomaticSize = Enum.AutomaticSize.None
	end

	if not soldOut then
		local ecus = State.shop.ecus
		local one = Theme.button(
			card,
			`Acheter ({offer.price})`,
			if ecus >= offer.price then Theme.colors.good else Theme.colors.muted,
			UDim2.fromOffset(110, 30)
		)
		one.AnchorPoint = Vector2.new(1, 1)
		one.Position = UDim2.new(
			1,
			if left >= 5 and offer.kind ~= "armor" and offer.kind ~= "weapon" then -100 else -10,
			1,
			-8
		)
		one.TextSize = 14
		one.Activated:Connect(function()
			buy(offer, 1)
		end)
		if left >= 5 and offer.kind ~= "armor" and offer.kind ~= "weapon" then
			local five = Theme.button(card, "×5", Theme.colors.accent, UDim2.fromOffset(80, 30))
			five.AnchorPoint = Vector2.new(1, 1)
			five.Position = UDim2.new(1, -10, 1, -8)
			five.TextSize = 14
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
		UDim2.fromOffset(140, 34)
	)
	button.Activated:Connect(function()
		tab = id
		PageManager.refresh()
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
		local wait = Theme.label(
			content,
			"Approche-toi d'un marchand pour voir sa boutique.",
			15,
			Theme.colors.muted
		)
		wait.LayoutOrder = 1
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
			timer.Text = "Le stock se renouvelle : rouvre la boutique."
		else
			timer.Text =
				`Renouvellement des offres et des limites dans {clock(remaining)}  (tes limites sont personnelles)`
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

	local tabs = Theme.frame(content, nil, UDim2.new(1, 0, 0, 36))
	tabs.BackgroundTransparency = 1
	tabs.LayoutOrder = 4
	Theme.listLayout(tabs, 8, true)
	tabButton(tabs, "Acheter", "buy")
	tabButton(tabs, "Vendre", "sell")

	if tab == "buy" then
		for index, offer in shop.offers do
			offerCard(content, offer, 10 + index * 2)
			if detailOfferId == offer.id then
				local detail = ItemDetail.build(content, {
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
			local empty =
				Theme.label(content, "Tu n'as aucun matériau à vendre.", 15, Theme.colors.muted)
			empty.LayoutOrder = 10
		end
		for index, material in materials do
			local line = Theme.frame(content, Theme.colors.panel, UDim2.new(1, 0, 0, 46))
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
			local one = Theme.button(
				line,
				`Vendre ({material.sellValue})`,
				Theme.colors.good,
				UDim2.fromOffset(120, 34)
			)
			one.AnchorPoint = Vector2.new(1, 0.5)
			one.Position = UDim2.new(1, -100, 0.5, 0)
			one.Activated:Connect(function()
				sell(material.id, 1)
			end)
			local all = Theme.button(line, "Tout", Theme.colors.accent, UDim2.fromOffset(80, 34))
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
	PageManager.open("shop")
end

return ShopPage
