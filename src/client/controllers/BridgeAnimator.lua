--!strict
-- Pierres des ponts : elles volent et s'assemblent une à une avec une lueur chaude.
-- Appelé par la boucle de MapAnimController. Les pierres n'existent que près de la caméra.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local BridgeGeometry = require(ReplicatedStorage:WaitForChild("Shared").logic.BridgeGeometry)

local TAG = "OrreBridge"
local SHOW_RANGE = 500
local GLOW_SECONDS = 0.8
local GLOW = Color3.fromRGB(255, 214, 140)
local LANTERN = Color3.fromRGB(255, 176, 82)
local COLORS: { [string]: Color3 } = {
	pier = Color3.fromRGB(104, 98, 90),
	arch = Color3.fromRGB(150, 138, 120),
	fill = Color3.fromRGB(118, 108, 96),
	deck = Color3.fromRGB(128, 104, 88),
	rail = Color3.fromRGB(142, 132, 116),
	post = Color3.fromRGB(156, 146, 128),
	lantern = LANTERN,
}

type Piece = {
	stone: BridgeGeometry.Stone,
	part: Part,
	light: PointLight?,
	color: Color3,
	material: Enum.Material,
	state: string,
}

type View = {
	spec: BridgeGeometry.Spec,
	frame: CFrame,
	folder: Folder,
	pieces: { Piece },
	settled: string,
}

local BridgeAnimator = {}

local views: { [Instance]: View } = {}

local function number(model: Instance, name: string): number
	local value = model:GetAttribute(name)
	return if type(value) == "number" then value else 0
end

local function createPiece(stone: BridgeGeometry.Stone, index: number): Piece
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Size = Vector3.new(stone.sx, stone.sy, stone.sz)
	part.CastShadow = stone.kind == "arch" or stone.kind == "pier" or stone.kind == "post"
	local color = COLORS[stone.kind]
	local material = Enum.Material.Slate
	local light: PointLight? = nil
	if stone.kind == "lantern" then
		material = Enum.Material.Neon
		local lamp = Instance.new("PointLight")
		lamp.Color = LANTERN
		lamp.Range = 22
		lamp.Brightness = 2
		lamp.Enabled = false
		lamp.Parent = part
		light = lamp
	else
		-- Nuances d'une pierre à l'autre.
		local shade = ((index * 37) % 9 - 4) / 40
		color = color:Lerp(
			if shade > 0 then Color3.new(1, 1, 1) else Color3.new(0, 0, 0),
			math.abs(shade)
		)
		if stone.kind == "deck" then
			material = Enum.Material.Cobblestone
		end
	end
	return {
		stone = stone,
		part = part,
		light = light,
		color = color,
		material = material,
		state = "hidden",
	}
end

local function createView(origin: Vector3, target: Vector3, model: Instance): View
	local spec: BridgeGeometry.Spec = {
		length = (target - origin).Magnitude,
		width = number(model, "Width"),
		startY = number(model, "StartY"),
		endY = number(model, "EndY"),
		rise = number(model, "Rise"),
	}
	local folder = Instance.new("Folder")
	folder.Name = "PierresDuPont"
	folder.Parent = Workspace
	local pieces: { Piece } = {}
	for i, stone in BridgeGeometry.stones(spec) do
		table.insert(pieces, createPiece(stone, i))
	end
	return {
		spec = spec,
		frame = CFrame.lookAt(origin, target),
		folder = folder,
		pieces = pieces,
		settled = "",
	}
end

local function animate(view: View, model: Instance, now: number)
	local startA, startB = number(model, "StartA"), number(model, "StartB")
	local fall = number(model, "FallTime")
	local key = `{startA}:{startB}:{fall}`
	if view.settled == key then
		return
	end
	local building = startA > 0 or startB > 0
	local moving = false
	local parts: { BasePart } = {}
	local frames: { CFrame } = {}
	for i, piece in view.pieces do
		local stone = piece.stone
		local p, age = 0, math.huge
		if building then
			local arrival =
				BridgeGeometry.arrival(view.spec, stone.s, stone.kind, startA, startB) :: number
			p = BridgeGeometry.progress(now, arrival)
			age = now - arrival
			moving = moving or age < GLOW_SECONDS
		elseif fall > 0 then
			p = BridgeGeometry.dismantle(view.spec, stone.s, stone.kind, now, fall)
			moving = moving or p > 0
		end
		local state = "placed"
		if p <= 0 then
			state = "hidden"
		elseif p < 1 or (building and age < GLOW_SECONDS * 0.4) then
			state = "glow"
		elseif building and age < GLOW_SECONDS then
			state = "cooling"
		end
		local part = piece.part
		local changed = state ~= piece.state
		if changed then
			piece.state = state
			part.Parent = if state == "hidden" then nil else view.folder
			part.Material = if state == "glow" then Enum.Material.Neon else piece.material
			part.Color = if state == "glow" then GLOW else piece.color
			if piece.light then
				piece.light.Enabled = state == "placed" or state == "cooling"
			end
		end
		if state == "cooling" then
			local t = math.clamp((age / GLOW_SECONDS - 0.4) / 0.6, 0, 1)
			part.Color = GLOW:Lerp(piece.color, t)
		end
		if state == "glow" or (changed and state ~= "hidden") then
			local l, y, s, spin = BridgeGeometry.flightOffset(i, p)
			table.insert(parts, part)
			table.insert(
				frames,
				view.frame
					* CFrame.new(stone.l + l, stone.y + y, -(stone.s + s))
					* CFrame.Angles(stone.pitch + spin, spin * 0.7, spin * 0.4)
			)
		end
	end
	if #parts > 0 then
		Workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
	if not moving then
		view.settled = key
	end
end

local function destroy(model: Instance)
	local view = views[model]
	if view then
		for _, piece in view.pieces do
			piece.part:Destroy()
		end
		view.folder:Destroy()
		views[model] = nil
	end
end

-- Crée ou retire les pierres selon la distance (appelé deux fois par seconde).
function BridgeAnimator.refresh(eye: Vector3)
	for model in views do
		if model.Parent == nil then
			destroy(model)
		end
	end
	for _, model in CollectionService:GetTagged(TAG) do
		local origin = model:GetAttribute("Origin")
		local target = model:GetAttribute("Target")
		if typeof(origin) == "Vector3" and typeof(target) == "Vector3" then
			local middle = (origin + target) / 2
			local distance = Vector3.new(eye.X - middle.X, 0, eye.Z - middle.Z).Magnitude
			if distance < SHOW_RANGE and views[model] == nil then
				views[model] = createView(origin, target, model)
			elseif distance > SHOW_RANGE + 80 then
				destroy(model)
			end
		end
	end
end

function BridgeAnimator.step()
	local now = Workspace:GetServerTimeNow()
	for model, view in views do
		animate(view, model, now)
	end
end

return BridgeAnimator
