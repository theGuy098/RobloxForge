--!strict
-- Document de marché partagé par tous les serveurs : le carnet d'une tranche de marchandises d'une ville, les
-- opérations déjà appliquées et les prix des derniers jours. Logique pure : `apply` est la fonction donnée à
-- UpdateAsync, qui la rappelle autant de fois qu'il le faut si un autre serveur écrit en même temps.
--
-- Une opération arrive avec ce que le joueur engage (déjà sorti de son sac) et repart avec ce qui lui revient. Elle
-- porte un numéro ; la rejouer rend le même résultat sans rien changer. C'est ce qui permet de renvoyer sans crainte
-- une écriture dont la réponse s'est perdue : pas de double achat, pas d'objet en double, rien de perdu.
-- `back` : ce qui n'a pas servi (retourne au sac). `claim` : ce que le marché livre (va au dépôt de CETTE ville).

local Market = require("./Market")

export type Bundle = {
	ecus: number,
	goods: { [string]: number },
	details: { [string]: any },
}
export type Op = {
	id: string, -- « joueur:numéro »
	player: string,
	kind: string, -- sell, buyOrder, buyNow, sellNow, cancel, sweep
	town: string,
	shard: number,
	itemKey: string?,
	quantity: number?,
	unitPrice: number?,
	orderId: string?,
	escrow: Bundle,
	classId: string?,
	vip: boolean?,
	elsewhere: number?, -- annonces du joueur dans les autres tranches de la ville
	at: number,
}
export type Outcome = {
	ok: boolean,
	reason: string?,
	filled: number,
	fee: number,
	orderId: string?,
	back: Bundle,
	claim: Bundle,
}
export type Entry = {
	at: number,
	out: Outcome?, -- absent d'une opération confirmée
	t: number?, -- instant de la confirmation
}
export type DayPrices = { d: number, n: number, g: number, lo: number, hi: number }
export type Doc = {
	book: Market.Book,
	ops: { [string]: Entry },
	hist: { [string]: { DayPrices } },
}
export type Filter = {
	side: string?,
	kind: string?,
	ids: { string }?, -- identifiants de base voulus (le client traduit un nom cherché en identifiants)
	rarity: string?,
	minPrice: number?,
	maxPrice: number?,
	minLevel: number?,
	maxLevel: number?,
	sort: string?, -- price_asc, price_desc, recent
	page: number?,
}
export type History = {
	days: { DayPrices },
	quantity: number,
	average: number?,
	low: number?,
	high: number?,
}

export type Town = {
	rules: Market.Market,
	shardOf: (itemKey: string) -> number,
	docKey: (town: string, shard: number) -> string,
	shardOfOrder: (orderId: string) -> (string?, number?),
	open: (raw: any, town: string, shard: number) -> Doc,
	apply: (raw: any, op: Op, now: number) -> (Doc, Outcome, { Market.Fill }),
	confirm: (
		raw: any,
		town: string,
		shard: number,
		player: string,
		floor: number,
		now: number
	) -> Doc,
	holds: (doc: Doc, player: string, now: number) -> boolean,
	orderCount: (doc: Doc, player: string) -> number,
	search: (
		docs: { Doc },
		filter: Filter,
		player: string,
		now: number
	) -> ({ Market.Order }, number),
	history: (docs: { Doc }, key: string, now: number) -> History,
	totals: (doc: Doc) -> (number, { [string]: number }),
}

local MarketTown = {}

local DAY = 86400

local function copy(value: any): any
	if type(value) ~= "table" then
		return value
	end
	local result: { [any]: any } = {}
	for k, v in value :: { [any]: any } do
		result[k] = copy(v)
	end
	return result
end
MarketTown.copy = copy

function MarketTown.bundle(): Bundle
	return { ecus = 0, goods = {}, details = {} }
end

local function count(map: { [any]: any }): number
	local n = 0
	for _ in map do
		n += 1
	end
	return n
end

-- « 123:7 » -> « 123 », 7.
function MarketTown.parseId(id: string): (string?, number?)
	local player, seq = string.match(id, "^(.+):(%d+)$")
	return player, tonumber(seq)
end

-- Clé d'historique : une marchandise empilable garde la sienne ; un objet unique compte avec ses semblables.
function MarketTown.historyKey(itemKey: string, detail: any): string
	if type(detail) == "table" then
		if detail.defId ~= nil then
			return string.format("item~%s~%s", tostring(detail.defId), tostring(detail.rarity))
		elseif detail.classId ~= nil then
			return "book~" .. tostring(detail.classId)
		end
	end
	return itemKey
end

function MarketTown.new(data: any): Town
	local rules = Market.new(data)
	local town = { rules = rules } :: Town

	function town.shardOf(itemKey: string): number
		local hash = 0
		for i = 1, #itemKey do
			hash = (hash * 31 + string.byte(itemKey, i)) % 1000003
		end
		return hash % data.shards
	end

	function town.docKey(townId: string, shard: number): string
		return string.format("%s/%02d", townId, shard)
	end

	local function prefixOf(townId: string, shard: number): string
		return string.format("%s.%02d", townId, shard)
	end

	function town.shardOfOrder(orderId: string): (string?, number?)
		local townId, shard = string.match(orderId, "^([%w_]+)%.(%d%d)%-%d+$")
		local index = tonumber(shard)
		if townId == nil or index == nil or index >= data.shards then
			return nil, nil
		end
		return townId, index
	end

	function town.open(raw: any, townId: string, shard: number): Doc
		if type(raw) == "table" and type(raw.book) == "table" then
			local doc = copy(raw)
			doc.ops = doc.ops or {}
			doc.hist = doc.hist or {}
			return doc
		end
		local book = rules.newBook(townId)
		book.prefix = prefixOf(townId, shard)
		return { book = book, ops = {}, hist = {} }
	end

	local function purge(doc: Doc, now: number)
		for id, entry in doc.ops do
			local limit = if entry.t ~= nil then data.tombstoneSeconds else data.orphanSeconds
			if now - (entry.t or entry.at) > limit then
				doc.ops[id] = nil
			end
		end
	end

	local function record(doc: Doc, fills: { Market.Fill }, now: number)
		local today = math.floor(now / DAY)
		for _, fill in fills do
			local buyer = doc.book.claims[fill.buyerId]
			local detail = if buyer ~= nil then buyer.details[fill.itemKey] else nil
			local key = MarketTown.historyKey(fill.itemKey, detail)
			local days = doc.hist[key]
			if days == nil then
				-- Place comptée : la marchandise dont la dernière vente est la plus ancienne laisse la sienne.
				if count(doc.hist) >= data.historyGoods then
					local oldest, oldestDay = nil, math.huge
					for other, list in doc.hist do
						local last = list[#list]
						local day = if last ~= nil then last.d else 0
						if day < oldestDay or (day == oldestDay and other < (oldest or "~~")) then
							oldest, oldestDay = other, day
						end
					end
					if oldest ~= nil then
						doc.hist[oldest] = nil
					end
				end
				days = {}
				doc.hist[key] = days
			end
			local last = days[#days]
			if last == nil or last.d < today then
				last = { d = today, n = 0, g = 0, lo = fill.unitPrice, hi = fill.unitPrice }
				table.insert(days, last)
				while #days > data.historyDays do
					table.remove(days, 1)
				end
			end
			last.n += fill.quantity
			last.g += fill.quantity * fill.unitPrice
			last.lo = math.min(last.lo, fill.unitPrice)
			last.hi = math.max(last.hi, fill.unitPrice)
		end
	end

	local function run(doc: Doc, op: Op, wallet: any, now: number): any
		local book = doc.book
		if op.kind == "sweep" then
			return { ok = true, fills = {}, filled = 0, fee = 0 }
		elseif op.kind == "cancel" then
			local ok, reason = rules.cancel(book, op.player, op.orderId or "")
			return { ok = ok, reason = reason, fills = {}, filled = 0, fee = 0 }
		end
		local posts = op.kind == "sell" or op.kind == "buyOrder"
		if posts and count(book.orders) >= data.maxOrdersPerShard then
			return { ok = false, reason = "market_full", fills = {}, filled = 0, fee = 0 }
		end
		local action: any = if op.kind == "sell"
			then rules.createSellOrder
			elseif op.kind == "buyOrder" then rules.createBuyOrder
			elseif op.kind == "buyNow" then rules.buyNow
			else rules.sellNow
		return action(book, wallet, {
			playerId = op.player,
			classId = op.classId,
			vip = op.vip,
			activeElsewhere = op.elsewhere,
		}, op.itemKey or "", op.quantity or 0, op.unitPrice or 0, now)
	end

	function town.apply(raw: any, op: Op, now: number): (Doc, Outcome, { Market.Fill })
		local doc = town.open(raw, op.town, op.shard)
		local known = doc.ops[op.id]
		if known ~= nil then
			-- Déjà fait. Une opération confirmée n'a plus rien à rendre.
			local out: Outcome = known.out
				or {
					ok = false,
					reason = "already_done",
					filled = 0,
					fee = 0,
					back = MarketTown.bundle(),
					claim = MarketTown.bundle(),
				}
			return doc, copy(out), {}
		end
		purge(doc, now)
		rules.expire(doc.book, now)

		local wallet = copy(op.escrow)
		local result = run(doc, op, wallet, now)
		record(doc, result.fills, now)

		-- Le marché remet au joueur tout ce qu'il a pour lui dans cette tranche.
		local claim = doc.book.claims[op.player] or MarketTown.bundle()
		doc.book.claims[op.player] = nil
		local outcome: Outcome = {
			ok = result.ok,
			reason = result.reason,
			filled = result.filled,
			fee = result.fee,
			orderId = result.orderId,
			back = wallet,
			claim = claim :: any,
		}
		doc.ops[op.id] = { at = now, out = copy(outcome) }
		return doc, outcome, result.fills
	end

	-- Le profil du joueur est sauvegardé sans ses opérations de numéro inférieur à `floor` : plus personne ne peut
	-- les renvoyer. Leur résultat s'efface, leur numéro reste reconnu un moment.
	function town.confirm(
		raw: any,
		townId: string,
		shard: number,
		player: string,
		floor: number,
		now: number
	): Doc
		local doc = town.open(raw, townId, shard)
		for id, entry in doc.ops do
			local owner, seq = MarketTown.parseId(id)
			if owner == player and seq ~= nil and seq < floor and entry.t == nil then
				doc.ops[id] = { at = entry.at, t = now }
			end
		end
		purge(doc, now)
		return doc
	end

	-- Vrai si le marché a quelque chose à remettre au joueur : dépôt, ou annonce échue.
	function town.holds(doc: Doc, player: string, now: number): boolean
		if doc.book.claims[player] ~= nil then
			return true
		end
		for _, order in doc.book.orders do
			if order.owner == player and order.expiresAt <= now then
				return true
			end
		end
		return false
	end

	function town.orderCount(doc: Doc, player: string): number
		return rules.activeOrders(doc.book, player)
	end

	local function baseOf(order: Market.Order): (string, string?, number?)
		local detail = order.detail
		if type(detail) == "table" then
			return tostring(detail.defId or detail.classId), detail.rarity, detail.itemLevel
		end
		local id = string.match(order.itemKey, "^%a+:(.+)$") or ""
		local base, rarity = string.match(id, "^(.-)@(%a+)$")
		return base or id, rarity or "commun", nil
	end

	function town.search(
		docs: { Doc },
		filter: Filter,
		_player: string,
		now: number
	): ({ Market.Order }, number)
		local wanted: { [string]: boolean }? = nil
		if filter.ids ~= nil then
			local set: { [string]: boolean } = {}
			for _, id in filter.ids do
				set[id] = true
			end
			wanted = set
		end
		local found: { Market.Order } = {}
		for _, doc in docs do
			for _, order in doc.book.orders do
				local base, rarity, level = baseOf(order)
				if
					order.expiresAt > now
					and (filter.side == nil or order.side == filter.side)
					and (filter.kind == nil or string.match(order.itemKey, "^%a+") == filter.kind)
					and (wanted == nil or wanted[base])
					and (filter.rarity == nil or rarity == filter.rarity)
					and (filter.minPrice == nil or order.unitPrice >= filter.minPrice)
					and (filter.maxPrice == nil or order.unitPrice <= filter.maxPrice)
					and (filter.minLevel == nil or (level or 0) >= filter.minLevel)
					and (filter.maxLevel == nil or (level or 0) <= filter.maxLevel)
				then
					table.insert(found, order)
				end
			end
		end
		local sort = filter.sort or "price_asc"
		table.sort(found, function(a: Market.Order, b: Market.Order): boolean
			if sort == "recent" and a.createdAt ~= b.createdAt then
				return a.createdAt > b.createdAt
			elseif sort ~= "recent" and a.unitPrice ~= b.unitPrice then
				if sort == "price_desc" then
					return a.unitPrice > b.unitPrice
				end
				return a.unitPrice < b.unitPrice
			end
			return a.id < b.id
		end)
		local total = #found
		local size = data.pageSize
		local first = (math.max(1, filter.page or 1) - 1) * size
		local page: { Market.Order } = {}
		for i = first + 1, math.min(total, first + size) do
			table.insert(page, found[i])
		end
		return page, total
	end

	-- Ventes des derniers jours, toutes tranches réunies (un objet unique peut être dans n'importe laquelle).
	function town.history(docs: { Doc }, key: string, now: number): History
		local byDay: { [number]: DayPrices } = {}
		local first = math.floor(now / DAY) - data.historyDays + 1
		for _, doc in docs do
			for _, day in (doc.hist[key] or {}) :: { DayPrices } do
				if day.d >= first then
					local sum = byDay[day.d]
					if sum == nil then
						byDay[day.d] = table.clone(day)
					else
						sum.n += day.n
						sum.g += day.g
						sum.lo = math.min(sum.lo, day.lo)
						sum.hi = math.max(sum.hi, day.hi)
					end
				end
			end
		end
		local history: History = { days = {}, quantity = 0 }
		local gross = 0
		for _, day in byDay do
			table.insert(history.days, day)
			history.quantity += day.n
			gross += day.g
			history.low = math.min(history.low or day.lo, day.lo)
			history.high = math.max(history.high or day.hi, day.hi)
		end
		table.sort(history.days, function(a: DayPrices, b: DayPrices): boolean
			return a.d < b.d
		end)
		if history.quantity > 0 then
			history.average = gross / history.quantity
		end
		return history
	end

	function town.totals(doc: Doc): (number, { [string]: number })
		return rules.totals(doc.book)
	end

	return town
end

return MarketTown
