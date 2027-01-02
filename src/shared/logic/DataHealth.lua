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

-- Valeurs et bornes des champs de la version 7 : les mêmes que DataSchema, pour qu'une réparation rende
-- le profil valide. Le repli d'un champ de mauvais type vient de DataSchema.extensionDefaults.
local DataSchema = if script ~= nil
	then require(script.Parent.DataSchema)
	else (require :: any)("./DataSchema")
local RiftData = (require :: any)(
	if game ~= nil then script.Parent.Parent.data.RiftData else "../data/RiftData"
)

local ProfilFacultatif = (require :: any)(
	if game ~= nil then script.Parent.ProfilFacultatif else "./ProfilFacultatif"
)

local ReserveGravure = (require :: any)(
	if game ~= nil then script.Parent.ReserveGravure else "./ReserveGravure"
)

-- Une anomalie détectée. `fixed` indique si la réparation l'a corrigée.
type Entry = { message: string, fixed: boolean }

-- Contraintes d'un nombre. Un nombre doit toujours être fini (ni NaN, ni infini).
type Rule = { integer: boolean?, min: number?, max: number? }

-- Règles de points de PlayerDefaults, injectées : ce module ne lit aucune donnée d'équilibrage lui-même.
export type PointRules = {
	pointsPerLevel: number,
	maxStatShare: number,
	statNames: { string },
	startingStatPoints: number,
}

local DataHealth = {}

-- Valeurs par défaut des champs de la version 7 (un champ de mauvais type reprend la sienne).
local EXTENSION_DEFAULTS = DataSchema.extensionDefaults()

-- Niveau au-delà duquel la valeur est forcément une corruption. Ce n'est PAS un plafond de jeu :
-- la progression n'a pas de niveau maximum (docs/design_systemes.md). Atteindre ce niveau demanderait
-- plus de 39 000 heures de jeu, donc une valeur plus haute vient d'une erreur d'écriture.
DataHealth.MAX_PLAUSIBLE_LEVEL = 10000

-- Quantités, XP et écus : entiers positifs ou nuls.
local COUNT: Rule = { integer = true, min = 0 }
local LEVEL: Rule = { integer = true, min = 1, max = DataHealth.MAX_PLAUSIBLE_LEVEL }
-- Nombre fini sans contrainte de signe ni d'entier (dates, scores de matchmaking, puissance d'objet).
local FINITE: Rule = {}
-- XP de branche du destin : nombre fini positif ou nul, borné par le compteur général (pas d'entier exigé).
local BRANCH_POINTS: Rule = { min = 0, max = DataSchema.LIMITS.counter }

-- Bornes des champs de la version 7 : mêmes valeurs que DataSchema.LIMITS, pour qu'une réparation rende
-- le profil valide.
local DAY_OR_NEVER: Rule = { integer = true, min = -1, max = DataSchema.LIMITS.day }
local DAY: Rule = { integer = true, min = 0, max = DataSchema.LIMITS.day }
local COUNTER: Rule = { integer = true, min = 0, max = DataSchema.LIMITS.counter }
local STEP: Rule = { integer = true, min = 0, max = DataSchema.LIMITS.step }
local MASTERY_LEVEL: Rule = { integer = true, min = 1, max = DataSchema.LIMITS.masteryLevel }
local VOLUME: Rule = { min = 0, max = 1 }
-- Version 11.
local DURABILITY: Rule = { integer = true, min = 0, max = DataSchema.LIMITS.durabilityMax }
local UPGRADE: Rule = { integer = true, min = 0, max = DataSchema.LIMITS.upgradeMax }
local QUALITY: Rule = { integer = true, min = 0, max = DataSchema.LIMITS.qualityMax }
local POWER: Rule = { min = -DataSchema.LIMITS.counter, max = DataSchema.LIMITS.counter }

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

-- Quantité d'une pile : ramenée au plafond, jamais refusée.
local function stackEntry(entries: { Entry }, map: { [any]: any }, id: any, path: string)
	checkNumber(entries, map, id, path, COUNTER)
end

local function checkStats(entries: { Entry }, data: { [any]: any })
	checkMap(entries, data, "stats", "stats", false, countEntry)
	checkMap(entries, data, "materials", "materials", false, stackEntry)
	checkMap(entries, data, "consumables", "consumables", false, stackEntry)
end

-- Champs facultatifs d'un objet (version 11). Jamais de cadeau : une durabilité illisible vaut 0 (à
-- réparer), une amélioration illisible vaut 0, un nom illisible est retiré (un nom d'artisan donne un bonus),
-- un « objet d'histoire » illisible reste protégé.
-- Rang de chef-d'œuvre et de série : entier borné, retiré s'il est illisible.
local function checkExtraCount(
	entries: { Entry },
	item: { [any]: any },
	key: string,
	min: number,
	max: number,
	path: string
)
	local value = item[key]
	if value == nil then
		return
	end
	if type(value) ~= "number" or value ~= value then
		item[key] = nil
		note(entries, path .. " : illisible, retiré", true)
	elseif value % 1 ~= 0 or value < min or value > max then
		item[key] = math.clamp(math.floor(value), min, max)
		note(entries, path .. " : hors bornes, ramené", true)
	end
end

local function checkItemExtras(entries: { Entry }, item: { [any]: any }, path: string)
	if item.durability ~= nil then
		checkNumber(entries, item, "durability", path .. ".durability", DURABILITY)
	end
	if item.upgrade ~= nil then
		checkNumber(entries, item, "upgrade", path .. ".upgrade", UPGRADE)
	end
	if item.quality ~= nil then
		checkNumber(entries, item, "quality", path .. ".quality", QUALITY)
	end
	for _, key in { "smithName", "givenName" } do
		if item[key] ~= nil and not DataSchema.isName(item[key]) then
			item[key] = nil
			note(entries, path .. "." .. key .. " : nom illisible, retiré", true)
		end
	end
	local history = item.history
	if history ~= nil then
		local kept: { string } = {}
		local changed = type(history) ~= "table"
		if type(history) == "table" then
			local indices: { number } = {}
			for index in history do
				if type(index) == "number" then
					table.insert(indices, index)
				else
					changed = true
				end
			end
			table.sort(indices)
			for position, index in indices do
				local line = history[index]
				if
					index == position
					and #kept < DataSchema.LIMITS.historyLines
					and DataSchema.isHistoryLine(line)
				then
					table.insert(kept, line)
				else
					changed = true
					if
						DataSchema.isHistoryLine(line)
						and #kept < DataSchema.LIMITS.historyLines
					then
						table.insert(kept, line)
					end
				end
			end
		end
		if changed then
			item.history = kept
			note(entries, path .. ".history : lignes illisibles ou en trop retirées", true)
		end
	end
	checkExtraCount(entries, item, "chef", 1, DataSchema.LIMITS.counter, path .. ".chef")
	checkExtraCount(entries, item, "serie", 0, 100, path .. ".serie")
	if item.storyItem ~= nil then
		checkBoolean(entries, item, "storyItem", path .. ".storyItem", true)
	end
end

local function checkItem(entries: { Entry }, map: { [any]: any }, id: any, path: string)
	local item = map[id]
	-- Un objet sans définition ni rareté ne peut pas être rendu : on le retire.
	if type(item) ~= "table" or not isText(item.defId) or not isText(item.rarity) then
		map[id] = nil
		note(entries, path .. " : objet illisible, retiré", true)
		return
	end
	checkNumber(entries, item, "itemLevel", path .. ".itemLevel", COUNTER)
	checkNumber(entries, item, "power", path .. ".power", POWER)
	checkBoolean(entries, item, "damaged", path .. ".damaged", false)
	checkItemExtras(entries, item, path)
end

local function checkItems(entries: { Entry }, data: { [any]: any })
	checkMap(entries, data, "items", "items", false, checkItem)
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

local function checkQuests(entries: { Entry }, data: { [any]: any })
	local quests = checkTable(entries, data, "quests", "quests", true)
	if quests == nil then
		return
	end
	checkMap(entries, quests, "active", "quests.active", false, countEntry)
	checkMap(entries, quests, "done", "quests.done", false, booleanEntry)
end

-- ---------------------------------------------------------------------------
-- Champs de la version 7.
-- Règle centrale : un champ qui porte un acquis (récompense réclamée, étape ou quête accomplie, palier
-- réclamé, achat reçu) n'est JAMAIS remis à sa valeur par défaut ni abaissé. Une remise à zéro permettrait
-- de réclamer deux fois. Ces champs sont donc laissés tels quels et signalés (réparation impossible) :
-- `validate` refuse alors le profil, ce qui vaut mieux qu'un gain créé.
-- Les réglages, textes de confort et compteurs de pitié se réparent normalement : les remettre à zéro ne
-- crée aucune richesse.
-- ---------------------------------------------------------------------------

local function countEntries(map: { [any]: any }): number
	local count = 0
	for _ in map do
		count += 1
	end
	return count
end

local function isIdText(value: any): boolean
	return type(value) == "string" and #value > 0 and #value <= DataSchema.LIMITS.idLength
end

-- Signale un champ dont la valeur ne peut pas être corrigée sans risque. Il reste dans la copie.
local function unrepairable(entries: { Entry }, path: string, value: any)
	note(
		entries,
		string.format(
			"%s : %s invalide, non réparable sans risque (laissé tel quel)",
			path,
			show(value)
		),
		false
	)
end

-- Carte d'acquis : chaque valeur doit être un booléen. Une valeur illisible compte comme accomplie
-- (jamais comme non accomplie, ce qui rouvrirait la récompense). Clés non textuelles ou carte trop grande :
-- impossible à réparer sans perdre un acquis.
local function checkAcquiredMap(
	entries: { Entry },
	container: { [any]: any },
	key: any,
	path: string,
	maxEntries: number
)
	local map = container[key]
	if type(map) ~= "table" then
		unrepairable(entries, path, map)
		return
	end
	for id in map do
		if not isIdText(id) then
			unrepairable(entries, path, "clé " .. show(id))
			return
		end
	end
	if countEntries(map) > maxEntries then
		unrepairable(entries, path, "liste de " .. tostring(countEntries(map)) .. " entrées")
		return
	end
	for id in map do
		if type(map[id]) ~= "boolean" then
			map[id] = true
			note(
				entries,
				path .. "." .. id .. " : indicateur illisible, considéré comme accompli",
				true
			)
		end
	end
end

-- Garde au plus `max` entrées d'une carte de simple compteur. Les clés en trop (ordre alphabétique) sont
-- retirées : perdre une entrée ne crée jamais de richesse.
local function capEntries(entries: { Entry }, map: { [any]: any }, max: number, path: string)
	local keys: { string } = {}
	for key in map do
		table.insert(keys, key)
	end
	if #keys <= max then
		return
	end
	table.sort(keys)
	for i = max + 1, #keys do
		map[keys[i]] = nil
	end
	note(
		entries,
		string.format(
			"%s : %d entrées au-delà du plafond de %d retirées",
			path,
			#keys - max,
			max
		),
		true
	)
end

-- Section de réglages : une section absente ou de mauvais type reprend ses valeurs par défaut.
local function checkSettings(entries: { Entry }, data: { [any]: any })
	local settings = data.settings
	if type(settings) ~= "table" then
		data.settings = deepCopy(EXTENSION_DEFAULTS.settings)
		settings = data.settings
		note(entries, "settings : table attendue, valeurs par défaut", true)
	end
	local acc = settings.accessibility
	if type(acc) ~= "table" then
		settings.accessibility = deepCopy(EXTENSION_DEFAULTS.settings.accessibility)
		acc = settings.accessibility
		note(entries, "settings.accessibility : table attendue, valeurs par défaut", true)
	end
	local defaultAcc = EXTENSION_DEFAULTS.settings.accessibility
	if not isIdText(acc.colorblind) then
		acc.colorblind = defaultAcc.colorblind
		note(entries, "settings.accessibility.colorblind : texte attendu, valeur par défaut", true)
	end
	local scale = acc.textScale
	if not (type(scale) == "number" and scale >= 0.5 and scale <= 2) then
		acc.textScale = defaultAcc.textScale
		note(
			entries,
			"settings.accessibility.textScale : "
				.. show(scale)
				.. " remplacé par la valeur par défaut",
			true
		)
	end
	checkBoolean(entries, acc, "reduceMotion", "settings.accessibility.reduceMotion", false)
	checkBoolean(entries, acc, "subtitles", "settings.accessibility.subtitles", false)
	checkBoolean(entries, acc, "highContrast", "settings.accessibility.highContrast", false)
	checkMap(entries, settings, "audioMix", "settings.audioMix", false, function(_, map, id, path)
		-- Un volume illisible est retiré : AudioMix applique alors le volume par défaut du groupe.
		if isFinite(map[id]) then
			checkNumber(entries, map, id, path, VOLUME)
		else
			map[id] = nil
			note(entries, path .. " : volume illisible, valeur par défaut", true)
		end
	end)
	capEntries(entries, settings.audioMix, DataSchema.LIMITS.groupEntries, "settings.audioMix")
	if not isIdText(settings.quality) then
		settings.quality = EXTENSION_DEFAULTS.settings.quality
		note(entries, "settings.quality : texte attendu, valeur par défaut", true)
	end
end

local function checkDailyReward(entries: { Entry }, data: { [any]: any })
	local daily = data.dailyReward
	if type(daily) ~= "table" then
		unrepairable(entries, "dailyReward", daily)
		return
	end
	-- Une date de réclamation inconnue, ramenée à « jamais », permettrait une seconde récompense du jour.
	if not fitsRule(daily.lastClaimDay, DAY_OR_NEVER) then
		unrepairable(entries, "dailyReward.lastClaimDay", daily.lastClaimDay)
	end
	checkNumber(entries, daily, "streak", "dailyReward.streak", COUNTER)
end

local function checkTutorial(entries: { Entry }, data: { [any]: any })
	local tutorial = data.tutorial
	if type(tutorial) ~= "table" then
		unrepairable(entries, "tutorial", tutorial)
		return
	end
	-- Un index ramené en arrière rejouerait des étapes déjà récompensées.
	if not fitsRule(tutorial.index, STEP) then
		unrepairable(entries, "tutorial.index", tutorial.index)
	end
	checkBoolean(entries, tutorial, "skipped", "tutorial.skipped", false)
	checkAcquiredMap(entries, tutorial, "done", "tutorial.done", DataSchema.LIMITS.doneEntries)
end

local function checkMainQuest(entries: { Entry }, data: { [any]: any })
	local main = data.mainQuest
	if type(main) ~= "table" then
		unrepairable(entries, "mainQuest", main)
		return
	end
	if main.current ~= nil and not isIdText(main.current) then
		unrepairable(entries, "mainQuest.current", main.current)
	end
	if not fitsRule(main.index, STEP) then
		unrepairable(entries, "mainQuest.index", main.index)
	end
	if not fitsRule(main.count, STEP) then
		unrepairable(entries, "mainQuest.count", main.count)
	end
	checkAcquiredMap(entries, main, "done", "mainQuest.done", DataSchema.LIMITS.doneEntries)
end

local function checkQuestJournal(entries: { Entry }, data: { [any]: any })
	local journal = data.questJournal
	if type(journal) ~= "table" then
		data.questJournal = {}
		note(entries, "questJournal : table attendue, remplacée par une table vide", true)
		return
	end
	if journal.tracked ~= nil and not isIdText(journal.tracked) then
		journal.tracked = nil
		note(entries, "questJournal.tracked : texte attendu, retiré", true)
	end
end

-- Chaque succès est un acquis (progression qui déclenche des récompenses) : la liste n'est jamais tronquée
-- ni réparée. Elle est seulement vérifiée.
local function checkAchievements(entries: { Entry }, data: { [any]: any })
	local list = data.achievements
	if type(list) ~= "table" then
		unrepairable(entries, "achievements", list)
		return
	end
	local ok = countEntries(list) == #list and #list <= DataSchema.LIMITS.achievements
	for _, item in list do
		if not fitsRule(item, COUNTER) then
			ok = false
		end
	end
	if not ok then
		unrepairable(entries, "achievements", "liste illisible ou trop longue")
	end
end

-- Réputation : une ville illisible est retirée (elle perd des points, sans en créer).
local function checkReputation(entries: { Entry }, data: { [any]: any })
	checkMap(entries, data, "reputation", "reputation", false, function(_, map, id, path)
		local entry = map[id]
		if type(entry) ~= "table" then
			map[id] = nil
			note(entries, path .. " : entrée illisible, retirée", true)
			return
		end
		checkNumber(entries, entry, "points", path .. ".points", COUNTER)
		checkNumber(entries, entry, "day", path .. ".day", DAY)
		checkNumber(entries, entry, "gained", path .. ".gained", COUNTER)
		checkNumber(entries, entry, "lost", path .. ".lost", COUNTER)
	end)
	capEntries(entries, data.reputation, DataSchema.LIMITS.groupEntries, "reputation")
end

local function checkTextField(
	entries: { Entry },
	data: { [any]: any },
	key: string,
	maxLength: number
)
	local value = data[key]
	if type(value) ~= "string" or #value > maxLength then
		data[key] = ""
		note(entries, key .. " : texte invalide, remis à vide", true)
	end
end

-- La monétisation n'est jamais remise à vide : cela oublierait les reçus déjà traités.
local function checkMonetisation(entries: { Entry }, data: { [any]: any })
	if not DataSchema.isMonetisation(data.monetisation) then
		unrepairable(entries, "monetisation", data.monetisation)
	end
end

local function checkSeason(entries: { Entry }, data: { [any]: any })
	local season = data.season
	if type(season) ~= "table" then
		unrepairable(entries, "season", season)
		return
	end
	-- Un identifiant de saison inconnu relancerait une saison : les paliers réclamés seraient remis à zéro.
	if type(season.seasonId) ~= "string" or #season.seasonId > DataSchema.LIMITS.idLength then
		unrepairable(entries, "season.seasonId", season.seasonId)
	end
	checkNumber(entries, season, "xp", "season.xp", COUNTER)
	checkNumber(entries, season, "day", "season.day", DAY)
	checkAcquiredMap(
		entries,
		season,
		"claimedFree",
		"season.claimedFree",
		DataSchema.LIMITS.seasonTiers
	)
	checkAcquiredMap(
		entries,
		season,
		"claimedPremium",
		"season.claimedPremium",
		DataSchema.LIMITS.seasonTiers
	)
	-- XP journalière : sans effet sur les paliers déjà réclamés, donc réparable.
	checkMap(entries, season, "dayXp", "season.dayXp", false, function(_, map, id, path)
		checkNumber(entries, map, id, path, COUNTER)
	end)
	capEntries(entries, season.dayXp, DataSchema.LIMITS.groupEntries, "season.dayXp")
end

local function checkLootPity(entries: { Entry }, data: { [any]: any })
	-- Compteurs de pitié : les réduire allonge la série de tirages, sans donner d'objet.
	checkMap(entries, data, "lootPity", "lootPity", false, function(_, map, id, path)
		checkNumber(entries, map, id, path, COUNTER)
	end)
	capEntries(entries, data.lootPity, DataSchema.LIMITS.groupEntries, "lootPity")
end

local function checkMastery(entries: { Entry }, data: { [any]: any })
	checkMap(entries, data, "mastery", "mastery", false, function(_, map, id, path)
		local entry = map[id]
		if type(entry) ~= "table" then
			map[id] = nil
			note(entries, path .. " : entrée illisible, retirée", true)
			return
		end
		checkNumber(entries, entry, "level", path .. ".level", MASTERY_LEVEL)
		checkNumber(entries, entry, "xp", path .. ".xp", COUNTER)
	end)
	capEntries(entries, data.mastery, DataSchema.LIMITS.groupEntries, "mastery")
end

-- Un champ v7 absent n'est pas signalé ici : `migrate` l'ajoute aux anciens profils, et `validate`
-- refuse un profil qui en manque encore. Comme pour les champs facultatifs, DataHealth ne crée rien.
local function checkExtension(entries: { Entry }, data: { [any]: any })
	local L = DataSchema.LIMITS
	if data.dailyReward ~= nil then
		checkDailyReward(entries, data)
	end
	if data.tutorial ~= nil then
		checkTutorial(entries, data)
	end
	if data.mainQuest ~= nil then
		checkMainQuest(entries, data)
	end
	if data.questJournal ~= nil then
		checkQuestJournal(entries, data)
	end
	if data.achievements ~= nil then
		checkAchievements(entries, data)
	end
	if data.reputation ~= nil then
		checkReputation(entries, data)
	end
	if data.loreJournal ~= nil then
		checkTextField(entries, data, "loreJournal", L.loreText)
	end
	if data.cinematicSeen ~= nil then
		checkTextField(entries, data, "cinematicSeen", L.cinematicText)
	end
	if data.patchNotesSeen ~= nil then
		checkTextField(entries, data, "patchNotesSeen", L.patchText)
	end
	if data.monetisation ~= nil then
		checkMonetisation(entries, data)
	end
	if data.season ~= nil then
		checkSeason(entries, data)
	end
	if data.settings ~= nil then
		checkSettings(entries, data)
	end
	if data.lootPity ~= nil then
		checkLootPity(entries, data)
	end
	if data.mastery ~= nil then
		checkMastery(entries, data)
	end
end

-- ---------------------------------------------------------------------------
-- Champs de la version 8 (maison et coffre).
-- Le plan de maison porte des meubles déjà payés : une valeur illisible n'est jamais remplacée par une
-- maison vide (ce serait perdre les meubles), elle est signalée et `validate` refuse le profil.
-- Le coffre porte des objets : une quantité impossible (NaN, infini) ne peut pas être devinée, elle est
-- donc signalée ; une quantité finie est seulement ramenée dans les bornes (arrondi vers le bas).
-- ---------------------------------------------------------------------------

local function checkHouse(entries: { Entry }, data: { [any]: any })
	if not DataSchema.isHouse(data.house) then
		unrepairable(entries, "house", show(data.house))
	end
end

local function checkStorage(entries: { Entry }, data: { [any]: any })
	local storage = data.storage
	if type(storage) ~= "table" then
		unrepairable(entries, "storage", storage)
		return
	end
	-- Un coffre trop grand ne se tronque pas : les objets retirés seraient perdus.
	if countEntries(storage) > DataSchema.LIMITS.storageEntries then
		unrepairable(
			entries,
			"storage",
			"liste de " .. tostring(countEntries(storage)) .. " entrées"
		)
		return
	end
	for id, count in storage do
		if not isIdText(id) or not isFinite(count) then
			unrepairable(entries, "storage." .. show(id), count)
			return
		end
		checkNumber(entries, storage, id, "storage." .. id, COUNTER)
	end
end

-- ---------------------------------------------------------------------------
-- Champ de la version 9 (récompenses de dialogue déjà accordées).
-- Chaque identifiant est une récompense déjà donnée : une entrée illisible ou un doublon ne doit ni rouvrir
-- une récompense (ce qui créerait de la richesse), ni bloquer le joueur. Les entrées illisibles sont retirées,
-- les doublons fusionnés (l'ordre est conservé), et la liste est ramenée au plafond en gardant les premières.
-- Une liste qui n'est pas une table est signalée : rien ne peut être reconstruit à partir de rien.
-- ---------------------------------------------------------------------------

local function checkDialogueRewarded(entries: { Entry }, data: { [any]: any })
	local list = data.dialogueRewarded
	if type(list) ~= "table" then
		unrepairable(entries, "dialogueRewarded", list)
		return
	end
	-- Les indices entiers, dans l'ordre : une clé non entière n'est pas un identifiant de liste.
	local indices: { number } = {}
	local removed = 0
	for key in list do
		if type(key) == "number" then
			table.insert(indices, key)
		else
			removed += 1
		end
	end
	table.sort(indices)
	local seen: { [string]: boolean } = {}
	local kept: { string } = {}
	local duplicates = 0
	for _, index in indices do
		local id = list[index]
		if not isIdText(id) then
			removed += 1
		elseif seen[id :: string] == true then
			duplicates += 1
		else
			seen[id :: string] = true
			table.insert(kept, id :: string)
		end
	end
	local overflow = math.max(0, #kept - DataSchema.LIMITS.dialogueRewards)
	if overflow > 0 then
		for i = #kept, DataSchema.LIMITS.dialogueRewards + 1, -1 do
			table.remove(kept, i)
		end
	end
	if removed > 0 then
		note(
			entries,
			string.format("dialogueRewarded : %d entrée(s) illisible(s) retirée(s)", removed),
			true
		)
	end
	if duplicates > 0 then
		note(
			entries,
			string.format("dialogueRewarded : %d doublon(s) fusionné(s)", duplicates),
			true
		)
	end
	if overflow > 0 then
		note(
			entries,
			string.format(
				"dialogueRewarded : %d entrée(s) au-delà du plafond de %d retirée(s)",
				overflow,
				DataSchema.LIMITS.dialogueRewards
			),
			true
		)
	end
	if removed > 0 or duplicates > 0 or overflow > 0 then
		data.dialogueRewarded = kept
	end
end

-- ---------------------------------------------------------------------------
-- Panneau du destin : `destiny` (XP de branche) et `specialization` (version 10).
-- Les points de branche sont une progression : une table illisible ou trop grande n'est jamais remplacée
-- par une table vide (ce serait effacer l'XP). Une valeur numérique hors bornes est ramenée à la borne,
-- comme les autres compteurs. La spécialisation n'est qu'un choix : illisible, elle revient à « aucune ».
-- ---------------------------------------------------------------------------

local function checkDestiny(entries: { Entry }, data: { [any]: any })
	local destiny = data.destiny
	-- Facultatif : un joueur qui n'a encore gagné aucune XP de branche n'a pas de table.
	if destiny == nil then
		return
	end
	if type(destiny) ~= "table" then
		unrepairable(entries, "destiny", destiny)
		return
	end
	for id in destiny do
		if not isIdText(id) then
			unrepairable(entries, "destiny", "clé " .. show(id))
			return
		end
	end
	if countEntries(destiny) > DataSchema.LIMITS.destinyEntries then
		unrepairable(
			entries,
			"destiny",
			"liste de " .. tostring(countEntries(destiny)) .. " entrées"
		)
		return
	end
	for id in destiny do
		checkNumber(entries, destiny, id, "destiny." .. id, BRANCH_POINTS)
	end
end

local function checkSpecialization(entries: { Entry }, data: { [any]: any })
	local value = data.specialization
	if type(value) == "string" and (value == "" or isIdText(value)) then
		return
	end
	data.specialization = ""
	note(entries, "specialization : identifiant illisible, remis à « aucune »", true)
end

-- Dernier lieu visité (facultatif) : un identifiant illisible est retiré, le joueur réapparaît alors à l'Anse.
local function checkLastPlace(entries: { Entry }, data: { [any]: any })
	if isIdText(data.lastPlace) then
		return
	end
	data.lastPlace = nil
	note(entries, "lastPlace : identifiant illisible, retiré (réapparition à l'Anse)", true)
end

-- ---------------------------------------------------------------------------
-- Champs de la version 11. Même politique : un acquis (choix d'histoire, page, matériau, coffre) n'est jamais
-- remis à zéro ; le reste revient à une valeur sûre qui ne donne rien.
-- ---------------------------------------------------------------------------

local function resetText(entries: { Entry }, holder: { [any]: any }, key: string, path: string)
	local value = holder[key]
	if value ~= "" and not isIdText(value) then
		holder[key] = ""
		note(entries, path .. " : identifiant illisible, remis à « aucun »", true)
	end
end

-- Table attendue, sinon valeur par défaut.
local function section(entries: { Entry }, data: { [any]: any }, key: string): { [any]: any }
	local value = data[key]
	if type(value) ~= "table" then
		value = DataSchema.worldDefaults()[key]
		data[key] = value
		note(entries, key .. " : table attendue, valeurs par défaut", true)
	end
	return value
end

-- Carte de petits nombres : entrées illisibles retirées, valeurs ramenées dans les bornes, taille bornée.
local function checkLevels(
	entries: { Entry },
	holder: { [any]: any },
	key: string,
	path: string,
	rule: Rule,
	max: number
)
	checkMap(entries, holder, key, path, false, function(_, map, id, entryPath)
		if not isIdText(id) or not isFinite(map[id]) then
			map[id] = nil
			note(entries, entryPath .. " : entrée illisible, retirée", true)
		else
			checkNumber(entries, map, id, entryPath, rule)
		end
	end)
	capEntries(entries, holder[key], max, path)
end

local function checkIdList(
	entries: { Entry },
	holder: { [any]: any },
	key: string,
	path: string,
	max: number,
	isValue: (any) -> boolean
)
	local list = holder[key]
	local kept = {}
	local changed = type(list) ~= "table"
	if type(list) == "table" then
		for _, value in list do
			if isValue(value) and #kept < max then
				table.insert(kept, value)
			else
				changed = true
			end
		end
		changed = changed or countEntries(list) ~= #list
	end
	if changed then
		holder[key] = kept
		note(entries, path .. " : liste illisible ou trop longue, nettoyée", true)
	end
end

local function checkStoryFlags(entries: { Entry }, data: { [any]: any })
	local flags = data.storyFlags
	local L = DataSchema.LIMITS
	if type(flags) ~= "table" or countEntries(flags) > L.storyFlags then
		unrepairable(entries, "storyFlags", flags)
		return
	end
	for id, value in flags do
		if not isIdText(id) or type(value) ~= "string" or #value > L.flagValue then
			unrepairable(entries, "storyFlags." .. show(id), value)
			return
		end
	end
end

local function checkVault(entries: { Entry }, vault: { [any]: any }, path: string)
	local L = DataSchema.LIMITS
	for _, key in { "materials", "consumables" } do
		local stacks = vault[key]
		local where = path .. "." .. key
		if type(stacks) ~= "table" or countEntries(stacks) > L.townStacks then
			unrepairable(entries, where, stacks)
		else
			for id, count in stacks do
				if not isIdText(id) or not isFinite(count) then
					unrepairable(entries, where .. "." .. show(id), count)
				else
					checkNumber(entries, stacks, id, where .. "." .. id, COUNTER)
				end
			end
		end
	end
	if type(vault.items) ~= "table" or countEntries(vault.items) > L.townItems then
		unrepairable(entries, path .. ".items", vault.items)
		return
	end
	checkMap(entries, vault, "items", path .. ".items", false, checkItem)
end

local function checkTownStorage(entries: { Entry }, data: { [any]: any })
	local towns = data.townStorage
	if type(towns) ~= "table" or countEntries(towns) > DataSchema.LIMITS.towns then
		unrepairable(entries, "townStorage", towns)
		return
	end
	local ids: { string } = {}
	for cityId, vault in towns do
		if not isIdText(cityId) or type(vault) ~= "table" then
			unrepairable(entries, "townStorage." .. show(cityId), vault)
			return
		end
		table.insert(ids, cityId)
	end
	table.sort(ids)
	local seen: { [any]: boolean } = {}
	if type(data.items) == "table" then
		for uid in data.items do
			seen[uid] = true
		end
	end
	for _, cityId in ids do
		local vault = towns[cityId]
		local path = "townStorage." .. cityId
		checkVault(entries, vault, path)
		-- Un même objet à deux endroits serait une copie : celui du sac, puis de la première ville, est gardé.
		if type(vault.items) == "table" then
			for uid in vault.items do
				if seen[uid] then
					vault.items[uid] = nil
					note(entries, path .. ".items." .. tostring(uid) .. " : copie retirée", true)
				else
					seen[uid] = true
				end
			end
		end
	end
end

local function checkWorld(entries: { Entry }, data: { [any]: any })
	local L = DataSchema.LIMITS
	if data.storyFlags ~= nil then
		checkStoryFlags(entries, data)
	end
	if data.mark ~= nil then
		local mark = section(entries, data, "mark")
		checkNumber(
			entries,
			mark,
			"design",
			"mark.design",
			{ integer = true, min = 1, max = L.markDesigns }
		)
		checkNumber(
			entries,
			mark,
			"shards",
			"mark.shards",
			{ integer = true, min = 0, max = L.markShards }
		)
		checkBoolean(entries, mark, "hidden", "mark.hidden", false)
	end
	if data.factions ~= nil then
		local factions = section(entries, data, "factions")
		resetText(entries, factions, "public", "factions.public")
		resetText(entries, factions, "hidden", "factions.hidden")
		checkNumber(
			entries,
			factions,
			"suspicion",
			"factions.suspicion",
			{ integer = true, min = 0, max = L.suspicion }
		)
		checkLevels(
			entries,
			factions,
			"ranks",
			"factions.ranks",
			{ integer = true, min = 0, max = L.factionRank },
			L.factions
		)
	end
	if data.friendship ~= nil then
		checkLevels(
			entries,
			data,
			"friendship",
			"friendship",
			{ integer = true, min = 0, max = L.friendTier },
			L.friends
		)
	end
	if data.crime ~= nil then
		local crime = section(entries, data, "crime")
		if DataSchema.CRIME_STATES[crime.state] ~= true then
			crime.state = "innocent"
			note(entries, "crime.state : état inconnu, remis à « innocent »", true)
		end
		checkNumber(entries, crime, "bounty", "crime.bounty", COUNTER)
		checkNumber(entries, crime, "sentence", "crime.sentence", COUNTER)
	end
	if data.mentor ~= nil then
		local mentor = section(entries, data, "mentor")
		local function isUserId(value: any): boolean
			return isFinite(value) and math.floor(value) == value
		end
		if not isUserId(mentor.master) then
			mentor.master = 0
			note(entries, "mentor.master : identifiant illisible, retiré", true)
		end
		checkIdList(entries, mentor, "apprentices", "mentor.apprentices", L.apprentices, isUserId)
		checkIdList(entries, mentor, "techniques", "mentor.techniques", L.techniques, isIdText)
	end
	if data.guildId ~= nil then
		resetText(entries, data, "guildId", "guildId")
	end
	local safe = data.lastSafe
	if safe ~= nil then
		local function coordinate(value: any): boolean
			return isFinite(value) and math.abs(value) <= 1e7
		end
		if
			type(safe) ~= "table"
			or not coordinate(safe.x)
			or not coordinate(safe.y)
			or not coordinate(safe.z)
			or (safe.place ~= nil and not isIdText(safe.place))
		then
			-- Sans dernier endroit sûr, le joueur revient au point de départ.
			data.lastSafe = nil
			note(entries, "lastSafe : position illisible, oubliée", true)
		end
	end
	if data.pages ~= nil then
		checkAcquiredMap(entries, data, "pages", "pages", L.pages)
	end
	if data.collection ~= nil then
		checkAcquiredMap(entries, data, "collection", "collection", L.collection)
	end
	local settings = data.settings
	if type(settings) == "table" and settings.options ~= nil then
		local options = settings.options
		if type(options) ~= "table" then
			settings.options = {}
			note(entries, "settings.options : table attendue, remplacée", true)
		else
			for id, value in options do
				local ok = isIdText(id)
					and (
						type(value) == "boolean"
						or (isFinite(value) and math.abs(value) <= L.counter)
						or (type(value) == "string" and #value <= L.optionText)
					)
				if not ok then
					options[id] = nil
					note(
						entries,
						"settings.options." .. show(id) .. " : valeur illisible, retirée",
						true
					)
				end
			end
			capEntries(entries, options, L.options, "settings.options")
		end
	end
	if data.townStorage ~= nil then
		checkTownStorage(entries, data)
	end
end

-- ---------------------------------------------------------------------------
-- Version 12 : arbre de la marque, lots d'objets tombés, objets en attente. Un objet lisible n'est jamais
-- effacé ; seules les copies et les entrées illisibles sont retirées, et chaque retrait est noté.
-- ---------------------------------------------------------------------------

local function checkTree(entries: { Entry }, data: { [any]: any })
	local tree = data.arbre
	if type(tree) ~= "table" then
		-- Arbre illisible : tout repart non converti, les points du niveau reviennent au joueur.
		data.arbre = DataSchema.treeDefaults().arbre
		note(entries, "arbre : table attendue, valeurs par défaut", true)
		return
	end
	if tree.anciennesStats ~= nil and type(tree.anciennesStats) ~= "table" then
		tree.anciennesStats = nil
		note(entries, "arbre.anciennesStats : illisible, retiré", true)
	end
	if type(tree.converti) ~= "boolean" then
		tree.converti = tree.anciennesStats ~= nil
		note(entries, "arbre.converti : booléen attendu", true)
	end
	if type(tree.noeuds) ~= "table" then
		tree.noeuds = {}
		note(entries, "arbre.noeuds : table attendue, arbre vidé (points rendus)", true)
	elseif
		countEntries(tree.noeuds) > DataSchema.LIMITS.treeNodes
		or (tree.converti and not DataSchema.nodesAccepted(tree.noeuds))
	then
		tree.anciensNoeuds = tree.noeuds
		tree.noeuds = {}
		note(entries, "arbre.noeuds : refusés par l'arbre, mis de côté (points rendus)", true)
	end
end

-- Rend un bien d'un lot lisible, ou faux s'il faut le retirer.
local function checkGood(
	entries: { Entry },
	good: any,
	path: string,
	seen: { [any]: boolean }
): boolean
	if type(good) ~= "table" or not DataSchema.GOOD_KINDS[good.kind] or not isIdText(good.id) then
		note(entries, path .. " : bien illisible, retiré", true)
		return false
	end
	if good.kind == "item" then
		local holder = { good.item }
		checkItem(entries, holder, 1, path)
		if holder[1] == nil then
			return false
		end
		if not DataSchema.isItem(holder[1]) then
			note(entries, path .. " : objet refusé par le schéma, retiré", true)
			return false
		end
		if seen[good.id] then
			note(entries, path .. " : copie retirée", true)
			return false
		end
		seen[good.id] = true
	elseif good.kind == "book" then
		if type(good.book) ~= "table" or not isText(good.book.classId) then
			note(entries, path .. " : livre illisible, retiré", true)
			return false
		end
	else
		if not isFinite(good.count) or good.count < 1 then
			note(entries, path .. " : quantité illisible, retirée", true)
			return false
		end
		checkNumber(entries, good, "count", path .. ".count", COUNTER)
	end
	return true
end

local function checkFallen(entries: { Entry }, crime: { [any]: any }, seen: { [any]: boolean })
	local fallen = crime.fallen
	if fallen == nil then
		return
	end
	if type(fallen) ~= "table" then
		crime.fallen = nil
		note(entries, "crime.fallen : illisible, retiré", true)
		return
	end
	local ids: { string } = {}
	for lotId, lot in fallen do
		if isIdText(lotId) and type(lot) == "table" and type(lot.goods) == "table" then
			table.insert(ids, lotId)
		else
			fallen[lotId] = nil
			note(entries, "crime.fallen." .. show(lotId) .. " : lot illisible, retiré", true)
		end
	end
	table.sort(ids)
	for position, lotId in ids do
		local lot = fallen[lotId]
		local path = "crime.fallen." .. lotId
		for _, key in { "killer", "at" } do
			if not isFinite(lot[key]) then
				-- Un instant inconnu vaut 0 : le lot est périmé et revient à la victime.
				lot[key] = 0
				note(entries, path .. "." .. key .. " : illisible, remis à 0", true)
			end
		end
		local indices: { any } = {}
		for index in lot.goods do
			table.insert(indices, index)
		end
		table.sort(indices, function(a, b)
			return tostring(a) < tostring(b)
		end)
		if #lot.goods == #indices then
			for index = 1, #indices do
				indices[index] = index
			end
		end
		local kept = {}
		for _, index in indices do
			if checkGood(entries, lot.goods[index], path .. "." .. tostring(index), seen) then
				table.insert(kept, lot.goods[index])
			end
		end
		lot.goods = kept
		-- Trop de lots : les biens rejoignent le premier, rien n'est perdu.
		if position > DataSchema.LIMITS.fallenLots then
			local first = fallen[ids[1]]
			for _, good in kept do
				table.insert(first.goods, good)
			end
			fallen[lotId] = nil
			note(entries, path .. " : lot en trop, réuni avec le premier", true)
		end
	end
end

local function checkWaiting(entries: { Entry }, data: { [any]: any }, seen: { [any]: boolean })
	if data.attente == nil then
		return
	end
	local waiting = checkTable(entries, data, "attente", "attente", false) :: { [any]: any }
	checkMap(entries, waiting, "items", "attente.items", false, checkItem)
	for uid, item in waiting.items do
		if not isIdText(uid) or not DataSchema.isItem(item) then
			waiting.items[uid] = nil
			note(entries, "attente.items." .. uid .. " : refusé par le schéma, retiré", true)
		elseif seen[uid] then
			waiting.items[uid] = nil
			note(entries, "attente.items." .. uid .. " : copie retirée", true)
		end
	end
	checkMap(entries, waiting, "books", "attente.books", false, function(_, map, id, path)
		local book = map[id]
		if not isIdText(id) or type(book) ~= "table" or not isText(book.classId) then
			map[id] = nil
			note(entries, path .. " : livre illisible, retiré", true)
		end
	end)
end

local function setAside(data: { [any]: any }, kind: string, id: string, thing: any)
	local waiting = data.attente
	if type(waiting) ~= "table" then
		waiting = { items = {}, books = {} }
		data.attente = waiting
	end
	waiting[kind][id] = thing
end

-- Sac et coffres au-delà de MAX_ITEMS : les derniers objets non portés du sac passent en attente.
local function checkOverflow(entries: { Entry }, data: { [any]: any })
	if type(data.items) ~= "table" then
		return
	end
	local excess = DataSchema.bagCount(data) - DataSchema.MAX_ITEMS
	if excess <= 0 then
		return
	end
	local worn: { [any]: boolean } = {}
	if type(data.equippedWeaponId) == "string" then
		worn[data.equippedWeaponId] = true
	end
	if type(data.equipment) == "table" then
		for _, uid in data.equipment do
			worn[uid] = true
		end
	end
	local ids: { string } = {}
	for uid in data.items do
		if not worn[uid] then
			table.insert(ids, uid)
		end
	end
	table.sort(ids)
	local moved = 0
	while moved < excess and #ids > 0 do
		local uid = table.remove(ids) :: string
		setAside(data, "items", uid, data.items[uid])
		data.items[uid] = nil
		moved += 1
	end
	note(entries, "items : " .. moved .. " objet(s) au-delà du plafond mis en attente", true)
end

-- Deux livres d'une même classe (lot rendu après un rachat) : le profil serait refusé, le second attend.
local function checkDuplicateBooks(entries: { Entry }, data: { [any]: any })
	if type(data.books) ~= "table" then
		return
	end
	local ids: { string } = {}
	for id in data.books do
		table.insert(ids, id)
	end
	table.sort(ids, function(a, b)
		local first = data.books[a].state == "equipped"
		if first ~= (data.books[b].state == "equipped") then
			return first
		end
		return a < b
	end)
	local owned: { [string]: boolean } = {}
	for _, id in ids do
		local book = data.books[id]
		if owned[book.classId] and book.state == "free" then
			setAside(data, "books", id, book)
			data.books[id] = nil
			note(entries, "books." .. id .. " : classe en double, livre mis en attente", true)
		end
		owned[book.classId] = true
	end
end

local function checkHeld(entries: { Entry }, data: { [any]: any })
	if data.arbre ~= nil then
		checkTree(entries, data)
	end
	local seen: { [any]: boolean } = {}
	if type(data.items) == "table" then
		for uid in data.items do
			seen[uid] = true
		end
	end
	if type(data.townStorage) == "table" then
		for _, vault in data.townStorage do
			if type(vault) == "table" and type(vault.items) == "table" then
				for uid in vault.items do
					seen[uid] = true
				end
			end
		end
	end
	if type(data.crime) == "table" then
		checkFallen(entries, data.crime, seen)
	end
	checkWaiting(entries, data, seen)
	checkDuplicateBooks(entries, data)
	checkOverflow(entries, data)
end

-- Mémoire des quêtes rares : jamais remise à blanc (une quête déjà payée redeviendrait possible). Une entrée
-- abîmée de `faites` reste « faite » ; une quête en cours illisible est fermée sans récompense.
local function checkRareQuests(entries: { Entry }, data: { [any]: any })
	local state = data.quetesRares
	if type(state) ~= "table" then
		return
	end
	checkIdList(
		entries,
		state,
		"jours",
		"quetesRares.jours",
		DataSchema.LIMITS.rareDays,
		function(day: any): boolean
			return fitsRule(day, DAY)
		end
	)
	checkNumber(entries, state, "semaine", "quetesRares.semaine", COUNTER)
	checkNumber(entries, state, "derniere", "quetesRares.derniere", COUNTER)
	local faites =
		checkTable(entries, state, "faites", "quetesRares.faites", false) :: { [any]: any }
	for id, done in faites do
		if type(done) ~= "table" or not fitsRule(done.jour, DAY) or not isIdText(done.issue) then
			faites[id] = { jour = 0, issue = "expiree" }
			note(
				entries,
				"quetesRares.faites." .. show(id) .. " : illisible, gardée comme faite",
				true
			)
		end
	end
	local active = state.active
	if
		active ~= nil
		and not (
			type(active) == "table"
			and isIdText(active.id)
			and isFinite(active.debut)
			and isFinite(active.fin)
			and fitsRule(active.index, { integer = true, min = 1 })
			and fitsRule(active.count, COUNTER)
		)
	then
		state.active = nil
		note(entries, "quetesRares.active : illisible, fermée sans récompense", true)
	end
end

-- Les autres champs neufs portent des biens en attente : rien n'est retiré ni corrigé, seulement signalé.
local function checkPending(entries: { Entry }, data: { [any]: any })
	checkRareQuests(entries, data)
	local total = 0
	for _, name in DataSchema.PENDING_FIELDS do
		if data[name] ~= nil then
			if DataSchema.pendingProblem({ [name] = data[name] }) ~= nil then
				unrepairable(entries, name, data[name])
			end
			total += DataSchema.jsonSize(data[name]) or 0
		end
	end
	if total > DataSchema.LIMITS.pendingBytes then
		note(
			entries,
			"listes en attente : " .. total .. " octets, à vider (rien n'est retiré)",
			false
		)
	end
end

local function checkProfile(entries: { Entry }, data: { [any]: any })
	checkNumber(entries, data, "level", "level", LEVEL)
	checkNumber(entries, data, "xp", "xp", COUNT)
	checkNumber(entries, data, "ecus", "ecus", COUNTER)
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
	checkExtension(entries, data)
	-- Un champ absent n'est pas signalé ici : `migrate` l'ajoute, et `validate` le refuse s'il manque encore.
	if data.house ~= nil then
		checkHouse(entries, data)
	end
	if data.storage ~= nil then
		checkStorage(entries, data)
	end
	-- Champ de la version 9 : même règle, un champ absent est ajouté par `migrate`.
	if data.dialogueRewarded ~= nil then
		checkDialogueRewarded(entries, data)
	end
	-- Champ de la version 10 : même règle, un champ absent est ajouté par `migrate`.
	if data.specialization ~= nil then
		checkSpecialization(entries, data)
	end
	-- Dernier lieu visité : champ facultatif sans version, vérifié seulement s'il est présent.
	if data.lastPlace ~= nil then
		checkLastPlace(entries, data)
	end
	checkWorld(entries, data)
	checkHeld(entries, data)
	checkPending(entries, data)
end

local function pointTotal(level: number, rules: PointRules): number
	return rules.pointsPerLevel * level + rules.startingStatPoints * #rules.statNames
end

-- Niveau illisible, mais points intacts : le total des points ne dépend que du niveau, il suffit donc à le
-- retrouver exactement. Sans cela, le niveau retomberait à 1 et le joueur perdrait toute sa progression.
local function restoreLevel(entries: { Entry }, data: { [any]: any }, rules: PointRules)
	local level = data.level
	if isFinite(level) and level >= 1 and level <= DataHealth.MAX_PLAUSIBLE_LEVEL then
		return
	end
	-- Profil converti : les points ne disent plus le niveau, la conversion l'a noté.
	local tree = data.arbre
	if type(tree) == "table" and tree.converti == true then
		local old = tree.anciennesStats
		if type(old) == "table" and fitsRule(old.level, LEVEL) then
			data.level = old.level
			note(entries, "level : illisible, repris de la conversion (" .. old.level .. ")", true)
		end
		return
	end
	if type(data.stats) ~= "table" or not fitsRule(data.unspentPoints, COUNT) then
		return
	end
	local total = data.unspentPoints
	for _, name in rules.statNames do
		local points = data.stats[name]
		if not fitsRule(points, COUNT) then
			return
		end
		total += points
	end
	local found = (total - pointTotal(0, rules)) / rules.pointsPerLevel
	if fitsRule(found, LEVEL) then
		data.level = found
		note(entries, "level : illisible, retrouvé d'après les points (" .. found .. ")", true)
	end
end

-- Remet d'accord niveau et points : DataSchema.validate exige un total exact et un plafond par stat, donc
-- réparer l'un sans l'autre rendait le profil refusé. Le niveau fait foi ; aucun point n'est créé en plus.
local function checkPoints(entries: { Entry }, data: { [any]: any }, rules: PointRules)
	local stats = data.stats
	if type(data.arbre) == "table" and data.arbre.converti == true then
		local changed = data.unspentPoints ~= 0
		data.unspentPoints = 0
		for _, name in rules.statNames do
			changed = changed or stats[name] ~= rules.startingStatPoints
			stats[name] = rules.startingStatPoints
		end
		if changed then
			note(entries, "stats : profil converti, rien n'est réparti à la main", true)
		end
		return
	end
	local expected = pointTotal(data.level, rules)
	local cap = math.floor(expected * rules.maxStatShare)
	local spent = 0
	for _, name in rules.statNames do
		if stats[name] == nil then
			stats[name] = rules.startingStatPoints
			note(entries, "stats." .. name .. " : absente, remise à son départ", true)
		elseif stats[name] > cap then
			stats[name] = cap
			note(entries, "stats." .. name .. " : au-dessus du plafond, ramenée à " .. cap, true)
		end
		spent += stats[name]
	end
	if spent > expected then
		-- Plus de points placés que le niveau n'en donne : tout est rendu, le joueur les replace lui-même.
		spent = 0
		for _, name in rules.statNames do
			stats[name] = rules.startingStatPoints
			spent += rules.startingStatPoints
		end
		note(entries, "stats : trop de points pour le niveau, répartition remise à zéro", true)
	end
	if data.unspentPoints ~= expected - spent then
		data.unspentPoints = expected - spent
		note(
			entries,
			"unspentPoints : remis d'accord avec le niveau (" .. expected - spent .. ")",
			true
		)
	end
end

-- Parcourt le profil sur une copie et renvoie cette copie avec la liste des anomalies.
-- Montures : on garde tout ce qui est lisible, car elles se paient en écus.
local function checkMounts(entries: { Entry }, data: any)
	local value = data.mounts
	if value == nil or DataSchema.mountsValid(value) then
		return
	end
	local owned: { [string]: boolean } = {}
	local chosen: string? = nil
	if type(value) == "table" then
		if type(value.owned) == "table" then
			for id, held in value.owned do
				if type(id) == "string" and #id <= 64 and held then
					owned[id] = true
				end
			end
		end
		if type(value.chosen) == "string" then
			chosen = value.chosen
		end
	end
	data.mounts = { owned = owned, chosen = chosen }
	note(entries, "mounts : forme illisible, montures lisibles gardées", true)
end

-- Maîtrise d'arme : on garde les familles lisibles, une forme illisible ne bloque jamais le profil.
local function checkWeaponMastery(entries: { Entry }, data: any)
	local value = data.maitriseArmes
	if value == nil or DataSchema.weaponMasteryValid(value) then
		return
	end
	local kept: { [string]: any } = {}
	local count = 0
	if type(value) == "table" then
		for id, entry in value do
			if
				count < 64
				and type(id) == "string"
				and #id <= 32
				and DataSchema.weaponMasteryEntry(entry)
			then
				kept[id] = entry
				count += 1
			end
		end
	end
	data.maitriseArmes = kept
	note(entries, "maitriseArmes : forme illisible, familles lisibles gardées", true)
end

-- Réserve et gravure : on garde les entrées lisibles (un livre pris ne se reprend pas).
local function checkReserveGravure(entries: { Entry }, data: any)
	local value = data.reserveGravure
	if value == nil or DataSchema.reserveGravureValid(value) then
		return
	end
	local obtenus, livres = ReserveGravure.entries(value)
	data.reserveGravure = { obtenus = obtenus, livres = livres }
	note(entries, "reserveGravure : forme illisible, entrées lisibles gardées", true)
end

-- Hospice : les nombres lisibles sont gardés.
local function checkHospice(entries: { Entry }, data: any)
	local value = data.hospice
	if value == nil or DataSchema.hospiceValid(value) then
		return
	end
	local kept: { [string]: any } = {}
	for _, key in { "blessure", "jour", "aides", "total" } do
		local n = type(value) == "table" and value[key]
		if type(n) == "number" and n >= 0 and n < 1e12 then
			kept[key] = n
		end
	end
	data.hospice = kept
	note(entries, "hospice : forme illisible, nombres lisibles gardés", true)
end

-- Champs facultatifs des nouveaux systèmes : la version saine remplace l'abîmée, le reste du profil ne bouge pas.
local function checkOptionalSystems(entries: { Entry }, data: any)
	for _, name in ProfilFacultatif.CHAMPS do
		if not ProfilFacultatif.sain(name, data[name]) then
			data[name] = ProfilFacultatif.nettoyer(name, data[name])
			note(entries, name .. " : illisible en partie, le lisible est gardé", true)
		end
	end
end

-- Compteur d'éclats de la Fêlure : jamais refusé. Ouverture lisible mais nombre illisible : compté comme plein.
local function checkRiftShards(entries: { Entry }, data: any)
	local value = data.felure
	if value == nil then
		return
	end
	if type(value) ~= "table" or type(value.id) ~= "string" or #value.id > 64 then
		data.felure = nil
		note(entries, "felure : illisible, retiré", true)
	elseif
		type(value.pris) ~= "number"
		or value.pris % 1 ~= 0
		or value.pris < 0
		or value.pris > DataSchema.LIMITS.counter
	then
		value.pris = RiftData.PER_PLAYER
		note(entries, "felure.pris : illisible, limite comptée comme atteinte", true)
	end
end

local function scan(data: any, rules: PointRules?): (any, { Entry })
	local entries: { Entry } = {}
	if type(data) ~= "table" then
		note(entries, "donnée : table attendue, reçu " .. type(data), false)
		return data, entries
	end
	local copy = deepCopy(data)
	if rules ~= nil then
		restoreLevel(entries, copy, rules)
	end
	checkProfile(entries, copy)
	checkMounts(entries, copy)
	checkWeaponMastery(entries, copy)
	checkReserveGravure(entries, copy)
	checkHospice(entries, copy)
	checkOptionalSystems(entries, copy)
	checkRiftShards(entries, copy)
	if rules ~= nil then
		checkPoints(entries, copy, rules)
	end
	return copy, entries
end

-- Liste les anomalies du profil sans rien modifier. `ok` vaut vrai si le profil est sain.
-- `rules` (PlayerDefaults) ajoute le contrôle du total des points ; à ne donner que pour un profil déjà migré.
function DataHealth.inspect(data: any, rules: PointRules?): Report
	local _, entries = scan(data, rules)
	local problems: { string } = {}
	for _, entry in entries do
		table.insert(problems, entry.message)
	end
	return { ok = #problems == 0, problems = problems }
end

-- Renvoie une copie réparée du profil et la liste des réparations effectuées. Les anomalies sans
-- réparation sûre restent dans la copie telles quelles (elles ne figurent pas dans la liste).
function DataHealth.repair(data: any, rules: PointRules?): (any, { string })
	local repaired, entries = scan(data, rules)
	local repairs: { string } = {}
	for _, entry in entries do
		if entry.fixed then
			table.insert(repairs, entry.message)
		end
	end
	return repaired, repairs
end

return DataHealth
