--!nonstrict
-- Chapitre 7 : « L'atelier sous la montagne » (Verte Démesure puis Terres de Braise, niveaux 125 à 160).
-- La question : quand faut-il s'arrêter ?
-- SECRET D'AUTEUR : ce chapitre reste côté serveur. Il est assemblé par Chapitre2Recit, et ses textes partent
-- déjà traduits au joueur, scène par scène : rien n'en est lisible d'avance dans shared/ ou client/.
-- Ce que le joueur apprend : la voix ment en se taisant ; Haldren part à sa place et ne reviendra pas.
-- Ce qu'il ne doit pas savoir : ce qu'est la voix. Aucun texte ne le dit.
-- Positions : repère de la nouvelle carte (docs/refonte/donnees/carte_orrevane.json), jamais vues en place.
-- Donjons `temple_colosse` et `faille_d_ardent` : DungeonService ne les ouvre pas, une chasse les remplace.

-- Atelier d'écriture : mêmes formes que Chapitre1 (voir shared/data/histoire/Ecriture).
local Chapitre7 = {}

Chapitre7.chapter = {
	id = "c7",
	title = { "L'atelier sous la montagne", "The Workshop Under the Mountain" },
}

local quests: { any } = {
	{
		id = "c7_01",
		title = { "La Grande Haie", "The Great Hedge" },
		level = 125,
		objectives = {
			{
				type = "talk",
				target = "tour_commandante",
				scene = "c7_brune",
				label = { "Préparer l'expédition avec Brune", "Plan the expedition with Brune" },
			},
			{
				type = "reach",
				target = "grande_haie",
				label = { "Franchir la Grande Haie", "Cross the Great Hedge" },
			},
			{
				type = "talk",
				target = "cruxmont_habitant",
				scene = "c7_oda",
				label = { "Voir Fondeuse Oda à Cruxmont", "See Oda the Founder in Cruxmont" },
			},
			{
				type = "interact",
				target = "galerie_muree",
				scene = "c7_galerie",
				label = { "Écouter la Galerie murée", "Listen at the Walled Gallery" },
			},
		},
		reward = { xp = 5200, ecus = 520 },
	},
	{
		id = "c7_02",
		title = { "L'encre vivante", "Living Ink" },
		level = 129,
		objectives = {
			{
				type = "reach",
				target = "ponts_de_feuillancre",
				label = { "Gagner Feuillancre", "Reach Feuillancre" },
			},
			{
				type = "talk",
				target = "feuillancre_encriere",
				scene = "c7_ombeline",
				label = { "Rencontrer l'Encrière Ombeline", "Meet Ombeline the Inkmaker" },
			},
			{
				type = "interact",
				target = "dessin_d_ombeline",
				scene = "c7_dessin",
				label = { "Regarder le dessin", "Look at the drawing" },
			},
		},
		reward = { xp = 5300, ecus = 530 },
	},
	{
		id = "c7_03",
		title = { "Le Jardin des Idoles", "The Garden of Idols" },
		level = 133,
		objectives = {
			{
				type = "reach",
				target = "allee_des_idoles",
				label = { "Trouver le Jardin des Idoles", "Find the Garden of Idols" },
			},
			{
				type = "useMark",
				target = "jardin_des_idoles",
				scene = "c7_idoles",
				label = { "Lever la marque devant un colosse", "Raise your mark before a colossus" },
			},
		},
		reward = { xp = 5400, ecus = 540 },
	},
	{
		id = "c7_04",
		title = { "Le Temple-Colosse", "The Colossus Temple" },
		level = 137,
		objectives = {
			{
				type = "reach",
				target = "temple_colosse",
				label = { "Gagner le Temple-Colosse", "Reach the Colossus Temple" },
			},
			{
				type = "dungeon",
				target = "temple_colosse",
				standIn = { type = "kill", target = "*", count = 14 },
				label = { "Traverser le Temple-Colosse", "Make your way through the temple" },
			},
			{
				type = "interact",
				target = "colosse_agenouille",
				scene = "c7_genou",
				label = { "Approcher le Dernier Colosse", "Approach the Last Colossus" },
			},
		},
		reward = { xp = 6500, ecus = 620 },
	},
	{
		id = "c7_05",
		title = { "Le feu vivant", "The Living Fire" },
		level = 141,
		objectives = {
			{
				type = "reach",
				target = "pentes_de_brasillon",
				label = { "Monter à Brasillon", "Climb to Brasillon" },
			},
			{
				type = "talk",
				target = "brasillon_donneur",
				scene = "c7_kolven",
				label = { "Demander le huitième feu à Kolven", "Ask Kolven for the eighth fire" },
			},
			{
				type = "interact",
				target = "foyer_de_kolven",
				scene = "c7_feu",
				label = { "Tenir le feu vivant", "Hold the living fire" },
			},
		},
		reward = { xp = 5600, ecus = 560 },
	},
	{
		id = "c7_06",
		title = { "La Faille d'Ardent", "Ardent's Rift" },
		level = 145,
		objectives = {
			{
				type = "reach",
				target = "faille_d_ardent",
				label = { "Gagner la Faille d'Ardent", "Reach Ardent's Rift" },
			},
			{
				type = "dungeon",
				target = "faille_d_ardent",
				standIn = { type = "kill", target = "*", count = 16 },
				label = { "Descendre dans la faille", "Go down into the rift" },
			},
			{
				type = "interact",
				target = "enclume_de_cendre",
				scene = "c7_cendrier",
				label = { "Regarder le Cendrier Premier", "Watch the First Ashen Smith" },
			},
		},
		reward = { xp = 6700, ecus = 640 },
	},
	{
		id = "c7_07",
		title = { "La Lame Sans Nom", "The Nameless Blade" },
		level = 150,
		objectives = {
			{
				type = "talk",
				target = "atelier_haldren",
				scene = "c7_retrouvailles",
				label = { "Retrouver Haldren sous la montagne", "Find Haldren under the mountain" },
			},
			{
				type = "choose",
				target = "lame",
				scene = "c7_lame",
				at = "creuset_de_l_atelier",
				label = { "Choisir ce que l'on fond", "Choose what goes in the fire" },
			},
			{
				type = "forge",
				target = "arme",
				standIn = { type = "interact", target = "enclume_de_l_atelier" },
				label = { "Forger le chef-d'œuvre", "Forge your masterpiece" },
			},
			{
				type = "interact",
				target = "lame_sans_nom",
				scene = "c7_trempe",
				label = { "Tremper la lame", "Quench the blade" },
			},
		},
		reward = { xp = 7500, ecus = 720 },
	},
	{
		id = "c7_08",
		title = { "Le visiteur", "The Visitor" },
		level = 154,
		objectives = {
			{
				type = "rest",
				target = "paillasse_de_l_atelier",
				label = { "Se reposer près du feu", "Rest by the fire" },
			},
			{
				type = "talk",
				target = "visiteur",
				scene = "c7_visiteur",
				label = { "Recevoir le visiteur", "Greet the visitor" },
			},
		},
		reward = { xp = 6000, ecus = 600 },
	},
	{
		id = "c7_09",
		title = { "À ma place", "In My Place" },
		level = 157,
		objectives = {
			{
				type = "talk",
				target = "atelier_haldren",
				scene = "c7_veille",
				label = { "Parler à Haldren", "Talk to Haldren" },
			},
			{
				type = "interact",
				target = "atelier",
				scene = "c7_prise",
				label = { "Ouvrir la porte de l'atelier", "Open the workshop door" },
			},
			{
				type = "interact",
				target = "tablier_de_haldren",
				scene = "c7_tablier",
				label = { "Ramasser ce qui reste", "Pick up what is left" },
			},
		},
		reward = { xp = 6200, ecus = 620 },
	},
	{
		id = "c7_10",
		title = { "Allumer le feu", "Light the Fire" },
		level = 160,
		objectives = {
			{
				type = "reach",
				target = "porte_de_braise",
				label = { "Gagner la Porte de Braise", "Reach the Ember Gate" },
			},
			{
				type = "reach",
				target = "val_daube",
				label = { "Rentrer au Val d'Aube", "Go home to Val d'Aube" },
			},
			{
				type = "talk",
				target = "val_daube_doyenne",
				scene = "c7_odile",
				label = { "Le dire à la Doyenne Odile", "Tell Elder Odile" },
			},
			{
				type = "interact",
				target = "foyer_du_val",
				scene = "c7_allumer",
				label = { "Rallumer la forge", "Light the forge again" },
			},
			{
				type = "interact",
				target = "forge_du_val",
				scene = "c7_marteau",
				label = { "Prendre le marteau", "Take the hammer" },
			},
		},
		reward = { xp = 7000, ecus = 700 },
	},
} :: any -- (le vérificateur de types se perd dans ces grandes tables ; les tests les contrôlent)

Chapitre7.quests = quests

local scenes: { [string]: any } = {
	c7_brune = {
		at = "tour_commandante",
		who = "brune",
		lines = {
			a = {
				fr = "La jungle. Personne n'y entre seul, et je n'aime pas compter les absents. Mes Lames passent devant.",
				en = "The jungle. Nobody goes in alone, and I don't like counting the missing. My Blades go first.",
				choices = {
					{ fr = "Que cherche-t-on ?", en = "What are we looking for?", next = "b" },
				},
			},
			b = {
				fr = "Le huitième feu. Et un mot est arrivé pour toi, d'une écriture de forgeron. Cinq mots.",
				en = "The eighth fire. And a note came for you, in a blacksmith's hand. Five words.",
				next = "c",
			},
			c = {
				fr = "« Sous la montagne. Je t'attends. » ... Il a maigri, m'a dit le porteur. Mets des bottes hautes.",
				en = "\"Under the mountain. I'll wait.\" ... He's grown thin, the runner said. Wear tall boots.",
			},
		},
	},
	c7_oda = {
		at = "cruxmont_habitant",
		who = "oda",
		lines = {
			a = {
				fr = "Tu viens du dehors ? La galerie murée sonne sous les pioches. Depuis douze ans que j'écoute.",
				en = "You're from outside? The walled gallery rings under the picks. I've listened for twelve years.",
				choices = {
					{ fr = "Qui est derrière ?", en = "Who is behind it?", next = "b" },
					{ fr = "Je vais écouter.", en = "I'll go and listen.", next = "c" },
				},
			},
			b = {
				fr = "Mon mari. Ou ce qu'il en reste. On ne rouvre pas sans savoir ce qu'on veut retrouver.",
				en = "My husband. Or what's left of him. You don't dig without knowing what you hope to find.",
				next = "c",
			},
			c = {
				fr = "Colle ton oreille au mur. Ne tape pas. S'il répond, ne me le dis pas tout de suite.",
				en = "Put your ear to the wall. Don't knock. If it answers, don't tell me straight away.",
			},
		},
	},
	c7_galerie = {
		at = "galerie_muree",
		who = "toi",
		lines = {
			a = {
				fr = "La pierre sonne toute seule, lentement, comme un marteau qui n'a pas fini son ouvrage.",
				en = "The stone rings by itself, slowly, like a hammer that hasn't finished its work.",
				choices = {
					{ fr = "Écouter encore.", en = "Listen longer.", next = "b" },
				},
			},
			b = {
				fr = "Ta marque répond au même rythme. Tu retires la main. Derrière, le bruit continue sans toi.",
				en = "Your mark answers in the same rhythm. You pull your hand away. Behind, the sound goes on without you.",
			},
		},
	},
	c7_ombeline = {
		at = "feuillancre_encriere",
		who = "ombeline",
		lines = {
			a = {
				fr = "Chut. Ici on écrit avec ce qui pousse. Les gens pressés font des taches.",
				en = "Hush. Here we write with what grows. People in a hurry make blots.",
				choices = {
					{
						fr = "On m'a parlé d'un dessin.",
						en = "I heard about a drawing.",
						next = "b",
					},
				},
			},
			b = {
				fr = "Je ne le montre pas. Je dessine des choses, et parfois elles arrivent. Celle-ci est arrivée avant moi.",
				en = "I don't show it. I draw things, and sometimes they happen. This one happened before I was born.",
				next = "c",
			},
			c = {
				fr = "Tu as la marque. Bon. Regarde-le sur la table. Sans le toucher, l'encre est encore vive.",
				en = "You bear the mark. Fine. Look, it's on the table. Don't touch, the ink is still alive.",
			},
		},
	},
	c7_dessin = {
		at = "dessin_d_ombeline",
		who = "toi",
		lines = {
			a = {
				fr = "Des géants, bras grands ouverts. Sous chacun, des enfants. Aucun géant ne frappe.",
				en = "Giants with their arms spread wide. Under each one, children. Not one giant is striking.",
				choices = {
					{ fr = "Regarder leurs visages.", en = "Look at their faces.", next = "b" },
				},
			},
			b = {
				fr = "Les enfants ne s'enfuient pas. Ils sont à l'abri. Tu penses au colosse de ton village.",
				en = "The children aren't running. They're sheltered. You think of the colossus in your village.",
			},
		},
	},
	c7_idoles = {
		at = "jardin_des_idoles",
		who = "toi",
		lines = {
			a = {
				fr = "Ils sont là, debout sous les lianes, bras ouverts. Exactement comme celui de la colline.",
				en = "There they are, standing under the vines, arms wide. Just like the one on the hill.",
				choices = {
					{ fr = "Lever ta marque.", en = "Raise your mark.", next = "b" },
				},
			},
			b = {
				fr = "Le plus proche se penche à peine. Il ne frappe pas. Il couvre. Il a toujours couvert.",
				en = "The nearest one leans, barely. It does not strike. It shelters. It always did.",
				next = "c",
			},
			c = {
				fr = "Celui du Val d'Aube tombait les bras ouverts. Il ne t'attaquait pas. Et tu l'as frappé.",
				en = "The one in Val d'Aube fell with open arms. It wasn't attacking you. And you struck it.",
				next = "d",
			},
			d = {
				fr = "La voix ne dit rien. Elle le savait depuis le début. Elle ne t'a pas arrêté.",
				en = "The voice says nothing. It knew from the start. It did not stop you.",
			},
		},
	},
	c7_genou = {
		at = "colosse_agenouille",
		who = "toi",
		lines = {
			a = {
				fr = "Le Dernier Colosse lève le poing, voit ta marque, et s'arrête. Il pose un genou à terre.",
				en = "The Last Colossus raises its fist, sees your mark, and stops. It goes down on one knee.",
				choices = {
					{ fr = "Poser la main sur lui.", en = "Lay your hand on it.", next = "b" },
				},
			},
			b = {
				fr = "Dans sa paume ouverte, un bloc de métal tiède. Il te le tend et ne bouge plus.",
				en = "In its open palm, a block of warm metal. It holds it out to you and moves no more.",
				effects = {
					{ kind = "giveItem", item = "lingot_fer", count = 6, claim = "colosse" },
				},
			},
		},
	},
	c7_kolven = {
		at = "brasillon_donneur",
		who = "kolven",
		lines = {
			a = {
				fr = "PARLE EN FACE ! Je lis sur les lèvres. Sept feux ? Alors il te manque celui qui mord.",
				en = "FACE ME WHEN YOU TALK! I read lips. Seven fires? Then you're missing the one that bites.",
				choices = {
					{ fr = "Comment l'allume-t-on ?", en = "How do you light it?", next = "b" },
				},
			},
			b = {
				fr = "Allumer ? Ha ! Un enfant allume. Le difficile, ce n'est pas d'allumer.",
				en = "Light it? Ha! A child can light one. Lighting it isn't the hard part.",
				choices = {
					{
						fr = "Qu'est-ce qui est difficile ?",
						en = "What is the hard part?",
						next = "c",
					},
				},
			},
			c = {
				fr = "C'est de poser le marteau. Va au foyer. Tiens le feu vivant, et arrête à temps.",
				en = "Putting the hammer down. Go to the hearth. Hold the living fire, and stop in time.",
			},
		},
	},
	c7_feu = {
		at = "foyer_de_kolven",
		who = "kolven",
		lines = {
			a = {
				fr = "La braise bouge toute seule. Frappe. Encore. Elle devient belle. Encore ?",
				en = "The ember moves on its own. Strike. Again. It's getting beautiful. Again?",
				choices = {
					{ fr = "Poser le marteau.", en = "Put the hammer down.", next = "b" },
					{ fr = "Frapper encore une fois.", en = "Strike once more.", next = "c" },
				},
			},
			b = {
				fr = "Voilà. Huitième feu. Elle n'est pas parfaite, et elle tiendra cent ans.",
				en = "There. Eighth fire. It isn't perfect, and it will last a hundred years.",
			},
			c = {
				fr = "Crac. Tu vois ? Tout le monde frappe une fois de trop. Huitième feu quand même. Retiens ça.",
				en = "Crack. See? Everyone strikes once too often. Eighth fire all the same. Remember that.",
			},
		},
	},
	c7_cendrier = {
		at = "enclume_de_cendre",
		who = "toi",
		lines = {
			a = {
				fr = "Le Cendrier Premier forge encore. Son bras est en cendre, l'enclume aussi. Rien n'en sort.",
				en = "The First Ashen Smith is still forging. His arm is ash, the anvil too. Nothing comes of it.",
				choices = {
					{ fr = "Lui dire d'arrêter.", en = "Tell him to stop.", next = "b" },
					{ fr = "Le regarder travailler.", en = "Watch him work.", next = "c" },
				},
			},
			b = {
				fr = "Il répond sans lever la tête : « Encore un coup. Après, ce sera parfait. »",
				en = 'He answers without looking up: "One more blow. After that it will be perfect."',
				next = "d",
			},
			c = {
				fr = "Il mesure, corrige, recommence. Il a dû être très bon. Il n'a jamais su s'arrêter.",
				en = "He measures, corrects, starts over. He must have been very good. He never knew when to stop.",
				next = "d",
			},
			d = {
				fr = "Son marteau se défait en poussière. Ses mains continuent quelques coups, puis se taisent.",
				en = "His hammer crumbles to dust. His hands strike a few more times, then fall silent.",
			},
		},
	},
	c7_retrouvailles = {
		at = "atelier_haldren",
		who = "haldren",
		lines = {
			a = {
				fr = "Te voilà. Tu as mangé ? Assieds-toi. Ici, personne ne nous entend.",
				en = "There you are. Eaten yet? Sit down. Nobody hears us here.",
				choices = {
					{
						fr = "Pourquoi sous la montagne ?",
						en = "Why under the mountain?",
						next = "b",
					},
					{ fr = "Vous avez maigri.", en = "You've grown thin.", next = "c" },
				},
			},
			b = {
				fr = "On m'a suivi longtemps. La roche cache la marque. Même celle que je n'ai plus.",
				en = "They followed me for long. Rock hides a mark. Even one I've lost.",
				next = "d",
			},
			c = {
				fr = "La neige, puis la route. Ça va. Les mains tiennent encore. Assez pour ce soir.",
				en = "Snow, then the road. I'm fine. My hands still hold. Enough for tonight.",
				next = "d",
			},
			d = {
				fr = "Huit feux. Une seule lame. Voici du fer. Le reste, c'est toi.",
				en = "Eight fires. One blade. Here is iron. The rest is you.",
				effects = { { kind = "giveItem", item = "fer_brut", count = 12, claim = "fer" } },
			},
		},
	},
	c7_lame = {
		at = "creuset_de_l_atelier",
		who = "haldren",
		lines = {
			a = {
				fr = "Le creuset attend. Une chose de plus y va. J'ai posé les deux là.",
				en = "The crucible is waiting. One more thing goes in. I've laid both there.",
				choices = {
					{ fr = "Lesquelles ?", en = "Which two?", next = "b" },
				},
			},
			b = {
				fr = "Des éclats tombés du ciel. Et la petite lame de l'apprentie, gravée « Y. ».",
				en = 'Shards fallen from the sky. And the apprentice\'s little blade, marked "Y.".',
				next = "v",
			},
			v = {
				who = "voix",
				fr = "Mets tout. Plus il y en a, moins ça fait mal.",
				en = "Put it all in. The more there is, the less it hurts.",
				next = "c",
			},
			c = {
				fr = "Les éclats, c'est plus fort. La petite, moins. Choisis. Je ne dirai rien.",
				en = "Shards make it stronger. Hers, weaker. Choose. I'll say nothing.",
				choices = {
					{
						fr = "Les éclats : la lame la plus puissante.",
						en = "The shards: the most powerful blade.",
						next = "eclats",
						effects = { { kind = "setFlag", flag = "lame", value = "eclats" } },
					},
					{
						fr = "La petite lame : moins forte, mais à elle.",
						en = "Her little blade: weaker, but hers.",
						next = "enfant",
						effects = { { kind = "setFlag", flag = "lame", value = "enfant" } },
					},
					{ fr = "Pas tout de suite.", en = "Not just yet.", later = true },
				},
			},
			eclats = {
				who = "toi",
				fr = "Ils fondent d'un coup. Le métal chante. Haldren recule d'un pas, sans un mot.",
				en = "They melt at once. The metal sings. Haldren takes one step back, without a word.",
			},
			enfant = {
				who = "toi",
				fr = "Elle fond lentement. Haldren la regarde jusqu'au bout. Puis il te tend le marteau.",
				en = "It melts slowly. Haldren watches it to the very end. Then he hands you the hammer.",
			},
		},
	},
	c7_trempe = {
		at = "lame_sans_nom",
		who = "haldren",
		lines = {
			a = {
				fr = "Elle est là. Plonge-la. Compte avec moi. Ne regarde pas le mur.",
				en = "There she is. Quench her. Count with me. Don't watch the wall.",
				choices = {
					{ fr = "Compter.", en = "Count.", next = "b" },
				},
			},
			b = {
				fr = "Huit... neuf... dix. Sors-la. ... C'est mieux que moi. Voilà.",
				en = "Eight... nine... ten. Lift it. ... Better than mine. There.",
				choices = {
					{ fr = "Comment l'appeler ?", en = "What should we call it?", next = "c" },
				},
			},
			c = {
				fr = "Ne la nomme pas. Une lame nommée réclame. Celle-là se taira.",
				en = "Don't name her. A named blade makes demands. This one keeps quiet.",
			},
		},
	},
	c7_visiteur = {
		at = "visiteur",
		who = "primat",
		lines = {
			a = {
				fr = "Bonsoir. Je viens seul, sans garde. Pardonne l'heure. Je sais comment tu t'appelles.",
				en = "Good evening. I come alone, with no guard. Forgive the hour. I know your name.",
				choices = {
					{ fr = "Que voulez-vous ?", en = "What do you want?", next = "b" },
				},
			},
			b = {
				fr = "Ta marque. Je la demande, je ne la prends pas. Tu ne souffrirais pas. J'y veille.",
				en = "Your mark. I am asking, not taking. You would feel no pain. I would see to it.",
				choices = {
					{ fr = "Non.", en = "No.", next = "c" },
					{ fr = "Pour quoi faire ?", en = "What for?", next = "d" },
				},
			},
			c = {
				fr = "Je comprends. Moi aussi, j'aurais dit non. Réfléchis encore un peu, si tu peux.",
				en = "I understand. I would have said no too. Think a little longer, if you can.",
				next = "e",
			},
			d = {
				fr = "Pour réparer ce qu'on dit irréparable. Tu as bien une personne, toi aussi, n'est-ce pas ?",
				en = "To mend what they say cannot be mended. You have someone too, don't you?",
				next = "e",
			},
			e = {
				fr = "Haldren. Tu as gardé son tablier.",
				en = "Haldren. You kept her apron.",
				next = "f",
			},
			f = {
				who = "toi",
				fr = "Il part. Haldren ne bouge pas. Longtemps, il tient le petit tablier dans ses mains.",
				en = "He leaves. Haldren does not move. For a long while he holds the small apron in his hands.",
			},
		},
	},
	c7_veille = {
		at = "atelier_haldren",
		who = "haldren",
		lines = {
			a = {
				fr = "Il reviendra avec du monde. Il est poli. Il n'abandonne pas.",
				en = "He'll come back with others. He's polite. He doesn't give up.",
				choices = {
					{ fr = "Partons tout de suite.", en = "Let's leave now.", next = "b" },
					{ fr = "Je ne la donnerai pas.", en = "I won't give it up.", next = "b" },
				},
			},
			b = {
				fr = "Écoute. Sans marque, on ne revient pas. Toi, tu reviens. Moi, non.",
				en = "Listen. Without a mark, you don't return. You return. I don't.",
				next = "c",
			},
			c = {
				fr = "Alors retiens ça. Arrête avant le coup de trop. Voilà toute ma leçon.",
				en = "So remember this. Stop before one blow too many. That's my whole lesson.",
			},
		},
	},
	c7_prise = {
		at = "atelier",
		who = "toi",
		lines = {
			a = {
				fr = "Des manteaux blancs à la porte. Un Veilleur demande, très poliment : « La main marquée. »",
				en = 'White cloaks at the door. A Vigil asks, very politely: "The marked hand."',
				choices = {
					{ fr = "Avancer la tienne.", en = "Hold out yours.", next = "b" },
				},
			},
			b = {
				fr = "Haldren passe devant toi. Il tend sa main brûlée. « Prenez la mienne. Elle a déjà servi. »",
				en = 'Haldren steps in front of you. He holds out his burned hand. "Take mine. It\'s been used."',
				choices = {
					{ fr = "« Non ! »", en = '"No!"', next = "c" },
					{ fr = "Retenir son bras.", en = "Hold his arm.", next = "c" },
				},
			},
			c = {
				fr = "Il te repousse, doucement. « Reste. Garde le feu. » La porte se referme sur lui.",
				en = 'He pushes you back, gently. "Stay. Keep the fire." The door closes on him.',
				next = "d",
			},
			d = {
				fr = "Une lueur sous la porte, puis plus rien. Sans marque, il ne reviendra pas.",
				en = "A glow under the door, then nothing. With no mark, he will not come back.",
				next = "e",
			},
			e = {
				fr = "Tu demandes à la voix de le ramener. Elle ne dit ni oui ni non. Elle se tait.",
				en = "You ask the voice to bring him back. It says neither yes nor no. It stays silent.",
			},
		},
	},
	c7_tablier = {
		at = "tablier_de_haldren",
		who = "toi",
		lines = {
			a = {
				fr = "Sur le seuil : son tablier, plié. Dessous, le petit, réparé à l'étain, couture grise.",
				en = "On the step: his apron, folded. Beneath it, the small one, mended with tin, a grey seam.",
				choices = {
					{ fr = "Prendre les deux.", en = "Take both.", next = "b" },
				},
			},
			b = {
				fr = "La voix savait qu'ils viendraient. Elle n'a rien dit. Se taire aussi, ça trompe.",
				en = "The voice knew they would come. It said nothing. Silence can deceive too.",
			},
		},
	},
	c7_odile = {
		at = "val_daube_doyenne",
		who = "odile",
		lines = {
			a = {
				fr = "Tu es seul. Tu portes deux tabliers. ... Assieds-toi. Ne dis rien encore.",
				en = "You're alone. You carry two aprons. ... Sit. Don't say anything yet.",
				choices = {
					{ fr = "Il a pris ma place.", en = "He took my place.", next = "b" },
					{ fr = "Il ne reviendra pas.", en = "He isn't coming back.", next = "b" },
				},
			},
			b = {
				fr = "Vieille bourrique. ... Il disait qu'il lui restait une chose à bien faire. C'était toi.",
				en = "Stubborn old mule. ... He said he had one thing left to do right. It was you.",
				next = "c",
			},
			c = {
				fr = "Sa forge est froide. Personne d'autre ne l'allumera. Va.",
				en = "His forge is cold. Nobody else is going to light it. Go.",
			},
		},
	},
	c7_allumer = {
		at = "foyer_du_val",
		who = "toi",
		lines = {
			a = {
				fr = "La forge sent la cendre froide. La petite tasse est toujours là-haut. Le soufflet attend.",
				en = "The forge smells of cold ash. The little cup is still up there. The bellows wait.",
				choices = {
					{ fr = "Battre le briquet.", en = "Strike the flint.", next = "b" },
				},
			},
			b = {
				fr = "Le feu prend. Personne ne te dit comment faire. Tu sais. Il ne s'éteindra plus.",
				en = "The fire catches. Nobody tells you how. You know. It will not go out again.",
			},
		},
	},
	c7_marteau = {
		at = "forge_du_val",
		who = "toi",
		lines = {
			a = {
				fr = "Son marteau est posé droit, manche vers toi. Il le rangeait toujours dans l'autre sens.",
				en = "His hammer lies straight, handle toward you. He always put it away the other way round.",
				choices = {
					{ fr = "Prendre le marteau.", en = "Take the hammer.", next = "b" },
				},
			},
			b = {
				fr = "Il est lourd, puis juste. Dehors, quelqu'un attend avec une charnière cassée.",
				en = "It is heavy, then just right. Outside, someone is waiting with a broken hinge.",
				next = "c",
			},
			c = {
				fr = "C'est ta forge, maintenant. Le premier travail est pour la charnière.",
				en = "It's your forge now. The first job is the hinge.",
			},
		},
	},
} :: any

Chapitre7.scenes = scenes

Chapitre7.noms = {
	oda = { "Fondeuse Oda", "Oda the Founder" },
	ombeline = { "Encrière Ombeline", "Ombeline the Inkmaker" },
	kolven = { "Forge-maître Kolven", "Forgemaster Kolven" },
	primat = { "Le Primat", "The Primate" },
}

-- Lieux du chapitre sur la nouvelle carte. Identifiants à part : ceux de la carte (cruxmont, brasillon) désignent
-- encore les lieux de l'ancien monde.
Chapitre7.centres = {
	cite_cruxmont = { x = 16700, z = -4850, fr = "Cruxmont", en = "Cruxmont" },
	cite_feuillancre = { x = 24700, z = -8250, fr = "Feuillancre", en = "Feuillancre" },
	cite_brasillon = { x = 13700, z = 8350, fr = "Brasillon", en = "Brasillon" },
	atelier_braise = {
		x = 12400,
		z = 7700,
		fr = "L'atelier sous la montagne",
		en = "The workshop under the mountain",
	},
}

local function person(
	id: string,
	place: string,
	name: string,
	title: string,
	x: number,
	z: number,
	female: boolean,
	fr: string,
	en: string,
	deplace: boolean?
): any
	return {
		id = id,
		place = place,
		name = name,
		title = title,
		role = "habitant",
		female = female,
		x = x,
		z = z,
		hello = { fr = fr, en = en },
		deplace = deplace,
	}
end

local haldren = person(
	"atelier_haldren",
	"atelier_braise",
	"Maître Haldren",
	"Forgeron",
	12390,
	7690,
	false,
	"Le feu baisse. Souffle un peu.",
	"Fire's low. Work the bellows."
)
haldren.forge = true

Chapitre7.gens = {
	person(
		"cruxmont_habitant",
		"cite_cruxmont",
		"Fondeuse Oda",
		"Fondeuse",
		16700,
		-4860,
		true,
		"La montagne chante, la nuit. Ça dépend pour qui.",
		"The mountain sings at night. Depends who for.",
		true
	),
	person(
		"feuillancre_encriere",
		"cite_feuillancre",
		"Ombeline",
		"Encrière",
		24700,
		-8260,
		true,
		"Parle moins fort, l'encre prend.",
		"Keep your voice down, the ink is setting."
	),
	person(
		"brasillon_donneur",
		"cite_brasillon",
		"Kolven",
		"Forge-maître",
		13700,
		8340,
		false,
		"EN FACE ! Je n'entends rien, je lis.",
		"FACE ME! Can't hear a thing, I read lips.",
		true
	),
	haldren,
	person(
		"visiteur",
		"atelier_braise",
		"Un visiteur",
		"Voyageur",
		12420,
		7712,
		false,
		"Ne te dérange pas pour moi.",
		"Don't trouble yourself on my account."
	),
}

local function at(x: number, z: number, geste: string, fr: string, en: string): any
	return { x = x, z = z, geste = geste, fr = fr, en = en }
end

-- Dans la forge de Haldren (bâtiment déjà posé).
local function forge(ici: { number }, geste: string, fr: string, en: string): any
	return { dans = "forge_haldren", ici = ici, geste = geste, fr = fr, en = en }
end

Chapitre7.points = {
	-- Verte Démesure
	galerie_muree = at(17900, -2610, "ecouter", "La Galerie murée", "The Walled Gallery"),
	dessin_d_ombeline = at(24712, -8268, "regarder", "Le dessin", "The drawing"),
	jardin_des_idoles = at(26680, 2290, "main", "Les colosses debout", "The standing colossi"),
	colosse_agenouille = at(22500, -6000, "main", "Le Dernier Colosse", "The Last Colossus"),
	-- Terres de Braise
	foyer_de_kolven = at(13720, 8330, "travailler", "Le foyer de Kolven", "Kolven's hearth"),
	enclume_de_cendre = at(11000, 5250, "regarder", "L'enclume de cendre", "The ashen anvil"),
	-- L'atelier sous la montagne
	creuset_de_l_atelier = at(12382, 7680, "travailler", "Le creuset", "The crucible"),
	enclume_de_l_atelier = at(12398, 7678, "travailler", "L'enclume", "The anvil"),
	lame_sans_nom = at(12410, 7682, "travailler", "Le bac de trempe", "The quenching trough"),
	paillasse_de_l_atelier = at(12370, 7712, "asseoir", "La paillasse", "The pallet"),
	atelier = at(12400, 7740, "main", "La porte de l'atelier", "The workshop door"),
	tablier_de_haldren = at(12408, 7744, "ramasser", "Le tablier plié", "The folded apron"),
	-- La forge du Val d'Aube
	foyer_du_val = forge({ 3, 0.6, 0 }, "travailler", "Le foyer froid", "The cold hearth"),
	forge_du_val = forge({ 6.5, 0.6, 3.5 }, "ramasser", "Le marteau", "The hammer"),
}

Chapitre7.reperes = {
	grande_haie = { x = 6290, z = -4420, radius = 150 },
	ponts_de_feuillancre = { x = 24700, z = -8250, radius = 200 },
	allee_des_idoles = { x = 26680, z = 2290, radius = 200 },
	temple_colosse = { x = 22500, z = -6000, radius = 150 },
	pentes_de_brasillon = { x = 13700, z = 8350, radius = 200 },
	faille_d_ardent = { x = 11000, z = 5250, radius = 500 },
	porte_de_braise = { x = 3060, z = 3650, radius = 200 },
	-- Le village : aucune ville de la carte ne signale encore cette arrivée.
	val_daube = { x = -250, z = 7150, radius = 250 },
}

return Chapitre7
