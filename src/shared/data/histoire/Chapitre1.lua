--!strict
-- Chapitre 1 : « Ce que la brume garde » (Auréval, Route de la Sylve, Hautépine, niveaux 19 à 27 ; réglés par tests/ParcoursTranche : jamais plus de 5 min de chasse)..
-- La question : protéger quelqu'un, est-ce le cacher ?
-- Ce que le joueur ne doit pas encore savoir : ce qu'on fait aux marqués là-haut. Personne ici ne le sait
-- non plus, et Morvane est sincère. Aucun texte ne la rend inquiétante.

local Ecriture = require("./Ecriture")
local Gens = require("./Gens")
local Lieux = require("./Lieux")

local Chapitre1 = {}

Chapitre1.chapter = {
	id = "c1",
	title = { "Ce que la brume garde", "What the Mist Keeps" },
}

local quests: { Ecriture.Quest } = {
	{
		id = "c1_01",
		title = { "Une carte de bois", "A Wooden Card" },
		level = 18,
		chasse = "chasse_loin",
		objectives = {
			{
				type = "talk",
				target = "tour_greffiere",
				scene = "c1_pelagie",
				label = { "T'inscrire auprès de Pélagie", "Sign up with Pélagie" },
			},
			{
				type = "talk",
				target = "tour_commandante",
				scene = "c1_brune",
				label = { "Rencontrer Brune Estoc", "Meet Brune Estoc" },
			},
			{
				type = "kill",
				target = "*",
				count = 8,
				-- Aucun repaire près d'Auréval (StoryFlow.readiness).
				lien = "chasse_aureval",
				standIn = {
					type = "interact",
					target = "contrat_1",
					path = { "contrat_1", "contrat_2", "contrat_3" },
				},
				label = { "Honorer ton premier contrat", "Fulfil your first contract" },
			},
			{
				type = "talk",
				target = "tour_commandante",
				scene = "c1_retour",
				label = { "Revenir le dire à Brune", "Come back and tell Brune" },
			},
		},
		reward = { xp = 1300, ecus = 150 },
	},
	{
		id = "c1_02",
		title = { "Les cloches à brume", "The Fog Bells" },
		level = 19,
		chasse = "chasse_loin",
		objectives = {
			{
				type = "interact",
				target = "borne_de_la_sylve",
				scene = "c1_brume",
				label = { "Entrer dans la brume", "Walk into the fog" },
			},
			{
				type = "interact",
				target = "cloche_1",
				path = { "cloche_1", "cloche_2", "cloche_3" },
				label = { "Suivre les cloches", "Follow the bells" },
			},
			{
				type = "interact",
				target = "cloche_muette",
				scene = "c1_cloche",
				label = { "Trouver la cloche qui se tait", "Find the bell that's silent" },
			},
			{
				type = "reach",
				target = "hautepine",
				label = { "Gagner Hautépine", "Reach Hautépine" },
			},
		},
		reward = { xp = 1900, ecus = 120 },
	},
	{
		id = "c1_03",
		title = { "Dix lits vides", "Ten Empty Beds" },
		level = 21,
		chasse = "chasse_loin",
		objectives = {
			{
				type = "talk",
				target = "hautepine_habitant",
				scene = "c1_maelis",
				label = { "Écouter Maëlis", "Listen to Maëlis" },
			},
			{
				type = "interact",
				target = "dix_lits",
				scene = "c1_lits",
				label = { "Voir les dix lits", "See the ten beds" },
			},
			{
				type = "talk",
				target = "hautepine_donneur",
				scene = "c1_redan",
				label = { "Trouver la chasseuse Rédan", "Find Rédan the hunter" },
			},
			{
				type = "interact",
				target = "trace_1",
				path = { "trace_1", "trace_2", "trace_3" },
				label = { "Suivre les traces en forêt", "Follow the tracks into the woods" },
			},
		},
		reward = { xp = 1200, ecus = 120 },
	},
	{
		id = "c1_04",
		title = { "Le feu de sève", "The Sap Fire" },
		level = 22,
		chasse = "chasse_loin",
		objectives = {
			{
				type = "talk",
				target = "hautepine_habitant",
				scene = "c1_seve",
				label = { "Demander une lumière à Maëlis", "Ask Maëlis for a light" },
			},
			{
				type = "useMark",
				target = "vieux_chene",
				scene = "c1_chene",
				label = { "Poser ta marque sur le chêne", "Lay your mark on the oak" },
			},
			{
				type = "gather",
				target = "bois_cendre",
				kind = "arbre",
				count = 6,
				lien = "bois_loin",
				standIn = {
					type = "interact",
					target = "branche_1",
					path = { "branche_1", "branche_2", "branche_3" },
				},
				label = { "Rapporter six pièces de bois", "Bring back six pieces of wood" },
			},
			{
				type = "interact",
				target = "etabli_de_maelis",
				scene = "c1_lanterne",
				label = { "Fabriquer la lanterne à brume", "Make the mist lantern" },
			},
		},
		reward = { xp = 1400, ecus = 140 },
	},
	{
		id = "c1_05",
		title = { "Le cerf qu'on ne chasse pas", "The Stag You Don't Hunt" },
		level = 23,
		chasse = "chasse_loin",
		objectives = {
			{
				type = "talk",
				target = "hautepine_donneur",
				scene = "c1_cerf",
				label = { "Retrouver Rédan à la nuit", "Meet Rédan at nightfall" },
			},
			{
				type = "rest",
				target = "affut",
				label = { "Attendre à l'affût", "Wait in the hide" },
			},
			{
				type = "escort",
				target = "cerf_blanc",
				path = { "cerf_1", "cerf_2", "cerf_3" },
				label = { "Suivre la bête blanche", "Follow the white beast" },
			},
			{
				type = "interact",
				target = "clairiere",
				scene = "c1_clairiere",
				label = { "Entrer dans la clairière", "Step into the clearing" },
			},
		},
		reward = { xp = 1500, ecus = 150 },
	},
	{
		id = "c1_06",
		title = { "Les Souterrains de la Sylve", "Beneath the Greywood" },
		level = 24,
		chasse = "chasse_loin",
		objectives = {
			{
				type = "reach",
				target = "souterrains_de_la_sylve",
				label = { "Descendre l'escalier de racines", "Go down the stair of roots" },
			},
			{
				type = "dungeon",
				target = "souterrains_de_la_sylve",
				standIn = {
					type = "kill",
					target = "*",
					count = 12,
					lien = "chasse_loin",
					standIn = {
						type = "interact",
						target = "racine_1",
						path = { "racine_1", "racine_2", "racine_3" },
					},
				},
				label = { "Traverser les Souterrains", "Make your way through" },
			},
			{
				type = "interact",
				target = "refuge_sous_les_racines",
				scene = "c1_dix",
				label = { "Voir ce que garde le cerf", "See what the stag is guarding" },
			},
		},
		reward = { xp = 1800, ecus = 180 },
	},
	{
		id = "c1_07",
		title = { "La dame en blanc", "The Lady in White" },
		level = 25,
		chasse = "chasse_loin",
		objectives = {
			{
				type = "choose",
				target = "cachette",
				scene = "c1_morvane",
				at = "cathedrale_prevot",
				label = { "Répondre à Prévôt Morvane", "Answer Provost Morvane" },
			},
			{
				type = "talk",
				target = "hautepine_habitant",
				scene = "c1_pere",
				label = { "Retourner voir Maëlis", "Go back to Maëlis" },
			},
		},
		reward = { xp = 2200, ecus = 200 },
	},
	{
		id = "c1_08",
		title = { "La souche", "The Stump" },
		level = 26,
		chasse = "chasse_loin",
		objectives = {
			{
				type = "interact",
				target = "vieille_souche",
				scene = "c1_souche",
				label = { "Regarder dans la vieille souche", "Look inside the old stump" },
			},
			{
				type = "talk",
				target = "val_daube_forgeron",
				scene = "c1_haldren",
				label = { "Montrer la lame à Haldren", "Show Haldren the blade" },
			},
			{
				type = "rest",
				target = "lit_de_la_forge",
				label = { "Attendre son retour", "Wait for him to come back" },
			},
			{
				type = "talk",
				target = "val_daube_forgeron",
				scene = "c1_aube",
				label = { "Parler à Haldren, au matin", "Talk to Haldren in the morning" },
			},
		},
		reward = { xp = 1800, ecus = 250 },
	},
}

local scenes: { [string]: Ecriture.Scene } = {
	c1_pelagie = {
		at = "tour_greffiere",
		who = "pelagie",
		lines = {
			a = {
				fr = "Nom. Métier. Personne à prévenir. Vous pouvez en mettre plusieurs. La plupart en mettent plusieurs.",
				en = "Name. Trade. Next of kin. You may list more than one. Most people list more than one.",
				choices = {
					{
						fr = "Haldren, forgeron au Val d'Aube.",
						en = "Haldren, the smith at Val d'Aube.",
						next = "b",
					} :: Ecriture.Choice,
					{ fr = "Personne.", en = "No one.", next = "c" },
				},
			},
			b = {
				fr = "Val d'Aube, avec une majuscule. Bien. Un dossier mal rempli, c'est quelqu'un qu'on cherche au mauvais endroit.",
				en = "Val d'Aube, capital V. Good. A badly filled form is someone being looked for in the wrong place.",
				next = "d",
			},
			c = {
				fr = "J'écris « la Tour », alors. Si vous tardez, c'est moi qui m'inquiéterai. C'est dans mes attributions.",
				en = "I'll put \"the Tower\", then. If you're late, I'll do the worrying. It's part of my duties.",
				next = "d",
			},
			d = {
				fr = "Votre carte. Elle est en bois. Elle flotte, elle brûle, elle s'égare. Tâchez de vous arrêter à la première.",
				en = "Your card. It's wood. It floats, it burns, it goes missing. Do try to stop at the first of those.",
			},
		},
	},
	c1_brune = {
		at = "tour_commandante",
		who = "brune",
		lines = {
			a = {
				fr = "Une seule règle : tu reviens. Le reste, la prime, la gloire, c'est de la décoration.",
				en = "One rule: you come back. The rest, the bounty, the glory, that's trimming.",
				choices = {
					{
						fr = "Et ceux qui ne reviennent pas ?",
						en = "And the ones who don't?",
						next = "b",
					} :: Ecriture.Choice,
					{ fr = "Je reviendrai.", en = "I'll come back.", next = "c" },
				},
			},
			b = {
				fr = "Je vais les chercher. ... Commence petit. Huit bêtes, où tu veux. Et après ?",
				en = "I go and get them. ... Start small. Eight beasts, wherever you like. And then?",
				choices = { { fr = "Après, je reviens.", en = "Then I come back.", next = "c" } },
			},
			c = {
				fr = "Voilà. Huit bêtes, où tu veux. Et tu viens me le dire en face. Pas par lettre.",
				en = "There you go. Eight beasts, wherever you like. And you tell me to my face. Not by letter.",
			},
		},
	},
	c1_retour = {
		at = "tour_commandante",
		who = "brune",
		lines = {
			a = {
				fr = "Tu es là. C'est tout ce que je voulais lire sur ce papier.",
				en = "You're here. That's all I wanted to read on this sheet.",
				choices = { { fr = "La suite ?", en = "What's next?", next = "b" } },
			},
			b = {
				fr = "Hautépine. Dix personnes manquent. Ce n'est pas un contrat, c'est dix lits vides. Prends la route de la Sylve.",
				en = "Hautépine. Ten people missing. It's not a contract, it's ten empty beds. Take the Greywood road.",
				next = "c",
			},
			c = {
				fr = "Là-bas, la carte ne sert plus à rien. Écoute les cloches.",
				en = "Your map's no good out there. Listen for the bells.",
			},
		},
	},
	c1_brume = {
		at = "borne_de_la_sylve",
		who = "toi",
		lines = {
			a = {
				fr = "La brume monte d'un coup. Ta carte devient blanche, comme si personne n'avait jamais rien dessiné ici.",
				en = "The fog comes up all at once. Your map goes white, as if no one had ever drawn anything here.",
				next = "b",
			},
			b = {
				fr = "Une cloche tinte, loin devant. Puis une autre. Quelqu'un les a pendues là pour ceux qui rentrent.",
				en = "A bell rings, far ahead. Then another. Somebody hung them there for people on their way home.",
				choices = { { fr = "Suivre le son.", en = "Follow the sound." } },
			},
		},
	},
	c1_cloche = {
		at = "cloche_muette",
		who = "toi",
		lines = {
			a = {
				fr = "Celle-ci ne sonne pas. Un chiffon est noué autour du battant. Un nœud propre, fait sans se presser.",
				en = "This one doesn't ring. A rag is tied around the clapper. A neat knot, made without hurry.",
				choices = {
					{ fr = "Dénouer le chiffon.", en = "Untie the rag.", next = "b" } :: Ecriture.Choice,
					{ fr = "La laisser muette.", en = "Leave it silent.", next = "c" },
				},
			},
			b = {
				fr = "Elle sonne, claire. Sous les arbres, très loin, un chien aboie une fois. Puis quelqu'un le fait taire.",
				en = "It rings out clear. Under the trees, a long way off, a dog barks once. Then someone hushes it.",
			},
			c = {
				fr = "Qui l'a fait avait sûrement une raison. Tu passes sans bruit. La brume se referme derrière toi.",
				en = "Whoever did it surely had a reason. You go by quietly. The fog closes behind you.",
			},
		},
	},
	c1_maelis = {
		at = "hautepine_habitant",
		who = "maelis",
		lines = {
			a = {
				fr = "Dix. Mon garçon est le neuvième. Aubin. Il a laissé ses bottes. On ne part pas loin sans ses bottes.",
				en = "Ten. My boy's the ninth. Aubin. He left his boots. You don't go far without your boots.",
				choices = {
					{
						fr = "Ils portaient tous une marque ?",
						en = "Were they all marked?",
						next = "b",
					},
				},
			},
			b = {
				fr = "Tous. Comme toi. Va voir le dortoir. Moi, je n'y entre plus. Je reste devant la porte, comme un idiot.",
				en = "All of them. Like you. Go look at the dormitory. I can't go in. I just stand at the door like a fool.",
			},
		},
	},
	c1_lits = {
		at = "dix_lits",
		who = "toi",
		lines = {
			a = {
				fr = "Dix lits, faits au carré. Une bougie mouchée avec soin. Du pain partagé en dix, et dix fois plus de miettes.",
				en = "Ten beds, neatly made. A candle carefully snuffed. Bread shared ten ways, and ten times the crumbs.",
				choices = {
					{
						fr = "Chercher des traces de lutte.",
						en = "Look for signs of a struggle.",
						next = "b",
					},
				},
			},
			b = {
				fr = "Aucune. Sous le neuvième lit, une paire de bottes, bien rangée. Personne ne les a emmenés. Ils sont partis.",
				en = "None. Under the ninth bed, a pair of boots, side by side. No one took them. They left.",
			},
		},
	},
	c1_redan = {
		at = "hautepine_donneur",
		who = "redan",
		lines = {
			a = {
				fr = "Ici, on dit que je suis folle. Toi, regarde par terre, et dis-moi ce que tu vois.",
				en = "Folk here say I'm mad. You look at the ground, and tell me what you see.",
				choices = {
					{
						fr = "Des pas. Ils entrent en forêt.",
						en = "Footprints. Going into the woods.",
						next = "b",
					},
				},
			},
			b = {
				fr = "Et aucun ne ressort. Dix personnes. Pas de sang, pas de course. Ils marchaient, et ils se tenaient la main.",
				en = "And none coming out. Ten people. No blood, no running. They were walking, and holding hands.",
				choices = { { fr = "Où vont-ils ?", en = "Where do they lead?", next = "c" } },
			},
			c = {
				fr = "Suis-les, tu verras. À un moment, la brume te dira non. Il te faudra une lumière qu'elle respecte.",
				en = "Follow them and see. At some point the mist will tell you no. You'll need a light it respects.",
			},
		},
	},
	c1_seve = {
		at = "hautepine_habitant",
		who = "maelis",
		lines = {
			a = {
				fr = "Une lumière pour la brume ? Ça se trempe à la sève. Le deuxième feu. Mais pas une sève qu'on a prise.",
				en = "A light for the mist? You quench it in sap. The second fire. But not sap you've taken.",
				choices = { { fr = "Comment, alors ?", en = "How, then?", next = "b" } },
			},
			b = {
				fr = "Une sève qu'on te donne. Va voir le vieux chêne. Je ne le coupe plus : il a vu naître Aubin. Pose ta main, attends.",
				en = "Sap you're given. Go to the old oak. I won't cut it now: it saw Aubin born. Lay your hand on it, and wait.",
			},
		},
	},
	c1_chene = {
		at = "vieux_chene",
		who = "toi",
		lines = {
			a = {
				fr = "L'écorce est tiède. La marque ralentit, ralentit encore, jusqu'à battre au rythme de l'arbre.",
				en = "The bark is warm. The mark slows, and slows again, until it beats in time with the tree.",
				choices = { { fr = "Attendre.", en = "Wait.", next = "b" } },
			},
			b = {
				fr = "Une goutte d'ambre perle, sans blessure. Puis une autre. Il t'en donne juste assez.",
				en = "A bead of amber wells up, with no wound. Then another. It gives you just enough.",
			},
		},
	},
	c1_lanterne = {
		at = "etabli_de_maelis",
		who = "maelis",
		lines = {
			a = {
				fr = "Le verre dans le bois, la sève sur le fer chaud. Doucement. La sève, on ne la force pas. On la convainc.",
				en = "Glass in the wood, sap on the hot iron. Gently. You don't force sap. You talk it round.",
				choices = {
					{ fr = "Souffler tout doucement.", en = "Breathe on it, softly.", next = "b" },
				},
			},
			b = {
				fr = "Elle a pris. ... Le livret, là. Donne. Je mets ma trace, sous celle de Haldren. Il va bien, le vieux ?",
				en = "She's caught. ... That booklet. Give it here. I'll put my trace under Haldren's. How is he, the old man?",
				choices = {
					{ fr = "Il répare des casseroles.", en = "He's mending pots.", next = "c" } :: Ecriture.Choice,
					{ fr = "Il parle peu.", en = "He doesn't say much.", next = "c" },
				},
			},
			c = {
				fr = "Hm. Avant, il chantait. Va. Et si tu vois mon garçon... non. Va.",
				en = "Hm. He used to sing. Go on. And if you see my boy... no. Go on.",
			},
		},
	},
	c1_cerf = {
		at = "hautepine_donneur",
		who = "redan",
		lines = {
			a = {
				fr = "Cette nuit, tu verras une bête blanche. Range ton arme. On ne la chasse pas. On la suit, quand elle attend.",
				en = "Tonight you'll see a white beast. Put your weapon away. You don't hunt it. You follow, when it waits.",
				choices = {
					{
						fr = "Tu l'as déjà suivie ?",
						en = "Have you followed it before?",
						next = "b",
					},
				},
			},
			b = {
				fr = "Je lui parle. Vas-y, ris.",
				en = "I talk to it. Go on, laugh.",
				choices = {
					{ fr = "Et il répond ?", en = "Does it answer?", next = "c" } :: Ecriture.Choice,
					{ fr = "Je ne ris pas.", en = "I'm not laughing.", next = "d" },
				},
			},
			c = {
				fr = "Il écoute. Ça fait un de plus que dans tout Hautépine.",
				en = "It listens. That's one more than in all of Hautépine.",
				next = "e",
			},
			d = {
				fr = "... Ah. Ça me change.",
				en = "... Oh. That makes a change.",
				next = "e",
			},
			e = {
				fr = "Mon affût est à la lisière. Prends la couverture. Et ne le fais pas attendre : il a sa fierté.",
				en = "My hide's at the edge of the wood. Take the blanket. And don't keep it waiting: it has its pride.",
			},
		},
	},
	c1_clairiere = {
		at = "clairiere",
		who = "toi",
		lines = {
			a = {
				fr = "Il se retourne. Des fils de brume pendent à ses bois. Il te regarde comme on compte des invités : un de plus.",
				en = "It turns. Threads of mist hang from its antlers. It looks at you like someone counting guests: one more.",
				choices = { { fr = "Baisser la tête.", en = "Bow your head.", next = "b" } },
			},
			b = {
				fr = "Il s'écarte. Derrière lui, entre les racines, un escalier qu'aucune carte ne montre. Et une odeur de soupe.",
				en = "It steps aside. Behind it, between the roots, a stair no map has ever shown. And a smell of soup.",
			},
		},
	},
	c1_dix = {
		at = "refuge_sous_les_racines",
		who = "lison",
		lines = {
			a = {
				who = "voix",
				fr = "Ils sont plusieurs, ici. Approche-toi d'eux.",
				en = "There are several of them here. Go closer.",
				next = "b",
			},
			b = {
				fr = "N'avance plus ! Ta main. Montre ta main. ... Ça va, vous autres. C'est quelqu'un comme nous.",
				en = "Stop there! Your hand. Show me your hand. ... It's all right, everyone. It's one of us.",
				choices = {
					{ fr = "Pourquoi vous cachez-vous ?", en = "Why are you hiding?", next = "c" },
				},
			},
			c = {
				fr = "Les voitures blanches. Elles sont belles, elles sentent le linge propre. Personne ne crie. Et moi, j'ai peur.",
				en = "The white carriages. They're lovely, they smell of clean linen. Nobody shouts. And I'm afraid.",
				choices = {
					{
						fr = "Quelqu'un vous a fait du mal ?",
						en = "Has someone hurt you?",
						next = "d",
					},
				},
			},
			d = {
				fr = "Non. Personne. Je n'ai rien à vous montrer, pas une preuve. Juste dix personnes qui ont eu peur le même soir.",
				en = "No. No one. I've nothing to show you, no proof at all. Just ten people who got scared the same evening.",
				next = "e",
			},
			e = {
				who = "aubin",
				fr = "Vous connaissez mon père ? Le bûcheron. Dites-lui que je vais bien. Et que j'ai froid aux pieds.",
				en = "Do you know my father? The woodcutter. Tell him I'm all right. And that my feet are cold.",
				next = "f",
			},
			f = {
				fr = "Le cerf garde la porte. Il ne laisse passer que ceux qu'il choisit. Alors... ne dites pas où nous sommes.",
				en = "The stag minds the door. It only lets in the ones it chooses. So... don't tell anyone where we are.",
			},
		},
	},
	c1_morvane = {
		at = "cathedrale_prevot",
		who = "morvane",
		lines = {
			a = {
				fr = "Bonjour. Pardonnez la poussière, nous avons roulé toute la nuit. Je cherche dix personnes qui ont besoin de soins.",
				en = "Good morning. Forgive the dust, we drove all night. I'm looking for ten people who need care.",
				choices = {
					{ fr = "Quels soins ?", en = "What kind of care?", next = "b" } :: Ecriture.Choice,
					{ fr = "Vous avez l'air fatiguée.", en = "You look tired.", next = "c" },
				},
			},
			b = {
				fr = "Une chambre chaude, du bouillon, du silence. Une marque, cela fatigue. On ne s'en rend compte qu'après.",
				en = "A warm room, broth, quiet. A mark is tiring to carry. One only notices afterwards.",
				next = "d",
			},
			c = {
				fr = "On me le dit. Je dors bien, pourtant. Et j'ai toujours froid aux mains, voyez, même en été.",
				en = "So I'm told. I do sleep well, though. And my hands are always cold, you see, even in summer.",
				next = "d",
			},
			d = {
				fr = "Il y a de la brume sur vos manches. Vous revenez de la forêt. Les avez-vous vus ? Vont-ils bien, au moins ?",
				en = "There's mist on your sleeves. You've been in the forest. Have you seen them? Are they well, at least?",
				choices = {
					{
						fr = "Oui. Je sais où ils sont.",
						en = "Yes. I know where they are.",
						next = "dite",
						effects = {
							{ kind = "setFlag", flag = "cachette", value = "dite" } :: Ecriture.Effect,
							{ kind = "reputation", city = "hautepine", amount = 40 },
						},
					} :: Ecriture.Choice,
					{
						fr = "Non. Je n'ai vu que des arbres.",
						en = "No. I saw nothing but trees.",
						next = "tue",
						effects = {
							{ kind = "setFlag", flag = "cachette", value = "tue" } :: Ecriture.Effect,
							{ kind = "reputation", city = "hautepine", amount = -30 },
						},
					},
					{ fr = "Laissez-moi y penser.", en = "Let me think about it.", later = true },
				},
			},
			dite = {
				fr = "Merci. Vraiment. Je ferai leurs lits moi-même. Je vous dois un service, et ces choses-là, je ne les oublie pas.",
				en = "Thank you. Truly. I'll make up their beds myself. I owe you a kindness, and I don't forget those.",
			},
			tue = {
				fr = "Des arbres. Bien. ... Si vous les croisez, dites-leur qu'il y a de la place. Il y a toujours de la place.",
				en = "Trees. I see. ... If you do come across them, tell them there is room. There is always room.",
			},
		},
	},
	c1_pere = {
		at = "hautepine_habitant",
		who = "maelis",
		start = "tue",
		openings = { { requires = { "flag:cachette=dite" }, node = "dite" } },
		lines = {
			dite = {
				fr = "Il est rentré. Il a mangé, il dort. La brume s'est levée, on revoit la route jusqu'au col. Merci.",
				en = "He's home. He's eaten, he's asleep. The mist has lifted, you can see the road right up to the pass. Thank you.",
				choices = { { fr = "Il reste ici ?", en = "Is he staying?", next = "dite2" } },
			},
			dite2 = {
				fr = "Une semaine, là-haut, pour les soins. La dame a promis. Il ne voulait pas. Je lui ai dit que c'était pour son bien.",
				en = "A week, up there, for the treatment. The lady promised. He didn't want to. I told him it was for his own good.",
			},
			tue = {
				fr = "Rédan dit que tu en reviens. Toi, tu dis que non. Tu mens mal. Est-ce qu'il est vivant ?",
				en = "Rédan says you've been there. You say you haven't. You're a poor liar. Is he alive?",
				choices = {
					{ fr = "Il a froid aux pieds.", en = "His feet are cold.", next = "tue2" } :: Ecriture.Choice,
					{ fr = "Je ne peux rien dire.", en = "I can't say anything.", next = "tue3" },
				},
			},
			tue2 = {
				fr = "... Ses bottes. Je vais les oublier au bord du bois, ce soir. Je suis distrait. Tout le monde le sait.",
				en = "... His boots. I'll forget them at the edge of the wood tonight. I'm absent-minded. Everyone knows that.",
			},
			tue3 = {
				fr = "Alors ne t'étonne pas si le pain est plus cher, ici. Les gens n'aiment pas qu'on se taise sur leurs enfants.",
				en = "Then don't be surprised if bread costs you more here. People don't like silence about their children.",
			},
		},
	},
	c1_souche = {
		at = "vieille_souche",
		who = "toi",
		lines = {
			a = {
				fr = "Une vieille souche, au bord du chemin du retour. Dans le creux, un chiffon huilé, noué comme un cadeau.",
				en = "An old stump, beside the road home. In the hollow, an oiled rag, tied up like a present.",
				choices = { { fr = "Ouvrir le chiffon.", en = "Open the rag.", next = "b" } },
			},
			b = {
				fr = "Une petite lame d'apprentie. Le fil est superbe, le manche raté trois fois. Sur le talon, une lettre : « Y. »",
				en = 'A small apprentice\'s blade. A superb edge, and a handle botched three times. On the heel, a letter: "Y."',
			},
		},
	},
	c1_haldren = {
		at = "val_daube_forgeron",
		who = "haldren",
		lines = {
			a = {
				fr = "Te voilà. Deux feux, déjà ? Pose tes affaires, il reste de la soupe. Il en reste toujours, je compte mal.",
				en = "There you are. Two fires already? Put your things down, there's soup left. There always is. I can't count.",
				choices = {
					{
						fr = "Lui montrer la petite lame.",
						en = "Show him the little blade.",
						next = "b",
					},
				},
			},
			b = {
				who = "toi",
				fr = "Il la prend. Il ne la regarde pas : il la reconnaît. Toute la couleur quitte son visage.",
				en = "He takes it. He doesn't look at it: he knows it. All the colour goes out of his face.",
				choices = {
					{
						fr = "Haldren ? C'est qui, « Y » ?",
						en = 'Haldren? Who is "Y"?',
						next = "c",
					},
				},
			},
			c = {
				fr = "... Il n'y a plus de charbon. Je sors chercher du charbon.",
				en = "... We're out of charcoal. I'm going out for charcoal.",
				next = "d",
			},
			d = {
				who = "toi",
				fr = "La porte se ferme. Près du feu, le seau à charbon est plein.",
				en = "The door closes. By the fire, the charcoal bucket is full.",
			},
		},
	},
	c1_aube = {
		at = "val_daube_forgeron",
		who = "haldren",
		lines = {
			a = {
				fr = "Il fait jour. Tu m'as attendu sur cette chaise ? Elle est affreuse, cette chaise.",
				en = "It's morning. Did you wait for me in that chair? That's a dreadful chair.",
				choices = { { fr = "Et le charbon ?", en = "And the charcoal?", next = "b" } },
			},
			b = {
				fr = "C'était fermé. ... Garde la lame. Elle coupe bien. Ne la laisse pas prendre l'humidité.",
				en = "They were shut. ... Keep the blade. It cuts well. Don't let the damp get at it.",
				next = "c",
			},
			c = {
				fr = "Le troisième feu, c'est la mer. Tu verras, ça sent fort. Reviens quand tes mains sauront.",
				en = "The third fire is the sea. You'll see, it stinks. Come back when your hands know.",
			},
		},
	},
} :: any -- (le vérificateur de types se perd dans une si grande table ; les tests la contrôlent)

Chapitre1.quests = quests
Chapitre1.scenes = scenes

-- Ce chapitre apporte ses gens et ses lieux : absent de la place, il n'y laisse aucune trace. Positions relevées sur
-- le relief dessiné (tests/HistoireLieux.spec.lua), à revoir quand Hautépine sera posée.
Chapitre1.noms = {
	brune = { "Commandante Brune Estoc", "Commander Brune Estoc" },
	pelagie = { "Greffière Pélagie", "Pélagie the Registrar" },
	maelis = { "Bûcheron Maëlis", "Maëlis the Woodcutter" },
	redan = { "Chasseuse Rédan", "Rédan the Hunter" },
	morvane = { "Prévôt Morvane", "Provost Morvane" },
	lison = { "Lison", "Lison" },
	aubin = { "Aubin", "Aubin" },
}

Chapitre1.gens = {
	{
		id = "tour_commandante",
		place = "aureval",
		name = "Commandante Brune Estoc",
		title = "Commandante",
		role = "habitant",
		female = true,
		x = -942,
		z = -1044,
		hello = {
			fr = "Tu pars ? Alors tu me dois un retour.",
			en = "Heading out? Then you owe me a coming back.",
		},
	},
	{
		id = "tour_greffiere",
		place = "aureval",
		name = "Greffière Pélagie",
		title = "Greffière",
		role = "habitant",
		female = true,
		x = -934,
		z = -1038,
		hello = {
			fr = "Votre dossier est à jour. C'est rare. Merci.",
			en = "Your file is up to date. That's rare. Thank you.",
		},
	},
	{
		id = "cathedrale_prevot",
		place = "hautepine",
		name = "Prévôt Morvane",
		title = "Prévôt",
		role = "habitant",
		female = true,
		x = -1036,
		z = -10710,
		hello = {
			fr = "Prenez soin de vous. Je le dis à tout le monde, et je le pense chaque fois.",
			en = "Do look after yourself. I say it to everyone, and I mean it every time.",
		},
	},
} :: { Gens.Person }

Chapitre1.postes = {
	hautepine_habitant = { x = -966, z = -10692, nom = "maelis" },
	hautepine_donneur = { x = -1030, z = -10780, nom = "redan" },
} :: { [string]: { x: number, z: number, nom: string } }

local function at(x: number, z: number, geste: string, fr: string, en: string): Lieux.Point
	return { x = x, z = z, geste = geste, fr = fr, en = en }
end

Chapitre1.points = {
	-- Route de la Sylve et Hautépine
	-- Remplaçants (drapeau histoireSecours) : rien à chasser ni à couper si loin du Val d'Aube.
	contrat_1 = at(-968, -1082, "chasser", "Bête du contrat", "Contract beast"),
	contrat_2 = at(-912, -1100, "chasser", "Bête du contrat", "Contract beast"),
	contrat_3 = at(-874, -1064, "chasser", "Bête du contrat", "Contract beast"),
	branche_1 = at(-920, -10648, "ramasser", "Bois tombé", "Fallen wood"),
	branche_2 = at(-884, -10632, "ramasser", "Bois tombé", "Fallen wood"),
	branche_3 = at(-852, -10660, "ramasser", "Bois tombé", "Fallen wood"),
	racine_1 = at(-262, -11240, "chasser", "Bête des racines", "Root beast"),
	racine_2 = at(-226, -11258, "chasser", "Bête des racines", "Root beast"),
	racine_3 = at(-204, -11282, "chasser", "Bête des racines", "Root beast"),
	borne_de_la_sylve = at(-420, -4740, "regarder", "Borne de la Sylve", "Greywood waystone"),
	cloche_1 = at(-290, -5400, "ecouter", "Cloche à brume", "Fog bell"),
	cloche_2 = at(-230, -6350, "ecouter", "Cloche à brume", "Fog bell"),
	cloche_3 = at(-220, -7000, "ecouter", "Cloche à brume", "Fog bell"),
	cloche_muette = at(-500, -7540, "ecouter", "Cloche muette", "Silent bell"),
	dix_lits = at(-1058, -10716, "regarder", "Le dortoir", "The dormitory"),
	trace_1 = at(-790, -10840, "suivre", "Traces de pas", "Footprints"),
	trace_2 = at(-673, -10904, "suivre", "Traces de pas", "Footprints"),
	trace_3 = at(-530, -10960, "suivre", "Lisière de brume", "Edge of the mist"),
	vieux_chene = at(-972, -10748, "main", "Le vieux chêne", "The old oak"),
	etabli_de_maelis = at(-960, -10692, "travailler", "Établi de Maëlis", "Maëlis's bench"),
	affut = at(-560, -10950, "attendre", "L'affût de Rédan", "Rédan's hide"),
	cerf_1 = at(-480, -11010, "suivre", "La bête blanche", "The white beast"),
	cerf_2 = at(-390, -11080, "suivre", "La bête blanche", "The white beast"),
	cerf_3 = at(-310, -11170, "suivre", "La bête blanche", "The white beast"),
	clairiere = at(-260, -11250, "regarder", "La clairière", "The clearing"),
	refuge_sous_les_racines = at(-230, -11290, "regarder", "Sous les racines", "Beneath the roots"),
	vieille_souche = at(-1600, -9360, "regarder", "Vieille souche", "Old stump"),
} :: { [string]: Lieux.Point }

Chapitre1.reperes = {
	souterrains_de_la_sylve = { x = -248, z = -11270, radius = 34 },
}

return Chapitre1
