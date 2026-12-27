--!strict
-- Réglage de lumière du monde : UNE SEULE source, lue par
--   - DayNight (images clés de la journée, interpolées),
--   - LightingRig (application à Lighting, Atmosphere, effets d'écran, nuages, terrain),
--   - SceneryStyle (serveur, au démarrage), AtmosphereController (client, en continu)
--     et tools/monde_gen/05_lumiere.lua (Studio).
-- Données pures : aucune API Roblox ici. Couleurs RGB 0 à 255, durées en heures de jeu.
--
-- Principes : une journée paisible où l'on a envie de rester. Couleurs vives mais jamais fluo, ombres profondes et
-- légèrement bleutées qui gardent du détail, longue heure dorée à l'aube et au couchant (ciel orange vers mauve,
-- nuages roses), midi clair et franc, nuit bleue lisible.
--
-- Le rendu « moderne » de Roblox est indispensable (voir `static`) : avec LightingStyle Soft et le tonemapper Retro,
-- les mêmes couleurs sortent délavées et les hautes lumières brûlent (captures 4104 et 4105, dans docs/captures/lumiere_ciel).

export type RGB = { number }

export type Keyframe = {
	hour: number,
	-- Lighting
	ambient: RGB,
	outdoorAmbient: RGB,
	colorShift: RGB, -- Lighting.ColorShift_Top : teinte de la lumière du soleil
	brightness: number,
	exposure: number, -- Lighting.ExposureCompensation
	environmentDiffuse: number, -- Lighting.EnvironmentDiffuseScale : part du ciel dans les ombres
	-- Lighting.EnvironmentSpecularScale : force des reflets du ciel. C'est LE réglage de l'eau : à 1, elle prend à
	-- l'horizon la couleur du ciel et vire au rouge au couchant ; vers 0,3, elle garde sa teinte et la traînée du soleil.
	environmentSpecular: number,
	fogColor: RGB,
	fogEnd: number, -- studs
	-- Atmosphere
	atmosphereDensity: number,
	atmosphereOffset: number,
	atmosphereHaze: number,
	atmosphereGlare: number,
	atmosphereStart: number, -- studs sans brume devant la caméra (Atmosphere.StartDistance)
	atmosphereColor: RGB, -- couleur de la brume DU CÔTÉ du soleil : porte l'orange du couchant
	atmosphereDecay: RGB, -- couleur vers laquelle elle glisse À L'OPPOSÉ du soleil : porte le mauve
	woods: number, -- 0 à 1 : part de `woodsFog` qu'un sous-bois dense ajoute à cette heure
	-- ColorCorrectionEffect
	gradeSaturation: number,
	gradeContrast: number,
	gradeBrightness: number,
	gradeTint: RGB,
	-- Effets : intensités à la qualité « haut » (LightingRig applique les échelles des paliers)
	bloomIntensity: number,
	raysIntensity: number,
	-- Clouds
	cloudCover: number,
	cloudDensity: number,
	cloudColor: RGB,
	-- Terrain : teinte de fond de l'eau, sombre le soir pour que la traînée du soleil claque
	waterColor: RGB,
	-- Part du ciel que l'eau renvoie : basse au couchant bleu, l'eau y reste presque noire
	waterReflectance: number,
	waterWaves: number, -- studs (Terrain.WaterWaveSize) : nul à l'aube, l'eau y est un miroir
}

local LightingData = {}

-- SATURATION DU MONDE : le seul chiffre à changer pour rendre tout le jeu plus ou moins coloré (demande du créateur :
-- de 1,10 à 1,20 ; 1 = couleurs d'avant). LightingRig.goals le multiplie une seule fois, en dernier : il vaut donc pour
-- toutes les heures, régions, météos, intérieurs et niveaux de qualité. Un gris, l'ivoire ou une peau claire bougent
-- à peine (on multiplie l'écart au gris) ; l'interface (ScreenGui) est dessinée après cet effet et ne change pas.
-- Mesuré sur quatre captures identiques (docs/captures/lumiere_monde/00_saturation_avant_apres.jpg) : 1,15 donnait
-- +11 à +16 % de couleur à l'écran, 1,18 donne +13 à +19 %. L'image rend un peu moins que le chiffre écrit ici.
LightingData.saturationMonde = 1.18

-- ÉBLOUISSEMENT : aucune surface éclairée ne dépasse cette part du blanc à l'écran (demande du créateur, 23 décembre :
-- son personnage clair était brûlé par la lumière). LightingRig.goals l'applique en dernier à la teinte d'étalonnage et
-- à la lumière directe, donc à toutes les heures et régions. Vu sur un avatar blanc à 12 h, 17 h 18 et 0 h.
LightingData.blancMax = 0.92

-- Heure de jeu du réglage statique (Studio et démarrage serveur) : 16 h 36, fin d'après-midi dorée, l'éclairage par
-- défaut du Val d'Aube. Le cycle jour/nuit, quand il est actif, la remplace.
LightingData.BASE_HOUR = 16.6

-- Plancher de chaque canal de la lumière ambiante : la nuit reste lisible sur un écran de téléphone.
LightingData.AMBIENT_FLOOR = 56

-- Lisibilité du sol : luminance estimée (0 à 255) d'un sol d'herbe vu par un joueur, selon la lumière du moment.
-- Modèle ajusté sur des captures Studio du Val d'Aube, herbe au premier plan (docs/captures/lumiere_refonte) : 44 à 0 h
-- (9649), 72 à 12 h (9653), 55 à 16 h 36 (9641), 40 à 18 h 36 (9662). À 6 h la brume éclaircit le sol (46 mesurés,
-- 9647) et le modèle reste en dessous. Dos au grand soleil de 17 h 48 il surestime : 19 mesurés avant éclaircissement
-- (9655). Les références du créateur donnent 18 à 45 dans leurs ombres : elles sont profondes et gardent du détail.
--   sol = 2^exposition x (AMBIENT_K x luminance(ambiance extérieure) + (SUN_K ou MOON_K) x luminosité x |sin(élévation)|)
-- Le soleil compte quand il est au-dessus de l'horizon, la lune sinon.
LightingData.ground = {
	ambientK = 0.23, -- part de l'ambiance extérieure qui revient du sol
	sunK = 18, -- luminance ajoutée par unité de Brightness, soleil au zénith
	moonK = 0.1, -- idem pour la lune
	-- Minimum à toute heure, nuit comprise : le sol, le personnage et un monstre à 40 studs restent lisibles.
	-- L'ancien minimum (55) valait pour le tonemapper Retro, qui éclaircit et délave les ombres.
	minLuma = 34,
	-- Minimum à l'aube (6 h à 8 h) et au crépuscule (17 h à 18 h 30) : 40 avant la refonte, abaissé pour garder le
	-- contraste des références demandées par le créateur (rapport clair / sombre de 9 à 12).
	dawnDuskMinLuma = 34,
	dawnFrom = 6,
	dawnTo = 8,
	duskFrom = 17,
	duskTo = 18.5,
}

-- Élévation du soleil de Roblox à midi, en degrés, à la latitude choisie (mesurée : 75,5 à midi, 0 à 6 h et 18 h,
-- 7,26 à 6 h 30 : sin(élévation) = sin(75,5 deg) x sin(15 deg x (ClockTime - 6))).
LightingData.sunNoonElevation = 75.5

-- Critère des lointains (écrit, mesuré en capture : tools/lune/_mesure_lointains.py n'est pas livré, voir le journal) :
-- à toute heure, la luminance de la mer et des montagnes lointaines est au plus celle du ciel à l'horizon,
-- avec 10 % d'écart permis (maxRatio). Une densité d'Atmosphere trop forte rend les lointains laiteux, plus clairs
-- que le ciel : la nuit (de nightFrom à nightTo), la densité reste sous maxNightDensity.
LightingData.far = {
	maxRatio = 1.1,
	maxNightDensity = 0.22,
	nightFrom = 20,
	nightTo = 4.5,
}

-- Décalage du soleil (en heures) par rapport à l'heure de jeu : le ciel suit le soleil, pas l'horloge. Le soleil
-- de Roblox est à l'horizon à 6 h et 18 h ; or l'aube doit déjà rosir le ciel à 6 h, et le soir ne doit pas
-- tomber en nuit noire pendant que le sol reste éclairé à 18 h 30. Le soleil se lève donc un peu plus tôt (+) et
-- se couche un peu plus tard (-). Points {heure, décalage}, interpolés en douceur ; la pente reste < 1 : le soleil
-- ne recule jamais. Hors de ces points, le décalage est nul. Le soir, il ralentit : il est à 9 degrés
-- à 17 h 48 (couchant orange), à 6 degrés à 18 h 36 (couchant bleu nuit) et passe l'horizon vers 19 h.
LightingData.sunShift = {
	{ 0, 0 },
	{ 4.6, 0 },
	{ 5.5, 0.6 },
	{ 6, 0.6 },
	{ 7.6, 0 },
	{ 16.4, 0 },
	{ 17.8, -0.5 },
	{ 18.6, -1 },
	{ 19, -0.98 },
	{ 21, 0 },
	{ 24, 0 },
} :: { { number } }

-- Réglages qui ne varient pas avec l'heure.
LightingData.static = {
	-- Éclairage unifié de Roblox (remplace Lighting.Technology). « Realistic » donne les ombres nettes et les reflets ;
	-- « Soft », l'ancien réglage de la place, est décrit par la documentation comme plat et rétro.
	lightingStyle = "Realistic",
	-- Quand le moteur doit alléger, il garde ombres et matières proches et réduit d'abord la distance.
	prioritizeLightingQuality = true,
	-- « Default » : couleurs vives et contrastées ; « Retro », l'ancien réglage, délave.
	tonemapper = "Default",
	geographicLatitude = 38, -- degrés : inclinaison du trajet du soleil
	environmentDiffuseScale = 1, -- valeur de départ ; l'heure la règle ensuite (images clés, environmentDiffuse)
	environmentSpecularScale = 1, -- valeur de départ ; l'heure la règle ensuite (images clés, environmentSpecular)
	shadowSoftness = 0.25,
	sunAngularSize = 12, -- degrés : large et doux près de l'horizon, sans manger le ciel
	moonAngularSize = 15, -- degrés : une lune présente, qu'on remarque
	starCount = 5000, -- ciel étoilé bien visible (3000 par défaut)
	bloomSize = 24, -- px
	-- Seul le soleil, sa traînée et les vraies flammes débordent. À 1,3, un avatar blanc brûlait au couchant avec un halo
	-- rouge sur téléphone (retour du créateur, 23 décembre).
	bloomThreshold = 2.2,
	raysSpread = 1,
	-- Flou de profondeur léger, qualité haute seulement : il fond le lointain dans la brume.
	dof = { farIntensity = 0.12, focusDistance = 140, inFocusRadius = 220, nearIntensity = 0 },
	wind = { 7, 0, 3 }, -- Workspace.GlobalWind
}

-- Brume grise de sous-bois (référence e7f4f0ac), mélangée au réglage de l'heure quand le joueur est sous un couvert
-- dense : poids = facteur de sous-bois (attribut « SousBoisFacteur » de Lighting) x `woods` de l'heure.
-- Le ciel de nuit bleuit toute brume : la couleur ROUGE demandée ici la ramène au gris-violet de la référence (essais 9612, 9616, 9617).
LightingData.woodsFog = {
	atmosphereDensity = 0.46,
	atmosphereOffset = 0,
	atmosphereHaze = 3,
	atmosphereStart = 20,
	atmosphereColor = { 222, 140, 134 },
	atmosphereDecay = { 214, 132, 130 },
	environmentDiffuse = 0,
	gradeSaturation = -0.3,
	gradeContrast = 0.04,
	gradeTint = { 255, 226, 214 },
	-- Clair de lune dans les trouées : crème, pour les taches de lumière au sol.
	colorShift = { 255, 222, 180 },
	brightness = 4,
}

-- Terrain : teintes plus sobres que l'ancienne palette pastel (l'herbe fluorait) et eau moins criarde.
LightingData.terrain = {
	-- Teinte de chaque matériau (Terrain:SetMaterialColor et teinte des slots de TerrainStyle).
	materials = {
		-- Vert franc un peu chaud : l'ancienne teinte tirait sur le kaki.
		Grass = { 78, 114, 60 },
		LeafyGrass = { 60, 98, 56 },
		Ground = { 114, 102, 74 },
		Mud = { 92, 78, 62 },
		-- Roche chaude et neutre : le gris de Roblox se teinte déjà en bleu dans l'ombre.
		Rock = { 122, 126, 116 },
		Slate = { 106, 112, 104 },
		Snow = { 232, 240, 248 },
		Sand = { 188, 164, 126 },
		Cobblestone = { 156, 148, 134 },
		Sandstone = { 196, 162, 122 },
		Basalt = { 88, 84, 82 },
		Glacier = { 190, 220, 236 },
	} :: { [string]: RGB },
	-- Eau : sombre et profonde, elle vit surtout de ce qu'elle reflète (ciel, traînée du soleil). Une eau claire ou à
	-- moitié réfléchissante (0,5 avant) virait au vert laiteux au couchant. Les rides fines viennent du matériau de
	-- Roblox et restent même à vague nulle ; les taches à contours nets vues de près étaient le reflet des nuages
	-- (captures 4151 et 4153) : la couverture nuageuse reste donc basse à l'aube et au couchant (images clés).
	water = {
		color = { 18, 58, 70 }, -- à BASE_HOUR ; l'heure la règle ensuite (images clés, waterColor)
		transparency = 0.7, -- le fond se voit près des rives (0 : l'eau du téléphone était un aplat bleu)
		reflectance = 1, -- idem, waterReflectance
		waveSize = 0.12, -- studs : assez pour étirer la traînée du soleil
		waveSpeed = 9,
	},
}

-- Images clés de la journée. La nuit est répétée à 0 h et à 24 h : le cycle se referme sans saut.
-- Le soleil de Roblox se lève vers 6 h et se couche vers 18 h (ClockTime).
LightingData.keyframes = {
	-- 0 h : nuit douce, bleu-violet en terrain ouvert. Le sous-bois ajoute sa brume grise (voir `woodsFog`).
	{
		hour = 0,
		ambient = { 72, 82, 130 },
		outdoorAmbient = { 106, 118, 176 },
		colorShift = { 180, 200, 255 },
		brightness = 2.8,
		exposure = 0.6,
		environmentDiffuse = 1,
		environmentSpecular = 0.5,
		fogColor = { 24, 36, 74 },
		fogEnd = 7000,
		atmosphereDensity = 0.2,
		atmosphereOffset = 0,
		atmosphereHaze = 1.8,
		atmosphereGlare = 0,
		atmosphereStart = 160,
		atmosphereColor = { 100, 98, 158 },
		atmosphereDecay = { 66, 72, 152 },
		woods = 1,
		gradeSaturation = -0.08,
		gradeContrast = 0.06,
		gradeBrightness = 0.03,
		gradeTint = { 233, 241, 255 },
		bloomIntensity = 0.45,
		raysIntensity = 0,
		cloudCover = 0.42,
		cloudDensity = 0.3,
		cloudColor = { 112, 120, 176 },
		waterColor = { 12, 24, 50 },
		waterReflectance = 1,
		waterWaves = 0.06,
	},
	-- 4 h 30 : pré-aube, une bande rose monte à l'est, le reste du ciel est encore bleu nuit.
	{
		hour = 4.5,
		ambient = { 84, 84, 128 },
		outdoorAmbient = { 140, 132, 184 },
		colorShift = { 196, 158, 204 },
		brightness = 2.6,
		exposure = 0.62,
		environmentDiffuse = 0.5,
		environmentSpecular = 0.45,
		fogColor = { 120, 96, 140 },
		fogEnd = 8000,
		atmosphereDensity = 0.2,
		atmosphereOffset = 0,
		atmosphereHaze = 1.8,
		atmosphereGlare = 0.2,
		atmosphereStart = 140,
		atmosphereColor = { 214, 124, 124 },
		atmosphereDecay = { 98, 92, 190 },
		woods = 0.6,
		gradeSaturation = 0.03,
		gradeContrast = 0.03,
		gradeBrightness = 0.02,
		gradeTint = { 246, 238, 253 },
		bloomIntensity = 0.35,
		raysIntensity = 0,
		cloudCover = 0.48,
		cloudDensity = 0.28,
		cloudColor = { 196, 132, 160 },
		waterColor = { 22, 26, 44 },
		waterReflectance = 1,
		waterWaves = 0.06,
	},
	-- 5 h 18 : le soleil passe l'horizon, tout est pêche et lilas, la brume monte de l'eau.
	{
		hour = 5.3,
		ambient = { 100, 84, 100 },
		outdoorAmbient = { 170, 144, 162 },
		colorShift = { 250, 186, 156 },
		brightness = 2.45,
		exposure = 0.35,
		environmentDiffuse = 0.35,
		environmentSpecular = 0.35,
		fogColor = { 206, 150, 146 },
		fogEnd = 8500,
		atmosphereDensity = 0.24,
		atmosphereOffset = 0.08,
		atmosphereHaze = 2.1,
		atmosphereGlare = 0.6,
		atmosphereStart = 90,
		atmosphereColor = { 246, 150, 112 },
		atmosphereDecay = { 160, 124, 240 },
		woods = 0.25,
		gradeSaturation = 0.03,
		gradeContrast = 0.03,
		gradeBrightness = 0.015,
		gradeTint = { 255, 236, 234 },
		bloomIntensity = 0.35,
		raysIntensity = 0.16,
		cloudCover = 0.5,
		cloudDensity = 0.24,
		cloudColor = { 222, 160, 176 },
		waterColor = { 34, 28, 34 },
		waterReflectance = 0.4,
		waterWaves = 0.02,
	},
	-- 6 h : AUBE BRUMEUSE (référence 2bea8966). Or pâle et mauve, brume lumineuse entre les troncs, eau miroir.
	{
		hour = 6,
		ambient = { 114, 100, 124 },
		outdoorAmbient = { 170, 150, 186 },
		colorShift = { 255, 186, 124 },
		brightness = 2.65,
		exposure = 0.13,
		environmentDiffuse = 0.45,
		environmentSpecular = 0.35,
		fogColor = { 244, 190, 140 },
		fogEnd = 9000,
		atmosphereDensity = 0.28,
		atmosphereOffset = 0.12,
		atmosphereHaze = 2.2,
		atmosphereGlare = 0.95,
		atmosphereStart = 70,
		atmosphereColor = { 255, 160, 74 },
		atmosphereDecay = { 186, 140, 232 },
		woods = 0,
		gradeSaturation = 0,
		gradeContrast = 0.05,
		gradeBrightness = 0.015,
		gradeTint = { 255, 237, 220 },
		bloomIntensity = 0.35,
		raysIntensity = 0.35,
		cloudCover = 0.45,
		cloudDensity = 0.15,
		cloudColor = { 236, 190, 214 },
		waterColor = { 28, 36, 64 },
		waterReflectance = 0.5,
		waterWaves = 0,
	},
	-- 7 h 30 : matin clair, l'or s'efface, l'air est lavé.
	{
		hour = 7.5,
		ambient = { 106, 104, 128 },
		outdoorAmbient = { 152, 152, 192 },
		colorShift = { 255, 212, 158 },
		brightness = 2.75,
		exposure = 0.07,
		environmentDiffuse = 0.45,
		environmentSpecular = 0.45,
		fogColor = { 214, 212, 216 },
		fogEnd = 11000,
		atmosphereDensity = 0.215,
		atmosphereOffset = 0.07,
		atmosphereHaze = 2.14,
		atmosphereGlare = 0.4,
		atmosphereStart = 140,
		atmosphereColor = { 255, 208, 152 },
		atmosphereDecay = { 150, 156, 242 },
		woods = 0,
		gradeSaturation = 0.02,
		gradeContrast = 0.065,
		gradeBrightness = 0.015,
		gradeTint = { 255, 246, 236 },
		bloomIntensity = 0.28,
		raysIntensity = 0.24,
		cloudCover = 0.5,
		cloudDensity = 0.36,
		cloudColor = { 255, 232, 216 },
		waterColor = { 16, 62, 84 },
		waterReflectance = 0.7,
		waterWaves = 0.04,
	},
	-- 12 h : PLEIN JOUR clair et doux, ciel bleu franc voilé au loin, ombres nettes et neutres.
	{
		hour = 12,
		ambient = { 106, 108, 122 },
		outdoorAmbient = { 156, 156, 170 },
		colorShift = { 255, 240, 212 },
		brightness = 2.7,
		exposure = 0,
		environmentDiffuse = 0.45,
		environmentSpecular = 0.45,
		fogColor = { 184, 206, 226 },
		fogEnd = 12000,
		atmosphereDensity = 0.215,
		atmosphereOffset = 0.08,
		atmosphereHaze = 1.88,
		atmosphereGlare = 0.2,
		atmosphereStart = 280,
		atmosphereColor = { 232, 232, 240 },
		atmosphereDecay = { 206, 218, 240 },
		woods = 0,
		gradeSaturation = -0.02,
		gradeContrast = 0.06,
		gradeBrightness = 0.012,
		gradeTint = { 255, 248, 246 },
		bloomIntensity = 0.22,
		raysIntensity = 0.12,
		cloudCover = 0.5,
		cloudDensity = 0.42,
		cloudColor = { 255, 253, 250 },
		waterColor = { 10, 72, 104 },
		waterReflectance = 1,
		waterWaves = 0.06,
	},
	-- 16 h 36 : FIN D'APRÈS-MIDI DORÉE, éclairage par défaut du Val d'Aube (BASE_HOUR). Soleil rasant, miel sur l'herbe.
	{
		hour = 16.6,
		ambient = { 108, 100, 126 },
		outdoorAmbient = { 168, 158, 196 },
		colorShift = { 255, 214, 168 },
		brightness = 2.5,
		exposure = 0.03,
		environmentDiffuse = 0.45,
		environmentSpecular = 0.42,
		fogColor = { 230, 204, 176 },
		fogEnd = 10500,
		atmosphereDensity = 0.2,
		atmosphereOffset = 0.1,
		atmosphereHaze = 2.1,
		atmosphereGlare = 0.35,
		atmosphereStart = 220,
		atmosphereColor = { 255, 206, 150 },
		atmosphereDecay = { 140, 132, 245 },
		woods = 0,
		gradeSaturation = 0.04,
		gradeContrast = 0.04,
		gradeBrightness = 0.015,
		gradeTint = { 255, 246, 234 },
		bloomIntensity = 0.3,
		raysIntensity = 0.28,
		cloudCover = 0.5,
		cloudDensity = 0.3,
		cloudColor = { 255, 222, 188 },
		waterColor = { 10, 60, 80 },
		waterReflectance = 1,
		waterWaves = 0.06,
	},
	-- 17 h 48 : COUCHANT ORANGE ET VIOLET (référence 72289ec3). Nuages de braise, eau bleu sombre où l'orange claque.
	{
		hour = 17.8,
		ambient = { 152, 138, 174 },
		outdoorAmbient = { 212, 196, 234 },
		colorShift = { 255, 192, 150 },
		brightness = 2.3,
		exposure = 0,
		environmentDiffuse = 0.5,
		environmentSpecular = 0.32,
		fogColor = { 224, 120, 70 },
		fogEnd = 8500,
		atmosphereDensity = 0.21,
		atmosphereOffset = 0.12,
		atmosphereHaze = 2.12,
		atmosphereGlare = 0.6,
		atmosphereStart = 140,
		atmosphereColor = { 252, 142, 72 },
		atmosphereDecay = { 112, 94, 240 },
		woods = 0,
		gradeSaturation = 0,
		gradeContrast = 0.03,
		gradeBrightness = 0.02,
		gradeTint = { 252, 236, 232 },
		bloomIntensity = 0.35,
		raysIntensity = 0.35,
		cloudCover = 0.58,
		cloudDensity = 0.36,
		cloudColor = { 218, 94, 56 },
		waterColor = { 4, 46, 62 },
		waterReflectance = 0.2,
		waterWaves = 0.08,
	},
	-- 18 h 36 : COUCHANT BLEU NUIT (référence 14668ebe). Ciel bleu nuit, nuages roses, crêtes pêche, rives sombres.
	{
		hour = 18.6,
		ambient = { 148, 132, 162 },
		outdoorAmbient = { 206, 188, 226 },
		colorShift = { 255, 188, 148 },
		brightness = 2.25,
		exposure = 0.12,
		environmentDiffuse = 0.5,
		environmentSpecular = 0.3,
		fogColor = { 150, 104, 124 },
		fogEnd = 8000,
		atmosphereDensity = 0.21,
		atmosphereOffset = 0.12,
		atmosphereHaze = 2.12,
		atmosphereGlare = 0.6,
		atmosphereStart = 130,
		atmosphereColor = { 255, 140, 90 },
		atmosphereDecay = { 108, 96, 246 },
		woods = 0.15,
		gradeSaturation = 0.05,
		gradeContrast = 0.02,
		gradeBrightness = 0.04,
		gradeTint = { 250, 236, 248 },
		bloomIntensity = 0.38,
		raysIntensity = 0.35,
		cloudCover = 0.58,
		cloudDensity = 0.26,
		cloudColor = { 250, 138, 152 },
		waterColor = { 8, 16, 46 },
		waterReflectance = 0.3,
		waterWaves = 0.06,
	},
	-- 19 h 18 : dernière lueur. Le soleil est passé, l'horizon reste rose, le haut du ciel bleuit.
	{
		hour = 19.3,
		ambient = { 104, 94, 124 },
		outdoorAmbient = { 196, 176, 210 },
		colorShift = { 230, 166, 170 },
		brightness = 2.2,
		exposure = 0.42,
		environmentDiffuse = 0.5,
		environmentSpecular = 0.4,
		fogColor = { 150, 104, 136 },
		fogEnd = 8000,
		atmosphereDensity = 0.2,
		atmosphereOffset = 0.05,
		atmosphereHaze = 2.05,
		atmosphereGlare = 0.45,
		atmosphereStart = 140,
		atmosphereColor = { 236, 126, 108 },
		atmosphereDecay = { 116, 94, 226 },
		woods = 0.5,
		gradeSaturation = 0.02,
		gradeContrast = 0.03,
		gradeBrightness = 0.025,
		gradeTint = { 248, 234, 250 },
		bloomIntensity = 0.4,
		raysIntensity = 0,
		cloudCover = 0.46,
		cloudDensity = 0.25,
		cloudColor = { 182, 106, 142 },
		waterColor = { 12, 16, 34 },
		waterReflectance = 0.7,
		waterWaves = 0.06,
	},
	-- 20 h 12 : heure bleue, un fil de mauve au ras de l'horizon.
	{
		hour = 20.2,
		ambient = { 84, 84, 126 },
		outdoorAmbient = { 128, 126, 178 },
		colorShift = { 176, 180, 238 },
		brightness = 2.4,
		exposure = 0.58,
		environmentDiffuse = 1,
		environmentSpecular = 0.45,
		fogColor = { 66, 68, 120 },
		fogEnd = 7000,
		atmosphereDensity = 0.19,
		atmosphereOffset = 0,
		atmosphereHaze = 1.85,
		atmosphereGlare = 0.1,
		atmosphereStart = 150,
		atmosphereColor = { 132, 106, 164 },
		atmosphereDecay = { 82, 80, 146 },
		woods = 0.9,
		gradeSaturation = -0.02,
		gradeContrast = 0.045,
		gradeBrightness = 0.03,
		gradeTint = { 238, 238, 255 },
		bloomIntensity = 0.42,
		raysIntensity = 0,
		cloudCover = 0.46,
		cloudDensity = 0.3,
		cloudColor = { 122, 102, 156 },
		waterColor = { 13, 20, 38 },
		waterReflectance = 1,
		waterWaves = 0.06,
	},
	-- 24 h : même image que 0 h.
	{
		hour = 24,
		ambient = { 72, 82, 130 },
		outdoorAmbient = { 106, 118, 176 },
		colorShift = { 180, 200, 255 },
		brightness = 2.8,
		exposure = 0.6,
		environmentDiffuse = 1,
		environmentSpecular = 0.5,
		fogColor = { 24, 36, 74 },
		fogEnd = 7000,
		atmosphereDensity = 0.2,
		atmosphereOffset = 0,
		atmosphereHaze = 1.8,
		atmosphereGlare = 0,
		atmosphereStart = 160,
		atmosphereColor = { 100, 98, 158 },
		atmosphereDecay = { 66, 72, 152 },
		woods = 1,
		gradeSaturation = -0.08,
		gradeContrast = 0.06,
		gradeBrightness = 0.03,
		gradeTint = { 233, 241, 255 },
		bloomIntensity = 0.45,
		raysIntensity = 0,
		cloudCover = 0.42,
		cloudDensity = 0.3,
		cloudColor = { 112, 120, 176 },
		waterColor = { 12, 24, 50 },
		waterReflectance = 1,
		waterWaves = 0.06,
	},
} :: { Keyframe }

return LightingData
