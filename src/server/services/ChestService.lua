--!strict
-- Coffres du monde : quatre raretés, répartis sur tout le continent (shared/logic/ChestPlan). Seuls ceux
-- proches des joueurs existent en tant qu'objets ; ils apparaissent et disparaissent au fil des
-- déplacements. L'ouverture est PERSONNELLE : chaque joueur note les coffres qu'il a ouverts (avec l'heure
-- où ils redeviennent disponibles pour lui) ; les autres joueurs voient toujours le coffre fermé.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Strings = require(Shared.data.Strings)
local ChestBuilder = require(Shared.logic.ChestBuilder)
local ChestData = require(Shared.data.ChestData)
local ChestPlan = require(Shared.logic.ChestPlan)
local ContinentData = require(Shared.data.ContinentData)
local Loot = require(Shared.logic.Loot)
local AuditLog = require(script.Parent.AuditLog)
local DataService = require(script.Parent.Parent.persistence.DataService)
local DestinyService = require(script.Parent.DestinyService)
local ForgeService = require(script.Parent.ForgeService)
local LootService = require(script.Parent.LootService)
local ProgressionService = require(script.Parent.ProgressionService)
local GameEvents = require(script.Parent.GameEvents)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)

local ChestService = {}

local TAG = "Chest"
local STREAM_SECONDS = 1.5
local RETRY_SECONDS = 12
local MAX_ATTEMPTS = 6

local plan = ChestPlan.new(ContinentData :: any, ChestData)
local random = Random.new()

local folder: Folder? = nil
local spawned: { [string]: Model } = {}
local failedUntil: { [string]: number } = {}

-- Premier point libre (sol solide hors eau, aucun bâtiment dessus) près de (x, z) ; nil sinon.
local function groundFor(x: number, z: number, ray: RaycastParams, overlap: OverlapParams): Vector3?
	for attempt = 0, MAX_ATTEMPTS - 1 do
		local jitter = if attempt == 0 then 0 else 3 + attempt * 2
		local angle = attempt * 2.4
		local px, pz = x + math.cos(angle) * jitter, z + math.sin(angle) * jitter
		local hit = Workspace:Raycast(Vector3.new(px, 3000, pz), Vector3.new(0, -3600, 0), ray)
		if hit and hit.Material ~= Enum.Material.Water then
			local blocked = false
			for _, found in
				Workspace:GetPartBoundsInRadius(hit.Position + Vector3.new(0, 3, 0), 2.6, overlap)
			do
				if not found:IsA("Terrain") then
					blocked = true
					break
				end
			end
			if not blocked then
				return hit.Position
			end
		end
	end
	return nil
end

local function openedState(data: any): { [string]: number }
	local chests = data.chests or {}
	data.chests = chests
	return chests
end

local function onTrigger(model: Model, id: string, rarity: string, player: Player)
	local data = DataService.get(player)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local base = model.PrimaryPart
	if data == nil or root == nil or base == nil then
		return
	end
	if ((root :: BasePart).Position - base.Position).Magnitude > ChestData.openRange + 8 then
		return
	end
	local now = os.time()
	local chests = openedState(data)
	if (chests[id] or 0) > now then
		return
	end
	local spec = ChestData.rarities[rarity]
	-- Purge des coffres redevenus disponibles : la sauvegarde ne grossit pas.
	for key, readyAt in chests do
		if readyAt <= now then
			chests[key] = nil
		end
	end
	local readyAt = now + spec.respawnHours * 3600
	chests[id] = readyAt
	local level = ProgressionService.levelOf(player)
	local reward = Loot.chest(ChestData, rarity, level, ForgeService.lootContext, function(): string
		return Loot.rollRarity("chest", function()
			return random:NextNumber()
		end)
	end, function(): number
		return random:NextNumber()
	end)
	LootService.apply(player, "coffre", reward)
	DestinyService.action(player, "chest")
	AuditLog.record("chest_open", { userId = player.UserId, chest = id, rarity = rarity })
	pcall(GameEvents.emit, player, "chestOpened", { target = id })
	RemoteService.push(player, "ChestOpened", { id = id, readyAt = readyAt })
end

-- Pose un coffre (modèle + invite d'ouverture) ; sert au flux automatique et aux lieux à explorer.
function ChestService.place(
	id: string,
	rarity: string,
	position: Vector3,
	yaw: number,
	parent: Instance,
	-- Coffre d'un autre service (lieux des routes) : son butin à lui remplace celui des coffres du monde.
	onOpen: ((model: Model, player: Player) -> ())?
): Model
	local model = ChestBuilder.build(rarity)
	-- ChestController lit PrimaryPart et le couvercle dès l'apparition : sous StreamingEnabled le coffre arrive d'un bloc.
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	model:PivotTo(CFrame.new(position - Vector3.new(0, 0.05, 0)) * CFrame.Angles(0, yaw, 0))
	model:SetAttribute("ChestId", id)
	model:SetAttribute("Rarity", rarity)
	CollectionService:AddTag(model, TAG)
	local base = model.PrimaryPart :: BasePart
	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText =
		Strings.get("interfaces_coffre_invite", Strings.get("interfaces_coffre_" .. rarity))
	prompt.ActionText = Strings.get("interfaces_coffre_ouvrir")
	prompt.HoldDuration = 0.5
	prompt.MaxActivationDistance = ChestData.openRange
	prompt.RequiresLineOfSight = false
	prompt.Parent = base
	prompt.Triggered:Connect(function(player: Player)
		if onOpen ~= nil then
			onOpen(model, player)
		else
			onTrigger(model, id, rarity, player)
		end
	end)
	model.Parent = parent
	return model
end

local function spawn(spot: ChestPlan.Spot, position: Vector3)
	local yaw = Random.new(#spot.id * 977 + math.floor(spot.x)):NextNumber(0, math.pi * 2)
	spawned[spot.id] = ChestService.place(spot.id, spot.rarity, position, yaw, folder :: Folder)
end

local function stream()
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local overlap = OverlapParams.new()
	overlap.FilterType = Enum.RaycastFilterType.Exclude
	local positions: { Vector3 } = {}
	for _, player in Players:GetPlayers() do
		local character = player.Character
		if character then
			table.insert(positions, character:GetPivot().Position)
			-- Les personnages, les coffres et les monstres ne comptent ni comme sol ni comme obstacle.
		end
	end
	if #positions == 0 then
		return
	end
	local excluded: { Instance } = { folder :: Folder }
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(excluded, player.Character)
		end
	end
	params.FilterDescendantsInstances = excluded
	overlap.FilterDescendantsInstances = excluded
	local now = os.clock()
	local size = plan.cellSize
	for _, p in positions do
		local minX, maxX =
			math.floor((p.X - ChestData.loadRadius) / size),
			math.floor((p.X + ChestData.loadRadius) / size)
		local minZ, maxZ =
			math.floor((p.Z - ChestData.loadRadius) / size),
			math.floor((p.Z + ChestData.loadRadius) / size)
		for cx = minX, maxX do
			for cz = minZ, maxZ do
				for _, spot in plan.cell(cx, cz) do
					if spawned[spot.id] or (failedUntil[spot.id] or 0) > now then
						continue
					end
					if (spot.x - p.X) ^ 2 + (spot.z - p.Z) ^ 2 > ChestData.loadRadius ^ 2 then
						continue
					end
					local ground = groundFor(spot.x, spot.z, params, overlap)
					if ground then
						spawn(spot, ground)
					else
						-- Terrain pas encore généré, eau ou bâtiment : on réessaie plus tard.
						failedUntil[spot.id] = now + RETRY_SECONDS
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
					< ChestData.unloadRadius ^ 2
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

-- Envoie au joueur la liste de ses coffres déjà ouverts (pour les griser chez lui).
function ChestService.pushInitial(player: Player)
	local data = DataService.get(player)
	if data == nil then
		return
	end
	local now = os.time()
	local list: { [string]: number } = {}
	for id, readyAt in openedState(data) do
		if readyAt > now then
			list[id] = readyAt
		end
	end
	RemoteService.push(player, "ChestState", { opened = list })
end

function ChestService.start()
	local made = Instance.new("Folder")
	made.Name = "Chests"
	made.Parent = Workspace
	folder = made
	task.spawn(function()
		while true do
			local ok, err = (pcall :: any)(stream)
			if not ok then
				warn("[ChestService] " .. tostring(err))
			end
			task.wait(STREAM_SECONDS)
		end
	end)
end

return ChestService
