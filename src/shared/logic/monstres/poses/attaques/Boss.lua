--!strict
-- Poses propres aux boss du Val d'Aube et du chapitre 1 (voir poses/Attaque) : le Dormeur, le Vieux Crabe-Roi, le
-- Meunier Fendu. Chaque geste donne sa pose par squelette ; `defaut` : geste commun si le modèle en a un autre.

return {
	-- Le Dormeur --------------------------------------------------------------------------------------------------
	-- Lourde patte levée jusqu'au-dessus de la tête, tenue, puis abattue en travers.
	dormeur_patte = {
		defaut = "balayage",
		Quadrupede = {
			detente = 0.18,
			tenue = 0.2,
			choc = 0.02,
			A = {
				Racine = { rx = 0.42, y = 0.15, z = 0.3, ry = -0.35, rz = 0.1 },
				Poitrine = { ry = -0.25, rz = 0.2 },
				Cou = { ry = 0.35 },
				Tete = { rx = -0.25, ry = 0.15 },
				SolAvD = { x = 0.55, y = 2.0, z = -0.1, rx = 0.9 },
				SolAvG = { x = -0.15 },
				["SolAr*"] = { x = 0.2 },
			},
			F = {
				Racine = { rx = -0.04, y = -0.2, z = -0.3, ry = 0.35 },
				Poitrine = { ry = 0.3, rz = -0.15 },
				Cou = { ry = -0.3 },
				SolAvD = { x = -0.5, z = -0.5 },
				SolAvG = { x = -0.25, z = -0.2 },
				["SolAr*"] = { x = 0.15 },
				Machoire = { rx = -0.5 },
			},
		},
	},
	-- Les flancs gonflent, gonflent, la tête rentre ; puis un très long souffle à plat ventre.
	dormeur_souffle = {
		defaut = "souffle",
		Quadrupede = {
			tenue = 0.4,
			detente = 0.16,
			A = {
				Racine = { z = 0.4, y = 0.15, rx = 0.18 },
				Poitrine = { rx = 0.15 },
				Cou = { rx = 0.45 },
				Tete = { rx = 0.1 },
				["SolAv*"] = { x = 0.3 },
				["SolAr*"] = { x = 0.25 },
				E = { x = 0.22, y = 0.12, z = 0.06 },
			},
			F = {
				Racine = { z = -0.35, y = -0.55, rx = -0.05 },
				Cou = { rx = -0.1 },
				Tete = { rx = 0.1 },
				Machoire = { rx = -0.95 },
				["SolAv*"] = { x = 0.4, z = -0.35 },
				["SolAr*"] = { x = 0.3, z = 0.15 },
				Queue1 = { rx = -0.4 },
				E = { x = -0.06, y = -0.06, z = 0.05 },
			},
			secoue = {
				{ os = "Tete", champ = "rx", amp = 0.05, hz = 12, quand = "f" },
				{ os = "Racine", champ = "rz", amp = 0.03, hz = 9, quand = "f" },
			},
		},
	},
	-- Tout le corps tremble, dos rond ; puis il se secoue d'un grand coup d'échine qui fait tomber les pierres.
	dormeur_eboulis = {
		defaut = "coup_sol",
		Quadrupede = {
			choc = 0.03,
			detente = 0.14,
			A = {
				Racine = { y = -0.5, z = 0.1 },
				Colonne = { rx = -0.12 },
				Poitrine = { rx = -0.12 },
				Cou = { rx = -0.45 },
				Tete = { rx = -0.2 },
				["SolAv*"] = { x = 0.3 },
				["SolAr*"] = { x = 0.3 },
			},
			F = {
				Racine = { y = 0.3, rx = 0.1 },
				Colonne = { rx = 0.12 },
				Cou = { rx = 0.5 },
				Tete = { rx = 0.25 },
				Machoire = { rx = -0.7 },
				["SolAv*"] = { x = 0.3 },
				["SolAr*"] = { x = 0.3 },
				Queue1 = { rx = -0.7 },
			},
			secoue = {
				{ os = "Racine", champ = "rz", amp = 0.055, hz = 9, quand = "a" },
				{ os = "Racine", champ = "x", amp = 0.02, hz = 9, quand = "a" },
				{ os = "Racine", champ = "rz", amp = 0.12, hz = 5, quand = "f" },
				{ os = "Tete", champ = "rz", amp = 0.25, hz = 5, quand = "f" },
			},
		},
	},
	-- Le sursaut : debout de toute sa hauteur, il chancelle, et retombe de tout son long.
	dormeur_sursaut = {
		defaut = "coup_sol",
		Quadrupede = {
			detente = 0.22,
			tenue = 0.24,
			choc = 0.06,
			A = {
				Racine = { rx = 1.05, y = 0.85, z = 0.55 },
				["SolAv*"] = { y = 2.7, z = 0.1, x = 0.45, rx = 0.7 },
				["SolAr*"] = { x = 0.3 },
				Cou = { rx = -0.25 },
				Tete = { rx = -0.45 },
				Machoire = { rx = -0.9 },
				Queue1 = { rx = 0.5 },
			},
			F = {
				Racine = { rx = -0.05, y = -0.25, z = -0.3 },
				["SolAv*"] = { z = -0.45, x = 0.35 },
				["SolAr*"] = { x = 0.25, z = 0.05 },
				Cou = { rx = 0.35 },
				Queue1 = { rx = -0.7 },
				E = { x = 0.07, y = -0.07, z = 0.05 },
			},
			secoue = { { os = "Racine", champ = "rz", amp = 0.09, hz = 1.3, quand = "a" } },
		},
	},

	-- Le Vieux Crabe-Roi ------------------------------------------------------------------------------------------
	-- Pinces au-dessus de la couronne ; elles claquent deux fois dans le vide, puis s'abattent ensemble.
	crabe_claquement = {
		defaut = "coup_sol",
		Crustace = {
			choc = 0.04,
			tenue = 0.16,
			A = {
				Racine = { rx = 0.32, y = 0.08, z = 0.12 },
				["PinceBras*"] = { rz = 0.95, ry = -0.1 },
				["PinceMain*"] = { ry = -0.35 },
			},
			F = {
				Racine = { rx = -0.16, y = -0.08, z = -0.2 },
				["PinceBras*"] = { rz = -0.25, ry = 0.6 },
				["PinceMain*"] = { ry = 0.8 },
			},
			secoue = { { os = "PinceMain*", champ = "ry", amp = 0.5, hz = 3.2, quand = "a" } },
		},
	},
	-- Il se tourne de flanc, se tasse, puis balaie de toute la carapace.
	crabe_carapace = {
		defaut = "balayage",
		Crustace = {
			detente = 0.2,
			tenue = 0.18,
			A = {
				Racine = { ry = -1.0, y = -0.1, z = 0.18, rz = -0.12 },
				["PinceBras*"] = { ry = 0.8, rz = -0.05 },
				["ToutesCuisse*"] = { rz = 0.25 },
				Tete = { ry = 0.5 },
			},
			F = {
				Racine = { ry = 0.95, z = -0.24, rz = 0.18 },
				["PinceBras*"] = { ry = -0.3, rz = 0.2 },
				PinceBrasD = { ry = 0.6 },
				["ToutesCuisse*"] = { ry = 0.2 },
			},
		},
	},
	-- Pinces écartées en croix, il pivote sur place, puis les plante de chaque côté.
	crabe_croix = {
		defaut = "tournoiement",
		Crustace = {
			choc = 0.05,
			tenue = 0.22,
			A = {
				Racine = { rx = 0.18, y = 0.1 },
				["PinceBras*"] = { ry = -0.95, rz = 0.75 },
				["PinceMain*"] = { ry = -0.7 },
				["AvantCuisse*"] = { rz = 0.55 },
			},
			F = {
				Racine = { rx = -0.05, y = -0.12 },
				["PinceBras*"] = { ry = -0.9, rz = -0.4 },
				["ToutesCuisse*"] = { rz = 0.3 },
			},
			secoue = { { os = "Racine", champ = "ry", amp = 0.2, hz = 1.2, quand = "a" } },
		},
	},
	-- Une seule pince, énorme, armée loin derrière : le crochet.
	crabe_crochet = {
		defaut = "estocade",
		Crustace = {
			detente = 0.16,
			tenue = 0.2,
			A = {
				Racine = { ry = -0.8, z = 0.22, rz = 0.14, rx = 0.08 },
				PinceBrasD = { ry = -0.95, rz = 0.6 },
				PinceMainD = { ry = -0.8 },
				PinceBrasG = { ry = 0.6, rz = 0.1 },
				Tete = { ry = 0.4 },
			},
			F = {
				Racine = { ry = 0.75, z = -0.3, rz = -0.12 },
				PinceBrasD = { ry = 0.95 },
				PinceMainD = { ry = 0.9 },
				PinceBrasG = { ry = -0.5 },
			},
		},
	},

	-- Le Meunier Fendu --------------------------------------------------------------------------------------------
	-- Bras en croix comme des ailes de moulin : ils tournent dans le plan du corps, puis tranchent.
	meunier_pales = {
		defaut = "tournoiement",
		Massif = {
			detente = 0.18,
			tenue = 0.2,
			choc = 0.02,
			A = {
				Racine = { y = -0.15, z = 0.15 },
				Poitrine = { rz = -0.4 },
				EpauleD = { rz = 2.2, rx = 0.2 },
				EpauleG = { rz = -0.9, rx = 0.2 },
				["Coude*"] = { rx = 0.05 },
				["Sol*"] = { x = 0.25 },
				Tete = { rz = 0.3 },
			},
			F = {
				Racine = { y = -0.35, z = -0.25 },
				Poitrine = { rz = 0.45, rx = -0.2 },
				EpauleD = { rz = 0.7, rx = 0.9 },
				EpauleG = { rz = -2.2, rx = 0.3 },
				["Sol*"] = { x = 0.3 },
				Tete = { rz = -0.3 },
			},
			secoue = { { os = "Poitrine", champ = "rz", amp = 0.12, hz = 1.4, quand = "a" } },
		},
	},
	-- La trémie : il se penche en arrière, bras en coupe, puis vide tout devant lui.
	meunier_tremie = {
		defaut = "souffle",
		Massif = {
			tenue = 0.36,
			detente = 0.16,
			A = {
				Racine = { z = 0.35, y = -0.25, rx = 0.1 },
				Poitrine = { rx = 0.35 },
				["Epaule*"] = { rx = 1.0, rz = 0.35 },
				["Coude*"] = { rx = 1.4 },
				Tete = { rx = 0.1 },
				SolG = { z = -0.3 },
			},
			F = {
				Racine = { z = -0.45, y = -0.45, rx = -0.1 },
				Poitrine = { rx = -0.6 },
				["Epaule*"] = { rx = 1.7, rz = 0.3 },
				["Coude*"] = { rx = 0 },
				Tete = { rx = 0.45 },
				SolG = { z = -0.75 },
				SolD = { rx = -0.4 },
			},
			secoue = { { os = "Epaule*", champ = "rx", amp = 0.12, hz = 6, quand = "f" } },
		},
	},
	-- La meule : il la soulève à bout de bras, chancelle sous le poids, puis l'écrase.
	meunier_meule = {
		defaut = "coup_sol",
		Massif = {
			choc = 0.04,
			tenue = 0.2,
			detente = 0.14,
			A = {
				Racine = { y = -0.2, z = 0.25, rx = 0.05 },
				Poitrine = { rx = 0.28 },
				["Epaule*"] = { rx = 2.9, rz = 0.3 },
				["Coude*"] = { rx = 0.3 },
				Tete = { rx = 0.25 },
				["Sol*"] = { x = 0.2 },
			},
			F = {
				Racine = { y = -0.75, z = -0.35, rx = -0.14 },
				Poitrine = { rx = -0.75 },
				["Epaule*"] = { rx = 1.15, rz = 0.1 },
				["Coude*"] = { rx = 0 },
				Tete = { rx = 0.55 },
				SolG = { z = -0.5, x = -0.2 },
				SolD = { z = 0.15, x = 0.2 },
			},
			secoue = { { os = "Racine", champ = "rz", amp = 0.07, hz = 1.6, quand = "a" } },
		},
	},
	-- Le bond de farine : accroupi très bas, il s'envole les genoux au ventre et retombe à l'instant de l'impact.
	meunier_bond = {
		defaut = "coup_sol",
		Massif = {
			detente = 0.42,
			tenue = 0.22,
			choc = 0.06,
			envol = 0.75,
			A = {
				Racine = { y = -0.75, z = 0.15 },
				Poitrine = { rx = -0.5 },
				Tete = { rx = 0.45 },
				["Epaule*"] = { rx = -0.9, rz = 0.35 },
				["Coude*"] = { rx = 0.4 },
				["Sol*"] = { x = 0.15 },
			},
			F = {
				Racine = { y = -0.75, z = -0.2, rx = -0.08 },
				Poitrine = { rx = -0.55 },
				Tete = { rx = 0.5 },
				["Epaule*"] = { rx = 1.0, rz = 0.55 },
				["Coude*"] = { rx = 0.1 },
				["Sol*"] = { x = 0.3 },
			},
		},
	},
}
