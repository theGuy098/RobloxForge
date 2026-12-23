--!strict
-- Rayons de soleil entre les arbres : réglages purs (aucune API Roblox). La logique est dans
-- logic/LightShafts.lua, la pose des faisceaux dans controllers/LightShaftsController.lua.
--
-- Un rayon de lumière est fait de quatre Beam superposés (du cœur étroit au halo large) qui
-- adoucissent les bords faute de texture dégradée.

export type Tier = {
	-- Rayons posés en même temps ; 0 = rien (palier « rien »).
	shafts: number,
}

export type CurvePoint = { number }
export type Layer = { scale: number, alpha: number }

local LightShaftsData = {}

-- Paliers de qualité (QualityPresets.order) : complet (haut, moyen), réduit (bas), rien (tres_bas).
-- Budget en Beam : haut 40, moyen 28, bas 20 (le plafond du palier bas est de 20).
LightShaftsData.tiers = {
	tres_bas = { shafts = 0 },
	bas = { shafts = 5 },
	moyen = { shafts = 7 },
	haut = { shafts = 10 },
} :: { [string]: Tier }
LightShaftsData.DEFAULT_TIER = "bas"

-- Période de choix des rayons (secondes) et de mise à jour de leur transparence.
LightShaftsData.REFRESH = 1
LightShaftsData.UPDATE = 0.12

-- Arbres considérés autour du joueur (studs).
LightShaftsData.SEARCH_RADIUS = 80
-- Un arbre compte comme « grand » au-dessus de cette hauteur (studs) : la lumière passe sous un vrai couvert.
LightShaftsData.MIN_TREE_HEIGHT = 9
-- Écart (studs) entre deux troncs voisins pour qu'un rayon passe dans la trouée qui les sépare.
LightShaftsData.MIN_GAP = 8
LightShaftsData.MAX_GAP = 30
-- Forêt et non arbre isolé : au moins MIN_TREES grands arbres à moins de DENSITY_RADIUS du rayon
-- (les couronnes mesurent ~24 studs de large : le monde n'a que des bosquets, mesuré sur 300 arbres).
LightShaftsData.DENSITY_RADIUS = 34
LightShaftsData.MIN_TREES = 3
-- Marge (studs) ajoutée au rayon d'une ville : aucun rayon près des bâtiments.
LightShaftsData.CITY_MARGIN = 40

-- Géométrie d'un rayon : il traverse la trouée à CENTER_HEIGHT de la hauteur du couvert, monte vers le
-- soleil sur UP_LENGTH studs et descend vers le sol (au plus DOWN_MAX studs) : à soleil bas, il reste
-- en diagonale dans l'air entre les troncs au lieu de ramper à plat sur l'herbe.
LightShaftsData.CENTER_HEIGHT = 0.45
LightShaftsData.UP_LENGTH = 13
LightShaftsData.DOWN_MAX = 20
-- Largeur (studs) du cœur au sommet et au pied ; chaque couche la multiplie par son `scale`.
LightShaftsData.WIDTH_TOP = 2.4
LightShaftsData.WIDTH_BASE = 4.4

-- Couches de Beam, du cœur au halo : échelle de largeur et opacité maximale (1 - transparence) à pleine
-- intensité. Volontairement faibles : un rayon doux se devine, il n'éblouit pas.
LightShaftsData.layers = {
	{ scale = 1, alpha = 0.13 },
	{ scale = 1.6, alpha = 0.08 },
	{ scale = 2.4, alpha = 0.05 },
	{ scale = 3.4, alpha = 0.03 },
} :: { Layer }

-- Textures dessinées des rayons (art/export/premium/lumiere/rayon_a_256x512.png et rayon_b_256x512.png,
-- générées par tools/vfx/generer_rayons.py) : « rbxassetid://… » une fois envoyées, vide sinon. Avec au moins
-- une texture valide, un seul Beam par rayon suffit (bords fondus, dense vers la source, dissipé vers le bas) ;
-- les rayons alternent entre A et B selon leur graine. Tant que tout est vide, les `layers` restent utilisées.
-- (Les premières versions 512x256 étaient à l'envers : l'axe horizontal de l'image passe en travers du rayon.)
LightShaftsData.TEXTURE_A = "rbxassetid://91931261808603"
LightShaftsData.TEXTURE_B = "rbxassetid://101207251559014"
LightShaftsData.texturedLayers = {
	{ scale = 3.2, alpha = 0.75 },
} :: { Layer }

-- Visibilité selon la hauteur du soleil (degrés au-dessus de l'horizon) : { hauteur, force 0 à 1 }.
-- Maximum à l'aube et au couchant, rayons très discrets à midi, rien la nuit.
LightShaftsData.sunCurve = {
	{ -2, 0 },
	{ 2, 0.5 },
	{ 8, 1 },
	{ 20, 0.85 },
	{ 40, 0.3 },
	{ 65, 0.1 },
	{ 90, 0.06 },
} :: { CurvePoint }

-- Teinte (r, g, b de 0 à 255) selon la hauteur du soleil : ambre bas, blanc crème haut.
LightShaftsData.colorCurve = {
	{ 0, 255, 196, 128 },
	{ 15, 255, 214, 156 },
	{ 45, 255, 238, 204 },
	{ 90, 255, 244, 224 },
} :: { CurvePoint }

-- Fondu avec la distance : le rayon s'efface quand on s'en approche et au loin.
-- Distances (studs) entre la caméra et le segment du rayon.
LightShaftsData.NEAR_FADE_START = 16
LightShaftsData.NEAR_FADE_END = 6
-- Distance (studs) joueur-pied du rayon.
LightShaftsData.FAR_FADE_START = 55
LightShaftsData.FAR_FADE_END = 78

-- Respiration lente : période (secondes) entre PERIOD_MIN et PERIOD_MAX selon le rayon, et part de
-- l'intensité qui varie. Sous « réduire les mouvements » le rayon reste fixe à BREATH_CALM.
LightShaftsData.BREATH_PERIOD_MIN = 9
LightShaftsData.BREATH_PERIOD_MAX = 17
LightShaftsData.BREATH_DEPTH = 0.3
LightShaftsData.BREATH_CALM = 0.85

-- Bonus de score d'un rayon déjà posé (évite qu'un rayon saute d'une trouée à l'autre).
LightShaftsData.STICKY_BONUS = 0.4
-- Distance joueur-rayon (studs) la plus plaisante : ni sous le nez ni au bout de la vue.
LightShaftsData.PREFERRED_DISTANCE = 32

-- Un rayon ne bouge pas tant que le soleil n'a pas tourné d'au moins ce produit scalaire de moins que 1.
LightShaftsData.SUN_EPSILON = 0.0001

return LightShaftsData
