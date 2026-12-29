--!strict
-- L'ouverture du jeu, en données (plan directeur §4) : temps forts, plans de caméra, lumière, foule, sons et textes.
-- Déroulé : logic/Ouverture (pur). Serveur : OuvertureService. Affichage : logic/OuvertureScene (conduite chez le
-- joueur), OuvertureController, OuvertureDecor et ui/OuvertureEcran. Textes : textes/Ouverture. Sons : noms de AudioEventsData (« ouverture.* »).
--
-- Distances en studs, temps en secondes. Un repère de temps (`at`) part du début du temps fort ; avec `apres`, il part
-- du moment où le joueur a réussi le geste. `vif` : retiré en version calme ; `calme` : seulement en version calme.

-- Lieu nommé. `modele` : bâtiment de Workspace.Carte.ValDAube (position et lacet lus dans la place) ; `ici` : point dans
-- son repère (façade vers +Z). x, z, lacet : valeurs du plan du village, si le modèle manque.
export type Lieu = {
	modele: string?,
	ici: { number }?,
	x: number,
	z: number,
	lacet: number?,
}

-- Position écrite depuis un lieu : dx est, up au-dessus du sol du lieu, dz sud.
export type Point = { lieu: string, dx: number, up: number, dz: number }
export type Plan = {
	t: number,
	pos: Point,
	look: Point,
	fov: number,
	ease: string?,
	cut: boolean?,
}

export type Repere = {
	at: number,
	apres: boolean?,
	vif: boolean?,
	calme: boolean?,
	-- Un seul de ces champs par repère.
	son: string?,
	texte: string?,
	heure: number?,
	effet: string?,
	indice: string?,
	-- Compléments.
	lieu: string?,
	sur: number?, -- durée d'un passage (heure, effet)
	hold: number?, -- durée d'un texte
	style: string?, -- phrase, replique, or, compte, titre
	qui: string?, -- clé du nom de celui qui parle
}

export type But = {
	genre: string, -- aller, toucher, tenir, choisir, frapper
	lieu: string?,
	rayon: number?,
	secondes: number?,
}

export type Temps = {
	id: string,
	-- noir (écran couvert), jeu (le joueur bouge), scene (il agit sur place), film (caméra écrite, 15 s au plus),
	-- fige (il ne peut que regarder autour de lui)
	genre: string,
	-- Durée prévue ; celle d'un temps fort sans but. Avec un but, `grace` s'y ajoute avant que le jeu n'aide le joueur.
	duree: number,
	but: But?,
	min: number?, -- jamais plus court, même si le joueur est rapide
	suite: number?, -- temps laissé après la réussite
	grace: number?,
	-- Lieu où le serveur amène le joueur en retard (ou au début du temps fort avec `place`).
	secours: string?,
	place: string?,
	-- Attend que le décor soit chargé, `attente` secondes au plus.
	attente: number?,
	camera: { Plan }?,
	reperes: { Repere },
}

local OuvertureData = {}

-- Durée annoncée par le plan, matin compris, et limites.
OuvertureData.dureePrevue = 275
OuvertureData.filmMax = 15
OuvertureData.filmsMax = 3 -- grands moments filmés (le rejet du colosse, 10 s, ferme le troisième)

OuvertureData.lieux = {
	-- Point d'arrivée du jeu, à l'ouest de la place, le Colosse au sud-est.
	arrivee = { x = -250, z = 7150 },
	place = { x = -226, z = 7096 },
	clocher = { modele = "tour_cloche", x = -192, z = 7112, lacet = 0 },
	forge = { modele = "forge_haldren", x = -30, z = 7008, lacet = 0 },
	devant_forge = { modele = "forge_haldren", ici = { 9, 0, 23 }, x = -30, z = 7008, lacet = 0 },
	maitre = { modele = "forge_haldren", ici = { 2, 0, 24 }, x = -30, z = 7008, lacet = 0 },
	lacher = { x = -52, z = 7050 },
	etal = { modele = "etal_renverse", x = -226, z = 7088, lacet = 30 },
	abri = { modele = "tour_cloche", ici = { 0, 0, 12 }, x = -192, z = 7112, lacet = 0 },
	colline = { modele = "Colosse", x = -100, z = 7450, lacet = 0 },
} :: { [string]: Lieu }

-- Places de départ autour du point d'arrivée : huit joueurs qui arrivent ensemble ne se montent pas dessus.
OuvertureData.departs = {
	{ 0, 0 },
	{ 7, -5 },
	{ -7, 4 },
	{ 5, 8 },
	{ -4, -8 },
	{ 13, 2 },
	{ -13, -2 },
	{ 1, 14 },
} :: { { number } }

OuvertureData.rubans = { "famille", "ami", "animal", "personne" }

-- La fête vécue ici est la première quête de l'histoire : elle est comptée faite, avec sa récompense (la même que
-- dans le récit, tenue égale par tests/OuvertureTranche), pour ne pas la rejouer en dialogues.
OuvertureData.quete = { id = "c0_00", xp = 60, ecus = 20 }

local function p(lieu: string, dx: number, up: number, dz: number): Point
	return { lieu = lieu, dx = dx, up = up, dz = dz }
end

local function plan(
	t: number,
	pos: Point,
	look: Point,
	fov: number,
	ease: string?,
	cut: boolean?
): Plan
	return { t = t, pos = pos, look = look, fov = fov, ease = ease, cut = cut }
end

OuvertureData.temps = {
	{ -- 0:00
		id = "noir",
		genre = "noir",
		duree = 10,
		attente = 15,
		place = "arrivee",
		reperes = {
			{ at = 0, heure = 18.3 },
			{ at = 0, effet = "ciel_entier" },
			{ at = 0, effet = "fete" },
			{ at = 0, son = "ouverture.feu" },
			{ at = 1.2, texte = "ouv_question", hold = 8, style = "phrase" },
			{ at = 3, son = "ouverture.rires" },
		},
	},
	{ -- 0:10
		id = "fete",
		genre = "jeu",
		duree = 30,
		but = { genre = "aller", lieu = "maitre", rayon = 13 },
		min = 6,
		grace = 30,
		secours = "devant_forge",
		reperes = {
			{ at = 0, son = "ouverture.theme_fete" },
			{ at = 0, effet = "lever_noir", sur = 2.5 },
			{ at = 0.5, effet = "guide_forge" },
			{ at = 1.5, indice = "marcher" },
			{
				at = 3,
				texte = "ouv_nils_viens",
				hold = 4.5,
				style = "replique",
				qui = "ouv_nom_nils",
			},
			{ at = 8, son = "ouverture.marteau", lieu = "forge" },
			{ at = 18, son = "ouverture.marteau", lieu = "forge" },
			{ at = 28, texte = "ouv_nils_ici", hold = 4, style = "replique", qui = "ouv_nom_nils" },
		},
	},
	{ -- 0:40
		id = "lanterne",
		genre = "scene",
		duree = 20,
		but = { genre = "toucher" },
		min = 5,
		suite = 1.5,
		grace = 10,
		reperes = {
			{ at = 0, son = "ouverture.braise", lieu = "forge" },
			{ at = 0, effet = "maitre_tend" },
			{
				at = 0.8,
				texte = "ouv_haldren_lanterne",
				hold = 5,
				style = "replique",
				qui = "ouv_nom_haldren",
			},
			{ at = 2.5, indice = "prendre" },
			{ at = 0, apres = true, effet = "lanterne_main" },
			{ at = 0, apres = true, son = "ouverture.lanterne" },
		},
	},
	{ -- 1:00
		id = "ruban",
		genre = "scene",
		duree = 20,
		but = { genre = "choisir" },
		suite = 0.8,
		reperes = {
			{ at = 0, effet = "ruban_nu" },
			{ at = 0, apres = true, effet = "ruban_noue" },
			{ at = 0, apres = true, son = "ouverture.ruban" },
		},
	},
	{ -- 1:20
		id = "lacher",
		genre = "jeu",
		duree = 8,
		but = { genre = "toucher" },
		min = 2,
		grace = 8,
		reperes = {
			{ at = 0, heure = 19.3, sur = 14 },
			{ at = 0.4, effet = "foule_lanternes" },
			{ at = 1, indice = "lacher" },
			{ at = 0, apres = true, effet = "lanterne_monte" },
			{ at = 0, apres = true, son = "ouverture.souffle" },
		},
	},
	{ -- 1:28
		id = "montee",
		genre = "jeu",
		duree = 17,
		reperes = {
			{ at = 0, effet = "cent_lanternes" },
			{ at = 0, son = "ouverture.choeur" },
			{ at = 2, effet = "nils_tourne" },
			{
				at = 3,
				texte = "ouv_nils_monte",
				hold = 4.5,
				style = "replique",
				qui = "ouv_nom_nils",
			},
			{ at = 11, son = "ouverture.cloche", lieu = "clocher" },
			{ at = 11, effet = "cloche" },
		},
	},
	{ -- 1:45
		id = "fente",
		genre = "film",
		duree = 15,
		camera = {
			plan(0, p("lacher", 12, 7, 16), p("lacher", -4, 26, -24), 62, "easeInOut"),
			plan(4.4, p("lacher", 9, 6, 13), p("lacher", -6, 34, -24), 58, "easeOut"),
			-- Le village en bas de l'image, tout le ciel du nord au-dessus.
			plan(4.5, p("place", 30, 34, 128), p("place", -10, 330, -380), 80, "easeInOut", true),
			plan(15, p("place", 22, 44, 112), p("place", -14, 400, -380), 74, "easeOut"),
		},
		reperes = {
			{ at = 0.6, effet = "silence" },
			{ at = 0.6, son = "ouverture.silence" },
			{ at = 1.6, effet = "lanternes_mortes" },
			{ at = 1.6, heure = 20.6, sur = 3 },
			{ at = 5.6, effet = "ciel_se_fend", sur = 6 },
			{ at = 5.6, son = "ouverture.craquement" },
			{ at = 5.6, effet = "secousse", sur = 1.2, vif = true },
			{ at = 6, effet = "eclair_or", sur = 0.9, vif = true },
			{ at = 11.5, son = "ouverture.eclats" },
			{ at = 11.5, effet = "eclats" },
			{ at = 13, effet = "panique" },
		},
	},
	{ -- 2:00
		id = "pluie",
		genre = "jeu",
		duree = 30,
		but = { genre = "aller", lieu = "etal", rayon = 11 },
		min = 14,
		grace = 20,
		secours = "etal",
		reperes = {
			{ at = 0, son = "ouverture.theme_fuite" },
			{ at = 0, effet = "panique" },
			{ at = 0, effet = "eclats" },
			{ at = 0, effet = "nils_coince" },
			{ at = 0.4, indice = "courir" },
			{
				at = 2.5,
				texte = "ouv_nils_aide",
				hold = 4.5,
				style = "replique",
				qui = "ouv_nom_nils",
			},
			{ at = 2.5, son = "ouverture.appel", lieu = "etal" },
			{ at = 6, effet = "eclat_devant" },
			{ at = 6, indice = "esquiver" },
			{ at = 11, effet = "eclat_devant" },
			{
				at = 16,
				texte = "ouv_nils_aide",
				hold = 4,
				style = "replique",
				qui = "ouv_nom_nils",
			},
			{ at = 16, son = "ouverture.appel", lieu = "etal" },
			{ at = 20, effet = "eclat_devant" },
		},
	},
	{ -- 2:30
		id = "etal",
		genre = "scene",
		duree = 20,
		but = { genre = "tenir", secondes = 2.2 },
		min = 4,
		suite = 5,
		grace = 12,
		reperes = {
			{ at = 0.3, indice = "soulever" },
			{ at = 0.3, son = "ouverture.bois", lieu = "etal" },
			{ at = 0, apres = true, effet = "etal_leve" },
			{ at = 0, apres = true, son = "ouverture.etal", lieu = "etal" },
			{ at = 0.8, apres = true, effet = "nils_abri" },
			{
				at = 0.8,
				apres = true,
				texte = "ouv_nils_merci",
				hold = 4,
				style = "replique",
				qui = "ouv_nom_nils",
			},
			{ at = 3.4, apres = true, effet = "eclats_fin" },
		},
	},
	{ -- 2:50
		id = "ombre",
		genre = "film",
		duree = 15,
		camera = {
			plan(0, p("etal", 16, 8, -14), p("etal", 0, 3, 0), 60, "easeInOut"),
			plan(3.9, p("etal", 15, 6, -13), p("etal", -14, 60, 26), 66, "easeOut"),
			plan(4, p("etal", 40, 14, -110), p("etal", 0, 190, 40), 78, "easeInOut", true),
			plan(9.9, p("etal", 34, 11, -96), p("etal", 0, 60, 20), 74, "easeOut"),
			plan(10, p("etal", 12, 6, -17), p("etal", 0, 16, 4), 70, "easeInOut", true),
			plan(15, p("etal", 9, 5.5, -13), p("etal", 0, 11, 2), 62, "easeOut"),
		},
		reperes = {
			{ at = 0, son = "ouverture.souffle_grave" },
			{ at = 0, effet = "ombre", sur = 4 },
			{ at = 0.5, effet = "foule_regarde" },
			{ at = 4, effet = "chute", sur = 10.4 },
			{ at = 5, son = "ouverture.chute" },
			{ at = 7, effet = "secousse", sur = 7, vif = true },
		},
	},
	{ -- 3:05
		id = "arret",
		genre = "fige",
		duree = 15,
		reperes = {
			{ at = 0, effet = "temps_arrete" },
			{ at = 0, son = "ouverture.silence" },
			{ at = 1.5, indice = "regarder" },
			{ at = 3, effet = "eclat_vient", sur = 10 },
			{ at = 12.6, son = "ouverture.battement" },
			{ at = 13, effet = "eclat_paume", sur = 0.8 },
		},
	},
	{ -- 3:20
		id = "paume",
		genre = "fige",
		duree = 10,
		but = { genre = "tenir", secondes = 1.4 },
		min = 5,
		suite = 1.2,
		grace = 12,
		reperes = {
			{ at = 0.2, son = "ouverture.murmure" },
			{ at = 0.2, texte = "ouv_pas_toi", hold = 7, style = "or" },
			{ at = 3.4, indice = "fermer" },
			{ at = 0, apres = true, effet = "marque" },
			{ at = 0, apres = true, son = "ouverture.marque" },
		},
	},
	{ -- 3:30
		id = "frappe",
		genre = "scene",
		duree = 10,
		but = { genre = "frapper" },
		min = 1.5,
		suite = 0.7,
		grace = 8,
		reperes = {
			{ at = 0, effet = "temps_repart" },
			{ at = 0, son = "ouverture.theme_eclate" },
			{ at = 0.4, indice = "frapper" },
			{ at = 0, apres = true, effet = "coup" },
			{ at = 0, apres = true, son = "ouverture.coup" },
			{ at = 0, apres = true, effet = "secousse", sur = 0.6, vif = true },
		},
	},
	{ -- 3:40
		id = "rejet",
		genre = "film",
		duree = 10,
		camera = {
			plan(0, p("etal", -30, 20, -64), p("etal", 30, 44, 60), 74, "easeInOut"),
			plan(5.4, p("etal", -22, 26, -50), p("colline", 0, 34, 0), 64, "easeOut"),
			-- La main, de près : elle se referme en touchant le sol.
			plan(
				5.5,
				p("colline", -238, 34, -150),
				p("colline", -180, 14, -86),
				58,
				"easeInOut",
				true
			),
			plan(10, p("colline", -230, 28, -142), p("colline", -180, 14, -86), 48, "easeOut"),
		},
		reperes = {
			{ at = 0, effet = "rejete", sur = 3.4 },
			{ at = 3.4, son = "ouverture.impact", lieu = "colline" },
			{ at = 3.4, effet = "poussiere", sur = 4 },
			{ at = 3.4, effet = "secousse", sur = 1.4, vif = true },
			{ at = 7, effet = "main_fermee", sur = 1.2 },
			{ at = 7, son = "ouverture.pierre", lieu = "colline" },
			{ at = 9, effet = "silence" },
		},
	},
	{ -- 3:50
		id = "compte",
		genre = "jeu",
		duree = 15,
		reperes = {
			{ at = 0, effet = "points_or", sur = 9 },
			{ at = 1.5, son = "ouverture.points" },
			{ at = 3, texte = "ouv_compte", hold = 11, style = "compte" },
			{ at = 11, heure = 21.4, sur = 6 },
		},
	},
	{ -- 4:05
		id = "titre",
		genre = "jeu",
		duree = 10,
		reperes = {
			{ at = 0.4, texte = "ouv_titre", hold = 7, style = "titre" },
			{ at = 0.8, son = "ouverture.cloche_fin", lieu = "clocher" },
			{ at = 7.4, effet = "tomber_noir", sur = 1.8 },
		},
	},
	{ -- 4:15
		id = "matin",
		genre = "scene",
		duree = 20,
		place = "devant_forge",
		but = { genre = "toucher" },
		min = 11,
		suite = 1.5,
		grace = 15,
		reperes = {
			{ at = 0, heure = 7.4 },
			{ at = 0, effet = "matin" },
			{ at = 1.2, effet = "lever_noir", sur = 2.4 },
			{ at = 1.2, son = "ouverture.oiseaux" },
			{
				at = 3.2,
				texte = "ouv_haldren_main",
				hold = 5,
				style = "replique",
				qui = "ouv_nom_haldren",
			},
			{ at = 8.6, effet = "maitre_regarde" },
			{
				at = 8.8,
				texte = "ouv_haldren_debout",
				hold = 4.5,
				style = "replique",
				qui = "ouv_nom_haldren",
			},
			{ at = 11, indice = "lever" },
			{ at = 0, apres = true, effet = "debout" },
		},
	},
} :: { Temps }

-- Gestes montrés un instant, puis effacés : pictogramme et touche. Le même bouton sert au doigt.
OuvertureData.gestes = {
	marcher = { texte = "ouv_geste_marcher", bouton = false, touche = "WASD" },
	courir = { texte = "ouv_geste_courir", bouton = false, touche = "LeftControl" },
	regarder = { texte = "ouv_geste_regarder", bouton = false },
	esquiver = { texte = "ouv_geste_esquiver", bouton = true, action = "esquiver" },
	prendre = { texte = "ouv_geste_prendre", bouton = true, action = "agir" },
	lacher = { texte = "ouv_geste_lacher", bouton = true, action = "agir" },
	soulever = { texte = "ouv_geste_soulever", bouton = true, action = "agir", tenir = true },
	fermer = { texte = "ouv_geste_fermer", bouton = true, action = "agir", tenir = true },
	frapper = { texte = "ouv_geste_frapper", bouton = true, action = "frapper" },
	lever = { texte = "ouv_geste_lever", bouton = true, action = "agir" },
} :: {
	[string]: {
		texte: string,
		bouton: boolean,
		touche: string?,
		action: string?,
		tenir: boolean?,
	},
}
-- Durée d'affichage d'un geste qui n'est pas un bouton.
OuvertureData.gesteSecondes = 6

-- Foule : figurants copiés des habitants déjà chargés, chez le joueur seulement.
OuvertureData.foule = {
	parPalier = { tres_bas = 6, bas = 9, moyen = 16, haut = 26 } :: { [string]: number },
	-- Groupes de la fête, autour de lieux nommés : { lieu, dx, dz, part de la foule }.
	groupes = {
		{ "place", 6, -10, 0.3 },
		{ "place", -24, 12, 0.2 },
		{ "clocher", 14, 18, 0.2 },
		{ "lacher", -18, 10, 0.3 },
	} :: { { any } },
	rayon = 9,
	-- Direction de fuite quand le ciel tombe : vers les maisons du sud et de l'ouest.
	fuite = { { -300, 7100 }, { -150, 7165 }, { -80, 7120 }, { -120, 7040 } } :: { { number } },
	course = 19,
}

-- Lanternes du ciel : quelques vrais modèles, le reste en particules (dans le plafond de VfxRules).
OuvertureData.lanternes = {
	modeles = { tres_bas = 4, bas = 8, moyen = 14, haut = 24 } :: { [string]: number },
	particules = { tres_bas = 50, bas = 90, moyen = 160, haut = 260 } :: { [string]: number },
	montee = 3.2, -- studs par seconde
	vie = 16,
	couleur = { 255, 158, 84 }, -- flamme : orange, jamais l'or du ciel
}

-- Éclats qui tombent. Aucun ne blesse : on trébuche à peine.
OuvertureData.eclats = {
	parSeconde = { tres_bas = 1.2, bas = 2, moyen = 3.2, haut = 5 } :: { [string]: number },
	enVol = { tres_bas = 6, bas = 9, moyen = 14, haut = 24 } :: { [string]: number },
	hauteur = 170,
	chute = 1.5, -- durée d'une chute
	rayon = { 16, 90 }, -- distance au joueur
	devant = 15, -- l'éclat à esquiver tombe à tant de studs devant lui
	annonce = 1.1, -- secondes de marque au sol avant l'impact
	touche = 5,
	couleur = { 240, 190, 72 },
}
OuvertureData.esquive = { vitesse = 62, duree = 0.22, repos = 0.9 }

-- Le colosse : origine de son modèle couché, tête au nord. En l'air, face au sol, bras ouverts.
OuvertureData.colosse = {
	-- Pièces de terre et de mousse : elles restent sur la colline, il n'en tombe pas du ciel.
	sansPieces = { "Earth", "Moss" },
	-- Centre de la main droite dans le repère du modèle.
	main = { -179, 20.4, -84.5 },
	-- Arrêt : la main s'immobilise à tant de studs du joueur, à cette hauteur, corps penché de tant de degrés.
	mainDistance = 7,
	mainHauteur = 7.5,
	penche = 24,
	depart = 1500, -- hauteur de départ
	-- Si le modèle n'est pas chargé : silhouette de secours en blocs (centre et taille, repère du modèle).
	secours = {
		{ 0, 26, 40, 78, 34, 92 },
		{ 4, 34, -118, 40, 38, 48 },
		{ -118, 22, -58, 140, 26, 28 },
		{ 118, 22, -58, 140, 26, 28 },
		{ -30, 20, 130, 34, 30, 110 },
		{ 30, 22, 120, 34, 30, 100 },
	} :: { { number } },
	pierre = { 206, 192, 164 },
}

-- Lumières d'or qui s'allument dans la vallée, puis au loin.
OuvertureData.pointsOr = {
	parPalier = { tres_bas = 14, bas = 22, moyen = 34, haut = 48 } :: { [string]: number },
	total = 48,
	proche = 90,
	loin = 2600,
	graine = 12409,
}

-- Temps suspendu : tout devient gris, sauf l'or (dessiné par-dessus l'image, donc épargné).
OuvertureData.gris =
	{ saturation = -0.94, contraste = 0.08, teinte = { 226, 226, 232 }, sur = 0.35 }
-- Secousse de caméra : amplitude en studs. Absente en version calme.
OuvertureData.secousse = 0.55
-- Éclair d'or à l'écran : part de l'écran couverte au plus. Un seul, doux ; absent en version calme.
OuvertureData.eclair = 0.28

-- Côté client (logic/OuvertureScene).
OuvertureData.client = {
	dureeMax = 720, -- au-delà, la scène est abandonnée et tout est rendu au joueur
	erreursMax = 20, -- effets en panne tolérés avant d'abandonner
}

-- Touches des gestes à bouton : clavier, puis manette.
OuvertureData.touches = {
	agir = { "E", "ButtonX" },
	frapper = { "F", "ButtonR2" },
	esquiver = { "Q", "ButtonB" },
} :: { [string]: { string } }

-- Côté serveur.
OuvertureData.serveur = {
	-- Le joueur reste protégé tant que la scène dure ; au-delà, il redevient un joueur comme les autres.
	protectionMax = 720,
	protectionRayon = 700,
	-- Plus court : la scène n'a pas été jouée, la fin est refusée.
	finMin = 150,
	relance = 3, -- secondes avant que le client redemande le départ (profil pas encore chargé)
	relances = 40,
	-- Compteur partagé entre tous les serveurs (WorldStateService).
	domaine = "plaque",
	cle = "marques",
}

return OuvertureData
