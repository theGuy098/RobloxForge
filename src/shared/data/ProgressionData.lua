--!strict
-- Chiffres de progression : XP, stats, avancements, réattribution.
-- Source de vérité : simulations/params.json (phase 2). Le test tests/Consistency.spec.lua
-- vérifie que ce module et le fichier de simulation ne divergent jamais.

export type ProgressionData = {
	xp: {
		minutesLevel1: number,
		minutesLevelReference: number,
		referenceLevel: number,
		plateauAfterLevel: number,
		scale: number,
		xpPerMinuteBase: number,
		xpPerMinutePerLevel: number,
		monstersPerMinute: number,
		acceleration: { untilLevel: number, factor: number, returnLevel: number },
		gap: {
			freeBelow: number,
			penaltyPerLevel: number,
			floor: number,
			bonusPerLevel: number,
			bonusCap: number,
		},
	},
	stats: {
		names: { string },
		maxShare: number,
		pointsPerLevel: number,
		startingPointsPerStat: number,
		autoPointsPerLevel: number,
		skillPointsPerLevel: number,
		statPointsPerSkillPoint: number,
		baseValue: number,
		baseGrowthPerLevel: number,
		relativeGainPerPoint: number,
		affinity: { specialty: number, hybrid: number, craftInCombat: number, outOfDomain: number },
	},
	arbre: {
		effets: { [string]: { parPoint: number, plafond: number } },
		regen: { periode: number, delai: number },
		esquive: { min: number, max: number },
		clefs: { [number]: { [string]: number } },
	},
	advancements: {
		firstLevel: number,
		stepLevels: number,
		startBonus: number,
		stepBonus: number,
		maxBonus: number,
		rotation: { string },
	},
	economy: {
		baseHourlyIncome: number,
		incomePivotLevel: number,
		respecAllHours: number,
		respecOneHours: number,
		monsterGoldFactor: number,
	},
}

local ProgressionData: ProgressionData = {
	xp = {
		minutesLevel1 = 10,
		minutesLevelReference = 240,
		referenceLevel = 300,
		plateauAfterLevel = 300,
		scale = 30,
		xpPerMinuteBase = 40,
		xpPerMinutePerLevel = 4,
		monstersPerMinute = 6,
		-- PLAN_DIRECTEUR 11.1 : niveau 20 en 2 h 30, retour à la courbe normale au niveau 30.
		acceleration = { untilLevel = 20, factor = 0.56, returnLevel = 30 },
		gap = {
			freeBelow = 10,
			penaltyPerLevel = 0.1,
			floor = 0.1,
			bonusPerLevel = 0.05,
			bonusCap = 0.5,
		},
	},
	stats = {
		names = { "Force", "Agilite", "Intelligence", "Endurance", "Esprit", "Concentration" },
		maxShare = 0.6,
		pointsPerLevel = 3,
		-- Points offerts dans chaque stat dès la création (comptés dans le plafond de 60 %).
		startingPointsPerStat = 10,
		-- Stats automatiques (drapeau `arbreMarque`, profil converti) : voir logic/StatsAuto.
		autoPointsPerLevel = 1.5,
		skillPointsPerLevel = 1,
		statPointsPerSkillPoint = 1.5,
		baseValue = 10,
		baseGrowthPerLevel = 0.05,
		relativeGainPerPoint = 0.0035,
		affinity = { specialty = 1.0, hybrid = 0.7, craftInCombat = 0.6, outOfDomain = 0.4 },
	},
	-- Arbre de la marque, effets sans classe (logic/ArbreEffets) : par point de stat venu des nœuds, plafonnés.
	arbre = {
		effets = {
			Endurance = { parPoint = 0.02, plafond = 0.12 }, -- coups reçus en moins
			Agilite = { parPoint = 0.02, plafond = 0.15 }, -- recharge d'esquive en moins
			Esprit = { parPoint = 0.02, plafond = 0.15 }, -- vie rendue par période, hors combat
		},
		regen = { periode = 10, delai = 5 }, -- secondes ; `delai` : sans geste ni coup avant « hors combat »
		esquive = { min = -0.5, max = 0.35 },
		-- Clefs à règle, par branche (ArbreConstellations.clefs). Les autres ne donnent que des points de stat.
		clefs = {
			[1] = { ArbreDegats = 0.1, ArbreGarde = -0.25 },
			[3] = { ArbreEsquive = 0.25, ArbreSubis = 0.1 },
			[7] = { ArbreGarde = 0.2, ArbreEsquive = -0.4 },
			[9] = { ArbreRegenCombat = 0.5, ArbreSubis = 0.15 },
		},
	},
	advancements = {
		firstLevel = 100,
		stepLevels = 100,
		startBonus = 0.15,
		stepBonus = 0.03,
		maxBonus = 0.30,
		rotation = { "Force", "Agilite", "Intelligence", "Endurance", "Esprit", "Concentration" },
	},
	economy = {
		baseHourlyIncome = 300,
		incomePivotLevel = 20,
		respecAllHours = 2.0,
		respecOneHours = 0.6,
		-- Part de l'or par monstre qui reste en or direct : le reste du revenu visé vient de la vente des
		-- matériaux de monstres (plan 16.2, voir simulations/rapports/prix_mort.md).
		monsterGoldFactor = 0.55,
	},
}

return ProgressionData
