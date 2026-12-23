--!strict
-- Échange les îlots de ville entre version proche et version lointaine, selon la distance à la caméra.
-- Les îlots (étiquette VilleIlot) viennent de tools/monde_gen/30_villes.luau : modèles Proche, Vitres et Loin.
-- Rien n'est détruit ni reparenté : l'éclairage de nuit garde ses vitres, les collisions restent en place.
-- Compatible avec le streaming : une pièce qui revient est réglée au passage suivant.
-- Budget mesuré hors ligne : docs/urbanisme.md.

local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local QualityController = require(script.Parent.QualitySafe)

local TAG = "VilleIlot"
local NEAR = 180 -- studs : distance des îlots complets en qualité haute
local NEAR_MIN = 110 -- studs : jamais moins, même en qualité très basse
local MARGIN = 20 -- studs d'hystérésis, contre le clignotement à la limite
local REACH = 55 -- studs : demi-côté maximal d'un îlot (VillePlan.ILOT_MAX / 2)
local PERIOD = 0.25 -- secondes entre deux passages
local SWAPS_PER_STEP = 4 -- îlots échangés au plus par passage, pour étaler le coût

type State = { near: boolean, count: number }

local VilleLodController = {}

local states: { [Instance]: State } = {}
local connections: { RBXScriptConnection } = {}

-- Les vitres et les murs gardent leur propre transparence : LocalTransparencyModifier s'y ajoute.
local function apply(block: Instance, near: boolean): number
	local count = 0
	for _, name in { "Proche", "Vitres", "Loin" } do
		local group = block:FindFirstChild(name)
		if group == nil then
			continue
		end
		for _, part in group:GetChildren() do
			if part:IsA("BasePart") then
				count += 1
				if name == "Loin" then
					part.Transparency = if near then 1 else 0
				else
					part.LocalTransparencyModifier = if near then 0 else 1
				end
			end
		end
	end
	return count
end

local function pieces(block: Instance): number
	local count = 0
	for _, name in { "Proche", "Vitres", "Loin" } do
		local group = block:FindFirstChild(name)
		count += if group ~= nil then #group:GetChildren() else 0
	end
	return count
end

local function nearDistance(): number
	local scale = 1
	local controller = QualityController :: any
	-- QualitySafe rend des valeurs neutres, sans `preset`, si le contrôleur de qualité a échoué.
	if type(controller.preset) == "function" then
		scale = controller.preset().viewDistanceScale or 1
	end
	return math.max(NEAR * scale, NEAR_MIN)
end

local function step()
	local camera = Workspace.CurrentCamera
	if camera == nil then
		return
	end
	local eye = camera.CFrame.Position
	local limit = nearDistance() + REACH
	local swaps = 0
	for _, block in CollectionService:GetTagged(TAG) do
		-- Sans version lointaine (îlot confié à SLIM), il n'y a rien à échanger.
		if block:FindFirstChild("Loin") == nil then
			continue
		end
		local x, z = block:GetAttribute("CentreX"), block:GetAttribute("CentreZ")
		if type(x) ~= "number" or type(z) ~= "number" then
			continue
		end
		local distance = math.sqrt((x - eye.X) ^ 2 + (z - eye.Z) ^ 2)
		local state = states[block]
		local near = if state ~= nil and state.near
			then distance < limit + MARGIN
			else distance < limit
		if state == nil or state.near ~= near or state.count ~= pieces(block) then
			states[block] = { near = near, count = apply(block, near) }
			swaps += 1
			if swaps >= SWAPS_PER_STEP then
				return
			end
		end
	end
end

function VilleLodController.start()
	if #connections > 0 then
		return
	end
	local elapsed = 0
	table.insert(
		connections,
		RunService.Heartbeat:Connect(function(dt: number)
			elapsed += dt
			if elapsed >= PERIOD then
				elapsed = 0
				step()
			end
		end)
	)
	table.insert(
		connections,
		CollectionService:GetInstanceRemovedSignal(TAG):Connect(function(block: Instance)
			states[block] = nil
		end)
	)
end

-- Arrête l'échange et remet partout la version proche.
function VilleLodController.stop()
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
	for block in states do
		apply(block, true)
	end
	table.clear(states)
end

return VilleLodController
