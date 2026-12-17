--!strict
-- Butin d'équipement (logique pure) : niveau d'objet selon le niveau du joueur ou du boss, choix d'une
-- arme ou d'une pièce d'armure, contenu des coffres. La rareté d'un équipement est tirée par `rollRarity`
-- (la même fonction que la forge : mêmes probabilités qu'à l'artisanat).

local Smithing = require("./Smithing")

local Loot = {}

export type Context = {
	weapons: { any },
	categories: { string },
	armor: { any },
	materials: { { id: string, level: number } },
}

export type Drop = { defId: string, itemLevel: number, rarity: string }

-- Les armes et armures vont de 1 à 26 ; les joueurs et les boss montent jusqu'à ~90.
Loot.MAX_ITEM_LEVEL = 26

function Loot.itemLevel(entityLevel: number, bonus: number?): number
	return math.clamp(math.floor(entityLevel / 3.5) + 1 + (bonus or 0), 1, Loot.MAX_ITEM_LEVEL)
end

local function pick<T>(list: { T }, rng: () -> number): T
	return list[1 + math.floor(rng() * #list) % #list]
end

-- Un équipement au niveau visé : une arme ou une pièce d'armure, une fois sur deux.
function Loot.equipment(
	ctx: Context,
	level: number,
	rollRarity: () -> string,
	rng: () -> number
): Drop?
	local rarity = rollRarity()
	if rng() < 0.5 then
		local slots = { "casque", "plastron", "bottes" }
		local piece = Smithing.pickArmor(ctx.armor, pick(slots, rng), nil, level, rng)
		if piece then
			return { defId = piece.id, itemLevel = piece.level, rarity = rarity }
		end
	end
	local category = pick(ctx.categories, rng)
	local weapon = Smithing.pickWeapon(ctx.weapons, category, rarity, level)
		or Smithing.pickWeapon(ctx.weapons, category, "commun", level)
	if weapon == nil then
		return nil
	end
	return { defId = weapon.id, itemLevel = weapon.itemLevel, rarity = weapon.rarity }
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
		if material.level <= maxMaterial then
			table.insert(usable, material)
		end
	end
	local merged: { [string]: number } = {}
	if #usable > 0 then
		local rolls = spec.materialRollsMin
			+ math.floor(rng() * (spec.materialRollsMax - spec.materialRollsMin + 1))
		for _ = 1, rolls do
			local material = pick(usable, rng)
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
			local drop =
				Loot.equipment(ctx, Loot.itemLevel(playerLevel, spec.levelBonus), rollRarity, rng)
			if drop then
				table.insert(reward.equipment, drop)
			end
		end
		chance *= 0.5
	end
	return reward
end

return Loot
