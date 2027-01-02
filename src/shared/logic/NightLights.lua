--!strict
-- Logique pure des fenêtres et lanternes du soir : niveau d'allumage selon l'heure, reconnaissance des
-- pièces, mélange des couleurs et choix des quelques lumières ponctuelles autour du joueur.

local NightLightsData = require("../data/NightLightsData")

export type RGB = { number }
export type Kind = "glow" | "glass"
-- `reach` : distance au-delà de laquelle ce candidat est ignoré (celle de l'appel sinon).
export type Candidate = {
	x: number,
	y: number,
	z: number,
	kind: Kind,
	sticky: boolean,
	reach: number?,
}
-- Réglage d'une PointLight tiré des attributs d'une attache « PointCarte ».
export type Lamp = { range: number, brightness: number, indoor: boolean, fire: boolean }

local NightLights = {}

local function smooth(t: number): number
	local k = math.clamp(t, 0, 1)
	return k * k * (3 - 2 * k)
end

local function isFinite(value: number): boolean
	return value == value and value > -math.huge and value < math.huge
end

-- Fenêtre propre à une source : `turn` (0 à 1) est son tour dans la fenêtre commune ; sans tour, toute la fenêtre.
local function window(from: number, to: number, turn: number?): (number, number)
	if turn == nil then
		return from, to
	end
	local solo = (to - from) * NightLightsData.SOLO_FADE
	local start = from + (to - from - solo) * math.clamp(turn, 0, 1)
	return start, start + solo
end

-- Niveau d'allumage de 0 (éteint) à 1 (plein), avec fondus lissés aux deux bouts de la nuit. `turn` : voir `window`.
function NightLights.level(clock: number, turn: number?): number
	if not isFinite(clock) then
		return 0
	end
	local hour = clock % 24
	local d = NightLightsData
	if hour >= d.FADE_IN_START then
		local from, to = window(d.FADE_IN_START, d.FADE_IN_END, turn)
		return smooth((hour - from) / (to - from))
	end
	if hour < d.FADE_OUT_END then
		local from, to = window(d.FADE_OUT_START, d.FADE_OUT_END, turn)
		return 1 - smooth((hour - from) / (to - from))
	end
	return 0
end

-- Vrai si aucune source, avec ou sans tour, ne peut avoir changé de niveau entre ces deux heures : toutes deux en
-- plein jour, ou toutes deux en pleine nuit. Le contrôleur ne relit alors pas sa liste de pièces.
function NightLights.steady(before: number, now: number): boolean
	if not isFinite(before) or not isFinite(now) then
		return false
	end
	local d = NightLightsData
	local a, b = before % 24, now % 24
	local function day(hour: number): boolean
		return hour >= d.FADE_OUT_END and hour < d.FADE_IN_START
	end
	local function night(hour: number): boolean
		return hour >= d.FADE_IN_END or hour < d.FADE_OUT_START
	end
	return (day(a) and day(b)) or (night(a) and night(b))
end

-- Tour d'une maison (0 à 1), tiré de son nom : fixe, le même pour ses vitres et ses lampes.
function NightLights.turn(name: string): number
	local seed = 0
	for i = 1, #name do
		seed = (seed * 31 + string.byte(name, i)) % 9973
	end
	return seed % 101 / 100
end

-- Lampe décrite par les attributs Portee, Intensite et Couleur (canal vert, 0 à 255) d'une attache.
function NightLights.lamp(range: number, intensity: number, green: number): Lamp
	local d = NightLightsData
	local indoor = intensity >= d.INDOOR_INTENSITY
	return {
		range = math.min(range * d.LAMP_RANGE_SCALE, d.LAMP_MAX_RANGE),
		brightness = intensity
			* (if indoor then d.INDOOR_BRIGHTNESS_SCALE else d.LAMP_BRIGHTNESS_SCALE),
		indoor = indoor,
		fire = green <= d.FIRE_GREEN,
	}
end

-- Éclat d'une lampe selon sa distance au joueur : plein, puis nul au bord de sa portée d'affichage.
function NightLights.distanceGain(distance: number): number
	local d = NightLightsData
	return smooth((d.LAMP_MAX_DISTANCE - distance) / d.LAMP_FADE)
end

-- Vacillement d'un feu : trois ondes de périodes sans rapport, entre 1 - FLICKER_DEPTH et 1. `calm` : fixe.
function NightLights.flicker(time: number, turn: number, calm: boolean): number
	local depth = NightLightsData.FLICKER_DEPTH
	if calm then
		return 1 - depth / 2
	end
	local t = time + turn * 50
	local wave = (math.sin(t * 7.3) + math.sin(t * 12.1 + 1.7) * 0.6 + math.sin(t * 3.1) * 0.8)
		/ 2.4
	return 1 - depth * (0.5 - 0.5 * wave)
end

-- Ombres permises en même temps : 2 sur téléphone, 3 sinon.
function NightLights.maxShadows(presetId: string?, lowEffects: boolean): number
	return if NightLights.maxLights(presetId, lowEffects) == NightLightsData.MAX_LIGHTS_LOW
		then NightLightsData.MAX_SHADOWS_LOW
		else NightLightsData.MAX_SHADOWS
end

-- Nombre de lumières ponctuelles permises : 4 en qualité basse (préréglage bas ou très bas, ou effets
-- « basse » du menu), 8 sinon.
function NightLights.maxLights(presetId: string?, lowEffects: boolean): number
	local low = lowEffects or (presetId ~= nil and NightLightsData.LOW_PRESETS[presetId] == true)
	return if low then NightLightsData.MAX_LIGHTS_LOW else NightLightsData.MAX_LIGHTS
end

-- Nature d'une pièce : « glow » (lanterne), « glass » (vitre) ou nil si ce n'est pas une source de lumière.
function NightLights.classify(
	role: string?,
	material: string,
	anchored: boolean,
	transparency: number,
	volume: number
): Kind?
	local d = NightLightsData
	if role == d.ROLE_GLOW then
		return "glow"
	end
	if role == d.ROLE_GLASS then
		return "glass"
	end
	if role ~= nil then
		return nil
	end
	if
		material == "Neon"
		and anchored
		and transparency < d.MAX_NEON_TRANSPARENCY
		and volume <= d.MAX_NEON_VOLUME
	then
		return "glow"
	end
	return nil
end

-- Vrai si un nom d'ancêtre indique un effet visuel (aucune lumière du soir pour ces pièces).
function NightLights.isTransientName(name: string): boolean
	for _, prefix in NightLightsData.TRANSIENT_PREFIXES do
		if string.sub(name, 1, #prefix) == prefix then
			return true
		end
	end
	return false
end

-- Mots d'un nom d'objet, en minuscules : « PosteForge », « puits_pierre » et « Fontaine2 » donnent
-- { "poste", "forge" }, { "puits", "pierre" } et { "fontaine" }.
local function wordsOf(name: string): { string }
	local spaced = string.gsub(name, "(%l)(%u)", "%1 %2")
	local words: { string } = {}
	for word in string.gmatch(string.lower(spaced), "%a+") do
		table.insert(words, word)
	end
	return words
end

-- Mot entier seulement : « eau » ne doit pas reconnaître « bateau » ni « chateau ».
local function containsHint(name: string, hints: { string }): boolean
	for _, word in wordsOf(name) do
		if table.find(hints, word) ~= nil then
			return true
		end
	end
	return false
end

-- Famille d'un nom : « water » (plan d'eau), « fire » (feu qui reste allumé) ou nil.
function NightLights.exclusion(name: string): string?
	if containsHint(name, NightLightsData.WATER_HINTS) then
		return "water"
	end
	if containsHint(name, NightLightsData.FIRE_HINTS) then
		return "fire"
	end
	return nil
end

-- Vrai si une pièce de cette nature peut s'allumer sous un ancêtre de la famille donnée.
function NightLights.allowed(kind: Kind, exclusion: string?): boolean
	if exclusion == "fire" then
		return false
	end
	return not (exclusion == "water" and kind == "glass")
end

-- Couleur de jour : une lanterne Neon d'origine est assombrie (elle ne brille pas en plein jour).
function NightLights.dayColor(kind: Kind, base: RGB, wasNeon: boolean): RGB
	if kind ~= "glow" or not wasNeon then
		return base
	end
	local shade = NightLightsData.DAY_GLOW_SHADE
	return { base[1] * shade, base[2] * shade, base[3] * shade }
end

local function mixRgb(a: RGB, b: RGB, t: number): RGB
	return {
		a[1] + (b[1] - a[1]) * t,
		a[2] + (b[2] - a[2]) * t,
		a[3] + (b[3] - a[3]) * t,
	}
end

-- Couleur d'une pièce au niveau donné : mélange de sa couleur d'origine vers la teinte chaude.
function NightLights.color(kind: Kind, base: RGB, level: number): RGB
	local d = NightLightsData
	local target = if kind == "glow" then d.GLOW_COLOR else d.GLASS_COLOR
	local mix = if kind == "glow" then d.GLOW_MIX else d.GLASS_MIX
	return mixRgb(base, target, mix * math.clamp(level, 0, 1))
end

-- Transparence d'une pièce au niveau donné (seules les vitres changent).
function NightLights.transparency(kind: Kind, base: number, level: number): number
	if kind ~= "glass" then
		return base
	end
	local target = math.min(base, NightLightsData.GLASS_NIGHT_TRANSPARENCY)
	return base + (target - base) * math.clamp(level, 0, 1)
end

-- Vrai quand la pièce doit être en matériau Neon.
function NightLights.useNeon(level: number): boolean
	return level > NightLightsData.NEON_LEVEL
end

-- Luminosité d'une PointLight au niveau donné.
function NightLights.brightness(level: number): number
	return NightLightsData.LIGHT_BRIGHTNESS * math.clamp(level, 0, 1)
end

-- Choisit au plus `limit` candidats : les plus proches de `origin` (en tenant compte de la priorité des
-- lanternes et de la stabilité), à moins de `maxDistance`, espacés d'au moins `minSpacing`.
-- Renvoie les indices des candidats retenus, du plus proche au plus loin.
function NightLights.pick(
	candidates: { Candidate },
	origin: { number },
	limit: number,
	maxDistance: number,
	minSpacing: number
): { number }
	local d = NightLightsData
	local scored: { { index: number, score: number } } = {}
	for index, c in candidates do
		local dx, dy, dz = c.x - origin[1], c.y - origin[2], c.z - origin[3]
		local squared = dx * dx + dy * dy + dz * dz
		local reach = c.reach or maxDistance
		if squared <= reach * reach then
			local score = math.sqrt(squared)
			if c.kind == "glow" then
				score *= d.GLOW_PRIORITY
			end
			if c.sticky then
				score *= d.STICKY_FACTOR
			end
			table.insert(scored, { index = index, score = score })
		end
	end
	table.sort(scored, function(a, b)
		if a.score ~= b.score then
			return a.score < b.score
		end
		return a.index < b.index
	end)
	local chosen: { number } = {}
	local spacingSquared = minSpacing * minSpacing
	for _, entry in scored do
		if #chosen >= limit then
			break
		end
		local c = candidates[entry.index]
		local free = true
		for _, otherIndex in chosen do
			local o = candidates[otherIndex]
			local dx, dy, dz = c.x - o.x, c.y - o.y, c.z - o.z
			if dx * dx + dy * dy + dz * dz < spacingSquared then
				free = false
				break
			end
		end
		if free then
			table.insert(chosen, entry.index)
		end
	end
	return chosen
end

return NightLights
