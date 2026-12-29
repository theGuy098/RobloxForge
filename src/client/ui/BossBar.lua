--!strict
-- Barre de vie du boss en haut de l'écran : apparaît quand on combat un boss (proche ou déjà blessé).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Strings = require(ReplicatedStorage:WaitForChild("Shared").data.Strings)

local Shared = ReplicatedStorage:WaitForChild("Shared")
local HudLayout = require(Shared.logic.HudLayout)
local HudCurtain = require(script.Parent.HudCurtain)
local Theme = require(script.Parent.Theme)
local TouchMode = require(script.Parent.TouchMode)

local BossBar = {}

local SHOW_RANGE = 70

local function findBoss(root: BasePart): BasePart?
	local greybox = Workspace:FindFirstChild("Greybox")
	if greybox == nil then
		return nil
	end
	local best: BasePart? = nil
	local bestDistance = SHOW_RANGE
	for _, item in greybox:GetChildren() do
		if item:IsA("BasePart") and item:GetAttribute("Boss") == true then
			local health = item:GetAttribute("Health")
			local maximum = item:GetAttribute("MaxHealth")
			if
				type(health) == "number"
				and type(maximum) == "number"
				and health > 0
				and item.Transparency < 0.5
			then
				local distance = (item.Position - root.Position).Magnitude
				local engaged = health < maximum or distance < 35
				if engaged and distance < bestDistance then
					best, bestDistance = item, distance
				end
			end
		end
	end
	return best
end

function BossBar.start()
	local touch = TouchMode.isTouch()
	local gui = Instance.new("ScreenGui")
	gui.Name = "BossBar"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 5
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	HudCurtain.add(gui)

	local holder = Theme.frame(gui, Theme.night.panel, UDim2.new(0.42, 0, 0, 44))
	holder.AnchorPoint = Vector2.new(0.5, 0)
	holder.Position = UDim2.new(0.5, 0, 0, 12)
	if touch then
		-- Tactile : bande du haut lue dans HudLayout (à droite de la minimap, à gauche des boutons de
		-- combat), sous la barre Roblox. Le guide s'efface pendant que la barre est visible.
		holder.AnchorPoint = Vector2.new(0, 0)
		holder.Position = UDim2.fromOffset(HudLayout.band.left, HudLayout.band.top)
		holder.Size = UDim2.fromOffset(HudLayout.band.width, 44)
	end
	holder.BackgroundTransparency = 0.25
	holder.Visible = false
	Theme.corner(holder, 10)
	Theme.stroke(holder, Theme.night.trim, 2)

	local title = Theme.label(holder, "", 16, Theme.night.text)
	title.Size = UDim2.new(1, -16, 0, 20)
	title.Position = UDim2.fromOffset(8, 2)
	title.AutomaticSize = Enum.AutomaticSize.None
	title.TextXAlignment = Enum.TextXAlignment.Center
	title.Font = Theme.fonts.title
	title.TextStrokeTransparency = 0.5
	if touch then
		-- Bande étroite : un nom long se réduit au lieu de passer sur la barre de vie.
		title.TextScaled = true
		local titleLimit = Instance.new("UITextSizeConstraint")
		titleLimit.MinTextSize = 12
		titleLimit.MaxTextSize = 16
		titleLimit.Parent = title
	end

	local back, setRatio = Theme.bar(holder, Theme.gauge.boss, 14)
	back.Position = UDim2.new(0, 10, 1, -20)
	back.Size = UDim2.new(1, -20, 0, 14)

	local player = Players.LocalPlayer
	RunService.Heartbeat:Connect(function()
		local character = Players.LocalPlayer.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local boss = if root and root:IsA("BasePart") then findBoss(root) else nil
		holder.Visible = boss ~= nil
		if player:GetAttribute("BossBarVisible") ~= (boss ~= nil) then
			player:SetAttribute("BossBarVisible", boss ~= nil)
		end
		if boss then
			local health = boss:GetAttribute("Health") :: number
			local maximum = boss:GetAttribute("MaxHealth") :: number
			local level = boss:GetAttribute("Level")
			local name = boss:GetAttribute("DisplayName")
			title.Text = Strings.get(
				"interfaces_boss_titre",
				name or Strings.get("interfaces_boss_nom"),
				tostring(level or "?")
			)
			setRatio(math.clamp(health / math.max(1, maximum), 0, 1))
		end
	end)
end

return BossBar
