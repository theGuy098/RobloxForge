--!strict
-- Commandes d'administration : analyse stricte d'une ligne de commande, droits par UserId et journal.
-- Logique pure : rien n'est exécuté. `parse` ne fait que lire une liste de mots fermée, il n'y a
-- aucune évaluation de code ; un argument qui ne correspond pas exactement à son format est refusé.
--
-- Droits (fondés sur AdminPolicy, jamais sur un nom) :
--  * administrateur : toutes les commandes ;
--  * modérateur (liste `moderatorIds` facultative) : `kick` et `mute` seulement.
--
-- Format : `/commande arg1 arg2 [texte libre]`. Un texte libre (raison, annonce) est gardé tel quel,
-- sans contrôle, et borné en longueur.

local AdminPolicy = require("./AdminPolicy")

export type Parsed = {
	name: string,
	args: { [string]: any },
}

-- Configuration des droits : celle d'AdminPolicy, plus les modérateurs (facultatif).
export type Policy = {
	userIds: { number },
	studioOnlyDebug: boolean,
	moderatorIds: { number }?,
}

type Words = { string }
type Starts = { number }
type Parser = (words: Words, starts: Starts, body: string) -> ({ [string]: any }?, string?)

local AdminCommands = {}

-- Bornes des arguments. Les coordonnées couvrent largement la carte (plateau de 120 studs, monde
-- de quelques milliers de studs) ; une valeur hors de ces bornes est une erreur de frappe ou un abus.
local MAX_INPUT_LENGTH = 300
local WORLD_LIMIT = 5000
local MAX_LEVEL = 100
local MAX_ITEM_COUNT = 999
local MAX_REASON_LENGTH = 120
local MAX_ANNOUNCE_LENGTH = 200
local MAX_NUMBER_LENGTH = 10

-- Durées de sanction, en secondes : une minute au minimum, un an au plus pour un ban, sept jours pour un mute.
local BAN_MIN_SECONDS = 60
local BAN_MAX_SECONDS = 365 * 86400
local MUTE_MIN_SECONDS = 60
local MUTE_MAX_SECONDS = 7 * 86400
local DURATION_UNITS = { m = 60, h = 3600, d = 86400 }

-- Format d'aide affiché en cas d'erreur d'usage : une entrée par commande reconnue.
local USAGE: { [string]: string } = {
	tp = "/tp <x> <y> <z>",
	give = "/give <objet> <quantité>",
	kick = "/kick <joueur> [raison]",
	ban = "/ban <joueur> <durée|perm> [raison]",
	mute = "/mute <joueur> <durée> [raison]",
	announce = "/announce <texte>",
	heal = "/heal [joueur]",
	setlevel = "/setlevel <joueur> <niveau>",
	spawn = "/spawn <monstre>",
}

-- Commandes ouvertes aux modérateurs ; toutes les autres sont réservées aux administrateurs.
local MODERATOR_COMMANDS: { [string]: boolean } = {
	kick = true,
	mute = true,
}

AdminCommands.USAGE = USAGE

local function isFiniteNumber(value: any): boolean
	return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

-- Nom de joueur Roblox : 3 à 20 caractères alphanumériques ou soulignés.
local function isPlayerName(text: string): boolean
	return #text >= 3 and #text <= 20 and string.find(text, "^[A-Za-z0-9_]+$") ~= nil
end

-- Identifiant d'objet ou de monstre : minuscules, chiffres et soulignés, commençant par une lettre.
local function isIdentifier(text: string): boolean
	return #text >= 2 and #text <= 40 and string.find(text, "^[a-z][a-z0-9_]*$") ~= nil
end

-- Entier signé dans [min ; max]. Le format est vérifié avant la conversion : pas de notation
-- scientifique, pas d'espace, pas d'hexadécimal.
local function parseInteger(text: string, min: number, max: number): (number?, string?)
	if #text > MAX_NUMBER_LENGTH or string.find(text, "^%-?%d+$") == nil then
		return nil, "invalid_number"
	end
	local value = tonumber(text)
	if value == nil or not isFiniteNumber(value) then
		return nil, "invalid_number"
	end
	if value < min or value > max then
		return nil, "out_of_range"
	end
	return value, nil
end

-- Coordonnée décimale signée, bornée par ±WORLD_LIMIT.
local function parseCoordinate(text: string): (number?, string?)
	if #text > MAX_NUMBER_LENGTH or string.find(text, "^%-?%d+%.?%d*$") == nil then
		return nil, "invalid_number"
	end
	local value = tonumber(text)
	if value == nil or not isFiniteNumber(value) then
		return nil, "invalid_number"
	end
	if math.abs(value) > WORLD_LIMIT then
		return nil, "out_of_range"
	end
	return value, nil
end

-- Durée de sanction : « 30m », « 2h », « 7d » ou « perm » si `allowPermanent`. Renvoie
-- (secondes, permanent, erreur). Une durée est toujours un entier positif suivi d'une seule unité.
function AdminCommands.parseDuration(
	text: string,
	minSeconds: number,
	maxSeconds: number,
	allowPermanent: boolean
): (number?, boolean?, string?)
	if text == "perm" then
		if allowPermanent then
			return nil, true, nil
		end
		return nil, nil, "permanent_not_allowed"
	end
	local digits, unit = string.match(text, "^(%d+)([mhd])$")
	if digits == nil or unit == nil or #digits > 6 then
		return nil, nil, "invalid_duration"
	end
	local seconds = tonumber(digits) * DURATION_UNITS[unit]
	if seconds < minSeconds or seconds > maxSeconds then
		return nil, nil, "duration_out_of_range"
	end
	return seconds, false, nil
end

-- Nombre d'arguments (mots après la commande) : exactement ou dans un intervalle.
local function arity(words: Words, min: number, max: number?): string?
	local count = #words - 1
	if count < min then
		return "missing_argument"
	end
	if max ~= nil and count > max then
		return "too_many_arguments"
	end
	return nil
end

-- Texte libre à partir du mot `index`, sans espaces superflus. nil si absent ou vide.
local function freeText(
	body: string,
	starts: Starts,
	index: number,
	maxLength: number
): (string?, string?)
	local first = starts[index]
	if first == nil then
		return nil, nil
	end
	local text = string.match(string.sub(body, first), "^(.-)%s*$") or ""
	if text == "" then
		return nil, nil
	end
	if #text > maxLength then
		return nil, "too_long"
	end
	return text, nil
end

local PARSERS: { [string]: Parser } = {}

PARSERS.tp = function(words)
	local err = arity(words, 3, 3)
	if err then
		return nil, err
	end
	local x, errX = parseCoordinate(words[2])
	if x == nil then
		return nil, errX
	end
	local y, errY = parseCoordinate(words[3])
	if y == nil then
		return nil, errY
	end
	local z, errZ = parseCoordinate(words[4])
	if z == nil then
		return nil, errZ
	end
	return { x = x, y = y, z = z }, nil
end

PARSERS.give = function(words)
	local err = arity(words, 2, 2)
	if err then
		return nil, err
	end
	if not isIdentifier(words[2]) then
		return nil, "invalid_identifier"
	end
	local count, errCount = parseInteger(words[3], 1, MAX_ITEM_COUNT)
	if count == nil then
		return nil, errCount
	end
	return { item = words[2], count = count }, nil
end

PARSERS.kick = function(words, starts, body)
	local err = arity(words, 1, nil)
	if err then
		return nil, err
	end
	if not isPlayerName(words[2]) then
		return nil, "invalid_player"
	end
	local reason, errReason = freeText(body, starts, 3, MAX_REASON_LENGTH)
	if errReason then
		return nil, errReason
	end
	return { player = words[2], reason = reason }, nil
end

PARSERS.ban = function(words, starts, body)
	local err = arity(words, 2, nil)
	if err then
		return nil, err
	end
	if not isPlayerName(words[2]) then
		return nil, "invalid_player"
	end
	local seconds, permanent, errDuration =
		AdminCommands.parseDuration(words[3], BAN_MIN_SECONDS, BAN_MAX_SECONDS, true)
	if errDuration then
		return nil, errDuration
	end
	local reason, errReason = freeText(body, starts, 4, MAX_REASON_LENGTH)
	if errReason then
		return nil, errReason
	end
	return { player = words[2], seconds = seconds, permanent = permanent, reason = reason }, nil
end

PARSERS.mute = function(words, starts, body)
	local err = arity(words, 2, nil)
	if err then
		return nil, err
	end
	if not isPlayerName(words[2]) then
		return nil, "invalid_player"
	end
	-- Un mute ne peut pas être permanent : il se lève à la fin de la sanction.
	local seconds, _, errDuration =
		AdminCommands.parseDuration(words[3], MUTE_MIN_SECONDS, MUTE_MAX_SECONDS, false)
	if errDuration then
		return nil, errDuration
	end
	local reason, errReason = freeText(body, starts, 4, MAX_REASON_LENGTH)
	if errReason then
		return nil, errReason
	end
	return { player = words[2], seconds = seconds, reason = reason }, nil
end

PARSERS.announce = function(words, starts, body)
	local err = arity(words, 1, nil)
	if err then
		return nil, err
	end
	local text, errText = freeText(body, starts, 2, MAX_ANNOUNCE_LENGTH)
	if errText then
		return nil, errText
	end
	if text == nil then
		return nil, "missing_argument"
	end
	return { text = text }, nil
end

PARSERS.heal = function(words)
	local err = arity(words, 0, 1)
	if err then
		return nil, err
	end
	if words[2] ~= nil and not isPlayerName(words[2]) then
		return nil, "invalid_player"
	end
	return { player = words[2] }, nil
end

PARSERS.setlevel = function(words)
	local err = arity(words, 2, 2)
	if err then
		return nil, err
	end
	if not isPlayerName(words[2]) then
		return nil, "invalid_player"
	end
	local level, errLevel = parseInteger(words[3], 1, MAX_LEVEL)
	if level == nil then
		return nil, errLevel
	end
	return { player = words[2], level = level }, nil
end

PARSERS.spawn = function(words)
	local err = arity(words, 1, 1)
	if err then
		return nil, err
	end
	if not isIdentifier(words[2]) then
		return nil, "invalid_identifier"
	end
	return { monster = words[2] }, nil
end

-- Analyse une ligne saisie. Renvoie ({ name, args }, nil) ou (nil, code d'erreur).
-- Les codes sont stables et lisibles : `unknown_command`, `missing_argument`, `invalid_player`, etc.
function AdminCommands.parse(text: any): (Parsed?, string?)
	if type(text) ~= "string" then
		return nil, "invalid_input"
	end
	if #text > MAX_INPUT_LENGTH then
		return nil, "too_long"
	end
	local trimmed = string.match(text, "^%s*(.-)%s*$") or ""
	if string.sub(trimmed, 1, 1) ~= "/" then
		return nil, "not_a_command"
	end
	local body = string.sub(trimmed, 2)
	-- Les espaces (tabulations comprises) sont permis ; tout autre caractère de contrôle ne l'est pas.
	if string.find(string.gsub(body, "%s", " "), "%c") then
		return nil, "invalid_text"
	end

	local words: Words = {}
	local starts: Starts = {}
	local position = 1
	while true do
		local first, last = string.find(body, "%S+", position)
		if first == nil or last == nil then
			break
		end
		table.insert(words, string.sub(body, first, last))
		table.insert(starts, first)
		position = last + 1
	end
	if #words == 0 then
		return nil, "unknown_command"
	end

	local name = string.lower(words[1])
	local parser = PARSERS[name]
	if parser == nil then
		return nil, "unknown_command"
	end
	local args, err = parser(words, starts, body)
	if args == nil then
		return nil, err or "invalid_input"
	end
	return { name = name, args = args }, nil
end

-- Droits de la commande pour un UserId. Renvoie (vrai, nil) ou (faux, raison).
-- Un nom de compte ne donne jamais de droit ; un identifiant absurde est refusé.
function AdminCommands.authorize(userId: any, command: any, policy: Policy?): (boolean, string?)
	local name: any = command
	if type(command) == "table" then
		name = command.name
	end
	if type(name) ~= "string" or USAGE[name] == nil then
		return false, "unknown_command"
	end
	if not AdminPolicy.isUserId(userId) then
		return false, "invalid_user"
	end
	if AdminPolicy.isAdmin(userId, policy :: any) then
		return true, nil
	end
	if MODERATOR_COMMANDS[name] and policy ~= nil and policy.moderatorIds ~= nil then
		for _, moderatorId in policy.moderatorIds do
			if moderatorId == userId and AdminPolicy.isUserId(moderatorId) then
				return true, nil
			end
		end
	end
	return false, "not_authorized"
end

-- Valeur d'argument rendue lisible et stable pour le journal (clés triées, chaînes entre guillemets).
local function render(value: any): string
	if type(value) == "string" then
		return '"' .. string.gsub(value, '"', "'") .. '"'
	end
	if type(value) == "number" then
		return string.format("%g", value)
	end
	return tostring(value)
end

-- Ligne de journal d'une action admin. `timestamp` est fourni par l'appelant (os.time) pour rester
-- pur. Tout argument inattendu est accepté sans erreur : la journalisation ne doit jamais casser une action.
function AdminCommands.auditLine(
	actorId: any,
	command: any,
	outcome: string,
	timestamp: number
): string
	local name = "inconnue"
	local args: { [string]: any } = {}
	if type(command) == "table" then
		if type(command.name) == "string" then
			name = command.name
		end
		if type(command.args) == "table" then
			args = command.args
		end
	elseif type(command) == "string" then
		name = command
	end

	local keys = {}
	for key in args do
		table.insert(keys, key)
	end
	table.sort(keys)
	local pairsText = {}
	for _, key in keys do
		table.insert(pairsText, key .. "=" .. render(args[key]))
	end

	local when = if isFiniteNumber(timestamp)
		then string.format("%d", math.floor(timestamp))
		else "?"
	local actor = if AdminPolicy.isUserId(actorId) then string.format("%d", actorId) else "?"
	return string.format(
		"[admin] t=%s acteur=%s commande=%s %s resultat=%s",
		when,
		actor,
		name,
		table.concat(pairsText, " "),
		if type(outcome) == "string" then outcome else "inconnu"
	)
end

return AdminCommands
