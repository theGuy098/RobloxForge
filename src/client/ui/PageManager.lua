--!strict
-- Pages plein écran partagées (inventaire, personnage, classes, test) : une seule page ouverte à la fois,
-- ouverture par bouton ou raccourci clavier, fermeture par la croix ou en rappuyant sur le raccourci.

local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Strings = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").data.Strings)
local Theme = require(script.Parent.Theme)

export type Page = {
	id: string,
	titleKey: string,
	build: (content: ScrollingFrame) -> (),
	refresh: (() -> ())?,
}

local PageManager = {}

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
local listeners: { (id: string?) -> () } = {}

function PageManager.onChange(callback: (id: string?) -> ())
	table.insert(listeners, callback)
end

function PageManager.current(): string?
	return current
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
	end
	local backdrop = overlay :: GuiObject

	-- Sur tactile : presque plein écran, sous la barre de menu (en haut à droite).
	local touch = UserInputService.TouchEnabled
	local window = Theme.frame(
		backdrop,
		Theme.colors.panel,
		if touch then UDim2.fromScale(0.94, 0.8) else UDim2.fromScale(0.62, 0.72)
	)
	window.AnchorPoint = Vector2.new(0.5, 0.5)
	window.Position = if touch then UDim2.new(0.5, 0, 0.5, 32) else UDim2.fromScale(0.5, 0.45)
	window.Visible = false
	window.Name = id
	Theme.corner(window, 12)
	Theme.stroke(window)
	local constraint = Instance.new("UISizeConstraint")
	constraint.MinSize = if touch then Vector2.new(240, 200) else Vector2.new(320, 260)
	constraint.MaxSize = Vector2.new(820, 640)
	constraint.Parent = window

	local header = Theme.frame(window, Theme.colors.panelAlt, UDim2.new(1, 0, 0, 46))
	Theme.corner(header, 12)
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

	local content = Instance.new("ScrollingFrame")
	content.BackgroundTransparency = 1
	content.BorderSizePixel = 0
	content.Position = UDim2.fromOffset(0, 54)
	content.Size = UDim2.new(1, 0, 1, -54)
	content.CanvasSize = UDim2.fromScale(0, 0)
	content.AutomaticCanvasSize = Enum.AutomaticSize.Y
	content.ScrollBarThickness = 6
	content.Parent = window
	Theme.padding(content, 14)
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

local function animationsActive(): boolean
	return PageManager.animationsEnabled and not GuiService.ReducedMotionEnabled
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

-- Fenêtre : transparence, échelle et glissement entre l'état « caché » et l'état d'origine.
local function animateWindow(rest: Rest, opening: boolean, duration: number): Tween
	local hiddenPosition = rest.position + UDim2.fromOffset(0, SLIDE_PX)
	if opening then
		rest.window.BackgroundTransparency = 1
		rest.window.Position = hiddenPosition
		rest.scale.Scale = START_SCALE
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
	play(rest.scale, duration, { Scale = if opening then 1 else START_SCALE })
	return play(rest.window, duration, {
		BackgroundTransparency = if opening then rest.bgTransparency else 1,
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
	pages[id].build(content)
end

function PageManager.open(id: string)
	if pages[id] == nil then
		return
	end
	local backdrop = overlay :: GuiObject
	local wasVisible = backdrop.Visible
	settle()
	current = id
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
end

function PageManager.toggle(id: string)
	if current == id then
		PageManager.close()
	else
		PageManager.open(id)
	end
end

return PageManager
