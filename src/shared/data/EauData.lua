--!strict
-- Apparence de l'eau, par type (rivière, lac, mer, marais). Données pures.
--
-- Constat (24 décembre, docs/captures/eau) : au niveau graphique bas, celui des téléphones, l'eau du terrain est un
-- aplat opaque quelle que soit sa transparence, et ne reflète que le ciel. Le haut-fond, le courant et l'écume sont donc
-- des Beam posés à plat juste au-dessus de l'eau : visibles à tous les niveaux, sans collision, et leur texture
-- défile seule (aucune boucle par image). Pose : tools/eau/installer_eau.luau. Affichage : EauController.

export type Couche = {
	nom: string,
	texture: string,
	lieu: string, -- « rives » : une bande par rive, haut de l'image vers la terre ; « milieu » : toute la largeur
	part: number, -- largeur de la bande, en part de la largeur de l'eau
	min: number, -- studs
	max: number, -- studs
	debord: number, -- studs glissés sous la berge, pour ne laisser aucun jour
	repetition: number, -- longueur d'une image, en studs
	vitesse: number, -- studs par seconde, dans le sens du courant
	hauteur: number, -- studs au-dessus de l'eau : les couches ne doivent pas se confondre de loin
	transparence: number,
	teinte: { number },
	emission: number, -- LightEmission : 0 = éclairée comme le décor, donc sombre la nuit
	palier: number, -- premier palier de qualité qui l'affiche (1 = très bas, 4 = haut)
}

export type Fond = { profondeur: number, matiere: string }

export type TypeEau = {
	transparence: number, -- Terrain.WaterTransparency quand le joueur est près de cette eau
	lit: { Fond }, -- matière du fond jusqu'à cette profondeur (studs)
	couches: { Couche },
}

local COURANT = "rbxassetid://99068979657042" -- art/eau/courant.png
local RIVE = "rbxassetid://96693432271486" -- art/eau/rive.png
local ECUME = "rbxassetid://115243532703020" -- art/eau/ecume.png

local EauData = {}

EauData.ETIQUETTE = "EauNappe" -- pièce invisible qui porte les bandes d'un tronçon ; attribut TypeEau
EauData.TRONCON = 48 -- studs de rivière par pièce : assez court pour suivre les méandres
EauData.PERIODE = 0.5 -- secondes entre deux choix des tronçons affichés
EauData.FONDU = 0.15 -- part de l'écart de transparence rattrapée à chaque passage
-- Portée d'affichage (studs) par palier, de « très bas » à « haut ».
EauData.portees = { 260, 380, 600, 900 }

local function couche(c: Couche): Couche
	return c
end

local rive = couche({
	nom = "Rive",
	texture = RIVE,
	lieu = "rives",
	part = 0.36,
	min = 5,
	max = 13,
	debord = 1.5,
	repetition = 24,
	vitesse = 0,
	hauteur = 0.08,
	transparence = 0.12,
	teinte = { 255, 255, 255 },
	emission = 0,
	palier = 1,
})
local courant = couche({
	nom = "Courant",
	texture = COURANT,
	lieu = "milieu",
	part = 0.96,
	min = 6,
	max = 60,
	debord = 0,
	repetition = 48,
	vitesse = 3.2,
	hauteur = 0.14,
	transparence = 0.35,
	teinte = { 214, 236, 240 },
	emission = 0.15,
	palier = 1,
})
-- Seconde passe de la même image, plus serrée et plus rapide : leur croisement fait scintiller l'eau.
local eclats = couche({
	nom = "Eclats",
	texture = COURANT,
	lieu = "milieu",
	part = 0.7,
	min = 5,
	max = 44,
	debord = 0,
	repetition = 24,
	vitesse = 4.6,
	hauteur = 0.2,
	transparence = 0.55,
	teinte = { 255, 246, 228 },
	emission = 0.3,
	palier = 2,
})
local ecume = couche({
	nom = "Ecume",
	texture = ECUME,
	lieu = "rives",
	part = 0.09,
	min = 1.6,
	max = 3.4,
	debord = 0.7,
	repetition = 16,
	vitesse = 1.1,
	hauteur = 0.17,
	transparence = 0.5,
	teinte = { 240, 246, 244 },
	emission = 0,
	palier = 2,
})

local function avec(base: Couche, changements: { [string]: any }): Couche
	local c = table.clone(base) :: any
	for cle, valeur in changements do
		c[cle] = valeur
	end
	return c
end

EauData.types = {
	riviere = {
		transparence = 0.7,
		lit = {
			{ profondeur = 2.6, matiere = "Sand" },
			{ profondeur = 4.6, matiere = "Ground" },
			{ profondeur = math.huge, matiere = "Mud" },
		},
		couches = { rive, courant, eclats, ecume },
	},
	-- Lac : presque immobile, haut-fond plus large.
	lac = {
		transparence = 0.6,
		lit = {
			{ profondeur = 4, matiere = "Sand" },
			{ profondeur = math.huge, matiere = "Mud" },
		},
		couches = {
			avec(rive, { min = 14, max = 20 }),
			avec(courant, { vitesse = 0.5, transparence = 0.6, max = 80 }),
		},
	},
	-- Mer : grande houle claire et ourlet d'écume épais.
	mer = {
		transparence = 0.45,
		lit = { { profondeur = math.huge, matiere = "Sand" } },
		couches = {
			avec(rive, { min = 20, max = 28, repetition = 48 }),
			avec(
				ecume,
				{ min = 6, max = 9, repetition = 32, vitesse = 0.6, transparence = 0.25, palier = 1 }
			),
		},
	},
	-- Marais : trouble, verdâtre, sans écume.
	marais = {
		transparence = 0.2,
		lit = { { profondeur = math.huge, matiere = "Mud" } },
		couches = {
			avec(rive, { teinte = { 150, 160, 110 }, transparence = 0.35 }),
			avec(courant, { vitesse = 0.4, transparence = 0.75, teinte = { 190, 206, 160 } }),
		},
	},
} :: { [string]: TypeEau }

-- Traînée d'écume derrière un rocher ou une pile de pont qui sort de l'eau.
EauData.obstacle = {
	longueur = 11, -- studs vers l'aval
	marge = 1.6, -- studs de chaque côté de l'obstacle
	largeurMax = 16, -- au-delà, ce n'est plus un obstacle mais une rive
	parTroncon = 4,
	transparence = 0.2,
	repetition = 9,
	vitesse = 2.4,
	hauteur = 0.24,
	texture = ECUME,
}

return EauData
