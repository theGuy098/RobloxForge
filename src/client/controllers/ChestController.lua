--!strict
-- Coffres côté client : ceux que CE joueur a déjà ouverts sont affichés ouverts et sans invite
-- (les autres joueurs les voient toujours fermés) ; à l'ouverture, le couvercle s'ouvre en douceur.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ChestBuilder = require(Shared.logic.ChestBuilder)
local RemoteClient = require(script.Parent.RemoteClient)

local ChestController = {}

local OPEN_ANGLE = 105
local opened: { [string]: number } = {}
local tweened: { [Model]: boolean } = {}

local function isOpen(id: string): boolean
	return (opened[id] or 0) > os.time()
end

local function apply(model: Model, animate: boolean)
	local id = model:GetAttribute("ChestId")
	local base = model.PrimaryPart
	if type(id) ~= "string" or base == nil then
		return
	end
	local open = isOpen(id)
	local prompt = base:FindFirstChildOfClass("ProximityPrompt")
	if prompt then
		prompt.Enabled = not open
	end
	if open == (tweened[model] == true) then
		return
	end
	tweened[model] = open
	local target = if open then OPEN_ANGLE else 0
	if animate then
		local value = Instance.new("NumberValue")
		value.Value = if open then 0 else OPEN_ANGLE
		local connection = value:GetPropertyChangedSignal("Value"):Connect(function()
			if model.Parent then
				ChestBuilder.setLid(model, value.Value)
			end
		end)
		local tween = TweenService:Create(
			value,
			TweenInfo.new(0.7, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
			{ Value = target }
		)
		tween.Completed:Once(function()
			connection:Disconnect()
			value:Destroy()
		end)
		tween:Play()
	else
		ChestBuilder.setLid(model, target)
	end
end

local function refreshAll()
	for _, model in CollectionService:GetTagged("Chest") do
		if model:IsA("Model") then
			apply(model, false)
		end
	end
end

function ChestController.start()
	RemoteClient.listen("ChestState", function(payload: any)
		opened = payload.opened or {}
		refreshAll()
	end)
	RemoteClient.listen("ChestOpened", function(payload: any)
		opened[payload.id] = payload.readyAt
		for _, model in CollectionService:GetTagged("Chest") do
			if model:IsA("Model") and model:GetAttribute("ChestId") == payload.id then
				apply(model, true)
			end
		end
	end)
	-- Un coffre qui apparaît (le joueur s'approche) reprend son état personnel.
	local function onAdded(instance: Instance)
		if instance:IsA("Model") then
			task.defer(function()
				if instance.PrimaryPart == nil then
					instance:GetPropertyChangedSignal("PrimaryPart"):Wait()
				end
				apply(instance, false)
			end)
		end
	end
	CollectionService:GetInstanceAddedSignal("Chest"):Connect(onAdded)
	for _, model in CollectionService:GetTagged("Chest") do
		onAdded(model)
	end
	-- Les coffres rouverts quand le délai personnel expire.
	local last = 0
	RunService.Heartbeat:Connect(function()
		local now = os.clock()
		if now - last > 5 then
			last = now
			refreshAll()
		end
	end)
end

return ChestController
