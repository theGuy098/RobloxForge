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
}

local SolsData = {}

SolsData.PREFIXE = "Sol_" -- nom des MaterialVariant dans MaterialService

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
} :: { [string]: Matiere }

-- Teintes réglées dans Studio, soleil bas : les terres viraient à l'orange en blanc pur.
SolsData.cases = {
	val_chemin = { numero = 23, matiere = "chemin", teinte = { 206, 222, 230 } },
	val_falaise = { numero = 24, matiere = "falaise", teinte = { 240, 236, 226 } },
	val_rive = { numero = 25, matiere = "rive", teinte = { 200, 212, 216 } },
	val_terre_nue = { numero = 26, matiere = "terre_nue", teinte = { 190, 214, 212 } },
} :: { [string]: Case }

-- Matière rendue par CarteSols (Enum.Material) vers la case de chaque région. « route » : la terre des chemins,
-- distincte de la terre nue des talus et des sous-bois.
SolsData.regions = {
	val_daube = {
		Ground = "val_terre_nue",
		Mud = "val_rive",
		Rock = "val_falaise",
		route = "val_chemin",
	},
} :: { [string]: { [string]: string } }

return SolsData
