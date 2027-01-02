--!strict
-- Activités des fêtes de saison (les dates sont dans SeasonEventData). Chiffres inventés, à régler.
-- chasse : monstres abattus ; recolte : récoltes ; cuisine : repas mangés.

return {
	-- Écus par activité finie, puis en plus quand toutes sont finies.
	ecusActivite = 60,
	ecusTout = 150,
	activites = {
		fete_moisson_aureval = { chasse = 10, recolte = 20, cuisine = 3 },
		nuit_des_cendres = { chasse = 25, recolte = 10, cuisine = 1 },
		invasion_gobeline = { chasse = 30, recolte = 5, cuisine = 1 },
		marche_des_brumes = { chasse = 10, recolte = 15, cuisine = 2 },
		solstice_de_glace = { chasse = 15, recolte = 10, cuisine = 3 },
		grande_chasse = { chasse = 40, recolte = 5, cuisine = 2 },
	} :: { [string]: { [string]: number } },
	ordre = { "chasse", "recolte", "cuisine" },
}
