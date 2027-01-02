--!strict
-- La vie des fêtes : décor sur la place, ambiance, moment commun, tenues du marchand. Chiffres inventés, à régler.
-- Décor : modèles du dépôt rangés dans ReplicatedStorage.CarteVisuals.<domaine>.<nom> ; absents, une forme simple de
-- même taille prend leur place. Placé autour du repère de la halle de chaque ville (ServicesVilleData : coffre).

export type Piece = { string | number } -- { "domaine/nom", dx, dz, rotation (degrés) }
export type Tenue = { id: string, fete: string, forme: string, couleur: { number }, prix: number? }

local FetesVieData = {}

-- Le décor d'une ville n'est posé que si un joueur est à moins de `pose` studs, retiré au-delà de `retire`.
FetesVieData.pose = 700
FetesVieData.retire = 900
FetesVieData.momentDuree = 600 -- s
FetesVieData.momentPresence = 60 -- s à rester près de la table ou du feu
FetesVieData.momentEcus = 40
FetesVieData.momentRayon = 30
FetesVieData.chasseBase = 8
FetesVieData.chasseParJoueur = 4
FetesVieData.courseRayon = 50
FetesVieData.courseBalises = 5

-- Tailles des formes de remplacement : { largeur, hauteur, profondeur, r, v, b }.
FetesVieData.tailles = {
	["val_daube_village/table_fete"] = { 14, 3, 5, 133, 94, 60 },
	["val_daube_village/banc_fete"] = { 7, 2, 2, 133, 94, 60 },
	["val_daube_village/guirlande_24"] = { 24, 0.4, 0.4, 232, 190, 96 },
	["val_daube_village/etal_lanternes"] = { 11, 7, 7, 150, 72, 60 },
	["val_daube_village/etal_fruits_village"] = { 13, 7, 8, 120, 140, 70 },
	["val_daube_village/etal_soupe"] = { 12, 7, 7, 120, 90, 70 },
	["val_daube_village/lanterne_posee_allumee"] = { 2, 4, 2, 255, 205, 120 },
	["mobilier/brasero"] = { 6, 5, 6, 90, 70, 60 },
	["mobilier/tonneaux_pile"] = { 12, 4, 9, 120, 84, 50 },
	["val_daube_champs/bottes_foin"] = { 9, 4, 9, 212, 176, 90 },
	["val_daube_champs/meule_conique"] = { 11, 14, 11, 212, 176, 90 },
	["coniferes/sapin_neige_petit"] = { 5, 20, 5, 190, 215, 215 },
	["ruines_bataille/palissade_brisee"] = { 20, 8, 3, 100, 80, 55 },
	["aride/tente_toile_a"] = { 16, 7, 12, 190, 165, 120 },
} :: { [string]: { number } }

-- Communs aux six fêtes : l'étal du marchand, deux guirlandes, deux lanternes.
local function avec(propres: { Piece }): { Piece }
	local pieces: { Piece } = {
		{ "val_daube_village/etal_lanternes", -22, 0, 90 },
		{ "val_daube_village/guirlande_24", 0, -24, 0 },
		{ "val_daube_village/guirlande_24", 0, 24, 0 },
		{ "val_daube_village/lanterne_posee_allumee", -14, -14, 0 },
		{ "val_daube_village/lanterne_posee_allumee", 14, 14, 0 },
	}
	for _, piece in propres do
		table.insert(pieces, piece)
	end
	return pieces
end

FetesVieData.fetes = {
	fete_moisson_aureval = {
		decor = avec({
			{ "val_daube_village/table_fete", 12, 0, 90 },
			{ "val_daube_village/banc_fete", 18, 0, 90 },
			{ "val_daube_champs/bottes_foin", 0, -18, 20 },
			{ "val_daube_champs/meule_conique", 20, -18, 0 },
			{ "val_daube_village/etal_fruits_village", 0, 20, 180 },
		}),
		particules = { couleur = { 240, 200, 90 }, vitesse = 1, chute = true },
		moment = { genre = "banquet", heures = { 12, 19 } },
	},
	nuit_des_cendres = {
		decor = avec({
			{ "mobilier/brasero", 0, 0, 0 },
			{ "mobilier/brasero", 18, -10, 0 },
			{ "val_daube_village/banc_fete", 0, 9, 0 },
			{ "val_daube_village/banc_fete", 0, -9, 0 },
		}),
		particules = { couleur = { 255, 140, 70 }, vitesse = 3, chute = false },
		moment = { genre = "feu", heures = { 18, 21 } },
	},
	invasion_gobeline = {
		decor = avec({
			{ "ruines_bataille/palissade_brisee", 0, -30, 0 },
			{ "aride/tente_toile_a", 22, 8, 90 },
			{ "mobilier/brasero", 12, -8, 0 },
		}),
		particules = { couleur = { 120, 220, 110 }, vitesse = 2, chute = false },
		moment = { genre = "chasse", heures = { 13, 20 } },
	},
	marche_des_brumes = {
		decor = avec({
			{ "val_daube_village/etal_soupe", 0, 20, 180 },
			{ "val_daube_village/etal_fruits_village", 20, 0, 270 },
			{ "mobilier/tonneaux_pile", 12, -18, 0 },
		}),
		particules = { couleur = { 190, 195, 205 }, vitesse = 0.5, chute = true },
		moment = { genre = "course", heures = { 17, 20 } },
	},
	solstice_de_glace = {
		decor = avec({
			{ "coniferes/sapin_neige_petit", 20, -18, 0 },
			{ "coniferes/sapin_neige_petit", 20, 18, 45 },
			{ "mobilier/brasero", 0, 0, 0 },
			{ "val_daube_village/table_fete", 14, 0, 90 },
		}),
		particules = { couleur = { 235, 245, 255 }, vitesse = 1.5, chute = true },
		moment = { genre = "feu", heures = { 16, 20 } },
	},
	grande_chasse = {
		decor = avec({
			{ "aride/tente_toile_a", 22, 8, 90 },
			{ "aride/tente_toile_a", 22, -14, 90 },
			{ "mobilier/brasero", 8, 0, 0 },
			{ "mobilier/tonneaux_pile", 0, -18, 0 },
		}),
		particules = { couleur = { 220, 170, 90 }, vitesse = 1, chute = false },
		moment = { genre = "chasse", heures = { 14, 19 } },
	},
}

-- Tenues : sans prix, on la reçoit en finissant toutes les activités de la fête (cosmétiques de SeasonEventData) ;
-- avec prix, le marchand la vend pendant la fête. Apparence seulement : aucune puissance, aucun hasard.
FetesVieData.tenues = {
	{
		id = "chapeau_de_paille",
		fete = "fete_moisson_aureval",
		forme = "chapeau",
		couleur = { 214, 180, 90 },
	},
	{ id = "cape_de_cendre", fete = "nuit_des_cendres", forme = "cape", couleur = { 90, 86, 82 } },
	{
		id = "casque_de_gobelin_trophee",
		fete = "invasion_gobeline",
		forme = "casque",
		couleur = { 110, 150, 70 },
	},
	{
		id = "lanterne_de_brume",
		fete = "marche_des_brumes",
		forme = "lanterne",
		couleur = { 185, 215, 225 },
	},
	{
		id = "manteau_de_givre",
		fete = "solstice_de_glace",
		forme = "cape",
		couleur = { 190, 222, 240 },
	},
	{
		id = "arc_de_la_grande_chasse",
		fete = "grande_chasse",
		forme = "arc",
		couleur = { 150, 100, 55 },
	},
	{
		id = "echarpe_moisson",
		fete = "fete_moisson_aureval",
		forme = "echarpe",
		couleur = { 190, 110, 45 },
		prix = 120,
	},
	{
		id = "chapeau_epis",
		fete = "fete_moisson_aureval",
		forme = "chapeau",
		couleur = { 150, 90, 45 },
		prix = 180,
	},
	{
		id = "echarpe_braise",
		fete = "nuit_des_cendres",
		forme = "echarpe",
		couleur = { 205, 80, 40 },
		prix = 120,
	},
	{
		id = "lanterne_braise",
		fete = "nuit_des_cendres",
		forme = "lanterne",
		couleur = { 255, 140, 60 },
		prix = 180,
	},
	{
		id = "echarpe_mousse",
		fete = "invasion_gobeline",
		forme = "echarpe",
		couleur = { 80, 125, 60 },
		prix = 120,
	},
	{
		id = "cape_mousse",
		fete = "invasion_gobeline",
		forme = "cape",
		couleur = { 60, 100, 55 },
		prix = 180,
	},
	{
		id = "echarpe_brume",
		fete = "marche_des_brumes",
		forme = "echarpe",
		couleur = { 150, 160, 180 },
		prix = 120,
	},
	{
		id = "chapeau_gris",
		fete = "marche_des_brumes",
		forme = "chapeau",
		couleur = { 105, 105, 120 },
		prix = 180,
	},
	{
		id = "echarpe_givre",
		fete = "solstice_de_glace",
		forme = "echarpe",
		couleur = { 120, 185, 230 },
		prix = 120,
	},
	{
		id = "chapeau_givre",
		fete = "solstice_de_glace",
		forme = "chapeau",
		couleur = { 225, 240, 250 },
		prix = 180,
	},
	{
		id = "echarpe_chasse",
		fete = "grande_chasse",
		forme = "echarpe",
		couleur = { 120, 40, 40 },
		prix = 120,
	},
	{
		id = "cape_chasse",
		fete = "grande_chasse",
		forme = "cape",
		couleur = { 95, 60, 35 },
		prix = 180,
	},
} :: { Tenue }

-- Pièces d'une forme : { membre ("tete" ou "torse"), largeur, hauteur, profondeur, x, y, z, penché (degrés) }.
FetesVieData.formes = {
	chapeau = { { "tete", 2.4, 0.2, 2.4, 0, 0.6, 0, 0 }, { "tete", 1.3, 0.7, 1.3, 0, 1, 0, 0 } },
	casque = { { "tete", 1.5, 0.8, 1.5, 0, 0.55, 0, 0 }, { "tete", 2.6, 0.25, 0.25, 0, 0.8, 0, 0 } },
	echarpe = {
		{ "torse", 2.1, 0.4, 1.3, 0, 0.75, 0, 0 },
		{ "torse", 0.5, 1.4, 0.2, 0.5, 0, -0.65, 0 },
	},
	cape = { { "torse", 1.9, 3, 0.15, 0, -0.7, 0.75, 8 } },
	lanterne = { { "torse", 0.6, 0.8, 0.6, 1.4, -0.9, 0, 0 } },
	arc = {
		{ "torse", 0.2, 3.4, 0.2, 0, 0, 0.7, 35 },
		{ "torse", 0.05, 3.2, 0.05, 0.25, 0, 0.75, 35 },
	},
} :: { [string]: { { any } } }

return FetesVieData
