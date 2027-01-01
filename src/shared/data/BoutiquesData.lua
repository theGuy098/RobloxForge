--!strict
-- Boutiques louées (PD §16.4) : étals par ville, loyers à la semaine réelle. Le loyer suit ce qu'un joueur gagne en une
-- heure au niveau de la région (PD §16.2 : 10 → 450, 30 → 750, 60 → 1200, 100 → 1800, 150 → 2550, 200 → 3300 écus) :
-- environ une heure de jeu par semaine pour un étal ordinaire, le double à Auréval (tous les joueurs y passent).

local MarketData = require("./MarketData")

export type Ville = { etals: number, loyer: number }

local BoutiquesData = {
	store = "Boutiques_v1",
	week = 7 * 86400,
	-- Semaines payables d'avance, au plus.
	maxWeeks = 4,
	-- Lots en vente sur un étal.
	slots = 8,
	nameMin = 3,
	nameMax = 24,
	-- Les meilleurs emplacements (les premiers) coûtent plus cher. Les enchères (PD §16.4) restent à faire.
	spots = { 1.5, 1.25, 1.25 } :: { number },
	-- Taxe sur chaque vente : la même qu'au marché, sinon l'étal la contournerait.
	saleTax = MarketData.rates.standard.saleTax,
	vipSaleTax = MarketData.rates.vip.saleTax,
	minSaleTax = MarketData.minSaleTax,
	maxQuantity = MarketData.maxQuantity,
	maxUnitPrice = MarketData.maxUnitPrice,
	maxOrderValue = MarketData.maxOrderValue,
	-- Opérations en attente d'un même joueur.
	maxPending = 8,
	-- Marchandises différentes au dépôt des étals (toutes villes) : au-delà, plus de vente, d'achat ni de retour
	-- demandé. Les lots rendus par un loyer échu y arrivent toujours.
	maxDepot = 100,
	-- Une opération confirmée reste reconnue ce temps (s) ; jamais confirmée, elle est gardée plus d'un an.
	tombstoneSeconds = 3600,
	orphanSeconds = 400 * 86400,
	-- Distance (studs) au comptoir pour s'en servir, et décalage du comptoir par rapport au coffre de la ville.
	reach = 30,
	offsetX = -24,
	offsetZ = 0,
	villes = {
		aureval = { etals = 12, loyer = 900 },
		val_daube = { etals = 6, loyer = 450 },
		hautepine = { etals = 8, loyer = 700 },
		port_de_mareval = { etals = 8, loyer = 800 },
		croquevase = { etals = 8, loyer = 1050 },
		selvent = { etals = 8, loyer = 1200 },
		cantelame = { etals = 8, loyer = 1600 },
		vigile_sur_neige = { etals = 8, loyer = 2000 },
		feuillancre = { etals = 8, loyer = 2100 },
		cruxmont = { etals = 8, loyer = 2100 },
		brasillon = { etals = 8, loyer = 2450 },
	} :: { [string]: Ville },
}

return BoutiquesData
