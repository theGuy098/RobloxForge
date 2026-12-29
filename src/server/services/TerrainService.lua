--!strict
-- Fabrique le terrain de Valdrenne autour des joueurs et l'efface quand plus personne n'est près.
-- Le relief est une fonction déterministe de la position : tous les serveurs ont le même monde.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Data = require(Shared.data.ContinentData)
local MapLayout = require(Shared.data.MapLayout)
local TerrainStyle = require(Shared.data.TerrainStyle)
local Relief = require(Shared.logic.Relief)
local CavePlan = require(Shared.logic.CavePlan)
local HighVillageService = require(script.Parent.HighVillageService)
local SceneryStyle = require(script.Parent.SceneryStyle)

local VOXEL = 4
local CHUNK = Data.chunkSize
local TERRAIN = Workspace.Terrain

local relief = Relief.new(Data, MapLayout)

local TerrainService = {}

local loaded: { [string]: Folder } = {}

local CAVE_FLOOR = 3 -- épaisseur de roche sous le fond d'une galerie (studs)
local CAVE_LAYER = 8 -- hauteur d'une tranche du dôme de la chambre (studs)

-- Galerie ou bouche : des sphères d'air le long du segment, puis un sol de roche sous le fond.
local function carveCapsule(p: any)
	local a, b, r = p.a, p.b, p.radius
	local dx, dy, dz = b.x - a.x, b.y - a.y, b.z - a.z
	local len = math.sqrt(dx * dx + dy * dy + dz * dz)
	local count = math.max(1, math.ceil(len / math.max(2, r * 0.6)))
	for k = 0, count do
		local t = k / count
		TERRAIN:FillBall(
			Vector3.new(a.x + dx * t, a.y + dy * t, a.z + dz * t),
			r,
			Enum.Material.Air
		)
	end
	local steps = math.max(1, math.ceil(len / 4))
	for k = 0, steps do
		local t = k / steps
		TERRAIN:FillBlock(
			CFrame.new(a.x + dx * t, a.y + dy * t - r - CAVE_FLOOR / 2, a.z + dz * t),
			Vector3.new(r * 1.2, CAVE_FLOOR, r * 1.2),
			Enum.Material.Slate
		)
	end
end

-- Dôme de la chambre : demi-ellipsoïde approché par des tranches carrées inscrites dans le disque.
local function carveDome(p: any)
	local height = p.b.y - p.a.y
	local h = 0
	while h < height do
		local thickness = math.min(CAVE_LAYER, height - h)
		local mid = h + thickness / 2
		local ring = p.radius * math.sqrt(math.max(0, 1 - (mid / height) ^ 2))
		local side = ring * 1.4
		if side > 0 then
			TERRAIN:FillBlock(
				CFrame.new(p.a.x, p.a.y + mid, p.a.z),
				Vector3.new(side, thickness, side),
				Enum.Material.Air
			)
		end
		h += thickness
	end
end

-- Pilier laissé debout : rempli de nouveau après le dôme.
local function fillPillar(p: any)
	local side = p.radius * 1.4
	TERRAIN:FillBlock(
		CFrame.new(p.x, (p.y0 + p.y1) / 2, p.z),
		Vector3.new(side, p.y1 - p.y0, side),
		Enum.Material.Slate
	)
end

-- Creuse les grottes qui touchent ce chunk. Chaque chunk traite toutes les primitives qui le
-- touchent, y compris celles qui débordent : l'ordre d'écriture des chunks n'y change rien.
local function carveCaves(cx: number, cz: number)
	local minX, minZ, maxX, maxZ = cx, cz, cx + CHUNK, cz + CHUNK
	for _, prim in CavePlan.chunkPrimitives(minX, minZ, maxX, maxZ) do
		local carve = if prim.kind == "dome" then carveDome else carveCapsule
		local ok, err = pcall(carve, prim)
		if not ok then
			warn("[Grottes] creusement impossible : " .. tostring(err))
		end
	end
	for _, pillar in CavePlan.chunkPillars(minX, minZ, maxX, maxZ) do
		local ok, err = (pcall :: any)(fillPillar, pillar)
		if not ok then
			warn("[Grottes] pilier impossible : " .. tostring(err))
		end
	end
end

-- Altitude et matériau en un point du continent (voir shared/logic/Relief).
function TerrainService.sample(x: number, z: number): (number, Enum.Material)
	local h, material = relief.sample(x, z)
	return h, (Enum.Material :: any)[material]
end

-- Écrit un tronçon et renvoie la tranche verticale remplie (pour pouvoir l'effacer).
function TerrainService.writeChunk(cx: number, cz: number): (number, number)
	local cells = CHUNK // VOXEL
	local columns = table.create(cells)
	local hi, lo = -1e9, 1e9
	for i = 1, cells do
		local row = table.create(cells)
		for k = 1, cells do
			local h, m = TerrainService.sample(cx + (i - 0.5) * VOXEL, cz + (k - 0.5) * VOXEL)
			-- Le relief est écrit par index de slot : chaque matériau a son apparence peinte.
			local slot = TerrainStyle.slotByMaterial[m.Name]
			if not slot then
				error("Matériau de relief sans slot : " .. m.Name)
			end
			row[k] = { h = h, s = slot }
			hi, lo = math.max(hi, h), math.min(lo, h)
		end
		columns[i] = row
	end
	-- En altitude, seule une coque est remplie : inutile d'écrire des centaines de studs enfouis.
	local bottom = if lo > 80 then lo - 48 else math.min(lo, 0) - 16
	-- Les grottes ont besoin de roche sous leurs galeries : la coque descend jusqu'à elles.
	local caveBottom = CavePlan.chunkBottom(cx, cz, cx + CHUNK, cz + CHUNK)
	if caveBottom then
		bottom = math.min(bottom, caveBottom)
	end
	local y0 = math.floor(bottom / VOXEL) * VOXEL
	local y1 = math.ceil((math.max(hi, 0) + 8) / VOXEL) * VOXEL
	local ny = (y1 - y0) // VOXEL
	local indices, occupancy, liquid = table.create(cells), table.create(cells), table.create(cells)
	for i = 1, cells do
		indices[i], occupancy[i], liquid[i] = table.create(ny), table.create(ny), table.create(ny)
		for j = 1, ny do
			local y = y0 + (j - 1) * VOXEL
			local idx, occ, liq = table.create(cells), table.create(cells), table.create(cells)
			for k = 1, cells do
				local column = columns[i][k]
				local fill = math.clamp((column.h - y) / VOXEL, 0, 1)
				if fill > 0 then
					idx[k], occ[k], liq[k] = column.s, fill, 0
				elseif y + VOXEL <= 0 then
					-- L'eau occupe le slot réservé 1, portée par le canal LiquidOccupancy.
					idx[k], occ[k], liq[k] = 1, 0, 1
				else
					idx[k], occ[k], liq[k] = 0, 0, 0
				end
			end
			indices[i][j], occupancy[i][j], liquid[i][j] = idx, occ, liq
		end
	end
	local region = Region3.new(Vector3.new(cx, y0, cz), Vector3.new(cx + CHUNK, y1, cz + CHUNK))
	TERRAIN:WriteVoxelChannels(region, VOXEL, {
		SolidMaterialIndex = indices,
		SolidOccupancy = occupancy,
		LiquidOccupancy = liquid,
	})
	carveCaves(cx, cz)
	return y0, y1
end

-- La zone de départ est enregistrée dans le lieu : jamais regénérée ni effacée.
-- Sans lieu Studio préparé (mode « bootstrap »), elle est générée comme le reste du continent.
local generateStart = false

local function isPrebuilt(cx: number, cz: number): boolean
	if generateStart then
		return false
	end
	local lx, lz = cx - Data.start.x, cz - Data.start.z
	local half = Data.startHalfSize
	return lx >= -half and lx + CHUNK <= half and lz >= -half and lz + CHUNK <= half
end

local function key(cx: number, cz: number): string
	return cx .. ":" .. cz
end

local function wanted(positions: { Vector3 }): { { cx: number, cz: number, d: number } }
	local list = {}
	local seen = {}
	local reach = math.ceil(Data.loadRadius / CHUNK)
	for _, p in positions do
		local bx, bz = math.floor(p.X / CHUNK), math.floor(p.Z / CHUNK)
		for i = -reach, reach do
			for k = -reach, reach do
				local cx, cz = (bx + i) * CHUNK, (bz + k) * CHUNK
				local d = math.sqrt((cx + CHUNK / 2 - p.X) ^ 2 + (cz + CHUNK / 2 - p.Z) ^ 2)
				local id = key(cx, cz)
				if
					d <= Data.loadRadius
					and not loaded[id]
					and not seen[id]
					and not isPrebuilt(cx, cz)
				then
					seen[id] = true
					table.insert(list, { cx = cx, cz = cz, d = d })
				end
			end
		end
	end
	table.sort(list, function(a, b)
		return a.d < b.d
	end)
	return list
end

-- Points d'intérêt sans personnage (zone d'apparition préchargée avant l'arrivée du premier joueur).
local extraPositions: { Vector3 } = {}

function TerrainService.preload(position: Vector3)
	table.insert(extraPositions, position)
end

function TerrainService.releasePreload()
	table.clear(extraPositions)
end

local function playerPositions(): { Vector3 }
	local positions = table.clone(extraPositions)
	for _, player in Players:GetPlayers() do
		local character = player.Character
		if character then
			table.insert(positions, character:GetPivot().Position)
		end
	end
	return positions
end

-- Vrai quand le tronçon sous (x, z) est écrit (ou enregistré dans le lieu).
function TerrainService.isReady(x: number, z: number): boolean
	local cx, cz = math.floor(x / CHUNK) * CHUNK, math.floor(z / CHUNK) * CHUNK
	if loaded[key(cx, cz)] then
		return true
	end
	return isPrebuilt(cx, cz)
end

-- options.generateStart : génère aussi la zone de départ (lieu sans terrain enregistré).
function TerrainService.start(options: { generateStart: boolean? }?)
	generateStart = options ~= nil and options.generateStart == true
	local root = Instance.new("Folder")
	root.Name = "Continent"
	root.Parent = Workspace
	SceneryStyle.apply(Data.style)
	HighVillageService.start(relief)

	-- La végétation est construite par chaque client (VegetationController).
	local function load(cx: number, cz: number)
		local folder = Instance.new("Folder")
		folder.Name = key(cx, cz)
		folder:SetAttribute("X", cx)
		folder:SetAttribute("Z", cz)
		loaded[folder.Name] = folder
		local y0, y1 = TerrainService.writeChunk(cx, cz)
		folder:SetAttribute("Y0", y0)
		folder:SetAttribute("Y1", y1)
		folder.Parent = root
	end

	local queue: { { cx: number, cz: number, d: number } } = {}
	local elapsed = 1
	RunService.Heartbeat:Connect(function(dt: number)
		elapsed += dt
		if elapsed >= 1 then
			elapsed = 0
			local positions = playerPositions()
			queue = wanted(positions)
			-- Sans personnage (mort, réapparition) on garde tout : rien ne s'efface le temps du retour.
			local keep: { [string]: Folder } = if #positions > 0 then loaded else {}
			for id, folder in keep do
				local x = (folder:GetAttribute("X") :: number) + CHUNK / 2
				local z = (folder:GetAttribute("Z") :: number) + CHUNK / 2
				local near = false
				for _, p in positions do
					near = near or (p.X - x) ^ 2 + (p.Z - z) ^ 2 < Data.unloadRadius ^ 2
				end
				if not near then
					local y0 = folder:GetAttribute("Y0") :: number
					local y1 = folder:GetAttribute("Y1") :: number
					TERRAIN:FillBlock(
						CFrame.new(x, (y0 + y1) / 2, z),
						Vector3.new(CHUNK, y1 - y0, CHUNK),
						Enum.Material.Air
					)
					loaded[id] = nil
					folder:Destroy()
				end
			end
		end
		local started = os.clock()
		while #queue > 0 and os.clock() - started < Data.budgetSeconds do
			local item = table.remove(queue, 1) :: { cx: number, cz: number, d: number }
			if not loaded[key(item.cx, item.cz)] then
				load(item.cx, item.cz)
			end
		end
	end)
end

return TerrainService
