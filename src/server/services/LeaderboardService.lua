--!strict
-- Service serveur des classements (OrderedDataStore nommés par classement et par semaine ISO).
-- Les règles (quoi écrire, quand écrire, cache, reprise sur échec) sont dans shared/logic/LeaderboardFlow et
-- Leaderboard ; ce service ne fait que les appels DataStoreService, tous protégés par pcall, et répond aux remotes.
--
-- Désactivé par défaut : ServerConfig.features.leaderboards (voir docs/classements_integration.md).
-- Tant que start() n'a pas été appelé, record() refuse tout gain : aucune écriture n'est possible.
-- En Studio, aucune écriture n'a lieu (la lecture reste permise, et un échec donne un classement vide).
--
-- Données personnelles : seul l'identifiant numérique sert de clé ; le nom affiché est le Player.Name filtré.
-- Rien d'autre n'est journalisé qu'un identifiant, un classement et le type d'erreur.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Leaderboard = require(Shared.logic.Leaderboard)
local LeaderboardFlow = require(Shared.logic.LeaderboardFlow)
local AuditLog = require(script.Parent.AuditLog)
local DataService = require(script.Parent.Parent.persistence.DataService)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)
local NomMagasin = require(script.Parent.Parent.persistence.NomMagasin)

local LeaderboardService = {}

-- Horloge injectable : les tests la remplacent. Secondes Unix, comme LeaderboardFlow l'attend.
LeaderboardService.clock = os.time :: () -> number

-- Période de vérification de la file. Les écritures réelles restent limitées par LeaderboardFlow
-- (une par minute et par joueur et classement) : ce passage ne fait que collecter ce qui est dû.
local FLUSH_PERIOD_SECONDS = 5
-- Taille au-delà de laquelle le cache des noms est vidé : il ne doit pas grossir sans limite.
local MAX_CACHED_NAMES = 1000

local started = false
local queue = LeaderboardFlow.newQueue()
local cache: { [string]: LeaderboardFlow.CacheEntry } = {}
local stores: { [string]: any } = {}
local nameCache: { [number]: string } = {}
local nameCount = 0

-- Ouvre (une fois) le magasin ordonné d'un nom. Renvoie nil si DataStoreService n'est pas disponible.
local function storeFor(name: string): any?
	local known = stores[name]
	if known ~= nil then
		return known
	end
	local ok, store = pcall(function()
		return DataStoreService:GetOrderedDataStore(NomMagasin(name))
	end)
	if not ok then
		AuditLog.record(
			"leaderboard_store_unavailable",
			{ store = name, error = tostring(store) },
			"warn"
		)
		return nil
	end
	stores[name] = store
	return store
end

-- Lit les premières lignes (déjà triées par le magasin). Renvoie (lignes, true) ou ({}, false) en cas d'échec.
local function readRows(name: string): ({ { key: any, value: any } }, boolean)
	local store = storeFor(name)
	if store == nil then
		return {}, false
	end
	local ok, page = pcall(function()
		return store:GetSortedAsync(false, LeaderboardFlow.TOP_LIMIT)
	end)
	if not ok then
		AuditLog.record("leaderboard_read_failed", { store = name, error = tostring(page) }, "warn")
		return {}, false
	end
	local pageOk, rows = pcall(function()
		return page:GetCurrentPage()
	end)
	if not pageOk or type(rows) ~= "table" then
		AuditLog.record("leaderboard_read_failed", { store = name, error = tostring(rows) }, "warn")
		return {}, false
	end
	return rows, true
end

-- Nom du joueur d'après son identifiant, mis en cache. Renvoie nil si Roblox ne le donne pas.
local function nameOf(userId: number): string?
	local known = nameCache[userId]
	if known ~= nil then
		return known
	end
	local ok, name = pcall(function()
		return Players:GetNameByUserIdAsync(userId)
	end)
	if not ok or type(name) ~= "string" then
		return nil
	end
	if nameCount >= MAX_CACHED_NAMES then
		nameCache = {}
		nameCount = 0
	end
	nameCache[userId] = name
	nameCount += 1
	return name
end

-- Écrit un gain dans le magasin. Le plafond horaire de Leaderboard.applyGain est appliqué dans la fonction de mise
-- à jour, sur la valeur la plus récente du magasin. Renvoie "written", "refused" (score stocké illisible) ou "failed".
local function writeEntry(item: LeaderboardFlow.Due, name: string, elapsed: number): string
	local store = storeFor(name)
	if store == nil then
		return "failed"
	end
	local refusedReason: string? = nil
	local ok, err = pcall(function()
		store:UpdateAsync(tostring(item.userId), function(old: any): any
			local score, _accepted, reason = LeaderboardFlow.applyWrite(old, item.delta, elapsed)
			refusedReason = reason
			-- Renvoyer nil annule la mise à jour : un score illisible n'est jamais remplacé.
			return score
		end)
	end)
	if not ok then
		AuditLog.record(
			"leaderboard_write_failed",
			{ userId = item.userId, board = item.board, error = tostring(err) },
			"warn"
		)
		return "failed"
	end
	if refusedReason ~= nil then
		AuditLog.record(
			"leaderboard_write_refused",
			{ userId = item.userId, board = item.board, reason = refusedReason },
			"warn"
		)
		return "refused"
	end
	return "written"
end

-- Écrit tout ce qui est dû. Une paire en échec reste en file et sera reprise avec un délai croissant.
local function flush()
	if not started or RunService:IsStudio() then
		return
	end
	local now = LeaderboardService.clock()
	for _, item in LeaderboardFlow.due(queue, now) do
		local name = LeaderboardFlow.storeName(item.board, now)
		local last = queue.lastWrite[item.key]
		-- Sans date connue (joueur arrivé sur ce serveur) on accorde la fenêtre complète d'une heure.
		local elapsed = if last == nil
			then LeaderboardFlow.UNKNOWN_ELAPSED_SECONDS
			else math.max(now - last, 0)

		local outcome = if name ~= nil then writeEntry(item, name, elapsed) else "failed"
		local done = LeaderboardService.clock()
		if outcome == "failed" then
			LeaderboardFlow.markFailed(queue, item.key, done)
		else
			-- « refused » est retiré aussi : un score illisible ne doit pas bloquer la file indéfiniment.
			LeaderboardFlow.markWritten(queue, item.key, done, item.delta)
		end
	end
	LeaderboardFlow.prune(queue, LeaderboardService.clock())
end

-- Rend le top d'un classement pour la semaine courante, avec noms filtrés. Lit le cache d'abord.
local function topRows(board: string, now: number): ({ LeaderboardFlow.Row }?, string?)
	local name = LeaderboardFlow.storeName(board, now)
	if name == nil then
		return nil, "board_invalid"
	end
	local cached = LeaderboardFlow.cacheGet(cache, name, now)
	if cached ~= nil then
		return cached, nil
	end

	local raw, readOk = readRows(name)
	local entries = LeaderboardFlow.entriesFromStore(raw)
	local names: { [number]: string } = {}
	for _, entry in entries do
		local found = nameOf(entry.userId)
		if found ~= nil then
			names[entry.userId] = found
		end
	end
	local rows = LeaderboardFlow.toRows(entries, names)
	-- Un magasin indisponible donne un classement vide, sans erreur, et n'est pas mis en cache : la lecture
	-- suivante réessaiera.
	if readOk then
		LeaderboardFlow.cachePut(cache, name, rows, now)
	end
	return rows, nil
end

local function handleRequest(player: Player, board: any): { ok: boolean, reason: string? }
	if DataService.get(player) == nil then
		return { ok = false, reason = "noProfile" }
	end
	if not LeaderboardFlow.isBoard(board) then
		return { ok = false, reason = "board_invalid" }
	end

	local now = LeaderboardService.clock()
	local rows, reason = topRows(board :: string, now)
	-- Le joueur a pu quitter pendant la lecture : on n'envoie plus rien à une session fermée.
	if player.Parent ~= Players then
		return { ok = false, reason = "noProfile" }
	end
	if rows == nil then
		return { ok = false, reason = reason }
	end
	local period = Leaderboard.weekKey(now) or ""
	RemoteService.push(player, "LeaderboardData", { board = board, period = period, rows = rows })
	return { ok = true }
end

-- Ajoute un gain au classement d'un joueur (appelé par GameEvents). Renvoie (accepté, raison).
-- Refuse tout tant que le service n'a pas démarré, et en Studio.
function LeaderboardService.record(player: Player, board: string, delta: number): (boolean, string?)
	if not started then
		return false, "inactive"
	end
	if RunService:IsStudio() then
		return false, "studio"
	end
	local ok, reason = LeaderboardFlow.record(queue, board, player.UserId, delta)
	if not ok and reason == "queue_full" then
		AuditLog.record("leaderboard_queue_full", { board = board }, "warn")
	end
	return ok, reason
end

function LeaderboardService.start()
	if started then
		return
	end
	started = true

	RemoteService.on("LeaderboardRequest", function(player: Player, board: any): any
		return handleRequest(player, board)
	end)

	-- Boucle d'écriture : une erreur inattendue n'arrête jamais la boucle.
	task.spawn(function()
		while true do
			task.wait(FLUSH_PERIOD_SECONDS)
			local ok, err = pcall(function(): any
				flush()
				return nil
			end)
			if not ok then
				warn("[RobloxForge] LeaderboardService : écriture interrompue : " .. tostring(err))
			end
		end
	end)
end

return LeaderboardService
