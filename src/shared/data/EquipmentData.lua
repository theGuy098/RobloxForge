--!strict
-- Règles d'équipement et de forge. Source de vérité : simulations/params.json (sections "equipement"
-- et "forge") ; tests/Consistency.spec.lua vérifie qu'ils ne divergent jamais.
-- Le catalogue des 312 armes et 108 armures viendra en données dans des modules séparés.

export type EquipmentData = {
	rarityOrder: { string },
	baseWeights: { [string]: number },
	forgeHalfSaturation: number,
	forgeGainMax: { [string]: number },
	classForgeBonus: { [string]: number },
	statMultiplier: { [string]: number },
	priceMultiplier: { [string]: number },
	failureStatPenalty: number,
	failureMaterialLoss: number,
	basePower: number,
	powerGrowthPerLevel: number,
	materialLevelWeight: number,
	forge: {
		xpRarityCoefficient: { [string]: number },
		xpBase: number,
		xpExponent: number,
		failureBase: number,
		failureSlope: number,
		failureMin: number,
		failureMax: number,
		statReductionMax: number,
		concentrationWeight: number,
		intelligenceWeight: number,
		specializationGainMax: number,
	},
}

local EquipmentData: EquipmentData = {
	rarityOrder = { "commun", "rare", "epique", "legendaire" },
	baseWeights = { commun = 0.99, rare = 0.008, epique = 0.0019, legendaire = 0.0001 },
	forgeHalfSaturation = 100,
	forgeGainMax = { rare = 2, epique = 5, legendaire = 10 },
	classForgeBonus = { aucune = 0, artisan_commune = 10, legendaire_forge = 60 },
	statMultiplier = { commun = 1.0, rare = 1.15, epique = 1.35, legendaire = 1.7 },
	priceMultiplier = { commun = 1, rare = 6, epique = 30, legendaire = 150 },
	failureStatPenalty = 0.40,
	failureMaterialLoss = 0.40,
	basePower = 20,
	powerGrowthPerLevel = 0.05,
	materialLevelWeight = 2,
	forge = {
		xpRarityCoefficient = { commun = 1, rare = 5, epique = 25, legendaire = 125 },
		xpBase = 40,
		xpExponent = 1.2,
		failureBase = 0.30,
		failureSlope = 0.004,
		failureMin = 0.02,
		failureMax = 0.60,
		statReductionMax = 0.12,
		concentrationWeight = 0.7,
		intelligenceWeight = 0.3,
		specializationGainMax = 0.5,
	},
}

return EquipmentData
