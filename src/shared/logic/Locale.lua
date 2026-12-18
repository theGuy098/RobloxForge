--!strict
-- Choix de la langue et lecture des textes traduits.
-- Module pur : aucun service Roblox, la locale du joueur est passée en paramètre.
-- Les tables de textes sont des dictionnaires clé -> gabarit (voir src/shared/data/StringsEn.lua).

local Locale = {}

-- Langue de référence : c'est celle du jeu d'origine, et le repli ultime quand une clé manque.
Locale.DEFAULT = "fr"

-- Langues que l'interface sait afficher. Le français est la référence ; l'anglais est la seconde.
-- Toute autre langue demandée est ignorée (voir Locale.isSupported et Strings.setLanguage).
Locale.SUPPORTED = { "fr", "en" }

-- Clés dont le gabarit français contient un « % » isolé : « 40 % des matériaux » est lu par Luau comme
-- un spécificateur (« % d »). Ce gabarit n'est jamais formaté (il est passé en argument), donc il
-- s'affiche bien ; on l'exclut seulement de la comparaison de format. À corriger côté Strings.lua
-- (écrire « %% » seulement si le gabarit est formaté), puis retirer la clé d'ici.
Locale.FORMAT_EXCEPTIONS = {
	forge_failure_lose = true,
}

export type TextTable = { [string]: string }
export type Tables = { [string]: TextTable }
export type Report = { missing: { string }, extra: { string }, formatMismatch: { string } }

-- Vrai si `value` figure dans `list`.
local function contains(list: { string }, value: string): boolean
	for _, item in list do
		if item == value then
			return true
		end
	end
	return false
end

-- Vrai si `code` est une langue prise en charge. La casse est ignorée : « EN » désigne l'anglais.
function Locale.isSupported(code: string): boolean
	return contains(Locale.SUPPORTED, string.lower(code))
end

-- Renvoie le gabarit `key` de la langue `lang`, ou nil si absent.
local function lookup(tables: Tables, lang: string, key: string): string?
	local textTable = tables[lang]
	if type(textTable) ~= "table" then
		return nil
	end
	local template = textTable[key]
	if type(template) ~= "string" then
		return nil
	end
	return template
end

-- Choisit la langue : préférence explicite du joueur, puis locale Roblox (« fr_fr », « en-US »…),
-- puis le français. Une langue n'est retenue que si elle figure dans `available`, sauf le défaut.
function Locale.resolve(preferred: string?, available: { string }, robloxLocaleId: string?): string
	if type(preferred) == "string" then
		local explicit = string.lower(preferred)
		if contains(available, explicit) then
			return explicit
		end
	end

	if type(robloxLocaleId) == "string" then
		-- Seules les deux premières lettres comptent : « fr_fr » et « fr-FR » désignent le français.
		local language = string.lower(string.sub(robloxLocaleId, 1, 2))
		if contains(available, language) then
			return language
		end
	end

	return Locale.DEFAULT
end

-- Renvoie le texte de `key` dans `lang`. Si la clé manque, repli sur le français, puis sur
-- la clé entre crochets : l'interface n'échoue jamais, elle affiche la clé à la place du texte.
function Locale.get(tables: Tables, lang: string, key: string, ...: any): string
	local template = lookup(tables, lang, key)
	if template == nil then
		template = lookup(tables, Locale.DEFAULT, key)
	end
	if template == nil then
		return "[" .. tostring(key) .. "]"
	end

	-- Sans argument, le gabarit est renvoyé tel quel (il peut contenir un « % » isolé).
	if select("#", ...) == 0 then
		return template
	end

	-- Un mauvais nombre ou type d'arguments ne doit pas faire planter l'affichage :
	-- on renvoie le gabarit brut, ce qui reste lisible et signale l'erreur.
	local ok, result = pcall(string.format, template, ...)
	if ok then
		return result :: string
	end
	return template
end

-- Liste les spécificateurs de format d'un gabarit, dans l'ordre (ex. "%s : %d (%.1f)" -> %s, %d, %.1f).
-- Un « %% » est un pour-cent littéral : il est retiré avant la recherche.
function Locale.specifiers(template: string): { string }
	local cleaned = string.gsub(template, "%%%%", "")
	local found = {}
	for spec in string.gmatch(cleaned, "%%[%-%+ #0]*%d*%.?%d*%a") do
		table.insert(found, spec)
	end
	return found
end

-- Vrai si deux gabarits attendent exactement les mêmes spécificateurs, dans le même ordre.
function Locale.sameSpecifiers(a: string, b: string): boolean
	local listA = Locale.specifiers(a)
	local listB = Locale.specifiers(b)
	if #listA ~= #listB then
		return false
	end
	for index, spec in listA do
		if listB[index] ~= spec then
			return false
		end
	end
	return true
end

-- Décrit les écarts entre la table de référence (français) et une autre langue :
--   missing        : clés présentes en français, absentes de l'autre table ;
--   extra          : clés présentes dans l'autre table seulement ;
--   formatMismatch : clés dont les spécificateurs de format diffèrent.
-- `formatExceptions` (par défaut Locale.FORMAT_EXCEPTIONS) liste les clés dont le format n'est pas
-- comparé. Les listes du rapport sont triées pour un résultat déterministe.
function Locale.verify(
	frTable: TextTable,
	otherTable: TextTable,
	formatExceptions: { [string]: boolean }?
): Report
	local report: Report = { missing = {}, extra = {}, formatMismatch = {} }
	local exceptions = formatExceptions or Locale.FORMAT_EXCEPTIONS

	for key, frText in pairs(frTable) do
		local otherText = otherTable[key]
		if otherText == nil then
			table.insert(report.missing, key)
		elseif exceptions[key] ~= true and not Locale.sameSpecifiers(frText, otherText) then
			table.insert(report.formatMismatch, key)
		end
	end
	for key in pairs(otherTable) do
		if frTable[key] == nil then
			table.insert(report.extra, key)
		end
	end

	table.sort(report.missing)
	table.sort(report.extra)
	table.sort(report.formatMismatch)
	return report
end

-- Nombre total d'écarts d'un rapport : 0 signifie que la traduction est complète et cohérente.
function Locale.countEcarts(report: Report): number
	return #report.missing + #report.extra + #report.formatMismatch
end

-- Extrait une table `clé = "texte"` d'un fichier source Lua (une entrée par ligne).
-- Sert à relire les tables françaises, qui n'exposent que Strings.get : la vérification de
-- complétude en a besoin pour énumérer les clés. Les lignes qui ne sont pas des entrées sont ignorées.
function Locale.parseTable(source: string): TextTable
	local result: TextTable = {}
	for line in string.gmatch(source, "[^\n]+") do
		local key, value = string.match(line, '^%s*([%w_]+)%s*=%s*"(.-)"%s*,?%s*$')
		if key ~= nil and value ~= nil then
			result[key] = value
		end
	end
	return result
end

return Locale
