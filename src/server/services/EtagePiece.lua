--!strict
-- La pièce visible d'un étage : sol, murs, plafond, repères fixes et meubles du plan. Aucune règle ici.
-- NON VÉRIFIÉ EN STUDIO.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EtageData = require(Shared.data.EtageData)
local HouseData = require(Shared.data.HouseData)
local ServerConfig = require(Shared.data.ServerConfig)
local Textes = require(Shared.data.textes.Etage)
local ProjetsTextes = require(Shared.data.textes.ProjetsGuilde)
local HousePlan = require(Shared.logic.HousePlan)

local WALL = 2
local LAMP_HEIGHT = 7
local FLOOR_COLOR = Color3.fromRGB(122, 86, 56)
local WALL_COLOR = Color3.fromRGB(214, 198, 168)
local DOOR_COLOR = Color3.fromRGB(110, 74, 46)
local BOX_COLOR = Color3.fromRGB(150, 110, 74)

local byId: { [string]: any } = {}
for _, def in HouseData.items do
	byId[def.id] = def
end

local EtagePiece = {}

local function part(
	parent: Instance,
	name: string,
	size: Vector3,
	position: Vector3,
	color: Color3
): Part
	local made = Instance.new("Part")
	made.Name = name
	made.Size = size
	made.Position = position
	made.Color = color
	made.Material = Enum.Material.SmoothPlastic
	made.Anchored = true
	made.Parent = parent
	return made
end

-- Le modèle rangé dans la place, ramené à l'emprise, posé au centre `at` ; sinon une boîte.
local function model(
	parent: Instance,
	entry: { folder: string, name: string }?,
	at: Vector3,
	yaw: number,
	maxX: number,
	maxZ: number,
	tall: number,
	solid: boolean
)
	local root = ReplicatedStorage:FindFirstChild("CarteVisuals")
	local folder = entry and root and root:FindFirstChild(entry.folder)
	local source = folder and folder:FindFirstChild((entry :: any).name)
	if source == nil or not source:IsA("Model") then
		local turned = math.abs(math.sin(yaw)) > 0.5
		local sizeX = if turned then maxZ else maxX
		local sizeZ = if turned then maxX else maxZ
		local box = part(
			parent,
			if entry then entry.name else "meuble",
			Vector3.new(sizeX - 0.2, tall, sizeZ - 0.2),
			at + Vector3.new(0, tall / 2, 0),
			BOX_COLOR
		)
		box.CanCollide = solid
		return
	end
	local copy = source:Clone()
	copy:PivotTo(CFrame.new(copy:GetPivot().Position))
	local _, size = copy:GetBoundingBox()
	copy:ScaleTo(copy:GetScale() * math.min(1, maxX / size.X, maxZ / size.Z))
	local boxFrame, boxSize = copy:GetBoundingBox()
	local offset = copy:GetPivot().Position - (boxFrame.Position - Vector3.new(0, boxSize.Y / 2, 0))
	copy:PivotTo(CFrame.new(at) * CFrame.Angles(0, yaw, 0) * CFrame.new(offset))
	for _, piece in copy:GetDescendants() do
		if piece:IsA("BasePart") then
			piece.Anchored = true
			piece.CanTouch = false
			piece.CanCollide = solid
		end
	end
	copy.Parent = parent
end

local function furniture(parent: Instance, corner: Vector3, tier: any, item: any)
	local def = byId[item.id]
	local w, d = HousePlan.footprint(item.id, item.rot)
	if def == nil or w == nil or d == nil then
		return
	end
	local grid = HouseData.GRID
	local center = corner + Vector3.new((item.x + w / 2) * grid, 0, (item.z + d / 2) * grid)
	local yaw = item.rot * math.pi / 2
	-- Un meuble de mur regarde vers l'intérieur de la pièce.
	if def.placement == "mur" then
		if item.z == 0 then
			yaw = 0
		elseif item.z + d == tier.depth then
			yaw = math.pi
		elseif item.x == 0 then
			yaw = math.pi / 2
		else
			yaw = -math.pi / 2
		end
	end
	local flat = item.id == "tapis"
	model(
		parent,
		EtageData.models[item.id],
		center + Vector3.new(0, if item.id == "lampe" then LAMP_HEIGHT else 0, 0),
		yaw,
		def.w * grid,
		def.d * grid,
		if flat then 0.2 else 2.5,
		not flat and item.id ~= "lampe"
	)
end

-- (Re)pose les meubles du plan dans la pièce.
function EtagePiece.furnish(room: any, corner: Vector3, plan: string)
	local layout = HousePlan.decode(plan)
	if layout == nil then
		return
	end
	local old = room:FindFirstChild("Meubles")
	if old ~= nil then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "Meubles"
	for _, item in layout.items do
		furniture(folder, corner, HouseData.tiers[layout.tier], item)
	end
	folder.Parent = room
end

-- Repère fixe : son modèle, et une pièce invisible étiquetée devant, que les services lisent.
local function fixture(room: Instance, corner: Vector3, spec: any, slot: number)
	local grid = HouseData.GRID
	local center = corner
		+ Vector3.new((spec.x + spec.w / 2) * grid, 0, (spec.z + spec.d / 2) * grid)
	local turned = math.abs(math.sin(spec.yaw)) > 0.5
	local along = (if turned then spec.d else spec.w) * grid
	local across = (if turned then spec.w else spec.d) * grid
	model(room, spec, center, spec.yaw, along, across, 3, true)
	local mark = part(room, spec.id, Vector3.one, center + Vector3.new(0, 3, 0), BOX_COLOR)
	mark.Transparency = 1
	mark.CanCollide = false
	mark.CanQuery = false
	if spec.tag == "TableRepas" then
		mark:SetAttribute("TableId", "etage_" .. slot)
		mark:SetAttribute("Village", false)
	end
	CollectionService:AddTag(mark, spec.tag)
	if
		(ServerConfig.features :: any).projetsGuilde == true
		and (spec.tag == "TableauDesProjets" or spec.tag == "PorteBossGuilde")
	then
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "GuildeProjets"
		-- En français ici ; chaque client la remplace dans sa langue (ProjetsGuildePage).
		prompt.ActionText = ProjetsTextes.fr.projets_prompt
		prompt.RequiresLineOfSight = false
		prompt.MaxActivationDistance = 12
		prompt.Parent = mark
	end
end

-- Invite d'ascenseur : la page s'ouvre dessus (EtagePage).
function EtagePiece.elevator(at: Vector3, parent: Instance?): Instance
	local mark = part(parent or Workspace, "AscenseurEtage", Vector3.new(4, 1, 4), at, DOOR_COLOR)
	mark.Transparency = 0.5
	mark.CanCollide = false
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "EtageAscenseur"
	-- En français ici ; chaque client la remplace dans sa langue (EtagePage).
	prompt.ActionText = Textes.fr.etage_invite_prompt
	prompt.RequiresLineOfSight = false
	prompt.MaxActivationDistance = 12
	prompt.Parent = mark
	return mark
end

-- Une pièce fermée et éclairée, sol à `corner.Y`, porte sur le mur des plus grands z (sans invite ni meubles,
-- pas encore dans le monde). Sert à l'étage et à la chambre.
function EtagePiece.shell(
	name: string,
	corner: Vector3,
	width: number,
	depth: number,
	height: number,
	floorColor: Color3,
	wallColor: Color3
): Model
	local room = Instance.new("Model")
	room.Name = name
	room.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	local function block(label: string, size: Vector3, offset: Vector3, color: Color3)
		return part(room, label, size, corner + offset, color)
	end
	local cx, cz, up = width / 2, depth / 2, height / 2
	block("Sol", Vector3.new(width, 2, depth), Vector3.new(cx, -1, cz), floorColor)
	block("Plafond", Vector3.new(width, 2, depth), Vector3.new(cx, height + 1, cz), wallColor)
	local long = Vector3.new(width + 2 * WALL, height, WALL)
	block("MurFond", long, Vector3.new(cx, up, -WALL / 2), wallColor)
	block("MurPorte", long, Vector3.new(cx, up, depth + WALL / 2), wallColor)
	local side = Vector3.new(WALL, height, depth)
	block("MurGauche", side, Vector3.new(-WALL / 2, up, cz), wallColor)
	block("MurDroit", side, Vector3.new(width + WALL / 2, up, cz), wallColor)
	block("Porte", Vector3.new(4, 9, 0.4), Vector3.new(cx, 4.5, depth - 0.2), DOOR_COLOR)
	for _, offset in { { 0.25, 0.25 }, { 0.75, 0.25 }, { 0.25, 0.75 }, { 0.75, 0.75 } } do
		local lamp = block(
			"Lumiere",
			Vector3.one,
			Vector3.new(width * offset[1], height - 1, depth * offset[2]),
			wallColor
		)
		lamp.Transparency = 1
		lamp.CanCollide = false
		local light = Instance.new("PointLight")
		light.Range = 40
		light.Brightness = 1
		light.Parent = lamp
	end
	return room
end

-- Construit l'étage, sol à `corner.Y`.
function EtagePiece.build(corner: Vector3, slot: number): any
	local tier = HouseData.tiers[EtageData.tier]
	local width, depth = tier.width * HouseData.GRID, tier.depth * HouseData.GRID
	local room = EtagePiece.shell(
		"EtageGuilde_" .. slot,
		corner,
		width,
		depth,
		EtageData.wallHeight,
		FLOOR_COLOR,
		WALL_COLOR
	)
	EtagePiece.elevator(corner + Vector3.new(width / 2, 0.5, depth - 2), room)
	for _, spec in EtageData.fixtures do
		fixture(room, corner, spec, slot)
	end
	room.Parent = Workspace
	return room
end

return EtagePiece
