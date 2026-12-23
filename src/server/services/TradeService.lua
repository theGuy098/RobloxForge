--!strict
-- Échanges directs entre joueurs côté serveur. Les règles sont dans shared/logic (TradeFlow, qui
-- coordonne TradeSession) ; ce service reçoit les intentions, lit les inventaires, vérifie présence,
-- vie et proximité, applique l'échange, journalise et prévient les joueurs.
--
-- Le serveur est la seule autorité : la possession est vérifiée à chaque étape, et l'application
-- de l'échange passe par `deps.applyOps`, qui DOIT être atomique (tout ou rien). Si elle échoue,
-- l'échange est annulé et l'état d'avant la conclusion reste en place.
--
-- Service INACTIF tant que `TradeService.configure` n'a pas reçu ses dépendances : chaque remote
-- répond alors « inactif » et rien n'est lu ni écrit. Désactivé par défaut : ServerConfig.features.trade
-- (voir docs/echanges_integration.md).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MarketLedger = require(Shared.logic.MarketLedger)
local TradeFlow = require(Shared.logic.TradeFlow)
local TradeSession = require(Shared.logic.TradeSession)
local AuditLog = require(script.Parent.AuditLog)
local DataService = require(script.Parent.Parent.persistence.DataService)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)

export type Deps = {
	-- Valeur unitaire d'une clé d'objet (écus par unité), nil si l'objet est inconnu.
	valueOf: (itemKey: string) -> number?,
	-- Applique les opérations d'un échange conclu. Atomique : renvoie (true) ou (false, raison) sans
	-- avoir rien modifié de façon partielle.
	applyOps: (ops: { TradeSession.Op }) -> (boolean, string?),
}

-- Distance maximale entre les deux joueurs pendant un échange, en studs. Proposition : à valider en Studio.
local MAX_DISTANCE = 12
-- Période de contrôle de la présence, de la vie et de la proximité des échanges ouverts.
local TICK_SECONDS = 1

local INACTIVE = { ok = false, reason = "inactif" }

local TradeService = {}

local flow: TradeFlow.State? = nil
local deps: Deps? = nil

local function clock(): number
	return os.time()
end

local function idOf(player: Player): string
	return tostring(player.UserId)
end

local function playerOfId(userId: string): Player?
	local numeric = tonumber(userId)
	if numeric == nil then
		return nil
	end
	return Players:GetPlayerByUserId(numeric)
end

local function isAlive(player: Player): boolean
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	return humanoid ~= nil and humanoid.Health > 0
end

local function rootOf(player: Player): BasePart?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root ~= nil and root:IsA("BasePart") then
		return root
	end
	return nil
end

local function isNear(a: Player, b: Player): boolean
	local rootA, rootB = rootOf(a), rootOf(b)
	if rootA == nil or rootB == nil then
		return false
	end
	return (rootA.Position - rootB.Position).Magnitude <= MAX_DISTANCE
end

-- Inventaire de chaque joueur de l'échange, lu dans son profil. Un joueur absent du serveur n'a pas
-- d'inventaire : TradeSession refuse alors toute étape qui le concerne.
local function inventoriesFor(state: TradeFlow.State, playerId: string): { [string]: any }
	local inventories: { [string]: any } = {}
	local session = TradeFlow.sessionOf(state, playerId)
	if session == nil then
		return inventories
	end
	for _, id in { session.a.playerId, session.b.playerId } do
		local player = playerOfId(id)
		local data = if player then DataService.get(player) else nil
		if data ~= nil then
			inventories[id] = { ecus = data.ecus, goods = MarketLedger.goods(data, true) }
		end
	end
	return inventories
end

-- Vue d'un côté d'échange : offre et verrous, sans rien d'autre.
local function sideView(side: any): { [string]: any }
	local items = {}
	for _, item in side.offer.items do
		table.insert(items, { key = item.key, quantity = item.quantity })
	end
	return {
		items = items,
		ecus = side.offer.ecus,
		locked = side.locked,
		confirmed = side.confirmed,
	}
end

-- Charge utile de TradeState pour un joueur : son échange, l'autre côté et les demandes reçues.
local function snapshotFor(state: TradeFlow.State, playerId: string, now: number): { [string]: any }
	local incoming = {}
	for _, request in TradeFlow.incomingFor(state, playerId, now) do
		local sender = playerOfId(request.fromId)
		table.insert(incoming, {
			requestId = request.id,
			fromUserId = tonumber(request.fromId) or 0,
			fromName = if sender then sender.Name else "",
		})
	end
	local payload: { [string]: any } = { inTrade = false, state = "none", incoming = incoming }
	local session = TradeFlow.sessionOf(state, playerId)
	if session ~= nil then
		local mine = if session.a.playerId == playerId then session.a else session.b
		local theirs = if session.a.playerId == playerId then session.b else session.a
		local partner = playerOfId(theirs.playerId)
		payload.inTrade = true
		payload.state = session.state
		payload.you = sideView(mine)
		payload.other = sideView(theirs)
		payload.other.name = if partner then partner.Name else ""
	end
	return payload
end

-- Tous les joueurs qui ont un échange ouvert ou une demande en attente dans cet état.
local function participants(state: TradeFlow.State): { string }
	local seen: { [string]: boolean } = {}
	local list: { string } = {}
	local function add(id: string)
		if not seen[id] then
			seen[id] = true
			table.insert(list, id)
		end
	end
	for id in state.active do
		add(id)
	end
	for _, request in state.requests do
		add(request.fromId)
		add(request.toId)
	end
	return list
end

-- Envoie à chaque participant son propre état. `excluded` est le joueur qui part (déconnexion).
local function commit(before: TradeFlow.State, after: TradeFlow.State, excluded: string?)
	flow = after
	local now = clock()
	local seen: { [string]: boolean } = {}
	for _, state in { before, after } do
		for _, id in participants(state) do
			local player = playerOfId(id)
			if not seen[id] and id ~= excluded and player ~= nil then
				seen[id] = true
				RemoteService.push(player, "TradeState", snapshotFor(after, id, now))
			end
		end
	end
end

-- Conclut un échange confirmé par les deux joueurs : applique ses opérations, puis enregistre le résultat.
-- Un échec, à n'importe quelle étape, annule l'échange et laisse les inventaires comme ils étaient.
local function conclude(before: TradeFlow.State, actorId: string): { [string]: any }
	local now = clock()
	local session = TradeFlow.sessionOf(before, actorId)
	local sessionId = if session then session.id else ""
	local journal = TradeFlow.logOf(before, actorId)

	local settled = TradeFlow.settle(before, sessionId, now, inventoriesFor(before, actorId))
	local failure: string? = if settled.ok then nil else settled.reason
	local applied = false
	local ops = settled.ops
	if settled.ok and ops ~= nil and deps ~= nil then
		local called, outcome, applyReason = pcall(deps.applyOps, ops)
		applied = called and outcome == true
		if not applied then
			failure = if called
				then applyReason or "application refusée"
				else "application en erreur"
		end
	end

	if not applied then
		local cancelled = TradeFlow.cancelFor(before, actorId, now)
		commit(before, cancelled.state)
		AuditLog.record(
			"trade_failed",
			{ sessionId = sessionId, reason = failure, journal = journal },
			"warn"
		)
		return { ok = false, reason = failure }
	end

	commit(before, settled.state)
	AuditLog.record("trade_done", { sessionId = sessionId, ops = ops, journal = journal })
	-- Sauvegarde des deux profils après l'échange. Dans une tâche à part : la réponse au joueur ne
	-- attend pas l'accusé de ProfileStore, et un échec de sauvegarde n'annule pas un échange déjà conclu.
	if session ~= nil then
		for _, id in { session.a.playerId, session.b.playerId } do
			local player = playerOfId(id)
			if player ~= nil then
				task.spawn(function()
					pcall(DataService.flush, player)
				end)
			end
		end
	end
	return { ok = true }
end

-- Remotes ----------------------------------------------------------------------------------------

local function onRequest(player: Player, targetUserId: number): any
	local state = flow
	if state == nil or deps == nil then
		return INACTIVE
	end
	local target = Players:GetPlayerByUserId(targetUserId)
	if target == nil or target == player then
		return { ok = false, reason = "joueur introuvable sur ce serveur" }
	end
	if not isNear(player, target) then
		return { ok = false, reason = "trop_loin" }
	end
	local result = TradeFlow.request(state, idOf(player), idOf(target), clock())
	commit(state, result.state)
	if not result.ok then
		return { ok = false, reason = result.reason }
	end
	AuditLog.record("trade_request", { userId = player.UserId, target = target.UserId })
	return { ok = true, requestId = result.requestId }
end

local function onRespond(player: Player, requestId: string, accept: boolean): any
	local state = flow
	if state == nil or deps == nil then
		return INACTIVE
	end
	local request = state.requests[requestId]
	local sender = if request then playerOfId(request.fromId) else nil
	-- Accepter exige que les deux joueurs soient vivants et proches : la demande reste en attente
	-- sinon, et expirera d'elle-même.
	if accept and (sender == nil or not isNear(player, sender) or not isAlive(player)) then
		return { ok = false, reason = "trop_loin" }
	end
	local result = TradeFlow.respond(state, idOf(player), requestId, accept, clock())
	commit(state, result.state)
	if not result.ok then
		return { ok = false, reason = result.reason }
	end
	AuditLog.record("trade_respond", { userId = player.UserId, accepted = accept })
	return { ok = true }
end

local function onOffer(player: Player, items: any, ecus: number): any
	local state = flow
	if state == nil or deps == nil then
		return INACTIVE
	end
	local playerId = idOf(player)
	local result = TradeFlow.offer(
		state,
		playerId,
		{ items = items, ecus = ecus },
		clock(),
		inventoriesFor(state, playerId)
	)
	commit(state, result.state)
	if not result.ok then
		return { ok = false, reason = result.reason }
	end
	return { ok = true }
end

local function onConfirm(player: Player, step: string): any
	local state = flow
	if state == nil or deps == nil then
		return INACTIVE
	end
	local playerId = idOf(player)
	local now = clock()
	local inventories = inventoriesFor(state, playerId)
	local result
	if step == "lock" then
		result = TradeFlow.lock(state, playerId, now, inventories)
	elseif step == "unlock" then
		result = TradeFlow.unlock(state, playerId, now)
	else
		result = TradeFlow.confirm(state, playerId, now, inventories)
	end
	if not result.ok then
		commit(state, result.state)
		return { ok = false, reason = result.reason }
	end
	commit(state, result.state)
	local session = TradeFlow.sessionOf(result.state, playerId)
	if step == "confirm" and session ~= nil and session.state == "confirmed" then
		return conclude(result.state, playerId)
	end
	return { ok = true }
end

local function onCancel(player: Player): any
	local state = flow
	if state == nil or deps == nil then
		return INACTIVE
	end
	local playerId = idOf(player)
	if TradeFlow.sessionOf(state, playerId) == nil then
		return { ok = false, reason = "aucun échange en cours" }
	end
	local result = TradeFlow.cancelFor(state, playerId, clock())
	commit(state, result.state)
	AuditLog.record("trade_cancelled", { userId = player.UserId, reason = "joueur" })
	return { ok = true }
end

-- Annule l'échange et les demandes d'un joueur, sans rien appliquer : sans effet sur les inventaires.
local function cancelFor(player: Player, reason: string)
	local state = flow
	if state == nil or deps == nil then
		return
	end
	local playerId = idOf(player)
	if TradeFlow.sessionOf(state, playerId) == nil then
		return
	end
	local result = TradeFlow.cancelFor(state, playerId, clock())
	commit(state, result.state, playerId)
	AuditLog.record("trade_cancelled", { userId = player.UserId, reason = reason }, "warn")
end

local function watchCharacter(player: Player, character: Model)
	-- La mort annule l'échange : un personnage mort ne peut plus donner ni recevoir.
	task.spawn(function()
		local humanoid = character:WaitForChild("Humanoid", 10)
		if humanoid ~= nil and humanoid:IsA("Humanoid") then
			humanoid.Died:Connect(function()
				cancelFor(player, "mort")
			end)
		end
	end)
end

local function watchPlayer(player: Player)
	player.CharacterAdded:Connect(function(character: Model)
		watchCharacter(player, character)
	end)
	if player.Character ~= nil then
		watchCharacter(player, player.Character)
	end
end

-- Vrai si les deux états ont les mêmes échanges ouverts et les mêmes demandes. TradeFlow renvoie
-- toujours une copie : on compare donc le contenu, pas la référence, pour ne publier que les vrais changements.
local function sameStanding(a: TradeFlow.State, b: TradeFlow.State): boolean
	for id in a.active do
		if b.active[id] == nil then
			return false
		end
	end
	for id in b.active do
		if a.active[id] == nil then
			return false
		end
	end
	for id in a.requests do
		if b.requests[id] == nil then
			return false
		end
	end
	for id in b.requests do
		if a.requests[id] == nil then
			return false
		end
	end
	return true
end

-- Contrôle périodique : expiration des demandes et des échanges inactifs, présence et proximité.
local function tick()
	local state = flow
	if state == nil or deps == nil then
		return
	end
	local now = clock()
	local after = TradeFlow.sweep(state, now)
	-- Un échange dont un joueur est parti, mort ou trop loin est annulé. Liste d'abord, annulation ensuite.
	local broken: { string } = {}
	for _, session in after.sessions do
		local first = playerOfId(session.a.playerId)
		local second = playerOfId(session.b.playerId)
		if
			first == nil
			or second == nil
			or not isAlive(first)
			or not isAlive(second)
			or not isNear(first, second)
		then
			table.insert(broken, session.a.playerId)
		end
	end
	for _, userId in broken do
		after = TradeFlow.cancelFor(after, userId, now).state
		AuditLog.record(
			"trade_cancelled",
			{ userId = tonumber(userId) or 0, reason = "éloignement, mort ou absence" },
			"warn"
		)
	end
	if not sameStanding(state, after) then
		commit(state, after)
	end
end

-- Dépendances : à fournir avant d'activer le service. Renvoie false (et ne démarre rien) si elles
-- sont incomplètes ou si la configuration de TradeFlow est refusée.
function TradeService.configure(newDeps: Deps): boolean
	if
		type(newDeps) ~= "table"
		or type(newDeps.valueOf) ~= "function"
		or type(newDeps.applyOps) ~= "function"
	then
		warn("[RobloxForge] TradeService : dépendances incomplètes, service inactif")
		return false
	end
	local state, reason = TradeFlow.new(newDeps.valueOf, nil)
	if state == nil then
		warn("[RobloxForge] TradeService : " .. tostring(reason))
		return false
	end
	deps = newDeps
	flow = state
	return true
end

-- Quantité d'un objet gelée par l'échange du joueur (zéro hors échange, ou service inactif). Les services
-- qui vendent, donnent ou déposent des objets doivent la retrancher de ce qu'ils peuvent céder.
function TradeService.frozenQuantity(player: Player, itemKey: string): number
	local state = flow
	if state == nil then
		return 0
	end
	return TradeFlow.frozenQuantity(state, idOf(player), itemKey)
end

function TradeService.start()
	RemoteService.on("TradeRequest", onRequest)
	RemoteService.on("TradeRespond", onRespond)
	RemoteService.on("TradeOffer", onOffer)
	RemoteService.on("TradeConfirm", onConfirm)
	RemoteService.on("TradeCancel", onCancel)

	-- Un joueur qui se déconnecte annule son échange : rien n'a encore été appliqué, il suffit de l'annuler.
	Players.PlayerRemoving:Connect(function(player: Player)
		local state = flow
		if state == nil or deps == nil then
			return
		end
		local playerId = idOf(player)
		local result = TradeFlow.cancelFor(state, playerId, clock())
		if result.state ~= state then
			commit(state, result.state, playerId)
			AuditLog.record("trade_cancelled", { userId = player.UserId, reason = "déconnexion" })
		end
	end)
	Players.PlayerAdded:Connect(watchPlayer)
	for _, player in Players:GetPlayers() do
		watchPlayer(player)
	end

	task.spawn(function()
		while true do
			task.wait(TICK_SECONDS)
			tick()
		end
	end)
end

return TradeService
