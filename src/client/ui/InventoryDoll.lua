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
local Theme = require(script.Parent.Theme)

local InventoryDoll = {}

local PARCHMENT = Color3.fromRGB(233, 220, 190)
local PARCHMENT_DARK = Color3.fromRGB(218, 201, 166)
local INK = Color3.fromRGB(70, 48, 30)
local LEATHER = Color3.fromRGB(110, 72, 44)
local MUTED = Color3.fromRGB(128, 102, 78)
local GREEN = Color3.fromRGB(88, 128, 70)

local CELL = 74
local GAP = 6
local COLUMNS = 4

local RARITY_COLOR: { [string]: Color3 } = {
	commun = Color3.fromRGB(150, 140, 120),
	rare = Color3.fromRGB(70, 130, 220),
	epique = Color3.fromRGB(160, 80, 220),
	legendaire = Color3.fromRGB(240, 160, 40),
}
local RARITY_VALUE = { commun = 1, rare = 3, epique = 8, legendaire = 20 }

local MATERIAL_COLOR: { [string]: Color3 } = {
	tissu = Color3.fromRGB(190, 175, 140),
	cuir = Color3.fromRGB(130, 90, 58),
	plaque = Color3.fromRGB(150, 158, 172),
}
local SLOT_GLYPH = { casque = "Cq", plastron = "Pl", bottes = "Bt" }
local SLOT_LABEL = { casque = "Casque", plastron = "Plastron", bottes = "Bottes" }

-- Disposition de la poupée : (colonne, ligne) -> emplacement. nil = pas encore de données.
local DOLL: { { slot: string, label: string, col: number, row: number, live: boolean } } = {
	{ slot = "sac", label = "Sac", col = 0, row = 0, live = false },
	{ slot = "casque", label = "Casque", col = 1, row = 0, live = true },
	{ slot = "cape", label = "Cape", col = 2, row = 0, live = false },
	{ slot = "arme", label = "Arme", col = 0, row = 1, live = true },
	{ slot = "plastron", label = "Plastron", col = 1, row = 1, live = true },
	{ slot = "main_gauche", label = "Main gauche", col = 2, row = 1, live = false },
	{ slot = "potion", label = "Potion", col = 0, row = 2, live = false },
	{ slot = "bottes", label = "Bottes", col = 1, row = 2, live = true },
	{ slot = "nourriture", label = "Nourriture", col = 2, row = 2, live = false },
}

local selectedId: string? = nil
local statusText = ""

local weaponById: { [string]: any } = {}
for _, weapon in WeaponCatalog.weapons do
	weaponById[weapon.id] = weapon
end

local function itemName(defId: string): string
	local piece = ArmorData.byId[defId]
	if piece then
		return piece.name
	end
	local weapon = weaponById[defId]
	return if weapon then weapon.name else defId
end

local function tier(item: any): number
	return math.clamp(math.floor((item.itemLevel or 1) / 10) + 1, 1, 8)
end

local function invoke(name: string, arg: string?)
	local ok, result = RemoteClient.invoke(name, arg)
	if ok and result ~= nil and result.ok == false then
		statusText = Strings.get("equip_err_unknown_item")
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
	button.BackgroundColor3 = if item then PARCHMENT else PARCHMENT_DARK
	button.BorderSizePixel = 0
	button.Parent = parent
	Theme.corner(button, 8)
	local color = if item then RARITY_COLOR[item.rarity] or LEATHER else MUTED
	Theme.stroke(
		button,
		if selected then Color3.fromRGB(255, 220, 90) else color,
		if selected then 4 else 2
	)
	if item == nil then
		local name = Theme.label(button, label, 13, MUTED)
		name.TextXAlignment = Enum.TextXAlignment.Center
		name.TextYAlignment = Enum.TextYAlignment.Center
		name.Size = UDim2.fromScale(1, 1)
		name.AutomaticSize = Enum.AutomaticSize.None
	else
		local piece = ArmorData.byId[item.defId]
		local glyphBack = Theme.frame(
			button,
			if piece then MATERIAL_COLOR[piece.material] else Color3.fromRGB(190, 200, 215),
			UDim2.fromOffset(CELL - 22, CELL - 22)
		)
		glyphBack.AnchorPoint = Vector2.new(0.5, 0.5)
		glyphBack.Position = UDim2.fromScale(0.5, 0.5)
		Theme.corner(glyphBack, 8)
		local glyph =
			Theme.label(glyphBack, if piece then SLOT_GLYPH[piece.slot] else "Ar", 22, INK)
		glyph.Font = Theme.fonts.title
		glyph.TextXAlignment = Enum.TextXAlignment.Center
		glyph.TextYAlignment = Enum.TextYAlignment.Center
		glyph.Size = UDim2.fromScale(1, 1)
		glyph.AutomaticSize = Enum.AutomaticSize.None
		local badge = Theme.label(button, "T" .. tier(item), 13, Color3.new(1, 1, 1))
		badge.Font = Theme.fonts.title
		badge.Position = UDim2.fromOffset(5, 2)
		badge.Size = UDim2.fromOffset(24, 14)
		badge.AutomaticSize = Enum.AutomaticSize.None
		badge.TextStrokeTransparency = 0.3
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
	frame.BackgroundColor3 = PARCHMENT_DARK
	frame.BorderSizePixel = 0
	frame.Ambient = Color3.fromRGB(170, 165, 160)
	frame.LightColor = Color3.new(1, 1, 1)
	frame.Parent = parent
	Theme.corner(frame, 8)
	Theme.stroke(frame, LEATHER, 2)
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
		local wait = Theme.label(parent, "Chargement…", 15, MUTED)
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

	local root = Theme.frame(parent, PARCHMENT_DARK, UDim2.new(1, 0, 0, 0))
	root.AutomaticSize = Enum.AutomaticSize.Y
	root.LayoutOrder = order
	Theme.corner(root, 12)
	Theme.stroke(root, LEATHER, 3)
	Theme.padding(root, 12)
	Theme.listLayout(root, 10)

	local title = Theme.title(root, "Inventaire de " .. Players.LocalPlayer.DisplayName)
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
		local cell = tile(doll, item, def.label, item ~= nil and itemId == selectedId, function()
			if item and itemId then
				selectedId = itemId
				local PageManager = require(script.Parent.PageManager)
				PageManager.refresh()
			end
		end)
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
	local money = Theme.label(side, Strings.get("hud_ecus_short", ecus), 17, INK)
	money.Font = Theme.fonts.title
	money.LayoutOrder = 1
	local buttons = Theme.frame(side, nil, UDim2.new(1, 0, 0, 36))
	buttons.BackgroundTransparency = 1
	buttons.LayoutOrder = 2
	Theme.listLayout(buttons, 6, true)
	for _, caption in { "Tenues", "Garde-robe" } do
		local b = Theme.button(buttons, caption, MUTED, UDim2.new(0.5, -3, 1, 0))
		b.Active = false
		b.AutoButtonColor = false
	end
	local weight = math.clamp(#list / 200, 0, 1)
	local weightLabel = Theme.label(side, "Poids  " .. math.floor(weight * 100) .. " %", 14, MUTED)
	weightLabel.LayoutOrder = 3
	local _bar, setBar = Theme.bar(side, GREEN, 12)
	setBar(weight)
	for _, child in side:GetChildren() do
		if child:IsA("Frame") and child ~= buttons and child.LayoutOrder == 0 then
			child.LayoutOrder = 4
		end
	end
	-- Aperçu du personnage sous les infos.
	local view = preview(side, equipment, items)
	view.LayoutOrder = 5
	view.Size = UDim2.new(1, 0, 0, 150)

	-- Détail de l'objet choisi.
	local detail = Theme.frame(root, PARCHMENT, UDim2.new(1, 0, 0, 0))
	detail.AutomaticSize = Enum.AutomaticSize.Y
	detail.LayoutOrder = 2
	Theme.corner(detail, 8)
	Theme.stroke(detail, LEATHER, 1.5)
	Theme.padding(detail, 10)
	Theme.listLayout(detail, 4)
	local selected = if selectedId then items[selectedId] else nil
	if selected == nil then
		selectedId = nil
		Theme.label(
			detail,
			"Choisis un objet : clique dessus pour voir sa capacité et l'équiper.",
			15,
			MUTED
		)
	else
		local piece = ArmorData.byId[selected.defId]
		local name = Theme.label(
			detail,
			itemName(selected.defId) .. "  ·  " .. Strings.get("item_rarity_" .. selected.rarity),
			17,
			INK
		)
		name.Font = Theme.fonts.title
		if piece then
			Theme.label(
				detail,
				"Capacité : " .. piece.skillName .. " — " .. piece.skillText,
				15,
				INK
			)
			Theme.label(
				detail,
				SLOT_LABEL[piece.slot]
					.. " en "
					.. piece.material
					.. " (thème "
					.. piece.theme
					.. ")",
				13,
				MUTED
			)
		end
		local worn = equippedUids[selected.id] == true
		local caption = if worn then "Retirer" else "Équiper"
		local act = Theme.button(
			detail,
			caption,
			if worn then LEATHER else GREEN,
			UDim2.fromOffset(140, 36)
		)
		act.Activated:Connect(function()
			if piece then
				if worn then
					invoke("UnequipArmor", piece.slot)
				else
					invoke("EquipArmor", selected.id)
				end
			else
				invoke("EquipWeapon", if worn then "none" else selected.id)
			end
		end)
	end
	if statusText ~= "" then
		Theme.label(detail, statusText, 14, Color3.fromRGB(160, 62, 48))
	end

	-- Sac à dos : grille de 4 colonnes.
	local bagTitle = Theme.label(root, "Sac à dos", 16, INK)
	bagTitle.Font = Theme.fonts.title
	bagTitle.LayoutOrder = 3
	local grid = Theme.frame(root, nil, UDim2.new(1, 0, 0, 0))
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
	for index, item in list do
		if not equippedUids[item.id] then
			shown += 1
			local cell = tile(grid, item, "", item.id == selectedId, function()
				selectedId = item.id
				local PageManager = require(script.Parent.PageManager)
				PageManager.refresh()
			end)
			cell.LayoutOrder = index
		end
	end
	if shown == 0 then
		local empty = Theme.label(root, "Sac vide.", 14, MUTED)
		empty.LayoutOrder = 5
	end
	local footer = Theme.label(root, "Valeur estimée au marché : " .. value, 14, MUTED)
	footer.LayoutOrder = 6

	-- Pièces d'essai (créateur / Studio) : le serveur refuse tout autre joueur.
	if Players.LocalPlayer:GetAttribute("ArsenalAccess") == true then
		local grant = Theme.button(
			root,
			"Se donner les 108 pièces d'essai",
			LEATHER,
			UDim2.fromOffset(300, 34)
		)
		grant.LayoutOrder = 7
		grant.Activated:Connect(function()
			invoke("DebugGrantArmor", nil)
		end)
	end
end

return InventoryDoll
