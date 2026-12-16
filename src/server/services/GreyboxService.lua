--!strict
-- Prototype gris (phase G) : une zone de test faite de cubes. Sol, point d'apparition et trois camps de
-- slimes de niveaux 1, 5 et 10. Sert à jouer la progression ; tout sera remplacé par la phase A.
-- Les slimes sont de simples cubes immobiles : le vrai combat arrive dans les phases suivantes.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CombatConfig = require(Shared.data.CombatConfig)
local Strings = require(Shared.data.Strings)
local VfxRules = require(Shared.logic.VfxRules)
local AuditLog = require(script.Parent.AuditLog)
local CraftingService = require(script.Parent.CraftingService)
local ForgeService = require(script.Parent.ForgeService)
local CombatService = require(script.Parent.CombatService)
local VfxService = require(script.Parent.VfxService)
local ClassService = require(script.Parent.ClassService)
local ProgressionService = require(script.Parent.ProgressionService)

local GROUND_SIZE = 600
local RESPAWN_SECONDS = 6

local CAMPS = {
	{ level = 1, center = Vector3.new(30, 0, 0), count = 8 },
	{ level = 5, center = Vector3.new(0, 0, 90), count = 8 },
	{ level = 10, center = Vector3.new(-120, 0, 0), count = 8 },
}

type Slime = {
	part: Part,
	level: number,
	health: number,
	maxHealth: number,
	home: CFrame,
	effects: { any },
}

local GreyboxService = {}

local slimes: { Slime } = {}

local function maxHealthFor(level: number): number
	local hits = CombatConfig.killSecondsTarget / CombatConfig.attackCooldown
	return math.floor(ProgressionService.referenceDamage(level) * hits + 0.5)
end

local function refreshLabel(slime: Slime)
	local gui = slime.part:FindFirstChildOfClass("BillboardGui")
	local label = gui and gui:FindFirstChildOfClass("TextLabel")
	if label then
		label.Text =
			Strings.get("monster_label", slime.level, math.max(0, slime.health), slime.maxHealth)
	end
end

local function makeSlime(level: number, position: Vector3): Slime
	local part = Instance.new("Part")
	part.Name = "Slime"
	part.Size = Vector3.new(3, 3, 3)
	part.Color = Color3.fromRGB(90, 200, 110)
	part.Material = Enum.Material.SmoothPlastic
	part.Anchored = true
	part.CanCollide = true
	part.CFrame = CFrame.new(position + Vector3.new(0, 1.5, 0))
	part:SetAttribute("Level", level)

	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(180, 24)
	gui.StudsOffset = Vector3.new(0, 3, 0)
	gui.AlwaysOnTop = true
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.4
	label.TextScaled = true
	label.Parent = gui
	gui.Parent = part

	local maxHealth = maxHealthFor(level)
	local slime: Slime = {
		part = part,
		level = level,
		health = maxHealth,
		maxHealth = maxHealth,
		effects = {},
		home = part.CFrame,
	}
	refreshLabel(slime)
	return slime
end

local function build(): Folder
	local folder = Instance.new("Folder")
	folder.Name = "Greybox"

	local ground = Instance.new("Part")
	ground.Name = "Ground"
	ground.Size = Vector3.new(GROUND_SIZE, 2, GROUND_SIZE)
	ground.Position = Vector3.new(0, -1, 0)
	ground.Anchored = true
	ground.Color = Color3.fromRGB(120, 120, 126)
	ground.Material = Enum.Material.Concrete
	ground.Parent = folder

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Spawn"
	spawn.Size = Vector3.new(12, 1, 12)
	spawn.Position = Vector3.new(0, 0.5, -30)
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Color = Color3.fromRGB(180, 180, 190)
	spawn.Parent = folder

	-- Gélatin, le slime de la cinématique d'arrivée : devant le point d'apparition, tourné vers lui.
	local intro = Instance.new("Part")
	intro.Name = "IntroSlime"
	intro.Shape = Enum.PartType.Ball
	intro.Size = Vector3.new(5, 4.2, 5)
	intro.Position = Vector3.new(0, 2.6, -12)
	intro.Anchored = true
	intro.CanCollide = false
	intro.Color = Color3.fromRGB(110, 210, 130)
	intro.Material = Enum.Material.SmoothPlastic
	intro.Transparency = 0.1
	for _, side in { -1, 1 } do
		local eye = Instance.new("Part")
		eye.Name = "Eye"
		eye.Shape = Enum.PartType.Ball
		eye.Size = Vector3.new(0.9, 1.1, 0.5)
		eye.Position = intro.Position + Vector3.new(side * 0.95, 0.5, -2.3)
		eye.Anchored = true
		eye.CanCollide = false
		eye.Material = Enum.Material.Neon
		eye.Color = Color3.new(1, 1, 1)
		eye.Parent = intro
	end
	intro.Parent = folder

	-- PNJ de la ville de départ : le bibliothécaire vend les livres de classes communes.
	local npc = Instance.new("Part")
	npc.Name = "Bibliothecaire"
	npc.Size = Vector3.new(3, 6, 3)
	npc.Position = Vector3.new(14, 3, -30)
	npc.Anchored = true
	npc.Color = Color3.fromRGB(120, 90, 200)
	npc.Material = Enum.Material.SmoothPlastic
	npc:SetAttribute("ClassShop", true)
	CollectionService:AddTag(npc, ClassService.shopTag)
	local npcGui = Instance.new("BillboardGui")
	npcGui.Size = UDim2.fromOffset(180, 24)
	npcGui.StudsOffset = Vector3.new(0, 4.5, 0)
	npcGui.AlwaysOnTop = true
	local npcLabel = Instance.new("TextLabel")
	npcLabel.Size = UDim2.fromScale(1, 1)
	npcLabel.BackgroundTransparency = 1
	npcLabel.TextColor3 = Color3.new(1, 1, 1)
	npcLabel.TextStrokeTransparency = 0.4
	npcLabel.TextScaled = true
	npcLabel.Text = Strings.get("shop_npc_name")
	npcLabel.Parent = npcGui
	npcGui.Parent = npc
	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText = Strings.get("shop_npc_name")
	prompt.ActionText = Strings.get("shop_prompt_action")
	prompt.MaxActivationDistance = 14
	prompt.RequiresLineOfSight = false
	prompt.Parent = npc
	npc.Parent = folder

	-- Forge de la ville de départ (enclume provisoire) : étiquette "Forge".
	local anvil = Instance.new("Part")
	anvil.Name = "Forge"
	anvil.Size = Vector3.new(5, 3, 3)
	anvil.Position = Vector3.new(-14, 1.5, -30)
	anvil.Anchored = true
	anvil.Color = Color3.fromRGB(70, 70, 78)
	anvil.Material = Enum.Material.Metal
	CollectionService:AddTag(anvil, ForgeService.forgeTag)
	local anvilGui = Instance.new("BillboardGui")
	anvilGui.Size = UDim2.fromOffset(180, 24)
	anvilGui.StudsOffset = Vector3.new(0, 3, 0)
	anvilGui.AlwaysOnTop = true
	local anvilLabel = Instance.new("TextLabel")
	anvilLabel.Size = UDim2.fromScale(1, 1)
	anvilLabel.BackgroundTransparency = 1
	anvilLabel.TextColor3 = Color3.new(1, 1, 1)
	anvilLabel.TextStrokeTransparency = 0.4
	anvilLabel.TextScaled = true
	anvilLabel.Text = Strings.get("forge_title")
	anvilLabel.Parent = anvilGui
	anvilGui.Parent = anvil
	anvil.Parent = folder

	-- Atelier (artisanat) et marchand de potions de la ville de départ.
	local function station(
		name: string,
		position: Vector3,
		color: Color3,
		tag: string,
		label: string
	)
		local part = Instance.new("Part")
		part.Name = name
		part.Size = Vector3.new(5, 3, 4)
		part.Position = position
		part.Anchored = true
		part.Color = color
		part.Material = Enum.Material.WoodPlanks
		CollectionService:AddTag(part, tag)
		local gui = Instance.new("BillboardGui")
		gui.Size = UDim2.fromOffset(180, 24)
		gui.StudsOffset = Vector3.new(0, 3, 0)
		gui.AlwaysOnTop = true
		local text = Instance.new("TextLabel")
		text.Size = UDim2.fromScale(1, 1)
		text.BackgroundTransparency = 1
		text.TextColor3 = Color3.new(1, 1, 1)
		text.TextStrokeTransparency = 0.4
		text.TextScaled = true
		text.Text = label
		text.Parent = gui
		gui.Parent = part
		part.Parent = folder
	end
	station(
		"Atelier",
		Vector3.new(-22, 1.5, -30),
		Color3.fromRGB(150, 110, 70),
		CraftingService.stationTag,
		Strings.get("craft_station_name")
	)
	station(
		"Marchand",
		Vector3.new(22, 1.5, -30),
		Color3.fromRGB(80, 150, 110),
		CraftingService.shopTag,
		Strings.get("potion_shop_name")
	)

	for _, camp in CAMPS do
		for i = 1, camp.count do
			local angle = (i / camp.count) * math.pi * 2
			local radius = 14 + (i % 3) * 5
			local position = camp.center
				+ Vector3.new(math.cos(angle) * radius, 0, math.sin(angle) * radius)
			local slime = makeSlime(camp.level, position)
			slime.part.Parent = folder
			table.insert(slimes, slime)
		end
	end

	folder.Parent = Workspace
	return folder
end

local function kill(slime: Slime, player: Player)
	local xp, ecus = ProgressionService.rewardKill(player, slime.level)
	AuditLog.record(
		"kill",
		{ userId = player.UserId, monsterLevel = slime.level, xp = xp, ecus = ecus }
	)
	VfxService.broadcast({
		source = "monster",
		key = VfxRules.monster("death", "gelatin"),
		casterPosition = slime.part.Position,
		targetPosition = slime.part.Position,
		area = slime.part.Position - Vector3.new(0, 1.5, 0),
	})
	table.clear(slime.effects)
	slime.part.Transparency = 1
	slime.part.CanCollide = false
	task.delay(RESPAWN_SECONDS, function()
		slime.health = slime.maxHealth
		slime.part.Transparency = 0
		slime.part.CanCollide = true
		refreshLabel(slime)
	end)
end

local function damageSlime(slime: Slime, amount: number, player: Player)
	if slime.health <= 0 then
		return
	end
	slime.health -= math.floor(amount + 0.5)
	refreshLabel(slime)
	-- Éclair blanc très bref pour montrer la touche.
	local baseColor = slime.part.Color
	if baseColor ~= Color3.new(1, 1, 1) then
		slime.part.Color = Color3.new(1, 1, 1)
		task.delay(0.08, function()
			slime.part.Color = baseColor
		end)
	end
	if slime.health <= 0 then
		kill(slime, player)
	end
end

local function foes(): { CombatService.Foe }
	local list: { CombatService.Foe } = {}
	for _, slime in slimes do
		if slime.health <= 0 then
			continue
		end
		table.insert(list, {
			key = slime,
			part = slime.part :: BasePart,
			effects = slime.effects,
			alive = function(): boolean
				return slime.health > 0 and slime.part.Parent ~= nil
			end,
			damage = function(amount: number, player: Player)
				damageSlime(slime, amount, player)
			end,
		})
	end
	return list
end

function GreyboxService.start()
	build()
	CombatService.registerFoes(foes)
	AuditLog.record("greybox_ready", { slimes = #slimes })
end

return GreyboxService
