--!strict
-- Pêche : Terres de Braise (rivière de Braise) (lacs et rivières seulement : la mer n'est pas pêchable). Poissons de MaterialCatalog.
-- `level` : niveau de référence de l'eau pour l'expérience. Raccord : docs/reprise/branchement/recolte_regions.md.

local C = require("./Commun")

return {
	region = "terres_de_braise",
	weatherRegion = "cendres_vives",
	level = 135,
	fish = {
		C.fish(
			"poisson_silure",
			4,
			0.9,
			19,
			{ fosse = 2, courant = 1, profond = 2 },
			{ { 19, 24 }, { 0, 6 } },
			0.4,
			nil
		),
		C.fish(
			"poisson_lamproie",
			4,
			0.6,
			13,
			{ courant = 2, fosse = 2, gue = 1 },
			{ { 0, 8 } },
			0.5,
			nil
		),
		C.fish("poisson_crabe", 3, 0.45, 10, { gue = 3, courant = 1 }, nil, 1, { pluie = 1.5 }),
		C.fish(
			"poisson_poulpe",
			4,
			0.75,
			16,
			{ fosse = 2, courant = 1, profond = 1, gue = 0.5 },
			nil,
			1,
			{ orage = 1.5 }
		),
		C.fish(
			"poisson_calmar",
			3,
			0.65,
			14,
			{ fosse = 2, courant = 1, profond = 1 },
			{ { 19, 24 }, { 0, 6 } },
			0.5,
			nil
		),
		C.fish("poisson_huitre", 2, 0.2, 6, { gue = 2, courant = 1, calme = 1 }, nil, 1, nil),
		C.fish(
			"poisson_algue",
			2,
			0.15,
			5,
			{ gue = 2, calme = 2, courant = 1, fosse = 0.5 },
			nil,
			1,
			nil
		),
	},
}
