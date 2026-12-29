--!strict
-- Faune d'ambiance du Val d'Aube, jouée seulement chez le joueur : lapins, cerfs, renards, moutons, perdrix, hérons
-- et bancs de poissons dans la rivière. Aucun effet sur le jeu, rien n'est envoyé au serveur : les animaux naissent
-- de la graine de la région (FauneAmbiance), broutent, lèvent la tête, fuient ou s'envolent selon la distance, le
-- bruit du joueur et l'heure. Coût : au plus `maxAlive` animaux, `maxAnimated` en mouvement, un calcul à 4 Hz.
-- Les modèles viennent de ReplicatedStorage.MonsterVisuals (rigs déjà refaits) ; sans modèle, un volume simple.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Carte = require(Shared.data.carte)
local CarteRelief = require(Shared.logic.CarteRelief)
local Faune = require(Shared.logic.Faune)
local FauneAmbiance = require(Shared.logic.FauneAmbiance)
local FauneRegionData = require(Shared.data.FauneRegionData)
local GameClock = require(Shared.logic.GameClock)
local GatherRegions = require(Shared.data.GatherRegions)
local Region = require(Shared.logic.Region)

local FauneAmbianceController = {}

local REGION_ID = "val_d_aube"
local WORLD_SEED = "orrevane"
local DECIDE_PERIOD = 0.25 -- secondes entre deux évaluations des animaux
local POPULATE_PERIOD = 1.5 -- secondes entre deux peuplements
local SCARED_SECONDS = 150 -- un groupe parti ne revient pas avant ce délai
local SPREAD = 3.5 -- studs : étalement d'un groupe
local FLIGHT_RISE = 12 -- studs par seconde : montée d'un envol
local FISH_SPEED = 2.5

type Group = {
	key: string,
	spawn: FauneAmbiance.Spawn,
	models: { Model | BasePart },
	offsets: { Vector3 },
	x: number,
	y: number,
	z: number,
	yaw: number,
	mode: FauneAmbiance.Mode,
	stopAt: number,
	lift: number,
	fx: number,
	fz: number,
}

local localPlayer = Players.LocalPlayer
local cfg = FauneRegionData.config
local region = FauneRegionData.get(REGION_ID) :: FauneRegionData.Region
local groups: { [string]: Group } = {}
local scared: { [string]: number } = {}
local animated: { [string]: boolean } = {}
local connection: RBXScriptConnection? = nil
local folder: Folder? = nil
local reader: any = nil
local context: FauneAmbiance.Context? = nil
local sinceDecide, sincePopulate = 0, 0

local COLORS: { [string]: Color3 } = {
	cerf = Color3.fromRGB(150, 96, 58),
	lapin = Color3.fromRGB(176, 160, 140),
	renard = Color3.fromRGB(190, 96, 44),
	mouton = Color3.fromRGB(226, 220, 205),
	heron = Color3.fromRGB(160, 170, 180),
	perdrix = Color3.fromRGB(150, 120, 86),
	poisson = Color3.fromRGB(70, 90, 100),
}

local function playerState(): (Vector3?, number, boolean)
	local character = localPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root == nil or not root:IsA("BasePart") then
		return nil, 0, false
	end
	local velocity = root.AssemblyLinearVelocity
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local airborne = humanoid ~= nil and humanoid.FloorMaterial == Enum.Material.Air
	return root.Position, Vector3.new(velocity.X, 0, velocity.Z).Magnitude, airborne
end

local function hour(): number
	return GameClock.hour(true, Workspace:GetServerTimeNow(), Lighting.ClockTime)
end

local function quiet(model: Instance)
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			item.Anchored = true -- un rig articulé ne doit pas tomber : PivotTo le déplace en bloc
			item.CanCollide = false
			item.CanQuery = false
			item.CanTouch = false
			item.CastShadow = false
		end
	end
end

-- Un individu : le modèle refait s'il existe, sinon un volume simple de la bonne taille.
local function makeBody(species: any): Model | BasePart
	local templates = ReplicatedStorage:FindFirstChild("MonsterVisuals")
	local template = templates and templates:FindFirstChild(species.id)
	if template ~= nil and template:IsA("Model") then
		local clone = template:Clone()
		quiet(clone)
		return clone
	end
	local part = Instance.new("Part")
	local size = species.size
	if species.kind == "poisson" then
		part.Size = Vector3.new(0.5, 0.4, 1.6)
		part.Transparency = 0.3
	elseif species.kind == "sol" then
		part.Size = Vector3.new(size * 0.4, size * 0.45, size * 0.8)
	else
		part.Size = Vector3.new(size * 0.4, size * 0.5, size * 0.5)
		part.Shape = Enum.PartType.Ball
	end
	part.Anchored = true
	part.Color = COLORS[species.animal] or Color3.fromRGB(130, 110, 90)
	part.Material = Enum.Material.SmoothPlastic
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	return part
end

local function place(group: Group)
	for i, body in group.models do
		local o = group.offsets[i]
		local position = Vector3.new(group.x + o.X, group.y + group.lift, group.z + o.Z)
		local pose = CFrame.new(position) * CFrame.Angles(0, group.yaw, 0)
		if body:IsA("Model") then
			body:PivotTo(pose)
		else
			body.CFrame = pose * CFrame.new(0, body.Size.Y / 2, 0)
		end
	end
end

local function destroy(group: Group)
	for _, body in group.models do
		body:Destroy()
	end
	groups[group.key] = nil
	animated[group.key] = nil
end

local function spawnGroup(spawn: FauneAmbiance.Spawn)
	local key = spawn.id
	if groups[key] ~= nil or (scared[key] or 0) > os.clock() or folder == nil then
		return
	end
	local group: Group = {
		key = key,
		spawn = spawn,
		models = {},
		offsets = {},
		x = spawn.x,
		y = spawn.y,
		z = spawn.z,
		yaw = spawn.yaw,
		mode = "brouter",
		stopAt = 0,
		lift = 0,
		fx = 0,
		fz = 0,
	}
	local rng = Random.new(#key * 977 + math.floor(spawn.x))
	for i = 1, spawn.count do
		local body = makeBody(spawn.species)
		local instance: Instance = body
		instance.Parent = folder
		group.models[i] = body
		group.offsets[i] =
			Vector3.new(rng:NextNumber(-SPREAD, SPREAD), 0, rng:NextNumber(-SPREAD, SPREAD))
	end
	groups[key] = group
	place(group)
end

local function aliveCount(): number
	local n = 0
	for _, group in groups do
		n += #group.models
	end
	return n
end

local function populate(px: number, pz: number)
	local ctx = context
	if ctx == nil then
		return
	end
	local now = hour()
	local wanted: { FauneAmbiance.Spawn } = {}
	for _, c in FauneAmbiance.cellsAround(cfg, px, pz) do
		for _, spawn in FauneAmbiance.cell(ctx, c[1], c[2], now) do
			table.insert(wanted, spawn)
		end
	end
	local fish = 0
	for _, group in groups do
		if group.spawn.species.kind == "poisson" then
			fish += 1
		end
	end
	for _, c in FauneAmbiance.cellsAround(cfg, px, pz) do
		for _, school in FauneAmbiance.fish(ctx, c[1], c[2]) do
			if fish < cfg.maxFish then
				table.insert(wanted, school)
				fish += 1
			end
		end
	end
	table.sort(wanted, function(a, b)
		return (a.x - px) ^ 2 + (a.z - pz) ^ 2 < (b.x - px) ^ 2 + (b.z - pz) ^ 2
	end)
	for _, spawn in wanted do
		if aliveCount() + spawn.count > cfg.maxAlive + cfg.maxFish * 4 then
			break
		end
		if (spawn.x - px) ^ 2 + (spawn.z - pz) ^ 2 <= cfg.radius ^ 2 then
			spawnGroup(spawn)
		end
	end
	for key, group in groups do
		if (group.x - px) ^ 2 + (group.z - pz) ^ 2 > cfg.despawn ^ 2 then
			destroy(group)
			scared[key] = nil
		end
	end
end

local function groundAt(x: number, z: number): (number?, boolean)
	local h, level = reader.sample(x, z)
	return h, level ~= nil
end

-- Pas de fuite : à l'opposé du joueur ; essaie d'autres directions quand l'eau ou le vide barre la route.
local function flee(group: Group, px: number, pz: number, dt: number)
	local species = group.spawn.species
	for attempt = 0, Faune.fleeAttempts do
		local dx, dz = Faune.fleeDirection(group.x, group.z, { { x = px, z = pz } }, attempt)
		local step = species.speed * dt
		local nx, nz = group.x + dx * step, group.z + dz * step
		local h, wet = groundAt(nx, nz)
		if species.kind == "poisson" or (h ~= nil and not wet) then
			group.x, group.z = nx, nz
			group.y = if species.kind == "poisson" then group.y else h :: number
			group.yaw = math.atan2(-dx, -dz)
			return
		end
	end
end

local function decide(px: number, pz: number, speed: number, airborne: boolean)
	local noise = FauneAmbiance.noiseRadius(cfg, speed, airborne, false)
	local now, clock = hour(), os.clock()
	local list: { { key: string, x: number, z: number, mode: FauneAmbiance.Mode } } = {}
	for key, group in groups do
		local species = group.spawn.species
		local distance = math.sqrt((group.x - px) ^ 2 + (group.z - pz) ^ 2)
		local mode: FauneAmbiance.Mode = group.mode
		-- Une fuite ou un envol va à son terme avant de retrouver le calme.
		if not ((mode == "fuite" or mode == "envol") and clock < group.stopAt) then
			mode = FauneAmbiance.mode(cfg, species, distance, noise, now)
			if mode == "fuite" or mode == "envol" then
				group.stopAt = clock + cfg.flightSeconds
			end
		end
		if mode == "alerte" then
			group.yaw = math.atan2(px - group.x, pz - group.z) + math.pi
		end
		group.mode = mode
		table.insert(list, { key = key, x = group.x, z = group.z, mode = mode })
		-- Un oiseau parti ne revient pas tout de suite.
		if mode == "envol" and clock >= group.stopAt - 0.05 then
			scared[key] = clock + SCARED_SECONDS
			destroy(group)
		end
	end
	animated = FauneAmbiance.animated(list, px, pz, cfg)
end

local function move(dt: number, px: number, pz: number)
	local t = os.clock()
	for key in animated do
		local group = groups[key]
		if group == nil then
			continue
		end
		local kind = group.spawn.species.kind
		if group.mode == "envol" then
			group.lift += FLIGHT_RISE * dt
			flee(group, px, pz, dt)
		elseif group.mode == "fuite" then
			flee(group, px, pz, dt)
		elseif kind == "poisson" then
			group.x += math.sin(group.yaw) * -FISH_SPEED * dt
			group.z += math.cos(group.yaw) * -FISH_SPEED * dt
			local _, wet = groundAt(group.x, group.z)
			if not wet then
				group.yaw += math.pi
			end
		elseif group.mode == "brouter" then
			-- Le museau descend et remonte : le seul mouvement d'un animal qui broute.
			group.lift = math.sin(t * 1.3 + #key) * 0.06
		end
		place(group)
	end
end

function FauneAmbianceController.start()
	if connection ~= nil then
		return
	end
	reader = CarteRelief.new(Carte :: any)
	context = {
		reader = reader,
		region = region,
		regionAt = Region.regionAt,
		keepOut = (GatherRegions.get(REGION_ID) :: GatherRegions.Region).keepOut,
		config = cfg,
		seed = WORLD_SEED,
	}
	local made = Instance.new("Folder")
	made.Name = "FauneAmbiance"
	made.Parent = Workspace
	folder = made
	local position, speed, airborne = nil :: Vector3?, 0, false
	connection = RunService.Heartbeat:Connect(function(dt: number)
		sinceDecide += dt
		sincePopulate += dt
		if sinceDecide >= DECIDE_PERIOD or position == nil then
			position, speed, airborne = playerState()
			if position ~= nil and Region.regionAt(position.X, position.Z) == REGION_ID then
				if sincePopulate >= POPULATE_PERIOD then
					sincePopulate = 0
					populate(position.X, position.Z)
				end
				decide(position.X, position.Z, speed, airborne)
			end
			sinceDecide = 0
		end
		if position ~= nil and next(animated) ~= nil then
			move(dt, position.X, position.Z)
		end
	end)
end

function FauneAmbianceController.stop()
	if connection ~= nil then
		connection:Disconnect()
		connection = nil
	end
	for _, group in groups do
		destroy(group)
	end
	if folder ~= nil then
		folder:Destroy()
		folder = nil
	end
end

return FauneAmbianceController
