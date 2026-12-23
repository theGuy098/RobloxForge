--!strict
-- Le menu de la marque (plan §10.1, §20.4) : le personnage lève la main, la marque s'allume et les boutons
-- s'ouvrent en rond autour d'elle. Sur téléphone, le rond part de la main puis se pose sous le pouce droit ;
-- sur ordinateur, il reste autour de la main. Toucher ailleurs, ou la marque, referme.
-- La géométrie est dans logic/RadialMenu, le minutage dans logic/GesturePlan ; les entrées viennent de Hud.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GesturePlan = require(Shared.logic.GesturePlan)
local HudLayout = require(Shared.logic.HudLayout)
local RadialMenu = require(Shared.logic.RadialMenu)
local LineArt = require(script.Parent.LineArt)
local MarkGlyph = require(script.Parent.MarkGlyph)
local OpeningFlow = require(script.Parent.OpeningFlow)
local PageManager = require(script.Parent.PageManager)
local Theme = require(script.Parent.Theme)
local TouchMode = require(script.Parent.TouchMode)
local UiText = require(script.Parent.UiText)

local MarkMenu = {}

export type Entry = {
	id: string,
	textKey: string,
	icon: string,
	-- Touche affichée à côté du nom, sur ordinateur.
	shortcut: string?,
	-- Bouton montré seulement si cette fonction répond vrai.
	visible: (() -> boolean)?,
	action: () -> (),
}

local VEIL = 0.5 -- transparence du voile de nuit derrière le rond
local GLYPH_TOUCH, GLYPH_MOUSE = 92, 124 -- px : la marque au centre
local ICON_SHARE = 0.5 -- part du bouton prise par l'icône
local POP = 0.16 -- s : apparition d'un bouton
local CLOSE_TIME = 0.12 -- s
local LABEL_SIZE = 17

local gui: ScreenGui? = nil
local entries: { Entry } = {}
local level: () -> number = function()
	return 1
end
local stage: TextButton? = nil
local loop: RBXScriptConnection? = nil
local opened = false
local listeners: { (open: boolean) -> () } = {}
local finishOpening: (() -> ())? = nil

function MarkMenu.onChange(callback: (open: boolean) -> ())
	table.insert(listeners, callback)
end

function MarkMenu.isOpen(): boolean
	return opened
end

local function stopLoop()
	if loop ~= nil then
		loop:Disconnect()
		loop = nil
	end
	finishOpening = nil
end

function MarkMenu.close()
	if not opened then
		return
	end
	opened = false
	stopLoop()
	Players.LocalPlayer:SetAttribute(HudLayout.DRAWER_ATTRIBUTE, false)
	OpeningFlow.finish()
	local old = stage
	stage = nil
	if old ~= nil then
		if OpeningFlow.animationsActive() then
			-- Fondu bref du voile et des boutons ; le menu ne répond déjà plus.
			old.Interactable = false
			local started = os.clock()
			local scale = Instance.new("UIScale")
			scale.Parent = old:FindFirstChild("Rond")
			local connection: RBXScriptConnection? = nil
			connection = RunService.RenderStepped:Connect(function()
				local a = math.min(1, (os.clock() - started) / CLOSE_TIME)
				old.BackgroundTransparency = VEIL + (1 - VEIL) * a
				scale.Scale = 1 - 0.25 * a
				if a >= 1 and connection ~= nil then
					connection:Disconnect()
					old:Destroy()
				end
			end)
		else
			old:Destroy()
		end
	end
	for _, callback in listeners do
		callback(false)
	end
end

type Petal = { button: TextButton, label: TextLabel, scale: UIScale, slot: RadialMenu.Slot }

local function petal(
	parent: Frame,
	entry: Entry,
	layout: RadialMenu.Layout,
	slot: RadialMenu.Slot
): Petal
	local button = Instance.new("TextButton")
	button.Name = "Petale_" .. entry.id
	button.Text = ""
	button.AutoButtonColor = false
	button.BackgroundColor3 = Theme.colors.panel
	button.BorderSizePixel = 0
	button.AnchorPoint = Vector2.new(0.5, 0.5)
	button.Size = UDim2.fromOffset(layout.button, layout.button)
	button.ZIndex = 3
	button.Parent = parent
	Theme.corner(button, layout.button // 2)
	Theme.stroke(button, Theme.colors.stroke, 1.5)
	local scale = Instance.new("UIScale")
	scale.Parent = button
	LineArt.icon(button, entry.icon, math.floor(layout.button * ICON_SHARE), Theme.colors.text)

	local text = UiText.get(entry.textKey)
	if entry.shortcut ~= nil then
		text ..= `  {entry.shortcut}`
	end
	local label = Theme.label(parent, text, LABEL_SIZE, Theme.colors.cream)
	label.Font = Theme.fonts.title
	label.Name = "Nom_" .. entry.id
	label.AutomaticSize = Enum.AutomaticSize.None
	label.Size = UDim2.fromOffset(RadialMenu.LABEL_WIDTH, RadialMenu.LABEL_HEIGHT)
	label.AnchorPoint = Vector2.new(if slot.side > 0 then 0 else 1, 0.5)
	label.TextXAlignment = if slot.side > 0
		then Enum.TextXAlignment.Left
		else Enum.TextXAlignment.Right
	label.TextWrapped = false
	label.TextStrokeColor3 = Theme.colors.night
	label.TextStrokeTransparency = 0.35
	label.ZIndex = 3
	button.Activated:Connect(function()
		MarkMenu.close()
		entry.action()
	end)
	PageManager.addPressFeedback(button)
	return { button = button, label = label, scale = scale, slot = slot }
end

function MarkMenu.open()
	local host = gui
	if opened or host == nil then
		return
	end
	opened = true
	Players.LocalPlayer:SetAttribute(HudLayout.DRAWER_ATTRIBUTE, true)
	local touch = TouchMode.isTouch()
	local moving = OpeningFlow.animationsActive()
	local plan = OpeningFlow.plan("menu", false)

	local shown: { Entry } = {}
	for _, entry in entries do
		if entry.visible == nil or entry.visible() then
			table.insert(shown, entry)
		end
	end

	local veil = Instance.new("TextButton")
	veil.Name = "MenuMarque"
	veil.Text = ""
	veil.AutoButtonColor = false
	veil.BackgroundColor3 = Theme.colors.night
	veil.BackgroundTransparency = 1
	veil.BorderSizePixel = 0
	veil.Size = UDim2.fromScale(1, 1)
	veil.ZIndex = 1
	veil.Parent = host
	stage = veil

	local size = host.AbsoluteSize
	local presenter = OpeningFlow.presenter
	local hand = if presenter ~= nil then presenter.origin() else nil
	local layout = RadialMenu.layout(
		#shown,
		size.X,
		size.Y,
		touch,
		if hand ~= nil then hand.X else nil,
		if hand ~= nil then hand.Y else nil
	)
	local target = Vector2.new(layout.cx, layout.cy)

	local wheel = Instance.new("Frame")
	wheel.Name = "Rond"
	wheel.BackgroundTransparency = 1
	wheel.AnchorPoint = Vector2.new(0.5, 0.5)
	wheel.Size = UDim2.fromOffset(2, 2)
	wheel.ZIndex = 2
	wheel.Parent = veil
	-- Cercle d'or mat qui relie les boutons.
	local ring = Instance.new("Frame")
	ring.Name = "Cercle"
	ring.BackgroundTransparency = 1
	ring.AnchorPoint = Vector2.new(0.5, 0.5)
	ring.Position = UDim2.fromScale(0.5, 0.5)
	ring.ZIndex = 1
	ring.Parent = wheel
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0.5, 0)
	round.Parent = ring
	Theme.stroke(ring, Theme.colors.stroke, 1)

	-- La marque, au centre : la toucher referme.
	local center = Instance.new("TextButton")
	center.Name = "Centre"
	center.Text = ""
	center.BackgroundTransparency = 1
	center.AnchorPoint = Vector2.new(0.5, 0.5)
	center.Position = UDim2.fromScale(0.5, 0.5)
	center.ZIndex = 2
	center.Parent = wheel
	local glyphSize = if touch then GLYPH_TOUCH else GLYPH_MOUSE
	center.Size = UDim2.fromOffset(glyphSize, glyphSize)
	local glyph = MarkGlyph.onNight(center, glyphSize, level())
	glyph.frame.AnchorPoint = Vector2.new(0.5, 0.5)
	glyph.frame.Position = UDim2.fromScale(0.5, 0.5)
	center.Activated:Connect(MarkMenu.close)

	local petals: { Petal } = {}
	for index, entry in shown do
		table.insert(petals, petal(wheel, entry, layout, layout.slots[index]))
	end

	local spread = plan.revealTime * 0.5
	local function step(elapsed: number)
		local a = GesturePlan.reveal(plan, elapsed)
		-- La marque part de la main dès le premier instant, puis va se poser.
		local travel = if plan.total > 0 then math.clamp(elapsed / plan.total, 0, 1) else 1
		travel = 1 - (1 - travel) ^ 3
		local from = hand or target
		local at = from:Lerp(target, travel)
		wheel.Position = UDim2.fromOffset(at.X, at.Y)
		veil.BackgroundTransparency = 1 - (1 - VEIL) * math.max(a, travel * 0.6)
		ring.Size = UDim2.fromOffset(layout.radius * 2 * a, layout.radius * 2 * a)
		for index, item in petals do
			local begin = plan.revealAt + RadialMenu.delay(index, #petals, spread)
			local b = if plan.total <= 0
				then 1
				else math.clamp(
					(elapsed - begin) / math.max(POP, plan.revealTime - spread),
					0,
					1
				)
			b = 1 - (1 - b) ^ 3
			local dx, dy = (item.slot.x - layout.cx) * b, (item.slot.y - layout.cy) * b
			item.button.Position = UDim2.new(0.5, dx, 0.5, dy)
			item.button.Visible = b > 0
			item.scale.Scale = if moving then 0.5 + 0.5 * b else 1
			local reach = item.slot.side * (layout.button / 2 + RadialMenu.LABEL_GAP)
			item.label.Position = UDim2.new(0.5, dx + reach, 0.5, dy)
			item.label.TextTransparency = 1 - b
			item.label.TextStrokeTransparency = 1 - 0.65 * b
		end
	end
	local started = os.clock()
	step(0)
	finishOpening = function()
		stopLoop()
		step(GesturePlan.skip(plan) + POP)
	end
	loop = RunService.RenderStepped:Connect(function()
		local elapsed = os.clock() - started
		step(elapsed)
		if elapsed >= plan.total + POP then
			stopLoop()
		end
	end)
	-- Pendant l'ouverture, le premier toucher l'achève ; ensuite, toucher à côté referme.
	veil.Activated:Connect(function()
		local finish = finishOpening
		if finish ~= nil then
			finish()
		else
			MarkMenu.close()
		end
	end)
	for _, callback in listeners do
		callback(true)
	end
end

function MarkMenu.toggle()
	if opened then
		MarkMenu.close()
	else
		MarkMenu.open()
	end
end

-- Bouton permanent : la marque, seule, à portée du pouce droit (à gauche du saut) ou au bord sur ordinateur.
local function buildHandle(host: ScreenGui, touch: boolean): TextButton
	local handle = Instance.new("TextButton")
	handle.Name = "BoutonMarque"
	handle.Text = ""
	handle.AutoButtonColor = false
	handle.BackgroundColor3 = Theme.colors.night
	handle.BackgroundTransparency = HudLayout.style.faceTransparency
	handle.BorderSizePixel = 0
	handle.ZIndex = 1
	handle.Parent = host
	if touch then
		TouchMode.place(handle, "menu")
		handle.Size = TouchMode.size("menu")
	else
		handle.AnchorPoint = Vector2.new(1, 1)
		handle.Position = UDim2.new(1, -24, 1, -116)
		handle.Size = UDim2.fromOffset(56, 56)
	end
	Theme.corner(handle, handle.Size.X.Offset // 2)
	Theme.stroke(handle, Theme.colors.stroke, 1.5)
	local size = math.floor(handle.Size.X.Offset * 0.7)
	local glyph = MarkGlyph.onNight(handle, size, level())
	glyph.frame.AnchorPoint = Vector2.new(0.5, 0.5)
	glyph.frame.Position = UDim2.fromScale(0.5, 0.5)
	handle.Activated:Connect(MarkMenu.toggle)
	PageManager.addPressFeedback(handle)
	return handle
end

-- `list` : boutons du rond. `levelOf` : niveau du joueur (dessin de la marque).
function MarkMenu.start(list: { Entry }, levelOf: () -> number)
	if gui ~= nil then
		return
	end
	entries = list
	level = levelOf
	local host = Instance.new("ScreenGui")
	host.Name = "MarkMenu"
	host.ResetOnSpawn = false
	host.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	-- Au-dessus du combat et de la minimap, sous les pages ouvertes.
	host.DisplayOrder = 20
	host.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	gui = host
	local handle = buildHandle(host, TouchMode.isTouch())
	-- Page, dialogue ou combat au-dessus : la marque se range. HudPresenceController pose cet attribut.
	local player = Players.LocalPlayer
	local function sync()
		handle.Visible = player:GetAttribute("HudMark") ~= false and PageManager.current() == nil
	end
	player:GetAttributeChangedSignal("HudMark"):Connect(sync)
	PageManager.onChange(function(id: string?)
		if id ~= nil then
			MarkMenu.close()
		end
		sync()
	end)
	sync()
end

return MarkMenu
