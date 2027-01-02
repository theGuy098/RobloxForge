--!strict
-- Ce dont un objet se souvient (PD §15.5) : au plus 12 lignes CODÉES, jamais de texte libre. Une ligne
-- s'écrit « code|jour|argument|argument » ; le texte affiché vient de textes/Atelier selon la langue.
-- Quand l'histoire est pleine, les lignes les moins marquantes (puis les plus anciennes) s'effacent.
-- Logique pure : le jour (jour UTC entier) est passé par l'appelant.

local DataSchema = require("./DataSchema")

local ItemHistory = {}

-- Codes admis et leur importance.
ItemHistory.WEIGHTS = {
	forge = 100, -- fabriqué : artisan, lieu
	nom = 90, -- nommé : nom donné
	grave = 88, -- souvenir gravé : identifiant de formule (logic/ReserveGravure)
	herite = 85, -- ligne héritée d'un objet fondu : artisan d'origine
	boss = 80, -- a vaincu un boss : identifiant du boss, taille du groupe
	donjon = 70,
	main = 50, -- a changé de main : lieu
	ameliore = 40, -- niveau atteint, artisan
	fele = 35,
	brise = 30,
	repare = 10, -- artisan : une seule ligne de réparation est gardée
} :: { [string]: number }

export type Line = { code: string, day: number, args: { string } }

local MAX_BYTES = DataSchema.LIMITS.historyLineBytes

-- Argument sans séparateur ni caractère de contrôle.
local function clean(value: any): string
	return (string.gsub(tostring(value), "[|%c]", ""))
end

-- Coupe à `max` octets sans couper un caractère UTF-8 en deux.
local function cut(text: string, max: number): string
	if #text <= max then
		return text
	end
	local stop = max
	while stop > 0 do
		local following = string.byte(text, stop + 1)
		if following < 128 or following >= 192 then
			break
		end
		stop -= 1
	end
	return string.sub(text, 1, stop)
end

function ItemHistory.encode(code: string, day: number, ...: any): string?
	if ItemHistory.WEIGHTS[code] == nil or day ~= day or day < 0 or day > DataSchema.LIMITS.day then
		return nil
	end
	local parts = { code, tostring(math.floor(day)) }
	for _, value in { ... } do
		table.insert(parts, clean(value))
	end
	return cut(table.concat(parts, "|"), MAX_BYTES)
end

function ItemHistory.decode(line: any): Line?
	if type(line) ~= "string" then
		return nil
	end
	local parts = string.split(line, "|")
	local code, day = parts[1], tonumber(parts[2])
	if ItemHistory.WEIGHTS[code] == nil or day == nil then
		return nil
	end
	local args = {}
	for i = 3, #parts do
		table.insert(args, parts[i])
	end
	return { code = code, day = day, args = args }
end

local function weightOf(line: string): number
	local decoded = ItemHistory.decode(line)
	return if decoded then ItemHistory.WEIGHTS[decoded.code] else 0
end

-- Ajoute une ligne à l'objet. Renvoie false si le code est inconnu ou si la ligne, trop peu marquante,
-- n'entre pas dans une histoire pleine.
function ItemHistory.add(item: any, code: string, day: number, ...: any): boolean
	local line = ItemHistory.encode(code, day, ...)
	if line == nil then
		return false
	end
	local history = if type(item.history) == "table" then table.clone(item.history) else {}
	-- Une seule ligne de réparation et un seul nom : répéter ne chasse pas les souvenirs.
	if code == "repare" or code == "nom" or code == "grave" then
		for i = #history, 1, -1 do
			local old = ItemHistory.decode(history[i])
			if old and old.code == code then
				table.remove(history, i)
			end
		end
	end
	table.insert(history, line)
	local kept = true
	while #history > DataSchema.LIMITS.historyLines do
		local worst = 1
		for i = 2, #history do
			if weightOf(history[i]) < weightOf(history[worst]) then
				worst = i
			end
		end
		if worst == #history then
			kept = false
		end
		table.remove(history, worst)
	end
	item.history = history
	return kept
end

-- La ligne la plus marquante de l'ancien objet, à transmettre au neuf (« acier de mémoire »).
function ItemHistory.heirloom(item: any): Line?
	local best: string? = nil
	for _, line in item.history or {} do
		if ItemHistory.decode(line) and (best == nil or weightOf(line) > weightOf(best)) then
			best = line
		end
	end
	return if best then ItemHistory.decode(best) else nil
end

-- Pose le nom donné par le propriétaire. `filtered` est le texte déjà passé par le filtre de Roblox.
-- Renvoie (true, nil) ou (false, "invalid_name" | "filtered").
function ItemHistory.setGivenName(item: any, filtered: any, day: number): (boolean, string?)
	if type(filtered) ~= "string" then
		return false, "invalid_name"
	end
	local name = string.match(filtered, "^%s*(.-)%s*$") :: string
	if not DataSchema.isName(name) or string.find(name, "|", 1, true) then
		return false, "invalid_name"
	end
	-- Le filtre remplace les mots refusés par des dièses.
	if string.find(name, "#", 1, true) then
		return false, "filtered"
	end
	if item.givenName == name then
		return true, nil
	end
	item.givenName = name
	ItemHistory.add(item, "nom", day, name)
	return true, nil
end

-- Signe un objet qui sort de la forge : nom de l'artisan et première ligne.
function ItemHistory.sign(item: any, smithName: string, day: number, place: string?): boolean
	local name = cut(clean(smithName), DataSchema.LIMITS.nameBytes)
	if name == "" then
		return false
	end
	item.smithName = name
	ItemHistory.add(item, "forge", day, name, place or "")
	return true
end

return ItemHistory
