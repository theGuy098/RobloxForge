--!nonstrict
-- Boutiques des PNJ marchands (données). Chaque marchand a un profil (ce qu'il vend) ; son stock se compose
-- d'offres FIXES (toujours les mêmes) et d'offres TOURNANTES (changent chaque jour). Chaque offre a une
-- limite d'achat PERSONNELLE par jour, qui se renouvelle à minuit UTC.

local ShopData = {
	dayStartHour = 0,
	-- Taille des stocks : offres fixes + offres tournantes (selon le profil ci-dessous).
	-- kind : consumable | material | armor | weapon ; filter : restreint le choix.
	-- tier : "rare" pour viser une rareté supérieure à commune (offres tournantes).
	profiles = {
		epicerie = {
			label = "Épicerie",
			fixed = {
				{ kind = "consumable", pool = "cheap", count = 2 },
				{ kind = "material", pool = "basic", count = 2 },
			},
			rotating = {
				{ kind = "material", pool = "comptoir", count = 1 },
				{ kind = "consumable", pool = "any", count = 1 },
				{ kind = "material", pool = "any", count = 1 },
				{ kind = "armor", material = "tissu", count = 1 },
			},
		},
		apothicaire = {
			label = "Apothicaire",
			fixed = {
				{ kind = "consumable", pool = "heal", count = 3 },
				{ kind = "material", pool = "herbe", count = 1 },
			},
			rotating = {
				{ kind = "material", pool = "comptoir", count = 1 },
				{ kind = "consumable", pool = "any", count = 2 },
				{ kind = "material", pool = "essence", count = 1 },
			},
		},
		cantine = {
			label = "Cantine",
			fixed = { { kind = "consumable", pool = "food", count = 3 } },
			rotating = {
				{ kind = "material", pool = "comptoir", count = 1 },
				{ kind = "consumable", pool = "food", count = 2 },
				{ kind = "material", pool = "cereale", count = 1 },
			},
		},
		armurier = {
			label = "Armurier",
			fixed = {
				{ kind = "weapon", count = 2 },
				{ kind = "armor", material = "plaque", count = 3 },
				{ kind = "material", pool = "metal", count = 1 },
			},
			rotating = {
				{ kind = "weapon", tier = "rare", count = 1 },
				{ kind = "armor", material = "plaque", tier = "rare", count = 1 },
				{ kind = "material", pool = "any", count = 1 },
			},
		},
		tailleur = {
			label = "Tailleur",
			fixed = {
				{ kind = "armor", material = "tissu", count = 3 },
				{ kind = "material", pool = "tissu", count = 2 },
			},
			rotating = {
				{ kind = "armor", material = "tissu", tier = "rare", count = 1 },
				{ kind = "consumable", pool = "any", count = 1 },
			},
		},
		maroquinier = {
			label = "Maroquinier",
			fixed = {
				{ kind = "armor", material = "cuir", count = 3 },
				{ kind = "material", pool = "cuir", count = 2 },
			},
			rotating = {
				{ kind = "armor", material = "cuir", tier = "rare", count = 1 },
				{ kind = "weapon", count = 1 },
			},
		},
		general = {
			label = "Marchand",
			fixed = {
				{ kind = "consumable", pool = "any", count = 2 },
				{ kind = "material", pool = "any", count = 2 },
				{ kind = "weapon", count = 1 },
				{ kind = "armor", count = 1 },
			},
			rotating = {
				{ kind = "material", pool = "comptoir", count = 1 },
				{ kind = "armor", tier = "rare", count = 1 },
				{ kind = "consumable", pool = "any", count = 1 },
				{ kind = "material", pool = "any", count = 1 },
			},
		},
	},
	-- Profil selon des mots du nom du marchand ; sinon tirage selon l'identifiant.
	keywords = {
		{ "Cantinier", "cantine" },
		{ "Vivandier", "cantine" },
		{ "Boulanger", "cantine" },
		{ "Herboriste", "apothicaire" },
		{ "Apothicaire", "apothicaire" },
		{ "Fourreur", "maroquinier" },
		{ "Tanneur", "maroquinier" },
		{ "Cordonnier", "maroquinier" },
		{ "Tailleur", "tailleur" },
		{ "Tisserand", "tailleur" },
		{ "Armurier", "armurier" },
		{ "Forgeron", "armurier" },
		{ "Intendante", "general" },
		{ "Halles", "general" },
	},
	randomProfiles = {
		{ "epicerie", 3 },
		{ "apothicaire", 2 },
		{ "armurier", 2 },
		{ "tailleur", 2 },
		{ "maroquinier", 2 },
		{ "general", 3 },
		{ "cantine", 1 },
	},
	-- Limites quotidiennes personnelles (fourchette tirée par jour et par offre).
	limits = {
		consumable = { 4, 12 },
		material = { 10, 30 },
		armor = { 1, 2 },
		weapon = { 1, 2 },
	},
	-- Rareté : offres "rare" tournantes (commun sinon). Multiplicateurs de prix : EquipmentData.priceMultiplier.
	cheapPrice = 60,
	foodIds = { pain_cuit = true, ragout = true, festin = true, banquet = true },
	materialMarkup = 1.6,
}

return ShopData
