--!strict
-- Côté profil d'une opération de marché. Avant d'écrire dans le marché partagé, ce que le joueur engage sort du sac et
-- entre dans `data.marketOutbox`, dans le même profil. Le profil est sauvegardé, PUIS l'opération part. Si le serveur
-- s'arrête n'importe où, le profil relu contient soit le bien, soit l'opération à renvoyer sous le même numéro.
-- Champ facultatif du profil : { seq, ops = { [id] = opération }, open = { [document] = vrai }, towns = { [ville] = vrai } }.
-- `open` : documents où une opération de ce joueur attend encore d'être confirmée. `towns` : villes où il a des annonces.

local MarketDepot = require("./MarketDepot")
local MarketTown = require("./MarketTown")

export type State = {
	seq: number,
	ops: { [string]: MarketTown.Op },
	open: { [string]: boolean },
	towns: { [string]: boolean },
	-- Envois illisibles gardés de côté (logic/ProfilFacultatif) : jamais renvoyés ni effacés.
	garde: { [string]: any }?,
}
export type Request = {
	kind: string,
	town: string,
	shard: number,
	itemKey: string?,
	quantity: number?,
	unitPrice: number?,
	orderId: string?,
	classId: string?,
	vip: boolean?,
	elsewhere: number?,
	-- Frais d'annonce à payer d'avance (vente).
	fee: number?,
}

local MarketOutbox = {}

local function count(map: { [any]: any }): number
	local n = 0
	for _ in map do
		n += 1
	end
	return n
end

function MarketOutbox.state(data: any): State
	local state = data.marketOutbox
	if type(state) ~= "table" then
		state = { seq = 0, ops = {}, open = {}, towns = {} }
		data.marketOutbox = state
	end
	return state
end

function MarketOutbox.pending(data: any): { MarketTown.Op }
	local list: { MarketTown.Op } = {}
	local state = data.marketOutbox
	if type(state) == "table" then
		for _, op in state.ops do
			table.insert(list, op)
		end
	end
	table.sort(list, function(a: MarketTown.Op, b: MarketTown.Op): boolean
		return (select(2, MarketTown.parseId(a.id)) or 0)
			< (select(2, MarketTown.parseId(b.id)) or 0)
	end)
	return list
end

-- Plus petit numéro encore utile : tout ce qui est avant est réglé dans ce profil.
function MarketOutbox.floor(data: any): number
	local state = data.marketOutbox
	if type(state) ~= "table" then
		return 0
	end
	local pending = MarketOutbox.pending(data)
	local lowest = if #pending > 0
		then (select(2, MarketTown.parseId(pending[1].id))) or 0
		else state.seq + 1
	-- Un envoi gardé de côté n'est pas réglé : le marché doit se souvenir de son résultat.
	for id in state.garde or {} do
		local seq = select(2, MarketTown.parseId(id))
		if seq ~= nil then
			lowest = math.min(lowest, seq)
		end
	end
	return lowest
end

-- Engage les biens et inscrit l'opération. Un refus ne change rien.
function MarketOutbox.begin(
	data: any,
	player: string,
	request: Request,
	rules: {
		maxPending: number,
		maxQuantity: number,
		maxUnitPrice: number,
		maxOrderValue: number,
	},
	now: number
): (MarketTown.Op?, string?)
	local state = MarketOutbox.state(data)
	if count(state.ops) >= rules.maxPending then
		return nil, "busy"
	end
	local escrow = MarketTown.bundle()
	local kind = request.kind
	if kind ~= "cancel" and kind ~= "sweep" then
		local quantity, price, itemKey = request.quantity, request.unitPrice, request.itemKey
		if itemKey == nil then
			return nil, "unknown_item"
		end
		if quantity == nil or not MarketDepot.isCount(quantity) or quantity > rules.maxQuantity then
			return nil, "invalid_quantity"
		end
		if price == nil or not MarketDepot.isCount(price) or price > rules.maxUnitPrice then
			return nil, "invalid_price"
		end
		if quantity * price > rules.maxOrderValue then
			return nil, "order_too_large"
		end
		if kind == "sell" or kind == "sellNow" then
			local fee = if kind == "sell" then request.fee or 0 else 0
			if data.ecus < fee then
				return nil, "not_enough_ecus"
			end
			local ok, detail = MarketDepot.take(data, itemKey, quantity)
			if not ok then
				return nil, detail
			end
			escrow.goods[itemKey] = quantity
			escrow.details[itemKey] = detail
			escrow.ecus = fee
		elseif kind == "buyOrder" then
			escrow.ecus = quantity * price
		elseif kind == "buyNow" then
			-- Achat partiel permis : on n'engage jamais plus que ce qu'on a.
			escrow.ecus = math.min(quantity * price, data.ecus)
			if escrow.ecus < 1 then
				return nil, "not_enough_ecus"
			end
		else
			return nil, "unknown_action"
		end
		if data.ecus < escrow.ecus then
			return nil, "not_enough_ecus"
		end
		data.ecus -= escrow.ecus
	end
	state.seq += 1
	local op: MarketTown.Op = {
		id = string.format("%s:%d", player, state.seq),
		player = player,
		kind = kind,
		town = request.town,
		shard = request.shard,
		itemKey = request.itemKey,
		quantity = request.quantity,
		unitPrice = request.unitPrice,
		orderId = request.orderId,
		escrow = escrow,
		classId = request.classId,
		vip = request.vip,
		elsewhere = request.elsewhere,
		at = now,
	}
	state.ops[op.id] = op
	return op, nil
end

-- L'opération n'est jamais partie : tout revient.
function MarketOutbox.undo(data: any, id: string, maxBooks: number)
	local state = MarketOutbox.state(data)
	local op = state.ops[id]
	if op ~= nil then
		state.ops[id] = nil
		MarketDepot.giveBack(data, op.town, op.escrow, maxBooks)
	end
end

-- Range le résultat. Une seule fois : l'opération quitte le profil dans le même geste. Faux si elle n'y est plus.
function MarketOutbox.settle(
	data: any,
	id: string,
	outcome: MarketTown.Outcome,
	docKey: string,
	maxBooks: number
): boolean
	local state = MarketOutbox.state(data)
	local op = state.ops[id]
	if op == nil then
		return false
	end
	state.ops[id] = nil
	state.open[docKey] = true
	if outcome.orderId ~= nil then
		state.towns[op.town] = true
	end
	MarketDepot.giveBack(data, op.town, outcome.back, maxBooks)
	MarketDepot.deposit(data, op.town, outcome.claim)
	return true
end

return MarketOutbox
