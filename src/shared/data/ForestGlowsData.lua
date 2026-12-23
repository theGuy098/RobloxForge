--!strict
-- Lueurs ambrées suspendues dans le feuillage, la nuit (référence e7f4f0ac) : réglages purs.
-- Logique : logic/ForestGlows.lua ; pose : controllers/ForestGlowsController.lua.
--
-- Une grappe = quelques brins Neon (même forme, même matière : le moteur les dessine ensemble), une guirlande de halos
-- (un seul Beam texturé par l'orbe douce) et, pour très peu d'entre elles, une vraie lumière sans ombre.

export type Tier = {
	-- Grappes posées en même temps.
	clusters: number,
	-- Brins par grappe.
	strands: number,
	-- Vraies lumières (PointLight sans ombre) parmi elles.
	lights: number,
}

local ForestGlowsData = {}

-- Paliers de qualité (QualityPresets.order). Pièces : grappes x brins, soit 28, 78, 380 et 900 : beaucoup de
-- petites lueurs plutôt que quelques grosses (demande du créateur).
ForestGlowsData.tiers = {
	tres_bas = { clusters = 14, strands = 2, lights = 0 },
	bas = { clusters = 26, strands = 3, lights = 1 },
	moyen = { clusters = 76, strands = 5, lights = 3 },
	haut = { clusters = 150, strands = 6, lights = 6 },
} :: { [string]: Tier }
ForestGlowsData.DEFAULT_TIER = "bas"

-- Arbres garnis autour du joueur (studs), et grappes par arbre.
ForestGlowsData.RADIUS = 95
ForestGlowsData.PER_TREE = 8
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
ForestGlowsData.STRANDS = 6
ForestGlowsData.SPREAD = 0.55
ForestGlowsData.DROP_MIN = 0.3
ForestGlowsData.DROP_MAX = 0.65
ForestGlowsData.LENGTH_MIN = 0.1
ForestGlowsData.LENGTH_MAX = 0.2
ForestGlowsData.THICKNESS = 0.09
ForestGlowsData.COLOR = { 222, 120, 34 }
-- Accent d'une région : part gardée pour les brins, que la matière Neon éclaircit d'elle-même.
ForestGlowsData.ACCENT_SHADE = 0.72

-- Halo d'une grappe : un seul Beam vertical où l'orbe se répète tous les HALO_SIZE studs, comme une guirlande de petites
-- lueurs. Largeur (studs), opacité au repos et part qui respire.
ForestGlowsData.HALO_SIZE = 1.5
ForestGlowsData.HALO_ALPHA = 0.5
ForestGlowsData.HALO_BREATH = 0.35
ForestGlowsData.HALO_COLOR = { 255, 160, 66 }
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
