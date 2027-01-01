--!strict
-- Les monstres d'une ville attaquée : pose les vagues à la porte, les inscrit au combat et à MonsterService,
-- verse les récompenses et retire tout à la fin. Les règles sont dans shared/logic/AssautVagues. Rien tant que
-- `start` n'est pas appelé (par CityAttackService, drapeau `cityAttacks`).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AssautVagues = require(Shared.logic.AssautVagues)
local Bestiary = require(Shared.data.Bestiary)
local Carte = require(Shared.data.carte)
local CarteRelief = require(Shared.logic.CarteRelief)
local CombatConfig = require(Shared.data.CombatConfig)
local ContinentData = require(Shared.data.ContinentData)
local RegionMap = require(Shared.data.RegionMap)
local ReperesData = require(Shared.data.ReperesMonstresData)
local Routes = require(Shared.data.ReperesMonstresRoutes)
local Spawning = require(Shared.logic.Spawning)
local AuditLog = require(script.Parent.AuditLog)
local CombatService = require(script.Parent.CombatService)
local GameEvents = require(script.Parent.GameEvents)
local LootService = require(script.Parent.LootService)
local MonsterService = require(script.Parent.MonsterService)
local ProgressionService = require(script.Parent.ProgressionService)

type Monster = MonsterService.Monster

export type Options = {
	-- Un joueur a touché un monstre de l'assaut.
	onHit: (player: Player) -> (),
	-- Un monstre est tombé ; il valait ce nombre de points de la bataille.
	onKill: (player: Player, points: number) -> (),
}

local AssautMonstres = {}

local spawning = Spawning.new(Bestiary :: any, ContinentData :: any)
local tracker = AssautVagues.newTracker()
local monsters: { Monster } = {}
local worth: { [Monster]: number } = {}
local pending: { { member: AssautVagues.Member, index: number, points: number } } = {}
local options: Options? = nil
local reader: any = nil
local gate: AssautVagues.Gate? = nil
local gateAttack = ""

local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Include
groundParams.FilterDescendantsInstances = { Workspace.Terrain }

local function groundAt(x: number, z: number): number?
	local y = reader.sample(x, z)
	local hit = Workspace:Raycast(Vector3.new(x, y + 80, z), Vector3.new(0, -240, 0), groundParams)
	if hit and hit.Material ~= Enum.Material.Water then
		return hit.Position.Y
	end
	return nil
end

local function townOf(id: string): any
	for _, town in RegionMap.towns do
		if town.id == id then
			return town
		end
	end
	return nil
end

local function regionOf(id: string): any
	for _, region in RegionMap.regions do
		if region.id == id then
			return region
		end
	end
	return nil
end

-- Espèces de la région dont le modèle est prêt ; à défaut, celles du Val d'Aube.
local function readySpecies(region: any): { string }
	local list: { string } = {}
	for _, zone in Bestiary.zones :: any do
		if region ~= nil and zone.region == region.oldId then
			for _, species in zone.species do
				if Routes.disponible(species.id) then
					table.insert(list, species.id)
				end
			end
		end
	end
	if #list >= AssautVagues.SPECIES_PER_WAVE then
		return list
	end
	table.clear(list)
	for _, id in ReperesData.regions.val_d_aube.especes do
		if Routes.disponible(id) and spawning.species(id) ~= nil then
			table.insert(list, id)
		end
	end
	return list
end

local function refresh(monster: Monster)
	monster.part:SetAttribute("Health", math.max(0, monster.health))
	monster.part:SetAttribute("MaxHealth", monster.maxHealth)
end

local function remove(monster: Monster)
	local index = table.find(monsters, monster)
	if index then
		table.remove(monsters, index)
	end
	worth[monster] = nil
	MonsterService.reset(monster)
	monster.health = 0
	monster.part:Destroy()
end

local function kill(monster: Monster, player: Player)
	local points = worth[monster] or 0
	local xp, ecus = ProgressionService.rewardKill(player, monster.level, 1, monster.vfxId)
	AuditLog.record(
		"kill",
		{ userId = player.UserId, monsterLevel = monster.level, xp = xp, ecus = ecus }
	)
	pcall(GameEvents.emit, player, "monsterKilled", {
		target = monster.vfxId,
		species = monster.vfxId,
		position = monster.part.Position,
	})
	local silhouette = monster.part:GetAttribute("Silhouette")
	LootService.monsterDrop(
		player,
		monster.vfxId,
		if type(silhouette) == "string" then silhouette else "",
		monster.level,
		false
	)
	MonsterService.playDeath(monster)
	remove(monster)
	if options then
		options.onKill(player, points)
	end
end

local function damage(monster: Monster, amount: number, player: Player)
	if monster.health <= 0 then
		return
	end
	monster.health -= math.min(math.floor(amount + 0.5), monster.health)
	refresh(monster)
	if options then
		options.onHit(player)
	end
	if monster.health <= 0 then
		kill(monster, player)
	else
		MonsterService.provoke(monster, player)
	end
end

local function foes(): { CombatService.Foe }
	local list: { CombatService.Foe } = {}
	for _, monster in monsters do
		if monster.health > 0 then
			table.insert(list, {
				key = monster,
				part = monster.part :: BasePart,
				effects = monster.body.effects,
				alive = function(): boolean
					return monster.health > 0 and monster.part.Parent ~= nil
				end,
				damage = function(amount: number, player: Player)
					damage(monster, amount, player)
				end,
				engaged = function(): boolean
					return MonsterService.isEngaged(monster)
				end,
			})
		end
	end
	return list
end

local function make(member: AssautVagues.Member, position: Vector3): Monster?
	local species = spawning.species(member.species)
	if species == nil then
		return nil
	end
	local main = species.colors[1]
	local scale = math.clamp(species.size, 2, 16)
	local size = Vector3.new(scale, scale * 0.8, scale)
	local part = Instance.new("Part")
	part.Name = species.id
	part:SetAttribute("Species", species.id)
	part.Size = size
	part.Color = Color3.fromRGB(main[1], main[2], main[3])
	part.Material = Enum.Material.SmoothPlastic
	part.Anchored = true
	part.CFrame = CFrame.new(position + Vector3.new(0, size.Y / 2, 0))
	part:SetAttribute("Level", member.level)
	part:SetAttribute("Boss", false)
	part:SetAttribute("Silhouette", species.silhouette)
	part:SetAttribute("DisplayName", species.name)
	part:SetAttribute("Assaut", true)
	local maxHealth = math.floor(
		ProgressionService.referenceDamage(member.level)
				* CombatConfig.killSecondsTarget
				/ CombatConfig.attackCooldown
				* species.healthFactor
			+ 0.5
	)
	local monster: Monster = {
		part = part,
		name = species.name,
		level = member.level,
		health = maxHealth,
		maxHealth = maxHealth,
		vfxId = species.id,
		body = MonsterService.newBody(part, false, species.damageFactor),
	}
	refresh(monster)
	return monster
end

-- Pose les monstres en attente ; un sol introuvable est retenté au pas suivant.
local function place()
	local at = gate
	if at == nil or #pending == 0 then
		return
	end
	local folder = Workspace:FindFirstChild("Greybox")
	if folder == nil then
		folder = Instance.new("Folder")
		folder.Name = "Greybox" -- le dossier que le client regarde
		folder.Parent = Workspace
	end
	for i = #pending, 1, -1 do
		local waiting = pending[i]
		local x, z = AssautVagues.spot(at, waiting.index)
		local y = groundAt(x, z)
		if y ~= nil then
			local monster = make(waiting.member, Vector3.new(x, y, z))
			if monster then
				monster.part.Parent = folder
				worth[monster] = waiting.points
				table.insert(monsters, monster)
			end
			table.remove(pending, i)
		end
	end
end

function AssautMonstres.clear()
	table.clear(pending)
	for _, monster in table.clone(monsters) do
		remove(monster)
	end
end

function AssautMonstres.alive(): number
	return #monsters + #pending
end

-- La porte de cette attaque (nil avant `start`).
function AssautMonstres.gate(attack: any): AssautVagues.Gate?
	local town = townOf(attack.town)
	if reader == nil or town == nil then
		return nil
	end
	if gateAttack ~= attack.id then
		gateAttack = attack.id
		gate = AssautVagues.gate(
			attack.id,
			town.x,
			town.z,
			town.radius,
			function(x: number, z: number): boolean
				return groundAt(x, z) ~= nil
			end
		)
	end
	return gate
end

-- À chaque pas de CityAttackService. `battle` : nil hors de l'assaut. `levels` : niveaux des défenseurs présents.
function AssautMonstres.sync(attack: any, battle: any, levels: { number })
	if options == nil then
		return
	end
	local order = AssautVagues.follow(tracker, attack.id, battle)
	if order.clear then
		AssautMonstres.clear()
	end
	local wave = order.wave
	local town = townOf(attack.town)
	if wave ~= nil and town ~= nil then
		AssautMonstres.gate(attack)
		local region = regionOf(town.region)
		local level = AssautVagues.level(
			wave,
			levels,
			if region then region.minLevel else 1,
			if region then region.maxLevel else 20
		)
		local members = AssautVagues.members(
			attack.id,
			wave,
			battle.players,
			level,
			readySpecies(region),
			tracker.spawned
		)
		local points = AssautVagues.points(wave, battle.players, #members)
		for _, member in members do
			tracker.spawned += 1
			table.insert(pending, { member = member, index = tracker.spawned, points = points })
		end
		AuditLog.record(
			"assaut_vague",
			{ town = attack.town, wave = wave, monsters = #members, level = level }
		)
	end
	place()
end

function AssautMonstres.start(given: Options)
	if options ~= nil then
		return
	end
	options = given
	reader = CarteRelief.new(Carte :: any) :: any
	CombatService.registerFoes(foes)
	MonsterService.register(monsters, refresh)
end

return AssautMonstres
