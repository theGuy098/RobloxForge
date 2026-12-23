--!strict
-- Page Inventaire : poupée d'équipement + sac à dos (InventoryDoll), consommables, stockage, livres.
-- Le stockage (matériaux, armes forgées) compte pour le prix des trajets. Le serveur décide de tout ;
-- la page n'envoie que des intentions.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ClassData = require(Shared.data.ClassData)
local Strings = require(Shared.data.Strings)
local RemoteClient = require(script.Parent.Parent.Parent.controllers.RemoteClient)
local State = require(script.Parent.Parent.Parent.controllers.State)
local InventoryDoll = require(script.Parent.Parent.InventoryDoll)
local ItemDetail = require(script.Parent.Parent.ItemDetail)
local ItemIcon = require(script.Parent.Parent.ItemIcon)
local ItemStats = require(Shared.logic.ItemStats)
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

local rarityById: { [string]: string } = {}
for _, def in ClassData.classes do
	rarityById[def.id] = def.rarity
end

local message = ""
local pickedMaterial: string? = nil
local pickedConsumable: string? = nil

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

local function use(id: string)
	local ok, result = RemoteClient.invoke("UseConsumable", id)
	if ok and result ~= nil and result.ok == false then
		message = Strings.get("hud_error_" .. tostring(result.reason))
	else
		message = ""
	end
	PageManager.refresh()
end

-- Grille d'icônes : une pile par tranche de 1000 exemplaires.
local function stackGrid(
	parent: Instance,
	entries: { any },
	kind: string,
	picked: string?,
	onPick: (string) -> ()
)
	local grid = Theme.frame(parent, nil, UDim2.new(1, 0, 0, 0))
	grid.BackgroundTransparency = 1
	grid.AutomaticSize = Enum.AutomaticSize.Y
	grid.LayoutOrder = 5
	local layout = Instance.new("UIGridLayout")
	layout.CellSize = UDim2.fromOffset(68, 68)
	layout.CellPadding = UDim2.fromOffset(6, 6)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = grid
	for index, entry in entries do
		for _, size in ItemStats.splitStacks(entry.count, ItemStats.OTHER_STACK) do
			local cell = Instance.new("TextButton")
			cell.Text = ""
			cell.BackgroundTransparency = 1
			cell.LayoutOrder = index
			cell.Parent = grid
			ItemIcon.create(cell, { kind = kind, id = entry.id, count = size }, 68)
			if picked == entry.id then
				Theme.stroke(cell, Color3.new(1, 1, 1), 3)
			end
			cell.Activated:Connect(function()
				onPick(entry.id)
			end)
		end
	end
end

local function consumablesZone(parent: Instance, order: number)
	local box = zone(parent, Strings.get("ui_inv_consommables"), order)
	local list = {}
	for _, item in if State.crafting then State.crafting.consumables else {} do
		if (item.count or 0) > 0 then
			table.insert(list, item)
		end
	end
	if #list == 0 then
		note(box, Strings.get("ui_inv_aucun_consommable"))
		return
	end
	stackGrid(box, list, "consumable", pickedConsumable, function(id: string)
		pickedConsumable = if pickedConsumable == id then nil else id
		PageManager.refresh()
	end)
	if pickedConsumable then
		local id = pickedConsumable
		local detail = ItemDetail.build(box, {
			kind = "consumable",
			id = id,
			actions = {
				{
					caption = Strings.get("ui_inv_utiliser"),
					color = GREEN,
					onClick = function()
						use(id)
					end,
				},
			},
		})
		detail.LayoutOrder = 6
	end
end

local function storageZone(parent: Instance, order: number)
	local box = zone(parent, Strings.get("ui_inv_materiaux"), order)
	note(box, Strings.get("ui_inv_stockage_indice"), 13, MUTED).LayoutOrder = 1
	local materials = if State.crafting then State.crafting.materials else {}
	if #materials == 0 then
		note(box, Strings.get("ui_inv_aucun_materiau")).LayoutOrder = 3
		return
	end
	stackGrid(box, materials, "material", pickedMaterial, function(id: string)
		pickedMaterial = if pickedMaterial == id then nil else id
		PageManager.refresh()
	end)
	if pickedMaterial then
		local count = 0
		for _, material in materials do
			if material.id == pickedMaterial then
				count = material.count
			end
		end
		local detail = ItemDetail.build(box, {
			kind = "material",
			id = pickedMaterial,
			count = count,
		})
		detail.LayoutOrder = 6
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
		PageManager.stateCard(
			content,
			"loading",
			Strings.get("ui_etat_chargement"),
			Strings.get("ui_etat_chargement_indice")
		)
		return
	end
	local head = Theme.title(
		content,
		Strings.get("ui_inv_titre_ecus", Strings.get("hud_ecus_short", player.ecus))
	)
	head.TextSize = 24
	head.LayoutOrder = 0
	if message ~= "" then
		note(content, message, 15, RED).LayoutOrder = 1
	end
	InventoryDoll.build(content, 2)
	consumablesZone(content, 3)
	storageZone(content, 4)
	booksZone(content, 5)
end

return InventoryPage
