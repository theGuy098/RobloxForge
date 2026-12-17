--!strict
-- Journal d'erreurs : tampon circulaire borné, dédoublonnage par signature, limitation de débit.
-- Logique pure (aucun service Roblox) : l'horloge est toujours passée en paramètre, pour que les
-- tests soient déterministes. Le serveur et les clients alimentent le même journal ; le service
-- ErrorTelemetryService se charge de le persister.

export type Source = "server" | "client"

export type Entry = {
	id: number,
	source: Source,
	-- Message (tronqué) de la première occurrence.
	message: string,
	-- Trace (tronquée) de la première occurrence.
	trace: string,
	-- Forme normalisée du message, qui sert au dédoublonnage.
	signature: string,
	count: number,
	firstSeen: number,
	lastSeen: number,
}

-- Forme sérialisable : pas d'identifiant interne ni de signature (recalculée à la lecture).
export type SerializedEntry = {
	source: string,
	message: string,
	trace: string,
	count: number,
	firstSeen: number,
	lastSeen: number,
}

export type Log = {
	capacity: number,
	record: (self: Log, source: string, message: any, trace: any?, now: number) -> number?,
	summary: (self: Log, topN: number) -> { Entry },
	serialize: (self: Log) -> { SerializedEntry },
	dropped: (self: Log) -> number,
	slots: { [number]: Entry? },
	head: number,
	size: number,
	nextId: number,
	bySignature: { [string]: Entry },
	windowStart: number,
	windowCount: number,
	droppedCount: number,
}

local MAX_MESSAGE_CHARS = 300
local MAX_TRACE_CHARS = 800
-- Au-delà, un client qui inonde le serveur de messages différents ne peut plus faire grandir le journal.
local MAX_NEW_PER_MINUTE = 20
local WINDOW_SECONDS = 60
local MAX_SERIALIZED = 50
local DEFAULT_CAPACITY = 100
local MAX_CAPACITY = 1000
local SOURCES: { [string]: boolean } = { server = true, client = true }

local ErrorLog = {
	MAX_MESSAGE_CHARS = MAX_MESSAGE_CHARS,
	MAX_TRACE_CHARS = MAX_TRACE_CHARS,
	MAX_NEW_PER_MINUTE = MAX_NEW_PER_MINUTE,
	MAX_SERIALIZED = MAX_SERIALIZED,
}

-- Tronque à maxChars caractères (et non octets, pour ne pas couper un caractère accentué).
-- Le résultat, « ... » compris, ne dépasse jamais maxChars.
local function truncate(text: string, maxChars: number): string
	local length = utf8.len(text)
	if length == nil then
		-- UTF-8 invalide : on se rabat sur les octets, plus grossier mais sans erreur.
		if #text <= maxChars then
			return text
		end
		return string.sub(text, 1, maxChars - 3) .. "..."
	end
	if length <= maxChars then
		return text
	end
	local cut = utf8.offset(text, maxChars - 2) :: number
	return string.sub(text, 1, cut - 1) .. "..."
end

-- Forme normalisée : deux erreurs qui ne diffèrent que par un nombre ou une adresse mémoire
-- sont la même erreur. Les chemins d'instance (Workspace.Map.Part3, Monster_12) sont conservés :
-- leurs chiffres sont collés à une lettre ou à « _ », et le motif ne les remplace pas.
local function signatureOf(text: string): string
	local withoutAddresses = string.gsub(text, "0x%x+", "X")
	local withoutNumbers = string.gsub(withoutAddresses, "%f[%w_]%d+", "N")
	return withoutNumbers
end

local function keyOf(source: string, signature: string): string
	return source .. "|" .. signature
end

local function messageText(message: any): string
	if type(message) ~= "string" then
		return "<message non textuel>"
	end
	if message == "" then
		return "<message vide>"
	end
	return truncate(message, MAX_MESSAGE_CHARS)
end

local function isCount(value: any): boolean
	return type(value) == "number"
		and value >= 1
		and value < math.huge
		and value == math.floor(value)
end

local function isTime(value: any): boolean
	return type(value) == "number" and value >= 0 and value < math.huge
end

-- Insère une entrée dans le tampon. Quand le tampon est plein, l'emplacement le plus ancien
-- (celui pointé par head) est recyclé et son entrée sort de l'index de dédoublonnage.
local function store(
	self: Log,
	source: string,
	message: string,
	trace: string,
	signature: string,
	count: number,
	firstSeen: number,
	lastSeen: number
): Entry
	local recycled = self.slots[self.head]
	if recycled ~= nil then
		local recycledKey = keyOf(recycled.source, recycled.signature)
		if self.bySignature[recycledKey] == recycled then
			self.bySignature[recycledKey] = nil
		end
	end

	self.nextId += 1
	local entry: Entry = {
		id = self.nextId,
		source = source :: Source,
		message = message,
		trace = trace,
		signature = signature,
		count = count,
		firstSeen = firstSeen,
		lastSeen = lastSeen,
	}
	self.slots[self.head] = entry
	self.bySignature[keyOf(source, signature)] = entry
	self.head = self.head % self.capacity + 1
	if self.size < self.capacity then
		self.size += 1
	end
	return entry
end

-- Enregistre une erreur. Renvoie son identifiant, ou nil si elle est refusée (source inconnue,
-- horloge invalide, ou trop de nouveaux messages distincts dans la minute).
-- Une répétition d'une erreur déjà connue n'est jamais refusée : elle incrémente seulement le compteur.
local function record(self: Log, source: string, message: any, trace: any?, now: number): number?
	if
		SOURCES[source] == nil
		or type(now) ~= "number"
		or now ~= now
		or now < 0
		or now == math.huge
	then
		return nil
	end
	local validSource = source :: Source

	local text = messageText(message)
	local signature = signatureOf(text)
	local existing = self.bySignature[keyOf(validSource, signature)]
	if existing ~= nil then
		existing.count += 1
		-- Une horloge qui recule ne doit pas faire paraître une erreur plus ancienne qu'elle n'est.
		if now > existing.lastSeen then
			existing.lastSeen = now
		end
		return existing.id
	end

	-- Fenêtre fixe d'une minute. Une horloge revenue en arrière rouvre une fenêtre neuve.
	if now < self.windowStart or now >= self.windowStart + WINDOW_SECONDS then
		self.windowStart = now
		self.windowCount = 0
	end
	if self.windowCount >= MAX_NEW_PER_MINUTE then
		self.droppedCount += 1
		return nil
	end
	self.windowCount += 1

	local traceText = if type(trace) == "string" then truncate(trace, MAX_TRACE_CHARS) else ""
	local entry = store(self, validSource, text, traceText, signature, 1, now, now)
	return entry.id
end

-- Les `topN` erreurs les plus fréquentes, par nombre d'occurrences décroissant, puis par dernière
-- apparition. Renvoie des copies : modifier le résultat ne touche pas au journal.
local function summary(self: Log, topN: number): { Entry }
	local wanted = if type(topN) == "number" and topN >= 1 then math.floor(topN) else 0
	local all: { Entry } = {}
	for index = 1, self.capacity do
		local entry = self.slots[index]
		if entry ~= nil then
			table.insert(all, entry)
		end
	end
	table.sort(all, function(a: Entry, b: Entry): boolean
		if a.count ~= b.count then
			return a.count > b.count
		end
		if a.lastSeen ~= b.lastSeen then
			return a.lastSeen > b.lastSeen
		end
		return a.id < b.id
	end)

	local result: { Entry } = {}
	for index = 1, math.min(wanted, #all) do
		table.insert(result, table.clone(all[index]))
	end
	return result
end

-- Forme JSON-compatible, limitée aux MAX_SERIALIZED erreurs les plus fréquentes.
local function serialize(self: Log): { SerializedEntry }
	local result: { SerializedEntry } = {}
	for _, entry in summary(self, MAX_SERIALIZED) do
		local item: SerializedEntry = {
			source = entry.source,
			message = entry.message,
			trace = entry.trace,
			count = entry.count,
			firstSeen = entry.firstSeen,
			lastSeen = entry.lastSeen,
		}
		table.insert(result, item)
	end
	return result
end

local function dropped(self: Log): number
	return self.droppedCount
end

-- Lit une entrée sérialisée. Renvoie nil si elle est malformée : une donnée corrompue ou
-- altérée ne doit jamais faire échouer la restauration du reste du journal.
local function readEntry(item: any): SerializedEntry?
	if type(item) ~= "table" then
		return nil
	end
	local source, message, count = item.source, item.message, item.count
	if type(source) ~= "string" or SOURCES[source] == nil then
		return nil
	end
	if type(message) ~= "string" or message == "" or not isCount(count) then
		return nil
	end
	if not isTime(item.firstSeen) or not isTime(item.lastSeen) then
		return nil
	end
	local trace = if type(item.trace) == "string" then truncate(item.trace, MAX_TRACE_CHARS) else ""
	return {
		source = source,
		message = truncate(message, MAX_MESSAGE_CHARS),
		trace = trace,
		count = count,
		firstSeen = item.firstSeen,
		lastSeen = math.max(item.firstSeen, item.lastSeen),
	}
end

-- Crée un journal de `capacity` entrées (par défaut 100, borné entre 1 et 1000).
function ErrorLog.new(capacity: number?): Log
	local size = DEFAULT_CAPACITY
	if type(capacity) == "number" and capacity == capacity then
		size = math.clamp(math.floor(capacity), 1, MAX_CAPACITY)
	end
	return {
		capacity = size,
		record = record,
		summary = summary,
		serialize = serialize,
		dropped = dropped,
		slots = {},
		head = 1,
		size = 0,
		nextId = 0,
		bySignature = {},
		windowStart = 0,
		windowCount = 0,
		droppedCount = 0,
	}
end

-- Reconstruit un journal depuis `serialize()`. Les entrées malformées sont ignorées, les doublons
-- sont fusionnés au premier rencontré, et au plus MAX_SERIALIZED entrées sont lues.
function ErrorLog.deserialize(data: any, capacity: number?): Log
	local log = ErrorLog.new(capacity)
	if type(data) ~= "table" then
		return log
	end
	local restored = 0
	for _, item in ipairs(data) do
		if restored >= MAX_SERIALIZED then
			break
		end
		local entry = readEntry(item)
		if entry ~= nil then
			local signature = signatureOf(entry.message)
			if log.bySignature[keyOf(entry.source, signature)] == nil then
				store(
					log,
					entry.source :: Source,
					entry.message,
					entry.trace,
					signature,
					entry.count,
					entry.firstSeen,
					entry.lastSeen
				)
				restored += 1
			end
		end
	end
	return log
end

return ErrorLog
