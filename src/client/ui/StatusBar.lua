--!strict
-- Barre d'état en bas au milieu : niveau, classe, argent, barre d'XP, puis vie (rouge) et énergie (bleue)
-- côte à côte. L'énergie est publiée par SkillBar (attribut EnergyRatio du joueur).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Strings = require(Shared.data.Strings)
local State = require(script.Parent.Parent.controllers.State)
local Theme = require(script.Parent.Theme)
local TouchMode = require(script.Parent.TouchMode)

local StatusBar = {}

local CREAM = Color3.fromRGB(245, 236, 214)
local GOLD = Color3.fromRGB(246, 205, 105)
local SHADOW = Color3.fromRGB(20, 14, 10)

local function text(
	parent: Instance,
	size: number,
	color: Color3,
	alignment: Enum.TextXAlignment
): TextLabel
	local label = Theme.label(parent, "", size, color)
	label.AutomaticSize = Enum.AutomaticSize.None
	label.TextXAlignment = alignment
	label.TextStrokeTransparency = 0.3
	label.TextStrokeColor3 = SHADOW
	label.Font = Theme.fonts.title
	return label
end

local function bar(
	parent: Instance,
	color: Color3,
	position: UDim2,
	size: UDim2,
	thin: boolean?
): (TextLabel, (ratio: number) -> ())
	local radius = if thin then 2 else 6
	local back = Theme.frame(parent, Color3.fromRGB(32, 24, 20), size)
	back.Position = position
	back.BackgroundTransparency = 0.2
	Theme.corner(back, radius)
	Theme.stroke(back, Color3.fromRGB(214, 170, 90), if thin then 1 else 1.5)
	local fill = Theme.frame(back, color, UDim2.fromScale(0, 1))
	Theme.corner(fill, radius)
	local label = text(back, if thin then 9 else 12, CREAM, Enum.TextXAlignment.Center)
	label.Visible = thin ~= true
	label.Size = UDim2.fromScale(1, 1)
	label.ZIndex = 3
	return label,
		function(ratio: number)
			fill.Size = UDim2.fromScale(math.clamp(ratio, 0, 1), 1)
		end
end

function StatusBar.start()
	local touch = TouchMode.isTouch()
	local gui = Instance.new("ScreenGui")
	gui.Name = "StatusBar"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = -2
	gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	local holder = Theme.frame(gui, SHADOW, UDim2.fromOffset(460, 52))
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(0.5, 1)
	holder.Position = UDim2.new(0.5, 0, 1, -8)
	if touch then
		-- Position et taille lues dans HudLayout (une seule source pour tout le HUD tactile).
		TouchMode.place(holder, "status")
		holder.Size = TouchMode.size("status")
	end

	local level = text(holder, 18, CREAM, Enum.TextXAlignment.Left)
	level.Size = UDim2.new(0.34, 0, 0, 22)
	local class = text(holder, 13, Color3.fromRGB(225, 215, 190), Enum.TextXAlignment.Center)
	class.Size = UDim2.new(0.32, 0, 0, 22)
	class.Position = UDim2.fromScale(0.34, 0)
	local ecus = text(holder, 16, GOLD, Enum.TextXAlignment.Right)
	ecus.Size = UDim2.new(0.34, 0, 0, 22)
	ecus.Position = UDim2.fromScale(0.66, 0)

	local _, setXp = bar(
		holder,
		Color3.fromRGB(240, 190, 70),
		UDim2.fromOffset(0, 24),
		UDim2.new(1, 0, 0, 4),
		true
	)
	local healthLabel, setHealth =
		bar(holder, Color3.fromRGB(214, 62, 52), UDim2.fromOffset(0, 33), UDim2.new(0.5, -3, 0, 17))
	local energyLabel, setEnergy = bar(
		holder,
		Color3.fromRGB(70, 160, 232),
		UDim2.new(0.5, 3, 0, 33),
		UDim2.new(0.5, -3, 0, 17)
	)

	RunService.Heartbeat:Connect(function()
		local player = State.player
		if player then
			level.Text = Strings.get("hud_level_short", player.level)
			ecus.Text = Strings.get("hud_ecus_short", player.ecus)
			setXp(player.xp / math.max(1, player.xpRequired))
			local classes = State.classes
			class.Text = if classes and classes.classId
				then Strings.get("class_" .. classes.classId)
				else Strings.get("hud_no_class")
		end
		local character = Players.LocalPlayer.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			setHealth(humanoid.Health / math.max(1, humanoid.MaxHealth))
			healthLabel.Text = `{math.ceil(humanoid.Health)} / {math.ceil(humanoid.MaxHealth)}`
		end
		local energy = Players.LocalPlayer:GetAttribute("EnergyRatio")
		if type(energy) == "number" then
			setEnergy(energy)
			energyLabel.Text = `{math.floor(energy * 100)} %`
		end
	end)
end

return StatusBar
