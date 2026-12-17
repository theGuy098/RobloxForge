--!strict
-- Accessibilité en fonctions pures : simulation du daltonisme (matrices de Machado et al., 2009, en RVB
-- linéaire), écart perceptuel ΔE CIE76 entre couleurs, options validées, tailles de texte et remappage
-- des touches avec détection de conflit. Aucun appel Roblox : les couleurs sont des triplets RVB 0..255.

local AccessibilityData = require("../data/AccessibilityData")

local Accessibility = {}

export type Rgb = { number }
export type Options = {
	colorblind: string,
	textScale: number,
	reduceMotion: boolean,
	subtitles: boolean,
	highContrast: boolean,
}
export type Palette = { rarity: { [string]: Rgb }, status: { [string]: Rgb } }
export type Bindings = { [string]: string }

-- Préfixe des attributs du LocalPlayer (« Acces_colorblind », etc.).
local ATTRIBUTE_PREFIX = "Acces_"

local MODES: { [string]: boolean } = {}
for _, mode in AccessibilityData.modes do
	MODES[mode] = true
end

-- Une valeur de réglage vaut toujours quelque chose : valeur d'origine si l'entrée est invalide.
local function boolOr(value: any, fallback: boolean): boolean
	if type(value) == "boolean" then
		return value
	end
	return fallback
end

function Accessibility.isMode(mode: any): boolean
	return type(mode) == "string" and MODES[mode] == true
end

-- Mode suivant dans l'ordre de AccessibilityData.modes (boucle sur le dernier).
function Accessibility.nextMode(current: any): string
	local modes = AccessibilityData.modes
	for index, mode in modes do
		if mode == current then
			return modes[index % #modes + 1]
		end
	end
	return modes[1]
end

-- Nom d'attribut pour une option, ou nil si l'option n'existe pas.
function Accessibility.attributeName(option: any): string?
	if type(option) == "string" and AccessibilityData.defaults[option] ~= nil then
		return ATTRIBUTE_PREFIX .. option
	end
	return nil
end

-- Taille de texte autorisée la plus proche ; valeur non numérique : taille normale (1).
function Accessibility.textScale(value: any): number
	if type(value) ~= "number" or value ~= value then
		return AccessibilityData.defaults.textScale
	end
	local best = AccessibilityData.textScales[1]
	for _, scale in AccessibilityData.textScales do
		if math.abs(scale - value) < math.abs(best - value) then
			best = scale
		end
	end
	return best
end

-- Taille suivante, en revenant à la plus petite après la plus grande.
function Accessibility.nextTextScale(current: any): number
	local scales = AccessibilityData.textScales
	local index = 1
	local value = Accessibility.textScale(current)
	for position, scale in scales do
		if scale == value then
			index = position
		end
	end
	return scales[index % #scales + 1]
end

-- Options validées à partir de valeurs brutes (attributs, sauvegarde) : tout ce qui est invalide
-- revient à la valeur par défaut, sans jamais renvoyer nil.
function Accessibility.sanitize(raw: any): Options
	local defaults = AccessibilityData.defaults
	local source: { [string]: any } = if type(raw) == "table" then raw else {}
	local colorblind = if Accessibility.isMode(source.colorblind)
		then source.colorblind
		else defaults.colorblind
	return {
		colorblind = colorblind,
		textScale = Accessibility.textScale(source.textScale),
		reduceMotion = boolOr(source.reduceMotion, defaults.reduceMotion),
		subtitles = boolOr(source.subtitles, defaults.subtitles),
		highContrast = boolOr(source.highContrast, defaults.highContrast),
	}
end

---------------------------------------------------------------------------------------------------
-- Couleurs

-- Passage du RVB sRGB (0..255) au linéaire (0..1), selon la définition officielle sRGB.
local function toLinear(value: number): number
	local c = math.clamp(value / 255, 0, 1)
	if c <= 0.04045 then
		return c / 12.92
	end
	return ((c + 0.055) / 1.055) ^ 2.4
end

local function toSrgb(linear: number): number
	local c = math.clamp(linear, 0, 1)
	local encoded = if c <= 0.0031308 then 12.92 * c else 1.055 * c ^ (1 / 2.4) - 0.055
	return encoded * 255
end

-- Simule la couleur telle qu'elle est perçue avec le mode donné. « none » rend la couleur inchangée.
function Accessibility.simulate(color: Rgb, mode: string): Rgb
	local matrix = AccessibilityData.matrices[mode]
	if matrix == nil then
		return { color[1], color[2], color[3] }
	end
	local r, g, b = toLinear(color[1]), toLinear(color[2]), toLinear(color[3])
	local result: Rgb = {}
	for row = 1, 3 do
		local m = matrix[row]
		local linear = m[1] * r + m[2] * g + m[3] * b
		result[row] = toSrgb(linear)
	end
	return result
end

-- Coordonnées CIE L*a*b* (illuminant D65) d'une couleur RVB.
local function toLab(color: Rgb): (number, number, number)
	local r, g, b = toLinear(color[1]), toLinear(color[2]), toLinear(color[3])
	local x = 0.4124564 * r + 0.3575761 * g + 0.1804375 * b
	local y = 0.2126729 * r + 0.7151522 * g + 0.0721750 * b
	local z = 0.0193339 * r + 0.1191920 * g + 0.9503041 * b
	local function f(t: number): number
		-- Segment linéaire près du noir, pour éviter une racine cubique instable.
		if t > 0.008856 then
			return t ^ (1 / 3)
		end
		return 7.787 * t + 16 / 116
	end
	local fx, fy, fz = f(x / 0.95047), f(y), f(z / 1.08883)
	return 116 * fy - 16, 500 * (fx - fy), 200 * (fy - fz)
end

-- Écart perceptuel entre deux couleurs RVB (ΔE CIE76) : 0 pour deux couleurs identiques.
function Accessibility.deltaE(a: Rgb, b: Rgb): number
	local l1, a1, b1 = toLab(a)
	local l2, a2, b2 = toLab(b)
	return math.sqrt((l1 - l2) ^ 2 + (a1 - a2) ^ 2 + (b1 - b2) ^ 2)
end

-- Plus petit écart entre deux couleurs quelconques de la liste, une fois simulées pour le mode.
-- Moins de deux couleurs : aucune paire à comparer, donc l'écart est infini.
function Accessibility.minDistance(colors: { Rgb }, mode: string): number
	local simulated: { Rgb } = {}
	for index, color in colors do
		simulated[index] = Accessibility.simulate(color, mode)
	end
	local best = math.huge
	for i = 1, #simulated do
		for j = i + 1, #simulated do
			best = math.min(best, Accessibility.deltaE(simulated[i], simulated[j]))
		end
	end
	return best
end

local function valuesOf(map: { [string]: Rgb }): { Rgb }
	local list: { Rgb } = {}
	for _, color in map do
		table.insert(list, color)
	end
	return list
end

-- Palette de remplacement d'un mode ; mode inconnu : palette normale.
function Accessibility.palette(mode: any): Palette
	local key = if Accessibility.isMode(mode) then mode else "none"
	return AccessibilityData.palettes[key]
end

-- Écart minimal entre deux couleurs de rareté d'un mode, simulé (le plus petit des deux groupes).
function Accessibility.paletteSeparation(mode: any): number
	local palette = Accessibility.palette(mode)
	local key = if Accessibility.isMode(mode) then mode else "none"
	local rarity = Accessibility.minDistance(valuesOf(palette.rarity), key)
	local status = Accessibility.minDistance(valuesOf(palette.status), key)
	return math.min(rarity, status)
end

---------------------------------------------------------------------------------------------------
-- Remappage des touches

-- Copie des touches par défaut.
function Accessibility.defaultBindings(): Bindings
	local source: Bindings = AccessibilityData.defaultBindings
	return table.clone(source)
end

-- Affecte `key` à `action` sans toucher à `map`. Renvoie (nouvelle table, nil) en cas de succès ;
-- (nil, nom de l'autre action) si la touche est déjà utilisée ailleurs ; (nil, nil) si l'action est
-- inconnue ou la touche invalide (texte vide ou contenant autre chose que des lettres et des chiffres).
function Accessibility.rebind(map: Bindings, action: string, key: string): (Bindings?, string?)
	if type(map) ~= "table" or type(action) ~= "string" or map[action] == nil then
		return nil, nil
	end
	if type(key) ~= "string" or string.match(key, "^%w+$") == nil then
		return nil, nil
	end
	for other, bound in map do
		if bound == key and other ~= action then
			return nil, other
		end
	end
	local copy = table.clone(map)
	copy[action] = key
	return copy, nil
end

-- Touches validées à partir de valeurs brutes (sauvegarde) : les actions inconnues sont ignorées,
-- les conflits gardent la touche par défaut de l'action.
function Accessibility.bindings(raw: any): Bindings
	local result = Accessibility.defaultBindings()
	if type(raw) ~= "table" then
		return result
	end
	for _, action in AccessibilityData.actionOrder do
		local wanted = raw[action]
		if type(wanted) == "string" and wanted ~= result[action] then
			local updated = Accessibility.rebind(result, action, wanted)
			if updated ~= nil then
				result = updated
			end
		end
	end
	return result
end

return Accessibility
