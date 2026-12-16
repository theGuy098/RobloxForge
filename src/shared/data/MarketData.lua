--!strict
-- Marché entre joueurs et transport (données). Un marché indépendant par ville : aucun prix imposé,
-- les marchandises achetées restent dans la ville jusqu'à ce qu'on les transporte.
-- Taux, frais et durée : docs/economie.md §6. Les valeurs marquées [À VALIDER] sont des propositions.

export type Rates = { saleTax: number, listingFee: number }
export type ClassBonus = { taxReduction: number, capacityMultiplier: number }

export type MarketData = {
	cities: { string },
	rates: { standard: Rates, vip: Rates },
	minSaleTax: number,
	minListingFee: number,
	orderDurationSeconds: number,
	maxActiveOrdersPerPlayer: number,
	maxQuantity: number,
	maxUnitPrice: number,
	maxOrderValue: number,
	stackableKinds: { [string]: boolean },
	uniqueKinds: { [string]: boolean },
	classBonuses: { [string]: ClassBonus },
	transport: {
		baseCapacity: number,
		maxStatBonus: number,
		maxLoadRatio: number,
		minSpeedMultiplier: number,
		kindWeights: { [string]: number },
		itemWeights: { [string]: number },
	},
}

local MarketData: MarketData = {
	-- Identifiants de ContinentData.cities (villes et capitale ; les relais n'ont pas de marché).
	cities = {
		"brechemoulin",
		"hautepine",
		"croquevase",
		"cruxmont",
		"aureval",
		"cantelame",
		"brasillon",
		"vigile_sur_neige",
	},

	rates = {
		standard = { saleTax = 0.12, listingFee = 0.025 },
		vip = { saleTax = 0.06, listingFee = 0.01 },
	},
	minSaleTax = 1,
	minListingFee = 1, -- [À VALIDER]
	orderDurationSeconds = 48 * 3600,
	maxActiveOrdersPerPlayer = 20, -- [À VALIDER]
	maxQuantity = 9999,
	maxUnitPrice = 100000000,
	maxOrderValue = 1000000000, -- quantité × prix unitaire

	-- Une clé de marchandise s'écrit "<genre>:<identifiant>".
	stackableKinds = { material = true, consumable = true },
	-- Objets uniques (identifiant serveur) : vente à l'unité, pas d'ordre d'achat.
	uniqueKinds = { item = true, book = true },

	-- Seules les classes de commerce figurent ici [À VALIDER]. La réduction s'applique à la taxe de
	-- vente et aux frais d'annonce, et se cumule avec le VIP. Les autres classes commercent et
	-- transportent normalement, sans bonus.
	classBonuses = {
		marchand = { taxReduction = 0.25, capacityMultiplier = 2 },
		tisseur_de_pactes = { taxReduction = 0.4, capacityMultiplier = 2.5 },
	},

	transport = { -- [À VALIDER]
		baseCapacity = 300,
		maxStatBonus = 0.25, -- bonus de Force au plus (design_systemes.md §2.1)
		maxLoadRatio = 1.5, -- au-delà, on ne peut plus rien prendre
		minSpeedMultiplier = 0.4, -- vitesse à la surcharge maximale
		kindWeights = { material = 3, consumable = 1, item = 20, book = 2 },
		itemWeights = {
			["material:lingot_fer"] = 5,
			["material:planche_cendre"] = 4,
			["material:fil_lin"] = 1,
			["material:tissu_lin"] = 2,
			["material:herbe_pale"] = 1,
			["material:braise_pure"] = 2,
			["material:cristal_givre"] = 2,
		},
	},
}

return MarketData
