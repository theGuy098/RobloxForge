--!nonstrict
-- Chapitre 8 : « Ce qui tombe a droit au repos » (Confins Brisés puis cathédrale, niveaux 165 à 198).
-- La question : qu'est-ce que tu refuses de perdre ?
-- SECRET D'AUTEUR : ce chapitre reste côté serveur, comme Chapitre3 : ses textes partent déjà traduits, scène par
-- scène. La voix ne dit jamais « sceau », et aucun texte ne dit qui elle est.
-- L'Enclume Fendue et la crypte sont des donjons (drapeau `donjonsFin`) ; fermés, des gestes les remplacent. Le
-- gardien de la forge reste des gestes et des scènes (voir docs/reprise/branchement/chapitre8.md).
-- Positions : repère de la nouvelle carte (docs/refonte/donnees/carte_orrevane.json), jamais vues en place.

local Chapitre8 = {}

Chapitre8.chapter = {
	id = "c8",
	title = { "Ce qui tombe a droit au repos", "What Falls Has Earned Its Rest" },
}

local quests: { any } = {
	{
		id = "c8_01",
		title = { "Le dernier camp", "The Last Camp" },
		level = 165,
		objectives = {
			{
				type = "talk",
				target = "dernier_feu_veuve",
				scene = "c8_veuve",
				label = { "Parler à la Veuve Tarn", "Talk to Widow Tarn" },
			},
			{
				type = "interact",
				target = "table_des_cassures",
				scene = "c8_table",
				label = { "Voir ce que personne ne répare", "See what nobody mends" },
			},
		},
		reward = { xp = 13000, ecus = 1300 },
	},
	{
		id = "c8_02",
		title = { "Le Village arrêté", "The Stopped Village" },
		level = 168,
		objectives = {
			{
				type = "reach",
				target = "village_arrete",
				label = { "Entrer dans le Village arrêté", "Enter the Stopped Village" },
			},
			{
				type = "interact",
				target = "cerceau",
				scene = "c8_cerceau",
				label = { "Approcher la fille au cerceau", "Go to the girl with the hoop" },
			},
		},
		reward = { xp = 13200, ecus = 1320 },
	},
	{
		id = "c8_03",
		title = { "Marcher à l'envers", "Walking Upside Down" },
		level = 171,
		objectives = {
			{
				type = "reach",
				target = "foret_renversee",
				label = { "Gagner la Forêt renversée", "Reach the Upturned Forest" },
			},
			{
				type = "interact",
				target = "pierre_1",
				path = { "pierre_1", "pierre_2", "pierre_3" },
				label = { "Traverser de pierre en pierre", "Cross from stone to stone" },
			},
		},
		reward = { xp = 13400, ecus = 1340 },
	},
	{
		id = "c8_04",
		title = { "L'Enclume Fendue", "The Split Anvil" },
		level = 175,
		objectives = {
			{
				type = "reach",
				target = "enclume_fendue",
				label = { "Entrer à l'Enclume Fendue", "Enter the Split Anvil" },
			},
			{
				-- Donjon fermé : les trois fissures se referment à la main.
				type = "dungeon",
				target = "enclume_fendue",
				standIn = {
					type = "interact",
					target = "fissure_1",
					path = { "fissure_1", "fissure_2", "fissure_3" },
				},
				label = { "Réparer, sans maître", "Mend, with no master" },
			},
			{
				type = "talk",
				target = "enclume_sans_maitre",
				scene = "c8_souvenir",
				label = { "Allumer le neuvième feu", "Light the ninth fire" },
			},
		},
		reward = { xp = 16000, ecus = 1600 },
	},
	{
		id = "c8_05",
		title = { "Trois portes", "Three Doors" },
		level = 179,
		objectives = {
			{
				type = "talk",
				target = "tour_commandante",
				scene = "c8_serments",
				label = { "Réunir tes alliés à la Tour", "Gather your allies at the Tower" },
			},
			{
				type = "interact",
				target = "tunnel",
				scene = "c8_tunnel",
				when = { "flag:dormeur=libre" },
				label = { "Prendre le tunnel creusé", "Take the dug tunnel" },
			},
			{
				type = "talk",
				target = "porte_de_thessa",
				scene = "c8_thessa",
				when = { "!flag:dormeur=libre", "!flag:pelerinage=infiltre" },
				label = { "Rejoindre Thessa à sa porte", "Meet Thessa at her door" },
			},
			{
				type = "interact",
				target = "cellule",
				scene = "c8_cellule",
				when = { "!flag:dormeur=libre", "flag:pelerinage=infiltre" },
				label = { "Entrer les mains liées", "Go in with your hands tied" },
			},
		},
		reward = { xp = 14300, ecus = 1430 },
	},
	{
		id = "c8_06",
		title = { "Trente-quatre cellules", "Thirty-Four Cells" },
		level = 182,
		objectives = {
			{
				type = "interact",
				target = "cellules",
				path = { "cellules", "cellules_2", "cellules_3" },
				label = { "Parcourir la prison", "Walk through the prison" },
			},
			{
				type = "interact",
				target = "trousseau",
				scene = "c8_trousseau",
				label = { "Décider pour les portes", "Decide about the doors" },
			},
		},
		reward = { xp = 14500, ecus = 1450 },
	},
	{
		id = "c8_07",
		title = { "Le Garde aux trois couronnes", "The Guard of Three Crowns" },
		level = 185,
		objectives = {
			{
				type = "talk",
				target = "lison",
				scene = "c8_lison",
				when = { "flag:cachette=tue" },
				label = { "Saluer Lison et les siens", "Greet Lison and the others" },
			},
			{
				type = "talk",
				target = "orsa_a_la_crypte",
				scene = "c8_orsa",
				when = { "flag:phare=noir" },
				label = { "Saluer Orsa Venn", "Greet Orsa Venn" },
			},
			{
				type = "talk",
				target = "pecheurs_a_la_crypte",
				scene = "c8_joss",
				when = { "flag:phare=rallume" },
				label = { "Saluer les pêcheurs", "Greet the fishermen" },
			},
			{
				type = "talk",
				target = "cavaliers_a_la_crypte",
				scene = "c8_khane",
				when = { "flag:serment=clan" },
				label = { "Saluer les cavaliers de Selvent", "Greet the riders of Selvent" },
			},
			{
				type = "reach",
				target = "crypte",
				label = { "Descendre dans la crypte", "Go down into the crypt" },
			},
			{
				-- Donjon fermé : les couronnes tombent d'un geste.
				type = "dungeon",
				target = "crypte_des_trois_couronnes",
				standIn = {
					type = "interact",
					target = "couronne_1",
					path = { "couronne_1", "couronne_2", "couronne_3" },
				},
				label = { "Faire tomber les trois couronnes", "Bring down the three crowns" },
			},
			{
				type = "talk",
				target = "garde_aux_couronnes",
				scene = "c8_garde",
				label = { "Approcher le Garde à terre", "Go to the fallen Guard" },
			},
		},
		reward = { xp = 16500, ecus = 1650 },
	},
	{
		id = "c8_08",
		title = { "La nef", "The Nave" },
		level = 188,
		objectives = {
			{
				type = "useMark",
				target = "nef",
				scene = "c8_nef",
				label = { "Ouvrir la main dans la nef", "Open your hand in the nave" },
			},
		},
		reward = { xp = 15000, ecus = 1500 },
	},
	{
		id = "c8_09",
		title = { "La forge du Primat", "The High Prelate's Forge" },
		level = 191,
		objectives = {
			{
				type = "interact",
				target = "parade_1",
				path = { "parade_1", "parade_2", "parade_3" },
				label = { "Tenir face au gardien", "Hold your ground" },
			},
			{
				type = "talk",
				target = "gardien_de_la_forge",
				scene = "c8_lame_eclats",
				when = { "flag:lame=eclats" },
				label = { "Reprendre ta lame", "Take back your blade" },
			},
			{
				type = "talk",
				target = "gardien_de_la_forge",
				scene = "c8_lame_enfant",
				when = { "!flag:lame=eclats" },
				label = { "Tenir ta lame", "Hold on to your blade" },
			},
			{
				type = "talk",
				target = "cathedrale_primat",
				scene = "c8_credit",
				when = { "flag:serment=pacte" },
				label = { "Écouter le Primat", "Hear the High Prelate" },
			},
		},
		reward = { xp = 17000, ecus = 1700 },
	},
	{
		id = "c8_10",
		title = { "Le dernier adieu", "The Last Goodbye" },
		level = 194,
		objectives = {
			{
				type = "choose",
				target = "severin",
				scene = "c8_severin",
				at = "cathedrale_primat",
				label = { "Décider du sort de Séverin", "Decide what becomes of Séverin" },
			},
		},
		reward = { xp = 15500, ecus = 1550 },
	},
	{
		id = "c8_11",
		title = { "Pour qui, cette lanterne ?", "Who Is This Lantern For?" },
		level = 196,
		objectives = {
			{
				type = "talk",
				target = "voix",
				scene = "c8_voix",
				when = { "flag:lanterne" },
				label = { "Écouter la voix", "Listen to the voice" },
			},
			{
				type = "choose",
				target = "marques",
				scene = "c8_marques",
				at = "coeur",
				label = { "Décider du sort des marques", "Decide what becomes of the marks" },
			},
		},
		reward = { xp = 16000, ecus = 1600 },
	},
	{
		id = "c8_12",
		title = { "La cloche", "The Bell" },
		level = 198,
		objectives = {
			{
				type = "talk",
				target = "val_daube_doyenne",
				scene = "c8_an_acheve",
				when = { "flag:severin=acheve" },
				label = { "Un an après : revoir Odile", "A year on: see Odile" },
			},
			{
				type = "talk",
				target = "val_daube_doyenne",
				scene = "c8_an_livre",
				when = { "flag:severin=livre" },
				label = { "Un an après : revoir Odile", "A year on: see Odile" },
			},
			{
				type = "talk",
				target = "val_daube_doyenne",
				scene = "c8_an_adieu",
				when = { "flag:severin=adieu" },
				label = { "Un an après : revoir Odile", "A year on: see Odile" },
			},
			{
				type = "interact",
				target = "ciel",
				scene = "c8_ciel_rendues",
				when = { "flag:marques=rendues" },
				label = { "Regarder le ciel", "Look at the sky" },
			},
			{
				type = "interact",
				target = "ciel",
				scene = "c8_ciel_gardees",
				when = { "flag:marques=gardees" },
				label = { "Regarder le ciel", "Look at the sky" },
			},
			{
				type = "interact",
				target = "ciel",
				scene = "c8_ciel_sceau",
				when = { "flag:marques=sceau" },
				label = { "Regarder le ciel", "Look at the sky" },
			},
			{
				type = "interact",
				target = "lanterne_de_la_place",
				scene = "c8_lanterne",
				label = { "Allumer une lanterne", "Light a lantern" },
			},
		},
		reward = { xp = 18000, ecus = 1800 },
	},
} :: any

local scenes: { [string]: any } = {
	c8_veuve = {
		at = "dernier_feu_veuve",
		who = "tarn",
		lines = {
			a = {
				fr = "Assieds-toi si tu trouves une chaise entière. Je ne les répare plus.",
				en = "Sit, if you can find a whole chair. I don't mend them any more.",
				choices = {
					{ fr = "Pourquoi ?", en = "Why not?", next = "b" },
				},
			},
			b = {
				fr = "J'ai tout réparé, longtemps. Puis j'ai marché vers le nord, et j'ai vu où ça mène.",
				en = "I mended everything, for years. Then I walked north and saw where it leads.",
				next = "c",
			},
			c = {
				fr = "Ici, on regarde ce que ça donne. Toi aussi, tu regarderas. Après, fais comme tu veux.",
				en = "Out here we look at what comes of it. You'll look too. After that, do as you like.",
			},
		},
	},
	c8_table = {
		at = "table_des_cassures",
		who = "toi",
		lines = {
			a = {
				fr = "Sur une longue table : des bols fendus, une roue, une poupée sans bras. Tout est posé avec soin.",
				en = "On a long table: cracked bowls, a wheel, a doll with no arm. All laid out with care.",
				choices = {
					{ fr = "Ne toucher à rien.", en = "Touch nothing.", next = "b" },
					{ fr = "Toucher le bol.", en = "Touch the bowl.", next = "c" },
				},
			},
			b = {
				fr = "Tu laisses tes mains le long du corps. Ta marque proteste un peu, puis se tait.",
				en = "You keep your hands by your sides. Your mark protests a little, then hushes.",
			},
			c = {
				fr = "Ta marque chauffe. Tu retires la main à temps. La fêlure reste. La veuve hoche la tête.",
				en = "Your mark grows hot. You pull back in time. The crack stays. The widow nods.",
			},
		},
	},
	c8_cerceau = {
		at = "cerceau",
		who = "toi",
		lines = {
			a = {
				fr = "Une fille court après un cerceau. Un pied en l'air. Le cerceau penche et ne tombe pas.",
				en = "A girl chases a hoop. One foot off the ground. The hoop leans and does not fall.",
				choices = {
					{ fr = "Attendre qu'elle bouge.", en = "Wait for her to move.", next = "b" },
				},
			},
			b = {
				fr = "Tu attends longtemps. Elle rit sans bruit, depuis mille ans. Rien n'est cassé dans ce village.",
				en = "You wait a long while. She laughs without a sound, for a thousand years. Nothing is broken here.",
				next = "v",
			},
			v = {
				who = "voix",
				fr = "Regarde. Personne ne pleure, ici. Jamais.",
				en = "Look. No one weeps here. Ever.",
				choices = {
					{
						fr = "Voilà ce que veut dire tout réparer.",
						en = "So this is what mending everything means.",
						next = "c",
					},
					{
						fr = "Reculer sans répondre.",
						en = "Step back without answering.",
						next = "c",
					},
				},
			},
			c = {
				who = "toi",
				fr = "En partant, tu poses un caillou devant son pied. Il y sera encore dans mille ans.",
				en = "As you leave, you set a pebble by her foot. It will still be there in a thousand years.",
			},
		},
	},
	c8_souvenir = {
		at = "enclume_sans_maitre",
		who = "souvenir",
		lines = {
			a = {
				fr = "Chaque fissure que tu as fermée t'a pris un peu de vie. Tu as compté ? Moi, oui.",
				en = "Every crack you closed took a little of your life. Did you count? I did.",
				choices = {
					{ fr = "Qui êtes-vous ?", en = "Who are you?", next = "b" },
					{ fr = "Faut-il continuer ?", en = "Should I go on?", next = "c" },
				},
			},
			b = {
				fr = "Ce qu'il reste d'un forgeron. Il a dû choisir ce qu'il laisserait cassé.",
				en = "What is left of a smith. He had to choose what he would leave broken.",
				next = "d",
			},
			c = {
				fr = "Personne ne te le dira ici. Il n'y a plus de maître. Il n'y a que ta main.",
				en = "No one here will tell you. There is no master left. There is only your hand.",
				next = "d",
			},
			d = {
				fr = "Tu as attendu avant le dernier coup. Enfin quelqu'un qui hésite.",
				en = "You waited before the last blow. At last, someone who hesitates.",
				next = "e",
			},
			e = {
				who = "toi",
				fr = "Neuvième feu. Le livret n'a plus de ligne vide. Tu l'as rempli seul, sans maître.",
				en = "Ninth fire. Your book has no empty line left. You filled this one alone, with no master.",
			},
		},
	},
	c8_serments = {
		at = "tour_commandante",
		who = "brune",
		lines = {
			a = {
				fr = "La Salle des serments. On ne l'ouvre pas souvent. Dis-moi ce que tu vas faire là-haut.",
				en = "The Hall of Oaths. It is not often opened. Tell me what you're going up there to do.",
				choices = {
					{
						fr = "Ouvrir ce qu'il tient fermé.",
						en = "Open what he keeps shut.",
						next = "b",
					},
					{ fr = "Je ne sais pas encore.", en = "I don't know yet.", next = "c" },
				},
			},
			b = {
				fr = "Il a fait creuser des puits pour des milliers de gens. Je viens quand même. Ça me coûte.",
				en = "He had wells dug for thousands of people. I'm coming anyway. It costs me.",
				next = "d",
			},
			c = {
				fr = "Réponse honnête. Ceux qui savent déjà me font peur, ces temps-ci.",
				en = "An honest answer. The ones who already know frighten me, these days.",
				next = "d",
			},
			d = {
				fr = "Tes alliés tiendront les portes. Toi, entre par le chemin que tu t'es fait. Et reviens.",
				en = "Your allies will hold the doors. You go in by the road you made yourself. And come back.",
			},
		},
	},
	c8_tunnel = {
		at = "tunnel",
		who = "toi",
		lines = {
			a = {
				fr = "Un tunnel rond et frais, griffé sur les parois. Au fond, une trace large : le Dormeur est passé.",
				en = "A round, fresh tunnel, claw marks on the walls. Deep in, a broad trail: the Sleeper came through.",
				choices = {
					{ fr = "Suivre la trace.", en = "Follow the trail.", next = "b" },
				},
			},
			b = {
				fr = "Il a creusé jusqu'à l'égout de la cathédrale, puis il est reparti dormir. Personne ne t'a vu.",
				en = "It dug as far as the cathedral drain, then went back to sleep. No one saw you.",
			},
		},
	},
	c8_thessa = {
		at = "porte_de_thessa",
		who = "thessa",
		lines = {
			a = {
				fr = "Entre vite. J'ai gardé cette porte des années pour lui. Ce soir, je l'ouvre contre lui.",
				en = "In, quickly. I've guarded this door for him for years. Tonight I open it against him.",
				choices = {
					{ fr = "Vous l'aimez encore ?", en = "Do you still love him?", next = "b" },
				},
			},
			b = {
				fr = "Bien sûr. Ça n'a jamais empêché de voir les mains bandées. Descends.",
				en = "Of course. That never stopped me seeing the bandaged hands. Go down.",
			},
		},
	},
	c8_cellule = {
		at = "cellule",
		who = "toi",
		lines = {
			a = {
				fr = "Les mains liées, on te mène comme un pèlerin de retour. Une Veilleuse sourit : « Repose-toi. »",
				en = 'Hands tied, you are led in like a returning pilgrim. A Vigil sister smiles: "Rest now."',
				choices = {
					{ fr = "Se laisser enfermer.", en = "Let them lock you in.", next = "b" },
				},
			},
			b = {
				fr = "La porte se ferme. Dans la cellule d'à côté, quelqu'un frappe trois coups. La serrure cède.",
				en = "The door shuts. In the next cell, someone knocks three times. The lock gives way.",
			},
		},
	},
	c8_trousseau = {
		at = "trousseau",
		who = "toi",
		lines = {
			a = {
				fr = "Trente-quatre portes. Un vieux sonneur muet te tend le trousseau sans lever les yeux.",
				en = "Thirty-four doors. A mute old bell-ringer holds out the keys without looking up.",
				choices = {
					{ fr = "Ouvrir toutes les portes.", en = "Open every door.", next = "b" },
					{
						fr = "N'ouvrir qu'à ceux qui le demandent.",
						en = "Open only for those who ask.",
						next = "c",
					},
					{
						fr = "Laisser fermé pour cette nuit.",
						en = "Keep them shut for tonight.",
						next = "d",
					},
				},
			},
			b = {
				fr = "Certains sortent en courant. D'autres restent assis : dehors, ils ne savent plus qui les attend.",
				en = "Some rush out. Others stay sitting: they no longer know who waits for them outside.",
			},
			c = {
				fr = "Neuf voix demandent. Les autres dorment, apaisées. Tu ne sauras pas ce qu'elles auraient voulu.",
				en = "Nine voices ask. The others sleep, soothed. You will never know what they would have wanted.",
			},
			d = {
				fr = "Demain, peut-être. Derrière une porte, quelqu'un pleure. Le Sonneur garde les clés pour toi.",
				en = "Tomorrow, perhaps. Behind one door, someone weeps. The ringer keeps the keys for you.",
			},
		},
	},
	c8_lison = {
		at = "lison",
		who = "lison",
		lines = {
			a = {
				fr = "Tu n'as rien dit quand il fallait. Alors les dix sont venus quand il fallait.",
				en = "You said nothing when it mattered. So the ten came when it mattered.",
			},
		},
	},
	c8_orsa = {
		at = "orsa_a_la_crypte",
		who = "orsa",
		lines = {
			a = {
				fr = "Tu as laissé la nuit noire pour mes passagers. Je laisse toujours une porte ouverte. La voici.",
				en = "You kept the night dark for my passengers. I always leave a door open. Here it is.",
			},
		},
	},
	c8_joss = {
		at = "pecheurs_a_la_crypte",
		who = "joss",
		lines = {
			a = {
				fr = "Ta lumière nous a ramenés. On ne sait pas se battre. On sait tenir une corde. Vas-y.",
				en = "Your light brought us home. We can't fight. We can hold a rope. Off you go.",
			},
		},
	},
	c8_khane = {
		at = "cavaliers_a_la_crypte",
		who = "khane",
		lines = {
			a = {
				fr = "Le clan n'oublie pas qui a juré avec lui. L'année a été dure. Nos chevaux sont dehors.",
				en = "The clan remembers who swore with it. It was a hard year. Our horses are outside.",
			},
		},
	},
	c8_garde = {
		at = "garde_aux_couronnes",
		who = "toi",
		lines = {
			a = {
				fr = "Sous les trois couronnes, un vieil homme en armure. Il a les mains bandées, lui aussi.",
				en = "Under the three crowns, an old man in armour. His hands are bandaged too.",
				choices = {
					{
						fr = "Poser son casque près de lui.",
						en = "Set his helmet beside him.",
						next = "b",
					},
				},
			},
			b = {
				fr = "« On m'avait dit que j'aurais moins mal. » Il ferme les yeux. La porte de la nef est libre.",
				en = '"They told me it would hurt less." He closes his eyes. The way to the nave is clear.',
			},
		},
	},
	c8_nef = {
		at = "nef",
		who = "toi",
		lines = {
			a = {
				fr = "Le Cœur s'ouvre. Tout devient gris, comme la première nuit. Mais cette fois, tu peux marcher.",
				en = "The Heart opens. Everything turns grey, like the first night. But this time, you can walk.",
				next = "s",
			},
			s = {
				who = "severin",
				fr = "Pas toi. Pas maintenant. Ferme la main.",
				en = "Not you. Not now. Close your hand.",
				choices = {
					{ fr = "Vous l'entendez aussi.", en = "You hear it too.", next = "b" },
					{
						fr = "Comment savez-vous ces mots ?",
						en = "How do you know those words?",
						next = "b",
					},
				},
			},
			b = {
				who = "severin",
				fr = "Depuis douze ans. Chaque nuit. Je croyais qu'elle ne parlait qu'à moi. Toi aussi, n'est-ce pas ?",
				en = "Twelve years. Every night. I thought it spoke only to me. You thought so too, didn't you?",
				next = "v",
			},
			v = {
				who = "voix",
				fr = "Laisse-nous redevenir un.",
				en = "Let us be one again.",
			},
		},
	},
	c8_lame_eclats = {
		at = "gardien_de_la_forge",
		who = "toi",
		lines = {
			a = {
				fr = "La même table que chez Haldren. Le même tablier. Un petit marteau de gauchère, tout neuf.",
				en = "The same table as Haldren's. The same apron. A small left-handed hammer, brand new.",
				next = "v",
			},
			v = {
				who = "voix",
				fr = "Ta lame nous connaît. Laisse-la faire.",
				en = "Your blade knows us. Let it.",
				choices = {
					{ fr = "Lâcher la garde.", en = "Let go of the hilt.", next = "b" },
					{ fr = "Serrer des deux mains.", en = "Grip it with both hands.", next = "c" },
				},
			},
			b = {
				fr = "La lame frappe seule, où la voix veut. Tu la reprends trop tard. Le gardien s'effondre.",
				en = "The blade strikes by itself, where the voice wills. You take it back too late. The guard falls.",
			},
			c = {
				fr = "La lame tire, et tu tires plus fort. La paume en sang, tu arrêtes le coup. Le gardien recule.",
				en = "The blade pulls and you pull harder. Palm bleeding, you stop the blow. The guard backs away.",
			},
		},
	},
	c8_lame_enfant = {
		at = "gardien_de_la_forge",
		who = "toi",
		lines = {
			a = {
				fr = "La même table que chez Haldren. Le même tablier. Un petit marteau de gauchère, tout neuf.",
				en = "The same table as Haldren's. The same apron. A small left-handed hammer, brand new.",
				next = "v",
			},
			v = {
				who = "voix",
				fr = "Cette lame ne nous entend pas. Pose-la.",
				en = "That blade does not hear us. Put it down.",
				choices = {
					{ fr = "La garder en main.", en = "Keep hold of it.", next = "b" },
				},
			},
			b = {
				who = "toi",
				fr = "La petite lame reste froide et docile. Le gardien baisse la sienne. Il n'y a pas de rage ici.",
				en = "The little blade stays cool and obedient. The guard lowers his. There is no anger here.",
			},
		},
	},
	c8_credit = {
		at = "cathedrale_primat",
		who = "severin",
		lines = {
			a = {
				fr = "Le clan a signé. Il mange, il est soigné. Je tiendrai parole, quoi que tu fasses de moi.",
				en = "The clan signed. It eats, it is cared for. I will keep my word, whatever you do with me.",
				choices = {
					{ fr = "Pourquoi me le dire ?", en = "Why tell me?", next = "b" },
				},
			},
			b = {
				fr = "Pour que tu saches ce que tu pèses. Ensuite seulement, choisis.",
				en = "So you know what you are weighing. Only then, choose.",
			},
		},
	},
	c8_severin = {
		at = "cathedrale_primat",
		who = "severin",
		lines = {
			a = {
				fr = "Je voulais qu'elle rentre et trouve sa forge. C'est tout. Fais ce que tu as à faire.",
				en = "I wanted her to come home and find her forge. That's all. Do what you must.",
				choices = {
					{
						fr = "L'achever. Il ne se défendra pas.",
						en = "End him. He will not defend himself.",
						next = "acheve",
						effects = { { kind = "setFlag", flag = "severin", value = "acheve" } },
					},
					{
						fr = "Le livrer à un procès, devant tous.",
						en = "Hand him over to be tried before all.",
						next = "livre",
						effects = { { kind = "setFlag", flag = "severin", value = "livre" } },
					},
					{
						fr = "Un dernier adieu : la voix lui montre sa fille.",
						en = "A last goodbye: let the voice show him his daughter.",
						next = "adieu",
						effects = { { kind = "setFlag", flag = "severin", value = "adieu" } },
					},
					{ fr = "Pas encore.", en = "Not yet.", later = true },
				},
			},
			acheve = {
				who = "toi",
				fr = "Il ferme les yeux avant le coup. Dehors, les cloches sonnent. On pleure un saint.",
				en = "He shuts his eyes before the blow. Outside, bells toll. They mourn a saint.",
			},
			livre = {
				who = "toi",
				fr = "Il tend les poignets. « Ils voudront comprendre. Parlez-leur aussi des puits. »",
				en = 'He holds out his wrists. "They will want to understand. Tell them about the wells too."',
			},
			adieu = {
				who = "ysaline",
				fr = "Elle a dix-sept ans et les mains noires de charbon. « Tu peux éteindre la lumière, papa. »",
				en = 'She is seventeen, her hands black with coal. "You can put out the light, Dad."',
				next = "eteint",
			},
			eteint = {
				who = "toi",
				fr = "Il la regarde une minute entière. Puis il éteint la lumière lui-même.",
				en = "He looks at her for one whole minute. Then he puts out the light himself.",
			},
		},
	},
	c8_voix = {
		at = "voix",
		who = "voix",
		openings = {
			{ requires = { "flag:lanterne=famille" }, node = "famille" },
			{ requires = { "flag:lanterne=ami" }, node = "ami" },
			{ requires = { "flag:lanterne=animal" }, node = "animal" },
		},
		lines = {
			a = {
				fr = "Pour qui, cette lanterne ? Tu n'as dit personne. Nous pouvons te trouver quelqu'un.",
				en = "Who is this lantern for? You said no one. We can find you someone.",
				next = "z",
			},
			famille = {
				fr = "Pour qui, cette lanterne ? Pour les tiens. Nous pouvons.",
				en = "Who is this lantern for? For your family. We can.",
				next = "z",
			},
			ami = {
				fr = "Pour qui, cette lanterne ? Pour ton ami. Nous pouvons.",
				en = "Who is this lantern for? For your friend. We can.",
				next = "z",
			},
			animal = {
				fr = "Pour qui, cette lanterne ? Pour la bête qui dormait à tes pieds. Nous pouvons.",
				en = "Who is this lantern for? For the creature that slept at your feet. We can.",
				next = "z",
			},
			z = {
				who = "toi",
				fr = "La voix se tait. Elle attend ta réponse, comme si elle avait tout le temps du monde.",
				en = "The voice falls silent. It waits for your answer, as if it had all the time in the world.",
			},
		},
	},
	c8_marques = {
		at = "coeur",
		who = "toi",
		lines = {
			a = {
				fr = "Le Cœur est ouvert devant toi. Toutes les marques y tiennent par un fil. La tienne aussi.",
				en = "The Heart lies open before you. Every mark hangs from it by a thread. Yours too.",
				choices = {
					{
						fr = "Les rendre. Les Apaisés retrouvent tout, peine comprise.",
						en = "Give them back. The Soothed regain everything, pain included.",
						next = "rendues",
						effects = { { kind = "setFlag", flag = "marques", value = "rendues" } },
					},
					{
						fr = "Les garder. Un grand pouvoir, qui est à d'autres.",
						en = "Keep them. Great power, and it belongs to others.",
						next = "gardees",
						effects = { { kind = "setFlag", flag = "marques", value = "gardees" } },
					},
					{
						fr = "Laisser le sceau se réparer.",
						en = "Let the seal mend itself.",
						next = "sceau",
						effects = { { kind = "setFlag", flag = "marques", value = "sceau" } },
					},
					{ fr = "Pas encore.", en = "Not yet.", later = true },
				},
			},
			rendues = {
				fr = "Les fils partent un à un. Au loin, quelqu'un sanglote de tout son cœur. Certains diront merci.",
				en = "The threads leave one by one. Far off, someone sobs with all their heart. Some will thank you.",
			},
			gardees = {
				fr = "Tous les fils s'enroulent à ta main. Tu sais le nom de chacun. Tu fermes le poing quand même.",
				en = "Every thread winds round your hand. You know each owner's name. You close your fist anyway.",
			},
			sceau = {
				fr = "Les trois branches se rejoignent. Derrière toi, quelqu'un respire. Ne te retourne pas.",
				en = "The three arms meet. Behind you, someone is breathing. Do not turn around.",
				next = "v",
			},
			v = {
				who = "voix",
				fr = "La personne de ta lanterne. Elle est là.",
				en = "The one your lantern is for. Here.",
			},
		},
	},
	c8_an_acheve = {
		at = "val_daube_doyenne",
		who = "odile",
		lines = {
			a = {
				fr = "Un an. En ville on met encore des fleurs pour lui, et on crache quand on dit ton nom.",
				en = "A year. In town they still lay flowers for him, and spit when they say your name.",
				choices = {
					{ fr = "Et ici ?", en = "And here?", next = "b" },
				},
			},
			b = {
				fr = "Ici on a une assiette pour toi. Mange. Ensuite va voir le ciel, la cloche va sonner.",
				en = "Here there's a plate for you. Eat. Then go and look at the sky, the bell is about to ring.",
			},
		},
	},
	c8_an_livre = {
		at = "val_daube_doyenne",
		who = "odile",
		lines = {
			a = {
				fr = "Un an. Le procès a duré tout l'hiver. Les Veilleurs sont deux camps qui ne se saluent plus.",
				en = "A year. The trial lasted all winter. The Vigil is two camps that no longer greet each other.",
				choices = {
					{ fr = "Et lui ?", en = "And him?", next = "b" },
				},
			},
			b = {
				fr = "Il parle à qui vient. Il demande si les puits tiennent. Va voir le ciel, la cloche va sonner.",
				en = "He talks to anyone who comes. He asks if the wells hold. Go see the sky, the bell is about to ring.",
			},
		},
	},
	c8_an_adieu = {
		at = "val_daube_doyenne",
		who = "odile",
		lines = {
			a = {
				fr = "Un an. Un vieil homme vient balayer la forge, le matin. Il a éteint. Il parle peu.",
				en = "A year. An old man comes to sweep the forge of a morning. He put out the light. He says little.",
				choices = {
					{ fr = "Vous lui parlez ?", en = "Do you talk to him?", next = "b" },
				},
			},
			b = {
				fr = "Je lui donne de la soupe. C'est déjà parler. Va voir le ciel, la cloche va sonner.",
				en = "I give him soup. That counts as talking. Go see the sky, the bell is about to ring.",
			},
		},
	},
	c8_ciel_rendues = {
		at = "ciel",
		who = "toi",
		lines = {
			a = {
				fr = "Le ciel garde une mince cicatrice. En bas, des gens se souviennent : on les entend rire et pleurer.",
				en = "The sky keeps a thin scar. Below, people remember: you can hear them laugh and cry.",
			},
		},
	},
	c8_ciel_gardees = {
		at = "ciel",
		who = "toi",
		lines = {
			a = {
				fr = "La fêlure s'est refermée, sauf le tronc. Ta main brille encore. Un Apaisé te sourit sans savoir.",
				en = "Only the trunk of the crack remains. Your hand still glows. One of the Soothed smiles, unknowing.",
			},
		},
	},
	c8_ciel_sceau = {
		at = "ciel",
		who = "toi",
		lines = {
			a = {
				fr = "Le ciel est entier. Pas une ligne. C'est magnifique. Le Village arrêté l'était aussi.",
				en = "The sky is whole. Not a line. It is beautiful. So was the Stopped Village.",
			},
		},
	},
	c8_lanterne = {
		at = "lanterne_de_la_place",
		who = "toi",
		openings = {
			{ requires = { "flag:lanterne=famille" }, node = "famille" },
			{ requires = { "flag:lanterne=ami" }, node = "ami" },
			{ requires = { "flag:lanterne=animal" }, node = "animal" },
		},
		lines = {
			a = {
				fr = "La cloche refondue sonne juste. Deux lanternes montent : Haldren, Ysaline. On t'en tend une.",
				en = "The recast bell rings true. Two lanterns rise: Haldren, Ysaline. Someone holds one out to you.",
				next = "q",
			},
			famille = {
				fr = "La cloche sonne juste. Haldren et Ysaline montent. L'an passé, ta lanterne : ta famille.",
				en = "The bell rings true. Haldren and Ysaline rise. Your lantern, that first night: your family.",
				next = "q",
			},
			ami = {
				fr = "La cloche sonne juste. Haldren et Ysaline montent. L'an passé, ta lanterne : un ami.",
				en = "The bell rings true. Haldren and Ysaline rise. Your lantern, that first night: a friend.",
				next = "q",
			},
			animal = {
				fr = "La cloche sonne juste. Haldren et Ysaline montent. L'an passé, ta lanterne : ta bête.",
				en = "The bell rings true. Haldren and Ysaline rise. Your lantern, that first night: your animal.",
				next = "q",
			},
			q = {
				who = "odile",
				fr = "Pour qui, cette année ?",
				en = "Who is it for, this year?",
				choices = {
					{ fr = "Pour Haldren.", en = "For Haldren.", next = "b" },
					{
						fr = "Pour quelqu'un que j'ai laissé partir.",
						en = "For someone I let go.",
						next = "b",
					},
					{ fr = "Pour ceux qui sont là.", en = "For those who are here.", next = "b" },
				},
			},
			b = {
				fr = "Tu ouvres les doigts. La lanterne monte. Tu ne la retiens pas.",
				en = "You open your fingers. The lantern rises. You do not hold it back.",
			},
		},
	},
} :: any

Chapitre8.quests = quests
Chapitre8.scenes = scenes

Chapitre8.noms = {
	tarn = { "Veuve Tarn", "Widow Tarn" },
	souvenir = { "Le Souvenir", "The Remembrance" },
	brune = { "Commandante Brune Estoc", "Commander Brune Estoc" },
	thessa = { "Maréchale Thessa", "Marshal Thessa" },
	lison = { "Lison", "Lison" },
	orsa = { "Capitaine Orsa Venn", "Captain Orsa Venn" },
	joss = { "Patron Joss", "Skipper Joss" },
	khane = { "Khane Ouldane", "Khane Ouldane" },
	severin = { "Séverin", "Séverin" },
	ysaline = { "Ysaline", "Ysaline" },
}

-- Identifiant à part : celui de la carte (dernier_feu) peut désigner un lieu de l'ancien monde.
Chapitre8.centres = {
	confins_dernier_feu = { x = -9650, z = -9150, fr = "Dernier-Feu", en = "Last Fire" },
}

Chapitre8.gens = {
	{
		id = "dernier_feu_veuve",
		place = "confins_dernier_feu",
		name = "Veuve Tarn",
		title = "Ancienne réparatrice",
		role = "habitant",
		female = true,
		x = -9650,
		z = -9160,
		hello = {
			fr = "C'est cassé ? Laisse-le comme ça un moment.",
			en = "Is it broken? Leave it that way a while.",
		},
	},
}

local function at(x: number, z: number, geste: string, fr: string, en: string): any
	return { x = x, z = z, geste = geste, fr = fr, en = en }
end

Chapitre8.points = {
	-- Les Confins
	table_des_cassures = at(-9634, -9150, "regarder", "La table des cassures", "The broken things"),
	cerceau = at(-14100, -12350, "regarder", "La fille au cerceau", "The girl with the hoop"),
	pierre_1 = at(-11060, -19580, "suivre", "Pierre suspendue", "Hanging stone"),
	pierre_2 = at(-11100, -19620, "suivre", "Pierre suspendue", "Hanging stone"),
	pierre_3 = at(-11140, -19660, "suivre", "Le Champ des Géants", "The Giants' Field"),
	fissure_1 = at(-20500, -19985, "travailler", "Première fissure", "First crack"),
	fissure_2 = at(-20485, -20000, "travailler", "Deuxième fissure", "Second crack"),
	fissure_3 = at(-20515, -20000, "travailler", "Troisième fissure", "Third crack"),
	enclume_sans_maitre = at(
		-20500,
		-20015,
		"travailler",
		"L'enclume sans maître",
		"The masterless anvil"
	),
	-- Sous la cathédrale (bâtiment pas encore posé : au niveau de la terrasse)
	tunnel = at(9440, -16450, "suivre", "Le tunnel", "The tunnel"),
	porte_de_thessa = at(9560, -16450, "parler", "La porte de Thessa", "Thessa's door"),
	cellule = at(9500, -16430, "attendre", "Ta cellule", "Your cell"),
	cellules = at(9470, -16470, "regarder", "Les cellules", "The cells"),
	cellules_2 = at(9500, -16475, "regarder", "Les cellules", "The cells"),
	cellules_3 = at(9530, -16470, "regarder", "Les cellules", "The cells"),
	trousseau = at(9548, -16478, "parler", "Le Sonneur", "The bell-ringer"),
	lison = at(9440, -16495, "parler", "Lison", "Lison"),
	orsa_a_la_crypte = at(9455, -16500, "parler", "Orsa Venn", "Orsa Venn"),
	pecheurs_a_la_crypte = at(9545, -16500, "parler", "Les pêcheurs", "The fishermen"),
	cavaliers_a_la_crypte = at(9560, -16495, "parler", "Les cavaliers", "The riders"),
	couronne_1 = at(9480, -16510, "chasser", "Première couronne", "First crown"),
	couronne_2 = at(9520, -16510, "chasser", "Deuxième couronne", "Second crown"),
	couronne_3 = at(9500, -16530, "chasser", "Troisième couronne", "Third crown"),
	garde_aux_couronnes = at(9500, -16514, "regarder", "Le Garde", "The Guard"),
	-- La nef et la forge du Primat
	nef = at(9500, -16555, "main", "La nef", "The nave"),
	parade_1 = at(9470, -16575, "chasser", "Parer", "Parry"),
	parade_2 = at(9530, -16575, "chasser", "Parer", "Parry"),
	parade_3 = at(9500, -16595, "chasser", "Parer", "Parry"),
	gardien_de_la_forge = at(9500, -16580, "regarder", "La forge du Primat", "The Prelate's forge"),
	cathedrale_primat = at(9500, -16615, "parler", "Le Primat", "The High Prelate"),
	voix = at(9470, -16630, "ecouter", "Une voix", "A voice"),
	coeur = at(9500, -16640, "main", "Le Cœur", "The Heart"),
	-- Val d'Aube, un an après
	ciel = at(-222, 7150, "regarder", "Le ciel", "The sky"),
}

Chapitre8.reperes = {
	village_arrete = { x = -14100, z = -12350, radius = 180 },
	foret_renversee = { x = -11060, z = -19580, radius = 180 },
	enclume_fendue = { x = -20500, z = -20000, radius = 60 },
	crypte = { x = 9500, z = -16505, radius = 24 },
}

return Chapitre8
