--!strict
-- Page Inventaire, en quatre zones : équipement porté, consommables, stockage, livres de classe.
-- Le stockage (matériaux, armes forgées) compte pour le prix des trajets. Le serveur décide de tout ;
-- la page n'envoie que des intentions.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ClassData = require(Shared.data.ClassData)
local Strings = require(Shared.data.Strings)
local RemoteClient = require(script.Parent.Parent.Parent.controllers.RemoteClient)
local State = require(script.Parent.Parent.Parent.controllers.State)
local PageManager = require(script.Parent.Parent.PageManager)
local Theme = require(script.Parent.Parent.Theme)

local InventoryPage = {}

local PARCHMENT = Color3.fromRGB(233, 220, 190)
local PARCHMENT_DARK = Color3.fromRGB(218, 201, 166)
local INK = Color3.fromRGB(70, 48, 30)
local LEATHER = Color3.fromRGB(110, 72, 44)
local MUTED = Color3.fromRGB(128, 102, 78)
local GREEN = Color3.fromRGB(88, 128, 70)
local RED = Color3.fromRGB(160, 62, 48)

local SLOTS = { "Casque", "Plastron", "Jambes", "Principale", "Secondaire" }
local function weaponName(id: string): string
	local catalog = require(game:GetService("ReplicatedStorage").Shared.data.WeaponCatalog)
	local equipped = if State.forge then State.forge.items[id] else nil
	local defId = if equipped then equipped.defId else id
	for _, weapon in catalog.weapons do
		if weapon.id == defId then
			return weapon.name
		end
	end
	return defId
end
local CATEGORY_NAMES = {
	epees = "Épées",
	haches = "Haches",
	lances = "Lances",
	dagues = "Dagues",
	arcs = "Arcs",
	arbaletes = "Arbalètes",
	masses = "Masses",
	fleaux = "Fléaux",
	batons_feu = "Bâtons de feu",
	batons_givre = "Bâtons de givre",
	batons_lumiere = "Bâtons de lumière",
	batons_damnes = "Bâtons damnés",
}

local rarityById: { [string]: string } = {}
for _, def in ClassData.classes do
	rarityById[def.id] = def.rarity
end

local message = ""

local function note(parent: Instance, text: string, size: number?, color: Color3?): TextLabel
	local label = Theme.label(parent, text, size or 15, color or MUTED)
	label.Font = Theme.fonts.body
	return label
end

-- Carte de zone : parchemin plus foncé, bordure de cuir, titre en tête.
local function zone(parent: Instance, title: string, order: number): Frame
	local box = Theme.frame(parent, PARCHMENT_DARK, UDim2.new(1, 0, 0, 0))
	box.AutomaticSize = Enum.AutomaticSize.Y
	box.LayoutOrder = order
	Theme.corner(box, 10)
	Theme.stroke(box, LEATHER, 2)
	Theme.padding(box, 12)
	Theme.listLayout(box, 6)
	local head = Theme.title(box, title)
	head.TextSize = 20
	head.LayoutOrder = 0
	return box
end

-- Ligne : texte à gauche, bouton optionnel à droite.
local function row(
	parent: Instance,
	text: string,
	caption: string?,
	color: Color3?,
	action: (() -> ())?
)
	local line = Theme.frame(parent, PARCHMENT, UDim2.new(1, 0, 0, 46))
	Theme.corner(line, 8)
	Theme.stroke(line, LEATHER, 1)
	local label = Theme.label(line, text, 16, INK)
	label.Font = Theme.fonts.body
	label.Position = UDim2.fromOffset(10, 0)
	label.Size = UDim2.new(1, if caption then -130 else -20, 1, 0)
	label.AutomaticSize = Enum.AutomaticSize.None
	label.TextYAlignment = Enum.TextYAlignment.Center
	if caption ~= nil and action ~= nil then
		local button = Theme.button(line, caption, color or LEATHER, UDim2.fromOffset(112, 36))
		button.AnchorPoint = Vector2.new(1, 0.5)
		button.Position = UDim2.new(1, -6, 0.5, 0)
		button.Activated:Connect(action)
	end
	return line
end

-- Cinq emplacements d'équipement. Seule l'arme principale est lue (celle que tient le personnage).
local function equipmentZone(parent: Instance, order: number)
	local box = zone(parent, "Équipement porté", order)
	local strip = Theme.frame(box, nil, UDim2.new(1, 0, 0, 96))
	strip.BackgroundTransparency = 1
	strip.LayoutOrder = 1
	Theme.listLayout(strip, 6, true)
	local character = Players.LocalPlayer.Character
	local category = if character then character:GetAttribute("WeaponCategory") else nil
	-- L'arme réellement tenue fait foi (inventaire, arsenal ou arme de classe).
	local held = if character then character:GetAttribute("WeaponId") else nil
	for index, slotName in SLOTS do
		local cell = Theme.frame(strip, PARCHMENT, UDim2.new(1 / #SLOTS, -6, 1, 0))
		cell.LayoutOrder = index
		Theme.corner(cell, 8)
		Theme.stroke(cell, LEATHER, 1.5)
		local name = Theme.label(cell, slotName, 12, MUTED)
		name.TextXAlignment = Enum.TextXAlignment.Center
		name.Position = UDim2.fromOffset(0, 4)
		name.Size = UDim2.new(1, -6, 0, 16)
		name.AutomaticSize = Enum.AutomaticSize.None
		local filled = "vide"
		if index == 4 and typeof(held) == "string" then
			filled = weaponName(held)
		elseif index == 4 and State.forge and State.forge.equippedWeaponId then
			filled = weaponName(State.forge.equippedWeaponId)
		elseif index == 4 and typeof(category) == "string" then
			filled = CATEGORY_NAMES[category] or category
		elseif index <= 3 then
			filled = "à venir"
		end
		local value = Theme.label(cell, filled, 15, INK)
		value.TextXAlignment = Enum.TextXAlignment.Center
		value.TextYAlignment = Enum.TextYAlignment.Center
		value.Font = Theme.fonts.body
		value.Position = UDim2.fromOffset(3, 24)
		value.Size = UDim2.new(1, -6, 1, -28)
		value.AutomaticSize = Enum.AutomaticSize.None
	end
	note(
		box,
		"Armures pas encore disponibles. L'arme principale est celle que tu équipes dans « Stockage » ; sans choix, elle suit ta classe.",
		13,
		MUTED
	).LayoutOrder =
		2
end

local function use(id: string)
	local ok, result = RemoteClient.invoke("UseConsumable", id)
	if ok and result ~= nil and result.ok == false then
		message = Strings.get("hud_error_" .. tostring(result.reason))
	else
		message = ""
	end
	PageManager.refresh()
end

local function consumablesZone(parent: Instance, order: number)
	local box = zone(parent, "Consommables", order)
	local list = if State.crafting then State.crafting.consumables else {}
	local shown = 0
	for index, item in list do
		if (item.count or 0) > 0 then
			shown += 1
			local line = row(
				box,
				Strings.get("consumable_" .. item.id) .. "  ×" .. item.count,
				"Utiliser",
				GREEN,
				function()
					use(item.id)
				end
			)
			line.LayoutOrder = index
		end
	end
	if shown == 0 then
		note(box, "Aucun consommable. Le marchand et l'atelier en fabriquent.")
	end
end

local function equipWeapon(id: string)
	local ok, result = RemoteClient.invoke("EquipWeapon", id)
	if ok and result ~= nil and result.ok == false then
		message = Strings.get("equip_err_unknown_item")
	else
		message = ""
	end
	PageManager.refresh()
end
local function storageZone(parent: Instance, order: number)
	local box = zone(parent, "Stockage", order)
	note(box, "Le stockage compte pour le prix des trajets.", 13, MUTED).LayoutOrder = 1
	local materials = if State.crafting then State.crafting.materials else {}
	note(box, "Matériaux", 16, INK).LayoutOrder = 2
	if #materials == 0 then
		note(box, "Aucun matériau.").LayoutOrder = 3
	end
	for index, material in materials do
		row(box, Strings.get("material_" .. material.id) .. "  ×" .. material.count).LayoutOrder = 10
			+ index
	end
	local items = if State.forge then State.forge.items else {}
	local equippedId = if State.forge then State.forge.equippedWeaponId else nil
	note(box, "Armes forgées", 16, INK).LayoutOrder = 100
	-- Une arme de l'arsenal en main : l'inventaire doit pouvoir la remplacer.
	local fromArsenal = Players.LocalPlayer:GetAttribute("ArsenalWeapon") ~= nil
	if equippedId or fromArsenal then
		row(box, Strings.get("equip_none_button"), Strings.get("inv_remove"), LEATHER, function()
			equipWeapon("none")
		end).LayoutOrder =
			105
	end
	if #items == 0 then
		note(box, "Aucune arme forgée.").LayoutOrder = 101
	end
	for index, item in items do
		local text = weaponName(item.id)
			.. "  ·  "
			.. Strings.get("item_rarity_" .. item.rarity)
			.. "  ·  niveau "
			.. item.itemLevel
		if item.damaged then
			text ..= "  (endommagée)"
		end
		if item.id == equippedId and not fromArsenal then
			row(box, text .. "  ·  " .. Strings.get("inv_equipped_tag")).LayoutOrder = 110 + index
		else
			row(box, text, Strings.get("equip_button"), GREEN, function()
				equipWeapon(item.id)
			end).LayoutOrder = 110
				+ index
		end
	end
end

local function booksZone(parent: Instance, order: number)
	local box = zone(parent, Strings.get("inv_books"), order)
	local classes = State.classes
	if #classes.books == 0 then
		note(box, Strings.get("inv_empty"))
		return
	end
	for index, book in classes.books do
		local rarity = rarityById[book.classId] or "commune"
		local text = Strings.get("class_" .. book.classId)
			.. "  ·  "
			.. Strings.get("rarity_" .. rarity)
		if book.state == "equipped" then
			local line = row(box, text .. "  ·  " .. Strings.get("inv_equipped_tag"))
			line.LayoutOrder = index
		else
			local line = row(box, text, Strings.get("inv_equip"), Theme.colors.accent, function()
				local ok, result = RemoteClient.invoke("UseBook", book.id)
				if ok and result ~= nil and result.ok == false then
					message = Strings.get("hud_error_" .. tostring(result.reason))
				else
					message = ""
				end
				PageManager.refresh()
			end)
			line.LayoutOrder = index
		end
	end
end

function InventoryPage.build(content: ScrollingFrame)
	Theme.clear(content)
	-- Page en parchemin : le cadre prend la couleur, le contenu reste transparent.
	local window = content.Parent
	if window ~= nil and window:IsA("Frame") then
		window.BackgroundColor3 = PARCHMENT
	end
	content.BackgroundTransparency = 1
	if content:FindFirstChildOfClass("UIListLayout") == nil then
		Theme.listLayout(content, 10)
	end
	local classes = State.classes
	local player = State.player
	if classes == nil or player == nil then
		note(content, "Chargement…")
		return
	end
	local head =
		Theme.title(content, "Inventaire  ·  " .. Strings.get("hud_ecus_short", player.ecus))
	head.TextSize = 24
	head.LayoutOrder = 0
	if message ~= "" then
		note(content, message, 15, RED).LayoutOrder = 1
	end
	equipmentZone(content, 2)
	consumablesZone(content, 3)
	storageZone(content, 4)
	booksZone(content, 5)
end

return InventoryPage
