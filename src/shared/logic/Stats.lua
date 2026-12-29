--!strict
-- Stats : valeur d'une stat, plafond de 60 %, répartition des points, réattribution payante,
-- avancements (bonus tous les 100 niveaux) et effets selon l'affinité de classe.
-- Logique pure : la configuration (shared/data/ProgressionData.lua) est injectée.

export type Config = {
	names: { string },
	maxShare: number,
	pointsPerLevel: number,
	startingPointsPerStat: number,
	baseValue: number,
	baseGrowthPerLevel: number,
	relativeGainPerPoint: number,
}

export type AdvancementConfig = {
	firstLevel: number,
	stepLevels: number,
	startBonus: number,
	stepBonus: number,
	maxBonus: number,
	rotation: { string },
}

export type EconomyConfig = {
	baseHourlyIncome: number,
	incomePivotLevel: number,
	respecAllHours: number,
	respecOneHours: number,
}

-- État minimal manipulé : le profil joueur en est un sur-ensemble.
export type State = {
	level: number,
	unspentPoints: number,
	stats: { [string]: number },
	ecus: number,
	-- Profil converti aux stats automatiques : plus de répartition à la main (logic/StatsAuto).
	arbre: any,
}

export type Stats = {
	baseValue: (level: number) -> number,
	statValue: (level: number, points: number) -> number,
	maxPointsPerStat: (level: number) -> number,
	totalPoints: (level: number) -> number,
	allocate: (state: State, stat: string, amount: number) -> (boolean, string?),
	hourlyIncome: (level: number) -> number,
	respecCost: (level: number, single: boolean) -> number,
	respec: (state: State, stat: string?) -> (boolean, string?, number),
	advancementCount: (level: number) -> number,
	advancementBonus: (n: number) -> number,
	advancementStat: (n: number) -> string,
	advancementMultiplier: (level: number, stat: string) -> number,
	effectiveValue: (level: number, stat: string, points: number) -> number,
	combatEffect: (points: number, affinity: number) -> number,
	activityEffect: (points: number, affinity: number, bonusMax: number) -> number,
}

local Stats = {}

local function round(value: number): number
	return math.floor(value + 0.5)
end

function Stats.new(config: Config, advancements: AdvancementConfig, economy: EconomyConfig): Stats
	local known: { [string]: boolean } = {}
	for _, name in config.names do
		known[name] = true
	end

	local function baseValue(level: number): number
		return config.baseValue * (1 + config.baseGrowthPerLevel * (level - 1))
	end

	local function statValue(level: number, points: number): number
		return baseValue(level) * (1 + config.relativeGainPerPoint) ^ points
	end

	local function totalPoints(level: number): number
		return config.pointsPerLevel * level + config.startingPointsPerStat * #config.names
	end

	local function maxPointsPerStat(level: number): number
		return math.floor(totalPoints(level) * config.maxShare)
	end

	-- Répartit `amount` points non dépensés dans `stat`. Modifie `state` uniquement en cas de succès.
	local function converted(state: State): boolean
		return state.arbre ~= nil and state.arbre.converti == true
	end

	local function allocate(state: State, stat: string, amount: number): (boolean, string?)
		if converted(state) then
			return false, "converted"
		end
		if not known[stat] then
			return false, "unknown_stat"
		end
		if
			type(amount) ~= "number"
			or amount ~= amount
			or amount < 1
			or math.floor(amount) ~= amount
		then
			return false, "invalid_amount"
		end
		if amount > state.unspentPoints then
			return false, "not_enough_points"
		end
		local current = state.stats[stat] or 0
		if current + amount > maxPointsPerStat(state.level) then
			return false, "cap_reached"
		end
		state.stats[stat] = current + amount
		state.unspentPoints -= amount
		return true, nil
	end

	local function hourlyIncome(level: number): number
		return economy.baseHourlyIncome * (1 + level / economy.incomePivotLevel)
	end

	local function respecCost(level: number, single: boolean): number
		local hours = if single then economy.respecOneHours else economy.respecAllHours
		return round(hours * hourlyIncome(level))
	end

	-- Réattribue une stat (si `stat` est donné) ou toutes ; les points de départ restent acquis. Renvoie (succès, raison, coût payé).
	local function respec(state: State, stat: string?): (boolean, string?, number)
		if converted(state) then
			return false, "converted", 0
		end
		if stat ~= nil and not known[stat] then
			return false, "unknown_stat", 0
		end
		local cost = respecCost(state.level, stat ~= nil)
		if state.ecus < cost then
			return false, "not_enough_ecus", cost
		end
		local refunded = 0
		if stat ~= nil then
			refunded = math.max(0, (state.stats[stat] or 0) - config.startingPointsPerStat)
			state.stats[stat] = math.min(state.stats[stat] or 0, config.startingPointsPerStat)
		else
			for name in known do
				local current = state.stats[name] or 0
				refunded += math.max(0, current - config.startingPointsPerStat)
				state.stats[name] = math.min(current, config.startingPointsPerStat)
			end
		end
		if refunded == 0 then
			return false, "nothing_to_reset", 0
		end
		state.ecus -= cost
		state.unspentPoints += refunded
		return true, nil, cost
	end

	local function advancementCount(level: number): number
		if level < advancements.firstLevel then
			return 0
		end
		return math.floor((level - advancements.firstLevel) / advancements.stepLevels) + 1
	end

	local function advancementBonus(n: number): number
		return math.min(
			advancements.maxBonus,
			advancements.startBonus + advancements.stepBonus * (n - 1)
		)
	end

	local function advancementStat(n: number): string
		return advancements.rotation[(n - 1) % #advancements.rotation + 1]
	end

	local function advancementMultiplier(level: number, stat: string): number
		local multiplier = 1
		for n = 1, advancementCount(level) do
			if advancementStat(n) == stat then
				multiplier *= 1 + advancementBonus(n)
			end
		end
		return multiplier
	end

	local function effectiveValue(level: number, stat: string, points: number): number
		return statValue(level, points) * advancementMultiplier(level, stat)
	end

	local function ratio(points: number): number
		return (1 + config.relativeGainPerPoint) ^ points
	end

	-- Multiplicateur d'effet en combat (non plafonné) : 1 + (r - 1) x affinité de classe.
	local function combatEffect(points: number, affinity: number): number
		return 1 + (ratio(points) - 1) * affinity
	end

	-- Bonus saturant d'une stat dans une activité hors combat, borné par bonusMax.
	local function activityEffect(points: number, affinity: number, bonusMax: number): number
		local effective = 1 + (ratio(points) - 1) * affinity
		return bonusMax * (1 - 1 / effective)
	end

	return {
		baseValue = baseValue,
		statValue = statValue,
		maxPointsPerStat = maxPointsPerStat,
		totalPoints = totalPoints,
		allocate = allocate,
		hourlyIncome = hourlyIncome,
		respecCost = respecCost,
		respec = respec,
		advancementCount = advancementCount,
		advancementBonus = advancementBonus,
		advancementStat = advancementStat,
		advancementMultiplier = advancementMultiplier,
		effectiveValue = effectiveValue,
		combatEffect = combatEffect,
		activityEffect = activityEffect,
	}
end

return Stats
