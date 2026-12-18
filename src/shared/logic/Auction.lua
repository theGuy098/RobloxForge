--!strict
-- Hôtel des ventes : annonces à prix fixe, achat partiel, taxes, expiration et recherche.
-- Logique pure et déterministe : l'horloge (`now`, en secondes) et la configuration sont injectées.
--
-- Immutabilité : aucune fonction ne modifie l'état reçu. Chaque opération renvoie un NOUVEL état
-- (ou l'état d'origine si elle est refusée) et une liste `transfers` d'opérations au format de
-- Transaction.apply. Le service applique ces transferts de façon atomique : un refus, ou une erreur
-- d'application, ne laisse ni écus ni marchandises à moitié déplacés.
--
-- Clés de comptes (format partagé avec TradeSession) :
--   "ecus:<joueur>"              écus du joueur
--   "goods:<joueur>|<itemKey>"   marchandises du joueur
--   "escrow:<annonce>"           marchandises séquestrées par une annonce active

export type Op = { kind: string, key: string, amount: number }

export type Listing = {
	id: string,
	sellerId: string,
	itemKey: string,
	quantity: number, -- restant à vendre
	unitPrice: number,
	listedAt: number,
	expiresAt: number,
}

export type Sale = { itemKey: string, quantity: number, unitPrice: number, soldAt: number }

export type State = {
	listings: { [string]: Listing },
	sales: { [string]: { Sale } }, -- par objet ; les plus récentes en dernier, 50 au plus
	nextSeq: number,
}

export type Config = {
	listingTaxRate: number, -- taxe de mise en vente, sur la valeur affichée de l'annonce
	minListingTax: number,
	saleTaxRate: number, -- taxe de vente, prélevée sur le produit du vendeur
	minSaleTax: number,
	durationSeconds: number, -- doit figurer dans allowedDurations
	allowedDurations: { number },
	maxActivePerSeller: number,
	maxQuantity: number,
	maxUnitPrice: number,
	maxPriceRatio: number, -- prix autorisé entre référence / ratio et référence × ratio
	maxOrderValue: number, -- quantité × prix unitaire
	maxSalesHistory: number,
	uniqueKinds: { [string]: boolean }, -- genres vendus à l'unité (quantité 1 obligatoire)
	referencePrices: { [string]: number }, -- sans prix de référence, pas de mise en vente
}

export type Result = {
	ok: boolean,
	reason: string?,
	state: State,
	transfers: { Op },
	listingId: string?, -- list
	fee: number, -- list : taxe de mise en vente
	gross: number, -- buy : montant payé par l'acheteur
	saleTax: number, -- buy : taxe prélevée sur le vendeur
	filled: number, -- buy : quantité achetée
	returned: { { listingId: string, sellerId: string, itemKey: string, quantity: number } },
}

export type Filter = {
	itemKey: string?,
	sellerId: string?,
	excludeSellerId: string?,
	minUnitPrice: number?,
	maxUnitPrice: number?,
	activeAt: number?, -- ne garde que les annonces non expirées à cet instant
}

export type PriceHistory = { count: number, min: number?, median: number?, max: number? }

local Auction = {}

-- 2^53 - 1 : au-delà, une somme d'écus peut arrondir en silence.
local MAX_SAFE = 9007199254740991
local HOUR = 3600

-- Valeurs de départ. Taxes et durées proposées : à valider avec docs/economie.md §6, qui fixe des
-- taux plus élevés (12 % de vente, 2,5 % d'annonce) ; le service doit passer sa propre configuration.
Auction.DEFAULT_CONFIG = {
	listingTaxRate = 0.02,
	minListingTax = 1,
	saleTaxRate = 0.05,
	minSaleTax = 1,
	durationSeconds = 24 * HOUR,
	allowedDurations = { 12 * HOUR, 24 * HOUR, 48 * HOUR },
	maxActivePerSeller = 20,
	maxQuantity = 9999,
	maxUnitPrice = 100000000,
	maxPriceRatio = 50,
	maxOrderValue = 1000000000,
	maxSalesHistory = 50,
	uniqueKinds = { item = true, book = true },
	referencePrices = {},
} :: Config

-- Nombre de ventes gardées par objet, donc profondeur maximale de priceHistory.
local DEFAULT_HISTORY = Auction.DEFAULT_CONFIG.maxSalesHistory

-- Renvoie le format d'une clé de compte. Source unique pour les services qui appliquent les transferts.
function Auction.ecusKey(playerId: string): string
	return "ecus:" .. playerId
end

function Auction.goodsKey(playerId: string, itemKey: string): string
	return "goods:" .. playerId .. "|" .. itemKey
end

function Auction.escrowKey(listingId: string): string
	return "escrow:" .. listingId
end

function Auction.empty(): State
	return { listings = {}, sales = {}, nextSeq = 1 }
end

-- Entier fini compris entre min et max inclus.
local function isWhole(value: any, min: number, max: number): boolean
	return type(value) == "number"
		and value == value
		and value >= min
		and value <= max
		and math.floor(value) == value
end

local function validNow(now: any): boolean
	return type(now) == "number" and now == now and now >= 0 and now < math.huge
end

local function validId(value: any): boolean
	return type(value) == "string" and value ~= ""
end

local function validState(state: any): boolean
	return type(state) == "table"
		and type(state.listings) == "table"
		and type(state.sales) == "table"
		and isWhole(state.nextSeq, 1, MAX_SAFE)
end

-- Arrondi à l'écu le plus proche, moitié vers le haut (comme Market.lua).
local function roundHalfUp(value: number): number
	return math.floor(value + 0.5)
end

-- Le genre d'un objet est la partie avant le premier ":" : "material:fer_brut" -> "material".
local function kindOf(itemKey: string): string?
	return string.match(itemKey, "^([^:]+):")
end

-- Fusionne la configuration fournie avec les valeurs par défaut et vérifie les bornes.
local function resolveConfig(overrides: any): (Config?, string?)
	local merged: any = table.clone(Auction.DEFAULT_CONFIG)
	if overrides ~= nil then
		if type(overrides) ~= "table" then
			return nil, "configuration invalide"
		end
		for key in Auction.DEFAULT_CONFIG do
			if overrides[key] ~= nil then
				merged[key] = overrides[key]
			end
		end
	end
	local cfg = merged :: Config

	local function rate(value: any): boolean
		return type(value) == "number" and value >= 0 and value <= 1
	end
	if not rate(cfg.listingTaxRate) or not rate(cfg.saleTaxRate) then
		return nil, "taux de taxe hors de [0 ; 1]"
	end
	if not isWhole(cfg.minListingTax, 0, MAX_SAFE) or not isWhole(cfg.minSaleTax, 0, MAX_SAFE) then
		return nil, "taxe minimale invalide"
	end
	if type(cfg.allowedDurations) ~= "table" or #cfg.allowedDurations == 0 then
		return nil, "durées autorisées manquantes"
	end
	for _, duration in cfg.allowedDurations do
		if type(duration) ~= "number" or duration <= 0 then
			return nil, "durée autorisée invalide"
		end
	end
	if table.find(cfg.allowedDurations, cfg.durationSeconds) == nil then
		return nil, "durée d'annonce non autorisée"
	end
	if
		not isWhole(cfg.maxActivePerSeller, 1, MAX_SAFE)
		or not isWhole(cfg.maxQuantity, 1, MAX_SAFE)
		or not isWhole(cfg.maxUnitPrice, 1, MAX_SAFE)
		or not isWhole(cfg.maxOrderValue, 1, MAX_SAFE)
		or not isWhole(cfg.maxSalesHistory, 1, MAX_SAFE)
	then
		return nil, "plafond de configuration invalide"
	end
	if type(cfg.maxPriceRatio) ~= "number" or cfg.maxPriceRatio < 1 then
		return nil, "ratio de prix invalide"
	end
	return cfg, nil
end

-- Résultat de refus : l'état d'origine est renvoyé tel quel, sans transfert.
local function refusal(state: State, reason: string): Result
	return {
		ok = false,
		reason = reason,
		state = state,
		transfers = {},
		fee = 0,
		gross = 0,
		saleTax = 0,
		filled = 0,
		returned = {},
	}
end

-- Nombre d'annonces encore valides d'un vendeur, dans l'état et à l'instant donnés.
local function activeCount(state: State, sellerId: string, now: number): number
	local count = 0
	for _, listing in state.listings do
		if listing.sellerId == sellerId and listing.expiresAt > now then
			count += 1
		end
	end
	return count
end

-- Met une annonce en vente : retire les marchandises du vendeur, les séquestre, et prélève la taxe
-- de mise en vente sur les écus du vendeur. Le vendeur doit posséder la quantité et les écus : c'est
-- Transaction.apply, au moment d'appliquer `transfers`, qui le vérifie de façon atomique.
function Auction.list(
	state: State,
	sellerId: string,
	itemKey: string,
	quantity: number,
	unitPrice: number,
	now: number,
	config: any?
): Result
	if not validState(state) then
		return refusal(state, "état invalide")
	end
	if not validNow(now) then
		return refusal(state, "horloge invalide")
	end
	if not validId(sellerId) then
		return refusal(state, "vendeur invalide")
	end
	local kind = if type(itemKey) == "string" then kindOf(itemKey) else nil
	if kind == nil then
		return refusal(state, "clé d'objet invalide")
	end
	local cfg, configError = resolveConfig(config)
	if cfg == nil then
		return refusal(state, configError or "configuration invalide")
	end
	if not isWhole(quantity, 1, cfg.maxQuantity) then
		return refusal(state, "quantité invalide")
	end
	if cfg.uniqueKinds[kind] and quantity ~= 1 then
		return refusal(state, "objet unique : mise en vente à l'unité")
	end
	if not isWhole(unitPrice, 1, cfg.maxUnitPrice) then
		return refusal(state, "prix unitaire invalide")
	end

	-- Anti-abus : le prix doit rester dans une fourchette autour du prix de référence.
	local reference = cfg.referencePrices[itemKey]
	if type(reference) ~= "number" or reference <= 0 then
		return refusal(state, "aucun prix de référence pour cet objet")
	end
	if unitPrice > reference * cfg.maxPriceRatio then
		return refusal(state, "prix trop élevé pour la référence")
	end
	if unitPrice * cfg.maxPriceRatio < reference then
		return refusal(state, "prix trop bas pour la référence")
	end

	local gross = quantity * unitPrice
	if gross > cfg.maxOrderValue then
		return refusal(state, "valeur de l'annonce trop élevée")
	end
	if activeCount(state, sellerId, now) >= cfg.maxActivePerSeller then
		return refusal(state, "trop d'annonces actives pour ce vendeur")
	end

	-- La taxe a un plancher, pour qu'une micro-vente ne soit pas gratuite ; elle ne dépasse jamais
	-- la valeur de l'annonce.
	local fee =
		math.min(gross, math.max(cfg.minListingTax, roundHalfUp(gross * cfg.listingTaxRate)))
	local id = "a" .. tostring(state.nextSeq)
	local listing: Listing = {
		id = id,
		sellerId = sellerId,
		itemKey = itemKey,
		quantity = quantity,
		unitPrice = unitPrice,
		listedAt = now,
		expiresAt = now + cfg.durationSeconds,
	}
	local listings = table.clone(state.listings)
	listings[id] = listing

	return {
		ok = true,
		state = { listings = listings, sales = state.sales, nextSeq = state.nextSeq + 1 },
		transfers = {
			{ kind = "remove", key = Auction.goodsKey(sellerId, itemKey), amount = quantity },
			{ kind = "add", key = Auction.escrowKey(id), amount = quantity },
			{ kind = "remove", key = Auction.ecusKey(sellerId), amount = fee },
		},
		listingId = id,
		fee = fee,
		gross = gross,
		saleTax = 0,
		filled = 0,
		returned = {},
	}
end

-- Achète `quantity` unités d'une annonce (achat partiel possible). L'acheteur paie le montant brut ;
-- la taxe de vente est retirée du produit du vendeur ; le reste de l'annonce demeure en vente.
function Auction.buy(
	state: State,
	buyerId: string,
	listingId: string,
	quantity: number,
	buyerEcus: number,
	now: number,
	config: any?
): Result
	if not validState(state) then
		return refusal(state, "état invalide")
	end
	if not validNow(now) then
		return refusal(state, "horloge invalide")
	end
	if not validId(buyerId) then
		return refusal(state, "acheteur invalide")
	end
	local cfg, configError = resolveConfig(config)
	if cfg == nil then
		return refusal(state, configError or "configuration invalide")
	end
	local listing = if type(listingId) == "string" then state.listings[listingId] else nil
	if listing == nil then
		return refusal(state, "annonce introuvable")
	end
	if listing.expiresAt <= now then
		return refusal(state, "annonce expirée")
	end
	if buyerId == listing.sellerId then
		return refusal(state, "impossible d'acheter sa propre annonce")
	end
	if not isWhole(quantity, 1, listing.quantity) then
		return refusal(state, "quantité invalide")
	end
	if not isWhole(buyerEcus, 0, MAX_SAFE) then
		return refusal(state, "écus de l'acheteur invalides")
	end

	local gross = quantity * listing.unitPrice
	if buyerEcus < gross then
		return refusal(state, "écus insuffisants (" .. tostring(gross) .. " requis)")
	end
	local saleTax = math.min(gross, math.max(cfg.minSaleTax, roundHalfUp(gross * cfg.saleTaxRate)))

	local transfers: { Op } = {
		{ kind = "remove", key = Auction.ecusKey(buyerId), amount = gross },
	}
	local proceeds = gross - saleTax
	if proceeds > 0 then
		table.insert(
			transfers,
			{ kind = "add", key = Auction.ecusKey(listing.sellerId), amount = proceeds }
		)
	end
	table.insert(
		transfers,
		{ kind = "remove", key = Auction.escrowKey(listingId), amount = quantity }
	)
	table.insert(
		transfers,
		{ kind = "add", key = Auction.goodsKey(buyerId, listing.itemKey), amount = quantity }
	)

	local listings = table.clone(state.listings)
	if quantity == listing.quantity then
		listings[listingId] = nil
	else
		local remaining = table.clone(listing)
		remaining.quantity = listing.quantity - quantity
		listings[listingId] = remaining
	end

	-- Historique borné : seules les `maxSalesHistory` ventes les plus récentes de l'objet sont gardées.
	local sales = table.clone(state.sales)
	local history = table.clone(sales[listing.itemKey] or {})
	table.insert(history, {
		itemKey = listing.itemKey,
		quantity = quantity,
		unitPrice = listing.unitPrice,
		soldAt = now,
	})
	while #history > cfg.maxSalesHistory do
		table.remove(history, 1)
	end
	sales[listing.itemKey] = history

	return {
		ok = true,
		state = { listings = listings, sales = sales, nextSeq = state.nextSeq },
		transfers = transfers,
		listingId = listingId,
		fee = 0,
		gross = gross,
		saleTax = saleTax,
		filled = quantity,
		returned = {},
	}
end

-- Retire les annonces arrivées à échéance et rend leurs marchandises restantes au vendeur. La taxe
-- de mise en vente, elle, n'est jamais remboursée. Les transferts sont dans l'ordre des identifiants,
-- pour que deux appels identiques produisent exactement la même liste.
function Auction.expire(state: State, now: number): Result
	if not validState(state) then
		return refusal(state, "état invalide")
	end
	if not validNow(now) then
		return refusal(state, "horloge invalide")
	end

	local expiredIds: { string } = {}
	for id, listing in state.listings do
		if listing.expiresAt <= now then
			table.insert(expiredIds, id)
		end
	end
	table.sort(expiredIds)

	local listings = table.clone(state.listings)
	local transfers: { Op } = {}
	local returned = {}
	for _, id in expiredIds do
		local listing = listings[id]
		listings[id] = nil
		table.insert(
			transfers,
			{ kind = "remove", key = Auction.escrowKey(id), amount = listing.quantity }
		)
		table.insert(transfers, {
			kind = "add",
			key = Auction.goodsKey(listing.sellerId, listing.itemKey),
			amount = listing.quantity,
		})
		table.insert(returned, {
			listingId = id,
			sellerId = listing.sellerId,
			itemKey = listing.itemKey,
			quantity = listing.quantity,
		})
	end

	return {
		ok = true,
		state = { listings = listings, sales = state.sales, nextSeq = state.nextSeq },
		transfers = transfers,
		fee = 0,
		gross = 0,
		saleTax = 0,
		filled = 0,
		returned = returned,
	}
end

-- Min, médiane et max des prix unitaires des dernières ventes d'un objet (50 au plus).
-- Sans vente, `count` vaut 0 et les autres champs sont absents : pas de prix inventé.
function Auction.priceHistory(state: State, itemKey: string): PriceHistory
	local sales: { Sale } = state.sales[itemKey] or {}
	local first = math.max(1, #sales - DEFAULT_HISTORY + 1)
	local prices: { number } = {}
	for index = first, #sales do
		table.insert(prices, sales[index].unitPrice)
	end
	local count = #prices
	if count == 0 then
		return { count = 0 }
	end

	table.sort(prices)
	local median
	if count % 2 == 1 then
		median = prices[(count + 1) // 2]
	else
		median = (prices[count // 2] + prices[count // 2 + 1]) / 2
	end
	return { count = count, min = prices[1], median = median, max = prices[count] }
end

-- Annonces qui correspondent au filtre, du moins cher au plus cher (puis ancienneté, puis
-- identifiant). Les annonces renvoyées sont des copies : l'état n'est jamais exposé en écriture.
function Auction.search(state: State, filter: Filter?): { Listing }
	local criteria: Filter = filter or {}
	local found: { Listing } = {}
	for _, listing in state.listings do
		local keep = (criteria.itemKey == nil or listing.itemKey == criteria.itemKey)
			and (criteria.sellerId == nil or listing.sellerId == criteria.sellerId)
			and (criteria.excludeSellerId == nil or listing.sellerId ~= criteria.excludeSellerId)
			and (criteria.minUnitPrice == nil or listing.unitPrice >= criteria.minUnitPrice)
			and (criteria.maxUnitPrice == nil or listing.unitPrice <= criteria.maxUnitPrice)
			and (criteria.activeAt == nil or listing.expiresAt > criteria.activeAt)
		if keep then
			table.insert(found, table.clone(listing))
		end
	end
	table.sort(found, function(a: Listing, b: Listing): boolean
		if a.unitPrice ~= b.unitPrice then
			return a.unitPrice < b.unitPrice
		end
		if a.listedAt ~= b.listedAt then
			return a.listedAt < b.listedAt
		end
		return a.id < b.id
	end)
	return found
end

return Auction
