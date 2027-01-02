--!strict
-- Hôtel des ventes aux enchères (PD §16.4, drapeau `encheres`). Logique pure, sur le principe prouvé des contrats
-- (logic/ContratJoueur) : un document DataStore par ville, `apply` est la fonction donnée à UpdateAsync (rappelable sans
-- risque : une opération numérotée rejouée rend le même résultat) ; côté profil (`data.encheres`, facultatif), ce
-- qu'on engage sort du sac dans une boîte d'envoi, le profil est sauvegardé, PUIS l'opération part.
--   * vente : le lot est séquestré dans le document ; les frais d'annonce sont retirés du jeu s'il est accepté ;
--   * mise : la somme entière est séquestrée ; le précédent meilleur enchérisseur est remboursé aussitôt (à réclamer) ;
--   * fin : l'objet va au gagnant, le prix moins la taxe au vendeur ; sans mise, le lot revient au vendeur. Tout reste
--     dans le document tant que la personne n'est pas revenue : vendeur ou gagnant absent, rien ne se perd.
-- Aucun hasard, aucun achat en Robux. logic/Auction (annonces à prix fixe) n'est pas utilisé ici.

local InventoryTransfer = require("./InventoryTransfer")
local MarketData = require("../data/MarketData")
local MarketDepot = require("./MarketDepot")
local MarketLedger = require("./MarketLedger")

export type Bundle = MarketDepot.Bundle
export type Lot = {
	id: string,
	owner: string,
	itemKey: string,
	quantity: number,
	detail: any,
	start: number, -- mise de départ, pour le lot entier
	bid: number, -- meilleure mise, 0 sans mise
	bidder: string?,
	vip: boolean?, -- taxe du vendeur, figée à la mise en vente
	createdAt: number,
	expiresAt: number,
}
export type Op = {
	id: string, -- « joueur:numéro »
	player: string,
	kind: string, -- sell | bid | cancel | collect
	town: string,
	lotId: string?,
	itemKey: string?,
	quantity: number?,
	price: number?, -- mise de départ (sell) ou mise (bid)
	duration: number?,
	vip: boolean?,
	escrow: Bundle,
	at: number,
}
export type Outcome = { ok: boolean, reason: string?, fee: number, back: Bundle, claim: Bundle }
export type Doc = {
	lots: { [string]: Lot },
	claims: { [string]: Bundle },
	ops: { [string]: { at: number, out: Outcome?, t: number? } },
	burned: number,
}
export type State = {
	seq: number,
	ops: { [string]: Op },
	towns: { [string]: boolean },
	depot: { [string]: Bundle },
}
export type Request = {
	kind: string,
	town: string,
	lotId: string?,
	itemKey: string?,
	quantity: number?,
	price: number?,
	duration: number?,
	vip: boolean?,
}
export type Frozen = { ecus: number, quantity: (itemKey: string) -> number }

local Encheres = {}

Encheres.rules = {
	maxPerPlayer = 5, -- lots en vente d'un joueur dans une ville
	maxBids = 10, -- lots où il mène, dans une ville
	maxPerTown = 100,
	maxQuantity = 999,
	maxPrice = 1000000,
	durations = { 12 * 3600, 86400, 2 * 86400 },
	raise = 0.05, -- surenchère minimale
	lastMinutes = 300, -- une mise dans les 5 dernières minutes repousse la fin d'autant
	maxPending = 8,
	maxDepot = 20,
	tombstoneSeconds = 3600,
	orphanSeconds = 400 * 86400,
}
local R = Encheres.rules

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

local function count(map: { [any]: any }): number
	local n = 0
	for _ in map do
		n += 1
	end
	return n
end

function Encheres.bundle(): Bundle
	return { ecus = 0, goods = {}, details = {} }
end

local function addTo(target: Bundle, source: Bundle)
	target.ecus += source.ecus
	for key, n in source.goods do
		target.goods[key] = (target.goods[key] or 0) + n
		if source.details[key] ~= nil then
			target.details[key] = copy(source.details[key])
		end
	end
end

local function parseId(id: string): (string?, number?)
	local player, seq = string.match(id, "^(.+):(%d+)$")
	return player, tonumber(seq)
end

local function rates(vip: boolean?): any
	return if vip then MarketData.rates.vip else MarketData.rates.standard
end

-- Frais d'annonce, payés à la mise en vente et jamais rendus.
function Encheres.listingFee(start: number, vip: boolean?): number
	return math.max(MarketData.minListingFee, math.floor(start * rates(vip).listingFee))
end

-- Taxe prise sur le prix de vente.
function Encheres.saleTax(price: number, vip: boolean?): number
	return math.min(price, math.max(MarketData.minSaleTax, math.floor(price * rates(vip).saleTax)))
end

-- Plus petite mise acceptée sur un lot.
function Encheres.minimum(lot: Lot): number
	if lot.bidder == nil then
		return lot.start
	end
	return lot.bid + math.max(1, math.ceil(lot.bid * R.raise))
end

-- Raison qui refuse les termes d'une vente, ou nil.
local function termsRefusal(itemKey: any, quantity: any, price: any, duration: any): string?
	local kind = if type(itemKey) == "string" then MarketLedger.split(itemKey) else nil
	if kind == nil then
		return "unknown_item"
	end
	if not MarketDepot.isCount(quantity) or quantity > R.maxQuantity then
		return "invalid_quantity"
	end
	if (kind == "item" or kind == "book") and quantity ~= 1 then
		return "invalid_quantity"
	end
	if not MarketDepot.isCount(price) or price > R.maxPrice then
		return "invalid_price"
	end
	if duration == nil or R.durations[duration] == nil then
		return "invalid_duration"
	end
	return nil
end

----------------------------------------------------------------------------------------------- Document de la ville

function Encheres.open(raw: any): Doc
	local doc: any = if type(raw) == "table" then copy(raw) else {}
	doc.lots = doc.lots or {}
	doc.claims = doc.claims or {}
	doc.ops = doc.ops or {}
	doc.burned = doc.burned or 0
	return doc
end

local function claimOf(doc: Doc, player: string): Bundle
	local claim = doc.claims[player]
	if claim == nil then
		claim = Encheres.bundle()
		doc.claims[player] = claim
	end
	claim.goods = claim.goods or {}
	claim.details = claim.details or {}
	return claim
end

local function deliver(doc: Doc, player: string, lot: Lot)
	addTo(claimOf(doc, player), {
		ecus = 0,
		goods = { [lot.itemKey] = lot.quantity },
		details = { [lot.itemKey] = lot.detail },
	})
end

-- Fin d'un lot : tout part en dettes du document, une seule fois puisque le lot disparaît dans le même geste.
local function close(doc: Doc, lot: Lot)
	local winner = lot.bidder
	if winner == nil then
		deliver(doc, lot.owner, lot)
	else
		local tax = Encheres.saleTax(lot.bid, lot.vip)
		deliver(doc, winner, lot)
		claimOf(doc, lot.owner).ecus += lot.bid - tax
		doc.burned += tax
	end
	doc.lots[lot.id] = nil
end

local function expire(doc: Doc, now: number)
	local gone = {}
	for _, lot in doc.lots do
		if lot.expiresAt <= now then
			table.insert(gone, lot)
		end
	end
	for _, lot in gone do
		close(doc, lot)
	end
end

local function purge(doc: Doc, now: number)
	for id, entry in doc.ops do
		local limit = if entry.t ~= nil then R.tombstoneSeconds else R.orphanSeconds
		if now - (entry.t or entry.at) > limit then
			doc.ops[id] = nil
		end
	end
end

-- Exécute l'opération. `wallet` est ce qui revient au profil. Renvoie (réussite, raison, frais).
local function run(doc: Doc, op: Op, wallet: Bundle, now: number): (boolean, string?, number)
	if op.kind == "collect" then
		return true, nil, 0
	end
	if op.kind == "sell" then
		local key, quantity, start = op.itemKey, op.quantity or 0, op.price or 0
		local refusal = termsRefusal(key, quantity, start, op.duration)
		if refusal ~= nil then
			return false, refusal, 0
		end
		local mine = 0
		for _, lot in doc.lots do
			if lot.owner == op.player then
				mine += 1
			end
		end
		if mine >= R.maxPerPlayer then
			return false, "too_many", 0
		end
		if count(doc.lots) >= R.maxPerTown then
			return false, "hall_full", 0
		end
		-- La fin part de la demande : une opération arrivée trop tard rend tout.
		local expiresAt = op.at + R.durations[op.duration :: number]
		if expiresAt <= now then
			return false, "expired", 0
		end
		local fee = Encheres.listingFee(start, op.vip)
		local itemKey = key :: string
		if wallet.goods[itemKey] ~= quantity or wallet.ecus ~= fee then
			return false, "missing_goods", 0
		end
		doc.lots[op.id] = {
			id = op.id,
			owner = op.player,
			itemKey = itemKey,
			quantity = quantity,
			detail = copy(wallet.details[itemKey]),
			start = start,
			bid = 0,
			vip = op.vip,
			createdAt = op.at,
			expiresAt = expiresAt,
		}
		wallet.ecus = 0
		wallet.goods[itemKey] = nil
		wallet.details[itemKey] = nil
		doc.burned += fee
		return true, nil, fee
	end
	local lot = doc.lots[op.lotId or ""]
	if lot == nil then
		return false, "gone", 0
	end
	if op.kind == "cancel" then
		if lot.owner ~= op.player then
			return false, "not_owner", 0
		end
		if lot.bidder ~= nil then
			return false, "has_bid", 0
		end
		close(doc, lot)
		return true, nil, 0
	end
	if op.kind ~= "bid" then
		return false, "unknown_action", 0
	end
	if lot.owner == op.player then
		return false, "own_lot", 0
	end
	local amount = op.price or 0
	if not MarketDepot.isCount(amount) or amount > R.maxPrice or wallet.ecus ~= amount then
		return false, "invalid_price", 0
	end
	if amount < Encheres.minimum(lot) then
		return false, "outbid", 0
	end
	local leading = 0
	for _, other in doc.lots do
		if other.bidder == op.player and other.id ~= lot.id then
			leading += 1
		end
	end
	if leading >= R.maxBids then
		return false, "too_many_bids", 0
	end
	local previous = lot.bidder
	if previous ~= nil then
		claimOf(doc, previous).ecus += lot.bid
	end
	lot.bid = amount
	lot.bidder = op.player
	wallet.ecus = 0
	if lot.expiresAt - now < R.lastMinutes then
		lot.expiresAt = now + R.lastMinutes
	end
	return true, nil, 0
end

-- Applique une opération. Pure : ni `raw` ni `op` ne sont modifiés.
function Encheres.apply(raw: any, op: Op, now: number): (Doc, Outcome)
	local doc = Encheres.open(raw)
	local function nothing(reason: string): Outcome
		return {
			ok = false,
			reason = reason,
			fee = 0,
			back = Encheres.bundle(),
			claim = Encheres.bundle(),
		}
	end
	local known = doc.ops[op.id]
	if known ~= nil then
		return doc, if known.out then copy(known.out) else nothing("already_done")
	end
	-- Si vieille que son résultat a pu être oublié : on ne la rejoue pas (mieux vaut perdre que dupliquer).
	if now - op.at > R.orphanSeconds then
		return doc, nothing("stale")
	end
	purge(doc, now)
	expire(doc, now)

	local wallet: Bundle = copy(op.escrow)
	wallet.goods = wallet.goods or {}
	wallet.details = wallet.details or {}
	local ok, reason, fee = run(doc, op, wallet, now)
	local claim = doc.claims[op.player] or Encheres.bundle()
	doc.claims[op.player] = nil
	local outcome: Outcome = { ok = ok, reason = reason, fee = fee, back = wallet, claim = claim }
	doc.ops[op.id] = { at = now, out = copy(outcome) }
	return doc, outcome
end

-- Le profil est sauvegardé sans ses opérations de numéro inférieur à `floor` : leur résultat peut s'effacer.
function Encheres.confirm(raw: any, player: string, floor: number, now: number): Doc
	local doc = Encheres.open(raw)
	for id, entry in doc.ops do
		local owner, seq = parseId(id)
		if owner == player and seq ~= nil and seq < floor and entry.t == nil then
			doc.ops[id] = { at = entry.at, t = now }
		end
	end
	purge(doc, now)
	return doc
end

-- Vrai si la ville doit quelque chose au joueur : une dette, ou un lot fini qui le concerne.
function Encheres.owes(doc: Doc, player: string, now: number): boolean
	local claim = doc.claims[player]
	if claim ~= nil and (claim.ecus > 0 or next(claim.goods or {}) ~= nil) then
		return true
	end
	for _, lot in doc.lots do
		if lot.expiresAt <= now and (lot.owner == player or lot.bidder == player) then
			return true
		end
	end
	return false
end

-- Lots en cours, les plus proches de la fin d'abord.
function Encheres.list(doc: Doc, now: number): { Lot }
	local list: { Lot } = {}
	for _, lot in doc.lots do
		if lot.expiresAt > now then
			table.insert(list, lot)
		end
	end
	table.sort(list, function(a: Lot, b: Lot): boolean
		if a.expiresAt ~= b.expiresAt then
			return a.expiresAt < b.expiresAt
		end
		return a.id < b.id
	end)
	return list
end

------------------------------------------------------------------------------------------------------------ Profil

function Encheres.state(data: any): State
	local state = data.encheres
	if type(state) ~= "table" then
		state = { seq = 0, ops = {}, towns = {}, depot = {} }
		data.encheres = state
	end
	return state
end

function Encheres.pending(data: any): { Op }
	local list: { Op } = {}
	local state = data.encheres
	if type(state) == "table" then
		for _, op in state.ops do
			table.insert(list, op)
		end
	end
	table.sort(list, function(a: Op, b: Op): boolean
		return (select(2, parseId(a.id)) or 0) < (select(2, parseId(b.id)) or 0)
	end)
	return list
end

function Encheres.floor(data: any): number
	local state = Encheres.state(data)
	local first = Encheres.pending(data)[1]
	if first ~= nil then
		return select(2, parseId(first.id)) or 0
	end
	return state.seq + 1
end

local function depotOf(state: State, town: string): Bundle
	local held = state.depot[town]
	if held == nil then
		held = Encheres.bundle()
		state.depot[town] = held
	end
	held.goods = held.goods or {}
	held.details = held.details or {}
	return held
end

local function prune(state: State, town: string)
	local held = state.depot[town]
	if held ~= nil and held.ecus <= 0 and next(held.goods or {}) == nil then
		state.depot[town] = nil
	end
end

-- Les écus vont sur le joueur, jusqu'au plafond du profil ; le surplus attend au dépôt.
local function pay(data: any, held: Bundle, amount: number)
	local now = math.min(amount, MarketDepot.ecuRoom(data))
	data.ecus += now
	held.ecus += amount - now
end

function Encheres.collectEcus(data: any): boolean
	local state = data.encheres
	if type(state) ~= "table" then
		return false
	end
	local before = data.ecus
	local towns = {}
	for town, held in state.depot or {} do
		if (held.ecus or 0) > 0 then
			table.insert(towns, town)
		end
	end
	for _, town in towns do
		local held = state.depot[town]
		local amount = held.ecus
		held.ecus = 0
		pay(data, held, amount)
		prune(state, town)
	end
	return data.ecus > before
end

-- Rend au sac ce qui peut y entrer ; le reste va au dépôt de l'hôtel des ventes de la ville.
local function restore(data: any, town: string, bundle: Bundle, maxBooks: number)
	local state = Encheres.state(data)
	local held = depotOf(state, town)
	pay(data, held, bundle.ecus)
	for key, quantity in (bundle.goods or {}) :: { [string]: number } do
		local detail = (bundle.details or {})[key]
		if
			MarketDepot.bagRefusal(data, key, detail, maxBooks) == nil
			and MarketDepot.stackFits(data, key, quantity)
		then
			MarketDepot.give(data, key, quantity, copy(detail))
		else
			addTo(held, { ecus = 0, goods = { [key] = quantity }, details = { [key] = detail } })
		end
	end
	prune(state, town)
end

-- Engage les biens et inscrit l'opération. Un refus ne change rien.
function Encheres.begin(
	data: any,
	player: string,
	request: Request,
	frozen: Frozen,
	now: number
): (Op?, string?)
	local state = Encheres.state(data)
	if count(state.ops) >= R.maxPending then
		return nil, "busy"
	end
	local escrow = Encheres.bundle()
	local kind = request.kind
	if kind == "sell" or kind == "bid" then
		local waiting = 0
		for _, held in state.depot do
			waiting += count(held.goods or {})
		end
		if waiting >= R.maxDepot then
			return nil, "depot_full"
		end
	end
	local function spend(amount: number): string?
		if data.ecus < amount then
			return "not_enough_ecus"
		end
		if data.ecus - frozen.ecus < amount then
			return "in_trade"
		end
		return nil
	end
	if kind == "sell" then
		local key, quantity, price = request.itemKey, request.quantity, request.price
		local refusal = termsRefusal(key, quantity, price, request.duration)
			or InventoryTransfer.refusal(data, key, quantity)
		if refusal ~= nil then
			return nil, refusal
		end
		local itemKey, amount = key :: string, quantity :: number
		local fee = Encheres.listingFee(price :: number, request.vip)
		local poor = spend(fee)
		if poor ~= nil then
			return nil, poor
		end
		local hold = frozen.quantity(itemKey)
		if hold > 0 and MarketLedger.count(data, itemKey) - hold < amount then
			return nil, "in_trade"
		end
		local ok, detail = MarketDepot.take(data, itemKey, amount)
		if not ok then
			return nil, detail
		end
		data.ecus -= fee
		escrow.ecus = fee
		escrow.goods[itemKey] = amount
		escrow.details[itemKey] = detail
		state.towns[request.town] = true
	elseif kind == "bid" then
		local amount = request.price
		if amount == nil or not MarketDepot.isCount(amount) or amount > R.maxPrice then
			return nil, "invalid_price"
		end
		local poor = spend(amount)
		if poor ~= nil then
			return nil, poor
		end
		data.ecus -= amount
		escrow.ecus = amount
		state.towns[request.town] = true
	elseif kind ~= "cancel" and kind ~= "collect" then
		return nil, "unknown_action"
	end
	state.seq += 1
	local op: Op = {
		id = string.format("%s:%d", player, state.seq),
		player = player,
		kind = kind,
		town = request.town,
		lotId = request.lotId,
		itemKey = request.itemKey,
		quantity = request.quantity,
		price = request.price,
		duration = request.duration,
		vip = request.vip,
		escrow = escrow,
		at = now,
	}
	state.ops[op.id] = op
	return op, nil
end

-- L'opération n'est jamais partie : tout revient.
function Encheres.undo(data: any, id: string, maxBooks: number)
	local state = Encheres.state(data)
	local op = state.ops[id]
	if op ~= nil then
		state.ops[id] = nil
		restore(data, op.town, op.escrow, maxBooks)
		Encheres.collectEcus(data)
	end
end

-- Range le résultat, une seule fois : l'opération quitte le profil dans le même geste. Faux si elle n'y est plus.
function Encheres.settle(data: any, id: string, outcome: Outcome, maxBooks: number): boolean
	local state = Encheres.state(data)
	local op = state.ops[id]
	if op == nil then
		return false
	end
	state.ops[id] = nil
	restore(data, op.town, outcome.back, maxBooks)
	local claim = outcome.claim
	local held = depotOf(state, op.town)
	pay(data, held, claim.ecus)
	addTo(held, { ecus = 0, goods = claim.goods or {}, details = claim.details or {} })
	if next(held.goods) ~= nil or held.ecus > 0 then
		state.towns[op.town] = true
	end
	prune(state, op.town)
	Encheres.collectEcus(data)
	return true
end

-- Retire du dépôt de l'hôtel des ventes. `room` : exemplaires que le joueur peut encore porter.
function Encheres.withdraw(
	data: any,
	town: string,
	itemKey: string,
	quantity: number,
	room: number,
	maxBooks: number
): (boolean, string?)
	local state = Encheres.state(data)
	local held = state.depot[town]
	if not MarketDepot.isCount(quantity) then
		return false, "invalid_quantity"
	end
	local stored = if held ~= nil then (held.goods or {})[itemKey] or 0 else 0
	if held == nil or stored < quantity then
		return false, "nothing_to_claim"
	end
	if quantity > room then
		return false, "too_heavy"
	end
	local detail = (held.details or {})[itemKey]
	local refusal = MarketDepot.bagRefusal(data, itemKey, detail, maxBooks)
	if refusal ~= nil then
		return false, refusal
	end
	if not MarketDepot.stackFits(data, itemKey, quantity) then
		return false, "bag_full"
	end
	held.goods[itemKey] = if stored > quantity then stored - quantity else nil
	if held.goods[itemKey] == nil and held.details ~= nil then
		held.details[itemKey] = nil
	end
	MarketDepot.give(data, itemKey, quantity, copy(detail))
	prune(state, town)
	Encheres.collectEcus(data)
	return true, nil
end

return Encheres
