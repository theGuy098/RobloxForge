--!strict
-- Réputation par ville : gains et pertes plafonnés par jour, rangs, remises et offres exclusives.
-- Logique pure : les données sont injectées, l'instant `now` (secondes, os.time) aussi.
-- L'état est un tableau { [cityId] = CityState } ; il n'est jamais modifié : chaque fonction renvoie un
-- nouvel état. L'avis d'une ville est `points - grudge` : l'un des deux est toujours nul.
--   * `act`   : la seule entrée des actes du joueur (poids propres à la ville, plafonds, rancune, mémoire) ;
--   * `terms` : la seule lecture d'un prix, d'un accueil ou d'un accès ;
--   * `gain` et `loss` : variations directes, gardées pour les dialogues et les récompenses.

local Reputation = {}

export type CityState = {
	points: number,
	day: number,
	gained: number,
	lost: number,
	-- Champs facultatifs (absents des anciens profils).
	grudge: number?, -- rancune, 0 à data.maxGrudge
	acts: { [string]: number }?, -- actes déjà comptés aujourd'hui
	last: string?, -- dernier fait dont la ville parle (un acte, ou « redeemed »)
	lastDay: number?,
	people: { [string]: any }?, -- souvenirs avec les habitants (voir Amitie)
}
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

-- Points d'une ville dans l'état (0 si la ville n'a jamais été touchée). Zéro aussi quand elle t'en veut.
function Reputation.points(state: State, cityId: string): number
	local entry = state[cityId]
	if entry == nil or not isCount(entry.points) then
		return 0
	end
	return entry.points
end

local function startOf(data: any, cityId: string): number
	local town = if data.towns ~= nil then data.towns[cityId] else nil
	return if town ~= nil then town.start else 0
end

local function finiteInt(value: any): number?
	return if type(value) == "number"
			and value == value
			and math.abs(value) < 1e9
		then math.floor(value)
		else nil
end

-- Entrée d'une ville pour le jour `day` : copie neuve, remise au jour, rancune usée par le temps. Les compteurs
-- d'un autre jour repartent à zéro. Une horloge qui recule ne rend jamais les plafonds : le jour gardé reste.
-- Un jour abîmé, loin dans le futur, est ramené à aujourd'hui (sinon la ville resterait figée à jamais).
local function entryFor(data: any, state: State, cityId: string, day: number): CityState
	local stored: any = state[cityId]
	if
		type(stored) ~= "table"
		or not isCount(stored.points)
		or not isCount(stored.gained)
		or not isCount(stored.lost)
	then
		local start = startOf(data, cityId)
		return {
			points = math.max(start, 0),
			day = day,
			gained = 0,
			lost = 0,
			grudge = if start < 0 then -start else nil,
			people = if type(stored) == "table" and type(stored.people) == "table"
				then stored.people
				else nil,
		}
	end
	local entry: CityState = table.clone(stored)
	local maxGrudge = data.maxGrudge or 0
	local grudge = math.clamp(finiteInt(stored.grudge) or 0, 0, maxGrudge)
	local storedDay = finiteInt(stored.day) or day
	if storedDay > day + 1 then
		entry.day, entry.gained, entry.lost, entry.acts = day, data.dailyGainCap, 0, nil
	elseif storedDay < day then
		entry.day, entry.gained, entry.lost, entry.acts = day, 0, 0, nil
		local perDay = data.forgetPerDay or 0
		if Reputation.hasFriend(stored) then
			perDay *= data.friendForget or 1
		end
		grudge = math.max(0, grudge - math.floor(perDay * (day - storedDay)))
	else
		entry.day = storedDay
		entry.acts = if type(stored.acts) == "table" then table.clone(stored.acts) else nil
	end
	entry.grudge = if grudge > 0 then grudge else nil
	return entry
end

-- Vrai si un habitant de la ville est un ami (palier 3 ou plus, inscrit par Amitie).
function Reputation.hasFriend(entry: any): boolean
	if type(entry) ~= "table" or type(entry.people) ~= "table" then
		return false
	end
	for _, memory in entry.people do
		if type(memory) == "table" and type(memory.tier) == "number" and memory.tier >= 3 then
			return true
		end
	end
	return false
end

-- Entrée à jour d'une ville, pour les modules qui y rangent leurs souvenirs (Amitie). Copie neuve.
function Reputation.entry(data: any, state: State, cityId: string, now: number): CityState?
	local day = if type(now) == "number"
			and now == now
			and now >= 0
			and now < math.huge
		then math.floor(now / SECONDS_PER_DAY)
		else nil
	if day == nil or not isCity(data, cityId) then
		return nil
	end
	return entryFor(data, state, cityId, day)
end

-- Avis de la ville à cet instant : positif, elle t'apprécie ; négatif, elle t'en veut. Ne modifie rien.
function Reputation.opinion(data: any, state: State, cityId: string, now: number): number
	local entry = Reputation.entry(data, state, cityId, now)
	return if entry ~= nil then entry.points - (entry.grudge or 0) else 0
end

-- Une somme gagnée efface d'abord la rancune, puis ajoute des points. Renvoie ce qui a vraiment bougé.
local function raise(data: any, entry: CityState, amount: number, amendsOnly: boolean): number
	local grudge = entry.grudge or 0
	local paid = math.min(grudge, amount)
	entry.grudge = if grudge > paid then grudge - paid else nil
	if amendsOnly then
		return paid
	end
	local before = entry.points
	entry.points = math.min(before + amount - paid, data.maxPoints)
	return paid + entry.points - before
end

-- Une somme perdue retire d'abord des points, puis devient de la rancune. Renvoie les deux parts.
local function lower(data: any, entry: CityState, amount: number): (number, number)
	local fromPoints = math.min(entry.points, amount)
	entry.points -= fromPoints
	local grudge = entry.grudge or 0
	local after = math.min(grudge + amount - fromPoints, data.maxGrudge or 0)
	entry.grudge = if after > 0 then after else nil
	return fromPoints, after - grudge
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
	local entry = entryFor(data, state, cityId, day)
	local room = data.dailyGainCap - entry.gained
	if room <= 0 then
		return state, 0, "daily_cap"
	end
	local applied = raise(data, entry, math.min(amount, room), false)
	entry.gained += applied
	return withCity(state, cityId, entry), applied, nil
end

-- Perte de réputation (rare, plafonnée par jour). Les points ne descendent jamais sous zéro : le reste devient
-- de la rancune. Le nombre renvoyé est la part prise sur les points.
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
	local town = if data.towns ~= nil then data.towns[cityId] else nil
	if town ~= nil and town.forgives == 0 then
		return state, 0, "city_forgives"
	end
	local entry = entryFor(data, state, cityId, day)
	local room = data.dailyLossCap - entry.lost
	if room <= 0 then
		return state, 0, "daily_cap"
	end
	local applied, resented = lower(data, entry, math.min(amount, room))
	entry.lost += applied + resented
	return withCity(state, cityId, entry), applied, nil
end

local function round(value: number): number
	return if value >= 0 then math.floor(value + 0.5) else math.ceil(value - 0.5)
end

-- Ce que vaut un acte dans une ville : points signés, avant tout plafond.
function Reputation.weigh(data: any, cityId: string, actId: string): number
	local act = data.acts[actId]
	local town = data.towns[cityId]
	if act == nil or town == nil then
		return 0
	end
	local weight = town.values[act.trait] or 1
	if act.points < 0 then
		weight *= town.forgives or 1
	end
	return round(act.points * weight)
end

export type ActResult = {
	state: State,
	-- Variation réelle de l'avis (signée).
	change: number,
	-- Vrai si l'acte a compté (sa limite du jour n'était pas atteinte) : les missions et l'amitié s'y fient.
	counted: boolean,
	reason: string?,
	rankBefore: string,
	rankAfter: string,
}

-- Fait assez marquant pour que la ville en parle.
local NOTABLE = 10

-- LA porte d'entrée : un acte connu, dans une ville connue. L'appelant ne donne jamais de montant.
function Reputation.act(
	data: any,
	state: State,
	cityId: string,
	actId: string,
	now: number
): ActResult
	local function refuse(reason: string): ActResult
		return {
			state = state,
			change = 0,
			counted = false,
			reason = reason,
			rankBefore = "inconnu",
			rankAfter = "inconnu",
		}
	end
	if not isCity(data, cityId) then
		return refuse("city_unknown")
	end
	local act = if type(actId) == "string" then data.acts[actId] else nil
	if act == nil then
		return refuse("act_unknown")
	end
	local day = validTime(now)
	if day == nil then
		return refuse("time_invalid")
	end
	local entry = entryFor(data, state, cityId, day)
	local before = entry.points - (entry.grudge or 0)
	local rankBefore = Reputation.standing(data, before).id
	local done = if entry.acts ~= nil then finiteInt(entry.acts[actId]) or 0 else 0
	if done >= act.perDay then
		return refuse("act_daily_cap")
	end
	local acts: { [string]: number } = entry.acts or {}
	acts[actId] = done + 1
	entry.acts = acts

	local amount = Reputation.weigh(data, cityId, actId)
	local wasBad = entry.last ~= nil
		and data.acts[entry.last] ~= nil
		and data.acts[entry.last].points < 0
	if amount > 0 then
		local moved = raise(
			data,
			entry,
			math.min(amount, math.max(0, data.dailyGainCap - entry.gained)),
			act.amends == true
		)
		entry.gained += moved
		if wasBad and entry.grudge == nil and moved > 0 then
			entry.last, entry.lastDay = "redeemed", day
		elseif amount >= NOTABLE and not wasBad and not act.amends then
			entry.last, entry.lastDay = actId, day
		end
	elseif amount < 0 then
		local points, resented =
			lower(data, entry, math.min(-amount, math.max(0, data.actLossCap - entry.lost)))
		entry.lost += points + resented
		if -amount >= NOTABLE then
			entry.last, entry.lastDay = actId, day
		end
	end
	local after = entry.points - (entry.grudge or 0)
	return {
		state = withCity(state, cityId, entry),
		change = after - before,
		counted = true,
		reason = nil,
		rankBefore = rankBefore,
		rankAfter = Reputation.standing(data, after).id,
	}
end

-- Rang d'un avis signé : celui des points, ou celui de la rancune.
function Reputation.standing(data: any, opinion: number): any
	if opinion < 0 then
		local current = nil
		for _, low in data.lowRanks do
			if opinion <= low.threshold then
				current = low
			end
		end
		if current ~= nil then
			return current
		end
	end
	return Reputation.rank(data, math.max(0, opinion))
end

local function isLow(data: any, rankId: string): boolean
	for _, low in data.lowRanks do
		if low.id == rankId then
			return true
		end
	end
	return false
end

export type TermsContext = {
	-- Ce qui se paie (ReputationData.prices.kinds) ; absent : accueil seul.
	kind: string?,
	-- Décalage d'avis dû à la faction affichée (voir Factions.shift).
	shift: number?,
	-- Remise de faction pour ce genre de prix (voir Factions.discount).
	discount: number?,
	-- Le vendeur est un ami.
	friend: boolean?,
	-- La loi recherche ce joueur (Crime.effects().pricesRefused).
	wanted: boolean?,
	-- Majoration venue d'ailleurs, en fraction (état du joueur, ville attaquée...).
	surcharge: number?,
}

export type Terms = {
	city: string,
	opinion: number,
	rank: string,
	-- « froid », « neutre », « chaud » ou « recherche ».
	mood: string,
	-- Multiplie un prix payé par le joueur.
	buy: number,
	-- Multiplie un prix reçu par le joueur : jamais plus de 1.
	sell: number,
	refused: boolean,
	access: { [string]: boolean },
	-- Clés de textes (textes/Reputation) : le salut, puis ce dont la ville se souvient.
	greeting: string,
	memory: string?,
}

local function fraction(value: any, max: number): number
	return if type(value) == "number" and value == value then math.clamp(value, 0, max) else 0
end

-- LA lecture : prix, accueil, accès et phrases, d'un seul coup. Une ville inconnue est neutre.
function Reputation.terms(
	data: any,
	state: State,
	cityId: string,
	now: number,
	context: TermsContext?
): Terms
	local ctx: TermsContext = context or {}
	local prices = data.prices
	local entry = Reputation.entry(data, state, cityId, now)
	local town = data.towns[cityId]
	local own = if entry ~= nil then entry.points - (entry.grudge or 0) else 0
	-- Un choix de faction refroidit une ville, mais ne suffit jamais à la fâcher.
	local shift = if type(ctx.shift) == "number" and ctx.shift == ctx.shift then ctx.shift else 0
	local opinion = own + shift
	if shift < 0 then
		opinion = math.max(opinion, math.min(own, data.lowRanks[1].threshold + 1))
	end
	local standing = Reputation.standing(data, opinion)
	local low = isLow(data, standing.id)
	local wanted = ctx.wanted == true

	local discount, surcharge = 0, fraction(ctx.surcharge, prices.maxSurcharge)
	if town ~= nil and town.money ~= false then
		if low then
			surcharge += standing.surcharge
		else
			discount += standing.discount
		end
	end
	discount += fraction(ctx.discount, 1)
	if ctx.friend == true then
		discount += prices.friendDiscount
	end
	discount = math.min(discount, prices.maxDiscount)
	surcharge = math.min(surcharge, prices.maxSurcharge)

	local access: { [string]: boolean } = {}
	for _, rank in data.ranks do
		if rank.threshold <= math.max(0, opinion) then
			for _, id in data.access[rank.id] or {} do
				access[id] = true
			end
		end
	end
	if low or wanted then
		for _, id in data.access.closedByGrudge do
			access[id] = nil
		end
	end
	for _, id in data.access.always do
		access[id] = true
	end

	local mood = "neutre"
	if wanted then
		mood = "recherche"
	elseif low then
		mood = "froid"
	elseif opinion >= data.ranks[3].threshold then
		mood = "chaud"
	end
	local place = if string.sub(cityId, 1, 7) == "relais_" or town == nil then "relais" else cityId
	local memory = nil
	if entry ~= nil and entry.last ~= nil and entry.lastDay ~= nil then
		local known = entry.last == "redeemed" or data.acts[entry.last] ~= nil
		if known and entry.day - entry.lastDay <= data.memoryDays then
			memory = "rep_memoire_" .. entry.last
		end
	end
	return {
		city = cityId,
		opinion = opinion,
		rank = standing.id,
		mood = mood,
		buy = (1 + surcharge) * (1 - discount),
		sell = 1 - math.min(surcharge, 0.5),
		-- Le passage, l'auberge et le rachat restent ouverts à un joueur recherché.
		refused = wanted and ctx.kind ~= nil and ctx.kind ~= "passage" and ctx.kind ~= "auberge",
		access = access,
		greeting = if mood == "recherche"
			then "rep_salut_recherche"
			else "rep_salut_" .. mood .. "_" .. place,
		memory = memory,
	}
end

-- Prix entier d'un achat ou d'une vente. Un achat s'arrondit au-dessus, une vente au-dessous.
function Reputation.price(terms: Terms, base: number, selling: boolean?): number?
	if type(base) ~= "number" or base ~= base or base < 0 or base >= 1e12 or terms.refused then
		return nil
	end
	if selling then
		return math.floor(base * terms.sell + 1e-9)
	end
	return math.ceil(base * terms.buy - 1e-9)
end

-- Ville dont le rayon couvre le point (x, z) ; `towns` : RegionMap.towns. nil hors de toute ville.
function Reputation.townAt(towns: { any }, x: number, z: number): string?
	for _, town in towns do
		if (x - town.x) ^ 2 + (z - town.z) ^ 2 <= town.radius ^ 2 then
			return town.id
		end
	end
	return nil
end

-- Fait de jeu (GameEvents) vers acte de réputation, ou nil si le fait ne regarde pas la réputation.
function Reputation.fromEvent(data: any, eventName: any, payload: any): string?
	local rule = if type(eventName) == "string" then data.events[eventName] else nil
	if rule == nil then
		return nil
	end
	if rule.field ~= nil and (type(payload) ~= "table" or payload[rule.field] ~= rule.value) then
		return nil
	end
	local unless = rule.unless
	if unless ~= nil and type(payload) == "table" and payload[unless.field] == unless.value then
		return nil
	end
	return rule.act
end

return Reputation
