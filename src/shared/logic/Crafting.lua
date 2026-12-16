--!strict
-- Artisanat hors forge : fabrication, XP par activité avec garde-fous anti-exploitation (recettes
-- triviales sans gain, plafond d'XP par heure), consommables et boutique PNJ.
-- Logique pure : données et horloge injectées (`now` en secondes).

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
	craft: (state: State, recipeId: string, now: number) -> Result,
	consume: (state: State, consumableId: string) -> (boolean, string?, any?),
	buy: (state: State, consumableId: string, count: number) -> (boolean, string?),
	sellMaterial: (state: State, materialId: string, count: number) -> (boolean, string?, number),
	materialValue: (materialId: string) -> number,
	validate: () -> { string },
}

local Crafting = {}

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
		local material = materials[materialId]
		return if material then data.materialBaseValue * material.level else 0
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
			if (state.materials[input.material] or 0) < input.count then
				return { ok = false, reason = "missing_materials" }
			end
		end
		for _, input in recipe.inputs do
			state.materials[input.material] = (state.materials[input.material] or 0) - input.count
		end
		local output = recipe.output
		if output.kind == "material" then
			state.materials[output.id] = (state.materials[output.id] or 0) + output.count
		else
			state.consumables[output.id] = (state.consumables[output.id] or 0) + output.count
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
		state.ecus -= total
		state.consumables[consumableId] = (state.consumables[consumableId] or 0) + count
		return true, nil
	end

	local function sellMaterial(
		state: State,
		materialId: string,
		count: number
	): (boolean, string?, number)
		if materials[materialId] == nil or count < 1 then
			return false, "unknown_item", 0
		end
		if (state.materials[materialId] or 0) < count then
			return false, "missing_materials", 0
		end
		local gain = math.floor(materialValue(materialId) * data.npcSellRatio) * count
		state.materials[materialId] -= count
		state.ecus += gain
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
		consume = consume,
		buy = buy,
		sellMaterial = sellMaterial,
		materialValue = materialValue,
		validate = validate,
	}
end

return Crafting
