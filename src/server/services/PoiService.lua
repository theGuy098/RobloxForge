--!strict
-- Lieux à explorer (grottes, bosquets enchantés, forteresses de monstres, ruines) : apparaissent autour des
-- joueurs d'après shared/logic/PoiPlan, avec leurs gardes d'élite, leur boss éventuel et leurs coffres.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Bestiary = require(Shared.data.Bestiary)
local ChestData = require(Shared.data.ChestData)
local ChestPlan = require(Shared.logic.ChestPlan)
local ContinentData = require(Shared.data.ContinentData)
local PoiBuilder = require(Shared.logic.PoiBuilder)
local PoiData = require(Shared.data.PoiData)
local PoiPlan = require(Shared.logic.PoiPlan)
local Seeded = require(Shared.logic.Seeded)
local Spawning = require(Shared.logic.Spawning)
local ChestService = require(script.Parent.ChestService)
local WorldService = require(script.Parent.WorldService)

local PoiService = {}

local STREAM_SECONDS = 2
local RETRY_SECONDS = 15
local MAX_RELIEF = 15 -- écart de hauteur toléré sous un lieu

local plan = PoiPlan.new(ChestPlan.new(ContinentData :: any, ChestData), PoiData)
local spawning = Spawning.new(Bestiary :: any, ContinentData :: any)

type Live = { model: Model, monsters: { any } }

local folder: Folder? = nil
local live: { [string]: Live } = {}
local retryAt: { [string]: number } = {}

-- Altitude du sol en un point ; nil tant que le terrain n'existe pas, false si c'est de l'eau.
local function groundAt(x: number, z: number, ray: RaycastParams): (number?, boolean)
	local hit = Workspace:Raycast(Vector3.new(x, 3000, z), Vector3.new(0, -3600, 0), ray)
	if hit == nil then
		return nil, false
	end
	return hit.Position.Y, hit.Material == Enum.Material.Water
end

-- Hauteur de pose, ou nil (réessayer) ou false (lieu impossible ici : eau, pente).
local function site(poi: PoiPlan.Poi, ray: RaycastParams): (number?, boolean)
	local spec = PoiData.kinds[poi.kind]
	local r = spec.radius * 0.7
	local top, bottom = -math.huge, math.huge
	for _, offset in { { 0, 0 }, { r, 0 }, { -r, 0 }, { 0, r }, { 0, -r } } do
		local y, water = groundAt(poi.x + offset[1], poi.z + offset[2], ray)
		if y == nil then
			return nil, true
		end
		if water then
			return nil, false
		end
		top, bottom = math.max(top, y), math.min(bottom, y)
	end
	if top - bottom > MAX_RELIEF then
		return nil, false
	end
	return top - 0.4, true
end

local function populate(
	poi: PoiPlan.Poi,
	built: PoiBuilder.Built,
	origin: CFrame,
	parent: Instance
): { any }
	local spec = PoiData.kinds[poi.kind]
	local zone = spawning.zoneAt(poi.x, poi.z)
	local made: { any } = {}
	if zone == nil then
		return made
	end
	local rng = Seeded.new(`gardes:{poi.id}`)
	for i, spot in built.guardSpots do
		if i > spec.guards then
			break
		end
		local spawn = spawning.roll(zone.id, poi.seed + i)
		if spawn then
			local world = origin:PointToWorldSpace(spot)
			local name = `{spec.eliteName} {spawn.species.name}`
			table.insert(
				made,
				WorldService.spawnSpecial(
					spawn,
					spawn.level + spec.levelBonus,
					world,
					rng() * math.pi * 2,
					parent,
					name
				)
			)
		end
	end
	if spec.boss and built.bossSpot then
		local bosses = spawning.bosses(zone.id)
		if #bosses > 0 then
			local spawn = bosses[1 + poi.seed % #bosses]
			table.insert(
				made,
				WorldService.spawnSpecial(
					spawn,
					spawn.level,
					origin:PointToWorldSpace(built.bossSpot),
					poi.yaw,
					parent,
					nil
				)
			)
		end
	end
	return made
end

local function spawnPoi(poi: PoiPlan.Poi, ground: number)
	local origin = CFrame.new(poi.x, ground, poi.z) * CFrame.Angles(0, poi.yaw, 0)
	local built = PoiBuilder.build(poi.kind, poi.seed, PoiData.palettes)
	local model = built.model
	model:PivotTo(origin)
	model:SetAttribute("PoiId", poi.id)
	model:SetAttribute("PoiKind", poi.kind)
	model.Parent = folder
	-- Coffres : ceux de la fiche du type, plus parfois un coffre bonus mieux garni.
	local spec = PoiData.kinds[poi.kind]
	local rarities: { string } = table.clone(spec.chests)
	local rng = Seeded.new(`coffres:{poi.id}`)
	if rng() < spec.bonusChest.chance then
		table.insert(rarities, spec.bonusChest.rarity)
	end
	for i, rarity in rarities do
		local spot = built.chestSpots[i] or (built.chestSpots[1] + Vector3.new(4 * (i - 1), 0, 2))
		local world = origin:PointToWorldSpace(spot)
		-- Face à l'entrée : le coffre regarde vers l'avant du lieu.
		ChestService.place(`{poi.id}#{i}`, rarity, world, poi.yaw + math.pi, model)
	end
	live[poi.id] = { model = model, monsters = populate(poi, built, origin, model) }
end

local function despawn(id: string)
	local entry = live[id]
	live[id] = nil
	for _, monster in entry.monsters do
		WorldService.removeMonster(monster)
	end
	entry.model:Destroy()
end

local function stream()
	local positions: { Vector3 } = {}
	for _, player in Players:GetPlayers() do
		local character = player.Character
		if character then
			table.insert(positions, character:GetPivot().Position)
		end
	end
	if #positions == 0 then
		return
	end
	local ray = RaycastParams.new()
	ray.FilterType = Enum.RaycastFilterType.Include
	ray.FilterDescendantsInstances = { Workspace.Terrain }
	local now = os.clock()
	local size = plan.cellSize
	local load = PoiData.loadRadius
	for _, p in positions do
		for cx = math.floor((p.X - load) / size), math.floor((p.X + load) / size) do
			for cz = math.floor((p.Z - load) / size), math.floor((p.Z + load) / size) do
				for _, poi in plan.cell(cx, cz) do
					if live[poi.id] or (retryAt[poi.id] or 0) > now then
						continue
					end
					if (poi.x - p.X) ^ 2 + (poi.z - p.Z) ^ 2 > load ^ 2 then
						continue
					end
					local ground, retry = site(poi, ray)
					if ground then
						spawnPoi(poi, ground)
					else
						retryAt[poi.id] = now + (if retry then RETRY_SECONDS else 1e9)
					end
				end
			end
		end
	end
	local unload = PoiData.unloadRadius
	for id, entry in live do
		local base = entry.model:GetPivot().Position
		local near = false
		for _, p in positions do
			if (base.X - p.X) ^ 2 + (base.Z - p.Z) ^ 2 < unload ^ 2 then
				near = true
				break
			end
		end
		if not near then
			despawn(id)
		end
	end
end

function PoiService.start()
	local made = Instance.new("Folder")
	made.Name = "PointsOfInterest"
	made.Parent = Workspace
	folder = made
	task.spawn(function()
		while true do
			local ok, err = pcall(stream :: any)
			if not ok then
				warn("[PoiService] " .. tostring(err))
			end
			task.wait(STREAM_SECONDS)
		end
	end)
end

return PoiService
