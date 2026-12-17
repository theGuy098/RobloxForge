--!strict
-- Distribue le butin : écus, matériaux et équipements (boss, coffres). La logique de tirage vient de
-- shared/logic/Loot ; ce service l'applique aux données du joueur et prévient le client (LootReceived).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Bestiary = require(Shared.data.Bestiary)
local Loot = require(Shared.logic.Loot)
local AuditLog = require(script.Parent.AuditLog)
local DataService = require(script.Parent.Parent.persistence.DataService)
local ForgeService = require(script.Parent.ForgeService)
local ProgressionService = require(script.Parent.ProgressionService)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)

local LootService = {}

local random = Random.new()

local bossSpecies: { [string]: any } = {}
for _, zone in (Bestiary :: any).zones do
	for _, boss in zone.bosses do
		bossSpecies[boss.id] = boss
	end
end

local function rng(): number
	return random:NextNumber()
end

-- Applique une récompense (ecus, materials, equipment) et renvoie ce qui a réellement été donné.
function LootService.apply(
	player: Player,
	source: string,
	reward: Loot.ChestReward
): { [string]: any }
	local data = DataService.get(player)
	local given = { source = source, ecus = 0, materials = {}, items = {}, full = false }
	if data == nil then
		return given
	end
	if reward.ecus > 0 then
		ProgressionService.grant(player, 0, reward.ecus)
		given.ecus = reward.ecus
	end
	for _, material in reward.materials do
		if ForgeService.addMaterial(player, material.id, material.count) then
			table.insert(given.materials, material)
		end
	end
	for _, drop in reward.equipment do
		if ForgeService.grantDrop(player, drop) then
			table.insert(given.items, drop)
		else
			given.full = true
		end
	end
	AuditLog.record("loot", {
		userId = player.UserId,
		source = source,
		ecus = given.ecus,
		items = #given.items,
		materials = #given.materials,
	})
	RemoteService.push(player, "LootReceived", given)
	ProgressionService.pushInitial(player)
	return given
end

-- Butin d'un boss : ses matériaux propres (Bestiary) et un équipement de son niveau.
function LootService.bossDrop(player: Player, speciesId: string, level: number)
	local reward: Loot.ChestReward = { ecus = 0, materials = {}, equipment = {} }
	local species = bossSpecies[speciesId]
	if species then
		for _, drop in species.loot do
			if rng() < drop.chance then
				table.insert(reward.materials, {
					id = drop.material,
					count = random:NextInteger(drop.min, drop.max),
				})
			end
		end
	end
	local rollRarity = function(): string
		return ForgeService.rollRarity(player)
	end
	local chance = 0.45
	for _ = 1, 3 do
		if rng() < chance then
			local drop =
				Loot.equipment(ForgeService.lootContext, Loot.itemLevel(level), rollRarity, rng)
			if drop then
				table.insert(reward.equipment, drop)
			end
		end
		chance *= 0.4
	end
	return LootService.apply(player, "boss", reward)
end

return LootService
