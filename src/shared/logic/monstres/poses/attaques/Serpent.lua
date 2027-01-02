--!strict
-- Poses clés des attaques des serpents (voir poses/Attaque). C1 (bas du cou) à C4 (juste sous la tête) plient le cou
-- dressé : rx positif cambre en arrière, négatif jette en avant, rz penche. S6 et S7 : la queue. Racine déplace tout.

return {
	-- Cou replié en S, tête basse, puis il file tête tendue.
	ruee = {
		A = {
			C1 = { rx = 0.35 },
			C2 = { rx = 0.45 },
			C3 = { rx = -0.3 },
			C4 = { rx = -0.55 },
			S6 = { ry = 0.4 },
			S7 = { ry = 0.5 },
			Racine = { z = 0.08 },
		},
		V = {
			C1 = { rx = -0.4 },
			C2 = { rx = -0.35 },
			C3 = { rx = -0.1 },
			C4 = { rx = 0.85 },
			Machoire = { rx = -0.7 },
		},
		F = { C1 = { rx = 0.25 }, C2 = { rx = 0.2 }, C4 = { rx = -0.35 }, S6 = { ry = -0.3 } },
		secoue = {
			{ os = "S6", champ = "ry", amp = 0.45, hz = 4, quand = "v" },
			{ os = "S7", champ = "ry", amp = 0.5, hz = 4, quand = "v" },
			{ os = "Racine", champ = "ry", amp = 0.12, hz = 4, quand = "v" },
		},
	},
	bond = {
		saut = 0.4,
		tangage = { 0.25, -0.3 },
		A = {
			C1 = { rx = -0.6 },
			C2 = { rx = 0.9 },
			C3 = { rx = 0.35 },
			C4 = { rx = -0.6 },
			S6 = { ry = 0.5 },
			S7 = { ry = 0.6 },
		},
		V = { C1 = { rx = -0.3 }, C2 = { rx = -0.3 }, C4 = { rx = 0.5 }, Machoire = { rx = -0.9 } },
		F = { C1 = { rx = -0.45 }, C2 = { rx = -0.35 }, C3 = { rx = -0.1 }, C4 = { rx = 0.8 } },
	},
	-- Il ne peut pas rouler : il se visse et avance en tournant.
	roulade = {
		tour = 2,
		contre = 0.6,
		A = { C1 = { rx = -0.4 }, C2 = { rx = 0.6 }, C3 = { rx = 0.3 }, C4 = { rx = -0.5 } },
		V = { C1 = { rx = -0.3 }, C2 = { rx = -0.2 }, C4 = { rx = 0.4 } },
		F = { C1 = { rx = 0.1 }, C4 = { rx = -0.1 } },
	},
	-- Dressé de toute sa hauteur, puis il s'abat de tout son long.
	plongeon = {
		saut = 0.12,
		A = {
			Racine = { y = 0.12 },
			C1 = { rx = 0.15 },
			C2 = { rx = 0.2 },
			C3 = { rx = 0.1 },
			C4 = { rx = -0.6 },
			Machoire = { rx = -0.5 },
		},
		V = {
			C1 = { rx = -0.6 },
			C2 = { rx = -0.5 },
			C3 = { rx = -0.2 },
			C4 = { rx = 0.7 },
			Machoire = { rx = -0.9 },
		},
		F = { C1 = { rx = -0.65 }, C2 = { rx = -0.45 }, C3 = { rx = -0.15 }, C4 = { rx = 1.0 } },
	},
	-- Le cou se couche d'un côté puis fauche au ras du sol jusqu'à l'autre.
	balayage = {
		detente = 0.16,
		A = {
			C1 = { rz = -0.35, rx = 0.1 },
			C2 = { rz = -0.4, rx = 0.15 },
			C3 = { rz = -0.2 },
			C4 = { rz = 0.55, rx = -0.25 },
			S6 = { ry = 0.4 },
		},
		F = {
			C1 = { rz = 0.4, rx = -0.45 },
			C2 = { rz = 0.4, rx = -0.4 },
			C3 = { rz = 0.15, rx = -0.1 },
			C4 = { rz = -0.5, rx = 0.75 },
			S6 = { ry = -0.4 },
			Machoire = { rx = -0.6 },
		},
	},
	coup_de_tete = "balayage",
	balayage_queue = {
		tour = 1,
		contre = 0.6,
		detente = 0.2,
		A = {
			C1 = { rx = 0.2 },
			C2 = { rx = 0.25 },
			C4 = { rx = -0.35, ry = 0.4 },
			S6 = { ry = -0.6 },
			S7 = { ry = -0.6 },
		},
		F = { C1 = { rx = -0.2 }, C4 = { rx = 0.2 }, S6 = { ry = 0.35 }, S7 = { ry = 0.35 } },
	},
	morsure_tenue = {
		tenue = 0.38,
		A = {
			C1 = { rx = 0.25 },
			C2 = { rx = 0.45 },
			C3 = { rx = 0.1 },
			C4 = { rx = -0.7 },
			Machoire = { rx = -0.95 },
			Racine = { z = 0.05 },
			S6 = { ry = 0.3 },
		},
		F = {
			C1 = { rx = -0.35 },
			C2 = { rx = -0.3 },
			C3 = { rx = -0.15 },
			C4 = { rx = 0.75 },
			Racine = { z = -0.12 },
			S6 = { ry = -0.25 },
		},
		secoue = {
			{ os = "C3", champ = "rz", amp = 0.22, hz = 5, quand = "f" },
			{ os = "C4", champ = "ry", amp = 0.35, hz = 5, quand = "f" },
		},
	},
	coup_sol = {
		choc = 0.03,
		detente = 0.14,
		A = {
			Racine = { y = 0.1 },
			C1 = { rx = 0.25 },
			C2 = { rx = 0.3 },
			C3 = { rx = 0.1 },
			C4 = { rx = -0.45 },
			S6 = { ry = 0.35 },
		},
		F = {
			C1 = { rx = -0.65 },
			C2 = { rx = -0.55 },
			C3 = { rx = -0.2 },
			C4 = { rx = 1.2 },
			S7 = { ry = 0.5 },
		},
	},
	souffle = {
		tenue = 0.34,
		A = {
			C1 = { rx = 0.25 },
			C2 = { rx = 0.35 },
			C3 = { rx = 0.25 },
			C4 = { rx = -0.45 },
			E = { x = 0.07, y = 0.03, z = 0.05 },
		},
		F = {
			C1 = { rx = -0.25 },
			C2 = { rx = -0.3 },
			C3 = { rx = -0.25 },
			C4 = { rx = 0.75 },
			Machoire = { rx = -0.95 },
		},
		secoue = {
			{ os = "C2", champ = "rz", amp = 0.28, hz = 1.7, quand = "f" },
			{ os = "C4", champ = "rx", amp = 0.05, hz = 13, quand = "f" },
		},
	},
	tir = {
		recul = 0.05,
		tenue = 0.12,
		A = {
			C1 = { rx = 0.3 },
			C2 = { rx = 0.4 },
			C3 = { rx = 0.2 },
			C4 = { rx = -0.6 },
			S6 = { ry = 0.3 },
		},
		F = {
			C1 = { rx = -0.2 },
			C2 = { rx = -0.3 },
			C3 = { rx = -0.3 },
			C4 = { rx = 0.85 },
			Machoire = { rx = -0.95 },
		},
	},
	rayon = {
		tenue = 0.32,
		A = { C1 = { rx = -0.3 }, C2 = { rx = 0.45 }, C3 = { rx = 0.1 }, C4 = { rx = -0.2 } },
		F = {
			C1 = { rx = -0.15 },
			C2 = { rx = 0.3 },
			C3 = { rx = -0.1 },
			C4 = { rx = 0 },
			Machoire = { rx = -0.95 },
		},
		secoue = { { os = "C4", champ = "rz", amp = 0.06, hz = 13, quand = "af" } },
	},
	-- Tête au sol, puis il se redresse d'un coup et siffle vers le ciel.
	cri = {
		tenue = 0.38,
		A = { C1 = { rx = -0.35 }, C2 = { rx = -0.3 }, C3 = { rx = -0.1 }, C4 = { rx = 0.55 } },
		F = {
			C1 = { rx = 0.12 },
			C2 = { rx = 0.2 },
			C3 = { rx = 0.2 },
			C4 = { rx = 0.35 },
			Machoire = { rx = -0.95 },
			Racine = { y = 0.05 },
		},
		secoue = {
			{ os = "C4", champ = "rz", amp = 0.08, hz = 11, quand = "f" },
			{ os = "S7", champ = "ry", amp = 0.4, hz = 8, quand = "af" },
		},
	},
	-- Danse du cobra, puis il salue jusqu'à terre.
	invocation = {
		tenue = 0.22,
		A = { C1 = { rx = 0.1 }, C2 = { rx = 0.1 }, C4 = { rx = -0.1 } },
		F = { C1 = { rx = -0.45 }, C2 = { rx = -0.4 }, C3 = { rx = -0.2 }, C4 = { rx = 0.4 } },
		secoue = {
			{ os = "C1", champ = "rz", amp = 0.3, hz = 1.4, quand = "a" },
			{ os = "C3", champ = "rz", amp = -0.4, hz = 1.4, quand = "a" },
		},
	},
	tournoiement = {
		tour = 2,
		contre = 0.8,
		detente = 0.2,
		A = {
			C1 = { rx = -0.3 },
			C2 = { rx = 0.5 },
			C3 = { rx = 0.2 },
			C4 = { rx = -0.4 },
			S6 = { ry = -0.6 },
			S7 = { ry = -0.6 },
		},
		F = {
			C1 = { rx = -0.35 },
			C2 = { rx = -0.3 },
			C4 = { rx = 0.6 },
			S6 = { ry = 0.25 },
			S7 = { ry = 0.25 },
		},
	},
	estocade = "morsure_tenue",
	piqure = "morsure_tenue",
	pietinement = "coup_sol",
}
