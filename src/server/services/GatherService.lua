--!strict
-- Points de récolte du monde (minerais, arbres, plantes, champignons, champs) : posés autour des joueurs,
-- récoltés avec une invite à maintenir, repoussent après un délai. Le matériau dépend de la région.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ChestData = require(Shared.data.ChestData)
local ChestPlan = require(Shared.logic.ChestPlan)
local ContinentData = require(Shared.data.ContinentData)
local GatherBuilder = require(Shared.logic.GatherBuilder)
local GatherData = require(Shared.data.GatherData)
local GatherPlan = require(Shared.logic.GatherPlan)
local LocalZones = require(Shared.logic.LocalZones)
local WorldPlaces = require(Shared.logic.WorldPlaces)
local MaterialData = require(Shared.data.MaterialData)
local DataService = require(script.Parent.Parent.persistence.DataService)
local DestinyService = require(script.Parent.DestinyService)
local _ForgeService = require(script.Parent.ForgeService)
local LootService = require(script.Parent.LootService)
local GameEvents = require(script.Parent.GameEvents)

local GatherService = {}

local plan = GatherPlan.new(ChestPlan.new(ContinentData :: any, ChestData), GatherData)
local random = Random.new()

local folder: Folder? = nil
local spawned: { [string]: Model } = {}
local failedUntil: { [string]: number } = {}
local depleted: { [string]: number } = {}

local TINTS: { [string]: Color3 } = {
	minerai = Color3.fromRGB(120, 200, 255),
	arbre = Color3.fromRGB(86, 150, 78),
	herbe = Color3.fromRGB(110, 190, 90),
	champignon = Color3.fromRGB(210, 90, 80),
	champ = Color3.fromRGB(226, 196, 86),
}
local REGION_TINT: { [string]: Color3 } = {
	sylve_grise = Color3.fromRGB(86, 150, 120),
	brume_noire = Color3.fromRGB(110, 120, 170),
	col_noir = Color3.fromRGB(120, 160, 190),
	sablerune = Color3.fromRGB(214, 176, 90),
	couronne_blanche = Color3.fromRGB(190, 220, 240),
	cendres_vives = Color3.fromRGB(220, 110, 60),
	antique_couronne = Color3.fromRGB(180, 150, 210),
}

-- Région de récolte d'un point : celle du continent, ou dans la place locale celle de la ville la plus proche
-- (le plan de points est tiré d'après le continent : à ces coordonnées il annonce l'Antique Couronne).
local function regionOf(node: GatherPlan.Node): string
	if WorldPlaces.isContinent(Workspace:FindFirstChild("World")) then
		return node.region
	end
	return LocalZones.regionAt(node.x, node.z)
end

local function groundFor(x: number, z: number, ray: RaycastParams): Vector3?
	local hit = Workspace:Raycast(Vector3.new(x, 3000, z), Vector3.new(0, -3600, 0), ray)
	if hit and hit.Material ~= Enum.Material.Water then
		return hit.Position
	end
	return nil
end

local function setActive(model: Model, active: boolean)
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") and item ~= model.PrimaryPart then
			item.Transparency = if active then 0 else 1
		elseif item:IsA("ProximityPrompt") then
			item.Enabled = active
		end
	end
end

-- Donne la récolte d'un point (aussi pour les lieux des routes) ; faux si rien ne pousse ici.
function GatherService.give(player: Player, kind: string, region: string): boolean
	local rng = function(): number
		return random:NextNumber()
	end
	local material = GatherPlan.pick(GatherData, MaterialData.bySource, kind, region, rng)
	if material == nil then
		return false
	end
	local count = random:NextInteger(GatherData.countMin, GatherData.countMax)
	LootService.apply(
		player,
		"recolte",
		{ ecus = 0, materials = { { id = material.id, count = count } }, equipment = {} }
	)
	-- Après le butin : un fait de quête ou de succès ne doit jamais précéder la récolte réelle.
	pcall(
		GameEvents.emit,
		player,
		"resourceGathered",
		{ target = material.id, amount = count, kind = kind }
	)
	DestinyService.award(player, "exploration", 2)
	return true
end

local function onTrigger(model: Model, node: GatherPlan.Node, player: Player)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local base = model.PrimaryPart
	if root == nil or base == nil or DataService.get(player) == nil then
		return
	end
	if ((root :: BasePart).Position - base.Position).Magnitude > GatherData.promptDistance + 8 then
		return
	end
	if (depleted[node.id] or 0) > os.clock() then
		return
	end
	if GatherService.give(player, node.kind, regionOf(node)) then
		local spec = GatherData.kinds[node.kind]
		depleted[node.id] = os.clock() + spec.respawn
		setActive(model, false)
		task.delay(spec.respawn, function()
			depleted[node.id] = nil
			if model.Parent then
				setActive(model, true)
			end
		end)
	end
end

local function spawn(node: GatherPlan.Node, position: Vector3)
	local tint = REGION_TINT[regionOf(node)] or TINTS[node.kind]
	if node.kind == "minerai" or node.kind == "champ" then
		tint = TINTS[node.kind]
	end
	local model = GatherBuilder.build(node.kind, node.seed, tint)
	model:PivotTo(CFrame.new(position) * CFrame.Angles(0, node.yaw, 0))
	model:SetAttribute("GatherId", node.id)
	local spec = GatherData.kinds[node.kind]
	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText = spec.label
	prompt.ActionText = spec.action
	prompt.HoldDuration = GatherData.holdSeconds
	prompt.MaxActivationDistance = GatherData.promptDistance
	prompt.RequiresLineOfSight = false
	prompt.Parent = model.PrimaryPart
	prompt.Triggered:Connect(function(player: Player)
		onTrigger(model, node, player)
	end)
	model.Parent = folder
	if (depleted[node.id] or 0) > os.clock() then
		setActive(model, false)
		task.delay(depleted[node.id] - os.clock(), function()
			if model.Parent then
				setActive(model, true)
			end
		end)
	end
	spawned[node.id] = model
end

local function stream()
	local positions: { Vector3 } = {}
	local excluded: { Instance } = { folder :: Folder }
	for _, player in Players:GetPlayers() do
		local character = player.Character
		if character then
			table.insert(positions, character:GetPivot().Position)
			table.insert(excluded, character)
		end
	end
	if #positions == 0 then
		return
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = excluded
	local now = os.clock()
	local size = plan.cellSize
	for _, p in positions do
		local radius = GatherData.loadRadius
		for cx = math.floor((p.X - radius) / size), math.floor((p.X + radius) / size) do
			for cz = math.floor((p.Z - radius) / size), math.floor((p.Z + radius) / size) do
				for _, node in plan.cell(cx, cz) do
					if spawned[node.id] or (failedUntil[node.id] or 0) > now then
						continue
					end
					if (node.x - p.X) ^ 2 + (node.z - p.Z) ^ 2 > radius ^ 2 then
						continue
					end
					local ground = groundFor(node.x, node.z, params)
					if ground then
						spawn(node, ground)
					else
						failedUntil[node.id] = now + 12
					end
				end
			end
		end
	end
	for id, model in spawned do
		local base = model.PrimaryPart
		local near = false
		if base then
			for _, p in positions do
				if
					(base.Position.X - p.X) ^ 2 + (base.Position.Z - p.Z) ^ 2
					< GatherData.unloadRadius ^ 2
				then
					near = true
					break
				end
			end
		end
		if not near then
			model:Destroy()
			spawned[id] = nil
		end
	end
end

function GatherService.start()
	local made = Instance.new("Folder")
	made.Name = "Gathering"
	made.Parent = Workspace
	folder = made
	task.spawn(function()
		while true do
			local ok, err = (pcall :: any)(stream)
			if not ok then
				warn("[GatherService] " .. tostring(err))
			end
			task.wait(2)
		end
	end)
end

return GatherService
