--!strict
-- Factions des villes, dites « bannières » pour ne pas les confondre avec les trois factions de l'histoire
-- (FactionsData). Drapeau `factionsVilles`. TOUS LES CHIFFRES, NOMS, DEVISES ET VISAGES SONT INVENTÉS : à valider.
-- Lu par tout le monde : rien de l'histoire ici.

export type Texte = { fr: string, en: string }
export type Banniere = {
	nom: Texte,
	devise: Texte,
	couleur: { number },
	-- La personne qui représente la bannière.
	visage: { nom: string, titre: Texte },
}
export type Level = { wealth: number, power: number, stipend: number }

local Data = {}

Data.storeName = "FactionsVilles"
Data.boardName = "BanniereMerite"

-- Capitale, grand village et villes. Les deux villages et le camp de Dernier-Feu n'ont pas de bannière.
Data.order = {
	"aureval",
	"val_daube",
	"hautepine",
	"port_de_mareval",
	"croquevase",
	"selvent",
	"cantelame",
	"vigile_sur_neige",
	"feuillancre",
	"cruxmont",
	"brasillon",
}

local function banniere(
	fr: string,
	en: string,
	deviseFr: string,
	deviseEn: string,
	couleur: { number },
	visage: string,
	titreFr: string,
	titreEn: string
): Banniere
	return {
		nom = { fr = fr, en = en },
		devise = { fr = deviseFr, en = deviseEn },
		couleur = couleur,
		visage = { nom = visage, titre = { fr = titreFr, en = titreEn } },
	}
end

Data.byId = {
	aureval = banniere(
		"La Couronne du Marché",
		"The Market Crown",
		"Toutes les routes mènent chez nous.",
		"Every road leads to us.",
		{ 201, 162, 58 },
		"Orsolle",
		"Doyenne du Grand Marché",
		"Elder of the Great Market"
	),
	val_daube = banniere(
		"La Gerbe de l'Aube",
		"The Dawn Sheaf",
		"Levés les premiers.",
		"First to rise.",
		{ 224, 148, 70 },
		"Bertil",
		"Gardien de la halle",
		"Keeper of the hall"
	),
	hautepine = banniere(
		"La Cognée Verte",
		"The Green Axe",
		"Couper juste, replanter.",
		"Cut fair, plant again.",
		{ 62, 122, 74 },
		"Maud",
		"Maîtresse des bois",
		"Mistress of the woods"
	),
	port_de_mareval = banniere(
		"La Voile Bleue",
		"The Blue Sail",
		"La marée n'attend pas.",
		"The tide waits for no one.",
		{ 45, 105, 160 },
		"Yannick",
		"Crieur de la criée",
		"Auctioneer of the fish market"
	),
	croquevase = banniere(
		"La Grenouille d'Étain",
		"The Pewter Frog",
		"Les pieds dans l'eau, la tête froide.",
		"Wet feet, cool heads.",
		{ 110, 128, 80 },
		"Nérine",
		"Herboriste de la levée",
		"Herbalist of the dyke"
	),
	selvent = banniere(
		"La Corne d'Ocre",
		"The Ochre Horn",
		"On s'entend de loin.",
		"Heard from afar.",
		{ 190, 100, 55 },
		"Ilario",
		"Sonneur de corne",
		"Horn blower"
	),
	cantelame = banniere(
		"La Lentille Claire",
		"The Clear Lens",
		"Voir loin sous le soleil.",
		"See far under the sun.",
		{ 70, 170, 175 },
		"Samra",
		"Polisseuse du souk",
		"Polisher of the souk"
	),
	vigile_sur_neige = banniere(
		"La Flamme Blanche",
		"The White Flame",
		"Personne ne reste dehors.",
		"No one stays out in the cold.",
		{ 205, 220, 235 },
		"Aldis",
		"Hôte de la halle",
		"Host of the hall"
	),
	feuillancre = banniere(
		"La Plume d'Encre",
		"The Ink Quill",
		"Tout s'écrit, rien ne se perd.",
		"All is written, nothing is lost.",
		{ 95, 72, 140 },
		"Célestin",
		"Maître des encres",
		"Master of inks"
	),
	cruxmont = banniere(
		"La Corde Rouge",
		"The Red Rope",
		"Encordés, on monte.",
		"Roped together, we climb.",
		{ 165, 55, 55 },
		"Perrine",
		"Première de cordée",
		"Lead climber"
	),
	brasillon = banniere(
		"Le Soufflet de Braise",
		"The Ember Bellows",
		"Le feu se partage.",
		"Fire is shared.",
		{ 215, 85, 35 },
		"Gaspard",
		"Doyen des fondeurs",
		"Elder of the smelters"
	),
} :: { [string]: Banniere }

-- Niveaux de l'étage : richesse ET puissance demandées, et la solde du jour d'un membre (écus).
Data.levels = {
	{ wealth = 0, power = 0, stipend = 5 },
	{ wealth = 5000, power = 2000, stipend = 10 },
	{ wealth = 25000, power = 10000, stipend = 15 },
	{ wealth = 100000, power = 40000, stipend = 20 },
	{ wealth = 400000, power = 150000, stipend = 30 },
} :: { Level }

-- Richesse : écus du trésor + ce poids par matériau donné.
Data.materialValue = 5

-- Points par acte (noms de GameEvents). La récolte compte la quantité.
Data.acts = {
	resourceGathered = 1,
	monsterKilled = 2,
	bossKilled = 30,
	questCompleted = 10,
	deliveryDone = 10,
	itemCrafted = 3,
	weaponForged = 5,
} :: { [string]: number }
-- Puissance (et mérite) gagnée par les actes : au plus par joueur et par jour.
Data.powerPerDay = 200
-- Mérite gagné par les dons : un point par tranche d'écus ou par matériau, au plus par jour.
Data.ecusPerMerit = 10
Data.donationMeritPerDay = 200

-- Rangs par mérite. Le dernier est limité : il faut aussi être dans les `seats` premiers.
Data.ranks = {
	{ id = "nouveau", merit = 0 },
	{ id = "compagnon", merit = 100 },
	{ id = "pilier", merit = 600 },
	{ id = "notable", merit = 2500 },
	{ id = "conseil", merit = 2500, seats = 5 },
}
Data.topShown = 10
Data.topSearched = 100

-- Après un départ : jours avant de rejoindre une autre bannière. Le mérite quitté est perdu.
Data.leaveDays = 7

-- Dons proposés par la page.
Data.ecuGifts = { 100, 500, 2000 }
Data.materialGift = 10
Data.maxGiftEcus = 100000
Data.maxGiftQuantity = 999

-- La porte de la bannière : à la halle de la ville (repère du coffre, ServicesVilleData), décalée (studs).
Data.doorOffset = { x = -8, y = 1, z = 0 }
Data.doorRange = 20
-- Les étages : pièces fermées, une par bannière. Guildes : z >= 70000 ; donjons : x et z = -70000.
Data.base = { x = 70000, y = 300, z = 40000 }
Data.spacing = 200
Data.roomSize = 56
Data.wallHeight = 18

Data.flushSeconds = 60
Data.cacheSeconds = 60

return Data
