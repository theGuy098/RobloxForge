--!strict
-- Pêche : Couronne Blanche (lac de Cime, rivière Blanche) (lacs et rivières seulement : la mer n'est pas pêchable). Poissons de MaterialCatalog.
-- `level` : niveau de référence de l'eau pour l'expérience. Raccord : docs/reprise/branchement/recolte_regions.md.

local C = require("./Commun")

return {
	region = "couronne_blanche",
	weatherRegion = "couronne_blanche",
	level = 110,
	fish = {
		C.fish(
			"poisson_esturgeon",
			3,
			0.85,
			20,
			{ fosse = 2, profond = 2, courant = 1 },
			{ { 5, 10 } },
			0.4,
			nil
		),
		C.fish(
			"poisson_lamproie",
			3,
			0.6,
			13,
			{ courant = 2, fosse = 2, gue = 0.5, calme = 1 },
			{ { 0, 8 } },
			0.5,
			nil
		),
		C.fish(
			"poisson_homard",
			3,
			0.6,
			13,
			{ profond = 2, fosse = 1, calme = 1, courant = 0.5 },
			{ { 20, 24 }, { 0, 5 } },
			0.5,
			nil
		),
		C.fish("poisson_moule", 3, 0.2, 6, { gue = 3, calme = 2, courant = 1 }, nil, 1, nil),
		C.fish(
			"poisson_huitre",
			2,
			0.2,
			6,
			{ gue = 1, calme = 2, profond = 2, courant = 0.5 },
			nil,
			1,
			nil
		),
		C.fish(
			"poisson_saumon",
			4,
			0.7,
			14,
			{ courant = 3, fosse = 2, gue = 1 },
			{ { 5, 12 } },
			0.5,
			{ pluie = 1.5 }
		),
		C.fish(
			"poisson_truite",
			4,
			0.45,
			9,
			{ courant = 3, gue = 2, calme = 1 },
			{ { 6, 14 } },
			0.5,
			nil
		),
		C.fish(
			"poisson_calmar",
			1.5,
			0.65,
			14,
			{ profond = 2, fosse = 1 },
			{ { 21, 24 }, { 0, 5 } },
			0.2,
			nil
		),
	},
}
