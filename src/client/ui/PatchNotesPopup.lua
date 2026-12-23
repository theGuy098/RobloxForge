--!strict
-- Fenêtre « Nouveautés » : liste défilante des notes non vues, bouton « Compris ».
-- Elle n'est pas modale : aucun fond d'assombrissement, la carte se place à droite et le jeu reste jouable.
-- Elle se ferme par « Compris ». La fermeture appelle le callback donné à show(), une seule fois.
--
-- Le contenu des versions vient de PatchNotesData (données partagées avec le serveur) ; le serveur n'envoie
-- que la liste des versions à montrer. Les libellés passent par Strings.get (clés ui_notes_*).
-- Déclenchement : LiveOpsController (voir docs/liveops_integration.md).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local PatchNotesData = require(Shared.data.PatchNotesData)
local PatchNotes = require(Shared.logic.PatchNotes)
local Strings = require(Shared.data.Strings)
local PageManager = require(script.Parent.PageManager)
local Theme = require(script.Parent.Theme)

local PatchNotesPopup = {}

local PANEL_WIDTH = 360
-- Sur mobile la carte est plus étroite, pour laisser de la place aux commandes tactiles.
local PANEL_WIDTH_TOUCH = 300
local PANEL_HEIGHT = 440
-- Lignes gardées par section. Une version entière doit tenir : ce plafond n'est qu'une garde-fou.
local LINES_PER_SECTION = 50
local HEADER_LINE_SIZE = 17
local BODY_LINE_SIZE = 15

local gui: ScreenGui? = nil
local scroll: ScrollingFrame? = nil
local open = false
local onDismissCallback: (() -> any)? = nil

-- Entrée des données partagées pour une version, nil si elle n'existe pas (données désynchronisées).
local function entryFor(version: string): any?
	for _, entry in PatchNotesData do
		if entry.version == version then
			return entry
		end
	end
	return nil
end

-- Reconstruit le contenu de la liste à partir des versions reçues du serveur, dans leur ordre (la plus récente d'abord).
local function render(versions: { string }, hidden: number)
	local target = scroll
	if target == nil then
		return
	end
	Theme.clear(target)
	local order = 0
	for _, version in versions do
		local entry = entryFor(version)
		if entry ~= nil then
			for index, text in PatchNotes.format(entry, LINES_PER_SECTION) do
				order += 1
				-- La première ligne d'une version est son titre : elle est mise en avant.
				local label = if index == 1
					then Theme.label(target, text, HEADER_LINE_SIZE, Theme.colors.text)
					else Theme.label(target, text, BODY_LINE_SIZE, Theme.colors.text)
				label.LayoutOrder = order
				if index == 1 then
					label.Font = Theme.fonts.title
				end
			end
		end
	end
	if hidden > 0 then
		order += 1
		local note = Theme.label(
			target,
			Strings.get("ui_notes_masquees", hidden),
			BODY_LINE_SIZE,
			Theme.colors.muted
		)
		note.LayoutOrder = order
	end
end

local function close()
	if not open then
		return
	end
	open = false
	if gui ~= nil then
		gui.Enabled = false
	end
	local callback = onDismissCallback
	onDismissCallback = nil
	if callback ~= nil then
		local ok, err = pcall(callback)
		if not ok then
			warn("[RobloxForge] PatchNotesPopup : " .. tostring(err))
		end
	end
end

-- Construit la fenêtre une seule fois. La zone de texte défile ; le bouton fait au moins Theme.touchSize de haut.
local function build()
	local touch = UserInputService.TouchEnabled
	local screen = Instance.new("ScreenGui")
	screen.Name = "PatchNotesPopup"
	screen.ResetOnSpawn = false
	screen.DisplayOrder = 6
	screen.Enabled = false
	screen.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	gui = screen

	-- Mobile : la hauteur suit l'écran (92 %, plafonnée à PANEL_HEIGHT) pour tenir dans 375 px.
	local panel = Theme.parchment(
		screen,
		if touch
			then UDim2.new(0, PANEL_WIDTH_TOUCH, 0.92, 0)
			else UDim2.fromOffset(PANEL_WIDTH, PANEL_HEIGHT)
	)
	if touch then
		local limit = Instance.new("UISizeConstraint")
		limit.MaxSize = Vector2.new(PANEL_WIDTH_TOUCH, PANEL_HEIGHT)
		limit.Parent = panel
	end
	-- Carte à droite, au milieu de la hauteur : le centre de l'écran reste dégagé pour le jeu.
	panel.AnchorPoint = Vector2.new(1, 0.5)
	panel.Position = UDim2.new(1, if touch then -24 else -16, 0.5, 0)
	Theme.padding(panel, 14)
	Theme.listLayout(panel, 8)

	local heading = Theme.title(panel, Strings.get("ui_notes_titre"))
	heading.LayoutOrder = 0

	local list = Instance.new("ScrollingFrame")
	list.Name = "Notes"
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.Size = UDim2.new(1, 0, 1, -(Theme.touchSize + 80))
	list.CanvasSize = UDim2.new()
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.ScrollBarThickness = 6
	list.LayoutOrder = 1
	list.Parent = panel
	Theme.listLayout(list, 6)
	scroll = list

	local confirm = Theme.button(
		panel,
		Strings.get("ui_notes_compris"),
		Theme.colors.good,
		UDim2.new(1, 0, 0, Theme.touchSize)
	)
	confirm.LayoutOrder = 2
	confirm.Activated:Connect(close)
	PageManager.addPressFeedback(confirm)
end

-- Affiche les versions données (la plus récente en premier). `hidden` compte les versions non listées.
-- Si la fenêtre est déjà ouverte, son contenu et son callback sont remplacés.
function PatchNotesPopup.show(versions: { string }, hidden: number, onDismiss: () -> any)
	if gui == nil then
		build()
	end
	open = true
	onDismissCallback = onDismiss
	if gui ~= nil then
		gui.Enabled = true
	end
	render(versions, hidden)
end

PatchNotesPopup.close = close

return PatchNotesPopup
