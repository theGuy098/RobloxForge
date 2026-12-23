--!strict
-- Lueurs ambrées suspendues dans le feuillage, la nuit (référence e7f4f0ac) : réglages purs.
-- Logique : logic/ForestGlows.lua ; pose : controllers/ForestGlowsController.lua.
--
-- Une grappe = quelques brins Neon (même forme, même matière : le moteur les dessine ensemble), un seul halo (Beam
-- texturé par l'orbe douce) et, pour très peu d'entre elles, une vraie lumière sans ombre.

export type Tier = {
	-- Grappes posées en même temps.
	clusters: number,
	-- Brins par grappe.
	strands: number,
	-- Vraies lumières (PointLight sans ombre) parmi elles.
	lights: number,
}

local ForestGlowsData = {}

-- Paliers de qualité (QualityPresets.order). Pièces : grappes x brins, soit 32, 80, 264 et 672.
ForestGlowsData.tiers = {
	tres_bas = { clusters = 8, strands = 4, lights = 0 },
	bas = { clusters = 16, strands = 5, lights = 1 },
	moyen = { clusters = 44, strands = 6, lights = 3 },
	haut = { clusters = 96, strands = 7, lights = 6 },
} :: { [string]: Tier }
ForestGlowsData.DEFAULT_TIER = "bas"

-- Arbres garnis autour du joueur (studs), et grappes par arbre.
ForestGlowsData.RADIUS = 95
ForestGlowsData.PER_TREE = 4
-- Une forêt et non un arbre isolé : grands arbres exigés dans RADIUS, et hauteur (studs) d'un grand arbre.
ForestGlowsData.MIN_TREES = 6
ForestGlowsData.MIN_TREE_HEIGHT = 9
-- Demi-largeur du houppier (studs) quand elle n'est pas connue.
ForestGlowsData.DEFAULT_RADIUS = 9

-- Place d'une grappe dans l'arbre. `under` : pendue sous la couronne ; sinon posée sur la coque du feuillage.
-- Distances en part du rayon du houppier, hauteurs en part de la hauteur de l'arbre.
ForestGlowsData.UNDER_SHARE = 0.7
ForestGlowsData.under = { reachMin = 0.35, reachMax = 0.95, heightMin = 0.2, heightMax = 0.36 }
ForestGlowsData.shell = { reachMin = 0.92, reachMax = 1.05, heightMin = 0.26, heightMax = 0.6 }

-- Brins d'une grappe : nombre maximal (réserve), écart horizontal, descente par brin et taille (studs).
ForestGlowsData.STRANDS = 7
ForestGlowsData.SPREAD = 0.9
ForestGlowsData.DROP_MIN = 0.35
ForestGlowsData.DROP_MAX = 0.8
ForestGlowsData.LENGTH_MIN = 0.22
ForestGlowsData.LENGTH_MAX = 0.4
ForestGlowsData.THICKNESS = 0.12
ForestGlowsData.COLOR = { 222, 120, 34 }

-- Halo d'une grappe : taille (studs), opacité au repos et part qui respire.
ForestGlowsData.HALO_SIZE = 4.4
ForestGlowsData.HALO_ALPHA = 0.42
ForestGlowsData.HALO_BREATH = 0.35
ForestGlowsData.HALO_COLOR = { 255, 150, 50 }
-- Orbe douce déjà en ligne (la même que les lueurs du soir).
ForestGlowsData.HALO_TEXTURE = "rbxassetid://107564268095728"

-- Vraie lumière.
ForestGlowsData.LIGHT_RANGE = 26
ForestGlowsData.LIGHT_BRIGHTNESS = 0.4
ForestGlowsData.LIGHT_COLOR = { 255, 176, 90 }

-- Allumage selon la hauteur du soleil (degrés) : éteintes au-dessus de FADE_START, pleines sous FADE_END.
ForestGlowsData.FADE_START = 2
ForestGlowsData.FADE_END = -6

return ForestGlowsData
