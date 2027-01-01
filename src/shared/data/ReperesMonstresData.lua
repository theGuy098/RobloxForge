--!strict
-- Repaires des monstres, par région. Une table par région : pour la suite du continent, on ajoute une entrée
-- dans `regions` et ses especes dans `especes`, sans toucher à la logique (shared/logic/ReperesMonstres.lua).
-- Distances en studs, altitudes en studs, heures en heures de jeu (0 à 24), durées en secondes.

export type Plage = { number }
export type Trace = {
	genre: string, -- empreintes | griffures | os | nid | plumes | bave | terrier | paille
	nombre: Plage,
	-- Distance au repaire : plus loin, c'est ce qu'on croise en premier en venant du village.
	distance: Plage,
}
export type Comportement = {
	-- curieux | peureux | meute | territorial | embuscade
	archetype: string,
	-- Rayon où le monstre remarque un joueur, le jour et la nuit. Hors de ses heures il dort : rayon réduit.
	detection: { jour: number, nuit: number },
	-- Sous cette distance, le monstre réagit sans attaquer : s'approche, prévient, fuit ou se tient prêt.
	alerte: number,
	-- Attaque annoncée : durée (0,5 s au moins) et geste lisible (clé lue par le client).
	annonce: { secondes: number, signe: string },
	-- Fuite : fraction de vie sous laquelle il part, multiplicateur de vitesse, distance à mettre entre lui et le joueur.
	fuite: { pv: number, vitesse: number, distance: number }?,
	-- Appel : rayon où il alerte les siens, délai avant qu'ils répondent, cri.
	appel: { rayon: number, delai: number, signe: string }?,
	-- indifferent | craint | vulnerable. Le feu est une torche portée ou un foyer (étiquette « Feu »).
	feu: string,
	-- Retour au calme : durée sans joueur proche avant de se rendormir ou de reprendre sa ronde.
	calme: number,
}
export type Espece = {
	id: string,
	niveaux: Plage,
	-- Anneau autour du centre de la région : les faciles près du village, les durs au loin.
	anneau: Plage,
	biomes: { string },
	-- Altitude du sol moins l'altitude de référence de la région.
	denivele: Plage,
	-- Distance à la rive la plus proche (négative = dans l'eau, jamais admis) ; math.huge = indifférent.
	eau: Plage,
	-- Distance au bord de la chaussée la plus proche.
	route: Plage,
	pente: number, -- pente maximale du sol (tangente)
	reperes: Plage, -- nombre de repaires dans la région
	groupe: Plage, -- monstres par repaire
	groupeRayon: number,
	-- Fenêtres d'activité { début, fin } ; la fin peut passer minuit (20, 5).
	heures: { Plage },
	traces: { Trace },
	comportement: Comportement,
}
export type Cercle = { x: number, z: number, r: number }
export type Region = {
	id: string,
	centre: Cercle,
	hauteurRef: number,
	villages: { Cercle },
	arrivees: { Cercle },
	reserves: { Cercle },
	separation: number, -- distance minimale entre deux repaires
	especes: { string },
	-- Fiches propres à la région (ReperesMonstresRoutes) ; sans elles, celles de `especes` plus bas.
	fiches: { [string]: Espece }?,
	-- Rectangles sans repaire (emprise d'une grande ville).
	rectangles: { { x0: number, x1: number, z0: number, z1: number } }?,
}

local HUGE = math.huge
local JOUR = { { 6, 20 } }
local NUIT = { { 20, 6 } }
local SOIR = { { 17, 24 }, { 0, 7 } }
local TOUJOURS = { { 0, 24 } }

local ReperesMonstresData = {}

-- Un monstre n'attaque jamais par surprise sous cette durée d'annonce (plan 13.1).
ReperesMonstresData.annonceMin = 0.5
-- Un monstre ne se trouve jamais à moins de cette distance d'un point d'arrivée de joueur.
ReperesMonstresData.arriveeLibre = 150
-- Marge ajoutée au rayon du village et des lieux réservés.
ReperesMonstresData.marge = 40
-- Pente à partir de laquelle le sol est impraticable pour un monstre (tangente ; 0,6 = 31 degrés).
ReperesMonstresData.penteMax = 0.6
-- Dégagement exigé autour d'un repaire : ni tronc, ni eau, ni pente (studs).
ReperesMonstresData.degagement = 3.5
-- Tentatives par repaire avant d'y renoncer.
ReperesMonstresData.essais = 220

-- Réglages du service (server/services/ReperesMonstresService). Durées en secondes, distances en studs.
ReperesMonstresData.reglages = {
	reapparition = 45, -- un monstre ordinaire revient après ce délai (jamais sous les yeux)
	traceMontre = 220, -- on pose les traces autour d'un joueur
	traceCache = 300, -- on les retire au-delà
	tracePeriode = 2,
	modeleDistance = 300, -- sous cette distance, le modèle 3D de l'espèce est demandé
	modelePeriode = 5,
}

ReperesMonstresData.regions = {
	val_d_aube = {
		id = "val_d_aube",
		-- Le village est posé autour de (-190, 7100) ; les bâtiments s'étendent à 365 studs.
		centre = { x = -190, z = 7100, r = 1900 },
		hauteurRef = 73,
		villages = { { x = -190, z = 7100, r = 420 } },
		arrivees = { { x = -250, z = 7150, r = 150 } },
		reserves = { { x = -100, z = 7450, r = 230 }, { x = -1580, z = 5450, r = 160 } },
		separation = 45,
		especes = {
			"gelatin",
			"rainette_perlee",
			"mulot_meunier",
			"herisson_des_digues",
			"corbeau_des_moulins",
			"faucon_des_digues",
			"loup_gris",
			"epouvantail_cendre",
		},
	},
} :: { [string]: Region }

ReperesMonstresData.especes = {
	-- Niveaux 1 à 4 : le premier monstre qu'on croise. Pré humide près du village, curieux, bondit autour de toi.
	gelatin = {
		id = "gelatin",
		niveaux = { 1, 4 },
		anneau = { 450, 820 },
		biomes = { "vallee_fluviale", "bocage_agricole", "prairie_vallonnee" },
		denivele = { -25, 25 },
		eau = { 12, 140 },
		route = { 10, HUGE },
		pente = 0.3,
		reperes = { 9, 12 },
		groupe = { 1, 2 },
		groupeRayon = 12,
		heures = TOUJOURS,
		traces = {
			{ genre = "bave", nombre = { 3, 5 }, distance = { 12, 45 } },
		},
		comportement = {
			archetype = "curieux",
			detection = { jour = 22, nuit = 18 },
			alerte = 16,
			annonce = { secondes = 0.6, signe = "gelatin_ramasse" },
			fuite = { pv = 0.15, vitesse = 1.2, distance = 25 },
			appel = nil,
			feu = "indifferent",
			calme = 6,
		},
	},
	-- Niveaux 2 à 6 : peureuse, au bord de l'eau, active au crépuscule. Coasse pour prévenir les siennes, saute loin.
	rainette_perlee = {
		id = "rainette_perlee",
		niveaux = { 2, 6 },
		anneau = { 450, 950 },
		biomes = { "vallee_fluviale", "bocage_agricole" },
		denivele = { -30, 10 },
		eau = { 4, 38 },
		route = { 8, HUGE },
		pente = 0.25,
		reperes = { 7, 10 },
		groupe = { 2, 3 },
		groupeRayon = 9,
		heures = SOIR,
		traces = {
			{ genre = "empreintes", nombre = { 3, 6 }, distance = { 10, 40 } },
			{ genre = "bave", nombre = { 1, 2 }, distance = { 3, 12 } },
		},
		comportement = {
			archetype = "peureux",
			detection = { jour = 9, nuit = 20 },
			alerte = 18,
			annonce = { secondes = 0.55, signe = "rainette_gonfle" },
			fuite = { pv = 0.6, vitesse = 1.5, distance = 45 },
			appel = { rayon = 40, delai = 0.7, signe = "coassement" },
			feu = "indifferent",
			calme = 7,
		},
	},
	-- Niveaux 4 à 8 : bande de mulots près des champs et des chemins, appellent leur bande, craignent la torche.
	mulot_meunier = {
		id = "mulot_meunier",
		niveaux = { 4, 8 },
		anneau = { 500, 1100 },
		biomes = { "bocage_agricole", "prairie_vallonnee" },
		denivele = { -20, 40 },
		eau = { 25, HUGE },
		route = { 12, 300 },
		pente = 0.35,
		reperes = { 6, 8 },
		groupe = { 3, 4 },
		groupeRayon = 10,
		heures = SOIR,
		traces = {
			{ genre = "paille", nombre = { 3, 5 }, distance = { 8, 35 } },
			{ genre = "terrier", nombre = { 1, 1 }, distance = { 0, 3 } },
		},
		comportement = {
			archetype = "meute",
			detection = { jour = 14, nuit = 26 },
			alerte = 20,
			annonce = { secondes = 0.6, signe = "mulot_se_dresse" },
			fuite = { pv = 0.2, vitesse = 1.4, distance = 35 },
			appel = { rayon = 35, delai = 0.7, signe = "couinement" },
			feu = "craint",
			calme = 8,
		},
	},
	-- Niveaux 6 à 11 : territorial, sur les digues et les berges. Se met en boule pour prévenir, ne poursuit pas.
	herisson_des_digues = {
		id = "herisson_des_digues",
		niveaux = { 6, 11 },
		anneau = { 650, 1250 },
		biomes = { "vallee_fluviale", "bocage_agricole" },
		denivele = { -20, 20 },
		eau = { 5, 30 },
		route = { 8, HUGE },
		pente = 0.3,
		reperes = { 5, 7 },
		groupe = { 1, 1 },
		groupeRayon = 0,
		heures = SOIR,
		traces = {
			{ genre = "griffures", nombre = { 2, 4 }, distance = { 6, 22 } },
			{ genre = "empreintes", nombre = { 3, 5 }, distance = { 10, 35 } },
		},
		comportement = {
			archetype = "territorial",
			detection = { jour = 11, nuit = 14 },
			alerte = 18,
			annonce = { secondes = 0.8, signe = "herisson_boule" },
			fuite = { pv = 0.2, vitesse = 1.2, distance = 25 },
			appel = nil,
			feu = "indifferent",
			calme = 10,
		},
	},
	-- Niveaux 8 à 13 : charognard curieux autour des moulins et des chemins, le jour. Croasse pour appeler.
	corbeau_des_moulins = {
		id = "corbeau_des_moulins",
		niveaux = { 8, 13 },
		anneau = { 750, 1400 },
		biomes = { "bocage_agricole", "prairie_vallonnee" },
		denivele = { -15, 60 },
		eau = { 20, HUGE },
		route = { 10, 400 },
		pente = 0.35,
		reperes = { 5, 7 },
		groupe = { 2, 3 },
		groupeRayon = 12,
		heures = JOUR,
		traces = {
			{ genre = "plumes", nombre = { 3, 6 }, distance = { 6, 40 } },
			{ genre = "os", nombre = { 1, 3 }, distance = { 0, 8 } },
			{ genre = "nid", nombre = { 1, 1 }, distance = { 2, 6 } },
		},
		comportement = {
			archetype = "curieux",
			detection = { jour = 24, nuit = 8 },
			alerte = 20,
			annonce = { secondes = 0.55, signe = "corbeau_ailes_ouvertes" },
			fuite = { pv = 0.3, vitesse = 1.4, distance = 50 },
			appel = { rayon = 45, delai = 0.8, signe = "croassement" },
			feu = "indifferent",
			calme = 8,
		},
	},
	-- Niveaux 10 à 15 : guette depuis une hauteur, le jour, et pique sur le joueur qui passe dessous.
	faucon_des_digues = {
		id = "faucon_des_digues",
		niveaux = { 10, 15 },
		anneau = { 900, 1600 },
		biomes = { "prairie_vallonnee", "bocage_agricole", "foret_feuillus" },
		denivele = { 25, 140 },
		eau = { 15, HUGE },
		route = { 15, HUGE },
		pente = 0.45,
		reperes = { 4, 6 },
		groupe = { 1, 1 },
		groupeRayon = 0,
		heures = JOUR,
		traces = {
			{ genre = "plumes", nombre = { 2, 4 }, distance = { 4, 25 } },
			{ genre = "os", nombre = { 2, 3 }, distance = { 0, 6 } },
			{ genre = "nid", nombre = { 1, 1 }, distance = { 1, 4 } },
		},
		comportement = {
			archetype = "embuscade",
			detection = { jour = 16, nuit = 6 },
			alerte = 12,
			annonce = { secondes = 0.7, signe = "faucon_pique" },
			fuite = { pv = 0.35, vitesse = 1.6, distance = 70 },
			appel = nil,
			feu = "indifferent",
			calme = 10,
		},
	},
	-- Niveaux 12 à 19 : meute de loups dans le bois, au crépuscule et la nuit. Hurlent, craignent le feu.
	loup_gris = {
		id = "loup_gris",
		niveaux = { 12, 19 },
		anneau = { 1050, 1750 },
		biomes = { "foret_feuillus" },
		denivele = { -10, 140 },
		eau = { 30, HUGE },
		route = { 60, HUGE },
		pente = 0.5,
		reperes = { 4, 5 },
		groupe = { 3, 4 },
		groupeRayon = 14,
		heures = SOIR,
		traces = {
			{ genre = "empreintes", nombre = { 5, 8 }, distance = { 20, 80 } },
			{ genre = "os", nombre = { 2, 4 }, distance = { 2, 14 } },
			{ genre = "griffures", nombre = { 1, 3 }, distance = { 10, 40 } },
		},
		comportement = {
			archetype = "meute",
			detection = { jour = 14, nuit = 36 },
			alerte = 28,
			annonce = { secondes = 0.65, signe = "loup_retrousse" },
			fuite = { pv = 0.2, vitesse = 1.3, distance = 60 },
			appel = { rayon = 70, delai = 0.9, signe = "hurlement" },
			feu = "craint",
			calme = 14,
		},
	},
	-- Niveaux 16 à 20 : plante dans un champ éloigné, immobile comme un vrai épouvantail, s'anime la nuit.
	epouvantail_cendre = {
		id = "epouvantail_cendre",
		niveaux = { 16, 20 },
		anneau = { 1250, 1850 },
		biomes = { "bocage_agricole", "prairie_vallonnee" },
		denivele = { -20, 80 },
		eau = { 40, HUGE },
		route = { 40, HUGE },
		pente = 0.3,
		reperes = { 4, 5 },
		groupe = { 1, 1 },
		groupeRayon = 0,
		heures = NUIT,
		traces = {
			{ genre = "paille", nombre = { 4, 7 }, distance = { 3, 20 } },
			{ genre = "os", nombre = { 1, 2 }, distance = { 2, 8 } },
		},
		comportement = {
			archetype = "embuscade",
			detection = { jour = 7, nuit = 22 },
			alerte = 10,
			annonce = { secondes = 0.9, signe = "epouvantail_se_redresse" },
			fuite = nil,
			appel = { rayon = 40, delai = 1, signe = "crecelle" },
			feu = "vulnerable",
			calme = 16,
		},
	},
} :: { [string]: Espece }

return ReperesMonstresData
