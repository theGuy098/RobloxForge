--!strict
-- Reliques et paliers « new game plus » : équiper, retirer, bornes du cycle, sérialisation.
-- Logique pure : le catalogue (shared/data/RelicData.lua) est injecté ; aucune horloge, aucun service Roblox.
-- Les transitions renvoient un NOUVEL état (l'état reçu n'est jamais modifié) ou nil suivi d'un code
-- d'erreur stable (chaîne), que l'interface peut traduire sans dépendre du texte français.

export type Effect = { kind: string, amount: number }

export type Relic = {
	id: string,
	nameKey: string,
	slot: string,
	requiredCycle: number,
	effect: Effect,
}

export type CycleConfig = {
	maxCycle: number,
	monsterStep: number,
	monsterCap: number,
	rewardStep: number,
	rewardCap: number,
}

export type Data = {
	relics: { Relic },
	cycle: CycleConfig,
}

-- cycle : palier « new game plus » atteint (0 = partie standard).
-- equipped : identifiants des reliques équipées, dans l'ordre où le joueur les a posées.
export type State = {
	cycle: number,
	equipped: { string },
}

export type Multipliers = {
	monsters: number,
	rewards: number,
}

export type RelicFlow = {
	emptyState: () -> State,
	validate: (state: State) -> string?,
	equip: (state: State, relicId: string) -> (State?, string?),
	unequip: (state: State, relicId: string) -> (State?, string?),
	setCycle: (state: State, cycle: number) -> (State?, string?),
	multipliers: (cycle: number) -> Multipliers?,
	totalEffect: (state: State, kind: string) -> number?,
	serialize: (state: State) -> (string?, string?),
	deserialize: (text: string) -> (State?, string?),
}

local RelicFlow = {}

-- Quatre décimales suffisent pour l'équilibrage ; l'arrondi évite les résidus binaires (2.0000000000000004).
local DECIMALS = 10000

local function round4(value: number): number
	return math.floor(value * DECIMALS + 0.5) / DECIMALS
end

-- Vrai pour un entier. NaN et l'infini échouent aussi : NaN n'est égal à rien, et l'infini est écarté par les bornes.
local function isWholeNumber(value: number): boolean
	return value == math.floor(value)
end

function RelicFlow.new(data: Data): RelicFlow
	local relicById: { [string]: Relic } = {}
	for _, relic in data.relics do
		relicById[relic.id] = relic
	end
	local cycleConfig = data.cycle

	local function emptyState(): State
		return { cycle = 0, equipped = {} }
	end

	local function isValidCycle(cycle: number): boolean
		return isWholeNumber(cycle) and cycle >= 0 and cycle <= cycleConfig.maxCycle
	end

	-- Code du premier défaut trouvé dans un état, ou nil si l'état est cohérent.
	-- Sert de garde à chaque transition : un état corrompu (sauvegarde altérée) ne se propage jamais.
	local function validate(state: State): string?
		if not isValidCycle(state.cycle) then
			return "invalid_cycle"
		end
		local seen: { [string]: boolean } = {}
		local usedSlots: { [string]: boolean } = {}
		for _, relicId in state.equipped do
			local relic = relicById[relicId]
			if relic == nil then
				return "unknown_relic"
			end
			if seen[relicId] then
				return "already_equipped"
			end
			if usedSlots[relic.slot] then
				return "slot_taken"
			end
			if relic.requiredCycle > state.cycle then
				return "tier_locked"
			end
			seen[relicId] = true
			usedSlots[relic.slot] = true
		end
		return nil
	end

	-- Une relique par emplacement : le nombre d'emplacements (donc de reliques équipées) est borné par les types.
	local function equip(state: State, relicId: string): (State?, string?)
		local problem = validate(state)
		if problem ~= nil then
			return nil, problem
		end
		local relic = relicById[relicId]
		if relic == nil then
			return nil, "unknown_relic"
		end
		if table.find(state.equipped, relicId) ~= nil then
			return nil, "already_equipped"
		end
		-- Le palier se vérifie avant l'emplacement : un joueur trop tôt dans les cycles ne doit pas
		-- découvrir un emplacement occupé alors qu'il ne peut de toute façon pas équiper la relique.
		if relic.requiredCycle > state.cycle then
			return nil, "tier_locked"
		end
		for _, equippedId in state.equipped do
			if (relicById[equippedId] :: Relic).slot == relic.slot then
				return nil, "slot_taken"
			end
		end
		local equipped = table.clone(state.equipped)
		table.insert(equipped, relicId)
		return { cycle = state.cycle, equipped = equipped }, nil
	end

	local function unequip(state: State, relicId: string): (State?, string?)
		local problem = validate(state)
		if problem ~= nil then
			return nil, problem
		end
		local index = table.find(state.equipped, relicId)
		if index == nil then
			return nil, "not_equipped"
		end
		local equipped = table.clone(state.equipped)
		table.remove(equipped, index)
		return { cycle = state.cycle, equipped = equipped }, nil
	end

	-- Les cycles ne reculent pas : un palier atteint reste acquis, donc les reliques équipées restent valides.
	local function setCycle(state: State, cycle: number): (State?, string?)
		local problem = validate(state)
		if problem ~= nil then
			return nil, problem
		end
		if not isValidCycle(cycle) then
			return nil, "invalid_cycle"
		end
		if cycle < state.cycle then
			return nil, "cycle_backwards"
		end
		return { cycle = cycle, equipped = table.clone(state.equipped) }, nil
	end

	-- Multiplicateurs des monstres et des récompenses pour un cycle donné, plafonnés pour rester jouables.
	local function multipliers(cycle: number): Multipliers?
		if not isValidCycle(cycle) then
			return nil
		end
		return {
			monsters = round4(
				math.min(cycleConfig.monsterCap, 1 + cycleConfig.monsterStep * cycle)
			),
			rewards = round4(math.min(cycleConfig.rewardCap, 1 + cycleConfig.rewardStep * cycle)),
		}
	end

	-- Somme des effets d'un type sur les reliques équipées (nil si l'état est invalide).
	local function totalEffect(state: State, kind: string): number?
		if validate(state) ~= nil then
			return nil
		end
		local total = 0
		for _, relicId in state.equipped do
			local effect = (relicById[relicId] :: Relic).effect
			if effect.kind == kind then
				total += effect.amount
			end
		end
		return round4(total)
	end

	-- Format compact « c<cycle>:<id>,<id> » : lisible, stable, et sans caractère ambigu (les ids n'ont ni « : » ni « , »).
	local function serialize(state: State): (string?, string?)
		local problem = validate(state)
		if problem ~= nil then
			return nil, problem
		end
		return "c" .. tostring(state.cycle) .. ":" .. table.concat(state.equipped, ","), nil
	end

	-- Relit une sauvegarde en repassant chaque relique par equip : une sauvegarde altérée est refusée, pas réparée.
	local function deserialize(text: string): (State?, string?)
		local cycleText, listText = string.match(text, "^c(%d+):(.*)$")
		if cycleText == nil or listText == nil then
			return nil, "malformed"
		end
		local cycle = tonumber(cycleText)
		if cycle == nil or not isValidCycle(cycle) then
			return nil, "invalid_cycle"
		end
		local state: State = { cycle = cycle, equipped = {} }
		for relicId in string.gmatch(listText, "[^,]+") do
			local nextState, reason = equip(state, relicId)
			if nextState == nil then
				return nil, reason
			end
			state = nextState
		end
		return state, nil
	end

	return {
		emptyState = emptyState,
		validate = validate,
		equip = equip,
		unequip = unequip,
		setCycle = setCycle,
		multipliers = multipliers,
		totalEffect = totalEffect,
		serialize = serialize,
		deserialize = deserialize,
	}
end

return RelicFlow
