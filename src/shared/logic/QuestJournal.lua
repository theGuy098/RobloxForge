--!strict
-- Journal de quêtes : réunit quêtes principales, secondaires et périodiques dans une liste unique.
-- Logique pure : l'appelant fournit des enregistrements déjà résolus (titre, statut, objectif courant) ;
-- le journal trie, filtre, formate la ligne de suivi et calcule les réinitialisations UTC.

export type Entry = {
	id: string,
	-- "main" (intrigue), "side" (quête secondaire) ou "periodic" (quotidienne ou hebdomadaire).
	source: string,
	title: string,
	level: number,
	-- "available" (proposée), "active" (en cours), "locked" (niveau trop bas), "done" (terminée).
	status: string,
	-- Objectif courant, texte court ; progression en cours sur `required`.
	label: string?,
	count: number?,
	required: number?,
	-- Obligatoire pour une quête périodique : "daily" ou "weekly".
	period: string?,
	-- Dernière réinitialisation, en secondes UNIX (UTC). nil = jamais réinitialisée.
	lastReset: number?,
}

export type SavedState = {
	tracked: string?,
}

-- Filtres acceptés par :entries().
export type Filter = "active" | "done"

local SOURCES = { "main", "side", "periodic" }
local STATUSES = { "available", "active", "locked", "done" }
local PERIODS = { "daily", "weekly" }

local DAY = 86400
local WEEK = 7 * DAY
-- 1970-01-01 était un jeudi (UTC) ; le premier lundi commence le 5 janvier 1970, soit 4 jours plus tard.
local MONDAY_OFFSET = 4 * DAY

local QuestJournal = {}

local function assertPeriod(period: string)
	if not table.find(PERIODS, period) then
		error("période de réinitialisation inconnue : " .. tostring(period), 3)
	end
end

local function assertTime(value: number, name: string)
	if typeof(value) ~= "number" or value ~= value or value == math.huge or value == -math.huge then
		error(name .. " doit être un nombre fini de secondes", 3)
	end
end

-- Numéro de la période qui contient l'instant `t` (UTC). Deux instants de même numéro sont dans
-- la même période : le passage d'un numéro au suivant marque une réinitialisation.
local function periodIndex(period: string, t: number): number
	if period == "daily" then
		return math.floor(t / DAY)
	end
	return math.floor((t - MONDAY_OFFSET) / WEEK)
end

-- Vrai si une quête périodique doit être réinitialisée à l'instant `now`.
-- `lastReset` nil : jamais réinitialisée, donc due. Une horloge qui recule ne déclenche rien.
function QuestJournal.resetDue(lastReset: number?, now: number, period: string): boolean
	assertPeriod(period)
	assertTime(now, "now")
	if lastReset == nil then
		return true
	end
	assertTime(lastReset, "lastReset")
	if now < lastReset then
		return false
	end
	return periodIndex(period, now) > periodIndex(period, lastReset)
end

-- Prochaine réinitialisation strictement après `now`, en secondes UNIX (minuit UTC pour
-- une quotidienne, lundi minuit UTC pour une hebdomadaire).
function QuestJournal.nextReset(now: number, period: string): number
	assertPeriod(period)
	assertTime(now, "now")
	if period == "daily" then
		return (math.floor(now / DAY) + 1) * DAY
	end
	return (math.floor((now - MONDAY_OFFSET) / WEEK) + 1) * WEEK + MONDAY_OFFSET
end

-- Ligne d'objectif lisible : « Libellé » ou « Libellé (2/6) » quand il faut compter.
function QuestJournal.objectiveLine(label: string?, count: number?, required: number?): string
	if label == nil or label == "" then
		return ""
	end
	local total = required or 1
	if total <= 1 then
		return label
	end
	local done = math.clamp(count or 0, 0, total)
	return label .. " (" .. math.floor(done) .. "/" .. math.floor(total) .. ")"
end

-- Vérifie un enregistrement ; lève une erreur pour une donnée qui ne peut pas être affichée.
local function checkEntry(entry: Entry)
	if typeof(entry.id) ~= "string" or entry.id == "" then
		error("quête sans identifiant", 3)
	end
	if not table.find(SOURCES, entry.source) then
		error("source inconnue pour " .. entry.id .. " : " .. tostring(entry.source), 3)
	end
	if not table.find(STATUSES, entry.status) then
		error("statut inconnu pour " .. entry.id .. " : " .. tostring(entry.status), 3)
	end
	if entry.source == "periodic" then
		if entry.period == nil then
			error("quête périodique sans période : " .. entry.id, 3)
		end
		assertPeriod(entry.period)
	elseif entry.period ~= nil then
		error("seule une quête périodique porte une période : " .. entry.id, 3)
	end
end

-- Crée un journal à partir d'enregistrements. `saved` (facultatif) restaure la quête suivie.
function QuestJournal.new(entries: { Entry }, saved: SavedState?)
	local byId: { [string]: Entry } = {}
	local list: { Entry } = {}
	for _, entry in entries do
		checkEntry(entry)
		if byId[entry.id] ~= nil then
			error("identifiant de quête en double : " .. entry.id, 2)
		end
		byId[entry.id] = entry
		table.insert(list, entry)
	end

	local tracked: string? = nil
	if typeof(saved) == "table" and typeof((saved :: SavedState).tracked) == "string" then
		if byId[(saved :: SavedState).tracked :: string] ~= nil then
			tracked = (saved :: SavedState).tracked
		end
	end

	local journal = {}

	-- Ordre d'affichage : quête suivie d'abord, puis intrigue principale, puis niveau croissant.
	local function sorted(): { Entry }
		local copy = table.clone(list)
		table.sort(copy, function(a: Entry, b: Entry): boolean
			local ta = if a.id == tracked then 0 else 1
			local tb = if b.id == tracked then 0 else 1
			if ta ~= tb then
				return ta < tb
			end
			local sa = if a.source == "main" then 0 else 1
			local sb = if b.source == "main" then 0 else 1
			if sa ~= sb then
				return sa < sb
			end
			if a.level ~= b.level then
				return a.level < b.level
			end
			return a.id < b.id
		end)
		return copy
	end

	-- Quêtes du journal, triées. `filter` : "active" (en cours) ou "done" (terminées), sinon toutes.
	function journal:entries(filter: Filter?): { Entry }
		if filter ~= nil and filter ~= "active" and filter ~= "done" then
			error("filtre inconnu : " .. tostring(filter), 2)
		end
		local result: { Entry } = {}
		for _, entry in sorted() do
			if filter == nil or entry.status == filter then
				table.insert(result, entry)
			end
		end
		return result
	end

	-- Suit une quête (une seule à la fois). Une quête verrouillée ou terminée ne se suit pas.
	function journal:track(id: string): (boolean, string?)
		local entry = byId[id]
		if entry == nil then
			return false, "unknown_quest"
		end
		if entry.status == "done" or entry.status == "locked" then
			return false, "not_trackable"
		end
		tracked = id
		return true, nil
	end

	function journal:untrack()
		tracked = nil
	end

	function journal:tracked(): Entry?
		if tracked == nil then
			return nil
		end
		return byId[tracked]
	end

	-- Ligne de suivi à l'écran : « Titre : objectif (x/y) ». nil si rien n'est suivi.
	function journal:trackedLine(): string?
		local entry = journal:tracked()
		if entry == nil then
			return nil
		end
		local objective = QuestJournal.objectiveLine(entry.label, entry.count, entry.required)
		if objective == "" then
			return entry.title
		end
		return entry.title .. " : " .. objective
	end

	-- Identifiants des quêtes périodiques à réinitialiser à l'instant `now`.
	function journal:dueResets(now: number): { string }
		local ids: { string } = {}
		for _, entry in list do
			if
				entry.source == "periodic"
				and QuestJournal.resetDue(entry.lastReset, now, entry.period :: string)
			then
				table.insert(ids, entry.id)
			end
		end
		table.sort(ids)
		return ids
	end

	function journal:serialize(): SavedState
		return { tracked = tracked }
	end

	return journal
end

return QuestJournal
