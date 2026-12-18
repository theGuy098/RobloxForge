--!strict
-- Cycle jour/nuit (logique pure, sans aucune API Roblox).
-- L'heure de jeu est déduite de l'heure serveur (injectée en paramètre) : tous les joueurs d'un même
-- serveur voient donc le même ciel, et les tests Lune donnent les mêmes valeurs que le jeu.
-- Les couleurs sont interpolées en HSV : la teinte fait le plus court chemin, et les tons intermédiaires
-- ne virent pas au gris comme avec un simple mélange RGB. La nuit a un plancher de luminosité : elle reste
-- bleutée et lisible sur un écran de téléphone, sans jamais devenir noire.

export type RGB = { number }

export type Config = {
	-- Durée réelle d'un jour de jeu, en secondes (2400 s = 40 minutes par défaut).
	cycleSeconds: number,
	-- Décalage de l'horloge, en secondes réelles : permet de caler l'aube sans toucher au serveur.
	offsetSeconds: number,
}

export type Lighting = {
	-- Heure de jeu normalisée, dans [0, 24[.
	clock: number,
	ambient: RGB,
	outdoorAmbient: RGB,
	colorShift: RGB,
	brightness: number,
	fogColor: RGB,
	-- Distance (en studs) à laquelle le brouillard devient opaque.
	fogEnd: number,
	-- Densité de l'Atmosphere, dans [0, 1].
	atmosphereDensity: number,
	-- Hauteur du soleil en degrés (-90 à 90) : informative (UI, sons), Roblox règle le soleil via ClockTime.
	sunElevation: number,
}

export type Phase = "aube" | "jour" | "crepuscule" | "nuit"

type Keyframe = {
	hour: number,
	ambient: RGB,
	outdoorAmbient: RGB,
	colorShift: RGB,
	brightness: number,
	fogColor: RGB,
	fogEnd: number,
	atmosphereDensity: number,
}

local DayNight = {}

DayNight.DEFAULT_CONFIG = { cycleSeconds = 2400, offsetSeconds = 0 } :: Config

-- Plancher de chaque canal de la lumière ambiante : la nuit reste visible, jamais noire.
DayNight.AMBIENT_FLOOR = 45

-- Images clés toutes les 6 heures. La nuit est répétée à 0 h et à 24 h pour que le cycle se referme
-- sans saut : la lumière de 23 h 59 est la même que celle de 0 h.
-- Le jour reprend les valeurs de SceneryStyle, pour que le midi ressemble à l'éclairage déjà en place.
local KEYFRAMES: { Keyframe } = {
	{
		hour = 0,
		ambient = { 62, 72, 112 },
		outdoorAmbient = { 78, 92, 134 },
		colorShift = { 120, 140, 210 },
		brightness = 0.9,
		fogColor = { 38, 46, 78 },
		fogEnd = 6000,
		atmosphereDensity = 0.22,
	},
	{
		hour = 6,
		ambient = { 150, 112, 120 },
		outdoorAmbient = { 196, 150, 140 },
		colorShift = { 255, 176, 120 },
		brightness = 1.8,
		fogColor = { 232, 170, 150 },
		fogEnd = 9000,
		atmosphereDensity = 0.3,
	},
	{
		hour = 12,
		ambient = { 118, 116, 134 },
		outdoorAmbient = { 168, 172, 190 },
		colorShift = { 255, 240, 214 },
		brightness = 2.5,
		fogColor = { 199, 216, 238 },
		fogEnd = 12000,
		atmosphereDensity = 0.3,
	},
	{
		hour = 18,
		ambient = { 132, 96, 110 },
		outdoorAmbient = { 186, 128, 120 },
		colorShift = { 255, 168, 110 },
		brightness = 1.9,
		fogColor = { 222, 160, 140 },
		fogEnd = 9000,
		atmosphereDensity = 0.32,
	},
	{
		hour = 24,
		ambient = { 62, 72, 112 },
		outdoorAmbient = { 78, 92, 134 },
		colorShift = { 120, 140, 210 },
		brightness = 0.9,
		fogColor = { 38, 46, 78 },
		fogEnd = 6000,
		atmosphereDensity = 0.22,
	},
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

-- Éclairage complet à une heure de jeu : chaque valeur est interpolée entre les deux images clés voisines.
function DayNight.lighting(clock: number): Lighting
	local hour = normalizeHour(clock)
	local index = math.floor(hour / 6)
	local from = KEYFRAMES[index + 1]
	local to = KEYFRAMES[index + 2]
	local t = (hour - from.hour) / (to.hour - from.hour)
	local s = smoothstep(t)

	local function lerp(a: number, b: number): number
		return a + (b - a) * s
	end

	return {
		clock = hour,
		ambient = floorChannels(mixColor(from.ambient, to.ambient, s)),
		outdoorAmbient = floorChannels(mixColor(from.outdoorAmbient, to.outdoorAmbient, s)),
		colorShift = mixColor(from.colorShift, to.colorShift, s),
		brightness = lerp(from.brightness, to.brightness),
		fogColor = mixColor(from.fogColor, to.fogColor, s),
		fogEnd = lerp(from.fogEnd, to.fogEnd),
		atmosphereDensity = clamp(lerp(from.atmosphereDensity, to.atmosphereDensity), 0, 1),
		-- Soleil : -90° à minuit, 0° à 6 h et 18 h, 90° à midi.
		sunElevation = math.sin((hour - 6) / 24 * 2 * math.pi) * 90,
	}
end

return DayNight
