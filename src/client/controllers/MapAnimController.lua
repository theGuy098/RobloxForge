--!strict
-- La carte vit : moulin, lanternes, bannières, ponts, feuilles, oiseaux, lucioles et papillons.
-- Purement local, une seule boucle, seulement près de la caméra. Les particules (fumée des cheminées,
-- jet de la fontaine) sont dans AmbientParticlesController, qui les compte dans le plafond de VfxPool.

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local BridgeAnimator = require(script.Parent.BridgeAnimator)
local VegetationController = require(script.Parent.VegetationController)
local ServerConfig =
	require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").data.ServerConfig)
local VentController = require(script.Parent.VentController)
local ContinentData = require(ReplicatedStorage:WaitForChild("Shared").data.ContinentData)
local WorldPlaces = require(ReplicatedStorage:WaitForChild("Shared").logic.WorldPlaces)

local REFRESH = 0.5
-- Pétales près du départ, feuilles tendres ailleurs.
local PETAL_COLORS = {
	Color3.fromRGB(255, 190, 210),
	Color3.fromRGB(255, 218, 228),
	Color3.fromRGB(250, 170, 198),
}
local LEAF_COLORS = {
	Color3.fromRGB(176, 208, 104),
	Color3.fromRGB(226, 196, 100),
	Color3.fromRGB(140, 190, 96),
}
local WING_COLORS = {
	Color3.fromRGB(242, 182, 64),
	Color3.fromRGB(120, 176, 232),
	Color3.fromRGB(236, 236, 226),
}

-- light / lightChecked : PointLight d'une lanterne, résolu une fois puis mis en cache.
type Item = {
	base: CFrame,
	phase: number,
	light: PointLight?,
	lightChecked: boolean,
}
type Kind = {
	tag: string,
	range: number,
	desktop: number,
	mobile: number,
	active: { [BasePart]: Item },
}
type Critter = { parts: { BasePart }, position: Vector3, home: Vector3, phase: number }

local function kind(tag: string, range: number, desktop: number, mobile: number): Kind
	return { tag = tag, range = range, desktop = desktop, mobile = mobile, active = {} }
end

local windmill = kind("OrreWindmill", 700, 4, 2)
local banner = kind("OrreBanner", 170, 20, 8)
local lamp = kind("OrreLamp", 130, 18, 8)
local water = kind("OrreWater", 120, 2, 1)
local KINDS = { windmill, banner, lamp, water }

local MapAnimController = {}

local frameConnection: RBXScriptConnection? = nil
local critterFolder: Folder? = nil

local random = Random.new()
local leaves: { Critter } = {}
local butterflies: { Critter } = {}
local fireflies: { Critter } = {}
local birds: { Critter } = {}
local floorY = 0
local night = false
-- Mode de monde (WorldPlaces.isContinent), relu à chaque rafraîchissement.
local continent = false
local flockAt = 0
-- Dernière recherche des objets animés : d'où, et quand.
local scanEye: Vector3? = nil
local scannedAt = 0
local flockStart = Vector3.zero
local flockVelocity = Vector3.zero

-- Listes réutilisées à chaque image pour BulkMoveTo (vidées avec table.clear).
local movedParts: { BasePart } = {}
local movedFrames: { CFrame } = {}
local HIDDEN = CFrame.new(0, -1000, 0)
local WING_SIDES = { -1, 1 }

local function move(part: BasePart, frame: CFrame)
	table.insert(movedParts, part)
	table.insert(movedFrames, frame)
end

local function release(of: Kind, part: BasePart, item: Item)
	if of == banner or of == windmill or of == water then
		part.CFrame = item.base
	end
	of.active[part] = nil
end

-- Garde actives les pièces étiquetées les plus proches, dans la limite du budget.
local function pickNearest(of: Kind, eye: Vector3, light: boolean)
	local near: { { part: BasePart, distance: number } } = {}
	for _, instance in CollectionService:GetTagged(of.tag) do
		if instance:IsA("BasePart") and instance:IsDescendantOf(Workspace) then
			local distance = (instance.Position - eye).Magnitude
			if distance < of.range then
				table.insert(near, { part = instance, distance = distance })
			end
		end
	end
	table.sort(near, function(a, b)
		return a.distance < b.distance
	end)
	local keep: { [BasePart]: boolean } = {}
	for i = 1, math.min(#near, if light then of.mobile else of.desktop) do
		local part = near[i].part
		keep[part] = true
		if of.active[part] == nil then
			of.active[part] = {
				base = part.CFrame,
				phase = random:NextNumber(0, 100),
				light = nil,
				lightChecked = false,
			}
		end
	end
	for part, item in of.active do
		if not keep[part] then
			release(of, part, item)
		elseif item.light == nil then
			item.lightChecked = false -- une lumière ajoutée plus tard sera retrouvée
		end
	end
end

local function piece(folder: Instance, size: Vector3, color: Color3): Part
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Size = size
	part.Color = color
	part.CFrame = CFrame.new(0, -1000, 0)
	part.Parent = folder
	return part
end

local function createCritters(light: boolean)
	local folder = Instance.new("Folder")
	folder.Name = "VieAmbiante"
	folder.Parent = Workspace
	critterFolder = folder
	local function add(list: { Critter }, parts: { BasePart })
		table.insert(list, {
			parts = parts,
			position = Vector3.new(0, -1000, 0),
			home = Vector3.new(0, -1000, 0),
			phase = random:NextNumber(0, 100),
		})
	end
	for i = 1, if light then 5 else 12 do
		add(leaves, { piece(folder, Vector3.new(0.4, 0.05, 0.3), PETAL_COLORS[1 + i % 3]) })
	end
	for i = 1, if light then 3 else 6 do
		local size, color = Vector3.new(0.45, 0.05, 0.5), WING_COLORS[1 + i % 3]
		add(butterflies, { piece(folder, size, color), piece(folder, size, color) })
	end
	for _ = 1, if light then 10 else 22 do
		local firefly = piece(folder, Vector3.new(0.22, 0.22, 0.22), Color3.fromRGB(214, 255, 120))
		firefly.Material = Enum.Material.Neon
		add(fireflies, { firefly })
	end
	for _ = 1, if light then 3 else 6 do
		local size, color = Vector3.new(1.6, 0.12, 0.7), Color3.fromRGB(46, 44, 48)
		add(birds, { piece(folder, size, color), piece(folder, size, color) })
	end
end

local function around(center: Vector3, radius: number, low: number, high: number): Vector3
	return Vector3.new(
		center.X + random:NextNumber(-radius, radius),
		floorY + random:NextNumber(low, high),
		center.Z + random:NextNumber(-radius, radius)
	)
end

local function updateFloor(center: Vector3)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { Workspace.Terrain }
	local hit = Workspace:Raycast(center + Vector3.new(0, 60, 0), Vector3.new(0, -200, 0), params)
	floorY = if hit then hit.Position.Y else center.Y - 5
end

local function startFlock(center: Vector3, now: number)
	local angle = random:NextNumber(0, math.pi * 2)
	local direction = Vector3.new(math.cos(angle), 0, math.sin(angle))
	flockVelocity = direction * 28
	flockStart = center - direction * 220 + Vector3.new(0, random:NextNumber(45, 75), 0)
	flockAt = now
end

local function hide(critter: Critter)
	for _, part in critter.parts do
		if part.Position.Y > -900 then
			move(part, HIDDEN)
		end
	end
end

local function flap(critter: Critter, frame: CFrame, angle: number, half: number)
	for i, side in WING_SIDES do
		local wing = CFrame.Angles(0, 0, side * angle) * CFrame.new(side * half, 0, 0)
		move(critter.parts[i], frame * wing)
	end
end

local function far(critter: Critter, center: Vector3): boolean
	local offset = critter.home - center
	return offset.X * offset.X + offset.Z * offset.Z > 55 * 55
end

local function stepCritters(center: Vector3, now: number, dt: number)
	-- Monde local : toute la place est « le départ ». Continent : seulement le carré de départ.
	local home = true
	if continent then
		local start = ContinentData.start
		local half = ContinentData.startHalfSize
		home = math.abs(center.X - start.x) < half and math.abs(center.Z - start.z) < half
	end
	for i, leaf in leaves do
		-- En haute montagne, rien ne tombe ; loin du départ, deux fois moins.
		if center.Y > 300 or (not home and i % 2 == 0) then
			hide(leaf)
			continue
		end
		if far(leaf, center) or leaf.position.Y < floorY then
			leaf.home = around(center, 45, 6, 24)
			leaf.position = leaf.home
			leaf.parts[1].Color = (if home then PETAL_COLORS else LEAF_COLORS)[1 + i % 3]
		end
		local t = now + leaf.phase
		leaf.position += Vector3.new(math.sin(t * 0.8) * 1.1 + 0.6, -0.9, math.cos(t * 0.6)) * dt
		local tumble = CFrame.Angles(math.sin(t * 1.2), t * 0.4, math.cos(t))
		move(leaf.parts[1], CFrame.new(leaf.position) * tumble)
	end
	for _, butterfly in butterflies do
		if night then
			hide(butterfly)
			continue
		end
		if far(butterfly, center) then
			butterfly.home = around(center, 35, 1.5, 3.5)
		end
		local t = now * 0.6 + butterfly.phase
		local position = butterfly.home
			+ Vector3.new(math.sin(t) * 5, math.sin(t * 3.1) * 0.8, math.cos(t * 0.7) * 5)
		local heading = math.atan2(-math.cos(t) * 5, math.sin(t * 0.7) * 3.5)
		local frame = CFrame.new(position) * CFrame.Angles(0, heading, 0)
		flap(butterfly, frame, math.sin(now * 16 + butterfly.phase) * 1.1, 0.24)
	end
	for _, firefly in fireflies do
		if not night then
			hide(firefly)
			continue
		end
		if far(firefly, center) then
			firefly.home = around(center, 35, 1, 6)
		end
		local t = now + firefly.phase
		local drift = Vector3.new(math.sin(t * 0.7) * 3, math.sin(t * 1.1), math.cos(t * 0.5) * 3)
		move(firefly.parts[1], CFrame.new(firefly.home + drift))
		firefly.parts[1].Transparency = math.max(0, math.sin(t * 2.3))
	end
	-- Un vol d'oiseaux toutes les 35 secondes, qui traverse le ciel.
	if now - flockAt > 35 then
		startFlock(center, now)
	end
	local age = now - flockAt
	for i, bird in birds do
		if night or age > 16 then
			hide(bird)
			continue
		end
		local rank = math.ceil((i - 1) / 2)
		local side = if i % 2 == 0 then 1 else -1
		local position = flockStart + flockVelocity * age
		local frame = CFrame.lookAt(position, position + flockVelocity)
			* CFrame.new(side * rank * 6, math.sin(now * 2 + i), rank * 6)
		flap(bird, frame, math.sin(now * 7 + bird.phase) * 0.7, 0.8)
	end
end

local function stepMap(now: number)
	for part, item in windmill.active do
		move(part, item.base * CFrame.Angles(0, 0, (now * 0.5) % (math.pi * 2)))
	end
	for part, item in banner.active do
		-- Le tissu pivote autour de son bord haut.
		local half = part.Size.Y / 2
		local t = now * 1.8 + item.phase
		local swing = math.sin(t) * 0.12 + math.sin(t * 2.7) * 0.05
		local sway = CFrame.Angles(swing, math.sin(t * 0.7) * 0.08, 0)
		move(part, item.base * CFrame.new(0, half, 0) * sway * CFrame.new(0, -half, 0))
	end
	for part, item in water.active do
		move(part, item.base + Vector3.new(0, math.sin(now * 2.2 + item.phase) * 0.08, 0))
	end
	local base = if night then 2.4 else 0.5
	local amplitude = if night then 1.4 else 0.2
	for part, item in lamp.active do
		local light = item.light
		if light ~= nil and light.Parent == nil then
			-- Lumière détruite : on la cherche à nouveau.
			light = nil
			item.light = nil
			item.lightChecked = false
		end
		if light == nil and not item.lightChecked then
			item.lightChecked = true
			light = part:FindFirstChildOfClass("PointLight")
			item.light = light
		end
		if light then
			light.Brightness = base + math.noise(now * 7, item.phase) * amplitude
		end
	end
end

function MapAnimController.start()
	local light = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	-- Insectes, oiseaux et plantes en formes simples : ancien monde seulement. La faune de la refonte a ses modèles.
	if ServerConfig.profiles[ServerConfig.profile].oldWorld then
		createCritters(light)
	end
	VegetationController.start()
	local elapsed = REFRESH
	scanEye = nil
	flockAt = os.clock() - 20
	frameConnection = RunService.PreRender:Connect(function(delta: number)
		local camera = Workspace.CurrentCamera
		if camera == nil then
			return
		end
		local center = camera.Focus.Position
		local now = os.clock()
		elapsed += delta
		if elapsed >= REFRESH then
			elapsed = 0
			local hour = Lighting.ClockTime
			night = hour < 6 or hour > 18.5
			continent = WorldPlaces.isContinent(Workspace:FindFirstChild("World"))
			local eye = camera.CFrame.Position
			-- À l'arrêt les plus proches restent les mêmes : relus toutes les deux secondes (arrivées par streaming).
			if scanEye == nil or (eye - scanEye).Magnitude > 4 or now - scannedAt >= 2 then
				scanEye, scannedAt = eye, now
				for _, of in KINDS do
					pickNearest(of, eye, light)
				end
				BridgeAnimator.refresh(eye)
			end
			updateFloor(center)
		end
		table.clear(movedParts)
		table.clear(movedFrames)
		stepMap(now)
		stepCritters(center, now, math.min(delta, 0.1))
		VentController.step(Workspace:GetServerTimeNow(), camera.CFrame)
		VegetationController.step(now, movedParts, movedFrames, camera.CFrame.Position)
		-- Enum.BulkMoveMode n'a pas de valeur « None » (FireAllEvents / FireCFrameChanged
		-- seulement) : FireCFrameChanged est déjà le mode le plus léger.
		if #movedParts > 0 then
			Workspace:BulkMoveTo(movedParts, movedFrames, Enum.BulkMoveMode.FireCFrameChanged)
		end
		BridgeAnimator.step()
	end)
end

-- Arrêt : plus de boucle, pièces rendues à leur place, pièces de vie ambiante détruites.
function MapAnimController.stop()
	if frameConnection ~= nil then
		frameConnection:Disconnect()
		frameConnection = nil
	end
	for _, of in KINDS do
		for part, item in of.active do
			release(of, part, item)
		end
	end
	for _, list in { leaves, butterflies, fireflies, birds } do
		table.clear(list)
	end
	if critterFolder ~= nil then
		critterFolder:Destroy()
		critterFolder = nil
	end
end

return MapAnimController
