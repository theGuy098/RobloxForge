--!strict
-- Interface permanente : statistiques en bas à gauche (sans fond), menu latéral à droite qui glisse
-- depuis le bord (ouvert par une petite flèche), bouton d'attaque sur mobile.
-- Raccourcis : I inventaire, C personnage, K classes, B arsenal (créateur du jeu), T test (Studio).
-- L quêtes et U succès : seulement si leur drapeau est actif dans ServerConfig.features.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local ProximityPromptService = game:GetService("ProximityPromptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MarketStrings = require(Shared.data.MarketStrings)
local Strings = require(Shared.data.Strings)
local MenuEntries = require(Shared.logic.MenuEntries)
local State = require(script.Parent.Parent.controllers.State)
local CharacterPage = require(script.Parent.pages.CharacterPage)
local ClassesPage = require(script.Parent.pages.ClassesPage)
local DestinyPage = require(script.Parent.pages.DestinyPage)
local ForgePage = require(script.Parent.pages.ForgePage)
local WorkshopPage = require(script.Parent.pages.WorkshopPage)
local ShopPage = require(script.Parent.pages.ShopPage)
local InventoryPage = require(script.Parent.pages.InventoryPage)
local ArsenalPage = require(script.Parent.pages.ArsenalPage)
local MarketPage = require(script.Parent.pages.MarketPage)
local TestPage = require(script.Parent.pages.TestPage)
local PageManager = require(script.Parent.PageManager)
local HudLayout = require(Shared.logic.HudLayout)
local TouchMode = require(script.Parent.TouchMode)

-- Ordre d'affichage de l'écran du HUD : relevé (au-dessus de la minimap, des boutons et du guidage)
-- tant qu'une page est ouverte.
local HUD_DISPLAY_ORDER = 0
local PAGE_DISPLAY_ORDER = 30
local Theme = require(script.Parent.Theme)

local Hud = {}

local CREAM = Color3.fromRGB(245, 240, 225)
local SHADOW = Color3.fromRGB(20, 14, 10)
local GOLD = Color3.fromRGB(255, 214, 120)
local LEATHER = Color3.fromRGB(110, 72, 44)

-- hidden : pas dans le menu latéral (ouvert depuis le bâtiment correspondant, quand il existera).
local MENU = {
	{
		id = "inventory",
		key = "menu_inventory",
		shortcut = Enum.KeyCode.I,
		build = InventoryPage.build,
	},
	{
		id = "character",
		key = "menu_stats",
		shortcut = Enum.KeyCode.C,
		build = CharacterPage.build,
	},
	{ id = "classes", key = "menu_classes", shortcut = Enum.KeyCode.K, build = ClassesPage.build },
	{ id = "destiny", key = "menu_destiny", shortcut = Enum.KeyCode.N, build = DestinyPage.build },
	{
		id = "forge",
		key = "menu_forge",
		shortcut = Enum.KeyCode.F,
		build = ForgePage.build,
		hidden = true,
	},
	{
		id = "workshop",
		key = "menu_workshop",
		shortcut = Enum.KeyCode.J,
		build = WorkshopPage.build,
		hidden = true,
	},
	{
		id = "shop",
		key = "menu_shop",
		shortcut = (Enum.KeyCode :: any).Unknown,
		build = ShopPage.build,
		hidden = true,
	},
	{
		id = "market",
		key = MarketStrings.get("menu"),
		shortcut = Enum.KeyCode.M,
		build = MarketPage.build,
		hidden = true,
	},
	-- attribute : bouton visible seulement si le serveur a posé cet attribut sur le joueur.
	{
		id = ArsenalPage.id,
		key = "menu_arsenal",
		shortcut = Enum.KeyCode.B,
		build = ArsenalPage.build,
		attribute = "ArsenalAccess",
	},
	{
		id = "test",
		key = "menu_test",
		shortcut = Enum.KeyCode.T,
		build = TestPage.build,
		studioOnly = true,
	},
}

-- Pages optionnelles (drapeau dans ServerConfig.features). Le require reste dans une fonction : sans drapeau,
-- le module n'est jamais chargé et le HUD se comporte exactement comme avant.
local OPTIONAL_PAGES: { [string]: () -> any } = {
	quests = function()
		return require(script.Parent.pages.QuestJournalPage)
	end,
	achievements = function()
		return require(script.Parent.pages.AchievementsPage)
	end,
	characterSheet = function()
		return require(script.Parent.pages.CharacterSheetPage)
	end,
}

-- Chargement protégé : une erreur retire seulement ce panneau, le reste du HUD démarre normalement.
local function requireOptional(name: string, load: () -> any): any?
	local ok, result = pcall(load)
	if ok then
		return result
	end
	warn("[RobloxForge] " .. name .. " : " .. tostring(result))
	return nil
end

-- Démarrage protégé d'un panneau : un échec n'empêche ni les autres panneaux ni le HUD.
local function startPanel(name: string, panel: any)
	local ok, err = pcall(panel.start)
	if not ok then
		warn("[RobloxForge] " .. name .. ".start : " .. tostring(err))
	end
end

local function statLine(parent: Instance, order: number, size: number, color: Color3): TextLabel
	local label = Theme.label(parent, "", size, color)
	label.LayoutOrder = order
	label.TextStrokeTransparency = 0.25
	label.TextStrokeColor3 = SHADOW
	label.AutomaticSize = Enum.AutomaticSize.XY
	label.Size = UDim2.fromOffset(0, 0)
	return label
end

function Hud.start()
	local gui = Instance.new("ScreenGui")
	gui.DisplayOrder = HUD_DISPLAY_ORDER
	gui.Name = "Hud"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	-- Statistiques : bas à gauche, sans fond.
	local stats = Instance.new("Frame")
	stats.BackgroundTransparency = 1
	stats.AnchorPoint = Vector2.new(0, 1)
	stats.Position = UDim2.new(0, 18, 1, -18)
	stats.Size = UDim2.fromOffset(280, 0)
	stats.AutomaticSize = Enum.AutomaticSize.Y
	stats.Parent = gui
	-- Remplacé par la barre d'état en bas au milieu (StatusBar) ; gardé caché pour ses mises à jour.
	stats.Visible = false
	Theme.listLayout(stats, 2)
	local levelLabel = statLine(stats, 1, 24, CREAM)
	local classLabel = statLine(stats, 2, 15, Color3.fromRGB(225, 215, 190))
	local xpBack = Instance.new("Frame")
	xpBack.BackgroundColor3 = SHADOW
	xpBack.BackgroundTransparency = 0.5
	xpBack.BorderSizePixel = 0
	xpBack.Size = UDim2.new(1, 0, 0, 6)
	xpBack.LayoutOrder = 3
	xpBack.Parent = stats
	Theme.corner(xpBack, 3)
	local xpFill = Instance.new("Frame")
	xpFill.BackgroundColor3 = GOLD
	xpFill.BorderSizePixel = 0
	xpFill.Size = UDim2.fromScale(0, 1)
	xpFill.Parent = xpBack
	Theme.corner(xpFill, 3)
	local xpLabel = statLine(stats, 4, 13, Color3.fromRGB(225, 215, 190))
	local ecusLabel = statLine(stats, 5, 17, GOLD)
	local badge = statLine(stats, 6, 14, Color3.fromRGB(170, 235, 170))

	local function renderStats()
		local player = State.player
		if player == nil then
			return
		end
		levelLabel.Text = Strings.get("hud_level_short", player.level)
		xpFill.Size =
			UDim2.fromScale(math.clamp(player.xp / math.max(1, player.xpRequired), 0, 1), 1)
		xpLabel.Text = Strings.get("hud_xp_short", player.xp, player.xpRequired)
		ecusLabel.Text = Strings.get("hud_ecus_short", player.ecus)
		badge.Text = if player.unspentPoints > 0
			then Strings.get("hud_points_badge", player.unspentPoints)
			else ""
		local classes = State.classes
		classLabel.Text = if classes and classes.classId
			then Strings.get("class_" .. classes.classId)
			else Strings.get("hud_no_class")
	end

	-- Menu latéral : une flèche au bord droit ouvre une colonne de boutons qui glisse depuis la droite.
	local studio = RunService:IsStudio()
	-- Tactile : le bord droit est pris (boutons de combat, saut). La flèche reste en haut à gauche
	-- (cible de 44 px, position lue dans HudLayout) et le menu glisse depuis la gauche, sur deux colonnes de
	-- boutons de 44 px de haut, juste sous elle.
	local touch = TouchMode.isTouch()
	local menuSpec = HudLayout.get("menu")
	local drawerTop = menuSpec.y + menuSpec.h + 6
	local closedPosition = if touch
		then UDim2.fromOffset(-320, drawerTop)
		else UDim2.new(1, 240, 0.5, 0)
	local openPosition = if touch
		then UDim2.fromOffset(menuSpec.x, drawerTop)
		else UDim2.new(1, -44, 0.5, 0)
	local column = Instance.new("Frame")
	column.BackgroundTransparency = 1
	column.AnchorPoint = if touch then Vector2.new(0, 0) else Vector2.new(1, 0.5)
	column.Position = closedPosition
	column.Size = UDim2.fromOffset(if touch then 296 else 200, 0)
	column.AutomaticSize = Enum.AutomaticSize.Y
	column.Parent = gui
	if touch then
		local grid = Instance.new("UIGridLayout")
		grid.CellSize = UDim2.fromOffset(144, 44)
		grid.CellPadding = UDim2.fromOffset(8, 6)
		grid.SortOrder = Enum.SortOrder.LayoutOrder
		grid.Parent = column
	else
		Theme.listLayout(column, 8)
	end

	-- Menu effectif : la table MENU, avec les pages optionnelles activées insérées juste après « Classes ».
	-- Sans drapeau actif, le menu est exactement MENU.
	local features = require(Shared.data.ServerConfig).features
	local optionalSpecs = MenuEntries.optional(features)
	local optionalPages: { [string]: any } = {}
	for _, spec in optionalSpecs do
		local load = OPTIONAL_PAGES[spec.id]
		if load ~= nil then
			optionalPages[spec.id] = requireOptional(spec.id, load)
		end
	end
	local menu: { any } = {}
	for _, entry in MENU do
		table.insert(menu, entry)
		if entry.id == "classes" then
			for _, spec in optionalSpecs do
				local page = optionalPages[spec.id]
				if page ~= nil then
					table.insert(menu, {
						id = spec.id,
						key = spec.key,
						shortcut = (Enum.KeyCode :: any)[spec.shortcut],
						build = page.build,
					})
				end
			end
		end
	end

	local menuButtons: { [string]: TextButton } = {}
	for index, entry in menu do
		if entry.studioOnly ~= true or studio then
			PageManager.register(gui, entry.id, entry.key, entry.build)
		end
		if (entry.studioOnly ~= true or studio) and entry.hidden ~= true then
			local caption = Strings.get(entry.key)
			if not touch then
				caption = caption .. "  [" .. entry.shortcut.Name .. "]"
			end
			local button = Theme.button(column, caption, LEATHER, UDim2.new(1, 0, 0, 46))
			button.LayoutOrder = index
			button.Activated:Connect(function()
				PageManager.toggle(entry.id)
			end)
			menuButtons[entry.id] = button
			local attribute: string? = (entry :: any).attribute
			if attribute then
				local player = Players.LocalPlayer
				local function show()
					button.Visible = player:GetAttribute(attribute) == true
				end
				player:GetAttributeChangedSignal(attribute):Connect(show)
				show()
			end
		end
	end
	TestPage.setRefresh(PageManager.refresh)
	ArsenalPage.start()
	MarketPage.start()
	-- Pages optionnelles chargées plus haut : seules celles dont le require a réussi sont démarrées.
	for _, spec in optionalSpecs do
		local page = optionalPages[spec.id]
		if page ~= nil then
			startPanel(spec.id, page)
		end
	end
	-- Récompense quotidienne : son module n'est chargé et démarré que si le drapeau rewards est actif.
	if MenuEntries.isEnabled(features, "rewards") then
		local popup = requireOptional("DailyRewardPopup", function()
			return require(script.Parent.DailyRewardPopup)
		end)
		if popup ~= nil then
			startPanel("DailyRewardPopup", popup)
		end
	end

	local open = false
	local tween = TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local handle = Theme.button(
		gui,
		if touch then "▶" else "◀",
		LEATHER,
		if touch
			then UDim2.fromOffset(Theme.touchSize, Theme.touchSize)
			else UDim2.fromOffset(30, 64)
	)
	handle.AnchorPoint = Vector2.new(1, 0.5)
	handle.Position = UDim2.new(1, -6, 0.5, 0)
	if touch then
		TouchMode.place(handle, "menu")
	end
	handle.TextSize = 20
	handle.ZIndex = 10
	local function setOpen(value: boolean)
		open = value
		if touch then
			handle.Text = if open then "◀" else "▶"
			-- Minimap, GuideHud et TutorialHint s'effacent pendant que le menu est ouvert.
			Players.LocalPlayer:SetAttribute("MenuDrawerOpen", open)
		else
			handle.Text = if open then "▶" else "◀"
		end
		TweenService:Create(column, tween, {
			Position = if open then openPosition else closedPosition,
		}):Play()
	end
	handle.Activated:Connect(function()
		setOpen(not open)
	end)

	PageManager.onChange(function(id: string?)
		if id ~= nil and open then
			setOpen(false)
		end
		-- Page ouverte : cet écran (page comprise) passe au-dessus du reste du HUD (minimap, boutons
		-- de combat, guidage, indices) qui reste en arrière-plan ; fermée : ordre d'origine.
		gui.DisplayOrder = if id ~= nil then PAGE_DISPLAY_ORDER else HUD_DISPLAY_ORDER
		for buttonId, button in menuButtons do
			button.BackgroundColor3 = if buttonId == id then Theme.colors.accent else LEATHER
		end
	end)

	UserInputService.InputBegan:Connect(function(input: InputObject)
		-- Les raccourcis marchent même si une autre action a consommé la touche ;
		-- seule une saisie dans un champ de texte les bloque.
		local focused = UserInputService:GetFocusedTextBox()
		if focused ~= nil then
			-- Un champ resté actif hors d'une page ouverte ne doit pas bloquer les raccourcis.
			local backdrop = (gui :: any).PageBackdrop
			if backdrop.Visible and focused:IsDescendantOf(backdrop) then
				return
			end
			focused:ReleaseFocus()
		end
		for _, entry in menu do
			local button: TextButton? = menuButtons[entry.id]
			if input.KeyCode == entry.shortcut and button ~= nil and button.Visible then
				PageManager.toggle(entry.id)
			end
		end
		if input.KeyCode == Enum.KeyCode.Escape then
			PageManager.close()
		end
	end)

	State.onChange(function()
		renderStats()
		PageManager.refresh()
	end)
	renderStats()

	-- Postes de forge et d'atelier : un prompt ouvre la page correspondante.
	ProximityPromptService.PromptTriggered:Connect(function(prompt: ProximityPrompt)
		if prompt.Name == "ForgeOuvrir" then
			PageManager.open("forge")
		elseif prompt.Name == "AtelierOuvrir" then
			PageManager.open("workshop")
		elseif prompt.Parent ~= nil and prompt.Parent:GetAttribute("ClassShop") then
			-- Bibliothécaire : la page des classes est sa boutique.
			PageManager.open("classes")
		end
	end)
end

return Hud
