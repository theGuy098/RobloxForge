--!strict
-- Où les services attendent le joueur, ville par ville (studs ; x vers l'est, z vers le sud ; y : sol). Données
-- seulement ; logic/ServicesVille en tire les repères, services/ServicesVilleService les pose au démarrage.
-- `source` dit d'où vient chaque ville. « inventé » : aucun plan ne nomme ce point, position à revoir dans Studio.
-- Hauteurs : relief de la ville écrit par son agent quand il existe (art/export/envoi), sinon data/carte.
-- Coffre de Cantelame et de Croquevase, passeur de Hautépine et de Dernier-Feu : écartés de quelques studs du plan,
-- pour que leur meuble (et le comptoir du marché) ne traverse pas un bâtiment ; poste de l'Anse écarté du comptoir
-- (tests/MobilierServices.spec).

local CoffresData = require("./CoffresData")
local PasseursData = require("./PasseursData")

export type Point = { number } -- { x, y, z }
export type Ville = { coffre: Point, passeur: Point, poste: Point, source: string }

local ServicesVilleData = {}

ServicesVilleData.villes = {
	aureval = {
		coffre = { -690, 120.3, -490 },
		passeur = { -748, 85.8, 1444 },
		poste = { -776, 85.4, 1438 },
		source = "tools/carte/villes/aureval_donnees : Grand Marché (coffre), place des Arrivants ; décalages inventés",
	},
	val_daube = {
		coffre = { -136, 64.7, 7040 },
		passeur = { -224, 69.5, 7142 },
		poste = { -262, 68.5, 7062 },
		source = "plan_val_daube.json : halle, arrivée du passeur ; poste de garde inventé (aucun bâtiment de garde)",
	},
	brechemoulin = {
		coffre = { -2972, 74.7, 5120 },
		passeur = { -2956, 72.5, 5022 },
		poste = { -2893, 69.6, 5051 },
		source = "poses_brechemoulin.txt : halle au grain, maison des veilleurs ; passeur près de la charretière",
	},
	hautepine = {
		coffre = { -1096.4, 40.5, -10768.5 },
		passeur = { -1104, 40.5, -10616 },
		poste = { -1204, 41.1, -10353.3 },
		source = "docs/plans_villes/hautepine : halle aux bois, passeuse, forestier de garde",
	},
	port_de_mareval = {
		coffre = { -27682, 5, 1040 },
		passeur = { -27887.2, 5, 1280.1 },
		poste = { -27470, 59, 1064 },
		source = "mareval_plan.json : criée (coffre), quai du trois-mâts, poste de garde",
	},
	anse_aux_mouettes = {
		coffre = { -25312, 3.3, 11968 },
		passeur = { -25526.7, 3.4, 11975.8 },
		poste = { -25326, 3.2, 11947 },
		source = "cote_plan_anse.py : place et jetée ; coffre et poste inventés (aucun bâtiment prévu)",
	},
	croquevase = {
		coffre = { 17614, 18.4, 16726 },
		passeur = { 17702.6, 18.9, 16461.5 },
		poste = { 17277.8, 29.0, 16516.5 },
		source = "docs/plans_villes/croquevase : halle aux remèdes, passeuse, garde de la levée",
	},
	selvent = {
		coffre = { -14892.8, 29.5, 11867 },
		passeur = { -15251.7, 23.7, 11955.1 },
		poste = { -14998.6, 48.3, 11308.5 },
		source = "docs/plans_villes/selvent : marché sous la voile, arrivée du passeur, sonneur de corne",
	},
	cantelame = {
		coffre = { -1539, 39, 20415 },
		passeur = { -1310.8, 36, 20098.3 },
		poste = { -1668.5, 38.3, 20216.5 },
		source = "docs/plans_villes/cantelame : souk des lentilles, arrivée du passeur, garde du péage",
	},
	vigile_sur_neige = {
		coffre = { 5966, 83.7, -21790 },
		passeur = { 5745, 76.5, -21570 },
		poste = { 5852, 102.6, -21948 },
		source = "nord_plan.py : parcelles réservées à la halle et à l'écurie, poste des veilleurs",
	},
	feuillancre = {
		-- La halle est prévue sur un plancher à 52 studs, pas encore bâti : repères au sol.
		coffre = { 24785.2, 11.8, -8281.1 },
		passeur = { 24913.4, 12.3, -7788.1 },
		poste = { 25067.3, 11.2, -8090 },
		source = "docs/plans_villes/feuillancre : halle aux encres, arrivée du passeur, guetteur",
	},
	cruxmont = {
		coffre = { 16724, 402.3, -4838 },
		passeur = { 16680, 403.7, -4826 },
		poste = { 16700, 403, -4878 },
		source = "inventé autour du centre de la carte : aucun plan de Cruxmont",
	},
	brasillon = {
		coffre = { 13752, 612, 8431 },
		passeur = { 13765, 612, 8271 },
		poste = { 13808, 608.2, 8270 },
		source = "braise_plan.py : halle aux enclumes, réserves de l'écurie du passeur et du poste de garde",
	},
	dernier_feu = {
		coffre = { -9602.8, 81.2, -9185.2 },
		passeur = { -9543, 78.8, -8880 },
		poste = { -9576.8, 82.7, -9272.2 },
		source = "docs/plans_villes/dernier_feu : étal des reliques, passeur, guetteuse",
	},
} :: { [string]: Ville }

-- Tour de la Guilde (CrimeData.boardSpot). La tour n'est pas posée : les deux points sont inventés, au sud du centre.
ServicesVilleData.tour = {
	tableau = { -3790, 51.6, -5356 },
	guichet = { -3812, 51.3, -5356 },
	-- Comptoir de la Guilde au Val d'Aube, sur la place près de la halle : la Tour est à 12 000 studs du départ.
	relais = { -178, 66.4, 7068 },
}

-- Prison : plan d'art/blender/batiments/cathedrale.py posé sur le centre de la cathédrale (9500, -16500), façade
-- supposée sans rotation. La cathédrale n'est pas posée : les cellules sont à plat au sol (le plan les met 112 studs
-- dessous). Des pièces étiquetées posées avec le bâtiment gagnent sur ces repères.
local CX, SOL, CZ = 9500, 2000, -16500
local cellules: { [string]: Point } = {}
-- y du plan Blender = -z du jeu.
local function cellule(nom: string, bx: number, by: number)
	cellules[nom] = { CX + bx, SOL, CZ - by }
end
for n = 0, 11 do
	cellule("Cellule O" .. (n + 1), -52, 140 - 40 * n)
	cellule("Cellule E" .. (n + 1), 52, 140 - 40 * n)
end
for n = 0, 5 do
	cellule("Isolement O" .. (n + 1), -133, -340 - 40 * n)
end
for n = 0, 3 do
	cellule("Isolement E" .. (n + 1), 133, -420 - 40 * n)
end
ServicesVilleData.cellules = cellules
-- Au bout du tronçon d'égout du plan, à l'est.
ServicesVilleData.sortie = { CX + 440, SOL, CZ + 360 } :: Point

-- Sorte de repère : étiquette cherchée par le service, et drapeau qui le fait poser.
ServicesVilleData.sortes = {
	coffre = { tag = CoffresData.tag, drapeau = "coffres" },
	passeur = { tag = PasseursData.tag, drapeau = "passeurs" },
	poste = { tag = "PosteDeGarde", drapeau = "crime" },
	tableau = { tag = "TableauDesPrimes", drapeau = "crime" },
	cellule = { tag = "CellulePrison", drapeau = "prison" },
	sortie = { tag = "SortieEgout", drapeau = "prison" },
	guichet = { tag = "GuichetGuilde", drapeau = "guilde" },
}

-- Le marché n'a pas de drapeau : MarketService pose son guichet près du coffre (décalage en studs).
ServicesVilleData.marche = { tag = "MarcheVille", dx = 6, dz = 0 }

-- Le sol trouvé à la pose n'est pris que s'il est à moins de cet écart (studs) du sol attendu : ni toit ni feuillage.
ServicesVilleData.toleranceSol = 12
-- Une pièce déjà étiquetée par le décor à moins de cette distance (studs) rend le repère inutile.
ServicesVilleData.porteeDejaPose = 300

return ServicesVilleData
