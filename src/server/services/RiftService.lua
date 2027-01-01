--!strict
-- La Fêlure s'ouvre : annonce, éclats de ce serveur, monstres déchaînés, récolte vérifiée sur place, puis tout est
-- retiré à la fermeture, joueurs ou pas. Rien tant que `start` n'est pas appelé.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RiftData = require(Shared.data.RiftData)
local Rift = require(Shared.logic.Rift)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)

export type Deps = {
	-- Place de l'éclat `index` ; nil = pas encore posable (terrain absent), on réessaiera.
	shardPosition: (opening: Rift.Opening, index: number) -> Vector3?,
	-- Profil du joueur (le compteur d'éclats y est écrit) ; nil s'il n'est pas chargé.
	profile: (player: Player) -> any?,
	-- Reste-t-il de la place dans le sac ?
	hasRoom: (player: Player, materialId: string) -> boolean,
	-- Ajoute la matière au sac ; faux si le profil refuse.
	grant: (player: Player, materialId: string, count: number) -> boolean,
	-- Pose un monstre près de la place donnée ; rend de quoi le retirer, ou nil.
	spawnMonster: ((position: Vector3, index: number) -> (() -> ())?)?,
}

local RiftService = {}

local deps: Deps? = nil
local field: Rift.Field? = nil
local opened: Rift.Opening? = nil
local parts: { [number]: BasePart } = {}
local positions: { [number]: Vector3 } = {}
local removers: { [number]: () -> () } = {}
local told: { [Player]: string } = {}
local hotSince: { [Player]: number } = {}

local function harvest(player: Player, shard: number): any
	local injected = deps
	local now = os.time()
	local opening = opened
	local current = field
	if injected == nil or current == nil or opening == nil then
		return { ok = false, reason = "closed" }
	end
	local position: Vector3? = positions[shard]
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if position == nil or root == nil or (root.Position - position).Magnitude > RiftData.REACH then
		return { ok = false, reason = "too_far" }
	end
	local profile = injected.profile(player)
	if profile == nil then
		return { ok = false, reason = "closed" }
	end
	local ok, reason = Rift.harvest(
		current,
		opening,
		shard,
		tostring(player.UserId),
		now,
		function()
			return injected.hasRoom(player, RiftData.MATERIAL)
		end,
		function()
			return injected.grant(player, RiftData.MATERIAL, 1)
		end,
		profile
	)
	if not ok then
		return { ok = false, reason = reason }
	end
	hotSince[player] = now
	local part: BasePart? = parts[shard]
	if part ~= nil then
		part:Destroy()
		parts[shard] = nil
	end
	return { ok = true }
end

-- Pour la forge : le joueur a-t-il un éclat encore chaud ?
function RiftService.hasHotShard(player: Player): boolean
	local since = hotSince[player]
	return since ~= nil and Rift.isHot(since, os.time())
end

local function shardPart(index: number, position: Vector3): BasePart
	local part = Instance.new("Part")
	part.Name = "EclatDeFelure"
	part.Anchored = true
	part.CanCollide = false
	part.Size = Vector3.new(1.4, 3, 1.4)
	part.Material = Enum.Material.Neon
	part.Color = Color3.fromRGB(232, 190, 96)
	part.CFrame = CFrame.new(position) * CFrame.Angles(0.35, index, 0.2)
	local light = Instance.new("PointLight")
	light.Color = part.Color
	light.Range = 14
	light.Parent = part
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "Ramasser"
	prompt.MaxActivationDistance = RiftData.REACH - 2
	prompt.HoldDuration = 0.4
	prompt.RequiresLineOfSight = false
	-- Le texte est posé par RiftController, dans la langue du joueur.
	prompt.Parent = part
	prompt.Triggered:Connect(function(player: Player)
		local ok, result = pcall(harvest :: any, player, index)
		if not ok then
			warn("[RobloxForge] RiftService : " .. tostring(result))
		elseif not result.ok then
			RemoteService.push(player, "WorldNews", { rift = { refus = result.reason } })
		else
			RemoteService.push(player, "WorldNews", { rift = { refus = "pris" } })
		end
	end)
	part.Parent = workspace
	return part
end

-- Retire tout ce que l'ouverture a posé.
local function close()
	for _, part in parts do
		part:Destroy()
	end
	for _, remove in removers do
		local ok, err = pcall(remove :: any)
		if not ok then
			warn("[RobloxForge] RiftService : " .. tostring(err))
		end
	end
	parts, positions, removers = {}, {}, {}
	field, opened = nil, nil
end

-- Pose les éclats et les monstres qui manquent (le terrain peut arriver après l'ouverture).
local function populate(injected: Deps, opening: Rift.Opening, current: Rift.Field)
	local posed = 0
	for _ in removers do
		posed += 1
	end
	local wanted = math.min(RiftData.MONSTERS, RiftData.MAX_MONSTERS)
	for index = 1, RiftData.SHARDS do
		if (positions[index] :: Vector3?) == nil and current.taken[index] == nil then
			local position: Vector3? = injected.shardPosition(opening, index)
			if position ~= nil then
				positions[index] = position
				parts[index] = shardPart(index, position)
			end
		end
		local position: Vector3? = positions[index]
		if
			position ~= nil
			and removers[index] == nil
			and posed < wanted
			and injected.spawnMonster ~= nil
		then
			local remove = injected.spawnMonster(position, index)
			if remove ~= nil then
				removers[index] = remove
				posed += 1
			end
		end
	end
end

local function step()
	local injected = deps :: Deps
	local now = os.time()
	local opening = Rift.current(now)
	local phase = Rift.phase(opening, now)
	if field ~= nil and (phase ~= "ouverte" or field.id ~= opening.id) then
		close()
	end
	if phase == "ouverte" then
		if field == nil then
			field = Rift.newField(opening.id)
			opened = opening
		end
		populate(injected, opening, field :: Rift.Field)
	end
	local news = `{opening.id}|{phase}`
	for _, player in Players:GetPlayers() do
		if told[player] ~= news then
			told[player] = news
			local shown = phase ~= "calme"
			local x, z = Rift.center(opening)
			RemoteService.push(player, "WorldNews", {
				rift = {
					phase = phase,
					start = opening.start,
					region = if shown then opening.region else nil,
					x = if shown then x else nil,
					z = if shown then z else nil,
				},
			})
		end
	end
end

-- Branchements par défaut sur le monde : sol sous la couronne, sac de la forge, monstres au modèle prêt.
local function worldDeps(): Deps
	local Bestiary = require(Shared.data.Bestiary)
	local ContinentData = require(Shared.data.ContinentData)
	local ModelIds = require(Shared.data.MonsterModelIds)
	local DataSchema = require(Shared.logic.DataSchema)
	local Spawning = require(Shared.logic.Spawning)
	local DataService = require(script.Parent.Parent.persistence.DataService)
	local ForgeService = require(script.Parent.ForgeService)
	local WorldService = require(script.Parent.WorldService)
	local spawning = Spawning.new(Bestiary :: any, ContinentData :: any)
	local ready = Rift.readySpecies(ModelIds)

	local function ground(x: number, z: number): Vector3?
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Include
		params.FilterDescendantsInstances = { workspace.Terrain }
		local hit = workspace:Raycast(Vector3.new(x, 2000, z), Vector3.new(0, -2600, 0), params)
		-- Pas d'éclat au fond de l'eau.
		if hit == nil or hit.Material == Enum.Material.Water then
			return nil
		end
		return hit.Position
	end

	return {
		shardPosition = function(opening, index)
			local x, z = Rift.shardSpot(opening, index)
			if x == nil or z == nil then
				return nil
			end
			local at = ground(x, z)
			return if at ~= nil then at + Vector3.new(0, 1.6, 0) else nil
		end,
		profile = function(player)
			return DataService.get(player)
		end,
		hasRoom = function(player, materialId)
			local data: any = DataService.get(player)
			return data ~= nil
				and (data.materials[materialId] or 0)
					< math.min(RiftData.BAG_LIMIT, DataSchema.LIMITS.counter)
		end,
		grant = function(player, materialId, count)
			return ForgeService.addMaterial(player, materialId, count)
		end,
		spawnMonster = function(position, index)
			local zone = spawning.zoneAt(position.X, position.Z)
			local at = ground(position.X + 8, position.Z + 8)
			if zone == nil or at == nil then
				return nil
			end
			local spawn = Rift.readyRoll(spawning, zone.id, ready, index)
			if spawn == nil then
				return nil
			end
			local monster = WorldService.spawnSpecial(
				spawn,
				spawn.level + RiftData.MONSTER_LEVEL_BONUS,
				at,
				index,
				workspace,
				nil
			)
			return function()
				WorldService.removeMonster(monster)
			end
		end,
	}
end

function RiftService.start(injected: Deps?)
	if deps ~= nil then
		return
	end
	local ready = injected or worldDeps()
	deps = ready
	RemoteService.on("RiftHarvest", harvest)
	Players.PlayerRemoving:Connect(function(player)
		told[player] = nil
		hotSince[player] = nil
	end)
	task.spawn(function()
		while true do
			local ok, err = pcall(step :: any)
			if not ok then
				warn("[RobloxForge] RiftService : " .. tostring(err))
			end
			task.wait(2)
		end
	end)
end

return RiftService
