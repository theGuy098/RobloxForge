--!strict
-- Conversations du prologue sur la route et à Brèchemoulin (quêtes c0_05 à c0_07), puis jusqu'à Auréval (c0_10).
-- Format : logic/StoryDialogue. Voix : Voix.lua. Nell ne met jamais de point.

return {
	-- c0_05 -------------------------------------------------------------------------------------------------
	c0_05_nell = {
		id = "c0_05_nell",
		who = "nell",
		lines = {
			{
				fr = "Te voilà ! De la farine de fête, trois sacs, et plus de fête ! On la vend à Brèchemoulin, ils en manquent, tu le crois, ça ?",
				en = "There you are! Festival flour, three sacks, and no more festival! We're selling it in Brèchemoulin, they've run out, can you believe it?",
			},
			{
				fr = "Un village de moulins sans farine… et elle, c'est Duchesse, la plus belle mule du… Duchesse ! Lâche ce bandage !",
				en = "A village of mills with no flour… and this is Duchess, the finest mule in the… Duchess! Drop that bandage!",
				choices = {
					{ fr = "C'est loin ?", en = "Is it far?", next = "loin" },
					{ fr = "La route est sûre ?", en = "Is the road safe?", next = "sure" },
				},
			},
			{
				id = "loin",
				fr = "Quatre chansons ! Cinq si Duchesse boude !",
				en = "Four songs! Five if Duchess sulks!",
				next = "depart",
			},
			{
				id = "sure",
				fr = "Très sûre ! Enfin, avant-hier… avant-hier, elle était très, très sûre !",
				en = "Perfectly safe! Well, the day before yesterday… the day before yesterday it was very, very safe!",
				next = "depart",
			},
			{
				id = "depart",
				fr = "Reste près de la charrette, crie si tu vois des dents, et ne marche jamais, jamais derrière Duchesse !",
				en = "Stay close to the cart, shout if you see teeth, and never, ever walk behind Duchess!",
			},
		},
	},
	c0_05_brenn = {
		id = "c0_05_brenn",
		who = "brenn",
		lines = {
			{
				fr = "Trois sacs de farine et une main qui brille. Bonjour. Le bonjour est offert.",
				en = "Three sacks of flour and a hand that glows. Good day. The good day's on the house.",
			},
			{
				id = "offre",
				fr = "Vingt écus le sac. Au Val d'Aube, on t'en donnerait dix.",
				en = "Twenty crowns a sack. Back in Val d'Aube you'd get ten.",
				choices = {
					{
						fr = "Pourquoi deux fois plus, ici ?",
						en = "Why twice as much here?",
						next = "pourquoi",
					},
					{
						fr = "Marché conclu.",
						en = "Done.",
						next = "vite",
						effects = { { kind = "giveEcus", amount = 60 } },
					},
					{
						fr = "Deux sacs pour vous. Le troisième, pour les enfants du village.",
						en = "Two for you. The third goes to the village children.",
						next = "don",
						effects = {
							{ kind = "giveEcus", amount = 40 },
							{ kind = "reputation", city = "brechemoulin", amount = 15 },
						},
					},
				},
			},
			{
				id = "pourquoi",
				fr = "Parce que tu as fait la route. Un sac, c'est un sac, plus les loups, plus la pluie, plus toi. Le prix, c'est la distance.",
				en = "Because you walked it here. A sack is a sack, plus the wolves, plus the rain, plus you. Distance is the price.",
			},
			{
				fr = "Bonne question. Elle vaut cinq écus par sac. Tiens, avant que je réfléchisse.",
				en = "Good question. It's worth five crowns a sack. Here, before I think about it.",
				on = { { kind = "giveEcus", amount = 75 } },
				next = false,
			},
			{
				id = "vite",
				fr = "Vite vendu. Trop vite. La prochaine fois, demande-moi pourquoi. Le conseil est offert aussi, je me ruine.",
				en = "Quick sale. Too quick. Next time, ask me why. The advice is free as well, I'm bleeding money.",
				next = false,
			},
			{
				id = "don",
				fr = "Tu donnes ce que je pourrais vendre. J'ai une colonne pour ça, dans mon registre. « Choses que je ne comprends pas. »",
				en = "You're giving away what I could sell. I've a column for that in my ledger. “Things I don't understand.”",
			},
		},
	},
	c0_05_moulin = {
		id = "c0_05_moulin",
		who = "nell",
		lines = {
			{
				fr = "Regarde-moi ces ailes ! Non mais regarde : elles bougent pas ! Du vent plein la figure, et un moulin qui dort !",
				en = "Look at those sails! No, look: they're not moving! Wind right in your face, and the mill's asleep!",
			},
			{
				fr = "Et Jorna a fermé sa porte à clé… Jorna ! Je savais même pas qu'elle avait une clé !",
				en = "And Jorna's locked her door… Jorna! I didn't even know she had a key!",
			},
			{
				fr = "Elle a cloué un mot dessus, va donc le lire, toi… moi, avec cette lumière, tu sais, mes yeux…",
				en = "She's nailed up a note, you go and read it… me, in this light, you know, my eyes…",
				choices = {
					{ fr = "Il fait plein jour, Nell.", en = "It's broad daylight, Nell.", next = "jour" },
					{ fr = "J'y vais.", en = "I'll go.", next = "va" },
				},
			},
			{
				id = "jour",
				fr = "Justement ! C'est beaucoup trop de lumière ! Allez, file !",
				en = "Exactly! Far too much light! Go on, off with you!",
				next = false,
			},
			{
				id = "va",
				fr = "Merci, merci ! Duchesse et moi, on garde la charrette, et la charrette nous garde !",
				en = "Thank you, thank you! Duchess and I will mind the cart, and the cart will mind us!",
			},
		},
	},

	-- c0_06 -------------------------------------------------------------------------------------------------
	c0_06_jorna = {
		id = "c0_06_jorna",
		who = "jorna",
		lines = {
			{
				who = "recit",
				fr = "Le mot, sur la porte : « Fermé. Ne pas frapper. Ne pas écouter. »",
				en = "The note on the door reads: “Closed. Don't knock. Don't listen.”",
			},
			{
				fr = "Tu as frappé quand même… Entre. Parle bas…",
				en = "You knocked anyway… Come in. Keep your voice down…",
			},
			{
				fr = "Pose la main sur le plancher. Là… Ça monte. Ça descend. Tu sens…",
				en = "Put your hand on the floor. There… It goes up. It goes down. You feel it…",
				choices = {
					{ fr = "Depuis quand ?", en = "How long has it done that?", next = "quand" },
					{ fr = "Vous êtes descendue voir ?", en = "Have you been down there?", next = "vu" },
				},
			},
			{
				id = "quand",
				fr = "Depuis toujours, tout doucement. On s'y fait… Mais depuis la nuit du ciel, ça sursaute. Ça fait trembler les meules…",
				en = "Always. Very softly. You get used to it… But since the night of the sky, it jolts. It shakes the millstones…",
				next = "ailes",
			},
			{
				id = "vu",
				fr = "Moi ? Non… Jamais. Pourquoi je serais descendue…",
				en = "Me? No… Never. Why would I have gone down…",
			},
			{
				who = "recit",
				fr = "Derrière elle, une écuelle sèche à côté de l'évier. Elle est grande comme une roue de charrette.",
				en = "Behind her, a bowl is drying by the sink. It's the size of a cartwheel.",
			},
			{
				id = "ailes",
				fr = "J'ai arrêté les ailes pour ne pas la… pour ne pas le réveiller. Maintenant, tout le monde manque de pain. Et moi, de sommeil…",
				en = "I stopped the sails so as not to wake her… to wake it. Now everyone's short of bread. And I'm short of sleep…",
			},
			{
				fr = "Prends ma lanterne. Et si tu n'entends plus rien respirer… remonte. Remonte tout de suite…",
				en = "Take my lantern. And if you can't hear it breathing any more… come back up. Straight away…",
			},
		},
	},
	c0_06_fond = {
		id = "c0_06_fond",
		who = "recit",
		lines = {
			{
				fr = "La dernière salle est plus grande que le moulin. Au milieu, une colline grise. La colline respire.",
				en = "The last chamber is bigger than the mill above it. In the middle, a grey hill. The hill is breathing.",
			},
			{
				fr = "Un museau de taupe. Des pattes larges comme des pelles. De la mousse sur le dos, et de la farine plein les moustaches.",
				en = "A mole's snout. Paws as wide as shovels. Moss along her back, and flour all through her whiskers.",
			},
			{
				fr = "Entre ses épaules, un éclat d'or bat, trop vite. Elle rêve mal. À chaque sursaut, une pierre tombe du plafond.",
				en = "Between her shoulders a golden shard is beating, far too fast. She's having a bad dream. With every jolt, a stone falls from the ceiling.",
			},
		},
	},

	-- c0_07 -------------------------------------------------------------------------------------------------
	c0_07_choix = {
		id = "c0_07_choix",
		who = "jorna",
		lines = {
			{
				who = "recit",
				fr = "Une lueur dans l'escalier. Jorna est descendue en chaussettes, la grande écuelle serrée contre elle.",
				en = "A light on the stairs. Jorna has come down in her socks, hugging the great big bowl.",
			},
			{
				fr = "Elle n'a jamais fait de mal à personne… Elle dort. C'est tout ce qu'elle sait faire…",
				en = "She's never hurt anyone… She sleeps. It's the only thing she knows how to do…",
			},
			{
				fr = "Mais avec ce truc dans le dos, elle va tout faire tomber. Le moulin… La rue…",
				en = "But with that thing in her back, she'll bring it all down. The mill… The street…",
			},
			{
				fr = "Il y a une vieille grille, au fond. Derrière, c'est de la terre. Elle creuserait… Elle emporterait ma cave, et tout le grain…",
				en = "There's an old gate at the back. Beyond it, nothing but earth. She'd dig… She'd take my cellar with her, and all the grain…",
			},
			{
				id = "choix",
				fr = "Moi, je ne peux pas. Décide… Je ne t'en voudrai pas. Enfin… j'essaierai…",
				en = "I can't do it. You decide… I won't hold it against you. Well… I'll try not to…",
				choices = {
					{
						fr = "La tuer dans son sommeil. Le moulin tournera ce soir.",
						en = "Kill her in her sleep. The mill will turn tonight.",
						next = "tue",
						effects = { { kind = "choice", flag = "dormeur", value = "tue" } },
					},
					{
						fr = "Ouvrir la grille. Qu'elle s'en aille, avec la cave.",
						en = "Open the gate. Let her go, cellar and all.",
						next = "libre",
						effects = { { kind = "choice", flag = "dormeur", value = "libre" } },
					},
					{ fr = "Il me faut un moment.", en = "I need a moment.", next = "attendre" },
				},
			},
			{
				id = "tue",
				who = "recit",
				fr = "Jorna hoche la tête. Elle pose l'écuelle près du museau. Puis elle va se mettre face au mur.",
				en = "Jorna nods. She sets the bowl down by the snout. Then she goes and stands facing the wall.",
				next = false,
			},
			{
				id = "libre",
				fr = "Alors vite… avant que je compte les sacs. La grille est rouillée. Il va falloir tirer fort…",
				en = "Quickly, then… before I start counting sacks. The gate's rusted. You'll have to pull hard…",
				next = false,
			},
			{
				id = "attendre",
				fr = "Prends-le. Elle, elle a l'habitude d'attendre…",
				en = "Take it. She's used to waiting…",
			},
		},
	},
	c0_07_apres = {
		id = "c0_07_apres",
		who = "jorna",
		lines = {
			{
				when = { "flag:dormeur=tue" },
				who = "recit",
				fr = "Là-haut, les ailes repartent. Des gens applaudissent dans la rue. Ici, on n'entend plus rien du tout.",
				en = "Up above, the sails start turning. People are clapping in the street. Down here, there is no sound at all.",
			},
			{
				when = { "flag:dormeur=tue" },
				fr = "Merci… Non, vraiment. Demain, les petits auront du pain. C'est ce qu'il fallait. C'est sûrement ce qu'il fallait…",
				en = "Thank you… No, truly. The little ones will have bread tomorrow. It had to be done. I'm sure it had to be done…",
			},
			{
				when = { "flag:dormeur=tue" },
				fr = "Prends le cuir, et ce qu'elle gardait sous elle. Moi, je vais laver l'écuelle…",
				en = "Take the hide, and whatever she kept underneath her. I'm going to wash the bowl…",
				on = {
					{ kind = "giveEcus", amount = 120 },
					{ kind = "giveItem", item = "cuir_gris", count = 6 },
					{ kind = "giveItem", item = "gemme_rubis_brut", count = 1 },
					{ kind = "reputation", city = "brechemoulin", amount = 25 },
				},
			},
			{
				when = { "flag:dormeur=libre" },
				who = "recit",
				fr = "Un long glissement, puis plus rien. Là où il y avait une cave, un trou rond qui sent la terre mouillée.",
				en = "A long slithering sound, then nothing. Where there was a cellar, there's a round hole that smells of wet earth.",
			},
			{
				when = { "flag:dormeur=libre" },
				fr = "Elle s'est arrêtée devant moi. Elle m'a soufflé dans la main, comme quand… Enfin. Elle est partie…",
				en = "She stopped in front of me. She breathed into my hand, the way she… Well. She's gone…",
			},
			{
				when = { "flag:dormeur=libre" },
				fr = "Plus de cave. Plus de grain. Une semaine à dire non aux gens… Tiens. C'est ce qui restait sur l'étagère du haut…",
				en = "No cellar. No grain. A week of telling people no… Here. It's all that was left on the top shelf…",
				on = {
					{ kind = "giveItem", item = "potion_soin", count = 2 },
					{ kind = "friendship", npc = "brechemoulin_habitant", amount = 1 },
					{ kind = "reputation", city = "brechemoulin", amount = 5 },
				},
			},
			{
				fr = "Rentre au Val d'Aube… Un gamin est passé. Il dit que Haldren a sorti des livres. Il l'a dit trois fois…",
				en = "Go home to Val d'Aube… A boy came by. He says Haldren's got some books out. He said it three times…",
			},
		},
	},

	-- c0_10 -------------------------------------------------------------------------------------------------
	c0_10_mahaut = {
		id = "c0_10_mahaut",
		who = "mahaut",
		lines = {
			{
				fr = "Ah, ma croûte brûlée ! Tiens, pour la route. Il est trop cuit. Exprès.",
				en = "Ah, my burnt crust! Here, for the road. It's overdone. On purpose.",
				on = { { kind = "giveItem", item = "pain_cuit", count = 3 } },
			},
			{
				when = { "flag:dormeur=tue" },
				fr = "Le moulin tourne jour et nuit, j'ai de la farine jusqu'aux sourcils ! Alors je m'offre un congé. Le premier en vingt ans.",
				en = "The mill's running day and night, I've flour up to my eyebrows! So I'm taking a holiday. First one in twenty years.",
			},
			{
				when = { "flag:dormeur=libre" },
				fr = "Pas de farine avant une semaine, mon four est froid comme un nez de chien. Tant pis, je m'offre un congé !",
				en = "No flour for a week, my oven's as cold as a dog's nose. Oh well, I'm taking a holiday!",
			},
			{
				fr = "Des gens très bien sont passés, pour ma main. Ils m'invitent à la capitale. Moi ! Avec ces chaussures !",
				en = "Some very nice people came about my hand. They've invited me to the capital. Me! In these shoes!",
				choices = {
					{ fr = "Quels gens ?", en = "What people?", next = "gens" },
					{ fr = "Vous revenez quand ?", en = "When will you be back?", next = "retour" },
				},
			},
			{
				id = "gens",
				fr = "Polis. Des gants tout propres. Ils disent que je dormirai mieux, après. Et c'est gratuit, tu te rends compte ?",
				en = "Polite. Spotless gloves. They say I'll sleep better, after. And it's free, can you imagine?",
			},
			{
				id = "retour",
				fr = "Je rentre avant la prochaine fournée ! Il faut bien quelqu'un pour se rappeler que tu l'aimes brûlé.",
				en = "I'll be home before the next batch! Somebody has to remember you like it burnt.",
			},
		},
	},
	c0_10_nell = {
		id = "c0_10_nell",
		who = "nell",
		lines = {
			{
				fr = "Grimpe ! Non, pas sur moi, sur elle ! Duchesse te prête son dos jusqu'à la capitale, c'est un honneur, les autres, elle les mord !",
				en = "Climb up! No, not on me, on her! Duchess will carry you all the way to the capital, it's an honour, she bites everyone else!",
				on = { { kind = "setFlag", flag = "mule" } },
			},
			{
				when = { "flag:dormeur=tue" },
				fr = "On raconte, pour la cave de Jorna… moi je dis rien, hein, mais elle dort plus, et elle a gardé l'écuelle…",
				en = "People are talking about Jorna's cellar… I'm not saying a word, mind, but she's stopped sleeping, and she's kept the bowl…",
			},
			{
				when = { "flag:dormeur=libre" },
				fr = "On raconte, pour la cave de Jorna… et moi j'ai un trou au milieu de ma route, un beau, un rond, Duchesse a failli tomber dedans !",
				en = "People are talking about Jorna's cellar… and I've got a hole in the middle of my road, a lovely round one, Duchess nearly fell in!",
			},
			{
				fr = "Passe par Haute-Garde, la vieille tour, monte tout en haut ! De là, on voit la ville, le lac, et cette… cette rayure, dans le ciel",
				en = "Go by Haute-Garde, the old tower, climb right to the top! You can see the city, and the lake, and that… that scratch in the sky",
			},
			{
				fr = "Et si tu te perds, y a des panneaux, à ce qu'il paraît… moi je demande à Duchesse !",
				en = "And if you get lost there are signposts, or so they tell me… I just ask Duchess!",
			},
		},
	},
	c0_10_vue = {
		id = "c0_10_vue",
		who = "recit",
		lines = {
			{
				fr = "La vallée s'arrête d'un coup. Des toits, jusqu'au bord d'un lac immense. Sur l'eau, une tour qui fait de l'ombre aux nuages.",
				en = "The valley simply stops. Rooftops, all the way to the edge of a vast lake. On the water, a tower that casts its shadow on the clouds.",
			},
			{
				fr = "Au-dessus, la ligne d'or. Elle passe sur ta tête et s'en va vers le nord, au-delà des montagnes. Ta main tire un peu de ce côté.",
				en = "Above it all, the golden line. It runs over your head and away north, past the mountains. Your hand pulls that way, just a little.",
			},
		},
	},
	c0_10_registre = {
		id = "c0_10_registre",
		who = "greffier",
		lines = {
			{
				fr = "Bonsoir. Main droite ou main gauche ? Les personnes marquées signent ici. Merci de votre patience.",
				en = "Good evening. Right hand or left? Marked persons sign here. Thank you for your patience.",
				choices = {
					{
						fr = "À quoi sert ce registre ?",
						en = "What is this register for?",
						next = "pourquoi",
					},
					{
						fr = "Il y en a eu beaucoup ?",
						en = "Have there been many?",
						next = "combien",
					},
					{ fr = "(Cacher sa main)", en = "(Hide your hand)", next = "cacher" },
				},
			},
			{
				id = "pourquoi",
				fr = "À ne perdre personne. C'est la consigne, mot pour mot. Pour une fois qu'une consigne est belle.",
				en = "So that no one gets lost. Those are the instructions, word for word. For once they're rather lovely.",
				next = "fin",
			},
			{
				id = "combien",
				fr = "Deux cent six aujourd'hui. Je leur demande à chacun s'ils ont mangé. Il n'y a pas de case pour ça, mais je demande.",
				en = "Two hundred and six today. I ask each of them whether they've eaten. There's no box for it, but I ask.",
				next = "fin",
			},
			{
				id = "cacher",
				fr = "Comme vous voudrez. Elle se voit à travers le tissu, vous savez. C'est une jolie couleur.",
				en = "As you wish. It does show through the cloth, you know. It's a pretty colour.",
				next = "fin",
			},
			{
				id = "fin",
				fr = "Nom : reçu. Village : Val d'Aube. Métier : en cours. Voilà. Auréval vous souhaite une bonne nuit.",
				en = "Name: received. Village: Val d'Aube. Trade: in progress. There. Auréval wishes you a good night.",
				on = { { kind = "setFlag", flag = "inscrit" } },
			},
		},
	},

	-- Rencontres qui ne sont pas des objectifs : dites une seule fois, si l'on repasse voir les gens.
	e_firmin = {
		id = "e_firmin",
		who = "firmin",
		lines = {
			{
				fr = "Nous l'avons rendu au ciel hier soir, le ruban. Il est monté tout droit. Miette a aboyé jusqu'au bout.",
				en = "We gave the ribbon back to the sky last night. It went straight up. Crumb barked the whole way.",
			},
			{
				fr = "Et il ne pleut plus dans la chambre. Merci. Oh, merci encore. Pardon, nous le disons trop.",
				en = "And it's stopped raining in the bedroom. Thank you. Oh, thank you again. Forgive us, we say it too much.",
			},
		},
	},
	e_bol = {
		id = "e_bol",
		who = "haldren",
		lines = {
			{ fr = "Ton bol. Il est lavé.", en = "Your bowl. It's washed." },
			{
				who = "recit",
				fr = "Le bol était ébréché. Il ne l'est plus : une fine couture grise en fait le tour.",
				en = "The bowl had been chipped. It isn't any more: a thin grey seam runs all the way round.",
				on = { { kind = "giveItem", item = "lingot_fer", count = 1 } },
			},
		},
	},
	e_livret = {
		id = "e_livret",
		who = "odile",
		lines = {
			{
				fr = "Qu'est-ce que tu as là, dans la poche ? Un livret de… Il t'a donné ce livret-là ?",
				en = "What's that in your pocket? A journeyman's… He gave you that one?",
			},
			{
				who = "recit",
				fr = "La Doyenne, qui ne s'assoit jamais, s'assoit.",
				en = "The Elder, who never sits down, sits down.",
			},
			{
				fr = "Le pain trop chaud, on attend avant de le couper. Va, va. Et ne le perds pas. Surtout, ne le perds pas.",
				en = "When bread's too hot, you wait before you cut it. Go on, go. And don't lose it. Whatever you do, don't lose it.",
			},
		},
	},
	e_jorna = {
		id = "e_jorna",
		who = "jorna",
		lines = {
			{
				when = { "flag:dormeur=tue" },
				fr = "Tout ce silence, sous le plancher… Je croyais que je dormirais, après…",
				en = "All that quiet, under the floor… I thought I'd sleep, after…",
			},
			{
				when = { "flag:dormeur=tue" },
				fr = "Prends un pain. Il y en a trop… C'est drôle, hein. Il y en a trop…",
				en = "Take a loaf. There's too much… Funny, isn't it. There's too much…",
				on = { { kind = "giveItem", item = "pain_cuit", count = 1 } },
			},
			{
				when = { "flag:dormeur=libre" },
				fr = "J'ai froid aux pieds, la nuit. C'est bête… Elle chauffait le plancher…",
				en = "My feet get cold at night. Isn't that silly… She used to warm the floor…",
			},
			{
				when = { "flag:dormeur=libre" },
				fr = "Les gens m'en veulent encore un peu. Mais j'ai dormi. Six heures… Six heures d'affilée…",
				en = "People are still a bit cross with me. But I slept. Six hours… Six hours in a row…",
			},
		},
	},
	e_ulric = {
		id = "e_ulric",
		who = "ulric",
		lines = {
			{
				when = { "flag:dormeur=tue" },
				fr = "C'est toi, la cave. Travail propre. Les Veilleurs t'en sont reconnaissants. Ne fais pas cette tête, c'est fini.",
				en = "You're the one from the cellar. Clean work. The Wardens are grateful. Don't look like that, it's over.",
			},
			{
				when = { "flag:dormeur=libre" },
				fr = "C'est toi, la cave. Une bête de cette taille, lâchée sous mes routes. J'ai écrit un rapport. Il est long.",
				en = "You're the one from the cellar. A beast that size, let loose under my roads. I've written a report. It's a long one.",
			},
			{
				fr = "La relève n'est toujours pas arrivée. Si tu cherches du travail honnête, tu sais où me trouver.",
				en = "My relief still hasn't turned up. If you're after honest work, you know where I am.",
			},
		},
	},
}
