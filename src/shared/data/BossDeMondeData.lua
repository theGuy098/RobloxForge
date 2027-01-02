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
	orque_des_braises = { x = 19400, z = 3560, region = "terres_de_braise" },
	phenix_des_sables = { x = 380, z = 18980, region = "mer_de_sable" },
	smilodon_des_cimes = { x = -170, z = -19720, region = "couronne_blanche" },
	croc_des_fanges = { x = 17510, z = 19630, region = "basses_fanges" },
} :: { [string]: { x: number, z: number, region: string } }

-- Corps d'emprunt tant que l'espèce est retirée (ancien modèle interdit, monstres/retires) : une espèce au
-- modèle déjà envoyé, agrandie à la taille du boss.
Data.corps = { cerf_blanc_des_brumes = "cerf_du_phare" } :: { [string]: string }

local SECONDES = 330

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
		-- Vie pour un joueur seul, en secondes de frappe : à trois le combat dure environ sept minutes, à douze
		-- quatre (tests/BossDeMonde.spec.lua le simule).
		secondes = SECONDES,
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

-- Les boss sans espèce de bestiaire : le modèle d'une créature rare déjà envoyé, agrandi à `taille` studs.
Data.modeles = {
	orque_des_braises = { modele = "orque_dino_magma", taille = 11 },
	phenix_des_sables = { modele = "phenix_eventails", taille = 10 },
	smilodon_des_cimes = { modele = "smilodon_rose", taille = 10 },
	croc_des_fanges = { modele = "crocodile_violet_herbe", taille = 10 },
} :: { [string]: { modele: string, taille: number } }

-- Matériaux ajoutés au butin des boss qui n'ont pas de table à leur nom.
Data.butin = {
	orque_des_braises = { { id = "braise_pure", count = 4 } },
	phenix_des_sables = { { id = "trophee_uf_d_aigle", count = 2 } },
	smilodon_des_cimes = { { id = "trophee_tendon_d_ours", count = 3 } },
	croc_des_fanges = { { id = "mst_carapace_ecaille_chitineuse_rare", count = 3 } },
} :: { [string]: { { id: string, count: number } } }

-- Horaires quand le drapeau est allumé : sept boss, un toutes les 30 min, chacun revient toutes les 3 h 30.
-- Les trois anciens gardent leur identifiant. La fenêtre reste celle de WorldBossSchedule (25 min).
local PERIODE = 12600

local function horaire(rang: number, id: string, name: string, zone: string): any
	return { id = id, name = name, zone = zone, period = PERIODE, offset = rang * 1800 }
end

Data.horaires = {
	horaire(0, "vieux_crabe_roi", "Vieux Crabe-Roi", "zone_rives"),
	horaire(1, "orque_des_braises", "Orque des braises", "zone_cendres_vives"),
	horaire(2, "meunier_fendu", "Meunier Fendu", "zone_champs_de_sel"),
	horaire(3, "smilodon_des_cimes", "Smilodon des cimes", "zone_couronne_blanche"),
	horaire(4, "cerf_blanc_des_brumes", "Cerf Blanc des Brumes", "zone_sylve_grise"),
	horaire(5, "phenix_des_sables", "Phénix des sables", "zone_sablerune"),
	horaire(6, "croc_des_fanges", "Croc des fanges", "zone_brume_noire"),
}

function Data.actif(features: any): boolean
	return features.bossDeMonde == true
		and features.bossTelegraph == true
		and features.terrainContinent == true
end

-- Les horaires à annoncer : nil (ceux de WorldEventFlow) tant que les boss de monde sont éteints.
function Data.annonces(features: any): { any }?
	return if Data.actif(features) then Data.horaires else nil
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
	orque_des_braises = fiche(
		"orque_des_braises",
		150,
		{ fr = "Orque des braises", en = "Ember Orca" },
		{
			-- Trois coulées côte à côte : on se tient entre deux, puis elles se décalent.
			attaque("coulees", "Trois coulées", "Three lava runs", "coup_sol", 0.22, 1.6, {
				F.bande(-14, 0, 0, 8, 34),
				F.bande(0, 0, 0, 8, 34),
				F.bande(14, 0, 0, 8, 34),
				F.bande(-7, 0, 0, 8, 34, 1.6),
				F.bande(7, 0, 0, 8, 34, 1.6),
			}),
			attaque("geysers", "Geysers", "Geysers", "rayon", 0.17, 1.4, {
				F.disque("joueur", 0, 0, 9),
				F.disque("joueur", 0, 0, 9, 1.2),
				F.disque("joueur", 0, 0, 9, 2.4),
			}),
			attaque("maree_de_braise", "Marée de braise", "Ember tide", "balayage", 0.22, 1.7, {
				F.anneau("boss", 12, 22),
				F.disque("boss", 0, 0, 12, 1.7),
			}),
			attaque("plongeon", "Plongeon", "Deep dive", "tournoiement", 0.25, 1.9, {
				F.disque("boss", 0, 0, 20),
			}),
		},
		{
			{ "L'Orque des braises fend le sol.", "The Ember Orca breaks the ground." },
			{ "La terre rougit sous l'Orque !", "The ground glows under the Orca!" },
			{ "L'Orque plonge dans la roche !", "The Orca dives into the rock!" },
		}
	),
	phenix_des_sables = fiche(
		"phenix_des_sables",
		90,
		{ fr = "Phénix des sables", en = "Sand Phoenix" },
		{
			-- Un éventail à trois branches, puis le même tourné : on change d'intervalle.
			attaque("eventail", "Éventail", "Fan", "tournoiement", 0.2, 1.6, {
				F.cone(0, 60, 30),
				F.cone(120, 60, 30),
				F.cone(240, 60, 30),
				F.cone(60, 60, 30, 1.6),
				F.cone(180, 60, 30, 1.6),
				F.cone(300, 60, 30, 1.6),
			}),
			attaque("plumes", "Plumes tombantes", "Falling feathers", "rayon", 0.18, 1.4, {
				F.disque("joueur", 0, 0, 8),
				F.disque("joueur", -13, 0, 8, 0.8),
				F.disque("joueur", 13, 0, 8, 1.6),
			}),
			attaque("coup_d_ailes", "Coup d'ailes", "Wing beat", "balayage", 0.22, 1.5, {
				F.cone(0, 160, 24),
			}),
			attaque(
				"couronne_de_sable",
				"Couronne de sable",
				"Crown of sand",
				"coup_sol",
				0.25,
				1.8,
				{
					F.anneau("boss", 9, 32),
				}
			),
		},
		{
			{ "Le Phénix des sables ouvre ses ailes.", "The Sand Phoenix spreads its wings." },
			{ "Ses plumes tombent en pluie !", "Its feathers rain down!" },
			{ "Le sable se lève en couronne !", "The sand rises in a crown!" },
		}
	),
	smilodon_des_cimes = fiche(
		"smilodon_des_cimes",
		115,
		{ fr = "Smilodon des cimes", en = "Peak Smilodon" },
		{
			-- Des bonds qui suivent, des griffes sur les côtés : rester devant, puis derrière.
			attaque("bonds", "Trois bonds", "Three leaps", "coup_sol", 0.17, 1.4, {
				F.disque("joueur", 0, 0, 10),
				F.disque("joueur", 0, 0, 10, 1.4),
				F.disque("joueur", 0, 0, 10, 2.8),
			}),
			attaque("griffes", "Griffes croisées", "Crossed claws", "balayage", 0.22, 1.5, {
				F.cone(-90, 100, 28),
				F.cone(90, 100, 28),
				F.cone(0, 90, 28, 1.5),
			}),
			attaque("fouet_de_queue", "Coup de queue", "Tail lash", "tournoiement", 0.2, 1.5, {
				F.cone(180, 150, 26),
				F.cone(0, 100, 26, 1.5),
			}),
			attaque("avalanche", "Avalanche", "Avalanche", "rayon", 0.25, 1.9, {
				F.bande(-18, -20, 0, 14, 48),
				F.bande(18, -20, 0, 14, 48),
				F.bande(0, -20, 0, 14, 48, 1.9),
			}),
		},
		{
			{ "Le Smilodon des cimes se ramasse.", "The Peak Smilodon crouches." },
			{ "Ses griffes sifflent dans le froid !", "Its claws hiss through the cold!" },
			{ "La neige dévale avec lui !", "The snow pours down with it!" },
		}
	),
	croc_des_fanges = fiche("croc_des_fanges", 50, { fr = "Croc des fanges", en = "Mire Fang" }, {
		-- Des mâchoires longues devant, des bulles tout autour : sortir par le côté.
		attaque("machoires", "Mâchoires", "Jaws", "coup_sol", 0.23, 1.5, {
			F.cone(0, 50, 32),
		}),
		attaque("bulles", "Bulles de vase", "Mud bubbles", "rayon", 0.18, 1.5, {
			F.disque("boss", 16, 0, 8),
			F.disque("boss", -16, 0, 8),
			F.disque("boss", 0, 16, 8),
			F.disque("boss", 0, -16, 8),
			F.disque("boss", 12, 12, 8, 1.3),
			F.disque("boss", -12, 12, 8, 1.3),
			F.disque("boss", 12, -12, 8, 1.3),
			F.disque("boss", -12, -12, 8, 1.3),
		}),
		attaque("roulade", "Roulade", "Death roll", "tournoiement", 0.22, 1.6, {
			F.bande(-30, 0, 90, 14, 60),
		}),
		attaque("claque_de_queue", "Claque de queue", "Tail slap", "balayage", 0.25, 1.8, {
			F.cone(180, 120, 30),
			F.anneau("boss", 10, 26, 1.8),
		}),
	}, {
		{ "Le Croc des fanges sort de l'eau.", "The Mire Fang leaves the water." },
		{ "La vase bouillonne !", "The mud is boiling!" },
		{ "Le Croc se roule dans la vase !", "The Fang rolls in the mud!" },
	}),
} :: { [string]: any }

return Data
