--!nocheck
-- Généré par tools/monstres/gen_rigs_bestiaire.py : ne pas modifier à la main. 133 monstres.
-- Articulations et maillages, comme rigs_fiches.lua, plus `squelette` (articulations ajoutées comprises). 1 unité = 1 stud.
return {
	abeille_ouvriere = {
		morphotype = "Volant",
		hauteur = 5,
		style = "piqure",
		allure = "glissant",
		squelette = {
			{ "Corps", "Racine" },
			{ "Tete", "Corps" },
			{ "AileG", "Corps" },
			{ "AileD", "Corps" },
			{ "SerreG", "Corps" },
			{ "SerreD", "Corps" },
			{ "BoutAileG", "AileG" },
			{ "BoutAileD", "AileD" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Corps = { 0, -0.498, 2.3263 },
			Tete = { 0, -0.812, 2.9991 },
			AileG = { 0.4485, -0.1392, 2.8196 },
			AileD = { -0.4485, -0.1392, 2.8196 },
			SerreG = { 0.4485, -0.498, 1.3395 },
			SerreD = { -0.4485, -0.498, 1.3395 },
			BoutAileG = { 1.4532, 0.0851, 3.627 },
			BoutAileD = { -1.4532, 0.0851, 3.627 },
		},
		parties = {
			AileD = {
				peau = { -1.2478, 0.1673, 3.1315 },
			},
			AileG = {
				peau = { 1.2478, 0.1673, 3.1315 },
			},
			BoutAileD = {
				peau = { -1.6895, 0.1142, 3.7117 },
			},
			BoutAileG = {
				peau = { 1.6895, 0.1142, 3.7117 },
			},
			Corps = {
				peau = { 0, 0, 1.9586 },
			},
			SerreD = {
				peau = { -0.6939, -0.3207, 0.8325 },
			},
			SerreG = {
				peau = { 0.7191, -0.3194, 0.8343 },
			},
			Tete = {
				lueur = { 0.0039, -1.6241, 3.6175 },
				peau = { 0, -0.9392, 3.8985 },
			},
		},
	},
	arachne_prisme = {
		morphotype = "Octopode",
		hauteur = 6,
		style = "morsure",
		allure = "standard",
		squelette = {
			{ "Corps", "Racine" },
			{ "Tete", "Corps" },
			{ "Queue1", "Corps" },
			{ "P1CuisseG", "Corps" },
			{ "P1CuisseD", "Corps" },
			{ "P2CuisseG", "Corps" },
			{ "P2CuisseD", "Corps" },
			{ "P3CuisseG", "Corps" },
			{ "P3CuisseD", "Corps" },
			{ "P4CuisseG", "Corps" },
			{ "P4CuisseD", "Corps" },
			{ "Queue2", "Queue1" },
			{ "P1TarseG", "P1CuisseG" },
			{ "P1TarseD", "P1CuisseD" },
			{ "P2TarseG", "P2CuisseG" },
			{ "P2TarseD", "P2CuisseD" },
			{ "P3TarseG", "P3CuisseG" },
			{ "P3TarseD", "P3CuisseD" },
			{ "P4TarseG", "P4CuisseG" },
			{ "P4TarseD", "P4CuisseD" },
			{ "Dard", "Queue2" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Corps = { 0, -1.0851, 1.9194 },
			Tete = { 0, -1.6225, 1.9961 },
			Queue1 = { 0, -0.3557, 2.0729 },
			P1CuisseG = { 0.5758, -1.5073, 1.881 },
			P1CuisseD = { -0.5758, -1.5073, 1.881 },
			P2CuisseG = { 0.7294, -1.1235, 1.881 },
			P2CuisseD = { -0.7294, -1.1235, 1.881 },
			P3CuisseG = { 0.7294, -0.7396, 1.881 },
			P3CuisseD = { -0.7294, -0.7396, 1.881 },
			P4CuisseG = { 0.5758, -0.3941, 1.8426 },
			P4CuisseD = { -0.5758, -0.3941, 1.8426 },
			Queue2 = { 0, 0.7575, 2.3032 },
			P1TarseG = { 1.5355, -2.1599, 2.8023 },
			P1TarseD = { -1.5355, -2.1599, 2.8023 },
			P2TarseG = { 1.9577, -1.3922, 3.0326 },
			P2TarseD = { -1.9577, -1.3922, 3.0326 },
			P3TarseG = { 2.0345, -0.3557, 3.0326 },
			P3TarseD = { -2.0345, -0.3557, 3.0326 },
			P4TarseG = { 1.689, 0.604, 2.879 },
			P4TarseD = { -1.689, 0.604, 2.879 },
			Dard = { 0, 1.6788, 2.3032 },
		},
		parties = {
			Corps = {
				peau = { 0, -0.9506, 2.1269 },
			},
			Dard = {
				peau = { 0, 2.4657, 2.0729 },
			},
			P1CuisseD = {
				peau = { -1.0188, -1.8013, 2.3154 },
			},
			P1CuisseG = {
				peau = { 1.0188, -1.8013, 2.3154 },
			},
			P1TarseD = {
				peau = { -1.793, -2.4167, 1.6911 },
			},
			P1TarseG = {
				peau = { 1.793, -2.4167, 1.6911 },
			},
			P2CuisseD = {
				peau = { -1.3053, -1.2337, 2.4325 },
			},
			P2CuisseG = {
				peau = { 1.3053, -1.2337, 2.4325 },
			},
			P2TarseD = {
				peau = { -2.3067, -1.4877, 1.8114 },
			},
			P2TarseG = {
				peau = { 2.3067, -1.4877, 1.8114 },
			},
			P3CuisseD = {
				peau = { -1.3434, -0.5725, 2.4334 },
			},
			P3CuisseG = {
				peau = { 1.3434, -0.5725, 2.4334 },
			},
			P3TarseD = {
				peau = { -2.3784, -0.1994, 1.8086 },
			},
			P3TarseG = {
				peau = { 2.3784, -0.1994, 1.8086 },
			},
			P4CuisseD = {
				peau = { -1.0961, 0.0669, 2.3355 },
			},
			P4CuisseG = {
				peau = { 1.0961, 0.0669, 2.3355 },
			},
			P4TarseD = {
				peau = { -1.976, 1.0049, 1.7245 },
			},
			P4TarseG = {
				peau = { 1.976, 1.0049, 1.7245 },
			},
			Queue1 = {
				peau = { 0.0352, 0.8933, 3.6701 },
			},
			Queue2 = {
				peau = { -0.0377, 0.6636, 3.4697 },
			},
			Tete = {
				lueur = { 0, -2.3743, 2.2155 },
				peau = { 0, -1.9378, 1.9341 },
			},
		},
	},
	archidruide_ancien = {
		morphotype = "Bipede",
		hauteur = 13,
		style = "lame",
		allure = "lourd",
		squelette = {
			{ "Bassin", "Racine" },
			{ "Poitrine", "Bassin" },
			{ "HancheG", "Bassin" },
			{ "HancheD", "Bassin" },
			{ "Cou", "Poitrine" },
			{ "EpauleG", "Poitrine" },
			{ "EpauleD", "Poitrine" },
			{ "GenouG", "HancheG" },
			{ "GenouD", "HancheD" },
			{ "Tete", "Cou" },
			{ "CoudeG", "EpauleG" },
			{ "CoudeD", "EpauleD" },
			{ "PiedG", "GenouG" },
			{ "PiedD", "GenouD" },
			{ "MainG", "CoudeG" },
			{ "MainD", "CoudeD" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0.2138, 0.238, 4.2156 },
			Poitrine = { 0.2138, 0.238, 5.1744 },
			HancheG = { 1.0768, 0.298, 4.2156 },
			HancheD = { -0.6492, 0.298, 4.2156 },
			Cou = { 0.2138, -0.0616, 7.9311 },
			EpauleG = { 2.4312, 0.298, 7.5116 },
			EpauleD = { -2.0035, 0.298, 7.5116 },
			GenouG = { 1.5562, -0.0017, 2.4177 },
			GenouD = { -1.1286, -0.0017, 2.4177 },
			Tete = { 0.2138, -0.1815, 8.2308 },
			CoudeG = { 3.2702, 0.238, 5.8936 },
			CoudeD = { -2.9624, 0.0583, 6.0134 },
			PiedG = { 1.8319, 0.1781, 0.7397 },
			PiedD = { -1.4042, 0.1781, 0.7397 },
			MainG = { 3.6297, -0.1815, 4.2755 },
			MainD = { -3.262, -1.1403, 5.5939 },
		},
		parties = {
			Bassin = {
				lueur_rune = { 0.2291, -1.0924, 4.9275 },
				peau = { 0.2138, 0.238, 4.0403 },
			},
			Cou = {
				peau = { 0.2409, 0.0199, 8.0982 },
			},
			CoudeD = {
				lueur_rune = { -3.7399, -0.7722, 6.7038 },
				peau = { -3.2689, -0.2694, 5.7678 },
			},
			CoudeG = {
				lueur_rune = { 3.8903, -0.9859, 5.3404 },
				peau = { 3.4679, 0.0799, 5.3121 },
			},
			EpauleD = {
				lueur_rune = { -2.6435, -0.1594, 8.3601 },
				peau = { -2.5735, 0.4611, 7.5626 },
			},
			EpauleG = {
				lueur_rune = { 3.0711, -0.1594, 8.3601 },
				peau = { 3.0011, 0.5312, 7.523 },
			},
			GenouD = {
				peau = { -1.4375, 0.0775, 1.85 },
			},
			GenouG = {
				peau = { 1.913, 0.0476, 1.85 },
			},
			HancheD = {
				peau = { -0.9402, 0.0677, 3.4297 },
			},
			HancheG = {
				peau = { 1.398, 0.063, 3.422 },
			},
			MainD = {
				lueur_gemme = { -3.322, -1.4999, 10.4181 },
				peau = { -3.5586, -1.3639, 5.9233 },
			},
			MainG = {
				peau = { 3.4551, -0.5893, 3.5011 },
			},
			PiedD = {
				peau = { -1.6337, -0.2615, 0.5443 },
			},
			PiedG = {
				peau = { 2.1757, -0.2634, 0.5435 },
			},
			Poitrine = {
				lueur_rune = { 0.2138, -1.2865, 6.8093 },
				peau = { 0.2439, 0.3974, 6.6713 },
			},
			Tete = {
				lueur_oeil = { 0.2138, -1.3267, 9.1665 },
				peau = { 0.2507, -0.5749, 9.4767 },
			},
		},
	},
	archonte_solaire = {
		morphotype = "Flottant",
		hauteur = 14,
		style = "lame",
		allure = "glissant",
		squelette = {
			{ "Corps", "Racine" },
			{ "Tete", "Corps" },
			{ "BrasG", "Corps" },
			{ "BrasD", "Corps" },
			{ "AileG", "Corps" },
			{ "AileD", "Corps" },
			{ "AileMoyG", "Corps" },
			{ "AileMoyD", "Corps" },
			{ "AileBasG", "Corps" },
			{ "AileBasD", "Corps" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Corps = { 0, 1.0789, 6.4192 },
			Tete = { 0, 1.0789, 9.4779 },
			BrasG = { 1.8268, 1.0789, 8.5433 },
			BrasD = { -1.8268, 1.0789, 8.5433 },
			AileG = { 0.9346, 1.8012, 8.7132 },
			AileD = { -0.9346, 1.8012, 8.7132 },
			AileMoyG = { 0.9346, 1.9286, 8.0335 },
			AileMoyD = { -0.9346, 1.9286, 8.0335 },
			AileBasG = { 0.7647, 1.8436, 7.0139 },
			AileBasD = { -0.7647, 1.8436, 7.0139 },
		},
		parties = {
			AileBasD = {
				lueur_cyan = { -1.9542, 1.7842, 6.2492 },
				peau = { -3.3173, 1.9058, 5.6752 },
			},
			AileBasG = {
				lueur_cyan = { 1.9542, 1.7842, 6.2492 },
				peau = { 3.3173, 1.9058, 5.6752 },
			},
			AileD = {
				lueur_cyan = { -2.549, 1.6992, 10.4125 },
				peau = { -4.2705, 1.8487, 10.2297 },
			},
			AileG = {
				lueur_cyan = { 2.549, 1.6992, 10.4125 },
				peau = { 4.2705, 1.8487, 10.2297 },
			},
			AileMoyD = {
				lueur_cyan = { -2.7189, 1.8691, 8.2884 },
				peau = { -4.7349, 1.9948, 7.2662 },
			},
			AileMoyG = {
				lueur_cyan = { 2.7189, 1.8691, 8.2884 },
				peau = { 4.7349, 1.9948, 7.2662 },
			},
			BrasD = {
				lueur_cyan = { -2.6764, -0.3655, 7.4387 },
				peau = { -2.636, -0.5134, 7.4872 },
			},
			BrasG = {
				lueur_cyan = { 2.7189, -0.1276, 12.7703 },
				lueur_feu = { 2.7189, -0.1276, 11.1567 },
				peau = { 2.7189, 0.513, 6.6741 },
			},
			Corps = {
				lueur_cyan = { 0, 1.0789, 8.3754 },
				lueur_feu = { 0, -0.3417, 6.3444 },
				peau = { 0, 0.9096, 6.9693 },
			},
			Tete = {
				lueur_cyan = { 0, 0.1794, 10.4848 },
				lueur_feu = { 0, 0.0527, 11.1093 },
				peau = { 0, 0.9958, 10.3821 },
			},
		},
	},
	armure_vide = {
		morphotype = "Bipede",
		hauteur = 8,
		style = "lame",
		allure = "lourd",
		squelette = {
			{ "Bassin", "Racine" },
			{ "Poitrine", "Bassin" },
			{ "HancheG", "Bassin" },
			{ "HancheD", "Bassin" },
			{ "Cou", "Poitrine" },
			{ "EpauleG", "Poitrine" },
			{ "EpauleD", "Poitrine" },
			{ "GenouG", "HancheG" },
			{ "GenouD", "HancheD" },
			{ "Cape", "Poitrine" },
			{ "Tete", "Cou" },
			{ "CoudeG", "EpauleG" },
			{ "CoudeD", "EpauleD" },
			{ "PiedG", "GenouG" },
			{ "PiedD", "GenouD" },
			{ "MainG", "CoudeG" },
			{ "MainD", "CoudeD" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0.0296, 0.6136, 2.8008 },
			Poitrine = { 0.0296, 0.6136, 3.3811 },
			HancheG = { 0.5653, 0.6136, 2.5776 },
			HancheD = { -0.5061, 0.6136, 2.5776 },
			Cou = { 0.0296, 0.6136, 4.9436 },
			EpauleG = { 1.4134, 0.6136, 4.5418 },
			EpauleD = { -1.3543, 0.6136, 4.5418 },
			GenouG = { 0.7438, 0.569, 1.5508 },
			GenouD = { -0.6847, 0.569, 1.5508 },
			Cape = { 0.0296, 1.194, 4.8543 },
			Tete = { 0.0296, 0.6136, 5.3453 },
			CoudeG = { 1.9491, 0.6136, 3.6936 },
			CoudeD = { -1.89, 0.6136, 3.6936 },
			PiedG = { 0.8777, 0.6136, 0.4794 },
			PiedD = { -0.8186, 0.6136, 0.4794 },
			MainG = { 2.1723, 0.1226, 2.9793 },
			MainD = { -2.1132, 0.1226, 2.9793 },
		},
		parties = {
			Bassin = {
				peau = { 0.0296, 0.5868, 2.328 },
			},
			Cape = {
				peau = { 0.0296, 1.2807, 3.021 },
			},
			Cou = {
				lueur_flamme = { -0.0004, 0.6818, 5.2814 },
			},
			CoudeD = {
				lueur_flamme = { -2.0091, 0.6528, 3.7531 },
				peau = { -2.0214, 0.3362, 3.2957 },
			},
			CoudeG = {
				lueur_flamme = { 2.1286, 0.628, 3.7316 },
				peau = { 2.0805, 0.3362, 3.2957 },
			},
			EpauleD = {
				lueur_flamme = { -1.6195, 0.7208, 4.804 },
				peau = { -1.4425, 0.6136, 4.5479 },
			},
			EpauleG = {
				lueur_flamme = { 1.7606, 0.6679, 4.804 },
				peau = { 1.5016, 0.6136, 4.5479 },
			},
			GenouD = {
				lueur_flamme = { -0.789, 0.6485, 1.5943 },
				peau = { -0.765, 0.4953, 1.1993 },
			},
			GenouG = {
				lueur_flamme = { 0.8783, 0.594, 1.6218 },
				peau = { 0.8242, 0.4953, 1.1993 },
			},
			HancheD = {
				peau = { -0.576, 0.5891, 2.136 },
			},
			HancheG = {
				peau = { 0.6351, 0.5891, 2.136 },
			},
			MainD = {
				peau = { -2.4249, -0.829, 1.9151 },
			},
			MainG = {
				peau = { 2.3189, -0.1457, 3.3543 },
			},
			PiedD = {
				peau = { -0.8365, 0.2733, 0.3867 },
			},
			PiedG = {
				peau = { 0.8956, 0.2733, 0.3867 },
			},
			Poitrine = {
				lueur_flamme = { -0.01, 0.5645, 3.3087 },
				peau = { 0.0296, 0.4873, 4.2078 },
			},
			Tete = {
				lueur_coeur = { 0.0296, -0.248, 5.8632 },
				lueur_flamme = { 0.0296, -0.1414, 5.5724 },
				peau = { 0.0296, 0.7986, 6.5541 },
			},
		},
	},
	basilic_tourbeux = {
		morphotype = "Hexapode",
		hauteur = 5,
		style = "coup_queue",
		allure = "lourd",
		squelette = {
			{ "Corps", "Racine" },
			{ "Tete", "Corps" },
			{ "AvCuisseG", "Corps" },
			{ "AvCuisseD", "Corps" },
			{ "MiCuisseG", "Corps" },
			{ "MiCuisseD", "Corps" },
			{ "ArCuisseG", "Corps" },
			{ "ArCuisseD", "Corps" },
			{ "Queue1", "Corps" },
			{ "Mandibules", "Tete" },
			{ "AvTarseG", "AvCuisseG" },
			{ "AvTarseD", "AvCuisseD" },
			{ "MiTarseG", "MiCuisseG" },
			{ "MiTarseD", "MiCuisseD" },
			{ "ArTarseG", "ArCuisseG" },
			{ "ArTarseD", "ArCuisseD" },
			{ "Queue2", "Queue1" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Corps = { 0, -0.771, 1.9548 },
			Tete = { 0, -2.7354, 2.5441 },
			AvCuisseG = { 1.0313, -2.097, 1.8075 },
			AvCuisseD = { -1.0313, -2.097, 1.8075 },
			MiCuisseG = { 1.0313, -0.5746, 1.8075 },
			MiCuisseD = { -1.0313, -0.5746, 1.8075 },
			ArCuisseG = { 1.0313, 0.8987, 1.8075 },
			ArCuisseD = { -1.0313, 0.8987, 1.8075 },
			Queue1 = { 0, 1.2915, 1.8075 },
			Mandibules = { 0, -3.2264, 2.495 },
			AvTarseG = { 2.0134, -2.2443, 1.3164 },
			AvTarseD = { -2.0134, -2.2443, 1.3164 },
			MiTarseG = { 2.0134, -0.7219, 1.3164 },
			MiTarseD = { -2.0134, -0.7219, 1.3164 },
			ArTarseG = { 2.0134, 0.7513, 1.3164 },
			ArTarseD = { -2.0134, 0.7513, 1.3164 },
			Queue2 = { 0, 3.0594, 0.9726 },
		},
		parties = {
			ArCuisseD = {
				peau = { -1.4247, 0.9118, 1.7097 },
			},
			ArCuisseG = {
				peau = { 1.4247, 0.9118, 1.7097 },
			},
			ArTarseD = {
				peau = { -2.2258, 0.6831, 0.7983 },
			},
			ArTarseG = {
				peau = { 2.2258, 0.6831, 0.7983 },
			},
			AvCuisseD = {
				peau = { -1.4247, -2.0838, 1.7097 },
			},
			AvCuisseG = {
				peau = { 1.4247, -2.0838, 1.7097 },
			},
			AvTarseD = {
				peau = { -2.2255, -2.8479, 0.8078 },
			},
			AvTarseG = {
				peau = { 2.2255, -2.8479, 0.8078 },
			},
			Corps = {
				peau = { 0, -0.8375, 3.0204 },
			},
			Mandibules = {
				peau = { 0, -3.8162, 2.3832 },
			},
			MiCuisseD = {
				peau = { -1.4247, -0.5615, 1.7097 },
			},
			MiCuisseG = {
				peau = { 1.4247, -0.5615, 1.7097 },
			},
			MiTarseD = {
				peau = { -2.2259, -1.0956, 0.7937 },
			},
			MiTarseG = {
				peau = { 2.2259, -1.0956, 0.7937 },
			},
			Queue1 = {
				peau = { 0, 2.0664, 1.6704 },
			},
			Queue2 = {
				peau = { 0, 3.8186, 1.2559 },
			},
			Tete = {
				lueur = { 0, -4.0193, 3.3704 },
				peau = { 0, -3.5345, 3.5791 },
			},
		},
	},
	belier_foudre = {
		morphotype = "Quadrupede",
		hauteur = 8,
		style = "corne",
		allure = "bondissant",
		squelette = {
			{ "Bassin", "Racine" },
			{ "Colonne", "Bassin" },
			{ "Queue1", "Bassin" },
			{ "HancheArG", "Bassin" },
			{ "HancheArD", "Bassin" },
			{ "Poitrine", "Colonne" },
			{ "Queue2", "Queue1" },
			{ "GenouArG", "HancheArG" },
			{ "GenouArD", "HancheArD" },
			{ "Cou", "Poitrine" },
			{ "EpauleAvG", "Poitrine" },
			{ "PatteArG", "GenouArG" },
			{ "EpauleAvD", "Poitrine" },
			{ "PatteArD", "GenouArD" },
			{ "Tete", "Cou" },
			{ "CoudeAvG", "EpauleAvG" },
			{ "CoudeAvD", "EpauleAvD" },
			{ "Machoire", "Tete" },
			{ "PatteAvG", "CoudeAvG" },
			{ "PatteAvD", "CoudeAvD" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 1.4064, 3.809 },
			Colonne = { 0, 0.5124, 3.8587 },
			Queue1 = { 0, 2.3998, 4.256 },
			HancheArG = { 0.9437, 1.4561, 3.2626 },
			HancheArD = { -0.9437, 1.4561, 3.2626 },
			Poitrine = { 0, -0.481, 3.9084 },
			Queue2 = { 0, 2.7475, 4.107 },
			GenouArG = { 1.0431, 1.3071, 2.3189 },
			GenouArD = { -1.0431, 1.3071, 2.3189 },
			Cou = { 0, -1.1764, 4.6037 },
			EpauleAvG = { 0.9437, -0.8784, 3.2626 },
			PatteArG = { 1.0431, 1.6548, 1.4745 },
			EpauleAvD = { -0.9437, -0.8784, 3.2626 },
			PatteArD = { -1.0431, 1.6548, 1.4745 },
			Tete = { 0, -1.6234, 5.3984 },
			CoudeAvG = { 0.9934, -1.0274, 2.2693 },
			CoudeAvD = { -0.9934, -1.0274, 2.2693 },
			Machoire = { 0, -2.0704, 4.9017 },
			PatteAvG = { 0.9934, -1.1267, 1.4249 },
			PatteAvD = { -0.9934, -1.1267, 1.4249 },
		},
		parties = {
			Bassin = {
				peau = { 0, 1.4082, 3.9759 },
			},
			Colonne = {
				peau = { 0, 0.5586, 3.9794 },
			},
			Cou = {
				peau = { 0.0527, -1.3252, 4.5797 },
			},
			CoudeAvD = {
				peau = { -0.9934, -1.0667, 1.4337 },
			},
			CoudeAvG = {
				peau = { 0.9934, -1.0667, 1.4337 },
			},
			EpauleAvD = {
				peau = { -0.9677, -0.9382, 3.0157 },
			},
			EpauleAvG = {
				peau = { 1.0191, -0.9382, 3.0157 },
			},
			GenouArD = {
				peau = { -1.0431, 1.4777, 1.5448 },
			},
			GenouArG = {
				peau = { 1.0431, 1.4777, 1.5448 },
			},
			HancheArD = {
				peau = { -1.041, 1.4181, 3.0341 },
			},
			HancheArG = {
				peau = { 1.041, 1.4181, 3.0341 },
			},
			Machoire = {
				peau = { 0, -2.5565, 4.4487 },
			},
			PatteArD = {
				peau = { -1.0524, 1.4636, 0.368 },
			},
			PatteArG = {
				peau = { 1.0524, 1.4636, 0.368 },
			},
			PatteAvD = {
				peau = { -0.9841, -1.2682, 0.368 },
			},
			PatteAvG = {
				peau = { 1.0027, -1.2682, 0.368 },
			},
			Poitrine = {
				peau = { 0.022, -0.5208, 3.9445 },
			},
			Queue1 = {
				lueur = { 0.0572, 2.906, 4.1852 },
				peau = { -0.0059, 2.5367, 4.3554 },
			},
			Queue2 = {
				lueur = { 0.0351, 3.2567, 3.4013 },
			},
			Tete = {
				lueur = { 0, -2.0953, 6.4012 },
				peau = { 0, -1.8155, 5.6399 },
			},
		},
	},
	belouga_des_nuees = {
		morphotype = "Flottant",
		hauteur = 4.5,
		style = "coup_queue",
		allure = "glissant",
		squelette = {
			{ "Corps", "Racine" },
			{ "Tete", "Corps" },
			{ "BrasG", "Corps" },
			{ "BrasD", "Corps" },
			{ "Queue", "Corps" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Corps = { 0, -0.5813, 1.6839 },
			Tete = { 0, -1.3776, 1.7976 },
			BrasG = { 1.365, -1.0932, 1.0583 },
			BrasD = { -1.365, -1.0932, 1.0583 },
			Queue = { 0, 1.125, 1.6839 },
		},
		parties = {
			BrasD = {
				peau = { -2.1806, -0.8679, 0.6945 },
			},
			BrasG = {
				peau = { 2.1806, -0.8679, 0.6945 },
			},
			Corps = {
				lueur = { 0, -0.496, 3.1594 },
				peau = { -0.0005, -0.0301, 1.8373 },
			},
			Queue = {
				peau = { 0, 2.4018, 1.921 },
			},
			Tete = {
				lueur = { 0, -1.8553, 3.843 },
				peau = { 0, -1.4927, 1.7273 },
			},
		},
	},
	bernard_canon = {
		morphotype = "Crustace",
		hauteur = 5,
		style = "pince",
		allure = "lourd",
		squelette = {
			{ "Corps", "Racine" },
			{ "Tete", "Corps" },
			{ "PinceBrasG", "Corps" },
			{ "PinceBrasD", "Corps" },
			{ "P1CuisseG", "Corps" },
			{ "P1CuisseD", "Corps" },
			{ "P2CuisseG", "Corps" },
			{ "P2CuisseD", "Corps" },
			{ "P3CuisseG", "Corps" },
			{ "P3CuisseD", "Corps" },
			{ "PinceMainG", "PinceBrasG" },
			{ "PinceMainD", "PinceBrasD" },
			{ "P1TarseG", "P1CuisseG" },
			{ "P1TarseD", "P1CuisseD" },
			{ "P2TarseG", "P2CuisseG" },
			{ "P2TarseD", "P2CuisseD" },
			{ "P3TarseG", "P3CuisseG" },
			{ "P3TarseD", "P3CuisseD" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Corps = { -0.1817, 0.6842, 1.551 },
			Tete = { -0.1817, -0.5838, 1.4665 },
			PinceBrasG = { 0.4945, -0.6683, 1.3397 },
			PinceBrasD = { -0.858, -0.6683, 1.3397 },
			P1CuisseG = { 0.4945, -0.4147, 1.2552 },
			P1CuisseD = { -0.858, -0.4147, 1.2552 },
			P2CuisseG = { 0.5368, 0.0502, 1.2552 },
			P2CuisseD = { -0.9003, 0.0502, 1.2552 },
			P3CuisseG = { 0.4945, 0.4729, 1.2129 },
			P3CuisseD = { -0.858, 0.4729, 1.2129 },
			PinceMainG = { 1.678, -1.5136, 2.0582 },
			PinceMainD = { -1.492, -1.8095, 0.7057 },
			P1TarseG = { 1.2131, -0.7106, 1.2974 },
			P1TarseD = { -1.5765, -0.7106, 1.2974 },
			P2TarseG = { 1.4244, -0.0343, 1.3397 },
			P2TarseD = { -1.7879, -0.0343, 1.3397 },
			P3TarseG = { 0.9172, 0.3461, 1.0016 },
			P3TarseD = { -1.2807, 0.3461, 1.0016 },
		},
		parties = {
			Corps = {
				lueur_feu = { -0.0757, 2.6408, 4.6537 },
				lueur_flamme = { -0.0803, 2.5017, 4.5942 },
				peau = { -0.1817, 0.7187, 2.3941 },
			},
			P1CuisseD = {
				peau = { -1.2386, -0.5587, 1.2784 },
			},
			P1CuisseG = {
				peau = { 0.8752, -0.5587, 1.2784 },
			},
			P1TarseD = {
				peau = { -1.726, -0.7708, 0.7102 },
			},
			P1TarseG = {
				peau = { 1.3626, -0.7708, 0.7102 },
			},
			P2CuisseD = {
				peau = { -1.3809, 0.0148, 1.2906 },
			},
			P2CuisseG = {
				peau = { 1.0174, 0.0148, 1.2906 },
			},
			P2TarseD = {
				peau = { -1.9924, -0.0628, 0.7351 },
			},
			P2TarseG = {
				peau = { 1.629, -0.0628, 0.7351 },
			},
			P3CuisseD = {
				peau = { -1.0845, 0.4186, 1.1131 },
			},
			P3CuisseG = {
				peau = { 0.721, 0.4186, 1.1131 },
			},
			P3TarseD = {
				peau = { -1.2997, 0.2861, 0.5579 },
			},
			P3TarseG = {
				peau = { 0.9362, 0.2861, 0.5579 },
			},
			PinceBrasD = {
				peau = { -1.2388, -1.2076, 1.0404 },
			},
			PinceBrasG = {
				peau = { 1.0952, -1.0755, 1.656 },
			},
			PinceMainD = {
				peau = { -1.4039, -2.4202, 0.6876 },
			},
			PinceMainG = {
				peau = { 1.7972, -1.6466, 2.8305 },
			},
			Tete = {
				lueur_flamme = { -0.1817, -2.3928, 2.5992 },
				peau = { -0.1817, -1.2834, 1.9554 },
			},
		},
	},
	bouquetin_gravelame = {
		morphotype = "Quadrupede",
		hauteur = 5.5,
		style = "corne",
		allure = "bondissant",
		squelette = {
			{ "Bassin", "Racine" },
			{ "Colonne", "Bassin" },
			{ "Queue1", "Bassin" },
			{ "HancheArG", "Bassin" },
			{ "HancheArD", "Bassin" },
			{ "Poitrine", "Colonne" },
			{ "Queue2", "Queue1" },
			{ "GenouArG", "HancheArG" },
			{ "GenouArD", "HancheArD" },
			{ "Cou", "Poitrine" },
			{ "EpauleAvG", "Poitrine" },
			{ "PatteArG", "GenouArG" },
			{ "EpauleAvD", "Poitrine" },
			{ "PatteArD", "GenouArD" },
			{ "Tete", "Cou" },
			{ "CoudeAvG", "EpauleAvG" },
			{ "CoudeAvD", "EpauleAvD" },
			{ "Machoire", "Tete" },
			{ "PatteAvG", "CoudeAvG" },
			{ "PatteAvD", "CoudeAvD" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.9795, 2.2845 },
			Colonne = { 0, 0.4715, 2.3769 },
			Queue1 = { 0, 1.5799, 2.7925 },
			HancheArG = { 0.5542, 1.0719, 2.0998 },
			HancheArD = { -0.5542, 1.0719, 2.0998 },
			Poitrine = { 0, -0.1289, 2.3769 },
			Queue2 = { 0, 1.857, 2.9773 },
			GenouArG = { 0.665, 0.9795, 1.3608 },
			GenouArD = { -0.665, 0.9795, 1.3608 },
			Cou = { 0, -0.5907, 2.8387 },
			EpauleAvG = { 0.5542, -0.406, 2.0536 },
			PatteArG = { 0.665, 1.349, 0.7143 },
			EpauleAvD = { -0.5542, -0.406, 2.0536 },
			PatteArD = { -0.665, 1.349, 0.7143 },
			Tete = { 0, -0.9602, 3.4391 },
			CoudeAvG = { 0.6281, -0.4522, 1.2685 },
			CoudeAvD = { -0.6281, -0.4522, 1.2685 },
			Machoire = { 0, -1.2835, 3.1158 },
			PatteAvG = { 0.6466, -0.4983, 0.5757 },
			PatteAvD = { -0.6466, -0.4983, 0.5757 },
		},
		parties = {
			Bassin = {
				peau = { 0, 1.177, 2.6501 },
			},
			Colonne = {
				peau = { 0, 0.4907, 2.7463 },
			},
			Cou = {
				peau = { 0, -0.6616, 2.9648 },
			},
			CoudeAvD = {
				peau = { -0.6281, -0.4522, 0.969 },
			},
			CoudeAvG = {
				peau = { 0.6281, -0.4522, 0.969 },
			},
			EpauleAvD = {
				peau = { -0.5629, -0.406, 1.8156 },
			},
			EpauleAvG = {
				peau = { 0.5629, -0.406, 1.8156 },
			},
			GenouArD = {
				peau = { -0.6835, 1.1357, 1.0648 },
			},
			GenouArG = {
				peau = { 0.6835, 1.1357, 1.0648 },
			},
			HancheArD = {
				peau = { -0.5774, 1.0972, 1.8881 },
			},
			HancheArG = {
				peau = { 0.5774, 1.0972, 1.8881 },
			},
			Machoire = {
				peau = { 0, -1.6494, 2.4612 },
			},
			PatteArD = {
				peau = { -0.665, 1.1088, 0.4386 },
			},
			PatteArG = {
				peau = { 0.665, 1.1088, 0.4386 },
			},
			PatteAvD = {
				peau = { -0.6466, -0.6277, 0.3705 },
			},
			PatteAvG = {
				peau = { 0.6466, -0.6277, 0.3705 },
			},
			Poitrine = {
				peau = { 0, -0.1711, 2.8523 },
			},
			Queue1 = {
				peau = { 0, 1.7753, 2.8502 },
			},
			Queue2 = {
				peau = { 0, 1.9846, 3.1255 },
			},
			Tete = {
				lueur = { 0, -0.4476, 4.3869 },
				peau = { 0, -0.8274, 4.2048 },
			},
		},
	},
	cendrelin = {
		morphotype = "Bipede",
		hauteur = 4,
		style = "lame",
		allure = "bondissant",
		squelette = {
			{ "Bassin", "Racine" },
			{ "Poitrine", "Bassin" },
			{ "HancheG", "Bassin" },
			{ "HancheD", "Bassin" },
			{ "Cou", "Poitrine" },
			{ "EpauleG", "Poitrine" },
			{ "EpauleD", "Poitrine" },
			{ "GenouG", "HancheG" },
			{ "GenouD", "HancheD" },
			{ "Tete", "Cou" },
			{ "CoudeG", "EpauleG" },
			{ "CoudeD", "EpauleD" },
			{ "PiedG", "GenouG" },
			{ "PiedD", "GenouD" },
			{ "MainG", "CoudeG" },
			{ "MainD", "CoudeD" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, -0.2691, 1.0401 },
			Poitrine = { 0, -0.2691, 1.4886 },
			HancheG = { 0.2691, -0.2691, 1.0401 },
			HancheD = { -0.2691, -0.2691, 1.0401 },
			Cou = { 0, -0.289, 2.1364 },
			EpauleG = { 0.5481, -0.2691, 1.967 },
			EpauleD = { -0.5481, -0.2691, 1.967 },
			GenouG = { 0.3588, -0.4086, 0.6415 },
			GenouD = { -0.3588, -0.4086, 0.6415 },
			Tete = { 0, -0.3189, 2.3357 },
			CoudeG = { 0.8969, -0.289, 1.5883 },
			CoudeD = { -0.8969, -0.289, 1.5883 },
			PiedG = { 0.3787, -0.2292, 0.2628 },
			PiedD = { -0.3787, -0.2292, 0.2628 },
			MainG = { 1.0165, -0.6079, 1.4886 },
			MainD = { -1.0165, -0.6079, 1.4886 },
		},
		parties = {
			Bassin = {
				lueur_braise = { 0, 1.0962, 1.5211 },
				peau = { 0.0102, 0.168, 1.1476 },
			},
			Cou = {
				peau = { 0, -0.2691, 2.1838 },
			},
			CoudeD = {
				peau = { -0.9359, -0.379, 1.5536 },
			},
			CoudeG = {
				peau = { 0.9359, -0.379, 1.5536 },
			},
			EpauleD = {
				peau = { -0.7049, -0.2683, 1.8135 },
			},
			EpauleG = {
				peau = { 0.7125, -0.2722, 1.816 },
			},
			GenouD = {
				peau = { -0.3573, -0.3603, 0.488 },
			},
			GenouG = {
				peau = { 0.3722, -0.3602, 0.4879 },
			},
			HancheD = {
				peau = { -0.2953, -0.3257, 0.8672 },
			},
			HancheG = {
				peau = { 0.3114, -0.3332, 0.8695 },
			},
			MainD = {
				peau = { -1.0459, -0.6821, 1.8585 },
			},
			MainG = {
				peau = { 1.0393, -0.7601, 1.4128 },
			},
			PiedD = {
				peau = { -0.3787, -0.3126, 0.1585 },
			},
			PiedG = {
				peau = { 0.3787, -0.3126, 0.1585 },
			},
			Poitrine = {
				lueur_braise = { -0.0027, -0.6732, 1.7813 },
				peau = { 0, -0.1612, 1.8464 },
			},
			Tete = {
				lueur_braise = { 0.0837, -0.6861, 2.8869 },
				lueur_oeil = { 0, -0.9786, 3.0159 },
				peau = { 0, -0.3657, 3.0265 },
			},
		},
	},
	cerf_lunaire = {
		morphotype = "Quadrupede",
		hauteur = 8,
		style = "corne",
		allure = "bondissant",
		squelette = {
			{ "Bassin", "Racine" },
			{ "Colonne", "Bassin" },
			{ "Queue1", "Bassin" },
			{ "HancheArG", "Bassin" },
			{ "HancheArD", "Bassin" },
			{ "Poitrine", "Colonne" },
			{ "Queue2", "Queue1" },
			{ "GenouArG", "HancheArG" },
			{ "GenouArD", "HancheArD" },
			{ "Cou", "Poitrine" },
			{ "EpauleAvG", "Poitrine" },
			{ "PatteArG", "GenouArG" },
			{ "EpauleAvD", "Poitrine" },
			{ "PatteArD", "GenouArD" },
			{ "Tete", "Cou" },
			{ "CoudeAvG", "EpauleAvG" },
			{ "CoudeAvD", "EpauleAvD" },
			{ "Machoire", "Tete" },
			{ "PatteAvG", "CoudeAvG" },
			{ "PatteAvD", "CoudeAvD" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.939, 3.3285 },
			Colonne = { 0, 0.1814, 3.3285 },
			Queue1 = { 0, 1.4861, 3.7073 },
			HancheArG = { 0.505, 0.981, 3.3285 },
			HancheArD = { -0.505, 0.981, 3.3285 },
			Poitrine = { 0, -0.6603, 3.3706 },
			Queue2 = { 0, 1.9069, 3.9177 },
			GenouArG = { 0.606, 0.8127, 2.2343 },
			GenouArD = { -0.606, 0.8127, 2.2343 },
			Cou = { 0, -1.1232, 3.7494 },
			EpauleAvG = { 0.505, -0.9128, 3.2443 },
			PatteArG = { 0.5892, 1.4019, 1.1822 },
			EpauleAvD = { -0.505, -0.9128, 3.2443 },
			PatteArD = { -0.5892, 1.4019, 1.1822 },
			Tete = { 0, -1.5862, 5.1803 },
			CoudeAvG = { 0.5555, -0.9128, 1.9818 },
			CoudeAvD = { -0.5555, -0.9128, 1.9818 },
			Machoire = { 0, -1.8387, 4.9698 },
			PatteAvG = { 0.5724, -0.9801, 0.635 },
			PatteAvD = { -0.5724, -0.9801, 0.635 },
		},
		parties = {
			Bassin = {
				lueur_etoile = { -0.0123, 0.995, 3.5544 },
				peau = { 0, 0.9895, 3.4127 },
			},
			Colonne = {
				lueur_etoile = { 0.029, 0.2318, 3.5615 },
				peau = { 0, 0.1832, 3.3285 },
			},
			Cou = {
				peau = { 0, -1.1534, 4.0544 },
			},
			CoudeAvD = {
				peau = { -0.5555, -0.9128, 1.3626 },
			},
			CoudeAvG = {
				peau = { 0.5555, -0.9128, 1.3626 },
			},
			EpauleAvD = {
				peau = { -0.5274, -0.9296, 2.8143 },
			},
			EpauleAvG = {
				peau = { 0.5274, -0.9296, 2.8143 },
			},
			GenouArD = {
				peau = { -0.606, 1.0567, 1.7689 },
			},
			GenouArG = {
				peau = { 0.606, 1.0567, 1.7689 },
			},
			HancheArD = {
				peau = { -0.527, 1.0063, 2.9721 },
			},
			HancheArG = {
				peau = { 0.527, 1.0063, 2.9721 },
			},
			Machoire = {
				peau = { 0, -2.206, 4.9859 },
			},
			PatteArD = {
				peau = { -0.5892, 1.2249, 0.67 },
			},
			PatteArG = {
				peau = { 0.5892, 1.2249, 0.67 },
			},
			PatteAvD = {
				peau = { -0.5808, -1.0854, 0.3952 },
			},
			PatteAvG = {
				peau = { 0.5808, -1.0854, 0.3952 },
			},
			Poitrine = {
				lueur_etoile = { -0.0159, -0.5313, 3.6799 },
				peau = { 0, -0.6769, 3.351 },
			},
			Queue1 = {
				peau = { 0.0237, 1.9769, 3.9139 },
			},
			Queue2 = {
				peau = { 0.0186, 2.2994, 4.1436 },
			},
			Tete = {
				lueur_bois_neon = { 0, -1.5651, 6.8125 },
				lueur_flamme = { 0, -1.4641, 5.639 },
				lueur_oeil = { 0, -2.0722, 5.3897 },
				peau = { 0, -2.0685, 5.8876 },
			},
		},
	},
	chacal_sentinelle = {
		morphotype = "BipedeBestial",
		hauteur = 6.5,
		style = "lame",
		allure = "standard",
		squelette = {
			{ "Bassin", "Racine" },
			{ "Poitrine", "Bassin" },
			{ "HancheG", "Bassin" },
			{ "HancheD", "Bassin" },
			{ "Queue", "Bassin" },
			{ "Cou", "Poitrine" },
			{ "EpauleG", "Poitrine" },
			{ "EpauleD", "Poitrine" },
			{ "GenouG", "HancheG" },
			{ "GenouD", "HancheD" },
			{ "Tete", "Cou" },
			{ "CoudeG", "EpauleG" },
			{ "CoudeD", "EpauleD" },
			{ "PiedG", "GenouG" },
			{ "PiedD", "GenouD" },
			{ "Machoire", "Tete" },
			{ "MainG", "CoudeG" },
			{ "MainD", "CoudeD" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0.1561, -0.1514, 2.1346 },
			Poitrine = { 0.1561, -0.1514, 2.693 },
			HancheG = { 0.5749, -0.1514, 2.0416 },
			HancheD = { -0.2627, -0.1514, 2.0416 },
			Queue = { 0.1561, 0.2674, 2.0881 },
			Cou = { 0.1561, -0.1979, 3.6236 },
			EpauleG = { 1.0402, -0.1514, 3.4561 },
			EpauleD = { -0.728, -0.1514, 3.4561 },
			GenouG = { 0.6679, -0.5702, 1.2506 },
			GenouD = { -0.3557, -0.5702, 1.2506 },
			Tete = { 0.1561, -0.2445, 4.1354 },
			CoudeG = { 1.3473, -0.1328, 2.7395 },
			CoudeD = { -1.0351, -0.1328, 2.7395 },
			PiedG = { 0.6959, 0.1092, 0.6271 },
			PiedD = { -0.3836, 0.1092, 0.6271 },
			Machoire = { 0.1561, -0.1514, 4.275 },
			MainG = { 1.459, -0.3561, 2.0881 },
			MainD = { -1.1095, -0.7098, 2.3673 },
		},
		parties = {
			Bassin = {
				peau = { 0.1686, -0.2838, 1.6725 },
			},
			Cou = {
				peau = { 0.1741, -0.2026, 3.9214 },
			},
			CoudeD = {
				peau = { -1.0731, -0.3557, 2.5821 },
			},
			CoudeG = {
				peau = { 1.4095, -0.2285, 2.4905 },
			},
			EpauleD = {
				peau = { -0.7909, -0.1514, 3.1816 },
			},
			EpauleG = {
				peau = { 1.1139, -0.1514, 3.1844 },
			},
			GenouD = {
				peau = { -0.3617, -0.2848, 0.9856 },
			},
			GenouG = {
				peau = { 0.6905, -0.2857, 0.9899 },
			},
			HancheD = {
				peau = { -0.2752, -0.316, 1.7123 },
			},
			HancheG = {
				peau = { 0.6221, -0.3282, 1.7011 },
			},
			Machoire = {
				peau = { 0.1561, -0.7059, 4.1185 },
			},
			MainD = {
				peau = { -1.1467, -0.7898, 3.0942 },
			},
			MainG = {
				peau = { 1.4401, -0.4871, 1.8579 },
			},
			PiedD = {
				peau = { -0.3883, -0.2595, 0.4125 },
			},
			PiedG = {
				peau = { 0.7005, -0.2595, 0.4125 },
			},
			Poitrine = {
				lueur = { 0.1561, -1.0448, 3.0652 },
				peau = { 0.1561, -0.2058, 3.0216 },
			},
			Queue = {
				peau = { 0.1561, 0.9558, 1.5172 },
			},
			Tete = {
				lueur = { 0.1561, -0.818, 4.6497 },
				peau = { 0.1561, -0.7166, 5.1061 },
			},
		},
	},
	chaman_cepe = {
		morphotype = "Bipede",
		hauteur = 6.5,
		style = "lame",
		allure = "standard",
		squelette = {
			{ "Bassin", "Racine" },
			{ "Poitrine", "Bassin" },
			{ "HancheG", "Bassin" },
			{ "HancheD", "Bassin" },
			{ "Cou", "Poitrine" },
			{ "EpauleG", "Poitrine" },
			{ "EpauleD", "Poitrine" },
			{ "GenouG", "HancheG" },
			{ "GenouD", "HancheD" },
			{ "Cape", "Poitrine" },
			{ "Tete", "Cou" },
			{ "CoudeG", "EpauleG" },
			{ "CoudeD", "EpauleD" },
			{ "PiedG", "GenouG" },
			{ "PiedD", "GenouD" },
			{ "CapeBas", "Cape" },
			{ "MainG", "CoudeG" },
			{ "MainD", "CoudeD" },
			{ "Chapeau", "Tete" },
			{ "Barbe", "Tete" },
			{ "MiniG", "Chapeau" },
			{ "MiniD", "Chapeau" },
			{ "Baton", "MainD" },
			{ "Fiole", "Baton" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0, 0.9401 },
			Poitrine = { 0, 0, 1.233 },
			HancheG = { 0.6054, 0, 0.9108 },
			HancheD = { -0.6054, 0, 0.9108 },
			Cou = { 0, 0.0195, 2.4047 },
			EpauleG = { 1.035, 0.0195, 2.3754 },
			EpauleD = { -1.035, 0.0195, 2.3754 },
			GenouG = { 0.6445, -0.0488, 0.6178 },
			GenouD = { -0.6445, -0.0488, 0.6178 },
			Cape = { 0, 0.83, 2.6488 },
			Tete = { 0, 0.0195, 2.6488 },
			CoudeG = { 1.4647, -0.0195, 1.8091 },
			CoudeD = { -1.4842, -0.6054, 2.063 },
			PiedG = { 0.6835, 0.0195, 0.3249 },
			PiedD = { -0.6835, 0.0195, 0.3249 },
			CapeBas = { 0, 1.1717, 1.7505 },
			MainG = { 1.5818, -0.1367, 1.3013 },
			MainD = { -1.9138, -1.0741, 2.1997 },
			Chapeau = { 0, 0.0586, 4.0159 },
			Barbe = { 0, -0.7812, 3.0394 },
			MiniG = { 0.8079, -0.1525, 5.6799 },
			MiniD = { -1.3141, 0.0222, 5.3404 },
			Baton = { -2.0896, -1.3084, 2.1997 },
			Fiole = { -2.6581, -1.6121, 3.967 },
		},
		parties = {
			Barbe = {
				peau = { -0.0045, -0.8035, 2.309 },
			},
			Bassin = {
				peau = { 0, 0.0244, 0.9167 },
			},
			Baton = {
				peau = { -2.5096, -1.5356, 3.1656 },
			},
			Cape = {
				peau = { 0, 0.3107, 1.9882 },
			},
			CapeBas = {
				peau = { -0.0017, 0.801, 1.0958 },
			},
			Chapeau = {
				lueur = { -0.1599, -1.0651, 4.1804 },
				peau = { 0.005, 0.0995, 4.6985 },
			},
			CoudeD = {
				peau = { -1.6522, -0.7984, 1.988 },
			},
			CoudeG = {
				peau = { 1.5427, -0.0705, 1.679 },
			},
			EpauleD = {
				peau = { -1.1869, -0.258, 2.2671 },
			},
			EpauleG = {
				peau = { 1.1828, -0.0062, 2.1601 },
			},
			Fiole = {
				lueur = { -2.6581, -1.6121, 3.1078 },
				peau = { -2.6581, -1.6121, 3.6302 },
			},
			GenouD = {
				peau = { -0.6724, -0.0052, 0.4946 },
			},
			GenouG = {
				peau = { 0.6724, -0.0052, 0.4946 },
			},
			HancheD = {
				peau = { -0.6199, -0.0151, 0.7638 },
			},
			HancheG = {
				peau = { 0.6199, -0.0151, 0.7638 },
			},
			MainD = {
				peau = { -2.0556, -1.2488, 2.2093 },
			},
			MainG = {
				peau = { 1.5847, -0.2359, 1.0744 },
			},
			MiniD = {
				peau = { -1.3586, 0.0041, 5.6882 },
			},
			MiniG = {
				peau = { 1.0939, -0.3778, 6.0168 },
			},
			PiedD = {
				peau = { -0.7148, -0.1394, 0.2637 },
			},
			PiedG = {
				peau = { 0.7148, -0.1394, 0.2637 },
			},
			Poitrine = {
				peau = { 0, -0.0586, 1.6583 },
			},
			Tete = {
				lueur = { 0, -0.8697, 3.5276 },
				peau = { 0, -0.2196, 3.4152 },
			},
		},
	},
	chauve_cristal = {
		morphotype = "Volant",
		hauteur = 5.5,
		style = "morsure",
		allure = "tremblant",
		squelette = {
			{ "Corps", "Racine" },
			{ "Tete", "Corps" },
			{ "AileG", "Corps" },
			{ "AileD", "Corps" },
			{ "SerreG", "Corps" },
			{ "SerreD", "Corps" },
			{ "BoutAileG", "AileG" },
			{ "BoutAileD", "AileD" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Corps = { 0, -0.0244, 1.4121 },
			Tete = { 0, -0.1231, 2.1029 },
			AileG = { 0.6414, 0.1236, 1.8562 },
			AileD = { -0.6414, 0.1236, 1.8562 },
			SerreG = { 0.3947, -0.0737, 0.8201 },
			SerreD = { -0.3947, -0.0737, 0.8201 },
			BoutAileG = { 2.2202, 0.173, 2.5963 },
			BoutAileD = { -2.2202, 0.173, 2.5963 },
		},
		parties = {
			AileD = {
				peau = { -1.3938, 0.1112, 1.7329 },
			},
			AileG = {
				peau = { 1.3938, 0.1112, 1.7329 },
			},
			BoutAileD = {
				peau = { -3.2937, 0.125, 2.1049 },
			},
			BoutAileG = {
				peau = { 3.2937, 0.125, 2.1049 },
			},
			Corps = {
				peau = { 0, 0.2025, 1.4578 },
			},
			SerreD = {
				peau = { -0.4584, -0.3211, 0.5278 },
			},
			SerreG = {
				peau = { 0.4584, -0.3211, 0.5278 },
			},
			Tete = {
				lueur_cyan = { 0, -1.0112, 2.9219 },
				lueur_reflet = { 0, -1.1789, 3.0502 },
				peau = { 0, -0.1177, 3.7292 },
			},
		},
	},
	chauve_glace = {
		morphotype = "Volant",
		hauteur = 4,
		style = "morsure",
		allure = "tremblant",
		squelette = {
			{ "Corps", "Racine" },
			{ "Tete", "Corps" },
			{ "AileG", "Corps" },
			{ "AileD", "Corps" },
			{ "SerreG", "Corps" },
			{ "SerreD", "Corps" },
			{ "BoutAileG", "AileG" },
			{ "BoutAileD", "AileD" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Corps = { 0, -0.0353, 1.1759 },
			Tete = { 0, -0.0794, 1.7496 },
			AileG = { 0.4854, 0.0971, 1.4848 },
			AileD = { -0.4854, 0.0971, 1.4848 },
			SerreG = { 0.3354, -0.0794, 0.6906 },
			SerreD = { -0.3354, -0.0794, 0.6906 },
			BoutAileG = { 1.6768, 0.1412, 2.0143 },
			BoutAileD = { -1.6768, 0.1412, 2.0143 },
		},
		parties = {
			AileD = {
				peau = { -1.0698, 0.0971, 1.3581 },
			},
			AileG = {
				peau = { 1.0698, 0.0971, 1.3581 },
			},
			BoutAileD = {
				peau = { -2.3923, 0.1184, 1.6531 },
			},
			BoutAileG = {
				peau = { 2.3923, 0.1184, 1.6531 },
			},
			Corps = {
				peau = { 0, 0.1371, 1.3571 },
			},
			SerreD = {
				peau = { -0.3747, -0.2193, 0.5071 },
			},
			SerreG = {
				peau = { 0.3747, -0.2193, 0.5071 },
			},
			Tete = {
				lueur = { 0, -1.0149, 2.4129 },
				peau = { 0, -0.2557, 2.8317 },
			},
		},
	},
	cherubin_mecanique = {
		morphotype = "Volant",
		hauteur = 4.5,
		style = "coup_poing",
		allure = "bondissant",
		squelette = {
			{ "Corps", "Racine" },
			{ "Tete", "Corps" },
			{ "AileG", "Corps" },
			{ "AileD", "Corps" },
			{ "SerreG", "Corps" },
			{ "SerreD", "Corps" },
			{ "BrasG", "Corps" },
			{ "BrasD", "Corps" },
			{ "BoutAileG", "AileG" },
			{ "BoutAileD", "AileD" },
			{ "Halo", "Tete" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Corps = { 0, 0.5467, 1.6497 },
			Tete = { 0, 0.4973, 2.3416 },
			AileG = { 0.4448, 1.0409, 2.1439 },
			AileD = { -0.4448, 1.0409, 2.1439 },
			SerreG = { 0.3163, 0.5467, 1.0072 },
			SerreD = { -0.3163, 0.5467, 1.0072 },
			BrasG = { 0.6721, 0.4973, 1.9956 },
			BrasD = { -0.6721, 0.4973, 1.9956 },
			BoutAileG = { 1.3343, 1.1398, 2.5393 },
			BoutAileD = { -1.3343, 1.1398, 2.5393 },
			Halo = { 0, 0.5961, 4.0713 },
		},
		parties = {
			AileD = {
				peau = { -1.1924, 1.0511, 1.9075 },
			},
			AileG = {
				peau = { 1.1924, 1.0511, 1.9075 },
			},
			BoutAileD = {
				lueur = { -1.3343, 0.9025, 2.5393 },
				peau = { -1.9647, 1.1027, 3.0591 },
			},
			BoutAileG = {
				lueur = { 1.3343, 0.9025, 2.5393 },
				peau = { 1.9647, 1.1027, 3.0591 },
			},
			BrasD = {
				lueur = { -0.8619, -0.7014, 2.1753 },
				peau = { -1.03, -0.4349, 1.9668 },
			},
			BrasG = {
				peau = { 0.8402, 0.27, 1.6627 },
			},
			Corps = {
				lueur = { 0, -0.0661, 1.8276 },
				peau = { -0.0015, 0.7543, 1.6522 },
			},
			Halo = {
				lueur = { 0, 0.5617, 4.1533 },
				peau = { 0, 0.5961, 3.9489 },
			},
			SerreD = {
				peau = { -0.3855, 0.4782, 0.5522 },
			},
			SerreG = {
				peau = { 0.3855, 0.4782, 0.5522 },
			},
			Tete = {
				lueur = { 0, -0.2398, 3.1444 },
				peau = { 0, 0.2817, 2.9291 },
			},
		},
	},
	chronovore = {
		morphotype = "BipedeBestial",
		hauteur = 13,
		style = "lame",
		allure = "standard",
		squelette = {
			{ "Bassin", "Racine" },
			{ "Poitrine", "Bassin" },
			{ "HancheG", "Bassin" },
			{ "HancheD", "Bassin" },
			{ "Queue1", "Bassin" },
			{ "Cou", "Poitrine" },
			{ "EpauleG", "Poitrine" },
			{ "EpauleD", "Poitrine" },
			{ "GenouG", "HancheG" },
			{ "GenouD", "HancheD" },
			{ "AileG", "Poitrine" },
			{ "AileD", "Poitrine" },
			{ "Queue2", "Queue1" },
			{ "Tete", "Cou" },
			{ "CoudeG", "EpauleG" },
			{ "CoudeD", "EpauleD" },
			{ "PiedG", "GenouG" },
			{ "PiedD", "GenouD" },
			{ "Machoire", "Tete" },
			{ "MainG", "CoudeG" },
			{ "MainD", "CoudeD" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.955, 3.8095 },
			Poitrine = { 0, 0.955, 4.6492 },
			HancheG = { 0.8864, 1.0017, 3.7162 },
			HancheD = { -0.8864, 1.0017, 3.7162 },
			Queue1 = { 0, 1.7014, 3.7162 },
			Cou = { 0, 0.6751, 6.8885 },
			EpauleG = { 2.0994, 0.9084, 6.3753 },
			EpauleD = { -2.0994, 0.9084, 6.3753 },
			GenouG = { 1.3063, 0.3019, 2.3166 },
			GenouD = { -1.3063, 0.3019, 2.3166 },
			AileG = { 0.933, 1.7014, 6.3287 },
			AileD = { -0.933, 1.7014, 6.3287 },
			Queue2 = { 0.6531, 3.1943, 2.13 },
			Tete = { 0, 0.4885, 7.355 },
			CoudeG = { 2.7525, 0.8151, 5.0691 },
			CoudeD = { -2.7525, 0.8151, 5.0691 },
			PiedG = { 1.4462, 1.1883, 0.917 },
			PiedD = { -1.4462, 1.1883, 0.917 },
			Machoire = { 0, -0.2822, 7.4819 },
			MainG = { 3.0324, 0.1153, 4.0427 },
			MainD = { -3.0324, 0.1153, 4.0427 },
		},
		parties = {
			AileD = {
				lueur_cyan = { -2.5192, 1.5988, 8.1948 },
				peau = { -4.0841, 1.9844, 6.6907 },
			},
			AileG = {
				lueur_cyan = { 2.5192, 1.5988, 8.1948 },
				peau = { 4.0841, 1.9844, 6.6907 },
			},
			Bassin = {
				lueur_cyan = { 0, -0.1833, 4.1827 },
				peau = { 0, 0.7743, 3.1265 },
			},
			Cou = {
				peau = { 0, 0.7065, 7.1171 },
			},
			CoudeD = {
				lueur_cyan = { -2.8947, -0.2227, 4.5983 },
				peau = { -2.9616, 0.397, 4.5905 },
			},
			CoudeG = {
				lueur_cyan = { 2.9179, -0.2227, 4.5983 },
				peau = { 2.9627, 0.3927, 4.5843 },
			},
			EpauleD = {
				peau = { -2.3336, 0.8215, 6.0997 },
			},
			EpauleG = {
				peau = { 2.3326, 0.821, 6.1012 },
			},
			GenouD = {
				lueur_cyan = { -1.2938, -0.3419, 2.3166 },
				peau = { -1.3832, 0.6158, 1.6513 },
			},
			GenouG = {
				lueur_cyan = { 1.3187, -0.3419, 2.3166 },
				peau = { 1.3832, 0.6145, 1.6513 },
			},
			HancheD = {
				peau = { -1.105, 0.699, 3.1581 },
			},
			HancheG = {
				peau = { 1.105, 0.699, 3.1581 },
			},
			Machoire = {
				peau = { 0, -0.5974, 7.118 },
			},
			MainD = {
				lueur_clair = { -3.6422, -2.0562, 2.6516 },
				lueur_cyan = { -3.6738, -2.0522, 2.8748 },
				peau = { -3.0179, 0.0623, 3.9509 },
			},
			MainG = {
				lueur_clair = { 3.6422, -2.0562, 2.6516 },
				lueur_cyan = { 3.5432, -2.0851, 2.8748 },
				peau = { 3.0644, 0.0623, 3.9509 },
			},
			PiedD = {
				peau = { -1.5395, 0.4587, 0.6066 },
			},
			PiedG = {
				peau = { 1.5395, 0.4587, 0.6066 },
			},
			Poitrine = {
				lueur_cyan = { 0.0125, 0.6471, 9.1418 },
				lueur_sablier = { 0, -0.4912, 5.7222 },
				peau = { 0, 1.0435, 8.6396 },
			},
			Queue1 = {
				peau = { 0.2648, 2.4083, 2.9614 },
			},
			Queue2 = {
				peau = { 1.8312, 3.3314, 2.6871 },
			},
			Tete = {
				lueur_clair = { 0, -0.7832, 8.4398 },
				lueur_cyan = { 0, -0.8437, 8.9066 },
				peau = { 0, 0.042, 8.1961 },
			},
		},
	},
	cobra_oracle = {
		morphotype = "Serpentiforme",
		hauteur = 6,
		style = "morsure",
		allure = "rampant",
		squelette = {
			{ "Tete", "Racine" },
			{ "Orbe", "Racine" },
			{ "S1", "Tete" },
			{ "Machoire", "Tete" },
			{ "S2", "S1" },
			{ "S3", "S2" },
			{ "S4", "S3" },
			{ "S5", "S4" },
			{ "S6", "S5" },
			{ "S7", "S6" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Tete = { 0, 0.0161, 5.0099 },
			Orbe = { 0, -1.5398, 2.7468 },
			S1 = { 0, 0.0161, 5.0099 },
			Machoire = { 0, 0.1104, 4.9345 },
			S2 = { 0, 0.3461, 4.1141 },
			S3 = { 0, 0.2329, 2.6997 },
			S4 = { 0.387, 0.7962, 1.1266 },
			S5 = { -0.7741, -0.1298, 0.7612 },
			S6 = { 0.5458, 1.6208, 0.448 },
			S7 = { 0, -0.8208, 0.4272 },
		},
		parties = {
			Machoire = {
				peau = { 0, -0.3648, 4.7517 },
			},
			Orbe = {
				lueur = { 0, -1.4927, 2.7468 },
				peau = { 0, -1.4927, 2.7468 },
			},
			S1 = {
				lueur = { 0, 0.1009, 4.067 },
				peau = { 0, 0.273, 3.8832 },
			},
			S2 = {
				peau = { 0.0142, 0.2259, 3.3967 },
			},
			S3 = {
				peau = { 0.1187, 0.486, 1.85 },
			},
			S4 = {
				peau = { -0.0254, 0.1899, 0.9289 },
			},
			S5 = {
				peau = { -0.3574, 0.8461, 0.5988 },
			},
			S6 = {
				peau = { 0.7344, 0.4025, 0.439 },
			},
			S7 = {
				peau = { -0.6535, 0.3409, 0.4186 },
			},
			Tete = {
				lueur = { 0, -0.7645, 5.4344 },
				peau = { 0, -0.6963, 5.3106 },
			},
		},
	},
	coffre_mimique = {
		morphotype = "Quadrupede",
		hauteur = 5,
		style = "morsure",
		allure = "bondissant",
		squelette = {
			{ "Bassin", "Racine" },
			{ "Colonne", "Bassin" },
			{ "Queue1", "Bassin" },
			{ "HancheArG", "Bassin" },
			{ "HancheArD", "Bassin" },
			{ "Poitrine", "Colonne" },
			{ "Queue2", "Queue1" },
			{ "GenouArG", "HancheArG" },
			{ "GenouArD", "HancheArD" },
			{ "Cou", "Poitrine" },
			{ "EpauleAvG", "Poitrine" },
			{ "PatteArG", "GenouArG" },
			{ "EpauleAvD", "Poitrine" },
			{ "PatteArD", "GenouArD" },
			{ "Tete", "Cou" },
			{ "CoudeAvG", "EpauleAvG" },
			{ "CoudeAvD", "EpauleAvD" },
			{ "Machoire", "Tete" },
			{ "PatteAvG", "CoudeAvG" },
			{ "PatteAvD", "CoudeAvD" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.8234, 1.2292 },
			Colonne = { 0, 0.1857, 1.4684 },
			Queue1 = { 0, 1.461, 2.1857 },
			HancheArG = { 1.2753, 0.9828, 0.9503 },
			HancheArD = { -1.2753, 0.9828, 0.9503 },
			Poitrine = { 0, -0.0534, 1.4684 },
			Queue2 = { 0, 1.6603, 1.4285 },
			GenouArG = { 1.5942, 0.9031, 0.6075 },
			GenouArD = { -1.5942, 0.9031, 0.6075 },
			Cou = { 0, 1.3813, 2.4249 },
			EpauleAvG = { 1.2753, -0.731, 0.9503 },
			PatteArG = { 1.6101, 1.1023, 0.2727 },
			EpauleAvD = { -1.2753, -0.731, 0.9503 },
			PatteArD = { -1.6101, 1.1023, 0.2727 },
			Tete = { 0, 1.3813, 2.4249 },
			CoudeAvG = { 1.5942, -0.8107, 0.6075 },
			CoudeAvD = { -1.5942, -0.8107, 0.6075 },
			Machoire = { 0, 0.09, 2.943 },
			PatteAvG = { 1.6101, -0.9701, 0.2727 },
			PatteAvD = { -1.6101, -0.9701, 0.2727 },
		},
		parties = {
			Bassin = {
				peau = { 0, 0.7436, 1.1097 },
			},
			Colonne = {
				peau = { 0, 0.1857, 1.1097 },
			},
			Cou = {
				peau = { 0, 1.4212, 2.4249 },
			},
			CoudeAvD = {
				peau = { -1.5942, -0.858, 0.4648 },
			},
			CoudeAvG = {
				peau = { 1.5942, -0.858, 0.4648 },
			},
			EpauleAvD = {
				peau = { -1.4087, -0.7398, 0.8036 },
			},
			EpauleAvG = {
				peau = { 1.4087, -0.7398, 0.8036 },
			},
			GenouArD = {
				peau = { -1.5942, 0.9719, 0.4663 },
			},
			GenouArG = {
				peau = { 1.5942, 0.9719, 0.4663 },
			},
			HancheArD = {
				peau = { -1.4087, 0.974, 0.8036 },
			},
			HancheArG = {
				peau = { 1.4087, 0.974, 0.8036 },
			},
			Machoire = {
				lueur_blanc = { 0, 0.0183, 2.9509 },
				lueur_cyan = { 0, 0.09, 2.9828 },
			},
			PatteArD = {
				peau = { -1.6141, 0.8548, 0.2317 },
			},
			PatteArG = {
				peau = { 1.6141, 0.8548, 0.2317 },
			},
			PatteAvD = {
				peau = { -1.6141, -1.2176, 0.2317 },
			},
			PatteAvG = {
				peau = { 1.6141, -1.2176, 0.2317 },
			},
			Poitrine = {
				peau = { 0, -0.0812, 1.9377 },
			},
			Queue1 = {
				peau = { -0.0021, 1.5386, 1.8789 },
			},
			Queue2 = {
				peau = { 0, 1.5726, 1.1595 },
			},
			Tete = {
				peau = { 0, 0.375, 3.66 },
			},
		},
	},
	colosse_ensable = {
		morphotype = "Bipede",
		hauteur = 8.5,
		style = "lame",
		allure = "lourd",
		squelette = {
			{ "Bassin", "Racine" },
			{ "Poitrine", "Bassin" },
			{ "HancheG", "Bassin" },
			{ "HancheD", "Bassin" },
			{ "Cou", "Poitrine" },
			{ "EpauleG", "Poitrine" },
			{ "EpauleD", "Poitrine" },
			{ "GenouG", "HancheG" },
			{ "GenouD", "HancheD" },
			{ "Tete", "Cou" },
			{ "CoudeG", "EpauleG" },
			{ "CoudeD", "EpauleD" },
			{ "PiedG", "GenouG" },
			{ "PiedD", "GenouD" },
			{ "MainG", "CoudeG" },
			{ "MainD", "CoudeD" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { -0.3224, 1.0842, 2.9687 },
			Poitrine = { -0.3224, 1.0842, 3.6755 },
			HancheG = { 0.4786, 1.0842, 2.7802 },
			HancheD = { -1.1235, 1.0842, 2.7802 },
			Cou = { -0.3224, 1.0842, 5.9373 },
			EpauleG = { 1.7038, 1.0842, 5.5132 },
			EpauleD = { -2.3487, 1.0842, 5.5603 },
			GenouG = { 0.6671, 0.9899, 1.6021 },
			GenouD = { -1.312, 0.9899, 1.6021 },
			Tete = { -0.3224, 0.9899, 6.2672 },
			CoudeG = { 2.3164, 1.037, 4.4294 },
			CoudeD = { -2.8199, 1.037, 4.4765 },
			PiedG = { 0.7614, 1.0842, 0.5183 },
			PiedD = { -1.4062, 1.0842, 0.5183 },
			MainG = { 2.552, 0.6601, 3.2985 },
			MainD = { -3.0084, 0.3773, 3.5341 },
		},
		parties = {
			Bassin = {
				lueur = { -0.3107, 0.0946, 3.355 },
				peau = { -0.3224, 1.0788, 2.5775 },
			},
			Cou = {
				peau = { -0.3224, 1.0462, 6.1473 },
			},
			CoudeD = {
				peau = { -2.9306, 0.7237, 4.074 },
			},
			CoudeG = {
				peau = { 2.5043, 0.7801, 3.871 },
			},
			EpauleD = {
				peau = { -2.425, 1.0253, 5.3313 },
			},
			EpauleG = {
				peau = { 1.9186, 1.0253, 5.3577 },
			},
			GenouD = {
				peau = { -1.4196, 1.0041, 1.1582 },
			},
			GenouG = {
				peau = { 0.7935, 0.9795, 1.1602 },
			},
			HancheD = {
				peau = { -1.1987, 1.0278, 2.2744 },
			},
			HancheG = {
				peau = { 0.5538, 1.0278, 2.2744 },
			},
			MainD = {
				peau = { -2.9745, -0.5941, 5.3525 },
			},
			MainG = {
				lueur = { 2.5991, -0.0468, 2.733 },
				peau = { 2.6624, 0.6698, 2.3819 },
			},
			PiedD = {
				peau = { -1.4345, 0.7308, 0.3911 },
			},
			PiedG = {
				peau = { 0.7896, 0.7308, 0.3911 },
			},
			Poitrine = {
				lueur = { -0.3967, -0.0209, 4.4322 },
				peau = { -0.3065, 1.0103, 4.4011 },
			},
			Tete = {
				lueur = { -0.3224, -0.0043, 7.6931 },
				peau = { -0.3224, 1.0571, 6.8065 },
			},
		},
	},
	comte_nocturne = {
		morphotype = "BipedeBestial",
		hauteur = 9,
		style = "griffes",
		allure = "glissant",
		squelette = {
			{ "Bassin", "Racine" },
			{ "Poitrine", "Bassin" },
			{ "HancheG", "Bassin" },
			{ "HancheD", "Bassin" },
			{ "Cou", "Poitrine" },
			{ "EpauleG", "Poitrine" },
			{ "EpauleD", "Poitrine" },
			{ "GenouG", "HancheG" },
			{ "GenouD", "HancheD" },
			{ "AileG", "Poitrine" },
			{ "AileD", "Poitrine" },
			{ "Tete", "Cou" },
			{ "CoudeG", "EpauleG" },
			{ "CoudeD", "EpauleD" },
			{ "PiedG", "GenouG" },
			{ "PiedD", "GenouD" },
			{ "Machoire", "Tete" },
			{ "MainG", "CoudeG" },
			{ "MainD", "CoudeD" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, -0.0645, 3.3121 },
			Poitrine = { 0, -0.0645, 4.155 },
			HancheG = { 0.5454, -0.0645, 3.2129 },
			HancheD = { -0.5454, -0.0645, 3.2129 },
			Cou = { 0, -0.0645, 5.8408 },
			EpauleG = { 1.0908, -0.0645, 5.4937 },
			EpauleD = { -1.0908, -0.0645, 5.4937 },
			GenouG = { 0.6743, -0.1438, 1.8742 },
			GenouD = { -0.6743, -0.1438, 1.8742 },
			AileG = { 0.7437, 0.481, 5.4937 },
			AileD = { -0.7437, 0.481, 5.4937 },
			Tete = { 0, -0.1636, 6.1879 },
			CoudeG = { 1.6065, -0.0446, 4.5021 },
			CoudeD = { -1.6065, -0.0446, 4.5021 },
			PiedG = { 0.7338, -0.0149, 0.585 },
			PiedD = { -0.7338, -0.0149, 0.585 },
			Machoire = { 0, -0.1636, 6.535 },
			MainG = { 1.8643, -0.4115, 3.6592 },
			MainD = { -1.8643, -0.4115, 3.6592 },
		},
		parties = {
			AileD = {
				peau = { -3.0849, 0.6693, 5.4884 },
			},
			AileG = {
				peau = { 3.0849, 0.6693, 5.4884 },
			},
			Bassin = {
				lueur = { 0, -0.7388, 3.6393 },
				peau = { 0.0071, 0.1516, 2.8627 },
			},
			Cou = {
				peau = { 0, -0.0892, 6.0391 },
			},
			CoudeD = {
				peau = { -1.7927, -0.2961, 4.0824 },
			},
			CoudeG = {
				peau = { 1.7927, -0.2961, 4.0824 },
			},
			EpauleD = {
				peau = { -1.3228, -0.0642, 5.0418 },
			},
			EpauleG = {
				peau = { 1.3373, -0.0676, 5.0498 },
			},
			GenouD = {
				peau = { -0.6658, -0.1234, 1.25 },
			},
			GenouG = {
				peau = { 0.6927, -0.1236, 1.25 },
			},
			HancheD = {
				peau = { -0.5636, -0.0789, 2.6355 },
			},
			HancheG = {
				peau = { 0.601, -0.0752, 2.6361 },
			},
			Machoire = {
				peau = { 0, -0.4441, 6.2082 },
			},
			MainD = {
				peau = { -1.9486, -0.435, 3.1313 },
			},
			MainG = {
				peau = { 1.8145, -0.6679, 3.1313 },
			},
			PiedD = {
				peau = { -0.7984, -0.238, 0.2694 },
			},
			PiedG = {
				peau = { 0.7984, -0.238, 0.2694 },
			},
			Poitrine = {
				lueur = { 0, -1.1057, 4.6706 },
				peau = { 0, 0.119, 4.3303 },
			},
			Tete = {
				lueur = { 0, -1.1989, 7.2863 },
				peau = { 0, -0.3258, 7.6292 },
			},
		},
	},
	contremaitre_pilon = {
		morphotype = "Massif",
		hauteur = 12.5,
		style = "coup_poing",
		allure = "lourd",
		squelette = {
			{ "Bassin", "Racine" },
			{ "Poitrine", "Bassin" },
			{ "HancheG", "Bassin" },
			{ "HancheD", "Bassin" },
			{ "Tete", "Poitrine" },
			{ "EpauleG", "Poitrine" },
			{ "EpauleD", "Poitrine" },
			{ "GenouG", "HancheG" },
			{ "GenouD", "HancheD" },
			{ "CoudeG", "EpauleG" },
			{ "CoudeD", "EpauleD" },
			{ "PiedG", "GenouG" },
			{ "PiedD", "GenouD" },
			{ "PoingG", "CoudeG" },
			{ "PoingD", "CoudeD" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0, 3.6678 },
			Poitrine = { 0, 0, 4.549 },
			HancheG = { 1.2729, 0, 3.5699 },
			HancheD = { -1.2729, 0, 3.5699 },
			Tete = { 0, -1.1749, 8.3676 },
			EpauleG = { 2.9374, 0, 7.6822 },
			EpauleD = { -3.1332, 0, 7.7801 },
			GenouG = { 1.5666, -0.049, 2.1012 },
			GenouD = { -1.5666, -0.049, 2.1012 },
			CoudeG = { 4.0634, 0, 5.675 },
			CoudeD = { -4.6019, 0, 6.2135 },
			PiedG = { 1.6156, 0.0979, 0.8283 },
			PiedD = { -1.6156, 0.0979, 0.8283 },
			PoingG = { 4.3571, -0.5385, 3.6678 },
			PoingD = { -5.1404, -0.4406, 3.7168 },
		},
		parties = {
			Bassin = {
				peau = { 0, -0.1557, 3.359 },
			},
			CoudeD = {
				lueur = { -4.8562, -1.5397, 5.0345 },
				peau = { -4.8511, -0.247, 5.193 },
			},
			CoudeG = {
				peau = { 4.2999, -0.3913, 4.7972 },
			},
			EpauleD = {
				peau = { -3.7177, -0.3343, 7.4787 },
			},
			EpauleG = {
				peau = { 3.8298, 0, 7.4854 },
			},
			GenouD = {
				peau = { -1.6156, -0.0418, 1.5644 },
			},
			GenouG = {
				peau = { 1.6156, -0.0418, 1.5644 },
			},
			HancheD = {
				peau = { -1.3855, -0.0601, 2.8231 },
			},
			HancheG = {
				peau = { 1.3855, -0.0601, 2.8231 },
			},
			PiedD = {
				peau = { -1.7135, -0.3616, 0.4338 },
			},
			PiedG = {
				peau = { 1.7135, -0.3616, 0.4338 },
			},
			PoingD = {
				lueur = { -5.6357, -0.8459, 1.4201 },
				peau = { -5.7226, -0.9316, 2.269 },
			},
			PoingG = {
				peau = { 4.2421, -0.6907, 2.9457 },
			},
			Poitrine = {
				lueur = { -0.4073, 0.1524, 8.9847 },
				peau = { -0.3234, 0.0896, 8.3273 },
			},
			Tete = {
				lueur = { 0, -2.859, 8.1228 },
				lueur_lampe = { 0, -3.0304, 9.776 },
				peau = { 0, -1.7115, 9.2404 },
			},
		},
	},
	crabe_au_temple = {
		morphotype = "Crustace",
		hauteur = 7.5,
		style = "pince",
		allure = "lourd",
		squelette = {
			{ "Corps", "Racine" },
			{ "Tete", "Corps" },
			{ "PinceBrasG", "Corps" },
			{ "PinceBrasD", "Corps" },
			{ "P1CuisseG", "Corps" },
			{ "P1CuisseD", "Corps" },
			{ "P2CuisseG", "Corps" },
			{ "P2CuisseD", "Corps" },
			{ "P3CuisseG", "Corps" },
			{ "P3CuisseD", "Corps" },
			{ "PinceMainG", "PinceBrasG" },
			{ "PinceMainD", "PinceBrasD" },
			{ "P1TarseG", "P1CuisseG" },
			{ "P1TarseD", "P1CuisseD" },
			{ "P2TarseG", "P2CuisseG" },
			{ "P2TarseD", "P2CuisseD" },
			{ "P3TarseG", "P3CuisseG" },
			{ "P3TarseD", "P3CuisseD" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Corps = { 0.0654, 1.5043, 2.3077 },
			Tete = { 0.0654, -0.0046, 2.4852 },
			PinceBrasG = { 1.8406, 0.3504, 2.1302 },
			PinceBrasD = { -1.7097, 0.3504, 2.2189 },
			P1CuisseG = { 1.7518, 0.7498, 1.8639 },
			P1CuisseD = { -1.621, 0.7498, 1.8639 },
			P2CuisseG = { 1.9293, 1.3711, 1.8639 },
			P2CuisseD = { -1.7985, 1.3711, 1.8639 },
			P3CuisseG = { 1.7518, 2.0368, 1.8639 },
			P3CuisseD = { -1.621, 2.0368, 1.8639 },
			PinceMainG = { 2.6394, -0.6259, 1.7751 },
			PinceMainD = { -3.0855, -0.5372, 2.4408 },
			P1TarseG = { 2.8169, 0.3948, 2.3077 },
			P1TarseD = { -2.686, 0.3948, 2.3077 },
			P2TarseG = { 3.1276, 1.4155, 2.3964 },
			P2TarseD = { -2.9967, 1.4155, 2.3964 },
			P3TarseG = { 2.7282, 2.4362, 2.2633 },
			P3TarseD = { -2.5973, 2.4362, 2.2633 },
		},
		parties = {
			Corps = {
				lueur = { 0.0654, 1.7313, 5.0344 },
				peau = { 0.0654, 1.238, 4.0238 },
			},
			P1CuisseD = {
				peau = { -2.1964, 0.5739, 2.0862 },
			},
			P1CuisseG = {
				peau = { 2.3273, 0.5739, 2.0862 },
			},
			P1TarseD = {
				peau = { -2.8419, 0.3169, 1.2199 },
			},
			P1TarseG = {
				peau = { 2.9728, 0.3169, 1.2199 },
			},
			P2CuisseD = {
				peau = { -2.445, 1.4015, 2.1319 },
			},
			P2CuisseG = {
				peau = { 2.5758, 1.4015, 2.1319 },
			},
			P2TarseD = {
				peau = { -3.1862, 1.4279, 1.2647 },
			},
			P2TarseG = {
				peau = { 3.3171, 1.4279, 1.2647 },
			},
			P3CuisseD = {
				peau = { -1.8705, 2.6597, 2.0252 },
			},
			P3CuisseG = {
				peau = { 2.0014, 2.6597, 2.0252 },
			},
			P3TarseD = {
				peau = { -2.3082, 3.0325, 1.2023 },
			},
			P3TarseG = {
				peau = { 2.439, 3.0325, 1.2023 },
			},
			PinceBrasD = {
				peau = { -2.4934, -0.0406, 2.0758 },
			},
			PinceBrasG = {
				peau = { 2.3537, -0.0585, 1.8405 },
			},
			PinceMainD = {
				peau = { -2.9231, -2.0152, 2.9144 },
			},
			PinceMainG = {
				peau = { 2.5565, -1.3331, 1.939 },
			},
			Tete = {
				lueur = { 0.0654, -1.0342, 3.9586 },
				peau = { 0.0654, -0.4797, 2.9216 },
			},
		},
	},
	crabe_aux_lames = {
		morphotype = "Crustace",
		hauteur = 7,
		style = "lame",
		allure = "lourd",
		squelette = {
			{ "Corps", "Racine" },
			{ "Tete", "Corps" },
			{ "PinceBrasG", "Corps" },
			{ "PinceBrasD", "Corps" },
			{ "P1CuisseG", "Corps" },
			{ "P1CuisseD", "Corps" },
			{ "P2CuisseG", "Corps" },
			{ "P2CuisseD", "Corps" },
			{ "P3CuisseG", "Corps" },
			{ "P3CuisseD", "Corps" },
			{ "Banniere", "Corps" },
			{ "PinceMainG", "PinceBrasG" },
			{ "PinceMainD", "PinceBrasD" },
			{ "P1TarseG", "P1CuisseG" },
			{ "P1TarseD", "P1CuisseD" },
			{ "P2TarseG", "P2CuisseG" },
			{ "P2TarseD", "P2CuisseD" },
			{ "P3TarseG", "P3CuisseG" },
			{ "P3TarseD", "P3CuisseD" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Corps = { 0.06, 0.6222, 1.6847 },
			Tete = { 0.06, -0.3886, 2.8641 },
			PinceBrasG = { 1.5342, -0.0096, 2.7798 },
			PinceBrasD = { -1.4141, -0.0096, 2.7798 },
			P1CuisseG = { 1.113, -0.0938, 1.5163 },
			P1CuisseD = { -0.9929, -0.0938, 1.5163 },
			P2CuisseG = { 1.2393, 0.6643, 1.5163 },
			P2CuisseD = { -1.1193, 0.6643, 1.5163 },
			P3CuisseG = { 1.0709, 1.3803, 1.5163 },
			P3CuisseD = { -0.9508, 1.3803, 1.5163 },
			Banniere = { -1.4562, 1.8015, 3.0325 },
			PinceMainG = { 2.1238, -1.1468, 2.5271 },
			PinceMainD = { -1.4984, -1.5258, 1.3057 },
			P1TarseG = { 1.9975, -0.515, 1.6005 },
			P1TarseD = { -1.8774, -0.515, 1.6005 },
			P2TarseG = { 2.3765, 0.7064, 1.6847 },
			P2TarseD = { -2.2565, 0.7064, 1.6847 },
			P3TarseG = { 1.9132, 1.97, 1.5584 },
			P3TarseD = { -1.7932, 1.97, 1.5584 },
		},
		parties = {
			Banniere = {
				peau = { -1.7508, 2.0425, 4.7202 },
			},
			Corps = {
				peau = { 0.06, 0.5409, 2.4864 },
			},
			P1CuisseD = {
				peau = { -1.4822, -0.3235, 1.5901 },
			},
			P1CuisseG = {
				peau = { 1.6022, -0.3235, 1.5901 },
			},
			P1TarseD = {
				peau = { -1.9611, -0.6216, 0.8598 },
			},
			P1TarseG = {
				peau = { 2.0811, -0.6216, 0.8598 },
			},
			P2CuisseD = {
				peau = { -1.7536, 0.7101, 1.6152 },
			},
			P2CuisseG = {
				peau = { 1.8737, 0.7101, 1.6152 },
			},
			P2TarseD = {
				peau = { -2.4153, 0.7064, 0.9012 },
			},
			P2TarseG = {
				peau = { 2.5354, 0.7064, 0.9012 },
			},
			P3CuisseD = {
				peau = { -1.4121, 1.701, 1.5519 },
			},
			P3CuisseG = {
				peau = { 1.5321, 1.701, 1.5519 },
			},
			P3TarseD = {
				peau = { -1.918, 2.1156, 0.8441 },
			},
			P3TarseG = {
				peau = { 2.038, 2.1156, 0.8441 },
			},
			PinceBrasD = {
				peau = { -1.8362, -0.7368, 2.0132 },
			},
			PinceBrasG = {
				peau = { 2.0111, -0.5301, 2.5039 },
			},
			PinceMainD = {
				peau = { -0.6654, -1.8831, 1.669 },
			},
			PinceMainG = {
				peau = { 2.0724, -1.5267, 3.514 },
			},
			Tete = {
				lueur = { 0.06, -1.5233, 3.1736 },
				peau = { 0.06, -0.0857, 3.8108 },
			},
		},
	},
	crapaud_forgeron = {
		morphotype = "BipedeBestial",
		hauteur = 5,
		style = "pince",
		allure = "lourd",
		squelette = {
			{ "Bassin", "Racine" },
			{ "Poitrine", "Bassin" },
			{ "HancheG", "Bassin" },
			{ "HancheD", "Bassin" },
			{ "Cou", "Poitrine" },
			{ "EpauleG", "Poitrine" },
			{ "EpauleD", "Poitrine" },
			{ "GenouG", "HancheG" },
			{ "GenouD", "HancheD" },
			{ "Tete", "Cou" },
			{ "CoudeG", "EpauleG" },
			{ "CoudeD", "EpauleD" },
			{ "PiedG", "GenouG" },
			{ "PiedD", "GenouD" },
			{ "Machoire", "Tete" },
			{ "MainG", "CoudeG" },
			{ "MainD", "CoudeD" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0.0576, -0.7132, 1.1015 },
			Poitrine = { 0.0576, -0.7591, 1.8358 },
			HancheG = { 0.746, -0.7132, 1.1474 },
			HancheD = { -0.6308, -0.7132, 1.1474 },
			Cou = { 0.0576, -0.8968, 2.8455 },
			EpauleG = { 1.205, -0.8509, 2.5243 },
			EpauleD = { -1.0898, -0.8509, 2.5243 },
			GenouG = { 1.1132, -1.1263, 0.7343 },
			GenouD = { -0.998, -1.1263, 0.7343 },
			Tete = { 0.0576, -0.9886, 3.2127 },
			CoudeG = { 1.6915, -0.9886, 1.9735 },
			CoudeD = { -1.5763, -0.9886, 1.9735 },
			PiedG = { 1.0673, -0.805, 0.3213 },
			PiedD = { -0.9521, -0.805, 0.3213 },
			Machoire = { 0.0576, -0.7132, 3.1668 },
			MainG = { 1.8475, -1.5853, 1.8358 },
			MainD = { -1.7323, -1.5853, 1.8358 },
		},
		parties = {
			Bassin = {
				lueur_feu = { 0.0576, 1.9729, 0.8948 },
				lueur_ventre = { 0.0707, 2.034, 1.0712 },
				peau = { 0.0576, 0.1647, 1.231 },
			},
			Cou = {
				peau = { 0.0576, -0.9193, 2.95 },
			},
			CoudeD = {
				peau = { -1.6488, -1.1971, 1.9097 },
			},
			CoudeG = {
				peau = { 1.764, -1.1971, 1.9097 },
			},
			EpauleD = {
				peau = { -1.2958, -0.8631, 2.2932 },
			},
			EpauleG = {
				peau = { 1.417, -0.8917, 2.2892 },
			},
			GenouD = {
				peau = { -0.9626, -1.0204, 0.5768 },
			},
			GenouG = {
				peau = { 1.1057, -1.0313, 0.5909 },
			},
			HancheD = {
				peau = { -0.7677, -0.8907, 0.9842 },
			},
			HancheG = {
				peau = { 0.9048, -0.8795, 0.9826 },
			},
			Machoire = {
				peau = { 0.0576, -1.2228, 3.0321 },
			},
			MainD = {
				lueur_feu = { -1.8178, -1.9065, 3.7175 },
				peau = { -1.8241, -1.7082, 2.2635 },
			},
			MainG = {
				peau = { 1.8666, -1.8354, 1.7329 },
			},
			PiedD = {
				peau = { -0.9521, -1.0576, 0.2098 },
			},
			PiedG = {
				peau = { 1.0673, -1.0576, 0.2098 },
			},
			Poitrine = {
				lueur_ventre = { 0.0576, -1.4118, 1.8925 },
				peau = { 0.0576, -0.8739, 2.0371 },
			},
			Tete = {
				lueur_feu = { 0.0576, -0.4448, 3.8436 },
				lueur_oeil = { 0.0576, -1.7444, 4.1088 },
				lueur_ventre = { 0.0576, -0.2451, 4.175 },
				peau = { 0.0576, -1.1531, 3.8436 },
			},
		},
	},
	crevette_de_corail = {
		morphotype = "Crustace",
		hauteur = 5,
		style = "coup_poing",
		allure = "bondissant",
		squelette = {
			{ "Corps", "Racine" },
			{ "Tete", "Corps" },
			{ "PinceBrasG", "Corps" },
			{ "PinceBrasD", "Corps" },
			{ "P1CuisseG", "Corps" },
			{ "P1CuisseD", "Corps" },
			{ "P2CuisseG", "Corps" },
			{ "P2CuisseD", "Corps" },
			{ "P3CuisseG", "Corps" },
			{ "P3CuisseD", "Corps" },
			{ "PinceMainG", "PinceBrasG" },
			{ "PinceMainD", "PinceBrasD" },
			{ "P1TarseG", "P1CuisseG" },
			{ "P1TarseD", "P1CuisseD" },
			{ "P2TarseG", "P2CuisseG" },
			{ "P2TarseD", "P2CuisseD" },
			{ "P3TarseG", "P3CuisseG" },
			{ "P3TarseD", "P3CuisseD" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Corps = { 0, 0.2339, 1.518 },
			Tete = { 0, -0.4302, 2.7514 },
			PinceBrasG = { 0.6641, -0.4302, 2.4193 },
			PinceBrasD = { -0.6641, -0.4302, 2.4193 },
			P1CuisseG = { 0.4744, -0.2879, 1.6603 },
			P1CuisseD = { -0.4744, -0.2879, 1.6603 },
			P2CuisseG = { 0.5218, 0.1865, 1.3282 },
			P2CuisseD = { -0.5218, 0.1865, 1.3282 },
			P3CuisseG = { 0.4269, 0.6134, 0.9962 },
			P3CuisseD = { -0.4269, 0.6134, 0.9962 },
			PinceMainG = { 1.1859, -0.9995, 2.1821 },
			PinceMainD = { -1.1859, -0.9995, 2.1821 },
			P1TarseG = { 1.0436, -0.6674, 1.0911 },
			P1TarseD = { -1.0436, -0.6674, 1.0911 },
			P2TarseG = { 1.1859, 0.1865, 0.9487 },
			P2TarseD = { -1.1859, 0.1865, 0.9487 },
			P3TarseG = { 0.9962, 0.9455, 0.759 },
			P3TarseD = { -0.9962, 0.9455, 0.759 },
		},
		parties = {
			Corps = {
				peau = { 0, 0.7962, 1.8427 },
			},
			P1CuisseD = {
				peau = { -0.7473, -0.4649, 1.3872 },
			},
			P1CuisseG = {
				peau = { 0.7473, -0.4649, 1.3872 },
			},
			P1TarseD = {
				peau = { -1.0645, -0.7149, 0.6072 },
			},
			P1TarseG = {
				peau = { 1.0645, -0.7149, 0.6072 },
			},
			P2CuisseD = {
				peau = { -0.8436, 0.1865, 1.1509 },
			},
			P2CuisseG = {
				peau = { 0.8436, 0.1865, 1.1509 },
			},
			P2TarseD = {
				peau = { -1.2185, 0.1865, 0.536 },
			},
			P2TarseG = {
				peau = { 1.2185, 0.1865, 0.536 },
			},
			P3CuisseD = {
				peau = { -0.7007, 0.7676, 0.891 },
			},
			P3CuisseG = {
				peau = { 0.7007, 0.7676, 0.891 },
			},
			P3TarseD = {
				peau = { -1.0287, 0.9692, 0.4411 },
			},
			P3TarseG = {
				peau = { 1.0287, 0.9692, 0.4411 },
			},
			PinceBrasD = {
				peau = { -1.0722, -0.6922, 2.0532 },
			},
			PinceBrasG = {
				peau = { 1.0722, -0.6922, 2.0532 },
			},
			PinceMainD = {
				peau = { -1.1575, -1.6162, 2.3413 },
			},
			PinceMainG = {
				peau = { 1.1575, -1.6162, 2.3413 },
			},
			Tete = {
				peau = { 0, -0.3485, 3.7489 },
			},
		},
	},
	demon_general = {
		morphotype = "BipedeBestial",
		hauteur = 12,
		style = "coup_poing",
		allure = "lourd",
		squelette = {
			{ "Bassin", "Racine" },
			{ "Poitrine", "Bassin" },
			{ "HancheG", "Bassin" },
			{ "HancheD", "Bassin" },
			{ "Cou", "Poitrine" },
			{ "EpauleG", "Poitrine" },
			{ "EpauleD", "Poitrine" },
			{ "GenouG", "HancheG" },
			{ "GenouD", "HancheD" },
			{ "Tete", "Cou" },
			{ "CoudeG", "EpauleG" },
			{ "CoudeD", "EpauleD" },
			{ "PiedG", "GenouG" },
			{ "PiedD", "GenouD" },
			{ "Machoire", "Tete" },
			{ "MainG", "CoudeG" },
			{ "MainD", "CoudeD" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { -0.1077, 0.2311, 4.115 },
			Poitrine = { -0.1077, 0.2311, 5.2001 },
			HancheG = { 0.7687, 0.2311, 4.0316 },
			HancheD = { -0.9842, 0.2311, 4.0316 },
			Cou = { -0.1077, 0.1476, 7.8711 },
			EpauleG = { 2.0207, 0.2311, 7.2868 },
			EpauleD = { -2.2362, 0.2311, 7.2868 },
			GenouG = { 1.186, 0.0224, 2.2787 },
			GenouD = { -1.4015, 0.0224, 2.2787 },
			Tete = { -0.1077, 0.0224, 8.2885 },
			CoudeG = { 2.8554, 0.2728, 5.8679 },
			CoudeD = { -3.0709, 0.2728, 5.8679 },
			PiedG = { 1.3112, 0.1894, 0.6928 },
			PiedD = { -1.5267, 0.1894, 0.6928 },
			Machoire = { -0.1077, -0.228, 8.4971 },
			MainG = { 3.1893, -0.4784, 4.4906 },
			MainD = { -3.4882, -0.687, 4.6993 },
		},
		parties = {
			Bassin = {
				lueur = { -0.1077, -1.0042, 4.5324 },
				peau = { -0.1077, 0.2179, 3.9581 },
			},
			Cou = {
				peau = { -0.1077, 0.1866, 8.0153 },
			},
			CoudeD = {
				lueur = { -3.1483, -0.5955, 5.6252 },
				peau = { -3.293, -0.1856, 5.3403 },
			},
			CoudeG = {
				lueur = { 2.9129, -0.5435, 5.5732 },
				peau = { 3.0224, -0.1041, 5.2775 },
			},
			EpauleD = {
				lueur = { -2.9518, -0.1273, 6.7081 },
				peau = { -2.8193, 0.2311, 7.4239 },
			},
			EpauleG = {
				lueur = { 2.7364, -0.1273, 6.7081 },
				peau = { 2.6134, 0.2311, 7.4239 },
			},
			GenouD = {
				peau = { -1.4578, -0.0729, 1.7009 },
			},
			GenouG = {
				peau = { 1.2424, -0.0729, 1.7009 },
			},
			HancheD = {
				peau = { -1.2213, 0.1163, 3.1377 },
			},
			HancheG = {
				peau = { 1.0058, 0.1163, 3.1377 },
			},
			Machoire = {
				peau = { -0.1077, -0.6258, 8.4783 },
			},
			MainD = {
				peau = { -3.5864, -0.8071, 6.6093 },
			},
			MainG = {
				lueur = { 3.5649, -0.9792, 4.0316 },
				peau = { 3.0342, -1.0007, 3.6029 },
			},
			PiedD = {
				peau = { -1.5684, -0.3323, 0.4323 },
			},
			PiedG = {
				peau = { 1.353, -0.3323, 0.4323 },
			},
			Poitrine = {
				lueur = { -0.1333, -1.4717, 7.0855 },
				peau = { -0.105, 0.2481, 8.2106 },
			},
			Tete = {
				lueur = { -0.1077, -1.018, 9.6629 },
				peau = { -0.1077, 0.3916, 9.8164 },
			},
		},
	},
	devoreur_de_mondes = {
		morphotype = "Flottant",
		hauteur = 15,
		style = "coup_poing",
		allure = "glissant",
		squelette = {
			{ "Corps", "Racine" },
			{ "Tete", "Corps" },
			{ "BrasG", "Corps" },
			{ "BrasD", "Corps" },
			{ "Disque", "Corps" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Corps = { -0.0099, -0.0955, 6.7852 },
			Tete = { -0.0099, -0.0955, 10.9881 },
			BrasG = { 3.0945, 0, 10.1284 },
			BrasD = { -3.1143, 0, 10.1284 },
			Disque = { -0.0099, 0, 6.0688 },
		},
		parties = {
			BrasD = {
				lueur_cyan = { -3.1621, -1.2609, 10.7493 },
				lueur_rose = { -3.783, -1.003, 10.1284 },
				lueur_violet = { -5.3113, -2.111, 7.5493 },
				peau = { -4.8737, -1.0524, 9.2299 },
			},
			BrasG = {
				lueur_cyan = { 3.1423, -1.2609, 10.7493 },
				lueur_rose = { 3.7632, -1.003, 10.1284 },
				lueur_violet = { 5.2915, -2.111, 7.5493 },
				peau = { 4.8638, -1.0524, 9.2287 },
			},
			Corps = {
				lueur_cyan = { 0.2289, -0.0955, 5.7201 },
				lueur_rose = { -0.3893, -0.1646, 6.4944 },
				lueur_violet = { -0.0105, -0.8154, 5.3836 },
				peau = { -0.0099, -0.1215, 5.6755 },
			},
			Disque = {
				lueur_cyan = { -0.0097, 0, 8.8157 },
				lueur_or = { 1.3562, 0.3805, 9.193 },
				lueur_rose = { -0.0099, -0.5873, 6.0622 },
				lueur_violet = { -0.0099, 0, 6.1568 },
				peau = { 0.0064, 0.4357, 9.021 },
			},
			Tete = {
				lueur_violet = { -0.0099, -0.9935, 13.6176 },
				peau = { -0.0099, -0.2982, 12.7205 },
			},
		},
	},
	djinn_des_tempetes = {
		morphotype = "Flottant",
		hauteur = 12,
		style = "coup_poing",
		allure = "glissant",
		squelette = {
			{ "Corps", "Racine" },
			{ "Tete", "Corps" },
			{ "BrasG", "Corps" },
			{ "BrasD", "Corps" },
			{ "Bras2G", "Corps" },
			{ "Bras2D", "Corps" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Corps = { 0, 0.077, 5.4664 },
			Tete = { 0, -0.0141, 8.4729 },
			BrasG = { 1.6399, 0.1681, 7.9718 },
			BrasD = { -1.6399, 0.1681, 7.9718 },
			Bras2G = { 1.4577, 0.1226, 7.1063 },
			Bras2D = { -1.4577, 0.1226, 7.1063 },
		},
		parties = {
			Bras2D = {
				lueur_eclair = { -3.1096, -1.186, 5.4949 },
				peau = { -2.1256, -0.4803, 6.4698 },
			},
			Bras2G = {
				lueur_eclair = { 2.8344, -1.2095, 5.6128 },
				peau = { 2.1602, -0.4925, 6.4539 },
			},
			BrasD = {
				lueur_eclair = { -3.267, -0.6974, 9.6645 },
				peau = { -2.342, -0.1214, 8.351 },
			},
			BrasG = {
				peau = { 2.4395, -0.2069, 8.928 },
			},
			Corps = {
				peau = { 0, 0, 6 },
			},
			Tete = {
				lueur_oeil = { 0, -0.8904, 9.451 },
				peau = { 0, -0.1456, 9.3804 },
			},
		},
	},
	docteur_corbin = {
		morphotype = "Bipede",
		hauteur = 8,
		style = "lame",
		allure = "standard",
		squelette = {
			{ "Bassin", "Racine" },
			{ "Poitrine", "Bassin" },
			{ "HancheG", "Bassin" },
			{ "HancheD", "Bassin" },
			{ "Cou", "Poitrine" },
			{ "EpauleG", "Poitrine" },
			{ "EpauleD", "Poitrine" },
			{ "GenouG", "HancheG" },
			{ "GenouD", "HancheD" },
			{ "Tete", "Cou" },
			{ "CoudeG", "EpauleG" },
			{ "CoudeD", "EpauleD" },
			{ "PiedG", "GenouG" },
			{ "PiedD", "GenouD" },
			{ "MainG", "CoudeG" },
			{ "MainD", "CoudeD" },
			{ "Encensoir", "MainD" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0.6021, 0.2579, 3.5768 },
			Poitrine = { 0.6021, 0.2579, 4.2805 },
			HancheG = { 1.0544, 0.2579, 2.9736 },
			HancheD = { 0.1497, 0.2579, 2.9736 },
			Cou = { 0.6021, 0.2579, 5.5873 },
			EpauleG = { 1.5571, 0.3081, 5.3863 },
			EpauleD = { -0.3529, 0.3081, 5.3863 },
			GenouG = { 1.1851, 0.2076, 1.9683 },
			GenouD = { 0.019, 0.2076, 1.9683 },
			Tete = { 0.6021, 0.2579, 5.8889 },
			CoudeG = { 2.0296, 0.3584, 4.3307 },
			CoudeD = { -1.0566, 0.1573, 4.6826 },
			PiedG = { 1.2454, 0.2579, 0.6615 },
			PiedD = { -0.0413, 0.2579, 0.6615 },
			MainG = { 2.1602, 0.0568, 3.426 },
			MainD = { -1.5593, -0.5464, 4.5821 },
			Encensoir = { -1.6598, -0.7273, 4.2805 },
		},
		parties = {
			Bassin = {
				peau = { 0.5821, 0.5104, 2.5037 },
			},
			CoudeD = {
				peau = { -1.3225, -0.1664, 4.5846 },
			},
			CoudeG = {
				peau = { 2.142, 0.165, 3.9542 },
			},
			Encensoir = {
				lueur_fumee = { -1.6128, -0.9701, 3.0534 },
				lueur_verre = { -1.6521, -0.7273, 2.863 },
				peau = { -1.6598, -0.7273, 3.0792 },
			},
			EpauleD = {
				peau = { -0.6569, 0.2968, 5.0749 },
			},
			EpauleG = {
				peau = { 1.7837, 0.3155, 4.9117 },
			},
			GenouD = {
				peau = { -0.005, 0.2688, 0.9029 },
			},
			GenouG = {
				peau = { 1.2091, 0.2688, 0.9029 },
			},
			MainD = {
				peau = { -1.6609, -0.6602, 4.3681 },
			},
			MainG = {
				peau = { 2.0924, -0.1112, 3.0659 },
			},
			PiedD = {
				peau = { -0.1262, 0.0314, 0.1968 },
			},
			PiedG = {
				peau = { 1.3304, 0.0314, 0.1968 },
			},
			Poitrine = {
				lueur_verre = { 1.0444, 0.3433, 3.8985 },
				peau = { 0.6021, 0.3483, 4.7323 },
			},
			Tete = {
				lueur_verre = { 0.6021, -0.678, 6.5735 },
				peau = { 0.6021, 0, 6.5926 },
			},
		},
	},
	dragon_astral = {
		morphotype = "Serpentiforme",
		hauteur = 9.5,
		style = "morsure",
		allure = "glissant",
		squelette = {
			{ "Tete", "Racine" },
			{ "S1", "Tete" },
			{ "Machoire", "Tete" },
			{ "S2", "S1" },
			{ "S3", "S2" },
			{ "S4", "S3" },
			{ "S5", "S4" },
			{ "S6", "S5" },
			{ "S7", "S6" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Tete = { 0.2596, -0.5622, 6.1121 },
			S1 = { 0.2596, -0.6515, 6.0675 },
			Machoire = { 0.2596, -0.9372, 5.8657 },
			S2 = { 1.0632, 0.9558, 4.3709 },
			S3 = { 2.6705, 1.0451, 1.7813 },
			S4 = { -0.0083, 0.5986, 1.6027 },
			S5 = { -2.4193, 1.4916, 3.2993 },
			S6 = { -2.0621, 2.206, 0.8884 },
			S7 = { 0.7953, 2.9203, 2.6743 },
		},
		parties = {
			Machoire = {
				peau = { 0.2596, -1.802, 5.489 },
			},
			S1 = {
				lueur_astre = { 0.719, 0.0763, 4.5392 },
				lueur_cyan = { 0.7193, 0.3913, 4.4433 },
				peau = { 0.7254, 0.6605, 4.8148 },
			},
			S2 = {
				lueur_astre = { 2.6491, 0.8122, 2.9571 },
				lueur_cyan = { 2.4067, 0.8605, 2.794 },
				peau = { 2.0983, 1.2276, 3.2322 },
			},
			S3 = {
				lueur_astre = { 0.7189, 0.6859, 0.9041 },
				lueur_cyan = { 1.067, 0.6743, 1.2824 },
				peau = { 1.4299, 1.1642, 1.133 },
			},
			S4 = {
				lueur_astre = { -0.493, 0.5344, 2.4563 },
				lueur_cyan = { -1.1035, 0.5412, 2.3611 },
				peau = { -0.8063, 0.9191, 2.3031 },
			},
			S5 = {
				lueur_astre = { -2.8627, 1.9087, 1.4096 },
				lueur_cyan = { -2.5549, 1.9545, 1.8553 },
				peau = { -2.7261, 2.016, 2.1326 },
			},
			S6 = {
				lueur_astre = { -0.057, 2.6375, 1.839 },
				lueur_cyan = { -0.1202, 2.627, 1.9327 },
				peau = { -0.6307, 2.6148, 1.6681 },
			},
			S7 = {
				lueur_astre = { 1.2387, 3.2194, 5.2795 },
				lueur_cyan = { 1.6464, 3.0664, 3.4979 },
				peau = { 1.2837, 3.1801, 4.5473 },
			},
			Tete = {
				lueur_astre = { 0.2596, -0.7297, 7.8376 },
				lueur_cyan = { 0.2596, -1.7995, 5.4917 },
				peau = { 0.2596, -1.3047, 7.3277 },
			},
		},
	},
	dragon_coeur_racine = {
		morphotype = "Quadrupede",
		hauteur = 12.5,
		style = "morsure",
		allure = "lourd",
		squelette = {
			{ "Bassin", "Racine" },
			{ "LuciolesA", "Racine" },
			{ "LuciolesB", "Racine" },
			{ "Colonne", "Bassin" },
			{ "Queue1", "Bassin" },
			{ "HancheArG", "Bassin" },
			{ "HancheArD", "Bassin" },
			{ "Poitrine", "Colonne" },
			{ "Queue2", "Queue1" },
			{ "GenouArG", "HancheArG" },
			{ "GenouArD", "HancheArD" },
			{ "Ruine", "Colonne" },
			{ "Arbre", "Colonne" },
			{ "Cou", "Poitrine" },
			{ "EpauleAvG", "Poitrine" },
			{ "PatteArG", "GenouArG" },
			{ "EpauleAvD", "Poitrine" },
			{ "PatteArD", "GenouArD" },
			{ "Queue3", "Queue2" },
			{ "Graine", "Poitrine" },
			{ "AileG", "Poitrine" },
			{ "AileD", "Poitrine" },
			{ "CoudeAvG", "EpauleAvG" },
			{ "CoudeAvD", "EpauleAvD" },
			{ "Cou2", "Cou" },
			{ "Queue4", "Queue3" },
			{ "GraineG", "Graine" },
			{ "GraineD", "Graine" },
			{ "BoutAileG", "AileG" },
			{ "BoutAileD", "AileD" },
			{ "RameauMiG", "AileG" },
			{ "RameauMiD", "AileD" },
			{ "RameauBasG", "AileG" },
			{ "RameauBasD", "AileD" },
			{ "PatteAvG", "CoudeAvG" },
			{ "PatteAvD", "CoudeAvD" },
			{ "Cou3", "Cou2" },
			{ "Tete", "Cou3" },
			{ "Machoire", "Tete" },
			{ "Barbe", "Machoire" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 1.1948, 5.196 },
			LuciolesA = { 0, -1.5888, 8.3508 },
			LuciolesB = { 0, -1.5888, 8.3508 },
			Colonne = { 0, 0.1741, 5.4744 },
			Queue1 = { 0, 1.8907, 4.6393 },
			HancheArG = { 1.3454, 1.2875, 5.0105 },
			HancheArD = { -1.3454, 1.2875, 5.0105 },
			Poitrine = { 0, -0.9393, 5.8455 },
			Queue2 = { 0.5567, 3.4216, 3.4331 },
			GenouArG = { 2.5516, 0.4061, 3.4795 },
			GenouArD = { -2.5516, 0.4061, 3.4795 },
			Ruine = { 0, -0.5682, 7.0518 },
			Arbre = { 0, -1.0136, 5.5857 },
			Cou = { 0, -3.491, 7.4693 },
			EpauleAvG = { 1.8093, -1.6352, 6.0775 },
			PatteArG = { 2.598, 1.7051, 0.8815 },
			EpauleAvD = { -1.8093, -1.6352, 6.0775 },
			PatteArD = { -2.598, 1.7051, 0.8815 },
			Queue3 = { 1.1134, 4.9526, 2.1805 },
			Graine = { 0, -3.1848, 5.4002 },
			AileG = { 0.9743, -1.2641, 7.0054 },
			AileD = { -0.9743, -1.2641, 7.0054 },
			CoudeAvG = { 2.7372, -0.9857, 3.7115 },
			CoudeAvD = { -2.7372, -0.9857, 3.7115 },
			Cou2 = { 0, -4.1126, 8.3322 },
			Queue4 = { -0.3711, 6.1588, 1.8093 },
			GraineG = { 0, -2.4889, 4.5187 },
			GraineD = { 0, -2.4889, 4.5187 },
			BoutAileG = { 3.4331, -1.2641, 9.0467 },
			BoutAileD = { -3.4331, -1.2641, 9.0467 },
			RameauMiG = { 3.4331, -1.2641, 9.0467 },
			RameauMiD = { -3.4331, -1.2641, 9.0467 },
			RameauBasG = { 3.2939, -1.1713, 8.8611 },
			RameauBasD = { -3.2939, -1.1713, 8.8611 },
			PatteAvG = { 2.6444, -1.9136, 1.067 },
			PatteAvD = { -2.6444, -1.9136, 1.067 },
			Cou3 = { 0, -4.326, 9.1487 },
			Tete = { 0, -4.1465, 9.9747 },
			Machoire = { 0, -4.0776, 9.6539 },
			Barbe = { 0, -5.4314, 8.2487 },
		},
		parties = {
			AileD = {
				peau = { -2.0721, -1.1288, 7.9599 },
			},
			AileG = {
				peau = { 2.0721, -1.1288, 7.9599 },
			},
			Arbre = {
				peau = { 0.0282, 0.4824, 5.0093 },
			},
			Barbe = {
				peau = { -0.0116, -5.3525, 7.4943 },
			},
			Bassin = {
				peau = { 0.1237, 1.328, 5.5647 },
			},
			BoutAileD = {
				peau = { -6.2728, -1.2304, 10.2975 },
			},
			BoutAileG = {
				peau = { 6.2728, -1.2304, 10.2975 },
			},
			Colonne = {
				peau = { -0.0002, -0.1885, 5.7035 },
			},
			Cou = {
				peau = { -0.0086, -3.5006, 7.7202 },
			},
			Cou2 = {
				peau = { 0.001, -3.8972, 8.6728 },
			},
			Cou3 = {
				peau = { -0.021, -4.0882, 9.5333 },
			},
			CoudeAvD = {
				peau = { -2.6758, -1.284, 2.3173 },
			},
			CoudeAvG = {
				peau = { 2.6758, -1.284, 2.3173 },
			},
			EpauleAvD = {
				peau = { -2.2376, -1.4173, 5.1996 },
			},
			EpauleAvG = {
				peau = { 2.2376, -1.4173, 5.1996 },
			},
			GenouArD = {
				peau = { -2.555, 1.4033, 2.199 },
			},
			GenouArG = {
				peau = { 2.555, 1.4033, 2.199 },
			},
			Graine = {
				lueur_nervure = { 0, -3.1848, 5.4879 },
			},
			GraineD = {
				lueur_graine = { -0.4949, -3.1848, 5.7806 },
				lueur_graine_ombre = { -0.4949, -3.1848, 5.5022 },
				lueur_nervure = { -0.4545, -3.1848, 5.4211 },
			},
			GraineG = {
				lueur_graine = { 0.4949, -3.1848, 5.7806 },
				lueur_graine_ombre = { 0.4949, -3.1848, 5.5022 },
				lueur_nervure = { 0.4545, -3.1848, 5.4211 },
			},
			HancheArD = {
				peau = { -1.897, 1.1676, 4.6023 },
			},
			HancheArG = {
				peau = { 1.897, 1.1676, 4.6023 },
			},
			LuciolesA = {
				lueur_graine = { 0, -1.5888, 9.0383 },
			},
			LuciolesB = {
				lueur_graine = { 0, -1.5888, 7.8321 },
			},
			Machoire = {
				peau = { 0, -4.9067, 8.7985 },
			},
			PatteArD = {
				peau = { -2.598, 1.4697, 0.6274 },
			},
			PatteArG = {
				peau = { 2.598, 1.4697, 0.6274 },
			},
			PatteAvD = {
				peau = { -2.6444, -2.149, 0.7202 },
			},
			PatteAvG = {
				peau = { 2.6444, -2.149, 0.7202 },
			},
			Poitrine = {
				peau = { 0, -2.1174, 5.5136 },
			},
			Queue1 = {
				peau = { 0.3488, 2.7161, 4.3467 },
			},
			Queue2 = {
				peau = { 1.047, 4.0312, 2.9508 },
			},
			Queue3 = {
				peau = { 0.5001, 5.6264, 2.1408 },
			},
			Queue4 = {
				peau = { -0.7177, 6.6078, 2.1916 },
			},
			RameauBasD = {
				peau = { -5.2434, -0.5484, 7.342 },
			},
			RameauBasG = {
				peau = { 5.2434, -0.5484, 7.342 },
			},
			RameauMiD = {
				peau = { -6.2845, -0.8389, 8.7977 },
			},
			RameauMiG = {
				peau = { 6.2845, -0.8389, 8.7977 },
			},
			Ruine = {
				peau = { 0, -0.5993, 7.8876 },
			},
			Tete = {
				lueur_graine = { 0, -4.6968, 10.0092 },
				peau = { 0, -4.5886, 10.5567 },
			},
		},
	},
	dragon_de_givre = {
		morphotype = "Volant",
		hauteur = 9,
		style = "morsure",
		allure = "glissant",
		squelette = {
			{ "Corps", "Racine" },
			{ "Tete", "Corps" },
			{ "AileG", "Corps" },
			{ "AileD", "Corps" },
			{ "SerreG", "Corps" },
			{ "SerreD", "Corps" },
			{ "Queue", "Corps" },
			{ "BoutAileG", "AileG" },
			{ "BoutAileD", "AileD" },
			{ "Machoire", "Tete" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Corps = { 0, -0.7962, 3.1597 },
			Tete = { 0, -2.4309, 6.5967 },
			AileG = { 0.7125, -1.2992, 3.998 },
			AileD = { -0.7125, -1.2992, 3.998 },
			SerreG = { 0.6706, 0.2516, 2.9921 },
			SerreD = { -0.6706, 0.2516, 2.9921 },
			Queue = { 0, 0.7965, 2.9083 },
			BoutAileG = { 2.7663, -0.7124, 6.2614 },
			BoutAileD = { -2.7663, -0.7124, 6.2614 },
			Machoire = { 0, -2.7377, 6.5762 },
		},
		parties = {
			AileD = {
				peau = { -1.971, -0.5599, 5.0431 },
			},
			AileG = {
				peau = { 1.971, -0.5599, 5.0431 },
			},
			BoutAileD = {
				peau = { -4.9351, -0.4097, 5.4709 },
			},
			BoutAileG = {
				peau = { 4.9351, -0.4097, 5.4709 },
			},
			Corps = {
				lueur = { 0, -1.1383, 5.2788 },
				peau = { 0, -1.0904, 3.4706 },
			},
			Machoire = {
				lueur = { 0.0069, -3.4719, 5.5497 },
				peau = { 0, -3.4843, 6.032 },
			},
			Queue = {
				lueur = { 1.2487, 2.8288, 2.9556 },
				peau = { 1.0079, 2.6929, 2.9211 },
			},
			SerreD = {
				peau = { -1.083, 0.139, 1.6386 },
			},
			SerreG = {
				peau = { 1.087, 0.139, 1.6347 },
			},
			Tete = {
				lueur = { 0, -3.2833, 7.596 },
				peau = { 0, -2.2263, 7.5655 },
			},
		},
	},
	dragon_forge = {
		morphotype = "BipedeBestial",
		hauteur = 14,
		style = "coup_queue",
		allure = "lourd",
		squelette = {
			{ "Bassin", "Racine" },
			{ "Poitrine", "Bassin" },
			{ "HancheG", "Bassin" },
			{ "HancheD", "Bassin" },
			{ "Queue1", "Bassin" },
			{ "Cou", "Poitrine" },
			{ "EpauleG", "Poitrine" },
			{ "EpauleD", "Poitrine" },
			{ "GenouG", "HancheG" },
			{ "GenouD", "HancheD" },
			{ "AileG", "Poitrine" },
			{ "AileD", "Poitrine" },
			{ "Queue2", "Queue1" },
			{ "Tete", "Cou" },
			{ "CoudeG", "EpauleG" },
			{ "CoudeD", "EpauleD" },
			{ "PiedG", "GenouG" },
			{ "PiedD", "GenouD" },
			{ "Machoire", "Tete" },
			{ "MainG", "CoudeG" },
			{ "MainD", "CoudeD" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, -0.3473, 3.9478 },
			Poitrine = { 0, -0.4387, 4.953 },
			HancheG = { 1.5535, -0.3016, 3.765 },
			HancheD = { -1.5535, -0.3016, 3.765 },
			Queue1 = { 0, 0.8407, 3.6736 },
			Cou = { 0, -1.1697, 8.1514 },
			EpauleG = { 2.8786, -0.6214, 7.4204 },
			EpauleD = { -2.8786, -0.6214, 7.4204 },
			GenouG = { 2.1932, -1.0783, 2.3486 },
			GenouD = { -2.1932, -1.0783, 2.3486 },
			AileG = { 1.6449, 0.7493, 8.2428 },
			AileD = { -1.6449, 0.7493, 8.2428 },
			Queue2 = { 1.5535, 3.3081, 2.0287 },
			Tete = { 0, -1.8094, 9.0653 },
			CoudeG = { 3.8381, -0.7585, 5.5927 },
			CoudeD = { -3.8381, -0.7585, 5.5927 },
			PiedG = { 2.2846, -0.53, 0.9321 },
			PiedD = { -2.2846, -0.53, 0.9321 },
			Machoire = { 0, -1.5353, 9.5679 },
			MainG = { 4.158, -1.4439, 3.9478 },
			MainD = { -4.158, -1.4439, 3.9478 },
		},
		parties = {
			AileD = {
				peau = { -5.1391, 1.1242, 8.9898 },
			},
			AileG = {
				peau = { 5.1391, 1.1242, 8.9898 },
			},
			Bassin = {
				peau = { 0, -0.4478, 3.6234 },
			},
			Cou = {
				peau = { 0, -1.0859, 8.7012 },
			},
			CoudeD = {
				peau = { -4.0838, -1.2207, 4.8977 },
			},
			CoudeG = {
				peau = { 4.0844, -1.2249, 4.8916 },
			},
			EpauleD = {
				peau = { -3.1388, -0.6214, 7.3353 },
			},
			EpauleG = {
				peau = { 3.1667, -0.6214, 7.3343 },
			},
			GenouD = {
				peau = { -2.259, -1.0165, 1.7869 },
			},
			GenouG = {
				peau = { 2.259, -1.0189, 1.781 },
			},
			HancheD = {
				peau = { -1.7967, -0.5612, 3.2294 },
			},
			HancheG = {
				peau = { 1.7934, -0.5642, 3.2469 },
			},
			Machoire = {
				lueur_bouche = { 0, -2.4366, 8.9642 },
				peau = { 0, -2.3659, 8.9619 },
			},
			MainD = {
				peau = { -4.158, -1.4983, 3.0833 },
			},
			MainG = {
				peau = { 4.1485, -1.8376, 3.0833 },
			},
			PiedD = {
				peau = { -2.301, -1.1469, 0.5035 },
			},
			PiedG = {
				peau = { 2.2682, -1.1469, 0.5035 },
			},
			Poitrine = {
				lueur_feu = { 0.0011, -0.1445, 8.633 },
				lueur_or = { 0, -3.1802, 5.9125 },
				peau = { 0.0018, -0.1981, 8.2105 },
			},
			Queue1 = {
				peau = { 0.7092, 2.1614, 2.7519 },
			},
			Queue2 = {
				lueur_feu = { 5.7336, 0.9811, 2.5935 },
				peau = { 4.5553, 1.9594, 1.7902 },
			},
			Tete = {
				lueur_bouche = { 0, -2.5072, 9.7703 },
				lueur_feu = { 0, -2.7016, 11.6584 },
				lueur_or = { 0, -2.1616, 11.6469 },
				peau = { 0, -2.2352, 10.4463 },
			},
		},
	},
	dragon_roi_des_cimes = {
		morphotype = "BipedeBestial",
		hauteur = 15,
		style = "griffes",
		allure = "lourd",
		squelette = {
			{ "Bassin", "Racine" },
			{ "Poitrine", "Bassin" },
			{ "HancheG", "Bassin" },
			{ "HancheD", "Bassin" },
			{ "Queue1", "Bassin" },
			{ "Cou", "Poitrine" },
			{ "EpauleG", "Poitrine" },
			{ "EpauleD", "Poitrine" },
			{ "GenouG", "HancheG" },
			{ "GenouD", "HancheD" },
			{ "AileG", "Poitrine" },
			{ "AileD", "Poitrine" },
			{ "Queue2", "Queue1" },
			{ "Tete", "Cou" },
			{ "CoudeG", "EpauleG" },
			{ "CoudeD", "EpauleD" },
			{ "PiedG", "GenouG" },
			{ "PiedD", "GenouD" },
			{ "Machoire", "Tete" },
			{ "MainG", "CoudeG" },
			{ "MainD", "CoudeD" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, -2.3598, 5.0009 },
			Poitrine = { 0, -2.506, 6.2682 },
			HancheG = { 1.4135, -2.2623, 5.0009 },
			HancheD = { -1.4135, -2.2623, 5.0009 },
			Queue1 = { 0, -1.3849, 4.9034 },
			Cou = { 0, -2.6523, 9.6802 },
			EpauleG = { 2.5346, -2.6523, 8.9003 },
			EpauleD = { -2.5346, -2.6523, 8.9003 },
			GenouG = { 2.1934, -3.3834, 3.1487 },
			GenouD = { -2.1934, -3.3834, 3.1487 },
			AileG = { 1.4623, -1.4824, 9.2903 },
			AileD = { -1.4623, -1.4824, 9.2903 },
			Queue2 = { 0, 1.5396, 2.3688 },
			Tete = { 0, -3.6271, 10.9475 },
			CoudeG = { 3.5095, -2.506, 6.9506 },
			CoudeD = { -3.5095, -2.506, 6.9506 },
			PiedG = { 2.1934, -2.0186, 1.4427 },
			PiedD = { -2.1934, -2.0186, 1.4427 },
			Machoire = { 0, -3.7733, 10.7525 },
			MainG = { 3.5582, -3.8221, 5.732 },
			MainD = { -3.5582, -3.8221, 5.732 },
		},
		parties = {
			AileD = {
				lueur_eclair = { -5.4031, -0.6909, 10.1627 },
				peau = { -5.8955, -1.1085, 9.5429 },
			},
			AileG = {
				lueur_eclair = { 5.4031, -0.6909, 10.1627 },
				peau = { 5.8955, -1.1085, 9.5429 },
			},
			Bassin = {
				peau = { 0, -2.6738, 5.1957 },
			},
			Cou = {
				peau = { 0, -3.0077, 10.2333 },
			},
			CoudeD = {
				peau = { -3.5375, -2.7813, 6.3273 },
			},
			CoudeG = {
				peau = { 3.5375, -2.7813, 6.3273 },
			},
			EpauleD = {
				peau = { -2.8273, -2.6523, 8.4235 },
			},
			EpauleG = {
				peau = { 2.8474, -2.6523, 8.432 },
			},
			GenouD = {
				lueur_eclair = { -2.1934, -4.3583, 3.1487 },
				peau = { -2.1934, -2.9311, 2.1638 },
			},
			GenouG = {
				lueur_eclair = { 2.1934, -4.3583, 3.1487 },
				peau = { 2.1934, -2.9311, 2.1638 },
			},
			HancheD = {
				peau = { -1.9235, -2.6668, 4.3097 },
			},
			HancheG = {
				peau = { 1.9235, -2.6668, 4.3097 },
			},
			Machoire = {
				peau = { -0.0002, -4.7106, 10.0891 },
			},
			MainD = {
				peau = { -3.589, -4.2578, 5.1711 },
			},
			MainG = {
				peau = { 3.3093, -4.2633, 5.1711 },
			},
			PiedD = {
				peau = { -2.3049, -3.2097, 0.5621 },
			},
			PiedG = {
				peau = { 2.2769, -3.2097, 0.5621 },
			},
			Poitrine = {
				lueur_eclair = { 0, -2.623, 9.5528 },
				lueur_reflet = { -0.0001, -5.4696, 8.5108 },
				peau = { 0, -2.5109, 8.7372 },
			},
			Queue1 = {
				peau = { 0, -0.0605, 4.0861 },
			},
			Queue2 = {
				lueur_eclair = { 3.1571, 4.1722, 3.0024 },
				peau = { 2.124, 3.8395, 2.4827 },
			},
			Tete = {
				lueur_eclair = { 0.0054, -4.2135, 13.1438 },
				lueur_reflet = { 0, -5.0017, 11.7567 },
				peau = { 0, -4.6706, 12.2784 },
			},
		},
	},
	drake_amethyste = {
		morphotype = "Quadrupede",
		hauteur = 4.5,
		style = "morsure",
		allure = "standard",
		squelette = {
			{ "Bassin", "Racine" },
			{ "Colonne", "Bassin" },
			{ "Queue1", "Bassin" },
			{ "HancheArG", "Bassin" },
			{ "HancheArD", "Bassin" },
			{ "Poitrine", "Colonne" },
			{ "Queue2", "Queue1" },
			{ "GenouArG", "HancheArG" },
			{ "GenouArD", "HancheArD" },
			{ "Cou", "Poitrine" },
			{ "EpauleAvG", "Poitrine" },
			{ "PatteArG", "GenouArG" },
			{ "EpauleAvD", "Poitrine" },
			{ "PatteArD", "GenouArD" },
			{ "Tete", "Cou" },
			{ "CoudeAvG", "EpauleAvG" },
			{ "CoudeAvD", "EpauleAvD" },
			{ "Machoire", "Tete" },
			{ "PatteAvG", "CoudeAvG" },
			{ "PatteAvD", "CoudeAvD" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.3668, 2.0147 },
			Colonne = { 0, -0.4611, 2.0607 },
			Queue1 = { 0, 0.9187, 2.0147 },
			HancheArG = { 0.7543, 0.4588, 1.9227 },
			HancheArD = { -0.7543, 0.4588, 1.9227 },
			Poitrine = { 0, -1.2889, 2.1067 },
			Queue2 = { 0, 2.0225, 1.8307 },
			GenouArG = { 1.0302, -0.0012, 1.1869 },
			GenouArD = { -1.0302, -0.0012, 1.1869 },
			Cou = { 0, -1.8868, 2.5206 },
			EpauleAvG = { 0.7819, -1.4269, 1.8307 },
			PatteArG = { 1.0302, 0.4588, 0.3406 },
			EpauleAvD = { -0.7819, -1.4269, 1.8307 },
			PatteArD = { -1.0302, 0.4588, 0.3406 },
			Tete = { 0, -2.3008, 3.0725 },
			CoudeAvG = { 1.0302, -1.2429, 1.0489 },
			CoudeAvD = { -1.0302, -1.2429, 1.0489 },
			Machoire = { 0, -2.2548, 2.861 },
			PatteAvG = { 1.0302, -1.5189, 0.3774 },
			PatteAvD = { -1.0302, -1.5189, 0.3774 },
		},
		parties = {
			Bassin = {
				peau = { 0, 0.4165, 2.3313 },
			},
			Colonne = {
				peau = { 0, -0.174, 2.515 },
			},
			Cou = {
				peau = { 0, -1.9106, 2.5519 },
			},
			CoudeAvD = {
				peau = { -1.0449, -1.2572, 0.7605 },
			},
			CoudeAvG = {
				peau = { 1.0449, -1.2572, 0.7605 },
			},
			EpauleAvD = {
				peau = { -0.9623, -1.4063, 1.5725 },
			},
			EpauleAvG = {
				peau = { 0.9623, -1.4063, 1.5725 },
			},
			GenouArD = {
				peau = { -1.0386, 0.3614, 0.8113 },
			},
			GenouArG = {
				peau = { 1.0386, 0.3614, 0.8113 },
			},
			HancheArD = {
				peau = { -0.9746, 0.3312, 1.6828 },
			},
			HancheArG = {
				peau = { 0.9746, 0.3312, 1.6828 },
			},
			Machoire = {
				peau = { 0, -2.8176, 2.6639 },
			},
			PatteArD = {
				peau = { -1.0302, 0.2038, 0.1999 },
			},
			PatteArG = {
				peau = { 1.0302, 0.2038, 0.1999 },
			},
			PatteAvD = {
				peau = { -1.0302, -1.7721, 0.2098 },
			},
			PatteAvG = {
				peau = { 1.0302, -1.7721, 0.2098 },
			},
			Poitrine = {
				peau = { 0, -1.1851, 2.5037 },
			},
			Queue1 = {
				peau = { 0, 1.4351, 2.1329 },
			},
			Queue2 = {
				peau = { 0, 2.8615, 2.0976 },
			},
			Tete = {
				lueur = { 0, -3.1108, 3.4731 },
				peau = { 0, -2.7361, 3.5818 },
			},
		},
	},
	dryade_sauvageonne = {
		morphotype = "Bipede",
		hauteur = 6,
		style = "lame",
		allure = "standard",
		squelette = {
			{ "Bassin", "Racine" },
			{ "Poitrine", "Bassin" },
			{ "HancheG", "Bassin" },
			{ "HancheD", "Bassin" },
			{ "Cou", "Poitrine" },
			{ "EpauleG", "Poitrine" },
			{ "EpauleD", "Poitrine" },
			{ "GenouG", "HancheG" },
			{ "GenouD", "HancheD" },
			{ "Tete", "Cou" },
			{ "CoudeG", "EpauleG" },
			{ "CoudeD", "EpauleD" },
			{ "PiedG", "GenouG" },
			{ "PiedD", "GenouD" },
			{ "MainG", "CoudeG" },
			{ "MainD", "CoudeD" },
			{ "Cheveux1", "Tete" },
			{ "Cheveux2G", "Tete" },
			{ "Cheveux2D", "Tete" },
			{ "Arc", "MainG" },
			{ "Fleche", "MainD" },
			{ "ArcHaut", "Arc" },
			{ "ArcBas", "Arc" },
			{ "Petale1", "Fleche" },
			{ "Petale2", "Fleche" },
			{ "Petale3", "Fleche" },
			{ "Petale4", "Fleche" },
			{ "CordeHaut", "ArcHaut" },
			{ "CordeBas", "ArcBas" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, -0.0295, 2.3621 },
			Poitrine = { 0, -0.0197, 2.805 },
			HancheG = { 0.2461, -0.0295, 2.1849 },
			HancheD = { -0.2461, -0.0098, 2.1849 },
			Cou = { 0, 0, 3.9861 },
			EpauleG = { 0.5413, -0.0197, 3.9172 },
			EpauleD = { -0.5413, -0.0197, 3.9172 },
			GenouG = { 0.374, -0.3642, 1.2598 },
			GenouD = { -0.3543, 0.0295, 1.2499 },
			Tete = { 0, -0.0098, 4.3502 },
			CoudeG = { 0.9928, -0.3564, 3.2853 },
			CoudeD = { -0.213, -0.4505, 3.2667 },
			PiedG = { 0.4134, -0.2657, 0.2953 },
			PiedD = { -0.4921, 0.2657, 0.2953 },
			MainG = { 1.0129, -1.1828, 3.2733 },
			MainD = { 0.5993, -0.602, 3.2432 },
			Cheveux1 = { 0, 0.3937, 5.0687 },
			Cheveux2G = { 0.5905, -0.0984, 5.0195 },
			Cheveux2D = { -0.6102, -0.0984, 5.0687 },
			Arc = { 1.1023, -1.3877, 3.3069 },
			Fleche = { 0.8552, -0.661, 3.2924 },
			ArcHaut = { 1.0998, -1.3803, 3.7202 },
			ArcBas = { 1.1048, -1.3951, 2.8937 },
			Petale1 = { 1.4132, -2.4968, 3.3914 },
			Petale2 = { 1.5318, -2.4565, 3.3914 },
			Petale3 = { 1.5326, -2.4587, 3.2661 },
			Petale4 = { 1.414, -2.4991, 3.2661 },
			CordeHaut = { 0.8405, -0.6178, 5.7033 },
			CordeBas = { 0.8699, -0.7043, 0.8815 },
		},
		parties = {
			Arc = {
				peau = { 1.1002, -1.3854, 3.3056 },
			},
			ArcBas = {
				peau = { 1.1783, -1.3417, 1.7686 },
			},
			ArcHaut = {
				peau = { 1.1576, -1.2766, 4.8338 },
			},
			Bassin = {
				peau = { -0.0194, -0.0052, 2.1776 },
			},
			Cheveux1 = {
				peau = { -0.0775, 0.6288, 3.8529 },
			},
			Cheveux2D = {
				peau = { -0.7035, -0.222, 4.1198 },
			},
			Cheveux2G = {
				peau = { 0.6831, -0.3606, 4.3119 },
			},
			CordeBas = {
				lueur_seve = { 0.868, -0.6861, 2.0648 },
			},
			CordeHaut = {
				lueur_seve = { 0.8512, -0.6367, 4.52 },
			},
			Cou = {
				peau = { 0, 0.0049, 4.1964 },
			},
			CoudeD = {
				peau = { 0.1871, -0.5284, 3.2485 },
			},
			CoudeG = {
				peau = { 1.0055, -0.7642, 3.2875 },
			},
			EpauleD = {
				peau = { -0.3908, -0.2154, 3.6275 },
			},
			EpauleG = {
				peau = { 0.7462, -0.1729, 3.6362 },
			},
			Fleche = {
				lueur_seve = { 1.5204, -2.6623, 3.3315 },
				peau = { 1.2245, -1.6495, 3.3317 },
			},
			GenouD = {
				peau = { -0.4083, 0.1244, 0.8084 },
			},
			GenouG = {
				peau = { 0.3939, -0.3274, 0.812 },
			},
			HancheD = {
				peau = { -0.2636, 0.0002, 1.7842 },
			},
			HancheG = {
				peau = { 0.2893, -0.1601, 1.7873 },
			},
			MainD = {
				peau = { 0.7008, -0.6329, 3.2854 },
			},
			MainG = {
				peau = { 1.0914, -1.3198, 3.3229 },
			},
			Petale1 = {
				lueur_bourgeon = { 1.4976, -2.7279, 3.4032 },
			},
			Petale2 = {
				lueur_bourgeon = { 1.592, -2.7157, 3.4032 },
			},
			Petale3 = {
				lueur_bourgeon = { 1.5923, -2.7155, 3.2641 },
			},
			Petale4 = {
				lueur_bourgeon = { 1.4974, -2.7296, 3.2641 },
			},
			PiedD = {
				peau = { -0.5545, 0.1536, 0.2004 },
			},
			PiedG = {
				peau = { 0.4113, -0.4483, 0.2055 },
			},
			Poitrine = {
				peau = { 0, 0.209, 3.4832 },
			},
			Tete = {
				peau = { 0, -0.0308, 4.9864 },
			},
		},
	},
	epouvantail_citrouille = {
		morphotype = "Bipede",
		hauteur = 8,
		style = "lame",
		allure = "tremblant",
		squelette = {
			{ "Bassin", "Racine" },
			{ "Poitrine", "Bassin" },
			{ "HancheG", "Bassin" },
			{ "HancheD", "Bassin" },
			{ "Cou", "Poitrine" },
			{ "EpauleG", "Poitrine" },
			{ "EpauleD", "Poitrine" },
			{ "GenouG", "HancheG" },
			{ "GenouD", "HancheD" },
			{ "Tete", "Cou" },
			{ "CoudeG", "EpauleG" },
			{ "CoudeD", "EpauleD" },
			{ "PiedG", "GenouG" },
			{ "PiedD", "GenouD" },
			{ "MainG", "CoudeG" },
			{ "MainD", "CoudeD" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 1.2167, 0, 2.7551 },
			Poitrine = { 1.2167, 0, 3.5152 },
			HancheG = { 1.6443, 0, 2.7076 },
			HancheD = { 0.7891, 0, 2.7076 },
			Cou = { 1.2167, 0, 4.5605 },
			EpauleG = { 1.9959, 0, 4.3894 },
			EpauleD = { 0.4375, 0, 4.3894 },
			GenouG = { 1.9769, -0.076, 1.6148 },
			GenouD = { 0.4565, -0.076, 1.6148 },
			Tete = { 1.2167, 0, 4.7505 },
			CoudeG = { 2.8795, 0, 4.1614 },
			CoudeD = { -0.4462, 0, 4.1614 },
			PiedG = { 2.2144, 0, 0.5886 },
			PiedD = { 0.219, 0, 0.5886 },
			MainG = { 3.6397, -0.095, 4.0378 },
			MainD = { -1.2063, -0.095, 4.0378 },
		},
		parties = {
			Bassin = {
				peau = { 1.2167, 0, 2.7986 },
			},
			Cou = {
				peau = { 1.2167, 0, 4.6712 },
			},
			CoudeD = {
				peau = { -1.0173, -0.095, 4.0356 },
			},
			CoudeG = {
				peau = { 3.4575, -0.095, 4.0356 },
			},
			EpauleD = {
				peau = { 0.1112, 0, 4.324 },
			},
			EpauleG = {
				lueur = { 2.6945, -0.4466, 5.7292 },
				peau = { 2.3263, -0.0372, 4.9046 },
			},
			GenouD = {
				peau = { 0.2525, 0, 1.0455 },
			},
			GenouG = {
				peau = { 2.1809, 0, 1.0455 },
			},
			HancheD = {
				peau = { 0.6349, -0.038, 2.2552 },
			},
			HancheG = {
				peau = { 1.7985, -0.038, 2.2552 },
			},
			MainD = {
				peau = { -2.8286, -0.2027, 3.6539 },
			},
			MainG = {
				peau = { 4.0665, -0.208, 3.973 },
			},
			PiedD = {
				peau = { 0.1525, -0.1816, 0.3323 },
			},
			PiedG = {
				peau = { 2.2809, -0.1816, 0.3328 },
			},
			Poitrine = {
				peau = { 1.2167, 0.1783, 3.4922 },
			},
			Tete = {
				lueur = { 1.2167, -1.0756, 5.4631 },
				peau = { 1.2167, 0, 6.2945 },
			},
		},
	},
	forgeron_spectral = {
		morphotype = "Flottant",
		hauteur = 13,
		style = "ecrasement",
		allure = "glissant",
		squelette = {
			{ "Corps", "Racine" },
			{ "Tete", "Corps" },
			{ "BrasG", "Corps" },
			{ "BrasD", "Corps" },
			{ "Halo", "Corps" },
			{ "AnneauBas", "Corps" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Corps = { 0, 0, 5.0193 },
			Tete = { 0, -0.1287, 8.4299 },
			BrasG = { 2.0592, -0.1287, 7.722 },
			BrasD = { -2.0592, -0.1287, 7.722 },
			Halo = { 0, 1.6731, 9.9743 },
			AnneauBas = { 0.1544, 0.1287, 3.7967 },
		},
		parties = {
			AnneauBas = {
				peau = { 0.1544, 0.1287, 3.7967 },
			},
			BrasD = {
				lueur_braise = { -4.3127, -1.8662, 10.0536 },
				peau = { -3.8944, -0.9736, 7.0188 },
			},
			BrasG = {
				lueur_braise = { 2.263, -2.9299, 3.8334 },
				peau = { 2.7317, -0.9892, 6.1767 },
			},
			Corps = {
				lueur = { 0.0129, -2.0978, 6.1841 },
				lueur_braise = { 0, -1.5251, 4.2471 },
				peau = { 0.7913, -0.1988, 4.4363 },
			},
			Halo = {
				lueur = { 0.0229, 1.6731, 10.6178 },
				peau = { 0, 1.6731, 9.9743 },
			},
			Tete = {
				lueur = { 0, -1.8919, 9.6011 },
				peau = { 0, -0.3812, 9.6657 },
			},
		},
	},
	forgeronne_infernale = {
		morphotype = "Bipede",
		hauteur = 7,
		style = "lame",
		allure = "standard",
		squelette = {
			{ "Bassin", "Racine" },
			{ "Poitrine", "Bassin" },
			{ "HancheG", "Bassin" },
			{ "HancheD", "Bassin" },
			{ "Cou", "Poitrine" },
			{ "EpauleG", "Poitrine" },
			{ "EpauleD", "Poitrine" },
			{ "GenouG", "HancheG" },
			{ "GenouD", "HancheD" },
			{ "Tete", "Cou" },
			{ "CoudeG", "EpauleG" },
			{ "CoudeD", "EpauleD" },
			{ "PiedG", "GenouG" },
			{ "PiedD", "GenouD" },
			{ "MainG", "CoudeG" },
			{ "MainD", "CoudeD" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0.5069, 0.5087, 2.6094 },
			Poitrine = { 0.5069, 0.5087, 3.2859 },
			HancheG = { 1.0384, 0.5087, 2.4644 },
			HancheD = { -0.0246, 0.5087, 2.4644 },
			Cou = { 0.5069, 0.5087, 4.3973 },
			EpauleG = { 1.6183, 0.5087, 4.1074 },
			EpauleD = { -0.6045, 0.5087, 4.1074 },
			GenouG = { 1.2027, 0.412, 1.4497 },
			GenouD = { -0.1889, 0.412, 1.4497 },
			Tete = { 0.5069, 0.4604, 4.6389 },
			CoudeG = { 2.0725, 0.557, 3.3342 },
			CoudeD = { -1.0877, 0.557, 3.3342 },
			PiedG = { 1.2994, 0.557, 0.5315 },
			PiedD = { -0.2856, 0.557, 0.5315 },
			MainG = { 2.1498, -0.0712, 2.851 },
			MainD = { -1.2327, -0.1195, 2.996 },
		},
		parties = {
			Bassin = {
				lueur = { 0.5069, -0.0905, 2.8993 },
				peau = { 0.5069, 0.3447, 2.2907 },
			},
			Cou = {
				peau = { 0.5069, 0.4845, 4.5906 },
			},
			CoudeD = {
				peau = { -1.1904, 0.2812, 3.1484 },
			},
			CoudeG = {
				peau = { 2.1341, 0.2833, 3.0941 },
			},
			EpauleD = {
				peau = { -0.783, 0.5087, 3.9751 },
			},
			EpauleG = {
				peau = { 1.795, 0.5087, 3.9767 },
			},
			GenouD = {
				peau = { -0.2276, 0.458, 1.0261 },
			},
			GenouG = {
				peau = { 1.2414, 0.458, 1.0261 },
			},
			HancheD = {
				peau = { -0.0657, 0.4777, 2.0287 },
			},
			HancheG = {
				peau = { 1.1016, 0.486, 2.0273 },
			},
			MainD = {
				lueur = { -1.5331, -1.0414, 5.0716 },
				peau = { -1.5331, -0.4761, 3.6903 },
			},
			MainG = {
				lueur = { 2.2609, -1.5477, 3.2531 },
				peau = { 2.1861, -0.4377, 2.8333 },
			},
			PiedD = {
				peau = { -0.3049, 0.3083, 0.3194 },
			},
			PiedG = {
				peau = { 1.3187, 0.3083, 0.3194 },
			},
			Poitrine = {
				lueur = { 0.5069, 1.6332, 4.4331 },
				peau = { 0.5069, 0.8518, 4.0815 },
			},
			Tete = {
				lueur = { 0.5069, 0.9229, 5.5548 },
				peau = { 0.5069, 0.395, 5.5864 },
			},
		},
	},
	gardien_jade = {
		morphotype = "Quadrupede",
		hauteur = 6,
		style = "griffes",
		allure = "bondissant",
		squelette = {
			{ "Bassin", "Racine" },
			{ "Colonne", "Bassin" },
			{ "Queue1", "Bassin" },
			{ "HancheArG", "Bassin" },
			{ "HancheArD", "Bassin" },
			{ "Poitrine", "Colonne" },
			{ "Queue2", "Queue1" },
			{ "GenouArG", "HancheArG" },
			{ "GenouArD", "HancheArD" },
			{ "Cou", "Poitrine" },
			{ "EpauleAvG", "Poitrine" },
			{ "PatteArG", "GenouArG" },
			{ "EpauleAvD", "Poitrine" },
			{ "PatteArD", "GenouArD" },
			{ "Tete", "Cou" },
			{ "CoudeAvG", "EpauleAvG" },
			{ "CoudeAvD", "EpauleAvD" },
			{ "Machoire", "Tete" },
			{ "PatteAvG", "CoudeAvG" },
			{ "PatteAvD", "CoudeAvD" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.8467, 1.239 },
			Colonne = { 0, 0.4501, 1.9331 },
			Queue1 = { 0, 1.6399, 1.0407 },
			HancheArG = { 0.9915, 0.7971, 1.3382 },
			HancheArD = { -0.9915, 0.7971, 1.3382 },
			Poitrine = { 0, -0.244, 2.6271 },
			Queue2 = { 0, 2.1852, 2.3297 },
			GenouArG = { 1.3385, 0.0039, 0.892 },
			GenouArD = { -1.3385, 0.0039, 0.892 },
			Cou = { 0, -0.4918, 3.4203 },
			EpauleAvG = { 0.9419, -0.6901, 2.528 },
			PatteArG = { 1.3385, 0.1031, 0.3467 },
			EpauleAvD = { -0.9419, -0.6901, 2.528 },
			PatteArD = { -1.3385, 0.1031, 0.3467 },
			Tete = { 0, -0.7397, 3.9161 },
			CoudeAvG = { 1.0411, -0.9876, 1.4869 },
			CoudeAvD = { -1.0411, -0.9876, 1.4869 },
			Machoire = { 0, -0.9876, 3.9657 },
			PatteAvG = { 1.0411, -1.285, 0.545 },
			PatteAvD = { -1.0411, -1.285, 0.545 },
		},
		parties = {
			Bassin = {
				peau = { 0, 0.9548, 1.4445 },
			},
			Colonne = {
				peau = { 0, 0.237, 2.1776 },
			},
			Cou = {
				peau = { -0.0035, -0.7719, 3.2989 },
			},
			CoudeAvD = {
				peau = { -1.1425, -1.4653, 1.8136 },
			},
			CoudeAvG = {
				peau = { 1.0512, -1.1009, 1.0591 },
			},
			EpauleAvD = {
				peau = { -0.9227, -0.7765, 2.4706 },
			},
			EpauleAvG = {
				peau = { 0.9378, -0.6609, 2.3024 },
			},
			GenouArD = {
				peau = { -1.3385, 0.1794, 0.6617 },
			},
			GenouArG = {
				peau = { 1.3385, 0.1794, 0.6617 },
			},
			HancheArD = {
				peau = { -1.2867, 0.5706, 1.261 },
			},
			HancheArG = {
				peau = { 1.2867, 0.5706, 1.261 },
			},
			Machoire = {
				peau = { 0, -1.431, 3.6787 },
			},
			PatteArD = {
				peau = { -1.3584, -0.3258, 0.3025 },
			},
			PatteArG = {
				peau = { 1.3584, -0.3258, 0.3025 },
			},
			PatteAvD = {
				peau = { -1.0708, -1.9584, 0.8802 },
			},
			PatteAvG = {
				peau = { 1.0459, -1.6367, 0.3025 },
			},
			Poitrine = {
				peau = { 0, -0.4297, 2.8478 },
			},
			Queue1 = {
				peau = { 0, 1.9709, 1.63 },
			},
			Queue2 = {
				peau = { 0, 2.0924, 3.59 },
			},
			Tete = {
				peau = { 0, -0.8795, 4.6042 },
			},
		},
	},
	gardienne_des_balances = {
		morphotype = "Flottant",
		hauteur = 8,
		style = "lame",
		allure = "glissant",
		squelette = {
			{ "Corps", "Racine" },
			{ "Tete", "Corps" },
			{ "BrasG", "Corps" },
			{ "BrasD", "Corps" },
			{ "AileG", "Corps" },
			{ "AileD", "Corps" },
			{ "AileBasG", "Corps" },
			{ "AileBasD", "Corps" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Corps = { 0, 0.2174, 4.0861 },
			Tete = { 0, 0.2174, 5.7515 },
			BrasG = { 0.8552, 0.2174, 5.2114 },
			BrasD = { -0.8552, 0.2174, 5.2114 },
			AileG = { 0.4501, 0.7126, 5.1664 },
			AileD = { -0.4501, 0.7126, 5.1664 },
			AileBasG = { 0.4051, 0.7576, 4.4462 },
			AileBasD = { -0.4051, 0.7576, 4.4462 },
		},
		parties = {
			AileBasD = {
				peau = { -2.2705, 0.8766, 3.689 },
			},
			AileBasG = {
				peau = { 2.2705, 0.8766, 3.689 },
			},
			AileD = {
				peau = { -2.8998, 0.8337, 5.8119 },
			},
			AileG = {
				peau = { 2.8998, 0.8337, 5.8119 },
			},
			BrasD = {
				lueur_braise = { -1.2603, -0.6378, 3.672 },
				lueur_cyan = { -3.1508, -0.6378, 3.852 },
				peau = { -2.1966, -0.3758, 4.7208 },
			},
			BrasG = {
				lueur_cyan = { 1.8004, -0.6828, 6.1116 },
				peau = { 1.563, -0.2058, 5.0962 },
			},
			Corps = {
				lueur_cyan = { 0, -0.5995, 3.9018 },
				peau = { 0, 0.0937, 3.0108 },
			},
			Tete = {
				lueur_cyan = { 0, -0.5567, 6.3367 },
				peau = { 0, 0.2387, 6.1235 },
			},
		},
	},
	gargouille_vitrail = {
		morphotype = "Volant",
		hauteur = 8,
		style = "griffes",
		allure = "lourd",
		squelette = {
			{ "Corps", "Racine" },
			{ "Tete", "Corps" },
			{ "AileG", "Corps" },
			{ "AileD", "Corps" },
			{ "SerreG", "Corps" },
			{ "SerreD", "Corps" },
			{ "BoutAileG", "AileG" },
			{ "BoutAileD", "AileD" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Corps = { 0, 0.1439, 2.7057 },
			Tete = { 0, -0.5006, 4.3631 },
			AileG = { 0.6906, 0.6503, 4.0868 },
			AileD = { -0.6906, 0.6503, 4.0868 },
			SerreG = { 0.6906, 0.6043, 2.1533 },
			SerreD = { -0.6906, 0.6043, 2.1533 },
			BoutAileG = { 2.5781, 0.8805, 7.1253 },
			BoutAileD = { -2.5781, 0.8805, 7.1253 },
		},
		parties = {
			AileD = {
				peau = { -2.2527, 0.7145, 4.6864 },
			},
			AileG = {
				peau = { 2.2527, 0.7145, 4.6864 },
			},
			BoutAileD = {
				peau = { -4.1362, 0.8805, 4.9647 },
			},
			BoutAileG = {
				peau = { 4.1362, 0.8805, 4.9647 },
			},
			Corps = {
				peau = { 0.545, 0, 2.3624 },
			},
			SerreD = {
				peau = { -1.4129, -0.072, 1.3673 },
			},
			SerreG = {
				peau = { 1.4129, -0.072, 1.3673 },
			},
			Tete = {
				lueur = { 0, -1.6653, 5.3206 },
				peau = { 0, -1.1189, 5.2458 },
			},
		},
	},
	gargouillon_dombre = {
		morphotype = "Flottant",
		hauteur = 3,
		style = "griffes",
		allure = "tremblant",
		squelette = { { "Corps", "Racine" }, { "Tete", "Corps" }, { "BrasG", "Corps" }, { "BrasD", "Corps" } },
		pivots = {
			Racine = { 0, 0, 0 },
			Corps = { 0.0047, -0.4909, 1.0045 },
			Tete = { 0.0047, -0.4909, 1.0955 },
			BrasG = { 0.6605, -0.4909, 1.5965 },
			BrasD = { -0.6511, -0.4909, 1.5965 },
		},
		parties = {
			BrasD = {
				peau = { -1.0804, -0.8459, 0.8528 },
			},
			BrasG = {
				peau = { 1.0851, -0.8459, 0.8528 },
			},
			Corps = {
				lueur_lilas = { 0.0119, -0.2109, 1.1156 },
				peau = { 0.0047, 0.2929, 1.2311 },
			},
			Tete = {
				lueur_rose = { 0.0047, -1.1304, 1.5225 },
				peau = { 0.0047, -0.5228, 1.8689 },
			},
		},
	},
	golem_fournaise = {
		morphotype = "Massif",
		hauteur = 13,
		style = "lame",
		allure = "lourd",
		squelette = {
			{ "Bassin", "Racine" },
			{ "Poitrine", "Bassin" },
			{ "HancheG", "Bassin" },
			{ "HancheD", "Bassin" },
			{ "Tete", "Poitrine" },
			{ "EpauleG", "Poitrine" },
			{ "EpauleD", "Poitrine" },
			{ "GenouG", "HancheG" },
			{ "GenouD", "HancheD" },
			{ "CoudeG", "EpauleG" },
			{ "CoudeD", "EpauleD" },
			{ "PiedG", "GenouG" },
			{ "PiedD", "GenouD" },
			{ "PoingG", "CoudeG" },
			{ "PoingD", "CoudeD" },
			{ "Marteau", "PoingD" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0, 4.031 },
			Poitrine = { 0, 0, 4.938 },
			HancheG = { 1.4612, 0, 3.8295 },
			HancheD = { -1.4612, 0, 3.8295 },
			Tete = { 0, -1.0078, 9.0698 },
			EpauleG = { 3.5271, 0, 8.7674 },
			EpauleD = { -3.5271, 0, 8.7674 },
			GenouG = { 1.8643, -0.0504, 2.3178 },
			GenouD = { -1.8643, -0.0504, 2.3178 },
			CoudeG = { 4.7868, 0, 6.3488 },
			CoudeD = { -4.7868, 0.2016, 6.4496 },
			PiedG = { 1.9651, 0.1008, 0.8566 },
			PiedD = { -1.9651, 0.1008, 0.8566 },
			PoingG = { 5.1899, -0.5039, 3.7287 },
			PoingD = { -5.0388, -2.1163, 5.6434 },
			Marteau = { -5.0388, -3.124, 5.5426 },
		},
		parties = {
			Bassin = {
				peau = { 0, -0.2422, 4.0814 },
			},
			CoudeD = {
				lueur_braise = { -4.7971, 0.1069, 6.4167 },
				peau = { -4.9624, -1.0759, 5.8986 },
			},
			CoudeG = {
				lueur_braise = { 4.8019, -0.0188, 6.251 },
				lueur_lave = { 4.9252, -1.1975, 5.4261 },
				peau = { 5.0894, -0.3426, 4.9384 },
			},
			EpauleD = {
				lueur_lave = { -4.0171, -1.5479, 9.3649 },
				peau = { -4.0814, 0, 8.3761 },
			},
			EpauleG = {
				lueur_lave = { 4.0171, -1.5479, 9.3649 },
				peau = { 4.0814, 0, 8.3437 },
			},
			GenouD = {
				lueur_lave = { -1.8672, -1.0412, 1.2944 },
				peau = { -1.9761, -0.144, 1.6279 },
			},
			GenouG = {
				lueur_lave = { 1.8672, -1.0412, 1.2944 },
				peau = { 1.9761, -0.144, 1.6279 },
			},
			HancheD = {
				peau = { -1.667, -0.1301, 3.1906 },
			},
			HancheG = {
				peau = { 1.667, -0.1301, 3.1906 },
			},
			Marteau = {
				lueur_braise = { -5.5366, -3.7143, 10.5017 },
				lueur_lave = { -5.5366, -3.7143, 10.5017 },
				peau = { -5.5366, -3.7143, 7.2222 },
			},
			PiedD = {
				peau = { -2.0155, -0.3653, 0.4535 },
			},
			PiedG = {
				peau = { 2.0155, -0.3653, 0.4535 },
			},
			PoingD = {
				peau = { -4.8888, -2.8986, 5.536 },
			},
			PoingG = {
				lueur_lave = { 5.2318, -1.2389, 3.5762 },
				peau = { 4.9921, -0.6561, 3.1731 },
			},
			Poitrine = {
				lueur_braise = { 0, 0.1437, 9.1202 },
				lueur_lave = { 0, -0.0918, 8.8682 },
				peau = { 0, -0.2636, 7.4877 },
			},
			Tete = {
				lueur_braise = { 0, -1.3101, 10.029 },
				lueur_lave = { 0, -2.6806, 10.0574 },
				peau = { 0, -1.6679, 10.2287 },
			},
		},
	},
	golem_menhir = {
		morphotype = "Massif",
		hauteur = 8,
		style = "coup_poing",
		allure = "lourd",
		squelette = {
			{ "Bassin", "Racine" },
			{ "Poitrine", "Bassin" },
			{ "HancheG", "Bassin" },
			{ "HancheD", "Bassin" },
			{ "Tete", "Poitrine" },
			{ "EpauleG", "Poitrine" },
			{ "EpauleD", "Poitrine" },
			{ "GenouG", "HancheG" },
			{ "GenouD", "HancheD" },
			{ "CoudeG", "EpauleG" },
			{ "CoudeD", "EpauleD" },
			{ "PiedG", "GenouG" },
			{ "PiedD", "GenouD" },
			{ "PoingG", "CoudeG" },
			{ "PoingD", "CoudeD" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.1804, 2.6339 },
			Poitrine = { 0, 0.1804, 3.6354 },
			HancheG = { 1.1016, 0.1804, 2.734 },
			HancheD = { -1.1016, 0.1804, 2.734 },
			Tete = { 0, -0.3203, 6.5396 },
			EpauleG = { 2.3535, 0.1804, 5.8386 },
			EpauleD = { -2.3535, 0.1804, 5.8386 },
			GenouG = { 1.3019, 0.1804, 1.6324 },
			GenouD = { -1.3019, 0.1804, 1.6324 },
			CoudeG = { 3.1546, 0.1804, 4.1361 },
			CoudeD = { -3.1546, 0.1804, 4.1361 },
			PiedG = { 1.352, 0.1804, 0.6309 },
			PiedD = { -1.352, 0.1804, 0.6309 },
			PoingG = { 3.405, -0.0198, 2.5337 },
			PoingD = { -3.405, -0.0198, 2.5337 },
		},
		parties = {
			Bassin = {
				lueur_rune = { 0, -0.9813, 2.8342 },
				peau = { 0, 0.0667, 2.8778 },
			},
			CoudeD = {
				lueur_rune = { -3.0459, -0.1406, 3.7378 },
				peau = { -3.1579, 0.059, 3.5042 },
			},
			CoudeG = {
				lueur_rune = { 3.0459, -0.1406, 3.7378 },
				peau = { 3.1579, 0.059, 3.5042 },
			},
			EpauleD = {
				lueur_rune = { -2.4906, -0.2427, 5.4479 },
				peau = { -2.7253, 0.1015, 5.3705 },
			},
			EpauleG = {
				lueur_rune = { 2.4906, -0.2427, 5.4479 },
				peau = { 2.7253, 0.1015, 5.3705 },
			},
			GenouD = {
				lueur_rune = { -1.352, -0.8811, 1.2318 },
				peau = { -1.3629, 0.0501, 1.0478 },
			},
			GenouG = {
				lueur_rune = { 1.352, -0.8811, 1.2318 },
				peau = { 1.3629, 0.0501, 1.0478 },
			},
			HancheD = {
				lueur_rune = { -1.3019, 0.1804, 1.5823 },
				peau = { -1.2787, 0.1832, 2.2152 },
			},
			HancheG = {
				lueur_rune = { 1.3019, 0.1804, 1.5823 },
				peau = { 1.2787, 0.1832, 2.2152 },
			},
			PiedD = {
				peau = { -1.3988, -0.0832, 0.5303 },
			},
			PiedG = {
				peau = { 1.3988, -0.0832, 0.5303 },
			},
			PoingD = {
				lueur_rune = { -3.2247, 0.0803, 2.714 },
				peau = { -3.4084, -0.315, 1.724 },
			},
			PoingG = {
				lueur_rune = { 3.2247, 0.0803, 2.714 },
				peau = { 3.4084, -0.315, 1.724 },
			},
			Poitrine = {
				lueur_rune = { 0.0011, -0.1876, 5.485 },
				peau = { 0.0535, 0.2947, 5.6554 },
			},
			Tete = {
				lueur_ivoire = { 0, -1.462, 6.9002 },
				lueur_rune = { 0, -1.3418, 6.9002 },
				peau = { 0, -0.7551, 7.1127 },
			},
		},
	},
	gorgonite = {
		morphotype = "Flottant",
		hauteur = 7,
		style = "crachat",
		allure = "glissant",
		squelette = { { "Corps", "Racine" }, { "Tete", "Corps" }, { "BrasG", "Corps" }, { "BrasD", "Corps" } },
		pivots = {
			Racine = { 0, 0, 0 },
			Corps = { 0.2351, -0.0551, 2.8498 },
			Tete = { 0.2351, -0.2516, 5.061 },
			BrasG = { 1.0016, -0.2025, 4.4713 },
			BrasD = { -0.5315, -0.2025, 4.4713 },
		},
		parties = {
			BrasD = {
				lueur = { -1.0965, -1.04, 3.8855 },
				peau = { -0.889, -0.8583, 3.8817 },
			},
			BrasG = {
				lueur = { 1.532, -0.6939, 3.9144 },
				peau = { 1.292, -0.7173, 3.9583 },
			},
			Corps = {
				lueur = { 0.2351, -0.7774, 3.2232 },
				peau = { 0, 0, 2.676 },
			},
			Tete = {
				lueur = { 0.2351, -0.3758, 6.1079 },
				peau = { 0.2351, -0.3194, 5.8159 },
			},
		},
	},
	grenouille_alambic = {
		morphotype = "Quadrupede",
		hauteur = 6,
		style = "crachat",
		allure = "bondissant",
		squelette = {
			{ "Bassin", "Racine" },
			{ "Colonne", "Bassin" },
			{ "Queue1", "Bassin" },
			{ "HancheArG", "Bassin" },
			{ "HancheArD", "Bassin" },
			{ "Poitrine", "Colonne" },
			{ "Queue2", "Queue1" },
			{ "GenouArG", "HancheArG" },
			{ "GenouArD", "HancheArD" },
			{ "Cou", "Poitrine" },
			{ "EpauleAvG", "Poitrine" },
			{ "PatteArG", "GenouArG" },
			{ "EpauleAvD", "Poitrine" },
			{ "PatteArD", "GenouArD" },
			{ "Tete", "Cou" },
			{ "CoudeAvG", "EpauleAvG" },
			{ "CoudeAvD", "EpauleAvD" },
			{ "Machoire", "Tete" },
			{ "PatteAvG", "CoudeAvG" },
			{ "PatteAvD", "CoudeAvD" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 1.0873, 1.7096 },
			Colonne = { 0, 0.5118, 2.0933 },
			Queue1 = { 0, 1.8547, 1.5177 },
			HancheArG = { 1.295, 0.9914, 1.7096 },
			HancheArD = { -1.295, 0.9914, 1.7096 },
			Poitrine = { 0, -0.0638, 2.381 },
			Queue2 = { 0, 2.1425, 1.3259 },
			GenouArG = { 2.4461, 0.272, 1.6136 },
			GenouArD = { -2.4461, 0.272, 1.6136 },
			Cou = { 0, -0.6393, 2.7647 },
			EpauleAvG = { 1.3909, -0.6393, 2.0933 },
			PatteArG = { 2.3502, 1.0394, 0.3666 },
			EpauleAvD = { -1.3909, -0.6393, 2.0933 },
			PatteArD = { -2.3502, 1.0394, 0.3666 },
			Tete = { 0, -0.9271, 3.0525 },
			CoudeAvG = { 1.9665, -0.7832, 1.182 },
			CoudeAvD = { -1.9665, -0.7832, 1.182 },
			Machoire = { 0, -0.7352, 2.5729 },
			PatteAvG = { 1.9185, -1.3588, 0.3186 },
			PatteAvD = { -1.9185, -1.3588, 0.3186 },
		},
		parties = {
			Bassin = {
				peau = { 0, 0.9601, 1.9472 },
			},
			Colonne = {
				lueur_bulle = { 0.0551, 0.7996, 4.1031 },
				lueur_liquide = { 0, 0.8138, 4.0304 },
				peau = { 0.0375, 0.8155, 3.4143 },
			},
			Cou = {
				peau = { 0, -0.7202, 2.8379 },
			},
			CoudeAvD = {
				peau = { -1.9908, -1.0447, 0.8161 },
			},
			CoudeAvG = {
				peau = { 1.9908, -1.0447, 0.8161 },
			},
			EpauleAvD = {
				peau = { -1.56, -0.6163, 1.8458 },
			},
			EpauleAvG = {
				peau = { 1.56, -0.6163, 1.8458 },
			},
			GenouArD = {
				peau = { -2.4941, 0.6006, 1.0135 },
			},
			GenouArG = {
				peau = { 2.4941, 0.6006, 1.0135 },
			},
			HancheArD = {
				peau = { -1.7238, 0.7368, 1.7289 },
			},
			HancheArG = {
				peau = { 1.7238, 0.7368, 1.7289 },
			},
			Machoire = {
				peau = { 0, -1.365, 2.251 },
			},
			PatteArD = {
				peau = { -2.7195, 0.4262, 0.2589 },
			},
			PatteArG = {
				peau = { 2.7195, 0.4262, 0.2589 },
			},
			PatteAvD = {
				peau = { -2.0433, -1.7703, 0.2339 },
			},
			PatteAvG = {
				peau = { 2.0433, -1.7703, 0.2339 },
			},
			Poitrine = {
				peau = { 0, -0.4243, 2.3115 },
			},
			Queue1 = {
				peau = { 0.0166, 2.0946, 1.4697 },
			},
			Queue2 = {
				peau = { 0.0085, 2.2384, 1.2299 },
			},
			Tete = {
				peau = { 0, -1.3212, 3.4268 },
			},
		},
	},
	griffon_bourrasque = {
		morphotype = "Quadrupede",
		hauteur = 6,
		style = "griffes",
		allure = "trot",
		squelette = {
			{ "Bassin", "Racine" },
			{ "Colonne", "Bassin" },
			{ "Queue1", "Bassin" },
			{ "HancheArG", "Bassin" },
			{ "HancheArD", "Bassin" },
			{ "Poitrine", "Colonne" },
			{ "Queue2", "Queue1" },
			{ "GenouArG", "HancheArG" },
			{ "GenouArD", "HancheArD" },
			{ "Cou", "Poitrine" },
			{ "EpauleAvG", "Poitrine" },
			{ "PatteArG", "GenouArG" },
			{ "EpauleAvD", "Poitrine" },
			{ "PatteArD", "GenouArD" },
			{ "AileG", "Poitrine" },
			{ "AileD", "Poitrine" },
			{ "Tete", "Cou" },
			{ "CoudeAvG", "EpauleAvG" },
			{ "CoudeAvD", "EpauleAvD" },
			{ "Machoire", "Tete" },
			{ "PatteAvG", "CoudeAvG" },
			{ "PatteAvD", "CoudeAvD" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.8079, 2.3926 },
			Colonne = { 0, 0.0562, 2.4866 },
			Queue1 = { 0, 1.4657, 2.5806 },
			HancheArG = { 0.6202, 0.9489, 2.2517 },
			HancheArD = { -0.6202, 0.9489, 2.2517 },
			Poitrine = { 0, -0.6955, 2.6745 },
			Queue2 = { 0, 2.2174, 2.5806 },
			GenouArG = { 0.7705, 0.573, 1.406 },
			GenouArD = { -0.7705, 0.573, 1.406 },
			Cou = { 0, -1.2593, 3.2383 },
			EpauleAvG = { 0.5826, -1.2123, 2.3926 },
			PatteArG = { 0.7705, 1.0428, 0.2784 },
			EpauleAvD = { -0.5826, -1.2123, 2.3926 },
			PatteArD = { -0.7705, 1.0428, 0.2784 },
			AileG = { 0.6577, -0.4136, 3.2383 },
			AileD = { -0.6577, -0.4136, 3.2383 },
			Tete = { 0, -1.5412, 3.8961 },
			CoudeAvG = { 0.7517, -1.0714, 1.406 },
			CoudeAvD = { -0.7517, -1.0714, 1.406 },
			Machoire = { 0, -1.964, 3.99 },
			PatteAvG = { 0.7705, -1.3533, 0.4664 },
			PatteAvD = { -0.7705, -1.3533, 0.4664 },
		},
		parties = {
			AileD = {
				peau = { -2.6779, -0.0687, 3.8857 },
			},
			AileG = {
				peau = { 2.6779, -0.0687, 3.8857 },
			},
			Bassin = {
				peau = { 0, 0.6903, 2.4866 },
			},
			Colonne = {
				peau = { 0, -0.1677, 2.6088 },
			},
			Cou = {
				peau = { 0, -1.1598, 3.4039 },
			},
			CoudeAvD = {
				peau = { -0.7541, -1.1898, 0.9505 },
			},
			CoudeAvG = {
				peau = { 0.7541, -1.1898, 0.9505 },
			},
			EpauleAvD = {
				peau = { -0.6723, -1.234, 2.0862 },
			},
			EpauleAvG = {
				peau = { 0.6723, -1.234, 2.0862 },
			},
			GenouArD = {
				peau = { -0.7705, 0.9549, 0.8922 },
			},
			GenouArG = {
				peau = { 0.7705, 0.9549, 0.8922 },
			},
			HancheArD = {
				peau = { -0.7176, 0.8681, 2.0287 },
			},
			HancheArG = {
				peau = { 0.7176, 0.8681, 2.0287 },
			},
			Machoire = {
				peau = { 0, -2.4217, 3.9206 },
			},
			PatteArD = {
				peau = { -0.7705, 0.7331, 0.2771 },
			},
			PatteArG = {
				peau = { 0.7705, 0.7331, 0.2771 },
			},
			PatteAvD = {
				peau = { -0.7705, -1.5113, 0.2914 },
			},
			PatteAvG = {
				peau = { 0.7705, -1.5113, 0.2914 },
			},
			Poitrine = {
				peau = { -0.075, -0.9196, 2.736 },
			},
			Queue1 = {
				peau = { 0, 1.8013, 2.5581 },
			},
			Queue2 = {
				peau = { 0, 2.6987, 3.423 },
			},
			Tete = {
				peau = { 0, -2.0105, 4.7479 },
			},
		},
	},
	grimoire_vorace = {
		morphotype = "Flottant",
		hauteur = 7,
		style = "morsure",
		allure = "glissant",
		squelette = { { "Corps", "Racine" }, { "Tete", "Corps" }, { "BrasG", "Corps" }, { "BrasD", "Corps" } },
		pivots = {
			Racine = { 0, 0, 0 },
			Corps = { 0, 1.1506, 3.5245 },
			Tete = { 0, 1.1506, 3.5245 },
			BrasG = { 3.5583, -0.8064, 2.6349 },
			BrasD = { -3.5583, -0.8064, 2.6349 },
		},
		parties = {
			BrasD = {
				lueur_violet = { -3.4351, -0.9282, 2.9652 },
				peau = { -3.472, -0.862, 2.978 },
			},
			BrasG = {
				lueur_violet = { 3.4351, -0.9282, 2.9652 },
				peau = { 3.472, -0.862, 2.978 },
			},
			Corps = {
				lueur_violet = { 0, 0.3326, 1.9533 },
				peau = { -0.168, 0, 3.5 },
			},
			Tete = {
				lueur_blanc = { 0.1779, -1.4535, 5.7762 },
				lueur_iris = { 0, -1.1516, 5.5802 },
				lueur_violet = { 0, -0.4583, 5.4382 },
				peau = { 0, 0.0404, 5.1932 },
			},
		},
	},
	guerrier_crocodile = {
		morphotype = "BipedeBestial",
		hauteur = 12,
		style = "lame",
		allure = "lourd",
		squelette = {
			{ "Bassin", "Racine" },
			{ "Poitrine", "Bassin" },
			{ "HancheG", "Bassin" },
			{ "HancheD", "Bassin" },
			{ "Queue", "Bassin" },
			{ "Cou", "Poitrine" },
			{ "EpauleG", "Poitrine" },
			{ "EpauleD", "Poitrine" },
			{ "GenouG", "HancheG" },
			{ "GenouD", "HancheD" },
			{ "Tete", "Cou" },
			{ "CoudeG", "EpauleG" },
			{ "CoudeD", "EpauleD" },
			{ "PiedG", "GenouG" },
			{ "PiedD", "GenouD" },
			{ "Machoire", "Tete" },
			{ "MainG", "CoudeG" },
			{ "MainD", "CoudeD" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, -0.1324, 3.2753 },
			Poitrine = { 0, -0.1324, 4.5539 },
			HancheG = { 0.9132, -0.1324, 3.184 },
			HancheD = { -0.9132, -0.1324, 3.184 },
			Queue = { 0, 0.5982, 3.0014 },
			Cou = { 0, -0.2238, 6.3804 },
			EpauleG = { 1.8265, -0.1324, 6.0151 },
			EpauleD = { -1.8265, -0.1324, 6.0151 },
			GenouG = { 1.3242, -0.5434, 1.8598 },
			GenouD = { -1.3242, -0.5434, 1.8598 },
			Tete = { 0, -0.3151, 7.2023 },
			CoudeG = { 2.9224, -0.0868, 4.8278 },
			CoudeD = { -2.9224, -0.0868, 4.8278 },
			PiedG = { 1.4612, -0.1324, 0.6726 },
			PiedD = { -1.4612, -0.1324, 0.6726 },
			Machoire = { 0, -0.1324, 7.3849 },
			MainG = { 3.3973, -0.9543, 3.9146 },
			MainD = { -3.3973, -0.9543, 3.9146 },
		},
		parties = {
			Bassin = {
				lueur = { 0, -1.226, 3.6589 },
				peau = { 0, -0.4398, 2.6114 },
			},
			Cou = {
				peau = { 0, -0.2553, 6.848 },
			},
			CoudeD = {
				lueur = { -3.3264, -1.0512, 4.5726 },
				peau = { -3.1672, -0.3358, 4.4257 },
			},
			CoudeG = {
				lueur = { 3.3264, -1.0521, 4.5721 },
				peau = { 3.1672, -0.3358, 4.4257 },
			},
			EpauleD = {
				lueur = { -2.5769, -0.7119, 5.2021 },
				peau = { -2.293, -0.117, 5.4993 },
			},
			EpauleG = {
				lueur = { 2.5769, -0.7119, 5.2021 },
				peau = { 2.3114, -0.1148, 5.5124 },
			},
			GenouD = {
				lueur = { -1.4064, -0.8345, 0.9192 },
				peau = { -1.3883, -0.3624, 1.3306 },
			},
			GenouG = {
				lueur = { 1.4064, -0.8345, 0.9192 },
				peau = { 1.3883, -0.3616, 1.3265 },
			},
			HancheD = {
				peau = { -1.0866, -0.2987, 2.5937 },
			},
			HancheG = {
				peau = { 1.1162, -0.3093, 2.6003 },
			},
			Machoire = {
				peau = { 0, -1.4663, 6.7722 },
			},
			MainD = {
				lueur = { -3.9993, -1.505, 5.9944 },
				peau = { -3.9329, -1.2202, 5.8053 },
			},
			MainG = {
				lueur = { 3.9993, -1.505, 5.9944 },
				peau = { 3.9329, -1.2202, 5.8053 },
			},
			PiedD = {
				peau = { -1.5756, -0.5727, 0.3344 },
			},
			PiedG = {
				peau = { 1.5645, -0.5727, 0.3344 },
			},
			Poitrine = {
				lueur = { 0, -1.3905, 6.0193 },
				peau = { 0.0381, 0.1211, 4.012 },
			},
			Queue = {
				peau = { 0.9916, 1.9408, 1.7701 },
			},
			Tete = {
				lueur = { 0, -1.4406, 9.4854 },
				peau = { 0, -1.3041, 8.8024 },
			},
		},
	},
	guerriere_des_glaciers = {
		morphotype = "Bipede",
		hauteur = 6,
		style = "lame",
		allure = "standard",
		squelette = {
			{ "Bassin", "Racine" },
			{ "Poitrine", "Bassin" },
			{ "HancheG", "Bassin" },
			{ "HancheD", "Bassin" },
			{ "Cou", "Poitrine" },
			{ "EpauleG", "Poitrine" },
			{ "EpauleD", "Poitrine" },
			{ "GenouG", "HancheG" },
			{ "GenouD", "HancheD" },
			{ "AileG", "Poitrine" },
			{ "AileD", "Poitrine" },
			{ "Tete", "Cou" },
			{ "CoudeG", "EpauleG" },
			{ "CoudeD", "EpauleD" },
			{ "PiedG", "GenouG" },
			{ "PiedD", "GenouD" },
			{ "MainG", "CoudeG" },
			{ "MainD", "CoudeD" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.5271, 2.344 },
			Poitrine = { 0, 0.5271, 3.1453 },
			HancheG = { 0.3406, 0.5271, 2.2939 },
			HancheD = { -0.3406, 0.5271, 2.2939 },
			Cou = { 0, 0.507, 4.1971 },
			EpauleG = { 0.8213, 0.5271, 3.9466 },
			EpauleD = { -0.8213, 0.5271, 3.9466 },
			GenouG = { 0.4207, 0.467, 1.3424 },
			GenouD = { -0.4207, 0.467, 1.3424 },
			AileG = { 0.5008, 1.1781, 3.8465 },
			AileD = { -0.5008, 1.1781, 3.8465 },
			Tete = { 0, 0.477, 4.4975 },
			CoudeG = { 1.1218, 0.507, 3.2455 },
			CoudeD = { -1.1218, 0.507, 3.2455 },
			PiedG = { 0.4608, 0.5471, 0.3708 },
			PiedD = { -0.4608, 0.5471, 0.3708 },
			MainG = { 1.3021, -0.0238, 2.8949 },
			MainD = { -1.3021, -0.0238, 2.8949 },
		},
		parties = {
			AileD = {
				lueur_neon = { -1.7766, 1.2106, 4.0847 },
				peau = { -1.8616, 1.2893, 4.1971 },
			},
			AileG = {
				lueur_neon = { 1.7766, 1.2106, 4.0847 },
				peau = { 1.8616, 1.2893, 4.1971 },
			},
			Bassin = {
				lueur_neon = { 0, 0.0263, 2.6545 },
				peau = { 0, 0.5271, 2.3365 },
			},
			Cou = {
				peau = { 0, 0.512, 4.3198 },
			},
			CoudeD = {
				peau = { -1.2186, 0.2643, 3.0715 },
			},
			CoudeG = {
				peau = { 1.2186, 0.2643, 3.0715 },
			},
			EpauleD = {
				peau = { -0.9382, 0.5916, 3.7857 },
			},
			EpauleG = {
				peau = { 0.9423, 0.5916, 3.7881 },
			},
			GenouD = {
				peau = { -0.4407, 0.5088, 0.9428 },
			},
			GenouG = {
				peau = { 0.4407, 0.5088, 0.9429 },
			},
			HancheD = {
				peau = { -0.3561, 0.5061, 1.8789 },
			},
			HancheG = {
				peau = { 0.3755, 0.5074, 1.8792 },
			},
			MainD = {
				lueur_neon = { -1.3222, -1.24, 4.3721 },
				peau = { -1.3222, -0.5246, 3.3528 },
			},
			MainG = {
				lueur_neon = { 1.5108, -0.7819, 2.8949 },
				peau = { 1.4613, -0.3432, 2.8949 },
			},
			PiedD = {
				peau = { -0.4608, 0.4074, 0.2478 },
			},
			PiedG = {
				peau = { 0.4608, 0.4074, 0.2478 },
			},
			Poitrine = {
				lueur_neon = { 0, -0.134, 3.8365 },
				peau = { 0, 0.5271, 3.5744 },
			},
			Tete = {
				lueur_neon = { 0, -0.1057, 5.1153 },
				lueur_reflet = { 0, -0.0382, 4.9825 },
				peau = { 0, 0.6037, 4.2071 },
			},
		},
	},
	harfang_spectral = {
		morphotype = "Volant",
		hauteur = 5.5,
		style = "griffes",
		allure = "glissant",
		squelette = {
			{ "Corps", "Racine" },
			{ "Halo", "Racine" },
			{ "Tete", "Corps" },
			{ "AileG", "Corps" },
			{ "AileD", "Corps" },
			{ "SerreG", "Corps" },
			{ "SerreD", "Corps" },
			{ "BoutAileG", "AileG" },
			{ "BoutAileD", "AileD" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Corps = { 0, -0.1488, 1.8638 },
			Halo = { 0, -0.1488, 2.5147 },
			Tete = { 0, -0.2302, 2.8401 },
			AileG = { 0.5695, -0.0268, 2.5147 },
			AileD = { -0.5695, -0.0268, 2.5147 },
			SerreG = { 0.3661, -0.2302, 1.213 },
			SerreD = { -0.3661, -0.2302, 1.213 },
			BoutAileG = { 1.9525, 0.0139, 2.9215 },
			BoutAileD = { -1.9525, 0.0139, 2.9215 },
		},
		parties = {
			AileD = {
				peau = { -1.4296, -0.0674, 2.4776 },
			},
			AileG = {
				peau = { 1.4296, -0.0674, 2.4776 },
			},
			BoutAileD = {
				lueur_givre = { -3.4275, 0.0465, 2.9928 },
				peau = { -2.7756, -0.0081, 3.1422 },
			},
			BoutAileG = {
				lueur_givre = { 3.4275, 0.0465, 2.9928 },
				peau = { 2.7756, -0.0081, 3.1422 },
			},
			Corps = {
				peau = { 0, 0.0397, 1.6295 },
			},
			Halo = {
				lueur_givre = { 0.0016, 0.2783, 2.8604 },
				peau = { 0.0047, 0.2783, 2.8651 },
			},
			SerreD = {
				peau = { -0.4044, -0.3168, 0.793 },
			},
			SerreG = {
				peau = { 0.4044, -0.3168, 0.793 },
			},
			Tete = {
				lueur_or = { 0, -0.9054, 3.6293 },
				lueur_reflet = { 0, -0.9624, 3.7106 },
				peau = { 0, -0.3167, 3.6984 },
			},
		},
	},
	heraut_du_vide = {
		morphotype = "Flottant",
		hauteur = 15.5,
		style = "coup_poing",
		allure = "glissant",
		squelette = {
			{ "Corps", "Racine" },
			{ "Tete", "Corps" },
			{ "BrasG", "Corps" },
			{ "BrasD", "Corps" },
			{ "MasqueG", "Corps" },
			{ "MasqueD", "Corps" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Corps = { 0, 0.8938, 5.2991 },
			Tete = { 0, 0.2756, 9.1852 },
			BrasG = { 2.4288, 0.5405, 8.8319 },
			BrasD = { -2.4288, 0.5405, 8.8319 },
			MasqueG = { 3.1795, 0.1872, 10.245 },
			MasqueD = { -3.1795, 0.1872, 10.245 },
		},
		parties = {
			BrasD = {
				lueur_cyan = { -4.99, -2.2239, 5.0519 },
				lueur_eclat = { -4.8403, -2.1068, 3.1118 },
				peau = { -4.7918, -1.4803, 4.0947 },
			},
			BrasG = {
				lueur_cyan = { 4.99, -2.2239, 5.0519 },
				lueur_eclat = { 4.853, -2.1068, 3.1118 },
				peau = { 4.7918, -1.4829, 4.0947 },
			},
			Corps = {
				lueur_cyan = { 0, -0.2234, 7.1097 },
				lueur_eclat = { 0.011, 1.1146, 6.2128 },
				peau = { 0, 0.9565, 5.9032 },
			},
			MasqueD = {
				lueur_cyan = { -3.2205, -0.5869, 10.4388 },
				peau = { -3.2236, 0.0757, 10.5243 },
			},
			MasqueG = {
				lueur_braise = { 3.2236, -0.732, 9.5975 },
				lueur_cyan = { 3.2236, -0.6902, 10.6094 },
				peau = { 3.2236, 0.0628, 10.5268 },
			},
			Tete = {
				lueur_braise = { 0, -1.0595, 11.791 },
				lueur_cyan = { 0.0135, -0.304, 11.1591 },
				peau = { 0, 0.0778, 12.1368 },
			},
		},
	},
	herisson_orageux = {
		morphotype = "Quadrupede",
		hauteur = 4,
		style = "morsure",
		allure = "trot",
		squelette = {
			{ "Bassin", "Racine" },
			{ "Colonne", "Bassin" },
			{ "Queue1", "Bassin" },
			{ "HancheArG", "Bassin" },
			{ "HancheArD", "Bassin" },
			{ "Poitrine", "Colonne" },
			{ "Queue2", "Queue1" },
			{ "GenouArG", "HancheArG" },
			{ "GenouArD", "HancheArD" },
			{ "Cou", "Poitrine" },
			{ "EpauleAvG", "Poitrine" },
			{ "PatteArG", "GenouArG" },
			{ "EpauleAvD", "Poitrine" },
			{ "PatteArD", "GenouArD" },
			{ "Tete", "Cou" },
			{ "CoudeAvG", "EpauleAvG" },
			{ "CoudeAvD", "EpauleAvD" },
			{ "Machoire", "Tete" },
			{ "PatteAvG", "CoudeAvG" },
			{ "PatteAvD", "CoudeAvD" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0.0687, 0.4376, 1.0776 },
			Colonne = { 0.0687, -0.1815, 1.2324 },
			Queue1 = { 0.0687, 1.3146, 0.9744 },
			HancheArG = { 0.9147, 0.4892, 1.0776 },
			HancheArD = { -0.7774, 0.4892, 1.0776 },
			Poitrine = { 0.0687, -0.8005, 1.2324 },
			Queue2 = { 0.0687, 1.6241, 0.8712 },
			GenouArG = { 1.0798, 0.2519, 0.6958 },
			GenouArD = { -0.9424, 0.2519, 0.6958 },
			Cou = { 0.0687, -1.368, 1.3871 },
			EpauleAvG = { 0.8115, -1.2132, 1.026 },
			PatteArG = { 1.0385, 0.4892, 0.2212 },
			EpauleAvD = { -0.6742, -1.2132, 1.026 },
			PatteArD = { -0.9012, 0.4892, 0.2212 },
			Tete = { 0.0687, -1.6775, 1.4903 },
			CoudeAvG = { 0.956, -1.3371, 0.5927 },
			CoudeAvD = { -0.8186, -1.3371, 0.5927 },
			Machoire = { 0.0687, -2.1418, 1.026 },
			PatteAvG = { 0.9766, -1.4712, 0.2625 },
			PatteAvD = { -0.8393, -1.4712, 0.2625 },
		},
		parties = {
			Bassin = {
				lueur_pointe = { -0.0827, 2.0531, 2.0676 },
				peau = { 0.0687, 0.8936, 1.6967 },
			},
			Colonne = {
				lueur_pointe = { 0.094, 1.6372, 2.4382 },
				peau = { 0.0871, 0.2785, 2.0246 },
			},
			Cou = {
				peau = { 0.0687, -1.4941, 1.4441 },
			},
			CoudeAvD = {
				peau = { -0.8429, -1.3874, 0.4485 },
			},
			CoudeAvG = {
				peau = { 0.9802, -1.3874, 0.4485 },
			},
			EpauleAvD = {
				peau = { -0.7392, -1.2302, 0.8991 },
			},
			EpauleAvG = {
				peau = { 0.8765, -1.2302, 0.8991 },
			},
			GenouArD = {
				peau = { -0.9542, 0.4576, 0.5095 },
			},
			GenouArG = {
				peau = { 1.0916, 0.4576, 0.5095 },
			},
			HancheArD = {
				peau = { -0.8595, 0.4277, 0.9314 },
			},
			HancheArG = {
				peau = { 0.9969, 0.4277, 0.9314 },
			},
			Machoire = {
				peau = { 0.0687, -2.4098, 1.0157 },
			},
			PatteArD = {
				peau = { -0.9012, 0.375, 0.1281 },
			},
			PatteArG = {
				peau = { 1.0385, 0.375, 0.1281 },
			},
			PatteAvD = {
				peau = { -0.8393, -1.5833, 0.1393 },
			},
			PatteAvG = {
				peau = { 0.9766, -1.5833, 0.1393 },
			},
			Poitrine = {
				lueur_pointe = { 0, 0.5791, 2.7512 },
				peau = { 0.0235, -0.6885, 2.0843 },
			},
			Queue1 = {
				peau = { 0.0687, 1.4136, 1.0025 },
			},
			Queue2 = {
				peau = { 0.0687, 1.8153, 0.8919 },
			},
			Tete = {
				lueur_blanc = { 0.1017, -2.8121, 1.6208 },
				lueur_iris = { 0.0686, -2.5909, 1.799 },
				peau = { 0.0688, -2.0359, 1.6967 },
			},
		},
	},
	hibou_augure = {
		morphotype = "Volant",
		hauteur = 6.5,
		style = "bec",
		allure = "standard",
		squelette = {
			{ "Corps", "Racine" },
			{ "Tete", "Corps" },
			{ "AileG", "Corps" },
			{ "AileD", "Corps" },
			{ "SerreG", "Corps" },
			{ "SerreD", "Corps" },
			{ "Queue", "Corps" },
			{ "BoutAileG", "AileG" },
			{ "BoutAileD", "AileD" },
			{ "Machoire", "Tete" },
			{ "Paupiere", "Tete" },
			{ "AigretteG", "Tete" },
			{ "AigretteD", "Tete" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Corps = { 0, -0.0599, 2.1343 },
			Tete = { 0, -0.1084, 3.7351 },
			AileG = { 0.9216, 0.0856, 3.347 },
			AileD = { -0.9216, 0.0856, 3.347 },
			SerreG = { 0.5821, -0.1084, 1.2612 },
			SerreD = { -0.5821, -0.1084, 1.2612 },
			Queue = { 0, 0.5707, 1.6493 },
			BoutAileG = { 2.2799, 0.561, 3.6866 },
			BoutAileD = { -2.2799, 0.561, 3.6866 },
			Machoire = { 0, -0.9816, 4.1716 },
			Paupiere = { 0, -1.0107, 5.3843 },
			AigretteG = { 0.7276, -0.351, 5.1418 },
			AigretteD = { -0.7276, -0.351, 5.1418 },
		},
		parties = {
			AigretteD = {
				peau = { -1.1926, -0.3517, 5.7333 },
			},
			AigretteG = {
				peau = { 1.1926, -0.3517, 5.7333 },
			},
			AileD = {
				peau = { -1.5344, 0.2521, 2.6262 },
			},
			AileG = {
				peau = { 1.5344, 0.2521, 2.6262 },
			},
			BoutAileD = {
				peau = { -2.9851, 0.1762, 2.6742 },
			},
			BoutAileG = {
				peau = { 2.9851, 0.1762, 2.6742 },
			},
			Corps = {
				peau = { 0, 0.0205, 2.5299 },
			},
			Machoire = {
				peau = { 0, -1.1478, 4.1175 },
			},
			Paupiere = {
				peau = { 0, -1.1261, 5.5396 },
			},
			Queue = {
				peau = { 0, 1.0031, 1.062 },
			},
			SerreD = {
				peau = { -0.6791, -0.5161, 0.8663 },
			},
			SerreG = {
				peau = { 0.6791, -0.5161, 0.8663 },
			},
			Tete = {
				lueur_oeil = { 0, -1.2387, 4.5209 },
				lueur_rune = { 0, -1.2581, 5.103 },
				peau = { 0, -0.3661, 4.7028 },
			},
		},
	},
	hippocampe_paladin = {
		morphotype = "Flottant",
		hauteur = 9,
		style = "lame",
		allure = "glissant",
		squelette = { { "Corps", "Racine" }, { "Tete", "Corps" }, { "BrasG", "Corps" }, { "BrasD", "Corps" } },
		pivots = {
			Racine = { 0, 0, 0 },
			Corps = { -0.193, -0.1506, 3.7142 },
			Tete = { -0.193, -0.1506, 5.8653 },
			BrasG = { 0.7481, -0.2402, 4.9242 },
			BrasD = { -1.1341, -0.2402, 4.9242 },
		},
		parties = {
			BrasD = {
				peau = { -1.7797, -0.8457, 5.2955 },
			},
			BrasG = {
				peau = { 1.3825, -1.0468, 4.2028 },
			},
			Corps = {
				peau = { -0.057, 0.3076, 2.8796 },
			},
			Tete = {
				peau = { -0.193, -0.7084, 7.1478 },
			},
		},
	},
	hydre_des_roseaux = {
		morphotype = "Quadrupede",
		hauteur = 6,
		style = "morsure",
		allure = "lourd",
		squelette = {
			{ "Bassin", "Racine" },
			{ "Colonne", "Bassin" },
			{ "Queue1", "Bassin" },
			{ "HancheArG", "Bassin" },
			{ "HancheArD", "Bassin" },
			{ "Poitrine", "Colonne" },
			{ "Queue2", "Queue1" },
			{ "GenouArG", "HancheArG" },
			{ "GenouArD", "HancheArD" },
			{ "Cou", "Poitrine" },
			{ "EpauleAvG", "Poitrine" },
			{ "PatteArG", "GenouArG" },
			{ "EpauleAvD", "Poitrine" },
			{ "PatteArD", "GenouArD" },
			{ "CouG", "Poitrine" },
			{ "CouD", "Poitrine" },
			{ "Tete", "Cou" },
			{ "CoudeAvG", "EpauleAvG" },
			{ "CoudeAvD", "EpauleAvD" },
			{ "TeteG", "CouG" },
			{ "TeteD", "CouD" },
			{ "Machoire", "Tete" },
			{ "PatteAvG", "CoudeAvG" },
			{ "PatteAvD", "CoudeAvD" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0.0508, 0.2089, 1.6411 },
			Colonne = { 0.0508, -0.5479, 1.7357 },
			Queue1 = { 0.0508, 0.7765, 1.5465 },
			HancheArG = { 1.0441, 0.3508, 1.5465 },
			HancheArD = { -0.9424, 0.3508, 1.5465 },
			Poitrine = { 0.0508, -1.2101, 1.8303 },
			Queue2 = { 0.0508, 1.8171, 1.0735 },
			GenouArG = { 1.4225, 0.2562, 0.8843 },
			GenouArD = { -1.3208, 0.2562, 0.8843 },
			Cou = { 0.0508, -1.683, 2.3979 },
			EpauleAvG = { 1.0441, -1.4466, 1.5465 },
			PatteArG = { 1.4225, 0.3035, 0.3641 },
			EpauleAvD = { -0.9424, -1.4466, 1.5465 },
			PatteArD = { -1.3208, 0.3035, 0.3641 },
			CouG = { 0.8076, -1.3993, 2.3033 },
			CouD = { -0.7059, -1.3993, 2.3033 },
			Tete = { 0.0508, -2.0614, 4.5264 },
			CoudeAvG = { 1.3752, -1.5412, 0.8843 },
			CoudeAvD = { -1.2735, -1.5412, 0.8843 },
			TeteG = { 1.7536, -1.8249, 3.9588 },
			TeteD = { -1.6519, -1.8249, 3.4385 },
			Machoire = { 0.0508, -2.1087, 4.3372 },
			PatteAvG = { 1.3941, -1.7303, 0.3641 },
			PatteAvD = { -1.2925, -1.7303, 0.3641 },
		},
		parties = {
			Bassin = {
				lueur = { -0.2803, 0.3035, 2.8804 },
				peau = { 0.0902, 0.3198, 1.7979 },
			},
			Colonne = {
				lueur = { 0.5711, -0.5006, 2.9939 },
				peau = { 0.0913, -0.6605, 1.8452 },
			},
			Cou = {
				peau = { 0.0508, -1.5741, 3.389 },
			},
			CouD = {
				peau = { -1.209, -1.4633, 2.7372 },
			},
			CouG = {
				peau = { 1.2793, -1.419, 3.0215 },
			},
			CoudeAvD = {
				peau = { -1.3817, -1.6162, 0.6388 },
			},
			CoudeAvG = {
				peau = { 1.4834, -1.6162, 0.6388 },
			},
			EpauleAvD = {
				peau = { -1.076, -1.4666, 1.2757 },
			},
			EpauleAvG = {
				peau = { 1.1777, -1.4666, 1.2757 },
			},
			GenouArD = {
				peau = { -1.4289, 0.2595, 0.6354 },
			},
			GenouArG = {
				peau = { 1.5306, 0.2595, 0.6354 },
			},
			HancheArD = {
				peau = { -1.1005, 0.3302, 1.2776 },
			},
			HancheArG = {
				peau = { 1.2022, 0.3302, 1.2776 },
			},
			Machoire = {
				peau = { 0.0508, -2.4388, 4.0188 },
			},
			PatteArD = {
				peau = { -1.3417, -0.072, 0.2882 },
			},
			PatteArG = {
				peau = { 1.4434, -0.072, 0.2882 },
			},
			PatteAvD = {
				peau = { -1.3134, -2.1058, 0.2882 },
			},
			PatteAvG = {
				peau = { 1.415, -2.1058, 0.2882 },
			},
			Poitrine = {
				lueur = { -0.3749, -1.3047, 3.0128 },
				peau = { 0.0896, -1.4792, 1.956 },
			},
			Queue1 = {
				peau = { 0.0799, 1.2514, 1.4334 },
			},
			Queue2 = {
				peau = { 0.0644, 2.5519, 1.2871 },
			},
			Tete = {
				lueur = { 0.0508, -2.8596, 4.9978 },
				peau = { -0.0108, -2.4595, 4.8046 },
			},
			TeteD = {
				lueur = { -1.6992, -2.8088, 3.5804 },
				peau = { -1.7501, -2.3356, 3.4928 },
			},
			TeteG = {
				lueur = { 1.8009, -2.618, 4.2981 },
				peau = { 1.7501, -2.2883, 4.0604 },
			},
		},
	},
	ifrit_des_caldeiras = {
		morphotype = "Flottant",
		hauteur = 9.5,
		style = "lame",
		allure = "glissant",
		squelette = {
			{ "Corps", "Racine" },
			{ "Vasque", "Racine" },
			{ "Tete", "Corps" },
			{ "BrasG", "Corps" },
			{ "BrasD", "Corps" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Corps = { 0, 0.0763, 4.178 },
			Vasque = { 0, 0.0763, 0.199 },
			Tete = { 0, -0.0729, 6.6152 },
			BrasG = { 1.4921, 0.0266, 5.8691 },
			BrasD = { -1.4921, 0.0266, 5.8691 },
		},
		parties = {
			BrasD = {
				lueur_clair = { -3.9242, -1.5466, 6.6581 },
				lueur_feu = { -3.6741, -1.5023, 6.5975 },
				lueur_or = { -3.208, -0.8389, 5.9776 },
				peau = { -2.8656, -0.7326, 6.0652 },
			},
			BrasG = {
				lueur_clair = { 3.9242, -1.5466, 6.6581 },
				lueur_feu = { 3.6741, -1.5023, 6.5975 },
				lueur_or = { 3.2167, -0.8425, 5.9776 },
				peau = { 2.8836, -0.7326, 6.0636 },
			},
			Corps = {
				lueur_clair = { 0, -0.9085, 4.2647 },
				lueur_feu = { -0.0331, 0.1963, 3.7783 },
				lueur_or = { 0.0744, 0.1016, 2.415 },
				peau = { 0, -0.0398, 4.8809 },
			},
			Tete = {
				lueur_clair = { 0, -1.0975, 7.0031 },
				lueur_feu = { 0, -0.1058, 7.5105 },
				lueur_or = { 0, -0.5331, 7.0861 },
				peau = { 0, -0.2535, 7.8522 },
			},
			Vasque = {
				lueur_feu = { 0, 0.0763, 0.7467 },
				lueur_or = { 0, 0.0763, 0.945 },
				peau = { 0.0023, 0.0763, 0.7291 },
			},
		},
	},
	jeune_wyverne = {
		morphotype = "Volant",
		hauteur = 5,
		style = "morsure",
		allure = "bondissant",
		squelette = {
			{ "Corps", "Racine" },
			{ "Tete", "Corps" },
			{ "AileG", "Corps" },
			{ "AileD", "Corps" },
			{ "SerreG", "Corps" },
			{ "SerreD", "Corps" },
			{ "BoutAileG", "AileG" },
			{ "BoutAileD", "AileD" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Corps = { 0, -0.5019, 1.8181 },
			Tete = { 0, -1.161, 2.7814 },
			AileG = { 0.6591, -0.4512, 2.5786 },
			AileD = { -0.6591, -0.4512, 2.5786 },
			SerreG = { 0.6084, -0.5019, 1.3111 },
			SerreD = { -0.6084, -0.5019, 1.3111 },
			BoutAileG = { 2.028, -0.2991, 3.5926 },
			BoutAileD = { -2.028, -0.2991, 3.5926 },
		},
		parties = {
			AileD = {
				peau = { -1.2728, -0.4489, 2.6279 },
			},
			AileG = {
				peau = { 1.2728, -0.4489, 2.6279 },
			},
			BoutAileD = {
				peau = { -2.9191, -0.3955, 3.0651 },
			},
			BoutAileG = {
				peau = { 2.9191, -0.3955, 3.0651 },
			},
			Corps = {
				peau = { 0, 0.5273, 1.9188 },
			},
			SerreD = {
				peau = { -0.7098, -0.8668, 0.9297 },
			},
			SerreG = {
				peau = { 0.7098, -0.8668, 0.9297 },
			},
			Tete = {
				lueur = { 0, -2.1945, 3.6024 },
				peau = { 0, -1.4601, 3.7042 },
			},
		},
	},
	kitsune_sakura = {
		morphotype = "Quadrupede",
		hauteur = 8,
		style = "morsure",
		allure = "bondissant",
		squelette = {
			{ "Bassin", "Racine" },
			{ "Colonne", "Bassin" },
			{ "Queue1", "Bassin" },
			{ "HancheArG", "Bassin" },
			{ "HancheArD", "Bassin" },
			{ "Poitrine", "Colonne" },
			{ "Queue2", "Queue1" },
			{ "GenouArG", "HancheArG" },
			{ "GenouArD", "HancheArD" },
			{ "QueuesG", "Queue1" },
			{ "QueuesD", "Queue1" },
			{ "Cou", "Poitrine" },
			{ "EpauleAvG", "Poitrine" },
			{ "PatteArG", "GenouArG" },
			{ "EpauleAvD", "Poitrine" },
			{ "PatteArD", "GenouArD" },
			{ "Tete", "Cou" },
			{ "CoudeAvG", "EpauleAvG" },
			{ "CoudeAvD", "EpauleAvD" },
			{ "Machoire", "Tete" },
			{ "PatteAvG", "CoudeAvG" },
			{ "PatteAvD", "CoudeAvD" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0.0679, 0.54, 1.2157 },
			Colonne = { 0.0679, 0.0911, 1.7046 },
			Queue1 = { 0.0679, 1.0888, 1.5848 },
			HancheArG = { 0.8861, 0.4103, 1.2855 },
			HancheArD = { -0.7502, 0.4103, 1.2855 },
			Poitrine = { 0.0679, -0.7071, 2.403 },
			Queue2 = { 0.0679, 1.5877, 2.5826 },
			GenouArG = { 1.2253, -0.3579, 0.9712 },
			GenouArD = { -1.0894, -0.3579, 0.9712 },
			QueuesG = { 0.5668, 1.2883, 1.7844 },
			QueuesD = { -0.4309, 1.2883, 1.7844 },
			Cou = { 0.0679, -0.9566, 3.6003 },
			EpauleAvG = { 0.6865, -1.2559, 2.403 },
			PatteArG = { 1.1654, -0.6572, 0.3377 },
			EpauleAvD = { -0.5507, -1.2559, 2.403 },
			PatteArD = { -1.0296, -0.6572, 0.3377 },
			Tete = { 0.0679, -1.0064, 4.1989 },
			CoudeAvG = { 0.7464, -1.6051, 1.3903 },
			CoudeAvD = { -0.6105, -1.6051, 1.3903 },
			Machoire = { 0.0679, -1.7049, 4.2987 },
			PatteAvG = { 0.7863, -1.7248, 0.4075 },
			PatteAvD = { -0.6504, -1.7248, 0.4075 },
		},
		parties = {
			Bassin = {
				peau = { 0.0679, 0.54, 1.0885 },
			},
			Colonne = {
				peau = { 0.0679, -0.1408, 1.9133 },
			},
			Cou = {
				peau = { -0.0291, -1.2756, 3.2929 },
			},
			CoudeAvD = {
				peau = { -0.6356, -1.6652, 0.9593 },
			},
			CoudeAvG = {
				peau = { 0.7715, -1.6652, 0.9593 },
			},
			EpauleAvD = {
				peau = { -0.6488, -1.3316, 2.1934 },
			},
			EpauleAvG = {
				peau = { 0.7847, -1.3316, 2.1934 },
			},
			GenouArD = {
				peau = { -1.0996, -0.3475, 0.5995 },
			},
			GenouArG = {
				peau = { 1.2355, -0.3475, 0.5995 },
			},
			HancheArD = {
				peau = { -0.8796, 0.5409, 1.421 },
			},
			HancheArG = {
				peau = { 1.0155, 0.5409, 1.421 },
			},
			Machoire = {
				peau = { 0.0679, -2.0653, 4.159 },
			},
			PatteArD = {
				peau = { -1.0296, -0.9724, 0.2581 },
			},
			PatteArG = {
				peau = { 1.1654, -0.9724, 0.2581 },
			},
			PatteAvD = {
				peau = { -0.6504, -1.9424, 0.4065 },
			},
			PatteAvG = {
				peau = { 0.7863, -1.9424, 0.4065 },
			},
			Poitrine = {
				lueur = { -0.0456, -0.746, 4.6469 },
				peau = { -0.0665, -0.9993, 3.5895 },
			},
			Queue1 = {
				peau = { 0.0679, 1.1387, 1.5848 },
			},
			Queue2 = {
				peau = { 0.0679, 1.7122, 3.9393 },
			},
			QueuesD = {
				peau = { -1.9241, 1.6872, 3.1257 },
			},
			QueuesG = {
				peau = { 2.06, 1.6872, 3.1257 },
			},
			Tete = {
				peau = { 0.3064, -1.3678, 5.9196 },
			},
		},
	},
	kobold_prospecteur = {
		morphotype = "Bipede",
		hauteur = 4.5,
		style = "lame",
		allure = "trot",
		squelette = {
			{ "Bassin", "Racine" },
			{ "Poitrine", "Bassin" },
			{ "HancheG", "Bassin" },
			{ "HancheD", "Bassin" },
			{ "Queue", "Bassin" },
			{ "Cou", "Poitrine" },
			{ "EpauleG", "Poitrine" },
			{ "EpauleD", "Poitrine" },
			{ "GenouG", "HancheG" },
			{ "GenouD", "HancheD" },
			{ "Tete", "Cou" },
			{ "CoudeG", "EpauleG" },
			{ "CoudeD", "EpauleD" },
			{ "PiedG", "GenouG" },
			{ "PiedD", "GenouD" },
			{ "MainG", "CoudeG" },
			{ "MainD", "CoudeD" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.2434, 1.0706 },
			Poitrine = { 0, 0.2434, 1.4911 },
			HancheG = { 0.3551, 0.2434, 1.0706 },
			HancheD = { -0.3551, 0.2434, 1.0706 },
			Queue = { 0, 0.5704, 1.1173 },
			Cou = { 0, 0.1499, 2.1452 },
			EpauleG = { 0.6167, 0.1499, 2.005 },
			EpauleD = { -0.6167, 0.1499, 2.005 },
			GenouG = { 0.4859, -0.0183, 0.6688 },
			GenouD = { -0.4859, -0.0183, 0.6688 },
			Tete = { 0, 0.1032, 2.2854 },
			CoudeG = { 0.9531, 0.0752, 1.6032 },
			CoudeD = { -1.0092, 0.0565, 1.6312 },
			PiedG = { 0.4298, 0.2247, 0.2763 },
			PiedD = { -0.4298, 0.2247, 0.2763 },
			MainG = { 0.9158, -0.4108, 1.5378 },
			MainD = { -1.0466, -0.4668, 1.6966 },
		},
		parties = {
			Bassin = {
				peau = { 0, 0.1415, 1.1765 },
			},
			Cou = {
				peau = { 0, 0.1219, 2.2386 },
			},
			CoudeD = {
				peau = { -1.0165, -0.1291, 1.6488 },
			},
			CoudeG = {
				peau = { 0.9463, -0.0964, 1.5865 },
			},
			EpauleD = {
				peau = { -0.7881, 0.1407, 1.8425 },
			},
			EpauleG = {
				peau = { 0.7673, 0.1338, 1.8285 },
			},
			GenouD = {
				peau = { -0.4612, 0.0818, 0.4985 },
			},
			GenouG = {
				peau = { 0.4711, 0.0745, 0.5032 },
			},
			HancheD = {
				peau = { -0.388, 0.145, 0.9072 },
			},
			HancheG = {
				peau = { 0.4017, 0.1338, 0.9089 },
			},
			MainD = {
				peau = { -1.0877, -0.714, 2.0471 },
			},
			MainG = {
				peau = { 0.88, -0.6224, 1.4867 },
			},
			PiedD = {
				peau = { -0.4298, -0.0033, 0.1104 },
			},
			PiedG = {
				peau = { 0.4298, -0.0033, 0.1104 },
			},
			Poitrine = {
				lueur_gemme = { -0.0319, 1.0863, 2.7246 },
				peau = { 0, 0.7186, 1.6541 },
			},
			Queue = {
				peau = { 0.4297, 1.1234, 0.76 },
			},
			Tete = {
				lueur_flamme = { 0.0028, 0.134, 4.3038 },
				lueur_gemme = { 0, -0.6257, 3.3322 },
				peau = { 0, -0.2057, 3.189 },
			},
		},
	},
	lancier_drakeide = {
		morphotype = "BipedeBestial",
		hauteur = 7,
		style = "lame",
		allure = "standard",
		squelette = {
			{ "Bassin", "Racine" },
			{ "Poitrine", "Bassin" },
			{ "HancheG", "Bassin" },
			{ "HancheD", "Bassin" },
			{ "Queue", "Bassin" },
			{ "Cou", "Poitrine" },
			{ "EpauleG", "Poitrine" },
			{ "EpauleD", "Poitrine" },
			{ "GenouG", "HancheG" },
			{ "GenouD", "HancheD" },
			{ "Tete", "Cou" },
			{ "CoudeG", "EpauleG" },
			{ "CoudeD", "EpauleD" },
			{ "PiedG", "GenouG" },
			{ "PiedD", "GenouD" },
			{ "Machoire", "Tete" },
			{ "MainG", "CoudeG" },
			{ "MainD", "CoudeD" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0.3207, -0.4586, 2.4463 },
			Poitrine = { 0.3207, -0.5531, 3.1076 },
			HancheG = { 0.8403, -0.4586, 2.3991 },
			HancheD = { -0.1989, -0.4586, 2.3991 },
			Queue = { 0.3207, -0.0335, 2.3991 },
			Cou = { 0.3207, -0.6476, 4.2886 },
			EpauleG = { 1.5017, -0.5531, 4.1469 },
			EpauleD = { -0.8602, -0.5531, 4.1469 },
			GenouG = { 1.0954, -1.0727, 1.5016 },
			GenouD = { -0.454, -1.0727, 1.5016 },
			Tete = { 0.3207, -0.742, 4.8082 },
			CoudeG = { 1.9268, -0.5058, 3.2966 },
			CoudeD = { -1.3798, -0.6003, 3.3438 },
			PiedG = { 1.1143, -0.6003, 0.2545 },
			PiedD = { -0.4729, -0.6003, 0.2545 },
			Machoire = { 0.3207, -0.6948, 4.9499 },
			MainG = { 1.974, -1.0254, 2.6825 },
			MainD = { -1.5215, -1.2616, 3.3438 },
		},
		parties = {
			Bassin = {
				peau = { 0.3207, -0.6619, 2.3939 },
			},
			Cou = {
				peau = { 0.3207, -0.6549, 4.5556 },
			},
			CoudeD = {
				peau = { -1.6083, -0.9206, 3.3438 },
			},
			CoudeG = {
				peau = { 2.1267, -0.7684, 2.9932 },
			},
			EpauleD = {
				peau = { -1.086, -0.5583, 3.7847 },
			},
			EpauleG = {
				peau = { 1.7052, -0.5424, 3.7708 },
			},
			GenouD = {
				peau = { -0.4634, -0.6134, 0.9202 },
			},
			GenouG = {
				peau = { 1.1049, -0.6134, 0.9202 },
			},
			HancheD = {
				peau = { -0.3135, -0.896, 2.0615 },
			},
			HancheG = {
				peau = { 0.9549, -0.896, 2.0615 },
			},
			Machoire = {
				peau = { 0.3207, -1.2888, 4.7324 },
			},
			MainD = {
				lueur = { -1.6036, -1.6273, 5.7907 },
				peau = { -1.8266, -1.6866, 3.5235 },
			},
			MainG = {
				peau = { 1.9207, -1.2892, 2.3327 },
			},
			PiedD = {
				peau = { -0.4729, -0.9984, 0.2248 },
			},
			PiedG = {
				peau = { 1.1143, -0.9984, 0.2248 },
			},
			Poitrine = {
				lueur = { 0.3207, -0.2602, 3.9464 },
				peau = { 0.3207, -0.1806, 3.7819 },
			},
			Queue = {
				peau = { 0.3333, 1.0643, 1.8439 },
			},
			Tete = {
				lueur = { 0.3207, -1.4486, 5.46 },
				peau = { 0.3207, -0.7562, 5.3632 },
			},
		},
	},
	lanterne_des_abysses = {
		morphotype = "Flottant",
		hauteur = 7,
		style = "morsure",
		allure = "glissant",
		squelette = {
			{ "Corps", "Racine" },
			{ "Tete", "Corps" },
			{ "BrasG", "Corps" },
			{ "BrasD", "Corps" },
			{ "Machoire", "Tete" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Corps = { -0.0006, -0.5686, 2.9246 },
			Tete = { -0.0006, -0.9582, 2.9246 },
			BrasG = { 2.1909, -0.9582, 2.535 },
			BrasD = { -2.1922, -0.9582, 2.535 },
			Machoire = { -0.0006, -1.0556, 1.9506 },
		},
		parties = {
			BrasD = {
				peau = { -2.9068, -0.7458, 2.6084 },
			},
			BrasG = {
				peau = { 2.9061, -0.7458, 2.6077 },
			},
			Corps = {
				lueur = { -0.0006, 1.6328, 3.0103 },
				peau = { -0.0006, 1.675, 2.4347 },
			},
			Machoire = {
				peau = { -0.0006, -2.0576, 1.1214 },
			},
			Tete = {
				lueur = { -0.2254, -1.7575, 4.6346 },
				peau = { -0.0118, -0.9291, 4.1863 },
			},
		},
	},
	leviathan_couronne = {
		morphotype = "BipedeBestial",
		hauteur = 13,
		style = "lame",
		allure = "glissant",
		squelette = {
			{ "Bassin", "Racine" },
			{ "Poitrine", "Bassin" },
			{ "HancheG", "Bassin" },
			{ "HancheD", "Bassin" },
			{ "Cou", "Poitrine" },
			{ "EpauleG", "Poitrine" },
			{ "EpauleD", "Poitrine" },
			{ "GenouG", "HancheG" },
			{ "GenouD", "HancheD" },
			{ "Tete", "Cou" },
			{ "CoudeG", "EpauleG" },
			{ "CoudeD", "EpauleD" },
			{ "PiedG", "GenouG" },
			{ "PiedD", "GenouD" },
			{ "Machoire", "Tete" },
			{ "MainG", "CoudeG" },
			{ "MainD", "CoudeD" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { -0.5846, 0.0157, 3.5201 },
			Poitrine = { -0.5846, -0.1818, 5.1001 },
			HancheG = { 0.2054, -0.1818, 3.1251 },
			HancheD = { -1.3746, -0.1818, 3.1251 },
			Cou = { -0.5846, -0.2805, 7.5688 },
			EpauleG = { 0.9954, -0.3793, 7.1244 },
			EpauleD = { -2.1646, -0.3793, 7.1244 },
			GenouG = { 0.3042, -0.1818, 2.1376 },
			GenouD = { -1.4733, -0.1818, 2.1376 },
			Tete = { -0.5846, -0.478, 8.3588 },
			CoudeG = { 2.0323, -0.3299, 6.0382 },
			CoudeD = { -3.3002, -0.478, 6.0382 },
			PiedG = { 0.4029, -0.1818, 0.9526 },
			PiedD = { -1.5721, -0.1818, 0.9526 },
			Machoire = { -0.5846, -0.6755, 8.8032 },
			MainG = { 2.4273, -1.2186, 5.4457 },
			MainD = { -3.547, -1.5643, 6.1863 },
		},
		parties = {
			Bassin = {
				peau = { 0.2804, 0, 3.0498 },
			},
			CoudeD = {
				peau = { -3.5249, -0.9072, 6.1322 },
			},
			CoudeG = {
				peau = { 2.2842, -0.7112, 5.7054 },
			},
			EpauleD = {
				peau = { -2.6648, -0.378, 6.6872 },
			},
			EpauleG = {
				peau = { 1.4641, -0.3596, 6.6934 },
			},
			Machoire = {
				peau = { -0.5846, -1.2266, 8.2405 },
			},
			MainD = {
				lueur_oeil = { -3.5866, -2.0086, 10.6794 },
				peau = { -3.5964, -1.6759, 6.5813 },
			},
			MainG = {
				peau = { 2.3037, -1.6399, 5.0079 },
			},
			Poitrine = {
				peau = { -0.5846, 0.133, 6.9174 },
			},
			Tete = {
				lueur_oeil = { -0.5846, -1.8926, 9.7253 },
				lueur_perle = { -0.5846, -2.0539, 10.81 },
				peau = { -0.5846, -0.8187, 9.9098 },
			},
		},
	},
	liche_boreale = {
		morphotype = "Flottant",
		hauteur = 7.5,
		style = "crachat",
		allure = "glissant",
		squelette = {
			{ "Corps", "Racine" },
			{ "Tete", "Corps" },
			{ "BrasG", "Corps" },
			{ "BrasD", "Corps" },
			{ "Grimoire", "Corps" },
			{ "Voiles", "Corps" },
			{ "Machoire", "Tete" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Corps = { 0.0009, 0.0454, 3.1842 },
			Tete = { 0.0009, 0.0972, 4.9962 },
			BrasG = { 1.0363, 0.0454, 4.5302 },
			BrasD = { -1.0345, 0.0454, 4.5302 },
			Grimoire = { 2.0199, -1.0418, 2.7701 },
			Voiles = { 0.0009, 0.5631, 4.5302 },
			Machoire = { 0.0009, -0.0064, 5.255 },
		},
		parties = {
			BrasD = {
				lueur_vert = { -1.8214, -0.669, 3.8055 },
				peau = { -1.6345, -0.2211, 4.038 },
			},
			BrasG = {
				lueur_vert = { 1.8594, -0.99, 4.7373 },
				lueur_violet = { 1.7397, -0.99, 4.7373 },
				peau = { 1.4027, -0.3455, 3.7713 },
			},
			Corps = {
				lueur_vert = { 0.0009, -0.0349, 2.1747 },
				lueur_violet = { 0.0009, -0.5888, 3.6236 },
				peau = { 0.0009, -0.011, 3.1284 },
			},
			Grimoire = {
				lueur_vert = { 2.0824, -1.2917, 2.7951 },
				peau = { 2.0475, -1.0352, 2.7701 },
			},
			Machoire = {
				peau = { 0.0009, -0.3162, 4.9821 },
			},
			Tete = {
				lueur_vert = { 0.0009, -0.7001, 5.7934 },
				lueur_violet = { 0.0009, -0.7933, 6.2801 },
				peau = { 0.0009, -0.0268, 6.1886 },
			},
			Voiles = {
				lueur_vert = { 0.0096, 0.9071, 2.7073 },
				lueur_violet = { -0.0127, 0.9086, 2.6694 },
			},
		},
	},
	licorne_noire = {
		morphotype = "Quadrupede",
		hauteur = 8,
		style = "corne",
		allure = "trot",
		squelette = {
			{ "Bassin", "Racine" },
			{ "Colonne", "Bassin" },
			{ "Queue1", "Bassin" },
			{ "HancheArG", "Bassin" },
			{ "HancheArD", "Bassin" },
			{ "Poitrine", "Colonne" },
			{ "Queue2", "Queue1" },
			{ "GenouArG", "HancheArG" },
			{ "GenouArD", "HancheArD" },
			{ "Cou", "Poitrine" },
			{ "EpauleAvG", "Poitrine" },
			{ "PatteArG", "GenouArG" },
			{ "EpauleAvD", "Poitrine" },
			{ "PatteArD", "GenouArD" },
			{ "Tete", "Cou" },
			{ "CoudeAvG", "EpauleAvG" },
			{ "CoudeAvD", "EpauleAvD" },
			{ "Machoire", "Tete" },
			{ "PatteAvG", "CoudeAvG" },
			{ "PatteAvD", "CoudeAvD" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.5573, 3.3128 },
			Colonne = { 0, -0.2672, 3.3128 },
			Queue1 = { 0, 1.2082, 3.7034 },
			HancheArG = { 0.5901, 0.6007, 3.3128 },
			HancheArD = { -0.5901, 0.6007, 3.3128 },
			Poitrine = { 0, -1.135, 3.3562 },
			Queue2 = { 0, 1.7289, 3.1827 },
			GenouArG = { 0.6943, 0.4271, 2.1846 },
			GenouArD = { -0.6943, 0.4271, 2.1846 },
			Cou = { 0, -1.6557, 3.7901 },
			EpauleAvG = { 0.5901, -1.4387, 3.1827 },
			PatteArG = { 0.6769, 1.0346, 1.1866 },
			EpauleAvD = { -0.5901, -1.4387, 3.1827 },
			PatteArD = { -0.6769, 1.0346, 1.1866 },
			Tete = { 0, -2.2198, 5.2655 },
			CoudeAvG = { 0.6422, -1.4387, 1.9677 },
			CoudeAvD = { -0.6422, -1.4387, 1.9677 },
			Machoire = { 0, -2.4802, 5.0051 },
			PatteAvG = { 0.6596, -1.4995, 0.7527 },
			PatteAvD = { -0.6596, -1.4995, 0.7527 },
		},
		parties = {
			Bassin = {
				peau = { 0, 0.6332, 3.443 },
			},
			Colonne = {
				lueur = { 0.0004, -0.267, 4.1316 },
				peau = { 0, -0.2068, 3.4061 },
			},
			Cou = {
				lueur = { 0, -0.8422, 5.1866 },
				peau = { 0, -1.5463, 4.5096 },
			},
			CoudeAvD = {
				peau = { -0.6422, -1.4547, 1.4142 },
			},
			CoudeAvG = {
				peau = { 0.6422, -1.4547, 1.4142 },
			},
			EpauleAvD = {
				peau = { -0.6145, -1.4387, 2.8374 },
			},
			EpauleAvG = {
				peau = { 0.6145, -1.4387, 2.8374 },
			},
			GenouArD = {
				peau = { -0.6943, 0.6797, 1.7633 },
			},
			GenouArG = {
				peau = { 0.6943, 0.6797, 1.7633 },
			},
			HancheArD = {
				peau = { -0.6085, 0.618, 2.9883 },
			},
			HancheArG = {
				peau = { 0.6085, 0.618, 2.9883 },
			},
			Machoire = {
				peau = { 0, -2.9146, 4.8361 },
			},
			PatteArD = {
				lueur = { -0.5617, 1.1413, 0.6267 },
				peau = { -0.7207, 1.0614, 0.6811 },
			},
			PatteArG = {
				lueur = { 0.5617, 1.1413, 0.6267 },
				peau = { 0.7207, 1.0614, 0.6811 },
			},
			PatteAvD = {
				lueur = { -0.5443, -1.2713, 0.6267 },
				peau = { -0.7033, -1.3512, 0.4649 },
			},
			PatteAvG = {
				lueur = { 0.5443, -1.2713, 0.6267 },
				peau = { 0.7033, -1.3512, 0.4649 },
			},
			Poitrine = {
				lueur = { -0.0001, -0.9918, 3.4176 },
				peau = { 0, -1.156, 3.3833 },
			},
			Queue1 = {
				lueur = { 0.0243, 2.2438, 4.2604 },
				peau = { 0, 1.7695, 3.7309 },
			},
			Queue2 = {
				lueur = { 0.0229, 2.8044, 2.1343 },
				peau = { 0, 2.5371, 2.2833 },
			},
			Tete = {
				lueur = { 0, -2.4461, 6.0306 },
				peau = { 0, -2.7091, 6.2847 },
			},
		},
	},
	lievre_givrepointe = {
		morphotype = "Quadrupede",
		hauteur = 5.5,
		style = "coup_queue",
		allure = "bondissant",
		squelette = {
			{ "Bassin", "Racine" },
			{ "Colonne", "Bassin" },
			{ "Queue1", "Bassin" },
			{ "HancheArG", "Bassin" },
			{ "HancheArD", "Bassin" },
			{ "Poitrine", "Colonne" },
			{ "Queue2", "Queue1" },
			{ "GenouArG", "HancheArG" },
			{ "GenouArD", "HancheArD" },
			{ "Cou", "Poitrine" },
			{ "EpauleAvG", "Poitrine" },
			{ "PatteArG", "GenouArG" },
			{ "EpauleAvD", "Poitrine" },
			{ "PatteArD", "GenouArD" },
			{ "Tete", "Cou" },
			{ "CoudeAvG", "EpauleAvG" },
			{ "CoudeAvD", "EpauleAvD" },
			{ "Machoire", "Tete" },
			{ "PatteAvG", "CoudeAvG" },
			{ "PatteAvD", "CoudeAvD" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.3916, 1.3929 },
			Colonne = { 0, -0.0284, 1.4863 },
			Queue1 = { 0, 0.9517, 1.5796 },
			HancheArG = { 0.6067, 0.2983, 1.2529 },
			HancheArD = { -0.6067, 0.2983, 1.2529 },
			Poitrine = { 0, -0.4951, 1.5796 },
			Queue2 = { 0, 1.185, 1.7196 },
			GenouArG = { 0.7654, -0.1218, 0.7395 },
			GenouArD = { -0.7654, -0.1218, 0.7395 },
			Cou = { 0, -0.7285, 1.953 },
			EpauleAvG = { 0.392, -0.7752, 1.2996 },
			PatteArG = { 0.7281, 0.4383, 0.2728 },
			EpauleAvD = { -0.392, -0.7752, 1.2996 },
			PatteArD = { -0.7281, 0.4383, 0.2728 },
			Tete = { 0, -0.9152, 2.2797 },
			CoudeAvG = { 0.42, -0.9152, 0.7395 },
			CoudeAvD = { -0.42, -0.9152, 0.7395 },
			Machoire = { 0, -1.2886, 2.0463 },
			PatteAvG = { 0.4294, -1.0085, 0.2728 },
			PatteAvD = { -0.4294, -1.0085, 0.2728 },
		},
		parties = {
			Bassin = {
				peau = { 0, 0.616, 1.8303 },
			},
			Colonne = {
				peau = { 0, 0.0418, 1.709 },
			},
			Cou = {
				peau = { 0, -0.8012, 1.8913 },
			},
			CoudeAvD = {
				peau = { -0.4319, -0.8352, 0.5391 },
			},
			CoudeAvG = {
				peau = { 0.4319, -0.8352, 0.5391 },
			},
			EpauleAvD = {
				peau = { -0.3967, -0.8175, 1.1154 },
			},
			EpauleAvG = {
				peau = { 0.3967, -0.8175, 1.1154 },
			},
			GenouArD = {
				peau = { -0.7654, 0.2102, 0.5817 },
			},
			GenouArG = {
				peau = { 0.7654, 0.2102, 0.5817 },
			},
			HancheArD = {
				peau = { -0.7394, 0.3612, 1.1643 },
			},
			HancheArG = {
				peau = { 0.7394, 0.3612, 1.1643 },
			},
			Machoire = {
				peau = { 0, -1.4804, 2.0311 },
			},
			PatteArD = {
				peau = { -0.7654, -0.1739, 0.2332 },
			},
			PatteArG = {
				peau = { 0.7654, -0.1739, 0.2332 },
			},
			PatteAvD = {
				peau = { -0.4294, -1.1936, 0.1744 },
			},
			PatteAvG = {
				peau = { 0.4294, -1.1936, 0.1744 },
			},
			Poitrine = {
				peau = { 0, -0.6819, 1.485 },
			},
			Queue1 = {
				peau = { 0, 1.2504, 1.6883 },
			},
			Queue2 = {
				peau = { 0, 1.6131, 1.8974 },
			},
			Tete = {
				lueur = { 0, -0.559, 4.903 },
				peau = { 0, -1.0978, 3.3998 },
			},
		},
	},
	lion_solaire = {
		morphotype = "Quadrupede",
		hauteur = 5.5,
		style = "griffes",
		allure = "standard",
		squelette = {
			{ "Bassin", "Racine" },
			{ "Colonne", "Bassin" },
			{ "Queue1", "Bassin" },
			{ "HancheArG", "Bassin" },
			{ "HancheArD", "Bassin" },
			{ "Poitrine", "Colonne" },
			{ "Queue2", "Queue1" },
			{ "GenouArG", "HancheArG" },
			{ "GenouArD", "HancheArD" },
			{ "Cou", "Poitrine" },
			{ "EpauleAvG", "Poitrine" },
			{ "PatteArG", "GenouArG" },
			{ "EpauleAvD", "Poitrine" },
			{ "PatteArD", "GenouArD" },
			{ "Tete", "Cou" },
			{ "CoudeAvG", "EpauleAvG" },
			{ "CoudeAvD", "EpauleAvD" },
			{ "Machoire", "Tete" },
			{ "PatteAvG", "CoudeAvG" },
			{ "PatteAvD", "CoudeAvD" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 1.1264, 2.4513 },
			Colonne = { 0, 0.1796, 2.4513 },
			Queue1 = { 0, 1.6945, 2.7354 },
			HancheArG = { 0.7101, 1.0791, 2.4513 },
			HancheArD = { -0.7101, 1.0791, 2.4513 },
			Poitrine = { 0, -0.7672, 2.546 },
			Queue2 = { 0, 2.5466, 2.9247 },
			GenouArG = { 0.871, 0.653, 1.5519 },
			GenouArD = { -0.871, 0.653, 1.5519 },
			Cou = { 0, -1.3353, 3.0194 },
			EpauleAvG = { 0.7574, -1.0986, 2.546 },
			PatteArG = { 0.8521, 1.2211, 0.5104 },
			EpauleAvD = { -0.7574, -1.0986, 2.546 },
			PatteArD = { -0.8521, 1.2211, 0.5104 },
			Tete = { 0, -1.7613, 3.3981 },
			CoudeAvG = { 0.8995, -1.0039, 1.4572 },
			CoudeAvD = { -0.8995, -1.0039, 1.4572 },
			Machoire = { 0, -2.3767, 3.1614 },
			PatteAvG = { 0.8995, -1.2406, 0.5578 },
			PatteAvD = { -0.8995, -1.2406, 0.5578 },
		},
		parties = {
			Bassin = {
				lueur_feu = { 0, 1.3536, 3.4644 },
				peau = { 0, 1.1321, 2.5519 },
			},
			Colonne = {
				lueur_feu = { 0, 0.4305, 3.3319 },
				peau = { 0, 0.1624, 2.4752 },
			},
			Cou = {
				peau = { 0, -1.4946, 3.0102 },
			},
			CoudeAvD = {
				lueur_cyan = { -0.8995, -1.572, 0.9838 },
				peau = { -0.8995, -1.1172, 1.0706 },
			},
			CoudeAvG = {
				lueur_cyan = { 0.8995, -1.572, 0.9838 },
				peau = { 0.8995, -1.1172, 1.0706 },
			},
			EpauleAvD = {
				peau = { -0.831, -0.8934, 2.1429 },
			},
			EpauleAvG = {
				peau = { 0.831, -0.8934, 2.1429 },
			},
			GenouArD = {
				peau = { -0.8868, 1.0735, 1.0961 },
			},
			GenouArG = {
				peau = { 0.8868, 1.0735, 1.0961 },
			},
			HancheArD = {
				peau = { -0.7827, 0.9977, 2.1562 },
			},
			HancheArG = {
				peau = { 0.7827, 0.9977, 2.1562 },
			},
			Machoire = {
				peau = { 0, -2.6601, 2.9538 },
			},
			PatteArD = {
				peau = { -0.8521, 1.102, 0.4162 },
			},
			PatteArG = {
				peau = { 0.8521, 1.102, 0.4162 },
			},
			PatteAvD = {
				peau = { -0.8995, -1.4457, 0.2354 },
			},
			PatteAvG = {
				peau = { 0.8995, -1.4457, 0.2354 },
			},
			Poitrine = {
				lueur_cyan = { 0, -1.5009, 2.9491 },
				peau = { 0, -1.1698, 2.6312 },
			},
			Queue1 = {
				peau = { 0, 2.107, 2.7731 },
			},
			Queue2 = {
				lueur_feu = { 0, 3.0389, 4.2029 },
				peau = { 0, 2.7935, 3.8195 },
			},
			Tete = {
				lueur_cyan = { 0, -2.9717, 3.8433 },
				lueur_feu = { 0, -2.2442, 3.672 },
				peau = { 0, -2.0713, 3.6841 },
			},
		},
	},
	loup_devoreur_dhiver = {
		morphotype = "Quadrupede",
		hauteur = 11,
		style = "morsure",
		allure = "lourd",
		squelette = {
			{ "Bassin", "Racine" },
			{ "Colonne", "Bassin" },
			{ "Queue1", "Bassin" },
			{ "HancheArG", "Bassin" },
			{ "HancheArD", "Bassin" },
			{ "Poitrine", "Colonne" },
			{ "Queue2", "Queue1" },
			{ "GenouArG", "HancheArG" },
			{ "GenouArD", "HancheArD" },
			{ "Cou", "Poitrine" },
			{ "EpauleAvG", "Poitrine" },
			{ "PatteArG", "GenouArG" },
			{ "EpauleAvD", "Poitrine" },
			{ "PatteArD", "GenouArD" },
			{ "Tete", "Cou" },
			{ "CoudeAvG", "EpauleAvG" },
			{ "CoudeAvD", "EpauleAvD" },
			{ "Machoire", "Tete" },
			{ "PatteAvG", "CoudeAvG" },
			{ "PatteAvD", "CoudeAvD" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 1.4828, 5.3805 },
			Colonne = { 0, 0.1026, 5.6763 },
			Queue1 = { 0, 2.863, 6.0706 },
			HancheArG = { 1.4295, 1.68, 5.2819 },
			HancheArD = { -1.4295, 1.68, 5.2819 },
			Poitrine = { 0, -1.4748, 5.8734 },
			Queue2 = { 0, 4.6376, 6.3664 },
			GenouArG = { 2.021, 1.0885, 3.2116 },
			GenouArD = { -2.021, 1.0885, 3.2116 },
			Cou = { 0, -2.855, 6.8593 },
			EpauleAvG = { 1.676, -1.8692, 5.2819 },
			PatteArG = { 2.0703, 2.2222, 1.6835 },
			EpauleAvD = { -1.676, -1.8692, 5.2819 },
			PatteArD = { -2.0703, 2.2222, 1.6835 },
			Tete = { 0, -3.9395, 7.8452 },
			CoudeAvG = { 2.021, -1.5734, 3.113 },
			CoudeAvD = { -2.021, -1.5734, 3.113 },
			Machoire = { 0, -4.1367, 7.5001 },
			PatteAvG = { 2.1196, -2.017, 1.0427 },
			PatteAvD = { -2.1196, -2.017, 1.0427 },
		},
		parties = {
			Bassin = {
				lueur_rune = { 0, 2.16, 7.465 },
				peau = { 0, 2.0254, 5.7492 },
			},
			Colonne = {
				lueur_rune = { 0, 0.8939, 7.5721 },
				peau = { 0, 0.3676, 5.8635 },
			},
			Cou = {
				lueur_rune = { 0, -1.9894, 5.749 },
				peau = { 0, -2.4719, 6.3502 },
			},
			CoudeAvD = {
				lueur_rune = { -2.9449, -1.0667, 1.0802 },
				peau = { -2.9952, -0.835, 2.0383 },
			},
			CoudeAvG = {
				lueur_rune = { 2.9449, -1.0667, 1.0802 },
				peau = { 2.9952, -0.835, 2.0383 },
			},
			EpauleAvD = {
				peau = { -1.8522, -1.5833, 4.6646 },
			},
			EpauleAvG = {
				peau = { 1.8522, -1.5833, 4.6646 },
			},
			GenouArD = {
				peau = { -2.021, 1.9208, 2.2646 },
			},
			GenouArG = {
				peau = { 2.021, 1.9208, 2.2646 },
			},
			HancheArD = {
				peau = { -1.6736, 1.9143, 4.6218 },
			},
			HancheArG = {
				peau = { 1.6736, 1.9143, 4.6218 },
			},
			Machoire = {
				peau = { 0, -5.164, 6.7091 },
			},
			PatteArD = {
				peau = { -2.0703, 1.3888, 0.7675 },
			},
			PatteArG = {
				peau = { 2.0703, 1.3888, 0.7675 },
			},
			PatteAvD = {
				peau = { -2.1196, -2.8012, 0.7675 },
			},
			PatteAvG = {
				peau = { 2.1196, -2.8012, 0.7675 },
			},
			Poitrine = {
				lueur_rune = { 0, -0.7515, 8.2654 },
				peau = { 0, -1.1872, 6.6624 },
			},
			Queue1 = {
				peau = { 0, 3.8077, 6.3038 },
			},
			Queue2 = {
				peau = { 0, 5.6802, 7.0292 },
			},
			Tete = {
				lueur_oeil = { 0, -5.6472, 8.693 },
				peau = { 0, -5.2624, 8.876 },
			},
		},
	},
	luciole_lanternier = {
		morphotype = "Volant",
		hauteur = 5,
		style = "piqure",
		allure = "glissant",
		squelette = {
			{ "Corps", "Racine" },
			{ "Tete", "Corps" },
			{ "AileG", "Corps" },
			{ "AileD", "Corps" },
			{ "SerreG", "Corps" },
			{ "SerreD", "Corps" },
			{ "BoutAileG", "AileG" },
			{ "BoutAileD", "AileD" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Corps = { 0, -0.4763, 2.6616 },
			Tete = { 0, -1.2581, 3.0525 },
			AileG = { 0.5864, -0.574, 3.4923 },
			AileD = { -0.5864, -0.574, 3.4923 },
			SerreG = { 0.6353, -0.574, 2.2707 },
			SerreD = { -0.6353, -0.574, 2.2707 },
			BoutAileG = { 1.9547, -0.6033, 4.196 },
			BoutAileD = { -1.9547, -0.6033, 4.196 },
		},
		parties = {
			AileD = {
				peau = { -1.9741, -0.3156, 3.7363 },
			},
			AileG = {
				peau = { 1.9741, -0.3156, 3.7363 },
			},
			BoutAileD = {
				peau = { -2.694, -0.5448, 4.5685 },
			},
			BoutAileG = {
				peau = { 2.694, -0.5448, 4.5685 },
			},
			Corps = {
				lueur_lanterne = { 0, 1.3239, 2.3201 },
				peau = { 0, 0.2126, 2.0154 },
			},
			SerreD = {
				peau = { -1.2876, -0.6758, 1.239 },
			},
			SerreG = {
				peau = { 1.2876, -0.6758, 1.239 },
			},
			Tete = {
				lueur_oeil = { 0, -2.1573, 3.1893 },
				lueur_reflet = { 0, -2.4798, 3.3457 },
				peau = { 0, -1.8502, 3.6321 },
			},
		},
	},
	lynx_mousseux = {
		morphotype = "Quadrupede",
		hauteur = 5,
		style = "griffes",
		allure = "furtif",
		squelette = {
			{ "Bassin", "Racine" },
			{ "Colonne", "Bassin" },
			{ "Queue1", "Bassin" },
			{ "HancheArG", "Bassin" },
			{ "HancheArD", "Bassin" },
			{ "Poitrine", "Colonne" },
			{ "Queue2", "Queue1" },
			{ "GenouArG", "HancheArG" },
			{ "GenouArD", "HancheArD" },
			{ "Cou", "Poitrine" },
			{ "EpauleAvG", "Poitrine" },
			{ "PatteArG", "GenouArG" },
			{ "EpauleAvD", "Poitrine" },
			{ "PatteArD", "GenouArD" },
			{ "Tete", "Cou" },
			{ "CoudeAvG", "EpauleAvG" },
			{ "CoudeAvD", "EpauleAvD" },
			{ "Machoire", "Tete" },
			{ "PatteAvG", "CoudeAvG" },
			{ "PatteAvD", "CoudeAvD" },
			{ "OreilleG", "Tete" },
			{ "OreilleD", "Tete" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.6009, 2.1525 },
			Colonne = { 0, 0.0513, 2.1067 },
			Queue1 = { 0, 1.2879, 2.4273 },
			HancheArG = { 0.5496, 0.7841, 2.1983 },
			HancheArD = { -0.5496, 0.7841, 2.1983 },
			Poitrine = { 0, -0.4983, 2.1067 },
			Queue2 = { 0, 1.6543, 2.6563 },
			GenouArG = { 0.7328, 0.2986, 1.4198 },
			GenouArD = { -0.7328, 0.2986, 1.4198 },
			Cou = { 0, -1.1394, 2.3815 },
			EpauleAvG = { 0.5496, -1.0478, 2.0151 },
			PatteArG = { 0.7328, 1.2146, 0.8244 },
			EpauleAvD = { -0.5496, -1.0478, 2.0151 },
			PatteArD = { -0.7328, 1.2146, 0.8244 },
			Tete = { 0, -1.5516, 2.7937 },
			CoudeAvG = { 0.6595, -0.8646, 1.145 },
			CoudeAvD = { -0.6595, -0.8646, 1.145 },
			Machoire = { 0, -1.7806, 2.6105 },
			PatteAvG = { 0.6961, -1.1394, 0.4397 },
			PatteAvD = { -0.6961, -1.1394, 0.4397 },
			OreilleG = { 0.458, -1.6432, 3.5265 },
			OreilleD = { -0.458, -1.6432, 3.5265 },
		},
		parties = {
			Bassin = {
				peau = { -0.0112, 0.7778, 2.4902 },
			},
			Colonne = {
				lueur_pollen = { -0.0017, 0.0233, 1.8367 },
				peau = { 0.0165, 0.0119, 2.3486 },
			},
			Cou = {
				peau = { -0.0106, -1.2434, 2.6438 },
			},
			CoudeAvD = {
				peau = { -0.687, -0.8943, 0.8461 },
			},
			CoudeAvG = {
				peau = { 0.687, -0.8943, 0.8461 },
			},
			EpauleAvD = {
				peau = { -0.6615, -1.0602, 1.8149 },
			},
			EpauleAvG = {
				peau = { 0.6615, -1.0602, 1.8149 },
			},
			GenouArD = {
				peau = { -0.73, 0.6992, 1.2152 },
			},
			GenouArG = {
				peau = { 0.73, 0.6992, 1.2152 },
			},
			HancheArD = {
				lueur_pollen = { -0.9745, 0.8519, 1.9644 },
				peau = { -0.7142, 0.7061, 2.0005 },
			},
			HancheArG = {
				lueur_pollen = { 0.9819, 0.8524, 1.9642 },
				peau = { 0.7142, 0.7061, 2.0005 },
			},
			Machoire = {
				peau = { 0, -2.0793, 2.5746 },
			},
			OreilleD = {
				peau = { -0.652, -1.6613, 4.1447 },
			},
			OreilleG = {
				peau = { 0.666, -1.6627, 4.14 },
			},
			PatteArD = {
				peau = { -0.7289, 0.7976, 0.5059 },
			},
			PatteArG = {
				peau = { 0.7289, 0.7976, 0.5059 },
			},
			PatteAvD = {
				peau = { -0.7097, -1.4152, 0.2569 },
			},
			PatteAvG = {
				peau = { 0.7097, -1.4152, 0.2569 },
			},
			Poitrine = {
				peau = { 0.0036, -0.8326, 2.169 },
			},
			Queue1 = {
				peau = { 0.0102, 1.592, 2.4464 },
			},
			Queue2 = {
				peau = { -0.0157, 2.1716, 2.8463 },
			},
			Tete = {
				lueur_oeil = { 0, -2.3498, 3.156 },
				peau = { 0, -1.8124, 3.0353 },
			},
		},
	},
	magmaroc = {
		morphotype = "Massif",
		hauteur = 9,
		style = "coup_poing",
		allure = "lourd",
		squelette = {
			{ "Bassin", "Racine" },
			{ "Poitrine", "Bassin" },
			{ "HancheG", "Bassin" },
			{ "HancheD", "Bassin" },
			{ "Tete", "Poitrine" },
			{ "EpauleG", "Poitrine" },
			{ "EpauleD", "Poitrine" },
			{ "GenouG", "HancheG" },
			{ "GenouD", "HancheD" },
			{ "CoudeG", "EpauleG" },
			{ "CoudeD", "EpauleD" },
			{ "PiedG", "GenouG" },
			{ "PiedD", "GenouD" },
			{ "PoingG", "CoudeG" },
			{ "PoingD", "CoudeD" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.2756, 2.8292 },
			Poitrine = { 0, 0.2756, 3.6375 },
			HancheG = { 1.0609, 0.2756, 2.7281 },
			HancheD = { -1.0609, 0.2756, 2.7281 },
			Tete = { 0, -0.9369, 6.3657 },
			EpauleG = { 2.5261, 0.1746, 6.3657 },
			EpauleD = { -2.5261, 0.1746, 6.3657 },
			GenouG = { 1.3641, 0.124, 1.6167 },
			GenouD = { -1.3641, 0.124, 1.6167 },
			CoudeG = { 3.486, 0.0735, 4.5469 },
			CoudeD = { -3.486, 0.0735, 4.5469 },
			PiedG = { 1.5156, 0.2756, 0.6063 },
			PiedD = { -1.5156, 0.2756, 0.6063 },
			PoingG = { 3.7891, -0.2801, 2.425 },
			PoingD = { -3.7891, -0.2801, 2.425 },
		},
		parties = {
			Bassin = {
				lueur_or = { 0, -0.9369, 2.9302 },
				peau = { 0, 0.1998, 2.6776 },
			},
			CoudeD = {
				lueur_lave = { -3.5177, -0.2276, 3.7259 },
				peau = { -3.731, -0.1515, 3.5272 },
			},
			CoudeG = {
				lueur_lave = { 3.5177, -0.2276, 3.7259 },
				peau = { 3.731, -0.1515, 3.5272 },
			},
			EpauleD = {
				lueur_lave = { -3.2485, -0.9329, 6.7783 },
				peau = { -3.0357, 0.2307, 6.265 },
			},
			EpauleG = {
				lueur_lave = { 3.2485, -0.9329, 6.7783 },
				peau = { 3.0357, 0.2307, 6.265 },
			},
			GenouD = {
				lueur_lave = { -1.4842, -0.5897, 1.146 },
				peau = { -1.4823, 0.0746, 1.2172 },
			},
			GenouG = {
				lueur_lave = { 1.4842, -0.5897, 1.146 },
				peau = { 1.4823, 0.0746, 1.2172 },
			},
			HancheD = {
				peau = { -1.1647, 0.2168, 2.2448 },
			},
			HancheG = {
				peau = { 1.1647, 0.2168, 2.2448 },
			},
			PiedD = {
				peau = { -1.5662, -0.1665, 0.384 },
			},
			PiedG = {
				peau = { 1.5662, -0.1665, 0.384 },
			},
			PoingD = {
				lueur_lave = { -3.884, -1.1804, 2.1755 },
				lueur_or = { -3.8598, -1.5027, 1.2832 },
				peau = { -3.7319, -0.3344, 1.4879 },
			},
			PoingG = {
				lueur_lave = { 3.884, -1.1804, 2.1755 },
				lueur_or = { 3.8598, -1.5027, 1.2832 },
				peau = { 3.7319, -0.3344, 1.4879 },
			},
			Poitrine = {
				lueur_lave = { 0.0459, 0.1956, 6.1533 },
				lueur_or = { 0.0154, 1.7826, 8.5315 },
				peau = { 0, 0.2746, 6.0682 },
			},
			Tete = {
				lueur_lave = { 0, -2.1393, 6.3455 },
				lueur_or = { 0, -1.9776, 6.7901 },
				peau = { 0, -1.446, 6.663 },
			},
		},
	},
	mammouth_glacier = {
		morphotype = "Quadrupede",
		hauteur = 10,
		style = "corne",
		allure = "lourd",
		squelette = {
			{ "Bassin", "Racine" },
			{ "Colonne", "Bassin" },
			{ "Queue1", "Bassin" },
			{ "HancheArG", "Bassin" },
			{ "HancheArD", "Bassin" },
			{ "Poitrine", "Colonne" },
			{ "Queue2", "Queue1" },
			{ "GenouArG", "HancheArG" },
			{ "GenouArD", "HancheArD" },
			{ "Cou", "Poitrine" },
			{ "EpauleAvG", "Poitrine" },
			{ "PatteArG", "GenouArG" },
			{ "EpauleAvD", "Poitrine" },
			{ "PatteArD", "GenouArD" },
			{ "Tete", "Cou" },
			{ "CoudeAvG", "EpauleAvG" },
			{ "CoudeAvD", "EpauleAvD" },
			{ "Machoire", "Tete" },
			{ "PatteAvG", "CoudeAvG" },
			{ "PatteAvD", "CoudeAvD" },
			{ "Trompe1", "Tete" },
			{ "Trompe2", "Trompe1" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 3.2273, 3.6532 },
			Colonne = { 0, 1.9908, 4.1478 },
			Queue1 = { 0, 4.299, 3.9829 },
			HancheArG = { 1.319, 3.3098, 3.241 },
			HancheArD = { -1.319, 3.3098, 3.241 },
			Poitrine = { 0, 0.7543, 4.4775 },
			Queue2 = { 0, 4.7111, 3.1586 },
			GenouArG = { 1.4838, 3.351, 1.8396 },
			GenouArD = { -1.4838, 3.351, 1.8396 },
			Cou = { 0, -0.3174, 5.0546 },
			EpauleAvG = { 1.4426, 0.4245, 3.7356 },
			PatteArG = { 1.525, 3.351, 0.6031 },
			EpauleAvD = { -1.4426, 0.4245, 3.7356 },
			PatteArD = { -1.525, 3.351, 0.6031 },
			Tete = { 0, -0.8944, 5.3843 },
			CoudeAvG = { 1.6075, 0.3421, 2.0869 },
			CoudeAvD = { -1.6075, 0.3421, 2.0869 },
			Machoire = { 0, -1.7188, 4.1478 },
			PatteAvG = { 1.6487, 0.3009, 0.6031 },
			PatteAvD = { -1.6487, 0.3009, 0.6031 },
			Trompe1 = { 0, -2.5431, 3.9005 },
			Trompe2 = { 0, -2.9553, 2.4167 },
		},
		parties = {
			Bassin = {
				peau = { 0, 3.5071, 3.5141 },
			},
			Colonne = {
				peau = { 0, 2.3041, 4.0689 },
			},
			Cou = {
				peau = { 0, -0.4023, 5.0708 },
			},
			CoudeAvD = {
				peau = { -1.6487, 0.3009, 1.387 },
			},
			CoudeAvG = {
				peau = { 1.6487, 0.3009, 1.387 },
			},
			EpauleAvD = {
				peau = { -1.6173, 0.3421, 3.1364 },
			},
			EpauleAvG = {
				peau = { 1.6173, 0.3421, 3.1364 },
			},
			GenouArD = {
				peau = { -1.525, 3.3098, 1.1478 },
			},
			GenouArG = {
				peau = { 1.525, 3.3098, 1.1478 },
			},
			HancheArD = {
				peau = { -1.4936, 3.351, 2.6418 },
			},
			HancheArG = {
				peau = { 1.4936, 3.351, 2.6418 },
			},
			Machoire = {
				peau = { 0, -1.8807, 3.5958 },
			},
			PatteArD = {
				peau = { -1.525, 3.1898, 0.5017 },
			},
			PatteArG = {
				peau = { 1.525, 3.1898, 0.5017 },
			},
			PatteAvD = {
				peau = { -1.6487, 0.181, 0.5017 },
			},
			PatteAvG = {
				peau = { 1.6487, 0.181, 0.5017 },
			},
			Poitrine = {
				peau = { 0, 0.8917, 6.0555 },
			},
			Queue1 = {
				peau = { 0, 4.4527, 3.6503 },
			},
			Queue2 = {
				peau = { 0, 4.7844, 2.5325 },
			},
			Tete = {
				peau = { 0, -2.5267, 5.1215 },
			},
			Trompe1 = {
				peau = { 0, -2.8946, 3.2576 },
			},
			Trompe2 = {
				peau = { 0, -3.5259, 1.9544 },
			},
		},
	},
	mandragore_imperatrice = {
		morphotype = "Massif",
		hauteur = 12,
		style = "morsure",
		allure = "lourd",
		squelette = {
			{ "Bassin", "Racine" },
			{ "Poitrine", "Bassin" },
			{ "HancheG", "Bassin" },
			{ "HancheD", "Bassin" },
			{ "Tete", "Poitrine" },
			{ "EpauleG", "Poitrine" },
			{ "EpauleD", "Poitrine" },
			{ "GenouG", "HancheG" },
			{ "GenouD", "HancheD" },
			{ "CoudeG", "EpauleG" },
			{ "CoudeD", "EpauleD" },
			{ "PiedG", "GenouG" },
			{ "PiedD", "GenouD" },
			{ "PoingG", "CoudeG" },
			{ "PoingD", "CoudeD" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, -0.3735, 1.9239 },
			Poitrine = { 0, -0.0866, 3.8364 },
			HancheG = { 1.4343, -0.3735, 1.5414 },
			HancheD = { -1.4343, -0.3735, 1.5414 },
			Tete = { 0, 0.0568, 8.8565 },
			EpauleG = { 0.8606, -0.2778, 6.4182 },
			EpauleD = { -0.8606, -0.2778, 6.4182 },
			GenouG = { 2.1037, -0.5647, 0.8721 },
			GenouD = { -2.1037, -0.5647, 0.8721 },
			CoudeG = { 2.5818, -0.5647, 6.3225 },
			CoudeD = { -2.5818, -0.5647, 6.3225 },
			PiedG = { 2.5818, -0.756, 0.3462 },
			PiedD = { -2.5818, -0.756, 0.3462 },
			PoingG = { 3.2033, -1.0428, 4.5057 },
			PoingD = { -3.2033, -1.0428, 4.5057 },
		},
		parties = {
			Bassin = {
				peau = { 0, 0.1568, 2.4919 },
			},
			CoudeD = {
				peau = { -3.1052, -0.7735, 5.4102 },
			},
			CoudeG = {
				peau = { 3.1052, -0.7735, 5.4102 },
			},
			EpauleD = {
				peau = { -1.8018, -0.2357, 6.8387 },
			},
			EpauleG = {
				peau = { 1.8018, -0.2357, 6.8387 },
			},
			GenouD = {
				peau = { -2.3224, -0.6231, 0.728 },
			},
			GenouG = {
				peau = { 2.3224, -0.6231, 0.728 },
			},
			HancheD = {
				peau = { -1.5883, -0.386, 1.3548 },
			},
			HancheG = {
				peau = { 1.5883, -0.386, 1.3548 },
			},
			PiedD = {
				peau = { -2.8684, -1.0647, 0.3622 },
			},
			PiedG = {
				peau = { 2.8684, -1.0647, 0.3622 },
			},
			PoingD = {
				peau = { -2.9344, -1.3923, 4.2922 },
			},
			PoingG = {
				peau = { 2.9344, -1.3923, 4.2922 },
			},
			Poitrine = {
				peau = { 0, 0.0114, 5.6102 },
			},
			Tete = {
				lueur = { 0, -2.1414, 9.9676 },
				peau = { 0, -1.0189, 8.9522 },
			},
		},
	},
	matriarche_prismatique = {
		morphotype = "Hexapode",
		hauteur = 11.5,
		style = "lame",
		allure = "standard",
		squelette = {
			{ "Corps", "Racine" },
			{ "Tete", "Corps" },
			{ "AvCuisseG", "Corps" },
			{ "AvCuisseD", "Corps" },
			{ "MiCuisseG", "Corps" },
			{ "MiCuisseD", "Corps" },
			{ "ArCuisseG", "Corps" },
			{ "ArCuisseD", "Corps" },
			{ "Mandibules", "Tete" },
			{ "AvTarseG", "AvCuisseG" },
			{ "AvTarseD", "AvCuisseD" },
			{ "MiTarseG", "MiCuisseG" },
			{ "MiTarseD", "MiCuisseD" },
			{ "ArTarseG", "ArCuisseG" },
			{ "ArTarseD", "ArCuisseD" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Corps = { 0, -1.1221, 4.6915 },
			Tete = { 0, -2.7172, 8.3508 },
			AvCuisseG = { 0.9383, -2.2481, 7.5063 },
			AvCuisseD = { -0.9383, -2.2481, 7.5063 },
			MiCuisseG = { 0.7506, -1.0283, 4.8791 },
			MiCuisseD = { -0.7506, -1.0283, 4.8791 },
			ArCuisseG = { 0.9383, 0.2853, 4.41 },
			ArCuisseD = { -0.9383, 0.2853, 4.41 },
			Mandibules = { 0, -3.374, 8.6323 },
			AvTarseG = { 2.721, -2.3419, 6.9434 },
			AvTarseD = { -2.721, -2.3419, 6.9434 },
			MiTarseG = { 2.5334, -1.7789, 5.6297 },
			MiTarseD = { -2.5334, -1.7789, 5.6297 },
			ArTarseG = { 2.8149, 1.3174, 5.3483 },
			ArTarseD = { -2.8149, 1.3174, 5.3483 },
		},
		parties = {
			ArCuisseD = {
				peau = { -1.7802, 0.7129, 4.7926 },
			},
			ArCuisseG = {
				peau = { 1.7802, 0.7129, 4.7926 },
			},
			ArTarseD = {
				peau = { -2.4133, 1.6699, 2.9807 },
			},
			ArTarseG = {
				peau = { 2.4133, 1.6699, 2.9807 },
			},
			AvCuisseD = {
				peau = { -1.7404, -2.2943, 7.4414 },
			},
			AvCuisseG = {
				peau = { 1.7404, -2.2943, 7.4414 },
			},
			AvTarseD = {
				peau = { -3.7628, -3.4951, 7.8913 },
			},
			AvTarseG = {
				peau = { 3.7628, -3.4951, 7.8913 },
			},
			Corps = {
				lueur_eclat = { -0.319, -3.2802, 6.8964 },
				lueur_oeil = { 0.319, -3.055, 7.3421 },
				lueur_oeuf = { 0, -0.2956, 6.2497 },
				peau = { 0, 0.0299, 7.2855 },
			},
			Mandibules = {
				peau = { 0, -3.7926, 8.3762 },
			},
			MiCuisseD = {
				peau = { -1.5408, -1.3188, 5.1696 },
			},
			MiCuisseG = {
				peau = { 1.5408, -1.3188, 5.1696 },
			},
			MiTarseD = {
				peau = { -2.1516, -2.0493, 3.1145 },
			},
			MiTarseG = {
				peau = { 2.1516, -2.0493, 3.1145 },
			},
			Tete = {
				lueur_eclat = { 0, -3.6642, 9.7768 },
				lueur_oeil = { 0, -3.5232, 9.6203 },
				peau = { 0, -3.0664, 9.9154 },
			},
		},
	},
	meduse_du_neant = {
		morphotype = "Flottant",
		hauteur = 10,
		style = "tentacule",
		allure = "glissant",
		squelette = {
			{ "Corps", "Racine" },
			{ "Tete", "Corps" },
			{ "BrasG", "Corps" },
			{ "BrasD", "Corps" },
			{ "Couronne", "Corps" },
			{ "Fragments", "Corps" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Corps = { -0.0392, -0.3596, 5.863 },
			Tete = { -0.0392, -2.139, 6.6192 },
			BrasG = { 1.1174, -0.3596, 5.5961 },
			BrasD = { -1.1958, -0.3596, 5.5961 },
			Couronne = { -0.0392, -0.3596, 8.2651 },
			Fragments = { -0.0392, -0.3596, 5.3292 },
		},
		parties = {
			BrasD = {
				peau = { -1.5336, -0.5119, 3.3886 },
			},
			BrasG = {
				peau = { 1.4552, -0.5119, 3.3886 },
			},
			Corps = {
				lueur_blanc = { -0.0307, 0.045, 6.2333 },
				lueur_cyan = { -0.0392, 0, 3.2478 },
				peau = { -0.0392, -0.3592, 4.0905 },
			},
			Couronne = {
				peau = { 0.1769, -0.3693, 8.8798 },
			},
			Fragments = {
				peau = { 0, 0.5971, 5.0855 },
			},
			Tete = {
				lueur_blanc = { -0.1282, -3.6826, 6.7485 },
				lueur_cyan = { -0.0392, -3.2788, 6.6192 },
				peau = { -0.0392, -2.8048, 6.6192 },
			},
		},
	},
	mere_des_bourbiers = {
		morphotype = "Massif",
		hauteur = 11,
		style = "coup_poing",
		allure = "lourd",
		squelette = {
			{ "Bassin", "Racine" },
			{ "Poitrine", "Bassin" },
			{ "HancheG", "Bassin" },
			{ "HancheD", "Bassin" },
			{ "Feux", "Bassin" },
			{ "Tete", "Poitrine" },
			{ "EpauleG", "Poitrine" },
			{ "EpauleD", "Poitrine" },
			{ "GenouG", "HancheG" },
			{ "GenouD", "HancheD" },
			{ "CoudeG", "EpauleG" },
			{ "CoudeD", "EpauleD" },
			{ "PiedG", "GenouG" },
			{ "PiedD", "GenouD" },
			{ "PoingG", "CoudeG" },
			{ "PoingD", "CoudeD" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.1534, 1.978 },
			Poitrine = { 0, 0.2479, 3.6781 },
			HancheG = { 1.1334, 0.2479, 1.7891 },
			HancheD = { -1.1334, 0.2479, 1.7891 },
			Feux = { 0, 0.059, 7.0784 },
			Tete = { 0, -0.6966, 6.8895 },
			EpauleG = { 1.9835, 0.059, 6.0394 },
			EpauleD = { -1.9835, 0.059, 6.0394 },
			GenouG = { 1.3223, 0.059, 1.1279 },
			GenouD = { -1.3223, 0.059, 1.1279 },
			CoudeG = { 3.353, -0.2244, 3.867 },
			CoudeD = { -3.353, -0.2244, 3.867 },
			PiedG = { 1.4168, -0.3188, 0.5612 },
			PiedD = { -1.4168, -0.3188, 0.5612 },
			PoingG = { 3.6364, -1.5467, 1.4585 },
			PoingD = { -3.6364, -1.5467, 1.4585 },
		},
		parties = {
			Bassin = {
				lueur = { -0.0653, -1.5089, 0.769 },
				peau = { 0, -0.1299, 1.5187 },
			},
			CoudeD = {
				peau = { -3.5138, -0.8735, 2.7368 },
			},
			CoudeG = {
				peau = { 3.5138, -0.8788, 2.7335 },
			},
			EpauleD = {
				peau = { -2.4178, 0.0969, 5.2749 },
			},
			EpauleG = {
				peau = { 2.4301, 0.0969, 5.2723 },
			},
			Feux = {
				lueur = { 0, -0.3188, 7.8985 },
			},
			GenouD = {
				peau = { -1.3462, -0.0717, 0.9466 },
			},
			GenouG = {
				peau = { 1.3462, -0.0717, 0.9466 },
			},
			HancheD = {
				peau = { -1.2051, 0.2216, 1.4991 },
			},
			HancheG = {
				peau = { 1.2051, 0.2216, 1.4991 },
			},
			PiedD = {
				peau = { -1.4406, -0.5151, 0.6293 },
			},
			PiedG = {
				peau = { 1.4406, -0.5151, 0.6293 },
			},
			PoingD = {
				peau = { -3.6148, -2.359, 1.1633 },
			},
			PoingG = {
				peau = { 3.6148, -2.359, 1.1633 },
			},
			Poitrine = {
				lueur = { 0, -1.8407, 2.7469 },
				peau = { 0, 0.8641, 5.3662 },
			},
			Tete = {
				lueur = { 0, -1.9022, 8.5507 },
				peau = { 0, -1.1766, 8.2905 },
			},
		},
	},
	meunier_moulin = {
		morphotype = "Massif",
		hauteur = 10.4,
		style = "lame",
		allure = "lourd",
		squelette = {
			{ "Bassin", "Racine" },
			{ "Poitrine", "Bassin" },
			{ "HancheG", "Bassin" },
			{ "HancheD", "Bassin" },
			{ "Tete", "Poitrine" },
			{ "EpauleG", "Poitrine" },
			{ "EpauleD", "Poitrine" },
			{ "GenouG", "HancheG" },
			{ "GenouD", "HancheD" },
			{ "Rotor", "Poitrine" },
			{ "CoudeG", "EpauleG" },
			{ "CoudeD", "EpauleD" },
			{ "PiedG", "GenouG" },
			{ "PiedD", "GenouD" },
			{ "PoingG", "CoudeG" },
			{ "PoingD", "CoudeD" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0, 2.8376 },
			Poitrine = { 0, 0, 3.4693 },
			HancheG = { 0.9476, 0, 2.7586 },
			HancheD = { -0.9476, 0, 2.7586 },
			Tete = { 0, -0.5527, 6.7858 },
			EpauleG = { 2.1715, 0, 6.1541 },
			EpauleD = { -2.1715, 0, 6.1541 },
			GenouG = { 1.145, -0.0395, 1.6531 },
			GenouD = { -1.145, -0.0395, 1.6531 },
			Rotor = { 0, 1.7372, 5.9172 },
			CoudeG = { 3.0796, 0, 4.6538 },
			CoudeD = { -3.1191, 0.1579, 4.8117 },
			PiedG = { 1.1845, 0.079, 0.7056 },
			PiedD = { -1.1845, 0.079, 0.7056 },
			PoingG = { 3.3165, -0.4738, 3.1535 },
			PoingD = { -3.4349, -1.4213, 4.6143 },
		},
		parties = {
			Bassin = {
				peau = { 0, -0.4207, 2.6402 },
			},
			CoudeD = {
				peau = { -3.2421, -0.5324, 4.7498 },
			},
			CoudeG = {
				peau = { 3.1619, -0.2051, 3.993 },
			},
			EpauleD = {
				peau = { -2.5289, 0, 5.7931 },
			},
			EpauleG = {
				peau = { 2.5101, 0, 5.7257 },
			},
			GenouD = {
				peau = { -1.1766, 0.003, 1.2109 },
			},
			GenouG = {
				peau = { 1.1766, 0.003, 1.2109 },
			},
			HancheD = {
				peau = { -1.0475, -0.0534, 2.2704 },
			},
			HancheG = {
				peau = { 1.0475, -0.0534, 2.2704 },
			},
			PiedD = {
				peau = { -1.2634, -0.2369, 0.3961 },
			},
			PiedG = {
				peau = { 1.2634, -0.2369, 0.3961 },
			},
			PoingD = {
				lueur = { -3.2043, -1.625, 2.3078 },
				peau = { -4.0084, -1.8083, 6.3695 },
			},
			PoingG = {
				peau = { 3.5992, -0.6712, 2.2059 },
			},
			Poitrine = {
				lueur = { 0.0789, -0.4141, 5.1699 },
				peau = { 0, -0.1184, 5.1868 },
			},
			Rotor = {
				lueur = { -0.5044, 2.2702, 6.4353 },
				peau = { 0.3035, 2.1123, 5.9172 },
			},
			Tete = {
				lueur = { 0.0552, -1.7546, 7.1465 },
				peau = { 0, -0.7502, 7.9687 },
			},
		},
	},
	momie_archiviste = {
		morphotype = "Bipede",
		hauteur = 5.5,
		style = "tentacule",
		allure = "boiteux",
		squelette = {
			{ "Bassin", "Racine" },
			{ "Poitrine", "Bassin" },
			{ "HancheG", "Bassin" },
			{ "HancheD", "Bassin" },
			{ "Cou", "Poitrine" },
			{ "EpauleG", "Poitrine" },
			{ "EpauleD", "Poitrine" },
			{ "GenouG", "HancheG" },
			{ "GenouD", "HancheD" },
			{ "Tete", "Cou" },
			{ "CoudeG", "EpauleG" },
			{ "CoudeD", "EpauleD" },
			{ "PiedG", "GenouG" },
			{ "PiedD", "GenouD" },
			{ "MainG", "CoudeG" },
			{ "MainD", "CoudeD" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0.0364, 0.5974, 2.043 },
			Poitrine = { 0.0364, 0.5543, 2.6072 },
			HancheG = { 0.4057, 0.5974, 2.043 },
			HancheD = { -0.3329, 0.5974, 2.043 },
			Cou = { 0.0364, -0.4367, 3.6535 },
			EpauleG = { 0.9084, -0.0007, 3.6843 },
			EpauleD = { -0.8355, -0.0007, 3.6843 },
			GenouG = { 0.4673, 0.3922, 1.1402 },
			GenouD = { -0.3944, 0.3922, 1.1402 },
			Tete = { 0.0364, -0.7496, 3.91 },
			CoudeG = { 1.2674, 0.0957, 2.9662 },
			CoudeD = { -1.2459, 0.1901, 2.8636 },
			PiedG = { 0.4878, 0.5461, 0.3196 },
			PiedD = { -0.4149, 0.5461, 0.3196 },
			MainG = { 1.0623, -0.6388, 2.761 },
			MainD = { -1.1946, -0.3772, 2.402 },
		},
		parties = {
			Bassin = {
				peau = { 0.0364, 0.5158, 1.8931 },
			},
			Cou = {
				peau = { 0.0364, -0.5526, 3.8074 },
			},
			CoudeD = {
				peau = { -1.2216, -0.039, 2.432 },
			},
			CoudeG = {
				peau = { 1.178, -0.2308, 2.6086 },
			},
			EpauleD = {
				peau = { -0.9474, 0.0265, 3.3313 },
			},
			EpauleG = {
				peau = { 1.0048, 0.0088, 3.3776 },
			},
			GenouD = {
				peau = { -0.3855, 0.4634, 0.7765 },
			},
			GenouG = {
				peau = { 0.4864, 0.4641, 0.7744 },
			},
			HancheD = {
				peau = { -0.3321, 0.5304, 1.6494 },
			},
			HancheG = {
				peau = { 0.4373, 0.5278, 1.6472 },
			},
			MainD = {
				peau = { -1.2109, -0.6297, 2.2589 },
			},
			MainG = {
				lueur_oeil = { 0.9956, -1.4637, 3.2842 },
				peau = { 0.9802, -1.1256, 3.2945 },
			},
			PiedD = {
				peau = { -0.4149, 0.3848, 0.2898 },
			},
			PiedG = {
				peau = { 0.4878, 0.3848, 0.2898 },
			},
			Poitrine = {
				lueur_oeil = { 0.0364, -0.7731, 3.3252 },
				peau = { 0.0184, 0.7463, 3.5978 },
			},
			Tete = {
				lueur_oeil = { 0.3749, -1.8886, 4.546 },
				lueur_reflet = { 0.4409, -2.0111, 4.6178 },
				peau = { 0.0032, -1.1005, 4.4178 },
			},
		},
	},
	montagne_eveillee = {
		morphotype = "Quadrupede",
		hauteur = 11.5,
		style = "morsure",
		allure = "lourd",
		squelette = {
			{ "Bassin", "Racine" },
			{ "Colonne", "Bassin" },
			{ "Queue1", "Bassin" },
			{ "HancheArG", "Bassin" },
			{ "HancheArD", "Bassin" },
			{ "Poitrine", "Colonne" },
			{ "Queue2", "Queue1" },
			{ "GenouArG", "HancheArG" },
			{ "GenouArD", "HancheArD" },
			{ "Cou", "Poitrine" },
			{ "EpauleAvG", "Poitrine" },
			{ "PatteArG", "GenouArG" },
			{ "EpauleAvD", "Poitrine" },
			{ "PatteArD", "GenouArD" },
			{ "Tete", "Cou" },
			{ "CoudeAvG", "EpauleAvG" },
			{ "CoudeAvD", "EpauleAvD" },
			{ "Machoire", "Tete" },
			{ "PatteAvG", "CoudeAvG" },
			{ "PatteAvD", "CoudeAvD" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 1.12, 4.9891 },
			Colonne = { 0, -0.8756, 5.3882 },
			Queue1 = { 0, 2.9161, 4.3904 },
			HancheArG = { 2.7939, 1.6189, 4.6897 },
			HancheArD = { -2.7939, 1.6189, 4.6897 },
			Poitrine = { 0, -3.0708, 5.3882 },
			Queue2 = { 0, 5.3108, 2.9934 },
			GenouArG = { 3.8915, 1.3196, 2.6941 },
			GenouArD = { -3.8915, 1.3196, 2.6941 },
			Cou = { 0, -4.9667, 5.3882 },
			EpauleAvG = { 3.193, -3.6695, 5.1886 },
			PatteArG = { 3.9913, 1.7187, 0.9978 },
			EpauleAvD = { -3.193, -3.6695, 5.1886 },
			PatteArD = { -3.9913, 1.7187, 0.9978 },
			Tete = { 0, -6.5632, 5.2884 },
			CoudeAvG = { 4.2906, -3.8691, 2.8937 },
			CoudeAvD = { -4.2906, -3.8691, 2.8937 },
			Machoire = { 0, -6.5632, 4.9392 },
			PatteAvG = { 4.3904, -3.9689, 1.0976 },
			PatteAvD = { -4.3904, -3.9689, 1.0976 },
		},
		parties = {
			Bassin = {
				peau = { 0, 2.2191, 5.5487 },
			},
			Colonne = {
				lueur_lave = { -0.0276, -1.2793, 7.398 },
				lueur_or = { -0.0649, -0.9934, 11.0163 },
				peau = { -0.029, -1.0045, 7.1567 },
			},
			Cou = {
				lueur_lave = { 0.0072, -5.2352, 5.5578 },
				peau = { 0, -5.4719, 5.9842 },
			},
			CoudeAvD = {
				lueur_lave = { -4.3222, -4.2207, 2.4267 },
				peau = { -4.4435, -4.0841, 1.8967 },
			},
			CoudeAvG = {
				lueur_lave = { 4.3222, -4.2207, 2.4267 },
				peau = { 4.4435, -4.0841, 1.8967 },
			},
			EpauleAvD = {
				peau = { -3.4964, -3.7458, 4.3786 },
			},
			EpauleAvG = {
				peau = { 3.4964, -3.7458, 4.3786 },
			},
			GenouArD = {
				lueur_lave = { -3.9231, -1.6144, 2.2282 },
				peau = { -3.9832, 1.4141, 1.779 },
			},
			GenouArG = {
				lueur_lave = { 3.9231, -1.6144, 2.2282 },
				peau = { 3.9832, 1.4141, 1.779 },
			},
			HancheArD = {
				peau = { -3.0796, 1.6, 4.0396 },
			},
			HancheArG = {
				peau = { 3.0796, 1.6, 4.0396 },
			},
			Machoire = {
				lueur_bouche = { 0, -8.002, 4.1569 },
				peau = { 0, -8.0675, 3.9299 },
			},
			PatteArD = {
				peau = { -3.9913, 0.671, 0.6486 },
			},
			PatteArG = {
				peau = { 3.9913, 0.671, 0.6486 },
			},
			PatteAvD = {
				peau = { -4.3904, -5.0166, 0.6486 },
			},
			PatteAvG = {
				peau = { 4.3904, -5.0166, 0.6486 },
			},
			Poitrine = {
				lueur_lave = { 0, -3.5443, 5.5199 },
				peau = { 0, -3.1884, 6.6954 },
			},
			Queue1 = {
				peau = { 0, 3.9629, 4.2289 },
			},
			Queue2 = {
				lueur_lave = { 0.7422, 8.1652, 2.4158 },
				peau = { 0.6985, 7.5559, 2.7715 },
			},
			Tete = {
				lueur_bouche = { 0, -7.8808, 5.3073 },
				lueur_lave = { 0, -10.3549, 5.7374 },
				lueur_or = { 0, -7.4463, 5.7225 },
				peau = { 0, -7.9164, 7.0146 },
			},
		},
	},
	morse_brise_banquise = {
		morphotype = "Quadrupede",
		hauteur = 4.5,
		style = "corne",
		allure = "lourd",
		squelette = {
			{ "Bassin", "Racine" },
			{ "Colonne", "Bassin" },
			{ "Queue1", "Bassin" },
			{ "HancheArG", "Bassin" },
			{ "HancheArD", "Bassin" },
			{ "Poitrine", "Colonne" },
			{ "Queue2", "Queue1" },
			{ "GenouArG", "HancheArG" },
			{ "GenouArD", "HancheArD" },
			{ "Cou", "Poitrine" },
			{ "EpauleAvG", "Poitrine" },
			{ "PatteArG", "GenouArG" },
			{ "EpauleAvD", "Poitrine" },
			{ "PatteArD", "GenouArD" },
			{ "Tete", "Cou" },
			{ "CoudeAvG", "EpauleAvG" },
			{ "CoudeAvD", "EpauleAvD" },
			{ "Machoire", "Tete" },
			{ "PatteAvG", "CoudeAvG" },
			{ "PatteAvD", "CoudeAvD" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.7786, 0.8588 },
			Colonne = { 0, 0.2184, 1.3256 },
			Queue1 = { 0, 1.6189, 0.5787 },
			HancheArG = { 0.7936, 1.1521, 0.672 },
			HancheArD = { -0.7936, 1.1521, 0.672 },
			Poitrine = { 0, -0.4351, 1.8858 },
			Queue2 = { 0, 2.0857, 0.3919 },
			GenouArG = { 1.0737, 1.2921, 0.4386 },
			GenouArD = { -1.0737, 1.2921, 0.4386 },
			Cou = { 0, -0.8086, 2.6327 },
			EpauleAvG = { 1.027, -0.7152, 1.6991 },
			PatteArG = { 1.2604, 1.4321, 0.2052 },
			EpauleAvD = { -1.027, -0.7152, 1.6991 },
			PatteArD = { -1.2604, 1.4321, 0.2052 },
			Tete = { 0, -1.0887, 3.0995 },
			CoudeAvG = { 1.4472, -0.902, 0.9055 },
			CoudeAvD = { -1.4472, -0.902, 0.9055 },
			Machoire = { 0, -1.5555, 2.7261 },
			PatteAvG = { 1.6339, -1.1354, 0.3453 },
			PatteAvD = { -1.6339, -1.1354, 0.3453 },
		},
		parties = {
			Bassin = {
				peau = { 0, 0.9173, 1.0748 },
			},
			Colonne = {
				peau = { 0, -0.0034, 1.5941 },
			},
			Cou = {
				peau = { 0, -0.8623, 2.6476 },
			},
			CoudeAvD = {
				peau = { -1.5549, -0.9766, 0.6917 },
			},
			CoudeAvG = {
				peau = { 1.5549, -0.9766, 0.6917 },
			},
			EpauleAvD = {
				peau = { -1.1685, -0.7477, 1.455 },
			},
			EpauleAvG = {
				peau = { 1.1685, -0.7477, 1.455 },
			},
			GenouArD = {
				peau = { -1.1433, 1.3313, 0.3859 },
			},
			GenouArG = {
				peau = { 1.1433, 1.3313, 0.3859 },
			},
			HancheArD = {
				peau = { -0.8382, 1.1317, 0.6584 },
			},
			HancheArG = {
				peau = { 0.8382, 1.1317, 0.6584 },
			},
			Machoire = {
				peau = { 0, -1.7381, 2.6704 },
			},
			PatteArD = {
				peau = { -1.5969, 1.7648, 0.2038 },
			},
			PatteArG = {
				peau = { 1.5969, 1.7648, 0.2038 },
			},
			PatteAvD = {
				peau = { -1.9474, -1.5531, 0.2961 },
			},
			PatteAvG = {
				peau = { 1.9474, -1.5531, 0.2961 },
			},
			Poitrine = {
				lueur = { 0, -2.1904, 1.7737 },
				peau = { 0, -0.8418, 2.2764 },
			},
			Queue1 = {
				peau = { 0, 1.7964, 0.5395 },
			},
			Queue2 = {
				peau = { 0, 2.3117, 0.2457 },
			},
			Tete = {
				lueur = { 0, -2.4325, 1.862 },
				peau = { 0, -1.5383, 2.4833 },
			},
		},
	},
	murene_des_epaves = {
		morphotype = "Serpentiforme",
		hauteur = 6,
		style = "morsure",
		allure = "glissant",
		squelette = {
			{ "Tete", "Racine" },
			{ "Canon", "Racine" },
			{ "S1", "Tete" },
			{ "Machoire", "Tete" },
			{ "S2", "S1" },
			{ "S3", "S2" },
			{ "S4", "S3" },
			{ "S5", "S4" },
			{ "S6", "S5" },
			{ "S7", "S6" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Tete = { -0.8372, -0.3868, 4.4662 },
			Canon = { -0.4763, 1.0568, 1.0827 },
			S1 = { -0.8372, 0.0192, 4.1053 },
			Machoire = { -0.8372, -0.3868, 4.3489 },
			S2 = { -0.8372, -0.0259, 3.4286 },
			S3 = { -0.8372, -0.6575, 2.7519 },
			S4 = { -0.8372, -0.7026, 1.8947 },
			S5 = { -1.0628, 0.2448, 1.3082 },
			S6 = { 0.6064, 2.4553, 1.0827 },
			S7 = { 1.4636, 1.9591, 0.9022 },
		},
		parties = {
			Canon = {
				peau = { 0, 1.2411, 1.3547 },
			},
			Machoire = {
				peau = { -0.8372, -0.9994, 3.8618 },
			},
			S1 = {
				peau = { -0.8215, 0.1392, 4.3721 },
			},
			S2 = {
				peau = { -0.826, -0.0347, 3.0867 },
			},
			S3 = {
				peau = { -0.8257, -0.5475, 2.4605 },
			},
			S4 = {
				peau = { -0.9345, -0.4825, 1.677 },
			},
			S5 = {
				peau = { -0.8312, 0.4578, 1.3486 },
			},
			Tete = {
				lueur = { -0.8372, -1.2814, 4.9646 },
				peau = { -0.8372, -1.2388, 4.9254 },
			},
		},
	},
	omega_9 = {
		morphotype = "Bipede",
		hauteur = 15,
		style = "coup_poing",
		allure = "lourd",
		squelette = {
			{ "Bassin", "Racine" },
			{ "Poitrine", "Bassin" },
			{ "HancheG", "Bassin" },
			{ "HancheD", "Bassin" },
			{ "Cou", "Poitrine" },
			{ "EpauleG", "Poitrine" },
			{ "EpauleD", "Poitrine" },
			{ "GenouG", "HancheG" },
			{ "GenouD", "HancheD" },
			{ "Noyau", "Poitrine" },
			{ "LamesG", "Poitrine" },
			{ "LamesD", "Poitrine" },
			{ "Tete", "Cou" },
			{ "CoudeG", "EpauleG" },
			{ "CoudeD", "EpauleD" },
			{ "PiedG", "GenouG" },
			{ "PiedD", "GenouD" },
			{ "MainG", "CoudeG" },
			{ "MainD", "CoudeD" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, -0.3357, 5.9054 },
			Poitrine = { 0, -0.3357, 7.0064 },
			HancheG = { 1.2511, -0.3357, 5.7553 },
			HancheD = { -1.2511, -0.3357, 5.7553 },
			Cou = { 0, -0.3357, 10.4095 },
			EpauleG = { 3.253, -0.2856, 9.5087 },
			EpauleD = { -3.253, -0.2856, 9.5087 },
			GenouG = { 1.8016, -0.3357, 3.4532 },
			GenouD = { -1.8016, -0.3357, 3.4532 },
			Noyau = { 0, -2.3375, 8.9582 },
			LamesG = { 4.5041, 1.466, 9.5087 },
			LamesD = { -4.5041, 1.466, 9.5087 },
			Tete = { 0, -0.3357, 10.91 },
			CoudeG = { 4.2038, -0.2356, 7.5069 },
			CoudeD = { -4.2038, -0.2356, 7.5069 },
			PiedG = { 2.0519, -0.3357, 1.0009 },
			PiedD = { -2.0519, -0.3357, 1.0009 },
			MainG = { 4.6543, -0.686, 5.5551 },
			MainD = { -4.6543, -0.686, 5.5551 },
		},
		parties = {
			Bassin = {
				peau = { 0, -0.5058, 5.6852 },
			},
			Cou = {
				peau = { 0, -0.3357, 10.4596 },
			},
			CoudeD = {
				peau = { -4.6233, -0.6312, 6.6677 },
			},
			CoudeG = {
				peau = { 4.6233, -0.6312, 6.6677 },
			},
			EpauleD = {
				peau = { -4.1881, -0.2356, 9.6879 },
			},
			EpauleG = {
				peau = { 4.1881, -0.2356, 9.6879 },
			},
			GenouD = {
				lueur_cyan = { -2.202, 1.2358, 1.25 },
				peau = { -2.0711, -0.0873, 2.5023 },
			},
			GenouG = {
				lueur_cyan = { 2.202, 1.2358, 1.25 },
				peau = { 2.0711, -0.0873, 2.5023 },
			},
			HancheD = {
				peau = { -1.6465, -0.4908, 5.0349 },
			},
			HancheG = {
				peau = { 1.6465, -0.4908, 5.0349 },
			},
			LamesD = {
				lueur_rouge = { -6.387, 1.5608, 9.9193 },
				peau = { -5.9982, 1.5661, 9.8442 },
			},
			LamesG = {
				lueur_rouge = { 6.387, 1.5608, 9.9193 },
				peau = { 5.9982, 1.5661, 9.8442 },
			},
			MainD = {
				peau = { -4.6257, -0.9298, 4.6055 },
			},
			MainG = {
				peau = { 4.6257, -0.9298, 4.6055 },
			},
			Noyau = {
				lueur_cyan = { 0.0039, -2.5049, 8.9621 },
				lueur_rouge = { 0, -2.3875, 8.9582 },
				peau = { 0, -2.3975, 8.9582 },
			},
			PiedD = {
				peau = { -2.1219, -0.5358, 0.7045 },
			},
			PiedG = {
				peau = { 2.1219, -0.5358, 0.7045 },
			},
			Poitrine = {
				lueur_cyan = { -1.106, -0.3295, 10.9897 },
				peau = { -1.1219, 0, 10.6657 },
			},
			Tete = {
				lueur_rouge = { 0, -0.9312, 12.3175 },
				peau = { 0, -0.5306, 12.5365 },
			},
		},
	},
	ours_glacerune = {
		morphotype = "BipedeBestial",
		hauteur = 7,
		style = "griffes",
		allure = "lourd",
		squelette = {
			{ "Bassin", "Racine" },
			{ "Poitrine", "Bassin" },
			{ "HancheG", "Bassin" },
			{ "HancheD", "Bassin" },
			{ "Cou", "Poitrine" },
			{ "EpauleG", "Poitrine" },
			{ "EpauleD", "Poitrine" },
			{ "GenouG", "HancheG" },
			{ "GenouD", "HancheD" },
			{ "Tete", "Cou" },
			{ "CoudeG", "EpauleG" },
			{ "CoudeD", "EpauleD" },
			{ "PiedG", "GenouG" },
			{ "PiedD", "GenouD" },
			{ "Machoire", "Tete" },
			{ "MainG", "CoudeG" },
			{ "MainD", "CoudeD" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.4713, 2.204 },
			Poitrine = { 0, 0.3759, 3.445 },
			HancheG = { 0.8114, 0.4713, 2.204 },
			HancheD = { -0.8114, 0.4713, 2.204 },
			Cou = { 0, -0.1014, 4.7814 },
			EpauleG = { 1.6705, 0.3281, 4.3996 },
			EpauleD = { -1.6705, 0.3281, 4.3996 },
			GenouG = { 1.0501, 0.1372, 1.2971 },
			GenouD = { -1.0501, 0.1372, 1.2971 },
			Tete = { 0, -0.3878, 5.3542 },
			CoudeG = { 2.3388, 0.3281, 3.2063 },
			CoudeD = { -2.3388, 0.3281, 3.2063 },
			PiedG = { 1.0501, 0.4236, 0.5335 },
			PiedD = { -1.0501, 0.4236, 0.5335 },
			Machoire = { 0, -0.6742, 5.2587 },
			MainG = { 2.4342, -0.2446, 1.9654 },
			MainD = { -2.4342, -0.2446, 1.9654 },
		},
		parties = {
			Bassin = {
				peau = { 0, 0.5708, 2.2981 },
			},
			Cou = {
				peau = { 0, -0.0575, 5.0032 },
			},
			CoudeD = {
				lueur = { -2.5803, -0.2228, 2.782 },
				peau = { -2.4247, -0.0151, 2.7343 },
			},
			CoudeG = {
				lueur = { 2.5846, -0.1871, 2.781 },
				peau = { 2.4247, -0.0151, 2.7343 },
			},
			EpauleD = {
				lueur = { -1.766, -0.5921, 5.1071 },
				peau = { -2.1355, 0.2804, 4.582 },
			},
			EpauleG = {
				lueur = { 1.766, -0.6178, 5.1299 },
				peau = { 2.1355, 0.2804, 4.5837 },
			},
			GenouD = {
				peau = { -1.0196, 0.2355, 0.983 },
			},
			GenouG = {
				peau = { 1.0754, 0.2301, 0.9901 },
			},
			HancheD = {
				peau = { -1.0785, 0.3259, 1.7951 },
			},
			HancheG = {
				peau = { 1.0986, 0.3086, 1.8056 },
			},
			Machoire = {
				peau = { 0, -1.1641, 5.0146 },
			},
			MainD = {
				peau = { -2.472, -0.5649, 1.5964 },
			},
			MainG = {
				peau = { 2.4819, -0.5649, 1.5964 },
			},
			PiedD = {
				peau = { -1.0501, 0.0046, 0.3831 },
			},
			PiedG = {
				peau = { 1.0501, 0.0046, 0.3831 },
			},
			Poitrine = {
				lueur = { 0, -1.3997, 3.3929 },
				peau = { 0, 0.5441, 4.0092 },
			},
			Tete = {
				lueur = { 0, -1.3093, 6.0231 },
				peau = { 0, -1.0203, 5.973 },
			},
		},
	},
	parasite_orbital = {
		morphotype = "Bipede",
		hauteur = 9,
		style = "griffes",
		allure = "glissant",
		squelette = {
			{ "Bassin", "Racine" },
			{ "Poitrine", "Bassin" },
			{ "HancheG", "Bassin" },
			{ "HancheD", "Bassin" },
			{ "Cable", "Bassin" },
			{ "Cou", "Poitrine" },
			{ "EpauleG", "Poitrine" },
			{ "EpauleD", "Poitrine" },
			{ "GenouG", "HancheG" },
			{ "GenouD", "HancheD" },
			{ "PattesHautG", "Poitrine" },
			{ "PattesHautD", "Poitrine" },
			{ "PattesBasG", "Poitrine" },
			{ "PattesBasD", "Poitrine" },
			{ "Tete", "Cou" },
			{ "CoudeG", "EpauleG" },
			{ "CoudeD", "EpauleD" },
			{ "PiedG", "GenouG" },
			{ "PiedD", "GenouD" },
			{ "MainG", "CoudeG" },
			{ "MainD", "CoudeD" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, -0.2896, 3.4334 },
			Poitrine = { 0, -0.2896, 4.1361 },
			HancheG = { 0.7027, -0.2896, 3.1824 },
			HancheD = { -0.7027, -0.2896, 3.1824 },
			Cable = { 0.3012, 1.3166, 3.8851 },
			Cou = { 0, -0.2896, 5.7423 },
			EpauleG = { 1.4557, -0.2896, 5.1902 },
			EpauleD = { -1.4557, -0.2896, 5.1902 },
			GenouG = { 0.9537, -0.39, 1.9275 },
			GenouD = { -0.9537, -0.39, 1.9275 },
			PattesHautG = { 0.9035, 1.417, 5.8427 },
			PattesHautD = { -0.9035, 1.417, 5.8427 },
			PattesBasG = { 0.9035, 1.417, 4.638 },
			PattesBasD = { -0.9035, 1.417, 4.638 },
			Tete = { 0, -0.2896, 6.0435 },
			CoudeG = { 2.0078, -0.2896, 4.0357 },
			CoudeD = { -2.0078, -0.2896, 4.0357 },
			PiedG = { 1.0541, -0.2896, 0.773 },
			PiedD = { -1.0541, -0.2896, 0.773 },
			MainG = { 2.309, -0.5908, 2.9816 },
			MainD = { -2.309, -0.5908, 2.9816 },
		},
		parties = {
			Bassin = {
				peau = { -0.0035, -0.2971, 3.5761 },
			},
			Cable = {
				peau = { 1.2234, 1.8116, 2.5437 },
			},
			Cou = {
				peau = { 0, -0.2948, 5.8402 },
			},
			CoudeD = {
				lueur_vert = { -2.8445, -1.2768, 3.3946 },
				peau = { -2.6535, -0.7991, 3.5309 },
			},
			CoudeG = {
				peau = { 2.095, -0.3707, 3.582 },
			},
			EpauleD = {
				peau = { -2.0381, -0.3197, 4.8692 },
			},
			EpauleG = {
				peau = { 1.5709, -0.2896, 4.8198 },
			},
			GenouD = {
				peau = { -0.9676, -0.3837, 1.4098 },
			},
			GenouG = {
				peau = { 0.9676, -0.3837, 1.4098 },
			},
			HancheD = {
				peau = { -0.7518, -0.3957, 2.7365 },
			},
			HancheG = {
				peau = { 0.7518, -0.3957, 2.7365 },
			},
			MainD = {
				peau = { -2.9072, -1.4933, 1.8518 },
			},
			MainG = {
				peau = { 2.3069, -0.5954, 2.4778 },
			},
			PattesBasD = {
				peau = { -2.4756, 1.2956, 3.2543 },
			},
			PattesBasG = {
				peau = { 2.4756, 1.2956, 3.2543 },
			},
			PattesHautD = {
				peau = { -2.7137, 0.7713, 6.7688 },
			},
			PattesHautG = {
				peau = { 2.7137, 0.7713, 6.7688 },
			},
			PiedD = {
				peau = { -1.052, -0.518, 0.5014 },
			},
			PiedG = {
				peau = { 1.052, -0.518, 0.5014 },
			},
			Poitrine = {
				lueur_vert = { 0, 2.0997, 5.1902 },
				peau = { 0, 0.3504, 5.5758 },
			},
			Tete = {
				lueur_reflet = { -0.0803, -1.921, 7.3308 },
				lueur_vert = { 0, -1.7955, 7.2482 },
				peau = { 0, -0.4377, 7.3411 },
			},
		},
	},
	passeur_sans_rive = {
		morphotype = "Flottant",
		hauteur = 6.5,
		style = "lame",
		allure = "glissant",
		squelette = {
			{ "Corps", "Racine" },
			{ "Tete", "Corps" },
			{ "BrasG", "Corps" },
			{ "BrasD", "Corps" },
			{ "Ames", "BrasD" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Corps = { 0.0794, -0.1877, 1.5094 },
			Tete = { 0.0794, -0.3863, 4.7367 },
			BrasG = { 0.8739, -0.3863, 4.1905 },
			BrasD = { -0.715, -0.3863, 4.1905 },
			Ames = { -1.3604, -1.7765, 3.2471 },
		},
		parties = {
			Ames = {
				lueur = { -1.3241, -1.7954, 2.8842 },
			},
			BrasD = {
				peau = { -1.1458, -1.2477, 3.2815 },
			},
			BrasG = {
				lueur = { 1.4895, -1.5779, 5.9779 },
				peau = { 1.2252, -1.6763, 3.25 },
			},
			Corps = {
				lueur = { 0.0837, 2.702, 3.9919 },
				peau = { 0.0794, 0, 2.5167 },
			},
			Tete = {
				lueur = { 0.0794, -1.0516, 5.3821 },
				peau = { 0.0794, -0.4739, 5.0886 },
			},
		},
	},
	pegase_foudroye = {
		morphotype = "Quadrupede",
		hauteur = 6.5,
		style = "ecrasement",
		allure = "trot",
		squelette = {
			{ "Bassin", "Racine" },
			{ "Colonne", "Bassin" },
			{ "Queue1", "Bassin" },
			{ "HancheArG", "Bassin" },
			{ "HancheArD", "Bassin" },
			{ "Poitrine", "Colonne" },
			{ "Queue2", "Queue1" },
			{ "GenouArG", "HancheArG" },
			{ "GenouArD", "HancheArD" },
			{ "Cou", "Poitrine" },
			{ "EpauleAvG", "Poitrine" },
			{ "PatteArG", "GenouArG" },
			{ "EpauleAvD", "Poitrine" },
			{ "PatteArD", "GenouArD" },
			{ "AileG", "Poitrine" },
			{ "AileD", "Poitrine" },
			{ "Tete", "Cou" },
			{ "CoudeAvG", "EpauleAvG" },
			{ "CoudeAvD", "EpauleAvD" },
			{ "Machoire", "Tete" },
			{ "PatteAvG", "CoudeAvG" },
			{ "PatteAvD", "CoudeAvD" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.2828, 2.5118 },
			Colonne = { 0, -0.3566, 2.7859 },
			Queue1 = { 0, 0.8308, 2.7402 },
			HancheArG = { 0.6028, 0.4198, 2.4205 },
			HancheArD = { -0.6028, 0.4198, 2.4205 },
			Poitrine = { 0, -0.996, 3.1512 },
			Queue2 = { 0, 1.4702, 2.9229 },
			GenouArG = { 0.6942, 0.0544, 1.5528 },
			GenouArD = { -0.6942, 0.0544, 1.5528 },
			Cou = { 0, -1.407, 3.6536 },
			EpauleAvG = { 0.5298, -1.4527, 3.0142 },
			PatteArG = { 0.6942, 0.5111, 0.3836 },
			EpauleAvD = { -0.5298, -1.4527, 3.0142 },
			PatteArD = { -0.6942, 0.5111, 0.3836 },
			AileG = { 0.5937, -0.7676, 3.6536 },
			AileD = { -0.5937, -0.7676, 3.6536 },
			Tete = { 0, -1.9094, 4.7953 },
			CoudeAvG = { 0.6028, -2.2291, 2.5118 },
			CoudeAvD = { -0.6028, -2.2291, 2.5118 },
			Machoire = { 0, -2.2291, 4.6583 },
			PatteAvG = { 0.6028, -2.1103, 1.6624 },
			PatteAvD = { -0.6028, -2.1103, 1.6624 },
		},
		parties = {
			AileD = {
				peau = { -2.5584, -0.3993, 4.1523 },
			},
			AileG = {
				peau = { 2.5584, -0.3993, 4.1523 },
			},
			Bassin = {
				peau = { 0, 0.1642, 2.5602 },
			},
			Colonne = {
				peau = { 0, -0.592, 2.9566 },
			},
			Cou = {
				lueur_azur = { 0, -1.0914, 4.2739 },
				lueur_eclair = { 0, -1.0213, 4.5409 },
				peau = { 0, -1.5614, 4.1855 },
			},
			CoudeAvD = {
				peau = { -0.6028, -2.2013, 2.1017 },
			},
			CoudeAvG = {
				peau = { 0.6028, -2.2013, 2.1017 },
			},
			EpauleAvD = {
				peau = { -0.5396, -1.7149, 2.892 },
			},
			EpauleAvG = {
				peau = { 0.5396, -1.7149, 2.892 },
			},
			GenouArD = {
				peau = { -0.6942, 0.4202, 1.017 },
			},
			GenouArG = {
				peau = { 0.6942, 0.4202, 1.017 },
			},
			HancheArD = {
				peau = { -0.6211, 0.3683, 2.1823 },
			},
			HancheArG = {
				peau = { 0.6211, 0.3683, 2.1823 },
			},
			Machoire = {
				peau = { 0, -2.5671, 4.5938 },
			},
			PatteArD = {
				peau = { -0.7041, 0.5111, 0.3378 },
			},
			PatteArG = {
				peau = { 0.7041, 0.5111, 0.3378 },
			},
			PatteAvD = {
				peau = { -0.6128, -2.1801, 1.575 },
			},
			PatteAvG = {
				peau = { 0.6128, -2.1801, 1.575 },
			},
			Poitrine = {
				peau = { 0, -1.1018, 3.2442 },
			},
			Queue1 = {
				lueur_eclair = { 0, 1.7587, 2.9644 },
				peau = { 0, 1.1326, 2.8231 },
			},
			Queue2 = {
				lueur_azur = { 0, 2.0725, 2.8445 },
				lueur_eclair = { 0, 2.6467, 2.7757 },
			},
			Tete = {
				lueur_azur = { 0, -2.1973, 5.5691 },
				lueur_eclair = { 0, -2.0922, 6.0026 },
				peau = { 0, -2.5386, 5.2261 },
			},
		},
	},
	phalene_astrale = {
		morphotype = "Volant",
		hauteur = 9,
		style = "griffes",
		allure = "glissant",
		squelette = {
			{ "Corps", "Racine" },
			{ "Tete", "Corps" },
			{ "AileG", "Corps" },
			{ "AileD", "Corps" },
			{ "SerreG", "Corps" },
			{ "SerreD", "Corps" },
			{ "Anneaux", "Corps" },
			{ "BoutAileG", "AileG" },
			{ "BoutAileD", "AileD" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Corps = { 0, 0.094, 4.0439 },
			Tete = { 0, -0.094, 5.2665 },
			AileG = { 0.5172, 0.6583, 4.7962 },
			AileD = { -0.5172, 0.6583, 4.7962 },
			SerreG = { 0.5831, -0.3762, 4.4201 },
			SerreD = { -0.5831, -0.3762, 4.4201 },
			Anneaux = { 0, 0.094, 3.3856 },
			BoutAileG = { 0.5643, 0.7994, 3.9498 },
			BoutAileD = { -0.5643, 0.7994, 3.9498 },
		},
		parties = {
			AileD = {
				lueur_cyan = { -3.007, 0.8464, 6.3501 },
				lueur_etoile = { -3.0094, 0.679, 6.2022 },
				peau = { -2.7583, 0.6662, 6.2338 },
			},
			AileG = {
				lueur_cyan = { 3.007, 0.8464, 6.3501 },
				lueur_etoile = { 3.0094, 0.679, 6.2022 },
				peau = { 2.7583, 0.6662, 6.2338 },
			},
			Anneaux = {
				lueur_cyan = { 0.0001, 0, 3.1603 },
				lueur_etoile = { -0.1353, 0, 3.1179 },
			},
			BoutAileD = {
				lueur_cyan = { -1.7916, 1.0063, 2.4508 },
				lueur_etoile = { -1.989, 0.837, 2.4263 },
				peau = { -2.0213, 0.8652, 2.4263 },
			},
			BoutAileG = {
				lueur_cyan = { 1.7916, 1.0063, 2.4508 },
				lueur_etoile = { 1.989, 0.837, 2.4263 },
				peau = { 2.0213, 0.8652, 2.4263 },
			},
			Corps = {
				lueur_blanc = { 0, -2.0196, 3.7524 },
				lueur_cyan = { 0, -1.5517, 3.7147 },
				lueur_etoile = { 0.0564, -0.0828, 2.9248 },
				peau = { -0.025, -0.0938, 2.8916 },
			},
			SerreD = {
				peau = { -0.8586, -1.0129, 2.8869 },
			},
			SerreG = {
				peau = { 0.8586, -1.0129, 2.8869 },
			},
			Tete = {
				lueur_blanc = { 0, -1.1325, 6.2877 },
				lueur_cyan = { 0, -0.9553, 6.1419 },
				lueur_etoile = { 0, -0.2069, 8.6427 },
				peau = { 0, -0.3961, 6.7756 },
			},
		},
	},
	pharaon_scarabee = {
		morphotype = "Flottant",
		hauteur = 9,
		style = "lame",
		allure = "glissant",
		squelette = {
			{ "Corps", "Racine" },
			{ "Tete", "Corps" },
			{ "BrasG", "Corps" },
			{ "BrasD", "Corps" },
			{ "AileG", "Corps" },
			{ "AileD", "Corps" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Corps = { 0, 0.1508, 3.3882 },
			Tete = { 0, 0.1508, 5.6021 },
			BrasG = { 0.9626, 0.1508, 5.0727 },
			BrasD = { -0.9626, 0.1508, 5.0727 },
			AileG = { 0.5294, 0.5359, 5.0246 },
			AileD = { -0.5294, 0.5359, 5.0246 },
		},
		parties = {
			AileD = {
				peau = { -2.5811, 0.6788, 5.9301 },
			},
			AileG = {
				peau = { 2.5811, 0.6788, 5.9301 },
			},
			BrasD = {
				peau = { -2.0084, -0.2173, 4.1729 },
			},
			BrasG = {
				peau = { 2.0703, -0.2078, 4.2167 },
			},
			Corps = {
				lueur = { 0, -0.7347, 4.1885 },
				peau = { 0, 0.0701, 4.5 },
			},
			Tete = {
				lueur = { 0, -0.6029, 7.0035 },
				peau = { 0, -0.0499, 6.2015 },
			},
		},
	},
	phenix_cendre = {
		morphotype = "Volant",
		hauteur = 9,
		style = "bec",
		allure = "standard",
		squelette = {
			{ "Corps", "Racine" },
			{ "Tete", "Corps" },
			{ "AileG", "Corps" },
			{ "AileD", "Corps" },
			{ "SerreG", "Corps" },
			{ "SerreD", "Corps" },
			{ "BoutAileG", "AileG" },
			{ "BoutAileD", "AileD" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Corps = { 0, -0.6915, 4.0716 },
			Tete = { 0, -2.133, 5.6623 },
			AileG = { 0.7953, -0.7909, 4.867 },
			AileD = { -0.7953, -0.7909, 4.867 },
			SerreG = { 0.5468, -0.7909, 3.1769 },
			SerreD = { -0.5468, -0.7909, 3.1769 },
			BoutAileG = { 3.5789, -0.4927, 6.1594 },
			BoutAileD = { -3.5789, -0.4927, 6.1594 },
		},
		parties = {
			AileD = {
				peau = { -2.6412, -0.6227, 4.4573 },
			},
			AileG = {
				peau = { 2.6412, -0.6227, 4.4573 },
			},
			BoutAileD = {
				peau = { -5.3475, -0.3442, 6.381 },
			},
			BoutAileG = {
				peau = { 5.3475, -0.3442, 6.381 },
			},
			Corps = {
				lueur_creme = { 0, 0.6481, 2.7505 },
				lueur_or = { 0, 0.85, 3.2299 },
				peau = { 0, 0.8998, 2.9592 },
			},
			SerreD = {
				peau = { -0.6222, -0.92, 2.8839 },
			},
			SerreG = {
				peau = { 0.6222, -0.92, 2.8839 },
			},
			Tete = {
				lueur_creme = { 0, -2.9538, 7.0634 },
				lueur_or = { 0, -2.5358, 7.3828 },
				peau = { 0, -2.7185, 6.8328 },
			},
		},
	},
	poisson_globe = {
		morphotype = "Flottant",
		hauteur = 4,
		style = "morsure",
		allure = "glissant",
		squelette = { { "Corps", "Racine" }, { "Tete", "Corps" }, { "BrasG", "Corps" }, { "BrasD", "Corps" } },
		pivots = {
			Racine = { 0, 0, 0 },
			Corps = { 0, -0.5028, 1.6396 },
			Tete = { 0, -1.312, 1.7552 },
			BrasG = { 1.5258, -0.6184, 1.3507 },
			BrasD = { -1.5258, -0.6184, 1.3507 },
		},
		parties = {
			BrasD = {
				peau = { -2.0517, -0.5028, 1.4429 },
			},
			BrasG = {
				peau = { 2.0517, -0.5028, 1.4429 },
			},
			Corps = {
				peau = { 0, 0.2259, 2 },
			},
			Tete = {
				peau = { 0, -2.0864, 1.9556 },
			},
		},
	},
	raie_des_dunes = {
		morphotype = "Volant",
		hauteur = 4,
		style = "piqure",
		allure = "glissant",
		squelette = {
			{ "Corps", "Racine" },
			{ "Tete", "Corps" },
			{ "AileG", "Corps" },
			{ "AileD", "Corps" },
			{ "SerreG", "Corps" },
			{ "SerreD", "Corps" },
			{ "Queue1", "Corps" },
			{ "BoutAileG", "AileG" },
			{ "BoutAileD", "AileD" },
			{ "Queue2", "Queue1" },
			{ "Machoire", "Tete" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Corps = { 0, -1.273, 1.1548 },
			Tete = { 0, -2.2157, 1.2138 },
			AileG = { 1.5909, -1.3908, 1.1548 },
			AileD = { -1.5909, -1.3908, 1.1548 },
			SerreG = { 0.766, 0.3768, 0.9192 },
			SerreD = { -0.766, 0.3768, 0.9192 },
			Queue1 = { 0, 0.7303, 1.1548 },
			BoutAileG = { 3.7709, -1.0373, 1.2138 },
			BoutAileD = { -3.7709, -1.0373, 1.2138 },
			Queue2 = { 0, 2.4979, 1.6851 },
			Machoire = { 0, -2.2157, 1.0959 },
		},
		parties = {
			AileD = {
				peau = { -2.5696, -1.2514, 1.321 },
			},
			AileG = {
				peau = { 2.5696, -1.2514, 1.321 },
			},
			BoutAileD = {
				peau = { -5.2439, -1.1139, 2.1842 },
			},
			BoutAileG = {
				peau = { 5.2439, -1.1139, 2.1842 },
			},
			Corps = {
				lueur = { 0, -0.7645, 2.7483 },
				peau = { 0, -0.7376, 1.8408 },
			},
			Machoire = {
				peau = { 0, -2.896, 0.7362 },
			},
			Queue1 = {
				peau = { 0, 1.7099, 1.3186 },
			},
			Queue2 = {
				lueur = { 0, 4.0446, 3.3445 },
				peau = { 0, 3.491, 2.7544 },
			},
			SerreD = {
				peau = { -0.9722, 0.7303, 0.865 },
			},
			SerreG = {
				peau = { 0.9722, 0.7303, 0.865 },
			},
			Tete = {
				lueur = { 0, -3.7243, 2.5503 },
				peau = { 0, -3.1047, 1.5998 },
			},
		},
	},
	reine_mycelienne = {
		morphotype = "Bipede",
		hauteur = 12,
		style = "griffes",
		allure = "glissant",
		squelette = {
			{ "Bassin", "Racine" },
			{ "Souche", "Racine" },
			{ "Spores", "Racine" },
			{ "Poitrine", "Bassin" },
			{ "HancheG", "Bassin" },
			{ "HancheD", "Bassin" },
			{ "Tentacule1", "Souche" },
			{ "Tentacule2", "Souche" },
			{ "Tentacule3", "Souche" },
			{ "Tentacule4", "Souche" },
			{ "Tentacule5", "Souche" },
			{ "Tentacule6", "Souche" },
			{ "Tentacule7", "Souche" },
			{ "Tentacule8", "Souche" },
			{ "Petale1", "Bassin" },
			{ "Petale2G", "Bassin" },
			{ "Petale2D", "Bassin" },
			{ "Petale3G", "Bassin" },
			{ "Petale3D", "Bassin" },
			{ "PetaleArG", "Bassin" },
			{ "PetaleArD", "Bassin" },
			{ "Gueule", "Souche" },
			{ "Fleurs", "Souche" },
			{ "Cou", "Poitrine" },
			{ "EpauleG", "Poitrine" },
			{ "EpauleD", "Poitrine" },
			{ "GenouG", "HancheG" },
			{ "PiedG", "Tentacule4" },
			{ "GenouD", "HancheD" },
			{ "PiedD", "Tentacule5" },
			{ "BoutTentacule1", "Tentacule1" },
			{ "BoutTentacule2", "Tentacule2" },
			{ "BoutTentacule3", "Tentacule3" },
			{ "Machoire", "Gueule" },
			{ "DosG", "Poitrine" },
			{ "DosD", "Poitrine" },
			{ "DosC", "Poitrine" },
			{ "Tete", "Cou" },
			{ "CoudeG", "EpauleG" },
			{ "CoudeD", "EpauleD" },
			{ "MainG", "CoudeG" },
			{ "MainD", "CoudeD" },
			{ "BoisG", "Tete" },
			{ "BoisD", "Tete" },
			{ "DoigtsG", "MainG" },
			{ "DoigtsD", "MainD" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0, 2.6 },
			Souche = { 0, 0, 0 },
			Spores = { 0, 0, 6.6 },
			Poitrine = { 0, -0.08, 5.15 },
			HancheG = { 0.5, 0, 2.2 },
			HancheD = { -0.5, 0, 2.2 },
			Tentacule1 = { 0.2757, -2.2863, 0.42 },
			Tentacule2 = { 1.5962, -1.6607, 0.42 },
			Tentacule3 = { -1.4739, -1.7704, 0.42 },
			Tentacule4 = { 2.3026, 0.0352, 0.42 },
			Tentacule5 = { -2.3027, -0.0417, 0.42 },
			Tentacule6 = { 1.7842, 1.4558, 0.42 },
			Tentacule7 = { -1.8339, 1.3926, 0.42 },
			Tentacule8 = { -0.0247, 2.3023, 0.42 },
			Petale1 = { 0, -1.0357, 4.8304 },
			Petale2G = { 0.6087, -0.8379, 4.8304 },
			Petale2D = { -0.6087, -0.8379, 4.8304 },
			Petale3G = { 0.985, -0.32, 4.8304 },
			Petale3D = { -0.985, -0.32, 4.8304 },
			PetaleArG = { 0.8379, 0.6087, 4.8304 },
			PetaleArD = { -0.8379, 0.6087, 4.8304 },
			Gueule = { 0, 0.4, 1.7 },
			Fleurs = { 0, 0.15, 1.2 },
			Cou = { 0, -0.12, 7.3 },
			EpauleG = { 0.98, -0.14, 6.84 },
			EpauleD = { -0.98, -0.14, 6.84 },
			GenouG = { 0.5, 0, 1.2 },
			PiedG = { 3.2267, -0.4924, 0.39 },
			GenouD = { -0.5, 0, 1.2 },
			PiedD = { -3.1863, -0.6148, 0.366 },
			BoutTentacule1 = { -0.1581, -3.1788, 0.294 },
			BoutTentacule2 = { 2.6234, -1.8803, 0.33 },
			BoutTentacule3 = { -2.4803, -2.0359, 0.318 },
			Machoire = { 0, 0.45, 1.05 },
			DosG = { 0.35, 0.42, 6 },
			DosD = { -0.35, 0.42, 6 },
			DosC = { 0, 0.45, 5.95 },
			Tete = { 0, -0.22, 7.95 },
			CoudeG = { 1.66, -0.3, 5.62 },
			CoudeD = { -1.66, -0.3, 5.62 },
			MainG = { 2.88, -0.72, 4.66 },
			MainD = { -2.88, -0.72, 4.66 },
			BoisG = { 0.5952, -0.35, 9.42 },
			BoisD = { -0.5952, -0.35, 9.42 },
			DoigtsG = { 3.5528, -0.8244, 4.2888 },
			DoigtsD = { -3.5528, -0.8244, 4.2888 },
		},
		parties = {
			Bassin = {
				peau = { 0.0209, 0.6592, 3.7899 },
			},
			BoisD = {
				peau = { -1.5232, -0.1025, 10.5265 },
			},
			BoisG = {
				peau = { 1.5232, -0.1289, 10.5265 },
			},
			BoutTentacule1 = {
				peau = { 0.2115, -3.7079, 0.2637 },
			},
			BoutTentacule2 = {
				peau = { 3.2725, -2.5552, 0.2774 },
			},
			BoutTentacule3 = {
				peau = { -3.1145, -2.7242, 0.2702 },
			},
			Cou = {
				peau = { 0.0112, -0.1326, 7.6847 },
			},
			CoudeD = {
				peau = { -2.0925, -0.4075, 5.3663 },
			},
			CoudeG = {
				peau = { 2.0925, -0.4075, 5.3663 },
			},
			DoigtsD = {
				peau = { -3.8974, -0.8024, 3.6647 },
			},
			DoigtsG = {
				peau = { 3.8974, -0.8024, 3.6647 },
			},
			DosC = {
				peau = { -0.0131, 1.2342, 6.5839 },
			},
			DosD = {
				peau = { -1.2464, 1.064, 6.9701 },
			},
			DosG = {
				peau = { 1.356, 1.1114, 6.9208 },
			},
			EpauleD = {
				peau = { -1.1765, -0.12, 6.3704 },
			},
			EpauleG = {
				peau = { 1.1765, -0.12, 6.3704 },
			},
			Fleurs = {
				peau = { 0.086, 0.1319, 1.4818 },
			},
			Gueule = {
				lueur_rose = { 0, 0.385, 1.15 },
				peau = { 0, 0.141, 1.273 },
			},
			Machoire = {
				peau = { 0, 0.1403, 0.7783 },
			},
			MainD = {
				peau = { -3.1748, -0.9164, 4.0639 },
			},
			MainG = {
				peau = { 3.1748, -0.9164, 4.0639 },
			},
			Petale1 = {
				peau = { 0, -1.9951, 3.5894 },
			},
			Petale2D = {
				peau = { -1.348, -1.6952, 3.5894 },
			},
			Petale2G = {
				peau = { 1.3528, -1.6857, 3.5894 },
			},
			Petale3D = {
				peau = { -1.906, -0.8926, 3.5894 },
			},
			Petale3G = {
				peau = { 1.9186, -0.8926, 3.5894 },
			},
			PetaleArD = {
				peau = { -1.74, 1.4681, 3.5894 },
			},
			PetaleArG = {
				peau = { 1.7357, 1.4681, 3.5894 },
			},
			PiedD = {
				peau = { -3.8292, -0.3255, 0.2921 },
			},
			PiedG = {
				peau = { 3.8708, -0.1932, 0.2986 },
			},
			Poitrine = {
				peau = { 0, -0.8058, 6.04 },
			},
			Souche = {
				lueur = { 0.0024, 0.045, 1.1268 },
				peau = { -0.0059, 0.0173, 2.4 },
			},
			Spores = {
				lueur = { -0.0739, 0.3439, 6.9112 },
			},
			Tentacule1 = {
				peau = { 0.0933, -1.4836, 0.379 },
			},
			Tentacule2 = {
				peau = { 1.1883, -0.93, 0.4152 },
			},
			Tentacule3 = {
				peau = { -1.123, -0.9959, 0.3995 },
			},
			Tentacule4 = {
				peau = { 1.5104, -0.1917, 0.4363 },
			},
			Tentacule5 = {
				peau = { -1.4913, -0.2779, 0.4255 },
			},
			Tentacule6 = {
				peau = { 1.6239, 1.1456, 0.355 },
			},
			Tentacule7 = {
				peau = { -1.6259, 1.0857, 0.3567 },
			},
			Tentacule8 = {
				peau = { 0.1782, 1.9536, 0.357 },
			},
			Tete = {
				lueur = { 0, -1.2391, 8.781 },
				peau = { 0, -0.4548, 8.8562 },
			},
		},
	},
	requin_cuirasse = {
		morphotype = "Flottant",
		hauteur = 6.5,
		style = "morsure",
		allure = "glissant",
		squelette = {
			{ "Corps", "Racine" },
			{ "Tete", "Corps" },
			{ "BrasG", "Corps" },
			{ "BrasD", "Corps" },
			{ "Queue", "Corps" },
			{ "Machoire", "Tete" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Corps = { 0, 0.1614, 2.4775 },
			Tete = { 0, -0.6529, 2.4775 },
			BrasG = { 1.4542, -0.5365, 1.6632 },
			BrasD = { -1.4542, -0.5365, 1.6632 },
			Queue = { 0, 2.3718, 2.5938 },
			Machoire = { 0, -0.5947, 1.954 },
		},
		parties = {
			BrasD = {
				peau = { -2.5687, -0.3587, 1.0837 },
			},
			BrasG = {
				peau = { 2.5687, -0.3587, 1.0837 },
			},
			Corps = {
				peau = { 0, 0.5593, 3.6165 },
			},
			Machoire = {
				peau = { 0, -1.4925, 1.3211 },
			},
			Queue = {
				peau = { 0, 4.1778, 2.9429 },
			},
			Tete = {
				lueur = { 0, -2.8804, 3.3615 },
				peau = { 0, -2.8397, 2.8045 },
			},
		},
	},
	roi_givre = {
		morphotype = "Bipede",
		hauteur = 12,
		style = "lame",
		allure = "lourd",
		squelette = {
			{ "Bassin", "Racine" },
			{ "Poitrine", "Bassin" },
			{ "HancheG", "Bassin" },
			{ "HancheD", "Bassin" },
			{ "Cou", "Poitrine" },
			{ "EpauleG", "Poitrine" },
			{ "EpauleD", "Poitrine" },
			{ "GenouG", "HancheG" },
			{ "GenouD", "HancheD" },
			{ "Loup", "Poitrine" },
			{ "Cape", "Poitrine" },
			{ "Tete", "Cou" },
			{ "CoudeG", "EpauleG" },
			{ "CoudeD", "EpauleD" },
			{ "PiedG", "GenouG" },
			{ "PiedD", "GenouD" },
			{ "MainG", "CoudeG" },
			{ "MainD", "CoudeD" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0.021, -0.2472, 4.8394 },
			Poitrine = { 0.021, -0.2472, 5.8339 },
			HancheG = { 0.9049, -0.2472, 4.7842 },
			HancheD = { -0.863, -0.2472, 4.7842 },
			Cou = { 0.021, -0.2472, 7.8228 },
			EpauleG = { 2.2861, -0.2472, 7.436 },
			EpauleD = { -2.2441, -0.2472, 7.436 },
			GenouG = { 1.1812, -0.3577, 2.6848 },
			GenouD = { -1.1392, -0.3577, 2.6848 },
			Loup = { 3.2916, -0.1368, 9.7011 },
			Cape = { 0.021, 0.7472, 7.9332 },
			Tete = { 0.021, -0.2472, 8.1542 },
			CoudeG = { 2.8386, -0.3025, 6.0549 },
			CoudeD = { -3.0176, -0.634, 6.1101 },
			PiedG = { 1.3469, -0.192, 0.8617 },
			PiedD = { -1.3049, -0.192, 0.8617 },
			MainG = { 3.0043, -0.7445, 5.0052 },
			MainD = { -2.9071, -1.6284, 6.4416 },
		},
		parties = {
			Bassin = {
				lueur = { 0.021, -1.6892, 5.5024 },
				peau = { 0.021, -0.3025, 4.1406 },
			},
			Cape = {
				peau = { 0.021, 0.6611, 4.9472 },
			},
			Cou = {
				peau = { 0.021, -0.2472, 7.9746 },
			},
			CoudeD = {
				peau = { -3.0204, -1.0893, 6.3518 },
			},
			CoudeG = {
				peau = { 2.9629, -0.6046, 5.5624 },
			},
			EpauleD = {
				lueur = { -2.3929, -1.4883, 7.861 },
				peau = { -2.5039, -0.375, 7.8093 },
			},
			EpauleG = {
				lueur = { 2.4349, -1.4883, 7.861 },
				peau = { 2.5458, -0.3764, 7.8009 },
			},
			GenouD = {
				lueur = { -1.1392, -1.4848, 2.74 },
				peau = { -1.4028, -0.4075, 1.9789 },
			},
			GenouG = {
				lueur = { 1.1812, -1.4848, 2.74 },
				peau = { 1.4448, -0.4075, 1.981 },
			},
			HancheD = {
				peau = { -0.9459, -0.2961, 3.8647 },
			},
			HancheG = {
				peau = { 1.0519, -0.2594, 3.8586 },
			},
			Loup = {
				peau = { 0.4241, 0.1716, 9.564 },
			},
			MainD = {
				lueur = { -2.7966, -2.4295, 3.214 },
				peau = { -2.7966, -1.9546, 4.4251 },
			},
			MainG = {
				peau = { 3.0702, -0.8942, 4.7145 },
			},
			PiedD = {
				peau = { -1.327, -0.7729, 0.5867 },
			},
			PiedG = {
				peau = { 1.369, -0.7729, 0.5867 },
			},
			Poitrine = {
				lueur = { 0.021, -1.7452, 7.6764 },
				peau = { 0.021, -0.326, 6.8615 },
			},
			Tete = {
				lueur = { 0.0305, -0.3516, 9.5353 },
				peau = { 0.021, -0.3404, 9.7074 },
			},
		},
	},
	sablier_errant = {
		morphotype = "Flottant",
		hauteur = 6,
		style = "griffes",
		allure = "glissant",
		squelette = { { "Corps", "Racine" }, { "Tete", "Corps" }, { "BrasG", "Corps" }, { "BrasD", "Corps" } },
		pivots = {
			Racine = { 0, 0, 0 },
			Corps = { 0.0353, 0, 3.0691 },
			Tete = { 0.0353, -0.4934, 3.0691 },
			BrasG = { 1.3676, 0.0987, 3.7599 },
			BrasD = { -1.2969, 0.0987, 3.7599 },
		},
		parties = {
			BrasD = {
				peau = { -2.0125, -0.3805, 2.9935 },
			},
			BrasG = {
				peau = { 2.0478, -0.3892, 2.9935 },
			},
			Corps = {
				peau = { 0.2228, 0, 3 },
			},
			Tete = {
				lueur_blanc = { 0.213, -0.977, 3.2368 },
				lueur_iris = { 0.0353, -0.8289, 3.0691 },
				peau = { 0.0353, -0.4342, 3.151 },
			},
		},
	},
	salamandrin = {
		morphotype = "Quadrupede",
		hauteur = 2.5,
		style = "crachat",
		allure = "trot",
		squelette = {
			{ "Bassin", "Racine" },
			{ "Colonne", "Bassin" },
			{ "Queue1", "Bassin" },
			{ "HancheArG", "Bassin" },
			{ "HancheArD", "Bassin" },
			{ "Poitrine", "Colonne" },
			{ "Queue2", "Queue1" },
			{ "GenouArG", "HancheArG" },
			{ "GenouArD", "HancheArD" },
			{ "Cou", "Poitrine" },
			{ "EpauleAvG", "Poitrine" },
			{ "PatteArG", "GenouArG" },
			{ "EpauleAvD", "Poitrine" },
			{ "PatteArD", "GenouArD" },
			{ "Tete", "Cou" },
			{ "CoudeAvG", "EpauleAvG" },
			{ "CoudeAvD", "EpauleAvD" },
			{ "Machoire", "Tete" },
			{ "PatteAvG", "CoudeAvG" },
			{ "PatteAvD", "CoudeAvD" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.4791, 0.7071 },
			Colonne = { 0, 0.0611, 0.7488 },
			Queue1 = { 0, 0.8552, 0.7488 },
			HancheArG = { 0.4597, 0.5209, 0.7071 },
			HancheArD = { -0.4597, 0.5209, 0.7071 },
			Poitrine = { 0, -0.3986, 0.7906 },
			Queue2 = { 0, 1.4821, 0.8742 },
			GenouArG = { 0.8191, 0.2701, 0.4563 },
			GenouArD = { -0.8191, 0.2701, 0.4563 },
			Cou = { 0, -0.8165, 0.916 },
			EpauleAvG = { 0.4597, -0.5658, 0.7071 },
			PatteArG = { 0.8526, 0.5209, 0.1637 },
			EpauleAvD = { -0.4597, -0.5658, 0.7071 },
			PatteArD = { -0.8526, 0.5209, 0.1637 },
			Tete = { 0, -1.0673, 1.0832 },
			CoudeAvG = { 0.7941, -0.4404, 0.4145 },
			CoudeAvD = { -0.7941, -0.4404, 0.4145 },
			Machoire = { 0, -1.1091, 0.916 },
			PatteAvG = { 0.8359, -0.7329, 0.1637 },
			PatteAvD = { -0.8359, -0.7329, 0.1637 },
		},
		parties = {
			Bassin = {
				lueur_ambre = { 0, 0.6603, 1.1271 },
				lueur_jaune = { 0, 0.7756, 1.3052 },
				peau = { 0.0273, 0.4893, 0.7488 },
			},
			Colonne = {
				lueur_ambre = { 0, 0.0579, 1.2554 },
				lueur_jaune = { 0, 0.1865, 1.5159 },
				peau = { 0.0298, 0.0366, 0.7739 },
			},
			Cou = {
				peau = { 0.0228, -0.9837, 0.9871 },
			},
			CoudeAvD = {
				peau = { -0.8149, -0.5679, 0.3074 },
			},
			CoudeAvG = {
				peau = { 0.8149, -0.5679, 0.3074 },
			},
			EpauleAvD = {
				peau = { -0.5946, -0.5497, 0.5974 },
			},
			EpauleAvG = {
				peau = { 0.5946, -0.5497, 0.5974 },
			},
			GenouArD = {
				peau = { -0.8295, 0.4995, 0.3374 },
			},
			GenouArG = {
				peau = { 0.8295, 0.4995, 0.3374 },
			},
			HancheArD = {
				peau = { -0.5926, 0.4435, 0.6271 },
			},
			HancheArG = {
				peau = { 0.5926, 0.4435, 0.6271 },
			},
			Machoire = {
				peau = { 0.0257, -1.4563, 0.8779 },
			},
			PatteArD = {
				peau = { -0.8598, 0.3324, 0.0942 },
			},
			PatteArG = {
				peau = { 0.8598, 0.3324, 0.0942 },
			},
			PatteAvD = {
				peau = { -0.8431, -0.9213, 0.0942 },
			},
			PatteAvG = {
				peau = { 0.8431, -0.9213, 0.0942 },
			},
			Poitrine = {
				lueur_ambre = { 0, -0.5981, 1.2907 },
				lueur_jaune = { 0, -0.5124, 1.5111 },
				peau = { 0.029, -0.526, 0.8081 },
			},
			Queue1 = {
				peau = { 0.0157, 1.2351, 0.7741 },
			},
			Queue2 = {
				lueur_ambre = { 0, 2.0421, 1.7876 },
				lueur_jaune = { 0, 1.9897, 1.9889 },
				peau = { 0.0103, 1.7512, 1.1202 },
			},
			Tete = {
				peau = { 0, -1.5365, 1.3675 },
			},
		},
	},
	sanglier_chenelame = {
		morphotype = "Quadrupede",
		hauteur = 5,
		style = "corne",
		allure = "lourd",
		squelette = {
			{ "Bassin", "Racine" },
			{ "Colonne", "Bassin" },
			{ "Queue1", "Bassin" },
			{ "HancheArG", "Bassin" },
			{ "HancheArD", "Bassin" },
			{ "Poitrine", "Colonne" },
			{ "Queue2", "Queue1" },
			{ "GenouArG", "HancheArG" },
			{ "GenouArD", "HancheArD" },
			{ "Cou", "Poitrine" },
			{ "EpauleAvG", "Poitrine" },
			{ "PatteArG", "GenouArG" },
			{ "EpauleAvD", "Poitrine" },
			{ "PatteArD", "GenouArD" },
			{ "Tete", "Cou" },
			{ "CoudeAvG", "EpauleAvG" },
			{ "CoudeAvD", "EpauleAvD" },
			{ "Machoire", "Tete" },
			{ "PatteAvG", "CoudeAvG" },
			{ "PatteAvD", "CoudeAvD" },
			{ "OreilleG", "Tete" },
			{ "OreilleD", "Tete" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 1.4998, 2.2417 },
			Colonne = { 0, 0.8363, 2.3302 },
			Queue1 = { 0, 2.4728, 2.5955 },
			HancheArG = { 0.9288, 1.6325, 2.1532 },
			HancheArD = { -0.9288, 1.6325, 2.1532 },
			Poitrine = { 0, 0.1729, 2.3744 },
			Queue2 = { 0, 2.9593, 2.4186 },
			GenouArG = { 1.1057, 1.4113, 1.3129 },
			GenouArD = { -1.1057, 1.4113, 1.3129 },
			Cou = { 0, -0.7117, 2.4186 },
			EpauleAvG = { 1.0173, -0.4905, 2.0206 },
			PatteArG = { 1.1057, 1.9598, 0.5699 },
			EpauleAvD = { -1.0173, -0.4905, 2.0206 },
			PatteArD = { -1.1057, 1.9598, 0.5699 },
			Tete = { 0, -1.2424, 2.3302 },
			CoudeAvG = { 1.1499, -0.3578, 1.2421 },
			CoudeAvD = { -1.1499, -0.3578, 1.2421 },
			Machoire = { 0, -1.552, 1.7994 },
			PatteAvG = { 1.1676, -0.579, 0.5345 },
			PatteAvD = { -1.1676, -0.579, 0.5345 },
			OreilleG = { 0.7519, -1.5078, 2.9494 },
			OreilleD = { -0.7519, -1.5078, 2.9494 },
		},
		parties = {
			Bassin = {
				lueur_braise = { 0.0271, 1.7677, 4.0277 },
				peau = { 0.0392, 1.9357, 2.756 },
			},
			Colonne = {
				lueur_braise = { -0.0683, 0.8778, 4.2929 },
				peau = { 0, 0.6942, 2.7556 },
			},
			Cou = {
				peau = { 0, -0.9873, 2.6382 },
			},
			CoudeAvD = {
				peau = { -1.159, -0.3744, 0.9678 },
			},
			CoudeAvG = {
				peau = { 1.159, -0.3744, 0.9678 },
			},
			EpauleAvD = {
				peau = { -1.1342, -0.5386, 1.9176 },
			},
			EpauleAvG = {
				peau = { 1.1342, -0.5386, 1.9176 },
			},
			GenouArD = {
				peau = { -1.1325, 1.6522, 1.1798 },
			},
			GenouArG = {
				peau = { 1.1325, 1.6522, 1.1798 },
			},
			HancheArD = {
				peau = { -1.0512, 1.6619, 2.0052 },
			},
			HancheArG = {
				peau = { 1.0512, 1.6619, 2.0052 },
			},
			Machoire = {
				peau = { 0, -2.311, 2.1102 },
			},
			OreilleD = {
				peau = { -0.899, -1.5255, 3.3159 },
			},
			OreilleG = {
				peau = { 0.899, -1.5255, 3.3159 },
			},
			PatteArD = {
				peau = { -1.1141, 1.8458, 0.5239 },
			},
			PatteArG = {
				peau = { 1.1141, 1.8458, 0.5239 },
			},
			PatteAvD = {
				peau = { -1.176, -0.6853, 0.3008 },
			},
			PatteAvG = {
				peau = { 1.176, -0.6853, 0.3008 },
			},
			Poitrine = {
				lueur_braise = { 0.063, -0.2112, 4.6254 },
				peau = { 0, -0.3489, 2.6316 },
			},
			Queue1 = {
				peau = { 0.0083, 2.7462, 2.5551 },
			},
			Queue2 = {
				peau = { 0, 3.1993, 1.9079 },
			},
			Tete = {
				lueur_oeil = { 0, -2.1859, 2.5834 },
				peau = { 0, -1.9994, 2.3535 },
			},
		},
	},
	sangsue_lanterne = {
		morphotype = "Serpentiforme",
		hauteur = 5.5,
		style = "morsure",
		allure = "rampant",
		squelette = {
			{ "Tete", "Racine" },
			{ "S1", "Tete" },
			{ "S2", "S1" },
			{ "S3", "S2" },
			{ "S4", "S3" },
			{ "S5", "S4" },
			{ "S6", "S5" },
			{ "S7", "S6" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Tete = { -0.1801, -0.7735, 3.9832 },
			S1 = { -0.1801, -0.7735, 3.9832 },
			S2 = { -0.1801, -0.5179, 3.5146 },
			S3 = { -0.1801, -0.2623, 2.9607 },
			S4 = { -0.1801, -0.0066, 2.3642 },
			S5 = { -0.1801, 0.2064, 1.7251 },
			S6 = { 0.2034, 0.4621, 1.0178 },
			S7 = { 0.5016, 1.1438, 0.8133 },
		},
		parties = {
			S1 = {
				peau = { -0.1779, -0.3591, 3.7382 },
			},
			S2 = {
				lueur = { -0.1801, -0.4923, 3.4592 },
				peau = { -0.1726, -0.1157, 3.2373 },
			},
			S3 = {
				lueur = { -0.1801, -0.2367, 2.901 },
				peau = { -0.1764, 0.1432, 2.7185 },
			},
			S4 = {
				lueur = { -0.1801, 0.0147, 2.3003 },
				peau = { -0.1801, 0.3758, 2.0848 },
			},
			S5 = {
				lueur = { -0.1418, 0.232, 1.6544 },
				peau = { 0.1466, 0.4995, 1.0958 },
			},
			S6 = {
				lueur = { 0.2332, 0.5302, 0.9974 },
				peau = { 0.1864, 0.9153, 0.9817 },
			},
			S7 = {
				peau = { 0.3517, 1.3625, 0.7923 },
			},
			Tete = {
				lueur = { -0.1801, -0.9037, 4.6199 },
				peau = { -0.1758, -0.9357, 4.2001 },
			},
		},
	},
	scaphandrier_noye = {
		morphotype = "Massif",
		hauteur = 8,
		style = "coup_poing",
		allure = "glissant",
		squelette = {
			{ "Bassin", "Racine" },
			{ "Poitrine", "Bassin" },
			{ "HancheG", "Bassin" },
			{ "HancheD", "Bassin" },
			{ "Tete", "Poitrine" },
			{ "EpauleG", "Poitrine" },
			{ "EpauleD", "Poitrine" },
			{ "GenouG", "HancheG" },
			{ "GenouD", "HancheD" },
			{ "CoudeG", "EpauleG" },
			{ "CoudeD", "EpauleD" },
			{ "PiedG", "GenouG" },
			{ "PiedD", "GenouD" },
			{ "PoingG", "CoudeG" },
			{ "PoingD", "CoudeD" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0.7884, -0.1007, 2.8601 },
			Poitrine = { 0.7884, -0.1007, 3.5311 },
			HancheG = { 1.3636, -0.1965, 2.6683 },
			HancheD = { 0.2132, -0.1965, 2.6683 },
			Tete = { 0.7884, -0.1007, 5.1608 },
			EpauleG = { 2.2743, -0.1007, 4.3939 },
			EpauleD = { -0.6975, -0.1007, 4.3939 },
			GenouG = { 1.6991, -0.4362, 1.7097 },
			GenouD = { -0.1223, -0.4362, 1.7097 },
			CoudeG = { 2.9453, -0.1965, 3.6749 },
			CoudeD = { -1.3685, -0.1965, 3.6749 },
			PiedG = { 1.8908, -0.532, 0.8469 },
			PiedD = { -0.314, -0.532, 0.8469 },
			PoingG = { 3.0891, -0.8196, 3.1956 },
			PoingD = { -1.5123, -0.8196, 3.1956 },
		},
		parties = {
			Bassin = {
				lueur_flamme = { 0.7884, 1.0497, 0.6073 },
				peau = { 0.7884, 0.0752, 1.6697 },
			},
			CoudeD = {
				peau = { -1.4728, -0.5092, 3.4244 },
			},
			CoudeG = {
				peau = { 3.0496, -0.5092, 3.4244 },
			},
			EpauleD = {
				peau = { -0.9926, -0.1309, 4.0696 },
			},
			EpauleG = {
				peau = { 2.5852, -0.1393, 4.0816 },
			},
			GenouD = {
				peau = { -0.305, -0.7175, 0.997 },
			},
			GenouG = {
				peau = { 1.8818, -0.7175, 0.997 },
			},
			HancheD = {
				peau = { -0.0992, -0.4649, 2.257 },
			},
			HancheG = {
				peau = { 1.676, -0.4649, 2.257 },
			},
			PiedD = {
				lueur_flamme = { -0.8455, -0.7957, 0.9907 },
				peau = { -0.7244, -0.8589, 0.5976 },
			},
			PiedG = {
				lueur_flamme = { 2.4223, -0.7957, 0.9907 },
				peau = { 2.3012, -0.8589, 0.5976 },
			},
			PoingD = {
				peau = { -1.6244, -1.0358, 2.6672 },
			},
			PoingG = {
				peau = { 3.1423, -0.8714, 3.0504 },
			},
			Poitrine = {
				peau = { 0.7884, 0, 4.8996 },
			},
			Tete = {
				lueur_flamme = { 0.8025, -0.8175, 6.4014 },
				lueur_flamme_claire = { 0.7955, -0.9053, 6.2945 },
				peau = { 0.7884, -0.2416, 6.5564 },
			},
		},
	},
	scarabee_geode = {
		morphotype = "Hexapode",
		hauteur = 3.5,
		style = "corne",
		allure = "lourd",
		squelette = {
			{ "Corps", "Racine" },
			{ "Tete", "Corps" },
			{ "AvCuisseG", "Corps" },
			{ "AvCuisseD", "Corps" },
			{ "MiCuisseG", "Corps" },
			{ "MiCuisseD", "Corps" },
			{ "ArCuisseG", "Corps" },
			{ "ArCuisseD", "Corps" },
			{ "Mandibules", "Tete" },
			{ "AvTarseG", "AvCuisseG" },
			{ "AvTarseD", "AvCuisseD" },
			{ "MiTarseG", "MiCuisseG" },
			{ "MiTarseD", "MiCuisseD" },
			{ "ArTarseG", "ArCuisseG" },
			{ "ArTarseD", "ArCuisseD" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Corps = { 0, 0.3798, 1.0791 },
			Tete = { 0, -0.7225, 1.0791 },
			AvCuisseG = { 0.7208, -0.4257, 0.9096 },
			AvCuisseD = { -0.7208, -0.4257, 0.9096 },
			MiCuisseG = { 0.8479, 0.3798, 0.9096 },
			MiCuisseD = { -0.8479, 0.3798, 0.9096 },
			ArCuisseG = { 0.7208, 1.0582, 0.9096 },
			ArCuisseD = { -0.7208, 1.0582, 0.9096 },
			Mandibules = { 0, -1.4856, 0.8248 },
			AvTarseG = { 1.3991, -0.8073, 1.1215 },
			AvTarseD = { -1.3991, -0.8073, 1.1215 },
			MiTarseG = { 1.6959, 0.4222, 1.1639 },
			MiTarseD = { -1.6959, 0.4222, 1.1639 },
			ArTarseG = { 1.4415, 1.5246, 1.1215 },
			ArTarseD = { -1.4415, 1.5246, 1.1215 },
		},
		parties = {
			ArCuisseD = {
				peau = { -1.0846, 1.2965, 1.019 },
			},
			ArCuisseG = {
				peau = { 1.0846, 1.2965, 1.019 },
			},
			ArTarseD = {
				peau = { -1.5102, 1.6864, 0.6703 },
			},
			ArTarseG = {
				peau = { 1.5102, 1.6864, 0.6703 },
			},
			AvCuisseD = {
				peau = { -1.0632, -0.6195, 1.016 },
			},
			AvCuisseG = {
				peau = { 1.0632, -0.6195, 1.016 },
			},
			AvTarseD = {
				peau = { -1.468, -0.9461, 0.6673 },
			},
			AvTarseG = {
				peau = { 1.468, -0.9461, 0.6673 },
			},
			Corps = {
				peau = { -0.01, 0.4446, 2.0053 },
			},
			Mandibules = {
				peau = { 0, -1.7351, 0.8042 },
			},
			MiCuisseD = {
				peau = { -1.2737, 0.4118, 1.0349 },
			},
			MiCuisseG = {
				peau = { 1.2737, 0.4118, 1.0349 },
			},
			MiTarseD = {
				peau = { -1.7855, 0.423, 0.6853 },
			},
			MiTarseG = {
				peau = { 1.7855, 0.423, 0.6853 },
			},
			Tete = {
				lueur_ambre = { 0, -1.5704, 1.2318 },
				lueur_reflet = { 0, -1.6891, 1.3166 },
				peau = { 0, -1.2054, 1.6619 },
			},
		},
	},
	scaramecanique = {
		morphotype = "Hexapode",
		hauteur = 6,
		style = "corne",
		allure = "trot",
		squelette = {
			{ "Corps", "Racine" },
			{ "Tete", "Corps" },
			{ "AvCuisseG", "Corps" },
			{ "AvCuisseD", "Corps" },
			{ "MiCuisseG", "Corps" },
			{ "MiCuisseD", "Corps" },
			{ "ArCuisseG", "Corps" },
			{ "ArCuisseD", "Corps" },
			{ "Cle", "Corps" },
			{ "Mandibules", "Tete" },
			{ "AvTarseG", "AvCuisseG" },
			{ "AvTarseD", "AvCuisseD" },
			{ "MiTarseG", "MiCuisseG" },
			{ "MiTarseD", "MiCuisseD" },
			{ "ArTarseG", "ArCuisseG" },
			{ "ArTarseD", "ArCuisseD" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Corps = { 0, 0.4797, 2.0025 },
			Tete = { 0, -1.367, 2.1631 },
			AvCuisseG = { 1.2445, -0.8853, 1.7215 },
			AvCuisseD = { -1.2445, -0.8853, 1.7215 },
			MiCuisseG = { 1.4051, 0.4395, 1.6813 },
			MiCuisseD = { -1.4051, 0.4395, 1.6813 },
			ArCuisseG = { 1.3248, 1.684, 1.7215 },
			ArCuisseD = { -1.3248, 1.684, 1.7215 },
			Cle = { 0, 2.487, 2.8054 },
			Mandibules = { 0, -2.2502, 1.5609 },
			AvTarseG = { 2.208, -1.4875, 1.9222 },
			AvTarseD = { -2.208, -1.4875, 1.9222 },
			MiTarseG = { 2.6095, 0.4395, 1.9624 },
			MiTarseD = { -2.6095, 0.4395, 1.9624 },
			ArTarseG = { 2.2883, 2.2862, 1.9222 },
			ArTarseD = { -2.2883, 2.2862, 1.9222 },
		},
		parties = {
			ArCuisseD = {
				peau = { -1.7404, 1.8959, 1.8574 },
			},
			ArCuisseG = {
				peau = { 1.7404, 1.8959, 1.8574 },
			},
			ArTarseD = {
				peau = { -2.3897, 2.6147, 1.1215 },
			},
			ArTarseG = {
				peau = { 2.3897, 2.6147, 1.1215 },
			},
			AvCuisseD = {
				peau = { -1.6601, -1.0971, 1.8574 },
			},
			AvCuisseG = {
				peau = { 1.6601, -1.0971, 1.8574 },
			},
			AvTarseD = {
				peau = { -2.3116, -1.8394, 1.1216 },
			},
			AvTarseG = {
				peau = { 2.3116, -1.8394, 1.1216 },
			},
			Cle = {
				peau = { 0, 2.9405, 2.8648 },
			},
			Corps = {
				peau = { 0, 0.6001, 3.1269 },
			},
			Mandibules = {
				peau = { 0, -2.9384, 1.5279 },
			},
			MiCuisseD = {
				peau = { -1.923, 0.4395, 1.8572 },
			},
			MiCuisseG = {
				peau = { 1.923, 0.4395, 1.8572 },
			},
			MiTarseD = {
				peau = { -2.8597, 0.4033, 1.1417 },
			},
			MiTarseG = {
				peau = { 2.8597, 0.4033, 1.1417 },
			},
			Tete = {
				lueur = { 0, -2.8328, 2.1641 },
				peau = { 0, -2.1996, 3.6603 },
			},
		},
	},
	scorpionceau_des_dunes = {
		morphotype = "Octopode",
		hauteur = 4.5,
		style = "piqure",
		allure = "trot",
		squelette = {
			{ "Corps", "Racine" },
			{ "Tete", "Corps" },
			{ "Queue1", "Corps" },
			{ "P1CuisseG", "Corps" },
			{ "P1CuisseD", "Corps" },
			{ "P2CuisseG", "Corps" },
			{ "P2CuisseD", "Corps" },
			{ "P3CuisseG", "Corps" },
			{ "P3CuisseD", "Corps" },
			{ "P4CuisseG", "Corps" },
			{ "P4CuisseD", "Corps" },
			{ "Queue2", "Queue1" },
			{ "P1TarseG", "P1CuisseG" },
			{ "P1TarseD", "P1CuisseD" },
			{ "P2TarseG", "P2CuisseG" },
			{ "P2TarseD", "P2CuisseD" },
			{ "P3TarseG", "P3CuisseG" },
			{ "P3TarseD", "P3CuisseD" },
			{ "P4TarseG", "P4CuisseG" },
			{ "P4TarseD", "P4CuisseD" },
			{ "Dard", "Queue2" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Corps = { 0, 0.3726, 1.1149 },
			Tete = { 0, -0.5396, 1.2162 },
			Queue1 = { 0, 1.4874, 1.2669 },
			P1CuisseG = { 0.8615, -0.1849, 1.0135 },
			P1CuisseD = { -0.8615, -0.1849, 1.0135 },
			P2CuisseG = { 0.8615, 0.3219, 1.0135 },
			P2CuisseD = { -0.8615, 0.3219, 1.0135 },
			P3CuisseG = { 0.8615, 0.8287, 1.0135 },
			P3CuisseD = { -0.8615, 0.8287, 1.0135 },
			P4CuisseG = { 0.8615, 1.2847, 1.0135 },
			P4CuisseD = { -0.8615, 1.2847, 1.0135 },
			Queue2 = { 0, 2.1462, 2.7365 },
			P1TarseG = { 1.6723, -0.4382, 1.3682 },
			P1TarseD = { -1.6723, -0.4382, 1.3682 },
			P2TarseG = { 1.6723, 0.2206, 1.3682 },
			P2TarseD = { -1.6723, 0.2206, 1.3682 },
			P3TarseG = { 1.6723, 0.9047, 1.3682 },
			P3TarseD = { -1.6723, 0.9047, 1.3682 },
			P4TarseG = { 1.6723, 1.5381, 1.3682 },
			P4TarseD = { -1.6723, 1.5381, 1.3682 },
			Dard = { 0, 0.9807, 3.8007 },
		},
		parties = {
			Corps = {
				lueur = { 0, -0.1823, 1.837 },
				peau = { 0, -0.5734, 1.2896 },
			},
			Dard = {
				lueur = { 0, 0.4739, 4.008 },
				peau = { 0.0141, 0.2447, 3.3997 },
			},
			P1CuisseD = {
				peau = { -1.2475, -0.2965, 1.161 },
			},
			P1CuisseG = {
				peau = { 1.2588, -0.2896, 1.1864 },
			},
			P1TarseD = {
				peau = { -1.8107, -0.4861, 0.7709 },
			},
			P1TarseG = {
				peau = { 1.8438, -0.4831, 0.7709 },
			},
			P2CuisseD = {
				peau = { -1.2488, 0.2765, 1.1737 },
			},
			P2CuisseG = {
				peau = { 1.2586, 0.3031, 1.1727 },
			},
			P2TarseD = {
				peau = { -1.8106, 0.2066, 0.7709 },
			},
			P2TarseG = {
				peau = { 1.8437, 0.2079, 0.7709 },
			},
			P3CuisseD = {
				peau = { -1.2489, 0.858, 1.1773 },
			},
			P3CuisseG = {
				peau = { 1.2586, 0.8376, 1.1692 },
			},
			P3TarseD = {
				peau = { -1.8106, 0.9128, 0.7709 },
			},
			P3TarseG = {
				peau = { 1.8437, 0.9119, 0.7709 },
			},
			P4CuisseD = {
				peau = { -1.2475, 1.3964, 1.161 },
			},
			P4CuisseG = {
				peau = { 1.2588, 1.3895, 1.1864 },
			},
			P4TarseD = {
				peau = { -1.8107, 1.586, 0.7709 },
			},
			P4TarseG = {
				peau = { 1.8438, 1.583, 0.7709 },
			},
			Queue1 = {
				peau = { 0.0213, 2.218, 1.6586 },
			},
			Queue2 = {
				peau = { 0.0187, 1.9456, 3.3034 },
			},
			Tete = {
				peau = { 0, -0.9633, 1.3512 },
			},
		},
	},
	scribe_constelle = {
		morphotype = "Flottant",
		hauteur = 7,
		style = "lame",
		allure = "glissant",
		squelette = { { "Corps", "Racine" }, { "Tete", "Corps" }, { "BrasG", "Corps" }, { "BrasD", "Corps" } },
		pivots = {
			Racine = { 0, 0, 0 },
			Corps = { -0.0463, -0.0158, 2.6318 },
			Tete = { -0.0463, -0.0158, 4.2275 },
			BrasG = { 0.7516, -0.0158, 3.5793 },
			BrasD = { -0.8441, -0.0158, 3.5793 },
		},
		parties = {
			BrasD = {
				lueur_cyan = { -1.6024, -0.7688, 3.2326 },
				peau = { -1.2933, -0.3433, 3.4593 },
			},
			BrasG = {
				lueur_cyan = { 1.4497, -1.0131, 3.6291 },
				lueur_etoile = { 1.4497, -1.2126, 3.6291 },
				peau = { 1.0535, -0.4746, 3.1975 },
			},
			Corps = {
				lueur_cyan = { -0.1209, -0.9223, 2.1357 },
				lueur_etoile = { -0.0064, -0.8613, 1.5897 },
				peau = { 0, 0, 2.3903 },
			},
			Tete = {
				lueur_cyan = { -0.0463, -0.864, 4.791 },
				lueur_etoile = { -0.0463, -0.5942, 6.1822 },
				peau = { -0.0463, 0.0177, 5.3778 },
			},
		},
	},
	seigneur_a_ramure = {
		morphotype = "BipedeBestial",
		hauteur = 10,
		style = "lame",
		allure = "lourd",
		squelette = {
			{ "Bassin", "Racine" },
			{ "Poitrine", "Bassin" },
			{ "HancheG", "Bassin" },
			{ "HancheD", "Bassin" },
			{ "Cou", "Poitrine" },
			{ "EpauleG", "Poitrine" },
			{ "EpauleD", "Poitrine" },
			{ "GenouG", "HancheG" },
			{ "GenouD", "HancheD" },
			{ "Cape1", "Poitrine" },
			{ "LoupG", "Poitrine" },
			{ "LoupD", "Poitrine" },
			{ "Tete", "Cou" },
			{ "CoudeG", "EpauleG" },
			{ "CoudeD", "EpauleD" },
			{ "PiedG", "GenouG" },
			{ "PiedD", "GenouD" },
			{ "Cape2", "Cape1" },
			{ "Machoire", "Tete" },
			{ "MainG", "CoudeG" },
			{ "MainD", "CoudeD" },
			{ "Lanterne1G", "Tete" },
			{ "Lanterne2G", "Tete" },
			{ "Lanterne1D", "Tete" },
			{ "Lanterne2D", "Tete" },
			{ "Lance", "MainD" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.0299, 3.3361 },
			Poitrine = { 0, 0.0299, 3.9333 },
			HancheG = { 0.5176, 0.0498, 3.0872 },
			HancheD = { -0.5176, 0.0697, 3.0872 },
			Cou = { 0, 0.0995, 6.1728 },
			EpauleG = { 1.3935, 0.01, 5.8344 },
			EpauleD = { -1.3935, 0.01, 5.8344 },
			GenouG = { 0.7167, -0.6669, 2.1118 },
			GenouD = { -0.7565, -0.3484, 2.072 },
			Cape1 = { 0, 0.5474, 6.1728 },
			LoupG = { 0.3981, -0.0199, 4.9286 },
			LoupD = { -0.3981, -0.0199, 4.9286 },
			Tete = { 0, 0.0697, 6.8198 },
			CoudeG = { 1.941, 0.2687, 4.7594 },
			CoudeD = { -1.9708, 0.3683, 4.7296 },
			PiedG = { 0.7167, 0.0697, 1.216 },
			PiedD = { -0.7764, 0.428, 1.216 },
			Cape2 = { 0, 0.8958, 4.3314 },
			Machoire = { 0, -0.0697, 6.8298 },
			MainG = { 2.1898, -0.3683, 3.9333 },
			MainD = { -2.0803, -0.6072, 4.6002 },
			Lanterne1G = { 1.3935, 0.3782, 8.6383 },
			Lanterne2G = { 2.5879, 0.0141, 8.9126 },
			Lanterne1D = { -1.3935, 0.3782, 8.6383 },
			Lanterne2D = { -2.5879, 0.0141, 8.9126 },
			Lance = { -2.1102, -0.9058, 4.6002 },
		},
		parties = {
			Bassin = {
				peau = { 0, -0.057, 3.1409 },
			},
			Cape1 = {
				peau = { -0.0281, 0.3855, 4.8914 },
			},
			Cape2 = {
				peau = { 0.0375, 0.7503, 2.6591 },
			},
			CoudeD = {
				peau = { -2.0366, -0.0992, 4.6536 },
			},
			CoudeG = {
				peau = { 2.0578, -0.0219, 4.3108 },
			},
			EpauleD = {
				peau = { -1.5666, 0.1057, 5.3644 },
			},
			EpauleG = {
				peau = { 1.5577, 0.0559, 5.3804 },
			},
			GenouD = {
				peau = { -0.7863, 0.0121, 1.6965 },
			},
			GenouG = {
				peau = { 0.7464, -0.3174, 1.713 },
			},
			HancheD = {
				peau = { -0.7209, 0.0531, 2.6554 },
			},
			HancheG = {
				peau = { 0.7248, -0.0692, 2.6822 },
			},
			Lance = {
				peau = { -2.1145, -0.936, 3.9647 },
			},
			Lanterne1D = {
				lueur = { -1.4121, 0.3792, 8.2264 },
				peau = { -1.4211, 0.3782, 8.4065 },
			},
			Lanterne1G = {
				lueur = { 1.4121, 0.3792, 8.2264 },
				peau = { 1.4211, 0.3782, 8.4065 },
			},
			Lanterne2D = {
				lueur = { -2.6058, 0.0122, 8.3459 },
				peau = { -2.6155, 0.0141, 8.6033 },
			},
			Lanterne2G = {
				lueur = { 2.6058, 0.0122, 8.3459 },
				peau = { 2.6155, 0.0141, 8.6033 },
			},
			LoupD = {
				lueur = { -0.3983, 0.0276, 4.9319 },
			},
			LoupG = {
				lueur = { 0.3983, 0.0276, 4.9319 },
			},
			Machoire = {
				peau = { 0, -0.7138, 6.4882 },
			},
			MainD = {
				peau = { -2.1438, -0.7883, 4.6253 },
			},
			MainG = {
				peau = { 2.4381, -0.5028, 3.6392 },
			},
			PiedD = {
				peau = { -0.8098, 0.1213, 0.705 },
			},
			PiedG = {
				peau = { 0.7429, -0.2772, 0.7121 },
			},
			Poitrine = {
				peau = { 0, -0.1445, 5.3101 },
			},
			Tete = {
				lueur = { 0, -0.5421, 7.2169 },
				peau = { 0, -0.4131, 8.0853 },
			},
		},
	},
	sentinelle_astrolabe = {
		morphotype = "Flottant",
		hauteur = 6.5,
		style = "lame",
		allure = "glissant",
		squelette = {
			{ "Corps", "Racine" },
			{ "Tete", "Corps" },
			{ "BrasG", "Corps" },
			{ "BrasD", "Corps" },
			{ "AnneauA", "Corps" },
			{ "AnneauB", "Corps" },
			{ "AnneauC", "Corps" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Corps = { 0.0143, -0.024, 3.2543 },
			Tete = { 0.0143, -0.024, 4.7958 },
			BrasG = { 1.6843, -0.024, 4.2819 },
			BrasD = { -1.6556, -0.024, 4.2819 },
			AnneauA = { 0.0143, -0.024, 3.2543 },
			AnneauB = { 0.0143, -0.024, 3.2543 },
			AnneauC = { 0.0143, -0.024, 3.2543 },
		},
		parties = {
			AnneauA = {
				peau = { 0.0346, -0.024, 3.2543 },
			},
			AnneauB = {
				peau = { 0.0143, -0.024, 3.2543 },
			},
			AnneauC = {
				peau = { 0.0052, -0.0297, 3.2615 },
			},
			BrasD = {
				lueur = { -1.9597, -0.6835, 4.469 },
				peau = { -1.8018, -0.1504, 3.1901 },
			},
			BrasG = {
				lueur = { 1.9326, -0.5978, 3.7182 },
				peau = { 1.8161, -0.0688, 3.621 },
			},
			Corps = {
				lueur = { 0.5609, 0.1216, 2.5301 },
				peau = { 0.1875, 0, 2.4148 },
			},
			Tete = {
				lueur = { 0.0143, -0.7605, 5.4638 },
				peau = { 0.0143, -0.0613, 5.5511 },
			},
		},
	},
	seraphel = {
		morphotype = "Flottant",
		hauteur = 12,
		style = "griffes",
		allure = "glissant",
		squelette = {
			{ "Corps", "Racine" },
			{ "Tete", "Corps" },
			{ "BrasG", "Corps" },
			{ "BrasD", "Corps" },
			{ "AileG", "Corps" },
			{ "AileD", "Corps" },
			{ "AileMoyG", "Corps" },
			{ "AileMoyD", "Corps" },
			{ "AileBasG", "Corps" },
			{ "AileBasD", "Corps" },
			{ "BrasBasG", "Corps" },
			{ "BrasBasD", "Corps" },
			{ "Anneau1", "Corps" },
			{ "Anneau2", "Corps" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Corps = { 0, 0.2846, 6.4543 },
			Tete = { 0, 0.2846, 8.1528 },
			BrasG = { 1.4073, 0.2846, 7.3764 },
			BrasD = { -1.4073, 0.2846, 7.3764 },
			AileG = { 0.6794, 1.1096, 7.522 },
			AileD = { -0.6794, 1.1096, 7.522 },
			AileMoyG = { 0.7765, 1.2066, 7.0367 },
			AileMoyD = { -0.7765, 1.2066, 7.0367 },
			AileBasG = { 0.6794, 1.1096, 6.3573 },
			AileBasD = { -0.6794, 1.1096, 6.3573 },
			BrasBasG = { 0.922, 0.1875, 6.5029 },
			BrasBasD = { -0.922, 0.1875, 6.5029 },
			Anneau1 = { 0, 0.2846, 4.5617 },
			Anneau2 = { 0, 0.2846, 4.3676 },
		},
		parties = {
			AileBasD = {
				peau = { -2.8687, 1.1978, 4.9958 },
			},
			AileBasG = {
				peau = { 2.8687, 1.1978, 4.9958 },
			},
			AileD = {
				peau = { -2.9564, 1.1716, 9.174 },
			},
			AileG = {
				peau = { 2.9564, 1.1716, 9.174 },
			},
			AileMoyD = {
				peau = { -3.8131, 1.3202, 6.461 },
			},
			AileMoyG = {
				peau = { 3.8131, 1.3202, 6.461 },
			},
			Anneau1 = {
				lueur_cyan = { -0.0712, 0.2439, 4.5724 },
				peau = { 0.0151, 0.2903, 4.5726 },
			},
			Anneau2 = {
				lueur_cyan = { -0.0774, 0.2403, 4.424 },
				peau = { 0.0151, 0.2958, 4.3785 },
			},
			BrasBasD = {
				peau = { -2.1054, -0.957, 5.957 },
			},
			BrasBasG = {
				lueur_rose = { 2.6691, -1.3654, 6.134 },
				peau = { 2.1134, -0.954, 5.957 },
			},
			BrasD = {
				peau = { -2.4451, -0.7629, 6.9768 },
			},
			BrasG = {
				lueur_cyan = { 2.8632, -1.0742, 7.5899 },
				peau = { 2.4531, -0.7599, 7.1613 },
			},
			Corps = {
				lueur_cyan = { 0, -0.4919, 5.5614 },
				lueur_rose = { 0, 0.1924, 7.2217 },
				peau = { 0, 0.1972, 4.4161 },
			},
			Tete = {
				lueur_rose = { 0, -0.2153, 9.2835 },
				peau = { 0, 0.0136, 9.2205 },
			},
		},
	},
	serpent_a_plumes_solaire = {
		morphotype = "Serpentiforme",
		hauteur = 9,
		style = "morsure",
		allure = "rampant",
		squelette = {
			{ "Tete", "Racine" },
			{ "S1", "Tete" },
			{ "Machoire", "Tete" },
			{ "S2", "S1" },
			{ "S3", "S2" },
			{ "S4", "S3" },
			{ "S5", "S4" },
			{ "S6", "S5" },
			{ "S7", "S6" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Tete = { 0, -0.6152, 6.2673 },
			S1 = { 0, -0.6152, 6.2673 },
			Machoire = { 0, -0.5704, 6.3569 },
			S2 = { 0, -0.436, 4.4306 },
			S3 = { 0, -1.1528, 2.9522 },
			S4 = { 0, -0.1672, 1.5634 },
			S5 = { 1.502, 0.513, 1.0131 },
			S6 = { -0.0503, -2.1185, 0.7443 },
			S7 = { -1.8388, 1.3895, 0.6099 },
		},
		parties = {
			Machoire = {
				peau = { 0, -1.3521, 5.9365 },
			},
			S1 = {
				peau = { -0.0017, -0.0625, 5.2036 },
			},
			S2 = {
				peau = { 0, -0.7336, 4.3862 },
			},
			S3 = {
				peau = { 0, -0.5256, 2.1706 },
			},
			S4 = {
				peau = { 0.646, 0.4761, 1.2847 },
			},
			S5 = {
				peau = { 1.0571, -0.8783, 1.0598 },
			},
			S6 = {
				peau = { -1.3147, -0.4665, 0.8691 },
			},
			S7 = {
				peau = { 0.473, 1.2183, 1.4084 },
			},
			Tete = {
				peau = { 0.0404, -0.9825, 6.727 },
			},
		},
	},
	serpent_devoreur_daurore = {
		morphotype = "Serpentiforme",
		hauteur = 15,
		style = "morsure",
		allure = "glissant",
		squelette = {
			{ "Tete", "Racine" },
			{ "S1", "Tete" },
			{ "Machoire", "Tete" },
			{ "S2", "S1" },
			{ "S3", "S2" },
			{ "S4", "S3" },
			{ "S5", "S4" },
			{ "S6", "S5" },
			{ "S7", "S6" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Tete = { -0.1151, -0.6808, 11.045 },
			S1 = { -0.1151, -0.2638, 10.7206 },
			Machoire = { -0.1151, -0.6345, 10.906 },
			S2 = { -0.1151, 0.3196, 9.5194 },
			S3 = { -0.1151, 0.1069, 7.2919 },
			S4 = { -0.1151, 1.1726, 4.6044 },
			S5 = { -0.1151, 1.1726, 2.1024 },
			S6 = { -2.7635, -1.5234, 1.3714 },
			S7 = { 3.0951, -1.7997, 0.918 },
		},
		parties = {
			Machoire = {
				lueur = { -0.1151, -2.4495, 10.0753 },
				peau = { -0.1151, -1.4869, 10.2409 },
			},
			S1 = {
				peau = { -0.1151, 0.5722, 10.4709 },
			},
			S2 = {
				peau = { -0.1151, 0.5718, 8.7255 },
			},
			S3 = {
				peau = { -0.1151, 1.1049, 5.6871 },
			},
			S4 = {
				lueur = { -0.1151, -2.6559, 5.2531 },
				peau = { -0.3368, 0.0837, 4.5598 },
			},
			S5 = {
				peau = { -0.1192, -0.693, 1.8963 },
			},
			S6 = {
				peau = { 0, 1.0502, 1.5896 },
			},
			S7 = {
				peau = { -0.2864, -0.4165, 1.1211 },
			},
			Tete = {
				lueur = { -0.1151, -2.4704, 11.9084 },
				peau = { -0.1151, -1.6227, 12.3043 },
			},
		},
	},
	sirene_abyssale = {
		morphotype = "Flottant",
		hauteur = 7.5,
		style = "tentacule",
		allure = "glissant",
		squelette = { { "Corps", "Racine" }, { "Tete", "Corps" }, { "BrasG", "Corps" }, { "BrasD", "Corps" } },
		pivots = {
			Racine = { 0, 0, 0 },
			Corps = { 0, -0.4972, 3.6407 },
			Tete = { 0, -0.5462, 5.4052 },
			BrasG = { 0.6078, -0.4972, 4.8661 },
			BrasD = { -0.6078, -0.4972, 4.8661 },
		},
		parties = {
			BrasD = {
				lueur_chant = { -1.3773, -1.5755, 4.2677 },
				peau = { -1.3379, -0.9371, 3.9883 },
			},
			BrasG = {
				peau = { 1.0981, -0.8606, 4.035 },
			},
			Corps = {
				lueur_chant = { 0, -0.9383, 4.5426 },
				peau = { 0, 0.2639, 2.6907 },
			},
			Tete = {
				lueur_chant = { 0, 0.2184, 5.3317 },
				lueur_oeil = { 0, -1.0558, 6.1003 },
				peau = { 0.0011, 0.1061, 5.396 },
			},
		},
	},
	sorciere_des_vases = {
		morphotype = "Bipede",
		hauteur = 6,
		style = "crachat",
		allure = "boiteux",
		squelette = {
			{ "Bassin", "Racine" },
			{ "Poitrine", "Bassin" },
			{ "HancheG", "Bassin" },
			{ "HancheD", "Bassin" },
			{ "Cou", "Poitrine" },
			{ "EpauleG", "Poitrine" },
			{ "EpauleD", "Poitrine" },
			{ "GenouG", "HancheG" },
			{ "GenouD", "HancheD" },
			{ "Tete", "Cou" },
			{ "CoudeG", "EpauleG" },
			{ "CoudeD", "EpauleD" },
			{ "PiedG", "GenouG" },
			{ "PiedD", "GenouD" },
			{ "MainG", "CoudeG" },
			{ "MainD", "CoudeD" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { -0.076, 0.4899, 1.7062 },
			Poitrine = { -0.076, 0.4899, 2.3715 },
			HancheG = { 0.3517, 0.4424, 1.5161 },
			HancheD = { -0.5038, 0.4424, 1.5161 },
			Cou = { -0.076, 0.0622, 3.227 },
			EpauleG = { 0.6844, 0.2998, 2.9894 },
			EpauleD = { -0.8365, 0.2998, 2.9894 },
			GenouG = { 0.3992, 0.2523, 0.8507 },
			GenouD = { -0.5513, 0.2523, 0.8507 },
			Tete = { -0.076, -0.1755, 3.4171 },
			CoudeG = { 1.2072, 0.0622, 2.5141 },
			CoudeD = { -1.3593, 0.0622, 2.5141 },
			PiedG = { 0.3992, 0.3473, 0.2328 },
			PiedD = { -0.5513, 0.3473, 0.2328 },
			MainG = { 1.3022, -0.5082, 2.6567 },
			MainD = { -1.4543, -0.5082, 2.6567 },
		},
		parties = {
			Bassin = {
				lueur = { 1.2072, -0.0888, 2.2873 },
				peau = { 0.2067, 0.5241, 1.2919 },
			},
			Cou = {
				peau = { -0.076, 0.0219, 3.4093 },
			},
			CoudeD = {
				peau = { -1.4115, -0.1945, 2.4169 },
			},
			CoudeG = {
				peau = { 1.2595, -0.1945, 2.4169 },
			},
			EpauleD = {
				peau = { -1.0512, 0.2068, 2.7892 },
			},
			EpauleG = {
				peau = { 0.8991, 0.2068, 2.7892 },
			},
			GenouD = {
				peau = { -0.5513, 0.2835, 0.5751 },
			},
			GenouG = {
				peau = { 0.3992, 0.2835, 0.5751 },
			},
			HancheD = {
				peau = { -0.5038, 0.3795, 1.2295 },
			},
			HancheG = {
				peau = { 0.3517, 0.3795, 1.2295 },
			},
			MainD = {
				lueur = { -1.5018, -0.5937, 4.2242 },
				peau = { -1.5018, -0.7621, 2.7538 },
			},
			MainG = {
				peau = { 1.2699, -0.8143, 2.5673 },
			},
			PiedD = {
				peau = { -0.593, -0.0718, 0.2078 },
			},
			PiedG = {
				peau = { 0.4409, -0.0718, 0.2078 },
			},
			Poitrine = {
				lueur = { -0.076, 1.4119, 2.6282 },
				peau = { -0.0624, 0.4805, 2.8169 },
			},
			Tete = {
				lueur = { -0.1473, -0.8456, 3.9684 },
				peau = { -0.076, -0.0804, 4.5061 },
			},
		},
	},
	souverain_des_etoiles = {
		morphotype = "Bipede",
		hauteur = 13,
		style = "lame",
		allure = "lourd",
		squelette = {
			{ "Bassin", "Racine" },
			{ "Poitrine", "Bassin" },
			{ "HancheG", "Bassin" },
			{ "HancheD", "Bassin" },
			{ "Cou", "Poitrine" },
			{ "EpauleG", "Poitrine" },
			{ "EpauleD", "Poitrine" },
			{ "GenouG", "HancheG" },
			{ "GenouD", "HancheD" },
			{ "Anneau1", "Poitrine" },
			{ "Anneau2", "Poitrine" },
			{ "Anneau3", "Poitrine" },
			{ "Tete", "Cou" },
			{ "CoudeG", "EpauleG" },
			{ "CoudeD", "EpauleD" },
			{ "PiedG", "GenouG" },
			{ "PiedD", "GenouD" },
			{ "MainG", "CoudeG" },
			{ "MainD", "CoudeD" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0.6705, 0, 5.1123 },
			Poitrine = { 0.6705, 0, 6.0626 },
			HancheG = { 1.4783, 0, 4.9222 },
			HancheD = { -0.1373, 0, 4.9222 },
			Cou = { 0.6705, 0, 8.9136 },
			EpauleG = { 2.5712, 0, 8.2959 },
			EpauleD = { -1.2301, 0, 8.2959 },
			GenouG = { 1.7634, -0.1425, 2.7365 },
			GenouD = { -0.4224, -0.1425, 2.7365 },
			Anneau1 = { 0.6705, 0, 7.5831 },
			Anneau2 = { 0.6705, 0, 7.5831 },
			Anneau3 = { 0.6705, 0, 6.8229 },
			Tete = { 0.6705, 0, 9.2462 },
			CoudeG = { 3.3314, 0.0475, 6.9179 },
			CoudeD = { -2.1329, -0.0475, 6.9654 },
			PiedG = { 1.9535, 0.0475, 0.7408 },
			PiedD = { -0.6124, 0.0475, 0.7408 },
			MainG = { 3.6641, -0.4276, 5.635 },
			MainD = { -2.418, -0.9028, 6.2052 },
		},
		parties = {
			Anneau1 = {
				lueur_blanc = { -1.3851, -1.2422, 6.0796 },
				peau = { 0.6706, 0, 7.5883 },
			},
			Anneau2 = {
				lueur_blanc = { -1.3851, -1.2706, 8.5947 },
				peau = { 0.6705, 0, 7.4607 },
			},
			Anneau3 = {
				lueur_blanc = { -1.6135, -1.299, 6.2989 },
				peau = { 0.6706, 0, 6.9102 },
			},
			Bassin = {
				lueur_cyan = { 0.6705, -1.0549, 4.9875 },
				peau = { 0.6705, -0.1961, 4.3427 },
			},
			Cou = {
				peau = { 0.6705, 0, 9.0502 },
			},
			CoudeD = {
				peau = { -2.3239, -0.4362, 6.8933 },
			},
			CoudeG = {
				peau = { 3.5305, -0.2233, 6.6864 },
			},
			EpauleD = {
				peau = { -1.633, -0.0162, 7.6905 },
			},
			EpauleG = {
				peau = { 2.9367, 0.0088, 7.6824 },
			},
			GenouD = {
				peau = { -0.5638, -0.1394, 2.2057 },
			},
			GenouG = {
				peau = { 1.9032, -0.1394, 2.2072 },
			},
			HancheD = {
				peau = { -0.2307, -0.0392, 3.9687 },
			},
			HancheG = {
				peau = { 1.5692, -0.0392, 3.9633 },
			},
			MainD = {
				lueur_blanc = { -2.7792, -1.473, 11.432 },
				lueur_cyan = { -2.6081, -1.2069, 9.3412 },
				lueur_orange = { -2.6081, -0.9978, 11.2419 },
				lueur_rose = { -2.6144, -0.9978, 11.2384 },
				peau = { -2.6081, -0.9993, 6.6566 },
			},
			MainG = {
				peau = { 3.6695, -0.5033, 5.4377 },
			},
			PiedD = {
				peau = { -0.6124, -0.3871, 0.5043 },
			},
			PiedG = {
				peau = { 1.9535, -0.3871, 0.5043 },
			},
			Poitrine = {
				lueur_blanc = { 0.7228, 0.081, 4.8246 },
				lueur_cyan = { 0.7418, 0.1872, 5.9445 },
				lueur_rose = { 1.0507, 1.5569, 3.3542 },
				peau = { 0.7308, 0.0866, 5.5425 },
			},
			Tete = {
				lueur_cyan = { 0.6705, -1.0981, 10.4756 },
				peau = { 0.6705, -0.1545, 10.6103 },
			},
		},
	},
	souverain_des_fosses = {
		morphotype = "Bipede",
		hauteur = 14.5,
		style = "lame",
		allure = "glissant",
		squelette = {
			{ "Bassin", "Racine" },
			{ "Poitrine", "Bassin" },
			{ "HancheG", "Bassin" },
			{ "HancheD", "Bassin" },
			{ "Cou", "Poitrine" },
			{ "EpauleG", "Poitrine" },
			{ "EpauleD", "Poitrine" },
			{ "GenouG", "HancheG" },
			{ "GenouD", "HancheD" },
			{ "Tete", "Cou" },
			{ "CoudeG", "EpauleG" },
			{ "CoudeD", "EpauleD" },
			{ "PiedG", "GenouG" },
			{ "PiedD", "GenouD" },
			{ "MainG", "CoudeG" },
			{ "MainD", "CoudeD" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0.4895, 0.0372, 3.4229 },
			Poitrine = { 0.4895, 0.0372, 5.1719 },
			HancheG = { 1.4612, 0.0372, 3.0342 },
			HancheD = { -0.4821, 0.0372, 3.0342 },
			Cou = { 0.4895, 0.0372, 8.4756 },
			EpauleG = { 2.8216, 0.0372, 7.8926 },
			EpauleD = { -1.8425, 0.0372, 7.8926 },
			GenouG = { 1.5584, 0.0372, 2.0626 },
			GenouD = { -0.5793, 0.0372, 2.0626 },
			Tete = { 0.4895, -0.0599, 9.0586 },
			CoudeG = { 3.9876, 0.0372, 6.3865 },
			CoudeD = { -3.2028, -0.0599, 6.4351 },
			PiedG = { 1.6555, 0.0372, 0.8965 },
			PiedD = { -0.6765, 0.0372, 0.8965 },
			MainG = { 4.1333, -0.8859, 5.2691 },
			MainD = { -3.3486, -1.1774, 6.7752 },
		},
		parties = {
			Bassin = {
				lueur = { 0.4895, -1.3533, 3.0674 },
				peau = { 0.4153, 0, 2.6345 },
			},
			CoudeD = {
				peau = { -3.3941, -0.4134, 6.6392 },
			},
			CoudeG = {
				peau = { 4.1845, -0.3326, 5.9206 },
			},
			EpauleD = {
				peau = { -2.37, 0.0372, 7.9285 },
			},
			EpauleG = {
				peau = { 3.3504, 0.0372, 7.9201 },
			},
			MainD = {
				lueur = { -3.3837, -1.809, 10.1677 },
				peau = { -3.3972, -1.3312, 7.7226 },
			},
			MainG = {
				peau = { 3.9391, -1.4512, 4.5932 },
			},
			Poitrine = {
				peau = { 0.4895, 0.1354, 6.2161 },
			},
			Tete = {
				lueur = { 0.4895, -0.478, 12.1797 },
				peau = { 0.4895, -0.2971, 9.7517 },
			},
		},
	},
	sphinge_des_enigmes = {
		morphotype = "Quadrupede",
		hauteur = 8,
		style = "griffes",
		allure = "standard",
		squelette = {
			{ "Bassin", "Racine" },
			{ "Colonne", "Bassin" },
			{ "Queue1", "Bassin" },
			{ "HancheArG", "Bassin" },
			{ "HancheArD", "Bassin" },
			{ "Poitrine", "Colonne" },
			{ "Queue2", "Queue1" },
			{ "GenouArG", "HancheArG" },
			{ "GenouArD", "HancheArD" },
			{ "Cou", "Poitrine" },
			{ "EpauleAvG", "Poitrine" },
			{ "PatteArG", "GenouArG" },
			{ "EpauleAvD", "Poitrine" },
			{ "PatteArD", "GenouArD" },
			{ "AileG", "Poitrine" },
			{ "AileD", "Poitrine" },
			{ "Tete", "Cou" },
			{ "CoudeAvG", "EpauleAvG" },
			{ "CoudeAvD", "EpauleAvD" },
			{ "Machoire", "Tete" },
			{ "PatteAvG", "CoudeAvG" },
			{ "PatteAvD", "CoudeAvD" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.453, 2.2465 },
			Colonne = { 0, -0.4491, 2.3368 },
			Queue1 = { 0, 1.2649, 2.2465 },
			HancheArG = { 0.857, 0.6785, 2.0661 },
			HancheArD = { -0.857, 0.6785, 2.0661 },
			Poitrine = { 0, -1.4415, 2.6976 },
			Queue2 = { 0, 2.2572, 1.7955 },
			GenouArG = { 1.1006, -0.1334, 1.2993 },
			GenouArD = { -1.1006, -0.1334, 1.2993 },
			Cou = { 0, -1.8925, 4.141 },
			EpauleAvG = { 0.7668, -1.8474, 2.6074 },
			PatteArG = { 1.0826, 0.6334, 0.307 },
			EpauleAvD = { -0.7668, -1.8474, 2.6074 },
			PatteArD = { -1.0826, 0.6334, 0.307 },
			AileG = { 0.6766, -1.1708, 3.6899 },
			AileD = { -0.6766, -1.1708, 3.6899 },
			Tete = { 0, -1.9376, 4.8176 },
			CoudeAvG = { 0.857, -1.7572, 1.5248 },
			CoudeAvD = { -0.857, -1.7572, 1.5248 },
			Machoire = { 0, -2.073, 4.998 },
			PatteAvG = { 0.857, -2.1632, 0.4423 },
			PatteAvD = { -0.857, -2.1632, 0.4423 },
		},
		parties = {
			AileD = {
				peau = { -2.4774, -0.6992, 5.0033 },
			},
			AileG = {
				peau = { 2.4774, -0.6992, 5.0033 },
			},
			Bassin = {
				peau = { 0, 0.4496, 2.2014 },
			},
			Colonne = {
				peau = { -0.0017, -0.7993, 2.3998 },
			},
			Cou = {
				peau = { -0.0014, -1.9106, 4.5606 },
			},
			CoudeAvD = {
				peau = { -0.8587, -1.9693, 1.0534 },
			},
			CoudeAvG = {
				peau = { 0.8553, -1.9693, 1.0534 },
			},
			EpauleAvD = {
				peau = { -0.8331, -1.8473, 2.1802 },
			},
			EpauleAvG = {
				peau = { 0.8331, -1.8473, 2.1802 },
			},
			GenouArD = {
				peau = { -1.1149, 0.4203, 0.8627 },
			},
			GenouArG = {
				peau = { 1.1149, 0.4203, 0.8627 },
			},
			HancheArD = {
				peau = { -0.9566, 0.4233, 1.8047 },
			},
			HancheArG = {
				peau = { 0.9589, 0.4233, 1.8047 },
			},
			Machoire = {
				peau = { 0, -2.523, 4.9398 },
			},
			PatteArD = {
				peau = { -1.0793, 0.3382, 0.196 },
			},
			PatteArG = {
				peau = { 1.0793, 0.3382, 0.196 },
			},
			PatteAvD = {
				peau = { -0.8522, -2.4857, 0.2106 },
			},
			PatteAvG = {
				peau = { 0.8522, -2.4857, 0.2106 },
			},
			Poitrine = {
				lueur = { -0.0024, -2.242, 5.445 },
				peau = { 0, -1.6598, 3.1228 },
			},
			Queue1 = {
				peau = { 0.0116, 1.7183, 2.0862 },
			},
			Queue2 = {
				lueur = { 0, 2.9429, 2.878 },
				peau = { 0, 2.6376, 2.2166 },
			},
			Tete = {
				lueur = { 0, -2.7061, 6.0749 },
				peau = { 0, -2.0011, 5.3507 },
			},
		},
	},
	statue_lanciere = {
		morphotype = "Massif",
		hauteur = 15,
		style = "lame",
		allure = "lourd",
		squelette = {
			{ "Bassin", "Racine" },
			{ "Poitrine", "Bassin" },
			{ "HancheG", "Bassin" },
			{ "HancheD", "Bassin" },
			{ "Tete", "Poitrine" },
			{ "EpauleG", "Poitrine" },
			{ "EpauleD", "Poitrine" },
			{ "GenouG", "HancheG" },
			{ "GenouD", "HancheD" },
			{ "CoudeG", "EpauleG" },
			{ "CoudeD", "EpauleD" },
			{ "PiedG", "GenouG" },
			{ "PiedD", "GenouD" },
			{ "PoingG", "CoudeG" },
			{ "PoingD", "CoudeD" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0, 4.9682 },
			Poitrine = { 0, 0, 5.7738 },
			HancheG = { 1.0069, 0, 4.7669 },
			HancheD = { -1.0069, 0, 4.7669 },
			Tete = { 0, -0.3524, 9.298 },
			EpauleG = { 2.3663, 0, 8.6938 },
			EpauleD = { -2.3663, 0, 8.6938 },
			GenouG = { 1.2083, -0.1007, 2.8537 },
			GenouD = { -1.2083, -0.1007, 2.8537 },
			CoudeG = { 3.4739, 0.1007, 6.8814 },
			CoudeD = { -3.5242, 0.2014, 6.9821 },
			PiedG = { 1.2586, 0.1007, 1.0413 },
			PiedD = { -1.2586, 0.1007, 1.0413 },
			PoingG = { 3.7759, -0.6041, 5.0689 },
			PoingD = { -3.8766, -1.8628, 6.5793 },
		},
		parties = {
			Bassin = {
				peau = { 0, -0.0993, 4.1255 },
			},
			CoudeD = {
				peau = { -3.7196, -0.7457, 6.7561 },
			},
			CoudeG = {
				peau = { 3.642, -0.2895, 6.0485 },
			},
			EpauleD = {
				peau = { -2.8867, 0, 8.1419 },
			},
			EpauleG = {
				peau = { 2.8599, 0, 8.1014 },
			},
			GenouD = {
				lueur = { -1.2162, -0.6461, 1.8537 },
				peau = { -1.2586, -0.0835, 2.1226 },
			},
			GenouG = {
				lueur = { 1.2162, -0.6461, 1.8537 },
				peau = { 1.2586, -0.0835, 2.1226 },
			},
			HancheD = {
				peau = { -1.0275, -0.0885, 3.8437 },
			},
			HancheG = {
				peau = { 1.0275, -0.0885, 3.8437 },
			},
			PiedD = {
				peau = { -1.303, -0.151, 0.581 },
			},
			PiedG = {
				peau = { 1.303, -0.151, 0.581 },
			},
			PoingD = {
				lueur = { -4.1523, -2.8577, 12.0929 },
				peau = { -4.1799, -2.5813, 7.7321 },
			},
			PoingG = {
				peau = { 3.6431, -0.7815, 4.1152 },
			},
			Poitrine = {
				lueur = { 0, 0.3062, 9.8231 },
				peau = { 0, 0.4749, 9.2382 },
			},
			Tete = {
				lueur = { 0, -1.5418, 10.7559 },
				peau = { 0, -0.4595, 11.1991 },
			},
		},
	},
	sylvain_ronceux = {
		morphotype = "BipedeBestial",
		hauteur = 5.5,
		style = "griffes",
		allure = "lourd",
		squelette = {
			{ "Bassin", "Racine" },
			{ "Poitrine", "Bassin" },
			{ "HancheG", "Bassin" },
			{ "HancheD", "Bassin" },
			{ "Cou", "Poitrine" },
			{ "EpauleG", "Poitrine" },
			{ "EpauleD", "Poitrine" },
			{ "GenouG", "HancheG" },
			{ "GenouD", "HancheD" },
			{ "Coeur", "Poitrine" },
			{ "Tete", "Cou" },
			{ "CoudeG", "EpauleG" },
			{ "CoudeD", "EpauleD" },
			{ "PiedG", "GenouG" },
			{ "PiedD", "GenouD" },
			{ "Machoire", "Tete" },
			{ "MainG", "CoudeG" },
			{ "MainD", "CoudeD" },
			{ "Couronne", "Tete" },
			{ "Fouet1G", "CoudeG" },
			{ "Fouet2G", "Fouet1G" },
			{ "Fouet3G", "Fouet2G" },
			{ "RoseG", "Fouet3G" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0, 1.6743 },
			Poitrine = { 0, 0, 2.0293 },
			HancheG = { 0.493, 0.0493, 1.556 },
			HancheD = { -0.493, 0.0493, 1.556 },
			Cou = { 0, -0.2465, 3.3308 },
			EpauleG = { 1.0846, 0.0197, 3.1336 },
			EpauleD = { -1.0846, 0.0197, 3.1336 },
			GenouG = { 0.7888, -0.0592, 0.9841 },
			GenouD = { -0.7888, -0.0592, 0.9841 },
			Coeur = { 0, -0.7691, 2.5913 },
			Tete = { 0, -0.7691, 3.7449 },
			CoudeG = { 1.4199, 0.1183, 2.2462 },
			CoudeD = { -1.4199, 0.1183, 2.2462 },
			PiedG = { 0.848, 0.0592, 0.4122 },
			PiedD = { -0.848, 0.0592, 0.4122 },
			Machoire = { 0, -0.8381, 3.5773 },
			MainG = { 1.834, -0.355, 1.4771 },
			MainD = { -1.834, -0.355, 1.4771 },
			Couronne = { 0, -0.5916, 4.514 },
			Fouet1G = { 1.9901, -0.5745, 1.7244 },
			Fouet2G = { 1.5086, -0.9367, 1.1418 },
			Fouet3G = { 1.7255, -0.9663, 0.4911 },
			RoseG = { 2.5242, -0.8874, 0.8855 },
		},
		parties = {
			Bassin = {
				peau = { 0, 0.0231, 1.6373 },
			},
			Coeur = {
				lueur_creme = { 0, -0.6836, 2.6058 },
				lueur_rose = { 0, -0.612, 2.5791 },
				lueur_rose_c = { 0, -0.665, 2.5916 },
			},
			Cou = {
				peau = { 0, -0.3153, 3.5088 },
			},
			CoudeD = {
				peau = { -1.5649, -0.1065, 1.9616 },
			},
			CoudeG = {
				peau = { 1.6202, -0.0933, 1.9572 },
			},
			Couronne = {
				peau = { 0, -0.3913, 4.6451 },
			},
			EpauleD = {
				peau = { -1.339, 0.0374, 3.168 },
			},
			EpauleG = {
				peau = { 1.339, 0.0374, 3.168 },
			},
			Fouet1G = {
				peau = { 1.7127, -0.7734, 1.453 },
			},
			Fouet2G = {
				peau = { 1.5316, -0.9526, 0.7942 },
			},
			Fouet3G = {
				peau = { 2.1194, -0.9483, 0.572 },
			},
			GenouD = {
				peau = { -0.8261, -0.0316, 0.6931 },
			},
			GenouG = {
				peau = { 0.8261, -0.0316, 0.6931 },
			},
			HancheD = {
				peau = { -0.5893, -0.0178, 1.332 },
			},
			HancheG = {
				peau = { 0.5893, -0.0178, 1.332 },
			},
			Machoire = {
				peau = { 0, -1.0371, 3.3406 },
			},
			MainD = {
				peau = { -1.8472, -0.6151, 1.1929 },
			},
			MainG = {
				peau = { 1.8427, -0.4469, 1.1963 },
			},
			PiedD = {
				peau = { -0.891, -0.2833, 0.2829 },
			},
			PiedG = {
				peau = { 0.891, -0.2833, 0.2829 },
			},
			Poitrine = {
				lueur_rose = { 0.0212, -0.5103, 2.7464 },
				peau = { 0, 0.2252, 2.9567 },
			},
			RoseG = {
				peau = { 2.5228, -0.9159, 1.0126 },
			},
			Tete = {
				lueur_creme = { 0, -1.3764, 3.7028 },
				lueur_or = { 0, -1.3015, 3.703 },
				peau = { 0, -0.9909, 4.4746 },
			},
		},
	},
	taupe_mineuse = {
		morphotype = "Bipede",
		hauteur = 5,
		style = "griffes",
		allure = "trot",
		squelette = {
			{ "Bassin", "Racine" },
			{ "Poitrine", "Bassin" },
			{ "HancheG", "Bassin" },
			{ "HancheD", "Bassin" },
			{ "Cou", "Poitrine" },
			{ "EpauleG", "Poitrine" },
			{ "EpauleD", "Poitrine" },
			{ "GenouG", "HancheG" },
			{ "GenouD", "HancheD" },
			{ "Tete", "Cou" },
			{ "CoudeG", "EpauleG" },
			{ "CoudeD", "EpauleD" },
			{ "PiedG", "GenouG" },
			{ "PiedD", "GenouD" },
			{ "MainG", "CoudeG" },
			{ "MainD", "CoudeD" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, -0.0289, 1.064 },
			Poitrine = { 0, -0.0289, 1.7393 },
			HancheG = { 0.6753, -0.0289, 1.064 },
			HancheD = { -0.6753, -0.0289, 1.064 },
			Cou = { 0, -0.0772, 2.5111 },
			EpauleG = { 1.2059, -0.1254, 2.2699 },
			EpauleD = { -1.2059, -0.1254, 2.2699 },
			GenouG = { 0.7235, -0.1254, 0.7553 },
			GenouD = { -0.7235, -0.1254, 0.7553 },
			Tete = { 0, -0.1254, 2.6558 },
			CoudeG = { 1.7847, -0.3184, 1.884 },
			CoudeD = { -1.7847, -0.3184, 1.884 },
			PiedG = { 0.7525, -0.1736, 0.4659 },
			PiedD = { -0.7525, -0.1736, 0.4659 },
			MainG = { 2.0259, -0.656, 1.4981 },
			MainD = { -2.0259, -0.656, 1.4981 },
		},
		parties = {
			Bassin = {
				peau = { 0, 0.0064, 1.1836 },
			},
			Cou = {
				peau = { -0.0022, -0.321, 2.0364 },
			},
			CoudeD = {
				peau = { -1.9121, -0.4834, 1.6989 },
			},
			CoudeG = {
				peau = { 1.9121, -0.4834, 1.6989 },
			},
			EpauleD = {
				peau = { -1.4293, -0.1527, 2.1816 },
			},
			EpauleG = {
				peau = { 1.4293, -0.1527, 2.1816 },
			},
			GenouD = {
				peau = { -0.7426, -0.1265, 0.6268 },
			},
			GenouG = {
				peau = { 0.7426, -0.1265, 0.6268 },
			},
			HancheD = {
				peau = { -0.698, -0.044, 0.9571 },
			},
			HancheG = {
				peau = { 0.698, -0.044, 0.9571 },
			},
			MainD = {
				peau = { -2.2675, -0.8654, 0.9655 },
			},
			MainG = {
				peau = { 2.2675, -0.8654, 0.9655 },
			},
			PiedD = {
				peau = { -0.82, -0.6985, 0.3339 },
			},
			PiedG = {
				peau = { 0.82, -0.6985, 0.3339 },
			},
			Poitrine = {
				peau = { 0, 0.4004, 2.1546 },
			},
			Tete = {
				lueur_braise = { 0, -1.6882, 4.704 },
				lueur_flamme = { 0, -1.7944, 4.6045 },
				peau = { 0, -0.6202, 3.278 },
			},
		},
	},
	taureau_dobsidienne = {
		morphotype = "Quadrupede",
		hauteur = 5,
		style = "corne",
		allure = "lourd",
		squelette = {
			{ "Bassin", "Racine" },
			{ "Colonne", "Bassin" },
			{ "Queue1", "Bassin" },
			{ "HancheArG", "Bassin" },
			{ "HancheArD", "Bassin" },
			{ "Poitrine", "Colonne" },
			{ "Queue2", "Queue1" },
			{ "GenouArG", "HancheArG" },
			{ "GenouArD", "HancheArD" },
			{ "Cou", "Poitrine" },
			{ "EpauleAvG", "Poitrine" },
			{ "PatteArG", "GenouArG" },
			{ "EpauleAvD", "Poitrine" },
			{ "PatteArD", "GenouArD" },
			{ "Tete", "Cou" },
			{ "CoudeAvG", "EpauleAvG" },
			{ "CoudeAvD", "EpauleAvD" },
			{ "Machoire", "Tete" },
			{ "PatteAvG", "CoudeAvG" },
			{ "PatteAvD", "CoudeAvD" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 1.3487, 2.4756 },
			Colonne = { 0, 0.5235, 2.659 },
			Queue1 = { 0, 2.0822, 2.8424 },
			HancheArG = { 0.8711, 1.5779, 2.2923 },
			HancheArD = { -0.8711, 1.5779, 2.2923 },
			Poitrine = { 0, -0.3018, 2.7507 },
			Queue2 = { 0, 2.6323, 2.7507 },
			GenouArG = { 1.0269, 1.2111, 1.4671 },
			GenouArD = { -1.0269, 1.2111, 1.4671 },
			Cou = { 0, -1.0353, 2.9341 },
			EpauleAvG = { 1.0544, -0.5768, 2.3381 },
			PatteArG = { 1.0269, 1.6237, 0.4585 },
			EpauleAvD = { -1.0544, -0.5768, 2.3381 },
			PatteArD = { -1.0269, 1.6237, 0.4585 },
			Tete = { 0, -1.5854, 3.0258 },
			CoudeAvG = { 1.1461, -0.5768, 1.3295 },
			CoudeAvD = { -1.1461, -0.5768, 1.3295 },
			Machoire = { 0, -1.8605, 2.5673 },
			PatteAvG = { 1.1461, -0.6685, 0.5043 },
			PatteAvD = { -1.1461, -0.6685, 0.5043 },
		},
		parties = {
			Bassin = {
				peau = { 0, 1.3934, 2.8096 },
			},
			Colonne = {
				lueur_lave = { 0, 0.9643, 2.731 },
				peau = { 0, 0.203, 2.7254 },
			},
			Cou = {
				peau = { 0, -1.0715, 3.1556 },
			},
			CoudeAvD = {
				peau = { -1.1674, -0.6362, 1.078 },
			},
			CoudeAvG = {
				peau = { 1.1674, -0.6362, 1.078 },
			},
			EpauleAvD = {
				peau = { -1.2359, -0.5791, 2.157 },
			},
			EpauleAvG = {
				peau = { 1.2359, -0.5791, 2.157 },
			},
			GenouArD = {
				peau = { -1.1399, 1.5717, 1.0858 },
			},
			GenouArG = {
				peau = { 1.1399, 1.5717, 1.0858 },
			},
			HancheArD = {
				peau = { -1.0349, 1.4818, 2.0215 },
			},
			HancheArG = {
				peau = { 1.0349, 1.4818, 2.0215 },
			},
			Machoire = {
				peau = { 0, -2.3431, 2.4296 },
			},
			PatteArD = {
				lueur_lave = { -1.0269, 1.5137, 0.0917 },
				peau = { -1.0269, 1.5137, 0.3265 },
			},
			PatteArG = {
				lueur_lave = { 1.0269, 1.5137, 0.0917 },
				peau = { 1.0269, 1.5137, 0.3265 },
			},
			PatteAvD = {
				lueur_lave = { -1.1461, -0.7877, 0.0917 },
				peau = { -1.1461, -0.7957, 0.3264 },
			},
			PatteAvG = {
				lueur_lave = { 1.1461, -0.7877, 0.0917 },
				peau = { 1.1461, -0.7957, 0.3264 },
			},
			Poitrine = {
				lueur_lave = { 0, -0.4327, 2.6642 },
				peau = { 0, -0.3992, 3.2255 },
			},
			Queue1 = {
				peau = { 0, 2.4088, 2.7917 },
			},
			Queue2 = {
				lueur_lave = { 0, 3.0174, 1.8217 },
				lueur_or = { 0, 3.006, 1.8548 },
				peau = { 0, 2.8121, 2.4098 },
			},
			Tete = {
				lueur_lave = { 0, -2.5575, 3.7226 },
				lueur_or = { 0, -2.3079, 3.6026 },
				peau = { 0, -2.3606, 3.0739 },
			},
		},
	},
	tetard_vaseux = {
		morphotype = "BipedeBestial",
		hauteur = 3.5,
		style = "crachat",
		allure = "bondissant",
		squelette = {
			{ "Bassin", "Racine" },
			{ "Poitrine", "Bassin" },
			{ "HancheG", "Bassin" },
			{ "HancheD", "Bassin" },
			{ "Queue1", "Bassin" },
			{ "Cou", "Poitrine" },
			{ "EpauleG", "Poitrine" },
			{ "EpauleD", "Poitrine" },
			{ "GenouG", "HancheG" },
			{ "GenouD", "HancheD" },
			{ "Queue2", "Queue1" },
			{ "Tete", "Cou" },
			{ "CoudeG", "EpauleG" },
			{ "CoudeD", "EpauleD" },
			{ "PiedG", "GenouG" },
			{ "PiedD", "GenouD" },
			{ "Machoire", "Tete" },
			{ "MainG", "CoudeG" },
			{ "MainD", "CoudeD" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, -0.4649, 1.0402 },
			Poitrine = { 0, -0.6546, 1.4196 },
			HancheG = { 0.7588, -0.5597, 0.9453 },
			HancheD = { -0.7588, -0.5597, 0.9453 },
			Queue1 = { 0, 0.3413, 1.3247 },
			Cou = { 0, -0.8443, 1.7041 },
			EpauleG = { 1.0907, -0.8443, 1.3721 },
			EpauleD = { -1.0907, -0.8443, 1.3721 },
			GenouG = { 1.0907, -0.8443, 0.6134 },
			GenouD = { -1.0907, -0.8443, 0.6134 },
			Queue2 = { 0, 1.2423, 1.3247 },
			Tete = { 0, -0.9391, 1.8464 },
			CoudeG = { 1.3752, -0.9865, 1.0876 },
			CoudeD = { -1.3752, -0.9865, 1.0876 },
			PiedG = { 1.0433, -0.8443, 0.234 },
			PiedD = { -1.0433, -0.8443, 0.234 },
			Machoire = { 0, -0.6546, 1.467 },
			MainG = { 1.5175, -1.1288, 0.8505 },
			MainD = { -1.5175, -1.1288, 0.8505 },
		},
		parties = {
			Bassin = {
				peau = { 0, -0.3489, 1.4377 },
			},
			Cou = {
				peau = { 0, -0.972, 1.825 },
			},
			CoudeD = {
				peau = { -1.4159, -1.0359, 1.0192 },
			},
			CoudeG = {
				peau = { 1.4159, -1.0359, 1.0192 },
			},
			EpauleD = {
				peau = { -1.1555, -0.8722, 1.2992 },
			},
			EpauleG = {
				peau = { 1.1555, -0.8722, 1.2992 },
			},
			GenouD = {
				peau = { -1.1042, -0.8443, 0.4628 },
			},
			GenouG = {
				peau = { 1.1042, -0.8443, 0.4628 },
			},
			HancheD = {
				peau = { -0.8414, -0.6458, 0.8825 },
			},
			HancheG = {
				peau = { 0.8414, -0.6458, 0.8825 },
			},
			Machoire = {
				lueur = { 0, -1.6631, 0.8031 },
				peau = { 0, -1.3515, 1.0444 },
			},
			MainD = {
				peau = { -1.6598, -1.2711, 0.7556 },
			},
			MainG = {
				peau = { 1.6598, -1.2711, 0.7556 },
			},
			PiedD = {
				peau = { -1.1508, -1.2685, 0.1755 },
			},
			PiedG = {
				peau = { 1.1508, -1.2685, 0.1755 },
			},
			Poitrine = {
				peau = { 0, -0.0595, 2.6732 },
			},
			Queue1 = {
				peau = { 0, 0.6594, 1.3721 },
			},
			Queue2 = {
				peau = { 0, 1.6925, 1.5144 },
			},
			Tete = {
				peau = { 0, -1.2261, 2.2251 },
			},
		},
	},
	tete_de_pierre = {
		morphotype = "Massif",
		hauteur = 7,
		style = "coup_poing",
		allure = "lourd",
		squelette = {
			{ "Bassin", "Racine" },
			{ "Poitrine", "Bassin" },
			{ "HancheG", "Bassin" },
			{ "HancheD", "Bassin" },
			{ "Tete", "Poitrine" },
			{ "EpauleG", "Poitrine" },
			{ "EpauleD", "Poitrine" },
			{ "GenouG", "HancheG" },
			{ "GenouD", "HancheD" },
			{ "CoudeG", "EpauleG" },
			{ "CoudeD", "EpauleD" },
			{ "PiedG", "GenouG" },
			{ "PiedD", "GenouD" },
			{ "PoingG", "CoudeG" },
			{ "PoingD", "CoudeD" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.125, 0.9616 },
			Poitrine = { 0, 0.125, 1.338 },
			HancheG = { 0.7999, 0.125, 1.2439 },
			HancheD = { -0.7999, 0.125, 1.2439 },
			Tete = { 0, 0.125, 5.4316 },
			EpauleG = { 1.6468, 0.125, 3.3613 },
			EpauleD = { -1.6468, 0.125, 3.3613 },
			GenouG = { 0.894, 0.125, 0.8205 },
			GenouD = { -0.894, 0.125, 0.8205 },
			CoudeG = { 2.3056, 0.125, 2.4673 },
			CoudeD = { -2.3056, 0.125, 2.4673 },
			PiedG = { 0.9411, 0.078, 0.4911 },
			PiedD = { -0.9411, 0.078, 0.4911 },
			PoingG = { 2.4467, -0.1103, 1.7145 },
			PoingD = { -2.4467, -0.1103, 1.7145 },
		},
		parties = {
			Bassin = {
				peau = { 0, 0.1246, 1.1028 },
			},
			CoudeD = {
				peau = { -2.3688, 0.0219, 2.2824 },
			},
			CoudeG = {
				peau = { 2.3688, 0.0219, 2.2824 },
			},
			EpauleD = {
				peau = { -1.8736, 0.1414, 3.247 },
			},
			EpauleG = {
				peau = { 1.8736, 0.1414, 3.247 },
			},
			GenouD = {
				peau = { -0.8877, 0.1289, 0.6574 },
			},
			GenouG = {
				peau = { 0.8877, 0.1289, 0.6574 },
			},
			HancheD = {
				peau = { -0.8066, 0.127, 1.0589 },
			},
			HancheG = {
				peau = { 0.8066, 0.127, 1.0589 },
			},
			PiedD = {
				peau = { -0.9643, -0.1218, 0.4479 },
			},
			PiedG = {
				peau = { 0.9643, -0.1218, 0.4479 },
			},
			PoingD = {
				peau = { -2.4457, -0.2567, 1.4441 },
			},
			PoingG = {
				peau = { 2.4457, -0.2567, 1.4441 },
			},
			Poitrine = {
				lueur_ivoire = { 0, -1.2301, 3.9918 },
				lueur_oeil = { 0, -1.1225, 4.021 },
				peau = { 0, -0.1592, 3.453 },
			},
			Tete = {
				peau = { 0, 0.2908, 6.1664 },
			},
		},
	},
	tisseuse_de_reves = {
		morphotype = "Flottant",
		hauteur = 13,
		style = "griffes",
		allure = "glissant",
		squelette = { { "Corps", "Racine" }, { "Tete", "Corps" }, { "BrasG", "Corps" }, { "BrasD", "Corps" } },
		pivots = {
			Racine = { 0, 0, 0 },
			Corps = { 0, -1.0378, 6.5957 },
			Tete = { 0, -1.0378, 9.1873 },
			BrasG = { 0.9469, -0.9382, 8.4896 },
			BrasD = { -0.9469, -0.9382, 8.4896 },
		},
		parties = {
			BrasD = {
				lueur_fil_eau = { -3.8563, -1.9792, 7.0903 },
				lueur_fil_or = { -3.6613, -2.229, 6.974 },
				peau = { -2.9307, -1.8144, 8.18 },
			},
			BrasG = {
				lueur_fil_eau = { 3.67, -1.9792, 6.9741 },
				lueur_fil_or = { 3.865, -2.229, 7.0903 },
				peau = { 2.9307, -1.8144, 8.18 },
			},
			Corps = {
				lueur_fil_eau = { 1.9033, 0.1149, 7.6452 },
				peau = { 0.608, 0, 6.4875 },
			},
			Tete = {
				peau = { 0, -0.8672, 11.0438 },
			},
		},
	},
	titan_dos = {
		morphotype = "Flottant",
		hauteur = 14,
		style = "lame",
		allure = "lourd",
		squelette = { { "Corps", "Racine" }, { "Tete", "Corps" }, { "BrasG", "Corps" }, { "BrasD", "Corps" } },
		pivots = {
			Racine = { 0, 0, 0 },
			Corps = { 1.225, 0.8337, 2.9486 },
			Tete = { 1.225, 0.6372, 10.7091 },
			BrasG = { 4.3194, 0.7845, 10.3653 },
			BrasD = { -1.8694, 0.7845, 10.3653 },
		},
		parties = {
			BrasD = {
				peau = { -4.0249, -0.781, 6.6684 },
			},
			BrasG = {
				peau = { 5.2371, -0.3606, 6.2559 },
			},
			Corps = {
				lueur_ame = { 1.2074, -0.4925, 8.0866 },
				lueur_ame_c = { 1.2454, -1.0937, 7.5999 },
				peau = { 1.1755, 0.8225, 6.9106 },
			},
			Tete = {
				lueur_oeil = { 1.225, -0.8651, 12.0367 },
				peau = { 1.2258, 0.3101, 12.0009 },
			},
		},
	},
	tortue_cite = {
		morphotype = "Quadrupede",
		hauteur = 14,
		style = "morsure",
		allure = "lourd",
		squelette = {
			{ "Bassin", "Racine" },
			{ "Colonne", "Bassin" },
			{ "Queue1", "Bassin" },
			{ "HancheArG", "Bassin" },
			{ "HancheArD", "Bassin" },
			{ "Poitrine", "Colonne" },
			{ "Queue2", "Queue1" },
			{ "GenouArG", "HancheArG" },
			{ "GenouArD", "HancheArD" },
			{ "Cou", "Poitrine" },
			{ "EpauleAvG", "Poitrine" },
			{ "PatteArG", "GenouArG" },
			{ "EpauleAvD", "Poitrine" },
			{ "PatteArD", "GenouArD" },
			{ "Tete", "Cou" },
			{ "CoudeAvG", "EpauleAvG" },
			{ "CoudeAvD", "EpauleAvD" },
			{ "Machoire", "Tete" },
			{ "PatteAvG", "CoudeAvG" },
			{ "PatteAvD", "CoudeAvD" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 2.4624, 4.1401 },
			Colonne = { 0, 0.3274, 4.5283 },
			Queue1 = { 0, 4.9856, 3.849 },
			HancheArG = { 3.2025, 3.0447, 4.2372 },
			HancheArD = { -3.2025, 3.0447, 4.2372 },
			Poitrine = { 0, -2.1958, 4.3342 },
			Queue2 = { 0, 6.5383, 3.1697 },
			GenouArG = { 4.5612, 3.2388, 2.5874 },
			GenouArD = { -4.5612, 3.2388, 2.5874 },
			Cou = { 0, -4.622, 4.5283 },
			EpauleAvG = { 3.2996, -3.1663, 4.3342 },
			PatteArG = { 4.6582, 3.4328, 1.0347 },
			EpauleAvD = { -3.2996, -3.1663, 4.3342 },
			PatteArD = { -4.6582, 3.4328, 1.0347 },
			Tete = { 0, -6.4658, 5.2077 },
			CoudeAvG = { 4.7552, -3.6515, 2.6845 },
			CoudeAvD = { -4.7552, -3.6515, 2.6845 },
			Machoire = { 0, -6.854, 4.4313 },
			PatteAvG = { 4.8523, -4.0397, 1.1317 },
			PatteAvD = { -4.8523, -4.0397, 1.1317 },
		},
		parties = {
			Bassin = {
				peau = { 0, 2.3168, 3.7538 },
			},
			Colonne = {
				peau = { 0, 0.5239, 7.0302 },
			},
			Cou = {
				peau = { 0, -4.9592, 4.5345 },
			},
			CoudeAvD = {
				peau = { -4.8834, -4.003, 1.8206 },
			},
			CoudeAvG = {
				peau = { 4.8834, -4.003, 1.8206 },
			},
			EpauleAvD = {
				peau = { -3.7911, -3.4457, 3.5644 },
			},
			EpauleAvG = {
				peau = { 3.7911, -3.4457, 3.5644 },
			},
			GenouArD = {
				peau = { -4.696, 3.2657, 1.78 },
			},
			GenouArG = {
				peau = { 4.696, 3.2657, 1.78 },
			},
			HancheArD = {
				peau = { -3.6325, 3.0798, 3.4764 },
			},
			HancheArG = {
				peau = { 3.6325, 3.0798, 3.4764 },
			},
			Machoire = {
				peau = { 0, -7.9279, 4.3546 },
			},
			PatteArD = {
				peau = { -4.6582, 2.9575, 0.9055 },
			},
			PatteArG = {
				peau = { 4.6582, 2.9575, 0.9055 },
			},
			PatteAvD = {
				peau = { -4.8523, -4.515, 0.9055 },
			},
			PatteAvG = {
				peau = { 4.8523, -4.515, 0.9055 },
			},
			Poitrine = {
				peau = { 0, -2.584, 3.7524 },
			},
			Queue1 = {
				peau = { 0, 5.3858, 3.8272 },
			},
			Queue2 = {
				peau = { 0, 8.1918, 3.3202 },
			},
			Tete = {
				peau = { 0, -7.793, 5.4951 },
			},
		},
	},
	triton_harponneur = {
		morphotype = "Bipede",
		hauteur = 6.5,
		style = "lame",
		allure = "glissant",
		squelette = {
			{ "Bassin", "Racine" },
			{ "Poitrine", "Bassin" },
			{ "HancheG", "Bassin" },
			{ "HancheD", "Bassin" },
			{ "Cou", "Poitrine" },
			{ "EpauleG", "Poitrine" },
			{ "EpauleD", "Poitrine" },
			{ "GenouG", "HancheG" },
			{ "GenouD", "HancheD" },
			{ "Tete", "Cou" },
			{ "CoudeG", "EpauleG" },
			{ "CoudeD", "EpauleD" },
			{ "PiedG", "GenouG" },
			{ "PiedD", "GenouD" },
			{ "MainG", "CoudeG" },
			{ "MainD", "CoudeD" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { -0.3217, -0.4773, 2.7637 },
			Poitrine = { -0.3217, -0.4773, 3.2415 },
			HancheG = { 0.0127, -0.4773, 2.477 },
			HancheD = { -0.6562, -0.4773, 2.477 },
			Cou = { -0.3217, -0.4773, 4.3881 },
			EpauleG = { 0.4905, -0.4773, 4.1493 },
			EpauleD = { -1.134, -0.4773, 4.1493 },
			GenouG = { 0.0127, -0.1907, 1.3303 },
			GenouD = { -0.6562, -0.1907, 1.3303 },
			Tete = { -0.3217, -0.5251, 4.6748 },
			CoudeG = { 0.9683, -0.5251, 3.4804 },
			CoudeD = { -1.7073, -0.5251, 3.4804 },
			PiedG = { 0.0127, 0.096, 0.3748 },
			PiedD = { -0.6562, 0.096, 0.3748 },
			MainG = { 1.0638, -0.9551, 3.0026 },
			MainD = { -1.8029, -1.0985, 3.2892 },
		},
		parties = {
			Bassin = {
				peau = { 0.4009, 0.19, 1.5964 },
			},
			CoudeD = {
				peau = { -1.8638, -0.574, 3.2619 },
			},
			CoudeG = {
				peau = { 1.1716, -0.5323, 3.2604 },
			},
			EpauleD = {
				peau = { -1.3891, -0.486, 3.8469 },
			},
			EpauleG = {
				peau = { 0.7109, -0.4974, 3.8503 },
			},
			MainD = {
				peau = { -1.8506, -1.2576, 3.0981 },
			},
			MainG = {
				peau = { 1.1594, -1.1238, 1.9381 },
			},
			Poitrine = {
				lueur_branchie = { -0.3217, -0.0403, 3.7509 },
				peau = { -0.3217, -0.1811, 3.7735 },
			},
			Tete = {
				lueur_branchie = { -0.3126, 0.1771, 5.7394 },
				lueur_oeil = { -0.3217, -1.0413, 5.3315 },
				peau = { -0.3217, -0.291, 5.5014 },
			},
		},
	},
	tronc_grincheux = {
		morphotype = "Massif",
		hauteur = 5,
		style = "ecrasement",
		allure = "lourd",
		squelette = {
			{ "Bassin", "Racine" },
			{ "Poitrine", "Bassin" },
			{ "HancheG", "Bassin" },
			{ "HancheD", "Bassin" },
			{ "HancheArG", "Bassin" },
			{ "HancheArD", "Bassin" },
			{ "Tete", "Poitrine" },
			{ "EpauleG", "Poitrine" },
			{ "EpauleD", "Poitrine" },
			{ "GenouG", "HancheG" },
			{ "GenouD", "HancheD" },
			{ "Machoire", "Poitrine" },
			{ "SourcilG", "Poitrine" },
			{ "SourcilD", "Poitrine" },
			{ "Hache", "Poitrine" },
			{ "GenouArG", "HancheArG" },
			{ "GenouArD", "HancheArD" },
			{ "CoudeG", "EpauleG" },
			{ "CoudeD", "EpauleD" },
			{ "PiedG", "GenouG" },
			{ "PiedD", "GenouD" },
			{ "PatteArG", "GenouArG" },
			{ "PatteArD", "GenouArD" },
			{ "PoingG", "CoudeG" },
			{ "PoingD", "CoudeD" },
			{ "RameauG", "CoudeG" },
			{ "RameauD", "CoudeD" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0, 0.738 },
			Poitrine = { 0, 0, 0.9887 },
			HancheG = { 0.5214, -0.722, 0.8283 },
			HancheD = { -0.5214, -0.722, 0.8283 },
			HancheArG = { 0.722, 0.6016, 0.8283 },
			HancheArD = { -0.722, 0.6016, 0.8283 },
			Tete = { 0, 0, 2.5931 },
			EpauleG = { 1.0228, 0, 2.1519 },
			EpauleD = { -1.0228, 0, 2.1519 },
			GenouG = { 0.8022, -1.2033, 0.5475 },
			GenouD = { -0.8022, -1.2033, 0.5475 },
			Machoire = { 0, -0.5515, 1.3898 },
			SourcilG = { 0.5214, -1.103, 2.6532 },
			SourcilD = { -0.5214, -1.103, 2.6532 },
			Hache = { 0.0501, 0.0501, 3.4554 },
			GenouArG = { 1.1431, 0.9626, 0.5475 },
			GenouArD = { -1.1431, 0.9626, 0.5475 },
			CoudeG = { 1.825, -0.0201, 1.8511 },
			CoudeD = { -1.825, -0.0201, 1.8511 },
			PiedG = { 0.9626, -1.5843, 0.2467 },
			PiedD = { -0.9626, -1.5843, 0.2467 },
			PatteArG = { 1.4239, 1.1832, 0.2467 },
			PatteArD = { -1.4239, 1.1832, 0.2467 },
			PoingG = { 2.1358, -0.1203, 1.109 },
			PoingD = { -2.1358, -0.1203, 1.109 },
			RameauG = { 1.7849, 0.0201, 2.0315 },
			RameauD = { -1.7849, 0.0201, 2.0315 },
		},
		parties = {
			Bassin = {
				peau = { 0, 0.0021, 0.6227 },
			},
			CoudeD = {
				peau = { -1.9464, -0.0274, 1.5175 },
			},
			CoudeG = {
				peau = { 1.9464, -0.0274, 1.5175 },
			},
			EpauleD = {
				peau = { -1.4233, 0, 2.1135 },
			},
			EpauleG = {
				peau = { 1.4233, 0, 2.1135 },
			},
			GenouArD = {
				peau = { -1.2501, 1.0411, 0.4443 },
			},
			GenouArG = {
				peau = { 1.2501, 1.0411, 0.4443 },
			},
			GenouD = {
				peau = { -0.8434, -1.3701, 0.4412 },
			},
			GenouG = {
				peau = { 0.8434, -1.3701, 0.4412 },
			},
			Hache = {
				peau = { 0.67, 0.7014, 4.1976 },
			},
			HancheArD = {
				peau = { -0.8314, 0.7007, 0.8076 },
			},
			HancheArG = {
				peau = { 0.8314, 0.7007, 0.8076 },
			},
			HancheD = {
				peau = { -0.5912, -0.8607, 0.8033 },
			},
			HancheG = {
				peau = { 0.5912, -0.8607, 0.8033 },
			},
			Machoire = {
				peau = { 0, -1.0616, 1.0288 },
			},
			PatteArD = {
				peau = { -1.6324, 1.3745, 0.2213 },
			},
			PatteArG = {
				peau = { 1.6324, 1.3745, 0.2213 },
			},
			PiedD = {
				peau = { -0.9827, -1.7567, 0.2239 },
			},
			PiedG = {
				peau = { 0.9827, -1.7567, 0.2239 },
			},
			PoingD = {
				peau = { -2.1307, -0.2036, 0.7806 },
			},
			PoingG = {
				peau = { 2.1307, -0.2036, 0.7806 },
			},
			Poitrine = {
				lueur_braise = { 0, -0.9149, 2.3671 },
				lueur_jaune = { 0, -0.9716, 2.3651 },
				lueur_orange = { 0, -0.9474, 2.3662 },
				peau = { -0.1418, 0.0227, 2.0073 },
			},
			RameauD = {
				peau = { -2.0362, 0.0731, 2.4022 },
			},
			RameauG = {
				peau = { 2.0362, 0.0731, 2.4022 },
			},
			SourcilD = {
				peau = { -0.5264, -1.0076, 2.6532 },
			},
			SourcilG = {
				peau = { 0.5264, -1.0076, 2.6532 },
			},
		},
	},
	tunnelier_adamantin = {
		morphotype = "Quadrupede",
		hauteur = 4,
		style = "griffes",
		allure = "lourd",
		squelette = {
			{ "Bassin", "Racine" },
			{ "Colonne", "Bassin" },
			{ "Queue1", "Bassin" },
			{ "HancheArG", "Bassin" },
			{ "HancheArD", "Bassin" },
			{ "Poitrine", "Colonne" },
			{ "Queue2", "Queue1" },
			{ "GenouArG", "HancheArG" },
			{ "GenouArD", "HancheArD" },
			{ "Cou", "Poitrine" },
			{ "EpauleAvG", "Poitrine" },
			{ "PatteArG", "GenouArG" },
			{ "EpauleAvD", "Poitrine" },
			{ "PatteArD", "GenouArD" },
			{ "Tete", "Cou" },
			{ "CoudeAvG", "EpauleAvG" },
			{ "CoudeAvD", "EpauleAvD" },
			{ "Machoire", "Tete" },
			{ "PatteAvG", "CoudeAvG" },
			{ "PatteAvD", "CoudeAvD" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 1.0191, 2.1491 },
			Colonne = { 0, -0.1066, 2.3537 },
			Queue1 = { 0, 1.8378, 1.8421 },
			HancheArG = { 1.0234, 1.0702, 1.9444 },
			HancheArD = { -1.0234, 1.0702, 1.9444 },
			Poitrine = { 0, -1.0276, 2.2514 },
			Queue2 = { 0, 3.1681, 1.3815 },
			GenouArG = { 1.3815, 0.6097, 1.1769 },
			GenouArD = { -1.3815, 0.6097, 1.1769 },
			Cou = { 0, -1.744, 2.2002 },
			EpauleAvG = { 1.1769, -1.2323, 2.0467 },
			PatteArG = { 1.3815, 1.1214, 0.4093 },
			EpauleAvD = { -1.1769, -1.2323, 2.0467 },
			PatteArD = { -1.3815, 1.1214, 0.4093 },
			Tete = { 0, -2.2045, 2.2002 },
			CoudeAvG = { 1.7909, -1.2835, 1.3815 },
			CoudeAvD = { -1.7909, -1.2835, 1.3815 },
			Machoire = { 0, -2.358, 1.7397 },
			PatteAvG = { 1.8421, -1.8463, 0.7164 },
			PatteAvD = { -1.8421, -1.8463, 0.7164 },
		},
		parties = {
			Bassin = {
				peau = { 0, 1.2242, 2.4444 },
			},
			Colonne = {
				peau = { 0, 0.1363, 2.5526 },
			},
			Cou = {
				peau = { 0, -1.899, 2.2514 },
			},
			CoudeAvD = {
				peau = { -1.8446, -1.6192, 1.0521 },
			},
			CoudeAvG = {
				peau = { 1.8446, -1.6192, 1.0521 },
			},
			EpauleAvD = {
				peau = { -1.4259, -1.1133, 1.8364 },
			},
			EpauleAvG = {
				peau = { 1.4259, -1.1133, 1.8364 },
			},
			GenouArD = {
				peau = { -1.4123, 1.011, 0.8569 },
			},
			GenouArG = {
				peau = { 1.4123, 1.011, 0.8569 },
			},
			HancheArD = {
				peau = { -1.2301, 1.0729, 1.6808 },
			},
			HancheArG = {
				peau = { 1.2301, 1.0729, 1.6808 },
			},
			Machoire = {
				peau = { 0, -2.6831, 1.652 },
			},
			PatteArD = {
				peau = { -1.3815, 0.8204, 0.2655 },
			},
			PatteArG = {
				peau = { 1.3815, 0.8204, 0.2655 },
			},
			PatteAvD = {
				peau = { -1.8421, -2.6394, 0.5628 },
			},
			PatteAvG = {
				peau = { 1.8421, -2.6394, 0.5628 },
			},
			Poitrine = {
				peau = { 0, -0.9901, 2.4261 },
			},
			Queue1 = {
				peau = { 0, 2.5674, 1.8507 },
			},
			Queue2 = {
				peau = { 0, 3.9474, 1.3606 },
			},
			Tete = {
				lueur_oeil = { 0, -3.3207, 2.525 },
				lueur_reflet = { 0, -3.3543, 2.5706 },
				peau = { 0, -3.338, 2.3526 },
			},
		},
	},
	vautour_couronne = {
		morphotype = "Volant",
		hauteur = 6,
		style = "bec",
		allure = "bondissant",
		squelette = {
			{ "Corps", "Racine" },
			{ "Tete", "Corps" },
			{ "AileG", "Corps" },
			{ "AileD", "Corps" },
			{ "SerreG", "Corps" },
			{ "SerreD", "Corps" },
			{ "BoutAileG", "AileG" },
			{ "BoutAileD", "AileD" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Corps = { 0, 0.7509, 2.2364 },
			Tete = { 0, -0.0873, 3.0746 },
			AileG = { 0.8382, 0.5537, 2.9267 },
			AileD = { -0.8382, 0.5537, 2.9267 },
			SerreG = { 0.5423, 0.603, 1.201 },
			SerreD = { -0.5423, 0.603, 1.201 },
			BoutAileG = { 1.8242, 0.8988, 2.6309 },
			BoutAileD = { -1.8242, 0.8988, 2.6309 },
		},
		parties = {
			AileD = {
				peau = { -1.5294, 0.8854, 2.196 },
			},
			AileG = {
				peau = { 1.5294, 0.8854, 2.196 },
			},
			BoutAileD = {
				peau = { -2.5722, 1.1318, 1.8914 },
			},
			BoutAileG = {
				peau = { 2.5722, 1.1318, 1.8914 },
			},
			Corps = {
				peau = { 0, 1.0263, 2.2047 },
			},
			SerreD = {
				peau = { -0.6097, 0.3367, 0.9931 },
			},
			SerreG = {
				peau = { 0.6097, 0.3367, 0.9931 },
			},
			Tete = {
				lueur = { -0.182, -0.4151, 5.4294 },
				peau = { -0.0065, -0.9557, 4.367 },
			},
		},
	},
	ver_fouisseur = {
		morphotype = "Serpentiforme",
		hauteur = 7,
		style = "morsure",
		allure = "rampant",
		squelette = {
			{ "Tete", "Racine" },
			{ "S1", "Tete" },
			{ "S2", "S1" },
			{ "S3", "S2" },
			{ "S4", "S3" },
			{ "S5", "S4" },
			{ "S6", "S5" },
			{ "S7", "S6" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Tete = { 0.0519, -0.3152, 4.5728 },
			S1 = { 0.0519, -0.3152, 4.5728 },
			S2 = { 0.0519, 0.026, 4.0611 },
			S3 = { 0.0519, 0.4097, 3.4641 },
			S4 = { 0.0519, 0.7082, 2.7819 },
			S5 = { 0.0519, 0.8787, 2.0144 },
			S6 = { 0.0519, 0.8361, 1.2469 },
			S7 = { 0.0519, 0.6229, 0.5647 },
		},
		parties = {
			S1 = {
				peau = { 0.0517, 0.1387, 4.4435 },
			},
			S2 = {
				peau = { 0.0517, 0.5024, 3.8668 },
			},
			S3 = {
				peau = { 0.0517, 0.8357, 3.1979 },
			},
			S4 = {
				peau = { 0.0517, 1.0558, 2.4338 },
			},
			S5 = {
				peau = { 0.0517, 1.0731, 1.6087 },
			},
			S6 = {
				peau = { 0.0517, 0.8874, 0.8035 },
			},
			S7 = {
				peau = { 0, 0.6433, 0.6738 },
			},
			Tete = {
				lueur = { 0.0519, -0.3342, 4.7753 },
				peau = { 0.0519, -1.1236, 5.4159 },
			},
		},
	},
	vieux_bayou = {
		morphotype = "Quadrupede",
		hauteur = 8,
		style = "morsure",
		allure = "rampant",
		squelette = {
			{ "Bassin", "Racine" },
			{ "Colonne", "Bassin" },
			{ "Queue1", "Bassin" },
			{ "HancheArG", "Bassin" },
			{ "HancheArD", "Bassin" },
			{ "Poitrine", "Colonne" },
			{ "Queue2", "Queue1" },
			{ "GenouArG", "HancheArG" },
			{ "GenouArD", "HancheArD" },
			{ "Cou", "Poitrine" },
			{ "EpauleAvG", "Poitrine" },
			{ "PatteArG", "GenouArG" },
			{ "EpauleAvD", "Poitrine" },
			{ "PatteArD", "GenouArD" },
			{ "Tete", "Cou" },
			{ "CoudeAvG", "EpauleAvG" },
			{ "CoudeAvD", "EpauleAvD" },
			{ "Machoire", "Tete" },
			{ "PatteAvG", "CoudeAvG" },
			{ "PatteAvD", "CoudeAvD" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { 0, 0.9854, 1.64 },
			Colonne = { 0, -0.2303, 1.7268 },
			Queue1 = { 0, 2.2012, 1.4663 },
			HancheArG = { 1.3894, 1.246, 1.5097 },
			HancheArD = { -1.3894, 1.246, 1.5097 },
			Poitrine = { 0, -1.3592, 1.7268 },
			Queue2 = { 0, 4.1116, 1.0321 },
			GenouArG = { 2.2144, 0.8118, 0.9887 },
			GenouArD = { -2.2144, 0.8118, 0.9887 },
			Cou = { 0, -2.6618, 1.8136 },
			EpauleAvG = { 1.346, -1.75, 1.5097 },
			PatteArG = { 2.3446, 1.3328, 0.3374 },
			EpauleAvD = { -1.346, -1.75, 1.5097 },
			PatteArD = { -2.3446, 1.3328, 0.3374 },
			Tete = { 0, -3.2696, 1.9005 },
			CoudeAvG = { 2.2144, -1.5329, 0.9887 },
			CoudeAvD = { -2.2144, -1.5329, 0.9887 },
			Machoire = { 0, -3.4433, 1.4663 },
			PatteAvG = { 2.3012, -2.1842, 0.3808 },
			PatteAvD = { -2.3012, -2.1842, 0.3808 },
		},
		parties = {
			Bassin = {
				peau = { 0.0085, 1.9221, 1.8321 },
			},
			Colonne = {
				peau = { 0.0141, 0.2899, 1.8054 },
			},
			Cou = {
				peau = { 0, -2.9397, 1.8053 },
			},
			CoudeAvD = {
				peau = { -2.267, -1.8081, 0.731 },
			},
			CoudeAvG = {
				peau = { 2.267, -1.8081, 0.731 },
			},
			EpauleAvD = {
				peau = { -1.6918, -1.7316, 1.3316 },
			},
			EpauleAvG = {
				peau = { 1.6918, -1.7316, 1.3316 },
			},
			GenouArD = {
				peau = { -2.2401, 1.2384, 0.7333 },
			},
			GenouArG = {
				peau = { 2.2401, 1.2384, 0.7333 },
			},
			HancheArD = {
				peau = { -1.6897, 1.1331, 1.3624 },
			},
			HancheArG = {
				peau = { 1.6897, 1.1331, 1.3624 },
			},
			Machoire = {
				peau = { 0, -4.7442, 1.2957 },
			},
			PatteArD = {
				peau = { -2.3446, 1.0348, 0.2247 },
			},
			PatteArG = {
				peau = { 2.3446, 1.0348, 0.2247 },
			},
			PatteAvD = {
				peau = { -2.3012, -2.4821, 0.2247 },
			},
			PatteAvG = {
				peau = { 2.3012, -2.4821, 0.2247 },
			},
			Poitrine = {
				lueur_lanterne = { 0, -0.0002, 4.3059 },
				peau = { 0, -0.7536, 4.2964 },
			},
			Queue1 = {
				peau = { 0, 3.2117, 1.4564 },
			},
			Queue2 = {
				peau = { 0.6438, 5.1825, 0.9818 },
			},
			Tete = {
				lueur_oeil = { 0, -4.1916, 2.5784 },
				peau = { 0, -4.7095, 2.1065 },
			},
		},
	},
	wyrm_faille = {
		morphotype = "Serpentiforme",
		hauteur = 10.8,
		style = "morsure",
		allure = "rampant",
		squelette = {
			{ "Tete", "Racine" },
			{ "S1", "Tete" },
			{ "Machoire", "Tete" },
			{ "S2", "S1" },
			{ "S3", "S2" },
			{ "S4", "S3" },
			{ "S5", "S4" },
			{ "S6", "S5" },
			{ "S7", "S6" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Tete = { -0.0403, -1.1054, 6.7695 },
			S1 = { -0.0403, 0.0951, 6.6838 },
			Machoire = { -0.0403, -1.7057, 6.2979 },
			S2 = { -0.0403, 1.1242, 4.5828 },
			S3 = { 0.0883, -0.1193, 2.3103 },
			S4 = { 2.3608, -0.0335, 1.3241 },
			S5 = { 2.6181, 3.1823, 1.1526 },
			S6 = { -1.7554, 3.0965, 0.8954 },
			S7 = { -4.0708, 0.0094, 0.6381 },
		},
		parties = {
			Machoire = {
				lueur = { -0.0403, -2.45, 5.3183 },
				peau = { -0.0403, -2.738, 4.9778 },
			},
			S1 = {
				lueur = { -0.0394, 1.4664, 6.0311 },
				peau = { -0.0446, 1.4336, 5.7905 },
			},
			S2 = {
				lueur = { -0.0525, 1.6594, 3.0734 },
				peau = { -0.0286, 0.736, 2.9167 },
			},
			S3 = {
				lueur = { 1.5902, 0.2253, 2.3418 },
				peau = { 1.0688, -0.1827, 2.0618 },
			},
			S4 = {
				lueur = { 2.9002, 1.604, 2.4108 },
				peau = { 3.0979, 1.5593, 1.8191 },
			},
			S5 = {
				lueur = { 0.391, 3.4392, 2.0027 },
				peau = { 0.4936, 3.5117, 1.5317 },
			},
			S6 = {
				lueur = { -2.9008, 1.5396, 1.5043 },
				peau = { -2.9859, 1.6997, 1.1522 },
			},
			S7 = {
				lueur = { -3.522, -1.7906, 1.254 },
				peau = { -3.3178, -2.0702, 1.2301 },
			},
			Tete = {
				lueur = { -0.0403, -2.2313, 7.0292 },
				peau = { -0.0403, -2.0886, 7.9058 },
			},
		},
	},
	yack_caravanier = {
		morphotype = "Quadrupede",
		hauteur = 7,
		style = "corne",
		allure = "lourd",
		squelette = {
			{ "Bassin", "Racine" },
			{ "Colonne", "Bassin" },
			{ "Queue1", "Bassin" },
			{ "HancheArG", "Bassin" },
			{ "HancheArD", "Bassin" },
			{ "Poitrine", "Colonne" },
			{ "Queue2", "Queue1" },
			{ "GenouArG", "HancheArG" },
			{ "GenouArD", "HancheArD" },
			{ "Cou", "Poitrine" },
			{ "EpauleAvG", "Poitrine" },
			{ "PatteArG", "GenouArG" },
			{ "EpauleAvD", "Poitrine" },
			{ "PatteArD", "GenouArD" },
			{ "Tete", "Cou" },
			{ "CoudeAvG", "EpauleAvG" },
			{ "CoudeAvD", "EpauleAvD" },
			{ "Machoire", "Tete" },
			{ "PatteAvG", "CoudeAvG" },
			{ "PatteAvD", "CoudeAvD" },
		},
		pivots = {
			Racine = { 0, 0, 0 },
			Bassin = { -0.1568, 1.6999, 3.1981 },
			Colonne = { -0.1568, 0.785, 3.2998 },
			Queue1 = { -0.1568, 2.7165, 3.8081 },
			HancheArG = { 0.9105, 1.8524, 2.6899 },
			HancheArD = { -1.2242, 1.8524, 2.6899 },
			Poitrine = { -0.1568, -0.3332, 3.3506 },
			Queue2 = { -0.1568, 3.1739, 3.0965 },
			GenouArG = { 0.9614, 1.8016, 1.6225 },
			GenouArD = { -1.275, 1.8016, 1.6225 },
			Cou = { -0.1568, -1.248, 3.8081 },
			EpauleAvG = { 0.9105, -0.7398, 2.6899 },
			PatteArG = { 0.9614, 1.9541, 0.6568 },
			EpauleAvD = { -1.2242, -0.7398, 2.6899 },
			PatteArD = { -1.275, 1.9541, 0.6568 },
			Tete = { -0.1568, -2.0613, 4.113 },
			CoudeAvG = { 0.9614, -0.7398, 1.6225 },
			CoudeAvD = { -1.275, -0.7398, 1.6225 },
			Machoire = { -0.1568, -2.5695, 3.0965 },
			PatteAvG = { 0.9614, -0.7906, 0.6568 },
			PatteAvD = { -1.275, -0.7906, 0.6568 },
		},
		parties = {
			Bassin = {
				lueur = { 2.0287, 2.2082, 4.1029 },
				peau = { 0.1397, 1.8779, 3.2429 },
			},
			Colonne = {
				peau = { -0.1568, 1.0011, 4.2643 },
			},
			Cou = {
				peau = { -0.1568, -1.6857, 3.2214 },
			},
			CoudeAvD = {
				peau = { -1.3247, -0.8215, 1.1651 },
			},
			CoudeAvG = {
				peau = { 1.011, -0.8215, 1.1651 },
			},
			EpauleAvD = {
				peau = { -1.2247, -0.8411, 2.3451 },
			},
			EpauleAvG = {
				peau = { 0.911, -0.8411, 2.3451 },
			},
			GenouArD = {
				peau = { -1.3247, 1.791, 1.1651 },
			},
			GenouArG = {
				peau = { 1.011, 1.791, 1.1651 },
			},
			HancheArD = {
				peau = { -1.2247, 1.7714, 2.3451 },
			},
			HancheArG = {
				peau = { 0.911, 1.7714, 2.3451 },
			},
			Machoire = {
				peau = { -0.1568, -3.0414, 2.8373 },
			},
			PatteArD = {
				peau = { -1.275, 1.7304, 0.4307 },
			},
			PatteArG = {
				peau = { 0.9614, 1.7304, 0.4307 },
			},
			PatteAvD = {
				peau = { -1.275, -0.8821, 0.4307 },
			},
			PatteAvG = {
				peau = { 0.9614, -0.8821, 0.4307 },
			},
			Poitrine = {
				peau = { -0.1568, -0.4251, 3.2656 },
			},
			Queue1 = {
				peau = { -0.1568, 3.0658, 3.439 },
			},
			Queue2 = {
				peau = { -0.1568, 3.3998, 2.479 },
			},
			Tete = {
				peau = { -0.1568, -2.5865, 4.8376 },
			},
		},
	},
}
