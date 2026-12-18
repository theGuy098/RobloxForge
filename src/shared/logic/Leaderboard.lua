--!strict
-- Classements : entrées, fusion des scores, tri, rang, fenêtres hebdomadaires UTC et anti-triche.
-- Logique pure : l'horloge est toujours passée en paramètre. Le service (OrderedDataStore) ne fait
-- que lire et écrire les entrées produites ici.

local Leaderboard = {}

export type Entry = {
	userId: number,
	score: number,
	-- Instant (os.time) où ce score a été atteint : sert à départager les égalités.
	reachedAt: number,
}

-- Réglages anti-triche, injectables. Valeurs prudentes : un joueur actif ne gagne jamais autant.
Leaderboard.config = {
	-- Gain de score maximal par heure pour un même joueur.
	maxProgressPerHour = 5000,
	-- Délai minimal entre deux rafraîchissements du classement affiché (secondes).
	minRefreshSeconds = 60,
}

local SECONDS_PER_DAY = 86400
local SECONDS_PER_HOUR = 3600

-- Entier fini et non négatif : rejette NaN, infini, flottants non entiers et valeurs négatives.
local function isCount(value: any): boolean
	return type(value) == "number"
		and value == value
		and value >= 0
		and value < math.huge
		and math.floor(value) == value
end

-- Identifiant de compte Roblox : entier strictement positif.
local function isUserId(value: any): boolean
	return isCount(value) and value > 0
end

-- Crée une entrée. Renvoie (nil, raison) si l'identifiant ou le score est invalide.
function Leaderboard.entry(userId: any, score: any, reachedAt: any?): (Entry?, string?)
	if not isUserId(userId) then
		return nil, "user_id_invalid"
	end
	if not isCount(score) then
		return nil, "score_invalid"
	end
	local at = if reachedAt == nil then 0 else reachedAt
	if not isCount(at) then
		return nil, "time_invalid"
	end
	return { userId = userId :: number, score = score :: number, reachedAt = at :: number }, nil
end

-- Ordre total : score décroissant, puis le plus ancien (reachedAt croissant), puis userId croissant.
-- Un ordre total rend le classement déterministe : deux serveurs produisent la même liste.
local function before(a: Entry, b: Entry): boolean
	if a.score ~= b.score then
		return a.score > b.score
	end
	if a.reachedAt ~= b.reachedAt then
		return a.reachedAt < b.reachedAt
	end
	return a.userId < b.userId
end

-- Fusionne une entrée dans une liste : un joueur n'apparaît qu'une fois, avec son meilleur score.
-- À score égal, on garde l'instant le plus ancien (c'est là qu'il a réellement atteint ce score).
-- Renvoie une nouvelle liste ; la liste reçue n'est pas modifiée.
function Leaderboard.merge(entries: { Entry }, incoming: Entry): { Entry }
	local out: { Entry } = {}
	local found = false
	for _, existing in entries do
		if existing.userId == incoming.userId then
			found = true
			local keep = existing
			if incoming.score > existing.score then
				keep = incoming
			elseif incoming.score == existing.score and incoming.reachedAt < existing.reachedAt then
				keep = {
					userId = existing.userId,
					score = existing.score,
					reachedAt = incoming.reachedAt,
				}
			end
			table.insert(out, keep)
		else
			table.insert(out, existing)
		end
	end
	if not found then
		table.insert(out, incoming)
	end
	return out
end

-- Renvoie une copie triée des entrées. `entries` n'est pas modifié.
local function sorted(entries: { Entry }): { Entry }
	local copy = table.clone(entries)
	table.sort(copy, before)
	return copy
end

-- Les `n` premières entrées, dans l'ordre du classement. n est borné entre 0 et la taille de la liste.
function Leaderboard.top(entries: { Entry }, n: number): { Entry }
	local limit = if isCount(n) then math.min(n, #entries) else 0
	local ranked = sorted(entries)
	local out: { Entry } = {}
	for i = 1, limit do
		table.insert(out, ranked[i])
	end
	return out
end

-- Rang (à partir de 1) d'un joueur, ou nil s'il n'est pas dans la liste.
function Leaderboard.rankOf(entries: { Entry }, userId: number): number?
	local ranked = sorted(entries)
	for i, entry in ranked do
		if entry.userId == userId then
			return i
		end
	end
	return nil
end

-- Date civile (année, mois, jour) à partir d'un nombre de jours depuis le 1er janvier 1970.
-- Algorithme des jours civils (Howard Hinnant), exact pour tout le calendrier grégorien.
local function civilFromDays(days: number): (number, number, number)
	local z = days + 719468
	local era = math.floor(z / 146097)
	local doe = z - era * 146097
	local yoe = math.floor(
		(doe - math.floor(doe / 1460) + math.floor(doe / 36524) - math.floor(doe / 146096)) / 365
	)
	local y = yoe + era * 400
	local doy = doe - (365 * yoe + math.floor(yoe / 4) - math.floor(yoe / 100))
	local mp = math.floor((5 * doy + 2) / 153)
	local d = doy - math.floor((153 * mp + 2) / 5) + 1
	local m = if mp < 10 then mp + 3 else mp - 9
	if m <= 2 then
		y += 1
	end
	return y, m, d
end

-- Nombre de jours depuis le 1er janvier 1970 pour une date civile (inverse de civilFromDays).
local function daysFromCivil(y: number, m: number, d: number): number
	if m <= 2 then
		y -= 1
	end
	local era = math.floor(y / 400)
	local yoe = y - era * 400
	local mp = if m > 2 then m - 3 else m + 9
	local doy = math.floor((153 * mp + 2) / 5) + d - 1
	local doe = yoe * 365 + math.floor(yoe / 4) - math.floor(yoe / 100) + doy
	return era * 146097 + doe - 719468
end

-- Identifiant de la semaine ISO (lundi 00:00 UTC) contenant `timeSeconds`, au format "AAAA-Sww".
-- La semaine 1 est celle qui contient le premier jeudi de l'année : une semaine appartient à l'année
-- de son jeudi, ce qui explique les dates de fin/début d'année qui basculent sur la semaine voisine.
-- Renvoie nil si l'instant n'est pas un nombre fini.
function Leaderboard.weekKey(timeSeconds: any): string?
	if
		type(timeSeconds) ~= "number"
		or timeSeconds ~= timeSeconds
		or math.abs(timeSeconds) == math.huge
	then
		return nil
	end
	local days = math.floor(timeSeconds / SECONDS_PER_DAY)
	-- 1970-01-01 était un jeudi (jour ISO 4) : (jours + 3) % 7 + 1 donne 1 pour lundi … 7 pour dimanche.
	local isoWeekday = (days + 3) % 7 + 1
	-- Le jeudi de la même semaine ISO décide de l'année et donc de la numérotation.
	local thursday = days - isoWeekday + 4
	local year = civilFromDays(thursday)
	local firstThursdayBase = daysFromCivil(year, 1, 1)
	local week = math.floor((thursday - firstThursdayBase) / 7) + 1
	return string.format("%04d-S%02d", year, week)
end

-- Faut-il rafraîchir le classement affiché ? Au plus une fois par `minInterval` secondes.
-- Une horloge qui recule (dernier rafraîchissement dans le futur) déclenche un rafraîchissement :
-- on préfère une requête de trop à un classement figé jusqu'à la fin de la prochaine heure.
function Leaderboard.shouldRefresh(lastRefresh: any, now: number, minInterval: number?): boolean
	local interval = if minInterval == nil
		then Leaderboard.config.minRefreshSeconds
		else minInterval
	if lastRefresh == nil then
		return true
	end
	if type(lastRefresh) ~= "number" or lastRefresh ~= lastRefresh or now < lastRefresh then
		return true
	end
	return now - lastRefresh >= interval
end

-- Ajoute un gain de progression au score d'un joueur, dans la limite horaire.
-- Le gain doit être un entier positif ou nul ; sinon il est rejeté sans rien changer.
-- La limite est proportionnelle au temps écoulé depuis la dernière mise à jour, avec un plancher d'une
-- minute : un gain envoyé deux fois de suite ne peut pas contourner le plafond.
-- Renvoie (nouveau score, gain accepté, gain refusé pour dépassement).
function Leaderboard.applyGain(
	score: any,
	gain: any,
	elapsedSeconds: any,
	maxPerHour: number?
): (number?, number, number, string?)
	if not isCount(score) then
		return nil, 0, 0, "score_invalid"
	end
	if not isCount(gain) then
		return nil, 0, 0, "gain_invalid"
	end
	if
		type(elapsedSeconds) ~= "number"
		or elapsedSeconds ~= elapsedSeconds
		or elapsedSeconds < 0
	then
		return nil, 0, 0, "time_invalid"
	end
	local cap = if maxPerHour == nil then Leaderboard.config.maxProgressPerHour else maxPerHour
	local window = math.max(elapsedSeconds, 60)
	local allowance = math.floor(cap * window / SECONDS_PER_HOUR)
	local accepted = math.min(gain :: number, allowance)
	local refused = (gain :: number) - accepted
	return (score :: number) + accepted, accepted, refused, nil
end

return Leaderboard
