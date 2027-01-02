--!strict
-- Cache, chez ce joueur seulement, les personnages que le serveur dit absents (drapeau `presenceRecit`).
-- « forge » : le forgeron est caché, l'invite reste et s'appelle « La forge ». Le serveur refuse de toute façon
-- la conversation avec un absent : ceci n'est que l'affichage.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ServerConfig = require(Shared.data.ServerConfig)
local Strings = require(Shared.data.Strings)
local RemoteClient = require(script.Parent.RemoteClient)

local PresenceRecitController = {}

local states: { [string]: string } = {}
-- Ce qui a été changé sur chaque corps, pour le rendre tel quel.
local changed: { [Model]: { { any } } } = {}
local watching: { [Model]: RBXScriptConnection } = {}

local function set(log: { { any } }, item: any, property: string, value: any)
	table.insert(log, { item, property, item[property] })
	item[property] = value
end

local function hide(log: { { any } }, item: Instance, forge: boolean)
	if item:IsA("BasePart") then
		set(log, item, "LocalTransparencyModifier", 1)
		set(log, item, "CanCollide", false)
	elseif item:IsA("Decal") then
		set(log, item, "Transparency", 1)
	elseif item:IsA("BillboardGui") or item:IsA("ParticleEmitter") or item:IsA("Light") then
		set(log, item, "Enabled", false)
	elseif item:IsA("Sound") then
		set(log, item, "Volume", 0)
	elseif item:IsA("ProximityPrompt") then
		if forge then
			set(log, item, "ObjectText", Strings.get("presence_forge"))
		else
			set(log, item, "Enabled", false)
		end
	end
end

local function restore(model: Model)
	local connection = watching[model]
	if connection then
		connection:Disconnect()
		watching[model] = nil
	end
	local log = changed[model] or {}
	for index = #log, 1, -1 do
		local item, property, value = table.unpack(log[index])
		item[property] = value
	end
	changed[model] = nil
end

local function apply(model: Instance)
	if not model:IsA("Model") then
		return
	end
	restore(model)
	local state = states[model.Name]
	if state ~= "cache" and state ~= "forge" then
		return
	end
	local log: { { any } } = {}
	changed[model] = log
	local forge = state == "forge"
	for _, item in model:GetDescendants() do
		hide(log, item, forge)
	end
	watching[model] = model.DescendantAdded:Connect(function(item: Instance)
		hide(log, item, forge)
	end)
end

local function onState(payload: any)
	if type(payload) ~= "table" then
		return
	end
	local folder = Workspace:FindFirstChild("Npcs")
	for id, state in payload do
		if type(id) == "string" and type(state) == "string" and states[id] ~= state then
			states[id] = state
			local model = if folder ~= nil then folder:FindFirstChild(id) else nil
			if model ~= nil then
				apply(model)
			end
		end
	end
end

function PresenceRecitController.start()
	if (ServerConfig.features :: any).presenceRecit ~= true then
		return
	end
	task.spawn(RemoteClient.listen, "PresenceState", onState)
	task.spawn(function()
		local folder = Workspace:WaitForChild("Npcs", math.huge) :: Instance
		folder.ChildAdded:Connect(apply)
		folder.ChildRemoved:Connect(function(model: Instance)
			if model:IsA("Model") then
				restore(model)
			end
		end)
		for _, model in folder:GetChildren() do
			apply(model)
		end
	end)
end

return PresenceRecitController
