--!strict
-- Correction du butin (GÉNÉRÉE par tools/lune/gen_loot_tuning : ne pas éditer à la main).
-- tierMultipliers : multiplicateur de quantité de matériaux par tranche de niveau de monstre (tranche = ceil(niveau / 25)).
-- Chaque valeur est dans [1 ; 15], à deux décimales. Les tranches sans écart avec la référence restent à 1.
-- pity : configuration de LootPity pour la table de butin des boss (rare et épique : valeurs par défaut).
-- calibration : mesures de la génération (kills en moyenne, au pire, objets par kill de boss), pour les tests.
local LootTuning = {
	tierMultipliers = {
		[1] = 1.00,
		[2] = 1.00,
		[3] = 1.00,
		[4] = 1.00,
		[5] = 1.00,
		[6] = 14.63,
		[7] = 14.88,
		[8] = 14.88,
	},
	pity = {
		rare = { soft = 6, hard = 20 },
		epique = { soft = 25, hard = 60 },
		legendaire = { soft = 800, hard = 1000 },
	},
	calibration = {
		referenceTier = 5,
		bossItemsPerKill = 0.702,
		legendaryKillTarget = 1500,
		expectedLegendaryKills = 1116,
		worstLegendaryKills = 1425,
	},
}

return LootTuning
