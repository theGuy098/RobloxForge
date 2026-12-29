--!strict
-- Fiche d'objet (inventaire, boutiques, marché, forge) : icône, nom, rareté, niveau, conditions
-- d'équipement, stats, description et compétences. Maintenir appuyé sur une compétence ouvre par-dessus
-- une page de description à 80 % d'opacité ; un toucher la referme.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ArmorData = require(Shared.data.ArmorData)
local Bestiary = require(Shared.data.Bestiary)
local Categories = require(Shared.data.combat.Categories)
local ConsumableData = require(Shared.data.ConsumableData)
local ItemLore = require(Shared.data.ItemLore)
local ItemStats = require(Shared.logic.ItemStats)
local MaterialData = require(Shared.data.MaterialData)
local MaterialInfo = require(Shared.logic.MaterialInfo)
local Strings = require(Shared.data.Strings)
local Noms = require(Shared.data.textes.Noms)
local WeaponCatalog = require(Shared.data.WeaponCatalog)
local ItemIcon = require(script.Parent.ItemIcon)
local RarityFrame = require(script.Parent.RarityFrame)
local Texte = require(script.Parent.Texte)
local Theme = require(script.Parent.Theme)

local ItemDetail = {}

export type Action = { caption: string, color: Color3?, onClick: () -> () }
export type Spec = {
	kind: string, -- weapon | armor | material | consumable
	id: string,
	rarity: string?,
	itemLevel: number?,
	count: number?,
	damaged: boolean?,
	playerLevel: number?,
	actions: { Action }?,
}

local HOLD_SECONDS = 0.3
-- Hauteur des lignes de compétence et des boutons : 44 px (Theme.touchSize) au doigt, sinon l'ancienne.
local TOUCH = UserInputService.TouchEnabled
local ROW_HEIGHT = if TOUCH then Theme.touchSize else 40
local BUTTON_HEIGHT = if TOUCH then Theme.touchSize else 36

local weaponById: { [string]: any } = {}
for _, weapon in WeaponCatalog.weapons do
	weaponById[weapon.id] = weapon
end
local materialById = MaterialData.byId
local speciesName: { [string]: string } = {}
for _, zone in (Bestiary :: any).zones do
	for _, list in { zone.species, zone.bosses } do
		for _, species in list do
			speciesName[species.id] = species.name
		end
	end
end

-- Modules lourds (textes de 2 294 matériaux, près d'un millier de recettes) : chargés à la première fiche
-- de matériau, pas au démarrage du client.
local recipesByInput: { [string]: { any } }? = nil
local function recipesUsing(materialId: string): { any }
	if recipesByInput == nil then
		local index: { [string]: { any } } = {}
		for _, recipe in require(Shared.data.CraftRecipeData).recipes do
			for _, input in recipe.inputs do
				index[input.material] = index[input.material] or {}
				table.insert(index[input.material], recipe)
			end
		end
		recipesByInput = index
	end
	return (recipesByInput :: any)[materialId] or {}
end
local function loreOf(materialId: string): string?
	return (require(Shared.data.MaterialLore) :: any)[materialId]
end

local function consumableOf(id: string): any
	for _, consumable in ConsumableData.consumables do
		if consumable.id == id then
			return consumable
		end
	end
	return nil
end

local function line(parent: Instance, text: string, color: Color3?, size: number?): TextLabel
	local label = Theme.label(parent, text, size or 15, color or Theme.colors.text)
	label.Font = Theme.fonts.body
	return label
end

-- Page de description posée par-dessus la fiche : 80 % d'opacité, se ferme au toucher.
local function showOverlay(anchor: Instance, title: string, text: string)
	local host: Instance = anchor:FindFirstAncestorOfClass("ScreenGui") or anchor
	local old = host:FindFirstChild("ItemDetailOverlay")
	if old then
		old:Destroy()
	end
	local overlay = Instance.new("TextButton")
	overlay.Name = "ItemDetailOverlay"
	overlay.Text = ""
	overlay.AutoButtonColor = false
	overlay.AnchorPoint = Vector2.new(0.5, 0.5)
	overlay.Position = UDim2.fromScale(0.5, 0.5)
	overlay.Size = UDim2.fromScale(0.8, 0)
	overlay.AutomaticSize = Enum.AutomaticSize.Y
	overlay.BackgroundColor3 = Theme.night.panel
	overlay.BackgroundTransparency = 0.2 -- 80 % d'opacité
	overlay.BorderSizePixel = 0
	overlay.ZIndex = 200
	overlay.Parent = host
	Theme.corner(overlay, 12)
	Theme.stroke(overlay, Theme.night.trim, 2)
	Theme.padding(overlay, 14)
	local layout = Theme.listLayout(overlay, 8)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Left
	local head = Theme.label(overlay, title, 22, Theme.night.text)
	head.Font = Theme.fonts.title
	head.ZIndex = 201
	-- Le texte défile s'il dépasse la hauteur de l'écran (petit téléphone en paysage : 375 px).
	local hostHeight = if host:IsA("GuiBase2d") then (host :: GuiBase2d).AbsoluteSize.Y else 0
	if hostHeight < 100 then
		hostHeight = 339
	end
	local scroll = Instance.new("ScrollingFrame")
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.Size = UDim2.fromScale(1, 0)
	scroll.AutomaticSize = Enum.AutomaticSize.Y
	scroll.CanvasSize = UDim2.new()
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.ScrollingDirection = Enum.ScrollingDirection.Y
	scroll.ScrollBarThickness = 6
	scroll.ZIndex = 201
	scroll.LayoutOrder = 2
	scroll.Parent = overlay
	local limit = Instance.new("UISizeConstraint")
	-- Titre (~30) + invite (~20) + marges (28) + espaces (16) retirés de 90 % de l'écran.
	limit.MaxSize = Vector2.new(math.huge, math.max(80, hostHeight * 0.9 - 94))
	limit.Parent = scroll
	local body = Theme.label(scroll, text, 17, Theme.night.text)
	body.ZIndex = 202
	local hint = Theme.label(overlay, Texte.get("interfaces_fermer"), 14, Theme.night.muted)
	hint.ZIndex = 201
	hint.LayoutOrder = 3
	overlay.Activated:Connect(function()
		overlay:Destroy()
	end)
end

-- Ligne de compétence : un appui long (0,3 s) ouvre la description.
local function skillRow(parent: Instance, name: string, text: string)
	local button = Instance.new("TextButton")
	button.Size = UDim2.new(1, 0, 0, ROW_HEIGHT)
	button.BackgroundColor3 = Theme.colors.panel
	button.AutoButtonColor = false
	button.Text = Strings.get("interfaces_objet_lire", name)
	button.Font = Theme.fonts.body
	button.TextSize = 16
	button.TextColor3 = Theme.colors.text
	button.TextXAlignment = Enum.TextXAlignment.Left
	button.TextTruncate = Enum.TextTruncate.AtEnd
	button.Parent = parent
	Theme.corner(button, 6)
	Theme.stroke(button, Theme.colors.accent, 1)
	local holding = 0
	button.InputBegan:Connect(function(input: InputObject)
		if
			input.UserInputType ~= Enum.UserInputType.MouseButton1
			and input.UserInputType ~= Enum.UserInputType.Touch
		then
			return
		end
		holding += 1
		local mine = holding
		task.delay(HOLD_SECONDS, function()
			if holding == mine and button.Parent ~= nil then
				showOverlay(button, name, text)
			end
		end)
	end)
	button.InputEnded:Connect(function()
		holding += 1
	end)
end

-- Fiche d'un matériau : rareté propre, élément, stats, poids, valeur, provenance et usages.
local function materialSheet(root: Instance, material: any, order: number)
	local function add(text: string, color: Color3?, size: number?)
		line(root, text, color or Theme.colors.text, size or 14).LayoutOrder = order
		order += 1
	end
	if material.stats == nil then
		return
	end
	add(
		Strings.get(
			"interfaces_objet_rarete_element",
			Strings.get("item_rarity_" .. material.rarity),
			MaterialInfo.ELEMENTS[material.element or ""] or Strings.get("interfaces_objet_aucun")
		),
		nil,
		15
	)
	local stats = {}
	for _, entry in MaterialInfo.STATS do
		table.insert(stats, `{entry[2]} {material.stats[entry[1]]}`)
	end
	add(table.concat(stats, "  ·  "))
	add(Strings.get("interfaces_objet_poids_valeur", material.weight, material.value))
	local sources = {}
	for _, code in material.provenance do
		table.insert(
			sources,
			MaterialInfo.source(code, function(id)
				return speciesName[id] or id
			end)
		)
	end
	add(Strings.get("interfaces_objet_provenance", table.concat(sources, " ; ")))
	local usages = {}
	for _, usage in material.usages do
		table.insert(usages, MaterialInfo.USAGES[usage] or usage)
	end
	add(Strings.get("interfaces_objet_usages", table.concat(usages, ", ")))
	local outputs, seen = {}, {}
	for _, recipe in recipesUsing(material.id) do
		local kind = if recipe.output.kind == "material" then "material_" else "consumable_"
		local output = Strings.get(kind .. recipe.output.id)
		if not seen[output] and #outputs < 5 then
			seen[output] = true
			table.insert(outputs, `{output} ({Strings.get("station_" .. recipe.station)})`)
		end
	end
	if #outputs > 0 then
		add(
			Strings.get("interfaces_objet_fabrique", table.concat(outputs, ", ")),
			Theme.colors.muted
		)
	end
end

-- Construit la fiche dans `parent` et renvoie son cadre (hauteur automatique).
function ItemDetail.build(parent: Instance, spec: Spec): Frame
	local rarity = spec.rarity or "commun"
	local playerLevel = spec.playerLevel or 1
	local root = Theme.frame(parent, Theme.colors.panel, UDim2.fromScale(1, 0))
	root.Name = "ItemDetail"
	root.AutomaticSize = Enum.AutomaticSize.Y
	Theme.corner(root, 8)
	Theme.stroke(root, Theme.colors.accent, 1.5)
	Theme.padding(root, 10)
	Theme.listLayout(root, Theme.gap)

	-- En-tête : icône + nom.
	local head = Theme.frame(root, nil, UDim2.new(1, 0, 0, 92))
	head.BackgroundTransparency = 1
	head.LayoutOrder = 1
	local base, materialRarity = ItemStats.parseMaterialKey(spec.id)
	local iconRarity = if spec.kind == "material" then ItemIcon.materialRarity(spec.id) else rarity
	local icon = ItemIcon.create(head, {
		kind = spec.kind,
		id = spec.id,
		rarity = if spec.kind == "material" then materialRarity else iconRarity,
		itemLevel = spec.itemLevel,
		count = spec.count,
	}, 84)
	icon.Position = UDim2.fromOffset(4, 4)
	local name: string
	local weapon = weaponById[spec.id]
	local piece = ArmorData.byId[spec.id]
	if spec.kind == "material" then
		name = ItemIcon.materialName(spec.id)
	elseif spec.kind == "consumable" then
		name = Noms.dire(Strings.get("consumable_" .. spec.id))
	elseif piece then
		name = Noms.dire(piece.name)
	else
		name = if weapon then Noms.dire(weapon.name) else spec.id
	end
	if spec.damaged then
		name = Strings.get("interfaces_objet_abime", name)
	end
	local title = Theme.label(head, name, 20, Theme.colors.text)
	title.Font = Theme.fonts.title
	title.Position = UDim2.fromOffset(100, 6)
	title.Size = UDim2.new(1, -108, 0, 0)
	local rarityLabel = Theme.label(
		head,
		Strings.get("item_rarity_" .. iconRarity),
		17,
		RarityFrame.textColor(iconRarity)
	)
	rarityLabel.Font = Theme.fonts.title
	rarityLabel.Position = UDim2.fromOffset(100, 56)
	rarityLabel.Size = UDim2.new(1, -108, 0, 0)

	if spec.kind == "weapon" or spec.kind == "armor" then
		local itemLevel = spec.itemLevel or ItemStats.MIN_LEVEL
		local variant = if piece then piece.level elseif weapon then weapon.itemLevel else 1
		local usable = ItemStats.canEquip(playerLevel, itemLevel)
		line(root, Strings.get("interfaces_objet_niveau", itemLevel), Theme.colors.text, 16).LayoutOrder =
			2
		local req = line(
			root,
			if usable
				then Strings.get("interfaces_objet_equipable", ItemStats.minEquipLevel(itemLevel))
				else Strings.get(
					"interfaces_objet_requis",
					ItemStats.minEquipLevel(itemLevel),
					playerLevel
				),
			if usable then Theme.colors.good else Theme.colors.bad,
			15
		)
		req.LayoutOrder = 3
		local power = ItemStats.effectivePower(itemLevel, rarity, variant, playerLevel)
		local capped = itemLevel > playerLevel
		line(
			root,
			Strings.get("interfaces_objet_puissance", math.floor(power + 0.5))
				.. if capped then Strings.get("interfaces_objet_limitee", playerLevel) else "",
			Theme.colors.text,
			16
		).LayoutOrder =
			4
		line(
			root,
			Strings.get(
				"interfaces_objet_bonus_modele",
				math.floor((ItemStats.variantBonus(variant) - 1) * 100 + 0.5),
				tostring(ItemStats.rarityMultiplier[rarity] or 1)
			),
			Theme.colors.muted,
			14
		).LayoutOrder =
			5
		line(root, ItemLore.rules.variant .. " " .. ItemLore.rules.cap, Theme.colors.muted, 13).LayoutOrder =
			6
		local order = 7
		if weapon then
			local info = ItemLore.categories[weapon.category]
			if info then
				line(root, info.name .. " — " .. info.text, Theme.colors.text, 15).LayoutOrder =
					order
				order += 1
			end
			local category = Categories.byId[weapon.category]
			if category then
				local heading =
					line(root, Strings.get("interfaces_objet_competences"), Theme.colors.text, 16)
				heading.Font = Theme.fonts.title
				heading.LayoutOrder = order
				order += 1
				for _, skill in category.skills do
					local text = ItemLore.skills[weapon.category .. "." .. skill.id]
						or Strings.get("interfaces_objet_technique")
					local holder = Theme.frame(root, nil, UDim2.new(1, 0, 0, ROW_HEIGHT))
					holder.BackgroundTransparency = 1
					holder.LayoutOrder = order
					order += 1
					skillRow(holder, Noms.dire(skill.name), text)
				end
			end
		elseif piece then
			line(
				root,
				Strings.get(
					"interfaces_objet_armure_theme",
					Noms.dire(piece.name),
					piece.material,
					piece.theme
				),
				Theme.colors.text,
				15
			).LayoutOrder =
				order
			order += 1
			local heading =
				line(root, Strings.get("interfaces_objet_competence"), Theme.colors.text, 16)
			heading.Font = Theme.fonts.title
			heading.LayoutOrder = order
			order += 1
			local holder = Theme.frame(root, nil, UDim2.new(1, 0, 0, ROW_HEIGHT))
			holder.BackgroundTransparency = 1
			holder.LayoutOrder = order
			order += 1
			skillRow(holder, Noms.dire(piece.skillName), Noms.dire(piece.skillText))
		end
	elseif spec.kind == "material" then
		local material = materialById[base]
		local text = loreOf(base)
			or Strings.get(
				"interfaces_objet_materiau_niveau",
				if material then material.level else 1
			)
		line(root, text, Theme.colors.text, 15).LayoutOrder = 2
		if materialRarity ~= "commun" then
			line(
				root,
				Strings.get(
					"interfaces_objet_variante",
					Strings.get("item_rarity_" .. materialRarity):lower()
				),
				Theme.colors.muted,
				14
			).LayoutOrder =
				3
		end
		if material then
			materialSheet(root, material, 10)
		end
	else
		local consumable = consumableOf(spec.id)
		if consumable then
			line(
				root,
				Strings.get(
					"interfaces_objet_soin",
					math.floor(consumable.amount * 100 + 0.5),
					consumable.cooldown
				),
				Theme.colors.text,
				15
			).LayoutOrder =
				2
		end
	end

	if spec.actions and #spec.actions > 0 then
		local bar = Theme.frame(root, nil, UDim2.new(1, 0, 0, BUTTON_HEIGHT + 4))
		bar.BackgroundTransparency = 1
		bar.LayoutOrder = 50
		Theme.listLayout(bar, Theme.gap, true)
		for _, action in spec.actions do
			local button = Theme.button(
				bar,
				action.caption,
				action.color,
				UDim2.fromOffset(140, BUTTON_HEIGHT)
			)
			button.Activated:Connect(action.onClick)
		end
	end
	return root
end

return ItemDetail
