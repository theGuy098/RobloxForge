--!strict
-- Le joueur est-il en combat ? Une seule réponse pour toute l'interface : l'écran vide, les gestes courts et le
-- rangement forcé quand on est attaqué. Affichage seulement : le serveur ne s'y fie jamais.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local GestureTimeline = require(Shared.logic.GestureTimeline)
local HudCurtain = require(script.Parent.HudCurtain)
local Theme = require(script.Parent.Theme)

local CombatPulse = {}

local lastAt = -math.huge
local started = false
local hitListeners: { () -> () } = {}
local deathListeners: { () -> () } = {}

-- Recharge (drapeau `retoursCombat`) : voile sombre sur toute la case tant qu'elle dure.
function CombatPulse.darken(button: GuiObject, on: boolean)
	local dim = button:FindFirstChild("Dim")
	if dim == nil then
		local created = Instance.new("Frame")
		created.Name = "Dim"
		created.BackgroundColor3 = Theme.night.shade
		created.BackgroundTransparency = 0.45
		created.BorderSizePixel = 0
		created.Size = UDim2.fromScale(1, 1)
		created.ZIndex = 1
		local corner = button:FindFirstChildOfClass("UICorner")
		if corner then
			corner:Clone().Parent = created
		end
		created.Parent = button
		dim = created
	end
	(dim :: Frame).Visible = on
end

-- Retour d'une compétence : la case s'illumine puis s'éteint. Rien en mouvements réduits ni si le
-- joueur a coupé les éclats.
function CombatPulse.flashReady(button: GuiObject)
	local player = Players.LocalPlayer
	if
		GuiService.ReducedMotionEnabled
		or player:GetAttribute("ReducedMotion") == true
		or player:GetAttribute("VfxFlash") == false
	then
		return
	end
	local shine = Instance.new("Frame")
	shine.Name = "Ready"
	shine.BackgroundColor3 = Theme.night.select
	shine.BackgroundTransparency = 0.15
	shine.BorderSizePixel = 0
	shine.Size = UDim2.fromScale(1, 1)
	shine.ZIndex = 5
	local corner = button:FindFirstChildOfClass("UICorner")
	if corner then
		corner:Clone().Parent = shine
	end
	shine.Parent = button
	TweenService:Create(shine, TweenInfo.new(0.35), { BackgroundTransparency = 1 }):Play()
	task.delay(0.35, function()
		shine:Destroy()
	end)
end

function CombatPulse.beat()
	lastAt = os.clock()
end

function CombatPulse.onHit(callback: () -> ())
	table.insert(hitListeners, callback)
end

function CombatPulse.onDeath(callback: () -> ())
	table.insert(deathListeners, callback)
end

-- Arme en main (le serveur la range seul après le combat), ou coup donné ou reçu il y a peu.
function CombatPulse.active(): boolean
	if os.clock() - lastAt < GestureTimeline.COMBAT_HOLD then
		return true
	end
	local character = Players.LocalPlayer.Character
	return character ~= nil
		and type(character:GetAttribute("WeaponCategory")) == "string"
		and character:GetAttribute("Sheathed") == false
end

local function watch(character: Model)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if humanoid == nil or not humanoid:IsA("Humanoid") then
		return
	end
	local before = humanoid.Health
	humanoid.HealthChanged:Connect(function(health: number)
		local hit = GestureTimeline.isHit(before, health, humanoid.MaxHealth)
		before = health
		if hit then
			CombatPulse.beat()
			for _, callback in hitListeners do
				callback()
			end
		end
	end)
	humanoid.Died:Connect(function()
		for _, callback in deathListeners do
			callback()
		end
	end)
end

function CombatPulse.start()
	if started then
		return
	end
	started = true
	local player = Players.LocalPlayer
	player.CharacterAdded:Connect(watch)
	if player.Character ~= nil then
		task.spawn(watch, player.Character)
	end
	-- Chargement protégé : sans le combat, l'interface fonctionne quand même.
	local ok, combat = pcall(function()
		return (require :: any)(script.Parent.Parent.controllers.combat.CombatController)
	end)
	if ok then
		combat.onChange(function(name: string)
			if name ~= "refused" then
				CombatPulse.beat()
			end
		end)
	end
end

HudCurtain.watchCombat(CombatPulse.active)

return CombatPulse
