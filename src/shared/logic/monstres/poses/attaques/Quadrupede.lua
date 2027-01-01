--!strict
-- Poses clés des attaques des quadrupèdes (voir poses/Attaque). Appuis : SolAv (avant), SolAr (arrière). Avant = -Z,
-- rx positif lève le museau, ry positif tourne vers la gauche. Racine et appuis en longueurs de patte.

return {
	-- Tête au ras du sol, une patte gratte, puis course droit devant et dérapage.
	ruee = {
		court = true,
		gratte = "SolAvD",
		A = {
			Racine = { z = 0.35, y = -0.3, rx = -0.05 },
			Cou = { rx = -0.5 },
			Tete = { rx = 0.12 },
			Machoire = { rx = -0.3 },
			Queue1 = { rx = -0.5 },
			["SolAv*"] = { x = 0.12 },
		},
		V = { Cou = { rx = -0.35 }, Tete = { rx = 0.1 }, Machoire = { rx = -0.7 } },
		F = {
			Racine = { z = 0.2, y = -0.3, rx = 0.08 },
			Cou = { rx = 0.25 },
			["SolAv*"] = { z = -0.4, x = 0.12, rx = 0.25 },
			["SolAr*"] = { z = -0.1 },
			Queue1 = { rx = -0.4 },
		},
	},
	-- Ramassé au sol, l'arrière-train frétille ; un seul grand saut, puis réception écrasée.
	bond = {
		saut = 0.5,
		tangage = { 0.4, -0.25 },
		A = {
			Racine = { y = -0.5, z = 0.35, rx = -0.08 },
			Cou = { rx = 0.35 },
			Queue1 = { rx = -0.45 },
			["SolAv*"] = { x = 0.1 },
			["SolAr*"] = { x = 0.12 },
		},
		V = {
			["SolAv*"] = { z = -0.7, y = 0.3, rx = 0.3 },
			["SolAr*"] = { z = 0.65, y = 0.15, rx = -0.8 },
			Cou = { rx = 0.25 },
			Machoire = { rx = -0.45 },
			Queue1 = { rx = 0.25 },
		},
		F = {
			Racine = { y = -0.5, z = -0.1 },
			["SolAv*"] = { z = -0.35, x = 0.15 },
			["SolAr*"] = { z = -0.2, x = 0.1 },
			Cou = { rx = 0.4 },
			Queue1 = { rx = -0.5 },
		},
		secoue = {
			{ os = "Bassin", champ = "ry", amp = 0.09, hz = 5, quand = "a" },
			{ os = "Queue1", champ = "ry", amp = 0.3, hz = 2.5, quand = "a" },
		},
	},
	-- Museau sous le ventre, dos rond, puis il roule en boule.
	roulade = {
		roule = true,
		centre = 0.42,
		leve = 0.22,
		A = {
			Racine = { y = -0.45, z = 0.35, rx = 0.05 },
			Colonne = { rx = -0.15 },
			Poitrine = { rx = -0.2 },
			Cou = { rx = -0.8 },
			Tete = { rx = -0.5 },
			Queue1 = { rx = 0.4 },
		},
		V = {
			Colonne = { rx = -0.25 },
			Poitrine = { rx = -0.3 },
			Cou = { rx = -0.9 },
			Tete = { rx = -0.6 },
			Queue1 = { rx = 0.8 },
			Queue2 = { rx = 0.5 },
			EpauleAvG = { rx = 0.9 },
			EpauleAvD = { rx = 0.9 },
			CoudeAvG = { rx = -1.9 },
			CoudeAvD = { rx = -1.9 },
			HancheArG = { rx = 1.1 },
			HancheArD = { rx = 1.1 },
			GenouArG = { rx = -1.7 },
			GenouArD = { rx = -1.7 },
		},
		F = {
			Racine = { y = -0.35 },
			["SolAv*"] = { x = 0.2, z = -0.15 },
			["SolAr*"] = { x = 0.15 },
			Cou = { rx = 0.2 },
		},
		secoue = { { os = "Tete", champ = "rz", amp = 0.25, hz = 3, quand = "f" } },
	},
	-- Dressé sur l'arrière, pattes levées, puis il plonge les pattes en avant.
	plongeon = {
		saut = 0.3,
		tangage = { 0.45, -0.35 },
		A = {
			Racine = { rx = 0.6, y = 0.45, z = 0.25 },
			["SolAv*"] = { y = 1.5, z = -0.2, x = 0.1, rx = 0.5 },
			["SolAr*"] = { x = 0.12 },
			Tete = { rx = -0.35 },
		},
		V = {
			["SolAv*"] = { z = -0.85, y = 0.4 },
			["SolAr*"] = { z = 0.75, y = 0.25, rx = -0.8 },
			Cou = { rx = 0.2 },
			Machoire = { rx = -0.5 },
		},
		F = {
			Racine = { y = -0.5, z = -0.2, rx = -0.05 },
			["SolAv*"] = { z = -0.6, x = 0.15 },
			Cou = { rx = 0.4 },
		},
	},
	-- Une patte monte haut sur le côté, puis fauche en travers.
	balayage = {
		detente = 0.14,
		A = {
			Racine = { z = 0.2, rx = 0.3, ry = -0.35 },
			Poitrine = { ry = -0.3, rz = 0.18 },
			Cou = { ry = 0.35 },
			Tete = { ry = 0.2 },
			SolAvD = { x = 0.6, y = 1.35, z = 0.05, rx = 0.7 },
			SolAvG = { x = -0.12 },
			["SolAr*"] = { x = 0.12 },
			Machoire = { rx = -0.4 },
		},
		F = {
			Racine = { z = -0.35, y = -0.25, rx = -0.08, ry = 0.45 },
			Poitrine = { ry = 0.35, rz = -0.15 },
			Cou = { ry = -0.4 },
			SolAvD = { x = -0.9, y = 0.12, z = -0.85, rx = -0.2 },
			SolAvG = { z = -0.2, x = -0.2 },
			["SolAr*"] = { x = 0.12, rx = -0.3 },
			Machoire = { rx = -0.6 },
		},
	},
	-- Cornes, bec ou gueule : la tête part d'un côté, au ras du sol, et fauche tout l'avant.
	coup_de_tete = {
		detente = 0.14,
		A = {
			Racine = { y = -0.35, z = 0.2, ry = -0.3 },
			Poitrine = { ry = -0.25 },
			Cou = { ry = -0.75, rx = -0.3 },
			Tete = { ry = -0.35, rz = -0.35 },
			Machoire = { rx = -0.7 },
			["SolAv*"] = { x = 0.2 },
		},
		F = {
			Racine = { y = -0.2, z = -0.45, ry = 0.35 },
			Poitrine = { ry = 0.25 },
			Cou = { ry = 0.75, rx = 0.1 },
			Tete = { ry = 0.3, rz = 0.35 },
			Queue1 = { rx = -0.4 },
			["SolAv*"] = { x = 0.2, z = -0.35 },
			["SolAr*"] = { rx = -0.4 },
		},
	},
	-- Il se ramasse de travers en regardant sa cible, puis un tour complet : la queue passe devant à l'impact.
	balayage_queue = {
		tour = 1,
		contre = 0.55,
		detente = 0.28,
		A = {
			Racine = { y = -0.35 },
			Colonne = { ry = -0.15 },
			Cou = { ry = 0.55 },
			Queue1 = { ry = -0.5, rx = -0.15 },
			Queue2 = { ry = -0.5 },
		},
		F = {
			Racine = { y = -0.2, rz = 0.12 },
			Colonne = { ry = 0.15 },
			Cou = { ry = 0.3 },
			Queue1 = { ry = 0.35, rx = 0.05 },
			Queue2 = { ry = 0.3 },
			["HancheAr*"] = { rz = 0.2 },
			["EpauleAv*"] = { rz = 0.2 },
		},
	},
	-- Gueule grande ouverte, morsure, puis il ne lâche pas : il secoue sa prise en tirant.
	morsure_tenue = {
		tenue = 0.38,
		A = {
			Racine = { z = 0.4, y = -0.35, rx = 0.12 },
			Cou = { rx = 0.5 },
			Tete = { rx = 0.1 },
			Machoire = { rx = -0.8 },
			Queue1 = { rx = -0.35 },
			["SolAv*"] = { x = 0.1 },
		},
		F = {
			Racine = { z = -0.65, y = -0.35, rx = -0.14 },
			Cou = { rx = -0.08 },
			Machoire = { rx = -0.08 },
			["SolAv*"] = { z = -0.35, x = 0.18 },
			["SolAr*"] = { rx = -0.35, x = 0.1 },
			Queue1 = { rx = 0.25 },
		},
		secoue = {
			{ os = "Tete", champ = "ry", amp = 0.4, hz = 5, quand = "f" },
			{ os = "Tete", champ = "rz", amp = 0.25, hz = 5, quand = "f" },
			{ os = "Cou", champ = "ry", amp = 0.22, hz = 5, quand = "f" },
			{ os = "Racine", champ = "ry", amp = 0.06, hz = 5, quand = "f" },
		},
	},
	-- Cabré de tout son haut, puis tout son poids retombe sur les pattes avant.
	coup_sol = {
		choc = 0.035,
		A = {
			Racine = { rx = 0.75, y = 0.55, z = 0.35 },
			["SolAv*"] = { y = 1.9, z = -0.3, x = 0.15, rx = 0.6 },
			["SolAr*"] = { x = 0.15 },
			Cou = { rx = -0.1 },
			Tete = { rx = -0.35 },
			Machoire = { rx = -0.6 },
			Queue1 = { rx = -0.1 },
		},
		F = {
			Racine = { rx = -0.16, y = -0.55, z = -0.3 },
			["SolAv*"] = { z = -0.5, x = 0.3 },
			["SolAr*"] = { x = 0.12 },
			Cou = { rx = 0.3 },
			Queue1 = { rx = -0.5 },
		},
	},
	-- Grande inspiration tête haute, poitrail gonflé ; puis cou tendu, gueule ouverte, il balaie en soufflant.
	souffle = {
		tenue = 0.34,
		A = {
			Racine = { z = 0.35, y = -0.1, rx = 0.14 },
			Poitrine = { rx = 0.12 },
			Cou = { rx = 0.6 },
			Tete = { rx = -0.4 },
			E = { x = 0.07, y = 0.05, z = 0.03 },
			["SolAv*"] = { x = 0.15 },
		},
		F = {
			Racine = { z = -0.35, y = -0.3, rx = -0.05 },
			Cou = { rx = -0.12 },
			Tete = { rx = 0.08 },
			Machoire = { rx = -0.8 },
			["SolAv*"] = { x = 0.3, z = -0.3 },
			["SolAr*"] = { x = 0.15 },
			Queue1 = { rx = -0.3 },
		},
		secoue = {
			{ os = "Cou", champ = "ry", amp = 0.3, hz = 1.7, quand = "f" },
			{ os = "Tete", champ = "rx", amp = 0.05, hz = 13, quand = "f" },
		},
	},
	-- Il se tasse, joues pleines, puis crache d'un coup sec qui le repousse.
	tir = {
		recul = 0.09,
		tenue = 0.14,
		A = {
			Racine = { z = 0.35, y = -0.45 },
			Cou = { rx = 0.42 },
			Tete = { rx = -0.12 },
			E = { x = 0.09, y = 0.03, z = 0.02 },
			["SolAv*"] = { x = 0.12 },
		},
		F = {
			Racine = { z = -0.45, y = 0.02, rx = -0.05 },
			Cou = { rx = -0.1 },
			Tete = { rx = 0.15 },
			Machoire = { rx = -0.8 },
			Queue1 = { rx = -0.55 },
			["SolAr*"] = { rx = -0.45 },
		},
	},
	-- Campé bas, tête verrouillée sur la cible, il vibre ; puis le rayon part et il résiste à la poussée.
	rayon = {
		tenue = 0.32,
		A = {
			Racine = { y = -0.4, z = 0.1 },
			Cou = { rx = -0.25 },
			Tete = { rx = 0.25 },
			["SolAv*"] = { x = 0.35 },
			["SolAr*"] = { x = 0.3 },
			Queue1 = { rx = -0.6 },
		},
		F = {
			Racine = { y = -0.35, z = 0.35, rx = 0.05 },
			Cou = { rx = -0.05 },
			Tete = { rx = 0.05 },
			Machoire = { rx = -0.8 },
			["SolAv*"] = { x = 0.35, z = -0.1 },
			["SolAr*"] = { x = 0.3 },
			Queue1 = { rx = -0.6 },
		},
		secoue = { { os = "Tete", champ = "rz", amp = 0.05, hz = 14, quand = "af" } },
	},
	-- Tête rentrée entre les pattes, puis elle se dresse d'un coup et hurle vers le ciel.
	cri = {
		tenue = 0.38,
		A = {
			Racine = { y = -0.45, z = 0.2, rx = -0.08 },
			Cou = { rx = -0.65 },
			Tete = { rx = -0.3 },
			Queue1 = { rx = 0.4 },
		},
		F = {
			Racine = { rx = 0.2, y = 0.12, z = 0.1 },
			Cou = { rx = 0.7 },
			Tete = { rx = 0.4 },
			Machoire = { rx = -0.85 },
			Queue1 = { rx = -0.4 },
			["SolAv*"] = { x = 0.15 },
		},
		secoue = {
			{ os = "Tete", champ = "rz", amp = 0.06, hz = 12, quand = "f" },
			{ os = "Machoire", champ = "rx", amp = 0.12, hz = 9, quand = "f" },
		},
	},
	-- Assis, pattes vers le ciel, il se balance ; puis il s'incline et frappe la terre des deux pattes.
	invocation = {
		tenue = 0.2,
		A = {
			Racine = { rx = 0.55, y = 0.2, z = 0.3 },
			["SolAv*"] = { y = 1.7, z = -0.1, x = 0.4, rx = 0.6 },
			["SolAr*"] = { x = 0.15 },
			Cou = { rx = 0.35 },
			Tete = { rx = 0.3 },
			Machoire = { rx = -0.4 },
		},
		F = {
			Racine = { rx = -0.12, y = -0.4, z = -0.1 },
			["SolAv*"] = { x = 0.35, z = -0.3 },
			Cou = { rx = -0.55 },
			Tete = { rx = -0.3 },
		},
		secoue = { { os = "Racine", champ = "rz", amp = 0.08, hz = 1.4, quand = "a" } },
	},
	-- Vrillé et tassé, puis deux tours, pattes et épines dehors.
	tournoiement = {
		tour = 2,
		contre = 0.7,
		detente = 0.28,
		A = {
			Racine = { y = -0.5 },
			Colonne = { ry = -0.2 },
			Cou = { rx = -0.4, ry = 0.4 },
			Queue1 = { ry = -0.4 },
		},
		F = {
			Racine = { y = 0.1, rz = 0.1 },
			Cou = { rx = 0.1 },
			Queue1 = { ry = 0.4 },
			Queue2 = { ry = 0.3 },
			EpauleAvD = { rz = 0.5 },
			EpauleAvG = { rz = -0.5 },
			HancheArD = { rz = 0.4 },
			HancheArG = { rz = -0.4 },
		},
	},
	estocade = "morsure_tenue",
	pietinement = "coup_sol",
}
