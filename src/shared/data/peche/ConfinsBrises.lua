--!strict
-- Pêche : Confins Brisés (ruisseau des Titans, Sylve haute) (lacs et rivières seulement : la mer n'est pas pêchable). Poissons de MaterialCatalog.
-- `level` : niveau de référence de l'eau pour l'expérience. Raccord : docs/reprise/branchement/recolte_regions.md.

local C = require("./Commun")

return {
	region = "confins_brises",
	weatherRegion = "antique_couronne",
	level = 175,
	fish = {
		C.fish(
			"poisson_meduse",
			4,
			0.3,
			8,
			{ calme = 2, courant = 1, fosse = 2, profond = 2 },
			{ { 19, 24 }, { 0, 6 } },
			0.4,
			nil
		),
		C.fish("poisson_algue", 3, 0.15, 5, { gue = 3, calme = 2, courant = 1 }, nil, 1, nil),
		C.fish(
			"poisson_perle_d_huitre",
			1,
			0.3,
			9,
			{ gue = 1, courant = 1, fosse = 1, profond = 1 },
			{ { 5, 8 } },
			0.4,
			nil
		),
		C.fish(
			"poisson_huitre",
			4,
			0.2,
			6,
			{ gue = 2, courant = 2, calme = 1, fosse = 1 },
			nil,
			1,
			nil
		),
		C.fish(
			"poisson_poulpe",
			3,
			0.75,
			16,
			{ fosse = 2, courant = 1, profond = 1 },
			nil,
			1,
			{ orage = 1.5 }
		),
		C.fish(
			"poisson_lamproie",
			2,
			0.6,
			13,
			{ courant = 2, fosse = 2, gue = 0.5 },
			{ { 0, 8 } },
			0.5,
			nil
		),
		C.fish(
			"poisson_silure",
			2,
			0.9,
			19,
			{ fosse = 2, profond = 2, courant = 0.5 },
			{ { 19, 24 }, { 0, 6 } },
			0.4,
			nil
		),
	},
}
