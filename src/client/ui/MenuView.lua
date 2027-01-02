--!strict
-- Interface de l'écran d'accueil : titre, menu principal, options et crédits. Souris, toucher et
-- manette. Les réglages sont gardés en attributs du joueur local : « VolumeMusique » et
-- « VolumeEffets » (0 à 1), « QualiteEffets » (« haute » ou « basse »).

local Theme = require(script.Parent.Theme)
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local SafeInsets = require(ReplicatedStorage:WaitForChild("Shared").logic.SafeInsets)
local Strings = require(ReplicatedStorage:WaitForChild("Shared").data.Strings)
local ServerConfig = require(ReplicatedStorage:WaitForChild("Shared").data.ServerConfig)

local MenuView = {}

export type View = {
	-- Retour au menu principal depuis un sous-écran.
	back: () -> (),
	-- Fait disparaître le menu et ignore toute nouvelle action.
	close: (seconds: number) -> (),
	destroy: () -> (),
}

-- Lus à la construction du menu, dans la langue alors choisie.
local function textes()
	return {
		title = "ORREVANE",
		play = Strings.get("interfaces_accueil_jouer"),
		customize = Strings.get("interfaces_accueil_perso"),
		soon = Strings.get("interfaces_accueil_bientot"),
		options = Strings.get("interfaces_accueil_options"),
		credits = Strings.get("interfaces_accueil_credits"),
		back = Strings.get("interfaces_accueil_retour"),
		music = Strings.get("interfaces_accueil_musique"),
		effects = Strings.get("interfaces_accueil_effets"),
		quality = Strings.get("interfaces_accueil_qualite"),
		high = Strings.get("interfaces_accueil_haute"),
		low = Strings.get("interfaces_accueil_basse"),
		shake = Strings.get("interfaces_accueil_secousse"),
		yes = Strings.get("ui_reglages_oui"),
		no = Strings.get("ui_reglages_non"),
		creditsBody = Strings.get("interfaces_accueil_credits_texte"),
	}
end

local player = Players.LocalPlayer
-- Sur mobile : mise en page recalibrée (cibles >= 44 px à l'écran, colonne plus large).
local TOUCH = UserInputService.TouchEnabled
local MIN_TOUCH_PX = 46
-- Marge minimale à gauche de la colonne (px) sur tactile, et espace laissé entre l'encoche et le texte.
local TOUCH_MARGIN_MIN = 48
local NOTCH_GAP = 16

local function label(parent: Instance, text: string, size: number, color: Color3): TextLabel
	local item = Instance.new("TextLabel")
	item.BackgroundTransparency = 1
	item.Font = Enum.Font.Fondamento
	item.Text = text
	item.TextSize = size
	item.TextColor3 = color
	item.TextStrokeColor3 = Theme.titleScreen.shadow
	item.TextStrokeTransparency = 0.55
	item.TextXAlignment = Enum.TextXAlignment.Left
	item.Parent = parent
	return item
end

local function rule(parent: Instance, position: UDim2, width: number)
	local line = Instance.new("Frame")
	line.BackgroundColor3 = Theme.titleScreen.ember
	line.BorderSizePixel = 0
	line.Position = position
	line.Size = UDim2.fromOffset(width, 2)
	line.Parent = parent
	local fade = Instance.new("UIGradient")
	fade.Transparency = NumberSequence.new(0, 1)
	fade.Parent = line
	local gem = Instance.new("Frame")
	gem.BackgroundColor3 = Theme.titleScreen.ember
	gem.BorderSizePixel = 0
	gem.AnchorPoint = Vector2.new(0.5, 0.5)
	gem.Position = position + UDim2.fromOffset(0, 1)
	gem.Size = UDim2.fromOffset(9, 9)
	gem.Rotation = 45
	gem.Parent = parent
end

-- Bouton texte ; la surbrillance suit la souris et la sélection manette.
local function textButton(
	parent: Instance,
	caption: string,
	size: number,
	action: () -> ()
): TextButton
	local button = Instance.new("TextButton")
	button.BackgroundColor3 = Theme.titleScreen.ember
	button.BackgroundTransparency = 1
	button.BorderSizePixel = 0
	button.AutoButtonColor = false
	button.Text = ""
	button.Size = UDim2.fromOffset(if TOUCH then 440 else 340, size + 22)
	button.Parent = parent
	local invisible = Instance.new("Frame")
	invisible.BackgroundTransparency = 1
	button.SelectionImageObject = invisible
	local fade = Instance.new("UIGradient")
	fade.Transparency = NumberSequence.new(0, 1)
	fade.Parent = button
	local text = label(button, caption, size, Theme.titleScreen.cream)
	text.Name = "Caption"
	text.Position = UDim2.fromOffset(14, 0)
	text.Size = UDim2.new(1, -14, 1, 0)

	local function highlight(on: boolean)
		local info = TweenInfo.new(0.16, Enum.EasingStyle.Quad)
		TweenService:Create(button, info, { BackgroundTransparency = if on then 0.72 else 1 })
			:Play()
		TweenService:Create(text, info, {
			Position = UDim2.fromOffset(if on then 26 else 14, 0),
			TextColor3 = if on then Theme.titleScreen.ember else Theme.titleScreen.cream,
		}):Play()
	end
	button.MouseEnter:Connect(function()
		highlight(true)
	end)
	button.MouseLeave:Connect(function()
		highlight(false)
	end)
	button.SelectionGained:Connect(function()
		highlight(true)
	end)
	button.SelectionLost:Connect(function()
		highlight(false)
	end)
	button.Activated:Connect(action)
	return button
end

local function volume(name: string, default: number): number
	local value = player:GetAttribute(name)
	return if type(value) == "number" then math.clamp(value, 0, 1) else default
end

function MenuView.create(gui: ScreenGui, onPlay: () -> (), onQuality: (low: boolean) -> ()): View
	local TEXT = textes()
	local connections: { RBXScriptConnection } = {}
	local closed = false

	if player:GetAttribute("VolumeMusique") == nil then
		player:SetAttribute("VolumeMusique", 0.5)
	end
	if player:GetAttribute("VolumeEffets") == nil then
		player:SetAttribute("VolumeEffets", 0.8)
	end
	if player:GetAttribute("QualiteEffets") == nil then
		local touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
		player:SetAttribute("QualiteEffets", if touch then "basse" else "haute")
	end

	local root = Instance.new("CanvasGroup")
	root.BackgroundTransparency = 1
	root.Size = UDim2.fromScale(1, 1)
	root.ZIndex = 2
	root.Parent = gui

	-- Voile sombre à gauche pour la lisibilité.
	local veil = Instance.new("Frame")
	veil.BackgroundColor3 = Theme.titleScreen.veil
	veil.BorderSizePixel = 0
	veil.Size = UDim2.fromScale(0.55, 1)
	veil.Parent = root
	local veilFade = Instance.new("UIGradient")
	veilFade.Transparency = NumberSequence.new(0.35, 1)
	veilFade.Parent = veil

	-- Colonne de gauche, mise à l'échelle de l'écran.
	local column = Instance.new("Frame")
	column.BackgroundTransparency = 1
	local columnHeight = if TOUCH then 560 else 640
	local pageY = if TOUCH then 108 else 200
	local rowWidth = if TOUCH then 560 else 420
	column.Size = UDim2.fromOffset(if TOUCH then 600 else 480, columnHeight)
	column.Parent = root
	local scale = Instance.new("UIScale")
	scale.Parent = column
	-- Éléments dont la hauteur doit rester >= 46 px à l'écran sur mobile.
	local relayouts: { () -> () } = {}
	local function tall(): number
		return if TOUCH then math.max(44, math.ceil(MIN_TOUCH_PX / scale.Scale)) else 44
	end
	-- Au doigt, la barre de Roblox reste affichée sur l'écran titre : le titre commence dessous.
	local function topMargin(): number
		return if TOUCH then GuiService:GetGuiInset().Y + 2 else 6
	end
	local function resize()
		local size = gui.AbsoluteSize
		if size.Y <= 0 then
			return
		end
		local factor
		if TOUCH then
			factor = math.clamp(
				math.min((size.Y - topMargin() - 10) / columnHeight, size.X / 720),
				0.46,
				1.7
			)
		else
			factor = math.clamp(math.min(size.Y / 660, size.X / 760), 0.5, 1.7)
		end
		scale.Scale = factor
		-- Le menu occupe tout l'écran (encoche comprise) : la colonne reste hors de la zone sûre de l'appareil.
		local insets =
			SafeInsets.read(GuiService, Enum.ScreenInsets.None, Enum.ScreenInsets.DeviceSafeInsets)
		local baseMargin = if TOUCH
			then math.max(TOUCH_MARGIN_MIN, size.X * 0.05)
			else math.max(20, size.X * 0.04)
		local marginX = SafeInsets.margin(insets.left, baseMargin, NOTCH_GAP)
		column.Position =
			UDim2.fromOffset(marginX, math.max(topMargin(), (size.Y - columnHeight * factor) / 2))
		for _, apply in relayouts do
			apply()
		end
	end
	table.insert(connections, gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize))
	resize()

	-- Titre : grandes capitales dorées, ombre portée et filet.
	local function titleLayer(offset: number, color: Color3): TextLabel
		local item = label(column, TEXT.title, if TOUCH then 66 else 82, color)
		item.Position = UDim2.fromOffset(offset, (if TOUCH then 8 else 42) + offset)
		item.Size = UDim2.fromOffset(480, if TOUCH then 76 else 96)
		item.TextStrokeTransparency = 1
		return item
	end
	titleLayer(5, Theme.titleScreen.shadow).TextTransparency = 0.25
	local title = titleLayer(0, Theme.night.select)
	local gold = Instance.new("UIGradient")
	gold.Rotation = 90
	gold.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Theme.titleScreen.gradient[1]),
		ColorSequenceKeypoint.new(0.52, Theme.titleScreen.gradient[2]),
		ColorSequenceKeypoint.new(1, Theme.titleScreen.gradient[3]),
	})
	gold.Parent = title
	rule(column, UDim2.fromOffset(8, if TOUCH then 90 else 146), 360)

	local function page(): Frame
		local frame = Instance.new("Frame")
		frame.BackgroundTransparency = 1
		frame.Position = UDim2.fromOffset(0, pageY)
		frame.Size = UDim2.fromOffset(if TOUCH then 580 else 440, columnHeight - pageY)
		frame.Visible = false
		frame.Parent = column
		local layout = Instance.new("UIListLayout")
		layout.SortOrder = Enum.SortOrder.LayoutOrder
		layout.Parent = frame
		-- Écart réel de 8 px entre deux boutons, quelle que soit l'échelle de la colonne.
		local function space()
			layout.Padding = UDim.new(0, math.ceil(Theme.gap / math.min(1, scale.Scale)))
		end
		table.insert(relayouts, space)
		space()
		return frame
	end
	local main, options, credits = page(), page(), page()

	local current = main
	local firstOf: { [Frame]: GuiButton } = {}
	local function focus()
		if not closed and UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
			GuiService.SelectedObject = firstOf[current]
		else
			GuiService.SelectedObject = nil
		end
	end
	local function open(frame: Frame)
		if closed then
			return
		end
		current.Visible = false
		current = frame
		frame.Visible = true
		focus()
	end
	local function back()
		if current ~= main then
			open(main)
		end
	end

	-- Hauteur minimale tactile pour un bouton (sans effet sur bureau).
	local function flex(button: GuiButton, base: number)
		if not TOUCH then
			return
		end
		local function apply()
			button.Size = UDim2.fromOffset(button.Size.X.Offset, math.max(base, tall()))
		end
		table.insert(relayouts, apply)
		apply()
	end

	-- Menu principal.
	local play = textButton(main, TEXT.play, 36, function()
		if not closed then
			onPlay()
		end
	end)
	play.LayoutOrder = 1
	flex(play, 58)
	firstOf[main] = play
	local custom = textButton(main, TEXT.customize, 30, function() end)
	custom.LayoutOrder = 2
	flex(custom, 52)
	custom.Interactable = false
	custom.Selectable = false
	local customText = custom:FindFirstChild("Caption") :: TextLabel
	customText.RichText = true
	customText.Text = string.format(
		'%s  <font size="%d">— %s</font>',
		TEXT.customize,
		if TOUCH then 22 else 18,
		TEXT.soon
	)
	customText.TextColor3 = Theme.titleScreen.grey
	local optionsButton = textButton(main, TEXT.options, 30, function()
		open(options)
	end)
	optionsButton.LayoutOrder = 3
	flex(optionsButton, 52)
	local creditsButton = textButton(main, TEXT.credits, 30, function()
		open(credits)
	end)
	creditsButton.LayoutOrder = 4
	flex(creditsButton, 52)

	-- Options : curseurs (glisser, toucher, ou boutons − et + à la manette).
	local function slider(
		order: number,
		caption: string,
		attribute: string,
		default: number
	): GuiButton
		local row = Instance.new("Frame")
		row.BackgroundTransparency = 1
		row.Size = UDim2.fromOffset(rowWidth, 80)
		row.LayoutOrder = order
		row.Parent = options
		local name = label(row, caption, 26, Theme.titleScreen.cream)
		name.Position = UDim2.fromOffset(14, 0)
		name.Size = UDim2.fromOffset(if TOUCH then 400 else 300, 30)

		local track = Instance.new("TextButton")
		track.BackgroundTransparency = 1
		track.Text = ""
		track.Selectable = false
		track.Position = UDim2.fromOffset(72, 32)
		track.Size = UDim2.fromOffset(220, 44)
		track.Parent = row
		local line = Instance.new("Frame")
		line.BackgroundColor3 = Theme.titleScreen.shadow
		line.BorderSizePixel = 0
		line.AnchorPoint = Vector2.new(0, 0.5)
		line.Position = UDim2.fromScale(0, 0.5)
		line.Size = UDim2.new(1, 0, 0, 8)
		line.Parent = track
		local fill = Instance.new("Frame")
		fill.BackgroundColor3 = Theme.titleScreen.ember
		fill.BorderSizePixel = 0
		fill.Parent = line
		local percent = label(row, "", 22, Theme.titleScreen.cream)
		percent.Position = UDim2.fromOffset(364, 32)
		percent.Size = UDim2.fromOffset(60, 44)

		local function set(value: number)
			local clean = math.floor(math.clamp(value, 0, 1) * 20 + 0.5) / 20
			player:SetAttribute(attribute, clean)
			fill.Size = UDim2.fromScale(clean, 1)
			percent.Text = string.format("%d %%", math.floor(clean * 100 + 0.5))
		end
		set(volume(attribute, default))

		local function step(x: number, sign: string, delta: number): TextButton
			local button = Instance.new("TextButton")
			button.BackgroundColor3 = Theme.titleScreen.shadow
			button.BackgroundTransparency = 0.35
			button.Font = Enum.Font.Fondamento
			button.Text = sign
			button.TextSize = 30
			button.TextColor3 = Theme.titleScreen.cream
			button.Position = UDim2.fromOffset(x, 32)
			button.Size = UDim2.fromOffset(44, 44)
			button.Parent = row
			local corner = Instance.new("UICorner")
			corner.Parent = button
			button.Activated:Connect(function()
				set(volume(attribute, default) + delta)
			end)
			return button
		end
		local minus = step(14, "−", -0.1)
		local plus = step(308, "+", 0.1)
		if TOUCH then
			relayouts[#relayouts + 1] = function()
				local h = tall()
				local pw = 80
				row.Size = UDim2.fromOffset(rowWidth, 36 + h)
				minus.Size = UDim2.fromOffset(h, h)
				plus.Size = UDim2.fromOffset(h, h)
				percent.Size = UDim2.fromOffset(pw, h)
				percent.Position = UDim2.fromOffset(rowWidth - pw, 32)
				plus.Position = UDim2.fromOffset(rowWidth - pw - 10 - h, 32)
				track.Position = UDim2.fromOffset(14 + h + 10, 32)
				track.Size = UDim2.fromOffset(rowWidth - pw - 10 - h - 10 - (14 + h + 10), h)
			end
			relayouts[#relayouts]()
		end

		local dragging: InputObject? = nil
		local function follow(x: number)
			set((x - line.AbsolutePosition.X) / math.max(1, line.AbsoluteSize.X))
		end
		track.InputBegan:Connect(function(input: InputObject)
			if
				input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch
			then
				dragging = input
				follow(input.Position.X)
			end
		end)
		table.insert(
			connections,
			UserInputService.InputChanged:Connect(function(input: InputObject)
				local active = dragging
				if active == nil then
					return
				end
				local mouse = active.UserInputType == Enum.UserInputType.MouseButton1
					and input.UserInputType == Enum.UserInputType.MouseMovement
				if mouse or input == active then
					follow(input.Position.X)
				end
			end)
		)
		table.insert(
			connections,
			UserInputService.InputEnded:Connect(function(input: InputObject)
				local active = dragging
				if
					active
					and (input == active or input.UserInputType == Enum.UserInputType.MouseButton1)
				then
					dragging = nil
				end
			end)
		)
		return minus
	end
	firstOf[options] = slider(1, TEXT.music, "VolumeMusique", 0.5)
	slider(2, TEXT.effects, "VolumeEffets", 0.8)

	local qualityButton: TextButton
	local function showQuality()
		local low = player:GetAttribute("QualiteEffets") == "basse"
		local caption = qualityButton:FindFirstChild("Caption") :: TextLabel
		caption.Text = string.format("%s : %s", TEXT.quality, if low then TEXT.low else TEXT.high)
		onQuality(low)
	end
	qualityButton = textButton(options, "", 26, function()
		local low = player:GetAttribute("QualiteEffets") == "basse"
		player:SetAttribute("QualiteEffets", if low then "haute" else "basse")
		showQuality()
	end)
	qualityButton.Size = UDim2.fromOffset(rowWidth, 48)
	qualityButton.LayoutOrder = 3
	flex(qualityButton, 48)
	showQuality()

	local shakeButton: TextButton
	local function showShake()
		local caption = shakeButton:FindFirstChild("Caption") :: TextLabel
		local on = player:GetAttribute("VfxShake") ~= false
		caption.Text = string.format("%s : %s", TEXT.shake, if on then TEXT.yes else TEXT.no)
	end
	shakeButton = textButton(options, "", 26, function()
		player:SetAttribute("VfxShake", player:GetAttribute("VfxShake") == false)
		showShake()
	end)
	shakeButton.Size = UDim2.fromOffset(rowWidth, 48)
	shakeButton.LayoutOrder = 4
	flex(shakeButton, 48)
	showShake()
	-- Drapeau `ressentiCombat` : la vibration se coupe ici.
	if (ServerConfig.features :: any).ressentiCombat == true then
		local vibrationButton: TextButton
		local function showVibration()
			local caption = vibrationButton:FindFirstChild("Caption") :: TextLabel
			local on = player:GetAttribute("Vibration") ~= false
			caption.Text = string.format("%s : %s", "Vibration", if on then TEXT.yes else TEXT.no)
		end
		vibrationButton = textButton(options, "", 26, function()
			player:SetAttribute("Vibration", player:GetAttribute("Vibration") == false)
			showVibration()
		end)
		vibrationButton.Size = UDim2.fromOffset(rowWidth, 48)
		vibrationButton.LayoutOrder = 5
		flex(vibrationButton, 48)
		showVibration()
	end
	local optionsBack = textButton(options, TEXT.back, 28, back)
	optionsBack.LayoutOrder = 6
	flex(optionsBack, 50)

	local body = label(credits, TEXT.creditsBody, 22, Theme.titleScreen.cream)
	body.Size = UDim2.fromOffset(rowWidth, 230)
	if TOUCH then
		body.AutomaticSize = Enum.AutomaticSize.Y
		body.Size = UDim2.fromOffset(rowWidth, 0)
	end
	body.Position = UDim2.fromOffset(14, 0)
	body.TextWrapped = true
	body.TextYAlignment = Enum.TextYAlignment.Top
	body.LayoutOrder = 1
	local creditsBack = textButton(credits, TEXT.back, 28, back)
	creditsBack.LayoutOrder = 2
	flex(creditsBack, 50)
	firstOf[credits] = creditsBack

	main.Visible = true
	focus()
	table.insert(
		connections,
		UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(focus)
	)

	local function disconnect()
		for _, connection in connections do
			connection:Disconnect()
		end
		table.clear(connections)
	end

	return {
		back = back,
		close = function(seconds: number)
			closed = true
			GuiService.SelectedObject = nil
			root.Interactable = false
			TweenService:Create(root, TweenInfo.new(seconds), { GroupTransparency = 1 }):Play()
		end,
		destroy = function()
			closed = true
			disconnect()
			root:Destroy()
		end,
	}
end

return MenuView
