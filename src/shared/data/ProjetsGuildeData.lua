--!strict
-- Projets de guilde (drapeau `projetsGuilde`) : un but par semaine et un boss par semaine. TOUS LES CHIFFRES SONT
-- INVENTÉS (modestes), à régler après essai.

return {
	-- La semaine commence le lundi à 0 h UTC. Le but et le boss tournent dans l'ordre de ces listes.
	goals = {
		{ id = "recolte", fact = "gather", target = 300, reward = 150 },
		{ id = "chasse", fact = "kill", target = 200, reward = 150 },
		{ id = "atelier", fact = "craft", target = 40, reward = 150 },
	},
	-- Boss de donjons déjà écrits (force selon le nombre de joueurs : BossScaling, dans DungeonBoss).
	bosses = {
		{ dungeon = "galeries_du_phare", name = "donjon_phare_boss", levelMin = 10 },
		{ dungeon = "souterrains_de_la_sylve", name = "donjon_sylve_boss", levelMin = 45 },
	},
	bossReward = 300,
	-- Les avancées sont écrites par paquets, pour ménager le magasin.
	flushSeconds = 60,
}
