--!strict
-- Page Arsenal (créateur du jeu et Studio) : toutes les armes du catalogue par catégorie, avec l'aperçu 3D
-- du vrai modèle et le bouton « Équiper ». Le serveur vérifie le droit à chaque demande.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Strings = require(Shared.data.Strings)
local Noms = require(Shared.data.textes.Noms)
local SkinChoice = require(Shared.logic.SkinChoice)
local WeaponSkin = require(Shared.logic.WeaponSkin)
local WeaponCatalog = require(Shared.data.WeaponCatalog)
local RemoteClient = require(script.Parent.Parent.Parent.controllers.RemoteClient)
local PageManager = require(script.Parent.Parent.PageManager)
local RarityFrame = require(script.Parent.Parent.RarityFrame)
local Theme = require(script.Parent.Parent.Theme)
local WeaponPreview = require(script.Parent.Parent.WeaponPreview)

local ArsenalPage = {}

ArsenalPage.id = "arsenal"

local WIDE_WIDTH = 520
local ROW_HEIGHT = 50
local ROW_GAP = Theme.gap
local DETAIL_TEXT = 58
local HORIZONTAL_CHROME = 36 -- px : marges de page (28) et barre de défilement (8) ôtées de la largeur utile
local HEADER_GAP = 8 -- px entre l'en-tête de la page et le corps
local SKIN_HEIGHT = 44 -- px : rangée des trois skins (cible tactile)
local SKIN_GAP = Theme.gap
local SKIN_TEXT = 13
local SKIN_HINT_HEIGHT = 32 -- px : consigne affichée quand l'arme choisie n'est pas celle en main
local SKIN_ATTRIBUTE = "WeaponSkin" -- attribut du joueur écrit par le serveur (skin de l'arme tenue)
local HELD_MODEL = "HeldWeapon"
local MIN_BODY = 180 -- px : en dessous, l'aperçu 3D n'a plus de place (la page redéfile alors)

local selectedCategory: string? = nil
local selectedId: string? = nil
local message = ""
local listScroll = Vector2.zero
local categoryScroll = Vector2.zero

-- Skins refusés par le serveur (« locked »), par modèle d'arme : affichés verrouillés, sans prix ni achat.
local lockedSkins: { [string]: SkinChoice.Locked } = {}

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
	return Noms.dire(Strings.get("weapon_" .. id))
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

-- Clé du modèle de l'arme tenue (celle que lit WeaponSkin), nil sans arme en main.
local function heldKey(): string?
	local character = Players.LocalPlayer.Character
	local model = character and character:FindFirstChild(HELD_MODEL)
	local key = model and model:GetAttribute(WeaponSkin.KEY_ATTRIBUTE)
	return if type(key) == "string" then key else nil
end

-- Demande au serveur d'appliquer le skin `index` à l'arme tenue : il décide seul du droit.
local function selectSkin(key: string, index: number)
	local sent, result = RemoteClient.invoke("WeaponSkinSelect", index)
	local ok = sent and type(result) == "table" and result.ok == true
	local reason = if sent
			and type(result) == "table"
			and type(result.reason) == "string"
		then result.reason
		else nil
	local locked = lockedSkins[key] or {}
	lockedSkins[key] = locked
	SkinChoice.remember(locked, index, ok, reason)
	if ok then
		message = ""
	elseif reason ~= SkinChoice.REASON_LOCKED then
		message = Strings.get("arsenal_skin_failed")
	end
	PageManager.refresh()
end

-- Rangée des trois skins sous l'aperçu. Chaque bouton dit son état par un mot (Actif, Choisir, Verrouillé) et
-- non par la seule couleur ; un skin verrouillé reste lisible mais n'envoie rien.
local function skinRow(parent: Instance, key: string, position: UDim2)
	local row = Theme.frame(parent, Theme.colors.panel, UDim2.new(1, -4, 0, SKIN_HEIGHT))
	row.BackgroundTransparency = 1
	row.Position = position
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.Padding = UDim.new(0, SKIN_GAP)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = row
	local current = WeaponSkin.indexOf(Players.LocalPlayer:GetAttribute(SKIN_ATTRIBUTE))
	local locked = lockedSkins[key] or {}
	local width =
		UDim2.new(1 / SkinChoice.COUNT, -SKIN_GAP * (SkinChoice.COUNT - 1) / SkinChoice.COUNT, 1, 0)
	for index = 1, SkinChoice.COUNT do
		local state = SkinChoice.state(index, current, locked)
		local name = WeaponSkin.name(key, index) or Strings.get("arsenal_skin_number", index)
		local stateText = Strings.get(
			if state == "active"
				then "arsenal_skin_active"
				elseif state == "locked" then "arsenal_skin_locked"
				else "arsenal_skin_pick"
		)
		local button = Theme.button(
			row,
			name .. "\n" .. stateText,
			if state == "active"
				then Theme.colors.good
				elseif state == "locked" then Theme.colors.muted
				else Theme.colors.accent,
			width
		)
		button.LayoutOrder = index
		button.TextSize = SKIN_TEXT
		button.TextWrapped = true
		button.LineHeight = 1
		if state ~= "available" then
			PageManager.setInactive(button, true)
		end
		PageManager.addPressFeedback(button)
		button.Activated:Connect(function()
			if state == "available" then
				selectSkin(key, index)
			end
		end)
	end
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
	Theme.stroke(
		row,
		if chosen then RarityFrame.color(weapon.rarity) else Theme.colors.stroke,
		if chosen then 3 else 1
	)
	RarityFrame.band(row, weapon.rarity)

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
	local info =
		Theme.label(row, detail, 15, RarityFrame.textColor(weapon.rarity, row.BackgroundColor3))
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
	local equipped = weapon.id == held
	local key = if equipped then heldKey() else nil
	-- Place prise sous l'aperçu par le choix du skin (ou par sa consigne quand l'arme n'est pas en main).
	local skinSpace = if key ~= nil then SKIN_HEIGHT + SKIN_GAP else SKIN_HINT_HEIGHT
	local viewport = WeaponPreview.create(panel, weapon.id, weapon.category)
	viewport.Size = UDim2.new(1, 0, 1, -(DETAIL_TEXT + Theme.touchSize + 6 + skinSpace))

	local text = Theme.label(panel, weaponName(weapon.id) .. "\n" .. rarityLine(weapon), 17)
	text.TextColor3 = RarityFrame.textColor(weapon.rarity)
	text.TextXAlignment = Enum.TextXAlignment.Center
	text.Position = UDim2.new(0, 0, 1, -(DETAIL_TEXT + Theme.touchSize + 2 + skinSpace))
	text.Size = UDim2.new(1, 0, 0, DETAIL_TEXT)
	text.AutomaticSize = Enum.AutomaticSize.None

	if key ~= nil then
		skinRow(panel, key, UDim2.new(0, 2, 1, -(Theme.touchSize + 2 + SKIN_HEIGHT + SKIN_GAP)))
	else
		local hint =
			Theme.label(panel, Strings.get("arsenal_skin_hold"), SKIN_TEXT, Theme.colors.muted)
		hint.TextXAlignment = Enum.TextXAlignment.Center
		hint.TextWrapped = true
		hint.AutomaticSize = Enum.AutomaticSize.None
		hint.Size = UDim2.new(1, 0, 0, SKIN_HINT_HEIGHT)
		hint.Position = UDim2.new(0, 0, 1, -(Theme.touchSize + 2 + SKIN_HINT_HEIGHT))
	end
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
		PageManager.stateCard(content, "error", Strings.get("arsenal_denied"))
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

	-- Taille déduite de la fenêtre (et non de content.AbsoluteSize, encore nul à la première construction).
	local wide = PageManager.contentWidth() + HORIZONTAL_CHROME >= WIDE_WIDTH
	-- Trois colonnes : le corps remplit exactement la page, sans reste à faire défiler, et la page ne défile
	-- plus : seules les listes défilent (pas de défilement dans le défilement).
	local fitHeight = PageManager.contentHeight() - Theme.touchSize - HEADER_GAP
	local bodyHeight = math.max(MIN_BODY, fitHeight)
	if wide and fitHeight >= MIN_BODY then
		content.ScrollingEnabled = false
	end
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
	player:GetAttributeChangedSignal(SKIN_ATTRIBUTE):Connect(redraw)
end

return ArsenalPage
