--!strict
-- Télémétrie d'erreurs : collecte les erreurs Lua du serveur et celles signalées par les clients,
-- puis persiste un résumé quotidien dans le DataStore « ErrorLog_v1 » (clé = jour UTC AAAA-MM-JJ).
--
-- Garanties :
-- - aucune donnée personnelle : ni nom, ni userId, ni identifiant de session n'est enregistré ;
-- - au plus une écriture par minute, et aucune écriture en Studio ;
-- - ce service ne lève jamais d'erreur lui-même : chaque point d'entrée passe par pcall.
--
-- Mise en place : ErrorTelemetryService.start() au démarrage du serveur ; le remote côté client
-- (ReportClientError) appelle recordClient. Voir docs/rapports_agents/W1_T5_telemetrie.md.

local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ScriptContext = game:GetService("ScriptContext")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ErrorLog = require(Shared.logic.ErrorLog)
local NomMagasin = require(script.Parent.Parent.persistence.NomMagasin)

type Log = ErrorLog.Log
type SerializedEntry = ErrorLog.SerializedEntry

local STORE_NAME = "ErrorLog_v1"
-- Une écriture au plus toutes les 60 s, pour rester loin des limites de débit du DataStore.
local WRITE_INTERVAL_SECONDS = 60
local CAPACITY = 100

local ErrorTelemetryService = {}

local log: Log = ErrorLog.new(CAPACITY)
local store: any? = nil
local storeReady = false
local dirty = false
local scheduled = false
local lastWrite = 0
-- Compteurs déjà écrits pour le jour en cours. Seule la différence est envoyée à chaque écriture :
-- renvoyer le total à chaque fois ferait compter plusieurs fois les mêmes erreurs.
local flushedCounts: { [string]: number } = {}
local flushedDay = ""

-- Exécute une fonction sans jamais laisser remonter d'erreur. Renvoie true si elle a réussi.
-- L'erreur n'est pas journalisée : la journaliser repasserait par ce même service.
local function safely(callback: () -> ()): boolean
	return (pcall(callback))
end

local function keyOf(source: string, message: string): string
	return source .. "|" .. message
end

-- Erreurs du journal indexées par source et message, avec leur nombre d'occurrences.
local function snapshotOf(entries: { SerializedEntry }): { [string]: SerializedEntry }
	local byKey: { [string]: SerializedEntry } = {}
	for _, entry in entries do
		byKey[keyOf(entry.source, entry.message)] = entry
	end
	return byKey
end

local function getStore(): any?
	if not storeReady then
		storeReady = true
		local ok, result = pcall(function()
			return DataStoreService:GetDataStore(NomMagasin(STORE_NAME))
		end)
		if ok then
			store = result
		end
	end
	return store
end

local function todayKey(): string
	return os.date("!%Y-%m-%d", os.time()) :: string
end

-- Ajoute les différences au résumé stocké, puis ne garde que les erreurs les plus fréquentes.
-- Le résumé stocké est d'abord assaini : une donnée altérée ne doit pas bloquer l'écriture.
local function mergeSummary(stored: any, deltas: { SerializedEntry }): { SerializedEntry }
	local storedList: { SerializedEntry } = {}
	if type(stored) == "table" and type(stored.entries) == "table" then
		storedList = ErrorLog.deserialize(stored.entries, CAPACITY):serialize()
	end
	local byKey = snapshotOf(storedList)
	for _, delta in deltas do
		local key = keyOf(delta.source, delta.message)
		local existing = byKey[key]
		if existing ~= nil then
			existing.count += delta.count
			existing.firstSeen = math.min(existing.firstSeen, delta.firstSeen)
			existing.lastSeen = math.max(existing.lastSeen, delta.lastSeen)
		else
			byKey[key] = delta
		end
	end

	local merged: { SerializedEntry } = {}
	for _, entry in byKey do
		table.insert(merged, entry)
	end
	table.sort(merged, function(a: SerializedEntry, b: SerializedEntry): boolean
		if a.count ~= b.count then
			return a.count > b.count
		end
		return a.lastSeen > b.lastSeen
	end)
	while #merged > ErrorLog.MAX_SERIALIZED do
		table.remove(merged)
	end
	return merged
end

-- Envoie au jour donné les occurrences survenues depuis la dernière écriture réussie.
-- Renvoie false si l'écriture a échoué : rien n'est alors considéré comme envoyé.
local function writeDelta(day: string, counts: { [string]: SerializedEntry }): boolean
	local deltas: { SerializedEntry } = {}
	for key, entry in counts do
		local added = entry.count - (flushedCounts[key] or 0)
		if added > 0 then
			table.insert(deltas, {
				source = entry.source,
				message = entry.message,
				trace = entry.trace,
				count = added,
				firstSeen = entry.firstSeen,
				lastSeen = entry.lastSeen,
			})
		end
	end

	local acknowledged = true
	if #deltas > 0 then
		local dataStore = getStore()
		if dataStore == nil then
			return false
		end
		acknowledged = safely(function()
			dataStore:UpdateAsync(day, function(old: any)
				return { version = 1, entries = mergeSummary(old, deltas) }
			end)
		end)
	end

	if acknowledged then
		local updated: { [string]: number } = {}
		for key, entry in counts do
			updated[key] = entry.count
		end
		flushedCounts = updated
	end
	return acknowledged
end

local function flush()
	dirty = false
	lastWrite = os.time()
	-- En Studio, rien n'est écrit : on ne garde pas non plus les différences en attente.
	if RunService:IsStudio() then
		return
	end

	local counts = snapshotOf(log:serialize())
	local day = todayKey()
	-- Changement de jour UTC : les erreurs jusque-là vont au jour qui se termine, puis le compte repart.
	if flushedDay ~= "" and day ~= flushedDay then
		if not writeDelta(flushedDay, counts) then
			dirty = true
			return
		end
	end
	flushedDay = day
	if not writeDelta(day, counts) then
		dirty = true
	end
end

-- Programme une écriture pour respecter l'intervalle minimal entre deux écritures.
local function requestFlush()
	if not dirty or scheduled then
		return
	end
	scheduled = true
	local wait = math.max(0, lastWrite + WRITE_INTERVAL_SECONDS - os.time())
	task.delay(wait, function()
		scheduled = false
		safely(flush)
	end)
end

local function remember(source: string, message: any, trace: any?)
	local id = log:record(source, message, trace, os.time())
	if id ~= nil then
		dirty = true
		requestFlush()
	end
end

-- Erreur Lua du serveur (ScriptContext.Error). La pile est conservée telle quelle, sans contenu de joueur.
local function onServerError(message: string, trace: string?, _errorScript: Instance?)
	safely(function()
		remember("server", message, trace)
	end)
end

-- Erreur signalée par un client. Le joueur n'est pas conservé : seuls le texte et la pile comptent.
function ErrorTelemetryService.recordClient(player: Player, message: string, trace: string?)
	safely(function()
		if typeof(player) ~= "Instance" or not player:IsA("Player") then
			return
		end
		remember("client", message, trace)
	end)
end

-- Les erreurs les plus fréquentes de cette session, pour consultation (console, commandes d'admin).
function ErrorTelemetryService.summary(count: number): { ErrorLog.Entry }
	local result: { ErrorLog.Entry } = {}
	safely(function()
		result = log:summary(count)
	end)
	return result
end

-- Écrit immédiatement les différences en attente (utile à la fermeture du serveur).
function ErrorTelemetryService.flush()
	safely(function()
		if dirty then
			flush()
		end
	end)
end

function ErrorTelemetryService.start()
	safely(function()
		ScriptContext.Error:Connect(onServerError)
	end)
	safely(function()
		game:BindToClose(function()
			ErrorTelemetryService.flush()
		end)
	end)
end

return ErrorTelemetryService
