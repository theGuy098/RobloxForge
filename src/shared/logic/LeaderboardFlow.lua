--!strict
-- Flux des classements (logique pure) : quels classements existent, dans quel magasin ordonné écrire un gain,
-- quand l'écrire, et combien de temps garder une lecture du top en cache.
--
-- Rien ici n'appelle DataStoreService : LeaderboardService fait les appels réels et s'en remet à ces règles.
-- L'horloge (secondes Unix) est toujours passée en paramètre, pour que les tests soient déterministes.
--
-- Règles :
-- - un joueur écrit au plus une fois par minute et par classement : les gains reçus entre-temps sont regroupés ;
-- - une écriture qui échoue est reprise plus tard, avec un délai qui double jusqu'à 15 minutes ;
-- - la file d'attente est bornée : au-delà, un gain nouveau est refusé (« queue_full ») sans erreur bloquante ;
-- - la lecture du top est mise en cache 120 s et plafonnée à 50 lignes ;
-- - un nom de magasin ne contient que le classement et la semaine, jamais une donnée personnelle.

local Leaderboard = (require :: any)(
	if game ~= nil then script.Parent.Leaderboard else "./Leaderboard"
)

local LeaderboardFlow = {}

-- Classements connus. Toute autre valeur est refusée, côté serveur comme côté remote.
LeaderboardFlow.BOARDS = { "boss_kills", "harvest", "craft" }
-- Nombre de lignes lues et envoyées au client.
LeaderboardFlow.TOP_LIMIT = 50
-- Durée de vie d'une lecture du top. Au-delà, elle est relue dans le magasin.
LeaderboardFlow.CACHE_TTL_SECONDS = 120
-- Intervalle minimal entre deux écritures d'un même joueur dans un même classement.
LeaderboardFlow.WRITE_INTERVAL_SECONDS = 60
-- Nombre maximal de paires (classement, joueur) en attente. Une file pleine refuse les nouveaux joueurs.
LeaderboardFlow.MAX_QUEUE = 500
-- Gain maximal accepté d'un seul coup. Au-delà, un appel est une erreur de l'appelant, pas un vrai gain.
LeaderboardFlow.MAX_DELTA = 10000
-- Plafond du total en attente pour une paire : on ne déborde jamais un entier fiable.
LeaderboardFlow.MAX_PENDING = 1000000000
-- Délai maximal entre deux tentatives d'une écriture échouée.
LeaderboardFlow.MAX_BACKOFF_SECONDS = 900
-- Préfixe des noms de magasins ordonnés.
LeaderboardFlow.STORE_PREFIX = "RF_Classement"
-- Quand l'instant de la dernière écriture est inconnu (joueur arrivé sur ce serveur), on accorde la fenêtre
-- d'une heure : c'est le plafond le plus large de Leaderboard.applyGain, donc le plus sûr pour le joueur.
LeaderboardFlow.UNKNOWN_ELAPSED_SECONDS = 3600

-- Pour une paire (classement, joueur) : gain en attente, dernière tentative, nombre d'échecs, reprise prévue.
export type Pending = { userId: number, board: string, delta: number }
export type Due = { key: string, userId: number, board: string, delta: number }

export type QueueState = {
	pending: { [string]: Pending },
	lastWrite: { [string]: number },
	failures: { [string]: number },
	retryAt: { [string]: number },
}

export type CacheEntry = { at: number, rows: { any } }
export type Row = { rank: number, name: string, score: number }
-- Même forme que Leaderboard.Entry (le module est chargé sans type : on la redéclare ici).
export type Entry = { userId: number, score: number, reachedAt: number }

local boardSet: { [string]: boolean } = {}
for _, board in LeaderboardFlow.BOARDS do
	boardSet[board] = true
end

-- Nombre fini, entier et non négatif (rejette NaN, infini, décimaux, négatifs et chaînes).
local function isWholeNonNegative(value: any): boolean
	return type(value) == "number"
		and value == value
		and value >= 0
		and value < math.huge
		and math.floor(value) == value
end

local function isFiniteTime(value: any): boolean
	return type(value) == "number" and value == value and math.abs(value) < math.huge
end

-- Vrai si `board` est l'un des classements déclarés.
function LeaderboardFlow.isBoard(board: any): boolean
	return type(board) == "string" and boardSet[board] == true
end

function LeaderboardFlow.newQueue(): QueueState
	return { pending = {}, lastWrite = {}, failures = {}, retryAt = {} }
end

-- Clé d'une paire (classement, joueur). Le séparateur « | » n'apparaît jamais dans un nom de classement.
local function keyOf(board: string, userId: number): string
	return board .. "|" .. tostring(userId)
end

local function countPending(queue: QueueState): number
	local n = 0
	for _ in queue.pending do
		n += 1
	end
	return n
end

-- Ajoute un gain à la file. Modifie `queue` et renvoie (accepté, raison).
-- Un gain de 0 n'a rien à écrire ; un gain négatif, décimal, NaN ou trop grand est refusé sans rien changer.
-- Renvoie (false, "queue_full") pour un nouveau joueur quand la file est pleine : les joueurs déjà en attente
-- peuvent toujours accumuler.
function LeaderboardFlow.record(
	queue: QueueState,
	board: any,
	userId: any,
	delta: any
): (boolean, string?)
	if not LeaderboardFlow.isBoard(board) then
		return false, "board_invalid"
	end
	if Leaderboard.entry(userId, 0) == nil then
		return false, "user_id_invalid"
	end
	if not isWholeNonNegative(delta) or delta > LeaderboardFlow.MAX_DELTA then
		return false, "delta_invalid"
	end
	if delta == 0 then
		return false, "empty"
	end

	local key = keyOf(board :: string, userId :: number)
	local existing = queue.pending[key]
	if existing ~= nil then
		existing.delta = math.min(existing.delta + (delta :: number), LeaderboardFlow.MAX_PENDING)
		return true, nil
	end
	if countPending(queue) >= LeaderboardFlow.MAX_QUEUE then
		return false, "queue_full"
	end
	queue.pending[key] = {
		userId = userId :: number,
		board = board :: string,
		delta = delta :: number,
	}
	return true, nil
end

-- Délai avant la prochaine tentative après `failures` échecs consécutifs : 60 s, puis double, plafonné à 15 min.
-- Aucun échec donne 0. Le nombre d'échecs est borné avant le calcul : pas de dépassement d'entier.
function LeaderboardFlow.backoffSeconds(failures: any): number
	if not isWholeNonNegative(failures) or failures < 1 then
		return 0
	end
	local exponent = math.min(failures :: number, 10) - 1
	local delay = LeaderboardFlow.WRITE_INTERVAL_SECONDS * (2 ^ exponent)
	return math.min(delay, LeaderboardFlow.MAX_BACKOFF_SECONDS)
end

-- Une paire est-elle due à l'instant `now` ?
-- Il faut avoir attendu l'intervalle depuis la dernière tentative ET avoir passé le délai d'un éventuel échec.
-- Une horloge qui recule (dernière tentative dans le futur) rend la paire due : on préfère une écriture de trop.
local function isDue(queue: QueueState, key: string, now: number): boolean
	local last = queue.lastWrite[key]
	if last ~= nil and now >= last and now - last < LeaderboardFlow.WRITE_INTERVAL_SECONDS then
		return false
	end
	local retry = queue.retryAt[key]
	if retry ~= nil and now >= retry - LeaderboardFlow.MAX_BACKOFF_SECONDS and now < retry then
		return false
	end
	return true
end

-- Paires dues à l'instant `now`, dans un ordre stable (clé croissante) pour que les tests et les
-- écritures soient reproductibles.
function LeaderboardFlow.due(queue: QueueState, now: number): { Due }
	if not isFiniteTime(now) then
		return {}
	end
	local keys: { string } = {}
	for key in queue.pending do
		table.insert(keys, key)
	end
	table.sort(keys)

	local out: { Due } = {}
	for _, key in keys do
		if isDue(queue, key, now) then
			local item = queue.pending[key]
			table.insert(out, {
				key = key,
				userId = item.userId,
				board = item.board,
				delta = item.delta,
			})
		end
	end
	return out
end

-- Écriture réussie : le gain envoyé (`submitted`) est retiré de la file et les échecs sont oubliés.
-- Un gain reçu pendant l'écriture (un appel yield) reste en attente : il sera écrit à la prochaine fois.
-- Sans `submitted`, la paire est retirée entièrement.
function LeaderboardFlow.markWritten(
	queue: QueueState,
	key: string,
	now: number,
	submitted: number?
)
	local item = queue.pending[key]
	if item ~= nil and submitted ~= nil then
		item.delta -= submitted
		if item.delta <= 0 then
			queue.pending[key] = nil
		end
	else
		queue.pending[key] = nil
	end
	queue.lastWrite[key] = now
	queue.failures[key] = nil
	queue.retryAt[key] = nil
end

-- Écriture échouée : le gain reste en file, l'échec compte, et la prochaine tentative est reportée.
function LeaderboardFlow.markFailed(queue: QueueState, key: string, now: number)
	local count = (queue.failures[key] or 0) + 1
	queue.failures[key] = count
	queue.lastWrite[key] = now
	queue.retryAt[key] = now + LeaderboardFlow.backoffSeconds(count)
end

-- Oublie les dates d'écriture anciennes qui ne servent plus : la mémoire reste bornée.
-- Une date encore utile (paire en attente ou en reprise) est conservée.
function LeaderboardFlow.prune(queue: QueueState, now: number)
	for key, last in queue.lastWrite do
		local stillNeeded = queue.pending[key] ~= nil or queue.failures[key] ~= nil
		if
			not stillNeeded
			and isFiniteTime(now)
			and now - last >= LeaderboardFlow.WRITE_INTERVAL_SECONDS
		then
			queue.lastWrite[key] = nil
		end
	end
end

-- Score après un gain, à écrire dans le magasin. Un score absent compte comme 0 (premier gain du joueur).
-- Délègue le plafond anti-triche à Leaderboard.applyGain. Renvoie (nouveau score, gain accepté, raison).
function LeaderboardFlow.applyWrite(
	old: any,
	gain: any,
	elapsedSeconds: any
): (number?, number, string?)
	local base = if old == nil then 0 else old
	local score, accepted, _refused, reason = Leaderboard.applyGain(base, gain, elapsedSeconds)
	return score, accepted, reason
end

-- Nom du magasin ordonné d'un classement pour la semaine contenant `timeSeconds`. Nil si l'un des deux est invalide.
function LeaderboardFlow.storeName(board: any, timeSeconds: any): string?
	if not LeaderboardFlow.isBoard(board) then
		return nil
	end
	local period = Leaderboard.weekKey(timeSeconds)
	if period == nil then
		return nil
	end
	return LeaderboardFlow.STORE_PREFIX .. "_" .. (board :: string) .. "_" .. period
end

-- Lecture du top en cache. Renvoie les lignes si elles ont moins de CACHE_TTL_SECONDS, sinon nil.
-- Une horloge qui a reculé invalide aussi la lecture.
function LeaderboardFlow.cacheGet(
	cache: { [string]: CacheEntry },
	key: string,
	now: number
): { any }?
	local entry = cache[key]
	if entry == nil or not isFiniteTime(now) then
		return nil
	end
	local age = now - entry.at
	if age < 0 or age >= LeaderboardFlow.CACHE_TTL_SECONDS then
		return nil
	end
	return entry.rows
end

-- Range une lecture dans le cache, à l'instant `now`.
function LeaderboardFlow.cachePut(
	cache: { [string]: CacheEntry },
	key: string,
	rows: { any },
	now: number
)
	if isFiniteTime(now) then
		cache[key] = { at = now, rows = rows }
	end
end

-- Convertit les lignes brutes d'un magasin ({ key, value }) en entrées. Les clés non numériques, les
-- identifiants invalides et les scores refusés sont ignorés. Le top est borné à TOP_LIMIT.
-- Le magasin ne donne pas l'instant d'atteinte : il vaut 0 pour tous, et les égalités se départagent par identifiant.
function LeaderboardFlow.entriesFromStore(raw: { { key: any, value: any } }): { Entry }
	local entries: { Entry } = {}
	for _, row in raw do
		local userId = tonumber(row.key)
		local entry = if userId ~= nil then Leaderboard.entry(userId, row.value, 0) else nil
		if entry ~= nil then
			table.insert(entries, entry)
		end
	end
	return Leaderboard.top(entries, LeaderboardFlow.TOP_LIMIT)
end

-- Nom affiché : le Player.Name, seulement s'il a la forme d'un pseudo Roblox (3 à 20 lettres, chiffres ou tirets bas).
-- Tout autre texte est remplacé par « Joueur », pour ne jamais afficher une chaîne non filtrée.
function LeaderboardFlow.displayName(name: any): string
	if type(name) == "string" and #name >= 3 and #name <= 20 and string.match(name, "^[%w_]+$") then
		return name
	end
	return "Joueur"
end

-- Lignes envoyées au client : rang à partir de 1, nom filtré, score. `names` associe un identifiant à son Player.Name.
function LeaderboardFlow.toRows(entries: { Entry }, names: { [number]: string }): { Row }
	local rows: { Row } = {}
	for index, entry in entries do
		if index > LeaderboardFlow.TOP_LIMIT then
			break
		end
		table.insert(rows, {
			rank = index,
			name = LeaderboardFlow.displayName(names[entry.userId]),
			score = entry.score,
		})
	end
	return rows
end

return LeaderboardFlow
