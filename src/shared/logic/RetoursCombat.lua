--!strict
-- Règles pures des retours de combat (drapeau `retoursCombat`) : gain d'expérience, vol des icônes vers la
-- marque, plafond des éclats d'écran, critique « fort », durée de vie des effets, possession d'une finition.
-- Aucun appel Roblox.

local RetoursCombat = {}

RetoursCombat.MAX_ICONS = 6 -- icônes en vol en même temps
RetoursCombat.FLIGHT_SECONDS = 0.55
RetoursCombat.STAGGER_SECONDS = 0.04 -- écart entre deux départs
RetoursCombat.GROUP_SECONDS = 2.5 -- une ligne « +12 expérience » s'allonge pendant ce temps
RetoursCombat.GROUP_MAX_AGE = 4 -- s : au-delà la ligne est près de s'effacer, on en ouvre une autre
RetoursCombat.FLASHES_PER_SECOND = 2
RetoursCombat.STRONG_CRITICAL_SHARE = 0.1 -- part des PV max de la cible
-- Garde-fou : un effet ponctuel finit toujours (une couche dure 6 s au plus, plus une traîne).
RetoursCombat.MAX_EFFECT_SECONDS = 8

-- Durée avant destruction d'une pièce d'effet : celle demandée, bornée par le garde-fou.
function RetoursCombat.debrisLife(life: number): number
	if life ~= life then
		return RetoursCombat.MAX_EFFECT_SECONDS
	end
	return math.clamp(life, 0, RetoursCombat.MAX_EFFECT_SECONDS)
end

-- Expérience gagnée entre deux états. Montée de niveau : la fin de l'ancienne barre plus la nouvelle
-- (les niveaux sautés entre les deux ne sont pas comptés).
function RetoursCombat.xpGain(
	oldLevel: number,
	oldXp: number,
	oldRequired: number?,
	level: number,
	xp: number
): number
	if level == oldLevel then
		return math.max(0, xp - oldXp)
	end
	if level < oldLevel then
		return 0
	end
	return math.max(0, (oldRequired or oldXp) - oldXp) + math.max(0, xp)
end

-- Nombre d'icônes à lancer pour un gain, sans dépasser la place libre.
function RetoursCombat.iconCount(amount: number, flying: number): number
	if amount <= 0 then
		return 0
	end
	local wanted = math.clamp(2 + math.floor(math.log10(amount) * 2), 1, RetoursCombat.MAX_ICONS)
	return math.clamp(wanted, 0, math.max(0, RetoursCombat.MAX_ICONS - flying))
end

-- Position d'une icône en vol (courbe de Bézier) : part vite vers le haut puis plonge vers la marque.
-- `side` entre -1 et 1 écarte les icônes les unes des autres.
function RetoursCombat.flight(
	alpha: number,
	fromX: number,
	fromY: number,
	toX: number,
	toY: number,
	side: number
): (number, number)
	local t = math.clamp(alpha, 0, 1)
	t *= t * (3 - 2 * t)
	local midX = (fromX + toX) / 2 + side * 90
	local midY = math.min(fromY, toY) - 70 - math.abs(side) * 30
	local u = 1 - t
	return u * u * fromX + 2 * u * t * midX + t * t * toX,
		u * u * fromY + 2 * u * t * midY + t * t * toY
end

export type Limiter = { allow: (now: number) -> boolean }

-- Au plus `max` accords sur toute fenêtre d'une seconde.
function RetoursCombat.newLimiter(max: number): Limiter
	local times: { number } = {}
	return {
		allow = function(now: number): boolean
			while times[1] ~= nil and now - times[1] >= 1 do
				table.remove(times, 1)
			end
			if #times >= max then
				return false
			end
			table.insert(times, now)
			return true
		end,
	}
end

-- Critique « fort » (éclat d'écran) : un coup final, ou une grosse part de la vie de la cible.
function RetoursCombat.strongCritical(
	critical: boolean,
	amount: number,
	maxHealth: number?,
	finisher: boolean
): boolean
	if not critical then
		return false
	end
	if finisher then
		return true
	end
	return maxHealth ~= nil
		and maxHealth > 0
		and amount / maxHealth >= RetoursCombat.STRONG_CRITICAL_SHARE
end

-- Une finition s'équipe si elle est celle par défaut ou si elle a été gagnée. Studio : tout (essais).
function RetoursCombat.canEquipFinisher(
	id: string,
	default: string,
	owned: { [string]: boolean }?,
	studio: boolean
): boolean
	return studio or id == default or (owned ~= nil and owned[id] == true)
end

return RetoursCombat
