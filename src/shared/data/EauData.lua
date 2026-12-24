--!strict
-- Apparence de l'eau, par type (rivière, lac, mer, marais). Données pures.
--
-- Constat (24 décembre, docs/captures/eau) : au niveau graphique 3, proche d'un téléphone, l'eau du terrain est un aplat
-- bleu où le fond se devine à peine, quelle que soit sa transparence, et ne reflète que le ciel. Le haut-fond, le courant et l'écume sont donc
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

local COURANT = "rbxassetid://118016964352865" -- art/eau/courant.png, tournée (_v2) : un Beam lit la hauteur de l'image le long de son trajet
local RIVE = "rbxassetid://72382612936605" -- art/eau/rive.png
-- Texture du moteur, teintée en vert sombre : masses floues qui évoquent les arbres renversés.
local OMBRES = "rbxasset://textures/particles/smoke_main.dds"
local ECUME = "rbxassetid://97582762375597" -- art/eau/ecume.png

local EauData = {}

EauData.ETIQUETTE = "EauNappe" -- pièce invisible qui porte les bandes d'un tronçon ; attribut TypeEau
EauData.TRONCON = 96 -- studs de rivière par pièce ; à 48, 120 appels de dessin de plus à l'écran, contre 74 ici
EauData.PERIODE = 0.5 -- secondes entre deux choix des tronçons affichés
EauData.FONDU = 0.15 -- part de l'écart de transparence rattrapée à chaque passage
-- Portée d'affichage (studs) par palier, de « très bas » à « haut ».
EauData.portees = { 260, 380, 600, 900 }

local function couche(c: Couche): Couche
	return c
end

-- Débord large : au niveau graphique bas, le relief simplifié laisse un jour bleu de 5 studs au pied des berges.
-- Teinte froide : la saturation du monde rend le sable orange sans elle. Hauteurs : sous 0,3 stud, les vagues percent.
local rive = couche({
	nom = "Rive",
	texture = RIVE,
	lieu = "rives",
	part = 0.62,
	min = 14,
	max = 22,
	debord = 7,
	repetition = 24,
	vitesse = 0,
	hauteur = 0.42,
	transparence = 0.04,
	teinte = { 164, 178, 200 },
	emission = 0,
	palier = 1,
})
-- Ombre verte des berges dans l'eau : une évocation, pas un vrai reflet (le moteur n'en fait qu'aux niveaux hauts).
local reflet = couche({
	nom = "Reflet",
	texture = OMBRES,
	lieu = "rives",
	part = 0.5,
	min = 6,
	max = 18,
	debord = -3,
	repetition = 12,
	vitesse = 0.25,
	hauteur = 0.36,
	transparence = 0,
	teinte = { 16, 40, 34 },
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
	hauteur = 0.48,
	transparence = 0.5,
	teinte = { 206, 230, 236 },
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
	hauteur = 0.54,
	transparence = 0.66,
	teinte = { 255, 246, 228 },
	emission = 0.3,
	palier = 2,
})
-- Ourlet d'écume : pour la mer. Essayé en rivière, il faisait des cordes blanches et coûtait deux bandes.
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
	hauteur = 0.5,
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
		couches = { rive, reflet, courant, eclats },
	},
	-- Lac : presque immobile, haut-fond plus large.
	lac = {
		transparence = 0.6,
		lit = {
			{ profondeur = 4, matiere = "Sand" },
			{ profondeur = math.huge, matiere = "Mud" },
		},
		couches = {
			avec(rive, { min = 20, max = 30 }),
			avec(courant, { vitesse = 0.5, transparence = 0.6, max = 80 }),
		},
	},
	-- Mer : grande houle claire et ourlet d'écume épais.
	mer = {
		transparence = 0.45,
		lit = { { profondeur = math.huge, matiere = "Sand" } },
		couches = {
			avec(rive, { min = 28, max = 40, repetition = 48 }),
			avec(
				ecume,
				{
					min = 6,
					max = 9,
					repetition = 32,
					vitesse = 0.6,
					transparence = 0.25,
					palier = 1,
				}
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
	hauteur = 0.6,
	texture = ECUME,
}

return EauData
