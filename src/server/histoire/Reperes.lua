--!strict
-- Repères nommés de l'histoire. Aucune coordonnée ici : quand un lieu est posé dans Studio, on y met une pièce
-- invisible portant l'étiquette « Repere » (CollectionService) et l'attribut « Id » = un des noms ci-dessous.
-- Ces noms sont visibles par le client une fois posés : ils décrivent un endroit, jamais ce qui va s'y passer.
-- `rayon` : distance à laquelle on est « arrivé » (studs). `lieu` : à quoi sert ce point, pour qui le pose.

export type Repere = { id: string, rayon: number, lieu: string }

local GESTE = 14

local liste: { Repere } = {
	-- Val d'Aube, le village
	{ id = "vda_arrivee", rayon = 20, lieu = "chemin d'entrée de la place, dos aux collines : début du jeu" },
	{ id = "vda_place", rayon = 60, lieu = "centre de la place du village" },
	{ id = "vda_place_haut", rayon = 60, lieu = "caméra, 60 studs au-dessus de la place" },
	{ id = "vda_ciel", rayon = 60, lieu = "caméra, à hauteur d'homme, regard levé vers le nord" },
	{ id = "vda_ciel_nord", rayon = 60, lieu = "point du ciel, loin au nord, dans l'axe de la ligne d'or" },
	{ id = "vda_forge", rayon = 22, lieu = "devant la porte de la forge" },
	{ id = "vda_forge_etabli", rayon = GESTE, lieu = "établi de la forge, côté visiteur" },
	{ id = "vda_forge_banc", rayon = GESTE, lieu = "banc près du feu : réveil du matin" },
	{ id = "vda_forge_banc_cam", rayon = GESTE, lieu = "caméra, assise en face du banc" },
	{ id = "vda_lacher", rayon = 24, lieu = "milieu de la place, là où l'on lâche les lanternes" },
	{ id = "vda_halle", rayon = 24, lieu = "sous la halle, de l'autre côté de la place" },
	{ id = "vda_etal", rayon = GESTE, lieu = "étal renversé, devant la halle" },
	{ id = "vda_ombre", rayon = 20, lieu = "dos à la halle, face à la colline : fin de la nuit" },
	{ id = "vda_ombre_cam", rayon = 20, lieu = "caméra basse, 30 studs derrière vda_ombre" },
	{ id = "vda_colline", rayon = 80, lieu = "colline du géant couché, à mi-pente" },
	{ id = "vda_vallee_cam", rayon = 80, lieu = "caméra haute, toute la vallée visible" },
	{ id = "vda_vallee", rayon = 80, lieu = "cœur de la vallée, point regardé" },
	{ id = "vda_four", rayon = GESTE, lieu = "four à pain de la boulangère" },
	{ id = "vda_estrade", rayon = GESTE, lieu = "estrade de la fête, côté marches" },
	{ id = "vda_cloche", rayon = GESTE, lieu = "pied du clocher" },
	{ id = "vda_potager_1", rayon = GESTE, lieu = "potager de la Doyenne, rang de poireaux" },
	{ id = "vda_potager_2", rayon = GESTE, lieu = "potager de la Doyenne, rang de navets" },
	{ id = "vda_reserve", rayon = GESTE, lieu = "réserve de la Doyenne, pot de sel" },
	{ id = "vda_marmite", rayon = GESTE, lieu = "grande marmite, sur la place" },
	{ id = "vda_table", rayon = 18, lieu = "longue table du village, un banc libre" },
	{ id = "vda_toit_1", rayon = 18, lieu = "pied de l'échelle, maison du vannier" },
	{ id = "vda_toit_2", rayon = 18, lieu = "pied de l'échelle, maison de Nils" },
	{ id = "vda_toit_3", rayon = 18, lieu = "pied de l'échelle, boulangerie" },
	{ id = "vda_charrette", rayon = 18, lieu = "départ de la Route du Festival, charrette attelée" },
	-- Colline du géant
	{ id = "geant_eclats_1", rayon = GESTE, lieu = "éclats de métal près du pied" },
	{ id = "geant_eclats_2", rayon = GESTE, lieu = "éclats de métal près du coude" },
	{ id = "geant_eclats_3", rayon = GESTE, lieu = "éclats de métal près de l'épaule" },
	-- Six coins à trouver, un par joueur
	{ id = "coin_1", rayon = GESTE, lieu = "margelle du vieux puits, côté ombre" },
	{ id = "coin_2", rayon = GESTE, lieu = "dernier palier du clocher, sous la cloche" },
	{ id = "coin_3", rayon = GESTE, lieu = "ruisseau, sous le petit pont de pierre" },
	{ id = "coin_4", rayon = GESTE, lieu = "herbe intacte, sous le bras du géant" },
	{ id = "coin_5", rayon = GESTE, lieu = "banc du vieux chêne, sur la route du sud" },
	{ id = "coin_6", rayon = GESTE, lieu = "mur d'argile derrière la forge" },
	-- Brèchemoulin
	{ id = "bre_charrette", rayon = 18, lieu = "halle au grain, là où la charrette s'arrête" },
	{ id = "bre_cave_1", rayon = 20, lieu = "trappe de la cave, sous le grand moulin" },
	{ id = "bre_cave_2", rayon = 26, lieu = "dernière salle de la cave" },
	{ id = "bre_cave_3", rayon = 18, lieu = "vieille grille, au fond de la dernière salle" },
	-- La route et la capitale
	{ id = "haute_garde", rayon = 40, lieu = "terrasse de la Tour de Haute-Garde, vue au nord" },
	{ id = "aur_porte", rayon = 40, lieu = "devant la porte sud d'Auréval" },
	{ id = "aur_registre", rayon = GESTE, lieu = "table d'écriture sous la porte" },
	{ id = "aur_avenue", rayon = 30, lieu = "première avenue après la porte, trottoir de droite" },
	{ id = "aur_avenue_cam", rayon = 30, lieu = "caméra, à hauteur d'homme, regard vers le haut de l'avenue" },
	{ id = "aur_avenue_haut", rayon = 30, lieu = "haut de l'avenue, point de fuite" },
	{ id = "aur_portrait", rayon = 30, lieu = "grande façade au portrait" },
	{ id = "aur_portrait_cam", rayon = 30, lieu = "caméra, au pied de la façade, parmi les fleurs" },
	{ id = "aur_chaussee", rayon = 30, lieu = "milieu de la chaussée, devant le trottoir de droite" },
}

local parId: { [string]: Repere } = {}
for _, repere in liste do
	parId[repere.id] = repere
end

return { liste = liste, parId = parId }
