--!strict
-- Rangs de la Tour de la Guilde, maison des aventuriers (plan §8.1). À ne pas confondre avec les guildes de joueurs
-- (logic/Guild), qui ont leurs propres rangs.
-- Un rang n'ajoute ni force ni argent : il ouvre des étages et des usages. Trois demandes, jamais liées au seul combat :
--   merites : 1 par tranche de 5 minutes d'un contrat rendu, plus 1 par entraide et par rumeur éclaircie ;
--   vies : nombre de vies (chasse, escorte, récolte, artisanat, exploration) où l'on a rendu au moins 3 contrats.
--          Trois suffisent jusqu'en haut : on peut finir Or sans jamais lever une arme ;
--   niveau : niveau du personnage.

export type Rang = {
	id: string,
	merites: number,
	vies: number,
	niveau: number,
	etages: { number },
	-- Ce que le rang ouvre : clés de textes `rang_ouvre_<clé>`.
	ouvre: { string },
	-- Insigne porté sur la poitrine : couleur du métal et nombre de branches, lisible sans la couleur.
	couleur: { number },
	branches: number,
}

local RangsData = {}

RangsData.contratsParVie = 3

RangsData.rangs = {
	{
		id = "bois",
		merites = 0,
		vies = 0,
		niveau = 1,
		etages = { 0, 1, 8 },
		ouvre = { "contrats", "taverne", "dortoirs" },
		couleur = { 139, 100, 62 },
		branches = 3,
	},
	{
		id = "fer",
		merites = 12,
		vies = 1,
		niveau = 8,
		etages = { 2 },
		ouvre = { "boutique", "forge", "parrain" },
		couleur = { 120, 124, 130 },
		branches = 4,
	},
	{
		id = "bronze",
		merites = 40,
		vies = 2,
		niveau = 18,
		etages = { 3, 4 },
		ouvre = { "arene", "alchimie" },
		couleur = { 166, 110, 62 },
		branches = 5,
	},
	{
		id = "argent",
		merites = 100,
		vies = 3,
		niveau = 32,
		etages = { 5, 7 },
		ouvre = { "cartes", "bains" },
		couleur = { 196, 200, 206 },
		branches = 6,
	},
	{
		id = "ivoire",
		merites = 210,
		vies = 3,
		niveau = 55,
		etages = { 6, 9 },
		ouvre = { "guerre", "serments" },
		couleur = { 236, 226, 204 },
		branches = 7,
	},
	{
		id = "azur",
		merites = 400,
		vies = 3,
		niveau = 85,
		etages = { 10, 11 },
		ouvre = { "banque", "galerie" },
		couleur = { 70, 128, 190 },
		branches = 8,
	},
	{
		id = "or",
		merites = 700,
		vies = 3,
		niveau = 120,
		etages = { 12 },
		ouvre = { "griffons" },
		couleur = { 190, 150, 70 },
		branches = 9,
	},
} :: { Rang }

-- Entraide : un ancien accompagne un nouveau dans un contrat. Les deux y gagnent, avec un plafond par jour.
RangsData.entraide = {
	nouveauNiveauMax = 20, -- un nouveau : rang Bois et niveau 20 au plus
	ancienRangMin = 2, -- un ancien : Fer ou plus
	ecartNiveau = 8, -- et au moins 8 niveaux de plus
	bonusNouveau = 0.1, -- expérience du contrat
	-- L'ancien touche l'expérience à son propre niveau (et non à celui du contrat), réduite de cette part.
	partAncien = 0.8,
	merites = 1,
	parJour = 3,
}

return RangsData
