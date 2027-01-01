--!strict
-- Échange de biens entre deux profils : tout ou rien. Logique pure, sans service Roblox et sans attente.
--
-- Tout est calculé sur des copies des sacs ; les profils ne sont écrits qu'à la toute fin, par de simples
-- affectations qui ne peuvent pas échouer. Un refus, à n'importe quelle étape, ne modifie donc rien. L'appelant
-- vérifie juste avant, sans rien attendre entre les deux, que les deux profils sont toujours chargés.
--
-- Ne sortent jamais d'un sac : objet porté, objet d'histoire, objet ou livre lié (`bound`) ou payé (`paid`),
-- livre équipé. Les objets rangés dans un coffre de ville ne sont pas dans le sac et ne s'échangent pas.
--
-- Clés des biens (celles du marché) : "material:<id>", "consumable:<id>", "item:<uid>", "book:<uid>".
-- Refus (codes) : invalid_offer, invalid_quantity, invalid_ecus, unknown_item, missing_goods, equipped,
-- story_item, bound, paid, missing_ecus, same_profile, bag_full, already_owned, book_limit, too_much,
-- nothing, invalid_ops.

local function sibling(name: string): any
	return (require :: any)(if game ~= nil then (script :: any).Parent[name] else "./" .. name)
end

local DataSchema = sibling("DataSchema")
local MarketLedger = sibling("MarketLedger")
local MarketDepot = sibling("MarketDepot")

export type Line = { key: string, quantity: number }
export type Offer = { items: { Line }, ecus: number }
export type Op = { kind: string, key: string, amount: number }

export type Options = {
	-- logic/Transport : sans lui, le poids n'est pas vérifié.
	transport: any?,
	capacityOf: ((data: any) -> number)?,
	maxLoadRatio: number?,
	maxBooks: number?,
}

local InventoryTransfer = {}

local MAX_ECUS = 9007199254740991
local MAX_LINES = 12
local MAX_QUANTITY = 9999
local DEFAULT_MAX_BOOKS = 100

local function isWhole(value: any, min: number, max: number): boolean
	return type(value) == "number"
		and value == value
		and value >= min
		and value <= max
		and math.floor(value) == value
end

local function deepCopy(value: any): any
	if type(value) ~= "table" then
		return value
	end
	local result: { [any]: any } = {}
	for key, child in value :: { [any]: any } do
		result[key] = deepCopy(child)
	end
	return result
end

local function marked(record: any): string?
	if record.bound then
		return "bound"
	end
	if record.paid then
		return "paid"
	end
	return nil
end

-- Raison qui interdit à ce joueur de céder `quantity` exemplaires de ce bien, ou nil.
function InventoryTransfer.refusal(data: any, key: any, quantity: any): string?
	if not isWhole(quantity, 1, MAX_QUANTITY) then
		return "invalid_quantity"
	end
	if type(key) ~= "string" then
		return "unknown_item"
	end
	local kind, id = MarketLedger.split(key)
	if kind ~= "material" and kind ~= "consumable" and kind ~= "item" and kind ~= "book" then
		return "unknown_item"
	end
	if (kind == "item" or kind == "book") and quantity ~= 1 then
		return "invalid_quantity"
	end
	if kind == "item" then
		local item = data.items[id]
		if item == nil then
			return "missing_goods"
		end
		local mark = marked(item)
		if mark ~= nil then
			return mark
		end
		if item.storyItem == true then
			return "story_item"
		end
		if MarketLedger.count(data, key) == 0 then
			return "equipped"
		end
		return nil
	end
	if kind == "book" then
		local book = data.books[id]
		if book == nil then
			return "missing_goods"
		end
		local mark = marked(book)
		if mark ~= nil then
			return mark
		end
		return if book.state == "free" then nil else "equipped"
	end
	local owned = MarketLedger.count(data, key)
	if not isWhole(owned, quantity, DataSchema.LIMITS.counter) then
		return "missing_goods"
	end
	return nil
end

-- Tout ce que le joueur peut proposer, au format { [clé] = quantité }.
function InventoryTransfer.tradableGoods(data: any): { [string]: number }
	local goods: { [string]: number } = {}
	for key, count in MarketLedger.goods(data, true) do
		if InventoryTransfer.refusal(data, key, 1) == nil then
			goods[key] = count
		end
	end
	return goods
end

-- Valeur unitaire d'un bien pour le plafond d'échange, nil si la clé n'est pas reconnue.
function InventoryTransfer.valueOf(key: string, unitValue: any, materials: any): number?
	local kind, id = MarketLedger.split(key)
	if kind == nil or unitValue[kind] == nil then
		return nil
	end
	if kind == "material" then
		local material = materials[string.match(id, "^[^@]+") or id]
		if material ~= nil and type(material.value) == "number" and material.value >= 0 then
			return material.value
		end
	end
	return unitValue[kind]
end

-- Empreinte de l'état des objets proposés. L'autre joueur dit oui à ce qu'il voit : si l'objet est fêlé, usé ou
-- renommé après le verrou, l'empreinte change et l'échange doit être annulé.
function InventoryTransfer.fingerprint(data: any, lines: { Line }): string
	local parts: { string } = {}
	for _, line in lines do
		local kind, id = MarketLedger.split(line.key)
		local record = if kind == "item"
			then data.items[id]
			elseif kind == "book" then data.books[id]
			else nil
		local fields: { string } = {}
		for field, value in record or {} do
			if type(value) ~= "table" then
				table.insert(fields, tostring(field) .. "=" .. tostring(value))
			end
		end
		table.sort(fields)
		table.insert(parts, line.key .. "{" .. table.concat(fields, ";") .. "}")
	end
	table.sort(parts)
	return table.concat(parts, "|")
end

-- Offre relue : lignes bornées, sans doublon, entièrement cessibles, écus possédés.
local function checkOffer(data: any, offer: any): string?
	if type(offer) ~= "table" or type(offer.items) ~= "table" then
		return "invalid_offer"
	end
	local lines = 0
	local seen: { [string]: boolean } = {}
	for index, line in offer.items do
		lines += 1
		if lines > MAX_LINES or type(index) ~= "number" or type(line) ~= "table" then
			return "invalid_offer"
		end
		local reason = InventoryTransfer.refusal(data, line.key, line.quantity)
		if reason ~= nil then
			return reason
		end
		if seen[line.key] then
			return "invalid_offer"
		end
		seen[line.key] = true
	end
	if not isWhole(offer.ecus, 0, MAX_ECUS) then
		return "invalid_ecus"
	end
	if not isWhole(data.ecus, 0, MAX_ECUS) or data.ecus < offer.ecus then
		return "missing_ecus"
	end
	return nil
end

-- Copie de travail d'un sac. Les tables d'objets sont partagées : elles ne sont jamais modifiées ici.
local function stageOf(data: any): any
	return {
		ecus = data.ecus,
		materials = table.clone(data.materials),
		consumables = table.clone(data.consumables),
		items = table.clone(data.items),
		books = table.clone(data.books),
		townStorage = data.townStorage,
		equippedWeaponId = data.equippedWeaponId,
		equipment = data.equipment,
		classId = data.classId,
	}
end

local BAGS = { material = "materials", consumable = "consumables", item = "items", book = "books" }

local function take(stage: any, line: Line)
	local kind, id = MarketLedger.split(line.key)
	local bag = stage[BAGS[kind :: string]]
	if kind == "material" or kind == "consumable" then
		local left = bag[id] - line.quantity
		bag[id] = if left > 0 then left else nil
	else
		bag[id] = nil
	end
end

local function give(stage: any, line: Line, record: any, maxBooks: number): string?
	local kind, id = MarketLedger.split(line.key)
	-- Un identifiant d'objet déjà connu du receveur (sac ou coffre) serait une copie : refus.
	if kind == "item" then
		for _, vault in stage.townStorage or {} do
			if vault.items[id] ~= nil then
				return "unknown_item"
			end
		end
	end
	local refusal = MarketDepot.bagRefusal(stage, line.key, record, maxBooks)
	if refusal ~= nil then
		return refusal
	end
	local bag = stage[BAGS[kind :: string]]
	if kind == "material" or kind == "consumable" then
		local total = (bag[id] or 0) + line.quantity
		if total > DataSchema.LIMITS.counter then
			return "too_much"
		end
		bag[id] = total
	else
		bag[id] = record
	end
	return nil
end

-- Le poids n'empêche que ce qui alourdit : un joueur déjà surchargé peut toujours échanger pour s'alléger.
local function tooHeavy(before: any, after: any, options: Options): boolean
	local transport = options.transport
	local capacityOf = options.capacityOf
	if transport == nil or capacityOf == nil then
		return false
	end
	local ok, refused = pcall(function(): boolean
		local loadBefore = transport.load(MarketLedger.goods(before))
		local loadAfter = transport.load(MarketLedger.goods(after))
		local limit = capacityOf(before) * (options.maxLoadRatio or 1)
		return loadAfter > loadBefore and loadAfter > limit
	end)
	return not ok or refused
end

-- Échange `offerA` (ce que A donne) contre `offerB` (ce que B donne). Renvoie (true) ou (false, code).
function InventoryTransfer.transfer(
	dataA: any,
	dataB: any,
	offerA: Offer,
	offerB: Offer,
	options: Options?
): (boolean, string?)
	if type(dataA) ~= "table" or type(dataB) ~= "table" or dataA == dataB then
		return false, "same_profile"
	end
	local opts: Options = options or {}
	local data = { dataA, dataB }
	local offers = { offerA, offerB }
	for index = 1, 2 do
		local reason = checkOffer(data[index], offers[index])
		if reason ~= nil then
			return false, reason
		end
	end
	if #offerA.items == 0 and #offerB.items == 0 and offerA.ecus == 0 and offerB.ecus == 0 then
		return false, "nothing"
	end

	-- Tous les retraits d'abord : la place libérée par un don compte pour ce qu'on reçoit.
	local stages = { stageOf(dataA), stageOf(dataB) }
	local records: { { [number]: any } } = { {}, {} }
	for index = 1, 2 do
		for position, line in offers[index].items do
			local kind, id = MarketLedger.split(line.key)
			if kind == "item" or kind == "book" then
				records[index][position] = deepCopy(data[index][BAGS[kind]][id])
			end
			take(stages[index], line)
		end
		stages[index].ecus -= offers[index].ecus
	end
	for index = 1, 2 do
		local other = 3 - index
		local stage = stages[index]
		for position, line in offers[other].items do
			local reason =
				give(stage, line, records[other][position], opts.maxBooks or DEFAULT_MAX_BOOKS)
			if reason ~= nil then
				return false, reason
			end
		end
		stage.ecus += offers[other].ecus
		-- La bourse a un plafond (l'excès serait rogné au chargement). Donner plus qu'on ne reçoit reste permis.
		if stage.ecus > DataSchema.LIMITS.counter and offers[other].ecus > offers[index].ecus then
			return false, "too_much"
		end
		if tooHeavy(data[index], stage, opts) then
			return false, "bag_full"
		end
	end

	-- Écriture : seulement les clés touchées, dans les tables d'origine du profil.
	for index = 1, 2 do
		local profile, stage = data[index], stages[index]
		for _, offer in offers do
			for _, line in offer.items do
				local kind, id = MarketLedger.split(line.key)
				local bag = BAGS[kind :: string]
				profile[bag][id] = stage[bag][id]
			end
		end
		profile.ecus = stage.ecus
	end
	return true, nil
end

-- Applique les opérations d'un échange conclu (TradeSession.ops) sur les profils { [joueur] = profil }.
-- Elles doivent décrire exactement deux joueurs, et chaque retrait doit avoir son ajout chez l'autre.
function InventoryTransfer.applyOps(
	profiles: { [string]: any },
	ops: { Op },
	options: Options?
): (boolean, string?)
	if type(profiles) ~= "table" or type(ops) ~= "table" then
		return false, "invalid_ops"
	end
	local ids: { string } = {}
	local removed: { [string]: { [string]: number } } = {}
	local added: { [string]: { [string]: number } } = {}
	for _, op in ops do
		if
			type(op) ~= "table"
			or type(op.key) ~= "string"
			or not isWhole(op.amount, 1, MAX_ECUS)
		then
			return false, "invalid_ops"
		end
		local side = if op.kind == "remove" then removed elseif op.kind == "add" then added else nil
		local playerId, good = string.match(op.key, "^goods:([^|]+)|(.+)$")
		if playerId == nil then
			playerId, good = string.match(op.key, "^ecus:([^|]+)$"), "ecus"
		end
		if side == nil or playerId == nil or good == nil then
			return false, "invalid_ops"
		end
		if not table.find(ids, playerId) then
			table.insert(ids, playerId)
		end
		side[playerId] = side[playerId] or {}
		if side[playerId][good] ~= nil then
			return false, "invalid_ops"
		end
		side[playerId][good] = op.amount
	end
	if #ops == 0 then
		return false, "nothing"
	end
	-- Même pour un don sans retour, le receveur apparaît par ses ajouts : toujours deux joueurs.
	if #ids ~= 2 then
		return false, "invalid_ops"
	end
	local offers: { Offer } = {}
	for index, playerId in ids do
		local given: { [string]: number } = removed[playerId] or {}
		local received: { [string]: number } = added[ids[3 - index]] or {}
		for good, amount in given do
			if received[good] ~= amount then
				return false, "invalid_ops"
			end
		end
		for good, amount in received do
			if given[good] ~= amount then
				return false, "invalid_ops"
			end
		end
		local offer: Offer = { items = {}, ecus = given.ecus or 0 }
		for good, amount in given do
			if good ~= "ecus" then
				table.insert(offer.items, { key = good, quantity = amount })
			end
		end
		table.sort(offer.items, function(a: Line, b: Line): boolean
			return a.key < b.key
		end)
		offers[index] = offer
	end
	return InventoryTransfer.transfer(
		profiles[ids[1]],
		profiles[ids[2]],
		offers[1],
		offers[2],
		options
	)
end

return InventoryTransfer
