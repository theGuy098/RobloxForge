--!strict
-- Le joueur est-il en combat ? Une seule réponse pour toute l'interface : l'écran vide, les gestes courts et le
-- rangement forcé quand on est attaqué. Affichage seulement : le serveur ne s'y fie jamais.

local Players = game:GetService("Players")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local GestureTimeline = require(Shared.logic.GestureTimeline)

local CombatPulse = {}

local lastAt = -math.huge
local started = false
local hitListeners: { () -> () } = {}
local deathListeners: { () -> () } = {}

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

return CombatPulse
