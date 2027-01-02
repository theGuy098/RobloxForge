--!strict
-- Pages du jeu et leurs raccourcis. Le menu est la marque dans la main (MarkMenu) : H, croix haute de la manette, ou
-- le doigt sur la marque ouvrent les entrées en rond.
-- Raccourcis : I inventaire, C personnage, K classes, B arsenal (créateur du jeu), T test (Studio).
-- L quêtes et U succès : seulement si leur drapeau est actif dans ServerConfig.features. Le combat entre joueurs et
-- la justice n'ont pas de touche : ils passent par la roue.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ProximityPromptService = game:GetService("ProximityPromptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MarketStrings = require(Shared.data.MarketStrings)
local Strings = require(Shared.data.Strings)
local CrimeTextes = require(Shared.data.textes.Crime)
local MentorTextes = require(Shared.data.textes.Mentor)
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
local Glyphs = require(script.Parent.Glyphs)
local MarkMenu = require(script.Parent.MarkMenu)
local Minimap = require(script.Parent.Minimap)
local PageManager = require(script.Parent.PageManager)
local Texte = require(script.Parent.Texte)
local Theme = require(script.Parent.Theme)

local Hud = {}

-- Ordre d'affichage de l'écran du HUD : relevé (au-dessus de la minimap, des boutons et du guidage)
-- tant qu'une page est ouverte.
local HUD_DISPLAY_ORDER = 0
local PAGE_DISPLAY_ORDER = 30

local UNKNOWN: Enum.KeyCode = (Enum.KeyCode :: any).Unknown

-- hidden : pas dans le menu en rond (ouvert depuis le bâtiment correspondant, quand il existera).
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
	arbre = function()
		return require(script.Parent.pages.ArbrePage)
	end,
	quests = function()
		return require(script.Parent.pages.QuestJournalPage)
	end,
	fetes = function()
		return require(script.Parent.pages.FetesPage)
	end,
	carnet = function()
		return require(script.Parent.pages.CarnetPage)
	end,
	maitriseArmes = function()
		return require(script.Parent.pages.MaitriseArmesPage)
	end,
	reserveGravure = function()
		return require(script.Parent.pages.ReserveGravurePage)
	end,
	eveil = function()
		return require(script.Parent.pages.EveilPage)
	end,
	chefsOeuvre = function()
		return require(script.Parent.pages.ChefOeuvrePage)
	end,
	hospice = function()
		return require(script.Parent.pages.HospicePage)
	end,
	chroniques = function()
		return require(script.Parent.pages.ChroniquesPage)
	end,
	bannieres = function()
		return require(script.Parent.pages.BannierePage)
	end,
	ecurie = function()
		return require(script.Parent.pages.EcuriePage)
	end,
	courrier = function()
		return require(script.Parent.pages.CourrierPage)
	end,
	achievements = function()
		return require(script.Parent.pages.AchievementsPage)
	end,
	characterSheet = function()
		return require(script.Parent.pages.CharacterSheetPage)
	end,
	groupe = function()
		return require(script.Parent.pages.GroupePage)
	end,
	echange = function()
		return require(script.Parent.pages.EchangePage)
	end,
	liens = function()
		return require(script.Parent.pages.LiensPage)
	end,
	guilde = function()
		return require(script.Parent.pages.GuildePage)
	end,
	mentor = function()
		return require(script.Parent.pages.MentorPage)
	end,
	guildeJoueurs = function()
		return require(script.Parent.pages.GuildeJoueursPage)
	end,
	competences = function()
		return require(script.Parent.pages.CompetencesPage)
	end,
	boss = function()
		return require(script.Parent.pages.BossPage)
	end,
}

-- Entrées qui n'ouvrent pas de page : le contrôleur (démarré par init.client) fait le travail.
local OPTIONAL_ACTIONS: { [string]: () -> () } = {
	pvp = function()
		require(script.Parent.Parent.controllers.PvpController).toggle()
	end,
	crime = function()
		require(script.Parent.Parent.controllers.CrimeController).open()
	end,
}

-- Texte de la roue : Strings, sinon les modules de textes pas encore inscrits dans StringsExtra.
local function wheelText(key: string): string
	if Strings.has(key) then
		return Strings.get(key)
	end
	local language: string = Strings.getLanguage()
	for _, textes in { MentorTextes :: any, CrimeTextes :: any } do
		local found = textes[language][key]
		if found ~= nil then
			return found
		end
	end
	return Strings.get(key)
end

local PLACE_PAGES: { { flag: string, name: string, load: () -> any } } = {
	{
		flag = "marcheInfos",
		name = "InformateurPage",
		load = function()
			return require(script.Parent.pages.InformateurPage)
		end,
	},
	{
		flag = "chambre",
		name = "ChambrePage",
		load = function()
			return require(script.Parent.pages.ChambrePage)
		end,
	},
	{
		flag = "atelier",
		name = "AtelierPage",
		load = function()
			return require(script.Parent.pages.AtelierPage)
		end,
	},
	{
		flag = "coffres",
		name = "CoffrePage",
		load = function()
			return require(script.Parent.pages.CoffrePage)
		end,
	},
	{
		flag = "passeurs",
		name = "PasseurPage",
		load = function()
			return require(script.Parent.pages.PasseurPage)
		end,
	},
	{
		flag = "cuisine",
		name = "CuisinePage",
		load = function()
			return require(script.Parent.pages.CuisinePage)
		end,
	},
	{
		flag = "contratsJoueurs",
		name = "ContratsJoueursPage",
		load = function()
			return require(script.Parent.pages.ContratsJoueursPage)
		end,
	},
	{
		flag = "etageGuilde",
		name = "EtagePage",
		load = function()
			return require(script.Parent.pages.EtagePage)
		end,
	},
	{
		flag = "encheres",
		name = "EncherePage",
		load = function()
			return require(script.Parent.pages.EncherePage)
		end,
	},
	{
		flag = "projetsGuilde",
		name = "ProjetsGuildePage",
		load = function()
			return require(script.Parent.pages.ProjetsGuildePage)
		end,
	},
	{
		flag = "boutiquesLouees",
		name = "BoutiqueLoueePage",
		load = function()
			return require(script.Parent.pages.BoutiqueLoueePage)
		end,
	},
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
	-- Certaines pages (Compétences, Boss) n'ont rien à démarrer.
	if panel.start == nil then
		return
	end
	local ok, err = pcall(panel.start)
	if not ok then
		warn("[RobloxForge] " .. name .. ".start : " .. tostring(err))
	end
end

local function keyboard(): boolean
	return UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
end

local function statLine(parent: Instance, order: number, size: number, color: Color3): TextLabel
	local label = Theme.label(parent, "", size, color)
	label.LayoutOrder = order
	label.TextStrokeTransparency = 0.25
	label.TextStrokeColor3 = Theme.night.panel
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
	local levelLabel = statLine(stats, 1, 24, Theme.night.text)
	local classLabel = statLine(stats, 2, 15, Theme.night.muted)
	local xpBack = Instance.new("Frame")
	xpBack.BackgroundColor3 = Theme.night.panel
	xpBack.BackgroundTransparency = 0.5
	xpBack.BorderSizePixel = 0
	xpBack.Size = UDim2.new(1, 0, 0, 6)
	xpBack.LayoutOrder = 3
	xpBack.Parent = stats
	Theme.corner(xpBack, 3)
	local xpFill = Instance.new("Frame")
	xpFill.BackgroundColor3 = Theme.night.warn
	xpFill.BorderSizePixel = 0
	xpFill.Size = UDim2.fromScale(0, 1)
	xpFill.Parent = xpBack
	Theme.corner(xpFill, 3)
	local xpLabel = statLine(stats, 4, 13, Theme.night.muted)
	local ecusLabel = statLine(stats, 5, 17, Theme.night.warn)
	local badge = statLine(stats, 6, 14, Theme.night.good)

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

	local studio = RunService:IsStudio()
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
				local action = OPTIONAL_ACTIONS[spec.id]
				if page ~= nil or action ~= nil then
					table.insert(menu, {
						id = spec.id,
						key = spec.key,
						shortcut = (Enum.KeyCode :: any)[spec.shortcut],
						build = if page then page.build else nil,
						action = action,
					})
				end
			end
		end
	end

	local function available(entry: any): boolean
		if entry.studioOnly == true and not studio then
			return false
		end
		-- attribute : posé par le serveur sur les seuls joueurs autorisés.
		return entry.attribute == nil or Players.LocalPlayer:GetAttribute(entry.attribute) == true
	end
	for _, entry in menu do
		if entry.build ~= nil and (entry.studioOnly ~= true or studio) then
			PageManager.register(gui, entry.id, entry.key, entry.build)
		end
	end
	TestPage.setRefresh(PageManager.refresh)
	ArsenalPage.start()
	MarketPage.start()
	-- Pages ouvertes depuis un lieu (coffre, passeur...) : sans entrée de menu, chargées si leur drapeau est actif.
	for _, spec in PLACE_PAGES do
		if (features :: any)[spec.flag] == true then
			local page = requireOptional(spec.name, spec.load)
			if page ~= nil then
				PageManager.register(gui, page.id, page.titleKey, page.build)
				startPanel(spec.name, page)
			end
		end
	end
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

	-- Page ouverte : cet écran (page comprise) passe au-dessus du reste du HUD (minimap, boutons de combat, guidage,
	-- indices) qui reste en arrière-plan ; fermée : ordre d'origine.
	PageManager.onChange(function(id: string?)
		gui.DisplayOrder = if id ~= nil then PAGE_DISPLAY_ORDER else HUD_DISPLAY_ORDER
	end)

	-- Entrées de la roue, relues à chaque ouverture : un accès donné en cours de partie apparaît tout de suite.
	local settings = MenuEntries.isEnabled(features, "settingsScreen")
	local others: { MarkMenu.Entry } = {}
	local function wheelEntries(): { MarkMenu.Entry }
		local byId: { [string]: MarkMenu.Entry } = {}
		local ids: { string } = {}
		local function add(entry: MarkMenu.Entry)
			byId[entry.id] = entry
			table.insert(ids, entry.id)
		end
		for _, entry in menu do
			if entry.hidden ~= true and available(entry) then
				local id: string = entry.id
				local shortcut: Enum.KeyCode = entry.shortcut
				local key: string = entry.key
				local action: (() -> ())? = entry.action
				if id == "pvp" then
					local _, attack =
						require(script.Parent.Parent.controllers.PvpController).state()
					key = if attack then "crime_mode_paix" else "crime_mode_attaque"
				end
				local caption = wheelText(key)
				if id == "courrier" and optionalPages.courrier then
					caption = optionalPages.courrier.caption()
				end
				add({
					id = id,
					caption = caption,
					hint = if keyboard() and shortcut ~= UNKNOWN then `[{shortcut.Name}]` else nil,
					shapes = Glyphs.get(id),
					choose = function()
						if action then
							action()
						else
							PageManager.open(id)
						end
					end,
				})
			end
		end
		add({
			id = "map",
			caption = Texte.get("interfaces_menu_carte"),
			shapes = Glyphs.get("map"),
			choose = function()
				Minimap.open()
			end,
		})
		if MarkMenu.hasWheel("emotes") then
			add({
				id = "emotes",
				caption = Texte.get("interfaces_menu_gestes"),
				hint = if keyboard() then "[O]" else nil,
				shapes = Glyphs.get("emotes"),
				wheel = "emotes",
			})
		end
		if settings then
			add({
				id = "settings",
				caption = Strings.get("ui_reglages_titre"),
				shapes = Glyphs.get("settings"),
				choose = function()
					local screen = requireOptional("SettingsScreen", function()
						return require(script.Parent.SettingsScreen)
					end)
					if screen ~= nil then
						screen.open()
					end
				end,
			})
		end
		local main, grouped = MenuEntries.group(MenuEntries.wheel(ids))
		byId[MenuEntries.SOCIAL] = {
			id = MenuEntries.SOCIAL,
			caption = wheelText("menu_social"),
			shapes = Glyphs.get(MenuEntries.SOCIAL),
			wheel = MenuEntries.SOCIAL,
		}
		local function entriesOf(list: { string }): { MarkMenu.Entry }
			local out: { MarkMenu.Entry } = {}
			for _, id in list do
				table.insert(out, byId[id])
			end
			return out
		end
		others = entriesOf(grouped)
		return entriesOf(main)
	end
	MarkMenu.addWheel("menu", {
		key = Enum.KeyCode.H,
		pad = Enum.KeyCode.DPadUp,
		entries = wheelEntries,
	})
	MarkMenu.addWheel(MenuEntries.SOCIAL, {
		entries = function()
			wheelEntries()
			return others
		end,
	})
	MarkMenu.start()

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
			if
				input.KeyCode == entry.shortcut
				and input.KeyCode ~= UNKNOWN
				and entry.hidden ~= true
				and available(entry)
			then
				PageManager.toggle(entry.id)
			end
		end
		if input.KeyCode == Enum.KeyCode.Escape then
			PageManager.dismiss()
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
