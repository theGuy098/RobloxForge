--!strict
-- Quel meuble poser à côté de chaque repère de service (logic/MobilierServices, services/MobilierServicesService).
-- Les mesures recopient art/export/carte/mobilier_services/manifeste.json en axes Roblox (x à droite, y en haut,
-- avant du meuble vers +z), origine au sol au milieu du meuble. tests/MobilierServices.spec vérifie la recopie.

export type Modele = {
	emplace: { number }, -- encombrement au sol : { xMin, xMax, zMin, zMax }
	boites: { { number } }, -- collisions : { x, y, z, tailleX, tailleY, tailleZ, rotation Y en degrés }
	lumieres: { { number } }?, -- { x, y, z, portée, intensité, rouge, vert, bleu }
	teintes: { [string]: { [string]: { number } } }, -- "chaud", "froid" : pièce -> { r, v, b }
}

local MobilierServicesData = {}

-- Où les modèles sont rangés dans la place : ReplicatedStorage.<dossier>.<domaine>.<modèle>.
MobilierServicesData.dossier = "CarteVisuals"
MobilierServicesData.domaine = "mobilier_services"

-- Sorte de service : étiquette du repère (data/ServicesVilleData) et modèle. L'ordre donne la priorité de la place.
-- `sauf` : villes où le meuble est déjà dans le bâtiment posé.
MobilierServicesData.services = {
	{ sorte = "coffre", tag = "CoffreVille", modele = "coffre_de_ville" },
	{ sorte = "passeur", tag = "Passeur", modele = "poste_passeur" },
	{ sorte = "poste", tag = "PosteDeGarde", modele = "guerite_garde" },
	{ sorte = "tableau", tag = "TableauDesPrimes", modele = "tableau_primes" },
	{ sorte = "guichet", tag = "GuichetGuilde", modele = "guichet_guilde" },
	{ sorte = "cellule", tag = "CellulePrison", modele = "cellule_prison" },
	{ sorte = "sortie", tag = "SortieEgout", modele = "grille_egout" },
	{ sorte = "forge", tag = "Forge", modele = "enclume_forge", sauf = { val_daube = true } },
	-- Toujours en dernier : le comptoir se range à côté du coffre.
	{ sorte = "marche", tag = "MarcheVille", modele = "comptoir_marche" },
}

-- Écart (studs) entre le milieu du coffre et celui du comptoir, sur la droite du coffre ; élargi s'il le faut.
MobilierServicesData.ecartMarche = 10
-- Passage libre (studs) entre deux meubles, pour un personnage.
MobilierServicesData.passage = 4
-- Au-delà de cette distance (studs) d'une ville, le repère n'appartient à aucune.
MobilierServicesData.porteeVille = 4000

MobilierServicesData.teintesVilles = {
	selvent = "chaud",
	cantelame = "chaud",
	brasillon = "chaud",
	hautepine = "froid",
	vigile_sur_neige = "froid",
	dernier_feu = "froid",
} :: { [string]: string }

-- Point regardé par les meubles qui ne sont dans aucune ville. Sans `x`, le meuble garde son z et regarde l'axe.
MobilierServicesData.regards = {
	-- La Tour de la Guilde : ses deux points sont au sud de son centre, donc face au nord.
	tableau = { dx = 0, dz = -100 },
	guichet = { dx = 0, dz = -100 },
	-- Cellules : porte vers le couloir, au milieu de la cathédrale.
	cellule = { x = 9500 },
	sortie = { x = 9500 },
} :: { [string]: { x: number?, dx: number?, dz: number? } }

MobilierServicesData.modeles = {
	coffre_de_ville = {
		emplace = { -4, 4, -2.25, 2.1 },
		boites = {
			{ 0, 0.38, 0, 7.4, 0.76, 4.2, 0 },
			{ 0, 2.2, 0, 5.3, 3.2, 2.7, 0 },
			{ -3.25, 4.2, -1.45, 0.5, 7, 0.5, 0 },
			{ 3.25, 4.2, -1.45, 0.5, 7, 0.5, 0 },
		},
		teintes = {
			chaud = {
				Stone = { 239, 201, 153 },
				Wood = { 178, 108, 60 },
				Metal = { 246, 192, 109 },
				Cloth = { 59, 86, 122 },
			},
			froid = {
				Stone = { 172, 180, 184 },
				Wood = { 127, 94, 66 },
				Metal = { 246, 192, 109 },
				Cloth = { 52, 87, 156 },
			},
		},
	},
	comptoir_marche = {
		emplace = { -4.7, 4.7, -3.94, 2.42 },
		boites = {
			{ 0, 1.7, 0.1, 8.4, 3.4, 2.1, 0 },
			{ -4.05, 4, 1, 0.6, 8, 0.6, 0 },
			{ -4.05, 4.6, -1.8, 0.6, 9.2, 0.6, 0 },
			{ 4.05, 4, 1, 0.6, 8, 0.6, 0 },
			{ 4.05, 4.6, -1.8, 0.6, 9.2, 0.6, 0 },
		},
		teintes = {
			chaud = {
				Wood = { 205, 126, 70 },
				Metal = { 226, 178, 77 },
				Stone = { 216, 173, 123 },
				Cloth = { 240, 210, 155 },
				Paper = { 207, 201, 177 },
			},
			froid = {
				Wood = { 146, 110, 77 },
				Metal = { 226, 178, 77 },
				Stone = { 156, 155, 149 },
				Cloth = { 211, 214, 199 },
				Paper = { 207, 201, 177 },
			},
		},
	},
	poste_passeur = {
		emplace = { -5.05, 5.04, -2.25, 2.3 },
		boites = {
			{ 0, 4.8, -1, 0.8, 9.6, 0.8, 0 },
			{ -3.1, 1.5, -0.4, 3.6, 3, 0.5, 0 },
			{ 2.9, 0.22, 0.3, 3.4, 0.44, 2.5, 0 },
			{ 2.9, 1.2, 0.4, 2.7, 1.6, 1.5, 0 },
			{ -3.3, 0.38, 1.6, 2, 0.76, 1.4, 0 },
			{ -3.75, 1.1, 1.6, 1.1, 0.8, 1.3, 0 },
		},
		lumieres = {
			{ 2.05, 7.76, -0.64, 18, 1.1, 255, 190, 110 },
		},
		teintes = {
			chaud = {
				Wood = { 190, 119, 69 },
				Stone = { 229, 187, 137 },
				Metal = { 250, 200, 106 },
				Glow = { 238, 162, 76 },
				Cloth = { 207, 162, 115 },
				Paper = { 226, 218, 189 },
			},
			froid = {
				Wood = { 136, 104, 76 },
				Stone = { 165, 167, 165 },
				Metal = { 250, 200, 106 },
				Glow = { 238, 162, 76 },
				Cloth = { 182, 165, 148 },
				Paper = { 226, 218, 189 },
			},
		},
	},
	guerite_garde = {
		emplace = { -2.74, 3.65, -2.78, 2.68 },
		boites = {
			{ 0, 0.18, -0.05, 4.4, 0.36, 3.9, 0 },
			{ 0, 4, -1.5, 3.9, 7.3, 0.4, 0 },
			{ 2.9, 1.5, -0.2, 1.5, 3, 1.2, 0 },
			{ -1.75, 4, -0.05, 0.4, 7.3, 3.2, 0 },
			{ 1.75, 4, -0.05, 0.4, 7.3, 3.2, 0 },
		},
		lumieres = {
			{ 0, 6.64, 0.47, 18, 1.1, 255, 190, 110 },
		},
		teintes = {
			chaud = {
				Stone = { 213, 175, 129 },
				Wood = { 181, 106, 61 },
				Metal = { 224, 182, 188 },
				Cloth = { 208, 163, 111 },
				Paper = { 226, 214, 183 },
				Glow = { 231, 156, 73 },
			},
			froid = {
				Stone = { 154, 156, 155 },
				Wood = { 130, 93, 67 },
				Metal = { 224, 182, 188 },
				Cloth = { 183, 166, 142 },
				Paper = { 226, 214, 183 },
				Glow = { 231, 156, 73 },
			},
		},
	},
	tableau_primes = {
		emplace = { -4.14, 4.13, -1.66, 0.91 },
		boites = {
			{ 0, 4.2, 0, 7.6, 8.4, 0.8, 0 },
		},
		teintes = {
			chaud = {
				Wood = { 131, 77, 43 },
				Stone = { 203, 169, 126 },
				Metal = { 242, 198, 207 },
				Cloth = { 177, 57, 40 },
				Paper = { 218, 210, 183 },
			},
			froid = {
				Wood = { 94, 67, 48 },
				Stone = { 147, 151, 151 },
				Metal = { 242, 198, 207 },
				Cloth = { 156, 58, 51 },
				Paper = { 218, 210, 183 },
			},
		},
	},
	guichet_guilde = {
		emplace = { -4.3, 4.3, -2.53, 2.94 },
		boites = {
			{ 0, 0.2, -0.1, 7.6, 0.4, 3.6, 0 },
			{ 0, 2, 0.6, 7.4, 3.2, 2.2, 0 },
			{ -3.3, 4.2, -0.2, 0.9, 7.8, 3, 0 },
			{ 3.3, 4.2, -0.2, 0.9, 7.8, 3, 0 },
		},
		lumieres = {
			{ 0, 7.14, -0.03, 18, 1.1, 255, 190, 110 },
		},
		teintes = {
			chaud = {
				Stone = { 217, 181, 135 },
				Wood = { 192, 121, 70 },
				Cloth = { 226, 194, 143 },
				Metal = { 232, 182, 85 },
				Paper = { 235, 219, 186 },
				Glow = { 231, 156, 73 },
			},
			froid = {
				Stone = { 157, 162, 163 },
				Wood = { 137, 106, 77 },
				Cloth = { 199, 198, 183 },
				Metal = { 232, 182, 85 },
				Paper = { 235, 219, 186 },
				Glow = { 231, 156, 73 },
			},
		},
	},
	cellule_prison = {
		emplace = { -6.1, 6.1, -6.1, 9.66 },
		boites = {
			{ 0, 4.2, -5.5, 12, 8.4, 1, 0 },
			{ -5.5, 4.2, 0, 12, 8.4, 1, 90 },
			{ 5.5, 4.2, 0, 12, 8.4, 1, -90 },
			{ -3.6, 4, 5.5, 3.2, 7.8, 0.5, 0 },
			{ 3.6, 4, 5.5, 3.2, 7.8, 0.5, 0 },
			{ 1.75, 4, 7.67, 4, 7, 0.4, -100 },
			{ -3.6, 0.7, -1.6, 2.6, 0.7, 5.4, 0 },
			{ 3.3, 1.05, -3.2, 2.6, 1.4, 2.4, 0 },
			{ 0, 0.17, 0, 12, 0.35, 12, 0 },
		},
		teintes = {
			chaud = {
				Stone = { 238, 194, 147 },
				Metal = { 220, 175, 109 },
				Cloth = { 219, 190, 140 },
				Wood = { 183, 112, 62 },
			},
			froid = {
				Stone = { 172, 173, 177 },
				Metal = { 220, 175, 109 },
				Cloth = { 193, 194, 180 },
				Wood = { 130, 98, 68 },
			},
		},
	},
	grille_egout = {
		emplace = { -5.4, 5.4, -2.4, 3.55 },
		boites = {
			{ -3.9, 2.6, -0.8, 2.7, 5.2, 3.4, 0 },
			{ 3.9, 2.6, -0.8, 2.7, 5.2, 3.4, 0 },
			{ 0, 2.7, -2.1, 5.2, 5.4, 0.5, 0 },
			{ 0, 5.8, -0.8, 5.4, 1.2, 3.4, 0 },
		},
		teintes = {
			chaud = {
				Stone = { 242, 201, 151 },
				Water = { 96, 145, 155 },
				Metal = { 98, 97, 100 },
				Cloth = { 94, 113, 52 },
			},
			froid = {
				Stone = { 175, 180, 181 },
				Water = { 96, 145, 155 },
				Metal = { 98, 97, 100 },
				Cloth = { 83, 116, 67 },
			},
		},
	},
	enclume_forge = {
		emplace = { -2, 3.05, -1.46, 1.57 },
		boites = {
			{ 0, 0.75, 0, 2.6, 1.5, 2.6, 0 },
			{ 0, 2.4, 0, 2.6, 1.7, 1.2, 0 },
			{ 2.1, 3, 0, 1.5, 0.6, 0.7, 0 },
		},
		lumieres = {
			{ -0.3, 3.9, 0.6, 10, 0.7, 255, 130, 60 },
		},
		teintes = {
			chaud = {
				Wood = { 195, 119, 67 },
				Metal = { 103, 101, 104 },
				Glow = { 226, 99, 39 },
			},
			froid = {
				Wood = { 139, 104, 74 },
				Metal = { 103, 101, 104 },
				Glow = { 226, 99, 39 },
			},
		},
	},
} :: { [string]: Modele }

return MobilierServicesData
