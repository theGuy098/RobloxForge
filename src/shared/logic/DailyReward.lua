--!strict
-- Récompense quotidienne, sans punition. Logique pure : l'heure (secondes UTC) est passée en
-- paramètre, et la table de récompenses peut être injectée.
--
-- Règles :
-- - un jour = un jour UTC entier ; une seule réclamation par jour ;
-- - réclamer le lendemain de la dernière réclamation prolonge la série d'un cran ;
-- - manquer un ou plusieurs jours ne remet PAS la série à zéro : elle recule seulement d'un cran (min 1) ;
-- - les récompenses forment un cycle de 7 jours, qui recommence ensuite ;
-- - une horloge qui recule (ou invalide) est refusée sans rien modifier.

export type Reward = {
	ecus: number,
	materials: { [string]: number },
}

export type State = {
	-- Jour UTC (entier) de la dernière réclamation ; -1 si le joueur n'a jamais réclamé.
	lastClaimDay: number,
	-- Position dans la série (0 avant la première réclamation).
	streak: number,
}

export type Status = "claimed" | "alreadyClaimed" | "clockBackwards" | "invalidTime"

export type Info = {
	status: Status,
	day: number,
	streak: number,
	-- Position dans le cycle de récompenses (1 à la longueur du cycle).
	cycleDay: number,
	-- Secondes avant la prochaine réclamation possible (0 si déjà disponible).
	secondsUntilNext: number,
}

local SECONDS_PER_DAY = 86400
local NEVER_CLAIMED = -1

-- Exemple de récompenses. Les identifiants de matériaux existent dans shared/data/MaterialCatalog.
local DEFAULT_REWARDS: { Reward } = {
	{ ecus = 100, materials = {} },
	{ ecus = 150, materials = { bois_bois_de_chene_des_rives = 3 } },
	{ ecus = 200, materials = {} },
	{ ecus = 250, materials = { planche_planche_de_chene_des_rives = 2 } },
	{ ecus = 300, materials = {} },
	{ ecus = 400, materials = { bois_bois_de_chene_des_rives = 5 } },
	{ ecus = 600, materials = { planche_planche_de_chene_des_rives = 4 } },
}

local DailyReward = {
	SECONDS_PER_DAY = SECONDS_PER_DAY,
	DEFAULT_REWARDS = DEFAULT_REWARDS,
}

local function isWholeNumber(value: any): boolean
	return type(value) == "number"
		and value == math.floor(value)
		and value > -math.huge
		and value < math.huge
end

local function isValidNow(now: any): boolean
	return type(now) == "number" and now >= 0 and now < math.huge
end

-- Ramène un état quelconque (sauvegarde ancienne ou altérée) à une forme valide.
local function sanitize(state: any): State
	local lastClaimDay = NEVER_CLAIMED
	local streak = 0
	if type(state) == "table" then
		if isWholeNumber(state.lastClaimDay) and state.lastClaimDay >= 0 then
			lastClaimDay = state.lastClaimDay
		end
		if isWholeNumber(state.streak) and state.streak >= 1 and lastClaimDay >= 0 then
			streak = state.streak
		end
	end
	return { lastClaimDay = lastClaimDay, streak = streak }
end

local function dayOf(now: number): number
	return math.floor(now / SECONDS_PER_DAY)
end

-- Position (1 à #rewards) dans le cycle pour une série donnée.
local function cycleDayOf(streak: number, cycleLength: number): number
	return ((math.max(streak, 1) - 1) % cycleLength) + 1
end

local function usableRewards(rewards: { Reward }?): { Reward }
	if rewards == nil or #rewards == 0 then
		return DEFAULT_REWARDS
	end
	return rewards
end

local function copyReward(reward: Reward): Reward
	return { ecus = reward.ecus, materials = table.clone(reward.materials) }
end

-- Renvoie (récompense ou nil, nouvel état, infos). L'état d'entrée n'est jamais modifié.
function DailyReward.claim(state: State, now: number, rewards: { Reward }?): (Reward?, State, Info)
	local current = sanitize(state)
	local cycle = usableRewards(rewards)

	if not isValidNow(now) then
		return nil,
			current,
			{
				status = "invalidTime",
				day = -1,
				streak = current.streak,
				cycleDay = cycleDayOf(current.streak + 1, #cycle),
				secondsUntilNext = 0,
			}
	end

	local today = dayOf(now)
	local secondsToTomorrow = (today + 1) * SECONDS_PER_DAY - now

	if current.lastClaimDay >= 0 and today < current.lastClaimDay then
		return nil,
			current,
			{
				status = "clockBackwards",
				day = today,
				streak = current.streak,
				cycleDay = cycleDayOf(current.streak + 1, #cycle),
				secondsUntilNext = math.max(0, (current.lastClaimDay + 1) * SECONDS_PER_DAY - now),
			}
	end

	if today == current.lastClaimDay then
		return nil,
			current,
			{
				status = "alreadyClaimed",
				day = today,
				streak = current.streak,
				cycleDay = cycleDayOf(current.streak, #cycle),
				secondsUntilNext = secondsToTomorrow,
			}
	end

	-- Nouvelle réclamation. Première fois : série à 1. Jour suivant : +1. Jours manqués : un cran en moins.
	local newStreak
	if current.lastClaimDay == NEVER_CLAIMED then
		newStreak = 1
	elseif today == current.lastClaimDay + 1 then
		newStreak = current.streak + 1
	else
		newStreak = math.max(1, current.streak - 1)
	end

	local newState: State = { lastClaimDay = today, streak = newStreak }
	local cycleDay = cycleDayOf(newStreak, #cycle)
	return copyReward(cycle[cycleDay]),
		newState,
		{
			status = "claimed",
			day = today,
			streak = newStreak,
			cycleDay = cycleDay,
			secondsUntilNext = secondsToTomorrow,
		}
end

-- Indique si une réclamation est possible maintenant, et dans combien de secondes sinon.
function DailyReward.status(
	state: State,
	now: number
): { claimable: boolean, secondsUntilNext: number }
	local current = sanitize(state)
	if not isValidNow(now) then
		return { claimable = false, secondsUntilNext = 0 }
	end
	local today = dayOf(now)
	if current.lastClaimDay >= 0 and today <= current.lastClaimDay then
		-- Déjà réclamé aujourd'hui, ou horloge reculée : on attend la fin du dernier jour réclamé.
		local nextDayStart = (math.max(today, current.lastClaimDay) + 1) * SECONDS_PER_DAY
		return { claimable = false, secondsUntilNext = math.max(0, nextDayStart - now) }
	end
	return { claimable = true, secondsUntilNext = 0 }
end

-- État initial d'un nouveau joueur, à ajouter aux valeurs par défaut du profil.
function DailyReward.initialState(): State
	return { lastClaimDay = NEVER_CLAIMED, streak = 0 }
end

return DailyReward
