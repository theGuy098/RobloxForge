--!strict
-- Villages perchés et abords des chemins de montagne : construits à l'approche d'un joueur,
-- détruits quand tout le monde est loin.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ContinentData = require(Shared.data.ContinentData)
local MapLayout = require(Shared.data.MapLayout)

local VILLAGE_LOAD, VILLAGE_UNLOAD = 700, 1100
local PIECE_LENGTH = 128 -- longueur d'un tronçon de garde-corps
local PIECE_LOAD, PIECE_UNLOAD = 320, 480
local POST_SPACING = 8
local LANTERN_EVERY = 8 -- un poteau sur huit porte une lanterne

local WOOD = Color3.fromRGB(122, 86, 58)
local BEAM = Color3.fromRGB(94, 64, 44)
local STONE = Color3.fromRGB(176, 168, 156)
local GLASS = Color3.fromRGB(255, 218, 140)
local WALLS = {
	Color3.fromRGB(248, 238, 214),
	Color3.fromRGB(238, 226, 206),
	Color3.fromRGB(244, 230, 222),
}
local ROOFS = {
	Color3.fromRGB(206, 98, 78),
	Color3.fromRGB(72, 142, 150),
	Color3.fromRGB(224, 142, 82),
	Color3.fromRGB(112, 120, 176),
}

local HighVillageService = {}

local function block(
	parent: Instance,
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	material: Enum.Material,
	part: BasePart?
): BasePart
	local piece: BasePart = part or Instance.new("Part")
	piece.Anchored = true
	piece.Size = size
	piece.CFrame = cframe
	piece.Color = color
	piece.Material = material
	piece.Parent = parent
	return piece
end

local function lantern(parent: Instance, cframe: CFrame)
	local lamp = block(parent, Vector3.new(0.9, 1.1, 0.9), cframe, GLASS, Enum.Material.Neon)
	lamp.CanCollide = false
	lamp.CastShadow = false
	local light = Instance.new("PointLight")
	light.Color = GLASS
	light.Range = 16
	light.Brightness = 0.7
	light.Parent = lamp
	CollectionService:AddTag(lamp, "OrreLamp")
end

-- Maison dont la façade regarde -Z ; le balcon sur pilotis est à l'arrière (+Z), côté vide.
local function house(parent: Instance, ground: CFrame, random: Random)
	local model = Instance.new("Model")
	model.Name = "Maison"
	local w, d = random:NextInteger(12, 17), random:NextInteger(10, 13)
	local wall = WALLS[random:NextInteger(1, #WALLS)]
	local roof = ROOFS[random:NextInteger(1, #ROOFS)]
	local function put(sx: number, sy: number, sz: number, x: number, y: number, z: number)
		return function(color: Color3, material: Enum.Material): BasePart
			local size = Vector3.new(sx, sy, sz)
			return block(model, size, ground * CFrame.new(x, y, z), color, material)
		end
	end

	put(w + 1, 3, d + 1, 0, 0.2, 0)(STONE, Enum.Material.Cobblestone)
	put(w, 9, d, 0, 6, 0)(wall, Enum.Material.SmoothPlastic)
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			put(0.8, 9, 0.8, sx * w / 2, 6, sz * d / 2)(BEAM, Enum.Material.Wood)
		end
	end
	put(w + 0.4, 0.7, d + 0.4, 0, 10.5, 0)(BEAM, Enum.Material.Wood)
	put(3, 5.5, 0.4, 0, 4.4, -d / 2 - 0.1)(WOOD, Enum.Material.WoodPlanks)
	for _, sx in { -1, 1 } do
		put(2.4, 2.4, 0.4, sx * w * 0.3, 6.5, -d / 2 - 0.1)(GLASS, Enum.Material.Glass)
		put(3, 0.4, 0.8, sx * w * 0.3, 5.1, -d / 2 - 0.3)(BEAM, Enum.Material.Wood)
	end
	-- Toit à deux pans.
	local roofHeight = random:NextNumber(5, 7)
	local half = d / 2 + 1.5
	for _, side in { -1, 1 } do
		local turn = if side == 1 then math.pi else 0
		block(
			model,
			Vector3.new(w + 3, roofHeight, half),
			ground
				* CFrame.new(0, 10.8 + roofHeight / 2, side * half / 2)
				* CFrame.Angles(0, turn, 0),
			roof,
			Enum.Material.SmoothPlastic,
			Instance.new("WedgePart")
		)
	end
	-- Balcon sur pilotis.
	local back = d / 2 + 3
	put(w - 2, 0.6, 6, 0, 1.6, back)(WOOD, Enum.Material.WoodPlanks)
	put(w - 2, 0.4, 0.4, 0, 4.6, back + 2.8)(BEAM, Enum.Material.Wood)
	for k = -2, 2 do
		local x = k * (w - 2.6) / 4
		put(0.35, 2.8, 0.35, x, 3.2, back + 2.8)(BEAM, Enum.Material.Wood)
		if k % 2 == 0 then
			put(0.7, 14, 0.7, x, -5.6, back + 2.4)(BEAM, Enum.Material.Wood)
		end
	end
	if random:NextNumber() < 0.6 then
		local chimney = put(2, 7, 2, w * 0.25, 15, d * 0.15)(STONE, Enum.Material.Brick)
		CollectionService:AddTag(chimney, "OrreChimney")
	end
	lantern(model, ground * CFrame.new(2.6, 6.6, -d / 2 - 0.7))
	model.Parent = parent
end

local function buildVillage(village: any, relief: any, parent: Instance): Model
	local model = Instance.new("Model")
	model.Name = village.id
	local y = village.y + ContinentData.groundOffset
	local random = Random.new((math.floor(village.x) * 31 + math.floor(village.z)) % 2147483647)
	local center = Vector3.new(village.x, y, village.z)

	-- Maisons en couronne, jamais en travers d'un chemin.
	local ring = math.max(village.radius - 16, 22)
	local count = math.clamp(math.floor(ring * 2 * math.pi / 28), 4, 14)
	local turn = random:NextNumber(0, math.pi * 2)
	for i = 1, count do
		local angle = turn + i / count * math.pi * 2
		local x, z = village.x + math.cos(angle) * ring, village.z + math.sin(angle) * ring
		if relief.pathEdge(x, z) > 11 then
			house(model, CFrame.lookAt(Vector3.new(x, y, z), center), random)
		end
	end
	-- Puits couvert et lanterne de la place.
	-- Le chemin arrive au centre : le puits se met sur le côté, là où il ne gêne pas.
	for k = 0, 7 do
		local side = center
			+ Vector3.new(math.cos(k * math.pi / 4), 0, math.sin(k * math.pi / 4)) * 22
		if relief.pathEdge(side.X, side.Z) > 7 then
			center = side
			break
		end
	end
	local function put(size: Vector3, offset: Vector3, color: Color3, material: Enum.Material)
		block(model, size, CFrame.new(center + offset), color, material)
	end
	put(Vector3.new(7, 2.4, 7), Vector3.new(0, 1.2, 0), STONE, Enum.Material.Cobblestone)
	for _, side in { -1, 1 } do
		put(Vector3.new(0.6, 6, 0.6), Vector3.new(side * 3, 4, 0), BEAM, Enum.Material.Wood)
	end
	put(Vector3.new(9, 0.7, 6), Vector3.new(0, 7.2, 0), ROOFS[1], Enum.Material.SmoothPlastic)
	lantern(model, CFrame.new(center + Vector3.new(0, 6, 0)))
	model.Parent = parent
	return model
end

-- Un tronçon de chemin : garde-corps du côté du vide, lanternes de loin en loin.
type Piece = { width: number, a: any, b: any, from: number, to: number, x: number, z: number }

local function cutPaths(): { Piece }
	local pieces: { Piece } = {}
	for _, path in MapLayout.paths :: any do
		for i = 1, #path.points - 1 do
			local a, b = path.points[i], path.points[i + 1]
			local length = math.sqrt((b[1] - a[1]) ^ 2 + (b[2] - a[2]) ^ 2)
			for from = 0, length - 1, PIECE_LENGTH do
				local to = math.min(from + PIECE_LENGTH, length)
				local t = (from + to) / 2 / length
				table.insert(pieces, {
					width = path.width,
					a = a,
					b = b,
					from = from,
					to = to,
					x = a[1] + (b[1] - a[1]) * t,
					z = a[2] + (b[2] - a[2]) * t,
				})
			end
		end
	end
	return pieces
end

local function buildPiece(piece: Piece, relief: any, parent: Instance): Model
	local model = Instance.new("Model")
	model.Name = "GardeCorps"
	local a, b = piece.a, piece.b
	local start = Vector3.new(a[1], a[3] + ContinentData.groundOffset, a[2])
	local stop = Vector3.new(b[1], b[3] + ContinentData.groundOffset, b[2])
	local length = Vector3.new(stop.X - start.X, 0, stop.Z - start.Z).Magnitude
	local direction = (stop - start) / length
	local right = Vector3.new(-direction.Z, 0, direction.X).Unit
	local half = piece.width / 2
	for _, side in { -1, 1 } do
		local previous: Vector3? = nil
		local index = 0
		for s = piece.from, piece.to, POST_SPACING do
			index += 1
			local on = start + direction * s
			local post = on + right * side * (half - 0.4)
			local out = on + right * side * (half + 22)
			local drop = on.Y - ContinentData.groundOffset - relief.sample(out.X, out.Z)
			-- Pas de barrière en travers d'un autre chemin (croisements, lacets).
			local void = relief.sample(post.X, post.Z) < on.Y - ContinentData.groundOffset - 4
			if void or drop < 8 or relief.pathEdge(post.X, post.Z) < -1.5 then
				previous = nil
				continue
			end
			local top = post + Vector3.new(0, 2.6, 0)
			local foot = CFrame.new(post + Vector3.new(0, 1.2, 0))
			block(model, Vector3.new(0.5, 3.2, 0.5), foot, BEAM, Enum.Material.Wood)
			local last = previous
			if last then
				local rail = Vector3.new(0.3, 0.3, (top - last).Magnitude)
				local frame = CFrame.lookAt((top + last) / 2, top)
				block(model, rail, frame, WOOD, Enum.Material.Wood)
			end
			if index % LANTERN_EVERY == 1 then
				lantern(model, CFrame.new(top + Vector3.new(0, 0.9, 0)))
			end
			previous = top
		end
	end
	model.Parent = parent
	return model
end

-- Pont de corde : tablier en bois, poteaux et cordes de chaque côté. Toujours présent.
local function buildBridge(bridge: any, parent: Instance)
	local model = Instance.new("Model")
	model.Name = "PontDeCorde"
	local lift = ContinentData.groundOffset
	local a = Vector3.new(bridge.from[1], bridge.from[3] + lift, bridge.from[2])
	local b = Vector3.new(bridge.to[1], bridge.to[3] + lift, bridge.to[2])
	local length = (b - a).Magnitude
	local frame = CFrame.lookAt(a, b)
	local deck = Vector3.new(bridge.width - 4, 1, length)
	block(model, deck, frame * CFrame.new(0, -0.5, -length / 2), WOOD, Enum.Material.WoodPlanks)
	for _, side in { -1, 1 } do
		local x = side * (bridge.width / 2 - 2.3)
		for _, height in { 1.6, 3.2 } do
			local rope = Vector3.new(0.3, 0.3, length)
			block(
				model,
				rope,
				frame * CFrame.new(x, height, -length / 2),
				BEAM,
				Enum.Material.Fabric
			)
		end
		for s = 0, length, POST_SPACING do
			local post = Vector3.new(0.5, 3.6, 0.5)
			block(model, post, frame * CFrame.new(x, 1.6, -s), BEAM, Enum.Material.Wood)
		end
		for _, s in { 0, length } do
			lantern(model, frame * CFrame.new(x, 4, -s))
		end
	end
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	model.Parent = parent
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

function HighVillageService.start(relief: any)
	local root = Instance.new("Folder")
	root.Name = "HighVillages"
	root.Parent = Workspace
	for _, bridge in relief.bridges() do
		buildBridge(bridge, root)
	end
	local pieces = cutPaths()
	local built: { [any]: Model } = {}

	local function update(item: any, load: number, unload: number, build: any)
		local distance = distanceToPlayers(item.x, item.z)
		local current: Model? = built[item]
		if current == nil and distance < load then
			built[item] = build(item, relief, root)
			task.wait()
		elseif current ~= nil and distance ~= math.huge and distance > unload then
			current:Destroy()
			built[item] = nil
		end
	end

	task.spawn(function()
		while true do
			for _, village in MapLayout.villages :: any do
				local r = village.radius
				update(village, r + VILLAGE_LOAD, r + VILLAGE_UNLOAD, buildVillage)
			end
			for _, piece in pieces do
				update(piece, PIECE_LOAD, PIECE_UNLOAD, buildPiece)
			end
			task.wait(1.5)
		end
	end)
end

return HighVillageService
