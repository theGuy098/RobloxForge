--!strict
-- Ce que la fenêtre d'entrée montre d'un donjon, lisible par le client : nom, niveau, matériaux qu'on peut y gagner.
-- Copie des définitions du serveur, sans boss ni histoire ; tests/FenetreDonjon.spec.lua contrôle qu'elles concordent.

export type Fiche = {
	id: string,
	nameKey: string,
	levelMin: number,
	materials: { [string]: { string } },
}

local Vitrine: { Fiche } = {
	{
		id = "cave_qui_respire",
		nameKey = "donjon_cave_nom",
		levelMin = 8,
		materials = {
			histoire = { "cuir_gris", "fer_brut", "fil_lin" },
			normale = { "cuir_gris", "lingot_fer", "fer_brut", "fil_lin" },
			heroique = { "cuir_gris", "lingot_fer", "braise_pure", "fer_brut", "fil_lin" },
		},
	},
	{
		id = "souterrains_de_la_sylve",
		nameKey = "donjon_sylve_nom",
		levelMin = 20,
		materials = {
			histoire = { "cuir_tanne", "bois_cendre", "fil_lin" },
			normale = { "cuir_tanne", "planche_cendre", "bois_cendre", "fil_lin" },
			heroique = { "cuir_tanne", "planche_cendre", "braise_pure", "bois_cendre", "fil_lin" },
		},
	},
	{
		id = "galeries_du_phare",
		nameKey = "donjon_phare_nom",
		levelMin = 30,
		materials = {
			histoire = { "cuir_tanne", "fer_brut", "fil_lin" },
			normale = { "cuir_tanne", "lingot_fer", "fer_brut", "fil_lin" },
			heroique = { "cuir_tanne", "lingot_fer", "braise_pure", "fer_brut", "fil_lin" },
		},
	},
}

return Vitrine
