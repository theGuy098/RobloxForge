--!strict
-- Pêche : Verte Démesure (rivière Verte) (lacs et rivières seulement : la mer n'est pas pêchable). Poissons de MaterialCatalog.
-- `level` : niveau de référence de l'eau pour l'expérience. Raccord : docs/reprise/branchement/recolte_regions.md.

local C = require("./Commun")

return {
	region = "verte_demesure",
	weatherRegion = "col_noir",
	level = 120,
	fish = {
		C.fish(
			"poisson_silure",
			4,
			0.9,
			19,
			{ fosse = 2, courant = 0.5, profond = 2 },
			{ { 19, 24 }, { 0, 6 } },
			0.4,
			{ orage = 2 }
		),
		C.fish(
			"poisson_lamproie",
			4,
			0.6,
			13,
			{ courant = 2, fosse = 2, gue = 0.5 },
			{ { 0, 8 } },
			0.5,
			nil
		),
		C.fish(
			"poisson_crabe",
			4,
			0.45,
			10,
			{ gue = 3, courant = 1, fosse = 0.5 },
			nil,
			1,
			{ pluie = 1.5 }
		),
		C.fish("poisson_moule", 2, 0.2, 6, { gue = 2, courant = 1, calme = 1 }, nil, 1, nil),
		C.fish(
			"poisson_huitre",
			3,
			0.2,
			6,
			{ gue = 1, courant = 2, fosse = 1, calme = 1 },
			nil,
			1,
			nil
		),
		C.fish(
			"poisson_poulpe",
			2,
			0.75,
			16,
			{ fosse = 2, courant = 1, profond = 1 },
			{ { 20, 24 }, { 0, 6 } },
			0.4,
			nil
		),
		C.fish(
			"poisson_anguille",
			4,
			0.55,
			12,
			{ fosse = 2, courant = 1, gue = 1, calme = 1 },
			{ { 21, 24 }, { 0, 5 } },
			0.3,
			{ pluie = 2 }
		),
	},
}
