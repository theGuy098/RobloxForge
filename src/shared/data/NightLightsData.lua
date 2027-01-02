--!strict
-- Réglages des fenêtres et lanternes du soir (NightLightsController, logique dans NightLights).
-- Toutes les heures sont en heures d'horloge du jeu (Lighting.ClockTime, 0 à 24).

local NightLightsData = {}

-- ATTENTION : c'est l'heure du SOLEIL (Lighting.ClockTime), pas l'heure affichée. Le soir, le soleil ralentit
-- (LightingData.sunShift) : 17,3 vaut 17 h 48 affichées, 17,9 vaut 18 h 55. Les fenêtres s'allument donc pendant le
-- couchant, encore bien clair, et tout brille à la nuit.
-- Fondus : allumage de 17,3 à 17,9, extinction de 6 h à 7 h. Entre les deux, tout est allumé ; le jour, tout est éteint.
NightLightsData.FADE_IN_START = 17.3
NightLightsData.FADE_IN_END = 17.9
NightLightsData.FADE_OUT_START = 6
NightLightsData.FADE_OUT_END = 7
-- Maisons de la carte : chacune s'allume à son tour dans cette fenêtre, en une part SOLO de sa durée (environ 12 s).
NightLightsData.SOLO_FADE = 0.2

-- Où chercher les lumières : chemins sous Workspace. Le premier est l'ancien monde (pièces à rôle « Glow » et
-- « Glass »), les autres les lieux de la carte, où les vitres d'une maison ne font qu'une pièce nommée « Glass », ses
-- lanternes une pièce « Glow », et où chaque lampe est une attache « PointCarte » (tools/studio/poser_village.luau).
NightLightsData.ROOTS = {
	{ path = { "World" }, map = false },
	{ path = { "Carte", "ValDAube", "Village" }, map = true },
	{ path = { "Carte", "Cote", "Mareval", "Maisons" }, map = true },
	{ path = { "Carte", "Cote", "Mareval", "Lieux" }, map = true },
	{ path = { "Carte", "Cote", "Mareval", "Quais" }, map = true },
	{ path = { "Carte", "Cote", "Mareval", "Navires" }, map = true },
	{ path = { "Carte", "Cote", "Mareval", "Decor" }, map = true },
	{ path = { "Carte", "Hautepine" }, map = true },
	{ path = { "Carte", "Selvent" }, map = true },
	{ path = { "Carte", "Vigile" }, map = true },
	{ path = { "Carte", "Croquevase" }, map = true },
	{ path = { "Carte", "Cantelame" }, map = true },
	{ path = { "Carte", "DernierFeu" }, map = true },
	{ path = { "Carte", "Cruxmont" }, map = true },
	{ path = { "Carte", "Feuillancre" }, map = true },
	{ path = { "Carte", "Brasillon" }, map = true },
} :: { { path: { string }, map: boolean } }
NightLightsData.LAMP_TAG = "PointCarte"
NightLightsData.LAMP_NAMES = { lumiere = true } :: { [string]: boolean }
-- Intérieurs (étiquette posée par `pose`) : leurs feux et bougies gardent leur éclat, de jour comme de nuit.
NightLightsData.INTERIOR_TAG = "InterieurCarte"
-- Lumière posée en dur dans la place pour les parties sans script (tools/studio/poser_lumieres_village.luau) :
-- éteinte dès que ce contrôleur prend la main.
NightLightsData.STATIC_NAME = "LumierePosee"
-- Une lampe plus forte que ce seuil (attribut Intensite) est à l'intérieur : elle brûle aussi le jour.
NightLightsData.INDOOR_INTENSITY = 1.8
-- Du feu, et non une bougie : part de vert de la couleur sous ce seuil (0 à 255). Il vacille.
NightLightsData.FIRE_GREEN = 165
-- Échelles entre les attributs du manifeste et une PointLight, réglées à l'oeil au village (captures 9846 à 9848).
NightLightsData.LAMP_RANGE_SCALE = 1.5
NightLightsData.LAMP_BRIGHTNESS_SCALE = 1.7
-- À l'intérieur : bien moins fort et plus crème, sinon les murs clairs brûlent (captures 9851 puis 9855).
NightLightsData.INDOOR_BRIGHTNESS_SCALE = 0.5
NightLightsData.INDOOR_CREAM = { 255, 220, 186 } :: { number }
NightLightsData.INDOOR_CREAM_MIX = 0.45
NightLightsData.LAMP_MAX_RANGE = 48 -- studs
NightLightsData.LAMP_MAX_DISTANCE = 190 -- studs : le village se voit de loin
NightLightsData.LAMP_FADE = 40 -- studs : une lampe naît et meurt en douceur au bord de cette distance
-- Lampes d'intérieur les plus proches qui portent une ombre (sans elle, leur lumière traverse les murs).
NightLightsData.MAX_SHADOWS = 3
NightLightsData.MAX_SHADOWS_LOW = 2
-- Sans ombre, une lampe d'intérieur se resserre pour ne pas éclairer l'herbe à travers le mur.
NightLightsData.NO_SHADOW_RANGE = 0.6
NightLightsData.FLICKER_DEPTH = 0.16 -- part de l'éclat qui vacille
NightLightsData.FLICKER_SECONDS = 0.08
NightLightsData.GAIN_SECONDS = 0.8 -- montée d'une lampe qui vient d'être choisie

-- Lumières ponctuelles : au plus 8 autour du joueur (4 en qualité basse), jamais d'ombre.
NightLightsData.MAX_LIGHTS = 8
NightLightsData.MAX_LIGHTS_LOW = 4
-- Préréglages de QualityPresets considérés « basse » pour le nombre de lumières.
NightLightsData.LOW_PRESETS = { tres_bas = true, bas = true } :: { [string]: boolean }
NightLightsData.LIGHT_RANGE = 18 -- studs
NightLightsData.LIGHT_BRIGHTNESS = 1.6
NightLightsData.LIGHT_COLOR = { 255, 178, 96 } :: { number }
NightLightsData.LIGHT_MAX_DISTANCE = 110 -- studs autour du joueur
NightLightsData.LIGHT_MIN_SPACING = 10 -- studs entre deux lumières : évite d'en gaspiller sur un seul lampadaire
-- Une lanterne proche du joueur compte comme plus proche qu'une fenêtre (distance x ce facteur).
NightLightsData.GLOW_PRIORITY = 0.7
-- Une lumière déjà allumée garde sa place tant qu'une autre n'est pas nettement meilleure.
NightLightsData.STICKY_FACTOR = 0.8

-- Teinte chaude des pièces : mélange de la couleur d'origine vers la couleur de nuit.
-- Teintes sombres exprès : en Neon, un orange clair vire au jaune citron (vu : 226, 150, 66 est citron, capture 9846 ;
-- 190, 100, 42 est ambré, 9853).
NightLightsData.GLOW_COLOR = { 206, 114, 48 } :: { number }
NightLightsData.GLOW_MIX = 1
NightLightsData.GLASS_COLOR = { 190, 100, 42 } :: { number }
NightLightsData.GLASS_MIX = 1
-- Une vitre allumée devient presque transparente à l'oeil : transparence visée à pleine nuit.
NightLightsData.GLASS_NIGHT_TRANSPARENCY = 0.1
-- Au-dessus de ce niveau (0 à 1), la pièce passe en matériau Neon ; en dessous, matériau d'origine.
NightLightsData.NEON_LEVEL = 0.08

-- Reconnaissance : attributs « Role » posés par le générateur de carte, et pièces Neon des villes.
NightLightsData.ROLE_GLOW = "Glow"
NightLightsData.ROLE_GLASS = "Glass"
NightLightsData.MAX_NEON_VOLUME = 60 -- studs cubes : au-delà ce n'est plus une lanterne
NightLightsData.MAX_NEON_TRANSPARENCY = 0.5 -- au-delà : zone d'effet, pas une lampe
-- Pièces sous un ancêtre dont le nom commence ainsi : effets visuels, pas du décor.
NightLightsData.TRANSIENT_PREFIXES =
	{ "Vfx", "Fx", "Telegraph", "MondeMeteo", "_Test" } :: { string }

-- Exclusions par nom (minuscules, sans accent) d'un ancêtre ou de la pièce :
--   - eau : les plans d'eau de la carte portent le rôle « Glass » (fontaine, puits) : jamais de fenêtre ;
--   - feu : braseros et forges restent allumés de jour comme de nuit, hors du cycle.
NightLightsData.WATER_HINTS =
	{ "fontaine", "puits", "bassin", "eau", "water", "etang", "lac" } :: { string }
NightLightsData.FIRE_HINTS = { "brasero", "forge", "feu", "fire", "braise" } :: { string }

-- Une lanterne Neon est plate et jaune en plein jour : de jour elle prend un matériau mat (SmoothPlastic, dans le contrôleur) et une teinte
-- assombrie (part de la couleur d'origine), puis s'allume au soir.
NightLightsData.DAY_GLOW_SHADE = 0.5

-- Parcours et mises à jour.
NightLightsData.MAX_PARTS = 600 -- pièces suivies au plus
NightLightsData.SCAN_CHUNK = 1500 -- instances examinées avant de rendre la main
NightLightsData.TICK_SECONDS = 0.25 -- cadence de lecture de l'heure et de mise à jour
NightLightsData.LIGHT_REFRESH_TICKS = 4 -- choix des lumières : une fois par seconde
NightLightsData.MAX_ANCESTOR_DEPTH = 12 -- niveaux d'ancêtres examinés pour exclure personnages et effets
NightLightsData.LEVEL_EPSILON = 0.01 -- variation de niveau minimale avant de réécrire les pièces

return NightLightsData
