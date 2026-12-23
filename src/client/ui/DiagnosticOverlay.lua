--!strict
-- Surcouche de diagnostic à l'écran : en-tête (FPS, mémoire, qualité, zone, position), liste des
-- avertissements et erreurs récents, et boutons Copier / Effacer / Fermer.
-- Ouverture : quatre appuis rapprochés dans le coin haut-gauche sur téléphone, cinq clics dans ce même
-- coin à la souris, ou la touche F9 sur PC. Masquée par défaut : tant qu'elle est cachée, aucune boucle
-- ne tourne et rien n'est recalculé.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local DiagnosticFormat = require(Shared.logic.DiagnosticFormat)
local DiagnosticController = require(script.Parent.Parent.controllers.DiagnosticController)
local Theme = require(script.Parent.Theme)

local DiagnosticOverlay = {}

type Ui = {
	gui: ScreenGui,
	panel: Frame,
	header: TextLabel,
	scroll: ScrollingFrame,
	copyBox: TextBox,
	lineLabels: { TextLabel },
}

-- Rafraîchissement à 2 Hz, seulement quand l'overlay est visible.
local REFRESH_PERIOD = 0.5
-- Nombre de lignes affichées : les plus récentes. Au-delà, l'affichage se charge sans gain utile.
local LINE_LIMIT = 60
-- Le texte copié garde toutes les lignes du tampon, avec un détail plus long.
local COPY_LINE_LIMIT = 200
local COPY_CHARS = 400
local TEXT_SIZE = 13
-- Largeur moyenne d'un caractère de la police monospace, en fraction de la taille de police.
local CHAR_WIDTH_RATIO = 0.6
local PANEL_WIDTH_SHARE = 0.55
local PANEL_HEIGHT_SHARE = 0.45
local PANEL_MARGIN = 8
local PANEL_PADDING = 8
local HEADER_HEIGHT = 36
local BUTTON_ROW_HEIGHT = Theme.touchSize
local BUTTON_ROW_BOTTOM = BUTTON_ROW_HEIGHT + PANEL_PADDING
local PANEL_BACKGROUND = Color3.fromRGB(12, 10, 8)
local PANEL_TRANSPARENCY = 0.15
local HEADER_COLOR = Color3.fromRGB(255, 240, 205)
local EMPTY_COLOR = Color3.fromRGB(200, 210, 220)
local EMPTY_TEXT = "Aucun avertissement ni erreur récent."
local TOGGLE_KEY = Enum.KeyCode.F9
-- Ordre de priorité des affichages : au-dessus de tous les autres écrans (ZoneTitle est à 4).
local DISPLAY_ORDER = 1000

local ui: Ui? = nil
local visible = false
local refreshing = false
-- Deux états distincts : un appui tactile et un clic souris ne se comptent pas ensemble.
local touchGesture: any = { taps = {} }
local mouseGesture: any = { taps = {} }

-- Nombre de caractères qui tiennent sur la largeur du panneau. Lu sur la taille réelle quand elle est
-- connue, sinon estimé depuis la taille de l'écran.
local function lineLimit(): number
	local width = 0
	if ui ~= nil then
		width = ui.panel.AbsoluteSize.X
	end
	if width <= 0 then
		local camera = Workspace.CurrentCamera
		width = if camera ~= nil then camera.ViewportSize.X * PANEL_WIDTH_SHARE else 320
	end
	return math.max(16, math.floor((width - 2 * PANEL_PADDING) / (TEXT_SIZE * CHAR_WIDTH_RATIO)))
end

-- Entrées regroupées, de la plus ancienne à la plus récente (l'horodatage le plus récent du groupe).
local function orderedSummary(): { any }
	local summary = DiagnosticFormat.dedupe(DiagnosticController.entries())
	table.sort(summary, function(a, b)
		return (a.time or 0) < (b.time or 0)
	end)
	return summary
end

local function lineLabel(parent: ScrollingFrame, order: number): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.Code
	label.TextSize = TEXT_SIZE
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextYAlignment = Enum.TextYAlignment.Top
	label.TextWrapped = true
	label.AutomaticSize = Enum.AutomaticSize.Y
	label.Size = UDim2.new(1, -6, 0, 0)
	label.LayoutOrder = order
	label.Parent = parent
	return label
end

-- Étiquette de la ligne `index`, créée au besoin : elle est réutilisée d'un rafraîchissement à l'autre.
local function labelAt(current: Ui, index: number): TextLabel
	local existing = current.lineLabels[index]
	if existing then
		return existing
	end
	local created = lineLabel(current.scroll, index)
	current.lineLabels[index] = created
	return created
end

-- Met à jour l'en-tête et la liste. Les étiquettes sont réutilisées d'un rafraîchissement à l'autre.
local function refresh()
	local current = ui
	if current == nil then
		return
	end
	local now = os.clock()
	current.header.Text = DiagnosticFormat.header(DiagnosticController.snapshot())

	local maxChars = lineLimit()
	local lines = DiagnosticFormat.lastN(orderedSummary(), LINE_LIMIT)
	-- Tampon vide : une seule ligne d'attente, plutôt qu'une liste blanche.
	local shownCount = math.max(#lines, 1)

	for index = 1, math.max(shownCount, #current.lineLabels) do
		local label = labelAt(current, index)
		if index > shownCount then
			label.Visible = false
		else
			label.Visible = true
			label.LayoutOrder = index
			if #lines == 0 then
				label.Text = EMPTY_TEXT
				label.TextColor3 = EMPTY_COLOR
			else
				local item = lines[index]
				local style = DiagnosticFormat.levelStyle(item.level)
				label.Text = DiagnosticFormat.line(item, maxChars, now)
				label.TextColor3 = Color3.fromRGB(style.rgb[1], style.rgb[2], style.rgb[3])
			end
		end
	end
end

-- Texte copié : en-tête puis lignes détaillées, prêts à être collés dans un message.
local function copyText(): string
	local now = os.clock()
	local lines = { DiagnosticFormat.header(DiagnosticController.snapshot()) }
	for _, item in DiagnosticFormat.lastN(orderedSummary(), COPY_LINE_LIMIT) do
		table.insert(lines, DiagnosticFormat.line(item, COPY_CHARS, now))
	end
	return table.concat(lines, "\n")
end

local function onCopy()
	local current = ui
	if current == nil then
		return
	end
	current.copyBox.Text = copyText()
	current.scroll.Visible = false
	current.copyBox.Visible = true
	-- Le presse-papiers n'est pas accessible d'ici : le texte est sélectionné dans une zone de saisie,
	-- pour qu'un appui long (ou Ctrl+C sur PC) le copie. Sur téléphone, le clavier s'ouvre alors.
	current.copyBox:CaptureFocus()
	pcall(function()
		current.copyBox.CursorPosition = -1
		current.copyBox.SelectionStart = 1
	end)
end

local function onClear()
	DiagnosticController.clear()
	refresh()
end

local function startRefreshLoop()
	if refreshing then
		return
	end
	refreshing = true
	task.spawn(function()
		while visible do
			refresh()
			task.wait(REFRESH_PERIOD)
		end
		refreshing = false
	end)
end

local function setVisible(value: boolean)
	local current = ui
	if current == nil then
		return
	end
	visible = value
	current.gui.Enabled = value
	if value then
		refresh()
		startRefreshLoop()
	else
		current.copyBox:ReleaseFocus()
		current.copyBox.Visible = false
		current.scroll.Visible = true
	end
end

-- Construit l'interface une seule fois. Renvoie les éléments utiles aux mises à jour.
local function build(playerGui: PlayerGui): Ui
	local gui = Instance.new("ScreenGui")
	gui.Name = "Diagnostic"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = DISPLAY_ORDER
	gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	gui.Enabled = false
	gui.Parent = playerGui

	local panel = Instance.new("Frame")
	panel.Name = "Panneau"
	panel.BackgroundColor3 = PANEL_BACKGROUND
	panel.BackgroundTransparency = PANEL_TRANSPARENCY
	panel.BorderSizePixel = 0
	panel.Position = UDim2.fromOffset(PANEL_MARGIN, PANEL_MARGIN)
	-- Mobile (375 px de haut) : panneau plus grand pour garder une zone de lecture utile.
	local touch = UserInputService.TouchEnabled
	panel.Size = if touch
		then UDim2.fromScale(0.75, 0.8)
		else UDim2.fromScale(PANEL_WIDTH_SHARE, PANEL_HEIGHT_SHARE)
	panel.Parent = gui
	Theme.corner(panel, 8)
	Theme.stroke(panel, Theme.colors.accent, 1)

	local header = Instance.new("TextLabel")
	header.Name = "EnTete"
	header.BackgroundTransparency = 1
	header.Font = Enum.Font.Code
	header.TextSize = TEXT_SIZE
	header.TextColor3 = HEADER_COLOR
	header.TextXAlignment = Enum.TextXAlignment.Left
	header.TextYAlignment = Enum.TextYAlignment.Top
	header.TextWrapped = true
	header.Position = UDim2.fromOffset(PANEL_PADDING, PANEL_PADDING)
	header.Size = UDim2.new(1, -2 * PANEL_PADDING, 0, HEADER_HEIGHT)
	header.Parent = panel

	local scrollTop = PANEL_PADDING + HEADER_HEIGHT
	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "Lignes"
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ScrollBarThickness = 6
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.CanvasSize = UDim2.new()
	scroll.Position = UDim2.fromOffset(PANEL_PADDING, scrollTop)
	scroll.Size = UDim2.new(1, -2 * PANEL_PADDING, 1, -(scrollTop + BUTTON_ROW_BOTTOM))
	scroll.Parent = panel
	Theme.listLayout(scroll, 2)

	-- Zone de texte pour le copier : elle prend la place de la liste pendant la copie.
	local copyBox = Instance.new("TextBox")
	copyBox.Name = "Copie"
	copyBox.BackgroundColor3 = Color3.fromRGB(28, 24, 20)
	copyBox.BorderSizePixel = 0
	copyBox.ClearTextOnFocus = false
	copyBox.MultiLine = true
	copyBox.TextWrapped = true
	copyBox.TextXAlignment = Enum.TextXAlignment.Left
	copyBox.TextYAlignment = Enum.TextYAlignment.Top
	copyBox.Font = Enum.Font.Code
	copyBox.TextSize = TEXT_SIZE
	copyBox.TextColor3 = HEADER_COLOR
	copyBox.Position = scroll.Position
	copyBox.Size = scroll.Size
	copyBox.Visible = false
	copyBox.Parent = panel

	local buttons = Instance.new("Frame")
	buttons.Name = "Boutons"
	buttons.BackgroundTransparency = 1
	buttons.Position = UDim2.new(0, PANEL_PADDING, 1, -BUTTON_ROW_HEIGHT - PANEL_PADDING)
	buttons.Size = UDim2.new(1, -2 * PANEL_PADDING, 0, BUTTON_ROW_HEIGHT)
	buttons.Parent = panel
	Theme.listLayout(buttons, 6, true)

	local third = UDim2.new(1 / 3, -4, 1, 0)
	local copyButton = Theme.button(buttons, "Copier", Theme.colors.accent, third)
	local clearButton = Theme.button(buttons, "Effacer", Theme.colors.warn, third)
	local closeButton = Theme.button(buttons, "Fermer", Theme.colors.bad, third)
	copyButton.Activated:Connect(onCopy)
	clearButton.Activated:Connect(onClear)
	closeButton.Activated:Connect(function()
		setVisible(false)
	end)
	-- Quand le joueur quitte la zone de copie, on revient à la liste.
	copyBox.FocusLost:Connect(function()
		copyBox.Visible = false
		scroll.Visible = true
	end)

	return {
		gui = gui,
		panel = panel,
		header = header,
		scroll = scroll,
		copyBox = copyBox,
		lineLabels = {},
	}
end

local function onTouchStarted(touch: InputObject, _gameProcessed: boolean)
	local toggled: boolean
	touchGesture, toggled = DiagnosticFormat.toggleGesture(touchGesture, touch.Position, os.clock())
	if toggled then
		setVisible(not visible)
	end
end

-- Le geste souris compte les clics dans le coin, et F9 bascule directement. Un clic sur un bouton de
-- l'interface compte aussi : le geste n'est pas bloqué par les contrôles déjà pris en charge.
local function onInputBegan(input: InputObject, gameProcessed: boolean)
	if input.KeyCode == TOGGLE_KEY and not gameProcessed then
		setVisible(not visible)
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		local toggled: boolean
		mouseGesture, toggled = DiagnosticFormat.toggleGesture(
			mouseGesture,
			input.Position,
			os.clock(),
			DiagnosticFormat.MOUSE_CLICKS
		)
		if toggled then
			setVisible(not visible)
		end
	end
end

-- Crée l'overlay et branche les entrées. À appeler une seule fois, depuis une tâche (il attend
-- PlayerGui). Sans effet au second appel.
function DiagnosticOverlay.start()
	if ui ~= nil then
		return
	end
	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui") :: PlayerGui
	ui = build(playerGui)
	UserInputService.TouchStarted:Connect(onTouchStarted)
	UserInputService.InputBegan:Connect(onInputBegan)
end

-- Affiche ou masque l'overlay, comme le ferait le geste ou F9.
function DiagnosticOverlay.toggle()
	setVisible(not visible)
end

function DiagnosticOverlay.isVisible(): boolean
	return visible
end

return DiagnosticOverlay
