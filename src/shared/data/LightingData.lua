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
	sunSize: number, -- degrés (Sky.SunAngularSize) : large et doux près de l'horizon, petit et franc à midi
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
	{ 5.3, 0.5 },
	{ 6, 0.5 },
	{ 7.6, 0 },
	{ 16.4, 0 },
	{ 17.3, -0.25 },
	{ 18, -0.35 },
	{ 18.7, -0.75 },
	{ 19.4, -1.05 },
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
	sunAngularSize = 12, -- degrés : valeur de départ ; l'heure la règle ensuite (images clés, sunSize)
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

-- Images clés de la journée : dix ciels, chacun d'une couleur franche (demande du créateur, 27 décembre). La journée dure
-- 6 minutes (5 h à 20 h, 24 s par heure) et la nuit 2 : les heures du soir sont donc rapprochées, chacune tient
-- une vingtaine de secondes et le lissage la fait durer sur son image clé. La nuit est répétée à 24 h : pas de saut.
-- 16 h 36 est aussi le réglage posé dans la place (BASE_HOUR) : à changer avec prudence.
LightingData.keyframes = {
	-- 1. 0 h : NUIT ÉTOILÉE, bleu profond. Le sous-bois ajoute sa brume grise (voir `woodsFog`).
	{
		hour = 0,
		ambient = { 72, 82, 130 },
		outdoorAmbient = { 114, 126, 184 },
		colorShift = { 180, 200, 255 },
		brightness = 2.8,
		exposure = 0.6,
		environmentDiffuse = 1,
		environmentSpecular = 0.5,
		fogColor = { 24, 36, 74 },
		fogEnd = 7000,
		atmosphereDensity = 0.2,
		atmosphereOffset = 0,
		atmosphereHaze = 1.7,
		atmosphereGlare = 0,
		atmosphereStart = 160,
		atmosphereColor = { 78, 88, 160 },
		atmosphereDecay = { 52, 64, 160 },
		woods = 1,
		gradeSaturation = -0.08,
		gradeContrast = 0.05,
		gradeBrightness = 0.03,
		gradeTint = { 233, 241, 255 },
		bloomIntensity = 0.45,
		raysIntensity = 0,
		cloudCover = 0.42,
		cloudDensity = 0.3,
		cloudColor = { 104, 116, 180 },
		waterColor = { 12, 24, 50 },
		waterReflectance = 1,
		waterWaves = 0.06,
		sunSize = 12,
	},
	-- 2. 4 h 36 : PREMIÈRE LUEUR VIOLETTE, les étoiles sont encore là.
	{
		hour = 4.6,
		ambient = { 86, 78, 128 },
		outdoorAmbient = { 138, 124, 186 },
		colorShift = { 192, 160, 232 },
		brightness = 2.6,
		exposure = 0.6,
		environmentDiffuse = 0.7,
		environmentSpecular = 0.45,
		fogColor = { 120, 96, 140 },
		fogEnd = 8000,
		atmosphereDensity = 0.215,
		atmosphereOffset = 0,
		atmosphereHaze = 2.15,
		atmosphereGlare = 0.3,
		atmosphereStart = 140,
		atmosphereColor = { 178, 92, 190 },
		atmosphereDecay = { 76, 58, 176 },
		woods = 0.6,
		gradeSaturation = 0.03,
		gradeContrast = 0.03,
		gradeBrightness = 0.02,
		gradeTint = { 246, 236, 255 },
		bloomIntensity = 0.35,
		raysIntensity = 0,
		cloudCover = 0.5,
		cloudDensity = 0.28,
		cloudColor = { 182, 98, 184 },
		waterColor = { 24, 22, 52 },
		waterReflectance = 1,
		waterWaves = 0.06,
		sunSize = 12,
	},
	-- 3. 5 h 18 : AUBE ROSE, le soleil passe l'horizon.
	{
		hour = 5.3,
		ambient = { 100, 84, 100 },
		outdoorAmbient = { 170, 144, 162 },
		colorShift = { 250, 186, 156 },
		brightness = 2.45,
		exposure = 0.38,
		environmentDiffuse = 0.35,
		environmentSpecular = 0.35,
		fogColor = { 206, 150, 146 },
		fogEnd = 8500,
		atmosphereDensity = 0.26,
		atmosphereOffset = 0.08,
		atmosphereHaze = 2.25,
		atmosphereGlare = 0.8,
		atmosphereStart = 90,
		atmosphereColor = { 255, 118, 124 },
		atmosphereDecay = { 168, 104, 220 },
		woods = 0.25,
		gradeSaturation = 0.03,
		gradeContrast = 0.03,
		gradeBrightness = 0.015,
		gradeTint = { 255, 236, 234 },
		bloomIntensity = 0.35,
		raysIntensity = 0.16,
		cloudCover = 0.55,
		cloudDensity = 0.32,
		cloudColor = { 255, 142, 166 },
		waterColor = { 34, 28, 34 },
		waterReflectance = 0.4,
		waterWaves = 0.02,
		sunSize = 15,
	},
	-- 3 bis. 6 h : AUBE ROSE ET OR, brume lumineuse, eau miroir.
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
		atmosphereDecay = { 232, 124, 186 },
		woods = 0,
		gradeSaturation = 0,
		gradeContrast = 0.05,
		gradeBrightness = 0.015,
		gradeTint = { 255, 237, 220 },
		bloomIntensity = 0.35,
		raysIntensity = 0.35,
		cloudCover = 0.52,
		cloudDensity = 0.26,
		cloudColor = { 255, 184, 170 },
		waterColor = { 28, 36, 64 },
		waterReflectance = 0.5,
		waterWaves = 0,
		sunSize = 15,
	},
	-- 4. 7 h 30 : MATIN CLAIR DORÉ, l'air est lavé.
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
		atmosphereHaze = 2,
		atmosphereGlare = 0.4,
		atmosphereStart = 140,
		atmosphereColor = { 255, 214, 138 },
		atmosphereDecay = { 150, 186, 248 },
		woods = 0,
		gradeSaturation = 0.02,
		gradeContrast = 0.065,
		gradeBrightness = 0.015,
		gradeTint = { 255, 246, 236 },
		bloomIntensity = 0.28,
		raysIntensity = 0.24,
		cloudCover = 0.5,
		cloudDensity = 0.36,
		cloudColor = { 255, 238, 210 },
		waterColor = { 16, 62, 84 },
		waterReflectance = 0.7,
		waterWaves = 0.04,
		sunSize = 12,
	},
	-- 5. 12 h : PLEIN JOUR, ciel bleu pur, nuages blancs, ombres nettes et neutres.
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
		atmosphereDensity = 0.2,
		atmosphereOffset = 0.08,
		atmosphereHaze = 1.55,
		atmosphereGlare = 0.2,
		atmosphereStart = 280,
		atmosphereColor = { 222, 232, 248 },
		atmosphereDecay = { 178, 206, 248 },
		woods = 0,
		gradeSaturation = -0.02,
		gradeContrast = 0.06,
		gradeBrightness = 0.012,
		gradeTint = { 255, 248, 246 },
		bloomIntensity = 0.22,
		raysIntensity = 0.12,
		cloudCover = 0.46,
		cloudDensity = 0.4,
		cloudColor = { 255, 255, 255 },
		waterColor = { 10, 72, 104 },
		waterReflectance = 1,
		waterWaves = 0.06,
		sunSize = 9,
	},
	-- 6. 16 h 36 : APRÈS-MIDI CHAUD, éclairage par défaut du Val d'Aube (BASE_HOUR). Miel sur l'herbe.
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
		sunSize = 12,
	},
	-- 7. 17 h 18 : HEURE DORÉE, tout le ciel est d'or.
	{
		hour = 17.3,
		ambient = { 130, 114, 126 },
		outdoorAmbient = { 190, 170, 180 },
		colorShift = { 255, 192, 112 },
		brightness = 2.5,
		exposure = 0.04,
		environmentDiffuse = 0.45,
		environmentSpecular = 0.35,
		fogColor = { 244, 184, 110 },
		fogEnd = 9500,
		atmosphereDensity = 0.26,
		atmosphereOffset = 0.1,
		atmosphereHaze = 2.35,
		atmosphereGlare = 1.1,
		atmosphereStart = 120,
		atmosphereColor = { 255, 184, 78 },
		atmosphereDecay = { 240, 176, 128 },
		woods = 0,
		gradeSaturation = 0.04,
		gradeContrast = 0.04,
		gradeBrightness = 0.015,
		gradeTint = { 255, 241, 218 },
		bloomIntensity = 0.34,
		raysIntensity = 0.36,
		cloudCover = 0.52,
		cloudDensity = 0.3,
		cloudColor = { 255, 204, 128 },
		waterColor = { 24, 50, 58 },
		waterReflectance = 0.6,
		waterWaves = 0.06,
		sunSize = 15,
	},
	-- 8. 18 h : COUCHANT ORANGE ET ROUGE, nuages enflammés.
	{
		hour = 18,
		ambient = { 150, 122, 146 },
		outdoorAmbient = { 212, 178, 202 },
		colorShift = { 255, 154, 100 },
		brightness = 2.3,
		exposure = 0.04,
		environmentDiffuse = 0.5,
		environmentSpecular = 0.32,
		fogColor = { 236, 96, 52 },
		fogEnd = 8500,
		atmosphereDensity = 0.25,
		atmosphereOffset = 0.12,
		atmosphereHaze = 2.28,
		atmosphereGlare = 1,
		atmosphereStart = 140,
		atmosphereColor = { 255, 94, 38 },
		atmosphereDecay = { 192, 72, 128 },
		woods = 0,
		gradeSaturation = 0,
		gradeContrast = 0.03,
		gradeBrightness = 0.02,
		gradeTint = { 255, 236, 226 },
		bloomIntensity = 0.35,
		raysIntensity = 0.35,
		cloudCover = 0.62,
		cloudDensity = 0.42,
		cloudColor = { 250, 100, 72 },
		waterColor = { 20, 30, 50 },
		waterReflectance = 0.3,
		waterWaves = 0.08,
		sunSize = 18,
	},
	-- 9. 18 h 42 : CRÉPUSCULE MAUVE, le soleil vient de passer.
	{
		hour = 18.7,
		ambient = { 126, 110, 152 },
		outdoorAmbient = { 190, 166, 214 },
		colorShift = { 232, 172, 206 },
		brightness = 2.2,
		exposure = 0.3,
		environmentDiffuse = 0.5,
		environmentSpecular = 0.3,
		fogColor = { 164, 98, 160 },
		fogEnd = 8000,
		atmosphereDensity = 0.24,
		atmosphereOffset = 0.12,
		atmosphereHaze = 2.2,
		atmosphereGlare = 0.5,
		atmosphereStart = 130,
		atmosphereColor = { 236, 108, 150 },
		atmosphereDecay = { 124, 84, 222 },
		woods = 0.15,
		gradeSaturation = 0.05,
		gradeContrast = 0.02,
		gradeBrightness = 0.04,
		gradeTint = { 252, 236, 254 },
		bloomIntensity = 0.38,
		raysIntensity = 0.12,
		cloudCover = 0.56,
		cloudDensity = 0.32,
		cloudColor = { 230, 114, 148 },
		waterColor = { 22, 18, 50 },
		waterReflectance = 0.3,
		waterWaves = 0.06,
		sunSize = 16,
	},
	-- 10. 19 h 24 : HEURE BLEUE, les fenêtres brillent, les étoiles s'allument.
	{
		hour = 19.4,
		ambient = { 84, 92, 140 },
		outdoorAmbient = { 126, 138, 198 },
		colorShift = { 166, 186, 250 },
		brightness = 2.3,
		exposure = 0.52,
		environmentDiffuse = 0.8,
		environmentSpecular = 0.4,
		fogColor = { 60, 80, 160 },
		fogEnd = 8000,
		atmosphereDensity = 0.21,
		atmosphereOffset = 0,
		atmosphereHaze = 2.05,
		atmosphereGlare = 0.1,
		atmosphereStart = 140,
		atmosphereColor = { 82, 112, 224 },
		atmosphereDecay = { 46, 62, 178 },
		woods = 0.8,
		gradeSaturation = 0,
		gradeContrast = 0.03,
		gradeBrightness = 0.025,
		gradeTint = { 236, 242, 255 },
		bloomIntensity = 0.4,
		raysIntensity = 0,
		cloudCover = 0.46,
		cloudDensity = 0.25,
		cloudColor = { 167, 118, 185 },
		waterColor = { 10, 28, 64 },
		waterReflectance = 0.7,
		waterWaves = 0.06,
		sunSize = 12,
	},
	-- 20 h 48 : la nuit est tombée.
	{
		hour = 20.8,
		ambient = { 74, 82, 130 },
		outdoorAmbient = { 116, 126, 184 },
		colorShift = { 178, 198, 255 },
		brightness = 2.6,
		exposure = 0.6,
		environmentDiffuse = 1,
		environmentSpecular = 0.45,
		fogColor = { 66, 68, 120 },
		fogEnd = 7000,
		atmosphereDensity = 0.2,
		atmosphereOffset = 0,
		atmosphereHaze = 1.8,
		atmosphereGlare = 0.1,
		atmosphereStart = 150,
		atmosphereColor = { 84, 98, 186 },
		atmosphereDecay = { 50, 62, 164 },
		woods = 0.9,
		gradeSaturation = -0.06,
		gradeContrast = 0.045,
		gradeBrightness = 0.03,
		gradeTint = { 234, 241, 255 },
		bloomIntensity = 0.42,
		raysIntensity = 0,
		cloudCover = 0.46,
		cloudDensity = 0.3,
		cloudColor = { 104, 116, 184 },
		waterColor = { 12, 24, 52 },
		waterReflectance = 1,
		waterWaves = 0.06,
		sunSize = 12,
	},
	-- 24 h : même image que 0 h.
	{
		hour = 24,
		ambient = { 72, 82, 130 },
		outdoorAmbient = { 114, 126, 184 },
		colorShift = { 180, 200, 255 },
		brightness = 2.8,
		exposure = 0.6,
		environmentDiffuse = 1,
		environmentSpecular = 0.5,
		fogColor = { 24, 36, 74 },
		fogEnd = 7000,
		atmosphereDensity = 0.2,
		atmosphereOffset = 0,
		atmosphereHaze = 1.7,
		atmosphereGlare = 0,
		atmosphereStart = 160,
		atmosphereColor = { 78, 88, 160 },
		atmosphereDecay = { 52, 64, 160 },
		woods = 1,
		gradeSaturation = -0.08,
		gradeContrast = 0.05,
		gradeBrightness = 0.03,
		gradeTint = { 233, 241, 255 },
		bloomIntensity = 0.45,
		raysIntensity = 0,
		cloudCover = 0.42,
		cloudDensity = 0.3,
		cloudColor = { 104, 116, 180 },
		waterColor = { 12, 24, 50 },
		waterReflectance = 1,
		waterWaves = 0.06,
		sunSize = 12,
	},
} :: { Keyframe }

return LightingData
