--!strict
-- Ambiance sonore du Val d'Aube : couches, lieux, fondus et budget de voix (données seules).
-- Coordonnées : docs/refonte/TERRITOIRES.md règle 8 et tools/carte/plan_village.py.

export type Layer = {
	-- Nom de fichier dans AudioAssets.files.
	file: string,
	-- Volume plein de la couche (1 = niveau du fichier). Les fichiers sont bas : voir mesures.json.
	volume: number,
	-- Deux couches d'une même famille ne dépassent jamais ensemble le poids 1 (fondu, jamais deux fois la même boucle).
	family: string,
	-- Ordre de sacrifice quand le budget de voix est dépassé : le plus petit est coupé en dernier.
	priority: number,
}

local AudioAmbianceData = {}

AudioAmbianceData.layers = {
	vent_herbe = { file = "amb_vent_herbe", volume = 2.2, family = "vent", priority = 1 },
	vent_feuilles = { file = "amb_vent_feuilles", volume = 3.5, family = "vent", priority = 5 },
	riviere_loin = { file = "amb_riviere_loin", volume = 2.0, family = "eau", priority = 2 },
	riviere_pres = { file = "amb_riviere_pres", volume = 2.0, family = "eau", priority = 3 },
	feu = { file = "amb_feu", volume = 6.0, family = "feu", priority = 6 },
	forge = { file = "amb_forge_braise", volume = 5.0, family = "feu", priority = 4 },
	grillons = { file = "amb_nuit_grillons", volume = 4.0, family = "nuit", priority = 3 },
	colosse = { file = "amb_colosse", volume = 2.0, family = "lieu", priority = 5 },
} :: { [string]: Layer }

-- Lieux (studs, plan du village). `radius` : plein effet ; `fade` : distance de décroissance au-delà.
AudioAmbianceData.places = {
	village = { x = -250, z = 7150, radius = 170, fade = 90 },
	forge = { x = -30, z = 7008, radius = 25, fade = 45 },
	colosse = { x = -100, z = 7450, radius = 110, fade = 120 },
	cloche = { x = -192, z = 7112, radius = 0, fade = 0 },
}

-- Eau : plein volume de la rivière proche en dessous de `near`, rivière lointaine jusqu'à `far`.
AudioAmbianceData.water = { near = 12, mid = 35, far = 140 }

AudioAmbianceData.fadeSeconds = 3
-- Voix de boucles en même temps (téléphone : peu). Les pas et sons ponctuels ont leur propre plafond.
AudioAmbianceData.maxLoops = { pc = 6, mobile = 4 }
-- Part du vent visible qui s'entend : Wind.calm (0,3 à 1) et rafale (0 à 1).
AudioAmbianceData.wind = { base = 0.25, calm = 0.55, gust = 0.2 }
-- Horloge de jeu (0 à 24) : sonneries de la cloche du village.
AudioAmbianceData.bellHours = { 6, 12, 18 }
-- Distance au-delà de laquelle la cloche est jouée en version lointaine, et distance d'audition maximale.
AudioAmbianceData.bell = { farFrom = 260, maxDistance = 900, volume = 1 }

return AudioAmbianceData
