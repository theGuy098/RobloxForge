--!strict
-- Réglages communs à tous les donjons. Durées en secondes, distances en studs.
-- Lisible par le client : aucun nom de boss à venir, aucun choix d'histoire ici.

local Reglages = {}

Reglages.maxPlayers = 5
-- Durée visée d'une partie, en minutes (contrôlée par tests/DungeonSimulation.spec.lua).
Reglages.targetMinutes = { min = 15, max = 25 }

-- Du plus doux au plus dur. `monsters` : ennemis ajoutés par vague ; `health` et `damage` : multiplicateurs ;
-- `level` : niveaux ajoutés ; `reward` : multiplicateur d'XP et d'écus.
-- `needs` : difficulté à avoir finie avant. `retryEase` : baisse des dégâts ennemis et des PV du boss après chaque défaite du
-- groupe, jusqu'à `retryFloor` : en version Histoire, personne ne reste bloqué.
Reglages.difficultyOrder = { "histoire", "normale", "heroique" }
Reglages.difficulties = {
	histoire = {
		monsters = 0,
		health = 1.2,
		damage = 0.6,
		level = 0,
		reward = 1,
		retryEase = 0.12,
		retryFloor = 0.5,
	},
	normale = {
		monsters = 1,
		health = 1.25,
		damage = 0.75,
		level = 2,
		reward = 1.3,
		needs = "histoire",
		retryEase = 0.05,
		retryFloor = 0.8,
	},
	heroique = {
		monsters = 1,
		health = 1.7,
		damage = 1.25,
		level = 5,
		reward = 1.8,
		needs = "normale",
		retryEase = 0.03,
		retryFloor = 0.85,
	},
}

-- Groupe : par joueur au-delà du premier, plus d'ennemis et des ennemis plus solides.
Reglages.group = { monstersPerExtra = 0.45, healthPerExtra = 0.3 }

-- Joueur déconnecté ou sorti un instant : sa place est gardée ce temps-là.
Reglages.absenceSeconds = 300
-- Une salle qui n'avance plus (ennemi coincé, énigme abandonnée) finit par s'ouvrir seule.
Reglages.roomRescueSeconds = 420
Reglages.puzzleHintSeconds = 60
Reglages.puzzleRescueSeconds = 240
-- Après la victoire, l'instance attend les derniers choix et les derniers coffres.
Reglages.afterSeconds = 600
-- Garde-fou : aucune instance ne vit plus longtemps.
Reglages.maxSeconds = 5400
Reglages.waveSeconds = 1.5
Reglages.respawnSeconds = 6

-- Part reçue par qui a aidé sans frapper assez le boss : voir DungeonLedger.
Reglages.actsForSupport = 3

-- Préparation d'artisan demandée à chaque joueur pour la version héroïque (consommée à l'entrée).
Reglages.heroicPreparation = { item = "potion_soin_sup", count = 1 }

return Reglages
