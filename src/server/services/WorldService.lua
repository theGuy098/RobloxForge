--!strict
-- Monde construit (Workspace.World) : étiquettes et invites des lieux, récolte, monstres des camps.
-- Utilisé à la place du prototype gris quand le monde existe. Tout est décidé côté serveur.

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BalanceTuningApply = require(Shared.logic.BalanceTuningApply)
local Bestiary = require(Shared.data.Bestiary)
local Retires = require(Shared.data.monstres.retires)
local BossDeMondeData = require(Shared.data.BossDeMondeData)
local BossRespawn = require(Shared.data.donjons.Reapparition)
local BossScaling = require(Shared.logic.BossScaling)
local CarteRelief = require(Shared.logic.CarteRelief)
local LocalZones = require(Shared.logic.LocalZones)
local Reapparition = require(Shared.logic.MonsterAIReapparition)
local CombatConfig = require(Shared.data.CombatConfig)
local ContinentData = require(Shared.data.ContinentData)
local MonsterAIData = require(Shared.data.MonsterAIData)
local ServerConfig = require(Shared.data.ServerConfig)
local Faune = require(Shared.logic.Faune)
local GameClock = require(Shared.logic.GameClock)
local WorldPlaces = require(Shared.logic.WorldPlaces)
local SlimeIntroModel = require(Shared.logic.monstres.SlimeIntroModel)
local Spawning = require(Shared.logic.Spawning)
local Strings = require(Shared.data.Strings)
local WorldData = require(Shared.data.WorldData)
local CreaturesRares = require(Shared.data.monstres.creatures_rares)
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
local SuccesEnvois = require(script.Parent.SuccesEnvois)
local BossDeMonde = require(script.Parent.BossDeMonde)
local BossMondeCombat = require(script.Parent.BossMondeCombat)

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
	monster_rat_des_cales = "rat_des_cales",
	monster_mouette_charognarde = "mouette_charognarde",
	monster_naufrage_errant = "naufrage_errant",
	monster_mulot_meunier = "mulot_meunier",
	monster_heron_de_sel = "heron_de_sel",
	monster_epouvantail_cendre = "epouvantail_cendre",
	monster_vieux_crabe_roi = "vieux_crabe_roi",
}
-- Camps dont le monstre est un boss (contour et proportions de boss côté client, attribut Boss du Part).
local CAMP_BOSS: { [string]: boolean } = { monster_vieux_crabe_roi = true }

-- Monstres du continent : une meute par case autour des joueurs, hors des villes.
local CELL = 140
local SPAWN_CELLS = 1
local DESPAWN_DISTANCE = 520
local CITY_MARGIN = 60
local BOSS_ONE_IN = 45
local spawning = Spawning.new(Bestiary :: any, ContinentData :: any)
local regionOfZone: { [string]: string } = {}
for _, zone in Bestiary.zones :: any do
	regionOfZone[zone.id] = zone.region
end
-- Combat en cours contre un boss : dégâts par joueur, et ses valeurs de départ pour l'échelle.
type Fight = {
	damage: { [number]: number },
	order: { number },
	baseHealth: number,
	baseDamage: number,
}
local fights: { [Monster]: Fight } = setmetatable({}, { __mode = "k" }) :: any
-- Un boss de meute tué ne revient pas avant son délai, même si sa case est vidée puis repeuplée.
local bossCell: { [Monster]: string } = setmetatable({}, { __mode = "k" }) :: any
local bossDownUntil: { [string]: number } = {}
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
-- Faune terrestre : état de comportement (voir Faune.decide) ; clés faibles, nettoyé avec les Parts détruits.
type WildState = {
	species: Faune.Species,
	provokedUntil: number,
	fleeUntil: number,
	alert: boolean,
}
local wild: { [Monster]: WildState } = setmetatable({}, { __mode = "k" }) :: any
-- Faune du monde local : apparition par biome (voir fillLocalCell) ; la liste sert au plafond global.
local localCount = 0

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
			-- Fait de quête et de succès, après la récolte réelle (même contrat que GatherService).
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

-- Famille de butin (`silhouette`) d'une espèce du bestiaire : sans elle, un monstre de camp ne lâchait aucun matériau.
local silhouetteOf: { [string]: string } = {}
for _, zone in Bestiary.zones :: any do
	for _, species in zone.species do
		silhouetteOf[species.id] = species.silhouette
	end
end

local function makeMonster(nameKey: string, level: number, ground: Vector3, yaw: number): Monster
	local rare = CreaturesRares.byKey[nameKey]
	local look: any = rare or (WorldData.monsters :: any)[nameKey]
	local size = Vector3.new(look.size[1], look.size[2], look.size[3])
	local color = Color3.fromRGB(look.color[1], look.color[2], look.color[3])
	local part = Instance.new("Part")
	part.Name = nameKey
	-- Camp : même modèle que l'espèce du bestiaire associée (CAMP_VFX).
	if CAMP_VFX[nameKey] then
		part:SetAttribute("Species", CAMP_VFX[nameKey])
		part:SetAttribute("Boss", CAMP_BOSS[nameKey] == true)
		part:SetAttribute("Silhouette", silhouetteOf[CAMP_VFX[nameKey]])
	elseif rare ~= nil then
		-- Créature rare : son propre modèle, sa famille de butin.
		part:SetAttribute("Species", rare.id)
		part:SetAttribute("Boss", false)
		part:SetAttribute("Rare", true)
		part:SetAttribute("Silhouette", rare.silhouette)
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
				* (if rare ~= nil then CreaturesRares.HEALTH_FACTOR else 1)
			+ 0.5
	)
	local monster: Monster = {
		part = part,
		name = Strings.get(nameKey),
		level = level,
		health = maxHealth,
		maxHealth = maxHealth,
		vfxId = if rare ~= nil then rare.id else CAMP_VFX[nameKey] or nameKey,
		body = MonsterService.newBody(
			part,
			false,
			if rare ~= nil
				then rare.damageFactor
				else (MonsterAIData.campDamageFactor :: any)[nameKey] or 1
		),
	}
	addLabel(part, "", size.Y / 2 + 1.6)
	-- Boss de data/boss (drapeaux bossPhasesNouveaux et bossTelegraph) : nil, donc rien ne change, s'ils sont éteints.
	local fiche = if rare ~= nil then BossMondeCombat.fiche(rare.id) else nil
	if fiche ~= nil then
		part:SetAttribute("Boss", true)
		monster.body.boss = true
		monster.health = math.floor(
			ProgressionService.referenceDamage(level)
					/ CombatConfig.attackCooldown
					* fiche.healthSeconds
				+ 0.5
		)
		monster.maxHealth = monster.health
		BossMondeCombat.adopte(monster, fiche)
	end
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
		-- Un boss est seul dans son repaire.
		local rare = CreaturesRares.byKey[nameKey]
		if rare ~= nil and BossMondeCombat.fiche(rare.id) ~= nil then
			count = 1
		end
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
		part:SetAttribute("Defends", species.defends == true)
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
	if species.animal and not species.flying and species.run then
		wild[monster] = { species = species, provokedUntil = 0, fleeUntil = 0, alert = false }
	end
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
	local dice = Random.new(seed)
	local spawns: { any } = {}
	-- Faune sauvage (niveaux 10 à 25), plus présente en prairie, champs et forêt.
	local habitat = (WildlifeData.habitat :: any)[zone.region] or 0.3
	local totalWeight = 0
	for _, species in WildlifeData.species do
		totalWeight += species.weight
	end
	for _ = 1, dice:NextInteger(0, math.ceil(habitat * 3)) do
		local at = dice:NextNumber() * totalWeight
		for _, species in WildlifeData.species do
			at -= species.weight
			if at <= 0 then
				table.insert(spawns, {
					species = species,
					level = dice:NextInteger(species.minLevel, species.maxLevel),
					boss = false,
					altitude = dice:NextNumber(
						WildlifeData.skyAltitude[1],
						WildlifeData.skyAltitude[2]
					),
				})
				break
			end
		end
	end
	local bosses = if seed % BOSS_ONE_IN == 0
		then BossDeMonde.filtre(spawning.bosses(zone.id))
		else {}
	if #bosses > 0 then
		if os.clock() < (bossDownUntil[key] or 0) then
			return
		end
		table.insert(spawns, bosses[1 + seed % #bosses])
	else
		for i = 1, dice:NextInteger(2, 4) do
			table.insert(spawns, spawning.roll(zone.id, seed + i))
		end
	end
	local pack = { x = centerX, z = centerZ, list = {} :: { Monster } }
	for _, spawn in spawns do
		local x = centerX + dice:NextNumber(-45, 45)
		local z = centerZ + dice:NextNumber(-45, 45)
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
		local monster = makeWild(spawn, level, hit.Position, dice:NextNumber(0, math.pi * 2))
		monster.part.Parent = folder
		table.insert(monsters, monster)
		table.insert(pack.list, monster)
		if spawn.boss then
			bossCell[monster] = key
		end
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

-- ---------------------------------------------------------------------------------------------------------------
-- Faune du monde local (la faune du continent est peuplée par fillCell). Une case de Faune.config.cell studs reçoit
-- au plus un groupe, tiré par biome (prairie, lisière, rivage, ciel) et par heure du jeu, loin des villes, des
-- camps de monstres et de l'apparition, jamais dans l'eau ni sur une route (Faune.materialBiome). Le nombre total est
-- plafonné (Faune.cap) pour le mobile. Graine fixe par case : le même monde donne la même faune.

local SKY_GROUP_CHANCE = 0.22
local PROBE_DIRECTIONS =
	{ Vector3.new(1, 0, 0), Vector3.new(-1, 0, 0), Vector3.new(0, 0, 1), Vector3.new(0, 0, -1) }
local FLEE_PERIOD = 0.3
local FLEE_STEP_MAX = 0.5

local function gameHour(): number
	return GameClock.hour(
		ServerConfig.features.dayNightWeather,
		Workspace:GetServerTimeNow(),
		Lighting.ClockTime
	)
end

-- Lieux à éviter dans le monde local : villes, camps de monstres, apparition des joueurs.
local function avoidedPlaces(world: Instance): ({ Faune.Place }, { Faune.Place }, { Faune.Place })
	local cities: { Faune.Place } = {}
	for _, city in WorldPlaces.cities(false) do
		table.insert(cities, { x = city.x, z = city.z, radius = city.radius })
	end
	local camps: { Faune.Place } = {}
	local campFolder = world:FindFirstChild("Camps")
	if campFolder then
		for _, camp in campFolder:GetChildren() do
			if camp:IsA("BasePart") then
				local radius = camp:GetAttribute("Radius")
				table.insert(camps, {
					x = camp.Position.X,
					z = camp.Position.Z,
					radius = if type(radius) == "number" then radius else 40,
				})
			end
		end
	end
	local start: { Faune.Place } = {}
	local intro = world:GetAttribute("IntroPosition")
	if typeof(intro) == "Vector3" then
		table.insert(start, { x = intro.X, z = intro.Z, radius = 0 })
	end
	for _, item in Workspace:GetDescendants() do
		if item:IsA("SpawnLocation") then
			table.insert(start, { x = item.Position.X, z = item.Position.Z, radius = 0 })
		end
	end
	return cities, camps, start
end

local function groundHit(params: RaycastParams, x: number, z: number): RaycastResult?
	return Workspace:Raycast(Vector3.new(x, 900, z), Vector3.new(0, -1100, 0), params)
end

-- Biome du sol en (x, z), ou nil (eau, route, roche, sol nu...). Le rivage est du sable proche de l'eau.
local function biomeAt(params: RaycastParams, x: number, z: number): (string?, RaycastResult?)
	local hit = groundHit(params, x, z)
	if hit == nil then
		return nil, nil
	end
	local material = hit.Material.Name
	local nearWater = false
	if material == "Sand" then
		for _, direction in PROBE_DIRECTIONS do
			local probe = groundHit(
				params,
				x + direction.X * Faune.config.waterProbe,
				z + direction.Z * Faune.config.waterProbe
			)
			if probe and probe.Material == Enum.Material.Water then
				nearWater = true
				break
			end
		end
	end
	return Faune.materialBiome(material, nearWater), hit
end

local function fillLocalCell(
	folder: Instance,
	params: RaycastParams,
	cx: number,
	cz: number,
	places: {
		cities: { Faune.Place },
		camps: { Faune.Place },
		start: { Faune.Place },
	},
	hour: number,
	playerCount: number
)
	local key = `L{cx}:{cz}`
	if packs[key] then
		return
	end
	if localCount >= Faune.cap(playerCount) then
		return
	end
	local cfg = Faune.config
	local rng = Random.new(Faune.cellSeed(cx, cz))
	local pack = { x = (cx + 0.5) * cfg.cell, z = (cz + 0.5) * cfg.cell, list = {} :: { Monster } }
	packs[key] = pack -- même une case vide est marquée : le terrain local ne change pas
	local list = WildlifeData.species :: { any }
	for _ = 1, cfg.candidatesPerCell do
		local x = (cx + rng:NextNumber()) * cfg.cell
		local z = (cz + rng:NextNumber()) * cfg.cell
		if
			not (
				Faune.farFrom(x, z, places.cities, cfg.cityMargin)
				and Faune.farFrom(x, z, places.camps, cfg.campMargin)
				and Faune.farFrom(x, z, places.start, cfg.startMargin)
			)
		then
			continue
		end
		local ground, hit = biomeAt(params, x, z)
		if ground == nil or hit == nil then
			continue
		end
		local wantSky = rng:NextNumber() < SKY_GROUP_CHANCE
		local species =
			Faune.pickSpecies(list, if wantSky then "ciel" else ground, rng:NextNumber(), hour)
		if species == nil then
			continue
		end
		local count = Faune.groupSize(species, rng:NextNumber())
		for _ = 1, count do
			if localCount >= Faune.cap(playerCount) then
				break
			end
			local mx = x + rng:NextNumber(-cfg.groupSpread, cfg.groupSpread)
			local mz = z + rng:NextNumber(-cfg.groupSpread, cfg.groupSpread)
			local memberBiome, memberHit = biomeAt(params, mx, mz)
			-- Un animal de terre reste dans son biome ; un oiseau du ciel vole au-dessus de n'importe quel sol valable.
			if
				memberHit == nil
				or memberBiome == nil
				or (not species.flying and memberBiome ~= ground)
			then
				continue
			end
			local spawn = {
				species = species,
				level = rng:NextInteger(species.minLevel, species.maxLevel),
				boss = false,
				altitude = rng:NextNumber(WildlifeData.skyAltitude[1], WildlifeData.skyAltitude[2]),
			}
			local monster =
				makeWild(spawn, spawn.level, memberHit.Position, rng:NextNumber(0, math.pi * 2))
			monster.part.Parent = folder
			table.insert(monsters, monster)
			table.insert(pack.list, monster)
			localCount += 1
		end
		break -- un groupe par case
	end
end

local function playerPositions(): { Vector3 }
	local positions: { Vector3 } = {}
	for _, player in Players:GetPlayers() do
		local character = player.Character
		if character then
			table.insert(positions, character:GetPivot().Position)
		end
	end
	return positions
end

local function updateLocalFauna(
	folder: Instance,
	params: RaycastParams,
	places: {
		cities: { Faune.Place },
		camps: { Faune.Place },
		start: { Faune.Place },
	}
)
	local positions = playerPositions()
	if #positions == 0 then
		return
	end
	-- Faune vivante du monde local (les bêtes tuées ne comptent plus dans le plafond).
	localCount = 0
	for key, pack in packs do
		if string.sub(key, 1, 1) == "L" then
			for _, monster in pack.list do
				if monster.health > 0 and monster.part.Parent ~= nil then
					localCount += 1
				end
			end
		end
	end
	local hour = gameHour()
	for _, p in positions do
		for _, cell in Faune.cellsAround(p.X, p.Z) do
			fillLocalCell(folder, params, cell[1], cell[2], places, hour, #positions)
		end
	end
	for key, pack in packs do
		if string.sub(key, 1, 1) ~= "L" then
			continue
		end
		local near = false
		for _, p in positions do
			if (p.X - pack.x) ^ 2 + (p.Z - pack.z) ^ 2 < Faune.config.despawnDistance ^ 2 then
				near = true
				break
			end
		end
		if not near then
			for _, monster in pack.list do
				local index = table.find(monsters, monster)
				if index then
					table.remove(monsters, index)
				end
				wild[monster] = nil
				fliers[monster] = nil
				monster.part:Destroy()
			end
			packs[key] = nil
		end
	end
end

-- Comportement de la faune terrestre (continent et monde local) : brouter (gestes du client), lever la tête quand
-- un joueur approche (attribut Alerte), fuir (déplacement ici ; l'allure de course et l'envol sont déduits du
-- mouvement par le client). Rien n'est évalué pour un animal à plus de Faune.config.watchRadius des joueurs.
local function fleeStep(
	monster: Monster,
	threats: { { x: number, z: number } },
	step: number,
	params: RaycastParams
): boolean
	local part = monster.part
	local position = part.Position
	for attempt = 0, Faune.fleeAttempts - 1 do
		local dx, dz = Faune.fleeDirection(position.X, position.Z, threats, attempt)
		local nx, nz = position.X + dx * step, position.Z + dz * step
		local hit = groundHit(params, nx, nz)
		if
			hit
			and hit.Material ~= Enum.Material.Water
			and math.abs(hit.Position.Y - (position.Y - part.Size.Y / 2)) < step * 1.2 + 2
		then
			local here = Vector3.new(nx, hit.Position.Y + part.Size.Y / 2, nz)
			part:PivotTo(CFrame.lookAt(here, here + Vector3.new(dx, 0, dz)))
			-- La poursuite du monstre (MonsterService) revient vers son point d'attache : on le déplace avec lui.
			monster.body.home = part.CFrame
			return true
		end
	end
	return false
end

local function updateBehavior(params: RaycastParams, dt: number)
	local positions = playerPositions()
	if #positions == 0 then
		return
	end
	local now = os.clock()
	local hour = gameHour()
	local watch = Faune.config.watchRadius
	local release = Faune.config.fleeRelease
	for monster, state in wild do
		local part = monster.part
		if part.Parent == nil or monster.health <= 0 then
			wild[monster] = nil
			continue
		end
		local position = part.Position
		local nearest = math.huge
		for _, p in positions do
			local d = (p.X - position.X) ^ 2 + (p.Z - position.Z) ^ 2
			if d < nearest then
				nearest = d
			end
		end
		nearest = math.sqrt(nearest)
		if nearest > watch and now >= state.fleeUntil then
			if state.alert then
				state.alert = false
				part:SetAttribute("Alerte", false)
			end
			continue
		end
		local resting = Faune.resting(state.species.animal, hour)
		local provoked = now < state.provokedUntil
		local mode = Faune.decide(state.species, nearest, provoked, resting)
		if mode == "fuite" and now >= state.fleeUntil then
			state.fleeUntil = now + Faune.config.fleeMax
		elseif now < state.fleeUntil and nearest < release then
			mode = "fuite"
		end
		local alert = mode == "alerte" or mode == "fuite"
		if alert ~= state.alert then
			state.alert = alert
			part:SetAttribute("Alerte", alert)
		end
		if mode == "fuite" then
			local threats: { { x: number, z: number } } = {}
			for _, p in positions do
				if (p.X - position.X) ^ 2 + (p.Z - position.Z) ^ 2 < release ^ 2 then
					table.insert(threats, { x = p.X, z = p.Z })
				end
			end
			if #threats == 0 then
				state.fleeUntil = 0
			else
				fleeStep(monster, threats, state.species.run * math.min(dt, FLEE_STEP_MAX), params)
			end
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

-- Oublie le combat en cours (boss soigné ou mort) et rend au boss ses valeurs de départ.
local function clearFight(monster: Monster)
	local fight = fights[monster]
	if fight == nil then
		return
	end
	fights[monster] = nil
	local full = monster.health >= monster.maxHealth
	monster.maxHealth = fight.baseHealth
	monster.body.damageFactor = fight.baseDamage
	if full then
		monster.health = fight.baseHealth
	end
end

local function healed(monster: Monster)
	clearFight(monster)
	refreshLabel(monster)
end

-- Note les dégâts d'un joueur sur un boss. Drapeau bossEchelle : chaque nouveau combattant renforce le boss
-- (BossScaling), sans changer sa part de vie restante.
local function joinFight(monster: Monster, player: Player, amount: number)
	local fight = fights[monster]
	if fight == nil then
		fight = {
			damage = {},
			order = {},
			baseHealth = monster.maxHealth,
			baseDamage = monster.body.damageFactor,
		}
		fights[monster] = fight
	end
	local id = player.UserId
	if fight.damage[id] == nil then
		fight.damage[id] = 0
		table.insert(fight.order, id)
		if
			(ServerConfig.features :: any).bossEchelle == true
			and not BossMondeCombat.pilote(monster)
		then
			local factors = BossScaling.factors(#fight.order)
			local maxHealth = math.floor(fight.baseHealth * factors.hpMul + 0.5)
			local left = monster.health / monster.maxHealth
			monster.maxHealth = maxHealth
			monster.health = math.max(1, math.floor(left * maxHealth + 0.5))
			monster.body.damageFactor = fight.baseDamage * factors.damageMul
		end
	end
	fight.damage[id] += math.min(amount, monster.health)
end

-- Vainqueurs d'un monstre et leur part. Monstre ordinaire : qui l'achève. Boss : tous ceux qui ont vraiment pris
-- part au combat et sont encore là, au prorata des dégâts (BossScaling.lootShare, 5 % au moins).
local function winnersOf(monster: Monster, killer: Player): { LootService.Winner }
	local fight = fights[monster]
	local winners: { LootService.Winner } = {}
	if fight then
		local present: { number } = {}
		for _, id in fight.order do
			if Players:GetPlayerByUserId(id) then
				table.insert(present, id)
			end
		end
		local shares = BossScaling.lootShare(present, fight.damage)
		for _, id in present do
			if shares[id] then
				table.insert(
					winners,
					{ player = Players:GetPlayerByUserId(id), share = shares[id] }
				)
			end
		end
	end
	if #winners == 0 then
		table.insert(winners, { player = killer, share = 1 })
	end
	return winners
end

local function payKill(monster: Monster, winner: Player, share: number, rare: boolean)
	local xp, ecus = ProgressionService.rewardKill(
		winner,
		monster.level,
		(if rare then CreaturesRares.REWARD_FACTOR else 1) * share,
		monster.vfxId
	)
	AuditLog.record(
		"kill",
		{ userId = winner.UserId, monsterLevel = monster.level, xp = xp, ecus = ecus }
	)
end

local function kill(monster: Monster, player: Player)
	local rare = monster.part:GetAttribute("Rare") == true
	-- L'attribut couvre aussi le boss d'un camp, dont le corps garde les règles d'un monstre ordinaire.
	local isBoss = monster.part:GetAttribute("Boss") == true
	local winners = winnersOf(monster, player)
	-- Boss de monde : une seule paie par joueur et par apparition.
	local mondial = BossDeMonde.estMondial(monster)
	if mondial then
		winners = BossDeMonde.primes(monster, winners)
	end
	for _, winner in winners do
		payKill(
			monster,
			winner.player,
			winner.share * (if mondial then BossDeMondeData.recompense else 1),
			rare
		)
	end
	-- Le fait dit quoi (espèce) et où (zone de chasse, région) : un objectif « abattre » peut viser l'un des trois.
	-- Monde local : les zones du bestiaire n'y sont pas ; GameEvents déduit la zone de la position et du camp.
	local at = monster.part.Position
	local continent = WorldPlaces.isContinent(Workspace:FindFirstChild("World"))
	local zone = if continent then spawning.zoneAt(at.X, at.Z) else nil
	local region = if zone ~= nil then zone.region else nil
	if not continent then
		local zoneId = LocalZones.ofCamp(monster.part.Name) or LocalZones.zoneAt(at.X, at.Z)
		region = (if zoneId then regionOfZone[zoneId] else nil) or LocalZones.regionAt(at.X, at.Z)
	end
	local fact = {
		target = if zone ~= nil then zone.id else nil,
		species = monster.vfxId,
		zone = if zone ~= nil then zone.id else nil,
		region = region,
		position = at,
		camp = monster.part.Name,
	}
	pcall(SuccesEnvois.monstre, fact, rare or (isBoss and not monster.body.boss), gameHour)
	for _, winner in winners do
		if monster.body.boss then
			local charge = {
				target = monster.vfxId,
				species = fact.species,
				zone = fact.zone,
				region = fact.region,
			}
			pcall(
				SuccesEnvois.bossTue,
				fights[monster],
				monster.part,
				winner.player,
				player,
				#winners,
				charge
			)
			pcall(GameEvents.emit, winner.player, "bossKilled", charge)
		else
			pcall(GameEvents.emit, winner.player, "monsterKilled", table.clone(fact))
		end
	end
	-- Butin : un boss n'en donne qu'un, partagé ; sinon dépouille du gibier ou matériaux du monstre.
	local wildlife = monster.part:GetAttribute("Wildlife")
	local shape = monster.part:GetAttribute("Silhouette")
	local silhouette: string = if type(shape) == "string" then shape else ""
	if monster.body.boss then
		-- Annonce du boss de monde : une seule fois par mort.
		pcall(GameEvents.emit, player, "kill", { target = monster.vfxId })
		if #winners > 0 then
			local reward = LootService.bossReward(monster.vfxId, monster.level)
			if mondial then
				local extra: { any } = BossDeMondeData.butin[monster.vfxId] or {}
				for _, drop in extra do
					table.insert(reward.materials, table.clone(drop))
				end
			end
			pcall(SuccesEnvois.butinDe, reward, monster.vfxId)
			LootService.sharedDrop(winners, "boss", reward)
		end
	elseif type(wildlife) == "string" then
		pcall(SuccesEnvois.envoyer, player, "wildlifeSeen")
		LootService.wildlifeDrop(player, wildlife, monster.level)
	elseif isBoss then
		local reward = LootService.monsterReward(
			winners[1].player,
			monster.vfxId,
			silhouette,
			monster.level,
			rare
		)
		if reward then
			LootService.sharedDrop(winners, "monstre", reward)
		end
	else
		-- Sans silhouette connue, les drops uniques de l'espèce tombent quand même (une seule fois).
		LootService.monsterDrop(player, monster.vfxId, silhouette, monster.level, rare)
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
	clearFight(monster)
	MonsterService.reset(monster)
	setVisible(monster.part, false)
	monster.part.Transparency = 1
	local gui = monster.part:FindFirstChildOfClass("BillboardGui")
	if gui then
		gui.Enabled = false
	end
	-- Un boss de monde ne repousse pas : il revient à son heure.
	if mondial then
		BossDeMonde.mort(monster)
		return
	end
	local respawn = if rare and not BossMondeCombat.pilote(monster)
		then CreaturesRares.RESPAWN_SECONDS
		else Reapparition.delai(
			monster.vfxId,
			isBoss,
			WorldData.monsterRespawnSeconds,
			BossRespawn
		)
	local cell = bossCell[monster]
	if cell then
		bossDownUntil[cell] = os.clock() + respawn
	end
	task.delay(respawn, function()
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
	local dealt = math.floor(amount + 0.5)
	local pilote = BossMondeCombat.pilote(monster)
	if pilote then
		dealt = BossMondeCombat.encaisse(monster, dealt, player)
		if dealt <= 0 then
			return
		end
	end
	if dealt > 0 and monster.part:GetAttribute("Boss") == true then
		joinFight(monster, player, dealt)
		pcall(SuccesEnvois.combat, fights[monster], monster.part, monster.vfxId, player)
	end
	monster.health -= dealt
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
		local state = wild[monster]
		if state and not state.species.defends then
			-- Un animal qui ne se défend pas s'enfuit quand on le frappe (Faune.decide), il ne riposte pas.
			state.provokedUntil = os.clock() + Faune.config.provokedFlee
		elseif not pilote then
			MonsterService.provoke(monster, player)
		end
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
-- Modèle partagé avec GreyboxService (shared/logic/monstres/SlimeIntroModel.lua).
local function makeIntro(folder: Instance, position: Vector3)
	SlimeIntroModel.build(position).Parent = folder
end

-- Le gardien de la forge n'a ni camp ni modèle à lui : posé au repère de la quête c8_09 avec l'allure du golem à
-- veines de braise, agrandi (les espèces de forge du bestiaire n'ont pas encore leur nouveau modèle).
-- Le lieu : un replat sec de la terrasse de la cathédrale (altitude 2000), à plus de 250 studs de tout point
-- d'histoire. Il ne frappe pas à plus de 90 studs de chez lui : aucune scène n'est à sa portée
-- (tests/BossMondeCombat.spec.lua garde la distance). Sans sol à cet endroit (carte pas construite), rien.
local GARDIEN = { x = 9760, z = -16720, modele = "golem_duo_noir_blanc", echelle = 2 }

-- Sol au point (x, z). Le terrain du continent s'écrit autour des joueurs : s'il n'est pas encore là au démarrage,
-- la hauteur est celle de la carte, qu'il suivra.
local function solDuGardien(): Vector3?
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { Workspace.Terrain }
	local hit =
		Workspace:Raycast(Vector3.new(GARDIEN.x, 3000, GARDIEN.z), Vector3.new(0, -3400, 0), params)
	if hit ~= nil then
		return hit.Position
	end
	if (ServerConfig.features :: any).terrainContinent ~= true then
		return nil
	end
	local relief = CarteRelief.new((require :: any)(Shared.data.carte))
	return Vector3.new(GARDIEN.x, relief.height(GARDIEN.x, GARDIEN.z), GARDIEN.z)
end

local function setupGardien(folder: Instance)
	local fiche = BossMondeCombat.fiche("gardien_de_la_forge")
	local modele = CreaturesRares.byKey[CreaturesRares.nameKey(GARDIEN.modele)]
	if fiche == nil or modele == nil then
		return
	end
	local sol = solDuGardien()
	if sol == nil then
		return
	end
	local species = {
		id = GARDIEN.modele,
		name = Strings.get(fiche.nameKey),
		colors = { modele.color },
		size = modele.size[1] * GARDIEN.echelle,
		silhouette = modele.silhouette,
		healthFactor = 1,
		damageFactor = modele.damageFactor,
		flying = false,
		variantOf = GARDIEN.modele,
	}
	local monster = makeWild({ species = species, boss = true }, fiche.niveau, sol, 0)
	monster.part:SetAttribute("VariantScale", GARDIEN.echelle)
	-- Son butin, son fait « bossKilled » et sa fiche portent son nom, pas celui du modèle.
	monster.vfxId = fiche.id
	monster.health = math.floor(
		ProgressionService.referenceDamage(fiche.niveau)
				/ CombatConfig.attackCooldown
				* fiche.healthSeconds
			+ 0.5
	)
	monster.maxHealth = monster.health
	BossMondeCombat.adopte(monster, fiche)
	refreshLabel(monster)
	monster.part.Parent = folder
	table.insert(monsters, monster)
end

local function solAt(x: number, z: number): Vector3?
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { Workspace.Terrain }
	local hit = Workspace:Raycast(Vector3.new(x, 3000, z), Vector3.new(0, -3400, 0), params)
	if hit ~= nil then
		return hit.Position
	end
	local relief = CarteRelief.new((require :: any)(Shared.data.carte))
	return Vector3.new(x, relief.height(x, z), z)
end

-- Boss de monde (services/BossDeMonde) : corps de l'espèce du bestiaire, vie et attaques de sa fiche.
local function poseMondial(folder: Instance, id: string, fiche: any, x: number, z: number): Monster?
	local sol = solAt(x, z)
	if sol == nil then
		return nil
	end
	local body: any, echelle = nil, nil
	local emprunt = BossDeMondeData.modeles[id]
	if emprunt ~= nil then
		local modele = CreaturesRares.byKey[CreaturesRares.nameKey(emprunt.modele)]
		echelle = emprunt.taille / modele.size[1]
		body = {
			id = emprunt.modele,
			colors = { modele.color },
			size = emprunt.taille,
			silhouette = modele.silhouette,
			healthFactor = 1,
			damageFactor = modele.damageFactor,
			flying = false,
			variantOf = emprunt.modele,
		}
	else
		local species = spawning.species(id)
		local corps = id
		if Retires.retiree(id) then
			corps = BossDeMondeData.corps[id]
		end
		if species == nil or corps == nil or Retires.retiree(corps) then
			return nil
		end
		body = table.clone(species :: any)
		if corps ~= id then
			body.id, body.variantOf = corps, corps
		end
	end
	body.name = Strings.get(fiche.nameKey)
	local monster = makeWild({ species = body, boss = true }, fiche.niveau, sol, 0)
	if echelle ~= nil then
		monster.part:SetAttribute("VariantScale", echelle)
	end
	-- Son butin, son fait « bossKilled » et son annonce portent son nom, pas celui du corps.
	monster.vfxId = id
	monster.health = math.floor(
		ProgressionService.referenceDamage(fiche.niveau)
				/ CombatConfig.attackCooldown
				* fiche.healthSeconds
			+ 0.5
	)
	monster.maxHealth = monster.health
	BossMondeCombat.adopte(monster, fiche)
	refreshLabel(monster)
	monster.part.Parent = folder
	table.insert(monsters, monster)
	BossMondeCombat.demarre(healed)
	return monster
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
	setupGardien(folder)
	folder.Parent = Workspace
	MonsterService.start(monsters, world:GetAttribute("Continent") == true, healed)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { Workspace.Terrain }
	if world:GetAttribute("Continent") then
		task.spawn(function()
			while true do
				updateWild(folder, params)
				task.wait(2)
			end
		end)
	else
		-- Monde local : faune par biome, loin des villes et des camps.
		local cities, camps, start = avoidedPlaces(world)
		local places = { cities = cities, camps = camps, start = start }
		task.spawn(function()
			while true do
				updateLocalFauna(folder, params, places)
				task.wait(2)
			end
		end)
	end
	task.spawn(function()
		local previous = os.clock()
		while true do
			task.wait(FLEE_PERIOD)
			local now = os.clock()
			updateBehavior(params, now - previous)
			previous = now
		end
	end)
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
					local flying =
						Vector3.new(f.cx + math.cos(a) * f.radius, y, f.cz + math.sin(a) * f.radius)
					local sign = if f.speed < 0 then -1 else 1
					local ahead = flying + Vector3.new(-math.sin(a) * sign, 0, math.cos(a) * sign)
					monster.part:PivotTo(CFrame.lookAt(flying, ahead))
				end
			end
		end
	end)
	BossMondeCombat.demarre(healed)
	BossDeMonde.demarre({
		pose = function(id: string, fiche: any, x: number, z: number): any
			return poseMondial(folder, id, fiche, x, z)
		end,
		retire = function(monster: any)
			clearFight(monster)
			WorldService.removeMonster(monster)
		end,
	})
	CombatService.registerFoes(foes)
	AuditLog.record("world_ready", { monsters = #monsters })
end

return WorldService
