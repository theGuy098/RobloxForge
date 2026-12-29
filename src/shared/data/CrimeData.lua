--!strict
-- Réglages du crime, de la prime et des chasseurs (PD §14.3). Les prix se comparent au gain d'une heure
-- (PD §16.2). Les temps sont des secondes de jeu, jamais des secondes hors ligne.

export type Hourly = { level: number, ecus: number }

return {
	-- PD §16.2 : écus gagnés par heure selon le niveau.
	hourly = {
		{ level = 1, ecus = 300 },
		{ level = 10, ecus = 450 },
		{ level = 30, ecus = 750 },
		{ level = 60, ecus = 1200 },
		{ level = 100, ecus = 1800 },
		{ level = 150, ecus = 2550 },
		{ level = 200, ecus = 3300 },
	} :: { Hourly },

	-- Une première agression sur une route gardée : les gardes regardent pendant ce temps de jeu.
	suspectSeconds = 600,

	-- Témoins : joueurs vivants à cette distance, hors du groupe et de la guilde de l'agresseur.
	witnessRadius = 120,
	-- Chaque témoin en plus de la victime gonfle la part de la ville.
	witnessBonus = 0.1,
	witnessMax = 5,

	-- Part d'une heure de gain ajoutée à la prime par meurtre.
	murderHours = 0.25,
	-- Prime au plus, en heures de gain du criminel.
	bountyMaxHours = 3,
	-- La prime baisse de cette part d'heure de gain par heure jouée.
	decayHoursPerHour = 0.25,
	-- Victimes gardées en mémoire (la plus ancienne sort).
	victimsKept = 20,

	-- Amende : prix = prime × facteur. Suspect : part d'une heure de gain.
	fineFactor = 1.5,
	suspectFineHours = 0.1,
	-- Réparation à une victime : sa part de la somme ; le reste est retiré du jeu (contre les comptes doubles).
	repairVictimShare = 0.5,
	-- Somme qu'une victime peut ajouter à la prime, au plus, en heures de gain du criminel.
	depositMaxHours = 2,
	depositMin = 50,

	-- Chasseurs.
	contractSeconds = 1800,
	-- Le même chasseur n'est payé qu'une fois par cible pendant ce nombre de jours.
	samePairDays = 7,
	-- Pas de paie si le chasseur dépasse la cible de plus de tant de niveaux.
	maxLevelGap = 30,
	paidPerDay = 3,
	-- Écus de primes au plus par jour, en heures de gain du chasseur.
	ecusPerDayHours = 2,
	boardSize = 20,

	-- Temps de jeu compté par pas de ce nombre de secondes, si le joueur a bougé ou agi.
	tickSeconds = 5,
	-- Le tableau de la Tour de la Guilde (ou toute pièce étiquetée « TableauDesPrimes »).
	boardSpot = { x = -3800, z = -5400 },
	boardRadius = 250,
	-- Distance à une pièce étiquetée (poste de garde, tableau).
	postRadius = 16,
}
