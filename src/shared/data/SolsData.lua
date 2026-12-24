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
} :: { [string]: Matiere }

SolsData.cases = {
	val_chemin = { numero = 23, matiere = "chemin", teinte = { 255, 255, 255 } },
} :: { [string]: Case }

-- Matière rendue par CarteSols (Enum.Material) vers la case de chaque région.
SolsData.regions = {
	val_daube = { Ground = "val_chemin" },
} :: { [string]: { [string]: string } }

return SolsData
