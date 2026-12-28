--!strict
-- Végétation semée sur le continent (logic/SemisContinent, server/services/VegetationContinent). Unités : studs.
-- Modèles d'Atelier retenus sur planche (tools/carte/lots_vegetation.py) et arbres feuillus déjà acceptés du Val d'Aube.

export type Famille = "arbre" | "buisson" | "plante"
export type Choix = { modele: string, poids: number }
export type Couche = { part: number, liste: { Choix } } -- `part` : chance qu'une case de la grille porte une plante
export type Biome = { arbre: Couche?, buisson: Couche?, plante: Couche? }
export type Regle = {
	cases: number, -- cases par côté de morceau : écart moyen entre deux plantes = côté / cases
	pente: number, -- pente maximale
	route: number, -- distance libre au bord d'une chaussée
	eau: number, -- distance libre à une rive
}
export type Reglages = {
	graine: number,
	cote: number, -- côté d'un morceau : celui du terrain
	marge: number, -- autour d'une ville ou d'une zone sculptée
	bosquet: number, -- période du bruit qui creuse des clairières et fait des bosquets
	echelle: { min: number, max: number },
	regles: { [string]: Regle },
	portee: { [string]: { proche: number, moyen: number, loin: number } },
	eclaircie: { { distance: number, part: number } }, -- arbres gardés au-delà d'une distance
	plafondObjets: number, -- plantes montrées autour d'un joueur, au plus
	plafondTriangles: number,
	rayon: number,
	triangles: { [string]: { number } }, -- proche, moyen, loin ; 0 : niveau absent
	biomes: { [string]: Biome },
}

local function c(modele: string, poids: number): Choix
	return { modele = modele, poids = poids }
end

local function couche(part: number, liste: { Choix }): Couche
	return { part = part, liste = liste }
end

-- Peuplements partagés par plusieurs biomes.
local FEUILLUS = {
	c("chene_a", 4),
	c("chene_b", 3),
	c("hetre_a", 3),
	c("hetre_b", 3),
	c("chataignier_a", 2),
	c("erable_a", 2),
	c("orme_a", 1),
	c("frene_a", 1),
	c("bouleau_a", 1),
}
local PRE_ARBRES =
	{ c("chene_a", 4), c("chene_b", 2), c("frene_a", 2), c("orme_a", 1), c("bouleau_b", 1) }
local RIVE_ARBRES = { c("saule_a", 3), c("peuplier_a", 2), c("frene_b", 1), c("bouleau_a", 1) }
local CONIFERES = {
	c("epicea_grand", 25),
	c("epicea_moyen", 30),
	c("epicea_elance", 12),
	c("sapin_grand", 12),
	c("sapin_jeune", 8),
	c("pin_sylvestre_droit", 8),
	c("melese_dore", 4),
	c("conifere_mort", 2),
}
local NEIGEUX = {
	c("sapin_neige_grand", 5),
	c("sapin_neige_petit", 4),
	c("epicea_elance", 2),
	c("conifere_mort", 1),
}
local PINS_COTE = { c("pin_maritime_parasol", 3), c("pin_maritime_penche", 2) }
local BUISSONS_PRE = {
	c("buisson_rond_a", 4),
	c("buisson_rond_b", 4),
	c("buisson_haut", 2),
	c("ronces_mures", 2),
	c("rosier_eglantine", 1),
}
local SOUS_BOIS = { c("buisson_rond_a", 3), c("buisson_haut", 2), c("ronces_mures", 2) }
local LANDE = { c("genet", 3), c("buisson_rond_b", 1) }
local SEC = { c("buisson_sec_steppe", 3), c("epineux_desert", 1) }
local FLEURS_PRE = {
	c("herbe_haute", 5),
	c("graminees_epis", 2),
	c("marguerites", 2),
	c("coquelicots_bleuets", 1),
	c("trefles_pissenlits", 2),
}
local HERBES_SECHES = { c("herbe_seche", 3), c("graminees_epis", 2) }
local HUMIDE = { c("roseaux", 2), c("herbe_haute", 3) }

local PRAIRIE: Biome = {
	arbre = couche(0.07, PRE_ARBRES),
	buisson = couche(0.06, BUISSONS_PRE),
	plante = couche(0.2, FLEURS_PRE),
}
local FORET: Biome = {
	arbre = couche(0.62, FEUILLUS),
	buisson = couche(0.14, SOUS_BOIS),
	plante = couche(0.08, FLEURS_PRE),
}

local BIOMES: { [string]: Biome } = {
	prairie_vallonnee = PRAIRIE,
	bocage_agricole = {
		arbre = couche(0.1, PRE_ARBRES),
		buisson = couche(0.12, BUISSONS_PRE),
		plante = couche(0.2, FLEURS_PRE),
	},
	vallee_fluviale = {
		arbre = couche(0.1, RIVE_ARBRES),
		buisson = couche(0.07, BUISSONS_PRE),
		plante = couche(0.24, HUMIDE),
	},
	foret_feuillus = FORET,
	foret_coniferes = {
		arbre = couche(0.66, CONIFERES),
		buisson = couche(0.06, SOUS_BOIS),
		plante = couche(0.04, { c("herbe_haute", 1) }),
	},
	marais_tempere = {
		arbre = couche(0.12, { c("arbre_marais_mousses", 1) }),
		buisson = couche(0.08, { c("buisson_rond_b", 1) }),
		plante = couche(0.3, HUMIDE),
	},
	lande_bruyere = {
		arbre = couche(0.03, { c("pin_sylvestre_tordu", 1) }),
		buisson = couche(0.14, LANDE),
		plante = couche(0.16, { c("lavande_sauge", 2), c("herbe_seche", 1) }),
	},
	falaises_calcaires = {
		arbre = couche(0.04, { c("pin_maritime_penche", 1) }),
		buisson = couche(0.08, LANDE),
		plante = couche(0.1, HERBES_SECHES),
	},
	taiga = { arbre = couche(0.4, NEIGEUX) },
	toundra = {
		arbre = couche(0.03, { c("sapin_neige_petit", 2), c("givre_buisson", 1) }),
		plante = couche(0.04, { c("herbe_seche", 1) }),
	},
	glacier = {},
	hauts_pics_enneiges = {
		arbre = couche(0.03, { c("sapin_neige_petit", 3), c("pin_sylvestre_tordu", 1) }),
	},
	foret_givree = {
		arbre = couche(0.3, { c("givre_grand", 1), c("givre_tordu", 3), c("givre_buisson", 3) }),
	},
	fjords = {
		arbre = couche(
			0.18,
			{ c("sapin_neige_grand", 2), c("epicea_elance", 3), c("pin_sylvestre_tordu", 1) }
		),
	},
	desert_dunes = { buisson = couche(0.02, { c("epineux_desert", 1) }) },
	desert_rocheux = { buisson = couche(0.05, SEC) },
	canyons_mesas = { buisson = couche(0.06, SEC) },
	savane = {
		arbre = couche(0.05, { c("acacia_parasol", 3), c("acacia_bas", 2) }),
		buisson = couche(0.08, SEC),
		plante = couche(0.22, HERBES_SECHES),
	},
	steppe = {
		arbre = couche(0.012, { c("acacia_bas", 1) }),
		buisson = couche(0.05, SEC),
		plante = couche(0.24, HERBES_SECHES),
	},
	oasis = {
		arbre = couche(0.18, { c("acacia_bas", 1), c("acacia_parasol", 1) }),
		buisson = couche(0.14, BUISSONS_PRE),
		plante = couche(0.2, HUMIDE),
	},
	salines = {},
	-- Les grands arbres à contreforts sont écartés (feuilles trop grandes) : la jungle n'a que bambous et marais.
	jungle = {
		arbre = couche(
			0.4,
			{ c("bambous_geants", 2), c("bambous_petits", 2), c("arbre_marais_mousses", 3) }
		),
		buisson = couche(0.18, SOUS_BOIS),
	},
	mangrove = {
		arbre = couche(0.3, { c("arbre_marais_mousses", 1) }),
		plante = couche(0.3, HUMIDE),
	},
	foret_bambous = {
		arbre = couche(0.6, { c("bambous_geants", 3), c("bambous_petits", 2) }),
	},
	archipel_tropical = {
		arbre = couche(0.08, { c("bambous_petits", 1) }),
		buisson = couche(0.08, SOUS_BOIS),
		plante = couche(0.1, HERBES_SECHES),
	},
	foret_nuages = {
		arbre = couche(0.4, { c("arbre_marais_mousses", 3), c("bambous_petits", 1) }),
		buisson = couche(0.15, SOUS_BOIS),
	},
	volcan_actif = { arbre = couche(0.02, { c("arbre_brule", 1), c("souche_brulee", 1) }) },
	plaine_cendres = {
		arbre = couche(0.08, { c("arbre_brule", 3), c("souche_brulee", 2), c("conifere_mort", 1) }),
	},
	champs_geothermiques = { buisson = couche(0.03, SEC) },
	plateau_foudroye = {
		arbre = couche(0.04, { c("conifere_mort", 3), c("arbre_brule", 1) }),
	},
	foret_petrifiee = { arbre = couche(0.3, { c("conifere_mort", 1) }) },
	cote_rocheuse = {
		arbre = couche(0.06, PINS_COTE),
		buisson = couche(0.08, LANDE),
		plante = couche(0.08, HERBES_SECHES),
	},
	plages_dunes_cotieres = {
		arbre = couche(0.012, PINS_COTE),
		plante = couche(0.08, HERBES_SECHES),
	},
	recifs = {},
	lacs_altitude = {
		arbre = couche(
			0.1,
			{ c("epicea_moyen", 3), c("pin_sylvestre_droit", 2), c("cedre_jeune", 1) }
		),
		plante = couche(0.15, FLEURS_PRE),
	},
	foret_champignons = {
		arbre = couche(0.1, { c("arbre_marais_mousses", 1) }),
		plante = couche(0.1, HUMIDE),
	},
	bois_feerique = {
		arbre = couche(0.4, FEUILLUS),
		plante = couche(0.3, { c("fleurs_aube", 3), c("marguerites", 1) }),
	},
	terres_corrompues = {
		arbre = couche(0.1, { c("arbre_corrompu", 1) }),
		buisson = couche(0.08, { c("buisson_corrompu", 1) }),
	},
	champ_bataille_ancien = {
		arbre = couche(0.015, { c("conifere_mort", 1) }),
		buisson = couche(0.03, SEC),
		plante = couche(0.12, HERBES_SECHES),
	},
}

local Data: Reglages = {
	graine = 1704,
	cote = 128,
	marge = 24,
	bosquet = 210,
	echelle = { min = 0.85, max = 1.15 },
	regles = {
		arbre = { cases = 5, pente = 0.75, route = 12, eau = 6 },
		buisson = { cases = 5, pente = 0.85, route = 7, eau = 3 },
		plante = { cases = 6, pente = 0.6, route = 5, eau = 1 },
	},
	-- Distance jusqu'à laquelle un niveau est montré ; au-delà de « loin », rien. Les arbres n'ont jamais la version
	-- proche (jusqu'à 18 700 triangles) : la moyenne commence à 0.
	portee = {
		arbre = { proche = 0, moyen = 150, loin = 768 },
		buisson = { proche = 40, moyen = 110, loin = 224 },
		plante = { proche = 32, moyen = 80, loin = 144 },
	},
	eclaircie = { { distance = 320, part = 0.5 }, { distance = 544, part = 0.28 } },
	plafondObjets = 1200,
	plafondTriangles = 500_000,
	rayon = 768,
	triangles = {
		-- Feuillus du Val d'Aube (serie2.py) : pas de version proche.
		erable_a = { 0, 3461, 478 },
		chene_a = { 0, 3437, 528 },
		chene_b = { 0, 3644, 532 },
		chataignier_a = { 0, 3125, 468 },
		orme_a = { 0, 2900, 433 },
		hetre_a = { 0, 3644, 517 },
		hetre_b = { 0, 3581, 523 },
		frene_a = { 0, 2903, 433 },
		frene_b = { 0, 2969, 451 },
		bouleau_a = { 0, 2921, 441 },
		bouleau_b = { 0, 2978, 442 },
		saule_a = { 0, 1967, 478 },
		peuplier_a = { 0, 3014, 499 },
		-- Lots veg_* : triangles des GLB.
		epicea_grand = { 18720, 2000, 452 },
		epicea_moyen = { 14604, 1814, 488 },
		epicea_elance = { 16632, 1936, 500 },
		sapin_grand = { 13012, 1624, 500 },
		sapin_jeune = { 7544, 1036, 424 },
		melese_dore = { 13226, 1528, 476 },
		sapin_neige_grand = { 12782, 1520, 492 },
		sapin_neige_petit = { 10264, 1194, 440 },
		pin_sylvestre_droit = { 5286, 860, 282 },
		pin_sylvestre_tordu = { 4476, 722, 222 },
		cedre_grand = { 10176, 928, 162 },
		cedre_jeune = { 6106, 800, 146 },
		conifere_mort = { 3976, 594, 172 },
		pin_maritime_parasol = { 4840, 876, 252 },
		pin_maritime_penche = { 3912, 728, 188 },
		givre_grand = { 11384, 1406, 228 },
		givre_tordu = { 8102, 956, 210 },
		givre_buisson = { 7852, 978, 164 },
		acacia_parasol = { 8624, 1598, 344 },
		acacia_bas = { 5356, 948, 208 },
		bambous_geants = { 7660, 868, 232 },
		bambous_petits = { 5510, 1000, 290 },
		arbre_marais_mousses = { 7276, 1300, 294 },
		arbre_brule = { 8432, 1578, 346 },
		souche_brulee = { 4274, 892, 282 },
		arbre_corrompu = { 7648, 1580, 290 },
		buisson_rond_a = { 928, 306, 111 },
		buisson_rond_b = { 972, 322, 115 },
		buisson_haut = { 1010, 339, 119 },
		ronces_mures = { 1188, 397, 142 },
		genet = { 888, 300, 103 },
		rosier_eglantine = { 1131, 373, 126 },
		buisson_sec_steppe = { 871, 293, 102 },
		epineux_desert = { 948, 301, 101 },
		buisson_corrompu = { 1126, 363, 122 },
		herbe_haute = { 732, 292, 88 },
		herbe_seche = { 532, 212, 64 },
		graminees_epis = { 576, 232, 68 },
		trefles_pissenlits = { 598, 238, 72 },
		marguerites = { 568, 230, 68 },
		coquelicots_bleuets = { 460, 184, 56 },
		lavande_sauge = { 548, 220, 66 },
		roseaux = { 496, 200, 60 },
		fleurs_aube = { 736, 296, 86 },
	},
	biomes = BIOMES,
}

return Data
