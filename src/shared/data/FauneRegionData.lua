--!strict
-- Faune d'ambiance par région (données réutilisables) : quelles espèces (de FauneModelIds, modèles déjà refaits),
-- où elles vivent, comment elles réagissent. Aucun effet sur le jeu : ni dégâts, ni butin, ni quête ; c'est du décor
-- vivant, joué côté client autour du joueur, avec très peu d'animaux animés à la fois.
-- `animal` : clé d'activité de logic/Faune (nocturne, crépusculaire, diurne). `kind` : « sol », « oiseau_sol »
-- (se lève en volée), « echassier » (rivage, s'envole), « poisson » (sous l'eau, file dans le courant).

export type Species = {
	id: string, -- clé de FauneModelIds.species
	animal: string,
	kind: string,
	weight: number,
	biomes: { string }, -- biomes de logic/Faune : prairie, lisiere, rivage ; « eau » pour les poissons
	group: { number },
	alert: number, -- studs : la tête se lève
	flee: number, -- studs : l'animal s'enfuit ou s'envole
	speed: number, -- studs par seconde en fuite
	size: number, -- studs, pour le volume de secours quand le modèle manque
}

export type Region = {
	region: string,
	species: { Species },
}

local FauneRegionData = {}

FauneRegionData.config = {
	cell = 120, -- côté d'une case de peuplement, studs
	attempts = 4, -- points tirés par case
	chance = 0.55,
	radius = 220, -- le client ne peuple que ce qui est plus près que ça
	despawn = 300,
	maxAlive = 10, -- animaux simultanés autour d'un joueur (volume compris)
	maxAnimated = 3, -- animaux qui bougent en même temps ; les autres tiennent la pose
	maxFish = 5, -- poissons visibles à la fois
	watch = 80, -- studs : au-delà, un animal n'est plus évalué
	townMargin = 140, -- jamais sur la place du village
	slopeMax = 0.35,
	shoreMax = 14, -- « rivage » : au plus à cette distance de l'eau
	fishDepth = 2.5, -- profondeur minimale pour voir un poisson
	-- Bruit des joueurs, rayon en studs : marcher, courir, sauter, frapper.
	noise = { walk = 6, run = 22, jump = 16, combat = 30 },
	noiseWake = 0.5, -- le bruit réveille un animal au repos s'il est dans cette part de son rayon
	restFactor = 0.5, -- au repos (nuit pour un diurne), les rayons d'alerte et de fuite sont réduits
	flightSeconds = 5, -- durée d'une fuite ou d'un envol avant de retrouver le calme
}

local function species(
	id: string,
	animal: string,
	kind: string,
	weight: number,
	biomes: { string },
	group: { number },
	alert: number,
	flee: number,
	speed: number,
	size: number
): Species
	return {
		id = id,
		animal = animal,
		kind = kind,
		weight = weight,
		biomes = biomes,
		group = group,
		alert = alert,
		flee = flee,
		speed = speed,
		size = size,
	}
end

local regions: { [string]: Region } = {
	-- REFONTE_CARTE 6.1 : cerf, lapin, renard, mouton, héron, perdrix ; les poissons sont visibles dans la rivière.
	val_d_aube = {
		region = "val_d_aube",
		species = {
			species(
				"faune_cerf",
				"cerf",
				"sol",
				5,
				{ "lisiere", "prairie" },
				{ 1, 3 },
				55,
				30,
				22,
				6.4
			),
			species(
				"faune_lapin",
				"lapin",
				"sol",
				9,
				{ "prairie", "lisiere" },
				{ 1, 3 },
				26,
				14,
				16,
				1.4
			),
			species(
				"faune_renard",
				"renard",
				"sol",
				3,
				{ "lisiere", "prairie" },
				{ 1, 1 },
				40,
				22,
				18,
				2.6
			),
			species("faune_mouton", "mouton", "sol", 6, { "prairie" }, { 3, 6 }, 22, 10, 9, 2.8),
			species(
				"faune_heron",
				"heron",
				"echassier",
				3,
				{ "rivage" },
				{ 1, 1 },
				45,
				26,
				24,
				3.2
			),
			species(
				"faune_perdrix",
				"perdrix",
				"oiseau_sol",
				5,
				{ "prairie" },
				{ 2, 5 },
				24,
				12,
				26,
				1.2
			),
			species("poisson_banc", "poisson", "poisson", 1, { "eau" }, { 2, 5 }, 14, 8, 10, 1.0),
		},
	},
}
FauneRegionData.regions = regions

function FauneRegionData.get(regionId: string): Region?
	return regions[regionId]
end

return FauneRegionData
