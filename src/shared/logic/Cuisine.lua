--!strict
-- Cuisiner au doigt : quatre choix (base, garniture, cuisson, touche), seize plats, jamais de recette ratée.
-- Logique pure : données (CuisineData), horloge et jet de qualité fournis par l'appelant. Le serveur seul juge ;
-- le client n'utilise ce module que pour montrer la fourchette du résultat et le coût.

local ItemStats = require("./ItemStats")
local CuisineData = require("../data/CuisineData")

export type Selection = { base: string?, garniture: string?, cuisson: string?, touche: string? }
export type Stat = { stat: string, amount: number }
export type Result = {
	dish: string,
	stats: { Stat },
	statusId: string?,
	duration: number,
	quality: number,
	level: number,
	seconds: number,
}
export type Range = {
	amountMin: number,
	amountMax: number,
	durationMin: number,
	durationMax: number,
	-- Nombre de plats encore possibles (1 : le plat est connu).
	dishes: number,
}
export type Skill = { level: number, xp: number, windowStart: number, windowXp: number }
export type Inventory = { [string]: number }
export type Need = { id: string, count: number }

local Cuisine = {}

local dishById: { [string]: CuisineData.Dish } = {}
local dishByCell: { [string]: CuisineData.Dish } = {}
for _, dish in CuisineData.dishes do
	dishById[dish.id] = dish
	dishByCell[dish.base .. "|" .. dish.garniture] = dish
end

local function finite(value: any): boolean
	return type(value) == "number" and value == value and math.abs(value) < math.huge
end

function Cuisine.dish(id: string): CuisineData.Dish?
	return dishById[id]
end

function Cuisine.dishOf(base: string, garniture: string): CuisineData.Dish?
	return dishByCell[base .. "|" .. garniture]
end

-- Vrai si les quatre choix existent.
function Cuisine.isComplete(selection: Selection): boolean
	for _, step in CuisineData.steps do
		local id = (selection :: any)[step]
		if type(id) ~= "string" or CuisineData.choice(step, id) == nil then
			return false
		end
	end
	return true
end

-- Ingrédients de la sélection, regroupés par identifiant (étapes inconnues ou absentes ignorées).
function Cuisine.inputs(selection: Selection): { Need }
	local merged: { [string]: number } = {}
	local order: { string } = {}
	for _, step in CuisineData.steps do
		local id = (selection :: any)[step]
		local choice = if type(id) == "string" then CuisineData.choice(step, id) else nil
		if choice ~= nil then
			for _, input in choice.inputs do
				if merged[input.id] == nil then
					table.insert(order, input.id)
					merged[input.id] = 0
				end
				merged[input.id] += input.count
			end
		end
	end
	local list: { Need } = {}
	for _, id in order do
		table.insert(list, { id = id, count = merged[id] })
	end
	return list
end

-- Nombre total d'ingrédients de la sélection.
function Cuisine.cost(selection: Selection): number
	local total = 0
	for _, need in Cuisine.inputs(selection) do
		total += need.count
	end
	return total
end

-- Un matériau « commun » se retrouve aussi sous ses variantes rares : tout compte (comme Crafting).
local function owned(inventory: Inventory, id: string): number
	local total = 0
	for _, rarity in ItemStats.rarityOrder do
		total += inventory[ItemStats.materialKey(id, rarity)] or 0
	end
	return total
end

function Cuisine.missing(needs: { Need }, inventory: Inventory): { Need }
	local list: { Need } = {}
	for _, need in needs do
		local short = need.count - owned(inventory, need.id)
		if short > 0 then
			table.insert(list, { id = need.id, count = short })
		end
	end
	return list
end

-- Retire les ingrédients (communs d'abord). À n'appeler qu'après `missing` vide.
function Cuisine.take(needs: { Need }, inventory: Inventory)
	for _, need in needs do
		local left = need.count
		for _, rarity in ItemStats.rarityOrder do
			local key = ItemStats.materialKey(need.id, rarity)
			local used = math.min(inventory[key] or 0, left)
			if used > 0 then
				inventory[key] = (inventory[key] or 0) - used
				left -= used
			end
		end
	end
end

-- Qualité 1 à 5 : une tranche de `qualityStep` niveaux au-dessus du plat ajoute un cran.
function Cuisine.quality(dishLevel: number, skillLevel: number): number
	local excess = math.max(0, skillLevel - dishLevel)
	return math.min(CuisineData.qualityMax, 1 + math.floor(excess / CuisineData.qualityStep))
end

-- Facteurs d'une sélection (peut être partielle : seules les étapes connues comptent).
local function factors(selection: Selection): (number, number)
	local amount, duration = 1, 1
	for _, step in CuisineData.steps do
		local id = (selection :: any)[step]
		local choice = if type(id) == "string" then CuisineData.choice(step, id) else nil
		if choice ~= nil then
			amount *= choice.amount
			duration *= choice.duration
		end
	end
	return amount, duration
end

local function clampAmount(value: number): number
	return math.min(CuisineData.statMax, value)
end

local function clampDuration(value: number): number
	return math.clamp(value, CuisineData.durationMin, CuisineData.durationMax)
end

-- Ce que le joueur reçoit vraiment : un total par effet (la touche peut doubler l'effet du plat), plafonné à
-- `statMax`, dans l'ordre de CuisineData.effects. Sert au serveur (attributs) et à la page (annonce).
function Cuisine.effects(stats: { Stat }): { Stat }
	local sums: { [string]: number } = {}
	for _, entry in stats do
		sums[entry.stat] = (sums[entry.stat] or 0) + entry.amount
	end
	local list: { Stat } = {}
	for _, stat in CuisineData.effects do
		local amount = sums[stat]
		if amount ~= nil then
			table.insert(list, { stat = stat, amount = clampAmount(amount) })
		end
	end
	return list
end

-- Résultat d'une sélection complète à la qualité donnée. nil si elle est incomplète.
function Cuisine.result(selection: Selection, quality: number?): Result?
	if not Cuisine.isComplete(selection) then
		return nil
	end
	local dish = Cuisine.dishOf(selection.base :: string, selection.garniture :: string)
	if dish == nil then
		return nil
	end
	local grade = math.clamp(quality or 1, 1, CuisineData.qualityMax)
	local amountFactor, durationFactor = factors(selection)
	local scale = 1 + CuisineData.qualityEffectStep * (grade - 1)
	local main = clampAmount(CuisineData.baseAmount * amountFactor * scale)
	local stats: { Stat } = { { stat = CuisineData.baseStat[dish.base], amount = main } }
	local touche = CuisineData.choice("touche", selection.touche :: string)
	if touche ~= nil and touche.stat2 ~= nil then
		table.insert(stats, { stat = touche.stat2, amount = main * CuisineData.stat2Share })
	end
	local garniture = CuisineData.choice("garniture", selection.garniture :: string)
	local cuisson = CuisineData.choice("cuisson", selection.cuisson :: string)
	return {
		dish = dish.id,
		stats = stats,
		statusId = if garniture ~= nil then garniture.status else nil,
		duration = clampDuration(CuisineData.baseDuration * durationFactor),
		quality = grade,
		level = dish.level,
		seconds = if cuisson ~= nil and cuisson.seconds ~= nil then cuisson.seconds else 10,
	}
end

-- Fourchette du résultat quand seuls certains choix sont faits : elle se resserre à chaque étape. Les plats
-- possibles ne sont pas nommés (on les découvre), seulement leur nombre.
function Cuisine.range(selection: Selection): Range
	local steps = CuisineData.steps
	local low, high = math.huge, 0
	local durationLow, durationHigh = math.huge, 0
	local dishes: { [string]: boolean } = {}
	local function walk(index: number, current: Selection)
		if index > #steps then
			local result = Cuisine.result(current, 1)
			if result ~= nil then
				local main = result.stats[1].amount
				low, high = math.min(low, main), math.max(high, main)
				durationLow = math.min(durationLow, result.duration)
				durationHigh = math.max(durationHigh, result.duration)
				dishes[result.dish] = true
			end
			return
		end
		local step = steps[index]
		local fixed = (selection :: any)[step]
		for _, choice in CuisineData.choices[step] do
			if fixed == nil or fixed == choice.id then
				local copy: any = table.clone(current)
				copy[step] = choice.id
				walk(index + 1, copy)
			end
		end
	end
	walk(1, {})
	local count = 0
	for _ in dishes do
		count += 1
	end
	if count == 0 then
		return { amountMin = 0, amountMax = 0, durationMin = 0, durationMax = 0, dishes = 0 }
	end
	return {
		amountMin = low,
		amountMax = high,
		durationMin = durationLow,
		durationMax = durationHigh,
		dishes = count,
	}
end

-- ---------------------------------------------------------------------------------------------------------------
-- Expérience : mêmes freins que Crafting (recette triviale, plafond par heure), `params` = CraftingData.

export type XpGain = { skillXp: number, levels: number, factor: number }

-- Ajoute l'expérience d'un plat au métier `skill` (modifié sur place) ; `factor` vaut 1 pour un gain complet et
-- tombe à 0 quand un frein s'applique : l'expérience du personnage suit le même facteur.
function Cuisine.gainXp(skill: Skill, dishLevel: number, now: number, params: any): XpGain
	if not finite(now) then
		return { skillXp = 0, levels = 0, factor = 0 }
	end
	if now - skill.windowStart >= params.windowSeconds then
		skill.windowStart = now
		skill.windowXp = 0
	end
	local nominal = params.recipeXpBase + params.recipeXpPerLevel * dishLevel
	local excess = skill.level - dishLevel - params.trivialFree
	local trivial = if excess <= 0 then 1 else math.max(0, 1 - params.trivialDropPerLevel * excess)
	local cap = params.hourlyCapBase + params.hourlyCapPerLevel * skill.level
	local gain = math.floor(nominal * trivial)
	gain = math.max(0, math.min(gain, cap - skill.windowXp))
	skill.windowXp += gain
	skill.xp += gain
	local levels = 0
	while skill.level < params.maxLevel do
		local need = math.floor(params.xpBase * (skill.level + 1) ^ params.xpExponent + 0.5)
		if skill.xp < need then
			break
		end
		skill.xp -= need
		skill.level += 1
		levels += 1
	end
	if skill.level >= params.maxLevel then
		skill.xp = 0
	end
	return { skillXp = gain, levels = levels, factor = if nominal > 0 then gain / nominal else 0 }
end

-- Expérience du personnage pour un plat : `xp_par_geste` minutes de combat, réduite par le facteur de frein.
function Cuisine.characterXp(xpPerMinute: number, factor: number): number
	return math.floor(CuisineData.xpLine.xp_par_geste * xpPerMinute * math.clamp(factor, 0, 1))
end

-- Expérience par heure du personnage qui cuisine sans arrêt, d'après la ligne d'équilibrage (plan 11.2).
function Cuisine.xpPerHour(xpPerMinute: number): number
	local line = CuisineData.xpLine
	local gestures = math.min(
		line.cadence_par_heure * line.part_active,
		line.ressource_par_heure / line.ressource_par_geste
	)
	return gestures * line.xp_par_geste * xpPerMinute
end

return Cuisine
