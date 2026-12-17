--!strict
-- Souris verrouillée au centre sur PC : la caméra tourne au mouvement de la souris, sans clic droit.
-- Shift bascule le verrouillage (libre pour cliquer dans les pages).
-- Libérée automatiquement quand une interface est ouverte (pages, dialogue PNJ, menu principal,
-- cinématique, saisie au chat) et tant que LeftAlt est maintenu. Inactive sur tactile.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local PageManager = require(script.Parent.Parent.ui.PageManager)
local DialoguePanel = require(script.Parent.Parent.ui.DialoguePanel)

local MouseLockController = {}

local BIND = "MouseLockApply"
local SHOULDER = Vector3.new(2.4, 0.3, 0)
local altHeld = false
-- Verrouillage actif : Shift le bascule. Vrai par défaut, comme avant.
local lockOn = true

-- Vrai si une interface demande la souris (page ouverte, dialogue, menu, cinématique, saisie).
local function uiOpen(playerGui: PlayerGui): boolean
	if PageManager.current() ~= nil or DialoguePanel.isOpen() then
		return true
	end
	if UserInputService:GetFocusedTextBox() ~= nil then
		return true
	end
	local menu = playerGui:FindFirstChild("MainMenu")
	if menu ~= nil and menu:IsA("ScreenGui") and menu.Enabled then
		return true
	end
	return playerGui:FindFirstChild("Cinematic") ~= nil
end

function MouseLockController.start()
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

	local gui = Instance.new("ScreenGui")
	gui.Name = "MouseLock"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 20
	gui.Parent = playerGui

	-- Viseur central : visible uniquement quand la souris est verrouillée.
	local dot = Instance.new("Frame")
	dot.Name = "Crosshair"
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	dot.Position = UDim2.fromScale(0.5, 0.5)
	dot.Size = UDim2.fromOffset(6, 6)
	dot.BackgroundColor3 = Color3.new(1, 1, 1)
	dot.BackgroundTransparency = 0.1
	dot.BorderSizePixel = 0
	dot.Visible = false
	dot.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = dot
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.new(0, 0, 0)
	stroke.Thickness = 1
	stroke.Parent = dot

	UserInputService.InputBegan:Connect(function(input: InputObject)
		if input.KeyCode == Enum.KeyCode.LeftAlt then
			altHeld = true
		end
		if
			(input.KeyCode == Enum.KeyCode.LeftShift or input.KeyCode == Enum.KeyCode.RightShift)
			and not uiOpen(playerGui)
		then
			lockOn = not lockOn
		end
	end)
	UserInputService.InputEnded:Connect(function(input: InputObject)
		if input.KeyCode == Enum.KeyCode.LeftAlt then
			altHeld = false
		end
	end)
	UserInputService.WindowFocusReleased:Connect(function()
		altHeld = false
	end)

	-- Réappliqué à chaque image après la caméra, pour qu'elle ne soit pas remise en mode libre.
	RunService:BindToRenderStep(BIND, Enum.RenderPriority.Last.Value, function()
		local pc = UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
		local locked = pc and lockOn and not altHeld and not uiOpen(playerGui)
		if locked then
			UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
			UserInputService.MouseIconEnabled = false
		else
			UserInputService.MouseBehavior = Enum.MouseBehavior.Default
			UserInputService.MouseIconEnabled = true
		end
		dot.Visible = locked
		-- Caméra à l'épaule (comme Fortnite) : le personnage reste à gauche du viseur pour bien voir devant.
		local character = Players.LocalPlayer.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			local goal = if locked then SHOULDER else Vector3.zero
			humanoid.CameraOffset = humanoid.CameraOffset:Lerp(goal, 0.15)
		end
	end)
end

return MouseLockController
