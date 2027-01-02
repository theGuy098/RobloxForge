--!strict
-- Récolte par région (données réutilisables) : où chaque ressource pousse, quels matériaux elle donne (identifiants
-- de MaterialCatalog, jamais inventés), comment le geste se joue, et les plafonds anti-abus. Une nouvelle région
-- n'est qu'une entrée de `regions` : GatherSpots et GatherRules ne connaissent aucun nom de lieu.
-- Les chiffres d'expérience viennent de simulations/params.json (section « activites », ligne « recolte ») :
-- tests/Recolte.spec.lua vérifie qu'ils restent d'accord.

local ServerConfig = require("./ServerConfig")

export type Gesture = {
	-- Durée de la jauge, en secondes (le marqueur va d'un bout à l'autre).
	duration: number,
	-- Zone idéale : position (0 à 1) du centre tirée dans [sweetMin, sweetMax], demi-largeur `width` (fraction).
	sweetMin: number,
	sweetMax: number,
	width: number,
}

export type Entry = {
	id: string,
	weight: number,
	-- Niveau de gisement minimal pour que ce matériau sorte.
	minLevel: number?,
	-- Fenêtre d'heures de jeu [de, à[ ; passe minuit si de > à.
	hours: { number }?,
	-- Biomes où l'entrée sort ; absent : partout où la sorte pousse.
	biomes: { string }?,
}

export type Kind = {
	tool: string, -- pioche, hache, panier, faucille
	respawn: number, -- secondes avant la repousse
	stock: number, -- unités d'un gisement neuf
	biomes: { [string]: number }, -- poids de placement par biome
	slope: { number }, -- pente (gradient) minimale et maximale
	shore: { number }, -- distance à l'eau (studs) minimale et maximale
	gesture: Gesture,
	-- Heures où la sorte est plus abondante (poids x boost).
	boostHours: { number }?,
	boost: number?,
	pool: { Entry },
}

export type Region = {
	region: string, -- identifiant de logic/Region
	center: { number }, -- x, z : le gisement est d'autant plus haut niveau qu'on s'en éloigne
	levelStep: number, -- studs par niveau de gisement
	levels: { number }, -- niveau minimal et maximal
	cell: number,
	attempts: number,
	chance: number,
	roadMargin: number, -- studs entre un gisement et le bord de route
	waterMargin: number, -- studs entre un gisement et l'eau
	keepOut: { { number } }, -- zones sans gisement : x, z, rayon
	kinds: { [string]: Kind },
	order: { string },
	-- Gisements posés à la main, en plus de ceux de la graine : là où le hasard en laisserait trop loin du village.
	spots: { { kind: string, x: number, z: number } }?,
	-- Drapeau à allumer, en plus de `recolte`, pour que la région serve. Absent : toujours.
	drapeau: string?,
}

local GatherRegions = {}

-- Règles communes à toutes les régions.
GatherRegions.rules = {
	promptDistance = 11, -- studs : distance de geste (sol à sol)
	slack = 4, -- tolérance de latence ajoutée à la distance, studs
	height = 14, -- écart vertical maximal, studs
	minGap = 0.8, -- secondes entre deux débuts de geste d'un même joueur
	maxPerMinute = 30, -- débuts de geste par minute
	minElapsed = 0.45, -- part de la durée avant laquelle une fin de geste est refusée
	grace = 2.5, -- secondes après la durée avant que la session expire
	hideRadius = 70, -- studs : un gisement ne repousse pas sous les yeux d'un joueur
	-- Plafonds glissants sur une heure.
	hourSeconds = 3600,
	unitsPerHour = 132, -- 120 unités par heure (params) + 10 %
	xpMinutesPerHour = 66, -- 60 minutes de combat + 10 % : au-delà, un geste ne donne plus d'expérience
	-- Unités par qualité : brut, soigné, fin (le fin gagne en rareté, pas en quantité).
	units = { 1, 2, 2 },
	fineRarityBoost = 2,
	-- Qualité : précision >= fineAt donne « fin », >= 0 « soigné », sinon « brut » ; mode simple : toujours « soigné ».
	fineAt = 0.6,
	-- Niveau minimal de gisement pour les matériaux de niveau 2 ou 3 (voir Entry.minLevel).
	levelOfMaterial = { 1, 6, 12 },
}

-- Expérience d'un geste, en minutes de combat équivalentes (params.json, activites.lignes.recolte.xp_par_geste).
GatherRegions.xpMinutesPerGesture = 0.95

local function entry(id: string, weight: number, minLevel: number?, hours: { number }?): Entry
	return { id = id, weight = weight, minLevel = minLevel, hours = hours }
end

local regions: { [string]: Region } = {
	val_d_aube = {
		region = "val_d_aube",
		center = { -250, 7150 },
		levelStep = 450,
		levels = { 1, 20 },
		cell = 150,
		attempts = 3,
		chance = 0.5,
		roadMargin = 10,
		waterMargin = 3,
		-- Place du village et Colosse : on n'y plante rien.
		-- Brèchemoulin et Auréval (rayons de docs/refonte/donnees/carte_orrevane.json) : rien ne pousse dans leurs rues.
		keepOut = {
			{ -250, 7150, 130 },
			{ -100, 7450, 90 },
			{ -2950, 5050, 600 },
			{ -1000, -1000, 4000 },
		},
		-- Le premier filon tiré par la graine est à 1 200 studs : quatre filons à 250-350 studs de la place.
		spots = {
			{ kind = "minerai", x = 40, z = 7000 },
			{ kind = "minerai", x = 90, z = 7090 },
			{ kind = "minerai", x = -480, z = 7000 },
			{ kind = "minerai", x = -440, z = 7320 },
		},
		order = { "arbre", "verger", "herbe", "champignon", "champ", "berge", "minerai" },
		kinds = {
			arbre = {
				tool = "hache",
				respawn = 240,
				stock = 4,
				biomes = {
					foret_feuillus = 4,
					bocage_agricole = 1.2,
					vallee_fluviale = 1,
					prairie_vallonnee = 0.4,
				},
				slope = { 0, 0.5 },
				shore = { 3, 1000 },
				gesture = { duration = 2.2, sweetMin = 0.5, sweetMax = 0.8, width = 0.14 },
				pool = {
					entry("bois_bois_de_orme_des_rives", 4),
					entry("bois_bois_de_chene_des_rives", 5),
					entry("bois_bois_de_frene_des_rives", 4),
					entry("bois_bois_de_tilleul_des_rives", 3),
					entry("bois_bois_de_hetre_des_rives", 3),
					entry("bois_bois_de_erable_des_rives", 2),
					entry("bois_bois_de_bouleau_des_rives", 2),
					entry("bois_bois_de_noyer_des_rives", 0.5),
					entry("bois_bois_de_if_des_rives", 0.4),
					entry("bois_ench_bois_de_orme_marin", 0.6, 12),
				},
			},
			verger = {
				tool = "panier",
				respawn = 200,
				stock = 4,
				biomes = { bocage_agricole = 3, prairie_vallonnee = 0.5 },
				slope = { 0, 0.3 },
				shore = { 6, 1000 },
				gesture = { duration = 1.6, sweetMin = 0.45, sweetMax = 0.75, width = 0.16 },
				pool = {
					entry("fruit_pomme_des_rives", 6),
					entry("fruit_noix_des_rives", 3),
					entry("fruit_melon_des_rives", 1),
				},
			},
			herbe = {
				tool = "faucille",
				respawn = 150,
				stock = 3,
				biomes = {
					prairie_vallonnee = 3,
					bocage_agricole = 1.5,
					vallee_fluviale = 1.5,
					lande_bruyere = 2,
					foret_feuillus = 0.6,
				},
				slope = { 0, 0.6 },
				shore = { 3, 1000 },
				-- La rosée du matin : les plantes sont plus nombreuses à l'aube.
				boostHours = { 5, 9 },
				boost = 1.6,
				gesture = { duration = 1.4, sweetMin = 0.4, sweetMax = 0.75, width = 0.17 },
				pool = {
					entry("herbe_sauge_des_rives", 5),
					entry("herbe_achillee_des_rives", 5),
					entry("herbe_pissenlit_des_rives", 5),
					entry("herbe_melisse_des_rives", 4),
					entry("herbe_millepertuis_des_rives", 3),
					entry("fleur_rose_sauvage", 2),
					entry("fleur_violette", 2),
					entry("herbe_aconit_des_rives", 0.6),
					entry("herbe_sang_de_dragon_herbe_des_rives", 0.15, 8, { 5, 8 }),
					entry("fleur_fleur_lunaire", 0.4, nil, { 20, 5 }),
				},
			},
			champignon = {
				tool = "panier",
				respawn = 180,
				stock = 3,
				biomes = { foret_feuillus = 4, vallee_fluviale = 0.8, bocage_agricole = 0.3 },
				slope = { 0, 0.5 },
				shore = { 4, 1000 },
				boostHours = { 17, 22 },
				boost = 1.5,
				gesture = { duration = 1.5, sweetMin = 0.45, sweetMax = 0.8, width = 0.15 },
				pool = {
					entry("champi_lycoperdon", 5),
					entry("champi_amanite_tue_mouches", 3),
					-- Sans lui, les quatre plats aux champignons de la cuisine du Val d'Aube seraient impossibles.
					entry("champi_pleurote", 3),
				},
			},
			champ = {
				tool = "faucille",
				respawn = 200,
				stock = 4,
				biomes = { bocage_agricole = 4, prairie_vallonnee = 0.8 },
				slope = { 0, 0.25 },
				shore = { 8, 1000 },
				gesture = { duration = 1.6, sweetMin = 0.5, sweetMax = 0.8, width = 0.16 },
				pool = {
					entry("cereale_ble", 6),
					entry("cereale_orge", 4),
					entry("fibre_lin_brut", 3),
					entry("legume_carotte", 4),
					entry("legume_navet", 3),
					entry("legume_poireau", 3),
					entry("legume_oignon", 3),
					entry("cereale_avoine", 2, 6),
				},
			},
			berge = {
				tool = "faucille",
				respawn = 160,
				stock = 3,
				biomes = { vallee_fluviale = 4, prairie_vallonnee = 0.6, bocage_agricole = 0.6 },
				slope = { 0, 0.5 },
				shore = { 3, 40 },
				gesture = { duration = 1.5, sweetMin = 0.4, sweetMax = 0.75, width = 0.16 },
				pool = {
					entry("fibre_lin_brut", 5),
					entry("herbe_millepertuis_des_rives", 2),
					entry("herbe_melisse_des_rives", 2),
					entry("fibre_chanvre_brut", 2, 6),
					entry("fibre_jute_brut", 1.5, 6),
				},
			},
			minerai = {
				tool = "pioche",
				respawn = 300,
				stock = 4,
				biomes = {
					hauts_pics_enneiges = 3,
					lande_bruyere = 2.5,
					foret_feuillus = 0.25,
					prairie_vallonnee = 0.25,
				},
				slope = { 0.25, 1.6 },
				shore = { 6, 1000 },
				gesture = { duration = 2.4, sweetMin = 0.55, sweetMax = 0.82, width = 0.12 },
				pool = {
					entry("minerai_minerai_de_fer", 6),
					entry("minerai_minerai_de_cuivre", 5),
					entry("minerai_minerai_de_etain", 4),
					entry("pierre_bloc_de_granit", 5),
					entry("pierre_bloc_de_ardoise", 4),
					entry("pierre_bloc_de_marbre", 1),
					entry("minerai_minerai_de_zinc", 2, 6),
					entry("pierre_bloc_de_calcaire", 2, 6),
					entry("gemme_amethyste_brute", 0.5),
					entry("gemme_topaze_brut", 0.3, 8),
				},
			},
		},
	},
}

-- Marches Sylvestres, autour de Hautépine (drapeau `repairesSylve`) : le bois de l'histoire et de quoi cueillir.
-- Mêmes gestes et mêmes outils qu'au Val d'Aube, matières de la Sylve.
local val = regions.val_d_aube.kinds
local function sylve(model: Kind, biomes: { [string]: number }, pool: { Entry }): Kind
	local kind = table.clone(model) :: any
	kind.biomes = biomes
	kind.pool = pool
	return kind
end

regions.marches_sylvestres = {
	region = "marches_sylvestres",
	drapeau = "repairesSylve",
	center = { -1000, -10750 },
	levelStep = 450,
	levels = { 15, 30 },
	cell = 150,
	attempts = 3,
	chance = 0.5,
	roadMargin = 10,
	waterMargin = 3,
	-- Le cœur de Hautépine ; ailleurs en ville, le service écarte les gisements pris dans un bâtiment.
	keepOut = { { -1000, -10750, 420 } },
	-- Quatre arbres à une demi-minute de Maëlis, pour que la quête ne fasse pas chercher.
	spots = {
		{ kind = "arbre", x = -560, z = -10700 },
		{ kind = "arbre", x = -520, z = -10820 },
		{ kind = "arbre", x = -600, z = -10560 },
		{ kind = "arbre", x = -470, z = -10640 },
	},
	order = { "arbre", "herbe", "champignon" },
	kinds = {
		arbre = sylve(
			val.arbre,
			{ foret_feuillus = 4, marais_tempere = 2, bois_feerique = 2, vallee_fluviale = 1 },
			{
				entry("bois_cendre", 8),
				entry("bois_bois_de_chene_de_la_sylve_grise", 4, 6),
				entry("bois_bois_de_pin_de_la_sylve_grise", 4, 6),
				entry("bois_bois_de_bouleau_de_la_sylve_grise", 3, 6),
				entry("bois_bois_de_frene_de_la_sylve_grise", 3, 6),
				entry("bois_bois_de_if_de_la_sylve_grise", 0.5, 6),
			}
		),
		herbe = sylve(
			val.herbe,
			{ foret_feuillus = 2, marais_tempere = 3, bois_feerique = 2, vallee_fluviale = 1.5 },
			{
				entry("herbe_fougere_de_la_sylve_grise", 5, 6),
				entry("herbe_bardane_de_la_sylve_grise", 4, 6),
				entry("herbe_thym_de_la_sylve_grise", 3, 6),
				entry("herbe_sauge_des_rives", 2),
			}
		),
		champignon = sylve(
			val.champignon,
			{ foret_feuillus = 4, marais_tempere = 2, bois_feerique = 2 },
			{ entry("champi_lycoperdon", 4), entry("champi_pleurote", 4) }
		),
	},
}
-- Côte des Brisants et Basses-Fanges (drapeau `repairesCote`) : mêmes gestes, matières du rivage et des brumes.
-- Quelques gisements posés près des villages ; le reste vient de la graine.
regions.cote_des_brisants = {
	region = "cote_des_brisants",
	drapeau = "repairesCote",
	center = { -27450, 1000 },
	levelStep = 600,
	levels = { 25, 40 },
	cell = 150,
	attempts = 3,
	chance = 0.5,
	roadMargin = 10,
	waterMargin = 3,
	keepOut = { { -27450, 1000, 220 } },
	spots = {
		{ kind = "arbre", x = -27150, z = 1000 },
		{ kind = "herbe", x = -27200, z = 1150 },
		{ kind = "berge", x = -27250, z = 800 },
		{ kind = "minerai", x = -27150, z = 850 },
	},
	order = { "arbre", "herbe", "berge", "minerai" },
	kinds = {
		arbre = sylve(
			val.arbre,
			{ prairie_vallonnee = 1, vallee_fluviale = 2, lande_bruyere = 0.5 },
			{
				entry("bois_bois_de_chene_des_rives", 5),
				entry("bois_bois_de_orme_des_rives", 4),
				entry("bois_ench_bois_de_orme_marin", 1, 6),
			}
		),
		herbe = sylve(
			val.herbe,
			{ prairie_vallonnee = 2, lande_bruyere = 3, plages_dunes_cotieres = 1 },
			{
				entry("herbe_sauge_des_rives", 4),
				entry("herbe_achillee_des_rives", 4),
				entry("fleur_fleur_de_sel", 3),
			}
		),
		berge = sylve(
			val.berge,
			{ plages_dunes_cotieres = 3, cote_rocheuse = 1, vallee_fluviale = 3 },
			{
				entry("fibre_lin_brut", 5),
				entry("fibre_chanvre_brut", 3, 6),
				entry("herbe_melisse_des_rives", 2),
			}
		),
		minerai = sylve(
			val.minerai,
			{ cote_rocheuse = 3, lande_bruyere = 2, plages_dunes_cotieres = 0.3 },
			{
				entry("minerai_minerai_de_fer", 6),
				entry("minerai_minerai_de_etain", 4),
				entry("pierre_bloc_de_granit", 4),
				entry("gemme_aigue_marine_brute", 0.4, 6),
			}
		),
	},
}
-- La côte est basse : le minerai y vient aussi à plat.
regions.cote_des_brisants.kinds.minerai.slope = { 0, 1.6 }

regions.basses_fanges = {
	region = "basses_fanges",
	drapeau = "repairesCote",
	center = { 17250, 16600 },
	levelStep = 500,
	levels = { 38, 58 },
	cell = 150,
	attempts = 3,
	chance = 0.5,
	roadMargin = 10,
	waterMargin = 3,
	keepOut = { { 17250, 16600, 220 } },
	spots = {
		{ kind = "herbe", x = 17000, z = 16500 },
		{ kind = "herbe", x = 17050, z = 16750 },
		{ kind = "champignon", x = 17000, z = 16620 },
		{ kind = "arbre", x = 16980, z = 16350 },
	},
	order = { "arbre", "herbe", "champignon" },
	kinds = {
		arbre = sylve(
			val.arbre,
			{ marais_tempere = 3, mangrove = 2, foret_feuillus = 2, vallee_fluviale = 1 },
			{
				entry("bois_bois_de_saule_des_brumes", 5),
				entry("bois_bois_de_frene_des_brumes", 4),
				entry("bois_bois_de_if_des_brumes", 0.5, 6),
			}
		),
		herbe = sylve(val.herbe, { marais_tempere = 4, mangrove = 3, vallee_fluviale = 2 }, {
			entry("herbe_romarin_des_brumes", 4),
			entry("herbe_sauge_des_brumes", 4),
			entry("herbe_millepertuis_des_brumes", 3),
			entry("reactif_tourbe", 2),
		}),
		champignon = sylve(
			val.champignon,
			{ marais_tempere = 3, mangrove = 2, foret_feuillus = 3 },
			{
				entry("champi_amanite_tue_mouches", 4),
				entry("champi_pleurote", 4),
			}
		),
	},
}
-- Récolte des régions lointaines (drapeau `recolteRegions`).
if ServerConfig.features.recolteRegions then
	regions.steppes_d_ocre = require("./recolte/SteppesOcre") :: any
	regions.mer_de_sable = require("./recolte/MerDeSable") :: any
	regions.couronne_blanche = require("./recolte/CouronneBlanche") :: any
	regions.verte_demesure = require("./recolte/VerteDemesure") :: any
	regions.terres_de_braise = require("./recolte/TerresDeBraise") :: any
	regions.confins_brises = require("./recolte/ConfinsBrises") :: any
end
GatherRegions.regions = regions

-- Région de récolte par identifiant de Region.regionAt ; nil si la région n'a pas de table (l'ancien plan reste).
function GatherRegions.get(regionId: string): Region?
	return regions[regionId]
end

return GatherRegions
