--!strict
-- La prison (PD §14.3) : peine en secondes de jeu, activités, évasion à plusieurs, sortie. Logique pure sur
-- `data.crime` ; le temps et le hasard viennent de l'appelant.

local Crime = require("./Crime")
local CrimeData = (require :: any)(
	if game ~= nil then script.Parent.Parent.data.CrimeData else "../data/CrimeData"
)
local PrisonData = (require :: any)(
	if game ~= nil then script.Parent.Parent.data.PrisonData else "../data/PrisonData"
)

local Prison = {}

local finite = Crime.finite

-- Peine pour une prime, au niveau donné. Toujours entre `surrenderMin` et `sentenceMax`.
function Prison.sentenceFor(bounty: number, level: number, surrender: boolean?): number
	local hours = (if finite(bounty) then math.max(0, bounty) else 0) / Crime.hourly(level)
	local seconds = math.clamp(
		math.floor(hours * PrisonData.sentencePerHour),
		PrisonData.sentenceMin,
		PrisonData.sentenceMax
	)
	if surrender then
		seconds =
			math.max(PrisonData.surrenderMin, math.floor(seconds * PrisonData.surrenderFactor))
	end
	return seconds
end

-- Met un criminel en prison. La prime s'éteint (elle a été payée, ou le criminel s'est rendu).
-- Renvoie (secondes, prime avant) ou (nil, nil, raison).
function Prison.jail(data: any, how: string): (number?, number?, string?)
	local record = Crime.read(data)
	if record.state ~= "criminel" then
		return nil, nil, "not_criminal"
	end
	if how ~= "capture" and how ~= "reddition" then
		return nil, nil, "invalid"
	end
	local before, owed = record.bounty, record.owed
	local seconds = math.min(
		PrisonData.sentenceMax,
		Prison.sentenceFor(before, record.level, how == "reddition") + owed
	)
	Crime.clear(record)
	record.state = "prison"
	record.sentence, record.sentenceTotal = seconds, seconds
	-- Gardée pour l'évasion : un évadé retrouve sa prime.
	record.owed = before
	Crime.write(data, record)
	return seconds, before, nil
end

local function release(record: any)
	Crime.clear(record)
end

-- Temps de jeu en prison. Renvoie vrai si le joueur vient d'être libéré.
function Prison.tick(data: any, seconds: number): boolean
	local record = Crime.read(data)
	if record.state ~= "prison" then
		return false
	end
	if record.sentence > 0 then
		if not finite(seconds) or seconds <= 0 then
			return false
		end
		local due = record.frac + seconds
		local whole = math.floor(due)
		record.frac = due - whole
		record.sentence = math.max(0, record.sentence - whole)
	end
	local freed = record.sentence == 0
	if freed then
		release(record)
	end
	Crime.write(data, record)
	return freed
end

-- Dernière seconde (Unix) où le prisonnier a été vu. Écrite souvent : le serveur peut s'arrêter à tout moment.
function Prison.stamp(data: any, now: number)
	local record = Crime.read(data)
	if record.state == "prison" and finite(now) and now > 0 then
		record.seenAt = now
		Crime.write(data, record)
	end
end

-- Au retour : le temps passé hors ligne compte dans la peine. Renvoie vrai si le joueur est libéré.
function Prison.absence(data: any, now: number): boolean
	local record = Crime.read(data)
	if record.state ~= "prison" or record.seenAt <= 0 or not finite(now) then
		return false
	end
	local away = math.floor(now - record.seenAt)
	Prison.stamp(data, now)
	return away > 0 and Prison.tick(data, away)
end

-- Une activité en cours, gardée en mémoire par le service.
export type Work = { id: string, startedAt: number }

function Prison.startWork(data: any, id: string, now: number): (Work?, string?)
	if Crime.read(data).state ~= "prison" then
		return nil, "not_prisoner"
	end
	if PrisonData.activities[id] == nil or not finite(now) then
		return nil, "invalid"
	end
	return { id = id, startedAt = now }, nil
end

-- Renvoie (secondes retirées, libéré) ou (nil, false, raison). Trop tôt : rien n'est compté.
function Prison.finishWork(data: any, work: Work?, now: number): (number?, boolean, string?)
	local record = Crime.read(data)
	if record.state ~= "prison" then
		return nil, false, "not_prisoner"
	end
	local activity = work and PrisonData.activities[work.id]
	if work == nil or activity == nil or not finite(now) then
		return nil, false, "invalid"
	end
	if now - work.startedAt < activity.seconds then
		return nil, false, "too_soon"
	end
	-- Le même ouvrage ne paie qu'une fois : le suivant redemande toute la durée.
	work.startedAt = now
	local room = math.floor(record.sentenceTotal * PrisonData.activityMaxShare) - record.worked
	local cut = math.clamp(activity.reduces, 0, math.max(0, room))
	cut = math.min(cut, record.sentence)
	record.worked += cut
	record.sentence -= cut
	local freed = record.sentence == 0
	if freed then
		release(record)
	end
	Crime.write(data, record)
	return cut, freed, nil
end

-- Cellule libre la plus basse : isolement pour les grosses primes. Pleine, la prison partage.
function Prison.assignCell(
	occupied: { [string]: boolean },
	bounty: number,
	level: number,
	userId: number
): string
	local cells = PrisonData.cells
	local isolated = finite(bounty) and bounty >= Crime.hourly(level) * PrisonData.isolationHours
	local first = if isolated then PrisonData.ordinaryCells + 1 else 1
	for step = 0, #cells - 1 do
		local cell = cells[(first - 1 + step) % #cells + 1]
		if not occupied[cell] then
			return cell
		end
	end
	return cells[math.abs(math.floor(userId)) % #cells + 1]
end

export type Escape = {
	stage: number,
	members: { [number]: boolean },
	-- Gestes de l'étape en cours : joueur vers instant.
	pushed: { [number]: number },
	-- Ceux qui ont fait le dernier geste collectif : eux seuls sortent ou sont pris.
	last: { number },
	done: boolean,
}

function Prison.newEscape(): Escape
	return { stage = 1, members = {}, pushed = {}, last = {}, done = false }
end

local function memberCount(escape: Escape): number
	local n = 0
	for _ in escape.members do
		n += 1
	end
	return n
end

-- Un geste d'évasion. Renvoie « waiting » (il manque un complice), « stage » (étape passée), « escaped »,
-- « caught » (la ronde passe, tout est à refaire), ou (nil, raison).
function Prison.escapeStep(
	escape: Escape,
	userId: number,
	data: any,
	stage: string,
	now: number,
	rng: () -> number
): (string?, string?)
	if Crime.read(data).state ~= "prison" then
		return nil, "not_prisoner"
	end
	local rules = PrisonData.escape
	if escape.done or not finite(now) or not finite(userId) then
		return nil, "invalid"
	end
	if rules.stages[escape.stage] ~= stage then
		return nil, "wrong_stage"
	end
	if not escape.members[userId] then
		if escape.stage > 1 or memberCount(escape) >= rules.maxPlayers then
			return nil, "full"
		end
		escape.members[userId] = true
	end
	escape.pushed[userId] = now
	local together = 0
	for _, at in escape.pushed do
		if now - at <= rules.windowSeconds then
			together += 1
		end
	end
	if together < rules.minPlayers then
		return "waiting", nil
	end
	local last: { number } = {}
	for id, at in escape.pushed do
		if now - at <= rules.windowSeconds then
			table.insert(last, id)
		end
	end
	table.sort(last)
	escape.last, escape.pushed = last, {}
	if rng() < rules.catchChance then
		escape.done = true
		return "caught", nil
	end
	escape.stage += 1
	if escape.stage > #rules.stages then
		escape.done = true
		return "escaped", nil
	end
	return "stage", nil
end

-- Pris par la ronde : un peu plus de peine, jamais au-delà du maximum.
function Prison.caught(data: any)
	local record = Crime.read(data)
	if record.state ~= "prison" then
		return
	end
	record.sentence =
		math.min(PrisonData.sentenceMax, record.sentence + PrisonData.escape.caughtSeconds)
	Crime.write(data, record)
end

-- Évadé : de nouveau criminel, avec sa prime (plus un supplément) et le reste de sa peine à purger.
function Prison.escaped(data: any, level: number): boolean
	local record = Crime.read(data)
	if record.state ~= "prison" then
		return false
	end
	local remaining, before = record.sentence, record.owed
	Crime.clear(record)
	record.state = "criminel"
	record.level = math.max(1, if finite(level) then math.floor(level) else record.level)
	local hourly = Crime.hourly(record.level)
	record.bounty = math.min(
		hourly * CrimeData.bountyMaxHours,
		before + math.floor(hourly * PrisonData.escape.bountyHours)
	)
	record.owed = math.min(PrisonData.sentenceMax, remaining)
	Crime.write(data, record)
	return true
end

return Prison
