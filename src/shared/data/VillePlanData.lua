--!strict
-- Données d'urbanisme du monde local : une ville et deux villages, tracés par src/shared/logic/VillePlan.lua.
-- Les tracés maîtres (rues principales, places, parcs) sont dessinés à la main d'après le relief et les chemins
-- existants ; le reste (rues secondaires, îlots, parcelles, champs) est calculé. Coordonnées monde, en studs.
-- `fixes` : décor conservé à sa place. `points` : postes et rondes qui doivent rester libres et accessibles.
-- Mesures et choix des lieux : docs/urbanisme.md.

export type Point = { x: number, z: number }
export type Voie = { nom: string, rang: number, boucle: boolean?, points: { Point } }
export type Cercle = { nom: string, x: number, z: number, r: number, pave: boolean? } -- pave : petite place
-- Parvis carré au bout d'un grand axe : le portail ou la façade se pose sur son bord arrière (+Z local), tourné vers
-- la ville (-Z local). Il mène à un lieu séparé, trop grand pour cette carte.
export type Parvis = { nom: string, x: number, z: number, cote: number, yaw: number }
export type Fixe = { nom: string, x: number, z: number, w: number, d: number, yaw: number }
export type Quartier = {
	id: string,
	x: number,
	z: number,
	styles: { string }, -- styles du catalogue acceptés ; vide : tous
	ecart: number, -- studs ajoutés autour d'un bâtiment isolé
	isole: number, -- réticence aux bâtiments isolés, en ville (0 : bienvenus)
	maille: { number }, -- longueur et profondeur visées des îlots, studs
	retrait: number, -- studs entre la chaussée et la façade
}
export type Lieu = {
	id: string,
	genre: string, -- "ville" ou "village"
	graine: string,
	centre: Point,
	rayon: number, -- demi-axe est-ouest
	aplati: number, -- demi-axe nord-sud divisé par `rayon`
	contour: { number }, -- amplitude des ondes 2 et 3 du contour (0 : cercle)
	place: Cercle,
	enceinte: { x: number, z: number, r: number, demi: number }?, -- demi : demi-bande gardée libre
	familles: { [string]: number }, -- familles du catalogue utilisées (1 : oui)
	exclus: { string }, -- styles écartés, étrangers au lieu
	largeurs: { number }, -- largeur des rues de rang 1, 2 et 3
	voies: { Voie },
	parcs: { Cercle },
	parvis: { Parvis },
	quartiers: { Quartier },
	fixes: { Fixe },
	points: { Point },
	camps: { Cercle }, -- camps de monstres à contourner
	frontDense: number, -- part de l'écart entre maisons gardée le long des rues principales
	champs: number, -- nombre visé de parcelles cultivées
	moulins: number,
	granges: number,
	batiments: { number }, -- fourchette attendue, contrôlée par les tests
	doublon: number, -- distance minimale entre deux exemplaires du même modèle, studs
}

local function pts(...: number): { Point }
	local valeurs = { ... }
	local sortie = {}
	for i = 1, #valeurs, 2 do
		table.insert(sortie, { x = valeurs[i], z = valeurs[i + 1] })
	end
	return sortie
end

local function cercle(x: number, z: number, r: number, n: number): { Point }
	local sortie = {}
	for i = 0, n - 1 do
		local a = i / n * 2 * math.pi
		table.insert(sortie, { x = x + r * math.cos(a), z = z + r * math.sin(a) })
	end
	return sortie
end

-- stylua: ignore start
local lieux: { Lieu } = {
	{
		id = "brechemoulin",
		genre = "ville",
		graine = "brechemoulin-7",
		centre = { x = 262, z = -645 },
		rayon = 440,
		aplati = 0.93,
		contour = { 0.03, 0.05 },
		place = { nom = "Place des Enclumes", x = 430, z = -712, r = 42 },
		-- L'enceinte actuelle (rayon 122) est repoussée à 156 : la vieille ville gagne un second anneau de maisons.
		enceinte = { x = 430, z = -720, r = 156, demi = 7 },
		familles = { ville = 1 },
		exclus = {},
		largeurs = { 20, 15, 10 },
		voies = {
			-- Arrivée d'Anse par la route existante.
			{ nom = "Grande Rue", rang = 1, points = pts(80, -286, 104, -336, 150, -408, 200, -482, 262, -552, 322, -602, 357, -632, 394, -668, 430, -712) },
			{ nom = "Rue du Nord", rang = 1, points = pts(430, -712, 418, -770, 399, -838, 392, -900, 366, -950, 354, -998) },
			{ nom = "Rue du Fleuve", rang = 1, points = pts(430, -712, 490, -726, 551, -736, 610, -752, 662, -742, 706, -756) },
			{ nom = "Rue du Moulin", rang = 1, points = pts(430, -712, 480, -672, 522, -616, 548, -560, 600, -510, 628, -448) },
			{ nom = "Chaussée du Sud", rang = 1, points = pts(430, -712, 436, -650, 428, -570, 440, -500, 416, -430, 424, -350, 408, -286) },
			-- Départ vers la plaine ouest, où attend l'emplacement A de 640 x 640.
			{ nom = "Rue de l'Ouest", rang = 1, points = pts(430, -712, 372, -752, 312, -764, 246, -752, 170, -770, 96, -752, 10, -738, -84, -742, -142, -712) },
			{ nom = "Rue des Marchands", rang = 1, points = pts(262, -552, 204, -566, 140, -600, 66, -610, -10, -642, -90, -640, -170, -618) },
			{ nom = "Rue Haute", rang = 1, points = pts(170, -770, 158, -836, 120, -892, 130, -958, 176, -1006) },
			{ nom = "Boulevard des Remparts", rang = 2, boucle = true, points = cercle(430, -720, 171, 18) },
			{ nom = "Rue des Lices", rang = 3, boucle = true, points = cercle(430, -720, 96, 14) },
			{ nom = "Cours du Midi", rang = 2, points = pts(104, -336, 190, -330, 290, -346, 424, -350, 520, -362, 590, -404, 628, -448) },
			{ nom = "Cours du Couchant", rang = 2, points = pts(104, -336, 28, -360, -44, -420, -98, -500, -122, -590, -124, -680, -112, -760, -60, -822, 14, -858) },
			-- Cours extérieur : relie les faubourgs entre eux et évite les impasses en étoile.
			{ nom = "Cours des Tilleuls", rang = 2, points = pts(488, -440, 400, -424, 300, -420, 214, -434, 124, -462, 40, -520, -14, -606, -34, -690, -26, -770, 14, -858, 84, -924, 160, -968, 270, -984, 380, -972, 470, -988) },
		},
		parvis = {
			{ nom = "Parvis du Nord", x = 354, z = -1062, cote = 120, yaw = 180 }, -- adossé à la montagne
			{ nom = "Parvis du Couchant", x = -205, z = -708, cote = 120, yaw = -90 },
			{ nom = "Parvis du Midi", x = 406, z = -222, cote = 120, yaw = 0 },
		},
		parcs = {
			{ nom = "Grand Parc", x = 152, z = -682, r = 38 },
			{ nom = "Clos du Cuivre", x = 309, z = -521, r = 38 }, -- gisements de cuivre existants
			{ nom = "Parc des Hauteurs", x = 256, z = -884, r = 34 },
			{ nom = "Jardin du Fleuve", x = 560, z = -912, r = 30 },
			-- Une petite place au coeur de chaque quartier hors les murs.
			{ nom = "Place des Halles", x = 140, z = -600, r = 25, pave = true },
			{ nom = "Place Haute", x = 124, z = -892, r = 24, pave = true },
			{ nom = "Place des Fondeurs", x = 600, z = -510, r = 24, pave = true },
		},
		-- Quatre quartiers ; un quartier peut avoir plusieurs centres. Le premier est tout l'intérieur de l'enceinte.
		quartiers = {
			{ id = "vieille ville", x = 430, z = -720, styles = { "colombage" }, ecart = 0.6, isole = 6, maille = { 91, 147 }, retrait = 2.5 },
			{ id = "quartier des marchands", x = 180, z = -540, styles = { "marchand" }, ecart = 0.6, isole = 6, maille = { 99, 185 }, retrait = 2.5 },
			{ id = "quartier des marchands", x = 60, z = -400, styles = { "marchand" }, ecart = 1.5, isole = 6, maille = { 99, 185 }, retrait = 2.5 },
			{ id = "quartier des marchands", x = -90, z = -620, styles = { "marchand" }, ecart = 2, isole = 6, maille = { 101, 185 }, retrait = 2.5 },
			{ id = "quartier haut", x = 160, z = -870, styles = { "noble" }, ecart = 3, isole = 1.5, maille = { 103, 185 }, retrait = 4 },
			{ id = "quartier haut", x = 420, z = -960, styles = { "noble" }, ecart = 3, isole = 1.5, maille = { 103, 185 }, retrait = 4 },
			{ id = "quartier haut", x = -60, z = -790, styles = { "noble" }, ecart = 4, isole = 1.5, maille = { 106, 185 }, retrait = 4 },
			{ id = "quartier des forges", x = 640, z = -740, styles = { "forge" }, ecart = 1.5, isole = 6, maille = { 99, 185 }, retrait = 2.5 },
			{ id = "quartier des forges", x = 500, z = -440, styles = { "forge" }, ecart = 0.6, isole = 6, maille = { 99, 185 }, retrait = 2.5 },
			{ id = "quartier des forges", x = 400, z = -300, styles = { "forge" }, ecart = 2, isole = 6, maille = { 99, 185 }, retrait = 2.5 },
		},
		fixes = {
			{ nom = "GuildeDesEnclumes", x = 392, z = -712, w = 29, d = 20, yaw = 90 },
			{ nom = "PosteForge", x = 427, z = -708, w = 16, d = 12, yaw = 0 },
			{ nom = "PosteForge", x = 422, z = -730, w = 16, d = 12, yaw = 0 },
			{ nom = "PosteAtelier", x = 452, z = -720, w = 6, d = 3, yaw = 90 },
			{ nom = "Etal", x = 449, z = -693, w = 9, d = 6, yaw = 45 },
			{ nom = "Moulin", x = 600, z = -640, w = 18, d = 18, yaw = 0 },
		},
		points = pts(418, -694, 421.5, -694, 449, -686.5, 366, -650, 390, -662, 366, -647.5, 390, -659.5, 584, -652, 460, -670, 463.5, -670, 407, -736, 587.5, -652, 500, -705, 500, -713, 415, -690, 424, -702, 400, -675),
		frontDense = 0.35,
		camps = { { nom = "epouvantail", x = -100, z = -896, r = 50 } },
		champs = 30,
		moulins = 0,
		granges = 0,
		batiments = { 200, 480 },
		doublon = 70,
	},
	{
		id = "anse_aux_mouettes",
		genre = "village",
		graine = "anse-5",
		centre = { x = -40, z = 272 },
		rayon = 202,
		aplati = 1,
		contour = { 0.1, 0.07 },
		place = { nom = "Place de la Fontaine", x = 2, z = 252, r = 38 },
		familles = { village = 1, campagne = 1 },
		exclus = { "chalet", "ermitage", "port" }, -- montagne, forêt, et le style propre à Mareval
		largeurs = { 14, 11, 8 },
		voies = {
			{ nom = "Chemin de Mareval", rang = 1, points = pts(-240, 414, -180, 380, -112, 338, -60, 286, 2, 252) },
			{ nom = "Route de Brèchemoulin", rang = 1, points = pts(2, 252, 22, 190, 34, 130, 48, 62) },
			{ nom = "Descente à la grève", rang = 1, points = pts(2, 252, 6, 300, 0, 356, 20, 410, 12, 478) },
			{ nom = "Sentier des Gélatins", rang = 2, points = pts(2, 252, 60, 246, 112, 258, 158, 232) },
			{ nom = "Rue des Filets", rang = 2, points = pts(2, 252, -58, 232, -118, 240, -178, 212, -236, 216) },
		},
		parvis = {},
		parcs = {
			{ nom = "Pré communal", x = -112, z = 286, r = 24 },
			{ nom = "Verger des Mouettes", x = 82, z = 330, r = 24 },
		},
		quartiers = {
			{ id = "bourg", x = 0, z = 252, styles = {}, ecart = 1.5, isole = 0, maille = { 132, 105 }, retrait = 2.5 },
			{ id = "hameau ouest", x = -150, z = 270, styles = {}, ecart = 3.5, isole = 0, maille = { 132, 110 }, retrait = 5 },
			{ id = "bas du village", x = 0, z = 400, styles = {}, ecart = 3, isole = 0, maille = { 127, 108 }, retrait = 4 },
			{ id = "haut du village", x = -20, z = 130, styles = {}, ecart = 3, isole = 0, maille = { 127, 108 }, retrait = 4 },
		},
		fixes = {
			{ nom = "MaisonDeGuilde", x = -52, z = 196, w = 27, d = 19, yaw = -50 },
			{ nom = "Etal", x = 27, z = 244, w = 9, d = 6, yaw = 90 },
			{ nom = "PosteForge", x = -22, z = 266, w = 16, d = 12, yaw = -90 },
			{ nom = "PosteAtelier", x = 22, z = 272, w = 6, d = 3, yaw = 90 },
		},
		points = pts(-2, 232, 3, 274.5, 6, 274.5, 21, 244, -4, 238, -4, 262, -1.5, 238, -1.5, 262, 14, 230, 18.5, 228, -11, 303.5, -8, 303.5, -12, 247, -4, 203, 30, 276, 30, 286, 34, 236, 27, 322, -34, 213, 30, 244, -22, 273, -10, 235),
		frontDense = 0.35,
		camps = { { nom = "gelatin", x = 230, z = 200, r = 55 } },
		champs = 46,
		moulins = 2,
		granges = 5,
		batiments = { 85, 120 },
		doublon = 90,
	},
	{
		id = "port_de_mareval",
		genre = "village",
		graine = "mareval-5",
		centre = { x = -604, z = 570 },
		rayon = 196,
		aplati = 1,
		contour = { 0.09, 0.08 },
		place = { nom = "Place des Passeurs", x = -626, z = 636, r = 32 },
		familles = { village = 1, campagne = 1 },
		exclus = { "chalet", "ermitage", "plaine" }, -- montagne, forêt, et le style propre à Anse
		largeurs = { 14, 11, 8 },
		voies = {
			{ nom = "Rue du Quai", rang = 1, points = pts(-626, 636, -632, 690, -634, 732, -640, 772) },
			{ nom = "Route d'Anse", rang = 1, points = pts(-626, 636, -562, 612, -500, 568, -420, 520, -372, 492) },
			{ nom = "Montée des Moulins", rang = 1, points = pts(-626, 636, -652, 570, -636, 500, -650, 430, -628, 350) },
			{ nom = "Chemin du Phare", rang = 2, points = pts(-790, 668, -742, 660, -690, 682, -632, 690, -570, 684, -512, 660, -444, 662) },
			{ nom = "Rue des Saumures", rang = 2, points = pts(-626, 636, -680, 616, -738, 590, -806, 580) },
		},
		parvis = {},
		parcs = {
			{ nom = "Verger du Vent", x = -560, z = 520, r = 26 },
			{ nom = "Terrasse du Phare", x = -728, z = 692, r = 18 },
		},
		quartiers = {
			{ id = "port", x = -620, z = 660, styles = {}, ecart = 1.5, isole = 0, maille = { 113, 91 }, retrait = 2.5 },
			{ id = "coteau", x = -660, z = 480, styles = {}, ecart = 3.5, isole = 0, maille = { 138, 103 }, retrait = 4 },
			{ id = "hameau est", x = -500, z = 560, styles = {}, ecart = 4, isole = 0, maille = { 143, 103 }, retrait = 5 },
		},
		fixes = {
			{ nom = "Librairie", x = -592, z = 628, w = 21, d = 18, yaw = 60 },
			{ nom = "Etal", x = -645, z = 629, w = 9, d = 6, yaw = -60 },
			{ nom = "Phare", x = -728, z = 690, w = 14, d = 14, yaw = 0 },
		},
		points = pts(-645, 621.5, -630, 700, -630, 726, -627.5, 700, -627.5, 726, -629, 614, -665, 705, -661.5, 705, -630, 664, -598, 640, -636, 730, -636, 752, -606, 636, -647, 630, -575, 675),
		frontDense = 0.35,
		camps = { { nom = "mouette", x = -620, z = 250, r = 50 } },
		champs = 40,
		moulins = 3,
		granges = 5,
		batiments = { 80, 120 },
		doublon = 90,
	},
}
-- stylua: ignore end

return {
	lieux = lieux,
}
