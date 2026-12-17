--!strict
-- Décor du dessus du plateau central : champs et villages, rampes en lacets (garde-corps, lanternes,
-- petit sanctuaire au sommet) et corniches de la falaise. Tout est construit à l'approche des joueurs
-- et effacé quand ils s'éloignent, comme HighVillageService. Le relief et les plans sont déterministes.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ContinentData = require(Shared.data.ContinentData)
local PlateauData = require(Shared.data.PlateauData)
local PlateauPlan = require(Shared.logic.PlateauPlan)
local CliffLedges = require(Shared.logic.CliffLedges)
local TerrainService = require(script.Parent.TerrainService)

local LEDGE_LOAD, LEDGE_UNLOAD = 420, 600
local RAMP_LOAD, RAMP_UNLOAD = 300, 450
local POST_SPACING = 12 -- garde-corps des rampes : un poteau tous les 12 studs
local FENCE_SPACING = 4
local MAX_LEDGE_PARTS = 200 -- par tranche de falaise
local POST_LOAD_EXTRA, POST_UNLOAD_EXTRA = 700, 1100 -- villages : au-delà du rayon du village

local WOOD = Color3.fromRGB(122, 86, 58)
local BEAM = Color3.fromRGB(94, 64, 44)
local STONE = Color3.fromRGB(176, 168, 156)
local ROCK = Color3.fromRGB(128, 124, 118)
local GLASS = Color3.fromRGB(255, 218, 140)
local WALLS = { Color3.fromRGB(248, 238, 214), Color3.fromRGB(238, 226, 206) }
local ROOFS = {
	Color3.fromRGB(206, 98, 78),
	Color3.fromRGB(72, 142, 150),
	Color3.fromRGB(224, 142, 82),
	Color3.fromRGB(112, 120, 176),
}
local BARN = Color3.fromRGB(170, 60, 52)
local CROP_COLORS = {
	ble = { Color3.fromRGB(226, 184, 86), Color3.fromRGB(212, 168, 70) },
	vert = { Color3.fromRGB(96, 164, 70), Color3.fromRGB(84, 150, 62) },
	labour = { Color3.fromRGB(124, 90, 62), Color3.fromRGB(106, 76, 52) },
}
local SOIL = Color3.fromRGB(116, 92, 60)

local PlateauService = {}

local relief = {
	sample = function(x: number, z: number): number
		return TerrainService.sample(x, z)
	end,
}

-- Hauteur de la surface affichée (le terrain lisse est 2 studs au-dessus du calcul).
local function ground(x: number, z: number): number
	return (TerrainService.sample(x, z)) + ContinentData.groundOffset
end

-- Repère d'un bâtiment : façade (-Z local) tournée vers `facing` (angle atan2 en x,z).
local function facingFrame(x: number, y: number, z: number, facing: number): CFrame
	return CFrame.new(x, y, z) * CFrame.Angles(0, -facing - math.pi / 2, 0)
end

-- Repère d'un champ : axe X le long de la largeur, comme PlateauPlan.
local function axisFrame(x: number, y: number, z: number, yaw: number): CFrame
	return CFrame.new(x, y, z) * CFrame.Angles(0, -yaw, 0)
end

local function piece(
	parent: Instance,
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	material: Enum.Material,
	shape: Enum.PartType?
): Part
	local part = Instance.new("Part")
	part.Anchored = true
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = material
	if shape then
		part.Shape = shape
	end
	part.CastShadow = false
	part.Parent = parent
	return part
end

local function lantern(parent: Instance, cframe: CFrame)
	local lamp = piece(parent, Vector3.new(0.9, 1.1, 0.9), cframe, GLASS, Enum.Material.Neon)
	lamp.CanCollide = false
	local light = Instance.new("PointLight")
	light.Color = GLASS
	light.Range = 14
	light.Brightness = 0.6
	light.Parent = lamp
	CollectionService:AddTag(lamp, "OrreLamp")
end

-- Pose un segment (rail ou tronçon de chemin) du point a au point b, à la hauteur voulue.
local function beam(
	parent: Instance,
	ax: number,
	ay: number,
	az: number,
	bx: number,
	by: number,
	bz: number,
	thick: number,
	color: Color3,
	material: Enum.Material
)
	local a = Vector3.new(ax, ay, az)
	local b = Vector3.new(bx, by, bz)
	local length = (b - a).Magnitude
	if length < 0.1 then
		return
	end
	local frame = CFrame.lookAt((a + b) / 2, b)
	piece(parent, Vector3.new(thick, thick, length), frame, color, material)
end

-- Maison (ou grange) : murs, toit à deux pans, porte, fenêtre, cheminée, lanterne.
local function house(
	parent: Instance,
	x: number,
	z: number,
	facing: number,
	w: number,
	d: number,
	barn: boolean,
	seed: number
)
	local y = ground(x, z)
	local base = facingFrame(x, y, z, facing)
	local wall = if barn then BARN else WALLS[(seed % #WALLS) + 1]
	local roof = ROOFS[(seed % #ROOFS) + 1]
	local h = if barn then 9 else 8
	piece(
		parent,
		Vector3.new(w + 1, 0.6, d + 1),
		base * CFrame.new(0, 0.3, 0),
		STONE,
		Enum.Material.Cobblestone
	)
	piece(
		parent,
		Vector3.new(w, h, d),
		base * CFrame.new(0, h / 2 + 0.3, 0),
		wall,
		Enum.Material.SmoothPlastic
	)
	for _, side in { -1, 1 } do
		local tilt = -side * (if barn then 0.7 else 0.55)
		piece(
			parent,
			Vector3.new(w + 2, 0.6, d / 2 + 2),
			base * CFrame.new(0, h + 1.8, side * d / 4) * CFrame.Angles(tilt, 0, 0),
			roof,
			Enum.Material.SmoothPlastic
		)
	end
	if barn then
		piece(
			parent,
			Vector3.new(5, 6.5, 0.4),
			base * CFrame.new(0, 3.5, -d / 2 - 0.1),
			BEAM,
			Enum.Material.WoodPlanks
		)
	else
		piece(
			parent,
			Vector3.new(1.8, 3.4, 0.4),
			base * CFrame.new(0, 2, -d / 2 - 0.1),
			WOOD,
			Enum.Material.WoodPlanks
		)
		for _, sx in { -1, 1 } do
			piece(
				parent,
				Vector3.new(2, 2, 0.3),
				base * CFrame.new(sx * w * 0.3, 5.6, -d / 2 - 0.1),
				GLASS,
				Enum.Material.Glass
			)
		end
		piece(
			parent,
			Vector3.new(2, 6, 2),
			base * CFrame.new(w * 0.25, h + 4, d * 0.15),
			STONE,
			Enum.Material.Brick
		)
	end
	lantern(parent, base * CFrame.new(2.4, 5.4, -d / 2 - 0.6))
end

local function well(parent: Instance, x: number, z: number)
	local y = ground(x, z)
	piece(
		parent,
		Vector3.new(1.6, 5, 5),
		CFrame.new(x, y + 0.8, z) * CFrame.Angles(0, 0, math.pi / 2),
		STONE,
		Enum.Material.Cobblestone,
		Enum.PartType.Cylinder
	)
	for _, sx in { -1, 1 } do
		piece(
			parent,
			Vector3.new(0.6, 6, 0.6),
			CFrame.new(x + sx * 2.2, y + 3.5, z),
			BEAM,
			Enum.Material.Wood
		)
	end
	piece(
		parent,
		Vector3.new(6.5, 0.6, 4.5),
		CFrame.new(x, y + 6.6, z),
		ROOFS[1],
		Enum.Material.SmoothPlastic
	)
	lantern(parent, CFrame.new(x, y + 5.6, z))
end

local function stall(parent: Instance, x: number, z: number, facing: number, seed: number)
	local y = ground(x, z)
	local base = facingFrame(x, y, z, facing)
	piece(
		parent,
		Vector3.new(6, 2.4, 3),
		base * CFrame.new(0, 1.4, 0),
		WOOD,
		Enum.Material.WoodPlanks
	)
	for _, sx in { -1, 1 } do
		piece(
			parent,
			Vector3.new(0.4, 4.5, 0.4),
			base * CFrame.new(sx * 3, 2.9, -1.4),
			BEAM,
			Enum.Material.Wood
		)
	end
	piece(
		parent,
		Vector3.new(7, 0.4, 5),
		base * CFrame.new(0, 5.2, -0.4),
		ROOFS[(seed % #ROOFS) + 1],
		Enum.Material.Fabric
	)
end

local function scarecrow(parent: Instance, x: number, z: number, yaw: number)
	local y = ground(x, z)
	local base = axisFrame(x, y, z, yaw)
	piece(parent, Vector3.new(0.4, 6, 0.4), base * CFrame.new(0, 3, 0), BEAM, Enum.Material.Wood)
	piece(
		parent,
		Vector3.new(5, 0.35, 0.35),
		base * CFrame.new(0, 4.6, 0),
		BEAM,
		Enum.Material.Wood
	)
	piece(
		parent,
		Vector3.new(1.2, 1.2, 1.2),
		base * CFrame.new(0, 6.4, 0),
		Color3.fromRGB(230, 200, 130),
		Enum.Material.Fabric,
		Enum.PartType.Ball
	)
	piece(
		parent,
		Vector3.new(1.8, 0.3, 1.8),
		base * CFrame.new(0, 7.1, 0),
		Color3.fromRGB(70, 56, 44),
		Enum.Material.Fabric
	)
end

local function haystack(parent: Instance, x: number, z: number)
	local y = ground(x, z)
	piece(
		parent,
		Vector3.new(6, 4.5, 6),
		CFrame.new(x, y + 2.2, z),
		Color3.fromRGB(222, 186, 96),
		Enum.Material.Grass,
		Enum.PartType.Ball
	)
end

local function windmill(parent: Instance, x: number, z: number, facing: number)
	local y = ground(x, z)
	local base = facingFrame(x, y, z, facing)
	piece(
		parent,
		Vector3.new(9, 6, 6),
		base * CFrame.new(0, 4.5, 0) * CFrame.Angles(0, 0, math.pi / 2),
		STONE,
		Enum.Material.Brick,
		Enum.PartType.Cylinder
	)
	local hub = base * CFrame.new(0, 10.5, -3.6)
	piece(parent, Vector3.new(1.2, 1.2, 1.2), hub, BEAM, Enum.Material.Wood, Enum.PartType.Ball)
	for i = 0, 3 do
		piece(
			parent,
			Vector3.new(0.4, 10, 1.1),
			hub * CFrame.Angles(0, 0, i * math.pi / 2) * CFrame.new(0, 5, -0.2),
			WALLS[1],
			Enum.Material.Fabric
		)
	end
end

-- Champ : plaque de terre, rangées de culture (alternées), enclos posé par le plan.
local function field(parent: Instance, item: any)
	local samples = 0
	local total = 0
	for _, p in PlateauPlan.corners(item.x, item.z, item.yaw, item.w, item.d) do
		total += ground(p[1], p[2])
		samples += 1
	end
	local y = total / samples
	local base = axisFrame(item.x, y, item.z, item.yaw)
	piece(
		parent,
		Vector3.new(item.w, 0.8, item.d),
		base * CFrame.new(0, -0.2, 0),
		SOIL,
		Enum.Material.Ground
	)
	local rows = 6
	local strip = item.d / rows
	local colors = CROP_COLORS[item.crop] or CROP_COLORS.ble
	for i = 1, rows do
		local z = -item.d / 2 + (i - 0.5) * strip
		local color = colors[(i % 2) + 1]
		local material = if item.crop == "labour" then Enum.Material.Ground else Enum.Material.Grass
		piece(
			parent,
			Vector3.new(item.w - 1, 0.5, strip - 0.8),
			base * CFrame.new(0, 0.5, z),
			color,
			material
		)
	end
end

local function fence(parent: Instance, s: any)
	local ax, az, bx, bz = s.x1, s.z1, s.x2, s.z2
	local length = math.sqrt((bx - ax) ^ 2 + (bz - az) ^ 2)
	if length < 1 then
		return
	end
	local steps = math.max(1, math.floor(length / FENCE_SPACING))
	for i = 0, steps do
		local t = i / steps
		local x, z = ax + (bx - ax) * t, az + (bz - az) * t
		local y = ground(x, z)
		piece(
			parent,
			Vector3.new(0.4, 2.6, 0.4),
			CFrame.new(x, y + 1.3, z),
			WOOD,
			Enum.Material.Wood
		)
	end
	for i = 0, steps - 1 do
		local t0, t1 = i / steps, (i + 1) / steps
		local x0, z0 = ax + (bx - ax) * t0, az + (bz - az) * t0
		local x1, z1 = ax + (bx - ax) * t1, az + (bz - az) * t1
		local y0, y1 = ground(x0, z0), ground(x1, z1)
		beam(parent, x0, y0 + 2, z0, x1, y1 + 2, z1, 0.25, WOOD, Enum.Material.Wood)
		beam(parent, x0, y0 + 1, z0, x1, y1 + 1, z1, 0.25, WOOD, Enum.Material.Wood)
	end
end

local function path(parent: Instance, s: any)
	local ax, az, bx, bz = s.x1, s.z1, s.x2, s.z2
	local length = math.sqrt((bx - ax) ^ 2 + (bz - az) ^ 2)
	if length < 1 then
		return
	end
	local mx, mz = (ax + bx) / 2, (az + bz) / 2
	local frame = CFrame.lookAt(
		Vector3.new(mx, ground(mx, mz) + 0.1, mz),
		Vector3.new(bx, ground(bx, bz) + 0.1, bz)
	)
	piece(parent, Vector3.new(3, 0.3, length), frame, STONE, Enum.Material.Cobblestone)
end

-- Village : champs, enclos, bâtiments (grange, moulin, puits, étals, maisons), chemins.
local function buildVillage(plan: any, parent: Instance)
	local fields = Instance.new("Model")
	fields.Name = "Champs"
	fields.Parent = parent
	for _, item in plan.fields do
		field(fields, item)
	end
	local fences = Instance.new("Model")
	fences.Name = "Enclos"
	fences.Parent = parent
	for _, s in plan.fences do
		fence(fences, s)
	end
	local paths = Instance.new("Model")
	paths.Name = "Chemins"
	paths.Parent = parent
	for _, s in plan.paths do
		path(paths, s)
	end
	for i, item in plan.buildings do
		local seed = math.floor(item.x * 31 + item.z) % 97 + i
		if item.kind == "maison" then
			house(parent, item.x, item.z, item.yaw, item.w, item.d, false, seed)
		elseif item.kind == "grange" then
			house(parent, item.x, item.z, item.yaw, item.w, item.d, true, seed)
		elseif item.kind == "moulin" then
			windmill(parent, item.x, item.z, item.yaw)
		elseif item.kind == "puits" then
			well(parent, item.x, item.z)
		elseif item.kind == "etal" then
			stall(parent, item.x, item.z, item.yaw, seed)
		elseif item.kind == "epouvantail" then
			scarecrow(parent, item.x, item.z, item.yaw)
		elseif item.kind == "meule" then
			haystack(parent, item.x, item.z)
		end
	end
end

-- Corniche : rocher en saillie sur la falaise, à la hauteur de marche donnée par CliffLedges.
local function ledgeRock(parent: Instance, ledge: any)
	local h = ledge.size[2]
	local d = ledge.size[3]
	local ux, uz = ledge.x / ledge.r, ledge.z / ledge.r
	local cx = ledge.x + ux * (d / 2 - 0.5)
	local cz = ledge.z + uz * (d / 2 - 0.5)
	-- Dessus de la corniche à ~1,5 stud au-dessus de la surface affichée ; le bas s'enfonce dans la roche.
	local cy = ledge.y + 2.5 - h / 2
	piece(
		parent,
		Vector3.new(ledge.size[1], h, d),
		CFrame.new(cx, cy, cz) * CFrame.Angles(0, math.pi / 2 - math.rad(ledge.rot), 0),
		ROCK,
		Enum.Material.Rock
	)
end

-- Tranche de falaise : au plus MAX_LEDGE_PARTS corniches.
local function buildLedges(slice: number, parent: Instance)
	local count = 0
	for _, ledge in CliffLedges.slice(relief, slice) do
		if count >= MAX_LEDGE_PARTS then
			break
		end
		ledgeRock(parent, ledge)
		count += 1
	end
end

-- Un segment de rampe : garde-corps de part et d'autre, lanterne à chaque lacet.
local function buildRampSegment(ramp: any, i: number, parent: Instance)
	local a, b = ramp.points[i], ramp.points[i + 1]
	local dx, dz = b[1] - a[1], b[2] - a[2]
	local length = math.sqrt(dx * dx + dz * dz)
	if length < 1 then
		return
	end
	local tx, tz = dx / length, dz / length
	local lx, lz = -tz, tx
	local half = ramp.width / 2 + 1.2
	for _, side in { -1, 1 } do
		local s = 0
		while s <= length do
			local t = s / length
			local x = a[1] + dx * t + lx * side * half
			local z = a[2] + dz * t + lz * side * half
			local y = a[3] + (b[3] - a[3]) * t + ContinentData.groundOffset
			piece(
				parent,
				Vector3.new(1, 4, 1),
				CFrame.new(x, y + 1.5, z) * CFrame.Angles(0, math.rad(90), 0),
				WOOD,
				Enum.Material.Wood,
				Enum.PartType.Cylinder
			)
			s += POST_SPACING
		end
	end
	-- Lanterne à l'extrémité de chaque segment, côté extérieur.
	local ex = b[1] + lx * half
	local ez = b[2] + lz * half
	if i < #ramp.points - 1 then
		lantern(parent, CFrame.new(ex, b[3] + ContinentData.groundOffset + 5, ez))
	end
end

-- Sanctuaire de pierre au sommet de la rampe (au bord du dessus).
local function buildShrine(ramp: any, parent: Instance)
	local top = ramp.points[#ramp.points - 1]
	local y = top[3] + ContinentData.groundOffset
	local dx, dz =
		top[1] - ramp.points[#ramp.points - 2][1], top[2] - ramp.points[#ramp.points - 2][2]
	local length = math.sqrt(dx * dx + dz * dz)
	local lx, lz = if length > 0 then -dz / length else 0, if length > 0 then dx / length else 1
	local x, z = top[1] + lx * 14, top[2] + lz * 14
	piece(
		parent,
		Vector3.new(5, 0.9, 5),
		CFrame.new(x, y + 0.45, z),
		STONE,
		Enum.Material.Cobblestone
	)
	piece(parent, Vector3.new(1.4, 4, 1.4), CFrame.new(x, y + 2.9, z), STONE, Enum.Material.Slate)
	piece(
		parent,
		Vector3.new(4.2, 0.6, 4.2),
		CFrame.new(x, y + 5.3, z),
		ROOFS[4],
		Enum.Material.SmoothPlastic
	)
	lantern(parent, CFrame.new(x, y + 3.2, z))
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

type Unit = {
	name: string,
	x: number,
	z: number,
	load: number,
	unload: number,
	build: (Instance) -> (),
	model: Instance?,
}

function PlateauService.start()
	local root = Instance.new("Folder")
	root.Name = "PlateauDecor"
	root.Parent = Workspace

	local units: { Unit } = {}
	for _, village in PlateauData.villages do
		local plan = PlateauPlan.village(village)
		table.insert(units, {
			name = village.id,
			x = village.x,
			z = village.z,
			load = village.radius + POST_LOAD_EXTRA,
			unload = village.radius + POST_UNLOAD_EXTRA,
			build = function(parent: Instance)
				buildVillage(plan, parent)
			end,
			model = nil,
		})
	end
	for _, ramp in PlateauData.ramps do
		for i = 1, #ramp.points - 1 do
			local a, b = ramp.points[i], ramp.points[i + 1]
			table.insert(units, {
				name = `{ramp.id}_{i}`,
				x = (a[1] + b[1]) / 2,
				z = (a[2] + b[2]) / 2,
				load = RAMP_LOAD,
				unload = RAMP_UNLOAD,
				build = function(parent: Instance)
					buildRampSegment(ramp, i, parent)
					if i == #ramp.points - 1 then
						buildShrine(ramp, parent)
					end
				end,
				model = nil,
			})
		end
	end
	for s = 0, CliffLedges.sliceCount() - 1 do
		local x, z = CliffLedges.sliceCenter(s)
		table.insert(units, {
			name = `falaise_{s}`,
			x = x,
			z = z,
			load = LEDGE_LOAD,
			unload = LEDGE_UNLOAD,
			build = function(parent: Instance)
				buildLedges(s, parent)
			end,
			model = nil,
		})
	end

	task.spawn(function()
		while true do
			for _, unit in units do
				local distance = distanceToPlayers(unit.x, unit.z)
				if unit.model == nil and distance < unit.load then
					local model = Instance.new("Model")
					model.Name = unit.name
					unit.build(model)
					model.Parent = root
					unit.model = model
					task.wait()
				elseif unit.model ~= nil and distance ~= math.huge and distance > unit.unload then
					unit.model:Destroy()
					unit.model = nil
				end
			end
			task.wait(1.5)
		end
	end)
end

return PlateauService
