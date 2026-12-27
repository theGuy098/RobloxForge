--!strict
-- Factions au grand jour (PD §6) : adhésion, mérite, rangs, missions de la semaine, remises et avis des villes.
-- Logique pure. `data.factions` garde `public` et `ranks` (schéma) ; les autres champs, facultatifs, sont lus ici
-- avec prudence. Les champs du profil que ce module ne connaît pas sont rendus tels quels.

local Seeded = (require :: any)(if game ~= nil then script.Parent.Seeded else "./Seeded")

local Factions = {}

export type Record = {
	public: string,
	ranks: { [string]: number },
	merit: { [string]: number },
	-- Mérite gagné par le travail aujourd'hui.
	day: number,
	earned: number,
	-- Jour du dernier départ (-1 : jamais).
	leftDay: number,
	-- Missions de la semaine : avancement et missions déjà payées, par numéro en texte.
	week: number,
	missions: { [string]: number },
	paid: { [string]: boolean },
	[string]: any,
}

local SECONDS_PER_DAY = 86400
local MAX = 1000000

local function int(value: any, default: number, min: number, max: number): number
	return if type(value) == "number" and value == value
		then math.clamp(math.floor(value), min, max)
		else default
end

function Factions.dayOf(now: any): number?
	if type(now) ~= "number" or now ~= now or now < 0 or now == math.huge then
		return nil
	end
	return math.floor(now / SECONDS_PER_DAY)
end

-- Rang (1 à 5) pour un mérite.
function Factions.rankFor(D: any, merit: number): number
	local rank = 1
	for index, threshold in D.thresholds do
		if merit >= threshold then
			rank = index
		end
	end
	return rank
end

-- Copie propre de `data.factions`. N'écrit rien.
function Factions.read(D: any, data: any): Record
	local raw: any = if type(data) == "table" and type(data.factions) == "table"
		then data.factions
		else {}
	local record: any = table.clone(raw)
	record.public = if D.byId[raw.public] ~= nil then raw.public else ""
	record.ranks = if type(raw.ranks) == "table" then table.clone(raw.ranks) else {}
	record.merit = {}
	local merits: any = if type(raw.merit) == "table" then raw.merit else {}
	for _, id in D.order do
		local rank = int(record.ranks[id], 0, 0, #D.thresholds)
		-- Un mérite perdu en route se relit depuis le rang.
		local floor = if rank > 0 then D.thresholds[rank] else 0
		local merit = int(merits[id], floor, 0, MAX)
		if merit > 0 then
			record.merit[id] = merit
		end
	end
	record.day = int(raw.day, 0, 0, 10000000)
	record.earned = int(raw.earned, 0, 0, MAX)
	record.leftDay = int(raw.leftDay, -1, -1, 10000000)
	record.week = int(raw.week, 0, 0, 10000000)
	record.missions, record.paid = {}, {}
	for index = 1, D.missionsPerWeek do
		local key = tostring(index)
		if type(raw.missions) == "table" then
			record.missions[key] = int(raw.missions[key], 0, 0, 1000)
		end
		if type(raw.paid) == "table" and raw.paid[key] == true then
			record.paid[key] = true
		end
	end
	return record
end

-- Missions de la semaine d'un joueur : même tirage pour le même joueur, la même semaine et la même faction.
function Factions.missions(D: any, factionId: string, userId: number, week: number): { any }
	local faction = D.byId[factionId]
	if faction == nil then
		return {}
	end
	local pool = table.clone(faction.missions)
	local rng = Seeded.new(`faction:{factionId}:{string.format("%.0f", userId)}:{week}`)
	local out = {}
	for _ = 1, math.min(D.missionsPerWeek, #pool) do
		table.insert(out, table.remove(pool, 1 + math.floor(rng() * #pool) % #pool))
	end
	return out
end

-- Remet les compteurs du jour et de la semaine à l'heure. Une horloge qui recule ne rend rien.
local function settle(record: Record, day: number)
	-- Un jour abîmé, loin dans le futur, ne doit pas figer le joueur.
	if day > record.day or record.day > day + 1 then
		record.day, record.earned = day, 0
	end
	local week = day // 7
	if week > record.week or record.week > week + 1 then
		record.week, record.missions, record.paid = week, {}, {}
	end
	if record.leftDay > day + 1 then
		record.leftDay = day
	end
end

export type JoinContext = {
	-- Quête d'ouverture finie.
	opened: boolean,
	-- La ville du siège lui en veut, ou la loi le recherche.
	unwelcome: boolean,
}

-- Raison qui empêche d'entrer dans une faction, ou nil.
function Factions.blocked(
	D: any,
	record: Record,
	factionId: any,
	day: number,
	context: JoinContext
): string?
	if type(factionId) ~= "string" or D.byId[factionId] == nil then
		return "unknown"
	end
	if record.public == factionId then
		return "already"
	end
	if record.public ~= "" then
		return "leave_first"
	end
	if not context.opened then
		return "too_early"
	end
	if context.unwelcome then
		return "unwelcome"
	end
	if record.leftDay >= 0 and record.leftDay <= day and day - record.leftDay < D.leaveDays then
		return "wait"
	end
	return nil
end

function Factions.join(
	D: any,
	data: any,
	factionId: any,
	now: number,
	context: JoinContext
): (boolean, string?)
	local day = Factions.dayOf(now)
	if type(data) ~= "table" or day == nil then
		return false, "invalid"
	end
	local record = Factions.read(D, data)
	settle(record, day)
	local reason = Factions.blocked(D, record, factionId, day, context)
	if reason ~= nil then
		return false, reason
	end
	record.public = factionId
	record.ranks[factionId] = Factions.rankFor(D, record.merit[factionId] or 0)
	record.missions, record.paid = {}, {}
	data.factions = record
	return true, nil
end

-- Partir coûte un rang et un délai. Le mérite retombe au seuil du rang gardé : rien à gagner à tourner.
function Factions.leave(D: any, data: any, now: number): (boolean, string?)
	local day = Factions.dayOf(now)
	if type(data) ~= "table" or day == nil then
		return false, "invalid"
	end
	local record = Factions.read(D, data)
	settle(record, day)
	local id = record.public
	if id == "" then
		return false, "no_faction"
	end
	local rank = math.max(1, (record.ranks[id] or 1) - D.leaveRanks)
	record.ranks[id] = rank
	record.merit[id] = math.min(record.merit[id] or 0, D.thresholds[rank])
	record.public = ""
	record.leftDay = day
	record.missions, record.paid = {}, {}
	data.factions = record
	return true, nil
end

export type WorkResult = { merit: number, rankUp: number?, mission: number? }

-- Un acte déjà compté par Reputation.act fait avancer le mérite et les missions. Écrit le profil.
function Factions.work(
	D: any,
	data: any,
	userId: number,
	actId: string,
	cityId: string,
	now: number
): WorkResult?
	local day = Factions.dayOf(now)
	if type(data) ~= "table" or day == nil then
		return nil
	end
	local record = Factions.read(D, data)
	local faction = D.byId[record.public]
	if faction == nil then
		return nil
	end
	settle(record, day)
	local id = faction.id
	local before = record.merit[id] or 0
	local worth = faction.merit[actId] or 0
	local gained = 0
	if worth > 0 then
		gained = math.min(worth, math.max(0, D.meritPerDay - record.earned))
		record.earned += gained
	elseif worth < 0 then
		gained = math.max(worth, -before)
	end
	local finished: number? = nil
	for index, mission in Factions.missions(D, id, userId, record.week) do
		local key = tostring(index)
		if
			record.paid[key] ~= true
			and mission.act == actId
			and (mission.city == nil or mission.city == cityId)
		then
			local count = math.min((record.missions[key] or 0) + 1, mission.count)
			record.missions[key] = count
			if count >= mission.count then
				record.paid[key] = true
				gained += D.missionMerit
				finished = index
			end
		end
	end
	local rankBefore = record.ranks[id] or 1
	record.merit[id] = math.clamp(before + gained, 0, MAX)
	local rank = Factions.rankFor(D, record.merit[id])
	record.ranks[id] = rank
	data.factions = record
	return {
		merit = gained,
		rankUp = if rank > rankBefore then rank else nil,
		mission = finished,
	}
end

-- Avis de la ville changé par la faction affichée (points, signés).
function Factions.shift(D: any, record: Record, cityId: string): number
	local faction = D.byId[record.public]
	return if faction ~= nil
		then (faction.cities[cityId] or 0) * (record.ranks[record.public] or 1)
		else 0
end

-- Remise de faction sur un genre de prix, dans toutes les villes.
function Factions.discount(D: any, record: Record, kind: string?): number
	local faction = D.byId[record.public]
	return if faction ~= nil and kind ~= nil
		then (faction.discount[kind] or 0) * (record.ranks[record.public] or 1)
		else 0
end

-- Ce que la page affiche. Rien d'autre que les trois factions publiques ne sort d'ici.
function Factions.view(D: any, data: any, userId: number, now: number, context: any): any
	local day = Factions.dayOf(now) or 0
	local record = Factions.read(D, data)
	settle(record, day)
	local list = {}
	for _, id in D.order do
		local welcome: JoinContext = {
			opened = context.opened == true,
			unwelcome = context.unwelcome ~= nil and context.unwelcome[id] == true,
		}
		local rank = if D.byId[id] ~= nil then record.ranks[id] or 0 else 0
		local merit = record.merit[id] or 0
		local missions = {}
		if record.public == id then
			for index, mission in Factions.missions(D, id, userId, record.week) do
				table.insert(missions, {
					act = mission.act,
					city = mission.city,
					count = if record.paid[tostring(index)]
						then mission.count
						else record.missions[tostring(index)] or 0,
					required = mission.count,
				})
			end
		end
		table.insert(list, {
			id = id,
			member = record.public == id,
			rank = rank,
			merit = merit,
			next = D.thresholds[math.max(rank, 1) + 1],
			blocked = Factions.blocked(D, record, id, day, welcome),
			missions = missions,
		})
	end
	return {
		public = record.public,
		waitDays = if record.leftDay >= 0
			then math.max(0, D.leaveDays - (day - record.leftDay))
			else 0,
		list = list,
	}
end

return Factions
