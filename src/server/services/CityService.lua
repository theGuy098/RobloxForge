--!strict
-- Construit les villes quand un joueur approche et les retire quand tout le monde est loin.
-- Utilise les meshes de ServerStorage.Assets.Kit ; sans eux, des volumes provisoires.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ContinentData = require(Shared.data.ContinentData)
local BuildingKit = require(Shared.data.BuildingKit)
local ShopfrontData = require(Shared.data.ShopfrontData)
local Buildings = require(Shared.logic.Buildings)
local CityPlan = require(Shared.logic.CityPlan)
local CityDecor = require(script.Parent.CityDecor)

local LOAD_MARGIN = 900
local UNLOAD_MARGIN = 1700
local PER_FRAME = 4
-- Pièces gardées dans les volumes provisoires (tant que les meshes ne sont pas importés).
local PLACEHOLDER_SLOTS = { mur = true, pierre = true, toit = true }
-- Finitions brillantes : vitre et fer reçoivent un léger reflet, sans transparence (performance).
local FINISHES = ContinentData.style.finishes

-- L'import Roblox livre les meshes tournés d'un demi-tour par rapport aux données.
local MESH_TURN = CFrame.Angles(0, math.pi, 0)

local CityService = {}

local built: { [string]: Model } = {}

local function meshFor(module: string, slot: string): BasePart?
	local assets = ServerStorage:FindFirstChild("Assets")
	local kit = assets and assets:FindFirstChild("Kit")
	local folder = kit and kit:FindFirstChild(module)
	local mesh = folder and folder:FindFirstChild(slot)
	return if mesh and mesh:IsA("BasePart") then mesh else nil
end

-- Devanture devant un rez-de-chaussée marchand : le métier dépend de l'emplacement, il est donc
-- le même sur tous les serveurs. Rien tant que les meshes ne sont pas importés.
local function addShopfront(model: Model, width: number, cframe: CFrame)
	local assets = ServerStorage:FindFirstChild("Assets")
	local shops = assets and assets:FindFirstChild("Boutiques")
	if shops == nil then
		return
	end
	local position = cframe.Position
	local seed = math.abs(math.floor(position.X * 7 + position.Z * 13))
	local key = `{ShopfrontData.kinds[seed % #ShopfrontData.kinds + 1]}_{width}`
	local folder = shops:FindFirstChild(key)
	if folder == nil then
		return
	end
	for _, piece in ShopfrontData.shops[key] do
		local color, center, size, rgb = piece[1], piece[2], piece[3], piece[4]
		local source = folder:FindFirstChild(color)
		if source and source:IsA("BasePart") then
			local part = source:Clone()
			part.Anchored = true
			part.CanCollide = false
			part.CastShadow = false
			part.Size = Vector3.new(size[1], size[2], size[3])
			part.Color = Color3.fromRGB(rgb[1], rgb[2], rgb[3])
			part.CFrame = cframe * CFrame.new(center[1], center[2], center[3]) * MESH_TURN
			part.Parent = model
		end
	end
end

-- Pose un bâtiment : choisir le modèle, les étages et la palette. `cframe` est au niveau du sol.
function CityService.build(
	parent: Instance,
	id: string,
	floors: number?,
	palette: string?,
	cframe: CFrame
): Model?
	local building = Buildings.plan(BuildingKit, id, floors, palette)
	if building == nil then
		return nil
	end
	local model = Instance.new("Model")
	model.Name = id
	model:SetAttribute("Floors", building.floors)
	model:SetAttribute("Palette", building.palette)
	for _, piece in building.parts do
		local source = meshFor(piece.module, piece.slot)
		local part: BasePart
		if source then
			part = source:Clone()
		elseif PLACEHOLDER_SLOTS[piece.slot] and piece.size[1] > building.width * 0.6 then
			part = Instance.new("Part")
		else
			continue
		end
		part.Name = piece.slot
		part.Anchored = true
		part.Size = Vector3.new(piece.size[1], piece.size[2], piece.size[3])
		part.Color = Color3.fromRGB(piece.color[1], piece.color[2], piece.color[3])
		part.CFrame = cframe * CFrame.new(piece.position[1], piece.position[2], piece.position[3])
		if source then
			part.CFrame *= MESH_TURN
		end
		part.CanCollide = piece.slot == "mur" or piece.slot == "pierre"
		part.CastShadow = part.CanCollide or piece.slot == "toit"
		local finish = FINISHES[piece.slot]
		if finish and source then
			if finish.material then
				part.Material = (Enum.Material :: any)[finish.material]
			end
			part.Reflectance = finish.reflectance
			part.Transparency = 0
		end
		part.Parent = model
	end
	local ground = building.parts[1].module
	if ground:match("^rdc_boutiques") or ground:match("^rdc_atelier") then
		addShopfront(model, building.width, cframe)
	end
	model.Parent = parent
	return model
end

local STONE = Color3.fromRGB(150, 142, 128)
local STONE_DARK = Color3.fromRGB(112, 106, 96)
local PAVING = Color3.fromRGB(118, 112, 104)
local ROOF = Color3.fromRGB(76, 80, 90)
local WOOD = Color3.fromRGB(96, 68, 46)

local function block(
	parent: Instance,
	name: string,
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	material: Enum.Material
): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = material
	part.TopSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

-- Rues pavées, fontaine de la place, et pour les villes : remparts, tours, portes, moulin.
local function buildSurroundings(city: any, options: any, parent: Instance)
	local walled = city.kind ~= "relais"
	local around = CityPlan.surroundings(BuildingKit, options, walled)
	local origin = Vector3.new(city.x, city.y + ContinentData.groundOffset, city.z)
	local function at(x: number, y: number, z: number, yaw: number?): CFrame
		return CFrame.new(origin + Vector3.new(x, y, z)) * CFrame.Angles(0, yaw or 0, 0)
	end

	for i, street in around.streets do
		-- Décalage minime pour éviter le scintillement aux croisements.
		local part = block(
			parent,
			"Rue",
			Vector3.new(street.sizeX, 1, street.sizeZ),
			at(street.x, -0.2 + (i % 7) * 0.012, street.z),
			PAVING,
			Enum.Material.Cobblestone
		)
		part.CastShadow = false
	end

	block(parent, "Bassin", Vector3.new(22, 3, 22), at(0, 1.5, 0), STONE, Enum.Material.Slate)
	local water =
		block(parent, "Eau", Vector3.new(19, 0.4, 19), at(0, 3.1, 0), ROOF, Enum.Material.Glass)
	water.Color = Color3.fromRGB(70, 196, 202)
	water.Reflectance = FINISHES.eau.reflectance
	CollectionService:AddTag(water, "OrreWater")
	local column =
		block(parent, "Colonne", Vector3.new(4, 16, 4), at(0, 9, 0), STONE, Enum.Material.Slate)
	CollectionService:AddTag(column, "OrreFountain")
	CityDecor.decorate(parent, at(0, 0, 0), city.radius * 0.85, options.plaza, around.gates)

	for _, wall in around.walls do
		block(
			parent,
			"Rempart",
			Vector3.new(wall.length, 34, 7),
			at(wall.x, 13, wall.z, wall.yaw),
			STONE,
			Enum.Material.Cobblestone
		)
		block(
			parent,
			"Chemin",
			Vector3.new(wall.length, 3, 10),
			at(wall.x, 31, wall.z, wall.yaw),
			STONE_DARK,
			Enum.Material.Slate
		)
	end
	for _, tower in around.towers do
		block(
			parent,
			"Tour",
			Vector3.new(16, 48, 16),
			at(tower.x, 20, tower.z, tower.yaw),
			STONE,
			Enum.Material.Cobblestone
		)
		block(
			parent,
			"ToitTour",
			Vector3.new(20, 6, 20),
			at(tower.x, 47, tower.z, tower.yaw),
			ROOF,
			Enum.Material.Slate
		)
	end
	for _, gate in around.gates do
		block(
			parent,
			"Porte",
			Vector3.new(44, 10, 9),
			at(gate.x, 31, gate.z, gate.yaw),
			STONE_DARK,
			Enum.Material.Cobblestone
		)
	end

	-- Le grand moulin de Brèchemoulin, devant la porte sud.
	if city.id == "brechemoulin" then
		local x, z = 90, city.radius * 0.85 + 60
		block(parent, "Moulin", Vector3.new(26, 60, 26), at(x, 28, z), STONE, Enum.Material.Brick)
		block(
			parent,
			"ToitMoulin",
			Vector3.new(32, 12, 32),
			at(x, 64, z),
			ROOF,
			Enum.Material.Slate
		)
		for k = 0, 1 do
			local blade = block(
				parent,
				"Aile",
				Vector3.new(5, 76, 1),
				at(x, 50, z + 15) * CFrame.Angles(0, 0, math.rad(45 + 90 * k)),
				WOOD,
				Enum.Material.WoodPlanks
			)
			CollectionService:AddTag(blade, "OrreWindmill")
		end
	end
end

local function buildCity(city: any, index: number, parent: Instance)
	local village = city.kind == "relais"
	local options = {
		seed = index * 131,
		radius = city.radius,
		plaza = if village then 28 else 70,
		density = if village then 0 else 1,
	}
	local lots = CityPlan.generate(BuildingKit, options)
	local model = Instance.new("Model")
	model.Name = city.id
	model:SetAttribute("Buildings", #lots)
	model.Parent = parent
	built[city.id] = model
	task.spawn(function()
		local around = Instance.new("Folder")
		around.Name = "Abords"
		around.Parent = model
		buildSurroundings(city, options, around)
		for i, lot in lots do
			if model.Parent == nil then
				return
			end
			local cframe = CFrame.new(
				city.x + lot.x,
				city.y + ContinentData.groundOffset,
				city.z + lot.z
			) * CFrame.Angles(0, math.rad(lot.yaw), 0)
			local house = CityService.build(model, lot.model, lot.floors, lot.palette, cframe)
			if house and i % 4 == 0 then
				local floors = house:GetAttribute("Floors") :: number
				local roofBase = BuildingKit.groundHeight + floors * BuildingKit.floorHeight
				CityDecor.chimney(house, cframe, lot.width, roofBase)
			end
			if i % PER_FRAME == 0 then
				task.wait()
			end
		end
	end)
end

local function distanceToPlayers(x: number, z: number): number
	local best = math.huge
	for _, player in Players:GetPlayers() do
		local character = player.Character
		if character then
			local p = character:GetPivot().Position
			best = math.min(best, math.sqrt((p.X - x) ^ 2 + (p.Z - z) ^ 2))
		end
	end
	return best
end

function CityService.start()
	local root = Instance.new("Folder")
	root.Name = "Cities"
	root.Parent = Workspace
	task.spawn(function()
		while true do
			for index, city in ContinentData.cities do
				local distance = distanceToPlayers(city.x, city.z)
				local current: Model? = built[city.id]
				if current == nil and distance < city.radius + LOAD_MARGIN then
					buildCity(city, index, root)
				-- Sans personnage (mort, réapparition), la distance est infinie : on ne décharge rien.
				elseif
					current ~= nil
					and distance ~= math.huge
					and distance > city.radius + UNLOAD_MARGIN
				then
					current:Destroy()
					built[city.id] = nil
				end
			end
			task.wait(2)
		end
	end)
end

return CityService
