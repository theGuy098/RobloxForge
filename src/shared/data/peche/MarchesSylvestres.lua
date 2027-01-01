--!strict
-- Pêche : Marches Sylvestres (lac Miroir, Sylve, fleuve d'Aube) (lacs et rivières seulement : la mer n'est pas pêchable). Poissons de MaterialCatalog.
-- `level` : niveau de référence de l'eau pour l'expérience. Raccord : docs/reprise/branchement/recolte_regions.md.

local C = require("./Commun")

return {
	region = "marches_sylvestres",
	weatherRegion = "sylve_grise",
	level = 25,
	fish = {
		C.fish(
			"poisson_truite",
			6,
			0.45,
			9,
			{ courant = 3, gue = 1.5 },
			{ { 6, 12 } },
			0.35,
			{ clair = 1.3 }
		),
		C.fish(
			"poisson_perche",
			7,
			0.35,
			8,
			{ courant = 2, calme = 2, gue = 1 },
			{ { 9, 18 } },
			0.4,
			nil
		),
		C.fish(
			"poisson_brochet",
			4,
			0.65,
			13,
			{ gue = 2, courant = 2, calme = 2 },
			{ { 5, 8 }, { 18, 22 } },
			0.3,
			{ nuageux = 1.5 }
		),
		C.fish(
			"poisson_saumon",
			4,
			0.7,
			14,
			{ courant = 2, fosse = 2, profond = 1 },
			{ { 5, 9 } },
			0.3,
			{ pluie = 2 }
		),
		C.fish(
			"poisson_anguille",
			4,
			0.55,
			12,
			{ fosse = 2, calme = 1.5, profond = 2, gue = 0.5 },
			{ { 21, 24 }, { 0, 5 } },
			0.2,
			{ pluie = 2 }
		),
		C.fish(
			"poisson_hareng",
			3,
			0.4,
			9,
			{ profond = 3, fosse = 2, calme = 1 },
			nil,
			1,
			{ brouillard = 1.5 }
		),
		C.fish(
			"poisson_maquereau",
			2,
			0.5,
			10,
			{ courant = 1, profond = 2, calme = 1 },
			{ { 11, 17 } },
			0.4,
			nil
		),
		C.fish("poisson_thon", 1, 0.75, 15, { profond = 2, fosse = 1 }, { { 5, 8 } }, 0.3, nil),
	},
}
