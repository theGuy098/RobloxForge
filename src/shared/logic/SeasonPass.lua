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

-- Forme stockée dans le profil (champ `season`, voir DataSchema) : une table aux clés textuelles, car une
-- sauvegarde JSON ne connaît pas les clés numériques. Les paliers réclamés sont donc indexés par "5", "25"...
export type SavedSeason = {
	seasonId: string,
	xp: number,
	day: number,
	dayXp: { [string]: number },
	claimedFree: { [string]: boolean },
	claimedPremium: { [string]: boolean },
}

-- Bornes des valeurs relues depuis le profil : une sauvegarde hors de ces bornes est corrompue ou forgée.
-- Elles reprennent les bornes de DataSchema (compteurs à 1 000 000 000, jours à 10 000 000).
local MAX_STORED_COUNTER = 1000000000
local MAX_STORED_DAY = 10000000
local MAX_SEASON_ID_LENGTH = 64

local function claimedToText(claimed: { [number]: boolean }): { [string]: boolean }
	local text: { [string]: boolean } = {}
	for tier, value in claimed do
		if value == true then
			text[tostring(tier)] = true
		end
	end
	return text
end

-- Convertit l'état en table prête pour le profil. Ne modifie pas `state` et ne partage aucune table avec lui.
function SeasonPass.serialize(state: SeasonState): SavedSeason
	return {
		seasonId = state.seasonId,
		xp = state.xp,
		day = state.day,
		dayXp = table.clone(state.dayXp),
		claimedFree = claimedToText(state.claimedFree),
		claimedPremium = claimedToText(state.claimedPremium),
	}
end

-- Vrai pour "" (aucune saison) ou une saison au format « saisonN ».
local function isSeasonIdText(value: any): boolean
	return type(value) == "string"
		and #value <= MAX_SEASON_ID_LENGTH
		and (value == "" or string.match(value, "^saison%d+$") ~= nil)
end

-- Relit les compteurs journaliers. Une source retirée du catalogue est écartée, pas une erreur.
local function readDayXp(saved: any): { [string]: number }?
	if type(saved) ~= "table" then
		return nil
	end
	local dayXp: { [string]: number } = {}
	for source, value in saved do
		if type(source) ~= "string" then
			return nil
		end
		local cap = season.xpDailyCap[source]
		if cap ~= nil then
			-- Un compteur journalier ne peut dépasser le plafond de sa source : au-delà, la sauvegarde est forgée.
			if not isInteger(value) or value < 0 or value > cap then
				return nil
			end
			dayXp[source] = value
		end
	end
	return dayXp
end

-- Relit une liste de paliers réclamés. Seule la forme canonique d'un entier est acceptée ("5", pas "05" ni
-- "5.0") : deux clés pour un même palier fausseraient la réclamation. Un palier hors catalogue est écarté.
local function readClaimed(saved: any): { [number]: boolean }?
	if type(saved) ~= "table" then
		return nil
	end
	local claimed: { [number]: boolean } = {}
	for key, value in saved do
		local tier = if type(key) == "string" then tonumber(key) else nil
		if tier == nil or not isInteger(tier) or tostring(tier) ~= key or value ~= true then
			return nil
		end
		if tier >= 1 and tier <= season.tierCount then
			claimed[tier] = true
		end
	end
	return claimed
end

-- Relit la table du profil. Renvoie nil si un champ est mal formé. L'appelant ne doit alors PAS remplacer la
-- saison par une saison vide : ce serait effacer silencieusement des paliers déjà réclamés.
function SeasonPass.deserialize(saved: any): SeasonState?
	if type(saved) ~= "table" then
		return nil
	end
	if
		not isSeasonIdText(saved.seasonId)
		or not isInteger(saved.xp)
		or saved.xp < 0
		or saved.xp > MAX_STORED_COUNTER
		or not isInteger(saved.day)
		or saved.day < -1
		or saved.day > MAX_STORED_DAY
	then
		return nil
	end

	local dayXp = readDayXp(saved.dayXp)
	local claimedFree = readClaimed(saved.claimedFree)
	local claimedPremium = readClaimed(saved.claimedPremium)
	if dayXp == nil or claimedFree == nil or claimedPremium == nil then
		return nil
	end

	return {
		seasonId = saved.seasonId,
		xp = saved.xp,
		day = saved.day,
		dayXp = dayXp,
		claimedFree = claimedFree,
		claimedPremium = claimedPremium,
	}
end

return SeasonPass
