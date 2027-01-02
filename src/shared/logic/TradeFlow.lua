--!strict
-- Coordination pure des échanges entre joueurs, au-dessus de TradeSession : demandes d'échange à
-- usage unique et à durée limitée, cadence et nombre borné de demandes, un seul échange par joueur,
-- plafond de valeur par offre, gel des objets proposés, annulations (déconnexion, mort, éloignement),
-- expiration. Les règles d'une session (verrous, confirmations, opérations) restent dans TradeSession.
--
-- Logique pure : aucun appel Roblox. L'horloge (`now`, en secondes) et la valeur des objets sont
-- injectées. Chaque fonction renvoie un NOUVEL état et ne modifie jamais celui qu'elle reçoit : l'appelant
-- garde l'ancien état comme point de retour si une étape échoue plus tard (échange atomique).

local TradeSession = (require :: any)(
	if game ~= nil then script.Parent.TradeSession else "./TradeSession"
)

-- Types de TradeSession, recopiés ici : le module est chargé sans type.
type Session = any
type Inventories = any
type Op = any

export type Config = {
	requestTtlSeconds: number, -- durée de validité d'une demande, en secondes
	requestCooldownSeconds: number, -- délai minimal entre deux demandes émises par un même joueur
	maxPendingRequests: number, -- demandes en attente émises par un même joueur
	maxValuePerSide: number, -- valeur maximale d'une offre (écus + objets), en écus
}

export type Request = {
	id: string,
	fromId: string,
	toId: string,
	createdAt: number,
	expiresAt: number,
}

export type State = {
	config: Config,
	valueOf: (itemKey: string) -> number?,
	requests: { [string]: Request },
	sessions: { [string]: Session }, -- échanges ouverts uniquement : un échange terminé est retiré
	active: { [string]: string }, -- identifiant du joueur -> identifiant de son échange ouvert
	lastRequestAt: { [string]: number },
	nextId: number,
}

export type Result = {
	ok: boolean,
	reason: string?,
	state: State,
	requestId: string?,
	sessionId: string?,
	ops: { Op }?,
}

local TradeFlow = {}

-- Valeurs de départ. Le plafond de valeur est une [HYPOTHESE] : il doit suivre la simulation économique
-- (docs/simulation_economie.md) avant d'être activé.
TradeFlow.DEFAULT_CONFIG = {
	requestTtlSeconds = 30,
	requestCooldownSeconds = 3,
	maxPendingRequests = 3,
	maxValuePerSide = 200000,
} :: Config

-- Bornes de configuration : refuser une valeur absurde vaut mieux que de la corriger en silence.
local MAX_SAFE = 9007199254740991
local MAX_PENDING_LIMIT = 100

local function isWhole(value: any, min: number, max: number): boolean
	return type(value) == "number"
		and value == value
		and value >= min
		and value <= max
		and math.floor(value) == value
end

local function isNonNegativeNumber(value: any): boolean
	return type(value) == "number" and value == value and value >= 0 and value < math.huge
end

local function validNow(now: any): boolean
	return isNonNegativeNumber(now)
end

local function validId(value: any): boolean
	return type(value) == "string" and value ~= ""
end

local function resolveConfig(overrides: any): (Config?, string?)
	local merged: any = table.clone(TradeFlow.DEFAULT_CONFIG)
	if overrides ~= nil then
		if type(overrides) ~= "table" then
			return nil, "configuration invalide"
		end
		for key in TradeFlow.DEFAULT_CONFIG do
			if overrides[key] ~= nil then
				merged[key] = overrides[key]
			end
		end
	end
	local cfg = merged :: Config
	if not isWhole(cfg.requestTtlSeconds, 1, MAX_SAFE) then
		return nil, "délai de validité des demandes invalide"
	end
	if not isNonNegativeNumber(cfg.requestCooldownSeconds) then
		return nil, "cadence des demandes invalide"
	end
	if not isWhole(cfg.maxPendingRequests, 1, MAX_PENDING_LIMIT) then
		return nil, "nombre de demandes en attente invalide"
	end
	if not isNonNegativeNumber(cfg.maxValuePerSide) then
		return nil, "plafond de valeur invalide"
	end
	return cfg, nil
end

-- Copie superficielle des tables mutables de l'état. Les sessions et les demandes sont des valeurs
-- immuables : les remplacer dans la copie suffit à ne rien modifier de l'original.
local function copyState(state: State): State
	return {
		config = state.config,
		valueOf = state.valueOf,
		requests = table.clone(state.requests),
		sessions = table.clone(state.sessions),
		active = table.clone(state.active),
		lastRequestAt = table.clone(state.lastRequestAt),
		nextId = state.nextId,
	}
end

local function fail(state: State, reason: string): Result
	return { ok = false, reason = reason, state = state }
end

-- Un échange terminé (fait ou annulé) n'est plus stocké : il libère ses deux joueurs, et son
-- identifiant ne renvoie plus rien. C'est ce qui rend tout rejeu sans effet.
local function absorb(state: State, session: Session)
	if session.state == "done" or session.state == "cancelled" then
		state.sessions[session.id] = nil
		for _, playerId in { session.a.playerId, session.b.playerId } do
			if state.active[playerId] == session.id then
				state.active[playerId] = nil
			end
		end
		return
	end
	state.sessions[session.id] = session
end

local function pendingCountFrom(state: State, playerId: string, now: number): number
	local count = 0
	for _, request in state.requests do
		if request.fromId == playerId and now < request.expiresAt then
			count += 1
		end
	end
	return count
end

local function hasLiveRequest(state: State, fromId: string, toId: string, now: number): boolean
	for _, request in state.requests do
		if request.fromId == fromId and request.toId == toId and now < request.expiresAt then
			return true
		end
	end
	return false
end

-- Valeur d'une offre brute, ou nil (avec la raison) si elle est mal formée ou contient un objet sans
-- valeur connue. Ce contrôle précède TradeSession.setOffer : un refus ne touche donc jamais la session.
local function offerValue(state: State, offer: any): (number?, string?)
	if type(offer) ~= "table" or type(offer.items) ~= "table" then
		return nil, "offre invalide"
	end
	if not isWhole(offer.ecus, 0, MAX_SAFE) then
		return nil, "écus invalides"
	end
	local total: number = offer.ecus
	for _, item in offer.items do
		if type(item) ~= "table" or not validId(item.key) then
			return nil, "objet invalide dans l'offre"
		end
		if not isWhole(item.quantity, 1, MAX_SAFE) then
			return nil, "quantité invalide pour " .. tostring(item.key)
		end
		local unit = state.valueOf(item.key)
		if unit == nil or not isNonNegativeNumber(unit) then
			return nil, "objet sans valeur connue : " .. tostring(item.key)
		end
		total += unit * item.quantity
	end
	return total, nil
end

-- Applique une action de session au seul échange ouvert du joueur. L'état renvoyé porte la session
-- à jour, expirée le cas échéant.
local function onSession(state: State, playerId: string, action: (Session) -> any): Result
	local sessionId = state.active[playerId]
	if sessionId == nil then
		return fail(state, "aucun échange en cours")
	end
	local session = state.sessions[sessionId]
	if session == nil then
		return fail(state, "aucun échange en cours")
	end
	local outcome = action(session)
	local nextState = copyState(state)
	absorb(nextState, outcome.session)
	return {
		ok = outcome.ok,
		reason = outcome.reason,
		state = nextState,
		sessionId = sessionId,
	}
end

-- Crée un état vide. `valueOf` renvoie la valeur unitaire d'une clé d'objet, ou nil si l'objet est
-- inconnu. Renvoie (nil, raison) si la configuration ou la fonction de valeur est invalide.
function TradeFlow.new(valueOf: (itemKey: string) -> number?, overrides: any?): (State?, string?)
	if type(valueOf) ~= "function" then
		return nil, "fonction de valeur manquante"
	end
	local cfg, configError = resolveConfig(overrides)
	if cfg == nil then
		return nil, configError
	end
	local state: State = {
		config = cfg,
		valueOf = valueOf,
		requests = {},
		sessions = {},
		active = {},
		lastRequestAt = {},
		nextId = 1,
	}
	return state, nil
end

-- Demande d'échange de `fromId` vers `toId`. Refus si l'un des deux joueurs est déjà en échange, si la
-- cadence n'est pas respectée, si la demande est déjà en attente ou si trop de demandes sont en attente.
function TradeFlow.request(state: State, fromId: string, toId: string, now: number): Result
	if not validNow(now) then
		return fail(state, "horloge invalide")
	end
	if not validId(fromId) or not validId(toId) then
		return fail(state, "identifiant invalide")
	end
	if fromId == toId then
		return fail(state, "impossible d'échanger avec soi-même")
	end
	if state.active[fromId] ~= nil or state.active[toId] ~= nil then
		return fail(state, "joueur déjà en échange")
	end
	-- La cadence freine le spam : une demande refusée à cause d'elle ne réinitialise pas le compteur.
	local last = state.lastRequestAt[fromId]
	if last ~= nil and now - last < state.config.requestCooldownSeconds then
		return fail(state, "demande trop rapprochée")
	end
	if hasLiveRequest(state, fromId, toId, now) then
		return fail(state, "demande déjà en attente")
	end
	if pendingCountFrom(state, fromId, now) >= state.config.maxPendingRequests then
		return fail(state, "trop de demandes en attente")
	end

	local nextState = copyState(state)
	local requestId = string.format("demande-%d", nextState.nextId)
	nextState.nextId += 1
	nextState.requests[requestId] = {
		id = requestId,
		fromId = fromId,
		toId = toId,
		createdAt = now,
		expiresAt = now + state.config.requestTtlSeconds,
	}
	nextState.lastRequestAt[fromId] = now
	return {
		ok = true,
		state = nextState,
		requestId = requestId,
	}
end

-- Réponse à une demande. Une demande ne reçoit qu'une réponse : elle est retirée dans tous les cas, ce
-- qui rend une double acceptation sans effet. Refusée ou expirée, elle ne crée aucun échange.
function TradeFlow.respond(
	state: State,
	playerId: string,
	requestId: string,
	accept: boolean,
	now: number
): Result
	if not validNow(now) then
		return fail(state, "horloge invalide")
	end
	local request = state.requests[requestId]
	if request == nil then
		return fail(state, "demande inconnue")
	end
	if request.toId ~= playerId then
		return fail(state, "demande adressée à un autre joueur")
	end

	local nextState = copyState(state)
	nextState.requests[requestId] = nil
	if now >= request.expiresAt then
		return fail(nextState, "demande expirée")
	end
	if not accept then
		return { ok = true, state = nextState, requestId = requestId }
	end
	if nextState.active[request.fromId] ~= nil or nextState.active[request.toId] ~= nil then
		return fail(nextState, "joueur déjà en échange")
	end

	local sessionId = "echange-" .. requestId
	local created = TradeSession.create(sessionId, request.fromId, request.toId, now)
	if not created.ok then
		return fail(nextState, created.reason)
	end
	nextState.sessions[sessionId] = created.session
	nextState.active[request.fromId] = sessionId
	nextState.active[request.toId] = sessionId
	return {
		ok = true,
		state = nextState,
		requestId = requestId,
		sessionId = sessionId,
	}
end

-- Modifie l'offre du joueur dans son échange. Le plafond de valeur est vérifié avant toute modification.
function TradeFlow.offer(
	state: State,
	playerId: string,
	offer: any,
	now: number,
	inventories: Inventories
): Result
	local sessionId = state.active[playerId]
	if sessionId == nil then
		return fail(state, "aucun échange en cours")
	end
	local value, valueError = offerValue(state, offer)
	if value == nil then
		return fail(state, valueError or "offre invalide")
	end
	if value > state.config.maxValuePerSide then
		return fail(state, "valeur de l'offre au-delà du plafond")
	end
	return onSession(state, playerId, function(session: Session): any
		return TradeSession.setOffer(session, playerId, offer, now, inventories)
	end)
end

-- Verrouille l'offre du joueur. Les deux verrous posés, l'échange passe à « locked ».
function TradeFlow.lock(
	state: State,
	playerId: string,
	now: number,
	inventories: Inventories
): Result
	return onSession(state, playerId, function(session: Session): any
		return TradeSession.lock(session, playerId, now, inventories)
	end)
end

-- Retire son verrou : les deux côtés perdent verrous et confirmations.
function TradeFlow.unlock(state: State, playerId: string, now: number): Result
	return onSession(state, playerId, function(session: Session): any
		return TradeSession.unlock(session, playerId, now)
	end)
end

-- Confirme l'échange. Quand les deux côtés ont confirmé, l'échange passe à « confirmed ».
function TradeFlow.confirm(
	state: State,
	playerId: string,
	now: number,
	inventories: Inventories
): Result
	return onSession(state, playerId, function(session: Session): any
		return TradeSession.confirm(session, playerId, now, inventories)
	end)
end

-- Annule l'échange du joueur, à tout moment avant sa conclusion.
function TradeFlow.cancel(state: State, playerId: string, now: number): Result
	return onSession(state, playerId, function(session: Session): any
		return TradeSession.cancel(session, playerId, now)
	end)
end

-- Conclut un échange confirmé et renvoie ses opérations atomiques. L'état renvoyé ne contient plus
-- l'échange. L'appelant applique `ops` puis garde son ANCIEN état si l'application échoue : il annule
-- alors avec `cancelFor` sur cet état-là.
function TradeFlow.settle(
	state: State,
	sessionId: string,
	now: number,
	inventories: Inventories
): Result
	local session = state.sessions[sessionId]
	if session == nil then
		return fail(state, "échange inconnu")
	end
	local outcome = TradeSession.settle(session, now, inventories)
	local nextState = copyState(state)
	absorb(nextState, outcome.session)
	if not outcome.ok then
		return { ok = false, reason = outcome.reason, state = nextState, sessionId = sessionId }
	end
	return {
		ok = true,
		state = nextState,
		sessionId = sessionId,
		ops = outcome.ops,
	}
end

-- Annule l'échange ouvert du joueur et retire ses demandes, sortantes comme entrantes. Sert à la
-- déconnexion, à la mort, à l'éloignement et à une application d'échange ratée. Sans échange ouvert,
-- l'état est renvoyé tel quel, demandes comprises.
function TradeFlow.cancelFor(state: State, playerId: string, now: number): Result
	local nextState = copyState(state)
	local stale = {}
	for requestId, request in nextState.requests do
		if request.fromId == playerId or request.toId == playerId then
			table.insert(stale, requestId)
		end
	end
	for _, requestId in stale do
		nextState.requests[requestId] = nil
	end

	local sessionId = nextState.active[playerId]
	if sessionId ~= nil then
		local session = nextState.sessions[sessionId]
		if session ~= nil and validNow(now) then
			local outcome = TradeSession.cancel(session, playerId, now)
			absorb(nextState, outcome.session)
		end
	end
	return { ok = true, state = nextState, sessionId = sessionId }
end

-- Entretien périodique : retire les demandes expirées et annule les échanges inactifs depuis trop
-- longtemps. Ne touche pas aux échanges encore vivants.
function TradeFlow.sweep(state: State, now: number): State
	if not validNow(now) then
		return state
	end
	local nextState = copyState(state)
	local expired = {}
	for requestId, request in nextState.requests do
		if now >= request.expiresAt then
			table.insert(expired, requestId)
		end
	end
	for _, requestId in expired do
		nextState.requests[requestId] = nil
	end

	local idle = {}
	for sessionId, session in nextState.sessions do
		if now - session.lastActivity >= session.config.timeoutSeconds then
			table.insert(idle, sessionId)
		end
	end
	for _, sessionId in idle do
		local session = nextState.sessions[sessionId]
		if session ~= nil then
			-- Toute action sur une session inactive renvoie la session expirée : on s'en sert pour la fermer.
			local outcome = TradeSession.cancel(session, session.a.playerId, now)
			absorb(nextState, outcome.session)
		end
	end
	return nextState
end

-- Échange ouvert du joueur, ou nil.
function TradeFlow.sessionOf(state: State, playerId: string): Session?
	local sessionId = state.active[playerId]
	if sessionId == nil then
		return nil
	end
	return state.sessions[sessionId]
end

-- Quantité d'un objet gelée par l'échange du joueur : elle ne peut pas être vendue ni donnée ailleurs
-- pendant l'échange. Zéro hors échange.
function TradeFlow.frozenQuantity(state: State, playerId: string, itemKey: string): number
	local session = TradeFlow.sessionOf(state, playerId)
	if session == nil then
		return 0
	end
	local side: any = if session.a.playerId == playerId then session.a else session.b
	for _, item in side.offer.items do
		if item.key == itemKey then
			return item.quantity
		end
	end
	return 0
end

-- Écus proposés par le joueur : ils ne peuvent pas être dépensés ailleurs pendant l'échange. Zéro hors échange.
function TradeFlow.frozenEcus(state: State, playerId: string): number
	local session = TradeFlow.sessionOf(state, playerId)
	if session == nil then
		return 0
	end
	local side: any = if session.a.playerId == playerId then session.a else session.b
	return side.offer.ecus
end

-- Demandes encore valables adressées au joueur, de la plus ancienne à la plus récente.
function TradeFlow.incomingFor(state: State, playerId: string, now: number): { Request }
	local list: { Request } = {}
	for _, request in state.requests do
		if request.toId == playerId and now < request.expiresAt then
			table.insert(list, request)
		end
	end
	table.sort(list, function(a: Request, b: Request): boolean
		return a.id < b.id
	end)
	return list
end

-- Journal de l'échange ouvert du joueur (vide hors échange).
function TradeFlow.logOf(state: State, playerId: string): { any }
	local session = TradeFlow.sessionOf(state, playerId)
	if session == nil then
		return {}
	end
	return TradeSession.log(session)
end

return TradeFlow
