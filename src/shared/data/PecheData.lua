--!strict
-- Pêche (données réutilisables par région) : règles du lancer, de l'attente, de la touche et du combat, et les
-- poissons de chaque rivière. Les matériaux sont ceux de MaterialCatalog (source « peche » ; pas de poisson inventé).
-- Les poids sont relatifs : l'heure, la météo et l'endroit de l'eau les multiplient (Peche.weights).

local ServerConfig = require("./ServerConfig")

export type Window = { number }

export type Fish = {
	id: string, -- identifiant de matériau
	weight: number,
	-- Fenêtres d'heures de jeu [de, à[ ; hors fenêtre, le poids est multiplié par `offHours`.
	hours: { Window }?,
	offHours: number,
	-- Multiplicateur par état de météo (absent : 1).
	weather: { [string]: number },
	-- Poids par habitat de l'eau ; un habitat absent n'abrite pas ce poisson.
	habitats: { [string]: number },
	-- Force (0 à 1) et secondes de traction utile pour le fatiguer.
	strength: number,
	fatigue: number,
	-- Secret : jamais annoncé avant d'être pris, absent de toute liste de conseils.
	legendary: boolean?,
}

export type Region = {
	weatherRegion: string, -- clé de WeatherData.weights
	fish: { Fish },
}

local PecheData = {}

PecheData.rules = {
	-- Lancer : le serveur cherche l'eau dans l'axe du regard, de castMin à castMax studs, tous les castStep studs.
	castMin = 6,
	castMax = 30,
	castStep = 2,
	castCone = 35, -- degrés de part et d'autre du regard
	castReach = 4, -- tolérance de distance entre le point d'eau annoncé et le joueur, studs
	moveMax = 8, -- studs : s'éloigner davantage de l'endroit du lancer fait lâcher la ligne
	minGap = 1.2, -- secondes entre deux lancers
	maxPerMinute = 24,
	-- Attente de la touche, secondes ; un endroit déjà pêché récemment mord moins vite.
	waitMin = 8,
	waitMax = 26,
	spotCell = 6, -- studs : taille de la case « même endroit »
	spotMemory = 90, -- secondes pendant lesquelles un endroit est « méfiant »
	spotPenalty = 0.5, -- rallonge de l'attente par lancer récent au même endroit
	spotPenaltyMax = 2,
	-- Touche : le poisson est ferré par un appui dans la fenêtre, pas avant `reactionMin` (aucun réflexe humain).
	biteWindow = 1.4,
	biteWindowEasy = 3.5,
	reactionMin = 0.12,
	-- Combat : tension 0 à 1 ; la ligne casse si elle reste au-dessus de `breakAt` plus de `breakGrace` secondes.
	reelUp = 0.55,
	reelDown = 0.7,
	pullUp = 1.15,
	breakAt = 0.92,
	breakGrace = 0.35,
	safeLow = 0.2,
	safeHigh = 0.8,
	regain = 0.07, -- fatigue regagnée par seconde quand la ligne est molle
	fightTimeout = 90,
	easyTensionCap = 0.8,
	easyRate = 0.8,
	maxStep = 0.25, -- plus grand pas de simulation : aucune avance de temps possible par le client
	goodShareForBig = 0.6, -- part du combat en zone sûre qui donne une belle prise
	-- Plafonds glissants (partagés avec la récolte) : expérience en minutes de combat équivalentes.
	xpMinutesPerCatch = 0.78,
	-- Rythme moyen, pour les cibles d'expérience et de revenu.
	overheadSeconds = 6.5, -- lancer, touche, remise de la prise : durée moyenne hors attente et combat
	successRate = 0.85, -- part des touches menées jusqu'au bout (estimation pour les cibles)
}

local function fish(
	id: string,
	weight: number,
	strength: number,
	fatigue: number,
	habitats: { [string]: number },
	hours: { Window }?,
	offHours: number,
	weather: { [string]: number }?,
	legendary: boolean?
): Fish
	return {
		id = id,
		weight = weight,
		strength = strength,
		fatigue = fatigue,
		habitats = habitats,
		hours = hours,
		offHours = offHours,
		weather = weather or {},
		legendary = legendary,
	}
end

-- Habitats : gue (eau basse), courant, fosse (profonde, en rivière), calme (lac peu profond), profond (lac).
local regions: { [string]: Region } = {
	val_d_aube = {
		weatherRegion = "rives",
		fish = {
			fish(
				"poisson_gardon",
				10,
				0.2,
				6,
				{ gue = 3, courant = 2, fosse = 1, calme = 2, profond = 1 },
				nil,
				1
			),
			fish(
				"poisson_carpe",
				6,
				0.5,
				12,
				{ fosse = 2, calme = 3, profond = 2 },
				{ { 5, 9 }, { 17, 22 } },
				0.3
			),
			fish(
				"poisson_brochet",
				4.5,
				0.65,
				13,
				{ gue = 2, courant = 2, calme = 2 },
				{ { 5, 8 }, { 18, 22 } },
				0.3,
				{ nuageux = 1.5 }
			),
			fish(
				"poisson_truite",
				6,
				0.45,
				9,
				{ courant = 3, gue = 1.5 },
				{ { 6, 12 } },
				0.35,
				{ clair = 1.3, pluie = 0.8 }
			),
			fish(
				"poisson_perche",
				6,
				0.35,
				8,
				{ courant = 2, calme = 2, gue = 1 },
				{ { 9, 18 } },
				0.4
			),
			fish(
				"poisson_anguille",
				3.5,
				0.55,
				12,
				{ fosse = 2, calme = 1.5, profond = 2 },
				{ { 21, 24 }, { 0, 5 } },
				0.05,
				{ pluie = 2, orage = 2.5 }
			),
			fish(
				"poisson_saumon",
				3,
				0.75,
				15,
				{ courant = 2, fosse = 2 },
				{ { 5, 9 } },
				0.2,
				{ pluie = 2, orage = 1.3 }
			),
			fish(
				"poisson_tanche",
				3,
				0.3,
				8,
				{ calme = 3, gue = 1.5, profond = 1 },
				{ { 11, 17 } },
				0.25,
				{ clair = 1.5 }
			),
			fish(
				"poisson_silure",
				1.6,
				0.9,
				19,
				{ fosse = 2, profond = 2 },
				{ { 21, 24 }, { 0, 5 } },
				0.1,
				{ orage = 2 }
			),
			-- Le vieil esturgeon : l'aube, une eau profonde, de la brume. Rien ne l'annonce.
			fish(
				"poisson_esturgeon",
				0.12,
				1.0,
				26,
				{ fosse = 1, profond = 1 },
				{ { 5, 7 } },
				0,
				{ brouillard = 4, pluie = 1.5, orage = 0 },
				true
			),
		},
	},
}
-- Poissons des autres régions (drapeau `pecheRegions`).
if ServerConfig.features.pecheRegions then
	regions.marches_sylvestres = require("./peche/MarchesSylvestres") :: any
	regions.cote_des_brisants = require("./peche/CoteDesBrisants") :: any
	regions.basses_fanges = require("./peche/BassesFanges") :: any
	regions.steppes_d_ocre = require("./peche/SteppesOcre") :: any
	regions.mer_de_sable = require("./peche/MerDeSable") :: any
	regions.couronne_blanche = require("./peche/CouronneBlanche") :: any
	regions.verte_demesure = require("./peche/VerteDemesure") :: any
	regions.terres_de_braise = require("./peche/TerresDeBraise") :: any
	regions.confins_brises = require("./peche/ConfinsBrises") :: any
end
PecheData.regions = regions

function PecheData.get(regionId: string): Region?
	return regions[regionId]
end

return PecheData
