--!strict
-- Butin d'équipement (logique pure) : niveau d'objet selon le niveau du joueur ou du boss, choix d'une
-- arme ou d'une pièce d'armure, contenu des coffres. La rareté d'un objet trouvé vient d'une table propre au
-- butin (`Loot.rollRarity`), jamais de la forge du joueur.

local Smithing = require("./Smithing")
local ItemStats = require("./ItemStats")
local AtelierData = require("../data/AtelierData")

local Loot = {}

export type Context = {
	weapons: { any },
	categories: { string },
	armor: { any },
	materials: { { id: string, level: number, rarity: string?, boss: boolean? } },
}

export type Drop = { defId: string, itemLevel: number, rarity: string, variant: number }

-- Les armes et armures vont de 1 à 26 ; les joueurs et les boss montent jusqu'à ~90.
Loot.MAX_ITEM_LEVEL = 26

function Loot.itemLevel(entityLevel: number, bonus: number?): number
	return math.clamp(math.floor(entityLevel / 3.5) + 1 + (bonus or 0), 1, Loot.MAX_ITEM_LEVEL)
end

local function pick<T>(list: { T }, rng: () -> number): T
	return list[1 + math.floor(rng() * #list) % #list]
end

-- Rareté d'un objet trouvé sur un monstre (« monster »), un boss ou dans un coffre. Un seul tirage.
function Loot.rollRarity(source: string, rng: () -> number): string
	local weights = AtelierData.loot.rarity[source] or AtelierData.loot.rarity.monster
	local value = rng()
	local cumulative = 0
	for _, rarity in ItemStats.rarityOrder do
		cumulative += weights[rarity]
		if value < cumulative then
			return rarity
		end
	end
	return "commun"
end

-- Équipement laissé parfois par un monstre ordinaire : jamais au-dessus du niveau du monstre ni du joueur.
function Loot.monsterEquipment(
	ctx: Context,
	playerLevel: number,
	monsterLevel: number,
	rng: () -> number
): Drop?
	if rng() >= AtelierData.loot.monsterEquipChance then
		return nil
	end
	return Loot.equipment(ctx, math.min(playerLevel, monsterLevel), function()
		return Loot.rollRarity("monster", rng)
	end, rng)
end

-- Un équipement : une arme ou une pièce d'armure, au niveau (par dizaines) de la fourchette du joueur.
-- Le modèle (1 à 26) est tiré au hasard : il ne change les stats que de 25 % au plus.
function Loot.equipment(
	ctx: Context,
	level: number,
	rollRarity: () -> string,
	rng: () -> number
): Drop?
	local rarity = rollRarity()
	local itemLevel = ItemStats.dropLevel(level, rng)
	local variant = 1 + math.floor(rng() * ItemStats.VARIANT_MAX) % ItemStats.VARIANT_MAX
	if rng() < 0.5 then
		local slots = { "casque", "plastron", "bottes" }
		local piece = Smithing.pickArmor(ctx.armor, pick(slots, rng), nil, variant, rng)
		if piece then
			return {
				defId = piece.id,
				itemLevel = itemLevel,
				rarity = rarity,
				variant = piece.level,
			}
		end
	end
	local category = pick(ctx.categories, rng)
	local weapon = Smithing.pickVariant(ctx.weapons, category, variant)
	if weapon == nil then
		return nil
	end
	return { defId = weapon.id, itemLevel = itemLevel, rarity = rarity, variant = weapon.itemLevel }
end

export type ChestReward = {
	ecus: number,
	materials: { { id: string, count: number } },
	equipment: { Drop },
}

-- Contenu d'un coffre. `config` (data/ChestData) : par rareté, ecus, materialRolls, equipChance,
-- equipMax, levelBonus.
function Loot.chest(
	config: any,
	chestRarity: string,
	playerLevel: number,
	ctx: Context,
	rollRarity: () -> string,
	rng: () -> number
): ChestReward
	local spec = config.rarities[chestRarity]
	local reward: ChestReward = { ecus = 0, materials = {}, equipment = {} }
	local scale = 1 + playerLevel * config.ecusPerLevel
	reward.ecus = math.floor((spec.ecusMin + (spec.ecusMax - spec.ecusMin) * rng()) * scale)
	-- Matériaux : leur niveau suit celui du joueur (8 niveaux de matériaux sur ~100 niveaux).
	local maxMaterial = math.clamp(math.ceil(playerLevel / 12) + spec.materialBonus, 1, 8)
	local usable = {}
	for _, material in ctx.materials do
		-- Les drops de boss ne se gagnent que sur leur boss.
		if material.level <= maxMaterial and not material.boss then
			table.insert(usable, material)
		end
	end
	local merged: { [string]: number } = {}
	if #usable > 0 then
		local rolls = spec.materialRollsMin
			+ math.floor(rng() * (spec.materialRollsMax - spec.materialRollsMin + 1))
		for _ = 1, rolls do
			local material = ItemStats.pickByRarity(usable, rng)
			merged[material.id] = (merged[material.id] or 0)
				+ 1
				+ math.floor(rng() * spec.materialCount)
		end
	end
	for id, count in merged do
		table.insert(reward.materials, { id = id, count = count })
	end
	table.sort(reward.materials, function(a, b)
		return a.id < b.id
	end)
	-- Équipements : chance décroissante pour chaque exemplaire supplémentaire.
	local chance = spec.equipChance
	for _ = 1, spec.equipMax do
		if rng() < chance then
			local drop = Loot.equipment(ctx, playerLevel + spec.levelBonus * 5, rollRarity, rng)
			if drop then
				table.insert(reward.equipment, drop)
			end
		end
		chance *= 0.5
	end
	return reward
end

return Loot
