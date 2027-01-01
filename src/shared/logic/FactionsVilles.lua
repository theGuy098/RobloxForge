--!strict
-- Factions des villes (« bannières ») : logique pure. Trois sortes de documents :
--   « f/<ville> » : { ecus, materials = { [id] = n }, power, done = { [joueur] = n° du dernier don } } ;
--   « m/<joueur> » : { city?, leftAt?, day, power, gift, claimed?, merit = { [ville] = n } } ;
--   le classement : un OrderedDataStore par ville (mérite). Aucune liste de membres : des milliers sont possibles.
-- Les guerres entre bannières (plus tard) pourront ajouter leur champ à « f/<ville> ».
--
-- Un don passe d'abord par `data.factionOutbox = { seq, op? }` (un seul en attente), sauvegardé avant l'envoi :
-- le document de la ville retient le numéro appliqué, donc un renvoi ne compte jamais deux fois.

local function sibling(folder: string, name: string): any
	return (require :: any)(
		if game ~= nil
			then game:GetService("ReplicatedStorage")
				:WaitForChild("Shared")
				:WaitForChild(folder)
				:WaitForChild(name)
			else `../{folder}/{name}`
	)
end
local Data = sibling("data", "FactionsVillesData")
local DataSchema = sibling("logic", "DataSchema")
local InventoryTransfer = sibling("logic", "InventoryTransfer")
local MarketDepot = sibling("logic", "MarketDepot")

export type Op = {
	id: string,
	seq: number,
	city: string,
	ecus: number?,
	itemKey: string?,
	quantity: number?,
}
export type Outcome = { ok: boolean, reason: string? }

local FactionsVilles = {}

function FactionsVilles.day(now: number): number
	return math.floor(now / 86400)
end

------------------------------------------------------------------------------------------ Membre

local function member(raw: any, now: number): any
	local old: any = if type(raw) == "table" then raw else {}
	local today = FactionsVilles.day(now)
	local same = old.day == today
	return {
		city = old.city,
		leftAt = old.leftAt,
		claimed = old.claimed,
		merit = table.clone(old.merit or {}),
		day = today,
		power = if same then old.power or 0 else 0,
		gift = if same then old.gift or 0 else 0,
	}
end
FactionsVilles.member = member

-- Secondes avant de pouvoir rejoindre une bannière (0 : tout de suite).
function FactionsVilles.wait(raw: any, now: number): number
	local left = type(raw) == "table" and raw.leftAt
	return if left then math.max(0, left + Data.leaveDays * 86400 - now) else 0
end

-- Renvoie (document à écrire ou nil, raison du refus).
function FactionsVilles.join(raw: any, city: string, now: number): (any, string?)
	if Data.byId[city] == nil then
		return nil, "inconnue"
	end
	local doc = member(raw, now)
	if doc.city == city then
		return nil, "deja_membre"
	elseif doc.city ~= nil then
		return nil, "quitte_dabord"
	elseif FactionsVilles.wait(raw, now) > 0 then
		return nil, "attente"
	end
	doc.city = city
	return doc, nil
end

function FactionsVilles.leave(raw: any, now: number): (any, string?)
	local doc = member(raw, now)
	if doc.city == nil then
		return nil, "pas_membre"
	end
	doc.merit[doc.city] = nil
	doc.city, doc.leftAt = nil, now
	return doc, nil
end

-- Points d'un fait de jeu (0 : ne compte pas).
function FactionsVilles.points(eventName: string, payload: any): number
	local value = Data.acts[eventName]
	if value == nil then
		return 0
	end
	if eventName == "resourceGathered" then
		local amount = type(payload) == "table" and payload.amount
		return value * (if type(amount) == "number" and amount > 0 then math.floor(amount) else 1)
	end
	return value
end

-- Ajoute actes et dons au membre, sous les deux plafonds du jour.
-- Renvoie (document à écrire ou nil, puissance accordée, mérite total dans la ville).
function FactionsVilles.credit(
	raw: any,
	city: string,
	acts: number,
	gifts: number,
	now: number
): (any, number, number)
	local doc = member(raw, now)
	if doc.city ~= city then
		return nil, 0, 0
	end
	local power = math.clamp(acts, 0, math.max(0, Data.powerPerDay - doc.power))
	local gift = math.clamp(gifts, 0, math.max(0, Data.donationMeritPerDay - doc.gift))
	local merit = doc.merit[city] or 0
	if power + gift == 0 then
		return nil, 0, merit
	end
	doc.power += power
	doc.gift += gift
	doc.merit[city] = merit + power + gift
	return doc, power, doc.merit[city]
end

function FactionsVilles.giftMerit(op: Op): number
	return if op.ecus ~= nil then op.ecus // Data.ecusPerMerit else op.quantity or 0
end

-- Solde du jour : une fois par jour, quelle que soit la bannière. Renvoie (document ou nil, écus, raison).
function FactionsVilles.claim(
	raw: any,
	city: string,
	level: number,
	now: number
): (any, number, string?)
	local doc = member(raw, now)
	if doc.city ~= city then
		return nil, 0, "pas_membre"
	end
	if doc.claimed == doc.day then
		return nil, 0, "deja_pris"
	end
	doc.claimed = doc.day
	return doc, Data.levels[level].stipend, nil
end

------------------------------------------------------------------------------------------ Ville

local function city(raw: any): any
	local old: any = if type(raw) == "table" then raw else {}
	local doc = table.clone(old)
	doc.ecus = old.ecus or 0
	doc.materials = table.clone(old.materials or {})
	doc.power = old.power or 0
	doc.done = table.clone(old.done or {})
	return doc
end

function FactionsVilles.wealth(doc: any): number
	if type(doc) ~= "table" then
		return 0
	end
	local total = doc.ecus or 0
	for _, count in doc.materials or {} do
		total += count * Data.materialValue
	end
	return total
end

function FactionsVilles.level(doc: any): number
	local wealth = FactionsVilles.wealth(doc)
	local power = type(doc) == "table" and doc.power or 0
	local level = 1
	for index, need in Data.levels do
		if wealth >= need.wealth and power >= need.power then
			level = index
		end
	end
	return level
end

function FactionsVilles.addPower(raw: any, amount: number): any
	local doc = city(raw)
	doc.power = math.min(DataSchema.LIMITS.counter, doc.power + amount)
	return doc
end

-- Transformation d'UpdateAsync pour un don. Renvoie (document à écrire ou nil, réponse).
function FactionsVilles.applyGift(raw: any, op: Op, userId: number): (any, Outcome)
	local doc = city(raw)
	local owner = tostring(userId)
	if (doc.done[owner] or 0) >= op.seq then
		return nil, { ok = true }
	end
	if op.ecus ~= nil then
		if doc.ecus + op.ecus > DataSchema.LIMITS.counter then
			return nil, { ok = false, reason = "tresor_plein" }
		end
		doc.ecus += op.ecus
	else
		local _, id = string.match(op.itemKey or "", "^(material):(.+)$")
		if id == nil then
			return nil, { ok = false, reason = "objet" }
		end
		doc.materials[id] = (doc.materials[id] or 0) + (op.quantity or 0)
	end
	doc.done[owner] = op.seq
	return doc, { ok = true }
end

------------------------------------------------------------------------------------------ Rangs

-- Rang (indice dans Data.ranks) selon le mérite et la place au classement (nil : hors des premiers).
function FactionsVilles.rank(merit: number, place: number?): number
	local rank = 1
	for index, entry in Data.ranks do
		local seats: number? = (entry :: any).seats
		if merit >= entry.merit and (seats == nil or (place ~= nil and place <= seats)) then
			rank = index
		end
	end
	return rank
end

------------------------------------------------------------------------------------------ Côté profil

function FactionsVilles.pending(data: any): Op?
	local state = data.factionOutbox
	return type(state) == "table" and state.op or nil
end

-- Inscrit un don : le bien quitte le sac dans le même geste. Un refus ne change rien.
function FactionsVilles.begin(
	data: any,
	userId: number,
	cityId: string,
	key: string,
	quantity: number,
	now: number
): (Op?, string?)
	if FactionsVilles.pending(data) ~= nil then
		return nil, "en_attente"
	end
	if not MarketDepot.isCount(quantity) then
		return nil, "quantite"
	end
	if key == "ecus" then
		if quantity > Data.maxGiftEcus then
			return nil, "quantite"
		elseif data.ecus < quantity then
			return nil, "ecus"
		end
		data.ecus -= quantity
	else
		if string.match(key, "^material:") == nil then
			return nil, "objet"
		elseif quantity > Data.maxGiftQuantity then
			return nil, "quantite"
		end
		local refusal = InventoryTransfer.refusal(data, key, quantity)
		if refusal ~= nil then
			return nil, "objet"
		end
		local ok = MarketDepot.take(data, key, quantity)
		if not ok then
			return nil, "objet"
		end
	end
	local state = data.factionOutbox
	if type(state) ~= "table" then
		-- Numéros partant de l'heure : un profil remis à zéro ne réutilise jamais un ancien numéro.
		state = { seq = math.floor(now) }
		data.factionOutbox = state
	end
	state.seq += 1
	local op: Op = {
		id = string.format("%d:%d", userId, state.seq),
		seq = state.seq,
		city = cityId,
		ecus = if key == "ecus" then quantity else nil,
		itemKey = if key == "ecus" then nil else key,
		quantity = if key == "ecus" then nil else quantity,
	}
	state.op = op
	return op, nil
end

-- Rend le don au sac (jamais parti, ou refusé). Faux : pas de place, il reste en attente.
function FactionsVilles.undo(data: any, town: string, maxBooks: number): boolean
	local op = FactionsVilles.pending(data)
	if op == nil then
		return false
	end
	local bundle = { ecus = op.ecus or 0, goods = {}, details = {} }
	if op.ecus ~= nil then
		if op.ecus > MarketDepot.ecuRoom(data) then
			return false
		end
	else
		local key = op.itemKey :: string
		if
			MarketDepot.bagRefusal(data, key, nil, maxBooks) ~= nil
			or not MarketDepot.stackFits(data, key, op.quantity or 1)
		then
			return false
		end
		bundle.goods[key] = op.quantity
	end
	data.factionOutbox.op = nil
	MarketDepot.giveBack(data, town, bundle, maxBooks)
	return true
end

-- Range la réponse du document de la ville. Vrai : le don en attente est réglé.
function FactionsVilles.settle(data: any, outcome: Outcome, town: string, maxBooks: number): boolean
	if FactionsVilles.pending(data) == nil then
		return false
	end
	if not outcome.ok then
		return FactionsVilles.undo(data, town, maxBooks)
	end
	data.factionOutbox.op = nil
	return true
end

return FactionsVilles
