--!strict
-- Ambiances posées par-dessus la lumière de l'heure (LightingData) : régions, météo, intérieurs. Données pures.
-- Logique : logic/LightingMoods.lua ; application : LightingRig.goals (option `moods`), AtmosphereController.
--
-- Une ambiance ne remplace pas l'heure, elle la teinte : on reconnaît Orrevane partout, à toute heure. Les couleurs
-- `air`, `far`, `sun`, `cloud`, `shadow` ne donnent que la TEINTE : leur force lumineuse reste celle de l'heure (la nuit
-- reste sombre, le sol garde sa lisibilité). `set` donne au contraire une valeur entière : réservé aux intérieurs.
-- Couleurs des régions : docs/refonte/REFONTE_CARTE.md §6 (dominante, ombre, accent).

export type RGB = { number }
-- Teinte et part empruntée, de 0 à 1 : { r, g, b, part }.
export type Tinted = { number }
export type Mood = {
	air: Tinted?, -- brume du côté du soleil (Atmosphere.Color)
	far: Tinted?, -- brume à l'opposé (Atmosphere.Decay)
	shadow: Tinted?, -- ombres (Ambient et OutdoorAmbient), à luminance égale
	sun: Tinted?, -- lumière directe (ColorShift_Top)
	cloud: Tinted?,
	tint: Tinted?, -- voile d'étalonnage (TintColor), prudence : il touche tout
	water: Tinted?, -- couleur de l'eau en plein jour ; assombrie avec l'heure
	add: { [string]: number }?, -- ajouts aux champs numériques de l'heure
	mul: { [string]: number }?, -- facteurs
	set: { [string]: any }?, -- valeurs entières (nombre ou RGB)
	-- Lueurs du feuillage et des sources sauvages, et teinte des rayons.
	glow: RGB?,
	shaft: RGB?,
}

local LightingMoodsData = {}

-- Clarté (canal le plus fort) de l'eau à midi dans LightingData : sert à assombrir l'eau d'une région avec l'heure.
LightingMoodsData.WATER_NOON_VALUE = 104

-- Temps de passage d'une ambiance à l'autre (secondes) : frontière de région, météo, porte d'un intérieur.
LightingMoodsData.FADE_REGION = 16
LightingMoodsData.FADE_WEATHER = 8
LightingMoodsData.FADE_INTERIOR = 1.6
-- Lumière d'après la pluie : tenue puis fondue (secondes) quand une pluie ou un orage s'arrête.
LightingMoodsData.AFTER_RAIN_SECONDS = 150
LightingMoodsData.RAINY = { pluie = true, orage = true } :: { [string]: boolean }

LightingMoodsData.DEFAULT_REGION = "val_d_aube"

-- Les dix régions (identifiants de docs/refonte/donnees/carte_orrevane.json), plus Cruxmont, la montagne minière.
LightingMoodsData.regions = {
	-- La base commune a été réglée ici : seules les lueurs portent l'accent lanterne.
	val_d_aube = { glow = { 255, 166, 72 } },
	marches_sylvestres = {
		air = { 190, 214, 164, 0.55 },
		far = { 112, 160, 190, 0.55 },
		shadow = { 84, 124, 134, 0.45 },
		water = { 18, 62, 54, 0.7 },
		add = { atmosphereDensity = 0.08, cloudCover = 0.12, gradeContrast = 0.03 },
		mul = { atmosphereStart = 0.4 },
		glow = { 185, 214, 122 },
		shaft = { 236, 246, 196 },
	},
	cote_des_brisants = {
		air = { 242, 236, 222, 0.55 },
		far = { 112, 150, 220, 0.55 },
		shadow = { 104, 130, 156, 0.35 },
		sun = { 255, 242, 218, 0.25 },
		water = { 12, 92, 114, 0.8 },
		add = {
			atmosphereDensity = 0.02,
			cloudCover = 0.08,
			environmentSpecular = 0.12,
			waterWaves = 0.25,
		},
		glow = { 232, 162, 74 },
	},
	basses_fanges = {
		air = { 206, 190, 138, 0.6 },
		far = { 146, 130, 170, 0.5 },
		shadow = { 98, 116, 104, 0.5 },
		water = { 40, 44, 26, 0.85 },
		add = {
			atmosphereDensity = 0.12,
			atmosphereHaze = 0.2,
			cloudCover = 0.16,
			gradeSaturation = -0.05,
		},
		mul = { atmosphereStart = 0.25, brightness = 0.88 },
		glow = { 200, 143, 176 },
		shaft = { 244, 224, 170 },
	},
	steppes_d_ocre = {
		air = { 255, 204, 136, 0.6 },
		far = { 176, 140, 206, 0.5 },
		shadow = { 150, 116, 112, 0.35 },
		sun = { 255, 206, 138, 0.45 },
		water = { 22, 82, 92, 0.6 },
		tint = { 255, 244, 228, 0.5 },
		add = { cloudCover = -0.18, atmosphereDensity = -0.02, gradeSaturation = 0.02 },
		mul = { atmosphereStart = 1.3 },
		glow = { 216, 72, 58 },
	},
	mer_de_sable = {
		air = { 250, 214, 156, 0.65 },
		far = { 170, 134, 206, 0.55 },
		shadow = { 142, 118, 170, 0.5 },
		sun = { 255, 224, 166, 0.45 },
		water = { 14, 118, 124, 0.85 },
		add = {
			cloudCover = -0.32,
			atmosphereDensity = 0.02,
			bloomIntensity = 0.12,
			exposure = -0.05,
		},
		mul = { brightness = 1.08 },
		glow = { 127, 196, 192 },
	},
	couronne_blanche = {
		air = { 224, 232, 250, 0.6 },
		far = { 128, 156, 240, 0.6 },
		shadow = { 118, 146, 200, 0.5 },
		sun = { 255, 236, 208, 0.25 },
		water = { 20, 70, 108, 0.7 },
		tint = { 244, 248, 255, 0.6 },
		-- La neige renvoie beaucoup de lumière : exposition baissée, sinon elle brûle à midi.
		add = {
			exposure = -0.12,
			atmosphereDensity = 0.02,
			gradeContrast = 0.03,
			cloudCover = 0.05,
		},
		glow = { 217, 181, 109 },
	},
	verte_demesure = {
		air = { 176, 216, 146, 0.5 },
		far = { 88, 150, 176, 0.5 },
		shadow = { 78, 132, 116, 0.5 },
		sun = { 255, 240, 182, 0.3 },
		water = { 10, 82, 66, 0.85 },
		add = { atmosphereDensity = 0.08, cloudCover = 0.1, gradeSaturation = 0.03 },
		mul = { atmosphereStart = 0.45 },
		glow = { 224, 122, 155 },
		shaft = { 250, 246, 190 },
	},
	cruxmont = {
		-- Gris bleu réchauffé par la rouille des mines.
		air = { 212, 190, 188, 0.55 },
		far = { 110, 126, 190, 0.55 },
		shadow = { 118, 130, 152, 0.45 },
		water = { 22, 56, 72, 0.7 },
		add = { atmosphereDensity = 0.05, cloudCover = 0.12, gradeSaturation = -0.04 },
		glow = { 176, 96, 58 },
	},
	terres_de_braise = {
		air = { 224, 120, 78, 0.65 },
		far = { 104, 74, 118, 0.6 },
		shadow = { 132, 98, 108, 0.5 },
		sun = { 255, 172, 112, 0.5 },
		cloud = { 118, 90, 92, 0.7 },
		water = { 44, 24, 26, 0.85 },
		tint = { 255, 238, 230, 0.5 },
		add = {
			atmosphereDensity = 0.08,
			cloudCover = 0.24,
			gradeContrast = 0.04,
			bloomIntensity = 0.15,
		},
		mul = { atmosphereStart = 0.45, brightness = 0.9 },
		glow = { 255, 106, 43 },
		shaft = { 255, 176, 124 },
	},
	confins_brises = {
		air = { 176, 144, 206, 0.6 },
		far = { 92, 74, 164, 0.65 },
		shadow = { 118, 104, 156, 0.55 },
		sun = { 244, 216, 206, 0.4 },
		cloud = { 150, 128, 176, 0.5 },
		water = { 30, 20, 54, 0.85 },
		add = { atmosphereDensity = 0.07, cloudCover = 0.16, gradeSaturation = -0.12 },
		mul = { atmosphereStart = 0.5, brightness = 0.88 },
		glow = { 233, 196, 106 },
		shaft = { 226, 206, 250 },
	},
} :: { [string]: Mood }

-- Régions de l'ancien continent (ContinentData.regions) tant que la nouvelle carte ne donne pas les siennes.
LightingMoodsData.legacy = {
	rives = "val_d_aube",
	champs_de_sel = "cote_des_brisants",
	sylve_grise = "marches_sylvestres",
	brume_noire = "basses_fanges",
	col_noir = "couronne_blanche",
	sablerune = "mer_de_sable",
	cendres_vives = "terres_de_braise",
	couronne_blanche = "couronne_blanche",
	antique_couronne = "val_d_aube",
} :: { [string]: string }

-- Climat de chaque région de la nouvelle carte : clé de WeatherData.weights, qui ne connaît que l'ancien continent.
LightingMoodsData.climates = {
	val_d_aube = "rives",
	marches_sylvestres = "sylve_grise",
	cote_des_brisants = "champs_de_sel",
	basses_fanges = "brume_noire",
	steppes_d_ocre = "rives",
	mer_de_sable = "sablerune",
	couronne_blanche = "couronne_blanche",
	verte_demesure = "sylve_grise",
	cruxmont = "col_noir",
	terres_de_braise = "cendres_vives",
	confins_brises = "brume_noire",
} :: { [string]: string }

-- Météo, à pleine intensité. La perte de vue (densité, luminosité) vient déjà de WeatherData.visibility : ici, la couleur.
LightingMoodsData.weather = {
	nuageux = {
		shadow = { 140, 148, 172, 0.4 },
		add = { cloudCover = 0.26, bloomIntensity = -0.1 },
		mul = { brightness = 0.78, raysIntensity = 0.4 },
	},
	pluie = {
		air = { 164, 180, 206, 0.65 },
		far = { 106, 118, 184, 0.6 },
		shadow = { 122, 138, 176, 0.55 },
		cloud = { 150, 160, 184, 0.7 },
		tint = { 242, 247, 255, 0.7 },
		-- Tout est mouillé : les reflets montent, les couleurs foncent au lieu de blanchir.
		add = {
			cloudCover = 0.36,
			environmentSpecular = 0.2,
			gradeContrast = 0.04,
			waterWaves = 0.12,
		},
		mul = { brightness = 0.62, atmosphereStart = 0.5, bloomIntensity = 0.8 },
	},
	orage = {
		air = { 128, 122, 168, 0.75 },
		far = { 74, 72, 142, 0.7 },
		shadow = { 112, 118, 166, 0.6 },
		cloud = { 88, 86, 120, 0.85 },
		tint = { 238, 240, 255, 0.8 },
		add = {
			cloudCover = 0.44,
			environmentSpecular = 0.25,
			gradeContrast = 0.08,
			exposure = -0.08,
			waterWaves = 0.35,
		},
		mul = { brightness = 0.45, atmosphereStart = 0.5 },
	},
	brouillard = {
		air = { 224, 226, 234, 0.6 },
		far = { 176, 184, 224, 0.6 },
		shadow = { 150, 156, 176, 0.4 },
		add = { atmosphereDensity = 0.1, atmosphereHaze = 0.4, gradeContrast = -0.02 },
		mul = { atmosphereStart = 0.12, brightness = 0.8, atmosphereOffset = 0 },
	},
	neige = {
		air = { 220, 228, 246, 0.65 },
		far = { 150, 166, 226, 0.6 },
		shadow = { 138, 158, 206, 0.55 },
		cloud = { 206, 214, 232, 0.6 },
		tint = { 244, 248, 255, 0.7 },
		add = { cloudCover = 0.34, atmosphereDensity = 0.04 },
		mul = { brightness = 0.78, atmosphereStart = 0.4 },
	},
	tempete_sable = {
		air = { 236, 164, 84, 0.9 },
		far = { 190, 116, 76, 0.85 },
		shadow = { 170, 126, 96, 0.6 },
		sun = { 255, 176, 96, 0.7 },
		cloud = { 206, 150, 96, 0.8 },
		tint = { 255, 236, 210, 0.8 },
		add = { atmosphereDensity = 0.1, atmosphereHaze = 0.8, cloudCover = 0.2 },
		mul = { atmosphereStart = 0.1, atmosphereOffset = 0 },
	},
	cendres = {
		air = { 170, 120, 104, 0.75 },
		far = { 92, 74, 104, 0.7 },
		shadow = { 128, 112, 124, 0.5 },
		sun = { 255, 150, 96, 0.6 },
		cloud = { 104, 88, 92, 0.85 },
		add = { cloudCover = 0.34, gradeSaturation = -0.06, bloomIntensity = 0.1 },
		mul = { brightness = 0.7, atmosphereStart = 0.4 },
	},
} :: { [string]: Mood }

-- Juste après la pluie : air lavé, soleil franc, tout brille, horizon bleu profond.
LightingMoodsData.afterRain = {
	air = { 255, 222, 172, 0.45 },
	far = { 112, 112, 240, 0.5 },
	sun = { 255, 214, 150, 0.5 },
	add = {
		environmentSpecular = 0.3,
		gradeSaturation = 0.06,
		gradeContrast = 0.05,
		bloomIntensity = 0.25,
		raysIntensity = 0.12,
	},
	mul = { atmosphereDensity = 0.75, atmosphereStart = 1.3, brightness = 1.12 },
} :: Mood

-- Intérieurs et donjons. Le toit arrête le soleil : l'ambiance fait l'essentiel, les rayons et les sources chaudes le
-- reste (attaches « PointCarte », étiquette « OrreRayon »). Ambiances assez hautes pour voir où l'on marche.
LightingMoodsData.interiors = {
	maison = {
		set = {
			ambient = { 92, 74, 72 },
			outdoorAmbient = { 104, 86, 88 },
			environmentDiffuse = 0.1,
			environmentSpecular = 0.35,
			exposure = 0.1,
			atmosphereDensity = 0.12,
			gradeTint = { 255, 242, 228 },
			gradeContrast = 0.1,
			bloomIntensity = 0.8,
		},
	},
	auberge = {
		set = {
			ambient = { 104, 74, 62 },
			outdoorAmbient = { 116, 84, 74 },
			environmentDiffuse = 0.08,
			environmentSpecular = 0.4,
			exposure = 0.12,
			atmosphereDensity = 0.16,
			gradeTint = { 255, 238, 216 },
			gradeContrast = 0.11,
			bloomIntensity = 0.95,
		},
	},
	forge = {
		set = {
			ambient = { 96, 66, 62 },
			outdoorAmbient = { 104, 74, 74 },
			environmentDiffuse = 0.06,
			environmentSpecular = 0.6,
			exposure = 0.06,
			atmosphereDensity = 0.2,
			gradeTint = { 255, 234, 218 },
			gradeContrast = 0.14,
			bloomIntensity = 1.05,
		},
	},
	sanctuaire = {
		set = {
			ambient = { 84, 82, 112 },
			outdoorAmbient = { 96, 94, 128 },
			environmentDiffuse = 0.15,
			environmentSpecular = 0.5,
			exposure = 0.12,
			atmosphereDensity = 0.22,
			gradeTint = { 248, 244, 255 },
			gradeContrast = 0.1,
			bloomIntensity = 0.95,
		},
	},
	grotte = {
		set = {
			ambient = { 66, 80, 96 },
			outdoorAmbient = { 74, 90, 108 },
			environmentDiffuse = 0,
			environmentSpecular = 0.45,
			exposure = 0.16,
			atmosphereDensity = 0.3,
			atmosphereStart = 40,
			atmosphereOffset = 0,
			atmosphereColor = { 92, 116, 140 },
			atmosphereDecay = { 58, 74, 104 },
			gradeTint = { 240, 248, 255 },
			gradeContrast = 0.1,
			bloomIntensity = 0.95,
		},
	},
	donjon_pierre = {
		set = {
			ambient = { 78, 74, 96 },
			outdoorAmbient = { 86, 82, 108 },
			environmentDiffuse = 0,
			environmentSpecular = 0.4,
			exposure = 0.12,
			atmosphereDensity = 0.28,
			atmosphereStart = 40,
			atmosphereOffset = 0,
			atmosphereColor = { 118, 106, 128 },
			atmosphereDecay = { 72, 66, 104 },
			gradeTint = { 250, 244, 255 },
			gradeContrast = 0.13,
			bloomIntensity = 0.95,
		},
	},
	donjon_noye = {
		set = {
			ambient = { 60, 90, 94 },
			outdoorAmbient = { 68, 102, 108 },
			environmentDiffuse = 0,
			environmentSpecular = 0.7,
			exposure = 0.12,
			atmosphereDensity = 0.34,
			atmosphereStart = 30,
			atmosphereOffset = 0,
			atmosphereColor = { 86, 142, 140 },
			atmosphereDecay = { 44, 82, 108 },
			gradeTint = { 238, 252, 252 },
			gradeContrast = 0.1,
			bloomIntensity = 0.95,
		},
	},
	donjon_givre = {
		set = {
			ambient = { 78, 94, 128 },
			outdoorAmbient = { 90, 108, 146 },
			environmentDiffuse = 0,
			environmentSpecular = 0.7,
			exposure = 0.08,
			atmosphereDensity = 0.3,
			atmosphereStart = 40,
			atmosphereOffset = 0,
			atmosphereColor = { 158, 184, 224 },
			atmosphereDecay = { 92, 116, 184 },
			gradeTint = { 242, 249, 255 },
			gradeContrast = 0.1,
			bloomIntensity = 0.9,
		},
	},
	donjon_braise = {
		set = {
			ambient = { 98, 66, 66 },
			outdoorAmbient = { 108, 74, 78 },
			environmentDiffuse = 0,
			environmentSpecular = 0.5,
			exposure = 0.06,
			atmosphereDensity = 0.32,
			atmosphereStart = 40,
			atmosphereOffset = 0,
			atmosphereColor = { 176, 84, 52 },
			atmosphereDecay = { 84, 50, 66 },
			gradeTint = { 255, 236, 226 },
			gradeContrast = 0.14,
			bloomIntensity = 1.1,
		},
	},
	donjon_corrompu = {
		set = {
			ambient = { 82, 66, 104 },
			outdoorAmbient = { 92, 76, 118 },
			environmentDiffuse = 0,
			environmentSpecular = 0.45,
			exposure = 0.1,
			atmosphereDensity = 0.34,
			atmosphereStart = 30,
			atmosphereOffset = 0,
			atmosphereColor = { 132, 98, 164 },
			atmosphereDecay = { 66, 48, 108 },
			gradeTint = { 250, 240, 255 },
			gradeContrast = 0.12,
			gradeSaturation = -0.08,
			bloomIntensity = 1,
		},
	},
} :: { [string]: Mood }

return LightingMoodsData
