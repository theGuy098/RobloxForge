--!strict
-- Rayons de soleil entre les arbres : réglages purs (aucune API Roblox). La logique est dans
-- logic/LightShafts.lua, la pose des faisceaux dans controllers/LightShaftsController.lua.
--
-- Un rayon de lumière : deux Beam texturés superposés (un cœur, un halo large), longs de 100 studs, partis du haut du
-- couvert côté soleil et descendant vers le joueur. Vus vers le soleil, ils s'ouvrent en éventail depuis lui, comme
-- dans les références (captures 9606, 9611, 9615). Sans texture : quatre couches qui adoucissent les bords.

export type Tier = {
	-- Rayons posés en même temps ; 0 = rien (palier « rien »).
	shafts: number,
	-- Rayons d'ouverture en même temps (fenêtre, porte, clocher, grotte), en plus des précédents.
	openings: number,
}

export type CurvePoint = { number }
export type Layer = { scale: number, alpha: number }

local LightShaftsData = {}

-- Paliers de qualité (QualityPresets.order) : complet (haut, moyen), réduit (bas), rien (tres_bas).
-- Budget en Beam texturés, ouvertures comprises : haut 40, moyen 26, bas 16 (le plafond du palier bas est de 20).
LightShaftsData.tiers = {
	tres_bas = { shafts = 0, openings = 0 },
	bas = { shafts = 5, openings = 3 },
	moyen = { shafts = 8, openings = 5 },
	haut = { shafts = 12, openings = 8 },
} :: { [string]: Tier }
LightShaftsData.DEFAULT_TIER = "bas"

-- Période de choix des rayons (secondes) et de mise à jour de leur transparence.
LightShaftsData.REFRESH = 1
LightShaftsData.UPDATE = 0.12

-- Arbres considérés autour du joueur (studs).
LightShaftsData.SEARCH_RADIUS = 300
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

-- Géométrie d'un rayon : il part du haut du couvert (CENTER_HEIGHT de sa hauteur, plus UP_LENGTH vers le soleil) et
-- descend jusqu'au sol, DOWN_MAX studs au plus. Sous MIN_SLOPE degrés de soleil, il garde cette pente : à l'horizon
-- vrai, un rayon ramperait à plat et ne se verrait pas.
LightShaftsData.CENTER_HEIGHT = 0.86
LightShaftsData.UP_LENGTH = 16
LightShaftsData.DOWN_MAX = 120
LightShaftsData.MIN_SLOPE = 14
-- Largeur (studs) du cœur au sommet et au pied ; chaque couche la multiplie par son `scale`.
LightShaftsData.WIDTH_TOP = 7
LightShaftsData.WIDTH_BASE = 20
-- Rendu : moitié additif, moitié couvrant. Tout additif, le rayon disparaissait sur un ciel clair.
LightShaftsData.LIGHT_EMISSION = 0.45
LightShaftsData.BRIGHTNESS = 2.4
-- Segments d'un Beam. Sa transparence n'est lue qu'aux bouts des segments : avec un seul, un rayon fondu aux deux
-- bouts est entièrement invisible.
LightShaftsData.SEGMENTS = 12
-- Forme le long du rayon : { position, part de l'opacité }. Fondu dans le feuillage, vif juste dessous, il se dissout vers le sol.
LightShaftsData.profile = { { 0, 0 }, { 0.22, 1 }, { 0.6, 0.7 }, { 1, 0 } } :: { CurvePoint }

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
	{ scale = 1.9, alpha = 0.72 },
	{ scale = 1, alpha = 0.72 },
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

-- Teinte (r, g, b de 0 à 255) selon la hauteur du soleil : or le matin, braise le soir, blanc crème en haut.
LightShaftsData.colorCurve = {
	{ 0, 255, 160, 86 },
	{ 9, 255, 164, 84 },
	{ 20, 255, 206, 142 },
	{ 45, 255, 238, 204 },
	{ 90, 255, 244, 224 },
} :: { CurvePoint }
LightShaftsData.morningColorCurve = {
	{ 0, 255, 176, 120 },
	{ 9, 255, 190, 112 },
	{ 20, 255, 218, 160 },
	{ 45, 255, 238, 204 },
	{ 90, 255, 244, 224 },
} :: { CurvePoint }

-- Fondu avec la distance : le rayon s'efface quand on s'en approche et au loin.
-- Distances (studs) entre la caméra et le segment du rayon.
LightShaftsData.NEAR_FADE_START = 45
LightShaftsData.NEAR_FADE_END = 18
-- Distance (studs) joueur-pied du rayon.
LightShaftsData.FAR_FADE_START = 250
LightShaftsData.FAR_FADE_END = 300

-- Respiration lente : période (secondes) entre PERIOD_MIN et PERIOD_MAX selon le rayon, et part de
-- l'intensité qui varie. Sous « réduire les mouvements » le rayon reste fixe à BREATH_CALM.
LightShaftsData.BREATH_PERIOD_MIN = 9
LightShaftsData.BREATH_PERIOD_MAX = 17
LightShaftsData.BREATH_DEPTH = 0.3
LightShaftsData.BREATH_CALM = 0.85

-- Bonus de score d'un rayon déjà posé (évite qu'un rayon saute d'une trouée à l'autre).
LightShaftsData.STICKY_BONUS = 0.5
-- Distance joueur-rayon (studs) la plus plaisante : ni sous le nez ni au bout de la vue.
LightShaftsData.PREFERRED_DISTANCE = 150
-- Bonus d'une trouée située du côté du soleil : c'est en regardant vers lui qu'on voit les rayons.
LightShaftsData.SUN_SIDE_BONUS = 1
-- Écart minimal (studs) entre deux rayons : ils se répartissent au lieu de s'empiler.
LightShaftsData.MIN_SPACING = 13
-- Les trouées sont recalculées quand le joueur a bougé de RESCAN_DISTANCE studs (calcul le plus lourd de la zone).
LightShaftsData.RESCAN_DISTANCE = 30

-- Un rayon ne bouge pas tant que le soleil n'a pas tourné d'au moins ce produit scalaire de moins que 1.
LightShaftsData.SUN_EPSILON = 0.0001

-- Couvert forestier (0 à 1) publié pour la brume de sous-bois et les lueurs : grands arbres à moins de FOREST_RADIUS
-- studs du joueur, de FOREST_FROM (lisière) à FOREST_FULL (sous-bois dense). FOREST_EASE : part du chemin parcourue à
-- chaque mise à jour, pour entrer dans la brume en quelques secondes.
LightShaftsData.FOREST_RADIUS = 45
LightShaftsData.FOREST_FROM = 4
LightShaftsData.FOREST_FULL = 13
LightShaftsData.FOREST_EASE = 0.06

-- RAYONS D'OUVERTURE : partout où la lumière traverse quelque chose. Une ouverture est
--   - une pièce ou une attache étiquetée OPENING_TAG ; elle regarde vers l'INTÉRIEUR (LookVector) ; attributs
--     facultatifs « Largeur », « Hauteur », « Longueur » (studs), « Force » (0 à 1) ;
--   - ou une attache « PointCarte » posée avec un bâtiment (poser_modele.luau) dont le nom figure dans OPENING_POINTS.
LightShaftsData.OPENING_TAG = "OrreRayon"
LightShaftsData.POINT_TAG = "PointCarte"
-- lift : hauteur du centre de l'ouverture au-dessus du point (posé au seuil).
LightShaftsData.OPENING_POINTS =
	{
		porte = { width = 5, height = 8.5, length = 22, lift = 4.5, force = 0.7 },
		fenetre = { width = 3.2, height = 4.5, length = 18, lift = 0, force = 1 },
		clocher = { width = 5, height = 9, length = 30, lift = 0, force = 0.9 },
		grotte = { width = 12, height = 12, length = 60, lift = 5, force = 1 },
	} :: { [string]: { width: number, height: number, length: number, lift: number, force: number } }
LightShaftsData.OPENING_DEFAULT = { width = 4, height = 6, length = 20, lift = 0, force = 1 }
LightShaftsData.OPENING_RADIUS = 90 -- studs autour du joueur
-- Le soleil entre en plein si l'ouverture lui fait face ; sous SUN_FACING (cosinus), seule la clarté du ciel entre :
-- un rayon plus pâle et bleuté, qui tombe de SKY_SLOPE degrés. La lune fait de même, plus faible encore.
LightShaftsData.OPENING_SUN_FACING = 0.12
LightShaftsData.OPENING_SKY_FORCE = 0.34
LightShaftsData.OPENING_MOON_FORCE = 0.2
LightShaftsData.OPENING_SKY_SLOPE = 34
LightShaftsData.OPENING_SKY_COLOR = { 206, 222, 255 }
LightShaftsData.OPENING_MOON_COLOR = { 146, 168, 236 }
-- Élévation du soleil (degrés) où la clarté du ciel remplace celle de la lune.
LightShaftsData.OPENING_DAWN = { -8, 2 }
-- Soleil haut : un rayon d'ouverture reste visible à midi, contrairement à ceux des sous-bois.
LightShaftsData.OPENING_SUN_MIN = 0.55
LightShaftsData.OPENING_SPREAD = 1.7 -- élargissement du rayon entre l'ouverture et son pied
LightShaftsData.OPENING_ALPHA = 0.62 -- opacité maximale : on voit toujours la pièce à travers

return LightShaftsData
