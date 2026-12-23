--!strict
-- Le livre d'ivoire (plan §20.3) : pages plein écran partagées, une seule ouverte à la fois, ouverture par le
-- menu de la marque ou par raccourci, fermeture par la croix ou en rappuyant sur le raccourci.
-- Chaque page s'ouvre par un geste : voir OpeningFlow.

local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Strings = require(Shared.data.Strings)
local Crack = require(script.Parent.Crack)
local LineArt = require(script.Parent.LineArt)
local OpeningFlow = require(script.Parent.OpeningFlow)
local PageReveal = require(script.Parent.PageReveal)
local PressFeedback = require(script.Parent.PressFeedback)
local Theme = require(script.Parent.Theme)

export type Page = {
	id: string,
	titleKey: string,
	build: (content: ScrollingFrame) -> (),
	refresh: (() -> ())?,
}

local PageManager = {}

-- Appareil tactile (paysage : 667×375 au minimum). Exposé pour que les pages adaptent leurs tailles.
PageManager.touch = UserInputService.TouchEnabled

-- Sur tactile, une page occupe tout l'écran d'interface (le HUD passe derrière) : aucune marge.
local TOUCH_SIDE_MARGIN = 0
local TOUCH_TOP = 0
local TOUCH_BOTTOM = 0
local HEADER_HEIGHT = 50
local HEADER_BAR = 44 -- px : titre et croix ; le reste est le filet
-- Rubans du livre : une page à la suite de l'autre, sans repasser par le menu.
local RAIL_WIDTH = 56 -- px, tactile : bande de la tranche
local RIBBON = 44 -- px
local RIBBON_GAP = 6
local CRACK_SIZE = 74 -- px
local CONTENT_PADDING = 14
local SCROLLBAR = 8
local WINDOW_MAX = Vector2.new(820, 640)

-- Carte d'état (vide, chargement, erreur) : pastille et espacements en pixels.
local STATE_BADGE = 44
local STATE_PADDING = 14

local CLOSE_TIME = 0.15
local START_SCALE = 0.96
local SLIDE_PX = 12
local BACKDROP_REST = 0.45

type Rest = {
	window: Frame,
	scale: UIScale,
	position: UDim2,
	bgTransparency: number,
	stroke: UIStroke?,
	strokeTransparency: number,
	reveal: PageReveal.Host,
	crack: Crack.Handle,
}

export type Ribbon = { id: string, icon: string }
local ribbons: { Ribbon } = {}

local rests: { [string]: Rest } = {}
local activeTweens: { Tween } = {}
local activeConnections: { RBXScriptConnection } = {}
local animationToken = 0
local stopOpening: (() -> ())? = nil

local pages: { [string]: Page } = {}
local contents: { [string]: ScrollingFrame } = {}
local frames: { [string]: Frame } = {}
local current: string? = nil
local overlay: GuiObject? = nil
local host: ScreenGui? = nil
local listeners: { (id: string?) -> () } = {}

function PageManager.onChange(callback: (id: string?) -> ())
	table.insert(listeners, callback)
end

function PageManager.current(): string?
	return current
end

-- Taille de l'écran d'interface (sans la barre du haut) ; repli sur le plus petit téléphone en paysage.
local function hostSize(): Vector2
	local size = if host ~= nil then host.AbsoluteSize else Vector2.zero
	if size.X < 100 or size.Y < 100 then
		local camera = workspace.CurrentCamera
		size = if camera ~= nil then camera.ViewportSize else Vector2.new(667, 339)
	end
	return size
end

-- Taille de la fenêtre de page, comme appliquée par register.
local function windowSize(): Vector2
	local size = hostSize()
	if PageManager.touch then
		return Vector2.new(size.X - TOUCH_SIDE_MARGIN * 2, size.Y - TOUCH_TOP - TOUCH_BOTTOM)
	end
	return Vector2.new(math.min(size.X * 0.62, WINDOW_MAX.X), math.min(size.Y * 0.72, WINDOW_MAX.Y))
end

local function hasRibbon(id: string?): boolean
	for _, ribbon in ribbons do
		if ribbon.id == id then
			return true
		end
	end
	return false
end

-- Largeur utile (en pixels) de la page ouverte : fenêtre moins marges, rubans et barre de défilement.
function PageManager.contentWidth(): number
	local rail = if PageManager.touch and hasRibbon(current) then RAIL_WIDTH else 0
	return math.max(200, windowSize().X - rail - CONTENT_PADDING * 2 - SCROLLBAR)
end

-- Pages du livre, dans l'ordre des rubans. À appeler avant `register`.
function PageManager.setRibbons(list: { Ribbon })
	ribbons = list
end

-- Hauteur visible (en pixels) du contenu d'une page, sans défilement.
function PageManager.contentHeight(): number
	return math.max(120, windowSize().Y - HEADER_HEIGHT - CONTENT_PADDING * 2)
end

-- Ligne à hauteur minimale qui grandit avec son texte (tactile : polices plus grandes, retours à la
-- ligne plus nombreux). Le texte garde la hauteur d'origine comme minimum et reste centré.
function PageManager.growRow(line: Frame, label: TextLabel)
	if not PageManager.touch then
		return
	end
	local minimum = line.Size.Y.Offset
	line.AutomaticSize = Enum.AutomaticSize.Y
	label.AutomaticSize = Enum.AutomaticSize.Y
	label.Size = UDim2.new(label.Size.X.Scale, label.Size.X.Offset, 0, minimum)
	label.TextYAlignment = Enum.TextYAlignment.Center
end

-- Réglage « réduire les mouvements » du jeu ; celui de Roblox s'ajoute.
function PageManager.setAnimations(enabled: boolean)
	OpeningFlow.animationsEnabled = enabled
end

local animationsActive = OpeningFlow.animationsActive
PageManager.animationsActive = animationsActive
PressFeedback.canAnimate = animationsActive

-- Retour visuel au toucher : voir PressFeedback (règles : pas de recul dans une liste, bouton inactif sans
-- réaction, glissement = annulation).
function PageManager.addPressFeedback(button: GuiButton)
	PressFeedback.attach(button)
end

-- Marque un bouton comme inactif (grisé, action impossible) : il ne donne plus le retour d'un bouton utilisable.
function PageManager.setInactive(button: GuiButton, inactive: boolean)
	button:SetAttribute("Inactive", if inactive then true else nil)
end

export type StateKind = "empty" | "loading" | "error"

local STATE_GLYPH: { [StateKind]: string } = { empty = "–", loading = "…", error = "!" }

-- Carte d'état commune à toutes les pages : une pastille, un titre, une indication facultative.
-- « vide » : rien à montrer ; « chargement » : données pas encore reçues ; « erreur » : indisponible.
-- Aucun texte ici : l'appelant passe des textes de Strings.
function PageManager.stateCard(
	parent: Instance,
	kind: StateKind,
	title: string,
	hint: string?,
	order: number?
): Frame
	local card = Theme.frame(parent, Theme.colors.panelAlt, UDim2.fromScale(1, 0))
	card.Name = "StateCard"
	card.AutomaticSize = Enum.AutomaticSize.Y
	card.LayoutOrder = order or 1
	Theme.corner(card, 10)
	Theme.padding(card, STATE_PADDING)
	local layout = Theme.listLayout(card, 8)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center

	local badgeColor = if kind == "error" then Theme.colors.bad else Theme.colors.accent
	local badge = Theme.frame(card, badgeColor, UDim2.fromOffset(STATE_BADGE, STATE_BADGE))
	badge.LayoutOrder = 1
	Theme.corner(badge, STATE_BADGE // 2)
	local glyph = Theme.label(badge, STATE_GLYPH[kind], 26, Theme.colors.cream)
	glyph.Font = Theme.fonts.title
	glyph.Size = UDim2.fromScale(1, 1)
	glyph.AutomaticSize = Enum.AutomaticSize.None
	glyph.TextXAlignment = Enum.TextXAlignment.Center
	glyph.TextYAlignment = Enum.TextYAlignment.Center

	local heading = Theme.label(card, title, 18, Theme.colors.text)
	heading.Font = Theme.fonts.title
	heading.TextXAlignment = Enum.TextXAlignment.Center
	heading.LayoutOrder = 2
	if hint ~= nil and hint ~= "" then
		-- L'encre (contraste 10 : 1 sur papier foncé) et non le texte atténué (3 : 1) : le conseil sert à agir.
		local detail = Theme.label(card, hint, 15, Theme.colors.text)
		detail.TextXAlignment = Enum.TextXAlignment.Center
		detail.LayoutOrder = 3
	end
	return card
end

-- Rubans du livre : un signet par page du joueur. La page ouverte a son ruban à l'encre, plus long.
local function buildRibbons(window: Frame, id: string, touch: boolean)
	local rail = Instance.new("Frame")
	rail.Name = "Rubans"
	rail.BackgroundColor3 = Theme.colors.panelAlt
	rail.BackgroundTransparency = if touch then 0 else 1
	rail.BorderSizePixel = 0
	rail.Size = UDim2.new(0, RAIL_WIDTH, 1, 0)
	-- Ordinateur : les signets dépassent de la tranche, hors de la fenêtre.
	rail.Position = UDim2.fromOffset(if touch then 0 else -RIBBON, 0)
	rail.ZIndex = if touch then 3 else 0
	rail.Parent = window
	if touch then
		-- Tranche dorée mate.
		local edge = Theme.frame(rail, Theme.colors.stroke, UDim2.new(0, 1.5, 1, 0))
		edge.AnchorPoint = Vector2.new(1, 0)
		edge.Position = UDim2.fromScale(1, 0)
	end
	local height = #ribbons * RIBBON + (#ribbons - 1) * RIBBON_GAP
	for index, ribbon in ribbons do
		local active = ribbon.id == id
		local color = if active then Theme.colors.text else Theme.colors.panelAlt
		local button = Instance.new("TextButton")
		button.Name = "Ruban_" .. ribbon.id
		button.Text = ""
		button.AutoButtonColor = false
		button.BackgroundColor3 = color
		button.BorderSizePixel = 0
		button.Size = UDim2.fromOffset(if active and touch then RIBBON + 8 else RIBBON, RIBBON)
		local y = (index - 1) * (RIBBON + RIBBON_GAP)
		button.Position = if touch
			then UDim2.new(0, 0, 0.5, y - height / 2)
			else UDim2.fromOffset(0, HEADER_HEIGHT + y)
		button.ZIndex = 4
		button.Parent = rail
		Theme.corner(button, 6)
		if not touch and not active then
			Theme.stroke(button, Theme.colors.stroke, 1)
		end
		LineArt.icon(
			button,
			ribbon.icon,
			24,
			if active then Theme.colors.cream else Theme.colors.muted
		)
		button.Activated:Connect(function()
			if ribbon.id ~= id then
				PageManager.open(ribbon.id)
			end
		end)
		PageManager.addPressFeedback(button)
	end
end

function PageManager.register(
	gui: ScreenGui,
	id: string,
	titleKey: string,
	build: (content: ScrollingFrame) -> ()
)
	if overlay == nil then
		local back = Instance.new("TextButton")
		back.Name = "PageBackdrop"
		back.Text = ""
		back.AutoButtonColor = false
		back.BackgroundColor3 = Theme.colors.backdrop
		back.BackgroundTransparency = BACKDROP_REST
		back.BorderSizePixel = 0
		back.Size = UDim2.fromScale(1, 1)
		back.Visible = false
		back.Active = true
		back.ZIndex = 1
		back.Parent = gui
		overlay = back
		host = gui
	end
	local backdrop = overlay :: GuiObject

	-- Sur tactile : la fenêtre remplit l'écran entre les marges, donc elle ne dépasse jamais.
	local touch = PageManager.touch
	local reveal = PageReveal.wrap(backdrop, id)
	local window = Theme.frame(
		reveal.holder,
		Theme.colors.panel,
		if touch
			then UDim2.new(1, -TOUCH_SIDE_MARGIN * 2, 1, -(TOUCH_TOP + TOUCH_BOTTOM))
			else UDim2.fromScale(0.62, 0.72)
	)
	window.AnchorPoint = if touch then Vector2.new(0.5, 0) else Vector2.new(0.5, 0.5)
	window.Position = if touch then UDim2.new(0.5, 0, 0, TOUCH_TOP) else UDim2.fromScale(0.5, 0.45)
	reveal.clip.Visible = false
	window.Name = id
	-- Un clic sur la page ne traverse pas vers le voile.
	window.Active = true
	Theme.corner(window, if touch then 0 else 12)
	Theme.stroke(window)
	local constraint = Instance.new("UISizeConstraint")
	constraint.MinSize = if touch then Vector2.new(240, 200) else Vector2.new(320, 260)
	constraint.MaxSize = if touch then Vector2.new(math.huge, math.huge) else WINDOW_MAX
	constraint.Parent = window

	local railWidth = 0
	if hasRibbon(id) then
		buildRibbons(window, id, touch)
		railWidth = if touch then RAIL_WIDTH else 0
	end

	-- La fêlure court du coin haut droit, sous le titre et la croix ; une seule par écran.
	local crack = Crack.attach(window, Vector2.new(1, 0), CRACK_SIZE, false)
	crack.show(false)

	local header = Theme.frame(window, nil, UDim2.new(1, -railWidth, 0, HEADER_BAR))
	header.Name = "EnTete"
	header.BackgroundTransparency = 1
	header.Position = UDim2.fromOffset(railWidth, 0)
	header.ZIndex = 2
	local title = Theme.title(header, Strings.get(titleKey))
	title.TextSize = 24
	title.Position = UDim2.fromOffset(16, 0)
	title.Size = UDim2.new(1, -76, 1, 0)
	title.AutomaticSize = Enum.AutomaticSize.None
	title.TextYAlignment = Enum.TextYAlignment.Center
	title.ZIndex = 3
	-- Filet d'or mat sous le titre.
	local filet = Theme.frame(header, Theme.colors.stroke, UDim2.new(1, -32, 0, 1))
	filet.Position = UDim2.new(0, 16, 1, 2)
	filet.ZIndex = 2

	local close = Instance.new("TextButton")
	close.Name = "Fermer"
	close.Text = ""
	close.AutoButtonColor = false
	close.BackgroundColor3 = Theme.colors.panel
	close.BorderSizePixel = 0
	close.Size = UDim2.fromOffset(Theme.touchSize, Theme.touchSize)
	close.AnchorPoint = Vector2.new(1, 0.5)
	close.Position = UDim2.new(1, -8, 0.5, 0)
	close.ZIndex = 4
	close.Parent = header
	Theme.corner(close, Theme.touchSize // 2)
	LineArt.icon(close, "close", 24, Theme.colors.text, 2.2)
	close.Activated:Connect(function()
		PageManager.close()
	end)
	PageManager.addPressFeedback(close)

	local content = Instance.new("ScrollingFrame")
	content.BackgroundTransparency = 1
	content.BorderSizePixel = 0
	content.Position = UDim2.fromOffset(railWidth, HEADER_HEIGHT)
	content.Size = UDim2.new(1, -railWidth, 1, -HEADER_HEIGHT)
	content.CanvasSize = UDim2.fromScale(0, 0)
	content.AutomaticCanvasSize = Enum.AutomaticSize.Y
	content.ScrollBarThickness = if touch then SCROLLBAR else 6
	content.ScrollBarImageColor3 = Theme.colors.muted
	content.ScrollingDirection = Enum.ScrollingDirection.Y
	content.ZIndex = 2
	content.Parent = window
	Theme.padding(content, CONTENT_PADDING)
	Theme.listLayout(content, 8)

	local scale = Instance.new("UIScale")
	scale.Scale = 1
	scale.Parent = window
	local stroke = window:FindFirstChildOfClass("UIStroke")
	rests[id] = {
		window = window,
		scale = scale,
		position = window.Position,
		bgTransparency = window.BackgroundTransparency,
		stroke = stroke,
		strokeTransparency = if stroke then stroke.Transparency else 0,
		reveal = reveal,
		crack = crack,
	}

	pages[id] = { id = id, titleKey = titleKey, build = build }
	contents[id] = content
	frames[id] = reveal.clip
end

-- Remet une fenêtre (et le fond) exactement à leurs valeurs d'origine.
local function restore(rest: Rest)
	rest.window.Position = rest.position
	rest.window.BackgroundTransparency = rest.bgTransparency
	rest.scale.Scale = 1
	rest.reveal.rest()
	if rest.stroke ~= nil then
		rest.stroke.Transparency = rest.strokeTransparency
	end
end

-- Annule les tweens en cours et garantit les états finaux (valeurs d'origine partout).
local function settle()
	animationToken += 1
	if stopOpening ~= nil then
		stopOpening()
		stopOpening = nil
	end
	for _, connection in activeConnections do
		connection:Disconnect()
	end
	table.clear(activeConnections)
	for _, tween in activeTweens do
		tween:Cancel()
	end
	table.clear(activeTweens)
	for _, rest in rests do
		restore(rest)
	end
	if overlay ~= nil then
		overlay.BackgroundTransparency = BACKDROP_REST
	end
end

local function play(instance: Instance, duration: number, goal: { [string]: any }): Tween
	local tween = TweenService:Create(
		instance,
		TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		goal
	)
	table.insert(activeTweens, tween)
	tween:Play()
	return tween
end

-- Fermeture : la fenêtre glisse et s'efface.
local function animateClose(rest: Rest): Tween
	if rest.stroke ~= nil then
		play(rest.stroke, CLOSE_TIME, { Transparency = 1 })
	end
	play(rest.scale, CLOSE_TIME, { Scale = START_SCALE })
	return play(rest.window, CLOSE_TIME, {
		BackgroundTransparency = 1,
		Position = rest.position + UDim2.fromOffset(0, SLIDE_PX),
	})
end

-- Redessine la page ouverte (appelé à chaque changement d'état).
function PageManager.refresh()
	local id = current
	if id == nil then
		return
	end
	local content = contents[id]
	Theme.clear(content)
	-- Une page qui range son contenu dans ses propres listes défilantes coupe le défilement de la page
	-- (pas de défilement imbriqué) ; la page suivante repart avec le défilement actif.
	content.ScrollingEnabled = true
	pages[id].build(content)
	for _, descendant in content:GetDescendants() do
		if descendant:IsA("GuiButton") then
			PageManager.addPressFeedback(descendant)
		end
	end
end

function PageManager.open(id: string)
	if pages[id] == nil then
		return
	end
	local backdrop = overlay :: GuiObject
	local switching = current ~= nil
	settle()
	current = id
	for pageId, frame in frames do
		if pageId ~= id then
			frame.Visible = false
		end
		rests[pageId].crack.show(pageId == id)
	end
	PageManager.refresh()
	stopOpening = OpeningFlow.start(
		id,
		{
			backdrop = backdrop,
			reveal = rests[id].reveal,
			rest = BACKDROP_REST,
			switching = switching,
		}
	)
	for _, callback in listeners do
		callback(id)
	end
end

function PageManager.close()
	local previous = current
	local backdrop = overlay
	settle()
	current = nil
	if previous ~= nil then
		OpeningFlow.finish()
	end
	local hide = function()
		for pageId, frame in frames do
			frame.Visible = false
			rests[pageId].crack.show(false)
		end
		if backdrop ~= nil then
			backdrop.Visible = false
		end
	end
	if previous ~= nil and backdrop ~= nil and backdrop.Visible and animationsActive() then
		local token = animationToken
		play(backdrop, CLOSE_TIME, { BackgroundTransparency = 1 })
		local tween = animateClose(rests[previous])
		table.insert(
			activeConnections,
			tween.Completed:Connect(function(state: Enum.PlaybackState)
				if token ~= animationToken or state ~= Enum.PlaybackState.Completed then
					return
				end
				settle()
				hide()
			end)
		)
	else
		hide()
	end
	for _, callback in listeners do
		callback(nil)
	end
end

function PageManager.toggle(id: string)
	if current == id then
		PageManager.close()
	else
		PageManager.open(id)
	end
end

return PageManager
