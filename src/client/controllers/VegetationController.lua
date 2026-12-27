--!strict
-- Végétation stylisée construite par code autour de la caméra : arbres ronds, cerisiers,
-- sapins, buissons, fleurs, herbe. Le vent ne balance que les plantes proches.
-- Rien n'est modifié dans le lieu : tout est local et déterministe.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local ContinentData = require(ReplicatedStorage:WaitForChild("Shared").data.ContinentData)
local MusicDirector = require(ReplicatedStorage:WaitForChild("Shared").logic.MusicDirector)
local PlateauDensity = require(ReplicatedStorage:WaitForChild("Shared").logic.PlateauDensity)
local WorldPlaces = require(ReplicatedStorage:WaitForChild("Shared").logic.WorldPlaces)
local QualityController = require(script.Parent.QualitySafe)
local ServerConfig = require(ReplicatedStorage:WaitForChild("Shared").data.ServerConfig)

-- Plantes en formes simples de l'ancien monde : jamais dans la refonte, dont les arbres sont de vrais modèles posés
-- (retour du créateur, 27 décembre : « retire tous les arbres qui ne sont pas ultra qualitatifs »).
local OLD_PLANTS = ServerConfig.profiles[ServerConfig.profile].oldWorld

local CELL = 32
local SNOW_LINE, PINE_LINE = 520, 150
-- Palette sobre : les verts fluorescents de l'ancienne version sont désaturés et assombris pour que
-- le feuillage se pose dans la lumière (le cycle jour/nuit le réchauffe ou le refroidit).
local TRUNK = Color3.fromRGB(112, 84, 64)
local STEM = Color3.fromRGB(86, 124, 66)
local SNOWY = Color3.fromRGB(226, 236, 242)
local GREENS = {
	Color3.fromRGB(116, 156, 80),
	Color3.fromRGB(96, 142, 80),
	Color3.fromRGB(140, 168, 86),
}
local PINKS = {
	Color3.fromRGB(238, 182, 198),
	Color3.fromRGB(232, 162, 186),
	Color3.fromRGB(244, 208, 216),
}
local PINES = { Color3.fromRGB(52, 98, 76), Color3.fromRGB(66, 112, 84) }
local FLOWERS = {
	Color3.fromRGB(246, 244, 232),
	Color3.fromRGB(240, 204, 90),
	Color3.fromRGB(232, 142, 164),
	Color3.fromRGB(160, 146, 222),
	Color3.fromRGB(122, 172, 232),
}

-- near : rayon des arbres ; detail : fleurs et herbe ; sway : rayon du vent ;
-- parts : pièces animées au maximum.
local DESKTOP = { near = 190, detail = 90, sway = 80, parts = 260, cellsPerStep = 3 }
local MOBILE = { near = 120, detail = 55, sway = 45, parts = 90, cellsPerStep = 1 }

-- Au-delà de cette distance à la caméra, les plantes ne sont plus balancées du tout ;
-- la liste des plantes animées est réévaluée toutes les STEP_REFRESH secondes.
local SKIP_DISTANCE = 250
local STEP_REFRESH = 0.25

type Sway = { part: BasePart, base: CFrame }
-- pivotFrame / pivotInverse : CFrame du pivot et de son opposé, calculés une seule fois.
type Plant = {
	pivot: Vector3,
	pivotFrame: CFrame,
	pivotInverse: CFrame,
	strength: number,
	parts: { Sway },
}
type Anchor = { x: number, y: number, z: number }
type Cell = {
	folder: Folder,
	plants: { Plant },
	detail: boolean,
	x: number,
	z: number,
	-- Pieds des plantes et dates de contrôle : le terrain arrive par morceaux et peut changer sous la plante.
	anchors: { Anchor },
	born: number,
	checks: number,
}

local VegetationController = {}

local cells: { [string]: Cell } = {}
local moving: { Plant } = {}
local animated: { Plant } = {} -- sous-ensemble de `moving` proche de la caméra
local lastEvaluation = -math.huge
local root: Folder
local rayParams = RaycastParams.new()
local overlap = OverlapParams.new()

local function piece(
	parent: Instance,
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	shape: Enum.PartType
): Part
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Material = Enum.Material.SmoothPlastic
	part.Shape = shape
	part.Size = size
	part.Color = color
	part.CFrame = cframe
	part.Parent = parent
	return part
end

local function newPlant(pivot: Vector3, strength: number): Plant
	return {
		pivot = pivot,
		pivotFrame = CFrame.new(pivot),
		pivotInverse = CFrame.new(-pivot),
		strength = strength,
		parts = {},
	}
end

local function sway(plant: Plant, part: BasePart)
	table.insert(plant.parts, { part = part, base = part.CFrame })
end

-- Branche : cylindre orienté entre deux points (troncs, rameaux, tiges).
local function limb(
	folder: Instance,
	from: Vector3,
	to: Vector3,
	width: number,
	color: Color3
): Part
	local mid = (from + to) / 2
	local frame = CFrame.lookAt(mid, to) * CFrame.Angles(0, math.rad(90), 0)
	return piece(
		folder,
		Vector3.new((to - from).Magnitude, width, width),
		frame,
		color,
		Enum.PartType.Cylinder
	)
end

local function trunk(folder: Instance, ground: Vector3, height: number, width: number)
	local upright = CFrame.new(ground + Vector3.new(0, height / 2 - 0.5, 0))
		* CFrame.Angles(0, 0, math.pi / 2)
	local size = Vector3.new(height, width, width)
	local part = piece(folder, size, upright, TRUNK, Enum.PartType.Cylinder)
	part.CanCollide = true
	part.Material = Enum.Material.Wood
end

-- Arbre à tronc ramifié : le tronc effilé se divise en branches étalées qui portent des
-- touffes de feuillage séparées, pour une silhouette lobée et aérée.
local function roundTree(
	folder: Instance,
	ground: Vector3,
	r: Random,
	colors: { Color3 },
	scale: number?
): Plant
	local plant = newPlant(ground, 0.014)
	local s = r:NextNumber(0.8, 1.3) * (scale or 1)
	local turn = r:NextNumber(0, math.pi * 2)
	local node = CFrame.new(ground)
		* CFrame.Angles(r:NextNumber(-0.06, 0.06), turn, r:NextNumber(-0.06, 0.06))
	-- Tronc en trois segments de plus en plus fins et légèrement penchés.
	local points = { ground }
	local width = 1.9
	for _ = 1, 3 do
		local h = r:NextNumber(2.6, 3.4) * s
		node = node
			* CFrame.new(0, h, 0)
			* CFrame.Angles(
				r:NextNumber(-0.12, 0.12),
				r:NextNumber(-0.35, 0.35),
				r:NextNumber(-0.12, 0.12)
			)
		local part = limb(folder, points[#points], node.Position, width * s, TRUNK)
		part.CanCollide = true
		part.Material = Enum.Material.Wood
		table.insert(points, node.Position)
		width *= 0.68
	end
	local top = points[#points]
	local below = points[#points - 1]
	-- Touffe de feuillage : boule aplatie, sombre dessous, clair dessus.
	local function clump(center: Vector3, diameter: number, shade: number)
		local color = colors[math.clamp(shade, 1, #colors)]
		local size = Vector3.new(diameter, diameter * 0.85, diameter) * s
		local part = piece(folder, size, CFrame.new(center), color, Enum.PartType.Ball)
		part.CastShadow = diameter > 4
		sway(plant, part)
	end
	-- Branches étalées qui portent des touffes séparées : la structure reste visible.
	local n = r:NextInteger(4, 6)
	for i = 1, n do
		local a = turn + i * (math.pi * 2 / n) + r:NextNumber(-0.3, 0.3)
		local spread = r:NextNumber(1.1, 1.8)
		local out = Vector3.new(math.cos(a) * spread, 1, math.sin(a) * spread).Unit
		local origin = if r:NextNumber() < 0.6 then top else below
		local tip = origin + out * r:NextNumber(4, 6) * s
		local branch = limb(folder, origin, tip, 0.5 * s, TRUNK)
		branch.Material = Enum.Material.Wood
		sway(plant, branch)
		-- Sous-branche qui remonte vers la lumière avec sa propre touffe.
		if r:NextNumber() < 0.55 then
			local up = (out * 0.4 + Vector3.yAxis).Unit
			local subTip = tip + up * r:NextNumber(1.8, 2.8) * s
			local sub = limb(folder, tip, subTip, 0.32 * s, TRUNK)
			sub.Material = Enum.Material.Wood
			sway(plant, sub)
			clump(subTip + Vector3.new(0, 0.6 * s, 0), r:NextNumber(3, 4), 3)
		end
		clump(tip + Vector3.new(0, 1 * s, 0), r:NextNumber(4, 5.5), 1)
		if r:NextNumber() < 0.4 then
			clump(tip + Vector3.new(0, -1.2 * s, 0), r:NextNumber(2.6, 3.4), 2)
		end
	end
	-- Petite couronne au sommet du tronc.
	clump(top + Vector3.new(0, 1.2 * s, 0), r:NextNumber(3.5, 4.5), 2)
	return plant
end

local function pine(folder: Instance, ground: Vector3, r: Random, snowy: boolean): Plant
	local plant = newPlant(ground, 0.01)
	local s = r:NextNumber(0.8, 1.4)
	trunk(folder, ground, 5 * s, 1.3 * s)
	local color = PINES[r:NextInteger(1, #PINES)]
	for i = 0, 4 do
		local width = (9 - i * 1.7) * s
		local frame = CFrame.new(ground + Vector3.new(0, (4.5 + i * 2.2) * s, 0))
			* CFrame.Angles(0, 0, math.pi / 2)
		local tint = if snowy and i >= 3 then SNOWY else color
		local size = Vector3.new(2.3 * s, width, width)
		sway(plant, piece(folder, size, frame, tint, Enum.PartType.Cylinder))
	end
	return plant
end

local function bush(folder: Instance, ground: Vector3, r: Random): Plant
	local plant = newPlant(ground, 0.03)
	local color = GREENS[r:NextInteger(1, #GREENS)]
	for _ = 1, 3 do
		local d = r:NextNumber(2, 3.6)
		local offset = Vector3.new(r:NextNumber(-1.5, 1.5), d * 0.25, r:NextNumber(-1.5, 1.5))
		local frame = CFrame.new(ground + offset)
		sway(plant, piece(folder, Vector3.one * d, frame, color, Enum.PartType.Ball))
	end
	return plant
end

-- Fleurs à vrais pétales : tige courbée, feuille organique, calice, double rangée
-- de pétales arrondis inclinés autour du cœur.
local function flowers(folder: Instance, ground: Vector3, r: Random): Plant
	local plant = newPlant(ground, 0.09)
	local color = FLOWERS[r:NextInteger(1, #FLOWERS)]
	local heart = if color == FLOWERS[2]
		then Color3.fromRGB(255, 255, 246)
		else Color3.fromRGB(255, 218, 92)
	for _ = 1, 3 do
		local foot = ground + Vector3.new(r:NextNumber(-2, 2), 0, r:NextNumber(-2, 2))
		local height = r:NextNumber(0.9, 1.7)
		local turn = r:NextNumber(0, math.pi * 2)
		local lean = CFrame.Angles(r:NextNumber(-0.18, 0.18), turn, r:NextNumber(-0.18, 0.18))
		local base = CFrame.new(foot) * lean
		local mid = (base * CFrame.new(0, height * 0.55, 0)).Position
		local top = (base * CFrame.new(0, height, 0)).Position
		-- Tige courbée en deux segments effilés.
		sway(plant, limb(folder, foot, mid, 0.09, STEM))
		sway(plant, limb(folder, mid, top, 0.07, STEM))
		-- Feuille organique (ellipsoïde aplati) le long de la tige.
		local la = r:NextNumber(0, math.pi * 2)
		local leafAt = (base * CFrame.new(0, height * 0.35, 0)).Position
			+ Vector3.new(math.cos(la) * 0.32, 0, math.sin(la) * 0.32)
		local leafDir = Vector3.new(math.cos(la), 0.25, math.sin(la))
		local leaf = piece(
			folder,
			Vector3.new(0.62, 0.06, 0.26),
			CFrame.lookAt(leafAt, leafAt + leafDir) * CFrame.Angles(0, math.rad(90), 0),
			GREENS[2],
			Enum.PartType.Ball
		)
		sway(plant, leaf)
		-- Calice vert juste sous la corolle.
		sway(
			plant,
			piece(
				folder,
				Vector3.new(0.2, 0.14, 0.2),
				CFrame.new(top - Vector3.new(0, 0.09, 0)),
				STEM,
				Enum.PartType.Ball
			)
		)
		-- Corolle à double rangée : pétales ellipsoïdes inclinés vers le haut.
		local head = CFrame.new(top)
		for row = 0, 1 do
			local tilt = if row == 0 then 16 else 34
			local reach = if row == 0 then 0.14 else 0.3
			local size = if row == 0
				then Vector3.new(0.36, 0.06, 0.22)
				else Vector3.new(0.46, 0.07, 0.28)
			for i = 1, 5 do
				local pa = turn + (i + row * 0.5) * (math.pi * 2 / 5)
				local dir = Vector3.new(math.cos(pa), 0, math.sin(pa))
				local petal = piece(
					folder,
					size,
					head
						* CFrame.new(dir * reach + Vector3.new(0, 0.04, 0))
						* CFrame.Angles(0, -pa, 0)
						* CFrame.Angles(0, 0, math.rad(tilt)),
					color,
					Enum.PartType.Ball
				)
				sway(plant, petal)
			end
		end
		sway(plant, piece(folder, Vector3.one * 0.18, head, heart, Enum.PartType.Ball))
	end
	return plant
end

local function tuft(folder: Instance, ground: Vector3, r: Random): Plant
	local plant = newPlant(ground, 0.12)
	for _ = 1, 4 do
		local height = r:NextNumber(0.9, 1.8)
		local foot = ground + Vector3.new(r:NextNumber(-1, 1), 0, r:NextNumber(-1, 1))
		local lean =
			CFrame.Angles(r:NextNumber(-0.25, 0.25), r:NextNumber(0, 6), r:NextNumber(-0.25, 0.25))
		local frame = CFrame.new(foot) * lean * CFrame.new(0, height / 2 - 0.1, 0)
		local size = Vector3.new(0.18, height, 0.18)
		sway(plant, piece(folder, size, frame, GREENS[1], Enum.PartType.Block))
	end
	return plant
end

-- Fleur de champignon : pied blanc, chapeau rouge à points (forêt dense, sous-bois).
local function mushroom(folder: Instance, ground: Vector3, r: Random): Plant
	local plant = newPlant(ground, 0.02)
	local s = r:NextNumber(0.7, 1.1)
	sway(
		plant,
		piece(
			folder,
			Vector3.new(0.5 * s, 1.1 * s, 0.5 * s),
			CFrame.new(ground + Vector3.new(0, 0.55 * s, 0)),
			Color3.fromRGB(240, 232, 214),
			Enum.PartType.Cylinder
		)
	)
	local cap = piece(
		folder,
		Vector3.new(1.9 * s, 0.9 * s, 1.9 * s),
		CFrame.new(ground + Vector3.new(0, 1.3 * s, 0)),
		Color3.fromRGB(210, 66, 58),
		Enum.PartType.Ball
	)
	sway(plant, cap)
	sway(
		plant,
		piece(
			folder,
			Vector3.one * 0.25,
			CFrame.new(ground + Vector3.new(0.4, 1.6 * s, 0.2)),
			Color3.fromRGB(250, 246, 236),
			Enum.PartType.Ball
		)
	)
	return plant
end

-- Rocher posé au sol (prairie, sous-bois) : pierre irrégulière, sans animation.
local function boulder(folder: Instance, ground: Vector3, r: Random)
	local s = r:NextNumber(1.2, 2.6)
	local part = piece(
		folder,
		Vector3.new(s * 1.3, s * 0.8, s),
		CFrame.new(ground + Vector3.new(0, s * 0.3, 0)) * CFrame.Angles(0, r:NextNumber(0, 3), 0),
		Color3.fromRGB(150, 146, 140),
		Enum.PartType.Ball
	)
	part.Material = Enum.Material.Rock
	part.CanCollide = false
end

-- Bûche couchée au sol (forêt dense).
local function fallenLog(folder: Instance, ground: Vector3, r: Random)
	local length = r:NextNumber(6, 10)
	local turn = r:NextNumber(0, math.pi * 2)
	local from = ground + Vector3.new(math.cos(turn), 0.6, math.sin(turn)) * (length / 2)
	local to = ground + Vector3.new(-math.cos(turn), 0.6, -math.sin(turn)) * (length / 2)
	local part = limb(folder, from, to, 1.1, TRUNK)
	part.Material = Enum.Material.Wood
	part.CanCollide = false
end

-- Grand continent chargé (attribut de Workspace.World), sinon monde local de la place : règle de WorldPlaces.
local function isContinent(): boolean
	return WorldPlaces.isContinent(Workspace:FindFirstChild("World"))
end

-- Point du continent qui correspond à (x, z) : le monde local est le coin de départ du continent, décalé de
-- ContinentData.start (voir MusicDirector.regionPoint). Les données du plateau sont en coordonnées continent.
local function continentPoint(x: number, z: number): (number, number)
	return MusicDirector.regionPoint(isContinent(), x, z, ContinentData.start)
end

local function nearStart(x: number, z: number): boolean
	if not isContinent() then
		return true -- le monde local est la zone de départ elle-même
	end
	local start = ContinentData.start
	local half = ContinentData.startHalfSize + 400
	return math.abs(x - start.x) < half and math.abs(z - start.z) < half
end

local function inCity(x: number, z: number): boolean
	for _, city in WorldPlaces.cities(isContinent()) do
		if (x - city.x) ^ 2 + (z - city.z) ^ 2 < city.radius ^ 2 then
			return true
		end
	end
	return false
end

local function cast(x: number, z: number): RaycastResult?
	return Workspace:Raycast(Vector3.new(x, 1200, z), Vector3.new(0, -1300, 0), rayParams)
end

-- Point d'herbe libre sous (x, z) : ni chemin, ni eau, ni toit, ni objet à côté.
local function spot(x: number, z: number, clearance: number): (Vector3?, Enum.Material?)
	local hit = cast(x, z)
	if hit == nil or hit.Instance ~= Workspace.Terrain then
		return nil, nil
	end
	local m = hit.Material
	local grows = m == Enum.Material.Grass
		or m == Enum.Material.LeafyGrass
		or m == Enum.Material.Snow
		or m == Enum.Material.Mud
	if not grows or hit.Normal.Y < 0.75 then
		return nil, nil
	end
	local above = hit.Position + Vector3.new(0, clearance + 0.5, 0)
	if #Workspace:GetPartBoundsInRadius(above, clearance, overlap) > 0 then
		return nil, nil
	end
	return hit.Position, m
end

-- Renvoie nil tant que le terrain de la case n'est pas arrivé.
local function grow(cx: number, cz: number, detail: boolean): Cell?
	local x0, z0 = cx * CELL, cz * CELL
	if cast(x0 + CELL / 2, z0 + CELL / 2) == nil then
		return nil
	end
	local folder = Instance.new("Folder")
	local cell: Cell = {
		folder = folder,
		plants = {},
		detail = detail,
		x = x0,
		z = z0,
		anchors = {},
		born = os.clock(),
		checks = 0,
	}
	if not inCity(x0, z0) then
		local r = Random.new((cx * 73856093 + cz * 19349663) % 2147483647)
		local home = nearStart(x0, z0)
		local function at(clearance: number): (Vector3?, Enum.Material?)
			return spot(x0 + r:NextNumber(0, CELL), z0 + r:NextNumber(0, CELL), clearance)
		end
		-- Sur le dessus du plateau, le secteur fixe la densité (voir PlateauDensity).
		local plateauX, plateauZ = continentPoint(x0 + CELL / 2, z0 + CELL / 2)
		local rule = PlateauDensity.at(plateauX, plateauZ, if home then 0.4 else 0.55)
		-- Les arbres sont tirés avant les détails : ils ne bougent pas quand on s'approche.
		local chance = (if rule then rule.treeChance else (if home then 0.4 else 0.55))
			* QualityController.densityScale()
		if r:NextNumber() < chance then
			local ground, m = at(5)
			if ground then
				table.insert(cell.anchors, { x = ground.X, y = ground.Y, z = ground.Z })
				local snowy = m == Enum.Material.Snow or ground.Y > SNOW_LINE
				if snowy or ground.Y > PINE_LINE then
					table.insert(cell.plants, pine(folder, ground, r, snowy))
				else
					local cherry = r:NextNumber() < (if home then 0.55 else 0.06)
					local colors = if cherry then PINKS else GREENS
					table.insert(
						cell.plants,
						roundTree(folder, ground, r, colors, if rule then rule.scale else nil)
					)
				end
			end
		end
		if detail then
			local function scatter(
				count: number,
				clearance: number,
				make: (Instance, Vector3, Random) -> Plant
			)
				for _ = 1, math.floor(count * QualityController.densityScale() + 0.5) do
					local ground, m = at(clearance)
					if ground and m ~= Enum.Material.Snow then
						table.insert(cell.anchors, { x = ground.X, y = ground.Y, z = ground.Z })
						table.insert(cell.plants, make(folder, ground, r))
					end
				end
			end
			scatter(if rule and rule.undergrowth then 4 else 1, 2, bush)
			scatter(if rule then rule.flowers elseif home then 4 else 2, 1, flowers)
			scatter(if rule then rule.tufts else 4, 0.8, tuft)
			if rule and rule.mushrooms then
				scatter(2, 1.5, mushroom)
			end
			if rule and rule.logs and r:NextNumber() < 0.3 then
				local ground = at(2)
				if ground then
					table.insert(cell.anchors, { x = ground.X, y = ground.Y, z = ground.Z })
					fallenLog(folder, ground, r)
				end
			end
			if rule and rule.boulders and r:NextNumber() < 0.25 then
				local ground = at(2)
				if ground then
					table.insert(cell.anchors, { x = ground.X, y = ground.Y, z = ground.Z })
					boulder(folder, ground, r)
				end
			end
		end
	end
	folder.Parent = root
	return cell
end

local function updateFilters()
	local ignored: { Instance } = { root }
	local life = Workspace:FindFirstChild("VieAmbiante")
	if life then
		table.insert(ignored, life)
	end
	local character = Players.LocalPlayer.Character
	if character then
		table.insert(ignored, character)
	end
	rayParams.FilterType = Enum.RaycastFilterType.Exclude
	rayParams.FilterDescendantsInstances = ignored
	local solid = table.clone(ignored)
	table.insert(solid, Workspace.Terrain)
	overlap.FilterType = Enum.RaycastFilterType.Exclude
	overlap.FilterDescendantsInstances = solid
end

local function refresh(center: Vector3, budget: typeof(DESKTOP))
	updateFilters()
	local function distance(x: number, z: number): number
		return math.sqrt((x + CELL / 2 - center.X) ^ 2 + (z + CELL / 2 - center.Z) ^ 2)
	end
	local now = os.clock()
	for id, cell in cells do
		local d = distance(cell.x, cell.z)
		-- Contrôle du sol à 2 s puis 12 s : si le terrain a bougé ou n'était pas définitif, la case repousse.
		local due = (cell.checks == 0 and now - cell.born > 2)
			or (cell.checks == 1 and now - cell.born > 12)
		if due then
			cell.checks += 1
			for _, anchor in cell.anchors do
				local hit = cast(anchor.x, anchor.z)
				if
					hit == nil
					or hit.Instance ~= Workspace.Terrain
					or math.abs(hit.Position.Y - anchor.y) > 0.8
				then
					cell.folder:Destroy()
					cells[id] = nil
					break
				end
			end
			if cells[id] == nil then
				continue
			end
		end
		-- Trop loin, ou assez près pour recevoir ses fleurs : on reconstruit.
		if d > budget.near + CELL or (not cell.detail and d < budget.detail) then
			cell.folder:Destroy()
			cells[id] = nil
		end
	end
	local wanted: { { cx: number, cz: number, d: number } } = {}
	local reach = math.ceil(budget.near / CELL)
	local bx, bz = math.floor(center.X / CELL), math.floor(center.Z / CELL)
	for i = -reach, reach do
		for k = -reach, reach do
			local cx, cz = bx + i, bz + k
			local d = distance(cx * CELL, cz * CELL)
			if d < budget.near and cells[`{cx}:{cz}`] == nil then
				table.insert(wanted, { cx = cx, cz = cz, d = d })
			end
		end
	end
	table.sort(wanted, function(a, b)
		return a.d < b.d
	end)
	local grown = 0
	for _, item in wanted do
		local cell = grow(item.cx, item.cz, item.d < budget.detail)
		if cell then
			cells[`{item.cx}:{item.cz}`] = cell
			grown += 1
			if grown >= budget.cellsPerStep then
				break
			end
		end
	end
end

-- Choisit les plantes les plus proches à balancer, dans la limite du budget de pièces.
local function pickMoving(eye: Vector3, budget: typeof(DESKTOP))
	local near: { { plant: Plant, d: number } } = {}
	for _, cell in cells do
		for _, plant in cell.plants do
			local d = (plant.pivot - eye).Magnitude
			if d < budget.sway then
				table.insert(near, { plant = plant, d = d })
			end
		end
	end
	table.sort(near, function(a, b)
		return a.d < b.d
	end)
	table.clear(moving)
	local used = 0
	for _, item in near do
		used += #item.plant.parts
		if used > budget.parts then
			break
		end
		table.insert(moving, item.plant)
	end
	lastEvaluation = -math.huge -- force la réévaluation de `animated` à la prochaine image
end

-- Plantes balancées = plantes de `moving` à moins de SKIP_DISTANCE de la caméra.
local function evaluateAnimated(eye: Vector3)
	table.clear(animated)
	for _, plant in moving do
		if (plant.pivot - eye).Magnitude < SKIP_DISTANCE then
			table.insert(animated, plant)
		end
	end
end

-- Ajoute les mouvements du vent aux listes d'un BulkMoveTo.
function VegetationController.step(
	now: number,
	parts: { BasePart },
	frames: { CFrame },
	eye: Vector3
)
	if now - lastEvaluation >= STEP_REFRESH then
		lastEvaluation = now
		evaluateAnimated(eye)
	end
	for _, plant in animated do
		local p = plant.pivot
		local wave = now * 1.4 + p.X * 0.07 + p.Z * 0.05
		local gust = 0.7 + 0.3 * math.sin(now * 0.35 + p.X * 0.01)
		local turn = CFrame.Angles(
			math.sin(wave) * plant.strength * gust,
			0,
			math.cos(wave * 0.8) * plant.strength * gust
		)
		local around = plant.pivotFrame * turn * plant.pivotInverse
		for _, item in plant.parts do
			if item.part.Parent then
				table.insert(parts, item.part)
				table.insert(frames, around * item.base)
			end
		end
	end
end

function VegetationController.start()
	if not OLD_PLANTS then
		return
	end
	local light = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	local budget = if light then MOBILE else DESKTOP
	root = Instance.new("Folder")
	root.Name = "Vegetation"
	root.Parent = Workspace
	task.spawn(function()
		local ticks = 0
		while true do
			local camera = Workspace.CurrentCamera
			if camera then
				refresh(camera.Focus.Position, budget)
				ticks += 1
				if ticks % 5 == 0 then
					pickMoving(camera.CFrame.Position, budget)
				end
			end
			task.wait(0.1)
		end
	end)
end

return VegetationController
