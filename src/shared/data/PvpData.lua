--!strict
-- Réglages du combat entre joueurs (PD §14.1 et §14.2). Distances en studs, temps en secondes.

return {
	-- Région de départ : aucun combat entre joueurs, ni en ville ni sur ses routes.
	safeRegions = { val_d_aube = true } :: { [string]: boolean },
	-- « Abords des villes » : bande gardée autour du disque de chaque ville.
	townOutskirts = 800,
	-- Sous ce niveau, on ne peut ni attaquer ni être attaqué (même règle que DeathPenalty).
	protectedBelowLevel = 5,
	-- Protection en arrivant (connexion, réapparition, voyage).
	arrivalSeconds = 60,
	-- Riposter à un agresseur n'est pas un crime pendant ce délai après son dernier coup.
	selfDefenseSeconds = 30,
	-- « En plein combat » : un coup donné ou reçu contre un joueur depuis moins de ce délai.
	combatSeconds = 15,
	-- Le corps d'un joueur parti en plein combat reste ce temps.
	bodySeconds = 20,
	-- Qui sort d'un lieu sûr ne peut pas être frappé pendant ce délai (sauf s'il est en mode attaque).
	enterSeconds = 5,
	-- « Grandes routes » : types de tracés gardés, et marge ajoutée à la demi-largeur.
	roadTypes = { principale = true } :: { [string]: boolean },
	roadMargin = 10,
	-- Cadence de la surveillance des zones, et délai entre deux messages de refus.
	watchSeconds = 0.5,
	refusalSeconds = 5,
}
