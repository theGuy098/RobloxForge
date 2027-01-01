--!strict
-- Artisanat hors forge : fabrication, XP par activité avec garde-fous anti-exploitation (recettes
-- triviales sans gain, plafond d'XP par heure), consommables et boutique PNJ.
-- Logique pure : données et horloge injectées (`now` en secondes).

local DataSchema = require("./DataSchema")
local ItemStats = require("./ItemStats")

-- Écus et piles ne dépassent jamais le plafond du profil.
local function capped(total: number): number
	return math.min(DataSchema.LIMITS.counter, total)
end

export type Skill = { level: number, xp: number, windowStart: number, windowXp: number }
export type State = {
	skills: { [string]: Skill },
	materials: { [string]: number },
	consumables: { [string]: number },
	ecus: number,
}
export type Result = {
	ok: boolean,
	reason: string?,
	xpGained: number?,
	levelsGained: number?,
}

export type Crafting = {
	xpToNext: (level: number) -> number,
	recipeXp: (recipeLevel: number) -> number,
	trivialFactor: (skillLevel: number, recipeLevel: number) -> number,
	hourlyCap: (level: number) -> number,
	skill: (state: State, activity: string) -> Skill,
	hasInputs: (state: State, recipeId: string) -> boolean,
	craft: (state: State, recipeId: string, now: number) -> Result,
	consume: (state: State, consumableId: string) -> (boolean, string?, any?),
	buy: (state: State, consumableId: string, count: number) -> (boolean, string?),
	sellMaterial: (state: State, materialId: string, count: number) -> (boolean, string?, number),
	materialValue: (materialId: string) -> number,
	sellPrice: (materialId: string) -> number,
	validate: () -> { string },
}

local Crafting = {}

-- Un matériau « commun » se retrouve aussi sous ses variantes rares : une recette les accepte toutes
-- (les communs d'abord, les plus précieux en dernier).
local function ownedWithRarities(state: State, id: string): number
	local total = 0
	for _, rarity in ItemStats.rarityOrder do
		total += state.materials[ItemStats.materialKey(id, rarity)] or 0
	end
	return total
end

local function takeWithRarities(state: State, id: string, count: number)
	local left = count
	for _, rarity in ItemStats.rarityOrder do
		local key = ItemStats.materialKey(id, rarity)
		local have = state.materials[key] or 0
		local used = math.min(have, left)
		if used > 0 then
			state.materials[key] = have - used
			left -= used
		end
	end
end

function Crafting.new(data: any, materialData: any, consumableData: any, recipeData: any): Crafting
	local materials: { [string]: any } = {}
	for _, material in materialData.materials do
		materials[material.id] = material
	end
	local consumables: { [string]: any } = {}
	for _, consumable in consumableData.consumables do
		consumables[consumable.id] = consumable
	end
	local recipes: { [string]: any } = {}
	for _, recipe in recipeData.recipes do
		recipes[recipe.id] = recipe
	end
	local activities: { [string]: boolean } = {}
	for _, activity in data.activities do
		activities[activity] = true
	end

	local function xpToNext(level: number): number
		return math.floor(data.xpBase * (level + 1) ^ data.xpExponent + 0.5)
	end
	local function recipeXp(recipeLevel: number): number
		return data.recipeXpBase + data.recipeXpPerLevel * recipeLevel
	end
	-- Une recette bien en dessous du niveau de l'artisan rapporte de moins en moins, puis plus rien.
	local function trivialFactor(skillLevel: number, recipeLevel: number): number
		local excess = skillLevel - recipeLevel - data.trivialFree
		if excess <= 0 then
			return 1
		end
		return math.max(0, 1 - data.trivialDropPerLevel * excess)
	end
	local function hourlyCap(level: number): number
		return data.hourlyCapBase + data.hourlyCapPerLevel * level
	end
	local function skill(state: State, activity: string): Skill
		local entry = state.skills[activity]
		if entry == nil then
			entry = { level = 1, xp = 0, windowStart = 0, windowXp = 0 }
			state.skills[activity] = entry
		end
		return entry
	end
	local function materialValue(materialId: string): number
		local base, rarity = ItemStats.parseMaterialKey(materialId)
		local material = materials[base]
		return if material
			then (material.value or data.materialBaseValue * material.level)
				* (ItemStats.rarityMultiplier[rarity] or 1)
				* (if rarity == "commun" then 1 else 3)
			else 0
	end

	-- Écus touchés pour UN exemplaire vendu au marchand : le prix affiché au joueur est ce prix. Les matériaux
	-- de monstres ont leur propre ratio ; un matériau connu ne vaut jamais moins d'un écu.
	local function sellPrice(materialId: string): number
		local material = materials[(ItemStats.parseMaterialKey(materialId))]
		if material == nil then
			return 0
		end
		local ratio = if data.monsterSources[material.source]
			then data.monsterSellRatio
			else data.npcSellRatio
		return math.max(1, math.floor(materialValue(materialId) * ratio))
	end

	-- Vrai si le joueur possède au moins un exemplaire de chaque ingrédient.
	local function hasInputs(state: State, recipeId: string): boolean
		local recipe = recipes[recipeId]
		if recipe == nil then
			return false
		end
		for _, input in recipe.inputs do
			if ownedWithRarities(state, input.material) < 1 then
				return false
			end
		end
		return true
	end

	local function craft(state: State, recipeId: string, now: number): Result
		local recipe = recipes[recipeId]
		if recipe == nil then
			return { ok = false, reason = "unknown_recipe" }
		end
		local entry = skill(state, recipe.station)
		if entry.level < recipe.level then
			return { ok = false, reason = "level_too_low" }
		end
		for _, input in recipe.inputs do
			if ownedWithRarities(state, input.material) < input.count then
				return { ok = false, reason = "missing_materials" }
			end
		end
		local output = recipe.output
		-- Pile au plafond : on refuse avant de consommer quoi que ce soit.
		local held = if output.kind == "material" then state.materials else state.consumables
		if (held[output.id] or 0) + output.count > DataSchema.LIMITS.counter then
			return { ok = false, reason = "stack_full" }
		end
		for _, input in recipe.inputs do
			takeWithRarities(state, input.material, input.count)
		end
		if output.kind == "material" then
			state.materials[output.id] = capped((state.materials[output.id] or 0) + output.count)
		else
			state.consumables[output.id] =
				capped((state.consumables[output.id] or 0) + output.count)
		end

		-- Fenêtre glissante d'une heure : l'XP gagnée dans la fenêtre est plafonnée.
		if now - entry.windowStart >= data.windowSeconds then
			entry.windowStart = now
			entry.windowXp = 0
		end
		local gain = math.floor(recipeXp(recipe.level) * trivialFactor(entry.level, recipe.level))
		gain = math.max(0, math.min(gain, hourlyCap(entry.level) - entry.windowXp))
		entry.windowXp += gain
		entry.xp += gain
		local levels = 0
		while entry.level < data.maxLevel and entry.xp >= xpToNext(entry.level) do
			entry.xp -= xpToNext(entry.level)
			entry.level += 1
			levels += 1
		end
		if entry.level >= data.maxLevel then
			entry.xp = 0
		end
		return { ok = true, xpGained = gain, levelsGained = levels }
	end

	-- Retire un consommable de l'inventaire ; renvoie sa définition pour que le serveur applique l'effet.
	local function consume(state: State, consumableId: string): (boolean, string?, any?)
		local def = consumables[consumableId]
		if def == nil then
			return false, "unknown_consumable", nil
		end
		if (state.consumables[consumableId] or 0) < 1 then
			return false, "none_owned", nil
		end
		state.consumables[consumableId] -= 1
		return true, nil, def
	end

	local function buy(state: State, consumableId: string, count: number): (boolean, string?)
		local def = consumables[consumableId]
		if def == nil or count < 1 then
			return false, "unknown_item"
		end
		local total = def.price * count
		if state.ecus < total then
			return false, "not_enough_ecus"
		end
		if (state.consumables[consumableId] or 0) + count > DataSchema.LIMITS.counter then
			return false, "stack_full"
		end
		state.ecus -= total
		state.consumables[consumableId] = capped((state.consumables[consumableId] or 0) + count)
		return true, nil
	end

	local function sellMaterial(
		state: State,
		materialId: string,
		count: number
	): (boolean, string?, number)
		if materials[(ItemStats.parseMaterialKey(materialId))] == nil or count < 1 then
			return false, "unknown_item", 0
		end
		if (state.materials[materialId] or 0) < count then
			return false, "missing_materials", 0
		end
		local gain = sellPrice(materialId) * count
		if gain > 0 and state.ecus + gain > DataSchema.LIMITS.counter then
			return false, "wallet_full", 0
		end
		state.materials[materialId] -= count
		state.ecus = capped(state.ecus + gain)
		return true, nil, gain
	end

	local function validate(): { string }
		local errors: { string } = {}
		for id, recipe in recipes do
			if not activities[recipe.station] then
				table.insert(errors, "recipe " .. id .. " has unknown station")
			end
			for _, input in recipe.inputs do
				if materials[input.material] == nil then
					table.insert(errors, "recipe " .. id .. " has unknown input " .. input.material)
				end
			end
			local output = recipe.output
			local known = if output.kind == "material"
				then materials[output.id]
				else consumables[output.id]
			if known == nil then
				table.insert(
					errors,
					"recipe " .. id .. " has unknown output " .. tostring(output.id)
				)
			end
		end
		return errors
	end

	return {
		xpToNext = xpToNext,
		recipeXp = recipeXp,
		trivialFactor = trivialFactor,
		hourlyCap = hourlyCap,
		skill = skill,
		craft = craft,
		hasInputs = hasInputs,
		consume = consume,
		buy = buy,
		sellMaterial = sellMaterial,
		materialValue = materialValue,
		sellPrice = sellPrice,
		validate = validate,
	}
end

return Crafting
