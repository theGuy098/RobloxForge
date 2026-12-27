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
	{ id = "continent", image = "rbxassetid://LOCAL_continent", x0 = -33000, z0 = -33000, cote = 66000, pixels = 1024 },
	{ id = "val", image = "rbxassetid://LOCAL_val", x0 = -3700, z0 = 4000, cote = 6144, pixels = 1024 },
	{ id = "val_00", image = "rbxassetid://LOCAL_val_00", x0 = -3000, z0 = 4500, cote = 2048, pixels = 1024 },
	{ id = "val_01", image = "rbxassetid://LOCAL_val_01", x0 = -3000, z0 = 6100, cote = 2048, pixels = 1024 },
	{ id = "val_02", image = "rbxassetid://LOCAL_val_02", x0 = -3000, z0 = 7700, cote = 2048, pixels = 1024 },
	{ id = "val_10", image = "rbxassetid://LOCAL_val_10", x0 = -1300, z0 = 4500, cote = 2048, pixels = 1024 },
	{ id = "val_11", image = "rbxassetid://LOCAL_val_11", x0 = -1300, z0 = 6100, cote = 2048, pixels = 1024 },
	{ id = "val_12", image = "rbxassetid://LOCAL_val_12", x0 = -1300, z0 = 7700, cote = 2048, pixels = 1024 },
	{ id = "val_20", image = "rbxassetid://LOCAL_val_20", x0 = 400, z0 = 4500, cote = 2048, pixels = 1024 },
	{ id = "val_21", image = "rbxassetid://LOCAL_val_21", x0 = 400, z0 = 6100, cote = 2048, pixels = 1024 },
	{ id = "val_22", image = "rbxassetid://LOCAL_val_22", x0 = 400, z0 = 7700, cote = 2048, pixels = 1024 },
	{ id = "bois", image = "rbxassetid://LOCAL_bois", x0 = -2597, z0 = 5703, cote = 1024, pixels = 1024 },
	{ id = "village", image = "rbxassetid://113049419970057", x0 = -764, z0 = 6580, cote = 1024, pixels = 1024 },
}

return {
	tuiles = tuiles,
	cadre = "rbxassetid://LOCAL_cadre",
	-- Planche d'icônes : place de chaque dessin, en cases de `cote` pixels.
	icones = {
		image = "rbxassetid://LOCAL_icones",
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
