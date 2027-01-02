--!nonstrict
-- Chapitre 4 : « Le serment du vent » (Steppes d'Ocre, Selvent, niveaux 58 à 73).
-- La question : peut-on refuser un cadeau qui sauve des vies ?
-- SECRET D'AUTEUR : ce chapitre reste côté serveur, comme les chapitres 2 et 3. Ses textes partent déjà traduits
-- au joueur, scène par scène : rien n'en est lisible d'avance dans shared/ ou client/.
-- Ce que le joueur apprend : le Primat fait vraiment le bien. Ce qu'il ne doit pas savoir : ce que ce bien coûte
-- ailleurs. Aucun texte ne dit d'où vient l'eau.
-- Positions : docs/plans_villes/selvent/plan.json et data/RegionMap, jamais vues en place.

-- Atelier d'écriture : mêmes formes que Chapitre1 (voir shared/data/histoire/Ecriture).
local Chapitre4 = {}

Chapitre4.chapter = {
	id = "c4",
	title = { "Le serment du vent", "The Oath of the Wind" },
}

local quests: { any } = {
	{
		id = "c4_01",
		title = { "La ville qui marche", "The Walking Town" },
		level = 58,
		objectives = {
			{
				type = "reach",
				target = "selvent",
				label = { "Rejoindre Selvent, dans la steppe", "Reach Selvent, out on the steppe" },
			},
			{
				type = "escort",
				target = "chariots_de_selvent",
				path = { "chariot_1", "chariot_2", "chariot_3", "chariot_4" },
				label = { "Suivre le dernier chariot", "Follow the last wagon" },
			},
			{
				type = "interact",
				target = "puits_de_selvent",
				scene = "c4_puits",
				label = { "Regarder le puits", "Look into the well" },
			},
		},
		reward = { xp = 4600, ecus = 420 },
	},
	{
		id = "c4_02",
		title = { "Le feu du vent", "The Wind Fire" },
		level = 60,
		objectives = {
			{
				type = "talk",
				target = "selvent_khane",
				scene = "c4_khane",
				label = {
					"Demander le cinquième feu à la Khane",
					"Ask the Khane for the fifth fire",
				},
			},
			{
				type = "interact",
				target = "voile_du_feu_1",
				path = { "voile_du_feu_1", "voile_du_feu_2", "voile_du_feu_3" },
				label = { "Lever les trois voiles", "Raise the three sails" },
			},
			{
				type = "forge",
				target = "arme",
				standIn = { type = "interact", target = "enclume_du_vent" },
				label = { "Forger dos au vent", "Forge with your back to the wind" },
			},
			{
				type = "interact",
				target = "colline_du_vent",
				scene = "c4_feu",
				label = { "Montrer ton travail à la Khane", "Show the Khane your work" },
			},
		},
		reward = { xp = 4800, ecus = 440 },
	},
	{
		id = "c4_03",
		title = { "Un cheval sans nom", "A Horse Without a Name" },
		level = 62,
		objectives = {
			{
				type = "talk",
				target = "selvent_dresseur",
				scene = "c4_bairek",
				label = { "Voir le dresseur Baïrek", "See Baïrek the horse tamer" },
			},
			{
				type = "interact",
				target = "traces_1",
				path = { "traces_1", "traces_2", "traces_3" },
				label = { "Suivre les traces, sans courir", "Follow the tracks, without running" },
			},
			{
				type = "rest",
				target = "herbe_haute",
				label = { "S'asseoir et attendre", "Sit down and wait" },
			},
			{
				type = "interact",
				target = "monture_sauvage",
				scene = "c4_cheval",
				label = { "Tendre la main au cheval", "Hold out your hand to the horse" },
			},
		},
		reward = { xp = 5000, ecus = 460 },
	},
	{
		id = "c4_04",
		title = { "Dix mille lances", "Ten Thousand Lances" },
		level = 65,
		objectives = {
			{
				type = "talk",
				target = "selvent_enfant",
				scene = "c4_temir",
				label = { "Écouter le petit Temir", "Hear young Temir out" },
			},
			{
				type = "reach",
				target = "dix_mille_lances",
				label = { "Gagner le champ des lances", "Reach the field of lances" },
			},
			{
				type = "interact",
				target = "lance_penchee_1",
				path = { "lance_penchee_1", "lance_penchee_2", "lance_penchee_3" },
				label = { "Examiner les lances penchées", "Check the leaning lances" },
			},
			{
				type = "interact",
				target = "champ_de_lances",
				scene = "c4_lance",
				label = { "Retrouver la lance de l'ancêtre", "Find the ancestor's lance" },
			},
			{
				type = "talk",
				target = "selvent_enfant",
				scene = "c4_retour",
				label = { "Raconter à Temir", "Tell Temir what you found" },
			},
		},
		reward = { xp = 5300, ecus = 480 },
	},
	{
		id = "c4_05",
		title = { "L'eau du Primat", "The High Prelate's Water" },
		level = 67,
		objectives = {
			{
				type = "talk",
				target = "selvent_envoye",
				scene = "c4_envoye",
				label = { "Écouter l'envoyé de la cathédrale", "Hear the cathedral's envoy" },
			},
			{
				type = "interact",
				target = "puits_de_selvent",
				scene = "c4_eau",
				label = { "Tirer le premier seau", "Draw the first bucket" },
			},
			{
				type = "interact",
				target = "ronde_de_selvent",
				scene = "c4_danse",
				label = { "Entrer dans la danse", "Join the dance" },
			},
			{
				type = "interact",
				target = "banc_des_invites",
				scene = "c4_brune",
				label = {
					"Rejoindre Brune au banc des invités",
					"Join Brune on the guests' bench",
				},
			},
		},
		reward = { xp = 5600, ecus = 500 },
	},
	{
		id = "c4_06",
		title = { "Le Kourgane", "The Kurgan" },
		level = 69,
		objectives = {
			{
				type = "reach",
				target = "kourgane",
				label = { "Gagner la tombe du Premier Khan", "Reach the First Khan's tomb" },
			},
			{
				-- Pas de donjon ouvert : une chasse ; sans rien à chasser : les trois tambours.
				type = "dungeon",
				target = "kourgane_du_premier_khan",
				standIn = {
					type = "kill",
					target = "*",
					count = 14,
					standIn = {
						type = "interact",
						target = "tambour_1",
						path = { "tambour_1", "tambour_2", "tambour_3" },
					},
				},
				label = { "Traverser le Kourgane", "Make your way through the Kurgan" },
			},
			{
				type = "interact",
				target = "corne_d_or",
				scene = "c4_corne",
				label = { "Approcher la corne d'or", "Go to the golden horn" },
			},
		},
		reward = { xp = 6800, ecus = 600 },
	},
	{
		id = "c4_07",
		title = { "Le serment", "The Oath" },
		level = 71,
		objectives = {
			{
				type = "interact",
				target = "tambour_du_clan",
				scene = "c4_appel",
				label = { "Appeler le clan", "Call the clan together" },
			},
			{
				type = "choose",
				target = "serment",
				scene = "c4_serment",
				at = "tapis_du_serment",
				label = { "Répondre devant tout le clan", "Answer before the whole clan" },
			},
		},
		reward = { xp = 5800, ecus = 540 },
	},
	{
		id = "c4_08",
		title = { "L'Arbre aux Rubans", "The Ribbon Tree" },
		level = 73,
		objectives = {
			{
				type = "talk",
				target = "selvent_enfant",
				scene = "c4_depart",
				when = { "flag:serment=pacte" },
				label = { "Dire au revoir avec Temir", "Say goodbye alongside Temir" },
			},
			{
				type = "talk",
				target = "selvent_khane",
				scene = "c4_famille",
				when = { "flag:serment=clan" },
				label = { "Partager le repas de la Khane", "Share the Khane's meal" },
			},
			{
				type = "reach",
				target = "arbre_aux_rubans",
				label = { "Gagner l'Arbre aux Rubans", "Reach the Ribbon Tree" },
			},
			{
				type = "interact",
				target = "arbre_aux_rubans",
				scene = "c4_promesse",
				label = { "Nouer ton ruban", "Tie your ribbon" },
			},
			{
				type = "interact",
				target = "vieux_ruban",
				scene = "c4_ruban",
				label = { "Regarder le vieux ruban", "Look at the old ribbon" },
			},
		},
		reward = { xp = 6200, ecus = 580 },
	},
} :: any -- (le vérificateur de types se perd dans ces grandes tables ; les tests les contrôlent)

local scenes: { [string]: any } = {
	c4_puits = {
		at = "puits_de_selvent",
		who = "toi",
		lines = {
			a = {
				fr = "Une pierre, une corde, trois encoches. Une par saison sans eau. Des enfants attendent quand même, leurs seaux vides.",
				en = "A stone, a rope, three notches. One for each dry season. Children still wait beside it with empty pails.",
				choices = { { fr = "Jeter un caillou.", en = "Drop a pebble.", next = "b" } },
			},
			b = {
				fr = "Un long silence, puis un bruit sec. Au-dessus des tentes, les rubans claquent. Ici, tout bouge sauf l'eau.",
				en = "A long silence, then a dry click. Ribbons snap above the tents. Everything moves here except water.",
			},
		},
	},
	c4_khane = {
		at = "selvent_khane",
		who = "ouldane",
		lines = {
			a = {
				fr = "Cinquième feu ? Ici la Khane forge les fers de tous. Un cheval mal ferré, et c'est une famille à pied.",
				en = "Fifth fire? Here the Khane forges everyone's iron. One badly shod horse, and a family is walking.",
				choices = { { fr = "Où est la forge ?", en = "Where is the forge?", next = "b" } },
			},
			b = {
				fr = "Sur la colline, dos au vent. Il souffle mieux que tes bras. Voilà du fer. Lève les voiles, puis frappe.",
				en = "On the hill, back to the wind. It blows better than your arms. Here's iron. Raise the sails, then strike.",
				effects = {
					{ kind = "giveItem", item = "fer_brut", count = 3, claim = "fer_du_vent" },
				},
			},
		},
	},
	c4_feu = {
		at = "colline_du_vent",
		who = "ouldane",
		lines = {
			a = {
				fr = "Montre. Hm. Tu as frappé avec le vent, pas contre lui. Beaucoup mettent un an à le comprendre.",
				en = "Show me. Hm. You struck with the wind, not against it. Many take a year to learn that.",
				choices = {
					{
						fr = "Et la ville, sans eau ?",
						en = "And the town, with no water?",
						next = "b",
					},
				},
			},
			b = {
				fr = "La ville marche. C'est ce qu'on sait faire. Mais on ne marche pas sans boire. Cinquième feu. Va.",
				en = "The town walks. That's what we know. But nobody walks without drinking. Fifth fire. Off you go.",
			},
		},
	},
	c4_bairek = {
		at = "selvent_dresseur",
		who = "bairek",
		lines = {
			a = {
				fr = "Tu veux un cheval ? Mauvaise question. Demande s'il en est un qui veut de toi.",
				en = "You want a horse? Wrong question. Ask whether there's one that wants you.",
				choices = { { fr = "Comment le savoir ?", en = "How would I know?", next = "b" } },
			},
			b = {
				fr = "Suis les traces, sans courir. Puis assieds-toi dans l'herbe. Pas de corde, pas de cris. Il viendra, ou non.",
				en = "Follow the tracks, no running. Then sit in the grass. No rope, no shouting. It comes, or it doesn't.",
			},
		},
	},
	c4_cheval = {
		at = "monture_sauvage",
		who = "toi",
		lines = {
			a = {
				fr = "Il souffle tout près de ton oreille. Ta marque est tiède. Il la renifle, et ne recule pas.",
				en = "It breathes right by your ear. Your mark is warm. The horse sniffs it, and does not shy away.",
				choices = {
					{ fr = "Ne pas bouger.", en = "Stay still.", next = "b" },
					{ fr = "Lui parler tout bas.", en = "Speak to it softly.", next = "b" },
				},
			},
			b = {
				fr = "Il pose le front dans ta main. Baïrek, au loin, fait semblant de regarder les nuages.",
				en = "It rests its forehead in your hand. Far off, Baïrek pretends to be watching the clouds.",
			},
		},
	},
	c4_temir = {
		at = "selvent_enfant",
		who = "temir",
		lines = {
			a = {
				fr = "Mon aïeul a planté sa lance au grand champ. Grand-mère dit qu'elle a un nœud bleu. Moi, je suis trop petit pour y aller.",
				en = "My forefather planted his lance in the great field. Gran says it has a blue knot. I'm too small to go.",
				choices = {
					{ fr = "Je la chercherai.", en = "I'll look for it.", next = "b" },
				},
			},
			b = {
				fr = "Il y en a dix mille. Cherche celles qui penchent : les vieux disent qu'elles veulent rentrer.",
				en = "There are ten thousand. Try the leaning ones: the elders say those want to come home.",
			},
		},
	},
	c4_lance = {
		at = "champ_de_lances",
		who = "toi",
		lines = {
			a = {
				fr = "Une lance fendue, haute comme une tour. Au pied, pris dans la hampe, un nœud bleu devenu presque gris.",
				en = "A split lance, tall as a tower. At its foot, caught in the shaft, a blue knot faded nearly grey.",
				choices = {
					{
						fr = "Prendre le nœud, laisser la lance.",
						en = "Take the knot, leave the lance.",
					},
				},
			},
		},
	},
	c4_retour = {
		at = "selvent_enfant",
		who = "temir",
		lines = {
			a = {
				fr = "Le nœud ! Il est tout usé. Alors c'était vrai, il y est allé. Il n'est pas revenu, hein ?",
				en = "The knot! It's all worn. So it was true, he did go. He never came back, did he?",
				choices = {
					{
						fr = "Non. Sa lance tient toujours debout.",
						en = "No. His lance still stands.",
						next = "b",
					},
					{
						fr = "Une partie de lui est rentrée.",
						en = "Part of him has come home.",
						next = "b",
					},
				},
			},
			b = {
				fr = "Je vais le mettre à mon poignet. Comme ça il marche avec nous.",
				en = "I'll wear it on my wrist. That way he walks with us.",
				effects = { { kind = "reputation", city = "selvent", amount = 30 } },
			},
		},
	},
	c4_envoye = {
		at = "selvent_envoye",
		who = "envoye",
		lines = {
			a = {
				fr = "Le Primat a appris pour votre puits. Il ne demande rien ce soir. Il m'a dit : d'abord, qu'ils boivent.",
				en = "The High Prelate heard about your well. He asks nothing tonight. He told me: first, let them drink.",
				choices = { { fr = "Et demain ?", en = "And tomorrow?", next = "b" } },
			},
			b = {
				fr = "Demain, il proposera un pacte. Vous direz oui ou non. L'eau, elle, ne sera pas reprise.",
				en = "Tomorrow he will offer a pact. You'll say yes or no. The water will not be taken back.",
			},
		},
	},
	c4_eau = {
		at = "puits_de_selvent",
		who = "toi",
		lines = {
			a = {
				fr = "La corde se tend. Le seau remonte plein, clair, glacé. Personne ne parle. Puis tout le monde crie.",
				en = "The rope pulls tight. The pail comes up full, clear, icy. No one speaks. Then everyone shouts.",
				choices = { { fr = "Boire.", en = "Drink.", next = "b" } },
			},
			b = {
				fr = "C'est la meilleure eau que tu aies bue. Une vieille femme pleure dans ses mains et rit en même temps.",
				en = "It's the best water you've ever tasted. An old woman weeps into her hands and laughs at once.",
			},
		},
	},
	c4_danse = {
		at = "ronde_de_selvent",
		who = "ouldane",
		lines = {
			a = {
				fr = "Toi aussi ! Chez nous, qui a vu le puits vide danse près du puits plein. Donne ta main.",
				en = "You too! Here, whoever saw the empty well dances by the full one. Give me your hand.",
				choices = {
					{ fr = "Danser.", en = "Dance.", next = "b" },
					{ fr = "Je danse très mal.", en = "I dance very badly.", next = "c" },
				},
			},
			b = {
				who = "toi",
				fr = "Vous tournez jusqu'à la nuit. Les tambours, la poussière, les rubans. Personne ne pense à demain.",
				en = "You whirl until nightfall. Drums, dust, ribbons. Nobody thinks about tomorrow.",
			},
			c = {
				fr = "Le cheval aussi, et on l'aime quand même. Allez.",
				en = "So does the horse, and we love him anyway. Come on.",
				next = "b",
			},
		},
	},
	c4_brune = {
		at = "banc_des_invites",
		who = "brune",
		lines = {
			a = {
				fr = "Invitée à boire de l'eau, on ne refuse pas. Belle fête. J'ai rarement vu un cadeau aussi franc.",
				en = "Asked to come and drink water, you don't say no. Fine feast. I've rarely seen so honest a gift.",
				choices = {
					{ fr = "Vous avez l'air soucieuse.", en = "You look worried.", next = "b" },
				},
			},
			b = {
				fr = "Je compte les chariots blancs. Parlons d'autre chose : à la Tour, un étage attend une compagnie.",
				en = "I'm counting the white wagons. Let's talk of something else: the Tower has a floor for a company.",
				next = "c",
			},
			c = {
				fr = "Quand vous serez plusieurs à vouloir le même toit, venez me voir. Ce soir, dansez.",
				en = "When a few of you want the same roof, come and see me. Tonight, dance.",
			},
		},
	},
	c4_corne = {
		at = "corne_d_or",
		who = "toi",
		lines = {
			a = {
				fr = "Le Porte-Soleil s'est couché devant la tombe. Sa corne d'or éclaire la salle. Ta marque tire vers elle.",
				en = "The Sunbearer has lain down before the tomb. Its golden horn lights the hall. Your mark pulls to it.",
				next = "v",
			},
			v = {
				who = "voix",
				fr = "Prends la corne. Elle est à nous depuis longtemps.",
				en = "Take the horn. It has been ours for a long time.",
				choices = {
					{ fr = "Tendre la main.", en = "Reach out.", next = "c" },
					{ fr = "La laisser au gardien.", en = "Leave it to the guardian.", next = "d" },
				},
			},
			c = {
				who = "toi",
				fr = "Au premier contact, l'éclat passe dans ta marque. La corne reste, plus terne. Le gardien te regarde.",
				en = "At your touch, the gleam flows into your mark. The horn stays, duller now. The guardian watches you.",
			},
			d = {
				who = "toi",
				fr = "Tu recules. Ta main brûle un peu, puis se calme. Le gardien ferme les yeux.",
				en = "You step back. Your hand stings a little, then settles. The guardian closes its eyes.",
			},
		},
	},
	c4_appel = {
		at = "tambour_du_clan",
		who = "ouldane",
		lines = {
			a = {
				fr = "Frappe trois fois. Tout Selvent viendra. L'envoyé attend sa réponse, et je ne la donnerai pas seule.",
				en = "Strike three times. All Selvent will come. The envoy wants an answer, and I won't give it alone.",
				choices = { { fr = "Frapper.", en = "Strike the drum." } },
			},
		},
	},
	c4_serment = {
		at = "tapis_du_serment",
		who = "ouldane",
		lines = {
			a = {
				fr = "Le pacte : la cathédrale nourrit et soigne le clan. Nos marqués partent en pèlerinage, dans ses chariots.",
				en = "The pact: the cathedral feeds and heals the clan. Our marked go on pilgrimage, in its wagons.",
				next = "b",
			},
			b = {
				fr = "Ou le serment : on jure entre nous. Les chariots blancs s'en vont. L'année sera dure, tout coûtera double.",
				en = "Or the oath: we swear to each other. The white wagons leave. A hard year, everything at double price.",
				next = "c",
			},
			c = {
				fr = "Tu as dansé avec nous. Parle. Le clan écoute.",
				en = "You danced with us. Speak. The clan is listening.",
				choices = {
					{
						fr = "Signer le pacte : personne n'aura faim.",
						en = "Sign the pact: no one will go hungry.",
						next = "pacte",
						effects = { { kind = "setFlag", flag = "serment", value = "pacte" } },
					},
					{
						fr = "Jurer avec le clan : personne ne partira.",
						en = "Swear with the clan: no one will be taken away.",
						next = "clan",
						effects = { { kind = "setFlag", flag = "serment", value = "clan" } },
					},
					{ fr = "Laissez-moi réfléchir.", en = "Let me think.", later = true },
				},
			},
			pacte = {
				fr = "Qu'il en soit ainsi. Les petits mangeront cet hiver. Et les nôtres qui portent la marque partiront.",
				en = "So be it. The little ones will eat this winter. And those of ours who bear the mark will go.",
				next = "eau",
				effects = { { kind = "reputation", city = "aureval", amount = 40 } },
			},
			clan = {
				fr = "Alors tu es des nôtres. Il y aura une place à mon feu, même quand la soupe sera claire.",
				en = "Then you are one of us. There'll be a place at my fire, even when the soup is thin.",
				next = "eau",
				effects = { { kind = "reputation", city = "selvent", amount = 60 } },
			},
			eau = {
				who = "envoye",
				fr = "Gardez l'eau. C'était un cadeau.",
				en = "Keep the water. It was a gift.",
			},
		},
	},
	c4_depart = {
		at = "selvent_enfant",
		who = "temir",
		lines = {
			a = {
				fr = "Ma mère monte dans le chariot blanc. Elle a la marque, comme toi. Elle dit qu'elle reviendra reposée.",
				en = "My mother's climbing into the white wagon. She has a mark, like you. She says she'll come back rested.",
				choices = {
					{
						fr = "Lui faire signe avec Temir.",
						en = "Wave to her with Temir.",
						next = "b",
					},
				},
			},
			b = {
				fr = "On a du pain pour tout l'hiver. C'est bien, non ? ... Pourquoi le puits fait moins de bruit que moi ?",
				en = "We've bread for the whole winter. That's good, isn't it? ... Why is the well quieter than me?",
			},
		},
	},
	c4_famille = {
		at = "selvent_khane",
		who = "ouldane",
		lines = {
			a = {
				fr = "La soupe est claire, on l'avait dit. Assieds-toi là, entre Temir et sa mère. C'est ta place.",
				en = "The soup is thin, as we said. Sit there, between Temir and his mother. That's your place.",
				choices = { { fr = "Regrettez-vous ?", en = "Any regrets?", next = "b" } },
			},
			b = {
				fr = "Demande-moi au printemps. Ce soir je les compte, et ils sont tous là.",
				en = "Ask me in spring. Tonight I count them, and they are all here.",
			},
		},
	},
	c4_promesse = {
		at = "arbre_aux_rubans",
		who = "toi",
		lines = {
			a = {
				fr = "Mille rubans dans le vent, un par promesse. La Khane t'en a donné un. Que lui confies-tu ?",
				en = "A thousand ribbons in the wind, one per promise. The Khane gave you one. What do you trust to it?",
				choices = {
					{ fr = "Revenir.", en = "To come back.", next = "b" },
					{ fr = "Ne pas oublier.", en = "Not to forget.", next = "b" },
					{ fr = "Protéger quelqu'un.", en = "To keep someone safe.", next = "b" },
				},
			},
			b = {
				fr = "Tu fais deux nœuds. Ton ruban se met aussitôt à battre avec les autres.",
				en = "You tie it twice. At once your ribbon starts to flap along with all the others.",
			},
		},
	},
	c4_ruban = {
		at = "vieux_ruban",
		who = "toi",
		lines = {
			a = {
				fr = "Plus haut, un ruban presque blanc, noué depuis des années. Une écriture d'enfant, qui penche.",
				en = "Higher up, a ribbon bleached nearly white, tied there for years. A child's slanting hand.",
				choices = { { fr = "Le lire.", en = "Read it.", next = "b" } },
			},
			b = {
				fr = "« Revenir ici avec papa. » Le nœud tient encore. Tu le laisses comme il est.",
				en = '"Come back here with Papa." The knot still holds. You leave it just as it is.',
			},
		},
	},
} :: any

Chapitre4.quests = quests
Chapitre4.scenes = scenes

Chapitre4.noms = {
	ouldane = { "Khane Ouldane", "Khane Ouldane" },
	bairek = { "Dresseur Baïrek", "Baïrek the Tamer" },
	temir = { "Temir", "Temir" },
	envoye = { "L'envoyé en blanc", "The envoy in white" },
}

-- Selvent sur la nouvelle carte (ni ContinentData ni NpcData ne la connaissent encore).
Chapitre4.centres = {
	selvent = { x = -15000, z = 11750, fr = "Selvent", en = "Selvent" },
}

local function person(
	id: string,
	name: string,
	title: string,
	x: number,
	z: number,
	female: boolean,
	fr: string,
	en: string
): any
	return {
		id = id,
		place = "selvent",
		name = name,
		title = title,
		role = "habitant",
		female = female,
		x = x,
		z = z,
		hello = { fr = fr, en = en },
	}
end

Chapitre4.gens = {
	person(
		"selvent_khane",
		"Khane Ouldane",
		"Maîtresse du feu",
		-14649,
		11459,
		true,
		"Ne te mets pas entre le vent et mon feu.",
		"Don't stand between the wind and my fire."
	),
	person(
		"selvent_dresseur",
		"Dresseur Baïrek",
		"Dresseur",
		-15251,
		11970,
		false,
		"Marche moins fort. Tu fais peur à l'herbe.",
		"Walk softer. You're scaring the grass."
	),
	person(
		"selvent_enfant",
		"Temir",
		"Enfant du clan",
		-15197,
		11768,
		false,
		"Mon seau est prêt. On ne sait jamais.",
		"My pail's ready. You never know."
	),
	person(
		"selvent_envoye",
		"L'envoyé en blanc",
		"Cathédrale",
		-15120,
		11800,
		false,
		"La paix sur vos tentes. Avez-vous mangé aujourd'hui ?",
		"Peace on your tents. Have you eaten today?"
	),
}

local function at(x: number, z: number, geste: string, fr: string, en: string): any
	return { x = x, z = z, geste = geste, fr = fr, en = en }
end

Chapitre4.points = {
	-- Le camp : derrière le dernier chariot, depuis la Route des Caravanes
	chariot_1 = at(-15010, 10950, "suivre", "Le dernier chariot", "The last wagon"),
	chariot_2 = at(-15009, 11300, "suivre", "Le dernier chariot", "The last wagon"),
	chariot_3 = at(-15090, 11560, "suivre", "Le dernier chariot", "The last wagon"),
	chariot_4 = at(-15170, 11720, "suivre", "Le dernier chariot", "The last wagon"),
	puits_de_selvent = at(-15217, 11779, "regarder", "Le puits", "The well"),
	-- La colline du vent
	voile_du_feu_1 = at(-14619, 11470, "travailler", "Première voile", "First sail"),
	voile_du_feu_2 = at(-14624, 11474, "travailler", "Deuxième voile", "Second sail"),
	voile_du_feu_3 = at(-14629, 11485, "travailler", "Troisième voile", "Third sail"),
	enclume_du_vent = at(-14632, 11470, "travailler", "L'enclume sur essieu", "The wheeled anvil"),
	colline_du_vent = at(-14655, 11470, "parler", "La colline du vent", "The windy hill"),
	-- Le cheval, au-delà du haras
	traces_1 = at(-15420, 12080, "suivre", "Des traces", "Hoofprints"),
	traces_2 = at(-15390, 12190, "suivre", "Des traces", "Hoofprints"),
	traces_3 = at(-15365, 12320, "suivre", "Des traces fraîches", "Fresh hoofprints"),
	herbe_haute = at(-15340, 12440, "attendre", "L'herbe haute", "The tall grass"),
	monture_sauvage = at(-15325, 12458, "main", "Le cheval sans nom", "The nameless horse"),
	-- Champ des Dix Mille Lances
	lance_penchee_1 = at(-14290, -2180, "regarder", "Lance penchée", "Leaning lance"),
	lance_penchee_2 = at(-14360, -2260, "regarder", "Lance penchée", "Leaning lance"),
	lance_penchee_3 = at(-14420, -2200, "regarder", "Lance penchée", "Leaning lance"),
	champ_de_lances = at(
		-14390,
		-2290,
		"ramasser",
		"La lance au nœud bleu",
		"The blue-knot lance"
	),
	-- La fête
	ronde_de_selvent = at(-15010, 11815, "aider", "La ronde", "The ring dance"),
	banc_des_invites = at(-14975, 11800, "asseoir", "Le banc des invités", "The guests' bench"),
	-- Kourgane du Premier Khan
	tambour_1 = at(-14540, 2030, "travailler", "Premier tambour", "First drum"),
	tambour_2 = at(-14500, 2045, "travailler", "Deuxième tambour", "Second drum"),
	tambour_3 = at(-14460, 2030, "travailler", "Troisième tambour", "Third drum"),
	corne_d_or = at(-14500, 1990, "regarder", "La corne d'or", "The golden horn"),
	-- Le serment
	tambour_du_clan = at(-15005, 11862, "travailler", "Le tambour du clan", "The clan drum"),
	tapis_du_serment = at(-14987, 11872, "parler", "Le tapis du serment", "The oath carpet"),
	-- L'Arbre aux Rubans
	arbre_aux_rubans = at(-8862, 7006, "main", "La branche basse", "The low branch"),
	vieux_ruban = at(-8878, 6994, "regarder", "Un ruban délavé", "A faded ribbon"),
}

Chapitre4.reperes = {
	selvent = { x = -15010, z = 10700, radius = 200 },
	dix_mille_lances = { x = -14350, z = -2230, radius = 200 },
	kourgane = { x = -14500, z = 2000, radius = 150 },
	-- Cible de l'étape de donjon : sans lui, la flèche n'aurait nulle part où aller sans le secours.
	kourgane_du_premier_khan = { x = -14500, z = 2000, radius = 150 },
	arbre_aux_rubans = { x = -8870, z = 7000, radius = 90 },
}

return Chapitre4
