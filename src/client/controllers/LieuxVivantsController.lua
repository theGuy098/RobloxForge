--!strict
-- Petits lieux (drapeau `lieuxVivants`) côté client : la petite pause de caméra devant une vue, et les coffres des
-- routes grisés comme ceux du monde (ChestController).

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ServerConfig = require(Shared.data.ServerConfig)

local PAUSE = 3.5 -- secondes sur la vue
local MONTEE = 1.6 -- secondes pour y aller

local LieuxVivantsController = {}

local started = false
local enCours = false

-- La caméra s'élève doucement derrière le joueur et regarde au loin, puis rend la main.
local function regarder()
	local player = Players.LocalPlayer
	local camera = Workspace.CurrentCamera
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if
		enCours
		or camera == nil
		or root == nil
		or camera.CameraType ~= Enum.CameraType.Custom
		or player:GetAttribute("Acces_reduceMotion") == true
	then
		return
	end
	enCours = true
	local look = camera.CFrame.LookVector
	local devant = Vector3.new(look.X, 0, look.Z)
	devant = if devant.Magnitude > 0.01 then devant.Unit else root.CFrame.LookVector
	local oeil = root.Position - devant * 14 + Vector3.new(0, 16, 0)
	local cible = root.Position + devant * 120
	camera.CameraType = Enum.CameraType.Scriptable
	local tween = TweenService:Create(
		camera,
		TweenInfo.new(MONTEE, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),
		{ CFrame = CFrame.lookAt(oeil, cible) }
	)
	tween:Play()
	task.delay(PAUSE, function()
		tween:Cancel()
		if camera.CameraType == Enum.CameraType.Scriptable then
			camera.CameraType = Enum.CameraType.Custom
		end
		enCours = false
	end)
end

function LieuxVivantsController.start()
	if started or (ServerConfig.features :: any).lieuxVivants ~= true then
		return
	end
	started = true
	require(script.Parent.ChestController).start()
	ProximityPromptService.PromptTriggered:Connect(function(prompt: ProximityPrompt)
		local part = prompt.Parent
		if part ~= nil and part:GetAttribute("LieuVue") == true then
			regarder()
		end
	end)
end

return LieuxVivantsController
