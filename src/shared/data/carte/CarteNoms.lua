--!strict
-- Noms écrits sur la carte : régions, villes, points utiles du Val d'Aube. Noms publics seulement (secret d'auteur, plan
-- §3) : aucun nom de famille, aucun lieu secret, rien sur les lieux du dernier acte. tests/CarteVue.spec le vérifie.

export type Lieu = {
	id: string,
	fr: string,
	en: string,
	x: number,
	z: number,
	icone: string?, -- dessin de la planche d'icônes (data/carte/CarteImages)
}

local function lieu(id: string, fr: string, en: string, x: number, z: number, icone: string?): Lieu
	return { id = id, fr = fr, en = en, x = x, z = z, icone = icone }
end

return {
	regions = {
		lieu("val_d_aube", "Val d'Aube", "Val d'Aube", 1200, 3600),
		lieu("marches_sylvestres", "Marches Sylvestres", "Sylvan Marches", -1000, -8600),
		lieu("cote_des_brisants", "Côte des Brisants", "Breaker Coast", -25000, 4500),
		lieu("steppes_d_ocre", "Steppes d'Ocre", "Ochre Steppes", -15000, 3000),
		lieu("mer_de_sable", "Mer de Sable", "Sea of Sand", 500, 23500),
		lieu("basses_fanges", "Basses-Fanges", "Low Mires", 15500, 19500),
		lieu("terres_de_braise", "Terres de Braise", "Ember Lands", 11000, 4500),
		lieu("couronne_blanche", "Couronne Blanche", "White Crown", 500, -24500),
		lieu("verte_demesure", "Verte Démesure", "Green Vastness", 21000, -11000),
		lieu("confins_brises", "Confins Brisés", "Broken Reaches", -18500, -16500),
	},
	villes = {
		lieu("aureval", "Auréval", "Auréval", -1000, -1000),
		lieu("val_daube", "Village du Val d'Aube", "Val d'Aube village", -250, 7150),
		lieu("brechemoulin", "Brèchemoulin", "Brèchemoulin", -2950, 5050),
		lieu("hautepine", "Hautépine", "Hautépine", -1000, -10750),
		lieu("port_de_mareval", "Port-de-Mareval", "Port-de-Mareval", -27450, 1000),
		lieu("anse_aux_mouettes", "Anse-aux-Mouettes", "Anse-aux-Mouettes", -25300, 11950),
		lieu("croquevase", "Croquevase", "Croquevase", 17250, 16600),
		lieu("selvent", "Selvent", "Selvent", -15000, 11750),
		lieu("cantelame", "Cantelame", "Cantelame", -1500, 20300),
		lieu("vigile_sur_neige", "Vigile-sur-Neige", "Vigile-sur-Neige", 5850, -21900),
		lieu("feuillancre", "Feuillancre", "Feuillancre", 24700, -8250),
		lieu("cruxmont", "Cruxmont", "Cruxmont", 16700, -4850),
		lieu("brasillon", "Brasillon", "Brasillon", 13700, 8350),
		lieu("dernier_feu", "Dernier-Feu", "Dernier-Feu", -9650, -9150),
	},
	-- Points utiles, montrés sur la minicarte (positions de docs/refonte/donnees/plan_val_daube.json).
	points = {
		lieu("auberge", "Auberge de la Lueur", "Glimmer Inn", -316, 7134, "auberge"),
		lieu("forge", "Forge de Haldren", "Haldren's forge", -30, 7008, "forge"),
		lieu("halle", "Halle du marché", "Market hall", -122, 7022, "marche"),
		lieu("place", "Place du village", "Village square", -192, 7112, "cloche"),
		lieu("colosse", "Le Colosse", "The Colossus", -100, 7450, "colosse"),
		lieu("route", "Route du Festival", "Festival Road", -469, 6754, "route"),
	},
}
