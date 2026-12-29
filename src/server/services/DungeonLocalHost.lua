--!strict
-- Hôte des donjons dans la même place : une zone à l'écart du continent, une par partie. Bâtit un gabarit provisoire à
-- partir du plan (sol en Terrain, murs et plafonds en pièces simples) en attendant les pièces d'Atelier, pose les
-- ennemis, le boss et les repères à toucher. Ne décide de rien : tout remonte à DungeonService par `Callbacks`.
--
-- Le sol est en Terrain parce que MonsterService n'y cherche le sol nulle part ailleurs. Les plafonds sont hors des
-- rayons (CanQuery faux) : la caméra des zones de boss tire de haut en bas et doit trouver le sol.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Bestiary = require(Shared.data.Bestiary) :: any
local CombatConfig = require(Shared.data.CombatConfig) :: any
local ServerConfig = require(Shared.data.ServerConfig) :: any
local Strings = require(Shared.data.Strings)
local Reglages = require(Shared.data.donjons.Reglages) :: any
local Retires = require(Shared.data.monstres.retires)
local BalanceTuningApply = require(Shared.logic.BalanceTuningApply) :: any
local DungeonEntrees = require(script.Parent.Parent.donjons.DungeonEntrees)
local AntiCheatService = require(script.Parent.AntiCheatService)
local CombatService = require(script.Parent.CombatService)
local MonsterService = require(script.Parent.MonsterService) :: any
local VISIBLE = "Greybox" -- dossier où les clients cherchent les monstres (MonsterVisuals, BossBar)

-- Coin désert, hors des 132 km du continent ; assez bas pour rester sous les rayons lancés de y = 600.
local BASE = Vector3.new(-70000, 300, -70000)
local SLOT_SPACING = 1200
local SLOTS = 8
local WALL = 3
local FLOOR = 10
local DOOR = { width = 12, height = 11 }
local GRACE_SECONDS = 6
local STREAM_SECONDS = 5
local ENTRANCE_REACH = 45
local ENTRANCE_RETRY = 5
-- Essais au lieu définitif avant de se contenter de l'entrée provisoire.
local ENTRANCE_TRIES = 3
-- Force du vent rapportée à la masse du personnage : se sent, sans l'emporter.
local WIND_FORCE = 45
local ELITE = { health = 1.6, damage = 1.25 }

local COLORS = {
	wall = Color3.fromRGB(92, 80, 68),
	ceiling = Color3.fromRGB(58, 50, 44),
	door = Color3.fromRGB(110, 74, 46),
	lamp = Color3.fromRGB(255, 190, 110),
	out = Color3.fromRGB(70, 60, 52),
	beast = Color3.fromRGB(150, 146, 138),
}
-- Lumière de la salle selon le souffle : c'est elle qui montre le bon moment, sans interface.
local BREATH_LIGHT = { inspire = 0.7, retient = 1.6, expire = 0.35, repos = 0.9 }

type Space = {
	id: string,
	slot: number,
	origin: Vector3,
	plan: any,
	def: any,
	callbacks: any,
	folder: Folder,
	doors: { [string]: BasePart },
	marks: { [string]: BasePart },
	lit: { [string]: boolean },
	lights: { PointLight },
	foes: { [string]: { room: string, monster: any } },
	boss: BasePart?,
	bossEffects: any,
	bossOpen: boolean,
	returns: { [Player]: CFrame },
	winds: { [Player]: LinearVelocity },
}

local DungeonLocalHost = {}

local spaces: { [string]: Space } = {}
local slots: { [number]: boolean } = {}
local species: { [string]: any } = {}
for _, zone in Bestiary.zones do
	for _, entry in zone.species do
		species[entry.id] = entry
	end
end

-- Ennemis de toutes les parties, dans la liste vivante que MonsterService anime.
type Foe = {
	monster: any,
	hitters: { [number]: boolean },
	down: (hitters: { number }) -> (),
}
local monsters: { any } = {}
local entrusted: { [any]: Foe } = {}
local damagePerSecond: (level: number) -> number

-- Raison de ne pas démarrer, ou nil. L'ancien monde a sa propre boucle de monstres, qu'on ne lance pas deux fois.
function DungeonLocalHost.missing(): string?
	local profile = ServerConfig.profiles[ServerConfig.profile]
	if type(MonsterService.register) ~= "function" and profile ~= nil and profile.oldWorld then
		return "MonsterService.register manque dans l'ancien monde (voir .claude/branchement/donjons.md)"
	end
	return nil
end

local function visibleFolder(): Instance
	local folder = Workspace:FindFirstChild(VISIBLE)
	if folder == nil then
		folder = Instance.new("Folder")
		folder.Name = VISIBLE
		folder.Parent = Workspace
	end
	return folder :: Instance
end

local function showHealth(monster: any)
	monster.part:SetAttribute("Health", math.max(0, monster.health))
	monster.part:SetAttribute("MaxHealth", monster.maxHealth)
end

local function removeMonster(monster: any)
	entrusted[monster] = nil
	local index = table.find(monsters, monster)
	if index ~= nil then
		table.remove(monsters, index)
	end
	monster.health = 0
	monster.part:Destroy()
end

-- Un ennemi ordinaire : même corps, mêmes règles de vie et de dégâts que les monstres du monde.
local function spawnMonster(id: string, level: number, at: Vector3, yaw: number, tune: any): any
	local entry = species[id]
	local main = entry.colors[1]
	local scale = math.clamp(entry.size, 2, 16)
	local part = Instance.new("Part")
	part.Name = id
	part.Size = Vector3.new(scale, scale * 0.8, scale)
	part.Color = Color3.fromRGB(main[1], main[2], main[3])
	part.Material = Enum.Material.SmoothPlastic
	part.Anchored = true
	part.CanCollide = false
	part.CFrame = CFrame.new(at + Vector3.new(0, scale * 0.4, 0)) * CFrame.Angles(0, yaw, 0)
	part:SetAttribute("Species", id)
	part:SetAttribute("Silhouette", entry.silhouette)
	part:SetAttribute("Level", level)
	part:SetAttribute("Boss", false)
	part:SetAttribute("DisplayName", entry.name)
	local health = damagePerSecond(level) * CombatConfig.killSecondsTarget * entry.healthFactor
	local damage = entry.damageFactor
	local ok, tuned = pcall(BalanceTuningApply.scaledStats, id, { hp = health, damage = damage })
	if ok then
		health, damage = tuned.hp, tuned.damage
	end
	health = math.max(1, math.floor(health * tune.health + 0.5))
	local monster = {
		part = part,
		name = entry.name,
		level = level,
		health = health,
		maxHealth = health,
		vfxId = id,
		body = MonsterService.newBody(part, false, damage * tune.damage),
	}
	showHealth(monster)
	part.Parent = visibleFolder()
	table.insert(monsters, monster)
	return monster
end

local function hurtMonster(monster: any, amount: number, player: Player)
	local foe = entrusted[monster]
	if foe == nil or monster.health <= 0 then
		return
	end
	foe.hitters[player.UserId] = true
	monster.health -= math.floor(amount + 0.5)
	showHealth(monster)
	if monster.health > 0 then
		MonsterService.provoke(monster, player)
		return
	end
	local ids: { number } = {}
	for userId in foe.hitters do
		table.insert(ids, userId)
	end
	pcall(MonsterService.playDeath, monster)
	removeMonster(monster)
	foe.down(ids)
end

local function toWorld(space: Space, x: number, z: number, y: number?): Vector3
	return space.origin + Vector3.new(x, y or 0, z)
end

local function block(
	parent: Instance,
	name: string,
	size: Vector3,
	at: Vector3,
	color: Color3
): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Position = at
	part.Color = color
	part.Material = Enum.Material.Slate
	part.Anchored = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

-- Repère à toucher. Les textes sont traduits chez le joueur par DungeonController (attributs DonjonAction, DonjonObjet).
local function prompt(
	part: BasePart,
	actionKey: string,
	objectKey: string,
	hold: number,
	callback: (player: Player) -> ()
): ProximityPrompt
	local item = Instance.new("ProximityPrompt")
	item.ActionText = Strings.get(actionKey)
	item.ObjectText = Strings.get(objectKey)
	item:SetAttribute("DonjonAction", actionKey)
	item:SetAttribute("DonjonObjet", objectKey)
	item.HoldDuration = hold
	item.MaxActivationDistance = 12
	item.RequiresLineOfSight = false
	item.Parent = part
	CollectionService:AddTag(item, "DonjonRepere")
	item.Triggered:Connect(callback)
	return item
end

local function light(part: BasePart, range: number, brightness: number): PointLight
	local item = Instance.new("PointLight")
	item.Color = COLORS.lamp
	item.Range = range
	item.Brightness = brightness
	item.Shadows = false
	item.Parent = part
	return item
end

local function fillFloor(space: Space, x: number, z: number, w: number, d: number, material: any)
	Workspace.Terrain:FillBlock(
		CFrame.new(toWorld(space, x, z, -FLOOR / 2)),
		Vector3.new(w, FLOOR, d),
		material
	)
end

-- Mur percé d'une porte au milieu (ou plein), le long de X (`alongX`) ou de Z.
local function tint(space: Space, name: string): Color3
	local look = space.def.look
	local rgb = if look ~= nil then look[name] else nil
	return if rgb ~= nil then Color3.fromRGB(rgb[1], rgb[2], rgb[3]) else (COLORS :: any)[name]
end

local function wall(
	space: Space,
	x: number,
	z: number,
	length: number,
	height: number,
	alongX: boolean,
	opened: boolean
)
	local function piece(offset: number, size: number, bottom: number, tall: number)
		local span = if alongX then Vector3.new(size, tall, WALL) else Vector3.new(WALL, tall, size)
		local px = if alongX then x + offset else x
		local pz = if alongX then z else z + offset
		block(
			space.folder,
			"Mur",
			span,
			toWorld(space, px, pz, bottom + tall / 2),
			tint(space, "wall")
		)
	end
	if not opened then
		piece(0, length, 0, height)
		return
	end
	local side = (length - DOOR.width) / 2
	piece(-(DOOR.width + side) / 2, side, 0, height)
	piece((DOOR.width + side) / 2, side, 0, height)
	if height > DOOR.height then
		piece(0, DOOR.width, DOOR.height, height - DOOR.height)
	end
end

local function ceiling(space: Space, x: number, z: number, w: number, d: number, height: number)
	local part = block(
		space.folder,
		"Plafond",
		Vector3.new(w, WALL, d),
		toWorld(space, x, z, height + WALL / 2),
		tint(space, "ceiling")
	)
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
end

-- Couloir de `length` studs qui arrive à la porte de la salle, et la porte elle-même.
local function corridor(space: Space, room: any, length: number)
	local half = DOOR.width / 2 + WALL / 2
	local cx, cz, doorX, doorZ
	if room.side == 0 then
		cx, cz, doorX, doorZ = room.x, room.z - length / 2, room.x, room.z
		fillFloor(space, cx, cz, DOOR.width + WALL * 2, length, Enum.Material.Ground)
		for _, side in { -1, 1 } do
			wall(space, cx + side * half, cz, length, DOOR.height, false, false)
		end
		ceiling(space, cx, cz, DOOR.width + WALL * 2, length, DOOR.height)
	else
		doorX, doorZ = room.x - room.side * room.w / 2, room.z + room.d / 2
		cx, cz = doorX - room.side * length / 2, doorZ
		fillFloor(space, cx, cz, length, DOOR.width + WALL * 2, Enum.Material.Ground)
		for _, side in { -1, 1 } do
			wall(space, cx, cz + side * half, length, DOOR.height, true, false)
		end
		ceiling(space, cx, cz, length, DOOR.width + WALL * 2, DOOR.height)
	end
	local size = if room.side == 0
		then Vector3.new(DOOR.width, DOOR.height, 1.5)
		else Vector3.new(1.5, DOOR.height, DOOR.width)
	local door = block(
		space.folder,
		`Porte_{room.id}`,
		size,
		toWorld(space, doorX, doorZ, DOOR.height / 2),
		COLORS.door
	)
	door.Material = Enum.Material.Wood
	space.doors[room.id] = door
	if room.way ~= nil then
		prompt(door, "donjon_ouvrir", "donjon_voie", 0.6, function(player: Player)
			space.callbacks.used(player, "voie", room.id)
		end)
	end
end

local function spot(
	space: Space,
	name: string,
	room: any,
	x: number,
	z: number,
	size: Vector3
): Part
	return block(
		space.folder,
		name,
		size,
		toWorld(space, room.x + x, room.z + z, size.Y / 2),
		COLORS.wall
	)
end

local function furnish(space: Space, room: any)
	local spec = room.spec or {}
	local callbacks = space.callbacks
	if room.kind == "entree" then
		local stairs = spot(space, "Escalier", room, 0, 4, Vector3.new(8, 3, 4))
		prompt(stairs, "donjon_sortir", space.def.nameKey, 0.6, function(player: Player)
			callbacks.used(player, "sortie", "")
		end)
	elseif room.kind == "tresor" or room.kind == "voie" then
		local chest = spot(space, "Coffre", room, 0, room.d / 2, Vector3.new(5, 3, 3))
		chest.Material = Enum.Material.Wood
		prompt(chest, "donjon_ouvrir", "donjon_coffre", 0.6, function(player: Player)
			callbacks.used(player, "coffre", room.id)
		end)
	elseif room.kind == "repos" and spec.bowls then
		for i = -2, 2 do
			local bowl = spot(space, "Ecuelle", room, i * 5, room.d - 5, Vector3.new(4, 1.2, 4))
			bowl.Material = Enum.Material.CeramicTiles
		end
	end
	for key, at in spec.spots or {} do
		local lamp = spot(space, key, room, at[1], at[2], Vector3.new(2, 5, 2))
		lamp.Material = Enum.Material.Metal
		light(lamp, 14, 0)
		space.marks[key] = lamp
		local texts = space.def.texts
		prompt(lamp, texts.action, texts.object, 0.4, function(player: Player)
			callbacks.used(player, "repere", key)
		end)
	end
	-- Renfoncements qui abritent du souffle : un pilier devant chacun.
	for i, at in spec.shelters or {} do
		spot(space, `Abri_{i}`, room, at[1], at[2] - 4, Vector3.new(7, 9, 2))
	end
end

local function buildRoom(space: Space, room: any, exits: { [string]: boolean })
	local cz = room.z + room.d / 2
	fillFloor(
		space,
		room.x,
		cz,
		room.w + WALL * 2,
		room.d + WALL * 2,
		if room.kind == "boss" then Enum.Material.Ground else Enum.Material.Rock
	)
	-- Avant, fond, côtés : ouverts là où passe une porte.
	wall(
		space,
		room.x,
		room.z - WALL / 2,
		room.w,
		room.h,
		true,
		room.side == 0 and room.from ~= nil
	)
	wall(space, room.x, room.z + room.d + WALL / 2, room.w, room.h, true, exits.front == true)
	local left = room.x - room.w / 2 - WALL / 2
	local right = room.x + room.w / 2 + WALL / 2
	wall(space, left, cz, room.d, room.h, false, exits.left == true or room.side == 1)
	wall(space, right, cz, room.d, room.h, false, exits.right == true or room.side == -1)
	ceiling(space, room.x, cz, room.w, room.d, room.h)
	-- Deux lanternes par salle au plus, sans ombre : budget des téléphones.
	for i = 1, if room.d > 60 then 2 else 1 do
		local lantern = block(
			space.folder,
			"Lanterne",
			Vector3.new(1.5, 1.5, 1.5),
			toWorld(
				space,
				room.x,
				room.z + room.d * (if room.d > 60 then i / 3 else 0.5),
				room.h - 2
			),
			COLORS.lamp
		)
		lantern.Material = Enum.Material.Neon
		lantern.CanCollide = false
		lantern.CanQuery = false
		table.insert(space.lights, light(lantern, math.min(60, room.w), 1))
	end
	furnish(space, room)
end

local function build(space: Space)
	local plan = space.plan
	local exits: { [string]: { [string]: boolean } } = {}
	for _, room in plan.rooms do
		exits[room.id] = exits[room.id] or {}
	end
	for _, room in plan.rooms do
		if room.from ~= nil then
			local side = if room.side == 0 then "front" elseif room.side > 0 then "right" else "left"
			exits[room.from][side] = true
		end
	end
	for _, room in plan.rooms do
		buildRoom(space, room, exits[room.id])
		if room.from ~= nil then
			local host = plan.byId[room.from]
			local length = if room.side == 0
				then room.z - (host.z + host.d)
				else math.abs(room.x - host.x) - (room.w + host.w) / 2
			corridor(space, room, length)
		end
		task.wait() -- jamais plus d'une salle par image
	end
end

local function rootOf(player: Player): (BasePart?, Humanoid?)
	local character = player.Character
	local root = if character ~= nil then character:FindFirstChild("HumanoidRootPart") else nil
	local humanoid = if character ~= nil then character:FindFirstChildOfClass("Humanoid") else nil
	if root ~= nil and root:IsA("BasePart") and humanoid ~= nil and humanoid.Health > 0 then
		return root, humanoid
	end
	return nil, nil
end

local function move(player: Player, target: CFrame)
	local root = rootOf(player)
	local character = player.Character
	if root == nil or character == nil then
		return
	end
	AntiCheatService.grantGrace(player, GRACE_SECONDS)
	root.AssemblyLinearVelocity = Vector3.zero
	character:PivotTo(target)
	task.spawn(function()
		pcall(function()
			player:RequestStreamAroundAsync(target.Position, STREAM_SECONDS)
		end)
	end)
end

local host = {}

function host.open(id: string, plan: any, def: any, callbacks: any): boolean
	local slot = nil
	for i = 1, SLOTS do
		if not slots[i] then
			slot = i
			break
		end
	end
	if slot == nil then
		return false
	end
	slots[slot] = true
	local folder = Instance.new("Folder")
	folder.Name = `Donjon_{slot}`
	folder:SetAttribute("Donjon", def.id)
	folder.Parent = Workspace
	local space: Space = {
		id = id,
		slot = slot,
		origin = BASE + Vector3.new((slot - 1) * SLOT_SPACING, 0, 0),
		plan = plan,
		def = def,
		callbacks = callbacks,
		folder = folder,
		doors = {},
		marks = {},
		lit = {},
		lights = {},
		foes = {},
		boss = nil,
		bossEffects = {},
		bossOpen = false,
		returns = {},
		winds = {},
	}
	local ok, err = (pcall :: any)(build, space)
	if not ok then
		warn("[RobloxForge] gabarit de donjon : " .. tostring(err))
		folder:Destroy()
		slots[slot] = nil
		return false
	end
	spaces[id] = space
	return true
end

function host.push(id: string, player: Player, speed: number)
	local space = spaces[id]
	local root = rootOf(player)
	if space == nil then
		return
	end
	local wind: LinearVelocity? = space.winds[player]
	if speed == 0 or root == nil then
		if wind ~= nil then
			wind:Destroy()
			space.winds[player] = nil
		end
		return
	end
	local anchor = root:FindFirstChild("RootAttachment")
	if anchor == nil or not anchor:IsA("Attachment") then
		return
	end
	if wind == nil or wind.Parent ~= root then
		local created = Instance.new("LinearVelocity")
		created.Name = "SouffleDonjon"
		created.VelocityConstraintMode = Enum.VelocityConstraintMode.Line
		created.RelativeTo = Enum.ActuatorRelativeTo.World
		created.LineDirection = Vector3.new(0, 0, -1) -- vers l'entrée
		created.Attachment0 = anchor
		created.MaxForce = root.AssemblyMass * WIND_FORCE
		created.Parent = root
		space.winds[player] = created
		wind = created
	end
	(wind :: LinearVelocity).LineVelocity = speed
end

function host.place(id: string, player: Player, roomId: string)
	local space = spaces[id]
	local room = if space ~= nil then space.plan.byId[roomId] else nil
	local root = rootOf(player)
	if space == nil or room == nil or root == nil then
		return
	end
	local known: CFrame? = space.returns[player]
	if known == nil then
		space.returns[player] = root.CFrame
	end
	-- Au milieu de la salle, tourné vers le fond, légèrement décalé pour ne pas empiler le groupe.
	local offset = (player.UserId % 5 - 2) * 3
	local at = toWorld(space, room.x + offset, room.z + math.min(12, room.d / 2), 4)
	move(player, CFrame.lookAt(at, at + Vector3.new(0, 0, 1)))
end

function host.release(id: string, player: Player)
	local space = spaces[id]
	if space == nil then
		return
	end
	host.push(id, player, 0)
	local back: CFrame? = space.returns[player]
	space.returns[player] = nil
	local root = rootOf(player)
	-- Déjà ailleurs (voyage, réapparition) : on ne le ramène pas de force.
	if back ~= nil and root ~= nil and (root.Position - space.origin).Magnitude < SLOT_SPACING then
		move(player, back)
	end
end

function host.close(id: string)
	local space = spaces[id]
	if space == nil then
		return
	end
	for key, foe in space.foes do
		space.foes[key] = nil
		removeMonster(foe.monster)
	end
	if space.boss ~= nil then
		space.boss:Destroy()
	end
	for player in table.clone(space.winds) do
		host.push(id, player, 0)
	end
	spaces[id] = nil
	space.folder:Destroy()
	-- Rend le terrain de la partie : une boîte d'air par salle et par couloir.
	for _, room in space.plan.rooms do
		Workspace.Terrain:FillBlock(
			CFrame.new(toWorld(space, room.x, room.z + room.d / 2, -FLOOR / 2)),
			Vector3.new(room.w + 40, FLOOR + 8, room.d + 40),
			Enum.Material.Air
		)
	end
	slots[space.slot] = nil
end

function host.where(id: string, player: Player): any
	local space = spaces[id]
	local root = rootOf(player)
	if space == nil then
		return nil
	end
	if root == nil then
		return { alive = false, x = 0, z = 0 }
	end
	local at = root.Position - space.origin
	local found = nil
	local near = false
	for _, room in space.plan.rooms do
		local dx, dz =
			math.abs(at.X - room.x) - room.w / 2, math.abs(at.Z - room.z - room.d / 2) - room.d / 2
		if dx <= 0 and dz <= 0 then
			found = room.id
		elseif dx <= 24 and dz <= 24 then
			near = true
		end
	end
	if math.abs(at.Y) > 80 then
		found, near = nil, false
	end
	-- Entre deux salles : la salle précédente reste la sienne.
	if found ~= nil then
		player:SetAttribute("DonjonSalle", found)
	elseif near then
		found = player:GetAttribute("DonjonSalle") :: any
	end
	if found ~= nil and space.plan.byId[found] == nil then
		found = space.plan.path[1]
	end
	return { alive = true, x = at.X, z = at.Z, room = found }
end

function host.door(id: string, roomId: string, open: boolean)
	local space = spaces[id]
	local door = if space ~= nil then space.doors[roomId] else nil
	if door ~= nil then
		door.CanCollide = not open
		door.Transparency = if open then 1 else 0
		local item = door:FindFirstChildOfClass("ProximityPrompt")
		if item ~= nil then
			item.Enabled = not open
		end
	end
end

function host.mark(id: string, key: string, state: string)
	local space = spaces[id]
	local part = if space ~= nil then space.marks[key] else nil
	local lamp = if part ~= nil then part:FindFirstChildOfClass("PointLight") else nil
	if part ~= nil and lamp ~= nil then
		local lit = state == "allume" or state == "resolu" or state == "deja"
		space.lit[key] = lit
		lamp.Brightness = if lit then 1.5 else 0
		part.Color = if lit then COLORS.lamp else COLORS.wall
	end
end

-- La suite de l'énigme, jouée par le lieu : chaque repère s'éclaire à son tour, puis reprend son état.
function host.chant(id: string, keys: { string }, step: number)
	local space = spaces[id]
	if space == nil then
		return
	end
	task.spawn(function()
		for _, key in keys do
			local part: BasePart? = space.marks[key]
			local lamp = if part ~= nil then part:FindFirstChildOfClass("PointLight") else nil
			if spaces[id] ~= space or part == nil or lamp == nil then
				return
			end
			lamp.Brightness = 3
			part.Material = Enum.Material.Neon
			task.wait(step * 0.75)
			lamp.Brightness = if space.lit[key] then 1.5 else 0
			part.Material = Enum.Material.Metal
			task.wait(step * 0.25)
		end
	end)
end

function host.breath(id: string, phase: string)
	local space = spaces[id]
	if space ~= nil then
		space.folder:SetAttribute("Souffle", phase)
		for _, item in space.lights do
			item.Brightness = (BREATH_LIGHT :: any)[phase] or 1
		end
	end
end

function host.foes(id: string, event: any)
	local space = spaces[id]
	local room = if space ~= nil then space.plan.byId[event.room] else nil
	if space == nil or room == nil then
		return
	end
	local gardes, refuses = Retires.trier(event.foes, ServerConfig.profile)
	for _, key in refuses do
		-- Espèce retirée : rien n'apparaît, et la salle avance comme si la place était vide.
		task.defer(space.callbacks.foeDown, key, {})
	end
	for i, foe in gardes do
		local angle = i / #gardes * math.pi * 2
		local x = room.x + math.cos(angle) * room.w * 0.28
		local z = room.z + room.d * 0.6 + math.sin(angle) * room.d * 0.22
		local boost = if foe.elite then ELITE else { health = 1, damage = 1 }
		local monster = spawnMonster(
			foe.species,
			event.level,
			toWorld(space, x, z),
			angle,
			{ health = event.health * boost.health, damage = event.damage * boost.damage }
		)
		space.foes[foe.key] = { room = event.room, monster = monster }
		entrusted[monster] = {
			monster = monster,
			hitters = {},
			down = function(hitters: { number })
				space.foes[foe.key] = nil
				space.callbacks.foeDown(foe.key, hitters)
			end,
		}
	end
end

function host.clear(id: string, roomId: string)
	local space = spaces[id]
	if space == nil then
		return
	end
	for key, foe in table.clone(space.foes) do
		if foe.room == roomId then
			space.foes[key] = nil
			removeMonster(foe.monster)
		end
	end
end

local function spawnBoss(space: Space): BasePart
	local def = space.def.boss
	local room = space.plan.byId[space.plan.boss]
	local size = Vector3.new(def.size[1], def.size[2], def.size[3])
	local part = Instance.new("Part")
	part.Name = "Boss_" .. def.id
	part.Size = size
	part.Color = COLORS.beast
	part.Material = Enum.Material.Fabric
	part.Anchored = true
	part.CanCollide = false
	part.CFrame = CFrame.new(toWorld(space, room.x, room.z + room.d * 0.6, size.Y / 2))
	part:SetAttribute("Species", def.species)
	part:SetAttribute("EchelleBoss", def.scale)
	part:SetAttribute("DisplayName", Strings.get(def.nameKey))
	part:SetAttribute("Dort", true)
	-- Sans modèle installé, une masse ronde couchée plutôt qu'un bloc. Cachée avec la pièce quand le modèle arrive.
	local round = Instance.new("SpecialMesh")
	round.MeshType = Enum.MeshType.Sphere
	round.Parent = part
	part.Parent = visibleFolder()
	space.boss = part
	space.bossEffects = {}
	return part
end

function host.boss(id: string, what: string, detail: any)
	local space = spaces[id]
	if space == nil then
		return
	end
	if what == "paisible" or what == "endormi" then
		if space.boss == nil then
			spawnBoss(space)
		end
		space.bossOpen = what == "paisible"
		return
	end
	local part = space.boss
	if part == nil then
		return
	end
	if what == "phase" or what == "calme" or what == "chancelle" or what == "retire" then
		-- Les zones annoncées ne frapperont plus : le joueur ne doit plus les voir.
		DungeonLocalHost.send(space, "BossPhaseChanged", { boss = space.def.boss.id })
	end
	if what == "retire" then
		part:Destroy()
		space.boss = nil
		space.bossOpen = false
	elseif what == "reveil" then
		part:SetAttribute("Boss", true) -- la barre de vie n'apparaît qu'au réveil
		part:SetAttribute("Dort", false)
	elseif what == "calme" then
		space.bossOpen = false
		part:SetAttribute("Boss", false)
		part:SetAttribute("Dort", true)
		part:SetAttribute("AnimState", "idle")
	elseif what == "phase" then
		part:SetAttribute("BossPhase", detail.phase)
	elseif what == "colere" then
		part:SetAttribute("BossEnraged", true)
	elseif what == "annonce" then
		part:SetAttribute("Geste", detail.gesture)
		DungeonLocalHost.telegraph(space, detail)
	elseif what == "etat" then
		local fight = detail.fight
		part:SetAttribute("Health", fight.health)
		part:SetAttribute("MaxHealth", fight.maxHealth)
		part:SetAttribute("Level", detail.level)
		local at = toWorld(space, fight.x, fight.z, part.Size.Y / 2)
		part.CFrame = CFrame.lookAt(at, at + Vector3.new(fight.dirX, 0, fight.dirZ))
	end
end

-- Aux joueurs de cette partie seulement.
function DungeonLocalHost.send(space: Space, name: string, payload: any)
	local RemoteService = require(script.Parent.Parent.remotes.RemoteService)
	for _, player in Players:GetPlayers() do
		local root = rootOf(player)
		if root ~= nil and (root.Position - space.origin).Magnitude < SLOT_SPACING then
			RemoteService.push(player, name, payload)
		end
	end
end

-- Même message que les autres boss (BossPhaseService) : BossTelegraphController dessine les zones.
function DungeonLocalHost.telegraph(space: Space, event: any)
	local zones: { any } = {}
	for _, zone in event.zones do
		local shape: any = table.clone(zone.shape)
		shape.x += space.origin.X
		shape.z += space.origin.Z
		table.insert(zones, {
			shape = shape,
			startedAt = zone.startedAt,
			windup = zone.windup,
			danger = zone.danger,
			pattern = zone.pattern,
			color = zone.color,
		})
	end
	DungeonLocalHost.send(space, "BossTelegraph", {
		boss = space.def.boss.id,
		skill = event.skill,
		name = Strings.get(event.name),
		danger = event.danger,
		startedAt = event.startedAt,
		endsAt = event.endsAt,
		zones = zones,
	})
end

-- Repères du choix final : un par issue, au même niveau, sans dire laquelle est la bonne.
function host.choice(id: string, choice: any)
	local space = spaces[id]
	if space == nil then
		return
	end
	local room = space.plan.byId[space.plan.boss]
	for _, value in choice.values do
		local where = choice.spots[value]
		local part: BasePart
		if where == "boss" and space.boss ~= nil then
			local beast = space.boss
			local front = beast.CFrame * CFrame.new(0, 0, -beast.Size.Z / 2 - 3)
			part = block(
				space.folder,
				"Choix_" .. value,
				Vector3.new(3, 1, 3),
				Vector3.new(front.X, space.origin.Y + 0.5, front.Z),
				COLORS.out
			)
		else
			local gate = room.spec.gate or { 0, room.d - 8 }
			part = spot(space, "Choix_" .. value, room, gate[1], gate[2], Vector3.new(12, 12, 1.5))
			part.Material = Enum.Material.Metal
		end
		local label = choice.labels[value]
		prompt(
			part,
			label.action,
			label.object,
			2, -- un choix définitif se tient, il ne se frôle pas
			function(player: Player)
				space.callbacks.used(player, "choix", value)
			end
		)
	end
end

DungeonLocalHost.host = host

local function countStuns(effects: any): number
	local count = 0
	for _, active in effects do
		if active.type == "stun" then
			count += 1
		end
	end
	return count
end

-- Coup de boss : esquive, garde et parade passent par CombatService, comme pour tout monstre.
local function strike(player: Player, id: string, fraction: number): boolean
	local space = spaces[id]
	local _, humanoid = rootOf(player)
	if space == nil or space.boss == nil or humanoid == nil then
		return false
	end
	-- Table à part : l'étourdissement d'une parade se lit ici, puis DungeonBoss décide de sa durée.
	local effects: any = {}
	CombatService.hitPlayer(player, humanoid, fraction, { part = space.boss, effects = effects })
	return countStuns(effects) > 0
end

-- Ennemis et boss frappables, au même format que les monstres du monde.
local function allFoes(): { CombatService.Foe }
	local list: { CombatService.Foe } = {}
	for monster in entrusted do
		if monster.health > 0 then
			table.insert(list, {
				key = monster,
				part = monster.part,
				effects = monster.body.effects,
				alive = function(): boolean
					return monster.health > 0 and monster.part.Parent ~= nil
				end,
				damage = function(amount: number, player: Player)
					hurtMonster(monster, amount, player)
				end,
				engaged = function(): boolean
					return MonsterService.isEngaged(monster)
				end,
			})
		end
	end
	for _, space in spaces do
		local part = space.boss
		if part ~= nil and space.bossOpen then
			table.insert(list, {
				key = part,
				part = part,
				effects = space.bossEffects,
				alive = function(): boolean
					return space.bossOpen and part.Parent ~= nil
				end,
				damage = function(amount: number, player: Player)
					space.callbacks.bossHit(player, amount)
				end,
				engaged = function(): boolean
					return part:GetAttribute("Dort") ~= true
				end,
			})
		end
	end
	return list
end

local entrances: { [string]: Vector3 } = {}

-- Trois pierres devant l'entrée, une par difficulté. Le sol peut n'être chargé que plus tard : on réessaie.
function DungeonLocalHost.entrance(def: any, request: (Player, string, string) -> any)
	local spots = DungeonEntrees[def.id]
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { Workspace.Terrain }
	local function groundAt(place: { x: number, z: number }): Vector3?
		local from = Vector3.new(place.x, 900, place.z)
		local hit = Workspace:Raycast(from, Vector3.new(0, -1100, 0), params)
		return if hit ~= nil and hit.Material ~= Enum.Material.Water then hit.Position else nil
	end
	task.spawn(function()
		local found: Vector3? = nil
		local tries = 0
		while found == nil do
			found = groundAt(spots.lieu)
			tries += 1
			if found == nil and tries >= ENTRANCE_TRIES then
				found = groundAt(spots.attente)
			end
			if found == nil then
				task.wait(ENTRANCE_RETRY)
			end
		end
		local ground = found :: Vector3
		local folder = Instance.new("Folder")
		folder.Name = "EntreeDonjon"
		folder.Parent = Workspace
		for i, difficulty in Reglages.difficultyOrder do
			local stone = block(
				folder,
				"Entree_" .. difficulty,
				Vector3.new(3, 4 + i, 2),
				ground + Vector3.new((i - 2) * 8, 2, 0),
				COLORS.wall
			)
			prompt(stone, def.nameKey, `donjon_{difficulty}`, 0.6, function(player: Player)
				request(player, def.id, difficulty)
			end)
		end
		entrances[def.id] = ground
	end)
end

-- Mort d'un joueur en donjon : signalée ici pour que la partie avance même si DeathService est éteint.
function DungeonLocalHost.watchDeaths(deathCounts: (Player, any) -> boolean)
	local function watch(player: Player)
		local function follow(character: Model)
			local humanoid = character:WaitForChild("Humanoid", 10)
			if humanoid ~= nil and humanoid:IsA("Humanoid") then
				humanoid.Died:Connect(function()
					deathCounts(player, character)
				end)
			end
		end
		player.CharacterAdded:Connect(follow)
		if player.Character ~= nil then
			task.spawn(follow, player.Character)
		end
	end
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
end

-- Liaisons réelles de DungeonService (les tests fournissent les leurs).
function DungeonLocalHost.deps(): any
	local services = script.Parent
	local DataService = require(script.Parent.Parent.persistence.DataService)
	local GameEvents = require(services.GameEvents)
	local LootService = require(services.LootService)
	local PartyService = require(services.PartyService)
	local ProgressionService = require(services.ProgressionService)
	damagePerSecond = function(level: number): number
		return ProgressionService.referenceDamage(level) / CombatConfig.attackCooldown
	end
	CombatService.registerFoes(allFoes)
	if type(MonsterService.register) == "function" then
		MonsterService.register(monsters, showHealth)
	else
		MonsterService.start(monsters, true, showHealth)
	end
	return {
		host = host,
		getData = DataService.get,
		playerOf = function(userId: number): Player?
			return Players:GetPlayerByUserId(userId)
		end,
		near = function(player: Player, dungeonId: string): boolean
			local root = rootOf(player)
			local at: Vector3? = entrances[dungeonId]
			return root ~= nil and at ~= nil and (root.Position - at).Magnitude <= ENTRANCE_REACH
		end,
		damagePerSecond = damagePerSecond,
		rewardKill = function(player: Player, level: number, factor: number, id: string?)
			ProgressionService.rewardKill(player, level, factor, id)
		end,
		foeLoot = function(player: Player, id: string, level: number)
			local entry = species[id]
			LootService.monsterDrop(player, id, if entry then entry.silhouette else "", level)
		end,
		materials = function(player: Player, source: string, list: { any })
			LootService.apply(player, source, { ecus = 0, materials = list, equipment = {} } :: any)
		end,
		emit = function(player: Player, name: string, payload: any)
			pcall(GameEvents.emit, player, name, payload)
		end,
		strike = strike,
		groupOf = function(player: Player): string?
			local ok, id = pcall(PartyService.groupIdOf, player.UserId)
			return if ok then id else nil
		end,
		-- Voie du joueur : posée sur le joueur par le chantier des classes, absente avant le premier livre.
		wayOf = function(player: Player): string?
			local way = player:GetAttribute("Voie")
			return if type(way) == "string" then way else nil
		end,
		changed = function(player: Player)
			ProgressionService.pushInitial(player)
		end,
		-- L'horloge partagée avec les clients : les zones annoncées sont datées avec elle.
		now = function(): number
			return Workspace:GetServerTimeNow()
		end,
		wall = os.time,
	}
end

return DungeonLocalHost
