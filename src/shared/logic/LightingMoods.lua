--!strict
-- Ambiances par-dessus la lumière de l'heure (logique pure, aucune API Roblox) : applique régions, météo et intérieurs
-- (data/LightingMoodsData.lua) à la sortie de DayNight.lighting, et fait glisser leurs poids dans le temps.

local Data = require("../data/LightingMoodsData")

export type RGB = { number }
export type Weighted = { mood: Data.Mood, weight: number }
export type Weights = { [string]: number }

local LightingMoods = {}

local LUMA = { 0.2126, 0.7152, 0.0722 }
local MAX_CHANNEL = 255
-- Sous ce poids, une ambiance est retirée.
local MIN_WEIGHT = 0.002
-- Bornes de sécurité des champs qui en ont besoin après addition.
local LIMITS = {
	atmosphereDensity = { 0, 0.6 },
	atmosphereHaze = { 0, 10 },
	atmosphereOffset = { 0, 1 },
	environmentSpecular = { 0, 1 },
	environmentDiffuse = { 0, 1 },
	cloudCover = { 0, 1 },
	cloudDensity = { 0, 1 },
	waterReflectance = { 0, 1 },
	waterWaves = { 0, 1 },
	bloomIntensity = { 0, 2 },
	raysIntensity = { 0, 1 },
} :: { [string]: { number } }

local function mix(a: RGB, b: RGB, t: number): RGB
	return { a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t }
end

local function luma(c: RGB): number
	return LUMA[1] * c[1] + LUMA[2] * c[2] + LUMA[3] * c[3]
end

local function scaled(c: RGB, factor: number): RGB
	return {
		math.min(MAX_CHANNEL, c[1] * factor),
		math.min(MAX_CHANNEL, c[2] * factor),
		math.min(MAX_CHANNEL, c[3] * factor),
	}
end

-- Teinte de `hue` à la force de `base` (canal le plus fort égal) : la nuit reste la nuit.
function LightingMoods.borrow(base: RGB, hue: RGB): RGB
	local value = math.max(hue[1], hue[2], hue[3], 1)
	return scaled(hue, math.max(base[1], base[2], base[3]) / value)
end

-- Teinte de `hue` à la luminance de `base` : le sol reste aussi lisible.
function LightingMoods.borrowLuma(base: RGB, hue: RGB): RGB
	return scaled(hue, luma(base) / math.max(luma(hue), 1))
end

-- Applique une ambiance à `weight` (0 à 1) ; `light` n'est jamais modifié.
function LightingMoods.apply(light: any, mood: Data.Mood, weight: number): any
	local w = math.clamp(weight, 0, 1)
	if w <= 0 then
		return light
	end
	local out: any = table.clone(light)
	local function hue(field: string, tinted: Data.Tinted?, by: (RGB, RGB) -> RGB)
		if tinted ~= nil and out[field] ~= nil then
			out[field] = mix(out[field], by(out[field], tinted), tinted[4] * w)
		end
	end
	hue("atmosphereColor", mood.air, LightingMoods.borrow)
	hue("atmosphereDecay", mood.far, LightingMoods.borrow)
	hue("colorShift", mood.sun, LightingMoods.borrow)
	hue("cloudColor", mood.cloud, LightingMoods.borrow)
	hue("ambient", mood.shadow, LightingMoods.borrowLuma)
	hue("outdoorAmbient", mood.shadow, LightingMoods.borrowLuma)
	hue("gradeTint", mood.tint, function(_, tint)
		return tint
	end)
	hue("waterColor", mood.water, function(base, tint)
		local value = math.max(base[1], base[2], base[3])
		return scaled(tint, math.min(1, value / Data.WATER_NOON_VALUE))
	end)
	for field, factor in (mood.mul or {}) :: { [string]: number } do
		out[field] *= 1 + (factor - 1) * w
	end
	for field, amount in (mood.add or {}) :: { [string]: number } do
		out[field] += amount * w
	end
	for field, target in (mood.set or {}) :: { [string]: any } do
		local from: any = out[field]
		out[field] = if type(target) == "table"
			then mix(from, target, w)
			else from + (target - from) * w
	end
	for field, range in LIMITS do
		if out[field] ~= nil then
			out[field] = math.clamp(out[field], range[1], range[2])
		end
	end
	return out
end

-- Applique des ambiances dans l'ordre : région, météo, après-pluie, intérieur.
function LightingMoods.applyAll(light: any, moods: { Weighted }?): any
	local out = light
	for _, entry in (moods or {}) :: { Weighted } do
		out = LightingMoods.apply(out, entry.mood, entry.weight)
	end
	return out
end

-- Région du plan pour un identifiant quelconque (nouveau, ancien ou absent).
function LightingMoods.regionId(id: string?): string
	if id ~= nil then
		if Data.regions[id] ~= nil then
			return id
		end
		local mapped = Data.legacy[id]
		if mapped ~= nil then
			return mapped
		end
	end
	return Data.DEFAULT_REGION
end

-- Fait glisser les poids vers l'ambiance `target` (nil = aucune), à vitesse constante : `seconds` pour un passage
-- complet. Modifie et renvoie `weights`. La somme ne dépasse jamais 1 : pas de pic au milieu du fondu.
function LightingMoods.approach(
	weights: Weights,
	target: string?,
	level: number,
	delta: number,
	seconds: number
): Weights
	local step = math.max(delta, 0) / math.max(seconds, 1e-3)
	if target ~= nil and weights[target] == nil then
		weights[target] = 0
	end
	local others = 0
	for id, weight in weights do
		if id ~= target then
			local lower = math.max(0, weight - step)
			local kept: number? = if lower <= MIN_WEIGHT then nil else lower
			weights[id] = kept :: any
			others += if lower <= MIN_WEIGHT then 0 else lower
		end
	end
	if target ~= nil then
		local goal = math.min(math.clamp(level, 0, 1), 1 - math.min(others, 1))
		local now = weights[target]
		local moved = if goal > now then math.min(goal, now + step) else math.max(goal, now - step)
		local kept: number? = if moved <= MIN_WEIGHT and goal <= MIN_WEIGHT then nil else moved
		weights[target] = kept :: any
	end
	return weights
end

-- Liste ordonnée (par identifiant) des ambiances d'un groupe et de leurs poids.
function LightingMoods.weighted(group: { [string]: Data.Mood }, weights: Weights): { Weighted }
	local ids: { string } = {}
	for id in weights do
		if group[id] ~= nil then
			table.insert(ids, id)
		end
	end
	table.sort(ids)
	local out: { Weighted } = {}
	for _, id in ids do
		table.insert(out, { mood = group[id], weight = weights[id] })
	end
	return out
end

return LightingMoods
