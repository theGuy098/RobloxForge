--!strict
-- Matières peintes du terrain : images (art/blender/sols), case du terrain, carreau et teinte.
-- Une case = une matière + une teinte : la même image sert à plusieurs régions sans mémoire de plus.
-- Posées dans Studio par tools/studio/installer_sols.luau (les images d'une MaterialVariant ne se règlent pas en jeu).

export type Matiere = {
	base: string, -- Enum.Material : son des pas, frottement
	couleur: number, -- numéros des images sur Roblox
	relief: number,
	rugosite: number,
	carreau: number, -- studs par répétition ; un personnage mesure 5 studs
}
export type Case = {
	numero: number, -- 23 à 63 : cases libres, les matières d'origine (2 à 22) restent intactes
	matiere: string,
	teinte: { number }, -- multiplie l'image ; blanc = couleurs peintes telles quelles
	secours: { number }, -- teinte de la matière de base quand les images ne servent pas (VARIANTES)
}

local SolsData = {}

SolsData.PREFIXE = "Sol_" -- nom des MaterialVariant dans MaterialService

-- Images sur le terrain : non tant que le banc d'essai (tools/studio/banc_sols.luau) n'a pas prouvé qu'elles
-- s'affichent sur téléphone, où elles sont apparues blanches le 24 décembre. Sinon : matière de base teintée.
SolsData.VARIANTES = false

SolsData.matieres = {
	chemin = {
		base = "Ground",
		couleur = 140390646018972,
		relief = 93746119388238,
		rugosite = 136169458385974,
		carreau = 14,
	},
	falaise = {
		base = "Rock",
		couleur = 139695974053590,
		relief = 129627418071552,
		rugosite = 114968807548623,
		carreau = 24,
	},
	rive = {
		base = "Mud",
		couleur = 137863776026088,
		relief = 129022673399172,
		rugosite = 99189579124356,
		carreau = 14,
	},
	terre_nue = {
		base = "Ground",
		couleur = 120568126481416,
		relief = 76043295916638,
		rugosite = 120743898506292,
		carreau = 12,
	},
	-- Place du village : pierres de tailles mêlées, joints de terre et de mousse.
	pave = {
		base = "Cobblestone",
		couleur = 111151090652910,
		relief = 81415108090536,
		rugosite = 112990342850098,
		carreau = 13,
	},
	-- Les mêmes pierres à demi enterrées : abords de la place, départ des rues.
	pave_use = {
		base = "Cobblestone",
		couleur = 84573866791991,
		relief = 95727283831338,
		rugosite = 119854402925457,
		carreau = 13,
	},
	-- Gazon piétiné entre l'herbe haute et tout le reste. LeafyGrass : aucun brin animé n'y pousse.
	herbe_rase = {
		base = "LeafyGrass",
		couleur = 84123118490822,
		relief = 112543209610491,
		rugosite = 122962795351816,
		carreau = 11,
	},
	-- Milieu des chemins, tassé par les pas : presque lisse, gravier affleurant.
	terre_battue = {
		base = "Ground",
		couleur = 137773354234812,
		relief = 118098697408652,
		rugosite = 115868563316267,
		carreau = 16,
	},
} :: { [string]: Matiere }

-- Teintes réglées dans Studio, soleil bas : les terres viraient à l'orange en blanc pur.
SolsData.cases = {
	val_chemin = {
		numero = 23,
		matiere = "chemin",
		teinte = { 206, 222, 230 },
		secours = { 142, 122, 94 },
	},
	val_falaise = {
		numero = 24,
		matiere = "falaise",
		teinte = { 240, 236, 226 },
		secours = { 140, 134, 122 },
	},
	val_rive = {
		numero = 25,
		matiere = "rive",
		teinte = { 200, 212, 216 },
		secours = { 122, 108, 84 },
	},
	val_terre_nue = {
		numero = 26,
		matiere = "terre_nue",
		teinte = { 190, 214, 212 },
		secours = { 106, 88, 66 },
	},
	val_pave = {
		numero = 27,
		matiere = "pave",
		teinte = { 250, 245, 236 },
		secours = { 168, 158, 142 },
	},
	val_pave_use = {
		numero = 28,
		matiere = "pave_use",
		teinte = { 236, 236, 230 },
		secours = { 144, 130, 108 },
	},
	val_lisiere = {
		numero = 29,
		matiere = "herbe_rase",
		teinte = { 235, 245, 235 },
		secours = { 76, 106, 60 },
	},
	val_battue = {
		numero = 30,
		matiere = "terre_battue",
		teinte = { 226, 232, 236 },
		secours = { 152, 130, 100 },
	},
} :: { [string]: Case }

-- Matière rendue par CarteSols (Enum.Material) vers la case de chaque région. « route » : la terre des chemins,
-- distincte de la terre nue des talus et des sous-bois.
SolsData.regions = {
	val_daube = {
		Ground = "val_terre_nue",
		Mud = "val_rive",
		Rock = "val_falaise",
		route = "val_chemin",
		battue = "val_battue", -- milieu usé des chemins
		lisiere = "val_lisiere", -- bord de tous les chemins
		pave = "val_pave",
		pave_use = "val_pave_use",
	},
} :: { [string]: { [string]: string } }

return SolsData
