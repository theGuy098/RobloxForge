--!strict
-- Poses clés des attaques des esprits et autres flottants (voir poses/Attaque), par-dessus leur flottement de repos.
-- Bras* : rx positif lève devant, rz positif écarte. Positions en part de la hauteur.

return {
	ruee = {
		A = {
			Corps = { z = 0.2, y = 0.05, rx = 0.25 },
			["Bras*"] = { rx = -0.7, rz = 0.4 },
			Tete = { rx = -0.2 },
		},
		V = { Corps = { rx = -0.55 }, ["Bras*"] = { rx = 1.5, rz = -0.05 }, Tete = { rx = 0.4 } },
		F = { Corps = { rx = 0.2, y = -0.04 }, ["Bras*"] = { rx = 0.4, rz = 0.8 } },
	},
	bond = {
		saut = 0.5,
		tangage = { 0.2, -0.35 },
		A = {
			Corps = { y = -0.12, z = 0.08, rx = -0.15 },
			["Bras*"] = { rx = -0.6, rz = 0.3 },
			E = { x = 0.06, y = -0.12, z = 0.06 },
		},
		V = { ["Bras*"] = { rx = 2.2, rz = 0.3 }, E = { y = 0.06 } },
		F = {
			Corps = { y = -0.12, rx = -0.15 },
			["Bras*"] = { rx = 0.7, rz = 0.4 },
			E = { x = 0.07, y = -0.13, z = 0.07 },
		},
	},
	roulade = {
		tour = 2,
		contre = 0.6,
		A = { Corps = { z = 0.12, y = 0.05 }, ["Bras*"] = { rx = 0.8, rz = -0.1 } },
		V = { Corps = { rx = -0.3 }, ["Bras*"] = { rz = 1.2 } },
		F = { Corps = { rx = 0.1 }, ["Bras*"] = { rz = 0.6 } },
	},
	-- Il s'élève, bras au ciel, puis fond en piqué.
	plongeon = {
		A = {
			Corps = { y = 0.45, z = 0.1, rx = 0.2 },
			["Bras*"] = { rx = 2.3, rz = 0.4 },
			Tete = { rx = -0.3 },
		},
		V = { Corps = { y = 0.18, rx = -0.75 }, ["Bras*"] = { rx = 2.2 }, Tete = { rx = 0.5 } },
		F = { Corps = { y = -0.06, rx = -0.1 }, ["Bras*"] = { rx = 0.8, rz = 0.5 } },
	},
	balayage = {
		detente = 0.15,
		A = {
			Corps = { z = 0.12, ry = -0.7, rx = 0.05 },
			Tete = { ry = 0.6 },
			BrasD = { rx = 0.6, rz = 1.35 },
			BrasG = { rx = 1.0, rz = 0.3 },
		},
		F = {
			Corps = { z = -0.18, ry = 0.7, rx = -0.15 },
			Tete = { ry = -0.55 },
			BrasD = { rx = 1.45, rz = -0.35 },
			BrasG = { rx = -0.5, rz = -0.6 },
		},
	},
	coup_de_tete = {
		A = {
			Corps = { z = 0.15, rx = 0.3 },
			Tete = { rx = 0.25 },
			["Bras*"] = { rx = -0.6, rz = 0.3 },
		},
		F = {
			Corps = { z = -0.3, rx = -0.45 },
			Tete = { rx = -0.15 },
			["Bras*"] = { rx = -0.8, rz = 0.3 },
		},
	},
	balayage_queue = "tournoiement",
	-- Bras ouverts, puis ils se referment : l'étreinte tient et secoue.
	morsure_tenue = {
		tenue = 0.38,
		A = { Corps = { z = 0.12, y = 0.08, rx = 0.2 }, ["Bras*"] = { rx = 1.1, rz = 1.1 } },
		F = {
			Corps = { z = -0.28, rx = -0.25 },
			["Bras*"] = { rx = 1.5, rz = -0.3 },
			Tete = { rx = -0.1 },
		},
		secoue = { { os = "Corps", champ = "ry", amp = 0.22, hz = 4, quand = "f" } },
	},
	coup_sol = {
		choc = 0.04,
		detente = 0.14,
		A = {
			Corps = { y = 0.3, rx = 0.2, z = 0.08 },
			["Bras*"] = { rx = 2.8, rz = 0.1 },
			Tete = { rx = -0.25 },
		},
		F = {
			Corps = { y = -0.13, rx = -0.4, z = -0.12 },
			["Bras*"] = { rx = 1.0 },
			Tete = { rx = 0.35 },
			E = { x = 0.07, y = -0.12, z = 0.07 },
		},
	},
	souffle = {
		tenue = 0.34,
		A = {
			Corps = { z = 0.12, y = 0.06, rx = 0.3 },
			Tete = { rx = 0.3 },
			["Bras*"] = { rx = -0.6, rz = 0.6 },
			E = { x = 0.08, y = 0.05, z = 0.08 },
		},
		F = {
			Corps = { z = -0.18, rx = -0.35 },
			Tete = { rx = 0.1 },
			["Bras*"] = { rx = -0.6, rz = 0.8 },
		},
		secoue = { { os = "Corps", champ = "ry", amp = 0.3, hz = 1.7, quand = "f" } },
	},
	-- Un bras vise, l'autre s'arme derrière la tête, puis il lance et recule.
	tir = {
		recul = 0.12,
		tenue = 0.14,
		A = {
			Corps = { z = 0.1, ry = -0.5, rx = 0.12 },
			Tete = { ry = 0.45 },
			BrasD = { rx = 2.6, rz = 0.6 },
			BrasG = { rx = 1.4 },
		},
		F = {
			Corps = { z = -0.18, ry = 0.45, rx = -0.25 },
			Tete = { ry = -0.4, rx = 0.1 },
			BrasD = { rx = 1.35, rz = -0.15 },
			BrasG = { rx = -0.6, rz = -0.3 },
		},
	},
	rayon = {
		tenue = 0.32,
		A = {
			Corps = { y = 0.1, rx = 0.1 },
			["Bras*"] = { rx = 0.9, rz = 0.9 },
			Tete = { rx = -0.1 },
			E = { x = 0.05, y = -0.04, z = 0.05 },
		},
		F = { Corps = { y = 0.08, z = 0.08, rx = -0.08 }, ["Bras*"] = { rx = 1.55, rz = -0.15 } },
		secoue = { { os = "Corps", champ = "rz", amp = 0.04, hz = 13, quand = "af" } },
	},
	cri = {
		tenue = 0.38,
		A = {
			Corps = { y = -0.08, rx = -0.35 },
			Tete = { rx = -0.3 },
			["Bras*"] = { rx = 1.3, rz = -0.25 },
			E = { x = 0.05, y = -0.1, z = 0.05 },
		},
		F = {
			Corps = { y = 0.16, rx = 0.35 },
			Tete = { rx = 0.35 },
			["Bras*"] = { rx = -0.3, rz = 1.25 },
			E = { x = 0.03, y = 0.08, z = 0.03 },
		},
		secoue = { { os = "Corps", champ = "rz", amp = 0.05, hz = 11, quand = "f" } },
	},
	invocation = {
		tenue = 0.24,
		A = {
			Corps = { y = 0.25, rx = 0.15 },
			Tete = { rx = 0.3 },
			["Bras*"] = { rx = 2.3, rz = 0.7 },
		},
		F = {
			Corps = { y = 0.02, rx = -0.2 },
			Tete = { rx = -0.2 },
			["Bras*"] = { rx = 0.6, rz = 0.9 },
		},
		secoue = {
			{ os = "Corps", champ = "rz", amp = 0.12, hz = 1.4, quand = "a" },
			{ os = "Bras*", champ = "rx", amp = 0.15, hz = 2.8, quand = "a" },
		},
	},
	tournoiement = {
		tour = 2,
		contre = 0.7,
		detente = 0.2,
		A = { Corps = { y = -0.04 }, ["Bras*"] = { rx = 0.9, rz = -0.1 }, Tete = { ry = 0.5 } },
		F = { Corps = { y = 0.08, rz = 0.08 }, ["Bras*"] = { rz = 1.4 } },
	},
	estocade = {
		tenue = 0.18,
		A = {
			Corps = { z = 0.2, ry = -0.6, rx = 0.05 },
			Tete = { ry = 0.55 },
			BrasD = { rx = -1.0, rz = 0.2 },
			BrasG = { rx = 1.45 },
		},
		F = {
			Corps = { z = -0.32, ry = 0.5, rx = -0.25 },
			Tete = { ry = -0.45, rx = 0.15 },
			BrasD = { rx = 1.75 },
			BrasG = { rx = -0.9, rz = -0.2 },
		},
	},
	piqure = "estocade",
	pietinement = "coup_sol",
}
