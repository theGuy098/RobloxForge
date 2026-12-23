--!strict
-- Interface de l'écran d'accueil : titre, menu principal, options et crédits. Souris, toucher et
-- manette. Les réglages sont gardés en attributs du joueur local : « VolumeMusique » et
-- « VolumeEffets » (0 à 1), « QualiteEffets » (« haute » ou « basse »).

local Theme = require(script.Parent.Theme)
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local MenuView = {}

export type View = {
	-- Retour au menu principal depuis un sous-écran.
	back: () -> (),
	-- Fait disparaître le menu et ignore toute nouvelle action.
	close: (seconds: number) -> (),
	destroy: () -> (),
}

local TEXT = {
	title = "ORREVANE",
	play = "Jouer",
	customize = "Personnalisation",
	soon = "bientôt",
	options = "Options",
	credits = "Crédits",
	back = "Retour",
	music = "Musique",
	effects = "Effets sonores",
	quality = "Qualité des effets",
	high = "Haute",
	low = "Basse",
	shake = "Secousse de caméra",
	yes = "Oui",
	no = "Non",
	creditsBody = "Orrevane\n\nUn jeu de rôle fantasy original.\n\n"
		.. "Conception et direction : le créateur d'Orrevane\n"
		.. "Programmation et décors : réalisés avec l'aide d'assistants IA\n\n"
		.. "Merci de faire partie des premiers voyageurs.",
}

local player = Players.LocalPlayer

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
	button.Size = UDim2.fromOffset(340, size + 22)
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
	column.Size = UDim2.fromOffset(480, 640)
	column.Parent = root
	local scale = Instance.new("UIScale")
	scale.Parent = column
	local function resize()
		local size = gui.AbsoluteSize
		if size.Y <= 0 then
			return
		end
		local factor = math.clamp(math.min(size.Y / 660, size.X / 760), 0.5, 1.7)
		scale.Scale = factor
		column.Position =
			UDim2.fromOffset(math.max(20, size.X * 0.04), math.max(6, (size.Y - 640 * factor) / 2))
	end
	table.insert(connections, gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize))
	resize()

	-- Titre : grandes capitales dorées, ombre portée et filet.
	local function titleLayer(offset: number, color: Color3): TextLabel
		local item = label(column, TEXT.title, 82, color)
		item.Position = UDim2.fromOffset(offset, 42 + offset)
		item.Size = UDim2.fromOffset(480, 96)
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
	rule(column, UDim2.fromOffset(8, 146), 360)

	local function page(): Frame
		local frame = Instance.new("Frame")
		frame.BackgroundTransparency = 1
		frame.Position = UDim2.fromOffset(0, 200)
		frame.Size = UDim2.fromOffset(440, 440)
		frame.Visible = false
		frame.Parent = column
		local layout = Instance.new("UIListLayout")
		layout.Padding = UDim.new(0, 8)
		layout.SortOrder = Enum.SortOrder.LayoutOrder
		layout.Parent = frame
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

	-- Menu principal.
	local play = textButton(main, TEXT.play, 36, function()
		if not closed then
			onPlay()
		end
	end)
	play.LayoutOrder = 1
	firstOf[main] = play
	local custom = textButton(main, TEXT.customize, 30, function() end)
	custom.LayoutOrder = 2
	custom.Interactable = false
	custom.Selectable = false
	local customText = custom:FindFirstChild("Caption") :: TextLabel
	customText.RichText = true
	customText.Text = string.format('%s  <font size="18">— %s</font>', TEXT.customize, TEXT.soon)
	customText.TextColor3 = Theme.titleScreen.grey
	textButton(main, TEXT.options, 30, function()
		open(options)
	end).LayoutOrder = 3
	textButton(main, TEXT.credits, 30, function()
		open(credits)
	end).LayoutOrder = 4

	-- Options : curseurs (glisser, toucher, ou boutons − et + à la manette).
	local function slider(
		order: number,
		caption: string,
		attribute: string,
		default: number
	): GuiButton
		local row = Instance.new("Frame")
		row.BackgroundTransparency = 1
		row.Size = UDim2.fromOffset(420, 80)
		row.LayoutOrder = order
		row.Parent = options
		local name = label(row, caption, 26, Theme.titleScreen.cream)
		name.Position = UDim2.fromOffset(14, 0)
		name.Size = UDim2.fromOffset(300, 30)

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
		step(308, "+", 0.1)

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
	qualityButton.Size = UDim2.fromOffset(420, 48)
	qualityButton.LayoutOrder = 3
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
	shakeButton.Size = UDim2.fromOffset(420, 48)
	shakeButton.LayoutOrder = 4
	showShake()
	textButton(options, TEXT.back, 28, back).LayoutOrder = 5

	local body = label(credits, TEXT.creditsBody, 22, Theme.titleScreen.cream)
	body.Size = UDim2.fromOffset(420, 230)
	body.Position = UDim2.fromOffset(14, 0)
	body.TextWrapped = true
	body.TextYAlignment = Enum.TextYAlignment.Top
	body.LayoutOrder = 1
	local creditsBack = textButton(credits, TEXT.back, 28, back)
	creditsBack.LayoutOrder = 2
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
