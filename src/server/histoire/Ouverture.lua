--!strict
-- L'ouverture du jeu, quatre minutes (PD §4), temps par temps. Le serveur la garde entière et n'envoie que le
-- temps en cours (logic/StoryScene). Elle se joue dans le vrai village, chez un seul joueur, protégé.
--
-- `cues` : ce que la mise en scène doit montrer ; `sounds` : sons attendus (noms neutres). `calm` : version sans
-- secousse ni éclair, même histoire. Les durées sont celles d'un joueur qui suit ; `max` évite tout blocage.
-- Le compteur de la fin est le vrai nombre de joueurs marqués ; sans réponse du service, phrase sans nombre.

local scene = {
	id = "o1",
	skippable = true,
	protected = true,
	beats = {
		-- 0:00
		{
			id = "noir",
			kind = "titre",
			seconds = 10,
			style = "ivoire",
			text = {
				fr = "Pour qui allumes-tu ta lueur, cette année ?",
				en = "Who is your light for, this year?",
			},
			cues = { "fond_noir" },
			sounds = { "feu_doux", "rires_loin" },
		},
		-- 0:10
		{
			id = "place",
			kind = "jeu",
			seconds = 30,
			min = 3,
			max = 90,
			wait = { kind = "reach", mark = "vda_forge" },
			icon = "marcher",
			helpAfter = 3,
			cues = { "crepuscule", "fete", "guirlandes", "enfants_qui_courent", "cloche_au_repos" },
			sounds = { "theme_village", "foule_joyeuse" },
		},
		-- 0:40
		{
			id = "lanterne",
			kind = "jeu",
			seconds = 20,
			min = 2,
			max = 60,
			wait = { kind = "interact", mark = "vda_forge_etabli" },
			icon = "prendre",
			helpAfter = 5,
			who = "haldren",
			style = "dire",
			text = {
				fr = "Elle éclaire. C'est tout ce qu'on lui demande.",
				en = "It gives light. Nobody asks it for more.",
			},
			cues = { "haldren_repare_une_lanterne", "couture_grise", "il_la_tend_sans_lever_les_yeux" },
			sounds = { "marteau_leger", "braise" },
		},
		-- 1:00
		{
			id = "rubans",
			kind = "jeu",
			seconds = 20,
			wait = { kind = "choice" },
			flag = "lanterne",
			who = "haldren",
			style = "dire",
			text = {
				fr = "Un ruban. Pas besoin de dire.",
				en = "Pick a ribbon. No need to say.",
			},
			options = {
				{ value = "famille", fr = "Quelqu'un de ma famille", en = "Someone in my family" },
				{ value = "ami", fr = "Un ami", en = "A friend" },
				{ value = "animal", fr = "Un animal", en = "An animal" },
				{
					value = "personne",
					fr = "Quelqu'un que je n'ai pas encore perdu",
					en = "Someone I haven't lost yet",
				},
			},
			cues = { "quatre_rubans_sur_l_etabli" },
			sounds = { "braise" },
		},
		-- 1:20
		{
			id = "lacher",
			kind = "jeu",
			seconds = 10,
			min = 1,
			max = 40,
			wait = { kind = "release" },
			icon = "lever_les_mains",
			helpAfter = 4,
			who = "nils",
			style = "dire",
			text = {
				fr = "Lâche-la ! J'en ai compté deux cent douze. Avec la tienne, deux cent treize !",
				en = "Let it go! I counted two hundred and twelve. Yours makes two hundred and thirteen!",
			},
			cues = { "lanterne_en_main", "ruban_choisi", "nils_tourne_autour" },
			sounds = { "choeur_enfants" },
		},
		-- 1:30
		{
			id = "envol",
			kind = "jeu",
			seconds = 15,
			cues = { "lanternes_montent", "visages_leves" },
			sounds = { "choeur_enfants", "cloche_felee" },
		},
		-- 1:45, premier moment filmé
		{
			id = "silence",
			kind = "film",
			seconds = 15,
			shot = {
				from = "vda_place_haut",
				to = "vda_ciel",
				look = "vda_ciel_nord",
				fov = 68,
				ease = "easeInOut",
				shake = 0.2,
			},
			cues = { "lanternes_eteintes_d_un_coup", "ligne_d_or_vers_le_nord", "eclair_lent" },
			sounds = { "plus_un_son", "craquement_tres_grave" },
			calm = { cues = { "lanternes_s_eteignent_doucement", "ligne_d_or_vers_le_nord" } },
		},
		-- 2:00
		{
			id = "courir",
			kind = "jeu",
			seconds = 18,
			min = 3,
			max = 45,
			wait = { kind = "reach", mark = "vda_halle" },
			icon = "courir",
			helpAfter = 2,
			cues = { "eclats_qui_pleuvent", "gens_qui_courent", "abri_sous_la_halle" },
			sounds = { "percussions", "theme_inquiet" },
		},
		-- 2:18
		{
			id = "esquiver",
			kind = "jeu",
			seconds = 12,
			min = 1,
			max = 25,
			wait = { kind = "dodge" },
			icon = "esquiver",
			helpAfter = 1,
			cues = { "poutre_qui_tombe_lentement" },
			sounds = { "percussions", "bois_qui_craque" },
		},
		-- 2:30
		{
			id = "etal",
			kind = "jeu",
			seconds = 20,
			min = 2,
			max = 45,
			wait = { kind = "hold", mark = "vda_etal", hold = 2 },
			icon = "maintenir",
			helpAfter = 3,
			who = "nils",
			style = "dire",
			text = {
				fr = "Ma jambe ! Je suis coincé, je… Tu restes, hein ? Tu restes ?",
				en = "My leg! I'm stuck, I… You're staying, right? You're staying?",
			},
			cues = { "nils_sous_l_etal", "etal_souleve", "nils_a_l_abri" },
			sounds = { "theme_inquiet", "bois_qui_craque" },
		},
		-- 2:50, deuxième moment filmé
		{
			id = "ombre",
			kind = "film",
			seconds = 15,
			shot = {
				from = "vda_ombre_cam",
				look = "vda_colline",
				fov = 74,
				ease = "easeOut",
				shake = 0.6,
			},
			cues = { "ombre_sur_la_place", "geant_tombe_bras_ouverts", "secousse_du_sol" },
			sounds = { "souffle", "sol_qui_tremble" },
			calm = { cues = { "ombre_sur_la_place", "geant_tombe_bras_ouverts" } },
		},
		-- 3:05
		{
			id = "arret",
			kind = "jeu",
			seconds = 15,
			cues = {
				"temps_arrete",
				"tout_gris_sauf_l_or",
				"main_geante_a_deux_metres",
				"eclat_traverse_la_paume",
				"tourner_la_tete_seulement",
			},
			sounds = { "un_battement_de_coeur" },
		},
		-- 3:20
		{
			id = "main",
			kind = "jeu",
			seconds = 10,
			min = 2,
			max = 40,
			wait = { kind = "hold", hold = 2 },
			icon = "maintenir",
			helpAfter = 4,
			style = "voix",
			text = {
				fr = "Pas toi. Pas maintenant. Ferme la main.",
				en = "Not you. Not now. Close your hand.",
			},
			cues = { "temps_arrete", "marque_s_allume_dans_la_paume" },
			sounds = { "voix_tout_pres" },
		},
		-- 3:30
		{
			id = "frapper",
			kind = "jeu",
			seconds = 10,
			min = 0,
			max = 30,
			wait = { kind = "attack", count = 3 },
			icon = "frapper",
			helpAfter = 1,
			cues = { "le_temps_repart", "coups_d_or" },
			sounds = { "theme_eclate" },
		},
		-- 3:40, troisième moment filmé
		{
			id = "colline",
			kind = "film",
			seconds = 10,
			shot = {
				from = "vda_ombre_cam",
				to = "vda_place_haut",
				look = "vda_colline",
				fov = 62,
				ease = "easeOut",
				shake = 0.4,
			},
			cues = { "geant_couche_sur_la_colline", "sa_main_se_referme", "secousse_du_sol" },
			sounds = { "chute_lointaine", "poussiere" },
			calm = { cues = { "geant_couche_sur_la_colline", "sa_main_se_referme" } },
		},
		-- 3:50
		{
			id = "compte",
			kind = "titre",
			seconds = 15,
			style = "ivoire",
			counter = true,
			text = {
				fr = "Cette nuit-là, %s personnes furent marquées. Tu es la %sᵉ.",
				en = "That night, %s people were marked. You are number %s.",
			},
			textWithout = {
				fr = "Cette nuit-là, des milliers de personnes furent marquées. Tu en fais partie.",
				en = "That night, thousands of people were marked. You are one of them.",
			},
			cues = { "points_d_or_dans_la_vallee", "puis_au_loin" },
			sounds = { "plus_un_son" },
		},
		-- 4:05
		{
			id = "titre",
			kind = "titre",
			seconds = 10,
			style = "titre",
			text = { fr = "ORREVANE", en = "ORREVANE" },
			cues = { "embleme_en_trois_morceaux" },
			sounds = { "cloche_derniere_note" },
		},
		-- 4:15
		{
			id = "matin",
			kind = "jeu",
			seconds = 15,
			min = 3,
			max = 60,
			wait = { kind = "move" },
			icon = "se_lever",
			helpAfter = 5,
			who = "haldren",
			style = "dire",
			text = {
				fr = "Doucement. Le bandage est neuf. Le reste attendra.",
				en = "Easy. That bandage is fresh. The rest can wait.",
			},
			cues = { "matin", "cendre_doree", "main_bandee", "il_regarde_la_paume_une_seconde_de_trop" },
			sounds = { "oiseaux" },
		},
	},
	onDone = { { kind = "setFlag", flag = "ouverture", value = "vue" } },
}

return scene
