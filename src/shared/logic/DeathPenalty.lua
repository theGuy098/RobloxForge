--!strict
-- Pénalité de mort DOUCE (logique pure) : jamais de perte d'objet, jamais de perte de niveau.
-- Seuls des écus (plafonnés), un peu de durabilité et une dette d'XP sont concernés. Les morts
-- répétées dans un court laps de temps alourdissent légèrement la pénalité, jusqu'à un plafond.
-- Les écus perdus peuvent être récupérés sur une tombe pendant un temps limité.
-- Le temps, le nombre de morts récentes et la config sont fournis par l'appelant.

local DeathPenalty = {}

-- Valeurs par défaut, surchargeables par l'appelant. Les pourcentages sont des fractions (0,02 = 2 %),
-- sauf durabilityLossPct et durabilityLossPctCap qui sont en pourcentage de la durabilité maximum.
DeathPenalty.DEFAULT_CONFIG = {
	-- Écus perdus : 2 % de la bourse, sans jamais dépasser 5 % ni le plafond absolu.
	ecusPct = 0.02,
	ecusPctCap = 0.05,
	ecusCeiling = 2000,
	-- Zone de départ (niveau 5 et moins) : aucune perte d'écus, de durabilité ou d'XP.
	freeUntilLevel = 5,
	-- Niveau 10 et moins : la pénalité est divisée par deux.
	reducedUntilLevel = 10,
	reducedFactor = 0.5,
	-- Chaque mort récente ajoute 10 %, jusqu'à 4 morts récentes (+40 %) ; au-delà, rien ne grimpe.
	repeatStep = 0.1,
	repeatMaxDeaths = 4,
	-- Durabilité perdue par mort, en pourcentage de la durabilité maximum, et son plafond.
	durabilityLossPct = 5,
	durabilityLossPctCap = 10,
	-- Dette d'XP : 20 XP par niveau atteint, plafonnée. Elle se rembourse avant tout gain d'XP,
	-- sans jamais faire perdre de niveau.
	xpDebtPerLevel = 20,
	xpDebtCap = 2000,
	-- Une tombe garde les écus perdus pendant 10 minutes.
	graveSeconds = 600,
}

export type Config = {
	ecusPct: number,
	ecusPctCap: number,
	ecusCeiling: number,
	freeUntilLevel: number,
	reducedUntilLevel: number,
	reducedFactor: number,
	repeatStep: number,
	repeatMaxDeaths: number,
	durabilityLossPct: number,
	durabilityLossPctCap: number,
	xpDebtPerLevel: number,
	xpDebtCap: number,
	graveSeconds: number,
}

export type Penalty = {
	ecusLost: number,
	durabilityLossPct: number,
	xpDebt: number,
}

export type Position = { x: number, y: number, z: number }

export type Grave = {
	ecus: number,
	expiresAt: number,
	position: Position,
}

local function isFinite(value: any): boolean
	return type(value) == "number" and value == value and math.abs(value) < math.huge
end

-- Valeur numérique utilisable : un nombre fini, jamais négatif. Le reste compte comme zéro.
local function nonNegative(value: any): number
	if not isFinite(value) or value < 0 then
		return 0
	end
	return value
end

-- Pénalité d'une mort au niveau `level`, avec `ecus` dans la bourse et `deathsRecent` morts dans les
-- 10 dernières minutes (morts précédentes, hors celle-ci). Renvoie toujours les trois champs.
function DeathPenalty.compute(
	level: number,
	ecus: number,
	deathsRecent: number,
	config: Config?
): Penalty
	local cfg: Config = config or (DeathPenalty.DEFAULT_CONFIG :: any)
	local safeLevel = math.max(1, nonNegative(level))
	local result: Penalty = { ecusLost = 0, durabilityLossPct = 0, xpDebt = 0 }
	if safeLevel <= cfg.freeUntilLevel then
		return result
	end

	local factor = if safeLevel <= cfg.reducedUntilLevel then cfg.reducedFactor else 1
	local recent = math.min(math.floor(nonNegative(deathsRecent)), cfg.repeatMaxDeaths)
	local scale = factor * (1 + cfg.repeatStep * recent)

	-- La part d'écus ne dépasse jamais le plafond en pourcentage, même avec beaucoup de morts.
	local share = math.min(cfg.ecusPct * scale, cfg.ecusPctCap)
	result.ecusLost = math.min(math.floor(math.floor(nonNegative(ecus)) * share), cfg.ecusCeiling)

	result.durabilityLossPct = math.min(cfg.durabilityLossPct * scale, cfg.durabilityLossPctCap)
	result.xpDebt = math.min(math.floor(safeLevel * cfg.xpDebtPerLevel * scale), cfg.xpDebtCap)
	return result
end

-- Tombe créée à la mort si des écus ont été perdus. Renvoie nil s'il n'y a rien à récupérer ou si
-- la position est invalide. La position est recopiée pour ne pas partager la table de l'appelant.
function DeathPenalty.graveReward(
	ecusLost: number,
	position: Position,
	now: number,
	graveSeconds: number?
): Grave?
	local lost = nonNegative(ecusLost)
	if lost <= 0 or not isFinite(now) or type(position) ~= "table" then
		return nil
	end
	if not (isFinite(position.x) and isFinite(position.y) and isFinite(position.z)) then
		return nil
	end
	local duration = if graveSeconds ~= nil and nonNegative(graveSeconds) > 0
		then graveSeconds
		else DeathPenalty.DEFAULT_CONFIG.graveSeconds
	return {
		ecus = math.floor(lost),
		expiresAt = now + duration,
		position = { x = position.x, y = position.y, z = position.z },
	}
end

-- Récupère les écus d'une tombe. Renvoie (écus, nil) en cas de succès, sinon (0, raison) avec
-- raison "no_grave", "invalid_input", "not_owner" ou "expired". L'appelant supprime la tombe après
-- un succès : elle ne peut pas être réclamée deux fois.
function DeathPenalty.claimGrave(
	grave: Grave?,
	now: number,
	claimerUserId: number,
	ownerUserId: number
): (number, string?)
	if grave == nil then
		return 0, "no_grave"
	end
	if not isFinite(now) or not isFinite(claimerUserId) or not isFinite(ownerUserId) then
		return 0, "invalid_input"
	end
	if claimerUserId ~= ownerUserId then
		return 0, "not_owner"
	end
	-- À l'instant exact d'expiration, la tombe n'est plus réclamable.
	if now >= grave.expiresAt then
		return 0, "expired"
	end
	return grave.ecus, nil
end

return DeathPenalty
