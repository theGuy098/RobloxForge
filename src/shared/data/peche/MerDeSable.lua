--!strict
-- Pêche : Mer de Sable (grande oasis, oued, fleuve d'Aube) (lacs et rivières seulement : la mer n'est pas pêchable). Poissons de MaterialCatalog.
-- `level` : niveau de référence de l'eau pour l'expérience. Raccord : docs/reprise/branchement/recolte_regions.md.

local C = require("./Commun")

return {
	region = "mer_de_sable",
	weatherRegion = "sablerune",
	level = 85,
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
			"poisson_silure",
			3,
			0.9,
			19,
			{ fosse = 2, profond = 2, courant = 0.5 },
			{ { 19, 24 }, { 0, 6 } },
			0.4,
			nil
		),
		C.fish(
			"poisson_lamproie",
			4,
			0.6,
			13,
			{ courant = 2, fosse = 2, gue = 0.5, calme = 1 },
			{ { 0, 8 } },
			0.5,
			nil
		),
		C.fish(
			"poisson_crevette",
			4,
			0.25,
			7,
			{ gue = 3, calme = 2, courant = 1 },
			{ { 18, 24 }, { 0, 6 } },
			0.4,
			nil
		),
		C.fish(
			"poisson_homard",
			2,
			0.6,
			13,
			{ profond = 2, fosse = 1, calme = 1 },
			{ { 20, 24 }, { 0, 5 } },
			0.4,
			nil
		),
		C.fish(
			"poisson_carpe",
			3,
			0.5,
			12,
			{ calme = 3, gue = 1, courant = 1, profond = 1 },
			nil,
			1,
			nil
		),
		C.fish(
			"poisson_tanche",
			3,
			0.3,
			8,
			{ calme = 2, gue = 2, courant = 1 },
			{ { 11, 17 } },
			0.4,
			{ clair = 1.5 }
		),
	},
}
