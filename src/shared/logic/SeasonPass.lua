--!strict
-- Passe de saison : 90 jours, 50 paliers, XP de saison, piste gratuite et piste premium.
-- Logique pure : l'horloge (`now`, secondes Unix UTC) est toujours passée en paramètre.
--
-- Principes, pour rester équitable et sans pression punitive :
--  * l'XP gagnée ne se perd jamais, et un palier atteint reste réclamable jusqu'à la fin de la saison ;
--  * la piste premium se réclame aussi pour les paliers déjà atteints : acheter en milieu de saison ne fait
--    rien perdre ;
--  * les derniers jours de saison majorent l'XP gagnée (rattrapage doux) ;
--  * les récompenses ne sont que des écus et des cosmétiques, jamais de puissance de combat.
--
-- Sécurité de `claim` : passer `now` garantit que la saison de l'état est celle du moment. Sans `now`, l'appelant
-- doit avoir appelé `refresh` avant, sinon des récompenses d'une saison passée pourraient être réclamées.

local MonetisationData = if script ~= nil
	then require(script.Parent.Parent.data.MonetisationData)
	else (require :: any)("../data/MonetisationData")

export type SeasonState = {
	-- Identifiant de la saison en cours, "" avant le premier passage de `refresh`.
	seasonId: string,
	xp: number,
	-- Jour UTC (entier) auquel `dayXp` se rapporte ; le compteur repart à zéro chaque jour.
	day: number,
	dayXp: { [string]: number },
	claimedFree: { [number]: boolean },
	claimedPremium: { [number]: boolean },
}

export type Status = {
	seasonId: string,
	active: boolean,
	daysLeft: number,
	xp: number,
	tier: number,
	xpIntoTier: number,
	catchUpActive: boolean,
	freeClaimable: { number },
	premiumClaimable: { number },
}

local SECONDS_PER_DAY = 86400
-- Au-delà, une somme d'XP peut perdre en précision : on refuse les montants absurdes.
local MAX_XP_PER_CALL = 10000

local SeasonPass = {}

local season = MonetisationData.season

local function isFiniteNumber(value: any): boolean
	return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

local function isInteger(value: any): boolean
	return isFiniteNumber(value) and math.floor(value) == value
end

local function seasonLengthSeconds(): number
	return season.lengthDays * SECONDS_PER_DAY
end

-- Index de saison (0 pour la première) et bornes de la saison contenant `now`. nil avant le début.
local function seasonBounds(now: number): (number?, number?, number?)
	if not isFiniteNumber(now) or now < season.startUnix then
		return nil, nil, nil
	end
	local length = seasonLengthSeconds()
	local index = math.floor((now - season.startUnix) / length)
	local startTime = season.startUnix + index * length
	return index, startTime, startTime + length
end

function SeasonPass.empty(): SeasonState
	return {
		seasonId = "",
		xp = 0,
		day = -1,
		dayXp = {},
		claimedFree = {},
		claimedPremium = {},
	}
end

-- Identifiant de la saison en cours ("saison1", "saison2", ...), nil avant le début de la saison 1.
function SeasonPass.currentSeasonId(now: number): string?
	local index = seasonBounds(now)
	if index == nil then
		return nil
	end
	return "saison" .. tostring(math.floor(index) + 1)
end

-- Renvoie l'état rattaché à la saison du moment. Si la saison a changé, XP, paliers réclamés et compteurs
-- journaliers repartent de zéro. Avant le début de la saison 1, l'état est rendu tel quel.
function SeasonPass.refresh(state: SeasonState, now: number): SeasonState
	local seasonId = SeasonPass.currentSeasonId(now)
	if seasonId == nil or seasonId == state.seasonId then
		return state
	end
	local fresh = SeasonPass.empty()
	fresh.seasonId = seasonId
	return fresh
end

-- Palier atteint pour un XP donné, borné au nombre de paliers de la saison.
function SeasonPass.tierFromXp(xp: number): number
	local tier = math.floor(xp / season.xpPerTier)
	return math.clamp(tier, 0, season.tierCount)
end

-- Vrai pendant les derniers jours de la saison, où l'XP gagnée est majorée.
local function catchUpActive(now: number): boolean
	local _, _, endTime = seasonBounds(now)
	if endTime == nil then
		return false
	end
	return endTime - now <= season.catchUpDays * SECONDS_PER_DAY
end

-- Ajoute de l'XP de saison depuis une source (quest, kill, craft, explore).
-- Le plafond journalier de la source s'applique à l'XP brute, avant la majoration de rattrapage.
-- Renvoie (true, nouvel état, XP réellement gagnée) ou (false, raison). Une source au plafond rend (true, état, 0).
function SeasonPass.addXp(
	state: SeasonState,
	source: string,
	amount: number,
	now: number
): (boolean, SeasonState | string, number?)
	if not isFiniteNumber(now) then
		return false, "horloge invalide"
	end
	local cap = season.xpDailyCap[source]
	if cap == nil then
		return false, "source d'XP inconnue : " .. tostring(source)
	end
	if not isInteger(amount) or amount < 1 or amount > MAX_XP_PER_CALL then
		return false, "montant d'XP invalide : " .. tostring(amount)
	end

	local current = SeasonPass.refresh(state, now)
	if current.seasonId == "" then
		return false, "aucune saison en cours"
	end

	local day = math.floor(now / SECONDS_PER_DAY)
	local dayXp = if current.day == day then table.clone(current.dayXp) else {}
	local used = dayXp[source] or 0
	local allowed = math.min(amount, cap - used)
	if allowed <= 0 then
		local unchanged: SeasonState = {
			seasonId = current.seasonId,
			xp = current.xp,
			day = day,
			dayXp = dayXp,
			claimedFree = current.claimedFree,
			claimedPremium = current.claimedPremium,
		}
		return true, unchanged, 0
	end

	local gained = allowed
	if catchUpActive(now) then
		gained = math.floor(allowed * season.catchUpPercent / 100)
	end
	dayXp[source] = used + allowed

	local newState: SeasonState = {
		seasonId = current.seasonId,
		xp = current.xp + gained,
		day = day,
		dayXp = dayXp,
		claimedFree = current.claimedFree,
		claimedPremium = current.claimedPremium,
	}
	return true, newState, gained
end

-- Récompense d'un palier pour une piste : le palier exact prime, sinon la récompense de base de la piste.
function SeasonPass.rewardFor(
	track: string,
	tier: number
): { kind: string, amount: number?, id: string? }?
	local trackData = (season.tracks :: any)[track]
	if trackData == nil then
		return nil
	end
	return trackData.milestones[tier] or trackData.everyTier
end

-- Réclame la récompense d'un palier. Renvoie (true, nouvel état, récompense) ou (false, raison).
-- La piste premium exige `hasPremium` ; un palier déjà atteint reste réclamable à tout moment de la saison.
function SeasonPass.claim(
	state: SeasonState,
	tier: number,
	track: string,
	hasPremium: boolean,
	now: number?
): (boolean, SeasonState | string, any?)
	local current = state
	if now ~= nil then
		current = SeasonPass.refresh(state, now)
	end
	if current.seasonId == "" then
		return false, "aucune saison en cours"
	end
	if track ~= "free" and track ~= "premium" then
		return false, "piste inconnue : " .. tostring(track)
	end
	if not isInteger(tier) or tier < 1 or tier > season.tierCount then
		return false, "palier invalide : " .. tostring(tier)
	end
	if tier > SeasonPass.tierFromXp(current.xp) then
		return false, "palier non atteint"
	end
	if track == "premium" and hasPremium ~= true then
		return false, "piste premium non achetée"
	end

	local claimed = if track == "free" then current.claimedFree else current.claimedPremium
	if claimed[tier] == true then
		return false, "récompense déjà réclamée"
	end
	local reward = SeasonPass.rewardFor(track, tier)
	if reward == nil then
		return false, "aucune récompense pour ce palier"
	end

	local nextClaimed = table.clone(claimed)
	nextClaimed[tier] = true
	local newState: SeasonState = {
		seasonId = current.seasonId,
		xp = current.xp,
		day = current.day,
		dayXp = current.dayXp,
		claimedFree = if track == "free" then nextClaimed else current.claimedFree,
		claimedPremium = if track == "premium" then nextClaimed else current.claimedPremium,
	}
	return true, newState, reward
end

-- Résumé de la saison pour l'interface. Ne modifie pas l'état.
-- `freeClaimable` et `premiumClaimable` listent les paliers atteints non encore réclamés.
function SeasonPass.status(state: SeasonState, now: number, hasPremium: boolean?): Status
	local current = SeasonPass.refresh(state, now)
	local index, _, endTime = seasonBounds(now)
	local active = index ~= nil and current.seasonId ~= ""
	local tier = SeasonPass.tierFromXp(current.xp)

	local freeClaimable: { number } = {}
	local premiumClaimable: { number } = {}
	for reached = 1, tier do
		if current.claimedFree[reached] ~= true then
			table.insert(freeClaimable, reached)
		end
		if hasPremium == true and current.claimedPremium[reached] ~= true then
			table.insert(premiumClaimable, reached)
		end
	end

	local daysLeft = 0
	if endTime ~= nil then
		daysLeft = math.ceil((endTime - now) / SECONDS_PER_DAY)
	end

	return {
		seasonId = current.seasonId,
		active = active,
		daysLeft = daysLeft,
		xp = current.xp,
		tier = tier,
		xpIntoTier = current.xp - tier * season.xpPerTier,
		catchUpActive = active and catchUpActive(now),
		freeClaimable = freeClaimable,
		premiumClaimable = premiumClaimable,
	}
end

return SeasonPass
