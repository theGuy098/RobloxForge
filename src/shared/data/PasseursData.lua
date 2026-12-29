--!strict
-- Passeurs (PD §16.1 : « payé au poids et à la distance, rien ne se perd, mais le trajet prend du temps »).
-- Données seulement. « km » : 1 000 studs à vol d'oiseau. Valeurs [À VALIDER] par simulation économique.

return {
	-- Prix du voyage (logic/Travel) : base + distance.
	rates = { baseCost = 10, costPerKm = 3 },
	-- Supplément par unité de poids et par km (MarketData.transport donne les poids), arrondi au-dessus.
	weightCostPerKm = 0.01,
	-- Durée du trajet (secondes) : base + distance, jamais plus que le plafond.
	duration = { base = 5, perKm = 1.5, max = 60 },
	-- Point d'arrivée quand le centre de la ville n'est pas le bon endroit.
	arrivals = {
		val_daube = { x = -235, z = 7135 },
	} :: { [string]: { x: number, z: number } },
	-- Pas (secondes) entre deux relevés des villes visitées.
	discoverPeriod = 3,
	tag = "Passeur",
}
