--!strict
-- Entonnoir de rétention (logique pure) : pour chaque étape du parcours (tutoriel, premier coup,
-- niveau 10, retour le lendemain...), combien de sessions l'atteignent, quel taux de passage depuis
-- l'étape précédente, et en combien de temps (médiane, par tranches).
--
-- Vie privée :
-- - la clé de session est une chaîne OPAQUE fournie par l'appelant (un jeton tiré au hasard à chaque
--   connexion, par exemple). Ne jamais y mettre un UserId ni un nom : ce module ne sait pas les reconnaître ;
-- - seuls des compteurs agrégés sont conservés et sérialisés, jamais un parcours individuel ;
-- - la mémoire des sessions vues est bornée (MAX_SESSIONS, éviction FIFO).
--
-- Limites connues :
-- - une session évincée qui revient est recomptée (le module ne sait plus qu'elle l'a déjà été) ;
--   c'est rare, et l'effet reste faible sur des taux ;
-- - l'ordre des étapes n'est pas imposé : un taux de passage est plafonné à 100 % ;
-- - la médiane est donnée par tranche (borne haute de la tranche qui contient la médiane), pas à la seconde.
--
-- L'horloge est toujours passée en paramètre (secondes Unix). Aucun service Roblox n'est appelé.

local Funnel = {}

export type Aggregate = {
	steps: { string },
	sessions: number,
	reached: { [string]: number },
	gaps: { [string]: { number } },
}

export type Row = {
	step: string,
	reached: number,
	rateFromPrevious: number?,
	medianBucket: number?,
}

export type Funnel = {
	steps: { string },
	indexOf: { [string]: number },
	agg: Aggregate,
	seen: { [string]: { [number]: number } },
	queue: { [number]: string },
	head: number,
	tail: number,
	liveSessions: number,
	record: (self: Funnel, sessionKey: string, step: string, now: number) -> (boolean, string?),
	aggregate: (self: Funnel) -> Aggregate,
	sessionCount: (self: Funnel) -> number,
}

Funnel.MAX_SESSIONS = 5000
Funnel.MAX_KEY_LENGTH = 64
Funnel.MAX_STEPS = 64
-- Chute de plus de 35 % entre deux étapes consécutives : signalée comme goulot d'étranglement.
Funnel.BOTTLENECK_DROP = 0.35

-- Tranches de délai (secondes) entre deux étapes : la dernière n'a pas de borne haute.
local GAP_BOUNDS = { 60, 300, 900, 3600, 14400, 86400 }
local BUCKET_COUNT = #GAP_BOUNDS + 1
Funnel.BUCKET_LABELS =
	{ "≤ 1 min", "≤ 5 min", "≤ 15 min", "≤ 1 h", "≤ 4 h", "≤ 1 jour", "> 1 jour" }

local MAX_STEP_LENGTH = 64
-- Caractères réservés au format sérialisé : ils ne peuvent pas apparaître dans un nom d'étape.
local RESERVED_CHARACTERS = "[|,;]"

local function isFiniteTime(value: any): boolean
	return type(value) == "number" and value == value and value >= 0 and value < math.huge
end

local function isCountValue(value: any): boolean
	return type(value) == "number"
		and value >= 0
		and value < math.huge
		and math.floor(value) == value
end

local function isValidStepName(name: any): boolean
	return type(name) == "string"
		and name ~= ""
		and #name <= MAX_STEP_LENGTH
		and string.find(name, RESERVED_CHARACTERS) == nil
end

local function emptyHistogram(): { number }
	local histogram = {}
	for i = 1, BUCKET_COUNT do
		histogram[i] = 0
	end
	return histogram
end

-- Un agrégat vide porte une entrée pour chaque étape : les formes restent identiques d'un serveur à l'autre,
-- ce qui rend la fusion et la sérialisation simples.
local function emptyAggregate(steps: { string }): Aggregate
	local agg: Aggregate = {
		steps = table.clone(steps),
		sessions = 0,
		reached = {},
		gaps = {},
	}
	for _, name in steps do
		agg.reached[name] = 0
		agg.gaps[name] = emptyHistogram()
	end
	return agg
end

-- Ajoute les compteurs d'une source dans une cible de même liste d'étapes.
local function addInto(target: Aggregate, source: Aggregate)
	target.sessions += source.sessions
	for _, name in target.steps do
		target.reached[name] += source.reached[name] or 0
		local sourceGap = source.gaps[name]
		if sourceGap ~= nil then
			local targetGap = target.gaps[name]
			for bucket = 1, BUCKET_COUNT do
				targetGap[bucket] += sourceGap[bucket] or 0
			end
		end
	end
end

local function copyAggregate(source: Aggregate): Aggregate
	local copy = emptyAggregate(source.steps)
	addInto(copy, source)
	return copy
end

-- Tranche d'un délai en secondes. Un délai négatif ou invalide ne doit jamais arriver ici.
local function bucketOf(seconds: number): number
	for i, bound in GAP_BOUNDS do
		if seconds <= bound then
			return i
		end
	end
	return BUCKET_COUNT
end

-- Tranche qui contient la médiane d'un histogramme, nil s'il est vide.
local function medianBucketOf(histogram: { number }?): number?
	if histogram == nil then
		return nil
	end
	local total = 0
	for _, count in histogram do
		total += count
	end
	if total == 0 then
		return nil
	end
	-- Arrondi vers le haut : avec 3 échantillons, la médiane est le 2e ; avec 2, le 1er.
	local target = math.ceil(total / 2)
	local cumulative = 0
	for bucket, count in histogram do
		cumulative += count
		if cumulative >= target then
			return bucket
		end
	end
	return BUCKET_COUNT
end

-- Délai entre l'étape précédente et `step` : rangé sous l'étape de destination.
local function addGap(agg: Aggregate, step: string, seconds: number)
	local histogram = agg.gaps[step]
	if histogram == nil then
		histogram = emptyHistogram()
		agg.gaps[step] = histogram
	end
	local bucket = bucketOf(seconds)
	histogram[bucket] += 1
end

local function percent(ratio: number): string
	return string.format("%d %%", math.floor(ratio * 100 + 0.5))
end

local function sameSteps(a: { string }, b: { string }): boolean
	if #a ~= #b then
		return false
	end
	for i, name in a do
		if b[i] ~= name then
			return false
		end
	end
	return true
end

-- Crée un entonnoir. `steps` est l'ordre du parcours. Renvoie nil et une raison si la liste est invalide.
function Funnel.new(steps: { string }): (Funnel?, string?)
	if type(steps) ~= "table" or #steps == 0 or #steps > Funnel.MAX_STEPS then
		return nil, "invalidSteps"
	end
	local indexOf: { [string]: number } = {}
	for i, name in steps do
		if not isValidStepName(name) then
			return nil, "invalidStepName"
		end
		if indexOf[name] ~= nil then
			return nil, "duplicateStep"
		end
		indexOf[name] = i
	end
	local funnel = {
		steps = table.clone(steps),
		indexOf = indexOf,
		agg = emptyAggregate(steps),
		seen = {},
		queue = {},
		head = 1,
		tail = 1,
		liveSessions = 0,
		record = Funnel.record,
		aggregate = Funnel.aggregate,
		sessionCount = Funnel.sessionCount,
	}
	return (funnel :: any) :: Funnel, nil
end

-- Liste des étapes par défaut. `tutorialStepCount` est le nombre d'étapes de TutorialData
-- (l'appelant le fournit, ce qui garde ce module pur). Une valeur invalide donne zéro étape de tutoriel.
function Funnel.defaultSteps(tutorialStepCount: number): { string }
	local steps = { "joined", "characterCreated" }
	local count = 0
	if isCountValue(tutorialStepCount) then
		count = tutorialStepCount
	end
	for n = 1, count do
		table.insert(steps, "tutorialStep:" .. n)
	end
	for _, name in
		{ "firstKill", "firstCraft", "level5", "level10", "reachedAureval", "day2Return" }
	do
		table.insert(steps, name)
	end
	return steps
end

-- Éviction FIFO : quand la mémoire des sessions est pleine, la plus ancienne est oubliée.
-- Ses compteurs restent dans l'agrégat ; seule la mémoire « déjà compté » disparaît.
local function admitSession(self: Funnel, sessionKey: string)
	if self.liveSessions >= Funnel.MAX_SESSIONS then
		local oldest = self.queue[self.head]
		self.queue[self.head] = nil
		self.head += 1
		if oldest ~= nil then
			self.seen[oldest] = nil
		end
		self.liveSessions -= 1
	end
	self.queue[self.tail] = sessionKey
	self.tail += 1
	self.liveSessions += 1
end

-- Enregistre qu'une session a atteint une étape à l'instant `now`. Une étape n'est comptée qu'une
-- fois par session. Renvoie true si l'étape vient d'être comptée, sinon false et la raison.
function Funnel.record(
	self: Funnel,
	sessionKey: string,
	step: string,
	now: number
): (boolean, string?)
	if type(sessionKey) ~= "string" or sessionKey == "" or #sessionKey > Funnel.MAX_KEY_LENGTH then
		return false, "invalidKey"
	end
	local index = self.indexOf[step]
	if index == nil then
		return false, "unknownStep"
	end
	if not isFiniteTime(now) then
		return false, "invalidTime"
	end

	local times = self.seen[sessionKey]
	if times == nil then
		admitSession(self, sessionKey)
		times = {}
		self.seen[sessionKey] = times
		self.agg.sessions += 1
	end
	if times[index] ~= nil then
		return false, "alreadyCounted"
	end
	times[index] = now
	self.agg.reached[step] += 1

	-- Un délai est compté une seule fois par paire d'étapes consécutives : au moment où la seconde
	-- de la paire est atteinte, la première l'est déjà. Un délai négatif (ordre inversé) est ignoré.
	local previous = times[index - 1]
	if index > 1 and previous ~= nil and now >= previous then
		addGap(self.agg, step, now - previous)
	end
	local following = times[index + 1]
	if following ~= nil and following >= now then
		addGap(self.agg, self.steps[index + 1], following - now)
	end
	return true, nil
end

-- Copie de l'agrégat courant (pour que l'appelant ne puisse pas le modifier).
function Funnel.aggregate(self: Funnel): Aggregate
	return copyAggregate(self.agg)
end

function Funnel.sessionCount(self: Funnel): number
	return self.liveSessions
end

-- Lignes par étape : nombre de sessions, taux de passage depuis l'étape précédente, tranche médiane du délai.
function Funnel.summarize(agg: Aggregate): { Row }
	local rows: { Row } = {}
	local previousCount: number? = nil
	for i, name in agg.steps do
		local reached = agg.reached[name] or 0
		local rate: number? = nil
		if i > 1 and previousCount ~= nil and previousCount > 0 then
			rate = math.min(1, reached / previousCount)
		end
		local medianBucket: number? = nil
		if i > 1 then
			medianBucket = medianBucketOf(agg.gaps[name])
		end
		table.insert(rows, {
			step = name,
			reached = reached,
			rateFromPrevious = rate,
			medianBucket = medianBucket,
		})
		previousCount = reached
	end
	return rows
end

-- Rapport texte en français, un bloc par étape, avec les goulots d'étranglement signalés.
function Funnel.report(agg: Aggregate): { string }
	if agg.sessions == 0 then
		return { "Aucune session enregistrée pour cet entonnoir." }
	end
	local lines = { string.format("Entonnoir : %d session(s) suivie(s).", agg.sessions) }
	local rows = Funnel.summarize(agg)
	local base = rows[1].reached
	for i, row in rows do
		local share = if base > 0 then percent(row.reached / base) else percent(0)
		table.insert(
			lines,
			string.format("%d. %s : %d sessions (%s de l'entrée)", i, row.step, row.reached, share)
		)
		if i > 1 then
			local rate = row.rateFromPrevious
			if rate == nil then
				table.insert(
					lines,
					"   passage depuis l'étape précédente : inconnu (aucune session à l'étape précédente)"
				)
			else
				local delay = if row.medianBucket ~= nil
					then Funnel.BUCKET_LABELS[row.medianBucket]
					else "inconnu"
				table.insert(
					lines,
					string.format(
						"   passage depuis l'étape précédente : %s, délai médian %s",
						percent(rate),
						delay
					)
				)
				local drop = 1 - rate
				if drop > Funnel.BOTTLENECK_DROP then
					table.insert(
						lines,
						string.format(
							"   GOULOT : chute de %s entre « %s » et « %s »",
							percent(drop),
							rows[i - 1].step,
							row.step
						)
					)
				end
			end
		end
	end
	return lines
end

-- Fusionne les agrégats de plusieurs serveurs. Refusé si les listes d'étapes ne sont pas identiques.
function Funnel.merge(a: Aggregate, b: Aggregate): (Aggregate?, string?)
	if type(a) ~= "table" or type(b) ~= "table" then
		return nil, "invalidAggregate"
	end
	if not sameSteps(a.steps, b.steps) then
		return nil, "stepsMismatch"
	end
	local result = emptyAggregate(a.steps)
	addInto(result, a)
	addInto(result, b)
	return result, nil
end

-- Forme texte compacte : « F1|étapes|sessions|étape:compteur,histogramme;... ».
-- Un entonnoir de 22 étapes reste sous 4 Ko, même avec des compteurs élevés (vérifié par test).
function Funnel.serialize(agg: Aggregate): string
	local segments = {}
	for _, name in agg.steps do
		local counts = {}
		for _, count in agg.gaps[name] or emptyHistogram() do
			table.insert(counts, tostring(count))
		end
		table.insert(segments, tostring(agg.reached[name] or 0) .. ":" .. table.concat(counts, ","))
	end
	return "F1|"
		.. table.concat(agg.steps, ",")
		.. "|"
		.. tostring(agg.sessions)
		.. "|"
		.. table.concat(segments, ";")
end

-- Lit une forme sérialisée. Renvoie nil et une raison si elle est mal formée (rien n'est deviné).
function Funnel.deserialize(text: string): (Aggregate?, string?)
	if type(text) ~= "string" then
		return nil, "invalidText"
	end
	local parts = string.split(text, "|")
	if #parts ~= 4 or parts[1] ~= "F1" then
		return nil, "invalidFormat"
	end
	local steps = string.split(parts[2], ",")
	if #steps == 0 or #steps > Funnel.MAX_STEPS then
		return nil, "invalidSteps"
	end
	local known: { [string]: boolean } = {}
	for _, name in steps do
		if not isValidStepName(name) or known[name] then
			return nil, "invalidStepName"
		end
		known[name] = true
	end
	local sessions = tonumber(parts[3])
	if not isCountValue(sessions) then
		return nil, "invalidFormat"
	end
	local segments = string.split(parts[4], ";")
	if #segments ~= #steps then
		return nil, "invalidFormat"
	end

	local agg = emptyAggregate(steps)
	agg.sessions = sessions :: number
	for i, name in steps do
		local reachedText, countsText = string.match(segments[i], "^(%d+):([%d,]+)$")
		if reachedText == nil or countsText == nil then
			return nil, "invalidFormat"
		end
		local counts = string.split(countsText, ",")
		if #counts ~= BUCKET_COUNT then
			return nil, "invalidFormat"
		end
		local histogram = agg.gaps[name]
		for bucket, rawCount in counts do
			local value = tonumber(rawCount)
			if not isCountValue(value) then
				return nil, "invalidFormat"
			end
			histogram[bucket] = value :: number
		end
		agg.reached[name] = tonumber(reachedText) :: number
	end
	return agg, nil
end

return Funnel
