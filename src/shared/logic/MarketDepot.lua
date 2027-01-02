--!strict
-- Dépôt d'une ville (`data.market[ville]`) et mouvements entre ce dépôt, le sac et ce qu'on engage. Tout ce qui est
-- livré (marché, passeur, mule rentrée) y arrive ; le joueur vient le chercher sur place, dans la limite du poids.
-- Logique pure. Le sac et le dépôt sont dans le même profil : un mouvement est écrit en entier ou pas du tout.

local DataSchema = require("./DataSchema")
local MarketLedger = require("./MarketLedger")

export type Bundle = {
	ecus: number,
	goods: { [string]: number },
	details: { [string]: any },
}

local MarketDepot = {}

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

function MarketDepot.isCount(value: any): boolean
	return type(value) == "number"
		and value == value
		and value >= 1
		and value <= DataSchema.LIMITS.counter
		and value % 1 == 0
end

-- Objets uniques du profil (sac et coffres) : le schéma refuse un profil qui dépasse MAX_ITEMS.
function MarketDepot.itemCount(data: any): number
	local n = 0
	for _ in data.items do
		n += 1
	end
	for _, vault in data.townStorage or {} do
		for _ in vault.items do
			n += 1
		end
	end
	return n
end

-- Raison qui empêche ce bien d'entrer dans le sac, ou nil. Le poids se vérifie à part.
function MarketDepot.bagRefusal(data: any, itemKey: string, detail: any, maxBooks: number): string?
	local kind, id = MarketLedger.split(itemKey)
	if kind == "item" then
		if type(detail) ~= "table" or data.items[id] ~= nil then
			return "unknown_item"
		end
		if MarketDepot.itemCount(data) >= DataSchema.MAX_ITEMS then
			return "bag_full"
		end
	elseif kind == "book" then
		if type(detail) ~= "table" or data.books[id] ~= nil then
			return "unknown_item"
		end
		local count = 0
		for _, owned in data.books do
			count += 1
			if owned.classId == detail.classId then
				return "already_owned"
			end
		end
		if count >= maxBooks then
			return "book_limit"
		end
	elseif kind ~= "material" and kind ~= "consumable" then
		return "unknown_item"
	end
	return nil
end

-- Sort `quantity` exemplaires du sac. Un objet porté, un livre équipé ou un objet d'histoire ne sort pas. Renvoie
-- (vrai, fiche de l'objet unique) ou (faux, raison) ; un refus ne change rien.
function MarketDepot.take(data: any, itemKey: string, quantity: number): (boolean, any)
	if not MarketDepot.isCount(quantity) then
		return false, "invalid_quantity"
	end
	local kind, id = MarketLedger.split(itemKey)
	if kind == nil then
		return false, "unknown_item"
	end
	local owned = MarketLedger.count(data, itemKey)
	if owned < quantity then
		if kind == "item" and data.items[id] ~= nil then
			return false, if data.items[id].storyItem == true then "story_item" else "equipped"
		end
		return false, "missing_goods"
	end
	local wallet = MarketLedger.wallet(data, itemKey)
	local detail = wallet.details[itemKey]
	wallet.goods[itemKey] = if owned > quantity then owned - quantity else nil
	MarketLedger.apply(data, wallet, itemKey)
	return true, detail
end

-- Met un bien dans le sac. L'appelant a vérifié `bagRefusal`.
local function give(data: any, itemKey: string, quantity: number, detail: any)
	local wallet = MarketLedger.wallet(data, itemKey)
	wallet.goods[itemKey] = (wallet.goods[itemKey] or 0) + quantity
	wallet.details[itemKey] = detail
	MarketLedger.apply(data, wallet, itemKey)
end
MarketDepot.give = give

-- Ajoute un lot au dépôt d'une ville.
function MarketDepot.deposit(data: any, town: string, bundle: Bundle)
	if bundle.ecus <= 0 and next(bundle.goods) == nil then
		return
	end
	local market = data.market
	if market == nil then
		market = {}
		data.market = market
	end
	local held = market[town]
	if held == nil then
		held = { ecus = 0, goods = {}, details = {} }
		market[town] = held
	end
	held.ecus += bundle.ecus
	for itemKey, quantity in bundle.goods do
		held.goods[itemKey] = (held.goods[itemKey] or 0) + quantity
		if bundle.details[itemKey] ~= nil then
			held.details[itemKey] = copy(bundle.details[itemKey])
		end
	end
end

-- Écus que la bourse peut encore recevoir. Au-delà, un chargement les effacerait : ils doivent rester dus.
function MarketDepot.ecuRoom(data: any): number
	return math.max(0, DataSchema.LIMITS.counter - data.ecus)
end

-- Faux si la pile du sac dépasserait le plafond du profil.
function MarketDepot.stackFits(data: any, itemKey: string, quantity: number): boolean
	return MarketLedger.count(data, itemKey) + quantity <= DataSchema.LIMITS.counter
end

-- Rend un lot au sac ; ce qui ne peut pas y entrer (écus compris) va au dépôt de la ville.
function MarketDepot.giveBack(data: any, town: string, bundle: Bundle, maxBooks: number)
	local paid = math.min(bundle.ecus, MarketDepot.ecuRoom(data))
	data.ecus += paid
	local rest: Bundle = { ecus = bundle.ecus - paid, goods = {}, details = {} }
	for itemKey, quantity in bundle.goods do
		local detail = bundle.details[itemKey]
		if
			MarketDepot.bagRefusal(data, itemKey, detail, maxBooks) == nil
			and MarketDepot.stackFits(data, itemKey, quantity)
		then
			give(data, itemKey, quantity, copy(detail))
		else
			rest.goods[itemKey] = quantity
			rest.details[itemKey] = detail
		end
	end
	MarketDepot.deposit(data, town, rest)
end

local function prune(data: any, town: string)
	local held = data.market[town]
	if held.ecus == 0 and next(held.goods) == nil then
		data.market[town] = nil
	end
end

function MarketDepot.withdrawEcus(data: any, town: string): (boolean, string?, number)
	local held = data.market and data.market[town]
	if held == nil or held.ecus <= 0 then
		return false, "nothing_to_claim", 0
	end
	local amount = math.min(held.ecus, MarketDepot.ecuRoom(data))
	if amount <= 0 then
		return false, "wallet_full", 0
	end
	held.ecus -= amount
	data.ecus += amount
	prune(data, town)
	return true, nil, amount
end

-- Prend des marchandises au dépôt. `room` : exemplaires que le joueur peut encore porter (Transport.acceptable).
function MarketDepot.withdrawGoods(
	data: any,
	town: string,
	itemKey: string,
	quantity: number,
	room: number,
	maxBooks: number
): (boolean, string?)
	if not MarketDepot.isCount(quantity) then
		return false, "invalid_quantity"
	end
	local held = data.market and data.market[town]
	local stored = if held ~= nil then held.goods[itemKey] or 0 else 0
	if stored < quantity then
		return false, "nothing_to_claim"
	end
	if quantity > room then
		return false, "too_heavy"
	end
	local detail = held.details[itemKey]
	local refusal = MarketDepot.bagRefusal(data, itemKey, detail, maxBooks)
	if refusal ~= nil then
		return false, refusal
	end
	if not MarketDepot.stackFits(data, itemKey, quantity) then
		return false, "bag_full"
	end
	held.goods[itemKey] = if stored > quantity then stored - quantity else nil
	held.details[itemKey] = nil
	give(data, itemKey, quantity, detail)
	prune(data, town)
	return true, nil
end

return MarketDepot
