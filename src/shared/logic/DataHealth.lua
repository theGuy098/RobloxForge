--!strict
-- Santé du profil joueur : repère les valeurs impossibles (NaN, infini, négatives, non entières,
-- niveau hors bornes, tables de mauvaise forme) et les répare avant que le reste du jeu les lise.
--
-- Règles de réparation, pensées pour ne jamais créer de richesse :
-- - un nombre impossible ou absent revient à son minimum (0, ou 1 pour le niveau) ;
-- - un entier fractionnaire est arrondi VERS LE BAS ;
-- - une valeur finie hors bornes est ramenée à la borne la plus proche ;
-- - une entrée dont la forme est irrécupérable (objet sans définition, livre sans classe) est retirée ;
-- - quand aucune réparation sûre n'existe, la valeur est laissée telle quelle et signalée.
-- Logique pure : aucun service Roblox. Les données reçues ne sont jamais modifiées.

export type Report = { ok: boolean, problems: { string } }

-- Une anomalie détectée. `fixed` indique si la réparation l'a corrigée.
type Entry = { message: string, fixed: boolean }

-- Contraintes d'un nombre. Un nombre doit toujours être fini (ni NaN, ni infini).
type Rule = { integer: boolean?, min: number?, max: number? }

local DataHealth = {}

-- Niveau au-delà duquel la valeur est forcément une corruption. Ce n'est PAS un plafond de jeu :
-- la progression n'a pas de niveau maximum (docs/design_systemes.md). Atteindre ce niveau demanderait
-- plus de 39 000 heures de jeu, donc une valeur plus haute vient d'une erreur d'écriture.
DataHealth.MAX_PLAUSIBLE_LEVEL = 10000

-- Quantités, XP et écus : entiers positifs ou nuls.
local COUNT: Rule = { integer = true, min = 0 }
local LEVEL: Rule = { integer = true, min = 1, max = DataHealth.MAX_PLAUSIBLE_LEVEL }
-- Nombre fini sans contrainte de signe ni d'entier (dates, scores de matchmaking, puissance d'objet).
local FINITE: Rule = {}
-- Nombre fini positif ou nul, sans exigence d'entier (XP de branche du destin).
local NON_NEGATIVE: Rule = { min = 0 }

local function deepCopy(value: any): any
	if type(value) ~= "table" then
		return value
	end
	local copy: { [any]: any } = {}
	for k, v in value :: { [any]: any } do
		copy[k] = deepCopy(v)
	end
	return copy
end

-- NaN et les infinis ne sont jamais des valeurs de jeu valides : NaN est la seule valeur différente
-- de elle-même, et les infinis ne passent aucune borne.
local function isFinite(value: any): boolean
	return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

local function fitsRule(value: any, rule: Rule): boolean
	if not isFinite(value) then
		return false
	end
	local n = value :: number
	if rule.integer and math.floor(n) ~= n then
		return false
	end
	if rule.min ~= nil and n < rule.min then
		return false
	end
	if rule.max ~= nil and n > rule.max then
		return false
	end
	return true
end

-- Valeur de remplacement : ne dépasse jamais la valeur d'origine (arrondi vers le bas, bornes).
local function repairedNumber(value: any, rule: Rule): number
	if not isFinite(value) then
		return rule.min or 0
	end
	local n = value :: number
	if rule.integer then
		n = math.floor(n)
	end
	if rule.min ~= nil and n < rule.min then
		n = rule.min
	end
	if rule.max ~= nil and n > rule.max then
		n = rule.max
	end
	return n
end

-- Affichage court d'une valeur pour les messages (une table ne se lit pas en entier).
local function show(value: any): string
	if type(value) == "table" then
		return "table"
	end
	return tostring(value)
end

local function isText(value: any): boolean
	return type(value) == "string" and value ~= ""
end

local function note(entries: { Entry }, message: string, fixed: boolean)
	table.insert(entries, { message = message, fixed = fixed })
end

-- Vérifie `container[key]` contre `rule` et le remet dans les bornes si besoin.
local function checkNumber(
	entries: { Entry },
	container: { [any]: any },
	key: any,
	path: string,
	rule: Rule
)
	local value = container[key]
	if fitsRule(value, rule) then
		return
	end
	local fixed = repairedNumber(value, rule)
	container[key] = fixed
	note(
		entries,
		string.format("%s : %s remplacé par %s", path, show(value), tostring(fixed)),
		true
	)
end

local function checkBoolean(
	entries: { Entry },
	container: { [any]: any },
	key: any,
	path: string,
	default: boolean
)
	local value = container[key]
	if type(value) == "boolean" then
		return
	end
	container[key] = default
	note(
		entries,
		string.format(
			"%s : booléen attendu, %s remplacé par %s",
			path,
			show(value),
			tostring(default)
		),
		true
	)
end

-- Texte facultatif : absent ou texte, sinon retiré (le jeu le traite alors comme absent).
local function checkOptionalText(
	entries: { Entry },
	container: { [any]: any },
	key: any,
	path: string
)
	local value = container[key]
	if value == nil or type(value) == "string" then
		return
	end
	container[key] = nil
	note(entries, string.format("%s : texte attendu, %s retiré", path, show(value)), true)
end

-- Renvoie `container[key]` si c'est une table. Sinon la remplace par une table vide, ou ne crée rien
-- si le champ est facultatif et absent.
local function checkTable(
	entries: { Entry },
	container: { [any]: any },
	key: any,
	path: string,
	optional: boolean
): { [any]: any }?
	local value = container[key]
	if type(value) == "table" then
		return value
	end
	if optional and value == nil then
		return nil
	end
	local empty: { [any]: any } = {}
	container[key] = empty
	note(entries, path .. " : table attendue, remplacée par une table vide", true)
	return empty
end

-- Retire les clés qui ne sont pas des chaînes : un identifiant de ce type ne désigne rien.
local function dropNonStringKeys(entries: { Entry }, map: { [any]: any }, path: string)
	local bad: { any } = {}
	for key in map do
		if type(key) ~= "string" then
			table.insert(bad, key)
		end
	end
	for _, key in bad do
		map[key] = nil
		note(
			entries,
			string.format("%s : clé %s retirée (identifiant non textuel)", path, show(key)),
			true
		)
	end
end

type EntryCheck = (entries: { Entry }, map: { [any]: any }, id: any, path: string) -> ()

-- Vérifie une table indexée par identifiant, en appliquant `checkEntry` à chaque entrée.
local function checkMap(
	entries: { Entry },
	container: { [any]: any },
	key: any,
	path: string,
	optional: boolean,
	checkEntry: EntryCheck
)
	local map = checkTable(entries, container, key, path, optional)
	if map == nil then
		return
	end
	dropNonStringKeys(entries, map, path)
	for id in map do
		checkEntry(entries, map, id, path .. "." .. tostring(id))
	end
end

local function countEntry(entries: { Entry }, map: { [any]: any }, id: any, path: string)
	checkNumber(entries, map, id, path, COUNT)
end

local function booleanEntry(entries: { Entry }, map: { [any]: any }, id: any, path: string)
	if type(map[id]) ~= "boolean" then
		map[id] = false
		note(entries, path .. " : booléen attendu, remplacé par false", true)
	end
end

local function checkStats(entries: { Entry }, data: { [any]: any })
	checkMap(entries, data, "stats", "stats", false, countEntry)
	checkMap(entries, data, "materials", "materials", false, countEntry)
	checkMap(entries, data, "consumables", "consumables", false, countEntry)
end

local function checkItems(entries: { Entry }, data: { [any]: any })
	checkMap(entries, data, "items", "items", false, function(_, map, id, path)
		local item = map[id]
		-- Un objet sans définition ni rareté ne peut pas être rendu : on le retire.
		if type(item) ~= "table" or not isText(item.defId) or not isText(item.rarity) then
			map[id] = nil
			note(entries, path .. " : objet illisible, retiré", true)
			return
		end
		checkNumber(entries, item, "itemLevel", path .. ".itemLevel", COUNT)
		checkNumber(entries, item, "power", path .. ".power", FINITE)
		checkBoolean(entries, item, "damaged", path .. ".damaged", false)
	end)
end

local function checkBooks(entries: { Entry }, data: { [any]: any })
	checkMap(entries, data, "books", "books", false, function(_, map, id, path)
		local book = map[id]
		if type(book) ~= "table" or not isText(book.classId) then
			map[id] = nil
			note(entries, path .. " : livre illisible, retiré", true)
		elseif book.state ~= "free" and book.state ~= "equipped" then
			-- « free » est l'état sûr : un livre libre ne compte pas comme équipé.
			book.state = "free"
			note(entries, path .. " : état de livre inconnu remplacé par free", true)
		end
	end)
end

local function checkSkills(entries: { Entry }, data: { [any]: any })
	checkMap(entries, data, "skills", "skills", false, function(_, map, id, path)
		local skill = map[id]
		if type(skill) ~= "table" then
			map[id] = nil
			note(entries, path .. " : compétence illisible, retirée", true)
			return
		end
		checkNumber(entries, skill, "level", path .. ".level", COUNT)
		checkNumber(entries, skill, "xp", path .. ".xp", COUNT)
		checkNumber(entries, skill, "windowXp", path .. ".windowXp", COUNT)
		checkNumber(entries, skill, "windowStart", path .. ".windowStart", FINITE)
	end)
end

local function checkMarket(entries: { Entry }, data: { [any]: any })
	checkMap(entries, data, "market", "market", true, function(_, map, id, path)
		local held = map[id]
		if type(held) ~= "table" then
			map[id] = nil
			note(entries, path .. " : dépôt illisible, retiré", true)
			return
		end
		checkNumber(entries, held, "ecus", path .. ".ecus", COUNT)
		checkMap(entries, held, "goods", path .. ".goods", false, countEntry)
		checkTable(entries, held, "details", path .. ".details", false)
	end)
end

local function checkShopBuys(entries: { Entry }, data: { [any]: any })
	checkMap(entries, data, "shopBuys", "shopBuys", true, function(_, map, id, path)
		local entry = map[id]
		if type(entry) ~= "table" then
			map[id] = nil
			note(entries, path .. " : entrée illisible, retirée", true)
			return
		end
		checkNumber(entries, entry, "day", path .. ".day", COUNT)
		checkNumber(entries, entry, "count", path .. ".count", COUNT)
	end)
end

local function checkChests(entries: { Entry }, data: { [any]: any })
	checkMap(entries, data, "chests", "chests", true, function(_, map, id, path)
		-- Une date de réouverture illisible ne peut pas être devinée sans offrir une ouverture gratuite :
		-- on la signale sans la modifier.
		if not isFinite(map[id]) then
			note(
				entries,
				path .. " : instant de réouverture illisible (" .. show(map[id]) .. ")",
				false
			)
		end
	end)
end

local function checkDestiny(entries: { Entry }, data: { [any]: any })
	checkMap(entries, data, "destiny", "destiny", true, function(_, map, id, path)
		checkNumber(entries, map, id, path, NON_NEGATIVE)
	end)
end

local function checkQuests(entries: { Entry }, data: { [any]: any })
	local quests = checkTable(entries, data, "quests", "quests", true)
	if quests == nil then
		return
	end
	checkMap(entries, quests, "active", "quests.active", false, countEntry)
	checkMap(entries, quests, "done", "quests.done", false, booleanEntry)
end

local function checkProfile(entries: { Entry }, data: { [any]: any })
	checkNumber(entries, data, "level", "level", LEVEL)
	checkNumber(entries, data, "xp", "xp", COUNT)
	checkNumber(entries, data, "ecus", "ecus", COUNT)
	checkNumber(entries, data, "unspentPoints", "unspentPoints", COUNT)
	checkNumber(entries, data, "forgeLevel", "forgeLevel", COUNT)
	checkNumber(entries, data, "forgeXp", "forgeXp", COUNT)
	checkNumber(entries, data, "classChangedAt", "classChangedAt", COUNT)
	checkNumber(entries, data, "createdAt", "createdAt", FINITE)
	checkNumber(entries, data, "lastSeen", "lastSeen", FINITE)
	checkBoolean(entries, data, "introSeen", "introSeen", false)
	checkOptionalText(entries, data, "classId", "classId")
	checkOptionalText(entries, data, "equippedWeaponId", "equippedWeaponId")
	checkStats(entries, data)
	checkItems(entries, data)
	checkBooks(entries, data)
	checkSkills(entries, data)

	local vip = checkTable(entries, data, "vip", "vip", false) :: { [any]: any }
	checkBoolean(entries, vip, "active", "vip.active", false)
	checkNumber(entries, vip, "expiresAt", "vip.expiresAt", FINITE)

	local matchmaking =
		checkTable(entries, data, "matchmaking", "matchmaking", false) :: { [any]: any }
	checkNumber(entries, matchmaking, "equipmentScore", "matchmaking.equipmentScore", FINITE)
	checkNumber(entries, matchmaking, "questScore", "matchmaking.questScore", FINITE)
	if not isText(matchmaking.category) then
		-- Aucune catégorie par défaut n'est connue ici (elle vient de PlayerDefaults) : signalé seulement.
		note(
			entries,
			"matchmaking.category : texte attendu, non réparable sans valeur par défaut",
			false
		)
	end

	checkMarket(entries, data)
	checkShopBuys(entries, data)
	checkChests(entries, data)
	checkDestiny(entries, data)
	checkMap(entries, data, "discovered", "discovered", true, booleanEntry)
	checkQuests(entries, data)
end

-- Parcourt le profil sur une copie et renvoie cette copie avec la liste des anomalies.
local function scan(data: any): (any, { Entry })
	local entries: { Entry } = {}
	if type(data) ~= "table" then
		note(entries, "donnée : table attendue, reçu " .. type(data), false)
		return data, entries
	end
	local copy = deepCopy(data)
	checkProfile(entries, copy)
	return copy, entries
end

-- Liste les anomalies du profil sans rien modifier. `ok` vaut vrai si le profil est sain.
function DataHealth.inspect(data: any): Report
	local _, entries = scan(data)
	local problems: { string } = {}
	for _, entry in entries do
		table.insert(problems, entry.message)
	end
	return { ok = #problems == 0, problems = problems }
end

-- Renvoie une copie réparée du profil et la liste des réparations effectuées. Les anomalies sans
-- réparation sûre restent dans la copie telles quelles (elles ne figurent pas dans la liste).
function DataHealth.repair(data: any): (any, { string })
	local repaired, entries = scan(data)
	local repairs: { string } = {}
	for _, entry in entries do
		if entry.fixed then
			table.insert(repairs, entry.message)
		end
	end
	return repaired, repairs
end

return DataHealth
