--!strict
-- Animation de repos des PNJ proches : respiration, regard qui balaie, bras qui bougent à peine.
-- Purement visuel et local ; seuls les plus proches de la caméra sont animés.
--
-- NON DÉMARRÉ (volontairement, init.client.lua ne le charge pas) : NpcMarcheController pilote les mêmes articulations
-- (Waist, Neck, épaules) avec plus de finesse : respiration, poids sur une jambe, balancement des bras, tête qui suit
-- le joueur (Gestures), gestes de métier et marche. Démarrer les deux ferait écrire deux contrôleurs sur les mêmes
-- Transform, chacun écrasant l'autre à chaque image. Ce fichier ne sert plus qu'à documenter la première version.

local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local QualityController = require(script.Parent.QualitySafe)

local RANGE = 45
local MAX_ANIMATED = 16
local REFRESH = 0.5

local JOINTS = { "Waist", "Neck", "LeftShoulder", "RightShoulder" }

type Animated = { joints: { [string]: any }, phase: number }

local NpcIdleController = {}

local animated: { [Model]: Animated } = {}

local function jointsOf(model: Model): { [string]: any }
	local joints: { [string]: any } = {}
	for _, item in model:GetDescendants() do
		if
			table.find(JOINTS, item.Name) ~= nil
			and (item:IsA("Motor6D") or item.ClassName == "AnimationConstraint")
		then
			joints[item.Name] = item
		end
	end
	return joints
end

local function phaseOf(name: string): number
	local sum = 0
	for i = 1, #name do
		sum = (sum * 31 + string.byte(name, i)) % 1000
	end
	return sum / 1000 * math.pi * 2
end

local function rest(entry: Animated)
	for _, joint in entry.joints do
		joint.Transform = CFrame.identity
	end
end

local function refresh()
	local folder = Workspace:FindFirstChild("Npcs")
	local camera = Workspace.CurrentCamera
	if folder == nil or camera == nil then
		table.clear(animated)
		return
	end
	local near: { { model: Model, distance: number } } = {}
	for _, model in folder:GetChildren() do
		if model:IsA("Model") then
			local distance = (model:GetPivot().Position - camera.CFrame.Position).Magnitude
			if distance <= RANGE then
				table.insert(near, { model = model, distance = distance })
			end
		end
	end
	table.sort(near, function(a, b)
		return a.distance < b.distance
	end)
	local keep: { [Model]: boolean } = {}
	for i = 1, math.min(MAX_ANIMATED, QualityController.maxNpcAnimated(), #near) do
		local model = near[i].model
		keep[model] = true
		if animated[model] == nil then
			animated[model] = { joints = jointsOf(model), phase = phaseOf(model.Name) }
		end
	end
	for model, entry in animated do
		if not keep[model] then
			rest(entry)
			animated[model] = nil
		end
	end
end

local function pose(entry: Animated, now: number)
	local t = now + entry.phase * 3
	local breath = math.sin(t * 1.7)
	local joints = entry.joints
	if joints.Waist then
		joints.Waist.Transform =
			CFrame.Angles(breath * 0.018, math.sin(t * 0.31) * 0.05, math.sin(t * 0.53) * 0.012)
	end
	if joints.Neck then
		-- La puissance impaire laisse la tête immobile un moment avant de tourner.
		joints.Neck.Transform =
			CFrame.Angles(math.sin(t * 0.8) * 0.04, math.sin(t * 0.43) ^ 3 * 0.45, 0)
	end
	if joints.LeftShoulder then
		joints.LeftShoulder.Transform =
			CFrame.Angles(math.sin(t * 0.9) * 0.03, 0, -0.025 - breath * 0.015)
	end
	if joints.RightShoulder then
		-- Le bras droit tient les hampes : il bouge moins.
		joints.RightShoulder.Transform = CFrame.Angles(0, 0, 0.015 + breath * 0.008)
	end
end

function NpcIdleController.start()
	local elapsed = REFRESH
	RunService.PreSimulation:Connect(function(delta: number)
		elapsed += delta
		if elapsed >= REFRESH then
			elapsed = 0
			refresh()
		end
		local now = os.clock()
		for _, entry in animated do
			pose(entry, now)
		end
	end)
end

return NpcIdleController
