--!strict
-- Coffres (données) : quatre raretés. Contenu : écus, matériaux, et parfois des équipements
-- (rares dans les coffres communs, moyens dans les rares et épiques, fréquents dans les légendaires).
-- Le niveau des équipements suit le niveau du joueur, relevé par levelBonus ; leur rareté est tirée comme à la forge.

local ChestData = {
	order = { "commun", "rare", "epique", "legendaire" },
	ecusPerLevel = 0.05,
	-- Distance d'ouverture et délai avant qu'un coffre ouvert soit de nouveau disponible POUR CE JOUEUR.
	openRange = 12,
	rarities = {
		commun = {
			ecusMin = 8,
			ecusMax = 30,
			materialRollsMin = 1,
			materialRollsMax = 2,
			materialCount = 2,
			materialBonus = 0,
			equipChance = 0.06,
			equipMax = 1,
			levelBonus = -1,
			respawnHours = 20,
		},
		rare = {
			ecusMin = 30,
			ecusMax = 110,
			materialRollsMin = 2,
			materialRollsMax = 3,
			materialCount = 3,
			materialBonus = 0,
			equipChance = 0.28,
			equipMax = 2,
			levelBonus = 0,
			respawnHours = 36,
		},
		epique = {
			ecusMin = 110,
			ecusMax = 380,
			materialRollsMin = 2,
			materialRollsMax = 4,
			materialCount = 4,
			materialBonus = 1,
			equipChance = 0.34,
			equipMax = 2,
			levelBonus = 2,
			respawnHours = 60,
		},
		legendaire = {
			ecusMin = 380,
			ecusMax = 1400,
			materialRollsMin = 3,
			materialRollsMax = 5,
			materialCount = 5,
			materialBonus = 2,
			equipChance = 0.8,
			equipMax = 3,
			levelBonus = 4,
			respawnHours = 96,
		},
	},
	-- Répartition des emplacements : par catégorie de lieu, poids de rareté. Les légendaires sont cachés
	-- (loin des routes, en montagne, dans la sylve profonde) ; les communs bordent routes et villes.
	-- Ordre des raretés pour les tirages d'emplacement.
	placement = {
		ville = { commun = 60, rare = 30, epique = 9, legendaire = 1 },
		route = { commun = 70, rare = 24, epique = 5, legendaire = 1 },
		sauvage = { commun = 46, rare = 37, epique = 15, legendaire = 2 },
		cache = { commun = 4, rare = 22, epique = 50, legendaire = 24 },
	},
	-- Densité : un coffre de plaine pour environ cellSize x cellSize studs avec cette probabilité.
	cellSize = 1500,
	wildChance = 0.55,
	cacheChance = 0.14,
	cityPerStuds = 38,
	routeSpacing = 160,
	routeChance = 0.16,
	loadRadius = 700,
	unloadRadius = 1100,
}

return ChestData
