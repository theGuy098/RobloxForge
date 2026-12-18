--!strict
-- Groupes (parties) : composition, invitations, chef, butin et partage de l'XP.
-- Logique pure et immutable : chaque opération renvoie (true, nouvel état) ou (false, raison).
-- L'état reçu n'est jamais modifié. Les instants (`now`, en secondes) sont fournis par l'appelant,
-- ce qui rend les invitations expirables et les tests déterministes. Aucun appel Roblox ici.

local SocialConfig = (require :: any)(
	if game ~= nil then script.Parent.Parent.data.SocialConfig else "../data/SocialConfig"
)

export type LootMode = "free" | "roundRobin" | "leaderChoice"

export type Invite = { fromId: number, sentAt: number }

export type Party = {
	leaderId: number,
	-- Membres dans l'ordre d'arrivée : le plus ancien est en tête, il devient chef si le chef part.
	members: { number },
	-- Invitations en attente, par identifiant invité.
	invites: { [number]: Invite },
	lootMode: LootMode,
}

-- Curseur du butin en « tour à tour » : nombre de distributions déjà faites.
export type LootState = { cursor: number }

local Party = {}

local LOOT_MODES: { [string]: boolean } = {
	free = true,
	roundRobin = true,
	leaderChoice = true,
}

-- Un identifiant joueur est un entier strictement positif et fini.
local function isUserId(value: any): boolean
	return type(value) == "number"
		and value > 0
		and value < math.huge
		and math.floor(value) == value
end

-- Un instant doit être un nombre fini, sinon les délais d'invitation n'ont plus de sens.
local function isTime(value: any): boolean
	return type(value) == "number" and value == value and math.abs(value) < math.huge
end

local function isParty(value: any): boolean
	return type(value) == "table"
		and isUserId(value.leaderId)
		and type(value.members) == "table"
		and type(value.invites) == "table"
end

local function indexOf(list: { number }, value: number): number?
	for index, item in list do
		if item == value then
			return index
		end
	end
	return nil
end

local function countInvites(invites: { [number]: Invite }): number
	local count = 0
	for _ in invites do
		count += 1
	end
	return count
end

-- Copie de travail : toutes les opérations modifient cette copie, jamais l'état reçu.
local function copy(party: Party): Party
	return {
		leaderId = party.leaderId,
		members = table.clone(party.members),
		invites = table.clone(party.invites),
		lootMode = party.lootMode,
	}
end

-- Copie sans les invitations périmées. Une invitation expire dès que `ttlSeconds` sont écoulées :
-- à exactement 60 s elle n'est déjà plus valable, ce qui évite qu'elle reste acceptable indéfiniment.
local function pruned(party: Party, now: number): Party
	local next = copy(party)
	for targetId, invite in next.invites do
		if now - invite.sentAt >= SocialConfig.invite.ttlSeconds then
			next.invites[targetId] = nil
		end
	end
	return next
end

-- Nouveau groupe dont `leaderId` est le seul membre et le chef. Le butin est « libre » par défaut.
function Party.new(leaderId: number): (boolean, Party | string)
	if not isUserId(leaderId) then
		return false, "identifiant de chef invalide"
	end
	return true,
		{
			leaderId = leaderId,
			members = { leaderId },
			invites = {},
			lootMode = "free",
		}
end

function Party.size(party: Party): number
	return #party.members
end

-- Un groupe sans membre est dissous : il ne peut plus rien faire et doit être jeté par l'appelant.
function Party.isDissolved(party: Party): boolean
	return #party.members == 0
end

function Party.isMember(party: Party, userId: number): boolean
	return indexOf(party.members, userId) ~= nil
end

-- Le groupe est plein dès que les membres et les invitations en attente atteignent la taille maximale :
-- sinon, plusieurs invitations pourraient être acceptées au-delà de la limite.
function Party.isFull(party: Party): boolean
	return #party.members + countInvites(party.invites) >= SocialConfig.party.maxSize
end

-- Invitation d'un joueur par `inviterId`. `targetInOtherGroup` est fourni par le service, qui seul
-- connaît les autres groupes : le module ne peut pas le savoir seul.
function Party.invite(
	party: Party,
	inviterId: number,
	targetId: number,
	now: number,
	targetInOtherGroup: boolean?
): (boolean, Party | string)
	if not isParty(party) or not isTime(now) then
		return false, "groupe ou instant invalide"
	end
	if not isUserId(inviterId) or not isUserId(targetId) then
		return false, "identifiant invalide"
	end
	if inviterId == targetId then
		return false, "impossible de s'inviter soi-même"
	end
	if #party.members == 0 then
		return false, "groupe dissous"
	end
	if indexOf(party.members, inviterId) == nil then
		return false, "l'invitant n'est pas dans le groupe"
	end
	if inviterId ~= party.leaderId and not SocialConfig.party.membersCanInvite then
		return false, "seul le chef peut inviter"
	end

	local next = pruned(party, now)
	if indexOf(next.members, targetId) ~= nil then
		return false, "déjà dans ce groupe"
	end
	if targetInOtherGroup == true then
		return false, "déjà dans un autre groupe"
	end
	if next.invites[targetId] ~= nil then
		return false, "invitation déjà en attente"
	end
	if Party.isFull(next) then
		return false, "groupe complet"
	end

	next.invites[targetId] = { fromId = inviterId, sentAt = now }
	return true, next
end

-- Acceptation d'une invitation encore valable. Une invitation expirée est simplement refusée.
function Party.accept(party: Party, targetId: number, now: number): (boolean, Party | string)
	if not isParty(party) or not isTime(now) or not isUserId(targetId) then
		return false, "paramètres invalides"
	end
	local next = pruned(party, now)
	if next.invites[targetId] == nil then
		return false, "aucune invitation valable"
	end
	if #next.members >= SocialConfig.party.maxSize then
		return false, "groupe complet"
	end
	next.invites[targetId] = nil
	table.insert(next.members, targetId)
	return true, next
end

function Party.decline(party: Party, targetId: number, now: number): (boolean, Party | string)
	if not isParty(party) or not isTime(now) or not isUserId(targetId) then
		return false, "paramètres invalides"
	end
	local next = pruned(party, now)
	if next.invites[targetId] == nil then
		return false, "aucune invitation valable"
	end
	next.invites[targetId] = nil
	return true, next
end

-- Un membre quitte le groupe. Si c'était le chef, le plus ancien membre restant prend sa place.
-- Quand le dernier membre part, le groupe est dissous et ses invitations sont annulées.
function Party.leave(party: Party, memberId: number, now: number): (boolean, Party | string)
	if not isParty(party) or not isTime(now) or not isUserId(memberId) then
		return false, "paramètres invalides"
	end
	local index = indexOf(party.members, memberId)
	if index == nil then
		return false, "n'est pas dans le groupe"
	end
	local next = pruned(party, now)
	table.remove(next.members, index)
	if #next.members == 0 then
		next.invites = {}
	elseif memberId == party.leaderId then
		next.leaderId = next.members[1]
	end
	return true, next
end

-- Exclusion d'un membre par le chef. Le chef ne peut pas s'exclure lui-même : il quitte le groupe.
function Party.kick(
	party: Party,
	kickerId: number,
	targetId: number,
	now: number
): (boolean, Party | string)
	if
		not isParty(party)
		or not isTime(now)
		or not isUserId(kickerId)
		or not isUserId(targetId)
	then
		return false, "paramètres invalides"
	end
	if kickerId ~= party.leaderId then
		return false, "seul le chef peut exclure"
	end
	if kickerId == targetId then
		return false, "le chef ne peut pas s'exclure lui-même"
	end
	local index = indexOf(party.members, targetId)
	if index == nil then
		return false, "n'est pas dans le groupe"
	end
	local next = pruned(party, now)
	table.remove(next.members, index)
	return true, next
end

-- Transfert de la direction du groupe à un membre. L'ordre d'arrivée des membres ne change pas.
function Party.promote(
	party: Party,
	leaderId: number,
	targetId: number,
	now: number
): (boolean, Party | string)
	if
		not isParty(party)
		or not isTime(now)
		or not isUserId(leaderId)
		or not isUserId(targetId)
	then
		return false, "paramètres invalides"
	end
	if leaderId ~= party.leaderId then
		return false, "seul le chef peut transmettre la direction"
	end
	if leaderId == targetId then
		return false, "déjà chef du groupe"
	end
	if indexOf(party.members, targetId) == nil then
		return false, "n'est pas dans le groupe"
	end
	local next = pruned(party, now)
	next.leaderId = targetId
	return true, next
end

-- Changement du mode de butin, réservé au chef.
function Party.setLootMode(party: Party, leaderId: number, mode: string): (boolean, Party | string)
	if not isParty(party) or not isUserId(leaderId) then
		return false, "paramètres invalides"
	end
	if leaderId ~= party.leaderId then
		return false, "seul le chef peut changer le butin"
	end
	if LOOT_MODES[mode] ~= true then
		return false, "mode de butin inconnu"
	end
	local next = copy(party)
	next.lootMode = mode :: LootMode
	return true, next
end

-- Part d'XP de chaque membre éligible pour un monstre tué par `killerId`.
-- Éligibles : le tueur, et les membres à `shareRadius` studs au plus (`distances[membre]`, en studs).
-- Chaque éligible reçoit l'XP du monstre multipliée par (1 + bonus), le bonus croissant de
-- `groupBonusPerMember` par éligible supplémentaire et plafonné à `groupBonusCap`. L'XP n'est pas
-- divisée entre les membres : le bonus de groupe serait absorbé par la division. Sans bonus, un
-- joueur n'obtient donc jamais moins que son XP solo. Un tueur hors groupe reçoit l'XP solo.
function Party.xpShare(
	party: Party,
	killerId: number,
	xp: number,
	distances: { [number]: number }
): { [number]: number }
	local shares: { [number]: number } = {}
	if not isUserId(killerId) or type(xp) ~= "number" or xp ~= xp or xp < 0 or xp == math.huge then
		return shares
	end
	local amount = math.floor(xp)
	if not isParty(party) or indexOf(party.members, killerId) == nil then
		shares[killerId] = amount
		return shares
	end

	local eligible: { number } = { killerId }
	for _, memberId in party.members do
		if memberId ~= killerId then
			local distance = type(distances) == "table" and distances[memberId] or nil
			if
				type(distance) == "number"
				and distance == distance
				and distance <= SocialConfig.party.shareRadius
			then
				table.insert(eligible, memberId)
			end
		end
	end

	local bonus = math.min(
		SocialConfig.party.groupBonusCap,
		SocialConfig.party.groupBonusPerMember * (#eligible - 1)
	)
	-- Le petit epsilon compense les erreurs d'arrondi flottant (ex. 10 × 1,2 = 11,999… au lieu de 12).
	local each = math.floor(amount * (1 + bonus) + 1e-9)
	for _, memberId in eligible do
		shares[memberId] = each
	end
	return shares
end

-- Destinataire du prochain butin selon le mode, de façon déterministe.
--   free          : nil, le premier joueur qui ramasse prend l'objet.
--   roundRobin    : chaque membre à tour de rôle, dans l'ordre d'arrivée.
--   leaderChoice  : toujours le chef, qui décide ensuite.
-- Renvoie (destinataire ou nil, nouveau curseur). Le curseur d'origine n'est jamais modifié.
function Party.nextLooter(party: Party, lootState: LootState?): (number?, LootState)
	local cursor = 0
	if lootState ~= nil and type(lootState.cursor) == "number" and lootState.cursor >= 0 then
		cursor = math.floor(lootState.cursor)
	end
	if not isParty(party) or #party.members == 0 then
		return nil, { cursor = cursor }
	end

	if party.lootMode == "leaderChoice" then
		return party.leaderId, { cursor = cursor }
	end
	if party.lootMode == "roundRobin" then
		-- Le curseur compte les distributions passées : le modulo reste juste même si le groupe change.
		local looter = party.members[(cursor % #party.members) + 1]
		return looter, { cursor = cursor + 1 }
	end
	return nil, { cursor = cursor }
end

return Party
