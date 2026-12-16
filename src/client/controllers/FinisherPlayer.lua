--!strict
-- Joue les finitions : copie visuelle de la cible, mise en scène (FinisherEffects), puis nettoyage.
-- Tout est local au client ; la caméra et les contrôles ne sont jamais touchés.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local FinisherData = require(Shared.data.FinisherData)
local Finisher = require(Shared.logic.Finisher)
local VfxRules = require(Shared.logic.VfxRules)
local FinisherEffects = require(script.Parent.FinisherEffects)
local RemoteClient = require(script.Parent.RemoteClient)

local rules = Finisher.new(FinisherData)

local MAX_ACTIVE = 4
local PREVIEW_DISTANCE = 12

local FinisherPlayer = {}

local active = 0

local function inert(part: BasePart)
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
end

-- Mannequin de secours et d'aperçu : six blocs, pieds posés sur `ground`.
local function mannequin(ground: CFrame): Model
	local model = Instance.new("Model")
	model.Name = "Mannequin"
	local cloth = Color3.fromRGB(70, 76, 96)
	local skin = Color3.fromRGB(180, 180, 186)
	local function block(size: Vector3, offset: Vector3, color: Color3)
		local part = Instance.new("Part")
		part.Size = size
		part.CFrame = ground * CFrame.new(offset)
		part.Color = color
		part.Material = Enum.Material.SmoothPlastic
		inert(part)
		part.Parent = model
	end
	block(Vector3.new(2, 2, 1), Vector3.new(0, 3, 0), cloth)
	block(Vector3.new(1.2, 1.2, 1.2), Vector3.new(0, 4.6, 0), skin)
	for _, side in { -1, 1 } do
		block(Vector3.new(1, 2, 1), Vector3.new(side * 1.5, 3, 0), skin)
		block(Vector3.new(0.95, 2, 1), Vector3.new(side * 0.5, 1, 0), cloth)
	end
	return model
end

-- Copie locale de la cible, débarrassée de tout ce qui bougerait ou s'afficherait tout seul.
local function prepare(source: Instance, folder: Folder): { BasePart }
	local copy = source:Clone()
	local parts: { BasePart } = {}
	local items = copy:GetDescendants()
	table.insert(items, copy)
	for _, item in items do
		if item:IsA("JointInstance") or item:IsA("Constraint") or item:IsA("WeldConstraint") then
			item:Destroy()
		elseif item:IsA("Humanoid") then
			item.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
			item.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
		elseif item:IsA("BasePart") then
			inert(item)
			if item.Transparency < 0.95 then
				table.insert(parts, item)
			end
		end
	end
	copy.Parent = folder
	return parts
end

local function hide(victim: Instance, hidden: boolean)
	for _, item in victim:GetDescendants() do
		if item:IsA("BasePart") then
			item.LocalTransparencyModifier = if hidden then 1 else 0
		end
	end
end

local function particleScale(): number
	local mobile = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	return VfxRules.quality(mobile).particleScale
end

local function run(id: string, source: Instance, victim: Instance?)
	local entry = rules.resolve(id)
	local effect = FinisherEffects.effects[entry.id]
	if effect == nil or active >= MAX_ACTIVE then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = "Finisher_" .. entry.id
	folder.Parent = Workspace

	local parts = prepare(source, folder)
	if #parts == 0 then
		folder:Destroy()
		return
	end
	active += 1

	local connection: RBXScriptConnection? = nil
	local done = false
	local victimHidden = false
	local function stop()
		if done then
			return
		end
		done = true
		active -= 1
		if connection then
			connection:Disconnect()
		end
		folder:Destroy()
		if victim and victim.Parent then
			hide(victim, false)
		end
		victimHidden = false
	end

	local ok, update = pcall(function()
		return effect(FinisherEffects.context(folder, parts, particleScale()))
	end)
	if not ok then
		warn(`[RobloxForge] finition {entry.id} : {update}`)
		stop()
		return
	end

	local started = os.clock()
	connection = RunService.RenderStepped:Connect(function()
		local t = os.clock() - started
		if t >= entry.duration then
			stop()
			return
		end
		if victim and victim.Parent and not victimHidden then
			hide(victim, true)
			victimHidden = true
		end
		local success, message = pcall(update :: (number) -> any, t)
		if not success then
			warn(`[RobloxForge] finition {entry.id} : {message}`)
			stop()
		end
	end)
end

-- Aperçu local sur un mannequin posé devant le joueur.
function FinisherPlayer.preview(id: string)
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if character == nil or root == nil or not root:IsA("BasePart") then
		return
	end
	local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
	look = if look.Magnitude > 0.01 then look.Unit else Vector3.new(0, 0, -1)
	local spot = root.Position + look * PREVIEW_DISTANCE
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }
	local hit = Workspace:Raycast(spot + Vector3.new(0, 8, 0), Vector3.new(0, -40, 0), params)
	local ground = if hit then hit.Position else spot - Vector3.new(0, 3, 0)
	local model = mannequin(CFrame.lookAt(ground, ground - look))
	run(id, model, nil)
	model:Destroy()
end

function FinisherPlayer.start()
	RemoteClient.listen("PlayFinisher", function(payload: any)
		if type(payload) ~= "table" or typeof(payload.position) ~= "Vector3" then
			return
		end
		local ghost = payload.ghost
		if typeof(ghost) == "Instance" then
			run(payload.id, ghost, payload.victim)
		else
			local model = mannequin(CFrame.new(payload.position - Vector3.new(0, 3, 0)))
			run(payload.id, model, payload.victim)
			model:Destroy()
		end
	end)
end

return FinisherPlayer
