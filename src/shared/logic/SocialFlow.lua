--!strict
-- Orchestration pure des groupes : un seul état regroupe les groupes, l'index « joueur -> groupe »
-- et l'anti-spam d'invitations. Le service serveur (PartyService) ne fait que transmettre les
-- intentions des joueurs et l'instant fourni par le serveur. Aucun appel Roblox ici.
--
-- Comme `Party`, chaque opération renvoie (true, nouvel état) ou (false, raison) et ne modifie
-- jamais l'état reçu : un échec laisse donc le serveur exactement dans son état précédent.

local Party = (require :: any)(if game ~= nil then script.Parent.Party else "./Party")
local SocialConfig = (require :: any)(
	if game ~= nil then script.Parent.Parent.data.SocialConfig else "../data/SocialConfig"
)

-- Un groupe, tel que le module `Party` le décrit (types structurels : aucun import nécessaire).
type PartyState = {
	leaderId: number,
	members: { number },
	invites: { [number]: { fromId: number, sentAt: number } },
	lootMode: string,
}

export type Flow = {
	-- Identifiant de groupe (chaîne) -> groupe. Un groupe dissous n'a plus d'entrée.
	parties: { [string]: PartyState },
	-- Joueur -> identifiant de son groupe. Un joueur n'est jamais dans deux groupes.
	partyOf: { [number]: string },
	-- Prochain numéro attribué à un groupe. Un compteur, et non l'horloge, rend les ids déterministes.
	nextId: number,
	-- Instants des dernières invitations envoyées, par joueur (anti-spam).
	invitesSent: { [number]: { number } },
}

-- Anti-spam d'invitations : au plus INVITE_LIMIT invitations par fenêtre de INVITE_WINDOW secondes
-- et par joueur. Valeurs de proposition, à déplacer dans SocialConfig.invite une fois validées.
local INVITE_LIMIT = 5
local INVITE_WINDOW = 30

local SocialFlow = {}

local function isTime(value: any): boolean
	return type(value) == "number" and value == value and math.abs(value) < math.huge
end

local function isUserId(value: any): boolean
	return type(value) == "number"
		and value > 0
		and value < math.huge
		and math.floor(value) == value
end

-- Copie superficielle de l'état. Les groupes et les listes d'invitations sont remplacés, jamais
-- modifiés sur place, donc l'état reçu reste intact même si une étape échoue en cours de route.
local function copy(flow: Flow): Flow
	return {
		parties = table.clone(flow.parties),
		partyOf = table.clone(flow.partyOf),
		nextId = flow.nextId,
		invitesSent = table.clone(flow.invitesSent),
	}
end

-- Garde les invitations envoyées pendant la fenêtre d'anti-spam, et ignore celles qui sont plus anciennes.
local function recentInvites(flow: Flow, userId: number, now: number): { number }
	local kept: { number } = {}
	local sentList = flow.invitesSent[userId]
	if sentList == nil then
		return kept
	end
	for _, sentAt in sentList do
		if now - sentAt < INVITE_WINDOW then
			table.insert(kept, sentAt)
		end
	end
	return kept
end

-- Une invitation est valable tant que Party la considère comme telle : même règle que `Party`
-- (expire à exactement ttlSeconds). Dupliquer la règle ici évite d'appeler `Party` sans raison.
local function isValid(invite: { fromId: number, sentAt: number }, now: number): boolean
	return now - invite.sentAt < SocialConfig.invite.ttlSeconds
end

function SocialFlow.new(): Flow
	return {
		parties = {},
		partyOf = {},
		nextId = 1,
		invitesSent = {},
	}
end

-- Identifiant du groupe de `userId`, ou nil s'il n'est dans aucun groupe.
function SocialFlow.partyIdOf(flow: Flow, userId: number): string?
	return flow.partyOf[userId]
end

-- État du groupe de `userId`, ou nil.
function SocialFlow.partyOf(flow: Flow, userId: number): PartyState?
	local partyId = flow.partyOf[userId]
	if partyId == nil then
		return nil
	end
	return flow.parties[partyId]
end

-- Invitation valable la plus récente reçue par `userId`, toutes équipes confondues.
-- Renvoie (identifiant du groupe, identifiant de l'invitant), ou nil s'il n'y en a aucune.
function SocialFlow.pendingFor(flow: Flow, userId: number, now: number): (string?, number?)
	if not isUserId(userId) or not isTime(now) then
		return nil, nil
	end
	local bestPartyId: string? = nil
	local bestFrom: number? = nil
	local bestSentAt = -math.huge
	for partyId, party in flow.parties do
		local invite = party.invites[userId]
		if invite ~= nil and isValid(invite, now) and invite.sentAt > bestSentAt then
			bestPartyId = partyId
			bestFrom = invite.fromId
			bestSentAt = invite.sentAt
		end
	end
	return bestPartyId, bestFrom
end

-- Invitation de `targetId` par `inviterId`. Crée le groupe de l'invitant s'il n'en a pas encore.
function SocialFlow.invite(
	flow: Flow,
	inviterId: number,
	targetId: number,
	now: number
): (boolean, Flow | string)
	if not isTime(now) or not isUserId(inviterId) or not isUserId(targetId) then
		return false, "paramètres invalides"
	end

	-- L'anti-spam passe avant tout le reste : un joueur qui inonde les invitations est freiné même
	-- lorsque ses cibles sont invalides, sinon il pourrait sonder les joueurs sans limite.
	local sent = recentInvites(flow, inviterId, now)
	if #sent >= INVITE_LIMIT then
		return false, "trop d'invitations envoyées, patientez"
	end

	local next = copy(flow)
	local partyId = next.partyOf[inviterId]
	local party: PartyState
	if partyId == nil then
		-- Le groupe n'existe qu'à partir de la première invitation : un joueur seul n'a pas de groupe.
		local ok, created = Party.new(inviterId)
		if not ok then
			return false, created :: string
		end
		partyId = "g" .. tostring(next.nextId)
		next.nextId += 1
		next.partyOf[inviterId] = partyId
		party = created :: PartyState
	else
		party = next.parties[partyId]
	end

	-- La cible est « dans un autre groupe » seulement si elle a un groupe différent du nôtre :
	-- être déjà dans le nôtre est un refus géré par `Party.invite` lui-même.
	local targetPartyId = next.partyOf[targetId]
	local targetInOtherGroup = targetPartyId ~= nil and targetPartyId ~= partyId

	local ok, result = Party.invite(party, inviterId, targetId, now, targetInOtherGroup)
	if not ok then
		return false, result :: string
	end
	next.parties[partyId] = result :: PartyState

	local record = table.clone(sent)
	table.insert(record, now)
	next.invitesSent[inviterId] = record
	return true, next
end

-- Réponse de `userId` à l'invitation la plus récente. L'acceptation rejoint le groupe ; les autres
-- invitations encore ouvertes de ce joueur sont alors retirées, car il ne peut plus en honorer aucune.
function SocialFlow.respond(
	flow: Flow,
	userId: number,
	accept: boolean,
	now: number
): (boolean, Flow | string)
	if not isTime(now) or not isUserId(userId) or type(accept) ~= "boolean" then
		return false, "paramètres invalides"
	end
	local partyId = SocialFlow.pendingFor(flow, userId, now)
	if partyId == nil then
		return false, "aucune invitation valable"
	end

	local next = copy(flow)
	local party = next.parties[partyId]
	if not accept then
		local ok, result = Party.decline(party, userId, now)
		if not ok then
			return false, result :: string
		end
		next.parties[partyId] = result :: PartyState
		return true, next
	end

	if next.partyOf[userId] ~= nil then
		return false, "déjà dans un groupe : quittez-le d'abord"
	end
	local ok, result = Party.accept(party, userId, now)
	if not ok then
		return false, result :: string
	end
	next.parties[partyId] = result :: PartyState
	next.partyOf[userId] = partyId

	-- Retire les autres invitations de ce joueur ; un échec de `decline` signifie seulement « pas d'invitation ».
	for otherId, otherParty in flow.parties do
		if otherId ~= partyId and otherParty.invites[userId] ~= nil then
			local _, cleared = Party.decline(otherParty, userId, now)
			if cleared ~= nil and type(cleared) == "table" then
				next.parties[otherId] = cleared :: PartyState
			end
		end
	end
	return true, next
end

-- Quitte le groupe. Le groupe est dissous quand son dernier membre part.
function SocialFlow.leave(flow: Flow, userId: number, now: number): (boolean, Flow | string)
	if not isTime(now) or not isUserId(userId) then
		return false, "paramètres invalides"
	end
	local partyId = flow.partyOf[userId]
	if partyId == nil then
		return false, "pas dans un groupe"
	end
	local ok, result = Party.leave(flow.parties[partyId], userId, now)
	if not ok then
		return false, result :: string
	end

	local next = copy(flow)
	next.partyOf[userId] = nil
	local party = result :: PartyState
	if #party.members == 0 then
		next.parties[partyId] = nil
	else
		next.parties[partyId] = party
	end
	return true, next
end

-- Exclusion de `targetId` par le chef `kickerId`.
function SocialFlow.kick(
	flow: Flow,
	kickerId: number,
	targetId: number,
	now: number
): (boolean, Flow | string)
	if not isTime(now) or not isUserId(kickerId) or not isUserId(targetId) then
		return false, "paramètres invalides"
	end
	local partyId = flow.partyOf[kickerId]
	if partyId == nil then
		return false, "pas dans un groupe"
	end
	local ok, result = Party.kick(flow.parties[partyId], kickerId, targetId, now)
	if not ok then
		return false, result :: string
	end

	local next = copy(flow)
	next.parties[partyId] = result :: PartyState
	next.partyOf[targetId] = nil
	return true, next
end

-- Transmission de la direction à un membre, réservée au chef actuel.
function SocialFlow.promote(
	flow: Flow,
	leaderId: number,
	targetId: number,
	now: number
): (boolean, Flow | string)
	if not isTime(now) or not isUserId(leaderId) or not isUserId(targetId) then
		return false, "paramètres invalides"
	end
	local partyId = flow.partyOf[leaderId]
	if partyId == nil then
		return false, "pas dans un groupe"
	end
	local ok, result = Party.promote(flow.parties[partyId], leaderId, targetId, now)
	if not ok then
		return false, result :: string
	end

	local next = copy(flow)
	next.parties[partyId] = result :: PartyState
	return true, next
end

-- Mode de butin du groupe, changé par le chef uniquement (vérifié par `Party`).
function SocialFlow.setLootMode(
	flow: Flow,
	leaderId: number,
	mode: string
): (boolean, Flow | string)
	if not isUserId(leaderId) then
		return false, "paramètres invalides"
	end
	local partyId = flow.partyOf[leaderId]
	if partyId == nil then
		return false, "pas dans un groupe"
	end
	local ok, result = Party.setLootMode(flow.parties[partyId], leaderId, mode)
	if not ok then
		return false, result :: string
	end

	local next = copy(flow)
	next.parties[partyId] = result :: PartyState
	return true, next
end

return SocialFlow
