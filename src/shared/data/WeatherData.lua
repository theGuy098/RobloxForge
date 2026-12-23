--!strict
-- Données météo de Valdrenne : états, poids par région et effets sur le jeu.
-- Les identifiants de régions sont ceux de ContinentData.regions (ce sont les vrais biomes du continent :
-- le spawn, le terrain et la zone de chasse en dépendent déjà). Les noms des états suivent la bible du monde.
-- Aucune logique ici : src/shared/logic/Weather.lua tire les états.

export type StateDef = {
	label: string,
	-- Un état extrême ne peut pas suivre un autre état extrême (voir Weather.lua).
	extreme: boolean,
	-- Multiplicateurs à pleine intensité (1 = pas d'effet) : visibilité lointaine et vitesse de déplacement.
	visibility: number,
	moveSpeed: number,
	-- Particules à partir d'une intensité de 0,25 ; nil = aucune particule.
	particle: string?,
}

export type Particle = {
	rate: number, -- particules par seconde à pleine intensité
	lifeMin: number, -- secondes
	lifeMax: number,
	speedMin: number, -- studs par seconde
	speedMax: number,
	size: number, -- studs
	transparency: number,
	color: { number }, -- RGB 0 à 255
	acceleration: { number }, -- studs par seconde carrée : x, y, z
	spread: number, -- degrés
}

local WeatherData = {}

-- Une tranche de 10 minutes de jeu : l'état ne change qu'aux frontières de tranche.
WeatherData.SLOT_SECONDS = 600
-- Durée du fondu entre deux tranches : l'intensité descend puis remonte, sans saut.
WeatherData.TRANSITION_SECONDS = 60
-- Intensité minimale d'un état non « clair », pour qu'un épisode se remarque toujours.
WeatherData.MIN_INTENSITY = 0.3

WeatherData.states = {
	clair = { label = "Ciel clair", extreme = false, visibility = 1, moveSpeed = 1, particle = nil },
	nuageux = {
		label = "Ciel couvert",
		extreme = false,
		visibility = 0.95,
		moveSpeed = 1,
		particle = nil,
	},
	pluie = {
		label = "Pluie",
		extreme = false,
		visibility = 0.9,
		moveSpeed = 0.96,
		particle = "pluie",
	},
	orage = {
		label = "Orage",
		extreme = true,
		visibility = 0.75,
		moveSpeed = 0.92,
		particle = "pluie",
	},
	brouillard = {
		label = "Brouillard",
		extreme = false,
		visibility = 0.6,
		moveSpeed = 0.95,
		particle = nil,
	},
	neige = {
		label = "Neige",
		extreme = false,
		visibility = 0.8,
		moveSpeed = 0.9,
		particle = "neige",
	},
	tempete_sable = {
		label = "Tempête de sable",
		extreme = true,
		visibility = 0.5,
		moveSpeed = 0.85,
		particle = "sable",
	},
	cendres = {
		label = "Pluie de cendres",
		extreme = true,
		visibility = 0.7,
		moveSpeed = 0.95,
		particle = "cendres",
	},
} :: { [string]: StateDef }

-- Part du plafond de particules vivantes (VfxPool.particleCap, qui suit le préréglage de qualité) que la
-- météo peut occuper : le reste est laissé aux effets de combat. Les émetteurs de météo ne sont pas dans
-- la comptabilité de VfxPool ; cette part garde donc le total sous le plafond mobile du préréglage.
WeatherData.PARTICLE_SHARE = 0.4

-- Réglage des particules par type de météo. Les durées de vie sont courtes : une particule qui vit plus
-- longtemps que la chute de la zone d'émission (30 studs) ne sert à rien et pèse dans le budget.
WeatherData.particles = {
	pluie = {
		rate = 140,
		lifeMin = 0.7,
		lifeMax = 0.9,
		speedMin = 55,
		speedMax = 65,
		size = 0.15,
		transparency = 0.5,
		color = { 170, 190, 220 },
		acceleration = { 0, -30, 0 },
		spread = 2,
	},
	neige = {
		rate = 60,
		lifeMin = 4,
		lifeMax = 5,
		speedMin = 6,
		speedMax = 8,
		size = 0.35,
		transparency = 0.2,
		color = { 245, 250, 255 },
		acceleration = { 2, -1, 0 },
		spread = 25,
	},
	cendres = {
		rate = 50,
		lifeMin = 4,
		lifeMax = 5,
		speedMin = 5,
		speedMax = 7,
		size = 0.5,
		transparency = 0.4,
		color = { 150, 120, 100 },
		acceleration = { 1, -1, 0 },
		spread = 25,
	},
	sable = {
		rate = 220,
		lifeMin = 1,
		lifeMax = 1.4,
		speedMin = 40,
		speedMax = 50,
		size = 0.25,
		transparency = 0.35,
		color = { 214, 186, 130 },
		acceleration = { 35, 0, 0 },
		spread = 8,
	},
} :: { [string]: Particle }

-- Poids entiers par région, chacun totalisant 100 : une région = une distribution de temps.
-- L'ordre de chaque liste fixe le tirage : le réordonner changerait la météo d'une même graine.
-- La brume règne dans la Sylve et la Brume-Noire, la neige au col et sur la couronne,
-- les cendres près du volcan, les tempêtes dans le désert.
WeatherData.weights = {
	rives = {
		{ "clair", 40 },
		{ "nuageux", 30 },
		{ "pluie", 20 },
		{ "orage", 5 },
		{ "brouillard", 5 },
	},
	champs_de_sel = { { "clair", 50 }, { "nuageux", 30 }, { "pluie", 10 }, { "brouillard", 10 } },
	sylve_grise = {
		{ "clair", 25 },
		{ "nuageux", 25 },
		{ "brouillard", 30 },
		{ "pluie", 15 },
		{ "orage", 5 },
	},
	brume_noire = {
		{ "brouillard", 40 },
		{ "pluie", 25 },
		{ "nuageux", 20 },
		{ "orage", 10 },
		{ "clair", 5 },
	},
	col_noir = {
		{ "neige", 35 },
		{ "nuageux", 25 },
		{ "brouillard", 15 },
		{ "orage", 10 },
		{ "clair", 15 },
	},
	sablerune = {
		{ "clair", 40 },
		{ "tempete_sable", 30 },
		{ "nuageux", 15 },
		{ "brouillard", 15 },
	},
	cendres_vives = {
		{ "cendres", 40 },
		{ "nuageux", 20 },
		{ "clair", 15 },
		{ "orage", 15 },
		{ "brouillard", 10 },
	},
	couronne_blanche = { { "neige", 40 }, { "nuageux", 25 }, { "clair", 20 }, { "brouillard", 15 } },
	antique_couronne = {
		{ "clair", 40 },
		{ "nuageux", 30 },
		{ "pluie", 15 },
		{ "brouillard", 10 },
		{ "orage", 5 },
	},
} :: { [string]: { { any } } }

return WeatherData
