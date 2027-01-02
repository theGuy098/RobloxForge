--!strict
-- Boss connus d'un joueur (drapeau pageBoss). Un boss est connu dès qu'on l'approche ou qu'on le bat. Le compte vit
-- dans `storyFlags` (« boss_<id> » = nombre de victoires, 0 = seulement vu), sans champ de sauvegarde neuf, comme
-- DungeonProgress. Les boss jamais rencontrés ne partent pas au client : ni identifiant, ni nom, ni lieu.
--
-- Branchement : BossConnusService.start() (init.server) et la ligne de GameEvents (voir la note de branchement).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AchievementData = require(Shared.data.AchievementData)
local AtelierData = require(Shared.data.AtelierData)
local Bestiary = require(Shared.data.Bestiary)
local Cave = require(Shared.data.donjons.CaveQuiRespire)
local MaterialDrops = require(Shared.data.MaterialDrops)
local Retires = require(Shared.data.monstres.retires)
local Achievements = require(Shared.logic.Achievements)
local BossButin = require(Shared.logic.BossButin)
local DataSchema = require(Shared.logic.DataSchema)
local DungeonProgress = require(Shared.logic.DungeonProgress)
local DataService = require(script.Parent.Parent.persistence.DataService)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)

local SCAN_SECONDS = 2
-- Distance à laquelle un boss éveillé compte comme « rencontré » (celle de sa barre de vie).
local SEEN_STUDS = 150
local MAX_KILLS = 9999

local BossConnusService = {}

type Entry = {
	id: string,
	level: number?,
	species: any?, -- boss du bestiaire
	place: string?,
	dungeon: boolean?,
}

local entries: { Entry } = {}
local byId: { [string]: Entry } = {}
for _, zone in Bestiary.zones :: { any } do
	for _, species in zone.bosses or {} do
		local entry = {
			id = species.id,
			level = zone.maxLevel + Bestiary.bossLevelOffset,
			species = species,
			place = zone.name,
		}
		table.insert(entries, entry)
		byId[species.id] = entry
	end
end
table.sort(entries, function(a: Entry, b: Entry)
	return (a.level or 0) < (b.level or 0)
end)
-- Le boss de la Cave : son niveau suit celui du groupe, il n'en a pas de fixe.
table.insert(entries, { id = Cave.boss.id, dungeon = true })

local bosses: { [BasePart]: boolean } = {}
local started = false

local function flagOf(id: string): string
	return `boss_{id}`
end

-- Victoires notées, ou nil si jamais rencontré.
local function flagKills(data: any, id: string): number?
	local text = if data.storyFlags then data.storyFlags[flagOf(id)] else nil
	return if type(text) == "string" then tonumber(text) else nil
end

local function write(data: any, id: string, kills: number): boolean
	local flags = data.storyFlags or {}
	local key = flagOf(id)
	if flags[key] == nil then
		local count = 0
		for _ in flags do
			count += 1
		end
		if count >= DataSchema.LIMITS.storyFlags then
			return false
		end
	end
	flags[key] = tostring(math.clamp(kills, 0, MAX_KILLS))
	data.storyFlags = flags
	return true
end

-- Victoires connues, toutes sources confondues : le drapeau, les succès (drapeau rewards) et la Cave.
local function killsOf(data: any, tracker: any, entry: Entry): number?
	if entry.dungeon then
		local wins = DungeonProgress.read(data, Cave.id).wins
		local noted = flagKills(data, entry.id)
		return if wins > 0 then wins else noted
	end
	local noted = flagKills(data, entry.id)
	local counted = 0
	for _, def in AchievementData.achievements :: { any } do
		if def.metric == "boss_killed:" .. entry.id then
			local progress = tracker:progress(def.id)
			if progress then
				counted = math.max(counted, progress.current)
			end
		end
	end
	if noted == nil and counted == 0 then
		return nil
	end
	return math.max(noted or 0, counted)
end

local function sheet(entry: Entry, kills: number): { [string]: any }
	if entry.dungeon then
		local rewards = Cave.rewards
		return {
			known = true,
			id = entry.id,
			nameKey = Cave.boss.nameKey,
			placeKey = Cave.nameKey,
			kills = kills,
			byDifficulty = rewards.boss,
			delaySeconds = rewards.bossDelaySeconds,
		}
	end
	return {
		known = true,
		id = entry.id,
		name = entry.species.name,
		place = entry.place,
		level = entry.level,
		kills = kills,
		drops = BossButin.drops(entry.species, (MaterialDrops.bySpecies :: any)[entry.id]),
		equipment = BossButin.equipmentChances(),
		rarity = AtelierData.loot.rarity.boss,
	}
end

-- Ce que la page reçoit.
function BossConnusService.list(data: any): { [string]: any }
	local tracker = Achievements.new(AchievementData, data.achievements)
	local rows = {}
	for _, entry in entries do
		local kills = killsOf(data, tracker, entry)
		if kills then
			table.insert(rows, sheet(entry, kills))
		elseif entry.dungeon or not Retires.retiree(entry.id) then
			-- Un boss retiré (modèle pas prêt) n'apparaît nulle part : pas de « ??? » impossible à découvrir.
			table.insert(rows, { known = false })
		end
	end
	return { bosses = rows }
end

-- Le joueur a rencontré ce boss (sans l'avoir battu).
function BossConnusService.meet(player: Player, id: string)
	local data: any = DataService.get(player)
	if data == nil or byId[id] == nil or flagKills(data, id) ~= nil then
		return
	end
	write(data, id, 0)
end

-- Faits de GameEvents : la mort d'un boss (boss de zone, de repaire ou de camp) arrive comme « kill » avec son espèce.
function BossConnusService.receive(player: Player, name: string, payload: any)
	if name ~= "kill" or type(payload) ~= "table" or type(payload.species) ~= "string" then
		return
	end
	local entry = byId[payload.species]
	local data: any = DataService.get(player)
	if entry == nil or data == nil then
		return
	end
	-- Le compte des succès a pu avancer avant ce fait : on part du drapeau seul, sans compter deux fois.
	write(data, entry.id, (flagKills(data, entry.id) or 0) + 1)
end

local function watch(instance: Instance)
	if instance:IsA("BasePart") and instance:GetAttribute("Boss") == true then
		bosses[instance] = true
	end
end

-- Un passage : chaque joueur près d'un boss présent le note comme rencontré.
function BossConnusService.scan()
	for part in bosses do
		if part.Parent == nil then
			bosses[part] = nil
			continue
		end
		local id = part:GetAttribute("Species")
		if type(id) ~= "string" or byId[id] == nil or part.Transparency >= 1 then
			continue
		end
		for _, player in Players:GetPlayers() do
			local character = player.Character
			local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
			if
				root
				and root:IsA("BasePart")
				and (root.Position - part.Position).Magnitude <= SEEN_STUDS
			then
				BossConnusService.meet(player, id)
			end
		end
	end
end

function BossConnusService.start()
	if started then
		return
	end
	started = true
	RemoteService.on("BossListe", function(player: Player): any
		local data = DataService.get(player)
		return if data then BossConnusService.list(data) else { bosses = {} }
	end)
	Workspace.DescendantAdded:Connect(watch)
	for _, instance in Workspace:GetDescendants() do
		watch(instance)
	end
	task.spawn(function()
		while true do
			task.wait(SCAN_SECONDS)
			BossConnusService.scan()
		end
	end)
end

return BossConnusService
