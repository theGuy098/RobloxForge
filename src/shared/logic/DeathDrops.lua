--!strict
-- Les objets tombés à la mort (PD §14.1), gardés dans le profil de la victime (`data.crime.fallen`) tant que personne
-- ne les a ramassés. Ainsi un serveur qui s'arrête ne fait rien perdre : au retour, la victime les retrouve.
-- Logique pure : aucune fonction ne suspend l'exécution, un transfert est donc entier ou nul.

local Crime = require("./Crime")
local DataSchema = require("./DataSchema")
local ClassData = if script ~= nil
	then require(script.Parent.Parent.data.ClassData)
	else (require :: any)("../data/ClassData")

local knownClasses: { [string]: boolean } = {}
for _, def in ClassData.classes do
	knownClasses[def.id] = true
end

export type Good = { kind: string, id: string, count: number, item: any?, book: any? }
export type Lot = {
	id: string,
	-- Le tueur : seul à pouvoir ramasser pendant `RESERVED_SECONDS`.
	killer: number,
	-- Horloge Unix.
	at: number,
	goods: { Good },
	-- Déjà revenu à la victime (ce qui reste n'a pas pu rentrer) : plus personne d'autre ne le prend.
	returned: boolean?,
}

local DeathDrops = {}

DeathDrops.RESERVED_SECONDS = 30
-- Passé ce délai, ce que personne n'a ramassé revient à la victime : rien n'est jamais détruit.
DeathDrops.LIFETIME_SECONDS = 180
-- Lots gardés en même temps ; au-delà, le plus ancien revient à la victime.
DeathDrops.MAX_LOTS = 5

local STACK_MAX = 1000000000

-- Les lots du profil. Un champ abîmé compte comme vide.
function DeathDrops.lots(data: any): { [string]: Lot }
	local fallen = Crime.read(data).fallen
	local lots: { [string]: Lot } = {}
	if type(fallen) == "table" then
		for id, lot in fallen :: any do
			if type(id) == "string" and type(lot) == "table" and type(lot.goods) == "table" then
				lots[id] = lot
			end
		end
	end
	return lots
end

local function write(data: any, lots: { [string]: Lot })
	local record = Crime.read(data)
	record.fallen = if next(lots) ~= nil then lots else nil
	Crime.write(data, record)
end

local function bagFull(data: any): boolean
	return DataSchema.bagCount(data) >= DataSchema.MAX_ITEMS
end

-- Une classe n'a qu'un livre par profil (DataSchema refuse le double).
local function hasClassBook(data: any, classId: any): boolean
	for _, book in data.books do
		if book.classId == classId then
			return true
		end
	end
	return false
end

-- Pose un bien dans le sac de `data`. Faux si la place est prise (même identifiant, sac plein, livre déjà eu) :
-- il reste où il était.
local function put(data: any, good: Good): boolean
	if good.kind == "item" or good.kind == "book" then
		local bag = if good.kind == "item" then data.items else data.books
		local thing = if good.kind == "item" then good.item else good.book
		if type(bag) ~= "table" or type(thing) ~= "table" or bag[good.id] ~= nil then
			return false
		end
		if good.kind == "item" and bagFull(data) then
			return false
		end
		-- Une classe disparue ferait refuser le profil : le livre reste où il est.
		if good.kind == "book" and not knownClasses[thing.classId] then
			return false
		end
		if good.kind == "book" and hasClassBook(data, thing.classId) then
			return false
		end
		if good.kind == "book" then
			thing.state = "free"
		end
		bag[good.id] = thing
		return true
	end
	local stacks = if good.kind == "material"
		then data.materials
		elseif good.kind == "consumable" then data.consumables
		else nil
	if type(stacks) ~= "table" or not Crime.finite(good.count) or good.count <= 0 then
		return false
	end
	local total = (stacks[good.id] or 0) + good.count
	if total > STACK_MAX then
		return false
	end
	stacks[good.id] = total
	return true
end

-- Verse le lot dans `target`. Renvoie (biens versés, biens restés).
local function pour(owner: any, lotId: string, target: any): (number, number)
	local lots = DeathDrops.lots(owner)
	local lot = lots[lotId]
	if lot == nil or type(target) ~= "table" then
		return 0, 0
	end
	if lot.returned and target ~= owner then
		return 0, #lot.goods
	end
	local moved = 0
	local left: { Good } = {}
	for _, good in lot.goods do
		if put(target, good) then
			moved += 1
		else
			table.insert(left, good)
		end
	end
	if #left > 0 then
		lot.goods = left
		if target == owner then
			lot.returned = true
		end
	else
		lots[lotId] = nil
	end
	write(owner, lots)
	return moved, #left
end

-- Range ce qui vient de tomber (DeathFlow l'a déjà retiré du sac). Renvoie le lot, ou nil s'il n'y a rien.
function DeathDrops.open(data: any, id: string, killer: number, goods: { Good }, now: number): Lot?
	if #goods == 0 then
		return nil
	end
	local lots = DeathDrops.lots(data)
	local count, oldest = 0, nil :: Lot?
	for _, lot in lots do
		count += 1
		if oldest == nil or lot.at < oldest.at then
			oldest = lot
		end
	end
	if count >= DeathDrops.MAX_LOTS and oldest ~= nil then
		pour(data, oldest.id, data)
		lots = DeathDrops.lots(data)
	end
	local lot: Lot = { id = id, killer = killer, at = now, goods = goods }
	lots[id] = lot
	write(data, lots)
	return lot
end

-- Raisons de refus : gone, reserved, self.
function DeathDrops.canTake(
	lot: Lot?,
	ownerId: number,
	takerId: number,
	now: number
): (boolean, string?)
	if lot == nil or lot.returned or now - lot.at >= DeathDrops.LIFETIME_SECONDS then
		return false, "gone"
	end
	-- Une horloge qui recule ne libère pas le lot plus tôt.
	if takerId ~= lot.killer and now - lot.at < DeathDrops.RESERVED_SECONDS then
		return false, if takerId == ownerId then "self" else "reserved"
	end
	return true, nil
end

-- Donne le lot à un autre profil. Renvoie (biens pris, biens restés).
function DeathDrops.take(ownerData: any, lotId: string, takerData: any): (number, number)
	return pour(ownerData, lotId, takerData)
end

-- Rend un lot (ou tous) à la victime. Renvoie le nombre de biens rendus.
function DeathDrops.giveBack(data: any, lotId: string?): number
	local total = 0
	for id in DeathDrops.lots(data) do
		if lotId == nil or id == lotId then
			total += (pour(data, id, data))
		end
	end
	return total
end

-- Butin gagné sac plein : gardé de côté (`data.attente`). Faux si l'attente est pleine ou l'identifiant pris :
-- l'appelant le traite alors comme avant. L'objet n'est jamais à deux endroits.
function DeathDrops.hold(data: any, uid: string, item: any): boolean
	local waiting = data.attente or { items = {}, books = {} }
	local count = 0
	for _ in waiting.items do
		count += 1
	end
	if count >= DataSchema.LIMITS.waiting or waiting.items[uid] or data.items[uid] then
		return false
	end
	waiting.items[uid] = item
	data.attente = waiting
	return true
end

-- Rend ce qui attend, tant qu'il y a de la place. Renvoie le nombre de biens rendus.
function DeathDrops.release(data: any): number
	local waiting = data.attente
	if type(waiting) ~= "table" then
		return 0
	end
	local moved = 0
	for _, kind in { "item", "book" } do
		local held = waiting[kind .. "s"]
		local ids = {}
		for id in held do
			table.insert(ids, id)
		end
		table.sort(ids)
		for _, id in ids do
			local thing = held[id]
			if put(data, { kind = kind, id = id, count = 1, item = thing, book = thing }) then
				held[id] = nil
				moved += 1
			end
		end
	end
	if next(waiting.items) == nil and next(waiting.books) == nil then
		data.attente = nil
	end
	return moved
end

return DeathDrops
