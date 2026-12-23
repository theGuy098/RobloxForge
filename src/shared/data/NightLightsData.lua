--!strict
-- Réglages des fenêtres et lanternes du soir (NightLightsController, logique dans NightLights).
-- Toutes les heures sont en heures d'horloge du jeu (Lighting.ClockTime, 0 à 24).

local NightLightsData = {}

-- Fondus : allumage progressif de 17 h 30 à 18 h 30, extinction progressive de 6 h à 7 h.
-- Entre les deux (18 h 30 à 6 h), tout est allumé ; de 7 h à 17 h 30, tout est éteint.
NightLightsData.FADE_IN_START = 17.5
NightLightsData.FADE_IN_END = 18.5
NightLightsData.FADE_OUT_START = 6
NightLightsData.FADE_OUT_END = 7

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
NightLightsData.GLOW_COLOR = { 255, 184, 92 } :: { number }
NightLightsData.GLOW_MIX = 0.85
NightLightsData.GLASS_COLOR = { 255, 208, 130 } :: { number }
NightLightsData.GLASS_MIX = 0.8
-- Une vitre allumée devient presque transparente à l'oeil : transparence visée à pleine nuit.
NightLightsData.GLASS_NIGHT_TRANSPARENCY = 0.2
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
