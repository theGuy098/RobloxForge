--!strict
-- Teinte de la végétation par biome : palettes RGB (0 à 255) pour les pièces nommées des arbres et buissons,
-- mélange entre deux biomes (écotone), variation déterministe par instance et application à un modèle.
-- Seule `apply` touche à l'API Roblox (Instance, Color3). Le reste est pur et testable avec Lune.

export type RGB = { number }

export type Palette = {
	Trunk: RGB,
	Foliage_A: RGB,
	Foliage_B: RGB,
	Accent: RGB,
	Glow: RGB,
}

local Teintes = (require :: any)(
	if game ~= nil then script.Parent.Parent.data.monde.teintes else "../data/monde/teintes"
)

local PIECES = { "Trunk", "Foliage_A", "Foliage_B", "Accent", "Glow" }

local BiomeTint = {}

BiomeTint.DEFAULT_JITTER = 0.05

local function clampChannel(v: number): number
	return math.max(0, math.min(255, v))
end

-- Arrondi au plus proche (demi vers le haut), borné 0..255.
local function roundChannel(v: number): number
	return clampChannel(math.floor(v + 0.5))
end

-- Palette du biome, ou nil si l'identifiant est inconnu.
function BiomeTint.paletteFor(biomeId: string): Palette?
	local palette = (Teintes :: any)[biomeId]
	if palette == nil then
		return nil
	end
	return palette :: Palette
end

-- Interpolation linéaire canal par canal ; t est borné à 0..1, résultat arrondi.
function BiomeTint.mix(a: RGB, b: RGB, t: number): RGB
	local k = math.max(0, math.min(1, t))
	return {
		roundChannel(a[1] + (b[1] - a[1]) * k),
		roundChannel(a[2] + (b[2] - a[2]) * k),
		roundChannel(a[3] + (b[3] - a[3]) * k),
	}
end

-- Mélange de deux palettes (transition d'écotone) ; nil si l'un des biomes est inconnu.
function BiomeTint.blend(biomeA: string, biomeB: string, t: number): Palette?
	local pa = BiomeTint.paletteFor(biomeA)
	local pb = BiomeTint.paletteFor(biomeB)
	if pa == nil or pb == nil then
		return nil
	end
	local out: any = {}
	for _, piece in PIECES do
		out[piece] = BiomeTint.mix((pa :: any)[piece], (pb :: any)[piece], t)
	end
	return out :: Palette
end

-- Bruit déterministe dans [-1, 1[ pour une graine et un canal (partie fractionnaire d'un sinus).
local function noise(seed: number, channel: number): number
	local r = math.sin(seed * 12.9898 + channel * 78.233) * 43758.5453
	local frac = r - math.floor(r)
	return frac * 2 - 1
end

-- Variation par instance : chaque canal varie d'au plus `amount` (0.05 = 5 % de 255).
-- Même graine = même résultat ; amount = 0 rend la couleur inchangée.
function BiomeTint.jitter(color: RGB, seed: number, amount: number): RGB
	local span = amount * 255
	return {
		roundChannel(color[1] + noise(seed, 1) * span),
		roundChannel(color[2] + noise(seed, 2) * span),
		roundChannel(color[3] + noise(seed, 3) * span),
	}
end

-- Recolore chaque MeshPart du modèle dont le nom figure dans la palette.
-- seed (défaut 0) et amount (défaut 0.05) pilotent la variation ; passer une graine par instance évite l'effet clone.
function BiomeTint.apply(model: Instance, palette: Palette, seed: number?, amount: number?)
	local s = seed or 0
	local a = amount or BiomeTint.DEFAULT_JITTER
	for _, d in model:GetDescendants() do
		if d:IsA("MeshPart") then
			local base = (palette :: any)[d.Name] :: RGB?
			if base ~= nil then
				local c = BiomeTint.jitter(base, s, a)
				d.Color = Color3.fromRGB(c[1], c[2], c[3])
			end
		end
	end
end

return BiomeTint
