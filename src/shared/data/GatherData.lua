--!strict
-- Récolte dans la nature : minerais, arbres, herbes, champignons, fleurs et champs cultivés.
-- Les points sont répartis par cases (GatherPlan) ; les matériaux viennent de MaterialData (source + région).

local GatherData = {
	cellSize = 170,
	loadRadius = 420,
	unloadRadius = 640,
	promptDistance = 11,
	holdSeconds = 1.1,
	townMargin = 60,
	roadMargin = 14,
	-- Niveau de matériau maximal par région (suit l'ordre des zones de chasse).
	regionLevel = {
		rives = 1,
		champs_de_sel = 2,
		sylve_grise = 3,
		brume_noire = 4,
		col_noir = 5,
		sablerune = 6,
		couronne_blanche = 7,
		cendres_vives = 8,
		antique_couronne = 8,
	} :: { [string]: number },
	-- Sortes de points : source de matériau, nom affiché, délai de repousse (s), poids par type de relief.
	kinds = {
		minerai = {
			source = "mine",
			label = "Filon",
			action = "Miner",
			respawn = 150,
			plain = 0.5,
			rugged = 3,
			forest = 0.4,
		},
		arbre = {
			source = "coupe",
			label = "Arbre",
			action = "Couper",
			respawn = 120,
			plain = 1.2,
			rugged = 0.6,
			forest = 4,
		},
		herbe = {
			source = "cueillette",
			label = "Plantes",
			action = "Cueillir",
			respawn = 90,
			plain = 2.2,
			rugged = 0.8,
			forest = 1.8,
		},
		champignon = {
			source = "cueillette",
			label = "Champignons",
			action = "Ramasser",
			respawn = 90,
			plain = 0.4,
			rugged = 0.6,
			forest = 2.4,
		},
		champ = {
			source = "champ",
			label = "Champ cultivé",
			action = "Récolter",
			respawn = 100,
			plain = 2.6,
			rugged = 0.05,
			forest = 0.1,
		},
	} :: { [string]: any },
	order = { "minerai", "arbre", "herbe", "champignon", "champ" },
	-- Quantité récoltée.
	countMin = 1,
	countMax = 3,
	-- Chance qu'une case porte un point (par tentative) selon le relief.
	chancePerAttempt = 0.5,
	attempts = 2,
}

return GatherData
