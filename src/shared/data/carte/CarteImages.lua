--!strict
-- GÉNÉRÉ par tools/carte/vue_de_haut.py : ne pas éditer à la main (relancer le script).
-- Images du monde vu de haut : angle nord-ouest et côté en studs, côté de l'image en pixels. Le nord est en haut.

export type Tuile = {
	id: string,
	image: string,
	x0: number,
	z0: number,
	cote: number,
	pixels: number,
}

-- stylua: ignore
local tuiles: { Tuile } = {
	{ id = "continent", image = "rbxassetid://138875107442674", x0 = -33000, z0 = -33000, cote = 66000, pixels = 1024 },
	{ id = "val", image = "rbxassetid://130575525377671", x0 = -3700, z0 = 4000, cote = 6144, pixels = 1024 },
	{ id = "val_00", image = "rbxassetid://126141612721879", x0 = -3000, z0 = 4500, cote = 2048, pixels = 1024 },
	{ id = "val_01", image = "rbxassetid://135843933292412", x0 = -3000, z0 = 6100, cote = 2048, pixels = 1024 },
	{ id = "val_02", image = "rbxassetid://90617323372036", x0 = -3000, z0 = 7700, cote = 2048, pixels = 1024 },
	{ id = "val_10", image = "rbxassetid://92709900326562", x0 = -1300, z0 = 4500, cote = 2048, pixels = 1024 },
	{ id = "val_11", image = "rbxassetid://122210495908107", x0 = -1300, z0 = 6100, cote = 2048, pixels = 1024 },
	{ id = "val_12", image = "rbxassetid://105561451356338", x0 = -1300, z0 = 7700, cote = 2048, pixels = 1024 },
	{ id = "val_20", image = "rbxassetid://125230507840999", x0 = 400, z0 = 4500, cote = 2048, pixels = 1024 },
	{ id = "val_21", image = "rbxassetid://106435503447809", x0 = 400, z0 = 6100, cote = 2048, pixels = 1024 },
	{ id = "val_22", image = "rbxassetid://123329750928528", x0 = 400, z0 = 7700, cote = 2048, pixels = 1024 },
	{ id = "bois", image = "rbxassetid://108922125473241", x0 = -2597, z0 = 5703, cote = 1024, pixels = 1024 },
	{ id = "village", image = "rbxassetid://113049419970057", x0 = -764, z0 = 6580, cote = 1024, pixels = 1024 },
}

return {
	tuiles = tuiles,
	cadre = "rbxassetid://108263870627234",
	mer = { 52, 112, 142 }, -- couleur du large, autour des images
	-- Planche d'icônes : place de chaque dessin, en cases de `cote` pixels.
	icones = {
		image = "rbxassetid://116315979416018",
		cote = 128,
		places = {
			fleche = { 0, 0 },
			repere = { 1, 0 },
			lieu = { 2, 0 },
			auberge = { 3, 0 },
			forge = { 0, 1 },
			marche = { 1, 1 },
			cloche = { 2, 1 },
			colosse = { 3, 1 },
			route = { 0, 2 },
		} :: { [string]: { number } },
	},
}
