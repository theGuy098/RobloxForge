--!strict
-- Réglages d'équilibrage du panneau du destin (spécialisations, paliers, plafonds).
-- ATTENTION : toutes les valeurs de ce fichier sont des HYPOTHÈSES DE DESIGN à valider par le créateur
-- en test de jeu. Elles ne reflètent aucune mesure réelle. Données seulement : aucune logique ici.

local DestinyTuning = {
	-- Points d'activité par branche : les premiers points rapportent plein pot, puis le rendement baisse.
	-- Chaque palier couvre `size` points ; `factor` est la fraction de bonus gagnée sur ce palier.
	-- Au-delà du dernier palier, les points ne rapportent plus rien (plafond dur de l'activité).
	activityTiers = {
		{ size = 200, factor = 1 },
		{ size = 400, factor = 0.5 },
		{ size = 800, factor = 0.25 },
	},
	-- Bonus gagné par point d'activité effectif (après paliers). 0.0001 = +0,01 % par point.
	perEffectivePoint = 0.0001,
	-- Plafond de la contribution d'une seule branche d'activité (au-delà, la branche n'apporte plus).
	trackCap = 0.05,

	-- Type de bonus porté par chaque branche d'activité. Doit rester cohérent avec DestinyData.
	activityKind = {
		chasse = "degats",
		exploration = "xp",
		forge = "ecus",
		artisanat = "xp",
		villageois = "ecus",
	},

	-- Bonus fixe apporté par une pièce portée (un seul type par emplacement).
	equipmentSlots = {
		arme = { kind = "degats", value = 0.03 },
		casque = { kind = "defense", value = 0.01 },
		plastron = { kind = "defense", value = 0.02 },
		bottes = { kind = "defense", value = 0.01 },
	},
	-- Multiplicateur selon la rareté de la pièce portée. Une rareté inconnue est refusée.
	qualityMultiplier = {
		commun = 1,
		rare = 1.25,
		epique = 1.5,
		legendaire = 2,
	},

	-- Plafond total de chaque type de bonus, toutes sources cumulées (activité + équipement).
	-- Garantit qu'aucune combinaison de spécialisation ne dépasse ces valeurs.
	bonusCaps = {
		degats = 0.35,
		defense = 0.2,
		xp = 0.3,
		ecus = 0.3,
	},

	-- Spécialisations : quelles branches et quelles pièces comptent, et le poids de chaque type de bonus.
	-- `weights` est un coefficient appliqué au total du type (1 = plein effet, 0.5 = moitié).
	specializations = {
		guerrier = {
			activity = { "chasse" },
			slots = { "arme", "plastron" },
			weights = { degats = 1, defense = 0.5 },
		},
		gardien = {
			activity = { "chasse", "villageois" },
			slots = { "casque", "plastron", "bottes" },
			weights = { defense = 1, ecus = 0.5 },
		},
		artisan = {
			activity = { "forge", "artisanat" },
			slots = { "arme" },
			weights = { ecus = 1, xp = 0.5 },
		},
		explorateur = {
			activity = { "exploration" },
			slots = { "bottes" },
			weights = { xp = 1, ecus = 0.5 },
		},
		marchand = {
			activity = { "villageois", "forge" },
			slots = { "casque" },
			weights = { ecus = 1 },
		},
	},
}

return DestinyTuning
