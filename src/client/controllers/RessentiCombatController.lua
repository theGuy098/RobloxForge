--!strict
-- Ressenti de combat (drapeau `ressentiCombat`, éteint) : coup parfait, parade, esquive au dernier moment, coup
-- final et dégât reçu. Bord d'écran teinté, petite secousse, arrêt d'image, son et vibration. N'envoie rien et ne
-- change aucun dégât. Les recettes sont dans shared/logic/RessentiCombat.lua. NON VÉRIFIÉ EN STUDIO.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RessentiCombat = require(Shared.logic.RessentiCombat)
local ServerConfig = require(Shared.data.ServerConfig)
local AnimPlayer = require(script.Parent.combat.AnimPlayer)
local RemoteClient = require(script.Parent.RemoteClient)
local SfxController = require(script.Parent.SfxController)
local VfxPlayer = require(script.Parent.VfxPlayer)

local RessentiCombatController = {}

local player = Players.LocalPlayer
local started = false
local last: { [string]: number } = {}
local edges: { Frame } = {}

local function comfort(): RessentiCombat.Comfort
	return {
		reducedMotion = GuiService.ReducedMotionEnabled
			or player:GetAttribute("ReducedMotion") == true,
		shake = player:GetAttribute("VfxShake") ~= false,
		flash = player:GetAttribute("VfxFlash") ~= false,
		vibration = player:GetAttribute("Vibration") ~= false,
	}
end

-- Quatre bandes le long des bords : le centre de l'écran reste toujours lisible.
local function buildEdges()
	local gui = Instance.new("ScreenGui")
	gui.Name = "RessentiCombat"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 14
	-- position, taille, sens du dégradé (opaque au bord, invisible vers le centre)
	local sides: { { any } } = {
		{ UDim2.fromScale(0, 0), UDim2.fromScale(1, 0.16), 90 },
		{ UDim2.fromScale(0, 0.84), UDim2.fromScale(1, 0.16), 270 },
		{ UDim2.fromScale(0, 0), UDim2.fromScale(0.1, 1), 0 },
		{ UDim2.fromScale(0.9, 0), UDim2.fromScale(0.1, 1), 180 },
	}
	for _, side in sides do
		local edge = Instance.new("Frame")
		edge.Position = side[1]
		edge.Size = side[2]
		edge.BorderSizePixel = 0
		edge.BackgroundTransparency = 1
		local gradient = Instance.new("UIGradient")
		gradient.Rotation = side[3]
		gradient.Transparency = NumberSequence.new(0, 1)
		gradient.Parent = edge
		edge.Parent = gui
		table.insert(edges, edge)
	end
	gui.Parent = player:WaitForChild("PlayerGui")
end

local function flash(color: { number }, alpha: number, duration: number)
	for _, edge in edges do
		edge.BackgroundColor3 = Color3.fromRGB(color[1], color[2], color[3])
		edge.BackgroundTransparency = 1 - alpha
		TweenService:Create(
			edge,
			TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{ BackgroundTransparency = 1 }
		):Play()
	end
end

-- Vibration du téléphone ou de la manette. Un appareil sans vibreur ne fait rien, sans erreur.
local function vibrate(strength: number, duration: number)
	pcall(function()
		local effect = Instance.new("HapticEffect") :: any
		effect.Type = (Enum :: any).HapticEffectType.Custom
		effect:SetWaveformKeys({
			FloatCurveKey.new(0, strength),
			FloatCurveKey.new(duration * 1000, 0),
		})
		effect.Parent = Workspace
		effect:Play()
		task.delay(duration + 0.5, effect.Destroy, effect)
	end)
end

local function feel(kind: string, strength: number?)
	local data = RessentiCombat.moments[kind]
	local now = os.clock()
	if data == nil or now - (last[kind] or -math.huge) < data.cooldown then
		return
	end
	last[kind] = now
	local plan = RessentiCombat.plan(kind, comfort(), strength)
	if plan == nil then
		return
	end
	local character = player.Character
	if plan.flash then
		flash(plan.flash.color, plan.flash.alpha, plan.flash.duration)
	end
	if plan.shake and character then
		VfxPlayer.shake(character:GetPivot().Position, plan.shake.strength, plan.shake.duration)
	end
	if plan.freeze > 0 and character then
		AnimPlayer.freeze(character, plan.freeze)
	end
	if plan.sound then
		SfxController.combat(plan.sound, nil, true)
	end
	if plan.vibration then
		vibrate(plan.vibration.strength, plan.vibration.duration)
	end
end

local function watch(character: Model)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if humanoid == nil or not humanoid:IsA("Humanoid") then
		return
	end
	local health = humanoid.Health
	humanoid.HealthChanged:Connect(function(now: number)
		local strength = RessentiCombat.hurtStrength(health, now, humanoid.MaxHealth)
		health = now
		if strength then
			feel("subi", strength)
		end
	end)
end

function RessentiCombatController.start()
	if started or (ServerConfig.features :: any).ressentiCombat ~= true then
		return
	end
	started = true
	buildEdges()
	player.CharacterAdded:Connect(watch)
	if player.Character then
		task.spawn(watch, player.Character)
	end
	task.spawn(function()
		RemoteClient.listen("CombatEvent", function(event: any)
			if type(event) ~= "table" then
				return
			end
			if event.type == "hits" then
				local kind = RessentiCombat.fromHits(event, player.UserId)
				if kind then
					feel(kind)
				end
			elseif event.type == "blocked" and event.parry == true then
				feel("parade")
			elseif event.type == "dodged" then
				feel("esquive")
			end
		end)
	end)
end

return RessentiCombatController
