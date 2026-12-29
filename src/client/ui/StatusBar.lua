--!strict
-- Barre d'état en bas au milieu : niveau, classe, argent, barre d'XP, puis vie (rouge) et énergie (bleue)
-- côte à côte. Rien ne reste à l'écran : chaque partie n'apparaît que lorsqu'elle change (HudFade, plan directeur §20.5).
-- L'énergie est publiée par SkillBar (attribut EnergyRatio du joueur).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Strings = require(Shared.data.Strings)
local HudLayout = require(Shared.logic.HudLayout)
local ServerConfig = require(Shared.data.ServerConfig)
local State = require(script.Parent.Parent.controllers.State)
local HudCurtain = require(script.Parent.HudCurtain)
local HudFade = require(script.Parent.HudFade)
local PageManager = require(script.Parent.PageManager)
local Theme = require(script.Parent.Theme)
local TouchMode = require(script.Parent.TouchMode)

local StatusBar = {}

local STATUS_SIDE = 12 -- marge de droite de la barre levée (px)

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
	label.TextStrokeColor3 = Theme.night.panel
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
	local back = Theme.frame(parent, Theme.night.panel, size)
	back.Position = position
	back.BackgroundTransparency = 0.2
	Theme.corner(back, radius)
	Theme.stroke(back, Theme.night.trim, if thin then 1 else 1.5)
	local fill = Theme.frame(back, color, UDim2.fromScale(0, 1))
	Theme.corner(fill, radius)
	local label = text(back, if thin then 9 else 12, Theme.night.text, Enum.TextXAlignment.Center)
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
	HudCurtain.add(gui)

	local holder = Theme.frame(gui, Theme.night.panel, UDim2.fromOffset(460, 52))
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(0.5, 1)
	holder.Position = UDim2.new(0.5, 0, 1, -8)
	if touch then
		-- Position et taille lues dans HudLayout (une seule source pour tout le HUD tactile).
		TouchMode.place(holder, "status")
		holder.Size = TouchMode.size("status")
	end

	-- Niveau, classe, argent et expérience ensemble ; vie et énergie chacune de leur côté.
	local none = Vector2.zero
	local progress =
		HudFade.group(holder, "progress", UDim2.new(1, 0, 0, 28), UDim2.fromOffset(0, 0), none)
	local health =
		HudFade.group(holder, "health", UDim2.new(0.5, -3, 0, 17), UDim2.fromOffset(0, 33), none)
	local energyHolder =
		HudFade.group(holder, "energy", UDim2.new(0.5, -3, 0, 17), UDim2.new(0.5, 3, 0, 33), none)

	local level = text(progress, 18, Theme.night.text, Enum.TextXAlignment.Left)
	level.Size = UDim2.new(0.34, 0, 0, 22)
	local class = text(progress, 13, Theme.night.muted, Enum.TextXAlignment.Center)
	class.Size = UDim2.new(0.32, 0, 0, 22)
	class.Position = UDim2.fromScale(0.34, 0)
	local ecus = text(progress, 16, Theme.night.warn, Enum.TextXAlignment.Right)
	ecus.Size = UDim2.new(0.34, 0, 0, 22)
	ecus.Position = UDim2.fromScale(0.66, 0)

	local _, setXp =
		bar(progress, Theme.gauge.xp, UDim2.fromOffset(0, 24), UDim2.new(1, 0, 0, 4), true)
	local healthLabel, setHealth =
		bar(health, Theme.gauge.health, UDim2.fromOffset(0, 0), UDim2.fromScale(1, 1))
	local energyLabel, setEnergy =
		bar(energyHolder, Theme.gauge.energy, UDim2.fromOffset(0, 0), UDim2.fromScale(1, 1))
	-- Barres vivantes : vie et énergie sont à côté du personnage, jamais les deux à la fois.
	if (ServerConfig.features :: any).barresVivantes == true then
		health.Visible = false
		energyHolder.Visible = false
	end

	-- Au doigt, la roue ouverte va jusqu'en bas de l'écran : la barre monte dans la bande du haut, à droite des boutons
	-- de Roblox, et redescend quand la roue se ferme.
	local raised = false
	RunService.Heartbeat:Connect(function()
		if touch and raised ~= (PageManager.current() == "menu") then
			raised = not raised
			if raised then
				-- Collée à droite : à gauche, la place est au menu de Roblox.
				holder.AnchorPoint = Vector2.new(1, 0)
				holder.Position = UDim2.new(1, -STATUS_SIDE, 0, HudLayout.STATUS_RAISED_Y)
			else
				TouchMode.place(holder, "status")
			end
		end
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
