--!strict
-- Pêche : Steppes d'Ocre (lac des Salines, rivière d'Ocre) (lacs et rivières seulement : la mer n'est pas pêchable). Poissons de MaterialCatalog.
-- `level` : niveau de référence de l'eau pour l'expérience. Raccord : docs/reprise/branchement/recolte_regions.md.

local C = require("./Commun")

return {
	region = "steppes_d_ocre",
	weatherRegion = "champs_de_sel",
	level = 60,
	fish = {
		C.fish(
			"poisson_carpe",
			3,
			0.5,
			12,
			{ fosse = 2, calme = 3, profond = 2 },
			{ { 5, 9 }, { 17, 22 } },
			0.4,
			nil
		),
		C.fish(
			"poisson_perche",
			3,
			0.35,
			8,
			{ courant = 2, calme = 2, gue = 2 },
			{ { 9, 18 } },
			0.4,
			nil
		),
		C.fish(
			"poisson_tanche",
			4,
			0.3,
			8,
			{ calme = 3, gue = 1.5, profond = 1, courant = 0.5 },
			{ { 11, 17 } },
			0.4,
			{ clair = 1.5 }
		),
		C.fish(
			"poisson_silure",
			3.5,
			0.9,
			19,
			{ fosse = 2, profond = 2, courant = 0.5 },
			{ { 21, 24 }, { 0, 5 } },
			0.3,
			{ orage = 2 }
		),
		C.fish(
			"poisson_esturgeon",
			2,
			0.85,
			20,
			{ fosse = 2, profond = 2, courant = 0.5 },
			{ { 5, 10 } },
			0.4,
			{ brouillard = 2 }
		),
		C.fish(
			"poisson_raie",
			2,
			0.6,
			13,
			{ profond = 2, courant = 1, calme = 1, gue = 1 },
			nil,
			1,
			nil
		),
		C.fish(
			"poisson_lamproie",
			1.5,
			0.6,
			13,
			{ courant = 2, fosse = 2, gue = 0.5 },
			{ { 0, 6 } },
			0.4,
			nil
		),
		C.fish("poisson_sardine", 3, 0.2, 6, { gue = 2, calme = 2, courant = 1 }, nil, 1, nil),
	},
}
