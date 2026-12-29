--!strict
-- Réglages de l'échange direct entre joueurs (données seules).
-- `unitValue` sert uniquement au plafond de valeur d'une offre (TradeFlow.maxValuePerSide) : ce n'est pas un
-- prix. Un matériau qui a une valeur dans MaterialData la garde. [À VALIDER en simulation économique]

return {
	unitValue = { material = 2, consumable = 10, item = 200, book = 500 },
	-- Lignes proposées à l'écran (le sac entier peut être bien plus gros).
	maxBagLines = 200,
}
