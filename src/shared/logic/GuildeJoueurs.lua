--!strict
-- Guildes de joueurs : forme écrite dans le magasin commun, journal d'intentions du profil et application d'une
-- opération de coffre. Logique pure ; les règles de rang et de coffre sont dans logic/Guild.
--
-- Coffre sans perte ni double, même si le serveur tombe n'importe où :
--   1. le bien quitte le sac et l'opération entre dans `data.guildOutbox`, d'un seul geste ;
--   2. le profil est sauvegardé ; 3. PUIS l'opération part dans le document de la guilde (UpdateAsync) ;
--   4. le résultat est rangé dans le profil et l'opération en sort, d'un seul geste.
-- Le document retient chaque numéro appliqué : renvoyer une opération redonne la même réponse sans rien bouger.

local Guild = require("./Guild")
local DataSchema = require("./DataSchema")
local MarketDepot = require("./MarketDepot")
local InventoryTransfer = require("./InventoryTransfer")

export type Op = {
	id: string, -- « joueur:numéro »
	seq: number,
	floor: number, -- plus petit numéro encore en attente dans le profil sauvegardé
	kind: string, -- "deposit" | "withdraw"
	guild: string,
	ecus: number?,
	itemKey: string?,
	quantity: number?,
	detail: any, -- fiche d'un équipement déposé
}
export type Outcome = { ok: boolean, reason: string?, detail: any }
export type Limits = { bankSlots: number, maxPending: number, maxQuantity: number, maxEcus: number }

local GuildeJoueurs = {}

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

----------------------------------------------------------------------------------------------- Forme écrite

-- Un DataStore n'accepte pas de clés numériques éparses : les identifiants de joueur deviennent du texte.
local function toText(map: any): any
	local result = {}
	for userId, value in map do
		result[tostring(userId)] = copy(value)
	end
	return result
end

local function toNumbers(map: any): any
	local result = {}
	for userId, value in map or {} do
		local id = tonumber(userId)
		if id ~= nil then
			result[id] = copy(value)
		end
	end
	return result
end

function GuildeJoueurs.decode(doc: any): Guild.Guild
	return {
		name = doc.name,
		createdAt = doc.createdAt,
		members = toNumbers(doc.members),
		invites = toNumbers(doc.invites),
		xp = doc.xp or 0,
		motd = doc.motd or "",
		bank = copy(doc.bank or {}),
		withdrawals = toNumbers(doc.withdrawals),
		journal = copy(doc.journal or {}),
	}
end

-- Nouveau document : la guilde écrite par-dessus ce que le document portait déjà (opérations, noms, fiches).
function GuildeJoueurs.encode(guild: Guild.Guild, previous: any): any
	local doc = copy(previous or {})
	doc.name = guild.name
	doc.createdAt = guild.createdAt
	doc.members = toText(guild.members)
	doc.invites = toText(guild.invites)
	doc.xp = guild.xp
	doc.motd = guild.motd
	doc.bank = {}
	for key, amount in guild.bank do
		if amount > 0 then
			doc.bank[key] = amount
		end
	end
	doc.withdrawals = toText(guild.withdrawals)
	doc.journal = copy(guild.journal)
	doc.ops = doc.ops or {}
	doc.floors = doc.floors or {}
	doc.details = doc.details or {}
	doc.names = doc.names or {}
	for userId in doc.names do
		if doc.members[userId] == nil then
			doc.names[userId] = nil
		end
	end
	for key in doc.details do
		if doc.bank["item:" .. key] == nil then
			doc.details[key] = nil
		end
	end
	doc.dead = next(doc.members) == nil or nil
	return doc
end

-- Rang inférieur d'un cran : logic/Guild ne sait que promouvoir. Mêmes règles que la promotion.
function GuildeJoueurs.demote(
	guild: Guild.Guild,
	actorId: number,
	targetId: number,
	now: number
): (boolean, any)
	if not Guild.can(guild, actorId, "canPromote") then
		return false, "permission de promouvoir refusée"
	end
	local target = Guild.rankOf(guild, targetId)
	if target == nil then
		return false, "n'est pas membre de la guilde"
	end
	local lower = ({ officier = "membre", membre = "recrue" } :: { [string]: string })[target]
	if lower == nil or actorId == targetId then
		return false, "rang déjà au plus bas"
	end
	local nextGuild = GuildeJoueurs.decode(GuildeJoueurs.encode(guild, nil))
	nextGuild.members[targetId].rank = lower
	table.insert(
		nextGuild.journal,
		{ at = now, actorId = actorId, kind = "retrogradation", detail = "devenu " .. lower }
	)
	return true, nextGuild
end

----------------------------------------------------------------------------------------- Côté profil

function GuildeJoueurs.outbox(data: any, now: number): any
	local state = data.guildOutbox
	if type(state) ~= "table" then
		-- Numéros partant de l'heure : un profil remis à zéro ne réutilise jamais un ancien numéro.
		state = { seq = math.floor(now), ops = {} }
		data.guildOutbox = state
	end
	return state
end

function GuildeJoueurs.pending(data: any): { Op }
	local list: { Op } = {}
	local state = data.guildOutbox
	if type(state) == "table" then
		for _, op in state.ops do
			table.insert(list, op)
		end
	end
	table.sort(list, function(a: Op, b: Op): boolean
		return a.seq < b.seq
	end)
	return list
end

local function isEquipment(itemKey: string): boolean
	return string.sub(itemKey, 1, 5) == "item:"
end

-- Inscrit une intention. Pour un dépôt, le bien quitte le sac dans le même geste. Un refus ne change rien.
function GuildeJoueurs.begin(
	data: any,
	userId: number,
	request: {
		kind: string,
		guild: string,
		ecus: number?,
		itemKey: string?,
		quantity: number?,
	},
	limits: Limits,
	now: number
): (Op?, string?)
	local pending = GuildeJoueurs.pending(data)
	if #pending >= limits.maxPending then
		return nil, "occupe"
	end
	local ecus, itemKey, quantity = request.ecus, request.itemKey, request.quantity
	if ecus ~= nil then
		if not MarketDepot.isCount(ecus) or ecus > limits.maxEcus or itemKey ~= nil then
			return nil, "quantite"
		end
	elseif
		itemKey == nil
		or quantity == nil
		or not MarketDepot.isCount(quantity)
		or quantity > limits.maxQuantity
	then
		return nil, "quantite"
	end
	local detail: any = nil
	if request.kind == "deposit" then
		if ecus ~= nil then
			if data.ecus < ecus then
				return nil, "ecus"
			end
			data.ecus -= ecus
		else
			local key = itemKey :: string
			local kind = string.match(key, "^(%a+):")
			if kind ~= "material" and kind ~= "consumable" and kind ~= "item" then
				return nil, "objet"
			end
			-- Lié, payé, porté ou d'histoire : ne sort pas du sac (mêmes règles que l'échange).
			local refusal = InventoryTransfer.refusal(data, key, quantity)
			if refusal ~= nil then
				return nil, refusal
			end
			local ok, taken = MarketDepot.take(data, key, quantity :: number)
			if not ok then
				return nil, taken
			end
			detail = taken
		end
	end
	local state = GuildeJoueurs.outbox(data, now)
	state.seq += 1
	local op: Op = {
		id = string.format("%d:%d", userId, state.seq),
		seq = state.seq,
		floor = if #pending > 0 then pending[1].seq else state.seq,
		kind = request.kind,
		guild = request.guild,
		ecus = ecus,
		itemKey = itemKey,
		quantity = quantity,
		detail = detail,
	}
	state.ops[op.id] = op
	return op, nil
end

-- Ce qui ne peut pas entrer dans le sac ou la bourse n'est pas confié à `data.market` : MarketService réécrit ce
-- dépôt avec ce qu'il a en mémoire. L'intention reste alors en attente et sera réglée quand il y aura de la place.
local function blocked(data: any, op: Op, detail: any, maxBooks: number): boolean
	if op.ecus ~= nil then
		return op.ecus > MarketDepot.ecuRoom(data)
	end
	local key = op.itemKey :: string
	return MarketDepot.bagRefusal(data, key, detail, maxBooks) ~= nil
		or not MarketDepot.stackFits(data, key, op.quantity or 1)
end

-- L'opération n'est jamais partie (ou a été refusée) : le dépôt revient au sac. Faux : elle reste en attente.
function GuildeJoueurs.undo(data: any, id: string, town: string, maxBooks: number): boolean
	local state = data.guildOutbox
	local op = state and state.ops[id]
	if op == nil then
		return false
	end
	if op.kind == "deposit" and blocked(data, op, op.detail, maxBooks) then
		return false
	end
	state.ops[id] = nil
	if op.kind == "deposit" then
		local bundle = { ecus = op.ecus or 0, goods = {}, details = {} }
		if op.itemKey ~= nil then
			bundle.goods[op.itemKey] = op.quantity
			bundle.details[op.itemKey] = op.detail
		end
		MarketDepot.giveBack(data, town, bundle, maxBooks)
	end
	return true
end

-- Range la réponse du document, une seule fois. Faux : rien n'est rangé, l'opération reste en attente.
function GuildeJoueurs.settle(
	data: any,
	id: string,
	outcome: Outcome,
	town: string,
	maxBooks: number
): boolean
	local state = data.guildOutbox
	local op = state and state.ops[id]
	if op == nil then
		return false
	end
	-- « périmé » : un numéro plus récent a déjà été sauvegardé, donc celui-ci était réglé.
	if outcome.reason ~= "perime" then
		if op.kind == "deposit" then
			if not outcome.ok then
				return GuildeJoueurs.undo(data, id, town, maxBooks)
			end
		elseif outcome.ok then
			if blocked(data, op, outcome.detail, maxBooks) then
				return false
			end
			local bundle = { ecus = op.ecus or 0, goods = {}, details = {} }
			if op.itemKey ~= nil then
				local key: string = op.itemKey
				if isEquipment(key) then
					-- Au coffre, la clé est « item:<jeton> » et l'objet reprend ce jeton comme identifiant.
					bundle.goods[key] = 1
				else
					bundle.goods[key] = op.quantity
				end
				bundle.details[key] = outcome.detail
			end
			MarketDepot.giveBack(data, town, bundle, maxBooks)
		end
	end
	state.ops[id] = nil
	return true
end

----------------------------------------------------------------------------------------- Côté document

local function goodsOf(op: Op, bankKey: string?): Guild.Goods
	if op.ecus ~= nil then
		return { ecus = op.ecus }
	end
	return { items = { [bankKey :: string] = op.quantity :: number } }
end

-- Clé d'une marchandise au coffre. Un équipement déposé reçoit un jeton tiré du numéro de l'opération.
local function bankKeyOf(op: Op): string?
	local key = op.itemKey
	if key == nil or op.kind ~= "deposit" or not isEquipment(key) then
		return key
	end
	return "item:g" .. string.gsub(op.id, ":", "-")
end

-- Fonction donnée à UpdateAsync : peut être rappelée. Renvoie (document à écrire ou nil, réponse).
function GuildeJoueurs.apply(
	raw: any,
	op: Op,
	userId: number,
	limits: Limits,
	now: number
): (any, Outcome)
	if type(raw) ~= "table" or raw.members == nil then
		return nil, { ok = false, reason = "dissoute" }
	end
	local owner = tostring(userId)
	local done = raw.ops and raw.ops[op.id]
	if done ~= nil then
		return nil, { ok = done.ok, reason = done.reason, detail = copy(done.detail) }
	end
	if raw.floors and raw.floors[owner] and op.seq < raw.floors[owner] then
		return nil, { ok = false, reason = "perime" }
	end
	if raw.dead then
		return nil, { ok = false, reason = "dissoute" }
	end
	local guild = GuildeJoueurs.decode(raw)
	local bankKey = bankKeyOf(op)
	local reason: string? = nil
	local detail: any = nil
	local ok, result
	if op.kind == "deposit" then
		ok, result = Guild.deposit(guild, userId, goodsOf(op, bankKey), now)
		if ok then
			local after: any = result
			local used = 0
			for _, amount in after.bank do
				if amount > 0 then
					used += 1
				end
			end
			local crowded = used > limits.bankSlots
			if crowded or (after.bank.ecus or 0) > DataSchema.LIMITS.counter then
				ok, result = false, "coffre plein"
			end
		end
	else
		detail = raw.details and copy(raw.details[bankKey or ""])
		if bankKey ~= nil and isEquipment(bankKey) and detail == nil then
			ok, result = false, "stock insuffisant"
		else
			ok, result = Guild.withdraw(guild, userId, goodsOf(op, bankKey), now)
		end
	end
	local doc: any
	if ok then
		doc = GuildeJoueurs.encode(result :: any, raw)
		if op.kind == "deposit" and bankKey ~= nil and isEquipment(bankKey) then
			doc.details[bankKey] = copy(op.detail)
		end
	else
		reason, detail = result :: any, nil
		doc = copy(raw)
		doc.ops = doc.ops or {}
		doc.floors = doc.floors or {}
	end
	-- Les réponses d'avant le plancher sont réglées dans le profil sauvegardé : on les oublie.
	for id, entry in doc.ops do
		if entry.by == owner and entry.seq < op.floor then
			doc.ops[id] = nil
		end
	end
	doc.floors[owner] = math.max(doc.floors[owner] or 0, op.floor)
	local kept = if op.kind == "withdraw" then detail else nil
	doc.ops[op.id] = { ok = ok, reason = reason, detail = kept, by = owner, seq = op.seq }
	return doc, { ok = ok, reason = reason, detail = copy(kept) }
end

return GuildeJoueurs
