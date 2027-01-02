--!strict
-- Poses clés des attaques des crabes, insectes, araignées et scorpions (voir poses/Attaque). « Avant » : la paire de
-- pattes avant, « Toutes » : toutes les pattes ; Cuisse* : rz positif lève, ry positif avance. PinceBras* : ry
-- négatif ouvre, positif referme vers l'avant. Racine porte tout le corps (part de la hauteur).

local TREPIGNE = { os = "ToutesCuisse*", champ = "ry", amp = 0.28, hz = 4, quand = "v" }

return {
	ruee = {
		A = {
			Racine = { z = 0.15, rx = -0.1, y = -0.05 },
			["PinceBras*"] = { ry = -0.5, rz = 0.35 },
			["PinceMain*"] = { ry = -0.5 },
			["AvantCuisse*"] = { rz = 0.4 },
			Tete = { rx = 0.15 },
			Queue1 = { rx = -0.3 },
			Dard = { rx = 0.4 },
		},
		V = {
			Racine = { rx = -0.12 },
			["PinceBras*"] = { ry = 0.5, rz = 0.2 },
			Mandibules = { rx = 0.4 },
		},
		F = {
			Racine = { rx = 0.16 },
			["PinceBras*"] = { ry = -0.4, rz = 0.3 },
			["ToutesCuisse*"] = { ry = 0.2 },
		},
		secoue = { TREPIGNE, { os = "Racine", champ = "rz", amp = 0.06, hz = 5, quand = "av" } },
	},
	bond = {
		saut = 0.6,
		tangage = { 0.3, -0.25 },
		choc = 0.05,
		A = {
			Racine = { y = -0.12, z = 0.08 },
			["ToutesCuisse*"] = { rz = 0.3 },
			["ToutesTarse*"] = { rz = -0.35 },
			["PinceBras*"] = { ry = 0.4 },
		},
		V = {
			["ToutesCuisse*"] = { rz = -0.4 },
			["ToutesTarse*"] = { rz = -0.4 },
			["PinceBras*"] = { ry = -0.4, rz = 0.5 },
		},
		F = {
			Racine = { y = -0.14 },
			["ToutesCuisse*"] = { rz = 0.35 },
			["ToutesTarse*"] = { rz = -0.4 },
			["PinceBras*"] = { ry = 0.3 },
		},
	},
	-- Pattes et pinces rentrées, il devient une boule de carapace.
	roulade = {
		roule = true,
		centre = 0.5,
		A = {
			Racine = { z = 0.14, rx = 0.2 },
			["ToutesCuisse*"] = { rz = -0.35 },
			["ToutesTarse*"] = { rz = -0.6 },
			["PinceBras*"] = { ry = 0.7, rz = -0.1 },
			["PinceMain*"] = { ry = 0.5 },
			Tete = { rx = -0.3 },
		},
		V = {
			["ToutesCuisse*"] = { rz = -0.9 },
			["ToutesTarse*"] = { rz = -1.2 },
			["PinceBras*"] = { ry = 0.9, rz = -0.3 },
			["PinceMain*"] = { ry = 0.6 },
			Queue1 = { rx = -0.6 },
			Queue2 = { rx = -0.6 },
			Tete = { rx = -0.4 },
		},
		F = {
			Racine = { y = -0.05 },
			["ToutesCuisse*"] = { rz = 0.25 },
			["PinceBras*"] = { ry = -0.4, rz = 0.4 },
		},
		secoue = { { os = "Racine", champ = "rz", amp = 0.1, hz = 3, quand = "f" } },
	},
	plongeon = {
		saut = 0.5,
		tangage = { 0.4, -0.4 },
		A = {
			Racine = { rx = 0.45, y = 0.12 },
			["AvantCuisse*"] = { rz = 0.6, ry = 0.3 },
			["PinceBras*"] = { rz = 0.7, ry = -0.3 },
		},
		V = {
			["ToutesCuisse*"] = { rz = -0.2 },
			["PinceBras*"] = { ry = 0.4 },
			["AvantCuisse*"] = { ry = 0.5 },
		},
		F = {
			Racine = { y = -0.12, rx = -0.1 },
			["ToutesCuisse*"] = { rz = 0.3 },
			["PinceBras*"] = { ry = 0.4 },
		},
	},
	-- Une pince partie loin sur le côté fauche tout l'avant.
	balayage = {
		detente = 0.15,
		A = {
			Racine = { ry = -0.55, z = 0.1, rz = 0.08 },
			PinceBrasD = { ry = -0.8, rz = 0.45 },
			PinceMainD = { ry = -0.6 },
			PinceBrasG = { ry = -0.4 },
			AvCuisseD = { ry = -0.4, rz = 0.5 },
			P1CuisseD = { ry = -0.3, rz = 0.4 },
			Tete = { ry = 0.3 },
		},
		F = {
			Racine = { ry = 0.55, z = -0.18, rz = -0.08 },
			PinceBrasD = { ry = 0.9 },
			PinceMainD = { ry = 0.6 },
			PinceBrasG = { ry = 0.2 },
			AvCuisseD = { ry = 0.8 },
			P1CuisseD = { ry = 0.7 },
			Tete = { ry = -0.3 },
			Mandibules = { rx = 0.5 },
		},
	},
	coup_de_tete = {
		A = {
			Racine = { z = 0.16, rx = -0.25 },
			Tete = { rx = -0.35 },
			["PinceBras*"] = { ry = -0.4 },
			Mandibules = { rx = 0.4 },
		},
		F = {
			Racine = { z = -0.2, rx = 0.35 },
			Tete = { rx = 0.4 },
			["AvantCuisse*"] = { rz = 0.35 },
			["PinceBras*"] = { ry = 0.2, rz = 0.4 },
		},
	},
	balayage_queue = {
		tour = 1,
		contre = 0.55,
		detente = 0.2,
		A = {
			Racine = { y = -0.05 },
			Queue1 = { ry = -0.5 },
			Queue2 = { ry = -0.4 },
			["PinceBras*"] = { ry = 0.3 },
		},
		F = {
			Racine = { rz = 0.1 },
			Queue1 = { ry = 0.4, rx = 0.3 },
			Queue2 = { ry = 0.3, rx = 0.3 },
			["PinceBras*"] = { ry = -0.4 },
		},
	},
	-- Pinces grandes ouvertes et levées, puis elles se referment devant et serrent.
	morsure_tenue = {
		tenue = 0.38,
		A = {
			Racine = { z = 0.16, rx = 0.22, y = 0.05 },
			["PinceBras*"] = { ry = -0.75, rz = 0.5 },
			["PinceMain*"] = { ry = -0.7 },
			["AvantCuisse*"] = { rz = 0.5, ry = -0.2 },
			Mandibules = { rx = 0.6 },
			Tete = { rx = 0.15 },
		},
		F = {
			Racine = { z = -0.24, rx = -0.1 },
			["PinceBras*"] = { ry = 0.75, rz = -0.05 },
			["PinceMain*"] = { ry = 0.75 },
			["AvantCuisse*"] = { ry = 0.75 },
			Mandibules = { rx = -0.2 },
		},
		secoue = {
			{ os = "Racine", champ = "ry", amp = 0.14, hz = 4.5, quand = "f" },
			{ os = "Racine", champ = "rz", amp = 0.06, hz = 4.5, quand = "f" },
		},
	},
	-- Tout l'avant se dresse, pinces au ciel, puis s'abat.
	coup_sol = {
		choc = 0.05,
		tenue = 0.14,
		A = {
			Racine = { rx = 0.55, y = 0.16, z = 0.12 },
			["PinceBras*"] = { rz = 0.9, ry = 0.1 },
			["PinceMain*"] = { ry = -0.4 },
			["AvantCuisse*"] = { rz = 0.7, ry = 0.3 },
			Tete = { rx = -0.3 },
		},
		F = {
			Racine = { rx = -0.15, y = -0.1, z = -0.12 },
			["PinceBras*"] = { rz = -0.3, ry = 0.25 },
			["AvantCuisse*"] = { ry = 0.4 },
			["ToutesCuisse*"] = { rz = 0.15 },
		},
	},
	souffle = {
		tenue = 0.34,
		A = {
			Racine = { rx = 0.3, z = 0.12 },
			["PinceBras*"] = { ry = -0.5, rz = 0.2 },
			E = { x = 0.06, y = 0.07, z = 0.05 },
		},
		F = {
			Racine = { rx = -0.12, z = -0.14 },
			["PinceBras*"] = { ry = -0.6, rz = 0.3 },
			Tete = { rx = 0.2 },
			Mandibules = { rx = 0.6 },
		},
		secoue = { { os = "Racine", champ = "ry", amp = 0.25, hz = 1.7, quand = "f" } },
	},
	tir = {
		recul = 0.14,
		tenue = 0.12,
		A = {
			Racine = { rx = 0.35, z = 0.12, y = -0.03 },
			["PinceBras*"] = { ry = -0.45 },
			Queue1 = { rx = 0.35 },
			Queue2 = { rx = 0.3 },
			Dard = { rx = 0.5 },
			E = { x = 0.06, y = 0, z = 0.04 },
		},
		F = {
			Racine = { rx = -0.1, z = -0.12 },
			["PinceBras*"] = { ry = 0.2, rz = 0.2 },
			Queue1 = { rx = -0.5 },
			Queue2 = { rx = -0.45 },
			Dard = { rx = -0.7 },
			Mandibules = { rx = 0.6 },
		},
	},
	rayon = {
		tenue = 0.32,
		A = {
			Racine = { y = -0.08 },
			["ToutesCuisse*"] = { rz = 0.2 },
			["PinceBras*"] = { ry = -0.6, rz = 0.3 },
		},
		F = {
			Racine = { y = -0.04, z = 0.1, rx = 0.06 },
			["PinceBras*"] = { ry = 0.55 },
			Mandibules = { rx = 0.6 },
		},
		secoue = { { os = "Racine", champ = "rz", amp = 0.035, hz = 13, quand = "af" } },
	},
	cri = {
		tenue = 0.38,
		A = {
			Racine = { rx = -0.2, y = -0.08 },
			["PinceBras*"] = { ry = 0.7 },
			Tete = { rx = -0.3 },
		},
		F = {
			Racine = { rx = 0.4, y = 0.1 },
			["PinceBras*"] = { ry = -0.5, rz = 0.85 },
			["PinceMain*"] = { ry = -0.5 },
			["AvantCuisse*"] = { rz = 0.6 },
			Tete = { rx = 0.3 },
			Mandibules = { rx = 0.6 },
		},
		secoue = {
			{ os = "PinceMain*", champ = "ry", amp = 0.35, hz = 7, quand = "f" },
			{ os = "Racine", champ = "rz", amp = 0.05, hz = 11, quand = "f" },
		},
	},
	invocation = {
		tenue = 0.22,
		A = {
			Racine = { rx = 0.4, y = 0.12 },
			["PinceBras*"] = { rz = 0.95, ry = -0.2 },
			["AvantCuisse*"] = { rz = 0.6 },
			Tete = { rx = 0.25 },
		},
		F = {
			Racine = { rx = -0.15, y = -0.1 },
			["PinceBras*"] = { rz = -0.2, ry = -0.3 },
			["ToutesCuisse*"] = { rz = 0.2 },
		},
		secoue = { { os = "Racine", champ = "rz", amp = 0.12, hz = 1.4, quand = "a" } },
	},
	tournoiement = {
		tour = 2,
		contre = 0.7,
		detente = 0.2,
		A = {
			Racine = { y = -0.08 },
			["PinceBras*"] = { ry = 0.7 },
			["ToutesCuisse*"] = { rz = 0.2 },
		},
		F = {
			Racine = { y = 0.06 },
			["PinceBras*"] = { ry = -0.7, rz = 0.2 },
			["PinceMain*"] = { ry = -0.4 },
			["ToutesCuisse*"] = { rz = 0.1 },
		},
	},
	-- Une pince ramenée en arrière, l'autre en garde, puis elle part droit devant.
	estocade = {
		A = {
			Racine = { z = 0.2, ry = -0.45 },
			PinceBrasD = { ry = -0.7, rz = 0.15 },
			PinceMainD = { ry = -0.7 },
			PinceBrasG = { ry = 0.5 },
			P1CuisseD = { ry = -0.4, rz = 0.4 },
			AvCuisseD = { ry = -0.4, rz = 0.4 },
		},
		F = {
			Racine = { z = -0.28, ry = 0.4 },
			PinceBrasD = { ry = 0.45 },
			PinceMainD = { ry = 0.6 },
			P1CuisseD = { ry = 0.8 },
			AvCuisseD = { ry = 0.8 },
		},
	},
	-- Le dard se lève derrière, puis passe par-dessus le corps. Sans queue, tout le corps bascule.
	piqure = {
		A = {
			Racine = { z = 0.14, rx = -0.12 },
			Queue1 = { rx = 0.4 },
			Queue2 = { rx = 0.35 },
			Dard = { rx = 0.5 },
			["PinceBras*"] = { ry = -0.4 },
			["AvantCuisse*"] = { rz = 0.45 },
		},
		F = {
			Racine = { z = -0.2, rx = -0.22 },
			Queue1 = { rx = -0.6 },
			Queue2 = { rx = -0.55 },
			Dard = { rx = -0.9 },
			["PinceBras*"] = { ry = 0.4 },
			["AvantCuisse*"] = { ry = 0.6 },
		},
	},
	-- M1 : une pince (ou une patte avant), puis l'autre.
	pince = {
		A = {
			Racine = { z = 0.12, ry = -0.25, rx = 0.08 },
			PinceBrasD = { ry = -0.6, rz = 0.4 },
			PinceMainD = { ry = -0.6 },
			P1CuisseD = { rz = 0.5 },
			AvCuisseD = { rz = 0.5 },
			Mandibules = { rx = 0.5 },
		},
		F = {
			Racine = { z = -0.2, ry = 0.25, rx = -0.06 },
			PinceBrasD = { ry = 0.6 },
			PinceMainD = { ry = 0.75 },
			P1CuisseD = { ry = 0.7 },
			AvCuisseD = { ry = 0.7 },
			Mandibules = { rx = -0.2 },
		},
	},
	pietinement = "coup_sol",
}
