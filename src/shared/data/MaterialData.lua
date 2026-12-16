--!strict
-- Matériaux (données) : famille, niveau (1 à 8) et source indicative. Provisoire, extensible.

local MaterialData = {
	materials = {
		{ id = "fer_brut", family = "minerai", level = 1 },
		{ id = "lingot_fer", family = "metal", level = 2 },
		{ id = "bois_cendre", family = "bois", level = 1 },
		{ id = "planche_cendre", family = "bois", level = 2 },
		{ id = "cuir_gris", family = "cuir", level = 1 },
		{ id = "fil_lin", family = "tissu", level = 1 },
		{ id = "braise_pure", family = "essence", level = 3 },
		{ id = "cristal_givre", family = "gemme", level = 3 },
		{ id = "herbe_pale", family = "herbe", level = 1 },
		{ id = "farine_cendre", family = "cereale", level = 1 },
		{ id = "tissu_lin", family = "tissu", level = 2 },
		{ id = "cuir_tanne", family = "cuir", level = 2 },
	},
}

return MaterialData
