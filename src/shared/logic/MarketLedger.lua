--!strict
-- Lien entre le marché (logic/Market) et le profil d'un joueur.
--   * portefeuille : vue d'une marchandise du profil, puis report du résultat sur le profil ;
--   * dépôt persistant : tout ce que le marché détient pour un joueur (dépôt + séquestre de ses
--     ordres), à écrire dans son profil après chaque opération pour que rien ne soit jamais perdu.
-- Logique pure. Aucune fonction ne suspend l'exécution : une opération complète est atomique.

local MarketLedger = {}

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

local function split(itemKey: string): (string?, string)
	local kind, id = string.match(itemKey, "^(%a+):([%w_%-@]+)$")
	return kind, id or ""
end

MarketLedger.split = split

-- Un objet porté (arme en main, armure) ou d'histoire ne se vend pas. Il pèse toujours dans le sac.
local function isLocked(data: any, id: string): boolean
	if data.items[id].storyItem == true or data.equippedWeaponId == id then
		return true
	end
	for _, uid in data.equipment or {} do
		if uid == id then
			return true
		end
	end
	return false
end

-- Quantité vendable possédée. Un livre équipé, un objet porté ou d'histoire ne comptent pas : ils ne sont ni
-- vendables ni transférables.
function MarketLedger.count(data: any, itemKey: string): number
	local kind, id = split(itemKey)
	if kind == "material" then
		return data.materials[id] or 0
	elseif kind == "consumable" then
		return data.consumables[id] or 0
	elseif kind == "item" then
		return if data.items[id] ~= nil and not isLocked(data, id) then 1 else 0
	elseif kind == "book" then
		local book = data.books[id]
		return if book ~= nil and book.state == "free" then 1 else 0
	end
	return 0
end

-- Propriétés d'un objet unique (nil pour une marchandise empilable ou absente).
function MarketLedger.detail(data: any, itemKey: string): any
	local kind, id = split(itemKey)
	-- Un objet porté garde sa fiche : l'écran du marché l'affiche, `count` refuse seulement sa vente.
	if kind ~= "item" and MarketLedger.count(data, itemKey) == 0 then
		return nil
	end
	if kind == "item" then
		return copy(data.items[id])
	elseif kind == "book" then
		return copy(data.books[id])
	end
	return nil
end

-- Tout ce que le joueur porte, au format des clés du marché (pour l'inventaire et le poids).
function MarketLedger.goods(data: any, sellableOnly: boolean?): { [string]: number }
	local goods: { [string]: number } = {}
	for id, count in data.materials do
		if count > 0 then
			goods["material:" .. id] = count
		end
	end
	for id, count in data.consumables do
		if count > 0 then
			goods["consumable:" .. id] = count
		end
	end
	for id in data.items do
		if not sellableOnly or not isLocked(data, id) then
			goods["item:" .. id] = 1
		end
	end
	for id, book in data.books do
		if book.state == "free" then
			goods["book:" .. id] = 1
		end
	end
	return goods
end

-- Portefeuille limité aux écus et à la marchandise concernée par l'opération.
function MarketLedger.wallet(data: any, itemKey: string?): any
	local wallet = { ecus = data.ecus, goods = {} :: { [string]: number }, details = {} :: any }
	if itemKey ~= nil then
		local count = MarketLedger.count(data, itemKey)
		if count > 0 then
			wallet.goods[itemKey] = count
			wallet.details[itemKey] = MarketLedger.detail(data, itemKey)
		end
	end
	return wallet
end

-- Met de côté des écus et des exemplaires (proposés dans un échange) : le marché ne les voit pas. Renvoie ce
-- qui a réellement été retiré, à rendre par `release` avant `apply`.
function MarketLedger.hold(
	wallet: any,
	itemKey: string,
	ecus: number,
	quantity: number
): (number, number)
	local heldEcus = math.clamp(ecus, 0, wallet.ecus)
	local owned = wallet.goods[itemKey] or 0
	local heldGoods = math.clamp(quantity, 0, owned)
	wallet.ecus -= heldEcus
	if heldGoods > 0 then
		wallet.goods[itemKey] = if owned > heldGoods then owned - heldGoods else nil
	end
	return heldEcus, heldGoods
end

function MarketLedger.release(wallet: any, itemKey: string, heldEcus: number, heldGoods: number)
	wallet.ecus += heldEcus
	if heldGoods > 0 then
		wallet.goods[itemKey] = (wallet.goods[itemKey] or 0) + heldGoods
	end
end

-- Reporte sur le profil le portefeuille modifié par le marché.
function MarketLedger.apply(data: any, wallet: any, itemKey: string?)
	data.ecus = wallet.ecus
	if itemKey == nil then
		return
	end
	local kind, id = split(itemKey)
	local after = wallet.goods[itemKey] or 0
	local before = MarketLedger.count(data, itemKey)
	-- Un objet verrouillé n'est jamais effacé ni remplacé par le marché.
	if kind == "item" and data.items[id] ~= nil and before == 0 then
		return
	end
	if after == before then
		return
	end
	if kind == "material" then
		data.materials[id] = if after > 0 then after else nil
	elseif kind == "consumable" then
		data.consumables[id] = if after > 0 then after else nil
	elseif kind == "item" then
		data.items[id] = if after > 0 then copy(wallet.details[itemKey]) else nil
	elseif kind == "book" then
		if after > 0 then
			local book = copy(wallet.details[itemKey])
			book.state = "free"
			data.books[id] = book
		else
			data.books[id] = nil
		end
	end
end

-- Ce que le marché détient pour ce joueur dans cette ville, comme si tous ses ordres étaient annulés.
-- Renvoie nil s'il ne détient rien.
function MarketLedger.holdings(book: any, playerId: string): any
	local held = { ecus = 0, goods = {} :: { [string]: number }, details = {} :: { [string]: any } }
	local claim = book.claims[playerId]
	if claim ~= nil then
		held = copy(claim)
	end
	for _, order in book.orders do
		if order.owner == playerId then
			if order.side == "sell" then
				held.goods[order.itemKey] = (held.goods[order.itemKey] or 0) + order.remaining
				if order.detail ~= nil then
					held.details[order.itemKey] = copy(order.detail)
				end
			else
				held.ecus += order.remaining * order.unitPrice
			end
		end
	end
	if held.ecus == 0 and next(held.goods) == nil then
		return nil
	end
	return held
end

-- Recharge dans le carnet le dépôt sauvegardé d'un joueur qui arrive sur le serveur.
function MarketLedger.restore(book: any, playerId: string, saved: any)
	book.claims[playerId] = copy(saved)
end

-- Retire toute trace du joueur du carnet (il part : son profil garde le résultat de `holdings`).
function MarketLedger.remove(book: any, playerId: string)
	local ids = {}
	for id, order in book.orders do
		if order.owner == playerId then
			table.insert(ids, id)
		end
	end
	for _, id in ids do
		book.orders[id] = nil
	end
	book.claims[playerId] = nil
end

return MarketLedger
