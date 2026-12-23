--!strict
-- Niveaux et XP : XP requise, XP d'un monstre, écart de niveau, application de l'XP gagnée.
-- Logique pure : la configuration (shared/data/ProgressionData.lua) est injectée.

export type Config = {
	minutesLevel1: number,
	minutesLevelReference: number,
	referenceLevel: number,
	plateauAfterLevel: number,
	scale: number,
	xpPerMinuteBase: number,
	xpPerMinutePerLevel: number,
	monstersPerMinute: number,
	-- Accélération du début de partie : temps par niveau x factor jusqu'à untilLevel, puis retour linéaire à x1
	-- au niveau returnLevel (PLAN_DIRECTEUR 11.1).
	acceleration: { untilLevel: number, factor: number, returnLevel: number },
	gap: {
		freeBelow: number,
		penaltyPerLevel: number,
		floor: number,
		bonusPerLevel: number,
		bonusCap: number,
	},
}

export type Result = { level: number, xp: number, levelsGained: number }

export type Removal = { level: number, xp: number, xpLost: number, levelsLost: number }

-- Règles des points de statistiques, les mêmes que celles que DataSchema vérifie.
export type StatRules = {
	pointsPerLevel: number,
	startingStatPoints: number,
	maxStatShare: number,
	statNames: { string },
}

export type Progression = {
	minutesPerLevel: (level: number) -> number,
	xpPerMinute: (level: number) -> number,
	xpRequired: (level: number) -> number,
	xpPerMonster: (monsterLevel: number) -> number,
	gapMultiplier: (playerLevel: number, monsterLevel: number) -> number,
	monsterXp: (playerLevel: number, monsterLevel: number) -> number,
	applyXp: (level: number, xp: number, amount: number) -> Result,
	removeXp: (level: number, xp: number, amount: number, canLoseLevel: boolean) -> Removal,
}

local Progression = {}

-- Garde-fou : un seul gain d'XP ne peut pas faire monter plus de niveaux que cela.
local MAX_LEVELS_PER_GRANT = 500

local function round(value: number): number
	return math.floor(value + 0.5)
end

-- Retire de l'expérience. Sans `canLoseLevel`, la barre s'arrête à zéro. Avec, on peut redescendre d'un
-- niveau (jamais sous le niveau 1) : une perte d'au plus un niveau n'en retire qu'un.
function Progression.removeXp(
	level: number,
	xp: number,
	amount: number,
	canLoseLevel: boolean,
	xpRequired: (level: number) -> number
): Removal
	local wanted = if amount == amount then math.max(0, math.floor(amount)) else 0
	if wanted <= xp then
		return { level = level, xp = xp - wanted, xpLost = wanted, levelsLost = 0 }
	end
	if not canLoseLevel or level <= 1 then
		return { level = level, xp = 0, xpLost = xp, levelsLost = 0 }
	end
	local below = level - 1
	local remaining = math.max(0, xpRequired(below) - (wanted - xp))
	return {
		level = below,
		xp = remaining,
		xpLost = xp + xpRequired(below) - remaining,
		levelsLost = 1,
	}
end

-- Remet les points d'accord avec un niveau abaissé : les points en trop partent d'abord de la réserve, puis
-- de la statistique la plus haute ; le plafond par statistique est revérifié (l'excédent revient en réserve).
-- Renvoie (réserve, nouvelle table de statistiques). La table reçue n'est pas modifiée.
function Progression.fitStatPoints(
	unspent: number,
	stats: { [string]: number },
	level: number,
	rules: StatRules
): (number, { [string]: number })
	local expected = rules.pointsPerLevel * level + rules.startingStatPoints * #rules.statNames
	local cap = math.floor(expected * rules.maxStatShare)
	local result = table.clone(stats)
	local total = unspent
	for _, name in rules.statNames do
		result[name] = result[name] or 0
		total += result[name]
	end
	local excess = total - expected
	local fromPool = math.clamp(excess, 0, unspent)
	unspent -= fromPool
	excess -= fromPool
	while excess > 0 do
		local best: string? = nil
		for _, floor in { rules.startingStatPoints, 0 } do
			for _, name in rules.statNames do
				if result[name] > floor and (best == nil or result[name] > result[best]) then
					best = name
				end
			end
			if best ~= nil then
				break
			end
		end
		if best == nil then
			break
		end
		result[best] -= 1
		excess -= 1
	end
	for _, name in rules.statNames do
		if result[name] > cap then
			unspent += result[name] - cap
			result[name] = cap
		end
	end
	return unspent, result
end

function Progression.new(config: Config): Progression
	-- Exposant b tel que T(niveau de référence) = minutesLevelReference.
	local exponent = math.log(config.minutesLevelReference / config.minutesLevel1)
		/ math.log(1 + (config.referenceLevel - 1) / config.scale)

	local acceleration = config.acceleration

	-- Facteur de vitesse du début de partie : constant jusqu'à untilLevel, puis linéaire jusqu'à 1.
	local function accelerationFactor(level: number): number
		if level <= acceleration.untilLevel then
			return acceleration.factor
		end
		if level >= acceleration.returnLevel then
			return 1
		end
		local part = (level - acceleration.untilLevel)
			/ (acceleration.returnLevel - acceleration.untilLevel)
		return acceleration.factor + (1 - acceleration.factor) * part
	end

	local function minutesPerLevel(level: number): number
		local n = math.min(level, config.plateauAfterLevel)
		return config.minutesLevel1
			* (1 + (n - 1) / config.scale) ^ exponent
			* accelerationFactor(level)
	end

	local function xpPerMinute(level: number): number
		return config.xpPerMinuteBase + config.xpPerMinutePerLevel * level
	end

	local function xpRequired(level: number): number
		return round(minutesPerLevel(level) * xpPerMinute(level))
	end

	local function xpPerMonster(monsterLevel: number): number
		return xpPerMinute(monsterLevel) / config.monstersPerMinute
	end

	local function gapMultiplier(playerLevel: number, monsterLevel: number): number
		local gap = config.gap
		local difference = playerLevel - monsterLevel
		if difference > gap.freeBelow then
			return math.max(gap.floor, 1 - gap.penaltyPerLevel * (difference - gap.freeBelow))
		end
		if difference < 0 then
			return 1 + math.min(gap.bonusCap, gap.bonusPerLevel * -difference)
		end
		return 1
	end

	-- XP entière gagnée par un joueur de niveau playerLevel sur un monstre de niveau monsterLevel (au moins 1).
	local function monsterXp(playerLevel: number, monsterLevel: number): number
		return math.max(
			1,
			round(xpPerMonster(monsterLevel) * gapMultiplier(playerLevel, monsterLevel))
		)
	end

	local function applyXp(level: number, xp: number, amount: number): Result
		local currentLevel = level
		local currentXp = xp + math.max(0, amount)
		local gained = 0
		while gained < MAX_LEVELS_PER_GRANT do
			local needed = xpRequired(currentLevel)
			if currentXp < needed then
				break
			end
			currentXp -= needed
			currentLevel += 1
			gained += 1
		end
		if gained == MAX_LEVELS_PER_GRANT then
			-- Gain absurde : on garde le reste, borné à un niveau, pour ne jamais boucler indéfiniment.
			currentXp = math.min(currentXp, xpRequired(currentLevel) - 1)
		end
		return { level = currentLevel, xp = currentXp, levelsGained = gained }
	end

	return {
		minutesPerLevel = minutesPerLevel,
		xpPerMinute = xpPerMinute,
		xpRequired = xpRequired,
		xpPerMonster = xpPerMonster,
		gapMultiplier = gapMultiplier,
		monsterXp = monsterXp,
		applyXp = applyXp,
		removeXp = function(
			level: number,
			xp: number,
			amount: number,
			canLoseLevel: boolean
		): Removal
			return Progression.removeXp(level, xp, amount, canLoseLevel, xpRequired)
		end,
	}
end

return Progression
