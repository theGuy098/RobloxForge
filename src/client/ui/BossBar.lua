--!strict
-- Barre de vie du boss en haut de l'écran : apparaît quand on combat un boss (proche ou déjà blessé).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Strings = require(ReplicatedStorage:WaitForChild("Shared").data.Strings)

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Noms = require(Shared.data.textes.Noms)
local HudLayout = require(Shared.logic.HudLayout)
local ServerConfig = require(Shared.data.ServerConfig)
local HudCurtain = require(script.Parent.HudCurtain)
local Theme = require(script.Parent.Theme)
local TouchMode = require(script.Parent.TouchMode)

local BossBar = {}

local SHOW_RANGE = 70
-- Avec les barres vivantes, le rappel suit la portée des arcs.
local REMINDER_RANGE = 150
-- Le choix du boss relit tous les monstres : quatre fois par seconde suffisent, pas à chaque image.
local SEARCH_SECONDS = 0.25

local function findBoss(root: BasePart, range: number): BasePart?
	local greybox = Workspace:FindFirstChild("Greybox")
	if greybox == nil then
		return nil
	end
	local best: BasePart? = nil
	local bestDistance = range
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

	-- Barres vivantes : les arcs sont à côté du boss. Il ne reste qu'un petit rappel quand il sort de l'écran.
	local discreet = (ServerConfig.features :: any).barresVivantes == true
	if discreet then
		holder.BackgroundTransparency = 1
		local outline = holder:FindFirstChildOfClass("UIStroke")
		if outline then
			outline.Enabled = false
		end
		title.TextTransparency = 0.15
		back.Position = UDim2.new(0.25, 0, 1, -14)
		back.Size = UDim2.new(0.5, 0, 0, 6)
	end

	local function onScreen(part: BasePart): boolean
		local camera = Workspace.CurrentCamera
		if camera == nil then
			return false
		end
		local _, visible = camera:WorldToViewportPoint(part.Position)
		return visible
	end

	local player = Players.LocalPlayer
	local found: BasePart? = nil
	local nextSearch = 0
	-- Dernier titre écrit : il n'est recomposé que si le nom, le niveau ou la langue change.
	local shownName: any, shownLevel: any, shownLanguage: string? = nil, nil, nil
	RunService.Heartbeat:Connect(function()
		local character = Players.LocalPlayer.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local now = os.clock()
		if not (root and root:IsA("BasePart")) then
			found, nextSearch = nil, 0
		elseif now >= nextSearch then
			found = findBoss(root, if discreet then REMINDER_RANGE else SHOW_RANGE)
			nextSearch = now + SEARCH_SECONDS
		end
		-- Entre deux recherches, un boss mort ou retiré disparaît tout de suite.
		local boss = found
		if boss then
			local health = boss:GetAttribute("Health")
			if
				boss.Parent == nil
				or boss.Transparency >= 0.5
				or type(health) ~= "number"
				or health <= 0
			then
				boss, found = nil, nil
			end
		end
		if boss and discreet and onScreen(boss) then
			boss = nil
		end
		holder.Visible = boss ~= nil
		if player:GetAttribute("BossBarVisible") ~= (boss ~= nil) then
			player:SetAttribute("BossBarVisible", boss ~= nil)
		end
		if boss then
			local health = boss:GetAttribute("Health") :: number
			local maximum = boss:GetAttribute("MaxHealth") :: number
			local level = boss:GetAttribute("Level")
			local name = boss:GetAttribute("DisplayName")
			local language = Strings.getLanguage()
			if name ~= shownName or level ~= shownLevel or language ~= shownLanguage then
				shownName, shownLevel, shownLanguage = name, level, language
				title.Text = Strings.get(
					"interfaces_boss_titre",
					if name then Noms.dire(name :: string) else Strings.get("interfaces_boss_nom"),
					tostring(level or "?")
				)
			end
			setRatio(math.clamp(health / math.max(1, maximum), 0, 1))
		end
	end)
end

return BossBar
