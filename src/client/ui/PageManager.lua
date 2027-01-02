--!strict
-- Pages plein écran partagées (inventaire, personnage, classes, test) : une seule page ouverte à la fois,
-- ouverture par bouton ou raccourci clavier, fermeture par la croix ou en rappuyant sur le raccourci.
--
-- Une ouverture passe par le « portier » (setGate) s'il existe : InterfaceGestures y joue le geste du corps, puis
-- laisse la page prendre la place de l'objet tenu (`origin`, en pixels de l'écran entier). Sans portier, la page
-- s'ouvre tout de suite, comme avant.

local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Strings = require(Shared.data.Strings)
local GestureTimeline = require(Shared.logic.GestureTimeline)
local PressFeedback = require(script.Parent.PressFeedback)
local Theme = require(script.Parent.Theme)

export type Page = {
	id: string,
	titleKey: string,
	build: (content: ScrollingFrame) -> (),
	refresh: (() -> ())?,
}

-- Rectangle de l'écran entier (barre du haut comprise), comme Camera:WorldToViewportPoint.
export type Rect = { x: number, y: number, w: number, h: number }

export type Gate = {
	-- Appelle `proceed` une seule fois quand l'interface peut s'afficher ; ne l'appelle pas si l'ouverture est annulée.
	open: (id: string, proceed: (origin: Rect?) -> ()) -> (),
	closed: (id: string) -> (),
}

local PageManager = {}

-- Appareil tactile (paysage : 667×375 au minimum). Exposé pour que les pages adaptent leurs tailles.
PageManager.touch = UserInputService.TouchEnabled

-- Sur tactile, une page occupe tout l'écran d'interface (le HUD passe derrière) : aucune marge.
local TOUCH_SIDE_MARGIN = 0
local TOUCH_TOP = 0
local TOUCH_BOTTOM = 0
local HEADER_HEIGHT = 54
local CONTENT_PADDING = 14
local SCROLLBAR = 8
local WINDOW_MAX = Vector2.new(820, 640)

-- Carte d'état (vide, chargement, erreur) : pastille et espacements en pixels.
local STATE_BADGE = 44
local STATE_PADDING = 14

-- Animation d'ouverture/fermeture « parchemin » ; désactivable (et coupée si le mouvement réduit est actif).
PageManager.animationsEnabled = true

local OPEN_TIME = 0.22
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
	-- Place de l'objet dont la page est sortie : elle y retourne en se fermant.
	origin: Rect?,
}

local rests: { [string]: Rest } = {}
local activeTweens: { Tween } = {}
local activeConnections: { RBXScriptConnection } = {}
local animationToken = 0

local pages: { [string]: Page } = {}
local contents: { [string]: ScrollingFrame } = {}
local frames: { [string]: Frame } = {}
local current: string? = nil
local overlay: GuiObject? = nil
local host: ScreenGui? = nil
local listeners: { (id: string?) -> () } = {}
local captured: string? = nil
local dismissCaptured: (() -> ())? = nil
-- Scène en cours (lock) : aucune page ne s'ouvre et le combat ne lit rien.
local locked: string? = nil
local gate: Gate? = nil

function PageManager.onChange(callback: (id: string?) -> ())
	table.insert(listeners, callback)
end

-- Interface ouverte : une page, ou ce qui a pris l'écran avec capture() (menu en rond, carte). Tant que cette
-- fonction ne renvoie pas nil, la souris est libre et le combat ne lit pas les clics.
function PageManager.current(): string?
	return current or captured or locked
end

-- Ferme ce qui est ouvert puis tient l'écran jusqu'à `unlock` : une scène n'est pas une page.
function PageManager.lock(name: string)
	PageManager.dismissCaptured()
	if current ~= nil then
		PageManager.close()
	end
	locked = name
end

function PageManager.unlock(name: string)
	if locked == name then
		locked = nil
	end
end

function PageManager.locked(): boolean
	return locked ~= nil
end

-- Page réellement ouverte, sans compter les captures.
function PageManager.page(): string?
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

-- Largeur utile (en pixels) d'une page : fenêtre moins marges et barre de défilement.
function PageManager.contentWidth(): number
	return math.max(200, windowSize().X - CONTENT_PADDING * 2 - SCROLLBAR)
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

local function animationsActive(): boolean
	return PageManager.animationsEnabled and not GuiService.ReducedMotionEnabled
end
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
	Theme.stroke(card, Theme.colors.stroke, 1.5)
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

-- Réserve l'écran pour une interface qui n'est pas une page. `onDismiss` la ferme (coup reçu, Échap, page ouverte).
-- `release` ne rend que sa propre réservation.
function PageManager.capture(name: string, onDismiss: (() -> ())?)
	if captured ~= nil and captured ~= name then
		PageManager.dismissCaptured()
	end
	captured = name
	dismissCaptured = onDismiss
end

function PageManager.release(name: string)
	if captured == name then
		captured = nil
		dismissCaptured = nil
	end
end

function PageManager.dismissCaptured()
	local callback = dismissCaptured
	captured = nil
	dismissCaptured = nil
	if callback ~= nil then
		callback()
	end
end

-- Vrai si une page ou une fenêtre venue d'elle-même occupe l'écran.
function PageManager.occupied(): boolean
	return PageManager.current() ~= nil or captured ~= nil
end

-- Appelle `callback` quand plus rien n'occupe l'écran : une fenêtre qui arrive d'elle-même attend son tour.
function PageManager.whenFree(callback: () -> ())
	task.spawn(function()
		-- Une autre fenêtre venue d'elle-même compte aussi : sinon la seconde fermerait la première.
		while PageManager.occupied() do
			task.wait(0.5)
		end
		callback()
	end)
end

-- Range tout ce qui est ouvert : page, carte, menu en rond.
function PageManager.dismiss()
	PageManager.dismissCaptured()
	if current ~= nil then
		PageManager.close()
	end
end

function PageManager.setGate(value: Gate?)
	gate = value
end

-- Fait passer une ouverture par le portier ; sert aussi aux interfaces hors des pages (la carte).
function PageManager.request(id: string, proceed: (origin: Rect?) -> ())
	local guard = gate
	if guard == nil then
		proceed(nil)
		return
	end
	guard.open(id, proceed)
end

-- À appeler quand une interface ouverte avec request() se ferme.
function PageManager.finished(id: string)
	if gate ~= nil then
		gate.closed(id)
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
		back.BackgroundTransparency = 0.45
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

	-- Sur tactile : la fenêtre remplit l'écran entre les marges (poignée du menu à droite, barre du haut),
	-- donc elle ne dépasse jamais l'écran, quelle que soit sa taille.
	local touch = PageManager.touch
	local window = Theme.frame(
		backdrop,
		Theme.colors.panel,
		if touch
			then UDim2.new(1, -TOUCH_SIDE_MARGIN * 2, 1, -(TOUCH_TOP + TOUCH_BOTTOM))
			else UDim2.fromScale(0.62, 0.72)
	)
	window.AnchorPoint = if touch then Vector2.new(0.5, 0) else Vector2.new(0.5, 0.5)
	window.Position = if touch then UDim2.new(0.5, 0, 0, TOUCH_TOP) else UDim2.fromScale(0.5, 0.45)
	window.Visible = false
	window.Name = id
	Theme.corner(window, if touch then 0 else 12)
	Theme.stroke(window)
	local constraint = Instance.new("UISizeConstraint")
	constraint.MinSize = if touch then Vector2.new(240, 200) else Vector2.new(320, 260)
	constraint.MaxSize = if touch then Vector2.new(math.huge, math.huge) else WINDOW_MAX
	constraint.Parent = window

	local header = Theme.frame(window, Theme.colors.panelAlt, UDim2.new(1, 0, 0, 46))
	-- Plein écran tactile : la fenêtre est carrée, l'en-tête aussi (sinon ses coins laissent voir le fond).
	Theme.corner(header, if touch then 0 else 12)
	-- Tranche dorée mate du livre d'ivoire, sous l'en-tête.
	local edge = Theme.frame(header, Theme.colors.trim, UDim2.new(1, 0, 0, 2))
	edge.AnchorPoint = Vector2.new(0, 1)
	edge.Position = UDim2.fromScale(0, 1)
	local title = Theme.title(header, Strings.get(titleKey))
	title.Position = UDim2.fromOffset(16, 0)
	title.Size = UDim2.new(1, -70, 1, 0)
	title.AutomaticSize = Enum.AutomaticSize.None
	title.TextYAlignment = Enum.TextYAlignment.Center
	local close = Theme.button(
		header,
		"X",
		Theme.colors.bad,
		UDim2.fromOffset(Theme.touchSize, Theme.touchSize)
	)
	close.AnchorPoint = Vector2.new(1, 0.5)
	close.Position = UDim2.new(1, -8, 0.5, 0)
	close.Activated:Connect(function()
		PageManager.close()
	end)
	PageManager.addPressFeedback(close)

	local content = Instance.new("ScrollingFrame")
	content.BackgroundTransparency = 1
	content.BorderSizePixel = 0
	content.Position = UDim2.fromOffset(0, HEADER_HEIGHT)
	content.Size = UDim2.new(1, 0, 1, -HEADER_HEIGHT)
	content.CanvasSize = UDim2.fromScale(0, 0)
	content.AutomaticCanvasSize = Enum.AutomaticSize.Y
	content.ScrollBarThickness = if touch then SCROLLBAR else 6
	content.ScrollingDirection = Enum.ScrollingDirection.Y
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
	}

	pages[id] = { id = id, titleKey = titleKey, build = build }
	contents[id] = content
	frames[id] = window
end

-- Remet une fenêtre (et le fond) exactement à leurs valeurs d'origine.
local function restore(rest: Rest)
	rest.window.Position = rest.position
	rest.window.BackgroundTransparency = rest.bgTransparency
	rest.scale.Scale = 1
	if rest.stroke ~= nil then
		rest.stroke.Transparency = rest.strokeTransparency
	end
end

-- Annule les tweens en cours et garantit les états finaux (valeurs d'origine partout).
local function settle()
	animationToken += 1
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

-- Position et échelle d'une fenêtre qui couvre exactement `origin` (place de l'objet tenu).
local function placeOver(rest: Rest, origin: Rect): (UDim2, number)
	local parent = rest.window.Parent :: GuiObject
	local size = rest.window.AbsoluteSize / math.max(rest.scale.Scale, 0.01)
	local at = GestureTimeline.cover(
		{ w = math.max(size.X, 1), h = math.max(size.Y, 1) },
		origin,
		parent.AbsolutePosition.X,
		-- AbsolutePosition part du bas de la barre de Roblox ; `origin` part du haut de l'écran.
		parent.AbsolutePosition.Y + GuiService:GetGuiInset().Y
	)
	return UDim2.fromOffset(at.x, at.y), at.scale
end

-- Fenêtre : transparence, échelle et glissement entre l'état « caché » et l'état d'origine.
local function animateWindow(rest: Rest, opening: boolean, duration: number): Tween
	local hiddenPosition = rest.position + UDim2.fromOffset(0, SLIDE_PX)
	local hiddenScale = START_SCALE
	local hiddenTransparency = 1
	local origin = rest.origin
	if origin ~= nil then
		-- Sortie d'un objet : la page est déjà opaque, elle grandit depuis lui.
		hiddenPosition, hiddenScale = placeOver(rest, origin)
		hiddenTransparency = rest.bgTransparency
	end
	if opening then
		rest.window.BackgroundTransparency = hiddenTransparency
		rest.window.Position = hiddenPosition
		rest.scale.Scale = hiddenScale
		if rest.stroke ~= nil then
			rest.stroke.Transparency = 1
		end
	end
	if rest.stroke ~= nil then
		play(
			rest.stroke,
			duration,
			{ Transparency = if opening then rest.strokeTransparency else 1 }
		)
	end
	play(rest.scale, duration, { Scale = if opening then 1 else hiddenScale })
	return play(rest.window, duration, {
		BackgroundTransparency = if opening then rest.bgTransparency else hiddenTransparency,
		Position = if opening then rest.position else hiddenPosition,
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

local function show(id: string, origin: Rect?)
	local backdrop = overlay :: GuiObject
	local wasVisible = backdrop.Visible
	settle()
	current = id
	rests[id].origin = origin
	for pageId, frame in frames do
		frame.Visible = pageId == id
	end
	backdrop.Visible = true
	if animationsActive() then
		if not wasVisible then
			backdrop.BackgroundTransparency = 1
			play(backdrop, OPEN_TIME, { BackgroundTransparency = BACKDROP_REST })
		end
		animateWindow(rests[id], true, OPEN_TIME)
	end
	PageManager.refresh()
	for _, callback in listeners do
		callback(id)
	end
end

-- Ouvre une page. Passer d'une page à une autre est immédiat : la main tient déjà quelque chose.
function PageManager.open(id: string)
	if pages[id] == nil or locked ~= nil then
		return
	end
	PageManager.dismissCaptured()
	if current ~= nil then
		show(id, nil)
		return
	end
	PageManager.request(id, function(origin: Rect?)
		show(id, origin)
	end)
end

function PageManager.close()
	local previous = current
	local backdrop = overlay
	settle()
	current = nil
	local hide = function()
		for _, frame in frames do
			frame.Visible = false
		end
		if backdrop ~= nil then
			backdrop.Visible = false
		end
	end
	if previous ~= nil and backdrop ~= nil and backdrop.Visible and animationsActive() then
		local token = animationToken
		play(backdrop, CLOSE_TIME, { BackgroundTransparency = 1 })
		local tween = animateWindow(rests[previous], false, CLOSE_TIME)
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
	if previous ~= nil then
		PageManager.finished(previous)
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
