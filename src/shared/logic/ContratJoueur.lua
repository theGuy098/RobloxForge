--!strict
-- Contrats entre joueurs (PD §16.4, §15.6) : une commande avec l'argent bloqué, remplie par un autre joueur, payée même
-- si l'auteur est parti. Logique pure ; même principe que MarketTown / MarketOutbox, avec son propre dépôt.
--
-- Côté partagé : un document DataStore par ville. `apply` est la fonction donnée à UpdateAsync, rappelée autant de fois
-- qu'il faut si un autre serveur écrit en même temps. Une opération porte un numéro : la rejouer rend le même résultat.
-- Côté profil (`data.contratsJoueurs`, facultatif) : ce qu'on engage sort du sac et entre dans la boîte d'envoi, le
-- profil est sauvegardé, PUIS l'opération part. Rien n'est jamais à deux endroits ni nulle part.
-- `back` : ce qui n'a pas servi. `claim` : ce que le contrat livre (écus au porteur, biens au dépôt de la ville).
-- Le dépôt des contrats est à part : MarketService réécrit `data.market`, on ne doit rien y poser.

local ArmorData = require("../data/ArmorData")
local DataSchema = require("./DataSchema")
local MarketData = require("../data/MarketData")
local MarketDepot = require("./MarketDepot")
local MarketLedger = require("./MarketLedger")
local WeaponCatalog = require("../data/WeaponCatalog")

export type Bundle = MarketDepot.Bundle
export type Want = {
	kind: string, -- "material" | "consumable" | "item"
	id: string, -- matériau (avec @rareté), consommable, ou famille d'objet (« epees », « armure_casque »)
	minRarity: string?,
	minLevel: number?,
	forged: boolean?, -- l'objet doit porter le nom d'un artisan
}
export type Contract = {
	id: string,
	owner: string,
	want: Want,
	total: number,
	remaining: number,
	unitPrice: number,
	createdAt: number,
	expiresAt: number,
}
export type Op = {
	id: string, -- « joueur:numéro »
	player: string,
	kind: string, -- create | fill | cancel | collect
	town: string,
	contractId: string?,
	want: Want?,
	quantity: number?,
	unitPrice: number?,
	duration: number?,
	vip: boolean?,
	escrow: Bundle,
	at: number,
}
export type Outcome = {
	ok: boolean,
	reason: string?,
	filled: number,
	fee: number,
	back: Bundle,
	claim: Bundle,
}
export type Doc = {
	contracts: { [string]: Contract },
	claims: { [string]: Bundle },
	ops: { [string]: { at: number, out: Outcome?, t: number? } },
	burned: number, -- taxes retirées du jeu
}
export type State = {
	seq: number,
	ops: { [string]: Op },
	towns: { [string]: boolean }, -- villes où un contrat de ce joueur peut encore lui devoir quelque chose
	depot: { [string]: Bundle },
}
export type Request = {
	kind: string,
	town: string,
	contractId: string?,
	want: Want?,
	quantity: number?,
	unitPrice: number?,
	duration: number?,
	itemId: string?, -- objet livré
	vip: boolean?,
}
-- Ce que le joueur propose à un échange en cours : intouchable.
export type Frozen = { ecus: number, quantity: (itemKey: string) -> number }

local ContratJoueur = {}

ContratJoueur.rules = {
	maxPerPlayer = 5, -- contrats ouverts d'un joueur dans une ville
	maxPerTown = 200,
	maxQuantity = 999,
	maxUnitPrice = 100000,
	maxValue = 1000000,
	durations = { 86400, 3 * 86400, 7 * 86400 },
	maxPending = 8,
	maxDepot = 20, -- marchandises qui attendent au dépôt : au-delà, plus de nouvelle commande (taille du profil)
	tombstoneSeconds = 3600,
	orphanSeconds = 400 * 86400,
}
local R = ContratJoueur.rules

local RANK: { [string]: number } = { commun = 1, rare = 2, epique = 3, legendaire = 4 }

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

function ContratJoueur.bundle(): Bundle
	return { ecus = 0, goods = {}, details = {} }
end

local function empty(b: Bundle): boolean
	return b.ecus <= 0 and next(b.goods) == nil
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

-- Clé de sac d'une marchandise commandée (un objet unique se reconnaît à sa fiche, pas à sa clé).
function ContratJoueur.wantKey(want: Want): string
	return want.kind .. ":" .. want.id
end

-- On choisit à la forge une famille, pas un modèle : la commande porte donc sur la famille.
local families: { [string]: string } = {}
for _, weapon in WeaponCatalog.weapons do
	families[weapon.id] = weapon.category
end
ContratJoueur.weaponFamilies = WeaponCatalog.categories
function ContratJoueur.familyOf(defId: any): string?
	local piece = ArmorData.byId[defId]
	return if piece then "armure_" .. piece.slot else families[defId]
end

-- Vrai si la fiche d'objet répond à la commande.
function ContratJoueur.matches(want: Want, detail: any): boolean
	return type(detail) == "table"
		and ContratJoueur.familyOf(detail.defId) == want.id
		and (RANK[detail.rarity] or 0) >= (RANK[want.minRarity or "commun"] or 1)
		and (detail.itemLevel or 0) >= (want.minLevel or 0)
		and detail.damaged ~= true
		and (detail.durability == nil or detail.durability >= 100)
		and detail.storyItem ~= true
		and not detail.bound
		and not detail.paid
		and (want.forged ~= true or detail.smithName ~= nil)
end

local function validWant(want: any): boolean
	if type(want) ~= "table" or type(want.id) ~= "string" or want.id == "" then
		return false
	end
	if want.kind ~= "material" and want.kind ~= "consumable" and want.kind ~= "item" then
		return false
	end
	if want.minRarity ~= nil and RANK[want.minRarity] == nil then
		return false
	end
	local level = want.minLevel
	return level == nil or (type(level) == "number" and level >= 0 and level % 1 == 0)
end

-- Raison qui refuse les termes d'une commande, ou nil.
local function termsRefusal(want: any, quantity: any, price: any, duration: any): string?
	if not validWant(want) then
		return "unknown_item"
	end
	if not MarketDepot.isCount(quantity) or quantity > R.maxQuantity then
		return "invalid_quantity"
	end
	if want.kind == "item" and quantity ~= 1 then
		return "invalid_quantity"
	end
	if not MarketDepot.isCount(price) or price > R.maxUnitPrice then
		return "invalid_price"
	end
	if quantity * price > R.maxValue then
		return "order_too_large"
	end
	if duration == nil or R.durations[duration] == nil then
		return "invalid_duration"
	end
	return nil
end

----------------------------------------------------------------------------------------------- Document de la ville

function ContratJoueur.open(raw: any): Doc
	local doc: any = if type(raw) == "table" then copy(raw) else {}
	doc.contracts = doc.contracts or {}
	doc.claims = doc.claims or {}
	doc.ops = doc.ops or {}
	doc.burned = doc.burned or 0
	return doc
end

local function claimOf(doc: Doc, player: string): Bundle
	local claim = doc.claims[player]
	if claim == nil then
		claim = ContratJoueur.bundle()
		doc.claims[player] = claim
	end
	claim.goods = claim.goods or {}
	claim.details = claim.details or {}
	return claim
end

local function refund(doc: Doc, contract: Contract)
	claimOf(doc, contract.owner).ecus += contract.remaining * contract.unitPrice
	doc.contracts[contract.id] = nil
end

local function expire(doc: Doc, now: number)
	local gone = {}
	for _, contract in doc.contracts do
		if contract.expiresAt <= now then
			table.insert(gone, contract)
		end
	end
	for _, contract in gone do
		refund(doc, contract)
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

local function openCount(doc: Doc, player: string): number
	local n = 0
	for _, contract in doc.contracts do
		if contract.owner == player then
			n += 1
		end
	end
	return n
end

local function feeOf(pay: number, vip: boolean?): number
	local rates = if vip then MarketData.rates.vip else MarketData.rates.standard
	return math.min(pay, math.max(MarketData.minSaleTax, math.floor(pay * rates.saleTax)))
end
ContratJoueur.feeOf = feeOf

-- Exécute l'opération sur le document. Renvoie (réussite, raison, quantité prise, taxe) ; `wallet` est ce qui revient.
local function run(
	doc: Doc,
	op: Op,
	wallet: Bundle,
	now: number
): (boolean, string?, number, number)
	if op.kind == "collect" then
		return true, nil, 0, 0
	end
	if op.kind == "create" then
		local want, quantity, price = op.want, op.quantity or 0, op.unitPrice or 0
		local refusal = termsRefusal(want, quantity, price, op.duration)
		if refusal ~= nil then
			return false, refusal, 0, 0
		end
		if openCount(doc, op.player) >= R.maxPerPlayer then
			return false, "too_many", 0, 0
		end
		if count(doc.contracts) >= R.maxPerTown then
			return false, "board_full", 0, 0
		end
		-- L'échéance part de la commande : une opération arrivée trop tard rend l'argent.
		local expiresAt = op.at + R.durations[op.duration :: number]
		if expiresAt <= now then
			return false, "expired", 0, 0
		end
		if wallet.ecus ~= quantity * price then
			return false, "not_enough_ecus", 0, 0
		end
		wallet.ecus = 0
		doc.contracts[op.id] = {
			id = op.id,
			owner = op.player,
			want = copy(want),
			total = quantity,
			remaining = quantity,
			unitPrice = price,
			createdAt = op.at,
			expiresAt = expiresAt,
		}
		return true, nil, quantity, 0
	end
	local contract = doc.contracts[op.contractId or ""]
	if contract == nil then
		return false, "gone", 0, 0
	end
	if op.kind == "cancel" then
		if contract.owner ~= op.player then
			return false, "not_owner", 0, 0
		end
		refund(doc, contract)
		return true, nil, 0, 0
	end
	if op.kind ~= "fill" then
		return false, "unknown_action", 0, 0
	end
	if contract.owner == op.player then
		return false, "own_contract", 0, 0
	end
	-- Une seule marchandise engagée, et elle doit répondre à la commande.
	local key, offered = next(wallet.goods)
	if key == nil or offered == nil or next(wallet.goods, key) ~= nil or offered < 1 then
		return false, "missing_goods", 0, 0
	end
	local want = contract.want
	if want.kind == "item" then
		if offered ~= 1 or not ContratJoueur.matches(want, wallet.details[key]) then
			return false, "wrong_item", 0, 0
		end
	elseif key ~= ContratJoueur.wantKey(want) then
		return false, "wrong_item", 0, 0
	end
	-- Un autre serveur a pu livrer entre-temps : on ne prend que ce qui manque encore, le reste revient.
	local taken = math.min(offered, contract.remaining)
	local pay = taken * contract.unitPrice
	local fee = feeOf(pay, op.vip)
	local owner = claimOf(doc, contract.owner)
	owner.goods[key] = (owner.goods[key] or 0) + taken
	if wallet.details[key] ~= nil then
		owner.details[key] = copy(wallet.details[key])
	end
	if offered > taken then
		wallet.goods[key] = offered - taken
	else
		wallet.goods[key] = nil
		wallet.details[key] = nil
	end
	claimOf(doc, op.player).ecus += pay - fee
	doc.burned += fee
	contract.remaining -= taken
	if contract.remaining <= 0 then
		doc.contracts[contract.id] = nil
	end
	return true, nil, taken, fee
end

-- Applique une opération. Pure : ni `raw` ni `op` ne sont modifiés.
function ContratJoueur.apply(raw: any, op: Op, now: number): (Doc, Outcome)
	local doc = ContratJoueur.open(raw)
	local function nothing(reason: string): Outcome
		return {
			ok = false,
			reason = reason,
			filled = 0,
			fee = 0,
			back = ContratJoueur.bundle(),
			claim = ContratJoueur.bundle(),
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
	local ok, reason, filled, fee = run(doc, op, wallet, now)
	local claim = doc.claims[op.player] or ContratJoueur.bundle()
	doc.claims[op.player] = nil
	local outcome: Outcome = {
		ok = ok,
		reason = reason,
		filled = filled,
		fee = fee,
		back = wallet,
		claim = claim,
	}
	doc.ops[op.id] = { at = now, out = copy(outcome) }
	return doc, outcome
end

-- Le profil est sauvegardé sans ses opérations de numéro inférieur à `floor` : leur résultat peut s'effacer.
function ContratJoueur.confirm(raw: any, player: string, floor: number, now: number): Doc
	local doc = ContratJoueur.open(raw)
	for id, entry in doc.ops do
		local owner, seq = parseId(id)
		if owner == player and seq ~= nil and seq < floor and entry.t == nil then
			doc.ops[id] = { at = entry.at, t = now }
		end
	end
	purge(doc, now)
	return doc
end

-- Vrai si la ville doit quelque chose au joueur (livraison, ou contrat échu à rembourser).
function ContratJoueur.owes(doc: Doc, player: string, now: number): boolean
	local claim = doc.claims[player]
	if claim ~= nil and (claim.ecus > 0 or next(claim.goods or {}) ~= nil) then
		return true
	end
	for _, contract in doc.contracts do
		if contract.owner == player and contract.expiresAt <= now then
			return true
		end
	end
	return false
end

function ContratJoueur.hasOpen(doc: Doc, player: string): boolean
	return openCount(doc, player) > 0
end

-- Contrats visibles, les plus proches de l'échéance d'abord.
function ContratJoueur.list(doc: Doc, now: number): { Contract }
	local list: { Contract } = {}
	for _, contract in doc.contracts do
		if contract.expiresAt > now then
			table.insert(list, contract)
		end
	end
	table.sort(list, function(a: Contract, b: Contract): boolean
		if a.expiresAt ~= b.expiresAt then
			return a.expiresAt < b.expiresAt
		end
		return a.id < b.id
	end)
	return list
end

------------------------------------------------------------------------------------------------------------ Profil

function ContratJoueur.state(data: any): State
	local state = data.contratsJoueurs
	if type(state) ~= "table" then
		state = { seq = 0, ops = {}, towns = {}, depot = {} }
		data.contratsJoueurs = state
	end
	return state
end

function ContratJoueur.pending(data: any): { Op }
	local list: { Op } = {}
	local state = data.contratsJoueurs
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

function ContratJoueur.floor(data: any): number
	local state = ContratJoueur.state(data)
	local first = ContratJoueur.pending(data)[1]
	if first ~= nil then
		return select(2, parseId(first.id)) or 0
	end
	return state.seq + 1
end

local function depotOf(state: State, town: string): Bundle
	local held = state.depot[town]
	if held == nil then
		held = ContratJoueur.bundle()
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
	local room = math.max(0, DataSchema.LIMITS.counter - data.ecus)
	local now = math.min(amount, room)
	data.ecus += now
	held.ecus += amount - now
end

-- Écus gardés au dépôt parce que la bourse était pleine : versés dès qu'il y a de la place. Vrai si la bourse a reçu
-- quelque chose.
function ContratJoueur.collectEcus(data: any): boolean
	local state = data.contratsJoueurs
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

-- Rend au sac ce qui peut y entrer ; le reste va au dépôt des contrats de la ville.
local function restore(data: any, town: string, bundle: Bundle, maxBooks: number)
	local state = ContratJoueur.state(data)
	local held = depotOf(state, town)
	pay(data, held, bundle.ecus)
	for key, quantity in (bundle.goods or {}) :: { [string]: number } do
		local detail = (bundle.details or {})[key]
		if
			MarketDepot.bagRefusal(data, key, detail, maxBooks) == nil
			and MarketLedger.count(data, key) + quantity <= DataSchema.LIMITS.counter
		then
			MarketDepot.give(data, key, quantity, copy(detail))
		else
			addTo(held, { ecus = 0, goods = { [key] = quantity }, details = { [key] = detail } })
		end
	end
	prune(state, town)
end

-- Engage les biens et inscrit l'opération. Un refus ne change rien.
function ContratJoueur.begin(
	data: any,
	player: string,
	request: Request,
	frozen: Frozen,
	now: number
): (Op?, string?)
	local state = ContratJoueur.state(data)
	if count(state.ops) >= R.maxPending then
		return nil, "busy"
	end
	local escrow = ContratJoueur.bundle()
	local kind = request.kind
	if kind == "create" then
		local refusal =
			termsRefusal(request.want, request.quantity, request.unitPrice, request.duration)
		if refusal ~= nil then
			return nil, refusal
		end
		local waiting = 0
		for _, held in state.depot do
			waiting += count(held.goods or {})
		end
		if waiting >= R.maxDepot then
			return nil, "depot_full"
		end
		local value = (request.quantity :: number) * (request.unitPrice :: number)
		if data.ecus < value then
			return nil, "not_enough_ecus"
		end
		if data.ecus - frozen.ecus < value then
			return nil, "in_trade"
		end
		data.ecus -= value
		escrow.ecus = value
		state.towns[request.town] = true
	elseif kind == "fill" then
		local want, quantity = request.want, request.quantity
		if want == nil or not validWant(want) then
			return nil, "unknown_item"
		end
		if quantity == nil or not MarketDepot.isCount(quantity) or quantity > R.maxQuantity then
			return nil, "invalid_quantity"
		end
		local key = ContratJoueur.wantKey(want)
		if want.kind == "item" then
			key = "item:" .. (request.itemId or "")
			quantity = 1
			local item = data.items[request.itemId or ""]
			if item == nil then
				return nil, "missing_goods"
			end
			if item.storyItem ~= true and not ContratJoueur.matches(want, item) then
				return nil, "wrong_item"
			end
		end
		local hold = frozen.quantity(key)
		if hold > 0 and MarketLedger.count(data, key) - hold < quantity then
			return nil, "in_trade"
		end
		local ok, detail = MarketDepot.take(data, key, quantity)
		if not ok then
			return nil, detail
		end
		escrow.goods[key] = quantity
		escrow.details[key] = detail
	elseif kind ~= "cancel" and kind ~= "collect" then
		return nil, "unknown_action"
	end
	state.seq += 1
	local op: Op = {
		id = string.format("%s:%d", player, state.seq),
		player = player,
		kind = kind,
		town = request.town,
		contractId = request.contractId,
		want = if kind == "create" then copy(request.want) else nil,
		quantity = request.quantity,
		unitPrice = request.unitPrice,
		duration = request.duration,
		vip = request.vip,
		escrow = escrow,
		at = now,
	}
	state.ops[op.id] = op
	return op, nil
end

-- L'opération n'est jamais partie : tout revient.
function ContratJoueur.undo(data: any, id: string, maxBooks: number)
	local state = ContratJoueur.state(data)
	local op = state.ops[id]
	if op ~= nil then
		state.ops[id] = nil
		restore(data, op.town, op.escrow, maxBooks)
		ContratJoueur.collectEcus(data)
	end
end

-- Range le résultat, une seule fois : l'opération quitte le profil dans le même geste. Faux si elle n'y est plus.
function ContratJoueur.settle(data: any, id: string, outcome: Outcome, maxBooks: number): boolean
	local state = ContratJoueur.state(data)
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
	if not empty(held) then
		state.towns[op.town] = true
	end
	prune(state, op.town)
	ContratJoueur.collectEcus(data)
	return true
end

-- Retire du dépôt des contrats. `room` : exemplaires que le joueur peut encore porter.
function ContratJoueur.withdraw(
	data: any,
	town: string,
	itemKey: string,
	quantity: number,
	room: number,
	maxBooks: number
): (boolean, string?)
	local state = ContratJoueur.state(data)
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
	held.goods[itemKey] = if stored > quantity then stored - quantity else nil
	if held.goods[itemKey] == nil and held.details ~= nil then
		held.details[itemKey] = nil
	end
	MarketDepot.give(data, itemKey, quantity, copy(detail))
	prune(state, town)
	ContratJoueur.collectEcus(data)
	return true, nil
end

return ContratJoueur
