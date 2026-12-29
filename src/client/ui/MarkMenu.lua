--!strict
-- La marque est le menu (plan directeur, §20.5) : une touche, une croix de manette ou un doigt sur la marque lève la
-- main, et les entrées s'ouvrent autour d'elle. Appui bref : le menu reste ouvert ; appui maintenu : relâcher choisit.
-- Règles pures dans logic/RadialMenu ; dessin dans RadialMenuView ; geste du corps joué par le portier de PageManager.

local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ServerConfig = require(Shared.data.ServerConfig)
local HudLayout = require(Shared.logic.HudLayout)
local RadialMenu = require(Shared.logic.RadialMenu)
local TouchLayout = require(Shared.logic.TouchLayout)
local State = require(script.Parent.Parent.controllers.State)
local Fissure = require(script.Parent.Fissure)
local LivingGold = require(script.Parent.LivingGold)
local PageManager = require(script.Parent.PageManager)
local RadialMenuView = require(script.Parent.RadialMenuView)
local Texte = require(script.Parent.Texte)
local Strings = require(Shared.data.Strings)
local Theme = require(script.Parent.Theme)
local TouchMode = require(script.Parent.TouchMode)

export type Entry = RadialMenuView.Entry & {
	choose: (() -> ())?,
	wheel: string?, -- ouvre une autre roue au même endroit, sans baisser la main
}

export type Wheel = {
	key: Enum.KeyCode?,
	pad: Enum.KeyCode?,
	entries: () -> { Entry },
}

local MarkMenu = {}

local CAPTURE = "menu"
local DIALOGUE = "dialogue"
local ACTIONS = "MarkMenuNavigation"
local UNKNOWN: Enum.KeyCode = (Enum.KeyCode :: any).Unknown
local PRIORITY = 3000 -- au-dessus de la caméra et des déplacements
-- L'aide « votre marque [H] » disparaît une fois le menu ouvert ce nombre de fois.
local HINT_OPENINGS = 3
-- La marque est sur l'avant-bras : la roue en sort, un peu plus tard. Un appui fait avant elle est gardé.
local AVANT_BRAS = (ServerConfig.features :: any).marqueAvantBras == true
-- Un appui dans les premiers instants de la roue visait encore l'animation : à côté, il ne ferme rien (s).
local TROP_TOT = 0.08
-- Montée de niveau (arbre de la marque) : durée des trois lignes (s).
local ANNONCE = 6

local wheels: { [string]: Wheel } = {}
local state = RadialMenu.closed()
local active: string? = nil
local entries: { Entry } = {}
local view: RadialMenuView.View? = nil
local gui: ScreenGui? = nil
local probe: ScreenGui? = nil
local catcher: TextButton? = nil
local hintLabel: TextLabel? = nil
local openings = 0
-- Pointeur au moment de l'ouverture, et s'il a bougé depuis.
local start = { x = 0, y = 0 }
local pointer = { x = 0, y = 0 }
local awake = false
-- Un doigt a franchement glissé depuis la marque.
local dragged = false
local token = 0
-- Gardés pendant que le bras se lève : un appui sur l'écran, ou un glissement déjà relâché.
local garde: { x: number, y: number, relache: boolean }? = nil
local dessinee = 0

-- Au doigt, la minimap, le guide et les indices s'effacent pendant que la roue est ouverte (voir HudLayout).
local function announce(open: boolean)
	Players.LocalPlayer:SetAttribute(HudLayout.DRAWER_ATTRIBUTE, open and TouchMode.isTouch())
end

local function reducedMotion(): boolean
	return GuiService.ReducedMotionEnabled or not PageManager.animationsEnabled
end

-- Écran entier et marges sûres, en pixels.
local function screen(): RadialMenu.Screen
	local full, safe = gui :: ScreenGui, probe :: ScreenGui
	local size = full.AbsoluteSize
	local offset = safe.AbsolutePosition - full.AbsolutePosition
	local rest = size - safe.AbsoluteSize - offset
	return {
		width = size.X,
		height = size.Y,
		insets = {
			-- La barre de Roblox compte aussi : ses boutons prendraient les appuis.
			top = math.max(0, offset.Y, GuiService:GetGuiInset().Y),
			bottom = math.max(0, rest.Y),
			left = math.max(0, offset.X),
			right = math.max(0, rest.X),
		},
	}
end

-- Position d'une entrée (souris, doigt) dans le repère de l'écran entier.
local function toScreen(input: InputObject): (number, number)
	local origin = (gui :: ScreenGui).AbsolutePosition
	return input.Position.X - origin.X, input.Position.Y - origin.Y
end

local function mouse(): (number, number)
	local at = UserInputService:GetMouseLocation()
	return at.X, at.Y
end

local function blocked(): boolean
	-- Une conversation réserve l'écran sous ce nom (DialoguePanel) ; le nom suffit, sans charger la boutique avec elle.
	if PageManager.current() == DIALOGUE or UserInputService:GetFocusedTextBox() ~= nil then
		return true
	end
	local playerGui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if playerGui == nil or playerGui:FindFirstChild("Cinematic") ~= nil then
		return true
	end
	local title = playerGui:FindFirstChild("MainMenu")
	return title ~= nil and title:IsA("ScreenGui") and title.Enabled
end

local function setSelected(index: number?)
	state = RadialMenu.select(state, index)
	if view ~= nil then
		view.select(state.selected)
	end
end

local apply: (result: RadialMenu.Result) -> ()
local jouerGarde: () -> ()

local function hide()
	token += 1
	if view ~= nil then
		view.close()
		view = nil
	end
	ContextActionService:UnbindAction(ACTIONS)
	if catcher ~= nil then
		catcher.Visible = false
	end
	if active ~= nil then
		active = nil
		announce(false)
		PageManager.release(CAPTURE)
		PageManager.finished(CAPTURE)
	end
end

local function dismiss()
	state = RadialMenu.closed()
	hide()
end

-- Dessine la roue `id` autour du point (x, y) ; `depart` : d'où elle sort.
local function draw(id: string, x: number, y: number, depart: { x: number, y: number }?)
	entries = wheels[id].entries()
	if view ~= nil then
		view.destroy()
	end
	local room = screen()
	if not TouchMode.isTouch() then
		room = RadialMenu.reserveBelow(room, RadialMenu.DESKTOP_BAR_RESERVE)
	end
	view = RadialMenuView.open(
		gui :: ScreenGui,
		RadialMenu.layout(#entries, room, x, y),
		entries,
		Texte.get("interfaces_menu_centre"),
		reducedMotion(),
		depart
	)
	dessinee = os.clock()
	setSelected(nil)
end

local function navigate(_: string, inputState: Enum.UserInputState, input: InputObject)
	local current = view
	if current == nil then
		return Enum.ContextActionResult.Sink
	end
	local key = input.KeyCode
	if key == Enum.KeyCode.Thumbstick2 then
		setSelected(
			RadialMenu.pickStick(current.layout, input.Position.X, input.Position.Y, state.selected)
		)
	elseif inputState == Enum.UserInputState.Begin then
		if key == Enum.KeyCode.ButtonA or key == Enum.KeyCode.Return then
			if state.selected ~= nil then
				apply(RadialMenu.confirm(state, state.selected))
			end
		elseif key == Enum.KeyCode.ButtonB then
			dismiss()
		elseif key == Enum.KeyCode.Left or key == Enum.KeyCode.DPadLeft then
			setSelected(RadialMenu.step(current.layout, state.selected, -1))
		elseif key == Enum.KeyCode.Right or key == Enum.KeyCode.DPadRight then
			setSelected(RadialMenu.step(current.layout, state.selected, 1))
		end
	end
	return Enum.ContextActionResult.Sink
end

local function show(id: string)
	active = id
	announce(true)
	token += 1
	local mine = token
	awake, dragged = false, false
	garde = nil
	PageManager.capture(CAPTURE, dismiss)
	if catcher ~= nil then
		catcher.Visible = true
	end
	ContextActionService:BindActionAtPriority(
		ACTIONS,
		navigate,
		false,
		PRIORITY,
		Enum.KeyCode.Thumbstick2,
		Enum.KeyCode.ButtonA,
		Enum.KeyCode.ButtonB,
		Enum.KeyCode.DPadLeft,
		Enum.KeyCode.DPadRight,
		Enum.KeyCode.Left,
		Enum.KeyCode.Right,
		Enum.KeyCode.Return
	)
	openings += 1
	if hintLabel ~= nil and openings >= HINT_OPENINGS then
		hintLabel:Destroy()
		hintLabel = nil
	end
	PageManager.request(CAPTURE, function(origin: PageManager.Rect?)
		if mine ~= token or active == nil then
			return
		end
		local size = (gui :: ScreenGui).AbsoluteSize
		local x = if origin then origin.x + origin.w / 2 else size.X / 2
		local y = if origin then origin.y + origin.h / 2 else size.Y / 2
		if AVANT_BRAS then
			draw(active :: string, x, y, if origin then { x = x, y = y } else nil)
			jouerGarde()
		else
			draw(active :: string, x, y)
		end
	end)
end

apply = function(result: RadialMenu.Result)
	state = result.state
	if not result.closed then
		return
	end
	local chosen = if result.activate then entries[result.activate] else nil
	if chosen ~= nil and chosen.wheel ~= nil and wheels[chosen.wheel] ~= nil and view ~= nil then
		-- Même main levée, autre roue. Rien n'est plus maintenu : il faut choisir franchement.
		local x, y = view.layout.x, view.layout.y
		active = chosen.wheel
		state = { open = true, pressedAt = nil, selected = nil }
		draw(active :: string, x, y)
		start.x, start.y = pointer.x, pointer.y
		awake = false
		return
	end
	hide()
	if chosen ~= nil and chosen.choose ~= nil then
		chosen.choose()
	end
end

-- Ouvre une roue, ou referme celle qui est ouverte.
function MarkMenu.press(id: string, x: number, y: number)
	if wheels[id] == nil or (not state.open and blocked()) then
		return
	end
	if not state.open then
		PageManager.dismiss()
	end
	start.x, start.y = x, y
	pointer.x, pointer.y = x, y
	local result = RadialMenu.press(state, os.clock())
	state = result.state
	if result.opened then
		show(id)
	elseif result.closed then
		hide()
	end
end

-- `doigt` : relâchement du doigt posé sur la marque, où un simple glissement choisit déjà.
function MarkMenu.release(doigt: boolean?)
	local pressedAt = state.pressedAt
	if AVANT_BRAS and state.open and view == nil and pressedAt ~= nil then
		local dx, dy = pointer.x - start.x, pointer.y - start.y
		local glisse = dx * dx + dy * dy >= RadialMenu.WAKE * RadialMenu.WAKE
		if glisse and (doigt or os.clock() - pressedAt >= RadialMenu.HOLD) then
			garde = { x = pointer.x, y = pointer.y, relache = true }
		else
			-- Appui sans direction : la roue s'ouvrira et restera ouverte.
			state = { open = true, pressedAt = nil, selected = nil }
		end
		return
	end
	-- Le menu n'est pas encore dessiné (la main monte) : l'appui bref le laisse s'ouvrir.
	apply(RadialMenu.release(state, os.clock(), dragged))
end

function MarkMenu.isOpen(): boolean
	return state.open
end

function MarkMenu.hasWheel(id: string): boolean
	return wheels[id] ~= nil
end

function MarkMenu.addWheel(id: string, wheel: Wheel)
	wheels[id] = wheel
end

local function move(x: number, y: number)
	pointer.x, pointer.y = x, y
	local current = view
	if current == nil then
		return
	end
	if not awake then
		local dx, dy = x - start.x, y - start.y
		if dx * dx + dy * dy < RadialMenu.WAKE * RadialMenu.WAKE then
			return
		end
		awake = true
	end
	setSelected(RadialMenu.aim(current.layout, start.x, start.y, x, y, state.pressedAt ~= nil))
end

-- Appui franc sur l'écran, menu ouvert : une entrée, ou n'importe où ailleurs pour fermer.
local function tap(x: number, y: number)
	local current = view
	if current == nil then
		if AVANT_BRAS and state.open and garde == nil then
			garde = { x = x, y = y, relache = false }
		end
		return
	end
	if state.pressedAt ~= nil then
		-- Clic pendant que la touche est maintenue : il vaut un relâchement.
		if state.selected ~= nil then
			apply(RadialMenu.confirm(state, state.selected))
		end
		return
	end
	local index = RadialMenu.touchAt(current.layout, x, y)
	if index == nil and not RadialMenu.isOutside(current.layout, x, y) then
		index = RadialMenu.pick(current.layout, x, y)
	end
	if AVANT_BRAS and index == nil and os.clock() - dessinee < TROP_TOT then
		return
	end
	apply(RadialMenu.confirm(state, index))
end

-- La roue vient d'apparaître : exécute ce que le joueur a fait pendant que le bras se levait.
jouerGarde = function()
	local gardee, current = garde, view
	garde = nil
	if gardee == nil or current == nil then
		return
	end
	if not gardee.relache then
		local index = RadialMenu.touchAt(current.layout, gardee.x, gardee.y)
		if index ~= nil then
			apply(RadialMenu.confirm(state, index))
		end
		return
	end
	local index = RadialMenu.aim(current.layout, start.x, start.y, gardee.x, gardee.y, true)
	if index ~= nil then
		apply(RadialMenu.confirm(state, index))
	else
		state = { open = true, pressedAt = nil, selected = nil }
	end
end

-- La marque sur téléphone : un disque de nuit fêlé d'or, dans le coin opposé au pouce qui attaque.
local function buildMark(parent: ScreenGui)
	local button = Instance.new("TextButton")
	button.Name = "Mark"
	button.AnchorPoint = Vector2.new(0.5, 0.5)
	button.AutoButtonColor = false
	button.BackgroundColor3 = Theme.night.panel
	button.BackgroundTransparency = 0.3
	button.BorderSizePixel = 0
	button.Text = ""
	button.ZIndex = 2
	button.Parent = parent
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = button
	local stroke = Instance.new("UIStroke")
	stroke.Color = Theme.gold.mask
	stroke.Thickness = 1.5
	stroke.Parent = button
	LivingGold.apply(stroke, 90)
	local size = TouchLayout.MARK_SIZE
	local middle = size / 2
	-- Trois fêlures qui partent de la paume : même motif que le menu.
	for i, angle in { 80, 205, 320 } do
		local a = math.rad(angle)
		LivingGold.crack(
			button,
			Fissure.build(
				middle,
				middle,
				middle + math.cos(a) * size * 0.4,
				middle + math.sin(a) * size * 0.4,
				{ seed = i * 11, steps = 4, branches = 1, width = 3 }
			),
			Theme.gold.core,
			3
		)
	end

	local function place()
		local at = TouchLayout.mark(screen(), false)
		button.Position = UDim2.fromOffset(at.x, at.y)
		button.Size = UDim2.fromOffset(at.size, at.size)
	end
	parent:GetPropertyChangedSignal("AbsoluteSize"):Connect(place);
	(probe :: ScreenGui):GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
	place()

	local finger: InputObject? = nil
	button.InputBegan:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.Touch and finger == nil then
			finger = input
			local x, y = toScreen(input)
			MarkMenu.press("menu", x, y)
		end
	end)
	UserInputService.InputChanged:Connect(function(input: InputObject)
		if input == finger then
			local x, y = toScreen(input)
			move(x, y)
			dragged = awake
		end
	end)
	UserInputService.InputEnded:Connect(function(input: InputObject)
		if input == finger then
			finger = nil
			MarkMenu.release(true)
		end
	end)
	-- Cachée avec le menu titre, un dialogue ou une page ; pas quand la roue est ouverte : elle sert à la refermer.
	task.spawn(function()
		while button.Parent ~= nil do
			button.Visible = state.open or (PageManager.current() == nil and not blocked())
			task.wait(0.2)
		end
	end)
end

-- Sur ordinateur, une aide discrète jusqu'à ce que le geste soit acquis.
local function buildHint(parent: ScreenGui)
	local label = Theme.label(parent, "", 15, Theme.night.muted)
	label.Name = "MarkHint"
	label.AnchorPoint = Vector2.new(0, 1)
	label.AutomaticSize = Enum.AutomaticSize.XY
	label.Position = UDim2.new(0, 24, 1, -24)
	label.Size = UDim2.fromOffset(0, 0)
	label.TextStrokeColor3 = Theme.night.panel
	label.TextStrokeTransparency = 0.3
	label.TextWrapped = false
	hintLabel = label
	local function caption()
		local key = wheels.menu and wheels.menu.key
		if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
			key = wheels.menu and wheels.menu.pad
		end
		label.Text = if key then `{Texte.get("interfaces_menu_astuce")}  [{key.Name}]` else ""
	end
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(caption)
	caption()
	task.spawn(function()
		while label.Parent ~= nil do
			label.Visible = PageManager.current() == nil and not blocked()
			task.wait(0.25)
		end
	end)
end

-- Points de compétence à placer, d'après le serveur (0 sans arbre).
local function pointsArbre(): number
	local player = State.player
	return if player and type(player.pointsArbre) == "number" then player.pointsArbre else 0
end

-- Arbre de la marque : trois lignes à la montée de niveau (sans fenêtre ni bouton, le jeu continue), et la marque
-- qui pulse avec le nombre de points jusqu'à la dépense.
local function buildPoints(parent: ScreenGui)
	local button = parent:FindFirstChild("Mark") :: TextButton?
	local badge: TextLabel? = nil
	if button then
		local disc = Theme.label(button, "", 15, Theme.gold.ink)
		disc.Name = "Points"
		disc.AutomaticSize = Enum.AutomaticSize.None
		disc.AnchorPoint = Vector2.new(0.5, 0.5)
		disc.Position = UDim2.fromScale(0.85, 0.15)
		disc.Size = UDim2.fromOffset(24, 24)
		disc.BackgroundColor3 = Theme.gold.core
		disc.BackgroundTransparency = 0
		disc.TextXAlignment = Enum.TextXAlignment.Center
		disc.TextYAlignment = Enum.TextYAlignment.Center
		disc.ZIndex = 3
		disc.Visible = false
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.5, 0)
		corner.Parent = disc
		badge = disc
	end

	local notice = Theme.label(parent, "", 16, Theme.night.text)
	notice.Name = "NiveauArbre"
	notice.AnchorPoint = Vector2.new(0.5, 0)
	notice.Position = UDim2.new(0.5, 0, 0, 64)
	notice.Size = UDim2.fromOffset(320, 0)
	notice.AutomaticSize = Enum.AutomaticSize.Y
	notice.BackgroundColor3 = Theme.night.panel
	notice.BackgroundTransparency = 0.3
	notice.TextXAlignment = Enum.TextXAlignment.Center
	notice.Visible = false

	local level: number? = nil
	local seen = 0
	local function check()
		local player = State.player
		if player == nil then
			return
		end
		local points = pointsArbre()
		if badge then
			badge.Text = tostring(points)
			badge.Visible = points > 0
		end
		if level ~= nil and player.level > level and player.converti == true then
			notice.Text = table.concat({
				Strings.get("arbre_niveau", player.level),
				Strings.get("arbre_niveau_stats"),
				Strings.get("arbre_niveau_point", points),
			}, "\n")
			notice.Visible = true
			seen += 1
			local mine = seen
			task.delay(ANNONCE, function()
				if mine == seen then
					notice.Visible = false
				end
			end)
		end
		level = player.level
	end
	State.onChange(check)
	check()

	if button then
		local scale = Instance.new("UIScale")
		scale.Parent = button
		task.spawn(function()
			while button.Parent ~= nil do
				-- Mouvement réduit : la pastille suffit.
				if pointsArbre() > 0 and not reducedMotion() then
					scale.Scale = 1 + 0.08 * (0.5 + 0.5 * math.sin(os.clock() * 4))
				else
					scale.Scale = 1
				end
				task.wait(0.05)
			end
		end)
	end
end

function MarkMenu.start()
	if gui ~= nil then
		return
	end
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	local full = Instance.new("ScreenGui")
	full.Name = "MarkMenu"
	full.ResetOnSpawn = false
	full.ScreenInsets = Enum.ScreenInsets.None
	full.DisplayOrder = 15
	full.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	full.Parent = playerGui
	gui = full
	-- Vide : sert seulement à mesurer l'encoche et les bords arrondis.
	local safe = Instance.new("ScreenGui")
	safe.Name = "MarkMenuSafeArea"
	safe.ResetOnSpawn = false
	safe.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	safe.Parent = playerGui
	probe = safe

	-- Prend tous les clics tant que le menu est ouvert : rien ne passe au monde ni aux boutons dessous.
	local net = Instance.new("TextButton")
	net.Name = "Catcher"
	net.AutoButtonColor = false
	net.BackgroundTransparency = 1
	net.Modal = true
	net.Size = UDim2.fromScale(1, 1)
	net.Text = ""
	net.Visible = false
	net.ZIndex = 1
	net.Parent = full
	catcher = net
	net.InputBegan:Connect(function(input: InputObject)
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		then
			local x, y = toScreen(input)
			tap(x, y)
		elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
			dismiss()
		end
	end)

	UserInputService.InputBegan:Connect(function(input: InputObject)
		for id, wheel in wheels do
			if
				input.KeyCode ~= UNKNOWN
				and (input.KeyCode == wheel.key or input.KeyCode == wheel.pad)
			then
				local x, y = mouse()
				MarkMenu.press(id, x, y)
				return
			end
		end
	end)
	UserInputService.InputEnded:Connect(function(input: InputObject)
		for _, wheel in wheels do
			if
				input.KeyCode ~= UNKNOWN
				and (input.KeyCode == wheel.key or input.KeyCode == wheel.pad)
			then
				MarkMenu.release()
				return
			end
		end
	end)
	UserInputService.InputChanged:Connect(function(input: InputObject)
		if state.open and input.UserInputType == Enum.UserInputType.MouseMovement then
			local x, y = mouse()
			move(x, y)
		end
	end)
	-- Fenêtre quittée pendant l'appui : le relâchement n'arriverait jamais.
	UserInputService.WindowFocusReleased:Connect(dismiss)

	if
		TouchLayout.isTouchPrimary(
			UserInputService.TouchEnabled,
			UserInputService.KeyboardEnabled,
			UserInputService.MouseEnabled
		)
	then
		buildMark(full)
	else
		buildHint(full)
	end
	if (ServerConfig.features :: any).arbreMarque == true then
		buildPoints(full)
	end
end

return MarkMenu
