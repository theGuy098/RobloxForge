--!strict
-- Page Forge : forge libre (matériaux envoyés, sans recette), forgeron (armes communes les plus simples),
-- objets fabriqués. Le serveur décide de tout ; la page n'envoie que des intentions.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Strings = require(Shared.data.Strings)
local Noms = require(Shared.data.textes.Noms)
local ServerConfig = require(Shared.data.ServerConfig)
local ForgeGestesData = require(Shared.data.ForgeGestesData)
local ArmorData = require(Shared.data.ArmorData)
local WeaponCatalog = require(Shared.data.WeaponCatalog)
local RemoteClient = require(script.Parent.Parent.Parent.controllers.RemoteClient)
local State = require(script.Parent.Parent.Parent.controllers.State)
local ItemDetail = require(script.Parent.Parent.ItemDetail)
local ItemIcon = require(script.Parent.Parent.ItemIcon)
local ItemStats = require(Shared.logic.ItemStats)
local PageManager = require(script.Parent.Parent.PageManager)
local Theme = require(script.Parent.Parent.Theme)

local ForgePage = {}

-- Boutons et champs : hauteur par défaut de Theme.button (38) à la souris, 44 px (Theme.touchSize) au doigt.
local CONTROL_HEIGHT = if PageManager.touch then Theme.touchSize else 38

local ALL_CATEGORIES: { string } = table.clone(WeaponCatalog.categories)
for _, slot in ArmorData.slots do
	table.insert(ALL_CATEGORIES, "armure_" .. slot)
end

-- Libellé d'une catégorie d'arme ou d'un emplacement d'armure.
local function categoryLabel(category: string): string
	local key = (
		if string.sub(category, 1, 7) == "armure_" then "interfaces_forge_" else "category_"
	) .. category
	return if Strings.has(key) then Strings.get(key) else category
end

local message = ""
local messageIsError = false
local categoryIndex = 1
local materialsText = "fer_brut:3,lingot_fer:2"
local levelChoice: number? = nil -- niveau d'objet voulu (dizaine) ; nil = le plus haut permis
local selectedStack: string? = nil

local function setMessage(text: string, isError: boolean)
	message = text
	messageIsError = isError
end

local function weaponName(defId: string): string
	local piece = ArmorData.byId[defId]
	if piece then
		return Noms.dire(piece.name)
	end
	for _, weapon in WeaponCatalog.weapons do
		if weapon.id == defId then
			return Noms.dire(weapon.name)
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
	if result.reason == "in_trade" then
		return require(script.Parent.Parent.ForgeAtelier).texte("forge5_err_in_trade")
	end
	return Strings.get("forge_err_" .. tostring(result.reason))
end

function ForgePage.build(content: ScrollingFrame)
	local state = State.forge
	if state == nil then
		PageManager.stateCard(
			content,
			"loading",
			Strings.get("ui_etat_chargement"),
			Strings.get("ui_etat_chargement_indice")
		)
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

	-- Drapeau `forgeGestes` : les six armes d'enclume se font à la main ; l'ancienne forge garde le reste.
	local gestes = (ServerConfig.features :: any).forgeGestes == true
	if gestes then
		local ForgeAtelier = require(script.Parent.Parent.ForgeAtelier)
		local ouvrir = add(
			Theme.button(
				content,
				ForgeAtelier.texte("forge5_ouvrir"),
				Theme.colors.good,
				UDim2.new(1, 0, 0, Theme.touchSize)
			)
		) :: TextButton
		ouvrir.Name = "ForgerALaMain"
		ouvrir.Activated:Connect(function()
			local ForgeController = require(script.Parent.Parent.Parent.controllers.ForgeController)
			PageManager.close()
			task.spawn(ForgeController.ouvrir)
		end)
	end

	local categories: { string } = {}
	for _, id in ALL_CATEGORIES do
		if not (gestes and table.find(ForgeGestesData.armes, id)) then
			table.insert(categories, id)
		end
	end

	-- Forge libre : catégorie, matériaux envoyés, bouton. Aucune recette.
	do
		add(Theme.title(content, Strings.get("forge_free_title")))
		categoryIndex = (categoryIndex - 1) % #categories + 1
		local category = categories[categoryIndex]
		local categoryButton = add(
			Theme.button(
				content,
				Strings.get("forge_free_category", categoryLabel(category)),
				Theme.colors.panelAlt,
				UDim2.new(1, 0, 0, CONTROL_HEIGHT)
			)
		) :: TextButton
		categoryButton.TextWrapped = true
		categoryButton.Activated:Connect(function()
			categoryIndex = categoryIndex % #categories + 1
			PageManager.refresh()
		end)

		-- Niveau de l'objet forgé : de 10 à son niveau de forgeron, par dizaines.
		local levels: { number } = state.forgeLevels or { ItemStats.MIN_LEVEL }
		local chosen = ItemStats.clampForgeLevel(levelChoice, state.forgeLevel)
		local levelButton = add(
			Theme.button(
				content,
				Strings.get("interfaces_forge_niveau_choix", chosen, levels[1], levels[#levels]),
				Theme.colors.panelAlt,
				UDim2.new(1, 0, 0, CONTROL_HEIGHT)
			)
		) :: TextButton
		levelButton.TextWrapped = true
		levelButton.Activated:Connect(function()
			local index = table.find(levels, chosen) or #levels
			levelChoice = levels[index % #levels + 1]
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
		box.Size = UDim2.new(1, 0, 0, math.max(36, CONTROL_HEIGHT))
		box.TextXAlignment = Enum.TextXAlignment.Left
		box.LayoutOrder = order + 1
		order += 1
		box.Parent = content
		box.FocusLost:Connect(function()
			materialsText = box.Text
		end)

		local forgeButton = add(
			Theme.button(
				content,
				Strings.get("forge_free_button"),
				Theme.colors.accent,
				UDim2.new(1, 0, 0, CONTROL_HEIGHT)
			)
		) :: TextButton
		forgeButton.Activated:Connect(function()
			materialsText = box.Text
			local ok, result = RemoteClient.invoke("ForgeFree", category, materialsText, chosen)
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

		-- Matériaux disponibles : une icône par pile de 1000 ; toucher une icône l'ajoute à la forge.
		if #state.materials == 0 then
			add(Theme.label(content, Strings.get("forge_empty"), 15, Theme.colors.text))
		else
			local grid = add(Theme.frame(content, nil, UDim2.fromScale(1, 0))) :: Frame
			grid.BackgroundTransparency = 1
			grid.AutomaticSize = Enum.AutomaticSize.Y
			local layout = Instance.new("UIGridLayout")
			layout.CellSize = UDim2.fromOffset(64, 64)
			layout.CellPadding = UDim2.fromOffset(Theme.gap, Theme.gap)
			layout.SortOrder = Enum.SortOrder.LayoutOrder
			layout.Parent = grid
			for index, material in state.materials do
				for _, size in ItemStats.splitStacks(material.count, ItemStats.OTHER_STACK) do
					local cell = Instance.new("TextButton")
					cell.Text = ""
					cell.BackgroundTransparency = 1
					cell.LayoutOrder = index
					cell.Parent = grid
					ItemIcon.create(cell, { kind = "material", id = material.id, count = size }, 64)
					cell.Activated:Connect(function()
						local current = box.Text
						local pattern = material.id .. ":(%d+)"
						local have = string.match(current, pattern)
						if have then
							current = string.gsub(
								current,
								material.id .. ":%d+",
								material.id .. ":" .. (tonumber(have) :: number) + 1,
								1
							)
						else
							current = if current == ""
								then material.id .. ":1"
								else current .. "," .. material.id .. ":1"
						end
						materialsText = current
						box.Text = current
					end)
				end
			end
		end

		-- Forgeron : armes communes les plus simples, à l'achat.
		add(Theme.title(content, Strings.get("forge_shop_title")))
		for _, offer in state.shop or {} do
			local row = add(
				Theme.frame(
					content,
					Theme.colors.panelAlt,
					UDim2.new(1, 0, 0, if PageManager.touch then 52 else 44)
				)
			) :: Frame
			Theme.corner(row)
			local label = Theme.label(
				row,
				string.format("%s  (%s)", Noms.dire(offer.name), categoryLabel(offer.category)),
				15
			)
			local offerIcon = ItemIcon.create(row, { kind = "weapon", id = offer.id }, 38)
			offerIcon.Position = UDim2.fromOffset(4, 3)
			label.Position = UDim2.fromOffset(50, 0)
			label.Size = UDim2.new(0.6, -40, 1, 0)
			label.AutomaticSize = Enum.AutomaticSize.None
			label.TextYAlignment = Enum.TextYAlignment.Center
			local buy = Theme.button(
				row,
				Strings.get("forge_shop_buy", offer.price),
				Theme.colors.accent,
				UDim2.fromOffset(150, if PageManager.touch then Theme.touchSize else 32)
			)
			PageManager.growRow(row, label)
			buy.AnchorPoint = Vector2.new(1, 0.5)
			buy.Position = UDim2.new(1, -8, 0.5, 0)
			buy.Activated:Connect(function()
				local ok, result = RemoteClient.invoke("BuyWeapon", offer.id)
				local failure = reasonOf(ok, result)
				if failure then
					setMessage(failure, true)
				else
					setMessage(Strings.get("forge_shop_bought", Noms.dire(offer.name)), false)
				end
				PageManager.refresh()
			end)
		end
	end

	-- Objets fabriqués.
	add(Theme.title(content, Strings.get("forge_items")))
	if #state.items == 0 then
		add(Theme.label(content, Strings.get("forge_empty"), 15, Theme.colors.text))
	end
	local grid = add(Theme.frame(content, nil, UDim2.fromScale(1, 0))) :: Frame
	grid.BackgroundTransparency = 1
	grid.AutomaticSize = Enum.AutomaticSize.Y
	local itemLayout = Instance.new("UIGridLayout")
	itemLayout.CellSize = UDim2.fromOffset(72, 72)
	itemLayout.CellPadding = UDim2.fromOffset(Theme.gap, Theme.gap)
	itemLayout.SortOrder = Enum.SortOrder.LayoutOrder
	itemLayout.Parent = grid
	local picked: any = nil
	for index, stack in ItemStats.groupItems(state.items) do
		local cell = Instance.new("TextButton")
		cell.Text = ""
		cell.BackgroundTransparency = 1
		cell.LayoutOrder = index
		cell.Parent = grid
		ItemIcon.create(cell, {
			kind = if ArmorData.byId[stack.defId] then "armor" else "weapon",
			id = stack.defId,
			rarity = stack.rarity,
			itemLevel = stack.itemLevel,
			count = stack.count,
		}, 72)
		if selectedStack == stack.key then
			picked = stack
		end
		cell.Activated:Connect(function()
			selectedStack = if selectedStack == stack.key then nil else stack.key
			PageManager.refresh()
		end)
	end
	if picked then
		add(ItemDetail.build(content, {
			kind = if ArmorData.byId[picked.defId] then "armor" else "weapon",
			id = picked.defId,
			rarity = picked.rarity,
			itemLevel = picked.itemLevel,
			count = picked.count,
			playerLevel = state.playerLevel,
		}))
		-- Objets d'une même pile : même qualité (ItemStats.groupItems).
		for _, item in state.items do
			if item.id == picked.ids[1] and item.quality ~= nil then
				local texte = require(script.Parent.Parent.ForgeAtelier).texte
				local mot = texte("forge_qualite_" .. ItemStats.qualityWord(item.quality))
				local note = texte("forge_qualite", tostring(item.quality), mot)
				add(Theme.label(content, note, 15, Theme.colors.text))
			end
		end
	end
end

return ForgePage
