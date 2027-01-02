--!strict
-- Expérience de personnage des métiers (drapeau `experienceMetiers`, éteint). Tous les chiffres sont ici.
-- `minutes` : ce que vaut un geste, en minutes de chasse au niveau du joueur (PLAN_DIRECTEUR 11.2, repris de
-- simulations/params.json ; le soin et le commerce sont les mêmes). `parJour` : gestes payés par jour et par source.
-- Calé par simulations/experience_metiers.luau : environ une heure de chasse par jour en faisant tout.

return {
	sources = {
		forge = { minutes = 2.4, parJour = 6, fr = "forge", en = "smithing" },
		commerce = { minutes = 2.45, parJour = 6, fr = "commerce", en = "trade" },
		exploration = { minutes = 11.8, parJour = 2, fr = "exploration", en = "exploration" },
		soins = { minutes = 1.5, parJour = 6, fr = "soins", en = "healing" },
	},
	-- Fait de jeu (GameEvents) qui paie chaque source.
	faits = {
		weaponForged = "forge",
		armorForged = "forge",
		tradeSold = "commerce",
		placeDiscovered = "exploration",
		patientHelped = "soins",
	},
	-- Forge libre : matériaux à dépenser au moins pour être payé (plan 11.2 : 4 par objet). La forge par gestes a
	-- une recette fixe et ne les annonce pas.
	forgeMinimale = 4,
	-- Une vente plus petite (en écus) ne compte pas.
	venteMinimale = 50,
	-- Acheteurs, vendeurs et objets retenus dans la journée ; au-delà, le commerce ne paie plus ce jour-là.
	memoire = 40,
	message = {
		fr = "+%d d'expérience (%s)",
		en = "+%d experience (%s)",
	},
}
