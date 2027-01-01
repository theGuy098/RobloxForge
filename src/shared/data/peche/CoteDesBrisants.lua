--!strict
-- Pêche : Côte des Brisants (fleuve des Brisants, rivière d'Ocre) (lacs et rivières seulement : la mer n'est pas pêchable). Poissons de MaterialCatalog.
-- `level` : niveau de référence de l'eau pour l'expérience. Raccord : docs/reprise/branchement/recolte_regions.md.

local C = require("./Commun")

return {
	region = "cote_des_brisants",
	weatherRegion = "clair",
	level = 35,
	fish = {
		C.fish(
			"poisson_saumon",
			5,
			0.7,
			14,
			{ courant = 2, fosse = 2 },
			{ { 5, 9 } },
			0.3,
			{ pluie = 2 }
		),
		C.fish(
			"poisson_anguille",
			5,
			0.55,
			12,
			{ fosse = 2, gue = 1, courant = 1 },
			{ { 21, 24 }, { 0, 5 } },
			0.2,
			{ pluie = 2 }
		),
		C.fish(
			"poisson_maquereau",
			4,
			0.5,
			10,
			{ courant = 2, gue = 1, fosse = 1 },
			{ { 11, 17 } },
			0.4,
			nil
		),
		C.fish("poisson_morue", 3, 0.6, 13, { fosse = 2, courant = 1 }, nil, 1, { nuageux = 1.3 }),
		C.fish(
			"poisson_bar",
			4,
			0.55,
			11,
			{ courant = 2, gue = 2, fosse = 1 },
			{ { 16, 21 } },
			0.4,
			nil
		),
		C.fish(
			"poisson_dorade",
			3,
			0.5,
			10,
			{ courant = 1, fosse = 2, gue = 0.5 },
			{ { 8, 14 } },
			0.4,
			{ clair = 1.5 }
		),
		C.fish("poisson_sole", 2, 0.45, 9, { gue = 2, courant = 1 }, { { 18, 24 } }, 0.4, nil),
	},
}
