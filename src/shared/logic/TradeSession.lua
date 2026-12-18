--!strict
-- Échange direct entre deux joueurs : offres, verrouillage, double confirmation, expiration, audit.
-- Logique pure : l'inventaire de chaque joueur et l'horloge (`now`, en secondes) sont injectés.
--
-- Cycle de vie :
--   open --(les deux verrouillent)--> locked --(les deux confirment)--> confirmed --> done
--   open / locked / confirmed --(annulation, ou inactivité d'au moins 60 s)--> cancelled
--
-- Règles qui protègent l'échange :
--   * toute modification réelle d'une offre rouvre les deux verrous et annule les confirmations : on
--     ne change jamais le contenu sous le nez de l'autre ; une simple répétition n'a aucun effet ;
--   * chaque offre est vérifiée contre l'inventaire réel, à chaque modification, verrouillage et
--     confirmation ; `settle` vérifie aussi l'expiration ;
--   * les sessions ne sont jamais modifiées en place : chaque fonction renvoie une nouvelle session.
--
-- Clés de comptes (même format que Auction) : "ecus:<joueur>", "goods:<joueur>|<itemKey>".

export type Op = { kind: string, key: string, amount: number }

export type Item = { key: string, quantity: number }

export type Offer = { items: { Item }, ecus: number }

export type Side = {
	playerId: string,
	offer: Offer,
	locked: boolean,
	confirmed: boolean,
}

export type Entry = { t: number, actor: string, action: string }

export type Config = {
	timeoutSeconds: number,
	maxItemsPerSide: number, -- nombre de lignes d'objets distinctes par côté
	maxQuantity: number, -- quantité maximale d'un même objet
}

export type Session = {
	id: string,
	state: string,
	a: Side,
	b: Side,
	createdAt: number,
	lastActivity: number,
	log: { Entry },
	config: Config,
}

export type Inventory = { ecus: number, goods: { [string]: number } }

export type Inventories = { [string]: Inventory }

export type Result = {
	ok: boolean,
	reason: string?,
	session: Session,
	ops: { Op },
}

local TradeSession = {}

local MAX_SAFE = 9007199254740991

TradeSession.DEFAULT_CONFIG = {
	timeoutSeconds = 60,
	maxItemsPerSide = 12,
	maxQuantity = 9999,
} :: Config

local TERMINAL = { done = true, cancelled = true }

local function isWhole(value: any, min: number, max: number): boolean
	return type(value) == "number"
		and value == value
		and value >= min
		and value <= max
		and math.floor(value) == value
end

local function validNow(now: any): boolean
	return type(now) == "number" and now == now and now >= 0 and now < math.huge
end

local function validId(value: any): boolean
	return type(value) == "string" and value ~= ""
end

local function resolveConfig(overrides: any): (Config?, string?)
	local merged: any = table.clone(TradeSession.DEFAULT_CONFIG)
	if overrides ~= nil then
		if type(overrides) ~= "table" then
			return nil, "configuration invalide"
		end
		for key in TradeSession.DEFAULT_CONFIG do
			if overrides[key] ~= nil then
				merged[key] = overrides[key]
			end
		end
	end
	local cfg = merged :: Config
	if not isWhole(cfg.timeoutSeconds, 1, MAX_SAFE) then
		return nil, "délai d'expiration invalide"
	end
	if
		not isWhole(cfg.maxItemsPerSide, 1, MAX_SAFE) or not isWhole(cfg.maxQuantity, 1, MAX_SAFE)
	then
		return nil, "plafond d'échange invalide"
	end
	return cfg, nil
end

-- Copie d'un côté d'échange, offre comprise.
local function cloneSide(side: Side): Side
	local items = {}
	for index, item in side.offer.items do
		items[index] = { key = item.key, quantity = item.quantity }
	end
	return {
		playerId = side.playerId,
		offer = { items = items, ecus = side.offer.ecus },
		locked = side.locked,
		confirmed = side.confirmed,
	}
end

-- Copie complète de la session : aucune table n'est partagée avec l'original.
local function clone(session: Session): Session
	local log = {}
	for index, entry in session.log do
		log[index] = { t = entry.t, actor = entry.actor, action = entry.action }
	end
	return {
		id = session.id,
		state = session.state,
		a = cloneSide(session.a),
		b = cloneSide(session.b),
		createdAt = session.createdAt,
		lastActivity = session.lastActivity,
		log = log,
		config = session.config,
	}
end

-- Côté d'une session pour un joueur. Renvoie la référence interne : à n'utiliser que sur une copie.
local function findSide(session: Session, playerId: string): Side?
	if session.a.playerId == playerId then
		return session.a
	end
	if session.b.playerId == playerId then
		return session.b
	end
	return nil
end

-- Ajoute une entrée en fin de journal. N'est appelée que sur une copie de la session.
local function appendLog(session: Session, t: number, actor: string, action: string)
	table.insert(session.log, { t = t, actor = actor, action = action })
end

local function fail(session: Session, reason: string): Result
	return { ok = false, reason = reason, session = session, ops = {} }
end

local function pass(session: Session): Result
	return { ok = true, session = session, ops = {} }
end

-- Une session inactive depuis au moins `timeoutSeconds` est annulée. Renvoie la session à jour.
local function expireIfIdle(session: Session, now: number): Session
	if TERMINAL[session.state] or now - session.lastActivity < session.config.timeoutSeconds then
		return session
	end
	local expired = clone(session)
	expired.state = "cancelled"
	appendLog(expired, now, "système", "expiration")
	return expired
end

-- Une session expirée ne doit plus rien accepter : le résultat signale l'expiration.
local function expiredFailure(before: Session, current: Session): Result?
	if current.state == "cancelled" and before.state ~= "cancelled" then
		return fail(current, "session expirée")
	end
	return nil
end

-- Trie les objets par clé : deux offres de même contenu deviennent comparables élément par élément.
local function normalizeOffer(offer: any): Offer
	local items: { Item } = {}
	for _, item in offer.items do
		table.insert(items, { key = item.key, quantity = item.quantity })
	end
	table.sort(items, function(a: Item, b: Item): boolean
		return a.key < b.key
	end)
	return { items = items, ecus = offer.ecus }
end

local function sameOffer(a: Offer, b: Offer): boolean
	if a.ecus ~= b.ecus or #a.items ~= #b.items then
		return false
	end
	for index, item in a.items do
		if item.key ~= b.items[index].key or item.quantity ~= b.items[index].quantity then
			return false
		end
	end
	return true
end

-- Vérifie qu'une offre brute est valide et entièrement possédée par le joueur.
local function checkOffer(offer: any, playerId: string, inventories: any, cfg: Config): string?
	if type(offer) ~= "table" or type(offer.items) ~= "table" then
		return "offre invalide"
	end
	if #offer.items > cfg.maxItemsPerSide then
		return "trop d'objets différents dans l'offre"
	end
	local inventory = if type(inventories) == "table" then inventories[playerId] else nil
	if type(inventory) ~= "table" then
		return "inventaire inconnu"
	end
	local seen: { [string]: boolean } = {}
	for _, item in offer.items do
		if type(item) ~= "table" or not validId(item.key) then
			return "objet invalide dans l'offre"
		end
		if not isWhole(item.quantity, 1, cfg.maxQuantity) then
			return "quantité invalide pour " .. item.key
		end
		if seen[item.key] then
			return "objet en double dans l'offre : " .. item.key
		end
		seen[item.key] = true
		if (inventory.goods[item.key] or 0) < item.quantity then
			return "objet non possédé : " .. item.key
		end
	end
	if not isWhole(offer.ecus, 0, MAX_SAFE) then
		return "écus invalides"
	end
	if offer.ecus > inventory.ecus then
		return "écus non possédés"
	end
	return nil
end

-- Revalide les deux offres : utilisé au verrouillage et à la confirmation, car l'inventaire a pu
-- changer depuis la dernière modification.
local function checkBoth(session: Session, inventories: any): string?
	for _, side in { session.a, session.b } do
		local err = checkOffer(side.offer, side.playerId, inventories, session.config)
		if err ~= nil then
			return err
		end
	end
	return nil
end

-- Crée une session entre deux joueurs distincts, avec des offres vides.
function TradeSession.create(
	sessionId: string,
	playerA: string,
	playerB: string,
	now: number,
	config: any?
): Result
	local emptySession: Session = {
		id = sessionId,
		state = "open",
		a = {
			playerId = playerA,
			offer = { items = {}, ecus = 0 },
			locked = false,
			confirmed = false,
		},
		b = {
			playerId = playerB,
			offer = { items = {}, ecus = 0 },
			locked = false,
			confirmed = false,
		},
		createdAt = if validNow(now) then now else 0,
		lastActivity = if validNow(now) then now else 0,
		log = {},
		config = TradeSession.DEFAULT_CONFIG,
	}
	if not validId(sessionId) or not validId(playerA) or not validId(playerB) then
		return fail(emptySession, "identifiant invalide")
	end
	if playerA == playerB then
		return fail(emptySession, "impossible d'échanger avec soi-même")
	end
	if not validNow(now) then
		return fail(emptySession, "horloge invalide")
	end
	local cfg, configError = resolveConfig(config)
	if cfg == nil then
		return fail(emptySession, configError or "configuration invalide")
	end
	emptySession.config = cfg
	appendLog(emptySession, now, playerA, "ouverture")
	return pass(emptySession)
end

-- Modifie l'offre d'un joueur. Une vraie modification rouvre les deux verrous ; une répétition
-- à l'identique ne change rien.
function TradeSession.setOffer(
	session: Session,
	playerId: string,
	offer: any,
	now: number,
	inventories: Inventories
): Result
	if not validNow(now) then
		return fail(session, "horloge invalide")
	end
	local current = expireIfIdle(session, now)
	local expired = expiredFailure(session, current)
	if expired then
		return expired
	end
	if current.state ~= "open" and current.state ~= "locked" then
		return fail(current, "offre non modifiable à l'état " .. current.state)
	end
	if findSide(current, playerId) == nil then
		return fail(current, "joueur absent de l'échange")
	end
	local err = checkOffer(offer, playerId, inventories, current.config)
	if err ~= nil then
		return fail(current, err)
	end

	local normalized = normalizeOffer(offer)
	local existing = findSide(current, playerId) :: Side
	if sameOffer(existing.offer, normalized) then
		local touched = clone(current)
		touched.lastActivity = now
		return pass(touched)
	end

	local nextSession = clone(current)
	local target = findSide(nextSession, playerId) :: Side
	target.offer = normalized
	local wasLocked = nextSession.state == "locked" or target.locked
	nextSession.a.locked = false
	nextSession.a.confirmed = false
	nextSession.b.locked = false
	nextSession.b.confirmed = false
	nextSession.state = "open"
	nextSession.lastActivity = now
	appendLog(nextSession, now, playerId, "offre")
	if wasLocked then
		appendLog(nextSession, now, "système", "réouverture des verrous")
	end
	return pass(nextSession)
end

-- Verrouille l'offre d'un joueur. Quand les deux côtés sont verrouillés, la session passe à "locked".
function TradeSession.lock(
	session: Session,
	playerId: string,
	now: number,
	inventories: Inventories
): Result
	if not validNow(now) then
		return fail(session, "horloge invalide")
	end
	local current = expireIfIdle(session, now)
	local expired = expiredFailure(session, current)
	if expired then
		return expired
	end
	if current.state ~= "open" and current.state ~= "locked" then
		return fail(current, "verrouillage impossible à l'état " .. current.state)
	end
	local side = findSide(current, playerId)
	if side == nil then
		return fail(current, "joueur absent de l'échange")
	end
	if side.locked then
		return fail(current, "déjà verrouillé")
	end
	local err = checkBoth(current, inventories)
	if err ~= nil then
		return fail(current, err)
	end

	local nextSession = clone(current)
	local target = findSide(nextSession, playerId) :: Side
	target.locked = true
	nextSession.lastActivity = now
	if nextSession.a.locked and nextSession.b.locked then
		nextSession.state = "locked"
	end
	appendLog(nextSession, now, playerId, "verrouillage")
	return pass(nextSession)
end

-- Retire son propre verrou. Les deux côtés perdent alors leurs verrous et confirmations.
function TradeSession.unlock(session: Session, playerId: string, now: number): Result
	if not validNow(now) then
		return fail(session, "horloge invalide")
	end
	local current = expireIfIdle(session, now)
	local expired = expiredFailure(session, current)
	if expired then
		return expired
	end
	if current.state ~= "open" and current.state ~= "locked" then
		return fail(current, "déverrouillage impossible à l'état " .. current.state)
	end
	local side = findSide(current, playerId)
	if side == nil then
		return fail(current, "joueur absent de l'échange")
	end
	if not side.locked then
		return fail(current, "offre non verrouillée")
	end

	local nextSession = clone(current)
	nextSession.a.locked = false
	nextSession.a.confirmed = false
	nextSession.b.locked = false
	nextSession.b.confirmed = false
	nextSession.state = "open"
	nextSession.lastActivity = now
	appendLog(nextSession, now, playerId, "déverrouillage")
	return pass(nextSession)
end

-- Confirme l'échange. Il faut que les deux côtés soient verrouillés ; quand les deux ont confirmé,
-- la session passe à "confirmed".
function TradeSession.confirm(
	session: Session,
	playerId: string,
	now: number,
	inventories: Inventories
): Result
	if not validNow(now) then
		return fail(session, "horloge invalide")
	end
	local current = expireIfIdle(session, now)
	local expired = expiredFailure(session, current)
	if expired then
		return expired
	end
	if current.state ~= "locked" then
		return fail(current, "confirmation impossible à l'état " .. current.state)
	end
	local side = findSide(current, playerId)
	if side == nil then
		return fail(current, "joueur absent de l'échange")
	end
	if side.confirmed then
		return fail(current, "déjà confirmé")
	end
	local err = checkBoth(current, inventories)
	if err ~= nil then
		return fail(current, err)
	end

	local nextSession = clone(current)
	local target = findSide(nextSession, playerId) :: Side
	target.confirmed = true
	nextSession.lastActivity = now
	if nextSession.a.confirmed and nextSession.b.confirmed then
		nextSession.state = "confirmed"
	end
	appendLog(nextSession, now, playerId, "confirmation")
	return pass(nextSession)
end

-- Annule la session à tout moment avant son terme.
function TradeSession.cancel(session: Session, playerId: string, now: number): Result
	if not validNow(now) then
		return fail(session, "horloge invalide")
	end
	local current = expireIfIdle(session, now)
	local expired = expiredFailure(session, current)
	if expired then
		return expired
	end
	if TERMINAL[current.state] then
		return fail(current, "session déjà terminée")
	end
	if findSide(current, playerId) == nil then
		return fail(current, "joueur absent de l'échange")
	end

	local nextSession = clone(current)
	nextSession.state = "cancelled"
	nextSession.lastActivity = now
	appendLog(nextSession, now, playerId, "annulation")
	return pass(nextSession)
end

-- Opérations atomiques de l'échange confirmé : chaque objet et chaque somme d'écus passe de son
-- donneur à son receveur. Les deux sens sont traités de la même façon. Renvoie une erreur si la
-- session n'est pas confirmée ou si elle n'échange rien.
function TradeSession.ops(session: Session): Result
	if session.state ~= "confirmed" then
		return fail(session, "échange non confirmé")
	end
	-- Tous les retraits viennent d'abord, puis tous les ajouts : chaque donneur doit posséder son
	-- offre AVANT l'échange. Sans cet ordre, un joueur pourrait rendre un objet qu'il vient de
	-- recevoir alors qu'il ne le possédait pas.
	local removals: { Op } = {}
	local additions: { Op } = {}
	local directions = {
		{ giver = session.a, receiver = session.b },
		{ giver = session.b, receiver = session.a },
	}
	for _, pair in directions do
		for _, item in pair.giver.offer.items do
			table.insert(removals, {
				kind = "remove",
				key = "goods:" .. pair.giver.playerId .. "|" .. item.key,
				amount = item.quantity,
			})
			table.insert(additions, {
				kind = "add",
				key = "goods:" .. pair.receiver.playerId .. "|" .. item.key,
				amount = item.quantity,
			})
		end
		if pair.giver.offer.ecus > 0 then
			table.insert(removals, {
				kind = "remove",
				key = "ecus:" .. pair.giver.playerId,
				amount = pair.giver.offer.ecus,
			})
			table.insert(additions, {
				kind = "add",
				key = "ecus:" .. pair.receiver.playerId,
				amount = pair.giver.offer.ecus,
			})
		end
	end
	local ops: { Op } = table.clone(removals)
	for _, op in additions do
		table.insert(ops, op)
	end
	if #ops == 0 then
		return fail(session, "rien à échanger")
	end
	return { ok = true, session = session, ops = ops }
end

-- Finalise l'échange confirmé et renvoie ses opérations. Le service les applique ensuite avec
-- Transaction.apply : si cette application échoue, il garde l'ancienne session et annule.
function TradeSession.settle(session: Session, now: number, inventories: Inventories?): Result
	if not validNow(now) then
		return fail(session, "horloge invalide")
	end
	local current = expireIfIdle(session, now)
	local expired = expiredFailure(session, current)
	if expired then
		return expired
	end
	local produced = TradeSession.ops(current)
	if not produced.ok then
		return produced
	end
	if inventories ~= nil then
		local err = checkBoth(current, inventories)
		if err ~= nil then
			return fail(current, err)
		end
	end
	local nextSession = clone(current)
	nextSession.state = "done"
	nextSession.lastActivity = now
	appendLog(nextSession, now, "système", "finalisation")
	return { ok = true, session = nextSession, ops = produced.ops }
end

-- Journal d'audit lisible : chaque entrée donne l'instant, l'acteur et l'action.
function TradeSession.log(session: Session): { Entry }
	return table.clone(session.log)
end

return TradeSession
