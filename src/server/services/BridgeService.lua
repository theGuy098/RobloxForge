--!strict
-- Ponts qui se construisent à l'approche d'un joueur. Le serveur décide de l'état (attributs
-- répliqués) et porte la collision ; les pierres sont animées par chaque client.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BridgeData = require(Shared.data.BridgeData)
local ContinentData = require(Shared.data.ContinentData)
local BridgeGeometry = require(Shared.logic.BridgeGeometry)
local TerrainService = require(script.Parent.TerrainService)

local TAG = "OrreBridge"
local STEP = 0.1

type Slab = { s: number, solid: boolean, parts: { BasePart } }
type Bridge = {
	data: any,
	spec: BridgeGeometry.Spec,
	model: Model,
	slabs: { Slab },
	startA: number,
	startB: number,
}

local BridgeService = {}

local function surfaceY(x: number, z: number): number
	local height = TerrainService.sample(x, z)
	return height + ContinentData.groundOffset + 0.3
end

local function create(data: any, parent: Instance): Bridge
	local dx, dz = data.bx - data.ax, data.bz - data.az
	local spec: BridgeGeometry.Spec = {
		length = math.sqrt(dx * dx + dz * dz),
		width = data.width,
		startY = surfaceY(data.ax, data.az),
		endY = surfaceY(data.bx, data.bz),
		rise = data.rise,
	}
	local model = Instance.new("Model")
	model.Name = data.id
	-- Toujours répliqué : le client a besoin des attributs même de loin.
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	model:SetAttribute("Origin", Vector3.new(data.ax, 0, data.az))
	model:SetAttribute("Target", Vector3.new(data.bx, 0, data.bz))
	model:SetAttribute("StartY", spec.startY)
	model:SetAttribute("EndY", spec.endY)
	model:SetAttribute("Width", spec.width)
	model:SetAttribute("Rise", spec.rise)
	model:SetAttribute("StartA", 0)
	model:SetAttribute("StartB", 0)
	model:SetAttribute("FallTime", 0)

	local frame = CFrame.lookAt(Vector3.new(data.ax, 0, data.az), Vector3.new(data.bx, 0, data.bz))
	local slabs: { Slab } = {}
	for _, segment in BridgeGeometry.segments(spec) do
		local surface = frame
			* CFrame.new(0, segment.y, -segment.s)
			* CFrame.Angles(segment.pitch, 0, 0)
		local function slab(size: Vector3, offset: CFrame): Part
			local part = Instance.new("Part")
			part.Name = "Collision"
			part.Anchored = true
			part.Transparency = 1
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
			part.CastShadow = false
			part.Size = size
			part.CFrame = surface * offset
			part.Parent = model
			return part
		end
		local length = segment.length + 0.2
		local side = spec.width / 2 + 0.6
		table.insert(slabs, {
			s = segment.s,
			solid = false,
			parts = {
				slab(Vector3.new(spec.width, 2, length), CFrame.new(0, -1, 0)),
				slab(Vector3.new(1.3, 2.6, length), CFrame.new(-side, 1.2, 0)),
				slab(Vector3.new(1.3, 2.6, length), CFrame.new(side, 1.2, 0)),
			},
		})
	end
	model.Parent = parent
	CollectionService:AddTag(model, TAG)
	return { data = data, spec = spec, model = model, slabs = slabs, startA = 0, startB = 0 }
end

local function update(bridge: Bridge)
	local now = Workspace:GetServerTimeNow()
	local data, spec = bridge.data, bridge.spec
	local wantA, wantB, anyone = false, false, false
	for _, player in Players:GetPlayers() do
		local character = player.Character
		if character then
			local p = character:GetPivot().Position
			local s, l = BridgeGeometry.project(data.ax, data.az, data.bx, data.bz, p.X, p.Z)
			local a, b = BridgeGeometry.triggers(spec, s, l, BridgeData.triggerDistance)
			wantA, wantB = wantA or a, wantB or b
			anyone = anyone or BridgeGeometry.distance(spec, s, l) <= BridgeData.releaseDistance
		end
	end

	if wantA and bridge.startA == 0 then
		bridge.startA = now
		bridge.model:SetAttribute("StartA", now)
	end
	if wantB and bridge.startB == 0 then
		bridge.startB = now
		bridge.model:SetAttribute("StartB", now)
	end
	if (bridge.startA > 0 or bridge.startB > 0) and not anyone then
		bridge.startA, bridge.startB = 0, 0
		bridge.model:SetAttribute("FallTime", now)
		bridge.model:SetAttribute("StartA", 0)
		bridge.model:SetAttribute("StartB", 0)
	end

	for _, slab in bridge.slabs do
		local arrival = BridgeGeometry.arrival(spec, slab.s, "deck", bridge.startA, bridge.startB)
		local solid = arrival ~= nil and now >= arrival
		if slab.solid ~= solid then
			slab.solid = solid
			for _, part in slab.parts do
				part.CanCollide = solid
				-- Le sol doit répondre aux rayons (pas, atterrissage) quand il existe.
				part.CanQuery = solid
			end
		end
	end
end

function BridgeService.start()
	local root = Instance.new("Folder")
	root.Name = "Bridges"
	root.Parent = Workspace
	local bridges: { Bridge } = {}
	for _, data in BridgeData.bridges do
		table.insert(bridges, create(data, root))
	end
	task.spawn(function()
		while true do
			for _, bridge in bridges do
				update(bridge)
			end
			task.wait(STEP)
		end
	end)
end

return BridgeService
