--!strict
-- Pêche : Basses-Fanges (fleuve des Fanges, lac des Fanges) (lacs et rivières seulement : la mer n'est pas pêchable). Poissons de MaterialCatalog.
-- `level` : niveau de référence de l'eau pour l'expérience. Raccord : docs/reprise/branchement/recolte_regions.md.

local C = require("./Commun")

return {
	region = "basses_fanges",
	weatherRegion = "brume_noire",
	level = 50,
	fish = {
		C.fish(
			"poisson_anguille",
			6,
			0.55,
			12,
			{ fosse = 2, calme = 2, profond = 1, gue = 1 },
			{ { 19, 24 }, { 0, 5 } },
			0.3,
			{ pluie = 2 }
		),
		C.fish(
			"poisson_tanche",
			4,
			0.3,
			8,
			{ calme = 3, gue = 1.5, profond = 1, courant = 0.5 },
			{ { 11, 17 } },
			0.4,
			nil
		),
		C.fish(
			"poisson_silure",
			3,
			0.9,
			19,
			{ fosse = 2, profond = 2, courant = 0.5 },
			{ { 21, 24 }, { 0, 5 } },
			0.2,
			{ orage = 2 }
		),
		C.fish(
			"poisson_lamproie",
			2.5,
			0.6,
			13,
			{ courant = 2, fosse = 2, calme = 0.5 },
			{ { 0, 6 } },
			0.4,
			nil
		),
		C.fish(
			"poisson_crabe",
			2,
			0.45,
			10,
			{ gue = 3, calme = 1, courant = 0.5 },
			nil,
			1,
			{ pluie = 1.5 }
		),
		C.fish("poisson_morue", 3, 0.6, 13, { fosse = 1, courant = 2, profond = 1 }, nil, 1, nil),
		C.fish(
			"poisson_bar",
			3,
			0.55,
			11,
			{ courant = 2, calme = 1, gue = 1 },
			{ { 16, 21 } },
			0.4,
			nil
		),
	},
}
