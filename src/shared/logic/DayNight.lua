--!strict
-- Cycle jour/nuit (logique pure, sans aucune API Roblox).
-- L'heure de jeu est déduite de l'heure serveur (injectée en paramètre) : tous les joueurs d'un même
-- serveur voient donc le même ciel, et les tests Lune donnent les mêmes valeurs que le jeu.
-- Les couleurs sont interpolées en HSV : la teinte fait le plus court chemin, et les tons intermédiaires
-- ne virent pas au gris comme avec un simple mélange RGB. La nuit a un plancher de luminosité : elle reste
-- bleutée et lisible sur un écran de téléphone, sans jamais devenir noire.

local LightingData = (require :: any)(
	if game ~= nil
		then game:GetService("ReplicatedStorage")
			:WaitForChild("Shared")
			:WaitForChild("data")
			:WaitForChild("LightingData")
		else "../data/LightingData"
)

export type RGB = { number }

export type Config = {
	-- Durée réelle d'un jour de jeu, en secondes (2400 s = 40 minutes par défaut).
	cycleSeconds: number,
	-- Décalage de l'horloge, en secondes réelles : permet de caler l'aube sans toucher au serveur.
	offsetSeconds: number,
	-- Jour et nuit de durées différentes : le jour va de `dayFrom` à `dayTo` (heures de jeu) en `daySeconds`, le reste
	-- passe en cycleSeconds - daySeconds. Absent : le temps coule partout à la même vitesse.
	daySeconds: number?,
	dayFrom: number?,
	dayTo: number?,
}

export type Lighting = {
	-- Heure de jeu normalisée, dans [0, 24[.
	clock: number,
	-- Heure du soleil (Lighting.ClockTime) : l'heure de jeu décalée par LightingData.sunShift, dans [0, 24[.
	sunClock: number,
	ambient: RGB,
	outdoorAmbient: RGB,
	colorShift: RGB,
	brightness: number,
	exposure: number,
	-- Part de la couleur du ciel qui teinte les ombres (Lighting.EnvironmentDiffuseScale) : bas le jour, les murs
	-- blancs ne virent pas au bleu ; plein la nuit.
	environmentDiffuse: number,
	-- Force des reflets du ciel sur l'eau et le métal (Lighting.EnvironmentSpecularScale).
	environmentSpecular: number,
	fogColor: RGB,
	-- Distance (en studs) à laquelle le brouillard devient opaque.
	fogEnd: number,
	-- Atmosphere : densité dans [0, 1], décalage, brume, éblouissement, couleurs de l'air et du lointain.
	atmosphereDensity: number,
	atmosphereOffset: number,
	atmosphereHaze: number,
	atmosphereGlare: number,
	atmosphereStart: number,
	-- Part de la brume de sous-bois admise à cette heure (LightingData.woodsFog).
	woods: number,
	atmosphereColor: RGB,
	atmosphereDecay: RGB,
	-- Étalonnage (ColorCorrectionEffect).
	gradeSaturation: number,
	gradeContrast: number,
	gradeBrightness: number,
	gradeTint: RGB,
	-- Intensités des effets à la qualité « haut ».
	bloomIntensity: number,
	raysIntensity: number,
	-- Nuages.
	cloudCover: number,
	cloudDensity: number,
	cloudColor: RGB,
	waterColor: RGB,
	waterReflectance: number,
	waterWaves: number,
	-- Taille du disque du soleil, en degrés.
	sunSize: number,
	-- Hauteur du soleil en degrés (-75,5 à 75,5 à la latitude choisie) : informative (UI, sons), Roblox règle le soleil via ClockTime.
	sunElevation: number,
}

export type Phase = "aube" | "jour" | "crepuscule" | "nuit"

local DayNight = {}

DayNight.DEFAULT_CONFIG = { cycleSeconds = 2400, offsetSeconds = 0 } :: Config

-- Plancher de chaque canal de la lumière ambiante : la nuit reste visible, jamais noire.
DayNight.AMBIENT_FLOOR = LightingData.AMBIENT_FLOOR :: number

-- Images clés : voir src/shared/data/LightingData.lua (source unique du réglage de lumière).
local KEYFRAMES = LightingData.keyframes :: { { [string]: any } }

-- Champs numériques interpolés tels quels, et champs couleur interpolés en HSV.
local NUMBER_FIELDS = {
	"brightness",
	"exposure",
	"environmentDiffuse",
	"environmentSpecular",
	"fogEnd",
	"atmosphereDensity",
	"atmosphereOffset",
	"atmosphereHaze",
	"atmosphereGlare",
	"atmosphereStart",
	"woods",
	"gradeSaturation",
	"gradeContrast",
	"gradeBrightness",
	"bloomIntensity",
	"raysIntensity",
	"cloudCover",
	"cloudDensity",
	"waterReflectance",
	"waterWaves",
	"sunSize",
}
local COLOR_FIELDS = {
	"colorShift",
	"fogColor",
	"atmosphereColor",
	"atmosphereDecay",
	"gradeTint",
	"cloudColor",
	"waterColor",
}

-- Vrai pour un nombre fini ; écarte NaN et l'infini, qui casseraient le cycle.
local function isFinite(n: number): boolean
	return n == n and n ~= math.huge and n ~= -math.huge
end

local function clamp(n: number, low: number, high: number): number
	return math.max(low, math.min(high, n))
end

-- Heure ramenée dans [0, 24[ ; 24 h et -1 h deviennent 0 h et 23 h.
local function normalizeHour(hour: number): number
	if not isFinite(hour) then
		return 0
	end
	return hour % 24
end

-- Conversion RGB (0 à 255) vers HSV (teinte dans [0, 1[, saturation et valeur dans [0, 1]).
local function toHsv(c: RGB): (number, number, number)
	local r, g, b = clamp(c[1], 0, 255) / 255, clamp(c[2], 0, 255) / 255, clamp(c[3], 0, 255) / 255
	local high = math.max(r, g, b)
	local low = math.min(r, g, b)
	local delta = high - low
	local saturation = if high > 0 then delta / high else 0
	local hue = 0
	if delta > 0 then
		if high == r then
			hue = ((g - b) / delta) % 6 / 6
		elseif high == g then
			hue = ((b - r) / delta + 2) / 6
		else
			hue = ((r - g) / delta + 4) / 6
		end
	end
	return hue % 1, saturation, high
end

-- Conversion HSV vers RGB (0 à 255, sans arrondi : l'arrondi est fait une seule fois, à la fin).
local function fromHsv(hue: number, saturation: number, value: number): RGB
	local h = (hue % 1) * 6
	local i = math.floor(h) % 6
	local f = h - math.floor(h)
	local p = value * (1 - saturation)
	local q = value * (1 - f * saturation)
	local t = value * (1 - (1 - f) * saturation)
	local r, g, b
	if i == 0 then
		r, g, b = value, t, p
	elseif i == 1 then
		r, g, b = q, value, p
	elseif i == 2 then
		r, g, b = p, value, t
	elseif i == 3 then
		r, g, b = p, q, value
	elseif i == 4 then
		r, g, b = t, p, value
	else
		r, g, b = value, p, q
	end
	return { r * 255, g * 255, b * 255 }
end

-- Interpolation de couleur : teinte par le plus court chemin sur le cercle, saturation et valeur linéaires.
local function mixColor(a: RGB, b: RGB, s: number): RGB
	local ha, sa, va = toHsv(a)
	local hb, sb, vb = toHsv(b)
	local dh = hb - ha
	if dh > 0.5 then
		dh -= 1
	elseif dh < -0.5 then
		dh += 1
	end
	return fromHsv((ha + dh * s) % 1, sa + (sb - sa) * s, va + (vb - va) * s)
end

-- Lissage de Hermite : vitesse nulle aux images clés, donc pas de cassure visible à 6 h, 12 h, 18 h.
local function smoothstep(t: number): number
	return t * t * (3 - 2 * t)
end

-- Plancher des canaux d'ambiance : aucune composante ne tombe sous DayNight.AMBIENT_FLOOR.
local function floorChannels(c: RGB): RGB
	return {
		math.max(DayNight.AMBIENT_FLOOR, c[1]),
		math.max(DayNight.AMBIENT_FLOOR, c[2]),
		math.max(DayNight.AMBIENT_FLOOR, c[3]),
	}
end

-- Heure de jeu dans [0, 24[ à partir de l'heure serveur (en secondes réelles).
-- Configuration absente ou invalide : on retombe sur DEFAULT_CONFIG plutôt que de figer le ciel.
function DayNight.clockTime(serverTimeSeconds: number, config: Config?): number
	local cfg = config or DayNight.DEFAULT_CONFIG
	local cycle = cfg.cycleSeconds
	if not (isFinite(cycle) and cycle > 0) then
		cycle = DayNight.DEFAULT_CONFIG.cycleSeconds
	end
	local offset = if isFinite(cfg.offsetSeconds) then cfg.offsetSeconds else 0
	local time = if isFinite(serverTimeSeconds) then serverTimeSeconds else 0
	-- Le modulo de Luau reste positif, y compris pour une heure serveur négative.
	local inCycle = (time + offset) % cycle
	local daySeconds, from, to = cfg.daySeconds, cfg.dayFrom, cfg.dayTo
	if
		daySeconds ~= nil
		and from ~= nil
		and to ~= nil
		and daySeconds > 0
		and daySeconds < cycle
		and from < to
	then
		-- Le cycle commence à l'aube : d'abord le jour, puis la nuit.
		if inCycle < daySeconds then
			return from + inCycle / daySeconds * (to - from)
		end
		return (to + (inCycle - daySeconds) / (cycle - daySeconds) * (24 - to + from)) % 24
	end
	return inCycle / cycle * 24
end

-- Phase du jour, pour les textes et les sons : aube 5 h-8 h, jour 8 h-17 h, crépuscule 17 h-20 h, nuit le reste.
function DayNight.phase(clock: number): Phase
	local hour = normalizeHour(clock)
	if hour >= 5 and hour < 8 then
		return "aube"
	elseif hour >= 8 and hour < 17 then
		return "jour"
	elseif hour >= 17 and hour < 20 then
		return "crepuscule"
	end
	return "nuit"
end

function DayNight.isNight(clock: number): boolean
	return DayNight.phase(clock) == "nuit"
end

-- Index de l'image clé qui précède `hour` (les images clés sont triées par heure croissante).
local function segmentIndex(hour: number): number
	local index = 1
	for i = 1, #KEYFRAMES - 1 do
		if hour >= (KEYFRAMES[i].hour :: number) then
			index = i
		end
	end
	return index
end

-- Heure du soleil pour une heure de jeu : voir LightingData.sunShift. Strictement croissante sur le jour.
function DayNight.sunClock(clock: number): number
	local hour = normalizeHour(clock)
	local points = LightingData.sunShift :: { { number } }
	local shift = 0
	for i = 1, #points - 1 do
		local a, b = points[i], points[i + 1]
		if hour >= a[1] and hour <= b[1] then
			shift = a[2] + (b[2] - a[2]) * smoothstep((hour - a[1]) / (b[1] - a[1]))
			break
		end
	end
	return normalizeHour(hour + shift)
end

-- Éclairage complet à une heure de jeu : chaque valeur est interpolée entre les deux images clés voisines.
function DayNight.lighting(clock: number): Lighting
	local hour = normalizeHour(clock)
	local index = segmentIndex(hour)
	local from = KEYFRAMES[index]
	local to = KEYFRAMES[index + 1]
	local fromHour: number, toHour: number = from.hour, to.hour
	local s = smoothstep((hour - fromHour) / (toHour - fromHour))

	local sunClock = DayNight.sunClock(hour)
	local out: { [string]: any } = { clock = hour, sunClock = sunClock }
	for _, key in NUMBER_FIELDS do
		local a: number, b: number = from[key], to[key]
		out[key] = a + (b - a) * s
	end
	for _, key in COLOR_FIELDS do
		out[key] = mixColor(from[key], to[key], s)
	end
	out.ambient = floorChannels(mixColor(from.ambient, to.ambient, s))
	out.outdoorAmbient = floorChannels(mixColor(from.outdoorAmbient, to.outdoorAmbient, s))
	out.atmosphereDensity = clamp(out.atmosphereDensity, 0, 1)
	-- Soleil de Roblox : 0° à 6 h et 18 h (heure du soleil), sunNoonElevation à midi, son opposé à minuit.
	local noonSine = math.sin(math.rad(LightingData.sunNoonElevation :: number))
	out.sunElevation = math.deg(math.asin(noonSine * math.sin((sunClock - 6) / 24 * 2 * math.pi)))
	return out :: any
end

-- Luminance estimée (0 à 255) d'un sol d'herbe à l'heure donnée, à partir du réglage de lumière (voir
-- LightingData.ground). Sert aux tests et à vérifier que le sol reste lisible à toute heure.
function DayNight.groundLuma(clock: number): number
	local light = DayNight.lighting(clock)
	local g = LightingData.ground
	local out = light.outdoorAmbient
	local ambientLuma = 0.2126 * out[1] + 0.7152 * out[2] + 0.0722 * out[3]
	local sine = math.sin(math.rad(light.sunElevation))
	local direct = if sine > 0
		then g.sunK * light.brightness * sine
		else g.moonK * light.brightness * -sine
	-- LightingRig plafonne la teinte et la lumière directe à blancMax : le sol affiché suit le même plafond.
	local cap: number = LightingData.blancMax
	return cap * 2 ^ light.exposure * (g.ambientK * ambientLuma + direct * cap)
end

return DayNight
