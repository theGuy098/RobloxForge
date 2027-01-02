--!strict
-- Marché d'une ville : ordres de vente et d'achat entre joueurs, appariement par prix puis
-- ancienneté, achat partiel, taxes, expiration et annulation.
-- Logique pure et déterministe : données et horloge (`now`, en secondes) injectées.
--
-- Conservation stricte :
--   * les écus et marchandises engagés quittent le portefeuille et sont séquestrés dans l'ordre ;
--   * tout ce qui revient à un joueur (achat, produit de vente, remboursement) va dans son dépôt
--     (`book.claims`) de CETTE ville : à lui de venir chercher et de transporter ;
--   * seuls les taxes et frais sortent du jeu, comptés dans `book.burned`.
-- Chaque opération valide tout avant de modifier quoi que ce soit : un refus ne change rien.

export type Wallet = {
	ecus: number,
	goods: { [string]: number },
	-- Propriétés des objets uniques (clés "item:<uid>" ou "book:<uid>"), qui les suivent partout.
	details: { [string]: any }?,
}

-- Identité fournie par le serveur, jamais par le client.
export type Trader = {
	playerId: string,
	classId: string?,
	vip: boolean?,
	activeElsewhere: number?, -- ordres actifs du joueur dans les autres villes
}

export type Order = {
	id: string,
	seq: number,
	side: string, -- "sell" ou "buy"
	owner: string,
	itemKey: string,
	unitPrice: number,
	remaining: number,
	taxRate: number, -- figé à la création (ordres de vente), 0 pour un achat
	createdAt: number,
	expiresAt: number,
	detail: any,
}

export type Claim = {
	ecus: number,
	goods: { [string]: number },
	details: { [string]: any },
}

export type Book = {
	cityId: string,
	-- Début des identifiants d'annonce ; la ville par défaut. Sert quand une ville a plusieurs carnets.
	prefix: string?,
	nextSeq: number,
	orders: { [string]: Order },
	claims: { [string]: Claim },
	burned: number,
}

export type Fill = {
	sellerId: string,
	buyerId: string,
	itemKey: string,
	quantity: number,
	unitPrice: number,
	tax: number,
	restingOrderId: string,
}

export type Result = {
	ok: boolean,
	reason: string?,
	orderId: string?, -- présent si un reliquat reste en carnet
	fills: { Fill },
	filled: number,
	fee: number,
}

export type Market = {
	newBook: (cityId: string) -> Book,
	rates: (classId: string?, vip: boolean?, cityId: string?) -> (number, number),
	saleTax: (gross: number, taxRate: number) -> number,
	listingFee: (total: number, feeRate: number) -> number,
	createSellOrder: (
		book: Book,
		wallet: Wallet,
		trader: Trader,
		itemKey: string,
		quantity: number,
		unitPrice: number,
		now: number
	) -> Result,
	createBuyOrder: (
		book: Book,
		wallet: Wallet,
		trader: Trader,
		itemKey: string,
		quantity: number,
		unitPrice: number,
		now: number
	) -> Result,
	buyNow: (
		book: Book,
		wallet: Wallet,
		trader: Trader,
		itemKey: string,
		quantity: number,
		maxUnitPrice: number,
		now: number
	) -> Result,
	sellNow: (
		book: Book,
		wallet: Wallet,
		trader: Trader,
		itemKey: string,
		quantity: number,
		minUnitPrice: number,
		now: number
	) -> Result,
	cancel: (book: Book, playerId: string, orderId: string) -> (boolean, string?),
	expire: (book: Book, now: number) -> { string },
	claimEcus: (book: Book, wallet: Wallet, playerId: string) -> (boolean, string?, number),
	claimGoods: (
		book: Book,
		wallet: Wallet,
		playerId: string,
		itemKey: string,
		quantity: number
	) -> (boolean, string?),
	activeOrders: (book: Book, playerId: string) -> number,
	list: (book: Book, side: string, itemKey: string, now: number) -> { Order },
	totals: (book: Book) -> (number, { [string]: number }),
}

local DataSchema: any = (require :: any)(
	if game ~= nil then (script :: any).Parent.DataSchema else "./DataSchema"
)

local Market = {}

-- Marchandises différentes au dépôt d'un joueur dans une ville avant de refuser d'en faire venir d'autres.
local MAX_DEPOSIT_GOODS = 100

-- Rejette NaN, infinis, négatifs, zéro, décimaux et non-nombres.
local function isInteger(value: any, min: number, max: number): boolean
	return type(value) == "number"
		and value == value
		and value >= min
		and value <= max
		and value % 1 == 0
end

local MAX_SAFE = 2 ^ 53 - 1

local function refuse(reason: string): Result
	return { ok = false, reason = reason, orderId = nil, fills = {}, filled = 0, fee = 0 }
end

function Market.new(data: any): Market
	local cities: { [string]: boolean } = {}
	for _, cityId in data.cities do
		cities[cityId] = true
	end

	local function kindOf(itemKey: any): string?
		if type(itemKey) ~= "string" then
			return nil
		end
		local kind = string.match(itemKey, "^(%a+):[%w_%-@]+$")
		if kind == nil or not (data.stackableKinds[kind] or data.uniqueKinds[kind]) then
			return nil
		end
		return kind
	end

	local function isUnique(itemKey: string): boolean
		local kind = kindOf(itemKey)
		return kind ~= nil and data.uniqueKinds[kind] == true
	end

	local function newBook(cityId: string): Book
		assert(cities[cityId], "no market in city: " .. tostring(cityId))
		return { cityId = cityId, nextSeq = 1, orders = {}, claims = {}, burned = 0 }
	end

	-- Taux de taxe de vente et de frais d'annonce selon la classe, le statut VIP et la ville (`cityRates`, facultatif).
	local function rates(classId: string?, vip: boolean?, cityId: string?): (number, number)
		local own = if cityId ~= nil and data.cityRates ~= nil then data.cityRates[cityId] else nil
		local set = own or data.rates
		local base = if vip then set.vip else set.standard
		local bonus = if classId then data.classBonuses[classId] else nil
		local factor = if bonus then 1 - bonus.taxReduction else 1
		return base.saleTax * factor, base.listingFee * factor
	end

	local function saleTax(gross: number, taxRate: number): number
		return math.min(gross, math.max(data.minSaleTax, math.floor(gross * taxRate + 0.5)))
	end

	local function listingFee(total: number, feeRate: number): number
		return math.max(data.minListingFee, math.floor(total * feeRate + 0.5))
	end

	local function claimOf(book: Book, playerId: string): Claim
		local claim = book.claims[playerId]
		if claim == nil then
			claim = { ecus = 0, goods = {}, details = {} }
			book.claims[playerId] = claim
		end
		return claim
	end

	local function pruneClaim(book: Book, playerId: string)
		local claim = book.claims[playerId]
		if claim ~= nil and claim.ecus == 0 and next(claim.goods) == nil then
			book.claims[playerId] = nil
		end
	end

	local function depositGoods(
		book: Book,
		playerId: string,
		itemKey: string,
		quantity: number,
		detail: any
	)
		local claim = claimOf(book, playerId)
		claim.goods[itemKey] = (claim.goods[itemKey] or 0) + quantity
		if detail ~= nil then
			claim.details[itemKey] = detail
		end
	end

	local function activeOrders(book: Book, playerId: string): number
		local n = 0
		for _, order in book.orders do
			if order.owner == playerId then
				n += 1
			end
		end
		return n
	end

	-- Ordres non expirés d'un côté, du meilleur prix au moins bon, le plus ancien d'abord à prix égal.
	local function list(book: Book, side: string, itemKey: string, now: number): { Order }
		local found: { Order } = {}
		for _, order in book.orders do
			if order.side == side and order.itemKey == itemKey and order.expiresAt > now then
				table.insert(found, order)
			end
		end
		table.sort(found, function(a: Order, b: Order): boolean
			if a.unitPrice ~= b.unitPrice then
				if side == "sell" then
					return a.unitPrice < b.unitPrice
				end
				return a.unitPrice > b.unitPrice
			end
			return a.seq < b.seq
		end)
		return found
	end

	-- Ordres adverses compatibles avec le prix limite, hors ordres du joueur lui-même.
	local function matchable(
		book: Book,
		side: string,
		itemKey: string,
		limit: number,
		playerId: string,
		now: number
	): ({ Order }, boolean)
		local found: { Order } = {}
		local ownSkipped = false
		for _, order in list(book, side, itemKey, now) do
			local priceOk = if side == "sell"
				then order.unitPrice <= limit
				else order.unitPrice >= limit
			if priceOk then
				if order.owner == playerId then
					ownSkipped = true
				else
					table.insert(found, order)
				end
			end
		end
		return found, ownSkipped
	end

	local function validateRequest(
		book: Book,
		wallet: Wallet,
		trader: Trader,
		itemKey: string,
		quantity: number,
		unitPrice: number,
		now: number
	): string?
		if type(trader.playerId) ~= "string" or trader.playerId == "" then
			return "invalid_player"
		end
		if not cities[book.cityId] then
			return "unknown_city"
		end
		if kindOf(itemKey) == nil then
			return "unknown_item"
		end
		if not isInteger(quantity, 1, data.maxQuantity) then
			return "invalid_quantity"
		end
		if isUnique(itemKey) and quantity ~= 1 then
			return "invalid_quantity"
		end
		if not isInteger(unitPrice, 1, data.maxUnitPrice) then
			return "invalid_price"
		end
		if quantity * unitPrice > data.maxOrderValue then
			return "order_too_large"
		end
		if not isInteger(now, 0, MAX_SAFE) then
			return "invalid_time"
		end
		if not isInteger(wallet.ecus, 0, MAX_SAFE) then
			return "invalid_wallet"
		end
		return nil
	end

	local function ownsGoods(wallet: Wallet, itemKey: string, quantity: number): string?
		local owned = wallet.goods[itemKey] or 0
		if not isInteger(owned, 0, MAX_SAFE) then
			return "invalid_wallet"
		end
		if owned < quantity then
			return "missing_goods"
		end
		if isUnique(itemKey) and owned ~= 1 then
			return "invalid_wallet"
		end
		return nil
	end

	local function removeGoods(wallet: Wallet, itemKey: string, quantity: number): any
		local left = wallet.goods[itemKey] - quantity;
		(wallet.goods :: any)[itemKey] = if left > 0 then left else nil
		local detail = nil
		if isUnique(itemKey) and wallet.details ~= nil then
			detail = wallet.details[itemKey]
			wallet.details[itemKey] = nil
		end
		return detail
	end

	-- Échange avec un ordre en carnet, au prix de cet ordre. L'argent de l'acheteur (ou les
	-- marchandises du vendeur) entrant doit déjà avoir été prélevé par l'appelant.
	local function trade(
		book: Book,
		resting: Order,
		takerId: string,
		takerTaxRate: number,
		quantity: number,
		takerDetail: any
	): Fill
		local gross = quantity * resting.unitPrice
		local restingSells = resting.side == "sell"
		local sellerId = if restingSells then resting.owner else takerId
		local buyerId = if restingSells then takerId else resting.owner
		local tax = saleTax(gross, if restingSells then resting.taxRate else takerTaxRate)

		claimOf(book, sellerId).ecus += gross - tax
		book.burned += tax
		local detail = if restingSells then resting.detail else takerDetail
		depositGoods(book, buyerId, resting.itemKey, quantity, detail)
		pruneClaim(book, sellerId)

		resting.remaining -= quantity
		if resting.remaining == 0 then
			book.orders[resting.id] = nil
		end
		return {
			sellerId = sellerId,
			buyerId = buyerId,
			itemKey = resting.itemKey,
			quantity = quantity,
			unitPrice = resting.unitPrice,
			tax = tax,
			restingOrderId = resting.id,
		}
	end

	local function post(
		book: Book,
		side: string,
		owner: string,
		itemKey: string,
		quantity: number,
		unitPrice: number,
		taxRate: number,
		now: number,
		detail: any
	): string
		local seq = book.nextSeq
		book.nextSeq = seq + 1
		local id = (book.prefix or book.cityId) .. "-" .. tostring(seq)
		book.orders[id] = {
			id = id,
			seq = seq,
			side = side,
			owner = owner,
			itemKey = itemKey,
			unitPrice = unitPrice,
			remaining = quantity,
			taxRate = taxRate,
			createdAt = now,
			expiresAt = now + data.orderDurationSeconds,
			detail = detail,
		}
		return id
	end

	local function hasFreeSlot(book: Book, trader: Trader): boolean
		local elsewhere = trader.activeElsewhere or 0
		return activeOrders(book, trader.playerId) + elsewhere < data.maxActiveOrdersPerPlayer
	end

	-- Annonce de vente : frais payés d'avance sur le prix affiché (non remboursés), puis vente
	-- immédiate aux acheteurs qui offrent au moins ce prix ; le reliquat reste en carnet.
	-- Vrai si `itemKey` ne peut pas allonger un dépôt plein. Rien de ce qui est déjà dû n'est jamais refusé : seules
	-- les demandes qui feraient venir une marchandise nouvelle le sont.
	local function depotFull(book: Book, playerId: string, itemKey: string): boolean
		local claim = book.claims[playerId]
		if claim == nil or claim.goods[itemKey] ~= nil then
			return false
		end
		local n = 0
		for _ in claim.goods do
			n += 1
		end
		return n >= (data.maxDepositGoods or MAX_DEPOSIT_GOODS)
	end

	local function createSellOrder(
		book: Book,
		wallet: Wallet,
		trader: Trader,
		itemKey: string,
		quantity: number,
		unitPrice: number,
		now: number
	): Result
		local reason = validateRequest(book, wallet, trader, itemKey, quantity, unitPrice, now)
			or ownsGoods(wallet, itemKey, quantity)
		if reason ~= nil then
			return refuse(reason)
		end
		if not hasFreeSlot(book, trader) then
			return refuse("order_limit")
		end
		-- L'annonce annulée ou échue revient au dépôt.
		if depotFull(book, trader.playerId, itemKey) then
			return refuse("depot_full")
		end
		local taxRate, feeRate = rates(trader.classId, trader.vip, book.cityId)
		local fee = listingFee(quantity * unitPrice, feeRate)
		if wallet.ecus < fee then
			return refuse("not_enough_ecus")
		end

		wallet.ecus -= fee
		book.burned += fee
		local detail = removeGoods(wallet, itemKey, quantity)

		local fills: { Fill } = {}
		local left = quantity
		local buyers = matchable(book, "buy", itemKey, unitPrice, trader.playerId, now)
		for _, resting in buyers do
			if left == 0 then
				break
			end
			local amount = math.min(left, resting.remaining)
			table.insert(fills, trade(book, resting, trader.playerId, taxRate, amount, detail))
			left -= amount
		end
		local orderId = nil
		if left > 0 then
			orderId =
				post(book, "sell", trader.playerId, itemKey, left, unitPrice, taxRate, now, detail)
		end
		return {
			ok = true,
			orderId = orderId,
			fills = fills,
			filled = quantity - left,
			fee = fee,
		}
	end

	-- Ordre d'achat : la somme totale est séquestrée, les annonces moins chères sont achetées tout de
	-- suite (à leur prix, la différence reste au joueur), le reliquat attend un vendeur.
	local function createBuyOrder(
		book: Book,
		wallet: Wallet,
		trader: Trader,
		itemKey: string,
		quantity: number,
		unitPrice: number,
		now: number
	): Result
		local reason = validateRequest(book, wallet, trader, itemKey, quantity, unitPrice, now)
		if reason ~= nil then
			return refuse(reason)
		end
		if isUnique(itemKey) then
			return refuse("unique_item")
		end
		if not hasFreeSlot(book, trader) then
			return refuse("order_limit")
		end
		if depotFull(book, trader.playerId, itemKey) then
			return refuse("depot_full")
		end
		if wallet.ecus < quantity * unitPrice then
			return refuse("not_enough_ecus")
		end

		local fills: { Fill } = {}
		local left = quantity
		local sellers = matchable(book, "sell", itemKey, unitPrice, trader.playerId, now)
		for _, resting in sellers do
			if left == 0 then
				break
			end
			local amount = math.min(left, resting.remaining)
			wallet.ecus -= amount * resting.unitPrice
			table.insert(fills, trade(book, resting, trader.playerId, 0, amount, nil))
			left -= amount
		end
		local orderId = nil
		if left > 0 then
			wallet.ecus -= left * unitPrice
			orderId = post(book, "buy", trader.playerId, itemKey, left, unitPrice, 0, now, nil)
		end
		return { ok = true, orderId = orderId, fills = fills, filled = quantity - left, fee = 0 }
	end

	-- Achat immédiat, éventuellement partiel, jusqu'à `maxUnitPrice` et dans la limite des écus.
	local function buyNow(
		book: Book,
		wallet: Wallet,
		trader: Trader,
		itemKey: string,
		quantity: number,
		maxUnitPrice: number,
		now: number
	): Result
		local reason = validateRequest(book, wallet, trader, itemKey, quantity, maxUnitPrice, now)
		if reason ~= nil then
			return refuse(reason)
		end
		if depotFull(book, trader.playerId, itemKey) then
			return refuse("depot_full")
		end
		local sellers, ownSkipped =
			matchable(book, "sell", itemKey, maxUnitPrice, trader.playerId, now)
		if #sellers == 0 then
			return refuse(if ownSkipped then "own_order" else "no_offer")
		end
		if wallet.ecus < sellers[1].unitPrice then
			return refuse("not_enough_ecus")
		end

		local fills: { Fill } = {}
		local left = quantity
		for _, resting in sellers do
			local affordable = math.floor(wallet.ecus / resting.unitPrice)
			local amount = math.min(left, resting.remaining, affordable)
			if amount == 0 then
				break
			end
			wallet.ecus -= amount * resting.unitPrice
			table.insert(fills, trade(book, resting, trader.playerId, 0, amount, nil))
			left -= amount
		end
		return { ok = true, fills = fills, filled = quantity - left, fee = 0 }
	end

	-- Vente immédiate aux meilleurs ordres d'achat : taxe de vente seulement, pas de frais d'annonce.
	local function sellNow(
		book: Book,
		wallet: Wallet,
		trader: Trader,
		itemKey: string,
		quantity: number,
		minUnitPrice: number,
		now: number
	): Result
		local reason = validateRequest(book, wallet, trader, itemKey, quantity, minUnitPrice, now)
			or ownsGoods(wallet, itemKey, quantity)
		if reason ~= nil then
			return refuse(reason)
		end
		local buyers, ownSkipped =
			matchable(book, "buy", itemKey, minUnitPrice, trader.playerId, now)
		if #buyers == 0 then
			return refuse(if ownSkipped then "own_order" else "no_offer")
		end

		local taxRate = rates(trader.classId, trader.vip, book.cityId)
		local fills: { Fill } = {}
		local left = quantity
		for _, resting in buyers do
			if left == 0 then
				break
			end
			local amount = math.min(left, resting.remaining)
			local detail = removeGoods(wallet, itemKey, amount)
			table.insert(fills, trade(book, resting, trader.playerId, taxRate, amount, detail))
			left -= amount
		end
		return { ok = true, fills = fills, filled = quantity - left, fee = 0 }
	end

	-- Retire un ordre et rend le séquestre (marchandises ou écus) au dépôt de son propriétaire.
	local function release(book: Book, order: Order)
		book.orders[order.id] = nil
		if order.side == "sell" then
			depositGoods(book, order.owner, order.itemKey, order.remaining, order.detail)
		else
			claimOf(book, order.owner).ecus += order.remaining * order.unitPrice
		end
	end

	local function cancel(book: Book, playerId: string, orderId: string): (boolean, string?)
		local order = book.orders[orderId]
		if order == nil then
			return false, "unknown_order"
		end
		if order.owner ~= playerId then
			return false, "not_owner"
		end
		release(book, order)
		return true, nil
	end

	-- Rembourse tous les ordres arrivés à échéance ; renvoie leurs identifiants.
	local function expire(book: Book, now: number): { string }
		local due: { Order } = {}
		for _, order in book.orders do
			if order.expiresAt <= now then
				table.insert(due, order)
			end
		end
		table.sort(due, function(a: Order, b: Order): boolean
			return a.seq < b.seq
		end)
		local ids: { string } = {}
		for _, order in due do
			release(book, order)
			table.insert(ids, order.id)
		end
		return ids
	end

	local function claimEcus(
		book: Book,
		wallet: Wallet,
		playerId: string
	): (boolean, string?, number)
		local claim = book.claims[playerId]
		if claim == nil or claim.ecus == 0 then
			return false, "nothing_to_claim", 0
		end
		if not isInteger(wallet.ecus, 0, MAX_SAFE - claim.ecus) then
			return false, "invalid_wallet", 0
		end
		-- La bourse a un plafond : le surplus reste dû au dépôt.
		local amount = math.min(claim.ecus, DataSchema.LIMITS.counter - wallet.ecus)
		if amount <= 0 then
			return false, "wallet_full", 0
		end
		wallet.ecus += amount
		claim.ecus -= amount
		pruneClaim(book, playerId)
		return true, nil, amount
	end

	-- Sort des marchandises du dépôt. La capacité de transport se vérifie avant, avec
	-- Transport.acceptable.
	local function claimGoods(
		book: Book,
		wallet: Wallet,
		playerId: string,
		itemKey: string,
		quantity: number
	): (boolean, string?)
		if not isInteger(quantity, 1, MAX_SAFE) then
			return false, "invalid_quantity"
		end
		local claim = book.claims[playerId]
		local stored = if claim then claim.goods[itemKey] or 0 else 0
		if claim == nil or stored < quantity then
			return false, "nothing_to_claim"
		end
		local owned = wallet.goods[itemKey] or 0
		if isUnique(itemKey) and owned ~= 0 then
			return false, "already_owned"
		end
		local detail = claim.details[itemKey]
		if detail ~= nil then
			local details = wallet.details
			if details == nil then
				return false, "invalid_wallet"
			end
			details[itemKey] = detail
			claim.details[itemKey] = nil
		end
		wallet.goods[itemKey] = owned + quantity;
		(claim.goods :: any)[itemKey] = if stored > quantity then stored - quantity else nil
		pruneClaim(book, playerId)
		return true, nil
	end

	-- Écus (séquestres, dépôts et détruits) et marchandises présents dans le marché : sert à
	-- vérifier la conservation (tests, audit serveur).
	local function totals(book: Book): (number, { [string]: number })
		local ecus = book.burned
		local goods: { [string]: number } = {}
		for _, order in book.orders do
			if order.side == "sell" then
				goods[order.itemKey] = (goods[order.itemKey] or 0) + order.remaining
			else
				ecus += order.remaining * order.unitPrice
			end
		end
		for _, claim in book.claims do
			ecus += claim.ecus
			for itemKey, quantity in claim.goods do
				goods[itemKey] = (goods[itemKey] or 0) + quantity
			end
		end
		return ecus, goods
	end

	return {
		newBook = newBook,
		rates = rates,
		saleTax = saleTax,
		listingFee = listingFee,
		createSellOrder = createSellOrder,
		createBuyOrder = createBuyOrder,
		buyNow = buyNow,
		sellNow = sellNow,
		cancel = cancel,
		expire = expire,
		claimEcus = claimEcus,
		claimGoods = claimGoods,
		activeOrders = activeOrders,
		list = list,
		totals = totals,
	}
end

return Market
