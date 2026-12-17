--!strict
-- Schéma versionné du profil joueur : valeurs par défaut, migrations, validation.
-- Logique pure : les réglages (noms de stats, points par niveau…) sont injectés.

export type Defaults = {
	startingLevel: number,
	pointsPerLevel: number,
	maxStatShare: number,
	statNames: { string },
	startingEcus: number,
	startingCategory: string,
	classIds: { string },
	startingStatPoints: number,
}

export type PlayerData = {
	schemaVersion: number,
	createdAt: number,
	lastSeen: number,
	level: number,
	xp: number,
	unspentPoints: number,
	stats: { [string]: number },
	classId: string?,
	classChangedAt: number,
	introSeen: boolean,
	skills: { [string]: { level: number, xp: number, windowStart: number, windowXp: number } },
	consumables: { [string]: number },
	forgeLevel: number,
	forgeXp: number,
	materials: { [string]: number },
	items: {
		[string]: {
			defId: string,
			itemLevel: number,
			rarity: string,
			power: number,
			damaged: boolean,
		},
	},
	books: { [string]: { classId: string, state: string } },
	ecus: number,
	equippedWeaponId: string?,
	-- Armures portées : emplacement (casque, plastron, bottes) -> identifiant d'objet. Facultatif.
	equipment: { [string]: string }?,
	vip: { active: boolean, expiresAt: number },
	matchmaking: { equipmentScore: number, questScore: number, category: string },
	-- PNJ : lieux découverts et quêtes secondaires. Facultatifs (absents des profils plus anciens),
	-- donc sans changement de version.
	discovered: { [string]: boolean }?,
	quests: { active: { [string]: number }, done: { [string]: boolean } }?,
	-- Achats du jour chez les marchands PNJ : clé "<pnj>|<offre>" -> { day, count }. Facultatif.
	shopBuys: { [string]: { day: number, count: number } }?,
	-- Coffres ouverts : identifiant du coffre -> instant (os.time) où il sera de nouveau disponible. Facultatif.
	chests: { [string]: number }?,
	-- Panneau du destin : XP cumulée par branche de spécialisation. Facultatif.
	destiny: { [string]: number }?,
	-- Marché : ce qu'il détient pour le joueur, par ville (voir logic/MarketLedger). Facultatif.
	market: {
		[string]: {
			ecus: number,
			goods: { [string]: number },
			details: { [string]: any },
		},
	}?,
}

export type Schema = {
	currentVersion: number,
	default: (now: number) -> PlayerData,
	migrate: (raw: any, now: number) -> (PlayerData?, { string }, string?),
	validate: (data: any) -> (boolean, string?),
}

local CURRENT_VERSION = 6

local DataSchema = {}

-- Plafond d'objets fabriqués ou achetés par profil (limite DataStore de 4 Mo). Très généreux.
DataSchema.MAX_ITEMS = 2000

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

function DataSchema.new(defaults: Defaults): Schema
	local knownClasses: { [string]: boolean } = {}
	for _, id in defaults.classIds do
		knownClasses[id] = true
	end

	local function default(now: number): PlayerData
		local stats: { [string]: number } = {}
		for _, name in defaults.statNames do
			stats[name] = defaults.startingStatPoints
		end
		return {
			schemaVersion = CURRENT_VERSION,
			createdAt = now,
			lastSeen = now,
			level = defaults.startingLevel,
			xp = 0,
			unspentPoints = defaults.pointsPerLevel * defaults.startingLevel,
			stats = stats,
			classId = nil,
			classChangedAt = 0,
			introSeen = false,
			skills = {},
			consumables = {},
			forgeLevel = 0,
			forgeXp = 0,
			materials = {},
			items = {},
			books = {},
			ecus = defaults.startingEcus,
			vip = { active = false, expiresAt = 0 },
			matchmaking = {
				equipmentScore = 0,
				questScore = 0,
				category = defaults.startingCategory,
			},
			discovered = {},
			quests = { active = {}, done = {} },
		}
	end

	-- migrations[n] transforme un profil de version n - 1 en profil de version n.
	local migrations: { [number]: (data: any, now: number) -> any } = {
		-- Version 0 : prototype d'avant la phase 3 (clés Level, Gold, LastSeen).
		[1] = function(data: any, now: number): any
			local base = default(now)
			local legacy = data :: { [string]: any }
			local level = legacy.Level
			if type(level) == "number" and level >= 1 and math.floor(level) == level then
				base.level = level
				base.unspentPoints = defaults.pointsPerLevel * level
			end
			local gold = legacy.Gold
			if type(gold) == "number" and gold >= 0 then
				base.ecus = math.floor(gold)
			end
			local lastSeen = legacy.LastSeen
			if type(lastSeen) == "number" then
				base.lastSeen = lastSeen
			end
			-- La forme v1 n'a ni livres ni date de changement de classe.
			local shaped = base :: any
			shaped.schemaVersion = 1
			shaped.books = nil
			shaped.classChangedAt = nil
			-- Avant la version 3, aucune stat n'avait de point de départ.
			for name in shaped.stats do
				shaped.stats[name] = 0
			end
			return shaped
		end,
		-- Version 2 (phase 5) : livres de classe et date du dernier changement de classe.
		[2] = function(data: any, _now: number): any
			local upgraded = data :: { [string]: any }
			upgraded.schemaVersion = 2
			upgraded.books = upgraded.books or {}
			upgraded.classChangedAt = upgraded.classChangedAt or 0
			return upgraded
		end,
		-- Version 3 : points de départ offerts dans chaque stat (10 par stat).
		[3] = function(data: any, _now: number): any
			local upgraded = data :: { [string]: any }
			upgraded.schemaVersion = 3
			local stats = upgraded.stats :: { [string]: number }
			for _, name in defaults.statNames do
				stats[name] = (stats[name] or 0) + defaults.startingStatPoints
			end
			return upgraded
		end,
		-- Version 4 : cinématique d'arrivée (jouée une seule fois par joueur).
		[4] = function(data: any, _now: number): any
			local upgraded = data :: { [string]: any }
			upgraded.schemaVersion = 4
			if upgraded.introSeen == nil then
				upgraded.introSeen = false
			end
			return upgraded
		end,
		-- Version 5 : forge, matériaux et objets fabriqués (phase 6).
		[5] = function(data: any, _now: number): any
			local upgraded = data :: { [string]: any }
			upgraded.schemaVersion = 5
			upgraded.forgeLevel = upgraded.forgeLevel or 0
			upgraded.forgeXp = upgraded.forgeXp or 0
			upgraded.materials = upgraded.materials or {}
			upgraded.items = upgraded.items or {}
			return upgraded
		end,
		-- Version 6 : artisanat hors forge et consommables (phase 7).
		[6] = function(data: any, _now: number): any
			local upgraded = data :: { [string]: any }
			upgraded.schemaVersion = 6
			upgraded.skills = upgraded.skills or {}
			upgraded.consumables = upgraded.consumables or {}
			return upgraded
		end,
	}

	local function migrate(raw: any, now: number): (PlayerData?, { string }, string?)
		local steps: { string } = {}
		if type(raw) ~= "table" then
			return nil, steps, "profile data is not a table"
		end
		local data: any = deepCopy(raw)
		local version = (data :: { [string]: any }).schemaVersion
		if version == nil then
			version = 0
		end
		if type(version) ~= "number" or math.floor(version) ~= version or version < 0 then
			return nil, steps, "invalid schemaVersion"
		end
		if version > CURRENT_VERSION then
			return nil, steps, "profile written by a newer version of the game"
		end
		-- Un profil vierge (table vide, jamais utilisé) reçoit simplement les valeurs par défaut.
		if next(data :: { [any]: any }) == nil then
			return default(now), steps, nil
		end
		for target = (version :: number) + 1, CURRENT_VERSION do
			local step = migrations[target]
			if step == nil then
				return nil, steps, "missing migration to version " .. tostring(target)
			end
			local ok, result = pcall(step, data, now)
			if not ok then
				return nil,
					steps,
					"migration to version " .. tostring(target) .. " failed: " .. tostring(result)
			end
			data = result
			table.insert(steps, string.format("v%d->v%d", target - 1, target))
		end
		return data :: PlayerData, steps, nil
	end

	-- L'infini passe le test « entier » (math.floor(inf) == inf) : il est donc refusé à part.
	local function isNonNegativeInteger(value: any): boolean
		return type(value) == "number"
			and value == value
			and value ~= math.huge
			and value >= 0
			and math.floor(value) == value
	end

	local function validate(data: any): (boolean, string?)
		if type(data) ~= "table" then
			return false, "not a table"
		end
		local d = data :: { [string]: any }
		if d.schemaVersion ~= CURRENT_VERSION then
			return false, "wrong schemaVersion"
		end
		if type(d.level) ~= "number" or d.level < 1 or math.floor(d.level) ~= d.level then
			return false, "invalid level"
		end
		if not isNonNegativeInteger(d.xp) then
			return false, "invalid xp"
		end
		if not isNonNegativeInteger(d.ecus) then
			return false, "invalid ecus"
		end
		if not isNonNegativeInteger(d.unspentPoints) then
			return false, "invalid unspentPoints"
		end
		if type(d.stats) ~= "table" then
			return false, "invalid stats"
		end
		local total = d.unspentPoints :: number
		-- Points totaux : 3 par niveau, plus les points de départ offerts dans chaque stat.
		local expectedTotal = defaults.pointsPerLevel * (d.level :: number)
			+ defaults.startingStatPoints * #defaults.statNames
		local cap = math.floor(expectedTotal * defaults.maxStatShare)
		for _, name in defaults.statNames do
			local points = (d.stats :: { [string]: any })[name]
			if not isNonNegativeInteger(points) then
				return false, "invalid stat " .. name
			end
			if (points :: number) > cap then
				return false, "stat above cap: " .. name
			end
			total += points :: number
		end
		if total ~= expectedTotal then
			return false, "inconsistent point total"
		end
		if d.classId ~= nil and (type(d.classId) ~= "string" or not knownClasses[d.classId]) then
			return false, "invalid classId"
		end
		if type(d.introSeen) ~= "boolean" then
			return false, "invalid introSeen"
		end
		if d.equippedWeaponId ~= nil and type(d.equippedWeaponId) ~= "string" then
			return false, "invalid equipped weapon"
		end
		if d.equipment ~= nil then
			if type(d.equipment) ~= "table" then
				return false, "invalid equipment"
			end
			for slot, uid in d.equipment :: { [any]: any } do
				if type(slot) ~= "string" or type(uid) ~= "string" then
					return false, "invalid equipment slot"
				end
			end
		end
		if not isNonNegativeInteger(d.forgeLevel) or not isNonNegativeInteger(d.forgeXp) then
			return false, "invalid forge"
		end
		if type(d.materials) ~= "table" or type(d.items) ~= "table" then
			return false, "invalid inventory"
		end
		for materialId, count in d.materials :: { [any]: any } do
			if type(materialId) ~= "string" or not isNonNegativeInteger(count) then
				return false, "invalid material"
			end
		end
		local itemCount = 0
		for itemId, item in d.items :: { [any]: any } do
			itemCount += 1
			if
				type(itemId) ~= "string"
				or type(item) ~= "table"
				or type(item.defId) ~= "string"
				or type(item.rarity) ~= "string"
				or type(item.power) ~= "number"
				or type(item.damaged) ~= "boolean"
				or not isNonNegativeInteger(item.itemLevel)
			then
				return false, "invalid item"
			end
		end
		if itemCount > DataSchema.MAX_ITEMS then
			return false, "too many items"
		end
		if type(d.skills) ~= "table" or type(d.consumables) ~= "table" then
			return false, "invalid crafting"
		end
		for activity, skill in d.skills :: { [any]: any } do
			if
				type(activity) ~= "string"
				or type(skill) ~= "table"
				or not isNonNegativeInteger(skill.level)
				or not isNonNegativeInteger(skill.xp)
				or not isNonNegativeInteger(skill.windowXp)
				or type(skill.windowStart) ~= "number"
			then
				return false, "invalid skill"
			end
		end
		for consumableId, count in d.consumables :: { [any]: any } do
			if type(consumableId) ~= "string" or not isNonNegativeInteger(count) then
				return false, "invalid consumable"
			end
		end
		if not isNonNegativeInteger(d.classChangedAt) then
			return false, "invalid classChangedAt"
		end
		if type(d.books) ~= "table" then
			return false, "invalid books"
		end
		local owned: { [string]: boolean } = {}
		local equippedCount = 0
		local bookCount = 0
		for bookId, book in d.books :: { [any]: any } do
			bookCount += 1
			if type(bookId) ~= "string" or bookId == "" or type(book) ~= "table" then
				return false, "invalid book"
			end
			if type(book.classId) ~= "string" or not knownClasses[book.classId] then
				return false, "invalid book class"
			end
			if owned[book.classId] then
				return false, "duplicate class book"
			end
			owned[book.classId] = true
			if book.state == "equipped" then
				equippedCount += 1
				if book.classId ~= d.classId then
					return false, "equipped book does not match class"
				end
			elseif book.state ~= "free" then
				return false, "invalid book state"
			end
		end
		if bookCount > 1000 then
			return false, "too many books"
		end
		if d.classId ~= nil and equippedCount ~= 1 then
			return false, "class without equipped book"
		end
		if d.classId == nil and equippedCount ~= 0 then
			return false, "equipped book without class"
		end
		local vip = d.vip
		if
			type(vip) ~= "table"
			or type(vip.active) ~= "boolean"
			or type(vip.expiresAt) ~= "number"
		then
			return false, "invalid vip"
		end
		local mm = d.matchmaking
		if
			type(mm) ~= "table"
			or type(mm.equipmentScore) ~= "number"
			or type(mm.questScore) ~= "number"
			or type(mm.category) ~= "string"
		then
			return false, "invalid matchmaking"
		end
		if d.market ~= nil then
			if type(d.market) ~= "table" then
				return false, "invalid market"
			end
			for cityId, held in d.market :: { [any]: any } do
				if
					type(cityId) ~= "string"
					or type(held) ~= "table"
					or not isNonNegativeInteger(held.ecus)
					or type(held.goods) ~= "table"
					or type(held.details) ~= "table"
				then
					return false, "invalid market deposit"
				end
				for itemKey, count in held.goods :: { [any]: any } do
					if type(itemKey) ~= "string" or not isNonNegativeInteger(count) then
						return false, "invalid market good"
					end
				end
			end
		end
		if d.shopBuys ~= nil then
			if type(d.shopBuys) ~= "table" then
				return false, "invalid shopBuys"
			end
			for key, entry in d.shopBuys :: { [any]: any } do
				if
					type(key) ~= "string"
					or type(entry) ~= "table"
					or not isNonNegativeInteger(entry.day)
					or not isNonNegativeInteger(entry.count)
				then
					return false, "invalid shopBuys entry"
				end
			end
		end
		if d.chests ~= nil then
			if type(d.chests) ~= "table" then
				return false, "invalid chests"
			end
			for key, readyAt in d.chests :: { [any]: any } do
				if type(key) ~= "string" or type(readyAt) ~= "number" then
					return false, "invalid chest entry"
				end
			end
		end
		if d.destiny ~= nil then
			if type(d.destiny) ~= "table" then
				return false, "invalid destiny"
			end
			for key, xp in d.destiny :: { [any]: any } do
				if type(key) ~= "string" or type(xp) ~= "number" or xp < 0 then
					return false, "invalid destiny entry"
				end
			end
		end
		if d.discovered ~= nil then
			if type(d.discovered) ~= "table" then
				return false, "invalid discovered"
			end
			for placeId, found in d.discovered :: { [any]: any } do
				if type(placeId) ~= "string" or type(found) ~= "boolean" then
					return false, "invalid discovered place"
				end
			end
		end
		if d.quests ~= nil then
			local q = d.quests
			if type(q) ~= "table" or type(q.active) ~= "table" or type(q.done) ~= "table" then
				return false, "invalid quests"
			end
			for questId, progress in q.active :: { [any]: any } do
				if type(questId) ~= "string" or not isNonNegativeInteger(progress) then
					return false, "invalid active quest"
				end
			end
			for questId, done in q.done :: { [any]: any } do
				if type(questId) ~= "string" or type(done) ~= "boolean" then
					return false, "invalid done quest"
				end
			end
		end
		return true, nil
	end

	return {
		currentVersion = CURRENT_VERSION,
		default = default,
		migrate = migrate,
		validate = validate,
	}
end

return DataSchema
