--!strict
-- Cuisine et alchimie : fabrication de plats, boissons et potions, qualité selon le niveau de métier,
-- péremption des plats et effets actifs (un seul plat actif par catégorie).
-- Logique pure : les données (shared/data/CookingData.lua) sont lues ici, le jet de qualité est
-- fourni par l'appelant (`roll` dans [0, 1)) et le temps (`now`, en secondes) aussi. L'inventaire
-- ({ identifiant -> quantité }) n'est débité que si la fabrication réussit.

local CookingData = (require :: any)(
	if game ~= nil
		then game:GetService("ReplicatedStorage")
			:WaitForChild("Shared")
			:WaitForChild("data")
			:WaitForChild("CookingData")
		else "../data/CookingData"
)

export type Effect = { kind: string, stat: string?, amount: number?, statusId: string? }
export type Inventory = { [string]: number }

-- Plat fabriqué ou consommé. `startedAt` et `expiresAt` sont absents si `now` n'a pas été fourni.
export type Dish = {
	id: string,
	category: string,
	quality: number,
	durationSeconds: number,
	effects: { Effect },
	expiresAt: number?,
	startedAt: number?,
}

export type CraftResult = {
	ok: boolean,
	reason: string?,
	missing: { { id: string, count: number } }?,
	dish: Dish?,
}

local Cooking = {}

local recipesById: { [string]: any } = {}
for _, recipe in CookingData.recipes do
	recipesById[recipe.id] = recipe
end

-- Vrai pour un nombre fini (refuse NaN et l'infini).
local function isFinite(value: any): boolean
	return type(value) == "number" and value == value and math.abs(value) < math.huge
end

function Cooking.findRecipe(id: string): any?
	return recipesById[id]
end

-- Ingrédients manquants : liste { id, count } des quantités qui manquent (vide si tout est là).
function Cooking.missing(recipe: any, inventory: Inventory): { { id: string, count: number } }
	local list = {}
	for _, input in recipe.inputs do
		local short = input.count - (inventory[input.id] or 0)
		if short > 0 then
			table.insert(list, { id = input.id, count = short })
		end
	end
	return list
end

-- Qualité 1 à 5 : une tranche de `qualityStep` niveaux au-dessus de la recette ajoute un cran ;
-- `roll` < 0,15 ajoute encore un cran (sans dépasser le maximum).
function Cooking.quality(recipe: any, skillLevel: number, roll: number): number
	local excess = math.max(0, skillLevel - recipe.level)
	local base = math.min(CookingData.qualityMax, 1 + math.floor(excess / CookingData.qualityStep))
	if roll < CookingData.qualityBumpChance and base < CookingData.qualityMax then
		return base + 1
	end
	return base
end

-- Effets à la qualité donnée : seuls les bonus de stat grandissent (+10 % par cran au-dessus de 1).
local function scaledEffects(effects: { Effect }, quality: number): { Effect }
	local multiplier = 1 + CookingData.qualityEffectStep * (quality - 1)
	local list = {}
	for _, effect in effects do
		local copy: Effect = { kind = effect.kind, stat = effect.stat, statusId = effect.statusId }
		if effect.kind == "stat" then
			copy.amount = effect.amount * multiplier
		end
		table.insert(list, copy)
	end
	return list
end

-- Fabrique une recette. Refus sans rien modifier si le niveau est trop bas ou si des ingrédients
-- manquent. Sinon les ingrédients sont débités et le plat créé (péremption si `now` est fourni).
function Cooking.craft(
	recipe: any,
	inventory: Inventory,
	skillLevel: number,
	roll: number,
	now: number?
): CraftResult
	if type(recipe) ~= "table" or recipesById[recipe.id] == nil then
		return { ok = false, reason = "unknown_recipe" }
	end
	if not isFinite(skillLevel) or not isFinite(roll) or roll < 0 or roll >= 1 then
		return { ok = false, reason = "invalid_input" }
	end
	if skillLevel < recipe.level then
		return { ok = false, reason = "skill_too_low" }
	end
	local missing = Cooking.missing(recipe, inventory)
	if #missing > 0 then
		return { ok = false, reason = "missing_ingredients", missing = missing }
	end

	for _, input in recipe.inputs do
		inventory[input.id] = (inventory[input.id] or 0) - input.count
	end
	local quality = Cooking.quality(recipe, skillLevel, roll)
	local dish: Dish = {
		id = recipe.id,
		category = recipe.category,
		quality = quality,
		durationSeconds = recipe.durationSeconds,
		effects = scaledEffects(recipe.effects, quality),
	}
	if isFinite(now) then
		dish.expiresAt = (now :: number) + CookingData.shelfLife[recipe.category]
	end
	return { ok = true, dish = dish }
end

-- Un plat peut être mangé tant qu'il n'a pas dépassé sa péremption (un plat sans date est sans limite).
function Cooking.canEat(dish: Dish, now: number): boolean
	if not isFinite(now) then
		return false
	end
	return dish.expiresAt == nil or now < dish.expiresAt
end

-- Un plat est actif de `startedAt` (inclus) à `startedAt + durationSeconds` (exclu).
local function isActive(dish: Dish, now: number): boolean
	if not isFinite(now) or dish.startedAt == nil or not isFinite(dish.startedAt) then
		return false
	end
	local started = dish.startedAt :: number
	return now >= started and now < started + dish.durationSeconds
end

-- Mange un plat : retire de la liste tout plat de la même catégorie (même expiré), puis ajoute le
-- nouveau avec son début à `now`. Renvoie une nouvelle liste ; l'original n'est pas modifié.
function Cooking.consume(list: { Dish }, dish: Dish, now: number): ({ Dish }, string?)
	if not isFinite(now) then
		return list, "invalid_time"
	end
	if not Cooking.canEat(dish, now) then
		return list, "spoiled"
	end
	local kept = {}
	for _, active in list do
		if active.category ~= dish.category then
			table.insert(kept, active)
		end
	end
	local eaten: Dish = {
		id = dish.id,
		category = dish.category,
		quality = dish.quality,
		durationSeconds = dish.durationSeconds,
		effects = dish.effects,
		expiresAt = dish.expiresAt,
		startedAt = now,
	}
	table.insert(kept, eaten)
	return kept, nil
end

-- Effets actifs à `now` : pour chaque catégorie, seul le plat le plus récent encore actif compte.
-- Renvoie la liste des plats actifs, dans l'ordre des catégories de CookingData.categories.
function Cooking.activeBuffs(list: { Dish }, now: number): { Dish }
	local latest: { [string]: Dish } = {}
	for _, dish in list do
		if isActive(dish, now) then
			local current = latest[dish.category]
			if current == nil or (dish.startedAt :: number) >= (current.startedAt :: number) then
				latest[dish.category] = dish
			end
		end
	end
	local result = {}
	for _, category in CookingData.categories do
		if latest[category] then
			table.insert(result, latest[category])
		end
	end
	return result
end

return Cooking
