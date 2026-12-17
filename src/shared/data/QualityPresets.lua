--!strict
-- Préréglages de qualité graphique, du plus léger au plus riche. Données pures : la logique
-- (QualityProfile) choisit le préréglage, QualityController l'applique côté client.
--
-- Chaque valeur est un multiplicateur ou un plafond, lu tel quel par les contrôleurs :
--   densityScale      : part des arbres, touffes et fleurs de base (1 = densité actuelle).
--   viewDistanceScale : portée du chargement visuel (1 = portée actuelle).
--   particleScale     : part des particules des effets (VfxRules.scaleCount).
--   shadows           : ombres globales (Lighting.GlobalShadows).
--   sunRays           : rayons de soleil. Faux => LightQualityController allège la lumière.
--   bloomScale        : intensité du bloom relative au réglage « haute ».
--   maxNpcAnimated    : nombre de PNJ animés en même temps (les plus proches de la caméra).
--   maxVfxSimultaneous: effets visuels joués en même temps.
--   fpsCap            : plafond d'images par seconde visé, nil pour ne pas plafonner.
--   plateauPartCap    : plafond de Parts visuelles pour la forêt et les rochers du plateau.
--
-- Cibles de référence : 60 images/s sur PC, 30 images/s sur mobile (voir docs/performance_mobile.md).

export type Preset = {
	id: string,
	label: string,
	densityScale: number,
	viewDistanceScale: number,
	particleScale: number,
	shadows: boolean,
	sunRays: boolean,
	bloomScale: number,
	maxNpcAnimated: number,
	maxVfxSimultaneous: number,
	fpsCap: number?,
	plateauPartCap: number,
}

local QualityPresets = {}

-- Ordre du plus léger au plus riche : QualityProfile dégrade et remonte d'un cran à la fois.
QualityPresets.order = { "tres_bas", "bas", "moyen", "haut" }

QualityPresets.byId = {
	-- Téléphones très modestes : végétation réduite au quart, aucun rayon de soleil, 30 i/s.
	tres_bas = {
		id = "tres_bas",
		label = "Très bas",
		densityScale = 0.25,
		viewDistanceScale = 0.5,
		particleScale = 0.3,
		shadows = false,
		sunRays = false,
		bloomScale = 0.3,
		maxNpcAnimated = 4,
		maxVfxSimultaneous = 6,
		fpsCap = 30,
		plateauPartCap = 600,
	} :: Preset,
	-- Mobile courant : moitié de la végétation, ombres coupées, 30 i/s.
	bas = {
		id = "bas",
		label = "Bas",
		densityScale = 0.5,
		viewDistanceScale = 0.7,
		particleScale = 0.5,
		shadows = false,
		sunRays = false,
		bloomScale = 0.5,
		maxNpcAnimated = 8,
		maxVfxSimultaneous = 10,
		fpsCap = 30,
		plateauPartCap = 1200,
	} :: Preset,
	-- Tablette récente ou PC modeste : ombres rétablies, rayons coupés, 60 i/s.
	moyen = {
		id = "moyen",
		label = "Moyen",
		densityScale = 0.8,
		viewDistanceScale = 0.85,
		particleScale = 0.75,
		shadows = true,
		sunRays = false,
		bloomScale = 0.8,
		maxNpcAnimated = 12,
		maxVfxSimultaneous = 16,
		fpsCap = 60,
		plateauPartCap = 2000,
	} :: Preset,
	-- PC : tout le rendu actuel, sans plafond imposé.
	haut = {
		id = "haut",
		label = "Haut",
		densityScale = 1,
		viewDistanceScale = 1,
		particleScale = 1,
		shadows = true,
		sunRays = true,
		bloomScale = 1,
		maxNpcAnimated = 16,
		maxVfxSimultaneous = 32,
		fpsCap = nil,
		plateauPartCap = 3000,
	} :: Preset,
}

return QualityPresets
