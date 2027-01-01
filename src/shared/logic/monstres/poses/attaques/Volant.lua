--!strict
-- Poses clés des attaques des volants (voir poses/Attaque). « Corps » porte tout le corps. Aile* : rz positif monte,
-- ry positif ramène vers l'avant ; Serre* : rx positif tend les serres devant. Positions en part de la hauteur.

local BAT = { os = "Aile*", champ = "rz", amp = 0.16, hz = 5, quand = "af" }

return {
	-- Il monte, ailes hautes, puis pique ailes repliées et se redresse au ras du sol.
	plongeon = {
		A = {
			Corps = { y = 0.6, z = 0.15, rx = 0.3 },
			["Aile*"] = { rz = 0.95 },
			["BoutAile*"] = { rz = 0.35 },
			["Serre*"] = { rx = -0.6 },
			Tete = { rx = -0.35 },
		},
		V = {
			Corps = { y = 0.3, rx = -0.6 },
			["Aile*"] = { rz = 0.45, ry = -0.85 },
			["BoutAile*"] = { ry = -0.4 },
			["Serre*"] = { rx = -0.9 },
			Tete = { rx = 0.35 },
		},
		F = {
			Corps = { y = 0.14, rx = 0.45 },
			["Aile*"] = { rz = 0.75, ry = 0.35 },
			["Serre*"] = { rx = 0.7 },
			Tete = { rx = -0.3 },
		},
		secoue = { { os = "Aile*", champ = "rz", amp = 0.2, hz = 5, quand = "af" } },
	},
	ruee = {
		A = {
			Corps = { y = 0.25, z = 0.2, rx = 0.15 },
			["Aile*"] = { rz = 0.8, ry = -0.35 },
			["BoutAile*"] = { rz = 0.3 },
			["Serre*"] = { rx = -0.7 },
			Tete = { rx = -0.15 },
		},
		V = {
			Corps = { y = 0.22, rx = -0.3 },
			["Aile*"] = { rz = 0.3, ry = -0.35 },
			["Serre*"] = { rx = -0.9 },
			Tete = { rx = 0.25 },
		},
		F = {
			Corps = { y = 0.12, rx = 0.35 },
			["Aile*"] = { rz = 0.7, ry = 0.3 },
			["Serre*"] = { rx = 0.4 },
		},
		secoue = { { os = "Aile*", champ = "rz", amp = 0.45, hz = 5, quand = "av" } },
	},
	bond = {
		saut = 0.45,
		tangage = { 0.3, -0.2 },
		A = {
			Corps = { y = -0.08, z = 0.08, rx = -0.2 },
			["Aile*"] = { rz = 0.9 },
			["Serre*"] = { rx = 0.3 },
			Tete = { rx = 0.25 },
		},
		V = { ["Aile*"] = { rz = -0.2 }, ["Serre*"] = { rx = 1.0 } },
		F = {
			Corps = { y = -0.06, rx = -0.1 },
			["Aile*"] = { rz = 0.75 },
			["Serre*"] = { rx = 0.25 },
		},
	},
	-- Vrille : ailes serrées, le corps tourne sur sa longueur.
	roulade = {
		tour = 1,
		axe = "rz",
		contre = 0.35,
		A = {
			Corps = { y = 0.35, rx = 0.15 },
			["Aile*"] = { rz = 0.8 },
			["Serre*"] = { rx = -0.7 },
		},
		V = {
			Corps = { y = 0.4, rx = -0.25 },
			["Aile*"] = { ry = -0.9, rz = 0.1 },
			["Serre*"] = { rx = -0.9 },
		},
		F = { Corps = { y = 0.12, rx = 0.25 }, ["Aile*"] = { rz = 0.7 } },
		secoue = { BAT },
	},
	-- Cabré, ailes ouvertes en arrière, puis elles claquent ensemble vers l'avant : une rafale.
	balayage = {
		detente = 0.14,
		A = {
			Corps = { y = 0.32, z = 0.1, rx = 0.42 },
			["Aile*"] = { rz = 0.7, ry = -0.65 },
			["BoutAile*"] = { rz = 0.3, ry = -0.3 },
			["Serre*"] = { rx = -0.2 },
			Tete = { rx = -0.3 },
		},
		F = {
			Corps = { y = 0.24, z = -0.12, rx = 0.12 },
			["Aile*"] = { rz = -0.05, ry = 1.0 },
			["BoutAile*"] = { ry = 0.4 },
			["Serre*"] = { rx = 0.3 },
			Tete = { rx = -0.15 },
		},
		secoue = { { os = "Aile*", champ = "rz", amp = 0.14, hz = 5, quand = "a" } },
	},
	-- Bec : la tête part de côté et fauche, le corps suit, une aile basse.
	coup_de_tete = {
		detente = 0.14,
		A = {
			Corps = { y = 0.28, z = 0.12, ry = -0.45, rx = 0.2, rz = -0.15 },
			["Aile*"] = { rz = 0.8 },
			Tete = { ry = -0.5, rx = 0.3 },
			["Serre*"] = { rx = -0.6 },
		},
		F = {
			Corps = { y = 0.1, z = -0.3, ry = 0.4, rx = -0.3, rz = 0.2 },
			["Aile*"] = { rz = 0.45 },
			Tete = { ry = 0.45, rx = -0.2 },
			["Serre*"] = { rx = -0.7 },
		},
		secoue = { BAT },
	},
	balayage_queue = {
		tour = 1,
		contre = 0.5,
		detente = 0.2,
		A = { Corps = { y = 0.22, rx = 0.1 }, ["Aile*"] = { rz = 0.65 }, Tete = { ry = 0.5 } },
		F = { Corps = { y = 0.18, rx = 0.3 }, ["Aile*"] = { rz = 0.35 }, ["Serre*"] = { rx = 0.4 } },
		secoue = { BAT },
	},
	-- Serres en avant : il agrippe, bat des ailes et tire sa prise.
	morsure_tenue = {
		tenue = 0.38,
		A = {
			Corps = { y = 0.5, z = 0.14, rx = -0.1 },
			["Aile*"] = { rz = 0.95 },
			["BoutAile*"] = { rz = 0.3 },
			["Serre*"] = { rx = -0.7 },
		},
		F = {
			Corps = { y = 0.2, z = -0.38, rx = 0.5 },
			["Aile*"] = { rz = 0.6, ry = -0.2 },
			["Serre*"] = { rx = 1.1 },
			Tete = { rx = -0.5 },
		},
		secoue = {
			{ os = "Aile*", champ = "rz", amp = 0.4, hz = 6, quand = "f" },
			{ os = "Corps", champ = "ry", amp = 0.14, hz = 4, quand = "f" },
		},
	},
	-- Très haut, puis il se laisse tomber ailes ouvertes : le sol encaisse.
	coup_sol = {
		detente = 0.16,
		choc = 0.05,
		A = {
			Corps = { y = 0.8, rx = 0.15 },
			["Aile*"] = { rz = 1.0 },
			["Serre*"] = { rx = 0.5 },
			Tete = { rx = -0.35 },
		},
		F = {
			Corps = { y = -0.05, z = -0.1, rx = -0.12 },
			["Aile*"] = { rz = -0.15 },
			["Serre*"] = { rx = 0.35 },
			Tete = { rx = 0.25 },
			E = { x = 0.06, y = -0.1, z = 0.06 },
		},
		secoue = { { os = "Aile*", champ = "rz", amp = 0.18, hz = 4, quand = "a" } },
	},
	souffle = {
		tenue = 0.34,
		A = {
			Corps = { y = 0.35, z = 0.12, rx = 0.4 },
			["Aile*"] = { rz = 0.85 },
			Tete = { rx = 0.4 },
			["Serre*"] = { rx = -0.5 },
			E = { x = 0.05, y = 0.04, z = 0.03 },
		},
		F = {
			Corps = { y = 0.32, z = -0.15, rx = -0.22 },
			["Aile*"] = { rz = 0.4, ry = -0.2 },
			Tete = { rx = -0.25 },
			["Serre*"] = { rx = -0.8 },
		},
		secoue = {
			{ os = "Aile*", champ = "rz", amp = 0.35, hz = 4.5, quand = "f" },
			{ os = "Corps", champ = "ry", amp = 0.25, hz = 1.7, quand = "f" },
		},
	},
	tir = {
		recul = 0.14,
		tenue = 0.12,
		A = {
			Corps = { y = 0.35, z = 0.14, rx = 0.35 },
			["Aile*"] = { rz = 0.9 },
			Tete = { rx = 0.4 },
			["Serre*"] = { rx = -0.5 },
		},
		F = {
			Corps = { y = 0.3, z = -0.14, rx = -0.15 },
			["Aile*"] = { rz = 0.1, ry = -0.35 },
			Tete = { rx = -0.4 },
			["Serre*"] = { rx = -0.6 },
		},
		secoue = { BAT },
	},
	rayon = {
		tenue = 0.32,
		A = {
			Corps = { y = 0.35, rx = 0.05 },
			["Aile*"] = { rz = 0.2, ry = 0.55 },
			Tete = { rx = -0.15 },
			["Serre*"] = { rx = -0.7 },
		},
		F = {
			Corps = { y = 0.35, z = 0.1, rx = 0.05 },
			["Aile*"] = { rz = 0.45, ry = -0.5 },
			["Serre*"] = { rx = -0.8 },
		},
		secoue = {
			{ os = "Corps", champ = "rz", amp = 0.05, hz = 13, quand = "af" },
			{ os = "Aile*", champ = "rz", amp = 0.12, hz = 5, quand = "af" },
		},
	},
	-- Tassé, ailes serrées devant lui, puis dressé ailes grandes ouvertes, bec au ciel.
	cri = {
		tenue = 0.38,
		A = {
			Corps = { y = 0.1, z = 0.06, rx = -0.3 },
			["Aile*"] = { rz = -0.25, ry = 0.6 },
			Tete = { rx = -0.45 },
		},
		F = {
			Corps = { y = 0.25, rx = 0.4 },
			["Aile*"] = { rz = 0.75, ry = -0.15 },
			["BoutAile*"] = { rz = 0.2 },
			Tete = { rx = 0.35 },
			["Serre*"] = { rx = 0.2 },
		},
		secoue = {
			{ os = "Tete", champ = "rz", amp = 0.09, hz = 12, quand = "f" },
			{ os = "Aile*", champ = "rz", amp = 0.09, hz = 9, quand = "f" },
		},
	},
	invocation = {
		tenue = 0.22,
		A = {
			Corps = { y = 0.45, rx = 0.35 },
			["Aile*"] = { rz = 1.0, ry = 0.2 },
			["BoutAile*"] = { rz = 0.4 },
			Tete = { rx = 0.35 },
		},
		F = {
			Corps = { y = 0.2, rx = -0.1 },
			["Aile*"] = { rz = -0.25, ry = 0.3 },
			Tete = { rx = -0.3 },
		},
		secoue = { { os = "Corps", champ = "rz", amp = 0.12, hz = 1.4, quand = "a" }, BAT },
	},
	tournoiement = {
		tour = 2,
		contre = 0.7,
		detente = 0.2,
		A = {
			Corps = { y = 0.35, rx = 0.1 },
			["Aile*"] = { rz = 0.7, ry = 0.5 },
			["Serre*"] = { rx = -0.4 },
		},
		F = {
			Corps = { y = 0.3, rz = 0.15 },
			["Aile*"] = { rz = 0.12, ry = -0.15 },
			["Serre*"] = { rx = 0.5 },
		},
	},
	-- Dard : le corps se courbe et l'arrière passe devant.
	piqure = {
		A = {
			Corps = { y = 0.4, z = 0.16, rx = -0.3 },
			["Aile*"] = { rz = 0.6 },
			Tete = { rx = 0.2 },
		},
		F = {
			Corps = { y = 0.2, z = -0.3, rx = 0.85 },
			["Aile*"] = { rz = 0.65 },
			Tete = { rx = -0.45 },
		},
		secoue = { BAT },
	},
	estocade = "coup_de_tete",
	pietinement = "coup_sol",
}
