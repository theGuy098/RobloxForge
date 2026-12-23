--!strict
-- Durabilité des équipements (logique pure) : usure au combat, efficacité, seuils d'alerte et
-- réparation partielle. Un objet usé n'est JAMAIS détruit ni perdu : à 0 % il garde 60 % de ses stats.
-- La config est injectée ; DEFAULT_CONFIG fournit des valeurs de départ. Pas d'horloge ni de hasard.

local ItemStats = (require :: any)(
	if game ~= nil
		then game:GetService("ReplicatedStorage")
			:WaitForChild("Shared")
			:WaitForChild("logic")
			:WaitForChild("ItemStats")
		else "./ItemStats"
)

export type Config = {
	-- Points de durabilité perdus par coup porté (dealt) ou subi (taken).
	wearPerHit: { dealt: number, taken: number },
	-- Efficacité des stats à 0 % de durabilité (0,6 = -40 %), progressive jusqu'à 100 %.
	floorEfficiency: number,
	-- Seuils d'alerte, en pourcentage de durabilité restante.
	alertPct: number,
	criticalPct: number,
	-- Coût de réparation : écus par point réparé, pour un objet commun de niveau 1 chez un forgeron nu.
	repairCostPerPoint: number,
	-- Chaque niveau d'objet au-dessus de 1 renchérit la réparation de cette fraction.
	levelGrowth: number,
	rarityMultiplier: { [string]: number },
	-- Chaque niveau de forgeron réduit le coût de cette fraction, dans la limite de forgeDiscountMax.
	forgeDiscountPerLevel: number,
	forgeDiscountMax: number,
	minRepairCost: number,
}

export type State = {
	max: number,
	current: number,
}

export type Item = {
	itemLevel: number,
	rarity: string,
	maxDurability: number,
}

local Durability = {}

-- Objets du profil : durabilité en points sur 100, absente = 100.
Durability.ITEM_MAX = 100
-- Un objet brisé (0) garde cette part de ses statistiques : faible, mais jamais détruit.
Durability.BROKEN_EFFICIENCY = 0.3

-- Durabilité d'un objet du profil, entière, de 0 à 100. Un objet illisible compte comme neuf.
function Durability.itemPct(item: any): number
	local value = if type(item) == "table" then item.durability else nil
	if type(value) ~= "number" or value ~= value then
		return Durability.ITEM_MAX
	end
	return math.clamp(math.floor(value), 0, Durability.ITEM_MAX)
end

function Durability.isBroken(item: any): boolean
	return Durability.itemPct(item) == 0
end

-- Part des statistiques que l'objet donne : 1 neuf, `floorEfficiency` presque brisé, 0,3 brisé.
function Durability.itemEfficiency(item: any): number
	local pct = Durability.itemPct(item)
	if pct == 0 then
		return Durability.BROKEN_EFFICIENCY
	end
	local floor = Durability.DEFAULT_CONFIG.floorEfficiency
	return floor + (1 - floor) * pct / Durability.ITEM_MAX
end

-- Use un objet de `points` (entier). Renvoie les points réellement perdus.
function Durability.wearItem(item: any, points: number): number
	local before = Durability.itemPct(item)
	local after = math.max(0, before - math.max(0, math.floor(points)))
	if after ~= before then
		item.durability = after
	end
	return before - after
end

Durability.DEFAULT_CONFIG = {
	wearPerHit = { dealt = 0.5, taken = 1 },
	floorEfficiency = 0.6,
	alertPct = 25,
	criticalPct = 10,
	repairCostPerPoint = 4,
	levelGrowth = 0.05,
	rarityMultiplier = ItemStats.rarityMultiplier,
	forgeDiscountPerLevel = 0.01,
	forgeDiscountMax = 0.3,
	minRepairCost = 1,
} :: Config

local function isFinite(value: any): boolean
	return type(value) == "number" and value == value and math.abs(value) < math.huge
end

local function nonNegative(value: any): number
	if not isFinite(value) or value < 0 then
		return 0
	end
	return value
end

-- Nouvel état d'équipement. `current` vaut la durabilité max si absent (objet neuf).
-- Renvoie (nil, "invalid_max") si la durabilité max n'est pas un nombre fini strictement positif.
function Durability.new(maxDur: number, current: number?): (State?, string?)
	if not isFinite(maxDur) or maxDur <= 0 then
		return nil, "invalid_max"
	end
	local value = if isFinite(current) then current :: number else maxDur
	return {
		max = maxDur,
		current = math.clamp(value, 0, maxDur),
	}, nil
end

-- Part de durabilité restante, de 0 à 1.
function Durability.ratio(state: State): number
	return state.current / state.max
end

-- Usure d'un coup : "dealt" (porté) ou "taken" (subi). Modifie `state` et renvoie (points perdus,
-- raison). Une durabilité déjà à 0 reste à 0 : l'objet n'est jamais supprimé.
function Durability.wear(state: State, role: string, config: Config?): (number, string?)
	local cfg: Config = config or Durability.DEFAULT_CONFIG
	if role ~= "dealt" and role ~= "taken" then
		return 0, "invalid_role"
	end
	local amount = nonNegative(cfg.wearPerHit[role])
	local before = state.current
	state.current = math.max(0, before - amount)
	return before - state.current, nil
end

-- Efficacité des stats : `floorEfficiency` à 0 %, 1 à 100 %, linéaire entre les deux.
function Durability.efficiency(state: State, config: Config?): number
	local cfg: Config = config or Durability.DEFAULT_CONFIG
	local floor = math.clamp(cfg.floorEfficiency, 0, 1)
	return floor + (1 - floor) * Durability.ratio(state)
end

-- État d'alerte affiché au joueur : "normal", "alerte" (25 % et moins), "critique" (10 % et moins)
-- ou "epuise" (0 %, l'objet est toujours équipable mais affaibli).
function Durability.alert(state: State, config: Config?): string
	local cfg: Config = config or Durability.DEFAULT_CONFIG
	if state.current <= 0 then
		return "epuise"
	end
	local pct = Durability.ratio(state) * 100
	if pct <= cfg.criticalPct then
		return "critique"
	end
	if pct <= cfg.alertPct then
		return "alerte"
	end
	return "normal"
end

-- Répare `pct` % de la durabilité maximum (réparation partielle possible). Renvoie les points rendus.
function Durability.repair(state: State, pct: number): number
	if not isFinite(pct) or pct <= 0 then
		return 0
	end
	local wanted = math.min(pct, 100) / 100 * state.max
	local restored = math.min(wanted, state.max - state.current)
	state.current += restored
	return restored
end

-- Coût en écus pour réparer `missingPct` % de la durabilité maximum d'un objet, chez un forgeron de
-- niveau `forgeLevel`. Plus l'objet est rare et haut niveau, plus c'est cher ; le forgeron réduit le
-- coût. Renvoie (coût, raison) ; un coût de 0 signifie qu'il n'y a rien à réparer.
function Durability.repairCost(
	item: Item,
	missingPct: number,
	forgeLevel: number,
	config: Config?
): (number, string?)
	local cfg: Config = config or Durability.DEFAULT_CONFIG
	if type(item) ~= "table" or not isFinite(item.maxDurability) or item.maxDurability <= 0 then
		return 0, "invalid_input"
	end
	if not isFinite(missingPct) then
		return 0, "invalid_input"
	end
	local points = item.maxDurability * math.clamp(missingPct, 0, 100) / 100
	if points <= 0 then
		return 0, nil
	end
	local level = math.max(1, nonNegative(item.itemLevel))
	local levelFactor = 1 + cfg.levelGrowth * (level - 1)
	local rarity = cfg.rarityMultiplier[item.rarity] or 1
	local discount =
		math.min(cfg.forgeDiscountMax, nonNegative(forgeLevel) * cfg.forgeDiscountPerLevel)
	local raw = points * cfg.repairCostPerPoint * levelFactor * rarity * (1 - discount)
	-- Arrondi au supérieur : une réparation ne peut pas coûter moins que le plancher ni moins qu'un écu.
	return math.max(cfg.minRepairCost, math.ceil(raw)), nil
end

return Durability
