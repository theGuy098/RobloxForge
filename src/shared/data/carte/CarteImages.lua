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
	{ id = "continent", image = "", x0 = -33000, z0 = -33000, cote = 66000, pixels = 1024 },
}

return {
	tuiles = tuiles,
	cadre = "",
	-- Planche d'icônes : place de chaque dessin, en cases de `cote` pixels.
	icones = {
		image = "",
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
