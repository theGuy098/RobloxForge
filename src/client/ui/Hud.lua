--!strict
-- Pages du joueur et menu de la marque : enregistre les pages (PageManager), les range en rubans du livre et
-- dans le rond de la marque (MarkMenu), et branche les raccourcis.
-- Raccourcis : ² la marque, I sac, O carte, C personnage, N marque (trois axes), K classes, B arsenal (créateur
-- du jeu), T test (Studio). L carnet et U succès : seulement si leur drapeau est actif.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ProximityPromptService = game:GetService("ProximityPromptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MarketStrings = require(Shared.data.MarketStrings)
local Strings = require(Shared.data.Strings)
local MenuEntries = require(Shared.logic.MenuEntries)
local State = require(script.Parent.Parent.controllers.State)
local CharacterPage = require(script.Parent.pages.CharacterPage)
local ClassesPage = require(script.Parent.pages.ClassesPage)
local MarkPage = require(script.Parent.pages.MarkPage)
local ForgePage = require(script.Parent.pages.ForgePage)
local WorkshopPage = require(script.Parent.pages.WorkshopPage)
local SettingsPage = require(script.Parent.pages.SettingsPage)
local ShopPage = require(script.Parent.pages.ShopPage)
local InventoryPage = require(script.Parent.pages.InventoryPage)
local ArsenalPage = require(script.Parent.pages.ArsenalPage)
local MarketPage = require(script.Parent.pages.MarketPage)
local TestPage = require(script.Parent.pages.TestPage)
local PageManager = require(script.Parent.PageManager)
local MarkMenu = require(script.Parent.MarkMenu)
local Minimap = require(script.Parent.Minimap)
local TouchMode = require(script.Parent.TouchMode)
local UiText = require(script.Parent.UiText)

-- Ordre d'affichage de l'écran du HUD : relevé (au-dessus de la minimap, des boutons et du guidage)
-- tant qu'une page est ouverte.
local HUD_DISPLAY_ORDER = 0
local PAGE_DISPLAY_ORDER = 30

local Hud = {}

-- Toutes les lettres sont prises : la touche sous Échap (² en AZERTY) ouvre la marque.
local MENU_KEY = Enum.KeyCode.Backquote
local MAP_KEY = Enum.KeyCode.O

-- hidden : pas dans le rond (ouvert depuis le bâtiment ou le marchand). icon, textKey : bouton du rond.
local MENU = {
	{
		id = "inventory",
		key = "menu_inventory",
		shortcut = Enum.KeyCode.I,
		icon = "bag",
		textKey = "interface_menu_sac",
		build = InventoryPage.build,
	},
	{
		id = "character",
		key = "menu_stats",
		shortcut = Enum.KeyCode.C,
		icon = "person",
		textKey = "interface_menu_corps",
		build = CharacterPage.build,
	},
	{
		id = "classes",
		key = "menu_classes",
		shortcut = Enum.KeyCode.K,
		build = ClassesPage.build,
		icon = "book",
		textKey = "interface_menu_livres",
	},
	{
		id = "destiny",
		key = UiText.get("interface_marque"),
		shortcut = Enum.KeyCode.N,
		build = MarkPage.build,
		icon = "mark",
		textKey = "interface_marque",
	},
	{
		id = SettingsPage.id,
		key = UiText.get("interface_menu_reglages"),
		shortcut = (Enum.KeyCode :: any).Unknown,
		build = SettingsPage.build,
		icon = "settings",
		textKey = "interface_menu_reglages",
	},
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
		icon = "sword",
		textKey = "menu_arsenal",
	},
	{
		id = "test",
		key = "menu_test",
		shortcut = Enum.KeyCode.T,
		build = TestPage.build,
		studioOnly = true,
		icon = "flask",
		textKey = "menu_test",
	},
}

-- Ordre du rond, dans le sens des aiguilles depuis le haut droit : le plus utile au plus près du pouce.
local WHEEL_ORDER = {
	"map",
	"inventory",
	"quests",
	"settings",
	"character",
	"classes",
	"destiny",
	"characterSheet",
	"achievements",
	"arsenal",
	"test",
}
-- Rubans du livre : les pages que le joueur ouvre l'une après l'autre.
local RIBBON_ORDER = { "inventory", "quests", "destiny", "character", "classes" }
-- Icône et nom des pages optionnelles (leur clé de titre sert de nom, sauf pour le carnet).
local OPTIONAL_LOOK: { [string]: { icon: string, textKey: string? } } = {
	quests = { icon = "journal", textKey = "interface_menu_carnet" },
	achievements = { icon = "star" },
	characterSheet = { icon = "sheet" },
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

function Hud.start()
	local gui = Instance.new("ScreenGui")
	gui.DisplayOrder = HUD_DISPLAY_ORDER
	gui.Name = "Hud"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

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
				if page ~= nil then
					table.insert(menu, {
						id = spec.id,
						key = spec.key,
						shortcut = (Enum.KeyCode :: any)[spec.shortcut],
						build = page.build,
						icon = OPTIONAL_LOOK[spec.id].icon,
						textKey = OPTIONAL_LOOK[spec.id].textKey or spec.key,
					})
				end
			end
		end
	end

	-- Une entrée réservée (attribut posé par le serveur) n'est proposée, au rond comme au clavier, qu'à qui l'a.
	local player = Players.LocalPlayer
	local function allowed(entry: any): boolean
		return entry.attribute == nil or player:GetAttribute(entry.attribute) == true
	end
	local byId: { [string]: any } = {}
	for _, entry in menu do
		if entry.studioOnly ~= true or studio then
			byId[entry.id] = entry
		end
	end
	local ribbons: { PageManager.Ribbon } = {}
	for _, id in RIBBON_ORDER do
		if byId[id] ~= nil then
			table.insert(ribbons, { id = id, icon = byId[id].icon })
		end
	end
	PageManager.setRibbons(ribbons)
	for _, entry in menu do
		if byId[entry.id] ~= nil then
			PageManager.register(gui, entry.id, entry.key, entry.build)
		end
	end

	-- Le rond de la marque.
	local touch = TouchMode.isTouch()
	local function keyName(key: Enum.KeyCode): string?
		return if touch or key.Name == "Unknown" then nil else key.Name
	end
	local wheel: { MarkMenu.Entry } = {}
	for _, id in WHEEL_ORDER do
		local entry = byId[id]
		if id == "map" then
			table.insert(wheel, {
				id = id,
				textKey = "interface_menu_carte",
				icon = "map",
				shortcut = keyName(MAP_KEY),
				action = Minimap.open,
			})
		elseif entry ~= nil and entry.hidden ~= true then
			table.insert(wheel, {
				id = id,
				textKey = entry.textKey,
				icon = entry.icon,
				shortcut = keyName(entry.shortcut),
				visible = function()
					return allowed(entry)
				end,
				action = function()
					PageManager.open(id)
				end,
			})
		end
	end
	MarkMenu.start(wheel, function(): number
		local state = State.player
		return if state ~= nil and type(state.level) == "number" then state.level else 1
	end)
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

	PageManager.onChange(function(id: string?)
		-- Page ouverte : cet écran passe au-dessus du reste du HUD ; fermée : ordre d'origine.
		gui.DisplayOrder = if id ~= nil then PAGE_DISPLAY_ORDER else HUD_DISPLAY_ORDER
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
			if
				input.KeyCode == entry.shortcut
				and byId[entry.id] ~= nil
				and entry.hidden ~= true
				and allowed(entry)
			then
				Minimap.close()
				PageManager.toggle(entry.id)
			end
		end
		if input.KeyCode == MENU_KEY then
			MarkMenu.toggle()
		elseif input.KeyCode == MAP_KEY then
			PageManager.close()
			Minimap.toggle()
		elseif input.KeyCode == Enum.KeyCode.Escape then
			MarkMenu.close()
			Minimap.close()
			PageManager.close()
		end
	end)

	State.onChange(PageManager.refresh)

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
