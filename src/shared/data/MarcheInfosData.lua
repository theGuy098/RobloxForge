--!strict
-- Marché des informations : prix, durées et plafonds. Données seulement ; chiffres inventés, à régler.

return {
	-- Écus demandés par renseignement.
	prix = { boss = 60, lieu = 40, matiere = 30, route = 25 },
	-- L'ordre d'affichage.
	genres = { "boss", "lieu", "matiere", "route" },
	-- Durée d'un renseignement sans fin naturelle (secondes). Boss et route finissent avec l'événement.
	duree = { lieu = 3600, matiere = 1800 },
	maxAchatsJour = 8,
	-- Ce qu'un joueur a vu lui-même et que l'informateur rachète.
	rachat = { faille = 40, lieu = 15 },
	maxGainsJour = 100,
	-- Un témoignage sur une faille se revend dans la journée.
	gardeFaille = 86400,
	-- Distance à la faille pour l'avoir vue (studs), et distance maximale d'une route menacée.
	vueFaille = 200,
	porteeRoute = 3000,
	-- L'informateur se tient près du coffre de chaque ville.
	decalage = { x = -9, z = 6 },
	porteeInformateur = 16,
}
