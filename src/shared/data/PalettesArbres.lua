--!strict
-- Couleurs des arbres et des buissons par biome et par saison. Les modèles sont peints en gris : ces couleurs s'y
-- multiplient, un seul modèle sert donc à tous les biomes. Lues par src/shared/logic/ColorationArbres.lua.
-- Règle de composition : l'ombre glisse vers une teinte plus froide ou plus rouge, la lumière vers le jaune.
-- Un simple assombrissement de la même teinte donnerait des feuillages ternes.

export type RGB = { number }

export type Palette = {
	Tronc: RGB,
	Feuilles_ombre: RGB,
	Feuilles_milieu: RGB,
	Feuilles_lumiere: RGB,
	Fleurs: RGB,
}

local palettes: { [string]: Palette } = {
	-- Régions de la refonte (REFONTE_CARTE §6) : verts sourds, tirés vers le blé, pour rester sous la couleur du sol
	val_d_aube = {
		Tronc = { 158, 124, 90 },
		Feuilles_ombre = { 28, 74, 44 },
		Feuilles_milieu = { 74, 118, 52 },
		Feuilles_lumiere = { 138, 164, 74 },
		Fleurs = { 246, 232, 208 },
	},
	-- Biomes de la carte et du bestiaire
	rives = {
		Tronc = { 214, 150, 86 },
		Feuilles_ombre = { 12, 124, 62 },
		Feuilles_milieu = { 64, 186, 48 },
		Feuilles_lumiere = { 146, 230, 62 },
		Fleurs = { 255, 244, 214 },
	},
	champs_de_sel = {
		Tronc = { 206, 160, 104 },
		Feuilles_ombre = { 92, 128, 34 },
		Feuilles_milieu = { 164, 184, 44 },
		Feuilles_lumiere = { 232, 220, 84 },
		Fleurs = { 255, 236, 150 },
	},
	sylve_grise = {
		Tronc = { 150, 138, 128 },
		Feuilles_ombre = { 38, 84, 82 },
		Feuilles_milieu = { 84, 132, 116 },
		Feuilles_lumiere = { 150, 188, 156 },
		Fleurs = { 226, 232, 240 },
	},
	brume_noire = {
		Tronc = { 112, 98, 110 },
		Feuilles_ombre = { 42, 52, 92 },
		Feuilles_milieu = { 82, 88, 142 },
		Feuilles_lumiere = { 142, 150, 198 },
		Fleurs = { 190, 214, 255 },
	},
	col_noir = {
		Tronc = { 138, 112, 94 },
		Feuilles_ombre = { 14, 82, 74 },
		Feuilles_milieu = { 38, 122, 92 },
		Feuilles_lumiere = { 96, 172, 122 },
		Fleurs = { 214, 226, 236 },
	},
	sablerune = {
		Tronc = { 216, 168, 116 },
		Feuilles_ombre = { 118, 116, 44 },
		Feuilles_milieu = { 176, 162, 66 },
		Feuilles_lumiere = { 230, 212, 118 },
		Fleurs = { 255, 142, 92 },
	},
	couronne_blanche = {
		Tronc = { 176, 164, 160 },
		Feuilles_ombre = { 110, 152, 186 },
		Feuilles_milieu = { 178, 210, 228 },
		Feuilles_lumiere = { 240, 248, 252 },
		Fleurs = { 206, 232, 255 },
	},
	cendres_vives = {
		Tronc = { 104, 84, 80 },
		Feuilles_ombre = { 126, 24, 26 },
		Feuilles_milieu = { 206, 62, 24 },
		Feuilles_lumiere = { 255, 144, 44 },
		Fleurs = { 255, 206, 96 },
	},
	antique_couronne = {
		Tronc = { 200, 172, 130 },
		Feuilles_ombre = { 168, 104, 22 },
		Feuilles_milieu = { 226, 166, 38 },
		Feuilles_lumiere = { 255, 220, 96 },
		Fleurs = { 255, 248, 226 },
	},
	-- Saisons et floraisons
	printemps = {
		Tronc = { 204, 150, 96 },
		Feuilles_ombre = { 58, 146, 52 },
		Feuilles_milieu = { 126, 204, 58 },
		Feuilles_lumiere = { 200, 244, 98 },
		Fleurs = { 255, 226, 238 },
	},
	ete = {
		Tronc = { 222, 152, 84 },
		Feuilles_ombre = { 10, 132, 58 },
		Feuilles_milieu = { 74, 206, 38 },
		Feuilles_lumiere = { 152, 250, 48 },
		Fleurs = { 255, 255, 240 },
	},
	automne = {
		Tronc = { 206, 170, 140 },
		Feuilles_ombre = { 240, 76, 12 },
		Feuilles_milieu = { 255, 142, 20 },
		Feuilles_lumiere = { 255, 200, 42 },
		Fleurs = { 255, 214, 120 },
	},
	cerisier = {
		Tronc = { 158, 112, 104 },
		Feuilles_ombre = { 224, 104, 152 },
		Feuilles_milieu = { 250, 158, 192 },
		Feuilles_lumiere = { 255, 214, 228 },
		Fleurs = { 255, 246, 250 },
	},
	hiver = {
		Tronc = { 164, 146, 138 },
		Feuilles_ombre = { 122, 156, 190 },
		Feuilles_milieu = { 190, 216, 234 },
		Feuilles_lumiere = { 246, 251, 255 },
		Fleurs = { 214, 236, 255 },
	},
}

return { palettes = palettes }
