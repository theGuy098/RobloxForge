--!strict
-- Poses clés des attaques des gelées (voir poses/Attaque). Un seul corps : tout se lit dans sa forme (E : part de
-- largeur, hauteur et profondeur en plus ou en moins) et son inclinaison.

return {
	ruee = {
		A = { Corps = { z = 0.12, rx = 0.2 }, E = { x = 0.12, y = -0.22, z = 0.1 } },
		V = { Corps = { rx = -0.25 }, E = { x = -0.15, y = -0.05, z = 0.35 } },
		F = { Corps = { rx = 0.18 }, E = { x = 0.2, y = 0.1, z = -0.2 } },
		secoue = { { os = "Corps", champ = "rz", amp = 0.06, hz = 6, quand = "av" } },
	},
	-- Aplatie comme une crêpe, puis étirée en l'air, puis écrasée.
	bond = {
		saut = 0.75,
		tangage = { 0.2, -0.25 },
		A = { Corps = { z = 0.08 }, E = { x = 0.28, y = -0.45, z = 0.28 } },
		V = { E = { x = -0.2, y = 0.4, z = -0.15 } },
		F = { E = { x = 0.4, y = -0.45, z = 0.4 } },
		secoue = { { os = "Corps", champ = "rz", amp = 0.05, hz = 6, quand = "a" } },
	},
	roulade = {
		roule = true,
		A = { Corps = { z = 0.14, rx = 0.3 }, E = { x = 0.1, y = 0.05, z = -0.12 } },
		V = { Corps = { y = 0.06 }, E = { x = -0.08, y = 0.05, z = 0.05 } },
		F = { Corps = { rx = -0.15 }, E = { x = 0.25, y = -0.25, z = 0.2 } },
	},
	plongeon = {
		saut = 0.5,
		tangage = { 0.35, -0.6 },
		A = { Corps = { rx = 0.35, z = 0.1 }, E = { x = -0.18, y = 0.4, z = -0.18 } },
		V = { E = { x = -0.12, y = 0.2, z = 0.05 } },
		F = { E = { x = 0.4, y = -0.45, z = 0.4 } },
	},
	balayage = {
		detente = 0.16,
		A = { Corps = { ry = -0.8, rx = 0.12, rz = -0.25 }, E = { x = 0.1, y = 0.1, z = -0.05 } },
		F = {
			Corps = { ry = 0.8, rx = -0.15, rz = 0.25, z = -0.15 },
			E = { x = 0.35, y = -0.25, z = 0.15 },
		},
	},
	coup_de_tete = {
		A = { Corps = { rx = 0.4, z = 0.12 }, E = { x = -0.05, y = 0.18, z = -0.08 } },
		F = { Corps = { rx = -0.5, z = -0.22 }, E = { x = 0.05, y = 0.08, z = 0.15 } },
	},
	balayage_queue = "tournoiement",
	-- Elle se dresse en vague, retombe sur la proie et la malaxe.
	morsure_tenue = {
		tenue = 0.38,
		A = { Corps = { rx = 0.3, z = 0.12 }, E = { x = 0.05, y = 0.4, z = -0.2 } },
		F = { Corps = { rx = -0.3, z = -0.28 }, E = { x = 0.2, y = -0.28, z = 0.35 } },
		secoue = {
			{ os = "E", champ = "x", amp = 0.1, hz = 5, quand = "f" },
			{ os = "Corps", champ = "ry", amp = 0.2, hz = 5, quand = "f" },
		},
	},
	coup_sol = {
		choc = 0.05,
		detente = 0.14,
		A = { Corps = { y = 0.12 }, E = { x = -0.22, y = 0.55, z = -0.22 } },
		F = { E = { x = 0.5, y = -0.52, z = 0.5 } },
	},
	souffle = {
		tenue = 0.34,
		A = { Corps = { rx = 0.25, z = 0.08 }, E = { x = 0.28, y = 0.22, z = 0.2 } },
		F = { Corps = { rx = -0.3, z = -0.15 }, E = { x = -0.1, y = -0.12, z = 0.3 } },
		secoue = { { os = "Corps", champ = "ry", amp = 0.35, hz = 1.7, quand = "f" } },
	},
	-- Elle se tasse et se gonfle, penchée en arrière, puis crache en s'étirant et recule.
	tir = {
		recul = 0.18,
		tenue = 0.12,
		A = { Corps = { rx = 0.38, z = 0.12 }, E = { x = 0.25, y = -0.2, z = 0.12 } },
		F = { Corps = { rx = -0.4, z = -0.15 }, E = { x = -0.2, y = 0.22, z = 0.2 } },
		secoue = { { os = "E", champ = "x", amp = 0.04, hz = 7, quand = "a" } },
	},
	rayon = {
		tenue = 0.32,
		A = { Corps = { rx = 0.1 }, E = { x = 0.2, y = -0.25, z = 0.15 } },
		F = { Corps = { rx = -0.15, z = 0.08 }, E = { x = -0.15, y = 0.15, z = 0.2 } },
		secoue = { { os = "Corps", champ = "rz", amp = 0.05, hz = 12, quand = "af" } },
	},
	cri = {
		tenue = 0.38,
		A = { Corps = { rx = -0.2 }, E = { x = 0.2, y = -0.38, z = 0.2 } },
		F = { Corps = { rx = 0.25 }, E = { x = 0.05, y = 0.4, z = 0.05 } },
		secoue = { { os = "E", champ = "x", amp = 0.07, hz = 10, quand = "f" } },
	},
	invocation = {
		tenue = 0.22,
		A = { Corps = { y = 0.05 }, E = { x = -0.15, y = 0.45, z = -0.15 } },
		F = { E = { x = 0.4, y = -0.4, z = 0.4 } },
		secoue = { { os = "Corps", champ = "rz", amp = 0.18, hz = 1.5, quand = "a" } },
	},
	tournoiement = {
		tour = 2,
		contre = 0.8,
		detente = 0.2,
		A = { E = { x = -0.12, y = 0.18, z = -0.12 } },
		F = { E = { x = 0.35, y = -0.25, z = 0.1 } },
	},
	estocade = "coup_de_tete",
	piqure = "coup_de_tete",
	pietinement = "coup_sol",
}
