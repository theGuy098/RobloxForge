--!strict
-- Réglages des puits d'écus liés à la rareté (DONNÉES PURES, aucune logique).
-- Décision de design : réparations, frais de craft et achats PNJ sont des puits ; le coût d'un
-- service de rareté donnée est le coût normal multiplié par ce facteur (rare x2, épique x4,
-- légendaire x8). Consommée par shared/logic/SinkCosts.
-- Les valeurs marquées [HYPOTHESE] ne viennent d'aucune donnée de jeu : à valider sur journal réel
-- (phase 8), comme docs/simulation_economie.md.

local SinkTuning = {
	-- Multiplicateurs appliqués au coût normal. Clés = valeurs de rareté du jeu (ItemStats.rarityOrder).
	-- Le commun reste au coût normal ; chaque palier double ou quadruple le précédent, ce qui rend
	-- les objets rares nettement plus coûteux à réparer ou à fabriquer sans les rendre prohibitifs.
	rarityMultiplier = {
		commun = 1,
		rare = 2,
		epique = 4,
		legendaire = 8,
	} :: { [string]: number },

	-- Coût normal d'une réparation, en écus par point de durabilité réparé pour un objet commun.
	-- Reprend Durability.DEFAULT_CONFIG.repairCostPerPoint (valeur de jeu existante).
	repairBaseCostPerPoint = 4,

	-- Frais de fabrication de base, en écus, pour une recette commune. [HYPOTHESE] : aucune table de
	-- jeu ne porte encore de frais de craft ; la valeur fixe seulement l'ordre de grandeur.
	craftBaseFee = 10,

	-- Plafond de sécurité sur un coût de base reçu en entrée. Une entrée au-delà est refusée pour qu'une
	-- erreur de donnée ne produise pas un montant aberrant. [HYPOTHESE] : bien au-dessus des coûts réels.
	maxBaseCost = 1000000,
}

return SinkTuning
