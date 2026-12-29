--!strict
-- Récolte par région (Val d'Aube) : le serveur pose les gisements autour des joueurs d'après la graine de la région
-- (GatherSpots), garde le stock et la repousse de chacun, et ne donne rien sans les contrôles de GatherRules
-- (distance, délai, cadence, plafonds). Le client lance le geste et le termine ; la qualité, les unités, le matériau
-- et l'expérience sont décidés ici. Éteint par défaut : drapeau ServerConfig.features.recolte.
-- Branchement : docs/reprise/branchement/recolte.md.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GatherBuilder = require(Shared.logic.GatherBuilder)
local GatherRegions = require(Shared.data.GatherRegions)
local GatherRules = require(Shared.logic.GatherRules)
local GatherShared = require(script.Parent.GatherShared)
local GatherSpots = require(Shared.logic.GatherSpots)
local MaterialData = require(Shared.data.MaterialData)
local Progression = require(Shared.logic.Progression)
local ProgressionData = require(Shared.data.ProgressionData)
local Region = require(Shared.logic.Region)
local ServerConfig = require(Shared.data.ServerConfig)
local DataService = require(script.Parent.Parent.persistence.DataService)
local GameEvents = require(script.Parent.GameEvents)
local LootService = require(script.Parent.LootService)
local ProgressionService = require(script.Parent.ProgressionService)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)

local GatherRegionService = {}

local REGION_ID = "val_d_aube"
local LOAD_RADIUS = 380 -- studs : gisements posés autour de chaque joueur
local UNLOAD_RADIUS = 560
local STREAM_PERIOD = 2 -- secondes
local MAX_NODES = 220 -- gisements vivants sur le serveur
local WORLD_SEED = "orrevane" -- graine du monde : la même partout

type NodeState = {
	region: GatherRegions.Region,
	node: GatherSpots.Node,
	model: Model,
	stock: number,
	readyAt: number,
	open: { [number]: boolean }, -- gestes en cours, par identifiant de joueur
}

local progression = Progression.new(ProgressionData.xp)
local random = Random.new()
-- Une région par entrée : le Val d'Aube, puis celles dont le drapeau est allumé.
local contexts: { GatherSpots.Context } = {}
local folder: Folder? = nil
local nodes: { [string]: NodeState } = {}
local failedUntil: { [string]: number } = {}
local tools: { [number]: Model } = {}
local sessionNode: { [number]: string } = {}
local started = false

local rules = GatherRegions.rules

local gameHour = GatherShared.hour

local ledgerOf = GatherShared.ledger

local posOf = GatherShared.pos
local rootOf = GatherShared.root
local isAlive = GatherShared.alive

local function setActive(model: Model, active: boolean)
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") and item ~= model.PrimaryPart then
			item.Transparency = if active then 0 else 1
		elseif item:IsA("ProximityPrompt") then
			item.Enabled = active
		end
	end
end

-- Outil tenu pendant le geste : soudé à la main droite, retiré à la fin.
local function dropTool(player: Player)
	local tool: Model? = tools[player.UserId]
	if tool ~= nil then
		tool:Destroy()
		tools[player.UserId] = nil
	end
end

local function holdTool(player: Player, toolName: string)
	dropTool(player)
	local character = player.Character
	local hand = character
		and (character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm"))
	if hand == nil or not hand:IsA("BasePart") then
		return
	end
	local tool = GatherBuilder.buildTool(toolName)
	local handle = tool.PrimaryPart
	if handle == nil then
		tool:Destroy()
		return
	end
	tool:PivotTo(hand.CFrame * CFrame.new(0, -0.6, -0.5) * CFrame.Angles(math.rad(-90), 0, 0))
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = hand
	weld.Part1 = handle
	weld.Parent = handle
	tool.Parent = character
	tools[player.UserId] = tool
end

local function releaseSession(player: Player)
	local id = sessionNode[player.UserId]
	if id ~= nil then
		local state = nodes[id]
		if state ~= nil then
			state.open[player.UserId] = nil
		end
		sessionNode[player.UserId] = nil
	end
	dropTool(player)
end

-- Hauteur du sol réel sous le gisement : la carte donne la hauteur prévue, le terrain posé fait foi (±15 studs).
-- Seul le terrain compte : un toit ou un feuillage ne soulève pas le gisement.
local function groundY(node: GatherSpots.Node): number
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { (Workspace :: any).Terrain }
	local hit =
		Workspace:Raycast(Vector3.new(node.x, node.y + 40, node.z), Vector3.new(0, -80, 0), params)
	if
		hit ~= nil
		and hit.Material ~= Enum.Material.Water
		and math.abs(hit.Position.Y - node.y) <= 15
	then
		return hit.Position.Y
	end
	return node.y
end

-- Hors du Val d'Aube, les villes ne sont pas écartées en bloc : un gisement pris dans une pièce solide ne se pose pas.
local function bati(node: GatherSpots.Node): boolean
	local ok, found = pcall(function(): boolean
		local params = OverlapParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { (Workspace :: any).Terrain, folder :: any }
		local at = Vector3.new(node.x, groundY(node) + 3, node.z)
		for _, part in Workspace:GetPartBoundsInRadius(at, 3, params) do
			if part.CanCollide and part.Size.Magnitude > 1.2 then
				return true
			end
		end
		return false
	end)
	return ok and found
end

local function spawnNode(region: GatherRegions.Region, node: GatherSpots.Node, hour: number)
	if region.region ~= REGION_ID and bati(node) then
		failedUntil[node.id] = os.clock() + 60
		return
	end
	local cfg = region.kinds[node.kind]
	local model = GatherBuilder.build(node.kind, node.seed, Color3.fromRGB(110, 150, 84))
	model:PivotTo(CFrame.new(node.x, groundY(node), node.z) * CFrame.Angles(0, node.yaw, 0))
	model:SetAttribute("GatherId", node.id)
	model:SetAttribute("GatherKind", node.kind)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText = node.kind
	prompt.ActionText = node.kind
	prompt.HoldDuration = 0 -- le geste est le temps de la jauge, côté client
	prompt.MaxActivationDistance = rules.promptDistance
	prompt.RequiresLineOfSight = false
	prompt:SetAttribute("GatherId", node.id)
	prompt:SetAttribute("GatherKind", node.kind)
	prompt.Parent = model.PrimaryPart
	model.Parent = folder
	nodes[node.id] = {
		region = region,
		node = node,
		model = model,
		stock = GatherSpots.stock(cfg, hour),
		readyAt = 0,
		open = {},
	}
end

local function playerPositions(): { Vector3 }
	local list = {}
	for _, player in Players:GetPlayers() do
		local root = rootOf(player)
		if root ~= nil then
			table.insert(list, root.Position)
		end
	end
	return list
end

local function nearAny(positions: { Vector3 }, x: number, z: number, radius: number): boolean
	for _, p in positions do
		if (p.X - x) ^ 2 + (p.Z - z) ^ 2 < radius ^ 2 then
			return true
		end
	end
	return false
end

local function stream()
	if #contexts == 0 or folder == nil then
		return
	end
	local positions = playerPositions()
	if #positions == 0 then
		return
	end
	local now = os.clock()
	local hour = gameHour()
	local count = 0
	for _ in nodes do
		count += 1
	end
	for _, ctx in contexts do
		local region = ctx.region
		-- Les identifiants du Val ne changent pas ; les autres régions portent leur nom.
		local prefix = if region.region == REGION_ID then "" else region.region .. "/"
		local function place(node: GatherSpots.Node, p: Vector3)
			node.id = prefix .. node.id
			if
				nodes[node.id] == nil
				and (failedUntil[node.id] or 0) <= now
				and count < MAX_NODES
				and (node.x - p.X) ^ 2 + (node.z - p.Z) ^ 2 <= LOAD_RADIUS ^ 2
			then
				spawnNode(region, node, hour)
				if nodes[node.id] ~= nil then
					count += 1
				end
			end
		end
		for _, p in positions do
			if Region.regionAt(p.X, p.Z) ~= region.region then
				continue
			end
			for _, node in GatherSpots.fixed(ctx) do
				place(node, p)
			end
			for _, c in GatherSpots.cellsAround(region, p.X, p.Z, LOAD_RADIUS) do
				for _, node in GatherSpots.cell(ctx, c[1], c[2]) do
					place(node, p)
				end
			end
		end
	end
	for id, state in nodes do
		local base = state.model.PrimaryPart
		if
			base == nil or not nearAny(positions, base.Position.X, base.Position.Z, UNLOAD_RADIUS)
		then
			state.model:Destroy()
			nodes[id] = nil
		elseif state.stock <= 0 and state.readyAt <= now then
			-- Repousse « loin des yeux » : jamais sous le nez d'un joueur.
			if not nearAny(positions, base.Position.X, base.Position.Z, rules.hideRadius) then
				state.stock = GatherSpots.stock(state.region.kinds[state.node.kind], hour)
				state.readyAt = 0
				setActive(state.model, true)
			end
		end
	end
end

local function say(reason: string): { [string]: any }
	return { ok = false, reason = reason }
end

local function begin(player: Player, nodeId: string, easy: boolean): { [string]: any }
	local state = nodes[nodeId]
	local root = rootOf(player)
	if
		state == nil
		or root == nil
		or state.model.PrimaryPart == nil
		or DataService.get(player) == nil
	then
		return say("loin")
	end
	if state.stock <= 0 then
		return say("vide")
	end
	releaseSession(player)
	local kind = state.node.kind
	local cfg = state.region.kinds[kind]
	local session, why = GatherRules.begin(rules, ledgerOf(player), {
		now = os.clock(),
		alive = isAlive(player),
		player = posOf(root),
		node = posOf(state.model.PrimaryPart),
		nodeReadyAt = state.readyAt,
		nodeId = nodeId,
		kind = kind,
		gesture = cfg.gesture,
		roll = random:NextNumber(),
		easy = easy,
	})
	if session == nil then
		return say(why or "loin")
	end
	state.open[player.UserId] = true
	sessionNode[player.UserId] = nodeId
	holdTool(player, cfg.tool)
	return {
		ok = true,
		token = session.token,
		duration = session.duration,
		sweet = session.sweet,
		width = session.width,
		tool = cfg.tool,
	}
end

local function finish(player: Player, token: number): { [string]: any }
	local ledger = ledgerOf(player)
	local open = ledger.open
	local state = if open ~= nil then nodes[open.nodeId] else nil
	local root = rootOf(player)
	local data = DataService.get(player)
	releaseSession(player)
	if
		open == nil
		or state == nil
		or root == nil
		or data == nil
		or state.model.PrimaryPart == nil
	then
		ledger.open = nil
		return say("pas_de_geste")
	end
	local now = os.clock()
	local outcome, why = GatherRules.finish(rules, ledger, {
		now = now,
		alive = isAlive(player),
		player = posOf(root),
		node = posOf(state.model.PrimaryPart),
		token = token,
	})
	if outcome == nil then
		return say(why or "pas_de_geste")
	end
	if state.stock <= 0 then
		return { ok = true, empty = true, units = 0 }
	end
	local cfg = state.region.kinds[state.node.kind]
	local others = 0
	for userId in state.open do
		if userId ~= player.UserId then
			others += 1
		end
	end
	local wanted = GatherRules.units(rules, outcome.tier)
	local taken = GatherRules.take(state.stock, wanted, others)
	local pool = GatherSpots.pool(
		cfg,
		rules,
		gameHour(),
		state.node.level,
		state.node.biome,
		outcome.tier == 2
	)
	local materialId = GatherSpots.choose(pool, random:NextNumber())
	local granted = GatherRules.capUnits(rules, ledger, now, taken)
	if materialId == nil or granted <= 0 then
		-- Le plafond d'unités est atteint : le gisement garde son stock.
		return say("plafond")
	end
	state.stock -= granted
	if state.stock <= 0 then
		state.stock = 0
		state.readyAt = now + cfg.respawn
		setActive(state.model, false)
	end
	LootService.apply(
		player,
		"recolte",
		{ ecus = 0, materials = { { id = materialId, count = granted } }, equipment = {} }
	)
	-- Après le butin : un fait de quête ne précède jamais la récolte réelle.
	pcall(
		GameEvents.emit,
		player,
		"resourceGathered",
		{ target = materialId, amount = granted, kind = state.node.kind }
	)
	local xp = GatherRules.xp(
		progression,
		rules,
		ledger,
		now,
		data.level,
		state.node.level,
		GatherRegions.xpMinutesPerGesture
	)
	if xp > 0 then
		ProgressionService.grant(player, xp, 0)
	end
	local material = MaterialData.byId[materialId]
	return {
		ok = true,
		material = materialId,
		name = if material ~= nil then material.name else materialId,
		units = granted,
		tier = outcome.tier,
		xp = xp,
	}
end

-- Gisement de récolte, utilisable par d'autres services (essais) : le nombre de gisements vivants.
function GatherRegionService.count(): number
	local n = 0
	for _ in nodes do
		n += 1
	end
	return n
end

function GatherRegionService.start()
	if started or (ServerConfig :: any).features.recolte ~= true then
		return
	end
	-- L'ancienne récolte (GatherService) et celle-ci ne tournent jamais ensemble : deux sources sans plafond commun.
	local config = ServerConfig :: any
	if table.find(config.profiles[config.profile].services, "GatherService") ~= nil then
		warn(
			"[GatherRegionService] GatherService est dans ce profil : récolte par région non démarrée"
		)
		return
	end
	started = true
	contexts = {}
	for id, region in GatherRegions.regions do
		if region.drapeau == nil or (ServerConfig :: any).features[region.drapeau] == true then
			local ctx: GatherSpots.Context = {
				reader = GatherShared.reader(),
				region = region,
				regionAt = Region.regionAt,
				seed = WORLD_SEED,
			}
			table.insert(contexts, if id == REGION_ID then 1 else #contexts + 1, ctx)
		end
	end
	local made = Instance.new("Folder")
	made.Name = "GatheringRegion"
	made.Parent = Workspace
	folder = made
	RemoteService.on("RecolteCommencer", begin)
	RemoteService.on("RecolteTerminer", finish)
	Players.PlayerRemoving:Connect(function(player: Player)
		releaseSession(player)
		GatherShared.forget(player)
	end)
	task.spawn(function()
		while started do
			local ok, err = (pcall :: any)(stream)
			if not ok then
				warn("[GatherRegionService] " .. tostring(err))
			end
			task.wait(STREAM_PERIOD)
		end
	end)
end

return GatherRegionService
