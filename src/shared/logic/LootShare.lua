--!strict
-- Partage du butin de boss (logique pure, déterministe). Trois modes :
--   chacun : chaque participant éligible reçoit SON exemplaire de chaque objet : rien à voler, donc aucune réserve ;
--   tour   : les objets vont à tour de rôle aux éligibles, dans l'ordre croissant des identifiants ;
--   chef   : le chef de groupe désigne le destinataire de chaque objet parmi les éligibles.
-- Éligibilité : au moins 5 % des dégâts infligés au boss, ou au moins un soin / soutien : un soigneur
-- qui n'a pas frappé ne doit pas rester sans butin. Anti-vol : en mode tour ou chef, un objet attribué
-- est RÉSERVÉ 30 s à son destinataire ; passé ce délai, il n'est plus protégé.
-- Horloge (`state.now`, en secondes) et graine sont injectées : aucun appel au temps réel ici.

local LootShare = {}

export type Participant = { userId: number, damage: number, support: number }
export type Drop = { id: string }
export type Reservation = { userId: number, untilTime: number }
export type State = {
	now: number?,
	turn: number?,
	choices: { [string]: number }?,
	reservations: { [string]: Reservation }?,
}
export type Assignment = {
	dropId: string,
	userId: number?,
	status: string,
	reservedUntil: number?,
}

LootShare.MODES = { "chacun", "tour", "chef" }
-- Part minimale des dégâts du boss pour être éligible (5 %) et nombre minimal de soins / soutiens.
LootShare.MIN_DAMAGE_SHARE = 0.05
LootShare.MIN_SUPPORT = 1
-- Durée pendant laquelle un objet attribué n'est réservé qu'à son destinataire (anti-vol).
LootShare.RESERVATION_SECONDS = 30

-- Statuts d'une attribution :
--   attribue       : l'objet est donné à `userId` ;
--   en_attente     : mode chef sans choix valide, l'objet attend la décision du chef ;
--   aucun_eligible : personne n'a droit à l'objet.
local ATTRIBUTED = "attribue"
local PENDING = "en_attente"
local NOBODY = "aucun_eligible"

local function isMode(mode: string): boolean
	for _, known in LootShare.MODES do
		if known == mode then
			return true
		end
	end
	return false
end

-- Vérifie les entrées : dégâts et soutiens finis et positifs, identifiants uniques, objets uniques.
local function validate(drops: { Drop }, participants: { Participant })
	local seenDrops: { [string]: boolean } = {}
	for _, drop in drops do
		if seenDrops[drop.id] then
			error(`partage : objet en double « {drop.id} »`, 0)
		end
		seenDrops[drop.id] = true
	end
	local seenUsers: { [number]: boolean } = {}
	for _, participant in participants do
		if seenUsers[participant.userId] then
			error(`partage : participant en double {participant.userId}`, 0)
		end
		seenUsers[participant.userId] = true
		local damage, support = participant.damage, participant.support
		if damage < 0 or damage ~= damage or damage == math.huge then
			error(`partage : dégâts invalides pour {participant.userId}`, 0)
		end
		if support < 0 or support ~= support or support == math.huge then
			error(`partage : soutien invalide pour {participant.userId}`, 0)
		end
	end
end

-- Éligibilité : au moins 5 % des dégâts du boss (et des dégâts réels), ou au moins un soin / soutien.
function LootShare.isEligible(participant: Participant, totalDamage: number): boolean
	if participant.support >= LootShare.MIN_SUPPORT then
		return true
	end
	return totalDamage > 0
		and participant.damage > 0
		and participant.damage >= LootShare.MIN_DAMAGE_SHARE * totalDamage
end

-- Identifiants des éligibles, triés : le résultat ne dépend pas de l'ordre de la liste reçue.
local function eligibleIds(participants: { Participant }): { number }
	local total = 0
	for _, participant in participants do
		total += participant.damage
	end
	local ids = {}
	for _, participant in participants do
		if LootShare.isEligible(participant, total) then
			table.insert(ids, participant.userId)
		end
	end
	table.sort(ids)
	return ids
end

-- Copie des réservations encore actives à `now` (les expirées sont retirées de l'état suivant).
local function activeReservations(
	reservations: { [string]: Reservation }?,
	now: number
): { [string]: Reservation }
	local active: { [string]: Reservation } = {}
	local known: { [string]: Reservation } = reservations or {}
	for dropId, reservation in known do
		if now < reservation.untilTime then
			active[dropId] = reservation
		end
	end
	return active
end

-- Partage des objets `drops` entre `participants` selon `mode`. Renvoie les attributions (une par objet,
-- ou une par couple objet/éligible en mode chacun) et l'état suivant. Ne modifie aucune entrée.
function LootShare.assign(
	drops: { Drop },
	participants: { Participant },
	mode: string,
	state: State?,
	seed: number
): ({ Assignment }, State)
	if not isMode(mode) then
		error(`partage : mode inconnu « {mode} »`, 0)
	end
	validate(drops, participants)
	local current: State = state or {}
	local now = current.now or 0
	local eligible = eligibleIds(participants)
	local isEligibleId: { [number]: boolean } = {}
	for _, userId in eligible do
		isEligibleId[userId] = true
	end

	local reservations = activeReservations(current.reservations, now)
	local choices: { [string]: number } = table.clone(current.choices or {})
	local assignments: { Assignment } = {}
	local turn = current.turn or 0

	-- Attribution avec réserve anti-vol : seul ce destinataire peut prendre l'objet pendant 30 s.
	local function give(dropId: string, userId: number)
		local untilTime = now + LootShare.RESERVATION_SECONDS
		table.insert(assignments, {
			dropId = dropId,
			userId = userId,
			status = ATTRIBUTED,
			reservedUntil = untilTime,
		})
		reservations[dropId] = { userId = userId, untilTime = untilTime }
	end

	if #eligible == 0 then
		for _, drop in drops do
			table.insert(assignments, { dropId = drop.id, status = NOBODY })
		end
	elseif mode == "chacun" then
		-- Chacun pour soi : une copie par éligible, donc pas de réserve (personne n'a rien à voler).
		for _, drop in drops do
			for _, userId in eligible do
				table.insert(
					assignments,
					{ dropId = drop.id, userId = userId, status = ATTRIBUTED }
				)
			end
		end
	elseif mode == "tour" then
		-- Le tour part de l'index mémorisé ; à défaut, la graine choisit le premier éligible.
		local count = #eligible
		local start = turn % count
		if current.turn == nil then
			start = math.floor(seed) % count
		end
		for index, drop in drops do
			local position = (start + index - 1) % count
			give(drop.id, eligible[position + 1])
		end
		turn = (start + #drops) % count
	else
		-- Chef : son choix doit désigner un éligible ; sinon l'objet attend sa décision.
		for _, drop in drops do
			local chosen = choices[drop.id]
			if chosen ~= nil and isEligibleId[chosen] then
				give(drop.id, chosen)
				choices[drop.id] = nil
			else
				table.insert(assignments, { dropId = drop.id, status = PENDING })
			end
		end
	end

	local nextState: State = {
		now = now,
		turn = if mode == "tour" then turn else current.turn,
		choices = choices,
		reservations = reservations,
	}
	return assignments, nextState
end

-- Un objet réservé ne peut être pris que par son destinataire tant que la réserve court.
function LootShare.canClaim(state: State, dropId: string, userId: number): boolean
	local reservation = (state.reservations or {})[dropId]
	if reservation == nil then
		return true
	end
	if (state.now or 0) >= reservation.untilTime then
		return true
	end
	return reservation.userId == userId
end

return LootShare
