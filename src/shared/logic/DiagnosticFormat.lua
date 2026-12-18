--!strict
-- Mise en forme des lignes de diagnostic pour un petit écran (logique pure, sans service Roblox).
-- Le même module alimente l'overlay à l'écran et le texte copié. Les entrées sont traitées comme des
-- données peu fiables : une valeur absente ou d'un mauvais type ne fait jamais échouer une fonction,
-- elle prend une valeur de repli lisible (« ? », « <message non textuel> »).

local DiagnosticFormat = {}

export type Style = {
	key: string,
	tag: string,
	rgb: { number },
}

-- Ligne déjà normalisée, telle que renvoyée par dedupe().
export type Summary = {
	level: string,
	message: string,
	time: number?,
	count: number,
}

export type GestureState = {
	taps: { number },
}

-- Geste de bascule : appuis dans le coin supérieur gauche, sur une fenêtre glissante.
-- 80 px couvrent le bouton de menu tactile sans gêner le centre de l'écran.
DiagnosticFormat.CORNER_SIZE = 80
DiagnosticFormat.GESTURE_WINDOW = 2
-- Sur téléphone, quatre appuis suffisent ; à la souris, cinq évitent un clic involontaire.
DiagnosticFormat.TOUCH_TAPS = 4
DiagnosticFormat.MOUSE_CLICKS = 5

local SEPARATOR = " · "
local ELLIPSIS = "…"
local UNKNOWN = "?"
local DEFAULT_MAX_CHARS = 60
local MIN_MAX_CHARS = 1
local MAX_MAX_CHARS = 400
local ZONE_MAX_CHARS = 24
local QUALITY_MAX_CHARS = 16
local MIN_TAPS = 1
local MAX_TAPS = 10
local EMPTY_MESSAGE = "<message vide>"
local NON_TEXT_MESSAGE = "<message non textuel>"

-- Codes d'un niveau : [E] erreur, [W] avertissement, [I] information. Les noms des événements
-- Roblox (Error, Warning, Info) et leur forme en minuscules sont acceptés aussi.
local LEVEL_CODES: { [string]: string } = {
	E = "E",
	W = "W",
	I = "I",
	Error = "E",
	Warning = "W",
	Info = "I",
	error = "E",
	warning = "W",
	info = "I",
}

-- Couleurs logiques : l'interface les convertit en Color3. Pensées pour un fond sombre.
local STYLES: { [string]: Style } = {
	E = { key = "error", tag = "[E]", rgb = { 240, 110, 100 } },
	W = { key = "warning", tag = "[W]", rgb = { 240, 190, 90 } },
	I = { key = "info", tag = "[I]", rgb = { 200, 210, 220 } },
}

local function isFiniteNumber(value: any): boolean
	return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

-- Nombre de caractères (et non d'octets) : un « é » compte pour un.
local function charCount(text: string): number
	return utf8.len(text) or #text
end

-- Tronque à maxChars caractères, « … » compris : le résultat ne dépasse jamais maxChars.
local function truncate(text: string, maxChars: number): string
	if maxChars < 1 then
		return ""
	end
	local length = utf8.len(text)
	if length == nil then
		-- UTF-8 invalide : on compte en octets, ce qui majore le nombre de caractères. Le résultat reste
		-- donc dans la limite, au prix d'une coupe plus grossière.
		if #text <= maxChars then
			return text
		end
		return string.sub(text, 1, maxChars - 1) .. ELLIPSIS
	end
	if length <= maxChars then
		return text
	end
	-- Le premier caractère retiré est le maxChars-ième : on garde les maxChars-1 qui précèdent.
	local cut = utf8.offset(text, maxChars) :: number
	return string.sub(text, 1, cut - 1) .. ELLIPSIS
end

local function clampLimit(maxChars: any): number
	if not isFiniteNumber(maxChars) then
		return DEFAULT_MAX_CHARS
	end
	return math.clamp(math.floor(maxChars), MIN_MAX_CHARS, MAX_MAX_CHARS)
end

-- Texte d'un message sur une seule ligne. Un retour à la ligne devient « / », pour qu'une erreur
-- multiligne reste lisible dans une liste.
local function messageOf(value: any): string
	if type(value) == "string" then
		local text = string.gsub(value, "[\r\n]+", " / ")
		if text == "" then
			return EMPTY_MESSAGE
		end
		return text
	end
	if isFiniteNumber(value) then
		return tostring(value)
	end
	return NON_TEXT_MESSAGE
end

local function countOf(value: any): number
	if isFiniteNumber(value) and value >= 1 then
		return math.floor(value)
	end
	return 1
end

-- Garde, dans l'ordre, les seules entrées qui sont des tables. Une liste absente donne une liste vide.
local function validEntries(entries: any): { any }
	local valid: { any } = {}
	if type(entries) ~= "table" then
		return valid
	end
	for _, item in ipairs(entries) do
		if type(item) == "table" then
			table.insert(valid, item)
		end
	end
	return valid
end

-- Arrondi à l'entier le plus proche, sans .0 à l'affichage.
local function roundInt(value: number): number
	return math.floor(value + 0.5)
end

-- Vrai si le nombre est une valeur mesurée (fini et positif ou nul).
local function isMeasure(value: any): boolean
	return isFiniteNumber(value) and value >= 0
end

-- Renvoie le code de niveau (« E », « W » ou « I »). Un niveau inconnu devient « I ».
function DiagnosticFormat.normalizeLevel(level: any): string
	if type(level) ~= "string" then
		return "I"
	end
	return LEVEL_CODES[level] or "I"
end

-- Style d'un niveau : clé logique, étiquette et couleur RGB sur 0 à 255. Renvoie une copie.
function DiagnosticFormat.levelStyle(level: any): Style
	local style = STYLES[DiagnosticFormat.normalizeLevel(level)]
	return {
		key = style.key,
		tag = style.tag,
		rgb = { style.rgb[1], style.rgb[2], style.rgb[3] },
	}
end

-- Âge lisible depuis `time` : « 12 s », « 3 min », « 2 h ». Nil si l'une des deux horloges est invalide.
-- Une horloge qui recule donne « 0 s » plutôt qu'un âge négatif.
function DiagnosticFormat.age(time: any, now: any): string?
	if not isFiniteNumber(time) or not isFiniteNumber(now) then
		return nil
	end
	local seconds = math.max(0, now - time)
	if seconds < 60 then
		return `{math.floor(seconds)} s`
	end
	if seconds < 3600 then
		return `{math.floor(seconds / 60)} min`
	end
	return `{math.floor(seconds / 3600)} h`
end

-- Une ligne : « [E] 12 s message », suivie de « ×14 » si l'erreur s'est répétée. Sans `now`, la ligne
-- n'a pas d'horodatage. Le message est tronqué pour que la ligne tienne en maxChars caractères.
function DiagnosticFormat.line(entry: any, maxChars: any, now: any?): string
	local limit = clampLimit(maxChars)
	local source: any = if type(entry) == "table" then entry else {}

	local prefix = DiagnosticFormat.levelStyle(source.level).tag .. " "
	local age = DiagnosticFormat.age(source.time, now)
	if age ~= nil then
		prefix = prefix .. age .. " "
	end

	local suffix = ""
	local count = countOf(source.count)
	if count > 1 then
		suffix = " ×" .. tostring(count)
	end

	local message = messageOf(source.message)
	local budget = limit - charCount(prefix) - charCount(suffix)
	if budget < 1 then
		-- Pas de place pour le message : on garde le début de la ligne, le plus utile.
		return truncate(prefix .. message .. suffix, limit)
	end
	return prefix .. truncate(message, budget) .. suffix
end

-- En-tête : « 31 fps · 412 Mo · bas · Aureval · 120,4,-310 ». Chaque champ absent ou invalide
-- devient « ? ». `stats` attend : fps, memoryMb, quality, zone, position = { x, y, z }.
function DiagnosticFormat.header(stats: any): string
	local source: any = if type(stats) == "table" then stats else {}

	local fps = if isMeasure(source.fps) then `{roundInt(source.fps)} fps` else `{UNKNOWN} fps`

	local memory = if isMeasure(source.memoryMb)
		then `{roundInt(source.memoryMb)} Mo`
		else `{UNKNOWN} Mo`

	local quality = UNKNOWN
	if type(source.quality) == "string" and source.quality ~= "" then
		quality = truncate(source.quality, QUALITY_MAX_CHARS)
	end

	local zone = UNKNOWN
	if type(source.zone) == "string" and source.zone ~= "" then
		zone = truncate(string.gsub(source.zone, "[\r\n]+", " "), ZONE_MAX_CHARS)
	end

	local position = UNKNOWN
	local point: any = source.position
	if type(point) == "table" then
		local x, y, z = point.x, point.y, point.z
		if isFiniteNumber(x) and isFiniteNumber(y) and isFiniteNumber(z) then
			position = `{roundInt(x)},{roundInt(y)},{roundInt(z)}`
		end
	end

	return table.concat({ fps, memory, quality, zone, position }, SEPARATOR)
end

-- Regroupe les messages identiques (même niveau, même texte) en une seule ligne, avec le total de leurs
-- occurrences. L'ordre de la première apparition est conservé ; l'horodatage est le plus récent.
-- Renvoie de nouvelles tables : l'entrée d'origine n'est jamais modifiée.
function DiagnosticFormat.dedupe(entries: any): { Summary }
	local result: { Summary } = {}
	local indexByKey: { [string]: number } = {}
	for _, item in validEntries(entries) do
		local level = DiagnosticFormat.normalizeLevel(item.level)
		local message = messageOf(item.message)
		local key = level .. "|" .. message
		local count = countOf(item.count)
		local time: number? = if isFiniteNumber(item.time) then item.time else nil

		local index = indexByKey[key]
		if index == nil then
			table.insert(result, { level = level, message = message, time = time, count = count })
			indexByKey[key] = #result
		else
			local existing = result[index]
			existing.count += count
			if time ~= nil and (existing.time == nil or time > existing.time) then
				existing.time = time
			end
		end
	end
	return result
end

-- Les `n` dernières entrées, dans leur ordre d'origine (les plus récentes à la fin). Un `n` invalide
-- ou nul donne une liste vide ; un `n` trop grand donne toute la liste.
function DiagnosticFormat.lastN(entries: any, n: any): { any }
	local valid = validEntries(entries)
	local wanted = if isFiniteNumber(n) then math.floor(math.max(0, n)) else 0
	local first = math.max(1, #valid - wanted + 1)
	local result: { any } = {}
	for index = first, #valid do
		table.insert(result, valid[index])
	end
	return result
end

local function readPoint(point: any): (number?, number?)
	if type(point) ~= "table" and type(point) ~= "userdata" then
		return nil, nil
	end
	-- Un objet Roblox qui n'a pas de champ X ou Y lève une erreur à la lecture : on la rattrape.
	local ok, x, y = pcall(function()
		return point.X, point.Y
	end)
	if not ok or not isFiniteNumber(x) or not isFiniteNumber(y) then
		return nil, nil
	end
	return x, y
end

local function clampTaps(requiredTaps: any): number
	if not isFiniteNumber(requiredTaps) then
		return DiagnosticFormat.TOUCH_TAPS
	end
	return math.clamp(math.floor(requiredTaps), MIN_TAPS, MAX_TAPS)
end

-- Détecte le geste qui affiche ou masque l'overlay : `requiredTaps` appuis (4 par défaut) dans le coin
-- supérieur gauche (80 × 80 px), tous survenus dans les 2 dernières secondes. Un appui hors du coin
-- remet le compte à zéro, pour qu'un geste ne soit compté que s'il est continu.
-- Renvoie (nouvel état, vrai si le geste vient d'aboutir). Les entrées invalides ne lèvent jamais d'erreur.
function DiagnosticFormat.toggleGesture(
	state: any,
	touchPosition: any,
	now: any,
	requiredTaps: any?
): (GestureState, boolean)
	local required = clampTaps(requiredTaps)
	local x, y = readPoint(touchPosition)
	if x == nil or y == nil or x < 0 or y < 0 then
		return { taps = {} }, false
	end
	if x >= DiagnosticFormat.CORNER_SIZE or y >= DiagnosticFormat.CORNER_SIZE then
		return { taps = {} }, false
	end
	if not isFiniteNumber(now) then
		return { taps = {} }, false
	end

	local previous: { number } = {}
	if type(state) == "table" and type(state.taps) == "table" then
		for _, tapTime in ipairs(state.taps) do
			if isFiniteNumber(tapTime) then
				table.insert(previous, tapTime)
			end
		end
	end

	-- Fenêtre glissante : un appui plus ancien que la fenêtre, ou postérieur à « now » (horloge
	-- revenue en arrière), ne compte plus.
	local recent: { number } = {}
	for _, tapTime in previous do
		if tapTime <= now and now - tapTime < DiagnosticFormat.GESTURE_WINDOW then
			table.insert(recent, tapTime)
		end
	end
	table.insert(recent, now)

	if #recent >= required then
		return { taps = {} }, true
	end
	return { taps = recent }, false
end

return DiagnosticFormat
