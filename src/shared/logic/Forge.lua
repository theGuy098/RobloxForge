--!strict
-- Forge : rareté d'un objet fabriqué, niveau et puissance d'objet, progression de forge, échec, et
-- fabrication atomique (matériaux consommés, objet créé avec identifiant unique).
-- Logique pure : les données, le générateur aléatoire (`rng() -> [0, 1)`) et la fabrique
-- d'identifiants sont injectés.

local DataSchema = require("./DataSchema")

-- La forme d'un objet unique est celle du profil (champs facultatifs compris).
export type Item = DataSchema.Item

export type Recipe = {
	id: string,
	level: number,
	materialLevel: number,
	inputs: { { material: string, count: number } },
	outputId: string,
}

export type State = {
	forgeLevel: number,
	forgeXp: number,
	materials: { [string]: number },
	items: { [string]: Item },
}

export type CraftResult = {
	ok: boolean,
	reason: string?,
	failed: boolean?,
	itemId: string?,
	item: Item?,
	xpGained: number?,
	levelsGained: number?,
}

export type Forge = {
	classBonus: (kind: string) -> number,
	effectiveForge: (forgeLevel: number, classBonus: number, specialization: number) -> number,
	rarityWeights: (effectiveForge: number) -> { [string]: number },
	rollRarity: (effectiveForge: number, rng: () -> number) -> string,
	itemLevel: (materialLevel: number, forgeLevel: number) -> number,
	itemPower: (itemLevel: number, rarity: string) -> number,
	xpForItem: (itemLevel: number, rarity: string) -> number,
	xpToNext: (forgeLevel: number) -> number,
	addForgeXp: (level: number, xp: number, gain: number) -> (number, number, number),
	failureChance: (
		effectiveForge: number,
		recipeLevel: number,
		statScore: number,
		affinity: number
	) -> number,
	craft: (
		state: State,
		recipe: Recipe,
		options: {
			rng: () -> number,
			newId: () -> string,
			classBonus: number,
			specialization: number,
			statScore: number,
			affinity: number,
			onFailure: string,
		}
	) -> CraftResult,
}

local Forge = {}

function Forge.new(data: any): Forge
	local weightsOrder: { string } = data.rarityOrder
	local forge = data.forge

	-- Bonus de forge d'un type de classe ("aucune", "artisan_commune", "legendaire_forge").
	local function bonusForKind(kind: string): number
		return data.classForgeBonus[kind] or 0
	end

	local function effectiveForge(
		forgeLevel: number,
		classBonus: number,
		specialization: number
	): number
		-- Spécialisation de craft (0 à 100) : jusqu'à +50 % de forge effective.
		return (forgeLevel + classBonus) * (1 + forge.specializationGainMax * specialization / 100)
	end

	-- Poids de rareté : chaque rareté haute est multipliée par 1 + g x F / (F + 100) ; le commun reprend le reste.
	local function rarityWeights(effective: number): { [string]: number }
		local saturation = effective / (effective + data.forgeHalfSaturation)
		local weights: { [string]: number } = {}
		local high = 0
		for _, rarity in weightsOrder do
			if rarity ~= "commun" then
				weights[rarity] = data.baseWeights[rarity]
					* (1 + data.forgeGainMax[rarity] * saturation)
				high += weights[rarity]
			end
		end
		weights.commun = 1 - high
		return weights
	end

	local function rollRarity(effective: number, rng: () -> number): string
		local weights = rarityWeights(effective)
		local value = rng()
		local cumulative = 0
		for _, rarity in weightsOrder do
			cumulative += weights[rarity]
			if value < cumulative then
				return rarity
			end
		end
		return weightsOrder[#weightsOrder]
	end

	local function itemLevel(materialLevel: number, forgeLevel: number): number
		return math.floor(
			(data.materialLevelWeight * materialLevel + forgeLevel) / (data.materialLevelWeight + 1)
		)
	end

	local function itemPower(level: number, rarity: string): number
		return data.basePower
			* (1 + data.powerGrowthPerLevel * (level - 1))
			* data.statMultiplier[rarity]
	end

	local function xpForItem(level: number, rarity: string): number
		return level * forge.xpRarityCoefficient[rarity]
	end

	local function xpToNext(forgeLevel: number): number
		return math.floor(forge.xpBase * (forgeLevel + 1) ^ forge.xpExponent + 0.5)
	end

	-- Renvoie (niveau, xp restante, niveaux gagnés).
	local function addForgeXp(level: number, xp: number, gain: number): (number, number, number)
		local gained = 0
		xp += gain
		while xp >= xpToNext(level) do
			xp -= xpToNext(level)
			level += 1
			gained += 1
		end
		return level, xp, gained
	end

	-- `statScore` (0 à 1) : saturation des stats Concentration (70 %) et Intelligence (30 %) ;
	-- `affinity` : affinité de la classe avec l'artisanat (voir Classes.affinity).
	local function failureChance(
		effective: number,
		recipeLevel: number,
		statScore: number,
		affinity: number
	): number
		local chance = forge.failureBase
			- forge.failureSlope * (effective - recipeLevel)
			- forge.statReductionMax * math.clamp(statScore, 0, 1) * affinity
		return math.clamp(chance, forge.failureMin, forge.failureMax)
	end

	-- Fabrication atomique : si les matériaux manquent, rien ne change. Sinon les matériaux sont
	-- consommés ; sur échec, `onFailure` vaut "salvage" (objet à -40 % de puissance) ou "lose"
	-- (40 % des matériaux perdus, le reste rendu, aucun objet).
	local function craft(state: State, recipe: Recipe, options: any): CraftResult
		for _, input in recipe.inputs do
			if (state.materials[input.material] or 0) < input.count then
				return { ok = false, reason = "missing_materials" }
			end
		end
		local effective =
			effectiveForge(state.forgeLevel, options.classBonus, options.specialization)
		local chance = failureChance(effective, recipe.level, options.statScore, options.affinity)
		local failed = options.rng() < chance
		local level = itemLevel(recipe.materialLevel, state.forgeLevel)

		if failed and options.onFailure == "lose" then
			for _, input in recipe.inputs do
				local lost = math.max(1, math.ceil(input.count * data.failureMaterialLoss))
				state.materials[input.material] = (state.materials[input.material] or 0) - lost
			end
			return { ok = true, failed = true, xpGained = 0, levelsGained = 0 }
		end

		for _, input in recipe.inputs do
			state.materials[input.material] = (state.materials[input.material] or 0) - input.count
		end
		local rarity = if failed then "commun" else rollRarity(effective, options.rng)
		local power = itemPower(level, rarity)
		if failed then
			power *= 1 - data.failureStatPenalty
		end
		local id = options.newId()
		assert(state.items[id] == nil, "duplicate item id")
		local item: Item = {
			defId = recipe.outputId,
			itemLevel = level,
			rarity = rarity,
			power = power,
			damaged = failed,
		}
		state.items[id] = item
		-- Un objet réussi donne de l'XP de forge ; un objet raté n'en donne pas.
		local gain = if failed then 0 else xpForItem(level, rarity)
		local newLevel, newXp, levels = addForgeXp(state.forgeLevel, state.forgeXp, gain)
		state.forgeLevel = newLevel
		state.forgeXp = newXp
		return {
			ok = true,
			failed = failed,
			itemId = id,
			item = item,
			xpGained = gain,
			levelsGained = levels,
		}
	end

	return {
		classBonus = bonusForKind,
		effectiveForge = effectiveForge,
		rarityWeights = rarityWeights,
		rollRarity = rollRarity,
		itemLevel = itemLevel,
		itemPower = itemPower,
		xpForItem = xpForItem,
		xpToNext = xpToNext,
		addForgeXp = addForgeXp,
		failureChance = failureChance,
		craft = craft,
	}
end

return Forge
