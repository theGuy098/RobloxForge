--!strict
-- Étage de guilde à la Tour (PD §17.3, drapeau `etageGuilde`). Meubles, coûts et règles de pose : data/HouseData et
-- logic/HousePlan. Le plan ne donne ni prix d'étage, ni droits, ni limites : choix les plus simples, à valider.

local EtageData = {}

-- Taille de l'étage : le plus grand niveau de HouseData (28 × 28 cases, 56 × 56 studs).
EtageData.tier = 3
-- Meubles posés au plus (téléphone).
EtageData.maxItems = 40

-- Droits par rang de guilde. `buy` dépense le coffre de la guilde.
EtageData.rights =
	{
		chef = { place = true, remove = true, buy = true, invite = true },
		officier = { place = true, remove = true, buy = true, invite = true },
		membre = { place = true, remove = false, buy = false, invite = false },
		recrue = { place = false, remove = false, buy = false, invite = false },
	} :: { [string]: { place: boolean, remove: boolean, buy: boolean, invite: boolean } }

-- Coin des guildes, au rez-de-chaussée : l'ascenseur de la Tour, au pied de la Tour (ServicesVilleData.tour). La Tour n'est pas posée : point inventé.
EtageData.elevator = { x = -3800, y = 51.3, z = -5368 }
EtageData.elevatorRange = 25

-- Les étages sont des pièces fermées loin du continent et des donjons (-70000), une par guilde présente.
EtageData.base = { x = 70000, y = 300, z = 70000 }
EtageData.slotSpacing = 200
-- Zones par rangée (le long de x) ; la suivante commence plus loin en z. Le nombre de guildes n'est pas limité.
EtageData.slots = 60
EtageData.wallHeight = 18

-- Période (s) de relecture des étages ouverts : exclusion, dissolution, meubles posés par un autre serveur.
EtageData.sweepSeconds = 10
-- Après un coup reçu, on reste « en combat » ce temps (s).
EtageData.combatSeconds = 10

-- Repères fixes de l'étage, en cases : rien ne se pose dessus. `tag` : étiquette qu'un service pourra lire.
-- Marchent sans rien ajouter : « Forge » (ForgeService) et « TableRepas » (RepasService). Les deux autres
-- n'ont pas encore de service.
EtageData.fixtures = {
	{
		id = "atelier",
		x = 2,
		z = 0,
		w = 4,
		d = 3,
		yaw = 0,
		folder = "mobilier_services",
		name = "etabli_artisan",
		tag = "Forge",
	},
	{
		id = "porte_boss",
		x = 10,
		z = 0,
		w = 8,
		d = 3,
		yaw = 0,
		folder = "mobilier",
		name = "porte_ville",
		tag = "PorteBossGuilde",
	},
	{
		id = "tableau_projets",
		x = 0,
		z = 11,
		w = 2,
		d = 5,
		yaw = math.pi / 2,
		folder = "mobilier_ville",
		name = "panneau_affichage",
		tag = "TableauDesProjets",
	},
	{
		id = "grande_table",
		x = 11,
		z = 12,
		w = 6,
		d = 3,
		yaw = 0,
		folder = "meubles_villes",
		name = "table_basse_plateau",
		tag = "TableRepas",
	},
}

-- Seuls ces meubles sont proposés : ceux qui ont un modèle au dépôt, art/export/carte/<dossier>/<nom>.glb.
-- En jeu : ReplicatedStorage.CarteVisuals.<dossier>.<nom> ; absent (à importer), une boîte prend sa place.
EtageData.models = {
	forge_etabli = { folder = "mobilier_services", name = "etabli_artisan" },
	forge_enclume = { folder = "mobilier_services", name = "enclume_forge" },
	forge_fourneau = { folder = "meubles_villes", name = "poele_fonte" },
	coffre = { folder = "meubles_villes", name = "coffre_ferre" },
	coffre_grand = { folder = "meubles_villes", name = "coffre_peint" },
	armoire = { folder = "meubles_villes", name = "armoire_chene" },
	tonneau = { folder = "mobilier", name = "tonneau" },
	caisse = { folder = "mobilier", name = "caisse" },
	rayonnage = { folder = "meubles_villes", name = "etagere_marchandises" },
	lit = { folder = "meubles_villes", name = "lit_bois" },
	table = { folder = "meubles_villes", name = "table_ronde" },
	chaise = { folder = "meubles_villes", name = "chaise_bois" },
	banc = { folder = "mobilier", name = "banc_bois" },
	tapis = { folder = "meubles_villes", name = "tapis_tisse" },
	lampe = { folder = "mobilier", name = "lanterne_murale" },
	jardiniere = { folder = "mobilier", name = "jardiniere" },
} :: { [string]: { folder: string, name: string } }

return EtageData
