--!strict
-- Cinématique d'arrivée : le slime Gélatin accueille le joueur. Jouée une fois par joueur (indicateur
-- `introSeen` du profil), rejouable depuis la page Test. Clic, toucher ou espace pour la passer.
-- Provisoire : la mise en scène définitive (décor, effets, musique) arrive en phase A.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Strings = require(ReplicatedStorage:WaitForChild("Shared").data.Strings)

local Cinematic = {}

local playing = false

local PARCHMENT = Color3.fromRGB(233, 220, 190)
local INK = Color3.fromRGB(70, 48, 30)
local LEATHER = Color3.fromRGB(110, 72, 44)

local function disableControls(disabled: boolean)
	pcall(function()
		local moduleScript = Players.LocalPlayer.PlayerScripts:FindFirstChild("PlayerModule")
		if moduleScript == nil then
			return
		end
		local module = (require :: any)(moduleScript)
		local controls = module:GetControls()
		if disabled then
			controls:Disable()
		else
			controls:Enable()
		end
	end)
end

-- Joue la cinématique ; `onDone` est appelé à la fin ou si le joueur la passe.
function Cinematic.play(onDone: (() -> ())?)
	if playing then
		return
	end
	local greybox = workspace:FindFirstChild("Greybox")
	local slime = greybox and greybox:FindFirstChild("IntroSlime")
	local camera = workspace.CurrentCamera
	if slime == nil or not slime:IsA("BasePart") or camera == nil then
		if onDone then
			onDone()
		end
		return
	end
	playing = true
	local skipped = false
	local previousType = camera.CameraType
	disableControls(true)
	-- L'interface permanente est masquée pendant la cinématique.
	local hud = Players.LocalPlayer:WaitForChild("PlayerGui"):FindFirstChild("Hud")
	if hud ~= nil and hud:IsA("ScreenGui") then
		hud.Enabled = false
	end

	local gui = Instance.new("ScreenGui")
	gui.Name = "Cinematic"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 100
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	local black = Instance.new("Frame")
	black.BackgroundColor3 = Color3.new(0, 0, 0)
	black.BorderSizePixel = 0
	black.Size = UDim2.fromScale(1, 1)
	black.ZIndex = 5
	black.Parent = gui

	-- Bandes de cinéma.
	for _, top in { true, false } do
		local bar = Instance.new("Frame")
		bar.BackgroundColor3 = Color3.new(0, 0, 0)
		bar.BorderSizePixel = 0
		bar.Size = UDim2.fromScale(1, 0.1)
		bar.AnchorPoint = Vector2.new(0, if top then 0 else 1)
		bar.Position = UDim2.fromScale(0, if top then 0 else 1)
		bar.ZIndex = 3
		bar.Parent = gui
	end

	local skipLabel = Instance.new("TextLabel")
	skipLabel.BackgroundTransparency = 1
	skipLabel.Text = Strings.get("intro_skip")
	skipLabel.Font = Enum.Font.Gotham
	skipLabel.TextSize = 14
	skipLabel.TextColor3 = Color3.fromRGB(200, 200, 205)
	skipLabel.AnchorPoint = Vector2.new(1, 1)
	skipLabel.Position = UDim2.new(1, -16, 1, -10)
	skipLabel.Size = UDim2.fromOffset(260, 20)
	skipLabel.TextXAlignment = Enum.TextXAlignment.Right
	skipLabel.ZIndex = 6
	skipLabel.Parent = gui

	-- Boîte de dialogue : parchemin, onglet au nom du personnage.
	local box = Instance.new("Frame")
	box.BackgroundColor3 = PARCHMENT
	box.BorderSizePixel = 0
	box.AnchorPoint = Vector2.new(0.5, 1)
	box.Position = UDim2.fromScale(0.5, 0.88)
	box.Size = UDim2.new(0.6, 0, 0, 78)
	box.Visible = false
	box.ZIndex = 4
	box.Parent = gui
	local boxCorner = Instance.new("UICorner")
	boxCorner.CornerRadius = UDim.new(0, 10)
	boxCorner.Parent = box
	local boxStroke = Instance.new("UIStroke")
	boxStroke.Color = LEATHER
	boxStroke.Thickness = 3
	boxStroke.Parent = box
	local tab = Instance.new("TextLabel")
	tab.BackgroundColor3 = LEATHER
	tab.Text = Strings.get("intro_speaker")
	tab.Font = Enum.Font.Fondamento
	tab.TextSize = 15
	tab.TextColor3 = PARCHMENT
	tab.Position = UDim2.fromOffset(20, -14)
	tab.Size = UDim2.fromOffset(120, 26)
	tab.ZIndex = 5
	tab.Parent = box
	local tabCorner = Instance.new("UICorner")
	tabCorner.CornerRadius = UDim.new(0, 6)
	tabCorner.Parent = tab
	local line = Instance.new("TextLabel")
	line.BackgroundTransparency = 1
	line.Font = Enum.Font.Fondamento
	line.TextSize = 22
	line.TextColor3 = INK
	line.TextWrapped = true
	line.Text = ""
	line.Position = UDim2.fromOffset(18, 16)
	line.Size = UDim2.new(1, -36, 1, -22)
	line.TextXAlignment = Enum.TextXAlignment.Left
	line.TextYAlignment = Enum.TextYAlignment.Center
	line.ZIndex = 5
	line.Parent = box

	local title = Instance.new("TextLabel")
	title.BackgroundTransparency = 1
	title.Text = Strings.get("intro_title")
	title.Font = Enum.Font.Fondamento
	title.TextSize = 54
	title.TextColor3 = Color3.fromRGB(245, 240, 225)
	title.TextTransparency = 1
	title.AnchorPoint = Vector2.new(0.5, 0.5)
	title.Position = UDim2.fromScale(0.5, 0.42)
	title.Size = UDim2.fromOffset(600, 70)
	title.ZIndex = 4
	title.Parent = gui
	local subtitle = Instance.new("TextLabel")
	subtitle.BackgroundTransparency = 1
	subtitle.Text = Strings.get("intro_subtitle")
	subtitle.Font = Enum.Font.Fondamento
	subtitle.TextSize = 22
	subtitle.TextColor3 = Color3.fromRGB(220, 214, 196)
	subtitle.TextTransparency = 1
	subtitle.AnchorPoint = Vector2.new(0.5, 0.5)
	subtitle.Position = UDim2.fromScale(0.5, 0.52)
	subtitle.Size = UDim2.fromOffset(600, 30)
	subtitle.ZIndex = 4
	subtitle.Parent = gui

	local skipConnection = UserInputService.InputBegan:Connect(function(input: InputObject)
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
			or input.KeyCode == Enum.KeyCode.Space
		then
			skipped = true
		end
	end)

	-- Attente interrompue par le saut de la cinématique.
	local function wait(seconds: number)
		local untilTime = os.clock() + seconds
		while not skipped and os.clock() < untilTime do
			task.wait()
		end
	end
	local function fade(object: GuiObject, transparency: number, seconds: number)
		TweenService
			:Create(object, TweenInfo.new(seconds), { BackgroundTransparency = transparency })
			:Play()
	end
	local function say(text: string)
		box.Visible = true
		for count = 1, #text do
			if skipped then
				return
			end
			line.Text = string.sub(text, 1, count)
			task.wait(0.03)
		end
		wait(1.6)
	end

	camera.CameraType = Enum.CameraType.Scriptable
	local home = slime.Position
	-- Plan 1 : large, derrière le joueur, légère avancée vers le slime.
	local start = CFrame.lookAt(home + Vector3.new(7, 6, -26), home + Vector3.new(0, 1, 0))
	local finish = CFrame.lookAt(home + Vector3.new(4, 4, -17), home + Vector3.new(0, 1.5, 0))
	camera.CFrame = start
	fade(black, 1, 1.4)
	TweenService:Create(camera, TweenInfo.new(5, Enum.EasingStyle.Sine), { CFrame = finish }):Play()
	wait(2.2)

	-- Plan 2 : gros plan sur le slime qui parle, petit rebond à chaque réplique.
	if not skipped then
		camera.CFrame =
			CFrame.lookAt(home + Vector3.new(2.6, 1.8, -12), home + Vector3.new(0, 0.9, 0))
		TweenService:Create(camera, TweenInfo.new(7, Enum.EasingStyle.Sine), {
			CFrame = CFrame.lookAt(
				home + Vector3.new(1.6, 1.5, -9.5),
				home + Vector3.new(0, 0.9, 0)
			),
		}):Play()
		for _, key in { "intro_line_1", "intro_line_2", "intro_line_3" } do
			if skipped then
				break
			end
			local original = slime.Size
			TweenService
				:Create(
					slime,
					TweenInfo.new(0.12),
					{ Size = original * Vector3.new(1.08, 0.88, 1.08) }
				)
				:Play()
			task.delay(0.14, function()
				TweenService
					:Create(slime, TweenInfo.new(0.18, Enum.EasingStyle.Back), { Size = original })
					:Play()
			end)
			say(Strings.get(key))
		end
	end
	box.Visible = false

	-- Plan 3 : titre sur fond noir.
	if not skipped then
		fade(black, 0.35, 1)
		for _, label in { title, subtitle } do
			TweenService:Create(label, TweenInfo.new(1.2), { TextTransparency = 0 }):Play()
		end
		wait(3.2)
	end

	-- Retour au joueur.
	fade(black, 0, 0.4)
	wait(0.5)
	skipConnection:Disconnect()
	camera.CameraType = previousType
	if previousType == Enum.CameraType.Scriptable then
		camera.CameraType = Enum.CameraType.Custom
	end
	disableControls(false)
	if hud ~= nil and hud:IsA("ScreenGui") then
		hud.Enabled = true
	end
	TweenService:Create(black, TweenInfo.new(0.8), { BackgroundTransparency = 1 }):Play()
	task.delay(0.9, function()
		gui:Destroy()
	end)
	playing = false
	if onDone then
		onDone()
	end
end

return Cinematic
