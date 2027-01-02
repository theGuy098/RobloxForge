--!strict
-- Les boss de monde posés : où, à quel niveau, et leur combat (attaques nommées de BossPhaseData, au format
-- joué par logic/DungeonBoss). Les heures sont celles de logic/WorldEventFlow. Chiffres à régler.

local F = require("./boss/Formes")

local Data = {}

-- Multiple de la récompense d'un monstre du niveau, partagé entre ceux qui ont aidé.
Data.recompense = 3

-- Un point par boss, sec, plat sur 60 studs, près d'une route sans être dessus, loin des villes, des lieux et
-- des points d'histoire (tests/BossDeMonde.spec.lua le garde).
Data.lieux = {
	vieux_crabe_roi = { x = -6170, z = 5450, region = "val_d_aube" },
	meunier_fendu = { x = -13660, z = 8730, region = "steppes_d_ocre" },
	cerf_blanc_des_brumes = { x = 240, z = -13540, region = "marches_sylvestres" },
} :: { [string]: { x: number, z: number, region: string } }

-- Corps d'emprunt tant que l'espèce est retirée (ancien modèle interdit, monstres/retires) : une espèce au
-- modèle déjà envoyé, agrandie à la taille du boss.
Data.corps = { cerf_blanc_des_brumes = "cerf_du_phare" } :: { [string]: string }

local function attaque(
	id: string,
	fr: string,
	en: string,
	geste: string,
	degats: number,
	preavis: number,
	formes: { any }
): any
	return {
		id = id,
		fr = fr,
		en = en,
		preavis = preavis,
		geste = geste,
		son = if geste == "coup_sol" then "donjon_pierres" else "donjon_vague",
		degats = degats,
		formes = formes,
	}
end

local function fiche(
	id: string,
	niveau: number,
	nom: any,
	attaques: { any },
	annonces: { any }
): any
	local a, b, c, signature = attaques[1].id, attaques[2].id, attaques[3].id, attaques[4].id
	return F.boss({
		id = id,
		species = id,
		niveau = niveau,
		-- Vie pour un joueur seul, en secondes de frappe : à trois, le combat dure deux à trois minutes.
		secondes = 150,
		vitesse = 7,
		repos = { 2.6, 2.2, 1.8 },
		nom = nom,
		attaques = attaques,
		phases = {
			{ attaques = { a, b }, fr = annonces[1][1], en = annonces[1][2] },
			{ attaques = { a, b, c }, fr = annonces[2][1], en = annonces[2][2] },
			{ attaques = { signature, c, a }, fr = annonces[3][1], en = annonces[3][2] },
		},
	})
end

local function croix(rayon: number, largeur: number): any
	return {
		F.bande(0, -rayon, 0, largeur, rayon * 2),
		F.bande(-rayon, 0, 90, largeur, rayon * 2),
	}
end

Data.fiches = {
	vieux_crabe_roi = fiche("vieux_crabe_roi", 20, nil, {
		attaque(
			"claquement_de_pinces",
			"Claquement de pinces",
			"Pincer snap",
			"coup_sol",
			0.2,
			1.4,
			{
				F.disque("joueur", 0, 0, 11),
				F.disque("joueur", 14, 0, 11, 1.2),
			}
		),
		attaque(
			"balayage_de_carapace",
			"Balayage de carapace",
			"Shell sweep",
			"balayage",
			0.22,
			1.5,
			{
				F.bande(0, 0, 0, 17, 30),
			}
		),
		attaque(
			"croix_de_couronne",
			"Croix de couronne",
			"Crown cross",
			"rayon",
			0.2,
			1.5,
			croix(25, 10)
		),
		attaque(
			"fauchage_au_crochet",
			"Fauchage au crochet",
			"Hooking scythe",
			"tournoiement",
			0.25,
			1.7,
			{
				F.anneau("boss", 10, 30),
			}
		),
	}, {
		{ "Le Vieux Crabe-Roi se réveille.", "The Old Crab King wakes." },
		{ "Le Vieux Crabe-Roi relève ses pinces !", "The Old Crab King raises its pincers!" },
		{
			"Le Vieux Crabe-Roi sort de sa carapace !",
			"The Old Crab King climbs out of its shell!",
		},
	}),
	meunier_fendu = fiche("meunier_fendu", 60, { fr = "Meunier Fendu", en = "Cracked Miller" }, {
		attaque(
			"pales_du_moulin",
			"Pales du moulin",
			"Mill sails",
			"tournoiement",
			0.22,
			1.5,
			croix(23, 10)
		),
		attaque("tremie", "Trémie", "Hopper", "balayage", 0.22, 1.5, {
			F.bande(0, 0, 0, 16, 28),
		}),
		attaque("meule", "Meule", "Millstone", "coup_sol", 0.2, 1.4, {
			F.disque("joueur", 0, 0, 11),
			F.disque("joueur", 14, 0, 11, 1.2),
		}),
		attaque("bond_de_farine", "Bond de farine", "Flour leap", "coup_sol", 0.25, 1.7, {
			F.disque("joueur", 0, 0, 12),
		}),
	}, {
		{ "Le Meunier Fendu se redresse.", "The Cracked Miller rises." },
		{
			"Le Meunier Fendu fait tourner ses meules !",
			"The Cracked Miller sets its millstones spinning!",
		},
		{
			"Le Meunier Fendu réduit tout en farine !",
			"The Cracked Miller grinds everything to flour!",
		},
	}),
	cerf_blanc_des_brumes = fiche(
		"cerf_blanc_des_brumes",
		40,
		{ fr = "Cerf Blanc des Brumes", en = "White Stag of the Mists" },
		{
			attaque("pluie_de_lueur", "Pluie de lueur", "Rain of light", "rayon", 0.2, 1.4, {
				F.disque("joueur", 0, 0, 11),
				F.disque("joueur", 14, 0, 11, 1.2),
			}),
			attaque("ramure", "Ramure", "Antlers", "balayage", 0.2, 1.5, {
				F.cone(0, 100, 24),
			}),
			attaque("course_blanche", "Course blanche", "White charge", "coup_sol", 0.23, 1.5, {
				F.bande(0, 0, 0, 16, 32),
			}),
			attaque(
				"balayage_des_defenses",
				"Balayage des bois",
				"Antler sweep",
				"tournoiement",
				0.25,
				1.7,
				{
					F.anneau("boss", 10, 28),
				}
			),
		},
		{
			{ "Le Cerf Blanc lève la tête.", "The White Stag lifts its head." },
			{
				"Le Cerf Blanc dresse sa ramure de lumière !",
				"The White Stag raises its antlers of light!",
			},
			{
				"Le Cerf Blanc fonce à travers les brumes !",
				"The White Stag charges through the mists!",
			},
		}
	),
} :: { [string]: any }

return Data
