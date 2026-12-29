--!strict
-- Poupée d'équipement et sac à dos, à la façon des jeux de rôle en ligne : 3×3 emplacements autour du
-- personnage, grille de 4 colonnes en dessous. La page n'envoie que des intentions (équiper / retirer) ;
-- le serveur valide. Cape, sac, potion, nourriture et monture n'ont pas encore de données : emplacements
-- affichés vides.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ArmorBuilder = require(Shared.logic.ArmorBuilder)
local ArmorData = require(Shared.data.ArmorData)
local Strings = require(Shared.data.Strings)
local WeaponCatalog = require(Shared.data.WeaponCatalog)
local RemoteClient = require(script.Parent.Parent.controllers.RemoteClient)
local State = require(script.Parent.Parent.controllers.State)
local ItemDetail = require(script.Parent.ItemDetail)
local ItemIcon = require(script.Parent.ItemIcon)
local ItemStats = require(Shared.logic.ItemStats)
local Texte = require(script.Parent.Texte)
local Theme = require(script.Parent.Theme)

-- Hauteur des boutons : 36 px à la souris, 44 px (Theme.touchSize) au doigt.
local BUTTON_HEIGHT = if game:GetService("UserInputService").TouchEnabled
	then Theme.touchSize
	else 36

local InventoryDoll = {}

local CELL = 74
local GAP = Theme.gap
local COLUMNS = 4

local RARITY_VALUE = { commun = 1, rare = 3, epique = 8, legendaire = 20 }

-- Disposition de la poupée : (colonne, ligne) -> emplacement. nil = pas encore de données.
local DOLL: { { slot: string, label: string, col: number, row: number, live: boolean } } = {
	{ slot = "sac", label = "interfaces_inv_sac", col = 0, row = 0, live = false },
	{ slot = "casque", label = "interfaces_inv_casque", col = 1, row = 0, live = true },
	{ slot = "cape", label = "interfaces_inv_cape", col = 2, row = 0, live = false },
	{ slot = "arme", label = "interfaces_inv_arme", col = 0, row = 1, live = true },
	{ slot = "plastron", label = "interfaces_inv_plastron", col = 1, row = 1, live = true },
	{ slot = "main_gauche", label = "interfaces_inv_main_gauche", col = 2, row = 1, live = false },
	{ slot = "potion", label = "interfaces_inv_potion", col = 0, row = 2, live = false },
	{ slot = "bottes", label = "interfaces_inv_bottes", col = 1, row = 2, live = true },
	{ slot = "nourriture", label = "interfaces_inv_nourriture", col = 2, row = 2, live = false },
}

local selectedId: string? = nil
local statusText = ""

local weaponById: { [string]: any } = {}
for _, weapon in WeaponCatalog.weapons do
	weaponById[weapon.id] = weapon
end

local function invoke(name: string, arg: string?)
	local ok, result = RemoteClient.invoke(name, arg)
	if ok and result ~= nil and result.ok == false then
		local key = "equip_err_" .. tostring(result.reason)
		statusText = if pcall(Strings.get, key)
			then Strings.get(key)
			else Strings.get("equip_err_unknown_item")
	else
		statusText = ""
	end
	local PageManager = require(script.Parent.PageManager)
	PageManager.refresh()
end

-- Petite pastille d'objet : cadre à la couleur de rareté, repère de palier, lettre d'emplacement.
local function tile(
	parent: Instance,
	item: any?,
	label: string,
	selected: boolean,
	onClick: (() -> ())?
): TextButton
	local button = Instance.new("TextButton")
	button.Text = ""
	button.AutoButtonColor = false
	button.Size = UDim2.fromOffset(CELL, CELL)
	button.BackgroundColor3 = if item then Theme.colors.panel else Theme.colors.panelAlt
	button.BorderSizePixel = 0
	button.Parent = parent
	Theme.corner(button, 8)
	if item == nil or selected then
		Theme.stroke(
			button,
			if selected then Theme.colors.select else Theme.colors.muted,
			if selected then 3 else 2
		)
	end
	if item == nil then
		local name = Theme.label(button, label, 13, Theme.colors.muted)
		name.TextXAlignment = Enum.TextXAlignment.Center
		name.TextYAlignment = Enum.TextYAlignment.Center
		name.TextSize = 13 -- « Nourriture » tient dans la pastille de 74 px
		name.Size = UDim2.fromScale(1, 1)
		name.AutomaticSize = Enum.AutomaticSize.None
	else
		local icon = ItemIcon.create(button, {
			kind = if ArmorData.byId[item.defId] then "armor" else "weapon",
			id = item.defId,
			rarity = item.rarity,
			itemLevel = item.itemLevel,
			count = item.stackCount,
		}, CELL)
		icon.Active = false
		for _, child in icon:GetDescendants() do
			if child:IsA("GuiObject") then
				child.Active = false
			end
		end
	end
	if onClick then
		button.Activated:Connect(onClick)
	end
	return button
end

-- Aperçu du personnage vêtu des pièces portées (mannequin dans un ViewportFrame).
local function preview(parent: Instance, equipment: { [string]: string }, items: { [string]: any })
	local frame = Instance.new("ViewportFrame")
	frame.Size = UDim2.fromOffset(CELL * 2, CELL * 3 + GAP * 2)
	frame.BackgroundColor3 = Theme.colors.panelAlt
	frame.BorderSizePixel = 0
	frame.Ambient = Theme.showcase.ambient
	frame.LightColor = Theme.showcase.light
	frame.Parent = parent
	Theme.corner(frame, 8)
	Theme.stroke(frame, Theme.colors.accent, 2)
	local model = ArmorBuilder.mannequin()
	model.Parent = frame
	for _, slot in ArmorData.slots do
		local item = if equipment[slot] then items[equipment[slot]] else nil
		if item and ArmorData.byId[item.defId] then
			ArmorBuilder.attach(model, item.defId)
		end
	end
	local camera = Instance.new("Camera")
	camera.CFrame = CFrame.lookAt(Vector3.new(0, 2.6, -11), Vector3.new(0, 2.4, 0))
	camera.FieldOfView = 38
	frame.CurrentCamera = camera
	camera.Parent = frame
	return frame
end

-- Construit la zone dans `parent`. `forge` = State.forge.
function InventoryDoll.build(parent: Instance, order: number)
	local forge = State.forge
	if forge == nil then
		local wait = Theme.label(parent, Texte.get("interfaces_chargement"), 15, Theme.colors.muted)
		wait.LayoutOrder = order
		return
	end
	local items: { [string]: any } = {}
	local list: { any } = {}
	local value = 0
	for _, item in forge.items do
		items[item.id] = item
		table.insert(list, item)
		value += (RARITY_VALUE[item.rarity] or 1) * (item.itemLevel or 1) * 10
	end
	local equipment: { [string]: string } = forge.equipment or {}
	local equippedUids: { [string]: boolean } = {}
	for _, uid in equipment do
		equippedUids[uid] = true
	end
	if forge.equippedWeaponId then
		equippedUids[forge.equippedWeaponId] = true
	end

	local root = Theme.frame(parent, Theme.colors.panelAlt, UDim2.fromScale(1, 0))
	root.AutomaticSize = Enum.AutomaticSize.Y
	root.LayoutOrder = order
	Theme.corner(root, 12)
	Theme.stroke(root, Theme.colors.accent, 3)
	Theme.padding(root, 12)
	Theme.listLayout(root, 10)

	local title =
		Theme.title(root, Strings.get("interfaces_inv_titre", Players.LocalPlayer.DisplayName))
	title.TextSize = 22
	title.LayoutOrder = 0

	-- Rangée haute : poupée à gauche, infos à droite.
	local top = Theme.frame(root, nil, UDim2.new(1, 0, 0, CELL * 3 + GAP * 2 + 70))
	top.BackgroundTransparency = 1
	top.LayoutOrder = 1

	local doll = Theme.frame(top, nil, UDim2.fromOffset(CELL * 3 + GAP * 2, CELL * 3 + GAP * 2))
	doll.BackgroundTransparency = 1
	for _, def in DOLL do
		local item: any = nil
		local itemId: string? = nil
		if def.slot == "arme" then
			itemId = forge.equippedWeaponId
		elseif def.live then
			itemId = equipment[def.slot]
		end
		if itemId then
			item = items[itemId]
		end
		local cell = tile(
			doll,
			item,
			Strings.get(def.label),
			item ~= nil and itemId == selectedId,
			function()
				if item and itemId then
					selectedId = itemId
					local PageManager = require(script.Parent.PageManager)
					PageManager.refresh()
				end
			end
		)
		cell.Position = UDim2.fromOffset(def.col * (CELL + GAP), def.row * (CELL + GAP))
	end
	-- Monture : pas de données pour l'instant.
	local mount = tile(top, nil, "Monture", false, nil)
	mount.Position = UDim2.fromOffset(CELL + GAP, CELL * 3 + GAP * 3)
	mount.Size = UDim2.fromOffset(CELL, 56)

	local side = Theme.frame(top, nil, UDim2.new(1, -(CELL * 3 + GAP * 2 + 14), 1, 0))
	side.BackgroundTransparency = 1
	side.Position = UDim2.fromOffset(CELL * 3 + GAP * 2 + 14, 0)
	Theme.listLayout(side, 6)
	local ecus = State.player and State.player.ecus or 0
	local money = Theme.label(side, Strings.get("hud_ecus_short", ecus), 17, Theme.colors.text)
	money.Font = Theme.fonts.title
	money.LayoutOrder = 1
	local buttons = Theme.frame(side, nil, UDim2.new(1, 0, 0, BUTTON_HEIGHT))
	buttons.BackgroundTransparency = 1
	buttons.LayoutOrder = 2
	Theme.listLayout(buttons, GAP, true)
	for _, caption in { Texte.get("interfaces_sac_tenues"), Texte.get("interfaces_sac_garde_robe") } do
		local b = Theme.button(buttons, caption, Theme.colors.muted, UDim2.new(0.5, -GAP / 2, 1, 0))
		b.Active = false
		b.AutoButtonColor = false
	end
	local weight = math.clamp(#list / 200, 0, 1)
	local weightLabel = Theme.label(
		side,
		Texte.get("interfaces_sac_poids", math.floor(weight * 100)),
		14,
		Theme.colors.muted
	)
	weightLabel.LayoutOrder = 3
	local _bar, setBar = Theme.bar(side, Theme.colors.good, 12)
	setBar(weight)
	for _, child in side:GetChildren() do
		if child:IsA("Frame") and child ~= buttons and child.LayoutOrder == 0 then
			child.LayoutOrder = 4
		end
	end
	-- Aperçu du personnage sous les infos.
	local dollView = preview(side, equipment, items)
	dollView.LayoutOrder = 5
	dollView.Size = UDim2.new(1, 0, 0, 150)

	-- Détail de l'objet choisi : fiche complète (niveau, stats, description, compétences).
	local selected = if selectedId then items[selectedId] else nil
	local detailHost = Theme.frame(root, nil, UDim2.fromScale(1, 0))
	detailHost.BackgroundTransparency = 1
	detailHost.AutomaticSize = Enum.AutomaticSize.Y
	detailHost.LayoutOrder = 2
	Theme.listLayout(detailHost, 4)
	if selected == nil then
		selectedId = nil
		Theme.label(detailHost, Texte.get("interfaces_sac_aide"), 15, Theme.colors.muted)
	else
		local piece = ArmorData.byId[selected.defId]
		local worn = equippedUids[selected.id] == true
		ItemDetail.build(detailHost, {
			kind = if piece then "armor" else "weapon",
			id = selected.defId,
			rarity = selected.rarity,
			itemLevel = selected.itemLevel,
			damaged = selected.damaged,
			playerLevel = forge.playerLevel or 1,
			actions = {
				{
					caption = if worn
						then Texte.get("interfaces_sac_retirer")
						else Texte.get("interfaces_sac_equiper"),
					color = if worn then Theme.colors.accent else Theme.colors.good,
					onClick = function()
						if piece then
							if worn then
								invoke("UnequipArmor", piece.slot)
							else
								invoke("EquipArmor", selected.id)
							end
						else
							invoke("EquipWeapon", if worn then "none" else selected.id)
						end
					end,
				},
			},
		})
	end
	if statusText ~= "" then
		Theme.label(detailHost, statusText, 14, Theme.colors.bad)
	end

	-- Sac à dos : grille de 4 colonnes.
	local bagTitle = Theme.label(root, Texte.get("interfaces_sac_titre"), 16, Theme.colors.text)
	bagTitle.Font = Theme.fonts.title
	bagTitle.LayoutOrder = 3
	local grid = Theme.frame(root, nil, UDim2.fromScale(1, 0))
	grid.BackgroundTransparency = 1
	grid.AutomaticSize = Enum.AutomaticSize.Y
	grid.LayoutOrder = 4
	local layout = Instance.new("UIGridLayout")
	layout.CellSize = UDim2.fromOffset(CELL, CELL)
	layout.CellPadding = UDim2.fromOffset(GAP, GAP)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.FillDirectionMaxCells = COLUMNS
	layout.Parent = grid
	table.sort(list, function(a, b)
		local ra, rb = RARITY_VALUE[a.rarity] or 0, RARITY_VALUE[b.rarity] or 0
		if ra ~= rb then
			return ra > rb
		end
		return a.id < b.id
	end)
	local shown = 0
	local bagItems = {}
	for _, item in list do
		if not equippedUids[item.id] then
			table.insert(bagItems, item)
		end
	end
	-- Les équipements identiques s'empilent par 50.
	local stacks = ItemStats.groupItems(bagItems :: any)
	table.sort(stacks, function(a, b)
		local ra, rb = RARITY_VALUE[a.rarity] or 0, RARITY_VALUE[b.rarity] or 0
		if ra ~= rb then
			return ra > rb
		end
		if a.itemLevel ~= b.itemLevel then
			return a.itemLevel > b.itemLevel
		end
		return a.key < b.key
	end)
	for index, stack in stacks do
		shown += 1
		local first = items[stack.ids[1]]
		local view = table.clone(first)
		view.stackCount = stack.count
		local picked = false
		for _, id in stack.ids do
			if id == selectedId then
				picked = true
			end
		end
		local cell = tile(grid, view, "", picked, function()
			selectedId = stack.ids[1]
			local PageManager = require(script.Parent.PageManager)
			PageManager.refresh()
		end)
		cell.LayoutOrder = index
	end
	if shown == 0 then
		local empty = Theme.label(root, Texte.get("interfaces_sac_vide"), 14, Theme.colors.muted)
		empty.LayoutOrder = 5
	end
	local footer = Theme.label(
		root,
		Texte.get("interfaces_sac_valeur", tostring(value)),
		14,
		Theme.colors.muted
	)
	footer.LayoutOrder = 6

	-- Pièces d'essai (créateur / Studio) : le serveur refuse tout autre joueur.
	if Players.LocalPlayer:GetAttribute("ArsenalAccess") == true then
		local grant = Theme.button(
			root,
			Strings.get("interfaces_inv_essai"),
			Theme.colors.accent,
			UDim2.fromOffset(300, BUTTON_HEIGHT)
		)
		grant.LayoutOrder = 7
		grant.Activated:Connect(function()
			invoke("DebugGrantArmor", nil)
		end)
	end
end

return InventoryDoll
