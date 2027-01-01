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
local ServerConfig = require(Shared.data.ServerConfig)

-- Drapeau `gestesVie` : la main soulève le couvercle. Éteint, rien n'est chargé et rien ne change.
local Geste = if (ServerConfig.features :: any).gestesVie == true
	then require(script.Parent.GesteVieController)
	else nil

local ChestController = {}

local OPEN_ANGLE = 105
-- Attente maximale de la pièce principale d'un coffre qui vient d'apparaître (secondes) : sous StreamingEnabled
-- le modèle peut arriver avant sa pièce principale, et un coffre qui ressort de la portée ne doit pas bloquer.
local PRIMARY_WAIT_SECONDS = 10
local PRIMARY_POLL_SECONDS = 0.1
local started = false
local connections: { RBXScriptConnection } = {}
local opened: { [string]: number } = {}
-- Table faible : un coffre qui sort de la portée (streaming) est oublié avec son modèle.
local tweened: { [Model]: boolean } = setmetatable({}, { __mode = "k" }) :: any

-- Pièce principale du coffre, attendue au plus PRIMARY_WAIT_SECONDS ; nil si le modèle disparaît avant.
local function waitPrimary(model: Model): BasePart?
	local deadline = os.clock() + PRIMARY_WAIT_SECONDS
	while model.PrimaryPart == nil and model.Parent ~= nil and os.clock() < deadline do
		task.wait(PRIMARY_POLL_SECONDS)
	end
	return model.PrimaryPart
end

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
	if started then
		return
	end
	started = true
	local function keep(connection: RBXScriptConnection?)
		if connection ~= nil then
			table.insert(connections, connection)
		end
	end
	keep(RemoteClient.listen("ChestState", function(payload: any)
		opened = payload.opened or {}
		refreshAll()
	end))
	keep(RemoteClient.listen("ChestOpened", function(payload: any)
		opened[payload.id] = payload.readyAt
		for _, model in CollectionService:GetTagged("Chest") do
			if model:IsA("Model") and model:GetAttribute("ChestId") == payload.id then
				local function ouvrir()
					apply(model, true)
				end
				-- Le couvercle suit la main (au choc du geste) ; sans geste, il s'ouvre aussitôt.
				if Geste == nil or not Geste.jouer("ouvrir_coffre", { surChoc = ouvrir }) then
					ouvrir()
				end
			end
		end
	end))
	-- Un coffre qui apparaît (le joueur s'approche) reprend son état personnel.
	local function onAdded(instance: Instance)
		if instance:IsA("Model") then
			task.defer(function()
				if waitPrimary(instance) ~= nil then
					apply(instance, false)
				end
			end)
		end
	end
	table.insert(connections, CollectionService:GetInstanceAddedSignal("Chest"):Connect(onAdded))
	for _, model in CollectionService:GetTagged("Chest") do
		onAdded(model)
	end
	-- Les coffres rouverts quand le délai personnel expire.
	local last = 0
	table.insert(
		connections,
		RunService.Heartbeat:Connect(function()
			local now = os.clock()
			if now - last > 5 then
				last = now
				refreshAll()
			end
		end)
	)
end

-- Arrête le suivi des coffres et libère les connexions (définitif jusqu'au prochain start()).
function ChestController.stop()
	started = false
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
end

return ChestController
