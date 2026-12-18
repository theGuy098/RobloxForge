--!strict
-- Réputation par ville : gains et pertes plafonnés par jour, rangs, remises et offres exclusives.
-- Logique pure : les données sont injectées, l'instant `now` (secondes, os.time) aussi.
-- L'état est un tableau { [cityId] = { points, day, gained, lost } } ; il n'est jamais modifié :
-- chaque fonction renvoie un nouvel état.

local Reputation = {}

export type CityState = { points: number, day: number, gained: number, lost: number }
export type State = { [string]: CityState }

local SECONDS_PER_DAY = 86400

local function isCount(value: any): boolean
	return type(value) == "number"
		and value == value
		and value >= 0
		and value < math.huge
		and math.floor(value) == value
end

local function isCity(data: any, cityId: any): boolean
	if type(cityId) ~= "string" then
		return false
	end
	for _, id in data.cities do
		if id == cityId then
			return true
		end
	end
	return false
end

-- Rang atteint pour un total de points : le plus haut seuil non dépassé.
function Reputation.rank(data: any, points: any): any
	local current = data.ranks[1]
	if not isCount(points) then
		return current
	end
	for _, rank in data.ranks do
		if (points :: number) >= rank.threshold then
			current = rank
		end
	end
	return current
end

-- Remise de boutique (fraction) pour un total de points.
function Reputation.discount(data: any, points: any): number
	return Reputation.rank(data, points).discount
end

-- Identifiants des offres exclusives déjà ouvertes au rang courant. Les rangs inférieurs sont inclus :
-- un allié garde accès aux offres honorées et appréciées.
function Reputation.exclusiveOffers(data: any, points: any): { string }
	local current = Reputation.rank(data, points)
	local out: { string } = {}
	for _, rank in data.ranks do
		if rank.threshold <= current.threshold then
			for _, offer in data.exclusiveOffers[rank.id] or {} do
				table.insert(out, offer)
			end
		end
	end
	return out
end

-- Points d'une ville dans l'état (0 si la ville n'a jamais été touchée).
function Reputation.points(state: State, cityId: string): number
	local entry = state[cityId]
	if entry == nil or not isCount(entry.points) then
		return 0
	end
	return entry.points
end

-- Entrée d'une ville pour le jour `day`. Un compteur journalier d'un autre jour repart à zéro.
local function entryFor(state: State, cityId: string, day: number): CityState
	local stored = state[cityId]
	if
		stored == nil
		or not isCount(stored.points)
		or not isCount(stored.gained)
		or not isCount(stored.lost)
	then
		return { points = 0, day = day, gained = 0, lost = 0 }
	end
	if stored.day ~= day then
		return { points = stored.points, day = day, gained = 0, lost = 0 }
	end
	return { points = stored.points, day = stored.day, gained = stored.gained, lost = stored.lost }
end

-- Copie superficielle de l'état avec une ville remplacée : l'état reçu reste intact.
local function withCity(state: State, cityId: string, entry: CityState): State
	local out: State = table.clone(state)
	out[cityId] = entry
	return out
end

local function validTime(now: any): number?
	if type(now) ~= "number" or now ~= now or now < 0 or now == math.huge then
		return nil
	end
	return math.floor(now / SECONDS_PER_DAY)
end

-- Gain de réputation pour une source (quest, delivery, monster…) dans une ville.
-- Renvoie (nouvel état, points réellement gagnés, raison si rien n'a été accordé).
function Reputation.gain(
	data: any,
	state: State,
	cityId: string,
	source: string,
	now: number
): (State, number, string?)
	if not isCity(data, cityId) then
		return state, 0, "city_unknown"
	end
	local amount = data.gains[source]
	if amount == nil then
		return state, 0, "source_unknown"
	end
	local day = validTime(now)
	if day == nil then
		return state, 0, "time_invalid"
	end
	local entry = entryFor(state, cityId, day)
	local room = data.dailyGainCap - entry.gained
	if room <= 0 then
		return state, 0, "daily_cap"
	end
	local before = entry.points
	local wanted = math.min(amount, room)
	entry.points = math.min(before + wanted, data.maxPoints)
	local applied = entry.points - before
	entry.gained += applied
	return withCity(state, cityId, entry), applied, nil
end

-- Perte de réputation (rare, plafonnée par jour). Les points ne descendent jamais sous zéro.
function Reputation.loss(
	data: any,
	state: State,
	cityId: string,
	source: string,
	now: number
): (State, number, string?)
	if not isCity(data, cityId) then
		return state, 0, "city_unknown"
	end
	local amount = data.losses[source]
	if amount == nil then
		return state, 0, "source_unknown"
	end
	local day = validTime(now)
	if day == nil then
		return state, 0, "time_invalid"
	end
	local entry = entryFor(state, cityId, day)
	local room = data.dailyLossCap - entry.lost
	if room <= 0 then
		return state, 0, "daily_cap"
	end
	local before = entry.points
	local wanted = math.min(amount, room)
	entry.points = math.max(before - wanted, 0)
	local applied = before - entry.points
	entry.lost += applied
	return withCity(state, cityId, entry), applied, nil
end

return Reputation
