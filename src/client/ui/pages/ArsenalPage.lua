--!strict
-- Page Arsenal (créateur du jeu et Studio) : toutes les armes du catalogue par catégorie, avec l'aperçu 3D
-- du vrai modèle et le bouton « Équiper ». Le serveur vérifie le droit à chaque demande.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Strings = require(Shared.data.Strings)
local WeaponCatalog = require(Shared.data.WeaponCatalog)
local RemoteClient = require(script.Parent.Parent.Parent.controllers.RemoteClient)
local PageManager = require(script.Parent.Parent.PageManager)
local Theme = require(script.Parent.Parent.Theme)
local WeaponPreview = require(script.Parent.Parent.WeaponPreview)

local ArsenalPage = {}

ArsenalPage.id = "arsenal"

local WIDE_WIDTH = 520
local ROW_HEIGHT = 50
local ROW_GAP = 6
local DETAIL_TEXT = 58

local selectedCategory: string? = nil
local selectedId: string? = nil
local message = ""
local listScroll = Vector2.zero
local categoryScroll = Vector2.zero

local weaponById: { [string]: WeaponCatalog.Weapon } = {}
for _, weapon in WeaponCatalog.weapons do
	weaponById[weapon.id] = weapon
end

local function heldId(): string?
	local character = Players.LocalPlayer.Character
	local id = character and character:GetAttribute("WeaponId")
	return if type(id) == "string" then id else nil
end

local function weaponName(id: string): string
	return Strings.get("weapon_" .. id)
end

local function rarityLine(weapon: WeaponCatalog.Weapon): string
	return Strings.get(
		"arsenal_level",
		weapon.itemLevel,
		Strings.get("item_rarity_" .. weapon.rarity)
	)
end

local function equip(weaponId: string)
	local ok, result = RemoteClient.invoke("ArsenalEquip", weaponId)
	if ok and result ~= nil and result.ok then
		message = ""
	elseif ok and result ~= nil and result.reason == "denied" then
		message = Strings.get("arsenal_denied")
	else
		message = Strings.get("arsenal_failed")
	end
	PageManager.refresh()
end

local function scroller(
	parent: Instance,
	size: UDim2,
	position: UDim2,
	height: number
): ScrollingFrame
	local frame = Instance.new("ScrollingFrame")
	frame.BackgroundTransparency = 1
	frame.BorderSizePixel = 0
	frame.Size = size
	frame.Position = position
	frame.CanvasSize = UDim2.fromOffset(0, height)
	frame.ScrollingDirection = Enum.ScrollingDirection.Y
	frame.ScrollBarThickness = 6
	frame.ScrollBarImageColor3 = Theme.colors.stroke
	frame.Parent = parent
	return frame
end

local function categoryButton(parent: Instance, category: string, order: number): TextButton
	local color = if category == selectedCategory then Theme.colors.good else Theme.colors.accent
	local button = Theme.button(parent, Strings.get("category_" .. category), color)
	button.LayoutOrder = order
	button.TextSize = 15
	button.TextWrapped = true
	button.Activated:Connect(function()
		selectedCategory = category
		selectedId = nil
		listScroll = Vector2.zero
		PageManager.refresh()
	end)
	return button
end

local function weaponRow(
	parent: Instance,
	weapon: WeaponCatalog.Weapon,
	order: number,
	held: string?
)
	local chosen = weapon.id == selectedId
	local row = Instance.new("TextButton")
	row.Text = ""
	row.AutoButtonColor = true
	row.BackgroundColor3 = if chosen then Theme.colors.panelAlt else Theme.colors.cream
	row.Size = UDim2.new(1, -10, 0, ROW_HEIGHT)
	row.LayoutOrder = order
	row.Parent = parent
	Theme.corner(row, 8)
	local color = Theme.colors.rarity[weapon.rarity]
	Theme.stroke(row, if chosen then color else Theme.colors.stroke, if chosen then 3 else 1)

	local band = Theme.frame(row, color, UDim2.new(0, 6, 1, -12))
	band.Position = UDim2.fromOffset(6, 6)
	Theme.corner(band, 3)

	local name = Theme.label(row, weaponName(weapon.id), 17)
	name.Position = UDim2.fromOffset(20, 4)
	name.Size = UDim2.new(1, -24, 0, 22)
	name.AutomaticSize = Enum.AutomaticSize.None
	name.TextWrapped = false
	name.TextTruncate = Enum.TextTruncate.AtEnd

	local detail = rarityLine(weapon)
	if weapon.id == held then
		detail ..= "  ·  " .. Strings.get("arsenal_equipped")
	end
	local info = Theme.label(row, detail, 15, color)
	info.Position = UDim2.fromOffset(20, 26)
	info.Size = UDim2.new(1, -24, 0, 18)
	info.AutomaticSize = Enum.AutomaticSize.None
	info.TextWrapped = false
	info.TextTruncate = Enum.TextTruncate.AtEnd

	row.Activated:Connect(function()
		selectedId = weapon.id
		PageManager.refresh()
	end)
end

local function detailPanel(parent: Instance, size: UDim2, position: UDim2, held: string?)
	local panel = Theme.frame(parent, Theme.colors.panel, size)
	panel.BackgroundTransparency = 1
	panel.Position = position
	local weapon = if selectedId then weaponById[selectedId] else nil
	if weapon == nil then
		local hint = Theme.label(panel, Strings.get("arsenal_pick"), 17, Theme.colors.muted)
		hint.TextXAlignment = Enum.TextXAlignment.Center
		return
	end
	local viewport = WeaponPreview.create(panel, weapon.id, weapon.category)
	viewport.Size = UDim2.new(1, 0, 1, -(DETAIL_TEXT + Theme.touchSize + 6))

	local text = Theme.label(panel, weaponName(weapon.id) .. "\n" .. rarityLine(weapon), 17)
	text.TextColor3 = Theme.colors.rarity[weapon.rarity]
	text.TextXAlignment = Enum.TextXAlignment.Center
	text.Position = UDim2.new(0, 0, 1, -(DETAIL_TEXT + Theme.touchSize + 2))
	text.Size = UDim2.new(1, 0, 0, DETAIL_TEXT)
	text.AutomaticSize = Enum.AutomaticSize.None

	local equipped = weapon.id == held
	local button = Theme.button(
		panel,
		Strings.get(if equipped then "arsenal_equipped" else "arsenal_equip"),
		if equipped then Theme.colors.good else Theme.colors.accent,
		UDim2.new(1, -4, 0, Theme.touchSize)
	)
	button.AnchorPoint = Vector2.new(0.5, 1)
	button.Position = UDim2.new(0.5, 0, 1, -2)
	button.Activated:Connect(function()
		if not equipped then
			equip(weapon.id)
		end
	end)
end

local function header(content: ScrollingFrame, held: string?)
	local line = Theme.frame(content, Theme.colors.panel, UDim2.new(1, 0, 0, Theme.touchSize))
	line.BackgroundTransparency = 1
	line.LayoutOrder = 1
	local revert = Players.LocalPlayer:GetAttribute("ArsenalWeapon") ~= nil
	local text = if message ~= ""
		then message
		elseif held then Strings.get("arsenal_held", weaponName(held))
		else Strings.get("arsenal_pick")
	local label =
		Theme.label(line, text, 17, if message ~= "" then Theme.colors.bad else Theme.colors.text)
	label.Size = UDim2.new(1, if revert then -218 else 0, 1, 0)
	label.AutomaticSize = Enum.AutomaticSize.None
	label.TextYAlignment = Enum.TextYAlignment.Center
	if revert then
		local button = Theme.button(
			line,
			Strings.get("arsenal_revert"),
			Theme.colors.accent,
			UDim2.fromOffset(210, Theme.touchSize)
		)
		button.TextSize = 15
		button.AnchorPoint = Vector2.new(1, 0)
		button.Position = UDim2.new(1, -2, 0, 0)
		button.Activated:Connect(function()
			equip("none")
		end)
	end
end

function ArsenalPage.build(content: ScrollingFrame)
	if Players.LocalPlayer:GetAttribute("ArsenalAccess") ~= true then
		Theme.label(content, Strings.get("arsenal_denied"), 17, Theme.colors.muted)
		return
	end
	local held = heldId()
	-- À la première ouverture, la page montre l'arme en main.
	if selectedCategory == nil then
		local weapon = if held then weaponById[held] else nil
		selectedCategory = if weapon then weapon.category else WeaponCatalog.categories[1]
		selectedId = if weapon then weapon.id else nil
	end

	header(content, held)

	local list: { WeaponCatalog.Weapon } = {}
	for _, weapon in WeaponCatalog.weapons do
		if weapon.category == selectedCategory then
			table.insert(list, weapon)
		end
	end
	if selectedId == nil and list[1] then
		selectedId = list[1].id
	end
	local listHeight = #list * (ROW_HEIGHT + ROW_GAP)

	local window = content.AbsoluteSize
	local wide = window.X == 0 or window.X >= WIDE_WIDTH
	local bodyHeight = if window.Y > 0
		then math.max(200, window.Y - 28 - Theme.touchSize - 8)
		else 360
	local body = Theme.frame(content, Theme.colors.panel, UDim2.new(1, 0, 0, bodyHeight))
	body.BackgroundTransparency = 1
	body.LayoutOrder = 2

	if wide then
		-- Trois colonnes : catégories, armes, aperçu ; seules les listes défilent.
		local count = #WeaponCatalog.categories
		local categories = scroller(
			body,
			UDim2.new(0.22, -6, 1, 0),
			UDim2.fromScale(0, 0),
			count * (Theme.touchSize + ROW_GAP)
		)
		Theme.listLayout(categories, ROW_GAP)
		for order, category in WeaponCatalog.categories do
			categoryButton(categories, category, order).Size = UDim2.new(1, -10, 0, Theme.touchSize)
		end
		categories.CanvasPosition = categoryScroll
		categories:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
			categoryScroll = categories.CanvasPosition
		end)

		local weapons =
			scroller(body, UDim2.new(0.42, -6, 1, 0), UDim2.fromScale(0.22, 0), listHeight)
		Theme.listLayout(weapons, ROW_GAP)
		Theme.padding(weapons, 2)
		for order, weapon in list do
			weaponRow(weapons, weapon, order, held)
		end
		weapons.CanvasPosition = listScroll
		weapons:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
			listScroll = weapons.CanvasPosition
		end)

		detailPanel(body, UDim2.fromScale(0.36, 1), UDim2.fromScale(0.64, 0), held)
	else
		-- Écran étroit : tout s'empile et la page défile.
		body.Size = UDim2.fromScale(1, 0)
		body.AutomaticSize = Enum.AutomaticSize.Y
		Theme.listLayout(body, ROW_GAP)
		local grid = Theme.frame(body, Theme.colors.panel, UDim2.fromScale(1, 0))
		grid.BackgroundTransparency = 1
		grid.AutomaticSize = Enum.AutomaticSize.Y
		grid.LayoutOrder = 1
		local layout = Instance.new("UIGridLayout")
		layout.CellSize = UDim2.new(0.5, -4, 0, Theme.touchSize)
		layout.CellPadding = UDim2.fromOffset(ROW_GAP, ROW_GAP)
		layout.SortOrder = Enum.SortOrder.LayoutOrder
		layout.Parent = grid
		for order, category in WeaponCatalog.categories do
			categoryButton(grid, category, order)
		end

		local holder = Theme.frame(body, Theme.colors.panel, UDim2.new(1, 0, 0, 300))
		holder.BackgroundTransparency = 1
		holder.LayoutOrder = 2
		detailPanel(holder, UDim2.fromScale(1, 1), UDim2.fromScale(0, 0), held)

		local weapons = Theme.frame(body, Theme.colors.panel, UDim2.new(1, 0, 0, listHeight))
		weapons.BackgroundTransparency = 1
		weapons.LayoutOrder = 3
		Theme.listLayout(weapons, ROW_GAP)
		for order, weapon in list do
			weaponRow(weapons, weapon, order, held)
		end
	end
end

-- La page suit l'arme réellement tenue (réapparition, inventaire, réponse du serveur).
function ArsenalPage.start()
	local player = Players.LocalPlayer
	local function redraw()
		if PageManager.current() == ArsenalPage.id then
			PageManager.refresh()
		end
	end
	local function follow(character: Model)
		character:GetAttributeChangedSignal("WeaponId"):Connect(redraw)
		redraw()
	end
	player.CharacterAdded:Connect(follow)
	if player.Character then
		follow(player.Character)
	end
	player:GetAttributeChangedSignal("ArsenalWeapon"):Connect(redraw)
end

return ArsenalPage
