--!strict
-- Ambiance par région et par ville (drapeau `ambianceRegions`) : données seules.
-- Logique : logic/AmbianceRegions.lua. Les couches sonores n'emploient que des sons déjà dans SfxData.sounds ;
-- plusieurs sont des remplaçants (liste des manques : docs/reprise/branchement/ambiance_regions.md).
-- La lumière des régions, de l'heure et de la météo vit déjà dans LightingMoodsData : ici, seulement la ville et
-- le choix de l'intérieur d'un donjon.

export type Part = { sound: string, volume: number, pitch: number?, length: number? }
export type Layer = {
	-- "boucle" : jouée en continu. "ponctuel" : un des `parts` toutes les `min` à `max` secondes.
	kind: string,
	-- Famille : "vent", "faune", "ville", "eau", "feu", "pluie" ; décide ce que la pluie, la ville ou un toit coupent.
	family: string,
	-- Poids dans le plafond de sons : le plus grand est gardé.
	priority: number,
	parts: { Part },
	min: number?,
	max: number?,
}
export type Levels = { [string]: number }
export type Profile = {
	jour: Levels,
	nuit: Levels,
	-- Gains des couches d'AudioBaladeController (fichiers pas encore envoyés).
	balade: { vent: number, grillons: number },
}

local Data = {}

local function loop(
	family: string,
	priority: number,
	sound: string,
	volume: number,
	pitch: number
): Layer
	return {
		kind = "boucle",
		family = family,
		priority = priority,
		parts = { { sound = sound, volume = volume, pitch = pitch } },
	}
end

local function now_and_then(
	family: string,
	priority: number,
	min: number,
	max: number,
	parts: { Part }
): Layer
	return {
		kind = "ponctuel",
		family = family,
		priority = priority,
		min = min,
		max = max,
		parts = parts,
	}
end

Data.layers = {
	brise = loop("vent", 5, "wind", 0.12, 0.6),
	grand_vent = loop("vent", 5, "wind", 0.16, 0.85),
	vent_sec = loop("vent", 5, "wind", 0.11, 1.15),
	vent_grave = loop("vent", 5, "wind", 0.13, 0.4),
	eau = loop("eau", 6, "drip", 0.5, 1),
	pluie = loop("pluie", 8, "drip", 0.55, 1.8),
	oiseaux = now_and_then("faune", 4, 4, 11, {
		{ sound = "bird1", volume = 0.3 },
		{ sound = "bird2", volume = 0.3 },
		{ sound = "bird3", volume = 0.3 },
	}),
	chouette = now_and_then("faune", 3, 9, 22, { { sound = "caw", volume = 0.12, pitch = 0.6 } }),
	mouettes = now_and_then("faune", 4, 5, 13, {
		{ sound = "caw", volume = 0.14, pitch = 1.4 },
		{ sound = "caw", volume = 0.09, pitch = 1.6 },
	}),
	rapaces = now_and_then("faune", 3, 10, 24, { { sound = "caw", volume = 0.14, pitch = 0.8 } }),
	clapotis = now_and_then("eau", 3, 3, 9, {
		{ sound = "water", volume = 0.18, pitch = 0.8, length = 1.5 },
		{ sound = "water", volume = 0.14, pitch = 1.1, length = 1 },
	}),
	gouttes = now_and_then("eau", 4, 1.5, 5, {
		{ sound = "water", volume = 0.14, pitch = 1.7, length = 0.5 },
		{ sound = "water", volume = 0.1, pitch = 2, length = 0.4 },
	}),
	ville = now_and_then("ville", 4, 7, 16, {
		{ sound = "door", volume = 0.12, pitch = 0.8 },
		{ sound = "cupboard", volume = 0.1, pitch = 0.9, length = 2 },
		{ sound = "coins", volume = 0.08, pitch = 1.1, length = 1.5 },
	}),
	feu = now_and_then("feu", 7, 0.08, 0.45, {
		{ sound = "snap", volume = 0.18, pitch = 0.45 },
		{ sound = "snap", volume = 0.1, pitch = 0.7 },
		{ sound = "snap", volume = 0.14, pitch = 0.58 },
	}),
	braises = now_and_then("feu", 4, 0.8, 3, {
		{ sound = "snap", volume = 0.14, pitch = 0.3 },
		{ sound = "snap", volume = 0.1, pitch = 0.4 },
	}),
} :: { [string]: Layer }

local function profile(jour: Levels, nuit: Levels, vent: number, grillons: number): Profile
	return { jour = jour, nuit = nuit, balade = { vent = vent, grillons = grillons } }
end

-- Les dix régions de RegionMap, plus Cruxmont (montagne minière, dans la Verte Démesure).
Data.regions = {
	val_d_aube = profile({ brise = 0.6, oiseaux = 1 }, { brise = 1, chouette = 0.3 }, 1, 1),
	marches_sylvestres = profile(
		{ brise = 0.5, oiseaux = 1, clapotis = 0.2 },
		{ brise = 0.7, chouette = 1 },
		0.7,
		0.8
	),
	cote_des_brisants = profile(
		{ grand_vent = 0.7, mouettes = 1, clapotis = 0.6 },
		{ grand_vent = 0.8, clapotis = 0.7 },
		1,
		0.4
	),
	basses_fanges = profile(
		{ brise = 0.3, clapotis = 1, rapaces = 0.3 },
		{ brise = 0.4, clapotis = 0.8, chouette = 0.8 },
		0.5,
		1
	),
	steppes_d_ocre = profile(
		{ vent_sec = 0.6, rapaces = 0.7, oiseaux = 0.3 },
		{ brise = 0.8, chouette = 0.3 },
		1,
		0.8
	),
	mer_de_sable = profile({ vent_sec = 0.8, rapaces = 0.5 }, { vent_grave = 0.6 }, 1, 0),
	couronne_blanche = profile({ grand_vent = 0.9, rapaces = 0.2 }, { grand_vent = 1 }, 1, 0),
	verte_demesure = profile(
		{ brise = 0.3, oiseaux = 1, clapotis = 0.5, gouttes = 0.3 },
		{ brise = 0.4, chouette = 0.8, clapotis = 0.5 },
		0.5,
		1
	),
	cruxmont = profile(
		{ grand_vent = 0.6, rapaces = 0.5, braises = 0.2 },
		{ grand_vent = 0.8, braises = 0.3 },
		0.8,
		0.2
	),
	terres_de_braise = profile(
		{ vent_grave = 0.8, braises = 1 },
		{ vent_grave = 0.8, braises = 1 },
		0.6,
		0
	),
	confins_brises = profile({ vent_grave = 1 }, { vent_grave = 1, chouette = 0.3 }, 0.6, 0),
} :: { [string]: Profile }

-- Les villes de RegionMap : ce que la ville ajoute (niveaux de jour ; la nuit, la part de `nightTown`).
Data.towns = {
	aureval = { ville = 1 },
	val_daube = { ville = 0.8 },
	brechemoulin = { ville = 0.6, clapotis = 0.5 },
	hautepine = { ville = 0.9 },
	port_de_mareval = { ville = 1, mouettes = 0.8 },
	anse_aux_mouettes = { ville = 0.5, mouettes = 1 },
	croquevase = { ville = 0.8, clapotis = 0.7 },
	selvent = { ville = 0.8 },
	cantelame = { ville = 1 },
	vigile_sur_neige = { ville = 0.7, braises = 0.4 },
	feuillancre = { ville = 0.8, oiseaux = 0.6 },
	cruxmont = { ville = 0.9, braises = 0.5 },
	brasillon = { ville = 0.8, braises = 0.7 },
	dernier_feu = { braises = 1, ville = 0.3 },
} :: { [string]: Levels }

-- En ville : la faune et le vent se font plus discrets, la vie de la ville se calme la nuit.
Data.town = { wildlife = 0.35, wind = 0.5, night = 0.35 }
-- Sous un toit : vent et pluie étouffés, plus de faune dehors.
Data.indoors = { vent = 0.2, faune = 0, ville = 0.3, eau = 0.5, pluie = 0.4, feu = 1 }

-- Météo (états de WeatherData) : facteurs par famille et couches ajoutées, à pleine intensité.
Data.weather = {
	pluie = { factors = { faune = 0.2, feu = 0.5 }, add = { pluie = 0.85 } },
	orage = { factors = { faune = 0, feu = 0.4 }, add = { pluie = 1, grand_vent = 0.8 } },
	neige = { factors = { faune = 0.3 }, add = { grand_vent = 0.4 } },
	brouillard = { factors = { vent = 0.7, faune = 0.7 }, add = {} },
	tempete_sable = { factors = { faune = 0 }, add = { vent_sec = 1 } },
	cendres = { factors = { faune = 0.2 }, add = { vent_grave = 0.8 } },
} :: { [string]: { factors: Levels, add: Levels } }

-- Donjons : le dehors se tait. Clé = `theme` de DungeonData.
Data.dungeons = {
	cave = { interior = "grotte", levels = { vent_grave = 0.4, gouttes = 1 } },
	forteresse = { interior = "donjon_pierre", levels = { vent_grave = 0.7, gouttes = 0.3 } },
	ruine = { interior = "donjon_pierre", levels = { vent_grave = 0.6, gouttes = 0.5 } },
	marais = { interior = "donjon_noye", levels = { eau = 0.6, gouttes = 0.8, clapotis = 0.6 } },
	glace = { interior = "donjon_givre", levels = { grand_vent = 0.5, vent_grave = 0.6 } },
	braise = { interior = "donjon_braise", levels = { vent_grave = 0.7, braises = 1 } },
	corrompu = { interior = "donjon_corrompu", levels = { vent_grave = 1, gouttes = 0.2 } },
} :: { [string]: { interior: string, levels: Levels } }
Data.defaultDungeon = "forteresse"
-- Emplacement des salles (DungeonLocalHost : BASE, SLOT_SPACING, SLOTS).
Data.dungeonArea = { x = -70000, z = -70000, spacing = 1200, slots = 8, depth = 5000 }

-- Lumière en ville : on voit un peu plus loin, les lanternes débordent un peu.
Data.townMood = { mul = { atmosphereStart = 1.25 }, add = { bloomIntensity = 0.05 } }

-- Combat : l'ambiance s'efface, les animaux et la ville se taisent.
Data.combat = { duck = 0.4, muted = { faune = true, ville = true }, hold = 8, range = 40 }
-- Frontières (studs) : il faut dépasser la limite de cette marge pour changer, sans va-et-vient.
Data.margin = { region = 96, town = 60 }
-- Secondes d'un fondu complet : passage ordinaire, et entrée en combat.
Data.fadeSeconds = { normal = 5, combat = 1.2 }
-- Couches d'ambiance audibles en même temps (boucles et ponctuels) ; boucles d'AudioBalade avec le drapeau.
Data.maxLayers = { pc = 5, mobile = 3 }
Data.waterRange = 60
Data.fireRange = 45

return Data
