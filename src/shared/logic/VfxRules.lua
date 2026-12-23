--!strict
-- Règles pures des effets visuels : quelle clé jouer, quelle arme montrer, et quel budget accorder
-- selon l'appareil et la distance. Aucun appel Roblox.

local Themes = require("../data/combat/Themes")

export type RGB = { number }

export type Quality = {
	maxActive: number,
	particleScale: number,
	maxDistance: number,
	auraDistance: number,
	-- Pièces des mises en scène affichées en même temps, et part de la densité d'un motif.
	maxParts: number,
	density: number,
}

local VfxRules = {}

local RARITY_RANK: { [string]: number } = { commun = 1, rare = 2, epique = 3, legendaire = 4 }
local ARMOR_TYPES: { [string]: boolean } = { leger = true, moyen = true, lourd = true }
-- Les pièces d'armure s'appellent armure_<matière>_… : la matière donne la catégorie.
local MATERIAL_TYPE: { [string]: string } = { tissu = "leger", cuir = "moyen", plaque = "lourd" }
local DEFAULT_WEAPON = "epees"
local DEFAULT_ARMOR = "moyen"

function VfxRules.quality(mobile: boolean): Quality
	if mobile then
		return {
			maxActive = 14,
			particleScale = 0.5,
			maxDistance = 100,
			auraDistance = 60,
			maxParts = 140,
			density = 0.55,
		}
	end
	return {
		maxActive = 32,
		particleScale = 1,
		maxDistance = 170,
		auraDistance = 110,
		maxParts = 420,
		density = 1,
	}
end

-- Nombre de particules après réduction ; au moins 1 si l'effet en demandait.
function VfxRules.scaleCount(count: number?, scale: number): number
	if count == nil or count <= 0 then
		return 0
	end
	return math.max(1, math.floor(count * scale + 0.5))
end

-- Durées maximales (secondes) : un coup ordinaire, un ultime, et la préparation d'une compétence.
VfxRules.impactLimit = 0.8
VfxRules.ultimateLimit = 1.5
VfxRules.windupLimit = 0.4

-- Préparation affichée et durée d'impact d'une compétence. Les dégâts sont immédiats côté serveur :
-- la préparation reste courte, et préparation + impact d'un ultime tiennent dans sa limite.
function VfxRules.timing(windup: number?, tempo: number?, ultimate: boolean?): (number, number)
	local ready = math.clamp(windup or 0.2, 0.12, VfxRules.windupLimit)
	local limit = if ultimate then VfxRules.ultimateLimit - ready else VfxRules.impactLimit
	return ready, math.clamp(tempo or 0.5, 0.2, limit)
end

-- Raccourcit une couche ponctuelle pour qu'elle finisse avant `limit`.
function VfxRules.clampLayer(delay: number?, duration: number?, limit: number): (number, number)
	local start = math.clamp(delay or 0, 0, limit - 0.1)
	return start, math.clamp(duration or 0.5, 0.05, limit - start)
end

-- Les effets du joueur lui-même passent devant ceux des autres quand le budget est presque plein.
function VfxRules.canPlay(quality: Quality, distance: number, active: number, own: boolean): boolean
	if distance > quality.maxDistance then
		return false
	end
	local limit = if own then quality.maxActive + 6 else quality.maxActive
	return active < limit
end

---------------------------------------------------------------------------------------------------
-- Plafond de particules vivantes à l'écran, par préréglage de qualité (QualityPresets).
-- Règle du projet : 150 au plus en qualité basse, 400 en haute. « tres_bas » descend à 100.

local PARTICLE_CAP: { [string]: number } = { tres_bas = 100, bas = 150, moyen = 280, haut = 400 }
local DEFAULT_PARTICLE_CAP = 150
-- Les effets des autres joueurs s'arrêtent à cette part du plafond : le reste est réservé aux coups
-- du joueur local, qui doivent toujours se voir.
local OTHERS_SHARE = 0.8

function VfxRules.particleCap(presetId: string?): number
	return PARTICLE_CAP[presetId or ""] or DEFAULT_PARTICLE_CAP
end

-- Combien de particules sur `requested` peuvent naître alors que `live` sont déjà vivantes.
function VfxRules.admitParticles(live: number, requested: number, cap: number, own: boolean): number
	local limit = if own then cap else math.floor(cap * OTHERS_SHARE)
	return math.clamp(limit - live, 0, math.max(0, requested))
end

---------------------------------------------------------------------------------------------------
-- Signature de couleur par catégorie d'arme

local function mixRgb(a: RGB, b: RGB, t: number): RGB
	return {
		math.floor(a[1] + (b[1] - a[1]) * t + 0.5),
		math.floor(a[2] + (b[2] - a[2]) * t + 0.5),
		math.floor(a[3] + (b[3] - a[3]) * t + 0.5),
	}
end

local WHITE_RGB: RGB = { 255, 255, 255 }
local BLACK_RGB: RGB = { 0, 0, 0 }
-- Une arme au thème de son nom (« Lame de Braise ») garde cette part de sa teinte propre.
local NAMED_THEME_SHARE = 0.4
-- Le halo est la couleur principale éclaircie vers le blanc.
local GLOW_LIGHTEN = 0.6

-- Palette (primary, secondary, glow) d'une arme une fois la signature de sa catégorie appliquée :
-- primary = couleur du coup normal, secondary = couleur de la compétence (skin « Animation »).
-- `theme` : thème de l'arme ; s'il est celui par défaut de la catégorie (ou si l'arme est élémentaire),
-- la signature s'applique telle quelle. Sans signature connue, la palette reste inchangée.
function VfxRules.signedPalette(
	category: string?,
	theme: string?,
	primary: RGB,
	secondary: RGB,
	glow: RGB
): (RGB, RGB, RGB)
	local signature = Themes.signatures[category or ""]
	if signature == nil then
		return primary, secondary, glow
	end
	local plain = theme == nil or theme == Themes.byCategory[category or ""]
	local main = if plain
		then signature.color
		else mixRgb(signature.color, primary, NAMED_THEME_SHARE)
	local accent = if plain
		then signature.accent
		else mixRgb(signature.accent, secondary, NAMED_THEME_SHARE)
	return main, accent, mixRgb(main, WHITE_RGB, GLOW_LIGHTEN)
end

---------------------------------------------------------------------------------------------------
-- Lisibilité des télégraphes au sol (herbe, sable, neige)

local function channel(value: number): number
	local unit = value / 255
	return if unit <= 0.03928 then unit / 12.92 else ((unit + 0.055) / 1.055) ^ 2.4
end

-- Luminance relative WCAG d'une couleur RGB 0-255.
function VfxRules.luminance(color: RGB): number
	return 0.2126 * channel(color[1]) + 0.7152 * channel(color[2]) + 0.0722 * channel(color[3])
end

-- Rapport de contraste WCAG entre deux couleurs (1 à 21).
function VfxRules.contrast(a: RGB, b: RGB): number
	local la, lb = VfxRules.luminance(a), VfxRules.luminance(b)
	return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05)
end

-- Contraste minimal visé entre le trait d'une zone dangereuse et le sol (WCAG 2.2, éléments graphiques).
VfxRules.TELEGRAPH_MIN_CONTRAST = 3
local TELEGRAPH_RIM: RGB = { 8, 4, 4 }
-- Trait clair : la couleur de danger poussée vers le blanc, pour tenir sur les sols sombres.
local EDGE_LIGHTEN = 0.6
local EDGE_DARKEN = 0.2
-- Un sol clair (sable, neige) reçoit un remplissage assombri et plus opaque, un sol sombre l'inverse.
local BRIGHT_GROUND = 0.35
local GROUND_FALLBACK: RGB = { 92, 116, 62 } -- herbe de la direction artistique

export type TelegraphTone = {
	rim: RGB, -- contour sombre, posé sous le trait
	edge: RGB, -- trait de la zone (clair sur sol sombre, saturé sur sol clair)
	fill: RGB, -- remplissage
	fillTransparency: number,
	backTransparency: number,
	contrast: number, -- meilleur contraste (trait clair ou contour) avec le sol
}

function VfxRules.telegraphTone(danger: RGB, ground: RGB?): TelegraphTone
	local floor = ground or GROUND_FALLBACK
	local bright = VfxRules.luminance(floor) > BRIGHT_GROUND
	-- Sol clair : le trait garde la couleur de danger, un peu assombrie (le rouge tient seul sur la neige).
	-- Sol moyen ou sombre : trait poussé vers le blanc. Le contour sombre couvre les cas intermédiaires.
	local edge = if bright
		then mixRgb(danger, BLACK_RGB, EDGE_DARKEN)
		else mixRgb(danger, WHITE_RGB, EDGE_LIGHTEN)
	return {
		rim = TELEGRAPH_RIM,
		edge = edge,
		fill = if bright then mixRgb(danger, BLACK_RGB, 0.25) else danger,
		fillTransparency = if bright then 0.5 else 0.62,
		backTransparency = if bright then 0.8 else 0.88,
		contrast = math.max(
			VfxRules.contrast(edge, floor),
			VfxRules.contrast(TELEGRAPH_RIM, floor)
		),
	}
end

function VfxRules.weaponStrike(category: string, critical: boolean): string
	return (if critical then "critical_" else "attack_") .. category
end

-- Aura permanente : seulement à partir de rare.
function VfxRules.weaponAura(category: string?, rarity: string?): string?
	if category == nil or rarity == nil or (RARITY_RANK[rarity] or 0) < 2 then
		return nil
	end
	return `aura_{category}_{rarity}`
end

function VfxRules.armorAura(armorType: string?, rarity: string?): string?
	if armorType == nil or not ARMOR_TYPES[armorType] then
		return nil
	end
	return VfxRules.weaponAura(armorType, rarity)
end

-- `event` : "hit", "block" ou "break".
function VfxRules.armorEvent(event: string, armorType: string?): string
	local kind = if armorType and ARMOR_TYPES[armorType] then armorType else DEFAULT_ARMOR
	return `{event}_{kind}`
end

-- `event` : "attack", "death" ou "special".
function VfxRules.monster(event: string, id: string): string
	return `{event}_{id}`
end

-- Arme montrée dans la main : la meilleure possédée (de la catégorie de la classe en priorité),
-- sinon une arme commune de la catégorie de la classe.
function VfxRules.pickWeapon(
	items: { [string]: any }?,
	weapons: { { id: string, category: string } },
	classCategory: string?
): (string, string)
	local categoryOf: { [string]: string } = {}
	for _, weapon in weapons do
		categoryOf[weapon.id] = weapon.category
	end
	local owned: { [string]: any } = items or {}
	local bestScore = -1
	local bestCategory: string? = nil
	local bestRarity = "commun"
	for _, item in owned do
		local category = categoryOf[item.defId]
		if category == nil or (classCategory ~= nil and category ~= classCategory) then
			continue
		end
		local score = (RARITY_RANK[item.rarity] or 1) * 1e9 + (item.power or 0)
		if score > bestScore then
			bestScore, bestCategory, bestRarity = score, category, item.rarity
		end
	end
	if bestCategory then
		return bestCategory, bestRarity
	end
	if classCategory then
		return classCategory, "commun"
	end
	-- Sans classe d'arme : n'importe quelle arme possédée.
	for _, item in owned do
		if categoryOf[item.defId] then
			return VfxRules.pickWeapon(items, weapons, categoryOf[item.defId])
		end
	end
	return DEFAULT_WEAPON, "commun"
end

-- Armure portée, reconnue à son identifiant "armure_<leger|moyen|lourd>_...". Nil si aucune.
function VfxRules.pickArmor(items: { [string]: any }?): (string?, string?)
	local owned: { [string]: any } = items or {}
	local bestScore = -1
	local bestType: string? = nil
	local bestRarity: string? = nil
	for _, item in owned do
		local kind = string.match(tostring(item.defId), "^armure_(%a+)")
		kind = if kind then MATERIAL_TYPE[kind] or kind else nil
		if kind == nil or not ARMOR_TYPES[kind] then
			continue
		end
		local score = (RARITY_RANK[item.rarity] or 1) * 1e9 + (item.power or 0)
		if score > bestScore then
			bestScore, bestType, bestRarity = score, kind, item.rarity
		end
	end
	return bestType, bestRarity
end

function VfxRules.sortedKeys(source: { [string]: any }): { string }
	local keys: { string } = {}
	for key, value in source do
		if type(value) == "table" then
			table.insert(keys, key)
		end
	end
	table.sort(keys)
	return keys
end

-- Un effet est permanent si toutes ses couches bouclent.
function VfxRules.isLooping(effect: any): boolean
	if type(effect) ~= "table" or type(effect.layers) ~= "table" or #effect.layers == 0 then
		return false
	end
	for _, layer in effect.layers do
		if type(layer) ~= "table" or layer.loop ~= true then
			return false
		end
	end
	return true
end

return VfxRules
