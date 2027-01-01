--!strict
-- Réglages de l'atelier : réparer, fondre, améliorer (PD §15.6). Les prix se comparent à ce qu'un joueur
-- gagne en une heure (PD §16.2).

local AtelierData = {}

-- Écus par heure visés, par niveau. Entre deux colonnes, la valeur est interpolée.
AtelierData.hourlyIncome = {
	{ level = 1, ecus = 300 },
	{ level = 10, ecus = 450 },
	{ level = 30, ecus = 750 },
	{ level = 60, ecus = 1200 },
	{ level = 100, ecus = 1800 },
	{ level = 150, ecus = 2550 },
	{ level = 200, ecus = 3300 },
}

AtelierData.repair = {
	-- Points de durabilité (tous objets confondus) réparés avec une heure de revenu : une mort use quatre
	-- objets portés de 10 points, soit 40 points pour dix minutes.
	pointsPerHour = 240,
	rarity = { commun = 1, rare = 1.3, epique = 1.7, legendaire = 2.5 },
	-- Plafond d'une réparation, en heures de revenu : 5 minutes. Les monstres ne donnent que 55 % du revenu en
	-- écus : même en ne faisant que chasser, une réparation ne coûte jamais dix minutes de jeu.
	maxHours = 1 / 12,
	-- Un marchand rend tout à un objet commun, pas plus de 70 à un objet rare ou mieux.
	npcCap = { commun = 100, rare = 70, epique = 70, legendaire = 70 },
	-- Chez un artisan joueur on ne paie que les fournitures.
	artisanPriceRatio = 0.5,
	-- Part de ce prix versée à l'artisan quand il répare pour un autre joueur ; le reste paie les fournitures.
	artisanShare = 0.6,
}

-- Matériaux d'un objet, selon sa matière : ceux que rend la fonte et que demande l'amélioration.
AtelierData.materials = {
	arme = { "lingot_fer", "planche_cendre" },
	plaque = { "lingot_fer" },
	cuir = { "cuir_tanne" },
	tissu = { "tissu_lin" },
}

AtelierData.melt = {
	-- Quantité de matériaux qu'on estime dans un objet : base + niveau / levelsPerUnit, fois la rareté.
	baseUnits = 6,
	levelsPerUnit = 5,
	rarity = { commun = 1, rare = 1.5, epique = 2, legendaire = 3 },
	-- Part rendue : 30 à 50 % ; un forgeron du niveau de l'objet ne descend pas sous 40 %.
	minShare = 0.3,
	artisanMinShare = 0.4,
	maxShare = 0.5,
}

AtelierData.upgrade = {
	max = 10,
	-- Au-delà, l'amélioration est un pari, réservé aux objets fabriqués et aux artisans.
	safeMax = 5,
	-- Chance de réussite par niveau visé.
	chance = { 1, 1, 1, 1, 1, 0.7, 0.6, 0.5, 0.4, 0.3 },
	-- Un artisan au-dessus du niveau de l'objet ajoute un peu, seulement aux paris.
	chancePerForgeLevel = 0.002,
	chanceBonusMax = 0.1,
	-- Prix en heures de revenu, par niveau visé.
	hours = { 0.1, 0.15, 0.2, 0.25, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8 },
	-- Matériaux demandés : ce nombre fois le niveau visé, de chaque sorte.
	unitsPerStep = 2,
}

-- Butin d'équipement (PD §15.1). La rareté d'un objet trouvé ne dépend pas de la forge du joueur.
AtelierData.loot = {
	-- Chance qu'un monstre ordinaire laisse un équipement : à 6 monstres par minute, un peu plus d'un objet
	-- toutes les deux heures, autant que ce qu'un joueur peut acheter à un artisan sur le même temps.
	monsterEquipChance = 0.0016,
	rarity = {
		monster = { commun = 0.96, rare = 0.034, epique = 0.0059, legendaire = 0.0001 },
		boss = { commun = 0.8, rare = 0.16, epique = 0.038, legendaire = 0.002 },
		chest = { commun = 0.9, rare = 0.08, epique = 0.019, legendaire = 0.001 },
	},
}

return AtelierData
