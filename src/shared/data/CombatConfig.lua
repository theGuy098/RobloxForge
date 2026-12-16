--!strict
-- Réglages du combat du prototype gris, partagés par le serveur (validation) et le client (cadence).

return {
	-- Délai entre deux attaques (secondes). Le serveur tolère 20 % de moins pour absorber la latence.
	attackCooldown = 0.45,
	attackCooldownTolerance = 0.8,
	-- Portée d'attaque (studs) et marge accordée au serveur.
	attackRange = 14,
	attackRangeTolerance = 4,
	-- Un joueur à build équilibré tue un monstre de son niveau en ce temps (secondes).
	killSecondsTarget = 4,
	-- Coup critique des attaques normales.
	criticalChance = 0.12,
	criticalMultiplier = 1.5,
	-- La barre de vie d'un joueur vaut ce nombre de coups de référence (soins et boucliers).
	playerHealthInHits = 8,
	-- Auto-attaques par catégorie d'arme. shape : "cone" (devant le joueur, angle en degrés),
	-- "line" (ligne droite, width en studs), "single" (cible la plus proche dans la portée).
	autoAttack = {
		epees = { shape = "cone", range = 5, angle = 90, cooldown = 0.8 },
		dagues = { shape = "cone", range = 3, angle = 70, cooldown = 0.5 },
		haches = { shape = "cone", range = 4.5, angle = 120, cooldown = 1.2 },
		masses = { shape = "cone", range = 4, angle = 180, cooldown = 1.4 },
		fleaux = { shape = "cone", range = 5.5, angle = 100, cooldown = 1.1 },
		lances = { shape = "line", range = 7, width = 2, cooldown = 1.1 },
		arcs = { shape = "single", range = 40, cooldown = 1.2 },
		arbaletes = { shape = "single", range = 40, cooldown = 1.3 },
		batons_feu = { shape = "single", range = 30, cooldown = 1.0 },
		batons_givre = { shape = "single", range = 30, cooldown = 1.0 },
		batons_lumiere = { shape = "single", range = 30, cooldown = 1.0 },
		batons_damnes = { shape = "single", range = 30, cooldown = 1.0 },
	},
}
