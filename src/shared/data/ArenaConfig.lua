--!strict
-- Réglages du PvP optionnel (duels et arène, suggestion #80). Données uniquement, aucune logique.
-- HYPOTHÈSE : toutes les valeurs de ce fichier sont des estimations de conception. Elles ne sont
-- validées ni en jeu ni dans Studio, et doivent être équilibrées séparément du PvE.

return {
	-- Durée de validité d'une invitation de duel (secondes).
	inviteSeconds = 30,
	-- Délai minimal entre deux défis envoyés par un même joueur (secondes), contre le spam.
	challengeCooldownSeconds = 60,
	-- Délai avant de rejouer contre le même adversaire (secondes), contre le farm de récompenses.
	rematchCooldownSeconds = 300,
	-- Durée maximale d'un duel (secondes). À l'échéance, la plus grande part de PV l'emporte.
	durationSeconds = 120,
	-- Rayon de l'arène mesuré depuis son centre (studs). Un joueur au-delà perd le duel.
	arenaRadius = 40,
	-- Dégâts PvP = dégâts PvE × facteur. Le facteur reste entre le minimum et le maximum :
	-- un réglage extrême ne peut ni annuler les dégâts ni dépasser ceux du PvE.
	pvpDamageFactor = 0.6,
	pvpDamageFactorMin = 0.3,
	pvpDamageFactorMax = 1.0,
}
