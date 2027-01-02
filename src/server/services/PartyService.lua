--!strict
-- Couche Roblox des groupes (parties) : reçoit les intentions des joueurs, les transmet à
-- shared/logic/SocialFlow, applique le résultat et diffuse l'état du groupe (PartyState) aux joueurs
-- concernés. Tout l'état vit en mémoire serveur : rien n'est sauvegardé, un groupe se dissout quand
-- son dernier membre part ou se déconnecte.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local SocialFlow = require(Shared.logic.SocialFlow)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)
local SuccesEnvois = require(script.Parent.SuccesEnvois)

type Flow = SocialFlow.Flow

local PartyService = {}

-- Période de relecture de la vie des membres ; on n'envoie que ce qui a changé.
local HEALTH_TICK_SECONDS = 1

local flow: Flow = SocialFlow.new()
-- Dernière vie envoyée par groupe (texte), pour ne pas répéter le même état.
local healthSent: { [string]: string } = {}
local started = false

-- Instant serveur des opérations. os.clock est la seule horloge serveur déjà utilisée par les remotes.
local function now(): number
	return os.clock()
end

-- Identifiants des membres du groupe de `userId` dans `state` (liste vide hors groupe).
local function membersOf(state: Flow, userId: number): { number }
	local party = SocialFlow.partyOf(state, userId)
	if party == nil then
		return {}
	end
	return table.clone(party.members)
end

-- Joueurs à prévenir après une opération : les membres des groupes des acteurs, avant ET après
-- l'opération (un joueur qui vient de partir doit recevoir l'état où il n'est plus là).
local function concerned(before: Flow, after: Flow, actors: { number }): { number }
	local seen: { [number]: boolean } = {}
	local list: { number } = {}
	local function add(userId: number)
		if not seen[userId] then
			seen[userId] = true
			table.insert(list, userId)
		end
	end
	for _, actor in actors do
		add(actor)
		for _, userId in membersOf(before, actor) do
			add(userId)
		end
		for _, userId in membersOf(after, actor) do
			add(userId)
		end
	end
	return list
end

-- Vie d'un membre en vingtièmes (0 à 1), nil sans personnage. Le serveur la lit : un membre éloigné n'est
-- pas forcément chargé chez les autres (StreamingEnabled).
local function healthOf(player: Player?): number?
	local character = if player ~= nil then player.Character else nil
	local humanoid = if character ~= nil then character:FindFirstChildOfClass("Humanoid") else nil
	if humanoid == nil or humanoid.MaxHealth <= 0 then
		return nil
	end
	return math.ceil(math.clamp(humanoid.Health / humanoid.MaxHealth, 0, 1) * 20) / 20
end

-- Charge utile d'un joueur : son groupe, ses membres (identifiant et nom), le butin et l'éventuelle
-- invitation qu'il a reçue. Aucune donnée privée : seuls les noms publics sont envoyés.
local function stateFor(state: Flow, userId: number, instant: number): { [string]: any }
	local party = SocialFlow.partyOf(state, userId)
	local _, invitedBy = SocialFlow.pendingFor(state, userId, instant)
	local payload: { [string]: any } = {
		inParty = party ~= nil,
		members = {},
		leaderId = 0,
		lootMode = "free",
		invitedBy = invitedBy,
	}
	if party ~= nil then
		payload.leaderId = party.leaderId
		payload.lootMode = party.lootMode
		for _, memberId in party.members do
			local member = Players:GetPlayerByUserId(memberId)
			table.insert(payload.members, {
				userId = memberId,
				name = if member ~= nil then member.Name else "",
				health = healthOf(member),
			})
		end
	end
	return payload
end

-- Envoie à chaque joueur connecté son propre état (l'état est calculé pour chacun).
local function publish(state: Flow, userIds: { number }, instant: number)
	for _, userId in userIds do
		local player = Players:GetPlayerByUserId(userId)
		if player ~= nil then
			RemoteService.push(player, "PartyState", stateFor(state, userId, instant))
		end
	end
end

-- Répond au seul demandeur d'une opération refusée : son état actuel, plus la raison du refus.
local function reject(player: Player, reason: string)
	local payload = stateFor(flow, player.UserId, now())
	payload.reason = reason
	RemoteService.push(player, "PartyState", payload)
end

-- Applique une opération réussie : remplace l'état, puis prévient les joueurs concernés.
local function commit(before: Flow, after: Flow, actors: { number })
	flow = after
	publish(after, concerned(before, after, actors), now())
end

local function onInvite(player: Player, targetUserId: number)
	-- Un joueur absent du serveur ne peut pas recevoir d'invitation : on refuse avant de toucher à l'état.
	if Players:GetPlayerByUserId(targetUserId) == nil then
		reject(player, "joueur introuvable sur ce serveur")
		return
	end
	local before = flow
	local ok, result = SocialFlow.invite(flow, player.UserId, targetUserId, now())
	if not ok then
		reject(player, result :: string)
		return
	end
	commit(before, result :: Flow, { player.UserId, targetUserId })
end

local function onRespond(player: Player, accept: boolean)
	local before = flow
	local ok, result = SocialFlow.respond(flow, player.UserId, accept, now())
	if not ok then
		reject(player, result :: string)
		return
	end
	commit(before, result :: Flow, { player.UserId })
	local id = if accept then flow.partyOf[player.UserId] else nil
	if id then
		pcall(SuccesEnvois.groupe, player, flow.parties[id].members)
	end
end

local function onLeave(player: Player)
	local before = flow
	local ok, result = SocialFlow.leave(flow, player.UserId, now())
	if not ok then
		reject(player, result :: string)
		return
	end
	commit(before, result :: Flow, { player.UserId })
end

local function onKick(player: Player, targetUserId: number)
	local before = flow
	local ok, result = SocialFlow.kick(flow, player.UserId, targetUserId, now())
	if not ok then
		reject(player, result :: string)
		return
	end
	commit(before, result :: Flow, { player.UserId, targetUserId })
end

local function onPromote(player: Player, targetUserId: number)
	local before = flow
	local ok, result = SocialFlow.promote(flow, player.UserId, targetUserId, now())
	if not ok then
		reject(player, result :: string)
		return
	end
	commit(before, result :: Flow, { player.UserId, targetUserId })
end

local function healthTick()
	local seen: { [string]: string } = {}
	for partyId, party in flow.parties do
		local parts = {}
		for _, memberId in party.members do
			local health = healthOf(Players:GetPlayerByUserId(memberId))
			table.insert(parts, `{memberId}:{health or "-"}`)
		end
		local signature = table.concat(parts, ",")
		seen[partyId] = signature
		if #party.members > 1 and healthSent[partyId] ~= signature then
			publish(flow, party.members, now())
		end
	end
	healthSent = seen
end

-- Identifiant du groupe de `userId` (chaîne), ou nil. Utilisé par ChatService pour le canal « groupe ».
function PartyService.groupIdOf(userId: number): string?
	return SocialFlow.partyIdOf(flow, userId)
end

function PartyService.start()
	assert(not started, "PartyService already started")
	started = true

	RemoteService.on("PartyInvite", onInvite)
	RemoteService.on("PartyRespond", onRespond)
	RemoteService.on("PartyLeave", onLeave)
	RemoteService.on("PartyKick", onKick)
	RemoteService.on("PartyPromote", onPromote)
	task.spawn(function()
		while true do
			task.wait(HEALTH_TICK_SECONDS)
			healthTick()
		end
	end)

	-- Un joueur qui se déconnecte quitte son groupe : sinon le groupe garderait un fantôme.
	-- Il est encore listé par Players pendant PlayerRemoving : on ne lui envoie donc rien.
	Players.PlayerRemoving:Connect(function(player: Player)
		local before = flow
		local ok, result = SocialFlow.leave(flow, player.UserId, now())
		if not ok then
			return
		end
		local after = result :: Flow
		flow = after
		local others = {}
		for _, userId in concerned(before, after, { player.UserId }) do
			if userId ~= player.UserId then
				table.insert(others, userId)
			end
		end
		publish(after, others, now())
	end)
end

return PartyService
