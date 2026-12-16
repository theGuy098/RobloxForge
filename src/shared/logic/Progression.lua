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
	gap: {
		freeBelow: number,
		penaltyPerLevel: number,
		floor: number,
		bonusPerLevel: number,
		bonusCap: number,
	},
}

export type Result = { level: number, xp: number, levelsGained: number }

export type Progression = {
	minutesPerLevel: (level: number) -> number,
	xpPerMinute: (level: number) -> number,
	xpRequired: (level: number) -> number,
	xpPerMonster: (monsterLevel: number) -> number,
	gapMultiplier: (playerLevel: number, monsterLevel: number) -> number,
	monsterXp: (playerLevel: number, monsterLevel: number) -> number,
	applyXp: (level: number, xp: number, amount: number) -> Result,
}

local Progression = {}

-- Garde-fou : un seul gain d'XP ne peut pas faire monter plus de niveaux que cela.
local MAX_LEVELS_PER_GRANT = 500

local function round(value: number): number
	return math.floor(value + 0.5)
end

function Progression.new(config: Config): Progression
	-- Exposant b tel que T(niveau de référence) = minutesLevelReference.
	local exponent = math.log(config.minutesLevelReference / config.minutesLevel1)
		/ math.log(1 + (config.referenceLevel - 1) / config.scale)

	local function minutesPerLevel(level: number): number
		local n = math.min(level, config.plateauAfterLevel)
		return config.minutesLevel1 * (1 + (n - 1) / config.scale) ^ exponent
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
	}
end

return Progression
