--!strict
-- Monde construit (Workspace.World) : étiquettes et invites des lieux, récolte, monstres des camps.
-- Utilisé à la place du prototype gris quand le monde existe. Tout est décidé côté serveur.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BalanceTuningApply = require(Shared.logic.BalanceTuningApply)
local Bestiary = require(Shared.data.Bestiary)
local CombatConfig = require(Shared.data.CombatConfig)
local ContinentData = require(Shared.data.ContinentData)
local MonsterAIData = require(Shared.data.MonsterAIData)
local Spawning = require(Shared.logic.Spawning)
local Strings = require(Shared.data.Strings)
local WorldData = require(Shared.data.WorldData)
local AuditLog = require(script.Parent.AuditLog)
local ClassService = require(script.Parent.ClassService)
local ForgeService = require(script.Parent.ForgeService)
local LootService = require(script.Parent.LootService)
local WildlifeData = require(Shared.data.WildlifeData)
local CombatService = require(script.Parent.CombatService)
local FinisherService = require(script.Parent.FinisherService)
local MonsterService = require(script.Parent.MonsterService)
local GameEvents = require(script.Parent.GameEvents)
local ProgressionService = require(script.Parent.ProgressionService)

type Monster = MonsterService.Monster

local WorldService = {}

local monsters: { Monster } = {}

-- Récoltes du village de départ : même nom de sorte que GatherData (succès, objectifs « récolter »).
local HARVEST_KIND: { [string]: string } = { ore = "minerai", wood = "arbre", herb = "herbe" }

-- Les monstres des camps reprennent les effets d'une espèce du bestiaire.
local CAMP_VFX: { [string]: string } = {
	monster_gelatin = "gelatin",
	monster_crab = "crabe_de_roche",
	monster_wolf = "loup_gris",
}

-- Monstres du continent : une meute par case autour des joueurs, hors des villes.
local CELL = 140
local SPAWN_CELLS = 1
local DESPAWN_DISTANCE = 520
local CITY_MARGIN = 60
local BOSS_ONE_IN = 45
local spawning = Spawning.new(Bestiary :: any, ContinentData :: any)
-- Oiseaux du ciel : trajectoire circulaire autour d'un point, au-dessus du sol.
type Flier = {
	cx: number,
	cz: number,
	groundY: number,
	altitude: number,
	radius: number,
	speed: number,
	phase: number,
}
local fliers: { [Monster]: Flier } = setmetatable({}, { __mode = "k" }) :: any
local packs: { [string]: { x: number, z: number, list: { Monster } } } = {}

local function addLabel(part: BasePart, text: string, height: number): TextLabel
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(190, 22)
	gui.StudsOffset = Vector3.new(0, height, 0)
	gui.MaxDistance = WorldData.labelDistance
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextColor3 = Color3.fromRGB(245, 236, 214)
	label.TextStrokeTransparency = 0.35
	label.Font = Enum.Font.Merriweather
	label.TextScaled = true
	label.Text = text
	label.Parent = gui
	gui.Parent = part
	return label
end

local function addPrompt(part: BasePart, objectText: string, actionText: string): ProximityPrompt
	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText = objectText
	prompt.ActionText = actionText
	prompt.MaxActivationDistance = WorldData.promptDistance
	prompt.RequiresLineOfSight = false
	prompt.Parent = part
	return prompt
end

local function setupPlaces(world: Instance)
	for _, item in world:GetDescendants() do
		if not item:IsA("BasePart") then
			continue
		end
		local labelKey = item:GetAttribute("LabelKey")
		if type(labelKey) == "string" then
			addLabel(item, Strings.get(labelKey), 4)
			local promptKey = item:GetAttribute("PromptKey")
			if type(promptKey) == "string" then
				item:SetAttribute("ClassShop", true)
				CollectionService:AddTag(item, ClassService.shopTag)
				addPrompt(item, Strings.get(labelKey), Strings.get(promptKey))
			end
		end
	end
end

local function setVisible(model: Instance, visible: boolean)
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			item.Transparency = if visible then 0 else 1
		end
	end
end

local function setupHarvest(world: Instance)
	local folder = world:FindFirstChild("Ressources")
	if folder == nil then
		return
	end
	for _, node in folder:GetChildren() do
		if not node:IsA("Model") or node.PrimaryPart == nil then
			continue
		end
		local core = node.PrimaryPart :: BasePart
		local kind = core:GetAttribute("Harvest")
		local data = (WorldData.harvest :: any)[kind]
		if data == nil then
			continue
		end
		local prompt = addPrompt(core, Strings.get(data.nameKey), Strings.get("harvest_action"))
		prompt.HoldDuration = WorldData.harvestHoldSeconds
		local available = true
		prompt.Triggered:Connect(function(player: Player)
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if not available or root == nil then
				return
			end
			local distance = ((root :: BasePart).Position - core.Position).Magnitude
			if distance > WorldData.promptDistance + 4 then
				return
			end
			if not ForgeService.addMaterial(player, data.material, data.count) then
				return
			end
			available = false
			prompt.Enabled = false
			setVisible(node, false)
			pcall(GameEvents.emit, player, "resourceGathered", {
				target = data.material,
				amount = data.count,
				kind = HARVEST_KIND[tostring(kind)],
			})
			AuditLog.record(
				"harvest",
				{ userId = player.UserId, material = data.material, count = data.count }
			)
			task.delay(data.respawnSeconds, function()
				available = true
				prompt.Enabled = true
				setVisible(node, true)
			end)
		end)
	end
end

local function refreshLabel(monster: Monster)
	-- Lus par le client (barre de vie des boss en haut de l'écran).
	monster.part:SetAttribute("Health", math.max(0, monster.health))
	monster.part:SetAttribute("MaxHealth", monster.maxHealth)
	local gui = monster.part:FindFirstChildOfClass("BillboardGui")
	local label = gui and gui:FindFirstChildOfClass("TextLabel")
	if label then
		label.Text = Strings.get(
			"monster_named_label",
			monster.name,
			monster.level,
			math.max(0, monster.health),
			monster.maxHealth
		)
	end
end

local function ball(parent: BasePart, offset: Vector3, size: Vector3, color: Color3): Part
	local part = Instance.new("Part")
	part.Shape = Enum.PartType.Ball
	part.Size = size
	part.CFrame = parent.CFrame * CFrame.new(offset)
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.Anchored = true
	part.CanCollide = false
	part.Parent = parent
	return part
end

local function makeMonster(nameKey: string, level: number, ground: Vector3, yaw: number): Monster
	local look = (WorldData.monsters :: any)[nameKey]
	local size = Vector3.new(look.size[1], look.size[2], look.size[3])
	local color = Color3.fromRGB(look.color[1], look.color[2], look.color[3])
	local part = Instance.new("Part")
	part.Name = nameKey
	-- Camp : même modèle que l'espèce du bestiaire associée (CAMP_VFX).
	if CAMP_VFX[nameKey] then
		part:SetAttribute("Species", CAMP_VFX[nameKey])
	end
	part.Size = size
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.Anchored = true
	part.CFrame = CFrame.new(ground + Vector3.new(0, size.Y / 2, 0)) * CFrame.Angles(0, yaw, 0)
	part:SetAttribute("Level", level)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = part
	local front = -size.Z / 2
	for _, side in { -1, 1 } do
		ball(
			part,
			Vector3.new(side * size.X * 0.18, size.Y * 0.2, front * 0.92),
			Vector3.one * 0.45,
			Color3.new(0.05, 0.05, 0.05)
		)
		if nameKey == "monster_crab" then
			ball(part, Vector3.new(side * size.X * 0.62, 0, front * 0.7), Vector3.one * 1.3, color)
		elseif nameKey == "monster_wolf" then
			ball(
				part,
				Vector3.new(side * 0.55, size.Y * 0.5, front * 0.7),
				Vector3.one * 0.7,
				color
			)
		end
	end
	if nameKey == "monster_wolf" then
		ball(part, Vector3.new(0, size.Y * 0.25, front), Vector3.one * 1.7, color)
	end
	local maxHealth = math.floor(
		ProgressionService.referenceDamage(level)
				* CombatConfig.killSecondsTarget
				/ CombatConfig.attackCooldown
			+ 0.5
	)
	local monster: Monster = {
		part = part,
		name = Strings.get(nameKey),
		level = level,
		health = maxHealth,
		maxHealth = maxHealth,
		vfxId = CAMP_VFX[nameKey] or nameKey,
		body = MonsterService.newBody(
			part,
			false,
			(MonsterAIData.campDamageFactor :: any)[nameKey] or 1
		),
	}
	addLabel(part, "", size.Y / 2 + 1.6)
	refreshLabel(monster)
	return monster
end

local function setupMonsters(world: Instance, folder: Instance)
	local camps = world:FindFirstChild("Camps")
	if camps == nil then
		return
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { Workspace.Terrain }
	local random = Random.new(11)
	for _, camp in camps:GetChildren() do
		if not camp:IsA("BasePart") then
			continue
		end
		local level = camp:GetAttribute("Level") :: number
		local count = camp:GetAttribute("Count") :: number
		local radius = camp:GetAttribute("Radius") :: number
		local nameKey = camp:GetAttribute("NameKey") :: string
		for i = 1, count do
			local angle = i / count * math.pi * 2
			local reach = radius * (0.35 + 0.2 * (i % 3))
			local x = camp.Position.X + math.cos(angle) * reach
			local z = camp.Position.Z + math.sin(angle) * reach
			local hit = Workspace:Raycast(Vector3.new(x, 600, z), Vector3.new(0, -800, 0), params)
			local ground = if hit then hit.Position else Vector3.new(x, camp.Position.Y, z)
			local monster = makeMonster(nameKey, level, ground, random:NextNumber(0, math.pi * 2))
			monster.part.Parent = folder
			table.insert(monsters, monster)
		end
	end
end

-- Taille d'une espèce du bestiaire (pour l'échelle des boss, variantes agrandies d'une espèce normale).
local function sizeOfSpecies(id: string): number?
	for _, zone in Bestiary.zones :: any do
		for _, species in zone.species do
			if species.id == id then
				return species.size
			end
		end
	end
	return nil
end

local random = Random.new()

-- Volume provisoire d'un monstre du bestiaire (en attendant l'import des modèles).
local function makeWild(spawn: any, level: number, ground: Vector3, yaw: number): Monster
	local species = spawn.species
	local main = species.colors[1]
	local color = Color3.fromRGB(main[1], main[2], main[3])
	local scale = math.clamp(species.size, if species.flying then 3 else 2, 16)
	local size = Vector3.new(scale, scale * 0.8, scale)
	local part = Instance.new("Part")
	part.Name = species.id
	-- Identifiant d'espèce : le client y cherche le modèle animé (ReplicatedStorage.MonsterVisuals).
	part:SetAttribute("Species", species.id)
	-- Un boss est la variante agrandie et plus énervée d'une espèce normale : le client reprend son modèle.
	if species.variantOf then
		part:SetAttribute("VariantOf", species.variantOf)
		local baseSize = sizeOfSpecies(species.variantOf)
		if baseSize then
			part:SetAttribute("VariantScale", species.size / baseSize)
		end
	end
	part.Size = size
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.Anchored = true
	local lift = if species.flying then (spawn.altitude or 20) else 0
	part.CFrame = CFrame.new(ground + Vector3.new(0, size.Y / 2 + lift, 0))
		* CFrame.Angles(0, yaw, 0)
	part:SetAttribute("Level", level)
	part:SetAttribute("Boss", spawn.boss == true)
	part:SetAttribute("Silhouette", species.silhouette)
	-- Faune sauvage : pacifique tant qu'on ne l'attaque pas ; les oiseaux volent vraiment.
	if species.animal then
		part:SetAttribute("Wildlife", species.animal)
		part:SetAttribute("Passive", true)
		if species.flying then
			part:SetAttribute("Flying", true)
		end
	end
	part:SetAttribute("DisplayName", species.name)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = part
	for _, side in { -1, 1 } do
		ball(
			part,
			Vector3.new(side * size.X * 0.18, size.Y * 0.2, -size.Z * 0.46),
			Vector3.one * (scale * 0.12),
			Color3.new(0.05, 0.05, 0.05)
		)
	end
	local baseHealth = math.floor(
		ProgressionService.referenceDamage(level)
				* CombatConfig.killSecondsTarget
				/ CombatConfig.attackCooldown
				* species.healthFactor
			+ 0.5
	)
	-- Correction d'équilibrage des espèces trop faibles (docs/equilibrage_correction.md) : repli sur les
	-- valeurs de base si la table de correction ne peut pas s'appliquer.
	local maxHealth, damageFactor = baseHealth, species.damageFactor
	local okTuned, tuned = pcall(BalanceTuningApply.scaledStats, species.id, {
		hp = baseHealth,
		damage = species.damageFactor,
	})
	if okTuned then
		maxHealth, damageFactor = tuned.hp, tuned.damage
	end
	local monster: Monster = {
		part = part,
		name = species.name,
		level = level,
		health = maxHealth,
		maxHealth = maxHealth,
		vfxId = species.id,
		body = MonsterService.newBody(part, spawn.boss, damageFactor),
	}
	addLabel(part, "", size.Y / 2 + 1.6)
	refreshLabel(monster)
	if species.flying then
		local radius = random:NextNumber(WildlifeData.skyRadius[1], WildlifeData.skyRadius[2])
		fliers[monster] = {
			cx = ground.X,
			cz = ground.Z,
			groundY = ground.Y,
			altitude = lift,
			radius = radius,
			speed = random:NextNumber(7, 12) * (if random:NextNumber() < 0.5 then -1 else 1),
			phase = random:NextNumber(0, math.pi * 2),
		}
	end
	return monster
end

local function isOpenCountry(x: number, z: number): boolean
	local start = ContinentData.start
	local half = ContinentData.startHalfSize
	if math.abs(x - start.x) < half and math.abs(z - start.z) < half then
		return false
	end
	for _, city in ContinentData.cities do
		if (x - city.x) ^ 2 + (z - city.z) ^ 2 < (city.radius + CITY_MARGIN) ^ 2 then
			return false
		end
	end
	return true
end

local function fillCell(folder: Instance, params: RaycastParams, cx: number, cz: number)
	local key = `{cx}:{cz}`
	if packs[key] then
		return
	end
	local centerX, centerZ = (cx + 0.5) * CELL, (cz + 0.5) * CELL
	if not isOpenCountry(centerX, centerZ) then
		return
	end
	local zone = spawning.zoneAt(centerX, centerZ)
	if zone == nil then
		return
	end
	local seed = (cx * 73856093 + cz * 19349663) % 2147483647
	local random = Random.new(seed)
	local spawns: { any } = {}
	-- Faune sauvage (niveaux 10 à 25), plus présente en prairie, champs et forêt.
	local habitat = (WildlifeData.habitat :: any)[zone.region] or 0.3
	local totalWeight = 0
	for _, species in WildlifeData.species do
		totalWeight += species.weight
	end
	for _ = 1, random:NextInteger(0, math.ceil(habitat * 3)) do
		local at = random:NextNumber() * totalWeight
		for _, species in WildlifeData.species do
			at -= species.weight
			if at <= 0 then
				table.insert(spawns, {
					species = species,
					level = random:NextInteger(species.minLevel, species.maxLevel),
					boss = false,
					altitude = random:NextNumber(
						WildlifeData.skyAltitude[1],
						WildlifeData.skyAltitude[2]
					),
				})
				break
			end
		end
	end
	if seed % BOSS_ONE_IN == 0 then
		local bosses = spawning.bosses(zone.id)
		table.insert(spawns, bosses[1 + seed % #bosses])
	else
		for i = 1, random:NextInteger(2, 4) do
			table.insert(spawns, spawning.roll(zone.id, seed + i))
		end
	end
	local pack = { x = centerX, z = centerZ, list = {} :: { Monster } }
	for _, spawn in spawns do
		local x = centerX + random:NextNumber(-45, 45)
		local z = centerZ + random:NextNumber(-45, 45)
		local hit = Workspace:Raycast(Vector3.new(x, 900, z), Vector3.new(0, -1100, 0), params)
		if hit == nil or hit.Material == Enum.Material.Water then
			continue
		end
		local level = spawn.level
		-- Autour du village de départ, les niveaux montent avec la distance.
		if zone.minLevel == 1 and not spawn.boss and not spawn.species.animal then
			local start = ContinentData.start
			local away = math.sqrt((x - start.x) ^ 2 + (z - start.z) ^ 2)
			level = math.min(level, math.max(3, math.floor(away / 350)))
		end
		local monster = makeWild(spawn, level, hit.Position, random:NextNumber(0, math.pi * 2))
		monster.part.Parent = folder
		table.insert(monsters, monster)
		table.insert(pack.list, monster)
	end
	-- Terrain pas encore généré : on réessaiera au prochain passage.
	if #pack.list > 0 then
		packs[key] = pack
	end
end

local function updateWild(folder: Instance, params: RaycastParams)
	local positions: { Vector3 } = {}
	for _, player in Players:GetPlayers() do
		local character = player.Character
		if character then
			table.insert(positions, character:GetPivot().Position)
		end
	end
	for _, p in positions do
		local cx, cz = math.floor(p.X / CELL), math.floor(p.Z / CELL)
		for dx = -SPAWN_CELLS, SPAWN_CELLS do
			for dz = -SPAWN_CELLS, SPAWN_CELLS do
				fillCell(folder, params, cx + dx, cz + dz)
			end
		end
	end
	if #positions == 0 then
		return
	end
	for key, pack in packs do
		local near = false
		for _, p in positions do
			if (p.X - pack.x) ^ 2 + (p.Z - pack.z) ^ 2 < DESPAWN_DISTANCE ^ 2 then
				near = true
			end
		end
		if not near then
			for _, monster in pack.list do
				local index = table.find(monsters, monster)
				if index then
					table.remove(monsters, index)
				end
				monster.part:Destroy()
			end
			packs[key] = nil
		end
	end
end

-- Monstre posé à la demande (lieux à explorer) : même corps et mêmes règles que les meutes du continent.
function WorldService.spawnSpecial(
	spawn: any,
	level: number,
	ground: Vector3,
	yaw: number,
	parent: Instance,
	displayName: string?
): Monster
	local monster = makeWild(spawn, level, ground, yaw)
	if displayName then
		monster.name = displayName
		refreshLabel(monster)
	end
	monster.part.Parent = parent
	table.insert(monsters, monster)
	return monster
end

function WorldService.removeMonster(monster: Monster)
	local index = table.find(monsters, monster)
	if index then
		table.remove(monsters, index)
	end
	monster.part:Destroy()
end

local function kill(monster: Monster, player: Player)
	local xp, ecus = ProgressionService.rewardKill(player, monster.level)
	AuditLog.record(
		"kill",
		{ userId = player.UserId, monsterLevel = monster.level, xp = xp, ecus = ecus }
	)
	-- Le fait dit quoi (espèce) et où (zone de chasse, région) : un objectif « abattre » peut viser l'un des trois.
	local at = monster.part.Position
	local zone = spawning.zoneAt(at.X, at.Z)
	local fact = {
		species = monster.vfxId,
		zone = if zone ~= nil then zone.id else nil,
		region = if zone ~= nil then zone.region else nil,
	}
	if monster.body.boss then
		pcall(GameEvents.emit, player, "bossKilled", {
			target = monster.vfxId,
			species = fact.species,
			zone = fact.zone,
			region = fact.region,
		})
		pcall(GameEvents.emit, player, "kill", { target = monster.vfxId })
		LootService.bossDrop(player, monster.vfxId, monster.level)
	else
		pcall(GameEvents.emit, player, "monsterKilled", fact)
	end
	-- Butin : dépouille du gibier, ou matériau de silhouette des monstres ordinaires.
	local wildlife = monster.part:GetAttribute("Wildlife")
	if type(wildlife) == "string" then
		LootService.wildlifeDrop(player, wildlife, monster.level)
	elseif not monster.body.boss then
		local silhouette = monster.part:GetAttribute("Silhouette")
		if type(silhouette) == "string" then
			LootService.monsterDrop(player, monster.vfxId, silhouette, monster.level)
		end
	end
	-- Un oiseau touché tombe au sol avant de disparaître.
	if monster.part:GetAttribute("Flying") then
		local ray = RaycastParams.new()
		ray.FilterType = Enum.RaycastFilterType.Include
		ray.FilterDescendantsInstances = { Workspace.Terrain }
		local hit = Workspace:Raycast(monster.part.Position, Vector3.new(0, -400, 0), ray)
		if hit then
			monster.part:PivotTo(
				CFrame.new(hit.Position + Vector3.new(0, monster.part.Size.Y / 2, 0))
			)
		end
	end
	-- Avant de cacher et de replacer le monstre : la finition en prend une copie.
	FinisherService.onMonsterKill(player, monster.part, monster.body.boss)
	MonsterService.playDeath(monster)
	MonsterService.reset(monster)
	setVisible(monster.part, false)
	monster.part.Transparency = 1
	local gui = monster.part:FindFirstChildOfClass("BillboardGui")
	if gui then
		gui.Enabled = false
	end
	task.delay(WorldData.monsterRespawnSeconds, function()
		monster.health = monster.maxHealth
		setVisible(monster.part, true)
		monster.part.Transparency = 0
		if gui then
			gui.Enabled = true
		end
		refreshLabel(monster)
	end)
end

-- Retire des points de vie (attaque normale ou compétence) et gère la mort.
local function damageMonster(monster: Monster, amount: number, player: Player)
	if monster.health <= 0 then
		return
	end
	monster.health -= math.floor(amount + 0.5)
	refreshLabel(monster)
	local color = monster.part.Color
	if color ~= Color3.new(1, 1, 1) then
		monster.part.Color = Color3.new(1, 1, 1)
		task.delay(0.08, function()
			monster.part.Color = color
		end)
	end
	if monster.health <= 0 then
		monster.part.Color = color
		kill(monster, player)
	else
		MonsterService.provoke(monster, player)
	end
end

local function foes(): { CombatService.Foe }
	local list: { CombatService.Foe } = {}
	for _, monster in monsters do
		if monster.health <= 0 then
			continue
		end
		table.insert(list, {
			key = monster,
			part = monster.part :: BasePart,
			effects = monster.body.effects,
			alive = function(): boolean
				return monster.health > 0 and monster.part.Parent ~= nil
			end,
			damage = function(amount: number, player: Player)
				damageMonster(monster, amount, player)
			end,
			engaged = function(): boolean
				return MonsterService.isEngaged(monster)
			end,
		})
	end
	return list
end

-- Gélatin, le slime de la cinématique : le client le cherche dans Workspace.Greybox.
local function makeIntro(folder: Instance, position: Vector3)
	local intro = Instance.new("Part")
	intro.Name = "IntroSlime"
	intro.Shape = Enum.PartType.Ball
	intro.Size = Vector3.new(5, 4.2, 5)
	intro.Position = position
	intro.Anchored = true
	intro.CanCollide = false
	intro.Color = Color3.fromRGB(110, 210, 130)
	intro.Material = Enum.Material.SmoothPlastic
	intro.Transparency = 0.1
	for _, side in { -1, 1 } do
		local eye = ball(
			intro,
			Vector3.new(side * 0.95, 0.5, -2.3),
			Vector3.new(0.9, 1.1, 0.5),
			Color3.new(1, 1, 1)
		)
		eye.Name = "Eye"
		eye.Material = Enum.Material.Neon
	end
	intro.Parent = folder
end

function WorldService.start(world: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "Greybox"
	local position = world:GetAttribute("IntroPosition")
	if typeof(position) == "Vector3" then
		makeIntro(folder, position)
	end
	setupPlaces(world)
	setupHarvest(world)
	setupMonsters(world, folder)
	folder.Parent = Workspace
	MonsterService.start(monsters, world:GetAttribute("Continent") == true, refreshLabel)
	if world:GetAttribute("Continent") then
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Include
		params.FilterDescendantsInstances = { Workspace.Terrain }
		task.spawn(function()
			while true do
				updateWild(folder, params)
				task.wait(2)
			end
		end)
	end
	task.spawn(function()
		while true do
			task.wait(0.12)
			local t = os.clock()
			for monster, f in fliers do
				if monster.part.Parent == nil then
					fliers[monster] = nil
				elseif monster.health > 0 then
					local a = f.phase + t * f.speed / f.radius
					local y = f.groundY
						+ f.altitude
						+ math.sin(t * 0.7 + f.phase) * 2
						+ monster.part.Size.Y / 2
					local position =
						Vector3.new(f.cx + math.cos(a) * f.radius, y, f.cz + math.sin(a) * f.radius)
					local sign = if f.speed < 0 then -1 else 1
					local ahead = position + Vector3.new(-math.sin(a) * sign, 0, math.cos(a) * sign)
					monster.part:PivotTo(CFrame.lookAt(position, ahead))
				end
			end
		end
	end)
	CombatService.registerFoes(foes)
	AuditLog.record("world_ready", { monsters = #monsters })
end

return WorldService
