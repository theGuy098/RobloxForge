--!strict
-- Enchaînement pur des trois récompenses du joueur : quotidienne, succès et réputation.
-- Aucun service Roblox ici, et aucun profil n'est modifié : chaque fonction renvoie l'état suivant et ce
-- qui doit être accordé. RewardService applique ensuite les écus, les matériaux et la sauvegarde.
-- L'horloge (secondes UTC, comme os.time) et les données de réputation sont toujours passées en paramètre.

-- Chargement d'un module voisin, dans Roblox comme dans les tests Lune (même motif que MainQuest).
local function load(group: string, name: string): any
	if game ~= nil then
		return (require :: any)((script :: any).Parent.Parent[group][name])
	end
	return (require :: any)("../" .. group .. "/" .. name)
end

local DailyReward = load("logic", "DailyReward")
local Reputation = load("logic", "Reputation")

export type DailyState = { lastClaimDay: number, streak: number }
export type Reward = { ecus: number, materials: { [string]: number } }

export type ClaimOutcome = {
	ok: boolean,
	-- Raison du refus : "alreadyClaimed", "clockBackwards" ou "invalidTime". Nil si la réclamation réussit.
	reason: string?,
	-- Récompense accordée (nil en cas de refus).
	reward: Reward?,
	-- Nouvel état quotidien à enregistrer. Identique à l'état reçu en cas de refus.
	state: DailyState,
	streak: number,
	secondsUntilNext: number,
}

export type Snapshot = {
	claimable: boolean,
	secondsUntilNext: number,
	streak: number,
	lastClaimDay: number,
	-- Ce que la prochaine réclamation donnerait. Nil si elle n'est pas possible maintenant.
	reward: Reward?,
}

export type Unlock = { id: string, tier: string, ecus: number, title: string?, cosmetic: string? }

export type AchievementGrant = {
	ecus: number,
	titles: { string },
	cosmetics: { string },
}

export type ReputationOutcome = {
	-- Nouvel état de réputation (l'état reçu n'est jamais modifié).
	state: any,
	-- Points réellement gagnés (0 si refusé ou plafonné).
	applied: number,
	-- Raison du refus, nil si un gain a été accordé.
	reason: string?,
	rankBefore: string,
	rankAfter: string,
	rankUp: boolean,
}

local RewardFlow = {}

-- Réclamation quotidienne. Ne modifie pas `state` : le nouvel état est dans le résultat.
-- Une seule réclamation par jour UTC ; le minuit UTC est la frontière, pas 24 h après la dernière réclamation.
function RewardFlow.claimDaily(state: DailyState, now: number, rewards: { Reward }?): ClaimOutcome
	local reward, newState, info = DailyReward.claim(state, now, rewards)
	local ok = info.status == "claimed"
	local reason: string? = nil
	if not ok then
		reason = info.status
	end
	return {
		ok = ok,
		reason = reason,
		reward = reward,
		state = newState,
		streak = info.streak,
		secondsUntilNext = info.secondsUntilNext,
	}
end

-- Vue de la récompense quotidienne pour le client : disponibilité, délai, série et aperçu de la récompense.
-- L'aperçu vient du même calcul que la réclamation, donc il ne peut pas annoncer autre chose que ce qui sera donné.
function RewardFlow.snapshot(state: DailyState, now: number, rewards: { Reward }?): Snapshot
	local status = DailyReward.status(state, now)
	local preview = DailyReward.claim(state, now, rewards)
	return {
		claimable = status.claimable,
		secondsUntilNext = status.secondsUntilNext,
		streak = state.streak,
		lastClaimDay = state.lastClaimDay,
		reward = preview,
	}
end

-- Total des écus et liste des titres et cosmétiques des paliers franchis.
-- Un titre ou un cosmétique n'existe que sur le dernier palier d'un succès : Achievements le garantit déjà.
function RewardFlow.achievementGrant(unlocks: { Unlock }): AchievementGrant
	local grant: AchievementGrant = { ecus = 0, titles = {}, cosmetics = {} }
	for _, unlock in unlocks do
		grant.ecus += unlock.ecus
		if unlock.title ~= nil then
			table.insert(grant.titles, unlock.title)
		end
		if unlock.cosmetic ~= nil then
			table.insert(grant.cosmetics, unlock.cosmetic)
		end
	end
	return grant
end

-- Gain de réputation dans une ville, avec le rang avant et après. Les plafonds journaliers et le maximum
-- de points sont ceux de `data` (ReputationData) ; le calcul vit dans shared/logic/Reputation.
function RewardFlow.reputationGain(
	data: any,
	state: any,
	cityId: string,
	source: string,
	now: number
): ReputationOutcome
	local before = Reputation.points(state, cityId)
	local rankBefore = Reputation.rank(data, before).id
	local newState, applied, reason = Reputation.gain(data, state, cityId, source, now)
	local after = Reputation.points(newState, cityId)
	local rankAfter = Reputation.rank(data, after).id
	return {
		state = newState,
		applied = applied,
		reason = reason,
		rankBefore = rankBefore,
		rankAfter = rankAfter,
		rankUp = after > before and rankAfter ~= rankBefore,
	}
end

-- Plafond d'un stock de consommables : la même borne que le profil (DataSchema.LIMITS.counter), pour qu'une
-- récompense ne puisse jamais faire dépasser au profil une valeur qu'il refuserait à la validation.
RewardFlow.MAX_STOCK = 1000000000

-- Ajoute les consommables d'une récompense à un stock. Renvoie un NOUVEAU stock (l'entrée n'est pas modifiée)
-- et la liste des identifiants refusés : inconnus, ou quantité qui n'est pas un entier entre 1 et MAX_STOCK.
-- Un stock absent se lit comme vide. Un refus n'efface rien : le reste de la récompense est tout de même accordé.
function RewardFlow.creditConsumables(
	stock: { [string]: number }?,
	grants: { [string]: number },
	known: { [string]: boolean }
): ({ [string]: number }, { string }, { [string]: number })
	local cut: { [string]: number } = {}
	-- Copie superficielle : les valeurs sont des nombres, le stock reçu reste donc intact.
	local result: { [string]: number } = table.clone(stock or {})
	local refused: { string } = {}
	for id, count in grants do
		-- NaN ne vaut pas lui-même : le test `count == count` l'écarte avec l'infini et les fractions.
		local valid = type(count) == "number"
			and count == count
			and count >= 1
			and count <= RewardFlow.MAX_STOCK
			and math.floor(count) == count
		if known[id] ~= true or not valid then
			table.insert(refused, id)
		else
			local wanted = (result[id] or 0) + count
			result[id] = math.min(wanted, RewardFlow.MAX_STOCK)
			if wanted > RewardFlow.MAX_STOCK then
				cut[id] = wanted - RewardFlow.MAX_STOCK
			end
		end
	end
	return result, refused, cut
end

return RewardFlow
