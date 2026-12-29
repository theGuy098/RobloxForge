--!strict
-- La forge en cinq gestes (plan directeur §15.4) : choisir, chauffer, frapper, tremper, finir.
-- Règle d'équilibre : une lame a toujours 50 points, répartis en cinq qualités. Un choix DÉPLACE des points, il n'en
-- donne ni n'en retire : aucune suite de choix n'en bat une autre partout (tests/ForgeGestes.spec.lua le vérifie).
-- Les feux que le joueur n'a pas encore appris n'existent que sur le serveur (services/ForgeFeux) : rien ici ne
-- dévoile la suite de l'histoire.

local ForgeGestesData = {}

-- Un mouvement de points : qualité -> points (la somme fait zéro).
export type Points = { [string]: number }
export type Choix = { id: string, code: string, points: Points }
export type Rubrique = { id: string, etape: string, choix: { Choix }? }
export type Mode = { id: string, forge: number, vitesse: number }

ForgeGestesData.qualites = { "tranchant", "durete", "souplesse", "poids", "eclat" }
ForgeGestesData.BASE = 10 -- points de chaque qualité avant tout choix
ForgeGestesData.MAX = 20
ForgeGestesData.TOTAL = 50

ForgeGestesData.etapes = { "choisir", "chauffer", "frapper", "tremper", "finir" }

-- Ce que vaut UN point au-dessus (ou au-dessous) de 10. L'équilibre de ces valeurs est mesuré par simulation.
ForgeGestesData.effets = {
	-- Chance de coup critique en plus : le tranchant sert contre un ennemi seul (un seul critique par coup).
	critique = 0.026, -- par point de tranchant
	-- Dégâts de chaque coup, sur tous les ennemis touchés.
	degats = 0.01, -- par point de dureté
	-- Usure en moins quand le porteur tombe.
	usure = 0.06, -- par point de souplesse
	-- Recul en plus infligé par les coups qui repoussent.
	recul = 0.035, -- par point de poids
	-- Étourdissement en plus du coup final : un métal poli éblouit. Et l'objet se vend mieux.
	eblouir = 0.02, -- par point d'éclat
	vente = 0.02, -- par point d'éclat
}

-- Armes que les cinq gestes savent faire. Les arcs, arbalètes et bâtons gardent l'ancien chemin (ForgeService).
ForgeGestesData.armes = { "epees", "haches", "lances", "dagues", "masses", "fleaux" }

-- La qualité (guide §7.2), de 40 à 100 pour un objet forgé : la main de l'artisan et la justesse de quatre gestes.
-- Elle ne touche pas aux cinq qualités en points : elle multiplie la puissance (logic/ItemStats).
-- Chaque geste a une réponse juste d'après ce qui est sur l'enclume ; chaque choix est juste pour une matière au moins.
ForgeGestesData.qualite = {
	base = 40,
	geste = 12, -- par geste juste (quatre gestes)
	main = 12, -- au plus, avec le niveau de forge
	niveauxParPoint = 4, -- niveaux de forge pour un point de main
	-- rubrique jugée -> ce qu'on regarde (place d'une matière : sa nature ; rubrique : son choix) -> réponse juste
	accords = {
		chauffe = {
			selon = "metal",
			juste = {
				franc = "sombre",
				froid = "sombre",
				vif = "vif",
				clair = "blanc",
				doux = "blanc",
			},
		},
		frappe = {
			selon = "coeur",
			juste = { metal = "plier", pierre = "plier", os = "etirer", bois = "torsader" },
		},
		plongee = { selon = "chauffe", juste = { sombre = "coup", vif = "fil", blanc = "lente" } },
		finition = {
			selon = "manche",
			juste = { metal = "polir", bois = "graver", os = "graver", cuir = "gainer" },
		},
	} :: { [string]: { selon: string, juste: { [string]: string } } },
}

-- Matières de l'arme : quantité prise dans le sac et familles acceptées (MaterialData.family).
ForgeGestesData.matieres = {
	metal = { quantite = 3, familles = { minerai = "metal", metal = "metal" } },
	coeur = {
		quantite = 2,
		familles = {
			minerai = "metal",
			metal = "metal",
			bois = "bois",
			planche = "bois",
			bois_enchante = "bois",
			os = "os",
			griffe = "os",
			gemme = "pierre",
			essence = "pierre",
			pierre = "pierre",
		},
	},
	manche = {
		quantite = 1,
		familles = {
			minerai = "metal",
			metal = "metal",
			bois = "bois",
			planche = "bois",
			bois_enchante = "bois",
			cuir = "cuir",
			fourrure = "cuir",
			tissu = "cuir",
			os = "os",
			griffe = "os",
		},
	},
} :: { [string]: { quantite: number, familles: { [string]: string } } }

-- Nature du métal, d'après l'élément de la matière (MaterialStats).
ForgeGestesData.natureParElement = {
	terre = "franc",
	feu = "vif",
	sang = "vif",
	foudre = "vif",
	lumiere = "clair",
	arcane = "clair",
	eau = "doux",
	nature = "doux",
	vent = "doux",
	givre = "froid",
	ombre = "froid",
	poison = "froid",
} :: { [string]: string }

-- Points déplacés par chaque matière, selon la place qu'elle occupe. `code` : une lettre, gardée sur l'objet.
ForgeGestesData.natures = {
	metal = {
		{ id = "franc", code = "a", points = { poids = 1, eclat = -1 } },
		{ id = "vif", code = "b", points = { tranchant = 1, souplesse = -1 } },
		{ id = "clair", code = "c", points = { eclat = 1, poids = -1 } },
		{ id = "doux", code = "d", points = { souplesse = 1, durete = -1 } },
		{ id = "froid", code = "e", points = { durete = 1, eclat = -1 } },
	},
	coeur = {
		{ id = "metal", code = "a", points = { poids = 1, souplesse = -1 } },
		{ id = "bois", code = "b", points = { souplesse = 1, poids = -1 } },
		{ id = "os", code = "c", points = { tranchant = 1, souplesse = -1 } },
		{ id = "pierre", code = "d", points = { eclat = 1, durete = -1 } },
	},
	manche = {
		{ id = "metal", code = "a", points = { poids = 1, tranchant = -1 } },
		{ id = "bois", code = "b", points = { tranchant = 1, poids = -1 } },
		{ id = "cuir", code = "c", points = { souplesse = 1, eclat = -1 } },
		{ id = "os", code = "d", points = { eclat = 1, souplesse = -1 } },
	},
} :: { [string]: { Choix } }

-- Les décisions, dans l'ordre. Une rubrique sans `choix` se remplit d'après le sac ou les feux appris.
ForgeGestesData.rubriques = {
	{ id = "arme", etape = "choisir" },
	{ id = "metal", etape = "choisir" },
	{ id = "coeur", etape = "choisir" },
	{ id = "manche", etape = "choisir" },
	{
		id = "chauffe",
		etape = "chauffer",
		choix = {
			{ id = "sombre", code = "a", points = { durete = 1, tranchant = -1 } },
			{ id = "vif", code = "b", points = { tranchant = 1, eclat = -1 } },
			{ id = "blanc", code = "c", points = { souplesse = 1, durete = -1 } },
		} :: { Choix },
	},
	{
		id = "frappe",
		etape = "frapper",
		choix = {
			{
				id = "plier",
				code = "a",
				points = { durete = 1, poids = 1, tranchant = -1, eclat = -1 },
			},
			{ id = "etirer", code = "b", points = { tranchant = 2, durete = -1, poids = -1 } },
			{
				id = "torsader",
				code = "c",
				points = { souplesse = 1, eclat = 1, durete = -1, poids = -1 },
			},
		} :: { Choix },
	},
	{ id = "feu", etape = "tremper" },
	{
		id = "plongee",
		etape = "tremper",
		choix = {
			{ id = "coup", code = "a", points = { durete = 1, souplesse = -1 } },
			{ id = "fil", code = "b", points = { tranchant = 1, durete = -1 } },
			{ id = "lente", code = "c", points = { souplesse = 1, tranchant = -1 } },
		} :: { Choix },
	},
	{
		id = "finition",
		etape = "finir",
		choix = {
			{ id = "polir", code = "a", points = { tranchant = 1, poids = -1 } },
			{ id = "graver", code = "b", points = { eclat = 2, tranchant = -1, durete = -1 } },
			{ id = "gainer", code = "c", points = { souplesse = 1, eclat = -1 } },
		} :: { Choix },
	},
} :: { Rubrique }

-- Le premier feu : tout le monde le connaît (Haldren l'enseigne).
ForgeGestesData.premierFeu =
	{ id = "eau", code = "a", points = { durete = 1, souplesse = -1 } } :: Choix

-- Durée de chaque geste en version complète (s). Le temps passé à choisir s'y ajoute.
ForgeGestesData.gestes = {
	choisir = 4,
	chauffer = 8,
	frapper = 9,
	tremper = 6,
	finir = 7,
} :: { [string]: number }
-- Temps de décision observé attendu, par rubrique qui offre vraiment un choix (s) : sert au calcul des durées.
ForgeGestesData.DECISION = 4.5
-- Temps pour lire et prendre un nom proposé (s).
ForgeGestesData.NOMMER = 7

-- La main s'affermit : gestes complets pour l'apprenti, écourtés ensuite. `forge` : niveau de forge minimal.
ForgeGestesData.modes = {
	{ id = "apprenti", forge = 0, vitesse = 1 },
	{ id = "compagnon", forge = 5, vitesse = 1.8 },
	{ id = "maitre", forge = 30, vitesse = 3.5 },
} :: { Mode }
-- Le serveur refuse un geste plus court que cette part de sa durée (latence et version sans mouvement comprises).
ForgeGestesData.PART_MINIMALE = 0.35

-- Couleur du métal selon sa chaleur (0 froid à 1 blanc), du gris au blanc : ce que le forgeron regarde.
ForgeGestesData.couleurs = {
	{ t = 0, rgb = { 118, 122, 130 }, lueur = 0 },
	{ t = 0.3, rgb = { 120, 34, 26 }, lueur = 0.2 },
	{ t = 0.6, rgb = { 226, 78, 30 }, lueur = 0.65 },
	{ t = 0.8, rgb = { 255, 150, 72 }, lueur = 0.85 },
	{ t = 1, rgb = { 255, 238, 206 }, lueur = 1 },
}
ForgeGestesData.chaleurs = { sombre = 0.34, vif = 0.66, blanc = 1 } :: { [string]: number }

-- Particules : nombre par bouffée et vie (s). Le total vivant reste sous 40, loin des 150 permises en qualité basse.
ForgeGestesData.particules = {
	etincelles = { nombre = 12, vie = 0.5, intervalle = 0.9 },
	braises = { nombre = 3, vie = 1.1, intervalle = 0.5 },
	vapeur = { nombre = 5, vie = 1.4, intervalle = 0.35 },
	poussiere = { nombre = 3, vie = 0.7, intervalle = 0.4 },
}

-- Évènements sonores (territoire `sons`) : SfxController.custom(nom) ne joue rien tant que le son n'est pas déposé.
ForgeGestesData.sons = {
	choisir = "forge.matiere_posee",
	chauffer = "forge.soufflet",
	frapper = "forge.marteau",
	tremper = "forge.trempe",
	finir = "forge.polissage",
	terminee = "forge.lame_nommee",
} :: { [string]: string }

-- Noms proposés, par qualité dominante : textes fixes du jeu, donc sans filtre ; une clé par nom (textes/Forge).
ForgeGestesData.noms = {
	tranchant = { "forge5_nom_tranchant_1", "forge5_nom_tranchant_2" },
	durete = { "forge5_nom_durete_1", "forge5_nom_durete_2" },
	souplesse = { "forge5_nom_souplesse_1", "forge5_nom_souplesse_2" },
	poids = { "forge5_nom_poids_1", "forge5_nom_poids_2" },
	eclat = { "forge5_nom_eclat_1", "forge5_nom_eclat_2" },
	toujours = { "forge5_nom_simple_1" },
} :: { [string]: { string } }
-- Règle de Roblox pour un texte vu par les autres : un envoi par minute et par joueur.
ForgeGestesData.DELAI_NOM = 60
ForgeGestesData.NOM_MAX = 24 -- caractères

return ForgeGestesData
