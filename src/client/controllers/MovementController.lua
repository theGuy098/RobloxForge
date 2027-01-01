--!strict
-- Déplacements côté client : Ctrl maintenu en avançant = sprint. Le combat peut limiter la vitesse
-- pendant un coup ou une garde. L'esquive est dans controllers/combat/CombatController.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local PageManager = require(script.Parent.Parent.ui.PageManager)

local MovementController = {}

local WALK_SPEED = 16
local SPRINT_SPEED = 26

local ctrlHeld = false
local limits: { [string]: { speed: number, untilAt: number } } = {}
-- Vitesse de la monture, dictée par le serveur (MountController) ; nil à pied.
local ride: number? = nil

-- Vitesse maximale pendant `duration` secondes (`speed` nil : retire la limite).
function MovementController.limit(tag: string, speed: number?, duration: number)
	if speed then
		limits[tag] = { speed = speed, untilAt = os.clock() + duration }
	else
		limits[tag] = nil
	end
end

-- En selle, la vitesse est celle de la monture (le sprint ne s'y ajoute pas). nil : à pied.
function MovementController.ride(speed: number?)
	ride = speed
end

local function living(): Humanoid?
	local character = Players.LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return if humanoid and humanoid.Health > 0 then humanoid else nil
end

function MovementController.start()
	UserInputService.InputBegan:Connect(function(input: InputObject)
		if
			input.KeyCode == Enum.KeyCode.LeftControl
			or input.KeyCode == Enum.KeyCode.RightControl
		then
			ctrlHeld = true
		end
	end)
	UserInputService.InputEnded:Connect(function(input: InputObject)
		if
			input.KeyCode == Enum.KeyCode.LeftControl
			or input.KeyCode == Enum.KeyCode.RightControl
		then
			ctrlHeld = false
		end
	end)
	RunService.Heartbeat:Connect(function()
		local humanoid = living()
		if not humanoid then
			return
		end
		local sprinting = ctrlHeld
			and humanoid.MoveDirection.Magnitude > 0.1
			-- La scène d'ouverture tient l'écran mais demande de courir.
			and (PageManager.current() == nil or PageManager.current() == "ouverture")
		local speed = ride or (if sprinting then SPRINT_SPEED else WALK_SPEED)
		local now = os.clock()
		for tag, limit in limits do
			if now < limit.untilAt then
				speed = math.min(speed, limit.speed)
			else
				limits[tag] = nil
			end
		end
		-- Règle de la région (chaleur, froid, vent) : facteur posé par HazardService, absent = 1.
		local hazard: any = Players.LocalPlayer:GetAttribute("HazardMoveSpeed")
		if type(hazard) == "number" and hazard == hazard then
			speed *= math.clamp(hazard, 0.3, 1.5)
		end
		humanoid.WalkSpeed = speed
	end)
end

return MovementController
