--!strict
-- Page Forge : forge libre (matériaux envoyés, sans recette), forgeron (armes communes les plus simples),
-- objets fabriqués. Le serveur décide de tout ; la page n'envoie que des intentions.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Strings = require(Shared.data.Strings)
local ArmorData = require(Shared.data.ArmorData)
local WeaponCatalog = require(Shared.data.WeaponCatalog)
local RemoteClient = require(script.Parent.Parent.Parent.controllers.RemoteClient)
local State = require(script.Parent.Parent.Parent.controllers.State)
local PageManager = require(script.Parent.Parent.PageManager)
local Theme = require(script.Parent.Parent.Theme)

local ForgePage = {}

local CATEGORY_LABELS: { [string]: string } = {
	epees = "Épées",
	haches = "Haches",
	lances = "Lances",
	dagues = "Dagues",
	arcs = "Arcs",
	arbaletes = "Arbalètes",
	batons_feu = "Bâtons de feu",
	batons_givre = "Bâtons de givre",
	batons_lumiere = "Bâtons de lumière",
	batons_damnes = "Bâtons damnés",
	masses = "Masses",
	fleaux = "Fléaux",
}

local ALL_CATEGORIES: { string } = table.clone(WeaponCatalog.categories)
for _, slot in ArmorData.slots do
	table.insert(ALL_CATEGORIES, "armure_" .. slot)
end
CATEGORY_LABELS.armure_casque = "Armure : casque"
CATEGORY_LABELS.armure_plastron = "Armure : plastron"
CATEGORY_LABELS.armure_bottes = "Armure : bottes"

local message = ""
local messageIsError = false
local categoryIndex = 1
local materialsText = "fer_brut:3,lingot_fer:2"

local function setMessage(text: string, isError: boolean)
	message = text
	messageIsError = isError
end

local function weaponName(defId: string): string
	local piece = ArmorData.byId[defId]
	if piece then
		return piece.name
	end
	for _, weapon in WeaponCatalog.weapons do
		if weapon.id == defId then
			return weapon.name
		end
	end
	return defId
end

local function reasonOf(ok: boolean, result: any): string?
	if not ok or result == nil then
		return Strings.get("forge_err_generic")
	end
	if result.ok == true then
		return nil
	end
	return Strings.get("forge_err_" .. tostring(result.reason))
end

function ForgePage.build(content: ScrollingFrame)
	local state = State.forge
	if state == nil then
		return
	end
	local order = 0
	local function add(instance: GuiObject): GuiObject
		order += 1
		instance.LayoutOrder = order
		return instance
	end

	add(
		Theme.title(
			content,
			Strings.get("forge_level", state.forgeLevel, state.forgeXp, state.xpToNext)
		)
	)
	add(Theme.label(content, Strings.get("forge_ecus", state.ecus or 0), 15, Theme.colors.muted))
	if message ~= "" then
		add(
			Theme.label(
				content,
				message,
				15,
				if messageIsError then Theme.colors.warn else Theme.colors.accent
			)
		)
	end

	-- Forge libre : catégorie, matériaux envoyés, bouton. Aucune recette.
	add(Theme.title(content, Strings.get("forge_free_title")))
	local category = ALL_CATEGORIES[categoryIndex]
	local categoryButton = add(
		Theme.button(
			content,
			Strings.get("forge_free_category", CATEGORY_LABELS[category] or category),
			Theme.colors.panelAlt
		)
	) :: TextButton
	categoryButton.Activated:Connect(function()
		categoryIndex = categoryIndex % #ALL_CATEGORIES + 1
		PageManager.refresh()
	end)

	local box = Instance.new("TextBox")
	box.Name = "Materials"
	box.Text = materialsText
	box.PlaceholderText = Strings.get("forge_free_placeholder")
	box.ClearTextOnFocus = false
	box.TextSize = 16
	box.Font = Theme.fonts.body
	box.TextColor3 = Theme.colors.text
	box.BackgroundColor3 = Theme.colors.panel
	box.BorderSizePixel = 0
	box.Size = UDim2.new(1, 0, 0, 36)
	box.TextXAlignment = Enum.TextXAlignment.Left
	box.LayoutOrder = order + 1
	order += 1
	box.Parent = content
	box.FocusLost:Connect(function()
		materialsText = box.Text
	end)

	local forgeButton = add(
		Theme.button(content, Strings.get("forge_free_button"), Theme.colors.accent)
	) :: TextButton
	forgeButton.Activated:Connect(function()
		materialsText = box.Text
		local ok, result = RemoteClient.invoke("ForgeFree", category, materialsText)
		local failure = reasonOf(ok, result)
		if failure then
			setMessage(failure, true)
		elseif result.ok == true then
			setMessage(
				Strings.get(
					"forge_free_ok",
					weaponName(result.weaponId),
					Strings.get("item_rarity_" .. result.rarity)
				),
				false
			)
		else
			setMessage(Strings.get("forge_free_failed"), true)
		end
		PageManager.refresh()
	end)

	-- Matériaux disponibles.
	local lines = {}
	for _, material in state.materials do
		table.insert(lines, string.format("%s %d", material.id, material.count))
	end
	add(
		Theme.label(
			content,
			if #lines > 0 then table.concat(lines, "  -  ") else Strings.get("forge_empty"),
			14,
			Theme.colors.muted
		)
	)

	-- Forgeron : armes communes les plus simples, à l'achat.
	add(Theme.title(content, Strings.get("forge_shop_title")))
	for _, offer in state.shop or {} do
		local row =
			add(Theme.frame(content, Theme.colors.panelAlt, UDim2.new(1, 0, 0, 44))) :: Frame
		Theme.corner(row)
		local label = Theme.label(
			row,
			string.format("%s  (%s)", offer.name, CATEGORY_LABELS[offer.category] or offer.category),
			15
		)
		label.Position = UDim2.fromOffset(12, 0)
		label.Size = UDim2.new(0.6, 0, 1, 0)
		label.AutomaticSize = Enum.AutomaticSize.None
		label.TextYAlignment = Enum.TextYAlignment.Center
		local buy = Theme.button(
			row,
			Strings.get("forge_shop_buy", offer.price),
			Theme.colors.accent,
			UDim2.fromOffset(150, 32)
		)
		buy.AnchorPoint = Vector2.new(1, 0.5)
		buy.Position = UDim2.new(1, -8, 0.5, 0)
		buy.Activated:Connect(function()
			local ok, result = RemoteClient.invoke("BuyWeapon", offer.id)
			local failure = reasonOf(ok, result)
			if failure then
				setMessage(failure, true)
			else
				setMessage(Strings.get("forge_shop_bought", offer.name), false)
			end
			PageManager.refresh()
		end)
	end

	-- Objets fabriqués.
	add(Theme.title(content, Strings.get("forge_items")))
	if #state.items == 0 then
		add(Theme.label(content, Strings.get("forge_empty"), 14, Theme.colors.muted))
	end
	for _, item in state.items do
		add(
			Theme.label(
				content,
				Strings.get(
					"forge_item_line",
					weaponName(item.defId),
					item.itemLevel,
					Strings.get("item_rarity_" .. item.rarity),
					math.floor(item.power + 0.5),
					if item.damaged then Strings.get("forge_damaged_suffix") else ""
				),
				15,
				Theme.colors.rarityItem[item.rarity]
			)
		)
	end
end

return ForgePage
