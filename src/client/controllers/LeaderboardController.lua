--!strict
-- Côté client : demande le top d'un classement et garde la dernière liste reçue. Aucune interface ici : un écran
-- de classement pourra lire `LeaderboardController.latest()` plus tard.
-- Le serveur décide de tout (quel classement, quelles lignes, noms filtrés). Ce contrôleur n'envoie qu'un nom
-- de classement, et il ne redemande jamais un classement plus d'une fois par minute (Leaderboard.config.minRefreshSeconds).
-- Chaque appel aux remotes passe par pcall : une erreur n'interrompt jamais le jeu.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Leaderboard = require(Shared.logic.Leaderboard)
local LeaderboardFlow = require(Shared.logic.LeaderboardFlow)
local RemoteClient = require(script.Parent.RemoteClient)

local LeaderboardController = {}

export type Payload = { board: string, period: string, rows: { LeaderboardFlow.Row } }

local started = false
local latestPayload: Payload? = nil
-- Dernière demande par classement (secondes Unix), pour espacer les demandes côté client.
local lastRequestAt: { [string]: number } = {}

-- Lit le message du serveur. Une forme incorrecte est ignorée : on garde alors la liste précédente.
local function readPayload(payload: any): Payload?
	if typeof(payload) ~= "table" or not LeaderboardFlow.isBoard(payload.board) then
		return nil
	end
	if typeof(payload.period) ~= "string" or typeof(payload.rows) ~= "table" then
		return nil
	end
	local rows: { LeaderboardFlow.Row } = {}
	for _, row in payload.rows do
		if
			typeof(row) ~= "table"
			or typeof(row.name) ~= "string"
			or typeof(row.score) ~= "number"
		then
			return nil
		end
		if #rows >= LeaderboardFlow.TOP_LIMIT then
			return nil
		end
		table.insert(rows, {
			rank = row.rank,
			name = row.name,
			score = row.score,
		})
	end
	return { board = payload.board, period = payload.period, rows = rows }
end

-- Écoute les lignes envoyées par le serveur. Idempotent.
function LeaderboardController.start()
	if started then
		return
	end
	started = true
	RemoteClient.listen("LeaderboardData", function(payload: any)
		local ok, err = pcall(function()
			local parsed = readPayload(payload)
			if parsed ~= nil then
				latestPayload = parsed
			end
		end)
		if not ok then
			warn("[RobloxForge] LeaderboardController : " .. tostring(err))
		end
	end)
end

-- Demande le top d'un classement. Renvoie (true, nil) si la demande est partie, sinon (false, raison).
-- Une demande refusée par le délai côté client renvoie "throttled" : la liste déjà reçue reste valable.
function LeaderboardController.request(board: string): (boolean, string?)
	if not LeaderboardFlow.isBoard(board) then
		return false, "board_invalid"
	end
	local now = os.time()
	if not Leaderboard.shouldRefresh(lastRequestAt[board], now) then
		return false, "throttled"
	end
	lastRequestAt[board] = now

	local ok, result = RemoteClient.invoke("LeaderboardRequest", board)
	if not ok or typeof(result) ~= "table" then
		return false, "noResponse"
	end
	if result.ok == true then
		return true, nil
	end
	return false, if typeof(result.reason) == "string" then result.reason else "refused"
end

-- Dernière liste reçue du serveur, ou nil si aucune.
function LeaderboardController.latest(): Payload?
	return latestPayload
end

return LeaderboardController
