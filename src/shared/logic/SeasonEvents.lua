--!strict
-- Événements saisonniers (logique pure, sans API Roblox, déterministe). Toutes les dates sont en UTC,
-- calculées à partir de secondes Unix : aucune dépendance à os.date ni à l'heure locale du serveur.
--
-- Le calcul de dates suit l'algorithme des jours civils (jours depuis le 1er janvier 1970 ↔ année, mois,
-- jour), valable pour tout le calendrier grégorien, années bissextiles comprises.
-- Les événements à cheval sur le nouvel an (fin avant début) sont gérés par comparaison de clés
-- « mois × 100 + jour » : une date est dans l'événement si elle est après le début OU avant la fin.

local SeasonEventData = (require :: any)(
	if game ~= nil
		then game:GetService("ReplicatedStorage")
			:WaitForChild("Shared")
			:WaitForChild("data")
			:WaitForChild("SeasonEventData")
		else "../data/SeasonEventData"
)

export type Bonus = { xp: number, loot: number, price: number }

export type SeasonEvent = {
	id: string,
	name: string,
	startMonth: number,
	startDay: number,
	endMonth: number,
	endDay: number,
	bonus: Bonus,
	quests: { string },
	rewards: { cosmetic: string },
	decor: { string },
}

export type Upcoming = { id: string, name: string, startsAt: number, endsAt: number }

local SECONDS_PER_DAY = 86400
local MIN_EVENTS = 6
local BONUS_KINDS = { "xp", "loot", "price" }
local DAYS_IN_MONTH = { 31, 29, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31 } -- février compté à 29

local SeasonEvents = {}

-- Jours écoulés depuis le 1er janvier 1970 (négatifs avant) → année, mois, jour (UTC).
local function civilFromDays(days: number): (number, number, number)
	local z = days + 719468
	local era = math.floor(z / 146097)
	local dayOfEra = z - era * 146097
	local yearOfEra = math.floor(
		(
			dayOfEra
			- math.floor(dayOfEra / 1460)
			+ math.floor(dayOfEra / 36524)
			- math.floor(dayOfEra / 146096)
		) / 365
	)
	local year = yearOfEra + era * 400
	local dayOfYear = dayOfEra
		- (365 * yearOfEra + math.floor(yearOfEra / 4) - math.floor(yearOfEra / 100))
	local monthIndex = math.floor((5 * dayOfYear + 2) / 153) -- 0 = mars ... 11 = février
	local day = dayOfYear - math.floor((153 * monthIndex + 2) / 5) + 1
	local month = if monthIndex < 10 then monthIndex + 3 else monthIndex - 9
	if month <= 2 then
		year += 1
	end
	return year, month, day
end

-- Année, mois, jour (UTC) → jours depuis le 1er janvier 1970. Réciproque de civilFromDays.
local function daysFromCivil(year: number, month: number, day: number): number
	local y = if month <= 2 then year - 1 else year
	local era = math.floor(y / 400)
	local yearOfEra = y - era * 400
	local monthIndex = if month > 2 then month - 3 else month + 9
	local dayOfYear = math.floor((153 * monthIndex + 2) / 5) + day - 1
	local dayOfEra = yearOfEra * 365
		+ math.floor(yearOfEra / 4)
		- math.floor(yearOfEra / 100)
		+ dayOfYear
	return era * 146097 + dayOfEra - 719468
end

local function validDate(month: any, day: any): boolean
	return type(month) == "number"
		and type(day) == "number"
		and month >= 1
		and month <= 12
		and day >= 1
		and day <= DAYS_IN_MONTH[month]
		and day == math.floor(day)
end

-- Clé de comparaison d'une date dans l'année : « mois × 100 + jour » (1er janvier = 101).
local function dayKey(month: number, day: number): number
	return month * 100 + day
end

-- Vrai si l'événement couvre la date (année ignorée ; la fin peut être avant le début).
local function coversDate(event: any, month: number, day: number): boolean
	local startKey = dayKey(event.startMonth, event.startDay)
	local endKey = dayKey(event.endMonth, event.endDay)
	local key = dayKey(month, day)
	if startKey <= endKey then
		return key >= startKey and key <= endKey
	end
	-- À cheval sur le nouvel an : du début jusqu'au 31 décembre, puis du 1er janvier à la fin.
	return key >= startKey or key <= endKey
end

-- Problèmes d'une définition d'événement (liste vide si elle est utilisable).
function SeasonEvents.validateEvent(event: any): { string }
	local problems: { string } = {}
	local function bad(message: string)
		table.insert(problems, message)
	end
	if type(event) ~= "table" or type(event.id) ~= "string" or event.id == "" then
		return { "événement sans identifiant" }
	end
	if type(event.name) ~= "string" or event.name == "" then
		bad(`{event.id} : nom manquant`)
	end
	if not validDate(event.startMonth, event.startDay) then
		bad(`{event.id} : date de début invalide`)
	end
	if not validDate(event.endMonth, event.endDay) then
		bad(`{event.id} : date de fin invalide`)
	end
	for _, kind in BONUS_KINDS do
		local value = if event.bonus then event.bonus[kind] else nil
		if type(value) ~= "number" or value < 0 or value > SeasonEventData.maxEventBonus then
			bad(`{event.id} : bonus {kind} hors de [0 ; {SeasonEventData.maxEventBonus}]`)
		end
	end
	if type(event.quests) ~= "table" or #event.quests == 0 then
		bad(`{event.id} : aucune quête`)
	end
	if type(event.decor) ~= "table" or #event.decor == 0 then
		bad(`{event.id} : décor absent`)
	end
	if type(event.rewards) ~= "table" or type(event.rewards.cosmetic) ~= "string" then
		bad(`{event.id} : récompense cosmétique absente`)
	end
	return problems
end

-- Problèmes du calendrier complet : au moins six événements, identifiants uniques, définitions valides.
function SeasonEvents.validate(): { string }
	local problems: { string } = {}
	local events = SeasonEventData.events
	if #events < MIN_EVENTS then
		table.insert(problems, `{#events} événements, moins de {MIN_EVENTS}`)
	end
	local seen: { [string]: boolean } = {}
	for _, event in events do
		if seen[event.id] then
			table.insert(problems, `identifiant en double : {event.id}`)
		end
		seen[event.id] = true
		for _, problem in SeasonEvents.validateEvent(event) do
			table.insert(problems, problem)
		end
	end
	return problems
end

-- Événements actifs à l'instant `now` (secondes Unix UTC), dans l'ordre du calendrier.
function SeasonEvents.active(now: number): { SeasonEvent }
	local _, month, day = civilFromDays(math.floor(now / SECONDS_PER_DAY))
	local found: { SeasonEvent } = {}
	for _, event in SeasonEventData.events do
		if coversDate(event, month, day) then
			table.insert(found, event)
		end
	end
	return found
end

-- Prochains débuts d'événements strictement après `now`, du plus proche au plus lointain (n au plus).
-- Pour un événement déjà en cours, c'est son début de l'année suivante qui est annoncé.
function SeasonEvents.upcoming(now: number, n: number?): { Upcoming }
	local limit = n or #SeasonEventData.events
	local currentYear = civilFromDays(math.floor(now / SECONDS_PER_DAY))
	local list: { Upcoming } = {}
	for _, event in SeasonEventData.events do
		local year = currentYear
		local startsAt = daysFromCivil(year, event.startMonth, event.startDay) * SECONDS_PER_DAY
		if startsAt <= now then
			year += 1
			startsAt = daysFromCivil(year, event.startMonth, event.startDay) * SECONDS_PER_DAY
		end
		local endYear = if dayKey(event.startMonth, event.startDay)
				> dayKey(event.endMonth, event.endDay)
			then year + 1
			else year
		-- La fin est incluse : l'événement s'arrête à minuit le jour suivant.
		local endsAt = (daysFromCivil(endYear, event.endMonth, event.endDay) + 1) * SECONDS_PER_DAY
		table.insert(
			list,
			{ id = event.id, name = event.name, startsAt = startsAt, endsAt = endsAt }
		)
	end
	table.sort(list, function(a, b)
		if a.startsAt ~= b.startsAt then
			return a.startsAt < b.startsAt
		end
		return a.id < b.id
	end)
	local result: { Upcoming } = {}
	for i = 1, math.min(limit, #list) do
		table.insert(result, list[i])
	end
	return result
end

-- Bonus total par type (xp, loot, price) : somme des événements actifs, plafonnée à `maxCombinedBonus`.
function SeasonEvents.combinedBonus(now: number): Bonus
	local totals: { [string]: number } = { xp = 0, loot = 0, price = 0 }
	for _, event in SeasonEvents.active(now) do
		for _, kind in BONUS_KINDS do
			totals[kind] += event.bonus[kind]
		end
	end
	local cap = SeasonEventData.maxCombinedBonus
	return {
		xp = math.min(totals.xp, cap),
		loot = math.min(totals.loot, cap),
		price = math.min(totals.price, cap),
	}
end

-- Utilitaires de dates, exposés pour les systèmes qui veulent afficher un calendrier.
function SeasonEvents.dateOf(now: number): (number, number, number)
	return civilFromDays(math.floor(now / SECONDS_PER_DAY))
end

function SeasonEvents.timeOf(year: number, month: number, day: number): number
	return daysFromCivil(year, month, day) * SECONDS_PER_DAY
end

return SeasonEvents
