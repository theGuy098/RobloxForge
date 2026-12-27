--!strict
-- Le ciel fendu : réglages de la fêlure d'or visible de tout le continent. Tracé : CielFenduTrace (généré).
-- Calcul : logic/CielFendu ; affichage : client/controllers/CielFenduController.
--
-- TECHNIQUE CHOISIE : des Beams projetés sur une sphère qui suit la caméra. Comparaison (tools/ouverture/comparer_ciel.py) :
--   Beams           trait net à toute définition, pousse et respire, une branche s'efface seule, juste sous tous les
--                   angles. Coût : 36 à 200 rubans de deux triangles, aucune image à charger. RETENU.
--   Maillage à image  2 048 studs au plus par pièce : il faut quand même le projeter, donc une forme par point de vue ;
--                   image de 2 048 px pour 60 000 studs, soit un trait de 2 px flou. Une pièce par branche.
--   Image du ciel   six images, un seul point de vue pour tout le continent (faux dès qu'on marche), ni respiration ni
--                   branche qui se referme, 0,09 degré par pixel : trait baveux ; et `Sky` appartient à l'éclairage.

export type Tier = {
	-- Rubans du trait et du halo au plus.
	core: number,
	halo: number,
	-- Longueur visée d'un ruban, en degrés vus par le joueur : plus petit, plus de cassures.
	angle: number,
	-- Mises à jour de la lumière par seconde.
	rate: number,
	-- Petits éclats au bord du tronc.
	spurs: boolean,
	-- Éclats en cours au plus.
	sparks: number,
}

local CielFenduData = {}

-- Sphère où la fêlure est dessinée (studs). Assez loin pour passer derrière les toits et les arbres, assez près pour
-- que la brume (Atmosphere) ne la mange pas. À JUGER DANS STUDIO : essai_ouverture.luau compare 1 200, 2 500 et 5 000.
CielFenduData.radius = 2500

-- Paliers de QualityPresets.
CielFenduData.tiers = {
	tres_bas = { core = 36, halo = 0, angle = 6, rate = 4, spurs = false, sparks = 0 },
	bas = { core = 60, halo = 16, angle = 4, rate = 6, spurs = false, sparks = 1 },
	moyen = { core = 96, halo = 34, angle = 2.6, rate = 10, spurs = true, sparks = 2 },
	haut = { core = 150, halo = 56, angle = 1.6, rate = 15, spurs = true, sparks = 3 },
} :: { [string]: Tier }

CielFenduData.trace = {
	-- Brisures ajoutées entre deux points du tracé (2^n) et écart latéral (part de la longueur du segment).
	trunkLevels = 2,
	branchLevels = 3,
	jag = 0.13,
	-- Au plus tant de segments fins fondus en un seul ruban au loin (puissance de deux).
	chunk = 64,
	-- Éclats courts au bord du tronc : nombre et longueurs (studs).
	spurs = { count = 14, short = 500, long = 1500 },
	seed = 409,
}

CielFenduData.width = {
	-- Largeur réelle (studs, à 9 000 d'altitude), puis bornes de la largeur vue (degrés). La borne basse garde un trait
	-- d'au moins un pixel et demi sur un téléphone (12 pixels par degré).
	trunk = 84,
	branch = 44,
	minDegrees = 0.13,
	maxDegrees = 0.62,
	-- Variation du trait le long de la ligne, et finesse des deux bouts.
	low = 0.55,
	high = 1.35,
	tip = 0.35,
	halo = 9, -- fois la largeur du trait
}

-- Près de l'horizon, la fêlure se perd dans la brume (degrés).
CielFenduData.horizon = { from = 1.5, to = 7 }

-- Lumière selon l'heure : { heure, opacité, mélange additif, part d'or (0 ivoire pâle, 1 or), clarté du ciel estimée }.
-- De jour, une cicatrice pâle ; au crépuscule elle s'allume ; la nuit elle domine. Interpolé.
CielFenduData.hours = {
	{ 0, 0.94, 0.8, 1, 0.08 },
	{ 4.5, 0.94, 0.8, 1, 0.1 },
	{ 6, 0.5, 0.45, 0.8, 0.45 },
	{ 8, 0.24, 0.15, 0.35, 0.72 },
	{ 16, 0.24, 0.15, 0.35, 0.74 },
	{ 17.8, 0.5, 0.4, 0.8, 0.55 },
	{ 19, 0.86, 0.7, 1, 0.2 },
	{ 20.5, 0.94, 0.8, 1, 0.08 },
	{ 24, 0.94, 0.8, 1, 0.08 },
} :: { { number } }

CielFenduData.colors = {
	pale = { 250, 238, 210 },
	gold = { 250, 206, 104 },
	halo = { 240, 178, 84 },
}
CielFenduData.halo = {
	opacity = 0.2,
	-- Image de art/export/ouverture/lueur_fente_128x32.png une fois envoyée. En attendant, une tranche fine du halo rond
	-- déjà en ligne (ForestGlowsData.HALO_TEXTURE), prise en son milieu, donne le même dégradé en travers.
	texture = "",
	fallbackSlice = 0.04,
}

-- Respiration lente : tout le trait gonfle et retombe, avec un retard le long de la ligne.
CielFenduData.breath = { period = 8, amount = 0.14, lag = 0.6 }
-- Éclats : un court passage plus vif sur un ruban, au hasard. Jamais un clignotement : un éclat toutes les 2 s au plus.
CielFenduData.spark = { every = { 2, 6 }, life = 1.4, gain = 0.35 }

return CielFenduData
