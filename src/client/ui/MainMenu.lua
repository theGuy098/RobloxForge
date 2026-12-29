--!strict
-- Menu d'arrivée : décor au coin du feu, titre et choix. Le HUD et les contrôles sont bloqués tant
-- qu'il est ouvert. onPlay est appelé quand le joueur entre dans le jeu.

local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local MenuLighting = require(script.Parent.MenuLighting)
local MenuScene = require(script.Parent.MenuScene)
local MenuView = require(script.Parent.MenuView)
local Theme = require(script.Parent.Theme)

local MainMenu = {}

local STEP = "MainMenuCamera"
local BLOCK = "MainMenuBlock"

-- Aucune attente sans fin : un personnage ou un fondu qui ne vient pas laisserait l'écran noir (secondes).
local CHARACTER_WAIT_SECONDS = 10
local TRAVEL_SECONDS = 1.7
local FADE_OUT_SECONDS = 0.75

-- Raccourcis du jeu neutralisés pendant le menu (les touches de navigation restent libres).
local BLOCKED = {
	Enum.KeyCode.I,
	Enum.KeyCode.C,
	Enum.KeyCode.K,
	Enum.KeyCode.F,
	Enum.KeyCode.J,
	Enum.KeyCode.M,
	Enum.KeyCode.T,
	Enum.KeyCode.One,
	Enum.KeyCode.Two,
	Enum.KeyCode.Three,
	Enum.KeyCode.Four,
	Enum.KeyCode.KeypadOne,
	Enum.KeyCode.KeypadTwo,
	Enum.KeyCode.KeypadThree,
	Enum.KeyCode.KeypadFour,
	Enum.KeyCode.ButtonB,
	Enum.KeyCode.ButtonX,
	Enum.KeyCode.ButtonY,
	Enum.KeyCode.ButtonR2,
}

local CORE = {
	Enum.CoreGuiType.PlayerList,
	Enum.CoreGuiType.Health,
	Enum.CoreGuiType.Backpack,
	Enum.CoreGuiType.Chat,
	Enum.CoreGuiType.EmotesMenu,
}

local function controls(enabled: boolean)
	pcall(function()
		local playerScripts = Players.LocalPlayer:WaitForChild("PlayerScripts")
		local module = (require :: any)(playerScripts:WaitForChild("PlayerModule", 5))
		local playerControls = module:GetControls()
		if enabled then
			playerControls:Enable()
		else
			playerControls:Disable()
		end
	end)
end

-- Masque le reste de l'interface ; renvoie la fonction qui la réaffiche.
local function hideInterface(playerGui: Instance, own: ScreenGui): () -> ()
	local hidden: { ScreenGui } = {}
	local function hide(child: Instance)
		if child:IsA("ScreenGui") and child ~= own and child.Enabled then
			child.Enabled = false
			table.insert(hidden, child)
		end
	end
	for _, child in playerGui:GetChildren() do
		hide(child)
	end
	local added = playerGui.ChildAdded:Connect(function(child: Instance)
		task.defer(hide, child)
	end)

	local core: { Enum.CoreGuiType } = {}
	for _, kind in CORE do
		pcall(function()
			if StarterGui:GetCoreGuiEnabled(kind) then
				table.insert(core, kind)
				StarterGui:SetCoreGuiEnabled(kind, false)
			end
		end)
	end
	local prompts = ProximityPromptService.Enabled
	ProximityPromptService.Enabled = false
	local touchControls = GuiService.TouchControlsEnabled
	GuiService.TouchControlsEnabled = false

	return function()
		added:Disconnect()
		for _, screen in hidden do
			screen.Enabled = true
		end
		for _, kind in core do
			pcall(function()
				StarterGui:SetCoreGuiEnabled(kind, true)
			end)
		end
		ProximityPromptService.Enabled = prompts
		GuiService.TouchControlsEnabled = touchControls
	end
end

local function followCamera(camera: Camera): (() -> ())?
	local player = Players.LocalPlayer
	local deadline = os.clock() + CHARACTER_WAIT_SECONDS
	while player.Character == nil and os.clock() < deadline do
		task.wait(0.1)
	end
	local character = player.Character
	if character == nil then
		camera.CameraType = Enum.CameraType.Custom
		return nil
	end
	local root = character:WaitForChild("HumanoidRootPart", math.max(1, deadline - os.clock()))
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if root == nil or not root:IsA("BasePart") then
		camera.CameraType = Enum.CameraType.Custom
		return nil
	end
	local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
	look = if look.Magnitude > 0.01 then look.Unit else Vector3.new(0, 0, -1)
	local focus = root.Position + Vector3.new(0, 1.5, 0)
	local start = CFrame.lookAt(focus - look * 30 + Vector3.new(0, 18, 0), focus)
	local finish = CFrame.lookAt(focus - look * 12 + Vector3.new(0, 4.5, 0), focus)
	camera.CFrame = start
	camera.Focus = CFrame.new(focus)
	local tween = TweenService:Create(
		camera,
		TweenInfo.new(TRAVEL_SECONDS, Enum.EasingStyle.Cubic, Enum.EasingDirection.InOut),
		{ CFrame = finish }
	)
	return function()
		tween:Play()
		task.wait(TRAVEL_SECONDS)
		if humanoid then
			camera.CameraSubject = humanoid
		end
		camera.CameraType = Enum.CameraType.Custom
	end
end

function MainMenu.show(onPlay: () -> ())
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	if playerGui:FindFirstChild("MainMenu") then
		return
	end
	local camera = workspace.CurrentCamera
	if camera == nil then
		onPlay()
		return
	end

	-- Le nom « MainMenu » sert aussi au contrôleur de son pour choisir la musique.
	local gui = Instance.new("ScreenGui")
	gui.Name = "MainMenu"
	gui.IgnoreGuiInset = true
	gui.ScreenInsets = Enum.ScreenInsets.None
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 50
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = playerGui

	-- Capte les clics hors des boutons pour qu'ils n'atteignent pas le jeu (attaque).
	local blocker = Instance.new("TextButton")
	blocker.BackgroundTransparency = 1
	blocker.Text = ""
	blocker.Modal = true
	blocker.Selectable = false
	blocker.AutoButtonColor = false
	blocker.Size = UDim2.fromScale(1, 1)
	blocker.Parent = gui

	local black = Instance.new("Frame")
	black.BackgroundColor3 = Theme.night.shade
	black.BorderSizePixel = 0
	black.Size = UDim2.fromScale(1, 1)
	black.ZIndex = 10
	black.Parent = gui

	local restoreInterface = hideInterface(playerGui, gui)
	task.spawn(controls, false)

	local built, result = pcall(MenuScene.build)
	if not built then
		warn("[MainMenu] décor indisponible : " .. tostring(result))
		restoreInterface()
		task.spawn(controls, true)
		gui:Destroy()
		onPlay()
		return
	end
	local scene = result :: MenuScene.Scene
	local lighting = MenuLighting.apply()
	local previousFieldOfView = camera.FieldOfView

	local leaving = false
	local started = os.clock()
	local parallax = Vector2.zero
	RunService:BindToRenderStep(STEP, Enum.RenderPriority.Camera.Value + 1, function(delta: number)
		local now = os.clock() - started
		scene.update(now)
		lighting.hold()
		local target = Vector2.zero
		if UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse then
			local size = camera.ViewportSize
			local mouse = UserInputService:GetMouseLocation()
			target = Vector2.new(mouse.X / size.X - 0.5, mouse.Y / size.Y - 0.5)
		end
		parallax = parallax:Lerp(target, math.min(1, delta * 2))
		if not leaving then
			camera.CameraType = Enum.CameraType.Scriptable
			camera.FieldOfView = scene.fieldOfView
			camera.CFrame = scene.camera(now, parallax)
			camera.Focus = camera.CFrame * CFrame.new(0, 0, -23)
		end
	end)

	local view: MenuView.View

	local function enterGame()
		if leaving then
			return
		end
		leaving = true
		view.close(0.5)
		TweenService:Create(
			camera,
			TweenInfo.new(1.3, Enum.EasingStyle.Sine, Enum.EasingDirection.In),
			{ CFrame = scene.closeUp() }
		):Play()
		task.wait(0.55)
		TweenService:Create(black, TweenInfo.new(FADE_OUT_SECONDS), { BackgroundTransparency = 0 })
			:Play()
		task.wait(FADE_OUT_SECONDS)

		RunService:UnbindFromRenderStep(STEP)
		scene.destroy()
		lighting.restore()
		view.destroy()
		camera.FieldOfView = previousFieldOfView
		local travel = followCamera(camera)
		TweenService:Create(black, TweenInfo.new(0.9), { BackgroundTransparency = 1 }):Play()
		if travel then
			travel()
		end

		ContextActionService:UnbindAction(BLOCK)
		restoreInterface()
		controls(true)
		gui:Destroy()
		onPlay()
	end

	view = MenuView.create(gui, function()
		task.spawn(enterGame)
	end, function(low: boolean)
		scene.setQuality(low)
		lighting.setQuality(low)
	end)

	ContextActionService:BindActionAtPriority(
		BLOCK,
		function(_name: string, state: Enum.UserInputState, input: InputObject)
			if state == Enum.UserInputState.Begin and input.KeyCode == Enum.KeyCode.ButtonB then
				view.back()
			end
			return Enum.ContextActionResult.Sink
		end,
		false,
		Enum.ContextActionPriority.High.Value + 100,
		table.unpack(BLOCKED)
	)

	task.delay(0.8, function()
		if not leaving then
			TweenService:Create(black, TweenInfo.new(1.6), { BackgroundTransparency = 1 }):Play()
		end
	end)
end

return MainMenu
