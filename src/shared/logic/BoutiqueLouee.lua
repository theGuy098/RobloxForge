--!strict
-- Boutiques louées (PD §16.4). Logique pure, même mécanique que le marché partagé (MarketTown, MarketOutbox) :
--   * un document par ville, partagé par tous les serveurs, modifié seulement par `apply` (la fonction d'UpdateAsync) ;
--   * ce que le joueur engage sort de son sac vers `data.boutiques.ops`, le profil est sauvegardé, PUIS l'opération
--     part. La renvoyer rend le même résultat sans rien changer : un lot n'est vendu qu'une fois, rien ne se perd ;
--   * loyer impayé : les lots retournent à leur propriétaire (`doc.claims`), l'argent des ventes aussi.
-- Le dépôt d'étal est `data.boutiques.depot[ville]` et non `data.market` : MarketService réécrit `data.market` avec ce
-- qu'il a en mémoire. Ses fonctions de dépôt sont réutilisées telles quelles (`withDepot`).

local MarketDepot = require("./MarketDepot")
local MarketLedger = require("./MarketLedger")
local MarketTown = require("./MarketTown")
local BoutiquesData = require("../data/BoutiquesData")

export type Bundle = MarketTown.Bundle
export type Listing = {
	id: string,
	itemKey: string,
	quantity: number,
	unitPrice: number,
	detail: any,
}
export type Stall = {
	owner: string,
	name: string,
	paidUntil: number,
	vip: boolean,
	listings: { Listing },
}
export type Op = {
	id: string, -- « joueur:numéro »
	player: string,
	kind: string, -- rent, pay, stock, unstock, buy, close, rename, sweep
	town: string,
	stall: string?,
	listing: string?,
	itemKey: string?,
	quantity: number?,
	unitPrice: number?,
	name: string?,
	vip: boolean?,
	classes: { string }?, -- classes dont l'acheteur a déjà le livre
	escrow: Bundle,
	at: number,
}
export type Outcome = {
	ok: boolean,
	reason: string?,
	back: Bundle, -- ce qui n'a pas servi : retourne au sac
	claim: Bundle, -- ce qui est dû au joueur : ventes, achats, lots rendus
	holds: boolean, -- le joueur tient encore un étal dans cette ville
}
export type Doc = {
	seq: number,
	stalls: { [string]: Stall },
	claims: { [string]: Bundle },
	ops: { [string]: { at: number, out: Outcome?, t: number? } },
	-- Argent sorti du jeu (loyers et taxes) : sert à vérifier la conservation.
	sunk: number,
}
export type Request = {
	kind: string,
	town: string,
	stall: string?,
	listing: string?,
	itemKey: string?,
	quantity: number?,
	unitPrice: number?,
	name: string?,
	vip: boolean?,
	-- Ce qu'un échange en cours retient : ni vendable ni dépensable.
	frozenEcus: number?,
	frozenQuantity: number?,
}
export type State = {
	seq: number,
	ops: { [string]: Op },
	towns: { [string]: boolean },
	depot: { [string]: Bundle },
}
-- Ce que le service fournit. Chaque appel peut suspendre : `data()` est relu après chacun (nil : joueur parti).
export type Port = {
	data: () -> any,
	now: () -> number,
	-- Sauvegarde confirmée du profil.
	flush: () -> boolean,
	-- UpdateAsync sur le document de la ville. Faux : on ne sait pas si l'écriture a eu lieu.
	update: (town: string, transform: (raw: any) -> any) -> boolean,
	-- Note dans la demande ce qui est proposé dans un échange. Appelé juste avant d'engager : les envois en attente
	-- suspendent le fil, et le joueur a pu ouvrir un échange entre-temps.
	gel: ((request: Request) -> ())?,
}

local BoutiqueLouee = {}

local copy = MarketTown.copy

local function count(map: { [any]: any }): number
	local n = 0
	for _ in map do
		n += 1
	end
	return n
end

-- ---- Loyers et noms -----------------------------------------------------------------------------

function BoutiqueLouee.stallIds(town: string): { string }
	local def = BoutiquesData.villes[town]
	local ids = {}
	if def ~= nil then
		for i = 1, def.etals do
			table.insert(ids, "e" .. i)
		end
	end
	return ids
end

function BoutiqueLouee.rent(town: string, stall: string): number?
	local def = BoutiquesData.villes[town]
	local index = tonumber(string.match(stall, "^e(%d+)$"))
	-- « e01 » désignerait le même emplacement que « e1 » sous une autre clé : un étal de plus, invisible.
	if def == nil or index == nil or index < 1 or index > def.etals or stall ~= "e" .. index then
		return nil
	end
	return math.floor(def.loyer * (BoutiquesData.spots[index] or 1))
end

function BoutiqueLouee.saleTax(total: number, vip: boolean?): number
	local rate = if vip then BoutiquesData.vipSaleTax else BoutiquesData.saleTax
	return math.min(total, math.max(BoutiquesData.minSaleTax, math.floor(total * rate)))
end

-- Nom déjà passé par TextService : longueur juste, et pas entièrement masqué par le filtre.
function BoutiqueLouee.validName(name: any): boolean
	if type(name) ~= "string" then
		return false
	end
	local length = utf8.len(name)
	return length ~= nil
		and length >= BoutiquesData.nameMin
		and length <= BoutiquesData.nameMax
		and string.find(name, "[^#%s%p]") ~= nil
		and string.find(name, "%c") == nil
end

-- ---- Document partagé ---------------------------------------------------------------------------

function BoutiqueLouee.open(raw: any): Doc
	local doc: any = if type(raw) == "table" then copy(raw) else {}
	doc.seq = doc.seq or 0
	doc.stalls = doc.stalls or {}
	doc.claims = doc.claims or {}
	doc.ops = doc.ops or {}
	doc.sunk = doc.sunk or 0
	return doc
end

local function claimOf(doc: Doc, player: string): Bundle
	local claim = doc.claims[player]
	if claim == nil then
		claim = MarketTown.bundle()
		doc.claims[player] = claim
	end
	claim.goods = claim.goods or {}
	claim.details = claim.details or {}
	return claim
end

local function giveClaim(doc: Doc, player: string, itemKey: string, quantity: number, detail: any)
	local claim = claimOf(doc, player)
	claim.goods[itemKey] = (claim.goods[itemKey] or 0) + quantity
	if detail ~= nil then
		claim.details[itemKey] = copy(detail)
	end
end

local function empty(doc: Doc, id: string)
	local stall = doc.stalls[id]
	for _, listing in stall.listings do
		giveClaim(doc, stall.owner, listing.itemKey, listing.quantity, listing.detail)
	end
	doc.stalls[id] = nil
end

-- Loyer échu : l'étal se libère, ses lots attendent leur propriétaire.
function BoutiqueLouee.expire(doc: Doc, now: number): { string }
	local freed = {}
	for id, stall in doc.stalls do
		if stall.paidUntil <= now then
			table.insert(freed, id)
		end
	end
	for _, id in freed do
		empty(doc, id)
	end
	return freed
end

local function stallOf(doc: Doc, player: string): string?
	for id, stall in doc.stalls do
		if stall.owner == player then
			return id
		end
	end
	return nil
end

local function find(stall: Stall, id: string?): (number?, Listing?)
	for index, listing in stall.listings do
		if listing.id == id then
			return index, listing
		end
	end
	return nil, nil
end

-- Exécute l'opération sur le document ; `back` contient l'engagement. Renvoie la raison d'un refus, qui ne change rien.
local function run(doc: Doc, op: Op, back: Bundle, now: number): string?
	local kind = op.kind
	if kind == "sweep" then
		return nil
	end
	local id = op.stall or ""
	local weekly = BoutiqueLouee.rent(op.town, id)
	if weekly == nil then
		return "unknown_stall"
	end
	local stall = doc.stalls[id]
	if kind == "rent" then
		if stall ~= nil then
			return "stall_taken"
		elseif stallOf(doc, op.player) ~= nil then
			return "one_per_town"
		elseif not BoutiqueLouee.validName(op.name) then
			return "invalid_name"
		elseif back.ecus < weekly then
			return "not_enough_ecus"
		end
		back.ecus -= weekly
		doc.sunk += weekly
		doc.stalls[id] = {
			owner = op.player,
			name = op.name :: string,
			paidUntil = now + BoutiquesData.week,
			vip = op.vip == true,
			listings = {},
		}
		return nil
	end
	if stall == nil then
		return "stall_closed"
	end
	if kind == "buy" then
		if stall.owner == op.player then
			return "own_stall"
		end
		local index, listing = find(stall, op.listing)
		local quantity = op.quantity or 0
		if index == nil or listing == nil then
			return "sold_out"
		elseif not MarketDepot.isCount(quantity) then
			return "invalid_quantity"
		elseif quantity > listing.quantity then
			return "sold_out"
		elseif op.unitPrice ~= listing.unitPrice then
			return "price_changed"
		end
		if type(listing.detail) == "table" and listing.detail.classId ~= nil then
			if table.find(op.classes or {}, listing.detail.classId) ~= nil then
				return "already_owned"
			end
		end
		local total = quantity * listing.unitPrice
		if back.ecus < total then
			return "not_enough_ecus"
		end
		local tax = BoutiqueLouee.saleTax(total, stall.vip)
		back.ecus -= total
		doc.sunk += tax
		claimOf(doc, stall.owner).ecus += total - tax
		giveClaim(doc, op.player, listing.itemKey, quantity, listing.detail)
		if listing.quantity > quantity then
			listing.quantity -= quantity
		else
			table.remove(stall.listings, index)
		end
		return nil
	end
	if stall.owner ~= op.player then
		return "not_owner"
	end
	if kind == "pay" then
		if
			stall.paidUntil + BoutiquesData.week
			> now + BoutiquesData.maxWeeks * BoutiquesData.week
		then
			return "paid_enough"
		elseif back.ecus < weekly then
			return "not_enough_ecus"
		end
		back.ecus -= weekly
		doc.sunk += weekly
		stall.paidUntil += BoutiquesData.week
		stall.vip = op.vip == true
	elseif kind == "stock" then
		local itemKey = op.itemKey or ""
		local quantity = back.goods[itemKey]
		if quantity == nil then
			return "missing_goods"
		elseif #stall.listings >= BoutiquesData.slots then
			return "stall_full"
		end
		doc.seq += 1
		table.insert(stall.listings, {
			id = "l" .. doc.seq,
			itemKey = itemKey,
			quantity = quantity,
			unitPrice = op.unitPrice or 0,
			detail = copy(back.details[itemKey]),
		})
		back.goods[itemKey] = nil
		back.details[itemKey] = nil
	elseif kind == "unstock" then
		local index, listing = find(stall, op.listing)
		if index == nil or listing == nil then
			return "sold_out"
		end
		giveClaim(doc, op.player, listing.itemKey, listing.quantity, listing.detail)
		table.remove(stall.listings, index)
	elseif kind == "rename" then
		if not BoutiqueLouee.validName(op.name) then
			return "invalid_name"
		end
		stall.name = op.name :: string
	elseif kind == "close" then
		empty(doc, id)
	else
		return "unknown_action"
	end
	return nil
end

local function purge(doc: Doc, now: number)
	for id, entry in doc.ops do
		local limit = if entry.t ~= nil
			then BoutiquesData.tombstoneSeconds
			else BoutiquesData.orphanSeconds
		if now - (entry.t or entry.at) > limit then
			doc.ops[id] = nil
		end
	end
end

-- Fonction d'UpdateAsync : pure, rejouable. Une opération déjà faite rend le même résultat sans rien changer.
function BoutiqueLouee.apply(raw: any, op: Op, now: number): (Doc, Outcome)
	local doc = BoutiqueLouee.open(raw)
	local known = doc.ops[op.id]
	if known ~= nil then
		local out: Outcome = known.out
			or {
				ok = false,
				reason = "already_done",
				back = MarketTown.bundle(),
				claim = MarketTown.bundle(),
				holds = stallOf(doc, op.player) ~= nil,
			}
		return doc, copy(out)
	end
	purge(doc, now)
	BoutiqueLouee.expire(doc, now)
	local back: Bundle = copy(op.escrow)
	back.goods = back.goods or {}
	back.details = back.details or {}
	local reason = run(doc, op, back, now)
	local claim = claimOf(doc, op.player)
	doc.claims[op.player] = nil
	local outcome: Outcome = {
		ok = reason == nil,
		reason = reason,
		back = back,
		claim = claim,
		holds = stallOf(doc, op.player) ~= nil,
	}
	doc.ops[op.id] = { at = now, out = copy(outcome) }
	return doc, outcome
end

-- Le profil est sauvegardé sans ses opérations de numéro inférieur à `floor` : leur résultat peut s'effacer.
function BoutiqueLouee.confirm(raw: any, player: string, floor: number, now: number): Doc
	local doc = BoutiqueLouee.open(raw)
	for id, entry in doc.ops do
		local owner, seq = MarketTown.parseId(id)
		if owner == player and seq ~= nil and seq < floor and entry.t == nil then
			doc.ops[id] = { at = entry.at, t = now }
		end
	end
	purge(doc, now)
	return doc
end

-- ---- Profil -------------------------------------------------------------------------------------

function BoutiqueLouee.state(data: any): State
	local state = data.boutiques
	if type(state) ~= "table" then
		state = {}
		data.boutiques = state
	end
	state.seq = state.seq or 0
	state.ops = state.ops or {}
	state.towns = state.towns or {}
	state.depot = state.depot or {}
	return state
end

-- Les fonctions de MarketDepot lisent `data.market` : on leur prête le dépôt des étals. Aucune suspension ici.
local function withDepot(data: any, action: () -> (any, any)): (any, any)
	local state = BoutiqueLouee.state(data)
	local market = data.market
	data.market = state.depot
	local ok, first, second = pcall(action)
	state.depot = data.market or {}
	data.market = market
	assert(ok, first)
	return first, second
end

function BoutiqueLouee.pending(data: any): { Op }
	local list: { Op } = {}
	for _, op in BoutiqueLouee.state(data).ops do
		table.insert(list, op)
	end
	table.sort(list, function(a: Op, b: Op): boolean
		return (select(2, MarketTown.parseId(a.id)) or 0)
			< (select(2, MarketTown.parseId(b.id)) or 0)
	end)
	return list
end

local function floorOf(data: any): number
	local first = BoutiqueLouee.pending(data)[1]
	if first ~= nil then
		return select(2, MarketTown.parseId(first.id)) or 0
	end
	return BoutiqueLouee.state(data).seq + 1
end

-- Vrai si la demande ferait venir au dépôt une marchandise de plus alors qu'il est plein. Reprendre, payer le loyer
-- ou encaisser reste toujours permis ; un dépôt déjà au-dessus est accepté, le joueur le vide.
local function depotFull(state: State, request: Request): boolean
	local kind = request.kind
	if kind ~= "stock" and kind ~= "buy" and kind ~= "unstock" and kind ~= "close" then
		return false
	end
	local held = state.depot[request.town]
	-- Un achat qui grossit une pile déjà au dépôt ne l'allonge pas.
	if kind == "buy" and held ~= nil and (held.goods or {})[request.itemKey or ""] ~= nil then
		return false
	end
	local total = 0
	for _, bundle in state.depot do
		total += count(bundle.goods or {})
	end
	return total >= BoutiquesData.maxDepot
end

-- Écus gardés au dépôt parce que la bourse était pleine : versés dès qu'il y a de la place.
function BoutiqueLouee.collectEcus(data: any)
	local towns = {}
	for town, held in BoutiqueLouee.state(data).depot do
		if (held.ecus or 0) > 0 then
			table.insert(towns, town)
		end
	end
	for _, town in towns do
		withDepot(data, function()
			return MarketDepot.withdrawEcus(data, town)
		end)
	end
end

-- Engage les biens et inscrit l'opération. Un refus ne change rien.
function BoutiqueLouee.begin(
	data: any,
	player: string,
	request: Request,
	now: number
): (Op?, string?)
	local state = BoutiqueLouee.state(data)
	if BoutiquesData.villes[request.town] == nil then
		return nil, "unknown_stall"
	end
	if count(state.ops) >= BoutiquesData.maxPending then
		return nil, "busy"
	end
	local kind = request.kind
	if depotFull(state, request) then
		return nil, "depot_full"
	end
	local escrow = MarketTown.bundle()
	local classes: { string }? = nil
	local ecus = 0
	if kind == "rent" or kind == "pay" then
		local weekly = BoutiqueLouee.rent(request.town, request.stall or "")
		if weekly == nil then
			return nil, "unknown_stall"
		end
		ecus = weekly
	elseif kind == "buy" or kind == "stock" then
		local quantity, price = request.quantity, request.unitPrice
		if
			quantity == nil
			or not MarketDepot.isCount(quantity)
			or quantity > BoutiquesData.maxQuantity
		then
			return nil, "invalid_quantity"
		elseif
			price == nil
			or not MarketDepot.isCount(price)
			or price > BoutiquesData.maxUnitPrice
		then
			return nil, "invalid_price"
		elseif quantity * price > BoutiquesData.maxOrderValue then
			return nil, "order_too_large"
		end
		if kind == "buy" then
			ecus = quantity * price
			local owned = {}
			for _, book in data.books do
				table.insert(owned, book.classId)
			end
			classes = owned
		end
	elseif kind ~= "unstock" and kind ~= "close" and kind ~= "rename" and kind ~= "sweep" then
		return nil, "unknown_action"
	end
	if (kind == "rent" or kind == "rename") and not BoutiqueLouee.validName(request.name) then
		return nil, "invalid_name"
	end
	if data.ecus - (request.frozenEcus or 0) < ecus then
		return nil, "not_enough_ecus"
	end
	if kind == "stock" then
		local itemKey = request.itemKey or ""
		local quantity = request.quantity :: number
		local frozen = request.frozenQuantity or 0
		if frozen > 0 and MarketLedger.count(data, itemKey) - frozen < quantity then
			return nil, "in_trade"
		end
		-- Refuse ce qui est porté, équipé, d'histoire ou absent, sans rien changer.
		local ok, detail = MarketDepot.take(data, itemKey, quantity)
		if not ok then
			return nil, detail
		end
		escrow.goods[itemKey] = quantity
		escrow.details[itemKey] = detail
	end
	data.ecus -= ecus
	escrow.ecus = ecus
	state.seq += 1
	local op: Op = {
		id = string.format("%s:%d", player, state.seq),
		player = player,
		kind = kind,
		town = request.town,
		stall = request.stall,
		listing = request.listing,
		itemKey = request.itemKey,
		quantity = request.quantity,
		unitPrice = request.unitPrice,
		name = request.name,
		vip = request.vip,
		classes = classes,
		escrow = escrow,
		at = now,
	}
	state.ops[op.id] = op
	return op, nil
end

local function giveBack(data: any, town: string, bundle: Bundle, maxBooks: number)
	withDepot(data, function()
		MarketDepot.giveBack(data, town, bundle, maxBooks)
		return nil, nil
	end)
end

-- L'opération n'est jamais partie : tout revient.
function BoutiqueLouee.undo(data: any, id: string, maxBooks: number)
	local state = BoutiqueLouee.state(data)
	local op = state.ops[id]
	if op ~= nil then
		state.ops[id] = nil
		giveBack(data, op.town, copy(op.escrow), maxBooks)
	end
end

-- Range le résultat, une seule fois. L'argent dû va droit dans la bourse, les objets dus au dépôt de la ville.
function BoutiqueLouee.settle(data: any, id: string, outcome: Outcome, maxBooks: number): boolean
	local state = BoutiqueLouee.state(data)
	local op = state.ops[id]
	if op == nil then
		return false
	end
	state.ops[id] = nil
	local back, claim = copy(outcome.back), copy(outcome.claim)
	back.goods, back.details = back.goods or {}, back.details or {}
	claim.goods, claim.details = claim.goods or {}, claim.details or {}
	giveBack(data, op.town, back, maxBooks)
	-- L'argent va dans la bourse jusqu'à son plafond, le reste attend au dépôt.
	giveBack(data, op.town, { ecus = claim.ecus, goods = {}, details = {} }, maxBooks)
	claim.ecus = 0
	withDepot(data, function()
		MarketDepot.deposit(data, op.town, claim)
		return nil, nil
	end)
	if outcome.holds then
		state.towns[op.town] = true
	else
		state.towns[op.town] = nil
	end
	return true
end

-- Reprend des objets au dépôt de l'étal, dans la limite de `room` (poids, voir Transport.acceptable).
function BoutiqueLouee.withdraw(
	data: any,
	town: string,
	itemKey: string,
	quantity: number,
	room: number,
	maxBooks: number
): (boolean, string?)
	local ok, reason = withDepot(data, function()
		return MarketDepot.withdrawGoods(data, town, itemKey, quantity, room, maxBooks)
	end)
	BoutiqueLouee.collectEcus(data)
	return ok == true, reason
end

-- ---- Envoi --------------------------------------------------------------------------------------

-- Envoie les opérations en attente, dans l'ordre. Une écriture sans réponse reste en attente : la renvoyer est sans
-- risque. Renvoie les résultats par numéro d'opération.
function BoutiqueLouee.send(port: Port, player: string, maxBooks: number): { [string]: Outcome }
	local results: { [string]: Outcome } = {}
	local data = port.data()
	if data == nil then
		return results
	end
	BoutiqueLouee.collectEcus(data)
	local touched: { [string]: boolean } = {}
	for _, op in BoutiqueLouee.pending(data) do
		local outcome: Outcome? = nil
		local sent = port.update(op.town, function(raw: any): any
			local doc, out = BoutiqueLouee.apply(raw, op, port.now())
			outcome = out
			return doc
		end)
		local fresh = port.data()
		if not sent or outcome == nil or fresh == nil then
			break
		end
		BoutiqueLouee.settle(fresh, op.id, outcome, maxBooks)
		results[op.id] = outcome
		touched[op.town] = true
	end
	-- Les résultats ne s'effacent du document qu'une fois le profil réellement sauvegardé sans ces opérations.
	if next(touched) ~= nil and port.data() ~= nil then
		local floor = floorOf(port.data())
		if port.flush() then
			for town in touched do
				port.update(town, function(raw: any): any
					return BoutiqueLouee.confirm(raw, player, floor, port.now())
				end)
			end
		end
	end
	return results
end

-- Une action du joueur : engager, sauvegarder, envoyer. `maxBooks` : limite de livres possédés.
-- Raison « pending » : l'écriture n'a pas répondu, l'opération repartira toute seule.
function BoutiqueLouee.execute(
	port: Port,
	player: string,
	request: Request,
	maxBooks: number
): (boolean, string?)
	local data = port.data()
	if data == nil then
		return false, "not_loaded"
	end
	-- L'ordre compte : d'abord ce qui attend encore.
	if next(BoutiqueLouee.state(data).ops) ~= nil then
		BoutiqueLouee.send(port, player, maxBooks)
		data = port.data()
		if data == nil then
			return false, "not_loaded"
		elseif next(BoutiqueLouee.state(data).ops) ~= nil then
			return false, "unavailable"
		end
	end
	if port.gel ~= nil then
		port.gel(request)
	end
	local op, reason = BoutiqueLouee.begin(data, player, request, port.now())
	if op == nil then
		return false, reason
	end
	if not port.flush() then
		local fresh = port.data()
		if fresh ~= nil then
			BoutiqueLouee.undo(fresh, op.id, maxBooks)
		end
		return false, "save_failed"
	end
	local outcome = BoutiqueLouee.send(port, player, maxBooks)[op.id]
	if outcome == nil then
		return false, "pending"
	end
	return outcome.ok == true, outcome.reason
end

return BoutiqueLouee
