--!strict
-- Aperçu des effets (outil de test) : petit panneau en haut de l'écran pour parcourir et rejouer
-- tous les effets, famille par famille, devant son personnage.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Strings = require(Shared.data.Strings)
local VfxRules = require(Shared.logic.VfxRules)
local VfxController = require(script.Parent.Parent.controllers.VfxController)
local VfxPlayer = require(script.Parent.Parent.controllers.VfxPlayer)
local Theme = require(script.Parent.Theme)

local AURA_SECONDS = 6
local FAMILIES = { "weapon", "armor", "skill", "monster" }

local VfxPreview = {}

local gui: ScreenGui? = nil
local family = "weapon"
local positions: { [string]: number } = {}
local stopAura: (() -> ())? = nil

local function stop()
	if stopAura then
		stopAura()
		stopAura = nil
	end
end

local function play(key: string)
	stop()
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root == nil or not root:IsA("BasePart") then
		return
	end
	local effect = VfxController.effect(family, key)
	local ahead = root.Position + root.CFrame.LookVector * 12
	local context = {
		caster = root,
		casterPosition = root.Position,
		targetPosition = ahead,
		area = ahead - Vector3.new(0, 2.8, 0),
	}
	if VfxRules.isLooping(effect) then
		local current = VfxPlayer.attach(effect, context)
		stopAura = current
		task.delay(AURA_SECONDS, function()
			if stopAura == current then
				stop()
			end
		end)
	else
		VfxController.play(family, key, context)
	end
end

function VfxPreview.close()
	stop()
	if gui then
		gui:Destroy()
		gui = nil
	end
end

function VfxPreview.open()
	VfxPreview.close()
	local screen = Instance.new("ScreenGui")
	screen.Name = "VfxPreview"
	screen.ResetOnSpawn = false
	screen.DisplayOrder = 5
	screen.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	gui = screen

	local panel = Theme.frame(screen, Theme.colors.panel, UDim2.fromOffset(380, 126))
	panel.AnchorPoint = Vector2.new(0.5, 0)
	panel.Position = UDim2.new(0.5, 0, 0, 8)
	panel.BackgroundTransparency = 0.1
	Theme.corner(panel, 10)
	Theme.stroke(panel)
	Theme.padding(panel, 8)
	Theme.listLayout(panel, 6)

	local function row(order: number, height: number): Frame
		local frame = Theme.frame(panel, Theme.colors.panel, UDim2.new(1, 0, 0, height))
		frame.BackgroundTransparency = 1
		frame.LayoutOrder = order
		Theme.listLayout(frame, 6, true)
		return frame
	end
	local tabs = row(1, 32)
	local title = Theme.label(panel, "", 13)
	title.LayoutOrder = 2
	title.Size = UDim2.new(1, 0, 0, 30)
	title.AutomaticSize = Enum.AutomaticSize.None
	title.TextXAlignment = Enum.TextXAlignment.Center
	local controls = row(3, 36)

	local tabButtons: { [string]: TextButton } = {}

	-- `step` : -1 précédent, 0 rejouer, 1 suivant.
	local function show(step: number)
		for name, button in tabButtons do
			button.BackgroundColor3 = if name == family
				then Theme.colors.accent
				else Theme.colors.panelAlt
		end
		local keys = VfxRules.sortedKeys(VfxController.family(family))
		if #keys == 0 then
			stop()
			title.Text = Strings.get("vfx_empty")
			return
		end
		local index = ((positions[family] or 1) - 1 + step) % #keys + 1
		positions[family] = index
		title.Text = Strings.get("vfx_counter", index, #keys, keys[index])
		play(keys[index])
	end

	for order, name in FAMILIES do
		local button = Theme.button(
			tabs,
			Strings.get("vfx_family_" .. name),
			Theme.colors.panelAlt,
			UDim2.new(0.25, -5, 1, 0)
		)
		button.LayoutOrder = order
		button.TextSize = 12
		button.Activated:Connect(function()
			family = name
			show(0)
		end)
		tabButtons[name] = button
	end

	local function control(order: number, key: string, color: Color3, action: () -> ())
		local button = Theme.button(controls, Strings.get(key), color, UDim2.new(0.25, -5, 1, 0))
		button.LayoutOrder = order
		button.TextSize = 13
		button.Activated:Connect(action)
	end
	control(1, "vfx_previous", Theme.colors.panelAlt, function()
		show(-1)
	end)
	control(2, "vfx_replay", Theme.colors.accent, function()
		show(0)
	end)
	control(3, "vfx_next", Theme.colors.panelAlt, function()
		show(1)
	end)
	control(4, "vfx_close", Theme.colors.bad, VfxPreview.close)

	show(0)
end

return VfxPreview
