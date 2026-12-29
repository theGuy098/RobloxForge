--!strict
-- Transport de marchandises : poids porté, capacité selon la classe, effet de la surcharge.
-- Logique pure : les données (shared/data/MarketData.lua) sont injectées.
-- Les clés de marchandise s'écrivent "<genre>:<identifiant>" (voir MarketData).

export type Status = {
	load: number,
	capacity: number,
	ratio: number,
	overloaded: boolean,
	speedMultiplier: number,
	canFastTravel: boolean,
}

export type Transport = {
	unitWeight: (itemKey: string) -> number?,
	load: (goods: { [string]: number }) -> number,
	capacity: (classId: string?, statBonus: number?) -> number,
	status: (goods: { [string]: number }, classId: string?, statBonus: number?) -> Status,
	acceptable: (
		goods: { [string]: number },
		itemKey: string,
		classId: string?,
		statBonus: number?
	) -> number,
}

local Transport = {}

-- Bonus de capacité apporté par la Force : part du plafond de points atteint, au plus `maxStatBonus`.
function Transport.statBonus(points: number?, cap: number, maxStatBonus: number): number
	if cap <= 0 then
		return 0
	end
	return maxStatBonus * math.clamp((points or 0) / cap, 0, 1)
end

function Transport.new(source: any): Transport
	local config = source.transport

	local function unitWeight(itemKey: string): number?
		if type(itemKey) ~= "string" then
			return nil
		end
		local kind = string.match(itemKey, "^(%a+):[%w_%-@]+$")
		if kind == nil then
			return nil
		end
		local default = config.kindWeights[kind]
		if default == nil then
			return nil
		end
		return config.itemWeights[itemKey] or default
	end

	-- Une marchandise inconnue ou une quantité invalide est une erreur du serveur, jamais ignorée.
	local function load(goods: { [string]: number }): number
		local total = 0
		for itemKey, quantity in goods do
			local weight = unitWeight(itemKey)
			assert(weight ~= nil, "unknown good: " .. tostring(itemKey))
			assert(
				quantity >= 0 and quantity < math.huge and quantity % 1 == 0,
				"invalid quantity for " .. itemKey
			)
			total += weight * quantity
		end
		return total
	end

	-- `statBonus` : fraction apportée par la Force (0,1 = +10 %), bornée par les données.
	local function capacity(classId: string?, statBonus: number?): number
		local bonus = statBonus or 0
		if bonus ~= bonus then
			bonus = 0
		end
		bonus = math.clamp(bonus, 0, config.maxStatBonus)
		local classBonus = if classId then source.classBonuses[classId] else nil
		local multiplier = if classBonus then classBonus.capacityMultiplier else 1
		return math.floor(config.baseCapacity * multiplier * (1 + bonus))
	end

	-- Surcharge : la vitesse baisse linéairement de 1 (capacité atteinte) au minimum (ratio maximal).
	-- On n'est jamais immobilisé, mais on perd le voyage rapide.
	local function status(goods: { [string]: number }, classId: string?, statBonus: number?): Status
		local carried = load(goods)
		local limit = capacity(classId, statBonus)
		local ratio = carried / limit
		local overloaded = carried > limit
		local speed = 1
		if overloaded then
			local progress = math.min(1, (ratio - 1) / (config.maxLoadRatio - 1))
			speed = 1 - progress * (1 - config.minSpeedMultiplier)
		end
		return {
			load = carried,
			capacity = limit,
			ratio = ratio,
			overloaded = overloaded,
			speedMultiplier = speed,
			canFastTravel = not overloaded,
		}
	end

	-- Nombre d'unités qu'on peut encore prendre, surcharge maximale comprise.
	local function acceptable(
		goods: { [string]: number },
		itemKey: string,
		classId: string?,
		statBonus: number?
	): number
		local weight = unitWeight(itemKey)
		if weight == nil then
			return 0
		end
		local ceiling = math.floor(capacity(classId, statBonus) * config.maxLoadRatio)
		return math.max(0, math.floor((ceiling - load(goods)) / weight))
	end

	return {
		unitWeight = unitWeight,
		load = load,
		capacity = capacity,
		status = status,
		acceptable = acceptable,
	}
end

return Transport
