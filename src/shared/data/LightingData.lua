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
	fogColor: RGB,
	fogEnd: number, -- studs
	-- Atmosphere
	atmosphereDensity: number,
	atmosphereOffset: number,
	atmosphereHaze: number,
	atmosphereGlare: number,
	atmosphereColor: RGB, -- couleur de la brume DU CÔTÉ du soleil : porte l'orange du couchant
	atmosphereDecay: RGB, -- couleur vers laquelle elle glisse À L'OPPOSÉ du soleil : porte le mauve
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
}

local LightingData = {}

-- Heure de jeu du réglage statique (Studio et démarrage serveur, 15 h 36 comme avant) : après-midi chaud, comme
-- la direction artistique. Le cycle jour/nuit, quand il est actif, la remplace.
LightingData.BASE_HOUR = 15.6

-- Plancher de chaque canal de la lumière ambiante : la nuit reste lisible sur un écran de téléphone.
LightingData.AMBIENT_FLOOR = 56

-- Lisibilité du sol : luminance estimée (0 à 255) d'un sol d'herbe vu par un joueur, selon la lumière du moment.
-- Modèle ajusté sur des captures Studio du rendu « Realistic », herbe en bas à gauche de la place d'Anse : 46 à 6 h
-- (4143), 102 à 13 h (4159), 46 à 18 h 30 (4157), 44 à 23 h (4160). La référence de couleurs choisie par
-- l'utilisateur donne 40 dans la même zone : les ombres du couchant sont profondes, elles gardent du détail.
--   sol = 2^exposition x (AMBIENT_K x luminance(ambiance extérieure) + (SUN_K ou MOON_K) x luminosité x |sin(élévation)|)
-- Le soleil compte quand il est au-dessus de l'horizon, la lune sinon.
LightingData.ground = {
	ambientK = 0.106, -- part de l'ambiance extérieure qui revient du sol
	sunK = 36, -- luminance ajoutée par unité de Brightness, soleil au zénith
	moonK = 6.7, -- idem pour la lune
	-- Minimum à toute heure, nuit comprise : le sol, le personnage et un monstre à 40 studs restent lisibles.
	-- L'ancien minimum (55) valait pour le tonemapper Retro, qui éclaircit et délave les ombres.
	minLuma = 34,
	-- Minimum à l'aube (6 h à 8 h) et au crépuscule (17 h à 18 h 30).
	dawnDuskMinLuma = 40,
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
-- ne recule jamais. Hors de ces points, le décalage est nul. Le soir, il ralentit : de 17 h à 18 h 57 le soleil ne
-- descend que de 16 degrés à l'horizon, d'où une longue heure dorée (près de 200 secondes réelles).
LightingData.sunShift = {
	{ 0, 0 },
	{ 4.6, 0 },
	{ 5.5, 0.6 },
	{ 6, 0.6 },
	{ 7.6, 0 },
	{ 16.4, 0 },
	{ 18.95, -0.96 },
	{ 19.2, -0.96 },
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
	-- Studs sans brume devant la caméra : le premier plan garde ses couleurs, seul le lointain se voile.
	atmosphereStartDistance = 150,
	geographicLatitude = 38, -- degrés : inclinaison du trajet du soleil
	environmentDiffuseScale = 1, -- valeur de départ ; l'heure la règle ensuite (images clés, environmentDiffuse)
	environmentSpecularScale = 1, -- reflets du ciel sur l'eau, le verre et le métal
	shadowSoftness = 0.25,
	sunAngularSize = 14, -- degrés : large et doux près de l'horizon, sans manger le ciel
	moonAngularSize = 15, -- degrés : une lune présente, qu'on remarque
	starCount = 5000, -- ciel étoilé bien visible (3000 par défaut)
	bloomSize = 22, -- px
	bloomThreshold = 1.6, -- seuls les reflets forts brillent
	raysSpread = 0.75,
	-- Flou de profondeur léger, qualité haute seulement : il fond le lointain dans la brume.
	dof = { farIntensity = 0.12, focusDistance = 140, inFocusRadius = 220, nearIntensity = 0 },
	wind = { 7, 0, 3 }, -- Workspace.GlobalWind
}

-- Terrain : teintes plus sobres que l'ancienne palette pastel (l'herbe fluorait) et eau moins criarde.
LightingData.terrain = {
	-- Teinte de chaque matériau (Terrain:SetMaterialColor et teinte des slots de TerrainStyle).
	materials = {
		Grass = { 100, 128, 70 },
		LeafyGrass = { 82, 110, 62 },
		Ground = { 150, 122, 92 },
		Mud = { 112, 100, 82 },
		Rock = { 136, 134, 142 },
		Slate = { 122, 130, 142 },
		Snow = { 232, 240, 248 },
		Sand = { 188, 160, 118 },
		Cobblestone = { 170, 160, 144 },
		Sandstone = { 200, 160, 116 },
		Basalt = { 92, 90, 98 },
		Glacier = { 190, 220, 236 },
	} :: { [string]: RGB },
	-- Eau : sombre et profonde, elle vit surtout de ce qu'elle reflète (ciel, traînée du soleil). Une eau claire ou à
	-- moitié réfléchissante (0,5 avant) virait au vert laiteux au couchant. Les rides fines viennent du matériau de
	-- Roblox et restent même à vague nulle ; les taches à contours nets vues de près étaient le reflet des nuages
	-- (captures 4151 et 4153) : la couverture nuageuse reste donc basse à l'aube et au couchant (images clés).
	water = {
		color = { 16, 60, 86 },
		transparency = 0.22,
		reflectance = 1,
		waveSize = 0.02, -- studs : vaguelettes calmes
		waveSpeed = 4,
	},
}

-- Images clés de la journée. La nuit est répétée à 0 h et à 24 h : le cycle se referme sans saut.
-- Le soleil de Roblox se lève vers 6 h et se couche vers 18 h (ClockTime).
LightingData.keyframes = {
	-- 0 h : nuit bleue, lune froide et claire.
	{
		hour = 0,
		ambient = { 96, 92, 108 },
		outdoorAmbient = { 156, 148, 166 },
		colorShift = { 150, 164, 214 },
		brightness = 1.9,
		exposure = 0.65,
		environmentDiffuse = 1,
		fogColor = { 24, 36, 74 },
		fogEnd = 7000,
		atmosphereDensity = 0.18,
		atmosphereOffset = 0,
		atmosphereHaze = 1.6,
		atmosphereGlare = 0,
		atmosphereColor = { 112, 100, 124 },
		atmosphereDecay = { 84, 76, 104 },
		gradeSaturation = -0.04,
		gradeContrast = 0.05,
		gradeBrightness = 0.02,
		gradeTint = { 238, 236, 255 },
		bloomIntensity = 0.7,
		raysIntensity = 0,
		cloudCover = 0.42,
		cloudDensity = 0.3,
		cloudColor = { 92, 104, 150 },
	},
	-- 4 h 30 : pré-aube, une bande rose monte à l'est, le reste du ciel est encore bleu nuit.
	{
		hour = 4.5,
		ambient = { 96, 94, 126 },
		outdoorAmbient = { 174, 164, 202 },
		colorShift = { 190, 150, 200 },
		brightness = 2.2,
		exposure = 0.85,
		environmentDiffuse = 0.5,
		fogColor = { 120, 96, 140 },
		fogEnd = 8000,
		atmosphereDensity = 0.2,
		atmosphereOffset = 0,
		atmosphereHaze = 1.7,
		atmosphereGlare = 0.2,
		atmosphereColor = { 206, 120, 126 },
		atmosphereDecay = { 98, 90, 156 },
		gradeSaturation = 0.05,
		gradeContrast = 0.08,
		gradeBrightness = 0.01,
		gradeTint = { 246, 236, 255 },
		bloomIntensity = 0.5,
		raysIntensity = 0,
		cloudCover = 0.5,
		cloudDensity = 0.3,
		cloudColor = { 190, 130, 160 },
	},
	-- 5 h 18 : le soleil passe l'horizon, tout est pêche et lilas, encore très doux.
	{
		hour = 5.3,
		ambient = { 106, 96, 118 },
		outdoorAmbient = { 214, 194, 210 },
		colorShift = { 236, 156, 140 },
		brightness = 2.45,
		exposure = 0.86,
		environmentDiffuse = 0.4,
		fogColor = { 196, 140, 146 },
		fogEnd = 8500,
		atmosphereDensity = 0.27,
		atmosphereOffset = 0,
		atmosphereHaze = 2,
		atmosphereGlare = 0.35,
		atmosphereColor = { 226, 132, 116 },
		atmosphereDecay = { 140, 112, 176 },
		gradeSaturation = 0.05,
		gradeContrast = 0.09,
		gradeBrightness = 0,
		gradeTint = { 250, 236, 246 },
		bloomIntensity = 0.48,
		raysIntensity = 0.04,
		cloudCover = 0.42,
		cloudDensity = 0.18,
		cloudColor = { 206, 140, 154 },
	},
	-- 6 h : aube dorée, soleil bas, rose et pêche ; plus fraîche et plus tendre que le couchant.
	{
		hour = 6,
		ambient = { 108, 94, 112 },
		outdoorAmbient = { 196, 172, 182 },
		colorShift = { 255, 160, 92 },
		brightness = 2.65,
		exposure = 0.32,
		environmentDiffuse = 0.35,
		fogColor = { 244, 176, 150 },
		fogEnd = 9000,
		atmosphereDensity = 0.31,
		atmosphereOffset = 0,
		atmosphereHaze = 2.1,
		atmosphereGlare = 0.4,
		atmosphereColor = { 255, 152, 112 },
		atmosphereDecay = { 174, 134, 192 },
		gradeSaturation = 0.06,
		gradeContrast = 0.11,
		gradeBrightness = 0,
		gradeTint = { 255, 238, 234 },
		bloomIntensity = 0.45,
		raysIntensity = 0.12,
		cloudCover = 0.42,
		cloudDensity = 0.18,
		cloudColor = { 244, 168, 162 },
	},
	-- 7 h 30 : matin clair, l'or s'efface, l'air est lavé.
	{
		hour = 7.5,
		ambient = { 84, 82, 92 },
		outdoorAmbient = { 150, 146, 156 },
		colorShift = { 255, 206, 148 },
		brightness = 2.8,
		exposure = 0.2,
		environmentDiffuse = 0.35,
		fogColor = { 208, 214, 228 },
		fogEnd = 11000,
		atmosphereDensity = 0.28,
		atmosphereOffset = 0,
		atmosphereHaze = 1.6,
		atmosphereGlare = 0.25,
		atmosphereColor = { 236, 214, 200 },
		atmosphereDecay = { 150, 178, 220 },
		gradeSaturation = 0.04,
		gradeContrast = 0.08,
		gradeBrightness = 0,
		gradeTint = { 255, 246, 236 },
		bloomIntensity = 0.35,
		raysIntensity = 0.09,
		cloudCover = 0.5,
		cloudDensity = 0.3,
		cloudColor = { 255, 236, 222 },
	},
	-- 12 h : plein jour vif, ciel bleu franc, ombres nettes et légèrement froides.
	{
		hour = 12,
		ambient = { 92, 86, 82 },
		outdoorAmbient = { 164, 154, 146 },
		colorShift = { 255, 236, 200 },
		brightness = 2.45,
		exposure = 0.05,
		environmentDiffuse = 0.15,
		fogColor = { 176, 204, 230 },
		fogEnd = 12000,
		atmosphereDensity = 0.26,
		atmosphereOffset = 0,
		atmosphereHaze = 1.2,
		atmosphereGlare = 0.1,
		atmosphereColor = { 186, 212, 238 },
		atmosphereDecay = { 140, 180, 224 },
		gradeSaturation = -0.01,
		gradeContrast = 0.08,
		gradeBrightness = 0,
		gradeTint = { 255, 251, 244 },
		bloomIntensity = 0.25,
		raysIntensity = 0.07,
		cloudCover = 0.5,
		cloudDensity = 0.3,
		cloudColor = { 255, 253, 250 },
	},
	-- 16 h : après-midi chaud, lumière rasante qui sculpte le relief.
	{
		hour = 16,
		ambient = { 80, 78, 88 },
		outdoorAmbient = { 144, 138, 146 },
		colorShift = { 255, 210, 150 },
		brightness = 2.9,
		exposure = 0.12,
		environmentDiffuse = 0.35,
		fogColor = { 214, 206, 204 },
		fogEnd = 11000,
		atmosphereDensity = 0.28,
		atmosphereOffset = 0,
		atmosphereHaze = 1.5,
		atmosphereGlare = 0.3,
		atmosphereColor = { 240, 214, 190 },
		atmosphereDecay = { 146, 170, 214 },
		gradeSaturation = 0.03,
		gradeContrast = 0.09,
		gradeBrightness = 0,
		gradeTint = { 255, 247, 236 },
		bloomIntensity = 0.35,
		raysIntensity = 0.1,
		cloudCover = 0.5,
		cloudDensity = 0.3,
		cloudColor = { 255, 240, 220 },
	},
	-- 17 h 18 : l'heure dorée commence, tout prend une couleur de miel.
	{
		hour = 17.3,
		ambient = { 94, 84, 98 },
		outdoorAmbient = { 166, 146, 152 },
		colorShift = { 255, 160, 84 },
		brightness = 3,
		exposure = 0.3,
		environmentDiffuse = 0.35,
		fogColor = { 240, 178, 130 },
		fogEnd = 9500,
		atmosphereDensity = 0.31,
		atmosphereOffset = 0,
		atmosphereHaze = 1.9,
		atmosphereGlare = 0.5,
		atmosphereColor = { 255, 170, 96 },
		atmosphereDecay = { 172, 130, 190 },
		gradeSaturation = 0.08,
		gradeContrast = 0.09,
		gradeBrightness = 0,
		gradeTint = { 255, 240, 230 },
		bloomIntensity = 0.42,
		raysIntensity = 0.13,
		cloudCover = 0.42,
		cloudDensity = 0.2,
		cloudColor = { 244, 176, 150 },
	},
	-- 18 h 30 : le grand couchant. Soleil sur l'horizon, orange vers mauve, nuages roses, ombres bleutées.
	{
		hour = 18.5,
		ambient = { 118, 102, 120 },
		outdoorAmbient = { 238, 210, 218 },
		colorShift = { 255, 126, 48 },
		brightness = 2.85,
		exposure = 0.35,
		environmentDiffuse = 0.35,
		fogColor = { 230, 130, 96 },
		fogEnd = 8500,
		atmosphereDensity = 0.33,
		atmosphereOffset = 0,
		atmosphereHaze = 2.12,
		atmosphereGlare = 0.66,
		atmosphereColor = { 255, 134, 60 },
		atmosphereDecay = { 170, 100, 206 },
		gradeSaturation = 0.08,
		gradeContrast = 0.16,
		gradeBrightness = 0,
		gradeTint = { 255, 236, 234 },
		bloomIntensity = 0.55,
		raysIntensity = 0.2,
		cloudCover = 0.38,
		cloudDensity = 0.14,
		cloudColor = { 226, 124, 122 },
	},
	-- 19 h 18 : dernière lueur. Le soleil est passé, l'horizon reste rose, le haut du ciel bleuit.
	{
		hour = 19.3,
		ambient = { 106, 96, 128 },
		outdoorAmbient = { 222, 202, 232 },
		colorShift = { 230, 140, 150 },
		brightness = 2.6,
		exposure = 0.85,
		environmentDiffuse = 0.45,
		fogColor = { 176, 112, 140 },
		fogEnd = 8000,
		atmosphereDensity = 0.3,
		atmosphereOffset = 0,
		atmosphereHaze = 2.12,
		atmosphereGlare = 0.45,
		atmosphereColor = { 236, 120, 104 },
		atmosphereDecay = { 116, 84, 170 },
		gradeSaturation = 0.08,
		gradeContrast = 0.09,
		gradeBrightness = 0.01,
		gradeTint = { 248, 234, 248 },
		bloomIntensity = 0.5,
		raysIntensity = 0,
		cloudCover = 0.4,
		cloudDensity = 0.18,
		cloudColor = { 170, 104, 134 },
	},
	-- 20 h 12 : heure bleue, un fil de mauve au ras de l'horizon.
	{
		hour = 20.2,
		ambient = { 86, 90, 122 },
		outdoorAmbient = { 146, 150, 190 },
		colorShift = { 150, 150, 226 },
		brightness = 2.32,
		exposure = 0.72,
		environmentDiffuse = 1,
		fogColor = { 66, 68, 120 },
		fogEnd = 7000,
		atmosphereDensity = 0.19,
		atmosphereOffset = 0,
		atmosphereHaze = 1.6,
		atmosphereGlare = 0.1,
		atmosphereColor = { 120, 98, 160 },
		atmosphereDecay = { 52, 60, 124 },
		gradeSaturation = 0.04,
		gradeContrast = 0.07,
		gradeBrightness = 0.02,
		gradeTint = { 232, 234, 255 },
		bloomIntensity = 0.5,
		raysIntensity = 0,
		cloudCover = 0.5,
		cloudDensity = 0.3,
		cloudColor = { 126, 104, 164 },
	},
	-- 24 h : même image que 0 h.
	{
		hour = 24,
		ambient = { 96, 92, 108 },
		outdoorAmbient = { 156, 148, 166 },
		colorShift = { 150, 164, 214 },
		brightness = 1.9,
		exposure = 0.65,
		environmentDiffuse = 1,
		fogColor = { 24, 36, 74 },
		fogEnd = 7000,
		atmosphereDensity = 0.18,
		atmosphereOffset = 0,
		atmosphereHaze = 1.6,
		atmosphereGlare = 0,
		atmosphereColor = { 112, 100, 124 },
		atmosphereDecay = { 84, 76, 104 },
		gradeSaturation = -0.04,
		gradeContrast = 0.05,
		gradeBrightness = 0.02,
		gradeTint = { 238, 236, 255 },
		bloomIntensity = 0.7,
		raysIntensity = 0,
		cloudCover = 0.42,
		cloudDensity = 0.3,
		cloudColor = { 92, 104, 150 },
	},
} :: { Keyframe }

return LightingData
