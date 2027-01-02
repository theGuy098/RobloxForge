--!strict
-- Distribue le butin : écus, matériaux et équipements (boss, coffres). La logique de tirage vient de
-- shared/logic/Loot ; ce service l'applique aux données du joueur et prévient le client (LootReceived).

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Bestiary = require(Shared.data.Bestiary)
local BossButin = require(Shared.logic.BossButin)
local BossScaling = require(Shared.logic.BossScaling)
local DataSchema = require(Shared.logic.DataSchema)
local DeathDrops = require(Shared.logic.DeathDrops)
local LootShare = require(Shared.logic.LootShare)
local CreatureLoot = require(Shared.logic.CreatureLoot)
local Loot = require(Shared.logic.Loot)
local ItemStats = require(Shared.logic.ItemStats)
local MaterialData = require(Shared.data.MaterialData)
local MaterialDrops = require(Shared.data.MaterialDrops)
local ServerConfig = require(Shared.data.ServerConfig)
local Smithing = require(Shared.logic.Smithing)
local EquipmentData = require(Shared.data.EquipmentData)
local Forge = require(Shared.logic.Forge)
local WeaponCatalog = require(Shared.data.WeaponCatalog)
local LootTuningGate = require(Shared.logic.LootTuningGate)
local AuditLog = require(script.Parent.AuditLog)
local DataService = require(script.Parent.Parent.persistence.DataService)
local ForgeService = require(script.Parent.ForgeService)
local GameEvents = require(script.Parent.GameEvents)
local ProgressionService = require(script.Parent.ProgressionService)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)
local SuccesEnvois = require(script.Parent.SuccesEnvois)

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

-- Lit le drapeau au moment du tirage (et non au chargement) : une désactivation prend effet sans relancer
-- le serveur. La lecture est protégée : si la configuration est illisible, la correction reste coupée.
local function lootTuningEnabled(): boolean
	local ok, enabled = pcall(LootTuningGate.isEnabled, (ServerConfig :: any).features)
	return ok and enabled
end

local weaponById: { [string]: any } = {}
for _, weapon in WeaponCatalog.weapons do
	weaponById[weapon.id] = weapon
end
local forgeRules = Forge.new(EquipmentData)
-- Niveau de la meilleure matière d'un métal : avec elle, un forgeron atteint son plus haut modèle.
local bestMetal = 1
for _, material in MaterialData.materials do
	if material.family == "minerai" or material.family == "metal" then
		bestMetal = math.max(bestMetal, material.level)
	end
end

-- Drapeau `forgeGestes` : une arme trouvée ne dépasse pas, par son seul modèle, celle qu'un forgeron fait au même
-- niveau. Ne touche que le butin neuf : rien de ce qui est déjà dans un sac.
local function capModel(drop: Loot.Drop): Loot.Drop
	local weapon = weaponById[drop.defId]
	if weapon == nil or (ServerConfig :: any).features.forgeGestes ~= true then
		return drop
	end
	local cap = forgeRules.itemLevel(bestMetal, drop.itemLevel)
	if weapon.itemLevel <= cap then
		return drop
	end
	local lower = Smithing.pickVariant(WeaponCatalog.weapons, weapon.category, cap)
	return {
		defId = lower.id,
		itemLevel = drop.itemLevel,
		rarity = drop.rarity,
		variant = lower.itemLevel,
	}
end

-- Sac plein : garde l'équipement de côté (drapeau `butinEnAttente`). Faux : il est perdu comme avant.
local function holdDrop(data: any, drop: Loot.Drop): boolean
	if (ServerConfig :: any).features.butinEnAttente ~= true then
		return false
	end
	return DeathDrops.hold(data, HttpService:GenerateGUID(false), {
		defId = drop.defId,
		itemLevel = drop.itemLevel,
		rarity = drop.rarity,
		power = ItemStats.power(drop.itemLevel, drop.rarity, drop.variant or 1),
		damaged = false,
		-- Comme ForgeService.grantDrop : un objet trouvé vaut 20 à 60.
		quality = if (ServerConfig :: any).features.forgeGestes == true
			then random:NextInteger(20, 60)
			else nil,
	})
end

-- Applique une récompense (ecus, materials, equipment) et renvoie ce qui a réellement été donné.
function LootService.apply(
	player: Player,
	source: string,
	reward: Loot.ChestReward
): { [string]: any }
	local data = DataService.get(player)
	-- `waiting` : nombre d'équipements de `items` gardés de côté (absent : aucun).
	local given: { [string]: any } =
		{ source = source, ecus = 0, materials = {}, items = {}, full = false }
	if data == nil then
		return given
	end
	if reward.ecus > 0 then
		local before = data.ecus
		ProgressionService.grant(player, 0, reward.ecus)
		given.ecus = data.ecus - before
	end
	for _, material in reward.materials do
		-- Chaque exemplaire tire sa rareté (99 % commun, 0,6 % rare, 0,3 % épique, 0,1 % légendaire).
		local byRarity: { [string]: number } = {}
		for _ = 1, math.min(material.count, 200) do
			local rarity = ItemStats.rollMaterialRarity(rng)
			byRarity[rarity] = (byRarity[rarity] or 0) + 1
		end
		byRarity.commun = (byRarity.commun or 0) + math.max(0, material.count - 200)
		for _, rarity in ItemStats.rarityOrder do
			local n = byRarity[rarity]
			if n and n > 0 then
				local key = ItemStats.materialKey(material.id, rarity)
				-- La pile ne dépasse jamais le plafond du profil.
				local room = DataSchema.LIMITS.counter - (data.materials[key] or 0)
				if n > room then
					AuditLog.record(
						"reward_cut",
						{ userId = player.UserId, material = key, count = n - math.max(0, room) },
						"warn"
					)
				end
				n = math.min(n, room)
				if n > 0 and ForgeService.addMaterial(player, key, n) then
					table.insert(given.materials, { id = key, count = n })
				end
			end
		end
	end
	-- Ce qui attendait revient d'abord, s'il y a de la place.
	if DeathDrops.release(data) > 0 then
		ForgeService.pushInitial(player)
	end
	for _, found in reward.equipment do
		local drop = capModel(found)
		-- Les coffres de ville comptent dans le plafond d'objets.
		if
			DataSchema.bagCount(data) < DataSchema.MAX_ITEMS
			and ForgeService.grantDrop(player, drop)
		then
			table.insert(given.items, drop)
		elseif holdDrop(data, drop) then
			pcall(SuccesEnvois.objets, player, data, drop)
			table.insert(given.items, drop)
			given.waiting = (given.waiting or 0) + 1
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
	-- Tutoriel « Ramasser un butin » : le monde local n'a pas de coffre, le butin des monstres, du gibier et des
	-- boss le valide. Les coffres (chestOpened) et la récolte (resourceGathered) émettent déjà leurs propres faits.
	if
		source ~= "recolte"
		and source ~= "coffre"
		and (given.ecus > 0 or #given.materials > 0 or #given.items > 0)
	then
		local boss = (reward :: any).boss
		pcall(GameEvents.emit, player, "lootCollected", if boss then { boss = boss } else nil)
	end
	return given
end

export type Winner = { player: Player, share: number }

-- Un seul butin pour plusieurs vainqueurs (boss) : écus et matériaux découpés selon leurs parts, chaque équipement
-- donné à un seul d'entre eux, à tour de rôle (LootShare). Rien n'est copié.
function LootService.sharedDrop(winners: { Winner }, source: string, reward: Loot.ChestReward)
	if #winners == 1 then
		LootService.apply(winners[1].player, source, reward)
		return
	end
	local shares, participants, byId = {}, {}, {}
	local parts: { Loot.ChestReward } = {}
	for index, winner in winners do
		local userId = winner.player.UserId
		shares[index] = winner.share
		parts[index] = { ecus = 0, materials = {}, equipment = {} }
		(parts[index] :: any).boss = (reward :: any).boss
		byId[userId] = parts[index]
		table.insert(participants, { userId = userId, damage = winner.share, support = 0 })
	end
	for index, amount in BossScaling.split(reward.ecus, shares) do
		parts[index].ecus = amount
	end
	for _, material in reward.materials do
		for index, amount in BossScaling.split(material.count, shares) do
			if amount > 0 then
				table.insert(parts[index].materials, { id = material.id, count = amount })
			end
		end
	end
	local drops = {}
	for index in reward.equipment do
		table.insert(drops, { id = tostring(index) })
	end
	local seed = random:NextInteger(0, 1000)
	for _, assignment in (LootShare.assign(drops, participants, "tour", nil, seed)) do
		local part = byId[assignment.userId :: number]
		table.insert(part.equipment, reward.equipment[tonumber(assignment.dropId) :: number])
	end
	for index, part in parts do
		if part.ecus > 0 or #part.materials > 0 or #part.equipment > 0 then
			LootService.apply(winners[index].player, source, part)
		end
	end
end

-- Tirage du butin d'un boss : ses matériaux (Bestiary et drops uniques) et un équipement de son niveau.
function LootService.bossReward(speciesId: string, level: number): Loot.ChestReward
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
	-- Un seul tirage par mort : les drops uniques du boss passent ici et nulle part ailleurs.
	for _, drop in CreatureLoot.roll(MaterialDrops.bySpecies, speciesId, rng) do
		table.insert(reward.materials, drop)
	end
	local rollRarity = function(): string
		return Loot.rollRarity("boss", rng)
	end
	-- Les chances vivent dans BossButin : la page Boss affiche les mêmes.
	for _, chance in BossButin.equipmentChances() do
		if rng() < chance then
			local drop = Loot.equipment(ForgeService.lootContext, level, rollRarity, rng)
			if drop then
				table.insert(reward.equipment, drop)
			end
		end
	end
	return reward
end

function LootService.bossDrop(player: Player, speciesId: string, level: number)
	return LootService.apply(player, "boss", LootService.bossReward(speciesId, level))
end

-- Matériaux de chasse par animal et de monstre par silhouette (MaterialData).
local animalDrops: { [string]: { any } } = {}
local silhouetteDrops: { [string]: { any } } = {}
local essences: { any } = {}
for _, material in MaterialData.materials do
	if material.source == "chasse" and material.animal then
		animalDrops[material.animal] = animalDrops[material.animal] or {}
		table.insert(animalDrops[material.animal], material)
	elseif material.source == "monstre" and material.animal then
		silhouetteDrops[material.animal] = silhouetteDrops[material.animal] or {}
		table.insert(silhouetteDrops[material.animal], material)
	elseif material.source == "monstre" and material.family == "essence" then
		table.insert(essences, material)
	end
end

-- Chance de chaque famille de dépouille d'animal et quantité maximale.
local ANIMAL_CHANCE: { [string]: { number } } = {
	viande = { 0.85, 3 },
	cuir = { 0.5, 2 },
	fourrure = { 0.4, 2 },
	os = { 0.35, 2 },
	griffe = { 0.3, 2 },
	plume = { 0.6, 3 },
	trophee = { 0.06, 1 },
}

-- Dépouille d'un animal sauvage (sanglier, oiseau...). Renvoie ce qui a été donné, ou nil.
function LootService.wildlifeDrop(
	player: Player,
	animal: string,
	_level: number
): { [string]: any }?
	local reward: Loot.ChestReward = { ecus = 0, materials = {}, equipment = {} }
	local list: { any } = animalDrops[animal] or {}
	for _, material in list do
		local rule = ANIMAL_CHANCE[material.family]
		if rule and rng() < rule[1] then
			table.insert(
				reward.materials,
				{ id = material.id, count = random:NextInteger(1, rule[2]) }
			)
		end
	end
	if #reward.materials == 0 then
		return nil
	end
	return LootService.apply(player, "gibier", reward)
end

-- Butin d'un monstre ordinaire : les drops uniques de son espèce, parfois un matériau de sa silhouette
-- (niveau suivant le sien) ou une essence, et rarement un équipement. La correction LootTuning ne porte que sur le tirage générique.
-- `rare` : créature rare (absente de la table des espèces), le matériau de silhouette est garanti et
-- l'essence bien plus fréquente. Camps compris : la même fonction sert tous les monstres non boss.
local RARE_ESSENCE_CHANCE = 0.35
function LootService.monsterReward(
	player: Player,
	speciesId: string,
	silhouette: string,
	level: number,
	rare: boolean?
): Loot.ChestReward?
	local tier = math.clamp(math.ceil(level / 25), 1, 8)
	local tuned = lootTuningEnabled()
	local reward: Loot.ChestReward = { ecus = 0, materials = {}, equipment = {} }
	reward.materials = CreatureLoot.roll(MaterialDrops.bySpecies, speciesId, rng)
	-- Fêtes de saison : un peu plus de matières pendant la fête (bonus « loot » de SeasonEventData).
	local chance = CreatureLoot.GENERIC_CHANCE
	if (ServerConfig.features :: any).fetesSaison == true then
		local SeasonEvents = (require :: any)(Shared.logic.SeasonEvents)
		chance *= 1 + SeasonEvents.combinedBonus(os.time()).loot
	end
	if rare == true or rng() < chance then
		local pool = {}
		local list: { any } = silhouetteDrops[silhouette] or {}
		for _, material in list do
			if CreatureLoot.genericFits(material.level, tier) then
				table.insert(pool, material)
			end
		end
		if #pool > 0 then
			local pick = pool[random:NextInteger(1, #pool)]
			local count = LootTuningGate.monsterCount(tuned, random:NextInteger(1, 2), level)
			table.insert(reward.materials, { id = pick.id, count = count })
		end
	end
	if
		rng() < (if rare == true then RARE_ESSENCE_CHANCE else CreatureLoot.ESSENCE_CHANCE)
		and #essences > 0
	then
		local pool = {}
		for _, material in essences do
			if material.level <= tier then
				table.insert(pool, material)
			end
		end
		if #pool > 0 then
			-- Essence : quantité 1 de base, multipliée seulement si la correction est active.
			table.insert(reward.materials, {
				id = pool[random:NextInteger(1, #pool)].id,
				count = LootTuningGate.monsterCount(tuned, 1, level),
			})
		end
	end
	local equipment = Loot.monsterEquipment(
		ForgeService.lootContext,
		ProgressionService.levelOf(player),
		level,
		rng
	)
	if equipment then
		table.insert(reward.equipment, equipment)
	end
	if #reward.materials == 0 and #reward.equipment == 0 then
		return nil
	end
	return reward
end

function LootService.monsterDrop(
	player: Player,
	speciesId: string,
	silhouette: string,
	level: number,
	rare: boolean?
): { [string]: any }?
	local reward = LootService.monsterReward(player, speciesId, silhouette, level, rare)
	return if reward then LootService.apply(player, "monstre", reward) else nil
end

return LootService
