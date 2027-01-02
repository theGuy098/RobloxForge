--!strict
-- La chambre de chaque joueur (drapeau `chambre`). Meubles, tailles et prix : data/HouseData (niveaux 1 à 4) ;
-- règles de pose : logic/HousePlan ; plan gardé dans le champ `house` du profil. Les chiffres propres à ce
-- fichier sont INVENTÉS.

local ChambreData = {}

-- LE réglage. 0 : la chambre est une pièce à part, loin sur le même serveur. Un identifiant de place : on y va
-- par un serveur privé (voir docs/reprise/branchement/chambre.md).
ChambreData.placeId = 0

-- Noms des niveaux de HouseData, dans l'ordre (clés de textes).
ChambreData.levels = { "petite_chambre", "grande_chambre", "maison", "grande_maison" }
ChambreData.gardenLevel = 3
ChambreData.maxItems = 40

-- La porte : devant l'auberge du Val d'Aube (PostesValDAubeData, lot « auberge »). `town` : le coffre ouvert de
-- la chambre est celui de cette ville.
ChambreData.door = { x = -316, y = 72, z = 7112, town = "val_daube" }
ChambreData.doorRange = 20

-- Zone isolée (placeId = 0) : une pièce par joueur présent, loin de tout (donjons et étages ailleurs).
ChambreData.base = { x = 90000, y = 300, z = -70000 }
ChambreData.slotSpacing = 200
ChambreData.slots = 100
ChambreData.wallHeight = 16

-- Donnés une seule fois, au carton, à la première visite : de quoi se reposer, ranger, manger et réparer.
ChambreData.starter = { lit = 1, coffre = 1, table = 1, forge_etabli = 1 }

-- Couleurs au choix, gratuites : { sol, murs } en RVB.
ChambreData.styles = {
	{ id = "bois", floor = { 122, 86, 56 }, wall = { 214, 198, 168 } },
	{ id = "pierre", floor = { 112, 112, 116 }, wall = { 176, 170, 160 } },
	{ id = "nuit", floor = { 70, 54, 48 }, wall = { 84, 96, 128 } },
	{ id = "sylve", floor = { 96, 76, 52 }, wall = { 150, 168, 128 } },
}

-- Jardin (à partir de la maison) : une cueillette par jour (UTC), modeste.
ChambreData.garden = { material = "herbe_pale", count = 3 }
-- Plaques au plus sur le mur des trophées.
ChambreData.maxPlaques = 24

-- Invité arrivé avant le propriétaire dans la seconde place : renvoyé après ce délai (s).
ChambreData.guestWaitSeconds = 60
-- Durée de vie d'une réservation notée (s).
ChambreData.combatSeconds = 10

-- Drapeau `chambreActivites` -------------------------------------------------------------------------------------

-- Les 17 meubles modelés pour la chambre (art/blender/carte/modeles_systemes.py) : CarteVisuals.meubles_chambre.<id>.
ChambreData.models = {} :: { [string]: { folder: string, name: string } }
for _, id in
	{
		"atelier_tannerie",
		"atelier_alchimie",
		"atelier_couture",
		"mannequin_armure",
		"etagere_armes",
		"ratelier",
		"porte_bouclier",
		"lit_baldaquin",
		"bibliotheque",
		"tapis_fourrure",
		"chandelier",
		"plante",
		"vitrail",
		"horloge",
		"trophee_boss",
		"trophee_monstre",
		"blason",
	}
do
	ChambreData.models[id] = { folder = "meubles_chambre", name = id }
end

-- Ce qu'on fait avec un meuble posé, en plus du repos, du coffre, du repas, de la forge et des ateliers.
ChambreData.activities = {
	horloge = "musique",
	bibliotheque = "souvenirs",
	mannequin_armure = "equipement",
	etagere_armes = "equipement",
	ratelier = "equipement",
	porte_bouclier = "equipement",
	trophee_boss = "trophees",
	trophee_monstre = "trophees",
	blason = "trophees",
} :: { [string]: string }
-- Jardin en pot : même cueillette (et même compte d'une fois par jour) que le bac de la maison.
ChambreData.pots = { plante = true, jardiniere = true } :: { [string]: boolean }

-- Droits d'un invité : 1 regarder, 2 utiliser, 3 aménager (poser et ranger les meubles du carton, couleurs).
ChambreData.defaultRight = 1
-- Mots de bienvenue au choix (textes chambre_mot_1..n) : pas de texte libre.
ChambreData.words = 6
-- Droits et notes gardés au plus dans le profil.
ChambreData.maxFriends = 50

return ChambreData
