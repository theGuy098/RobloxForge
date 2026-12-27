--!strict
-- Voix des habitants du Val d'Aube, en français et en anglais. Données pures : aucune règle ici.
-- Par habitant (clé = `cle` de NpcValDAube) : `nom` (titre et prénom affichés), `signe` (ce qu'on remarque d'abord),
-- `detail` (un petit détail triste ou drôle), `dit` (au moins 3 répliques du quotidien, sans rien de la nuit de la
-- fête), `sur` (une réplique sur un autre habitant : son prénom y figure), `apres` (ce qu'il dit une fois le ciel fendu).
-- Le module expose aussi `fr` et `en` à plat (hab_<cle>_nom, hab_<cle>_dit1, ..., hab_<cle>_sur, hab_<cle>_apres),
-- comme les autres fichiers de textes/.
-- Secret d'auteur (plan §3) : rien ici ne dit qui est la voix, ce qu'est une marque, ni ce qui s'est passé avant.

export type Voix = {
	nom: string,
	signe: string,
	detail: string,
	dit: { string },
	sur: string,
	apres: string,
}

local Habitants = {}

Habitants.voix = {
	haldren = {
		fr = {
			nom = "Maître Haldren",
			signe = "Cheveux gris coupés court, tablier de cuir brûlé aux bords, une brûlure ancienne sur la main gauche.",
			detail = "Tout ce qu'il répare porte une couture d'étain, grise. Sur l'étagère du haut, une petite tasse d'enfant est reprise à l'or. Il ne dit pas pourquoi.",
			dit = {
				"Le fer dit quand il est prêt. Il suffit de se taire.",
				"Passe plus tard. Ou reste, mais ne touche pas au soufflet.",
				"On ne répare pas ce qui n'est pas cassé. On le regarde, c'est tout.",
			},
			sur = "Nils balaie mieux que personne. Ça lui suffit pour l'instant. Ça me suffit aussi.",
			apres = "Ne me montre pas ta main. Mange. Il y a du pain, et le toit tiendra jusqu'à demain.",
		},
		en = {
			nom = "Master Haldren",
			signe = "Short grey hair, a leather apron scorched at the edges, an old burn on his left hand.",
			detail = "Everything he mends carries a grey pewter seam. On the top shelf, a child's small cup is mended with gold. He does not say why.",
			dit = {
				"Iron tells you when it's ready. You only have to keep quiet.",
				"Come back later. Or stay, but keep your hands off the bellows.",
				"You don't mend what isn't broken. You look at it, that's all.",
			},
			sur = "Nils sweeps better than anyone. That's enough for now. It's enough for me too.",
			apres = "Don't show me your hand. Eat. There's bread, and the roof will hold until tomorrow.",
		},
	},
	odile = {
		fr = {
			nom = "Doyenne Odile",
			signe = "Cheveux blancs en couronne, petites lunettes rondes, châle noir, canne de poirier.",
			detail = "Elle sait le prénom de chaque chien du village. Devant certaines portes, elle dit un prénom de plus, tout bas, sans s'arrêter.",
			dit = {
				"Assieds-toi. Les affaires d'un village se règlent mieux assis.",
				"Tu as mangé ? On parle mieux après.",
				"Un village, c'est des gens qui acceptent de se croiser tous les jours.",
			},
			sur = "Mahaut me garde le premier pain. Je lui dois un toit, elle le sait, et elle ne le dit jamais.",
			apres = "J'ai compté les mains. Deux fois. Pas trois : je n'ai pas osé.",
		},
		en = {
			nom = "Elder Odile",
			signe = "White hair in a crown, small round spectacles, black shawl, a pearwood cane.",
			detail = "She knows the name of every dog in the village. At certain doors she says one more name, very low, without stopping.",
			dit = {
				"Sit down. A village's business goes better sitting.",
				"Have you eaten? Talking goes better after.",
				"A village is people who agree to run into each other every day.",
			},
			sur = "Mahaut keeps me the first loaf. I owe her a roof, she knows it, and she never says so.",
			apres = "I counted the hands. Twice. Not three times: I didn't dare.",
		},
	},
	nils = {
		fr = {
			nom = "Nils",
			signe = "Cheveux de paille en bataille, un tablier trop grand, le nez noir de suie, les genoux écorchés.",
			detail = "Il s'entraîne au soufflet avec un sac de farine vide qu'il gonfle et dégonfle, assis au bord du puits. Il l'appelle Soufflet Deux.",
			dit = {
				"Un jour je forge l'épée la plus droite du monde. Droite droite.",
				"J'ai balayé deux fois. Haldren a dit « c'est bien » en regardant ailleurs. C'est bon signe.",
				"Il y a dix-sept marteaux dans la forge. Je les compte avant de dormir. Je n'ai pas peur de la nuit, j'aime pas quand elle est longue.",
			},
			sur = "Haldren ne rit pas. Mais il pose son marteau quand je pose une question. Ça compte.",
			apres = "Ça brille sous ma couverture. Comme ça, plus besoin de lanterne. Ça aide. Un peu.",
		},
		en = {
			nom = "Nils",
			signe = "Tousled straw hair, an apron too big for him, a soot-black nose, scraped knees.",
			detail = "He practises the bellows with an empty flour sack he puffs up and lets go, sitting on the well's edge. He calls it Bellows Two.",
			dit = {
				"One day I'll forge the straightest sword in the world. Straight straight.",
				"I swept twice. Haldren said 'that's good' while looking elsewhere. Good sign.",
				"There are seventeen hammers in the forge. I count them before sleeping. I'm not scared of night, I just don't like it long.",
			},
			sur = "Haldren doesn't laugh. But he puts his hammer down when I ask a question. That counts.",
			apres = "It glows under my blanket. So I don't need a lantern now. It helps. A bit.",
		},
	},
	mahaut = {
		fr = {
			nom = "Boulangère Mahaut",
			signe = "Natte rousse sous un fichu, tablier blanc, farine jusqu'au coude, un rire qu'on entend de la place.",
			detail = "Elle donne un nom à chaque fournée. Aujourd'hui c'est « Madame Croûte », qui s'est déjà plainte du four.",
			dit = {
				"Le pain ne ment pas. S'il est raté, c'est moi.",
				"Prends-en un. Non, deux. Tu as l'air d'avoir marché.",
				"Je pétris avant le jour. Le village dort, et moi je lui prépare son lendemain.",
			},
			sur = "Mon père Bastien dit qu'il n'a besoin de rien. Je lui laisse quand même un pain sur le muret.",
			apres = "Mon four tient. Ma main fait de la lumière, pratique pour surveiller la croûte. On mange quand même.",
		},
		en = {
			nom = "Mahaut the Baker",
			signe = "Red plait under a kerchief, white apron, flour to the elbow, a laugh you can hear from the square.",
			detail = "She names every batch. Today it's 'Madame Crust', who has already complained about the oven.",
			dit = {
				"Bread doesn't lie. If it's spoiled, it's me.",
				"Take one. No, two. You look like you've walked.",
				"I knead before daylight. The village sleeps, and I prepare its tomorrow.",
			},
			sur = "My father Bastien says he needs nothing. I leave him a loaf on the wall anyway.",
			apres = "My oven's standing. My hand glows, handy for watching the crust. We eat all the same.",
		},
	},
	bastien = {
		fr = {
			nom = "Vieux Bastien",
			signe = "Crâne lisse, grosses moustaches blanches, chapeau de paille troué, deux sabots de pointure différente.",
			detail = "Il parle à ses poules comme à d'anciens collègues. La septième, Ninon, lui répond. Il l'assure.",
			dit = {
				"Mes poules savent quand il va pleuvoir. Elles ne me le disent pas, mais elles rentrent.",
				"Je n'ai besoin de rien. Presque rien.",
				"Autrefois on se levait pour le soleil. Maintenant c'est pour les poules, et elles sont moins polies.",
			},
			sur = "Ma Mahaut fait un pain qui sent comme celui de sa mère. Je n'en dis rien. Je mange.",
			apres = "Le toit est parti avec la poussière. Les poules sont revenues avant moi. Elles ont plus de tête que nous.",
		},
		en = {
			nom = "Old Bastien",
			signe = "Smooth bald head, big white moustache, a straw hat with a hole, two clogs of different sizes.",
			detail = "He talks to his hens like old colleagues. The seventh, Ninon, answers him. He swears so.",
			dit = {
				"My hens know when it will rain. They don't tell me, but they go in.",
				"I need nothing. Hardly anything.",
				"Once we rose for the sun. Now it's for the hens, and they're less polite.",
			},
			sur = "My Mahaut bakes a loaf that smells like her mother's. I say nothing. I eat.",
			apres = "The roof went off with the dust. The hens came back before I did. More sense than us.",
		},
	},
	perrette = {
		fr = {
			nom = "Perrette",
			signe = "Deux couettes nouées de rouge, une dent de devant en moins, les doigts tachés d'encre.",
			detail = "Elle collectionne les clous tombés des toits. Elle en a quarante et un, rangés par taille dans un bol.",
			dit = {
				"Maman dit que je parle trop. Mais je n'ai dit que la moitié.",
				"J'ai trouvé un clou ! Un grand. Il est à moi.",
				"Si tu montes sur le toit de la halle, ne regarde pas en bas. Moi je regarde, mais je suis petite.",
			},
			sur = "Nils dit qu'il forgera une épée. Moi je veux la voir quand elle sera chaude.",
			apres = "Le géant est tombé exprès pour qu'on grimpe dessus. C'est ce que je dis. Personne ne rit.",
		},
		en = {
			nom = "Perrette",
			signe = "Two pigtails tied with red, a missing front tooth, ink-stained fingers.",
			detail = "She collects the nails that fell from roofs. She has forty-one, sorted by size in a bowl.",
			dit = {
				"Mum says I talk too much. But I only said half.",
				"I found a nail! A big one. It's mine.",
				"If you climb the market hall roof, don't look down. I do, but I'm small.",
			},
			sur = "Nils says he'll forge a sword. I want to see it when it's hot.",
			apres = "The giant fell on purpose so we could climb it. That's what I say. Nobody laughs.",
		},
	},
	tiphaine = {
		fr = {
			nom = "Tiphaine",
			signe = "Longue queue noire sous un bonnet de toile, joues rouges de chaleur, manches retroussées.",
			detail = "Elle a appris à lire en déchiffrant les étiquettes des sacs de farine. Elle lit encore tout à voix haute, même les prix.",
			dit = {
				"Tante Mahaut dit qu'on reconnaît un bon boulanger à ses mains brûlées. Je n'en suis qu'à trois cloques.",
				"Quatre heures, ce n'est pas la nuit. C'est le matin qui n'a pas encore enfilé ses bottes.",
				"Tu veux la croûte ? Je garde la mie pour la dernière fournée. Pour moi.",
			},
			sur = "Tante Mahaut chante quand elle croit qu'on n'écoute pas. Je n'écoute pas. Beaucoup.",
			apres = "Elle m'a laissée tenir le four toute seule cette nuit. Je n'ai pas osé lui dire que ma main brillait aussi.",
		},
		en = {
			nom = "Tiphaine",
			signe = "Long black ponytail under a linen cap, cheeks red from the heat, sleeves rolled up.",
			detail = "She learned to read from the labels on flour sacks. She still reads everything aloud, even prices.",
			dit = {
				"Aunt Mahaut says you know a good baker by burnt hands. I'm only at three blisters.",
				"Four o'clock isn't night. It's morning that hasn't put its boots on yet.",
				"Want the crust? I keep the crumb for the last batch. For me.",
			},
			sur = "Aunt Mahaut sings when she thinks nobody listens. I don't listen. A lot.",
			apres = "She let me mind the oven alone tonight. I didn't dare tell her my hand glowed too.",
		},
	},
	rosamonde = {
		fr = {
			nom = "Aubergiste Rosamonde",
			signe = "Chignon roux piqué d'une cuillère de bois, tablier à carreaux, des boucles d'oreilles en étain.",
			detail = "Elle garde une chaise vide près du feu, tous les soirs. Elle jure que c'est pour le courant d'air.",
			dit = {
				"Une soupe, un lit, une histoire. Le prix change, la soupe jamais.",
				"Essuie tes pieds. Non, pas sur le chien, il est client.",
				"Je ferme à la dernière chanson. Le ménestrel la fait durer, le malin.",
			},
			sur = "Orian paie en chansons quand il est fauché. Il est souvent fauché. J'ai des chansons pour dix ans.",
			apres = "Il y a plus de monde dans la salle que de lits. On dort sur les tables ce soir. Personne ne se plaint.",
		},
		en = {
			nom = "Innkeeper Rosamonde",
			signe = "Red-gold bun stuck with a wooden spoon, a checked apron, pewter earrings.",
			detail = "She keeps an empty chair by the fire, every evening. She swears it's for the draught.",
			dit = {
				"A soup, a bed, a story. The price changes, the soup never does.",
				"Wipe your feet. No, not on the dog, he's a customer.",
				"I close at the last song. The minstrel stretches it out, the rascal.",
			},
			sur = "Orian pays in songs when he's broke. He's often broke. I have songs for ten years.",
			apres = "There are more people in the room than beds. We sleep on tables tonight. Nobody complains.",
		},
	},
	colin = {
		fr = {
			nom = "Garçon Colin",
			signe = "Grand, maigre, cheveux plaqués à l'eau, un torchon à l'épaule comme une épaulette.",
			detail = "Il a compté les marches de l'escalier de l'auberge : vingt-deux. Il les descend toujours par deux, et se cogne toujours au même endroit.",
			dit = {
				"La bière est à gauche, le cidre à droite. Les deux sont tièdes, c'est l'été.",
				"Ma mère dit que je rêve. Je lui réponds que je range.",
				"Je veux voir la mer. Une fois. Pour savoir si c'est aussi grand que dans la chanson du ménestrel.",
			},
			sur = "Ma mère Rosamonde dit qu'elle n'a pas peur du noir. Elle allume trois bougies pour le dire.",
			apres = "J'ai monté les marches par quatre ce soir. Je n'ai pas eu mal. Je crois que mes jambes ont changé.",
		},
		en = {
			nom = "Colin the Potboy",
			signe = "Tall, thin, hair slicked down with water, a cloth on his shoulder like an epaulette.",
			detail = "He counted the inn stairs: twenty-two. He always takes them two at a time, and always bumps his head in the same place.",
			dit = {
				"Beer's on the left, cider on the right. Both are lukewarm, it's summer.",
				"Mum says I daydream. I tell her I'm tidying.",
				"I want to see the sea. Once. To know if it's as big as in the minstrel's song.",
			},
			sur = "My mother Rosamonde says she's not afraid of the dark. She lights three candles to say it.",
			apres = "I took the stairs four at a time tonight. It didn't hurt. I think my legs changed.",
		},
	},
	orian = {
		fr = {
			nom = "Ménestrel Orian",
			signe = "Longs cheveux roux, bouc pointu, chapeau à plume de corbeau, une vielle dans le dos.",
			detail = "Il est arrivé pour une nuit, il y a deux ans. Il paie sa chambre en chansons, et il en invente toujours une de plus que le prix.",
			dit = {
				"Je ne joue jamais deux fois la même chanson. Ma vielle, si.",
				"Une chanson, c'est une maison sans toit. On y entre, on y reste le temps qu'il faut.",
				"Demande-moi n'importe quoi. Je répondrai en rimes, et à peu près juste.",
			},
			sur = "Barnabé vend tout ce qui se vend. Moi, je vends ce qui ne se vend pas. Nous nous entendons.",
			apres = "Cette nuit, aucune chanson n'a voulu venir. Alors j'ai joué la plus vieille. Tout le monde l'a chantée.",
		},
		en = {
			nom = "Minstrel Orian",
			signe = "Long red hair, pointed goatee, a hat with a raven feather, a hurdy-gurdy on his back.",
			detail = "He came for one night, two years ago. He pays for his room in songs, and always writes one more than the price.",
			dit = {
				"I never play the same song twice. My hurdy-gurdy does.",
				"A song is a house without a roof. You walk in, stay as long as needed.",
				"Ask me anything. I'll answer in rhyme, and nearly right.",
			},
			sur = "Barnabé sells everything that sells. I sell what doesn't. We get along.",
			apres = "Tonight no new song would come. So I played the oldest. Everyone sang it.",
		},
	},
	isaure = {
		fr = {
			nom = "Marchande Isaure",
			signe = "Cheveux châtains au carré, tablier vert, un panier de pommes toujours à la hanche.",
			detail = "Elle pèse tout à l'œil et ne se trompe jamais. Une seule fois, elle a pesé la tristesse de son père, et elle a refusé de dire combien.",
			dit = {
				"Les pommes de mes parents, sans le ver. Je vérifie moi-même.",
				"Le prix est le prix. Le sourire est gratuit, prends-le.",
				"Ne tâte pas tout, tu fais peur aux abricots.",
			},
			sur = "Oswin affine son fromage avec des conversations. Il paraît que ça donne du goût.",
			apres = "J'ai vendu mes pommes sans regarder le prix. Les gens donnaient plus. Je ne sais plus qui aidait qui.",
		},
		en = {
			nom = "Merchant Isaure",
			signe = "Chestnut hair in a bob, a green apron, a basket of apples always on her hip.",
			detail = "She weighs everything by eye and never errs. Once she weighed her father's sadness, and refused to say how much.",
			dit = {
				"My parents' apples, no worm. I check myself.",
				"The price is the price. The smile is free, take it.",
				"Don't poke everything, you frighten the apricots.",
			},
			sur = "Oswin ages his cheese with conversation. They say it gives it taste.",
			apres = "I sold my apples without looking at the price. People gave more. I no longer know who was helping who.",
		},
	},
	oswin = {
		fr = {
			nom = "Fromager Oswin",
			signe = "Large, rond, barbe fournie, petites lunettes embuées de vapeur de lait.",
			detail = "Il parle à ses fromages, chacun par son prénom. Le plus vieux, Gérard, a des opinions.",
			dit = {
				"Un fromage, ça se goûte avec patience. Comme un voisin.",
				"Celui-là a six mois. Il commence à avoir de la conversation.",
				"Ma femme dit que je sens la cave. Je lui dis que c'est un compliment.",
			},
			sur = "Isaure pèse tout à l'œil. Sauf quand elle me regarde. Là, elle ne voit plus que mon sourire.",
			apres = "J'ai ouvert le plus vieux fromage de la cave. Pour ce soir. On ne garde pas tout pour plus tard.",
		},
		en = {
			nom = "Cheesemaker Oswin",
			signe = "Broad, round, a full beard, small spectacles fogged by milk steam.",
			detail = "He talks to his cheeses, each by first name. The oldest, Gérard, has opinions.",
			dit = {
				"Cheese is tasted with patience. Like a neighbour.",
				"That one's six months old. It's starting to have conversation.",
				"My wife says I smell of cellar. I tell her that's a compliment.",
			},
			sur = "Isaure weighs everything by eye. Except when she looks at me. Then she only sees my smile.",
			apres = "I cut the oldest cheese in the cellar. For tonight. You don't keep everything for later.",
		},
	},
	gaudric = {
		fr = {
			nom = "Maraîcher Gaudric",
			signe = "Épaules de bœuf, chapeau de paille sans bord, mains vertes jusqu'aux poignets.",
			detail = "Il plante ses choux en rangs si droits qu'on lui a demandé de tracer la route. Il a refusé : les routes ne poussent pas.",
			dit = {
				"La terre ne ment pas. Elle se tait, parfois, et c'est pire.",
				"Mes enfants courent trop vite. Heureusement, les carottes ne s'en vont pas.",
				"Il pleut ? Tant mieux. Je n'avais pas envie d'arroser.",
			},
			sur = "Lambert conduit ses bœufs comme on parle à un enfant malade. Doucement. Toujours.",
			apres = "Mes champs sont encore là. Mes enfants aussi. Je n'ai pas demandé plus.",
		},
		en = {
			nom = "Market gardener Gaudric",
			signe = "Ox shoulders, a brimless straw hat, hands green to the wrists.",
			detail = "He plants cabbages in such straight rows he was asked to draw the road. He refused: roads don't grow.",
			dit = {
				"The earth doesn't lie. Sometimes it's silent, which is worse.",
				"My children run too fast. Luckily carrots don't go anywhere.",
				"Raining? Good. I didn't feel like watering.",
			},
			sur = "Lambert drives his oxen like you talk to a sick child. Gently. Always.",
			apres = "My fields are still here. My children too. I didn't ask for more.",
		},
	},
	hermine = {
		fr = {
			nom = "Fermière Hermine",
			signe = "Tresse blonde enroulée sous un fichu, robe prune, sabots boueux, un panier d'œufs.",
			detail = "Elle compte ses œufs trois fois chaque matin. Il en manque toujours un, et elle sait lequel : celui de la poule de Bastien.",
			dit = {
				"Les jumeaux ont mangé trois fois ce matin. Et ils se plaignent d'avoir faim.",
				"Une bonne journée, c'est quand personne ne se blesse et que le lait ne tourne pas.",
				"Viens t'asseoir. On dit que j'ai toujours un bol de trop. C'est vrai.",
			},
			sur = "Berthe lave le linge de tout le village. Elle sait tout de nous, et elle n'en dit rien. Un trésor.",
			apres = "J'ai mis un bol de plus sur la table. Quelqu'un en aura besoin, ces jours-ci.",
		},
		en = {
			nom = "Farmwife Hermine",
			signe = "Blond plait wound under a kerchief, plum dress, muddy clogs, a basket of eggs.",
			detail = "She counts her eggs three times each morning. One is always missing, and she knows which: the one from Bastien's hen.",
			dit = {
				"The twins ate three times this morning. And they complain of hunger.",
				"A good day is when nobody gets hurt and the milk doesn't turn.",
				"Come sit. They say I always have a bowl too many. It's true.",
			},
			sur = "Berthe washes the whole village's linen. She knows everything about us and says nothing. A treasure.",
			apres = "I put one more bowl on the table. Someone will need it these days.",
		},
	},
	loic = {
		fr = {
			nom = "Loïc",
			signe = "Cheveux noirs en épis, taches de boue en forme de continent, une grenouille dans la poche.",
			detail = "Il a une sœur jumelle qui lui ressemble beaucoup, sauf qu'il dit que Lou est la jumelle et lui l'original.",
			dit = {
				"Lou dit que c'est elle l'aînée. De trois minutes. Ça ne compte pas.",
				"J'ai un secret. Je te le dirai quand tu auras une grenouille.",
				"À l'école, on apprend les lettres. Moi je préfère les grenouilles. Elles ont de meilleures histoires.",
			},
			sur = "Lou et moi on se dit tout. Sauf qui a cassé le pot. Ça, c'est un secret de jumeaux.",
			apres = "Papa m'a pris dans ses bras trop fort. Même sans rien dire, j'ai compris que c'était grave.",
		},
		en = {
			nom = "Loïc",
			signe = "Black hair in spikes, mud patches shaped like a continent, a frog in his pocket.",
			detail = "He has a twin sister who looks a lot like him, except he says Lou is the twin and he's the original.",
			dit = {
				"Lou says she's the elder. By three minutes. It doesn't count.",
				"I have a secret. I'll tell you when you've got a frog.",
				"At school we learn letters. I prefer frogs. They have better stories.",
			},
			sur = "Lou and I tell each other everything. Except who broke the pot. That's a twin secret.",
			apres = "Dad hugged me too hard. Even without a word I knew it was serious.",
		},
	},
	lou = {
		fr = {
			nom = "Lou",
			signe = "Cheveux noirs bouclés, robe de toile jaune tachée de mûres, un brin de blé derrière l'oreille.",
			detail = "Elle sait imiter tous les oiseaux du village, sauf le coq de Bastien, qui, dit-elle, ne se laisse pas imiter.",
			dit = {
				"Chut. Écoute. C'est un merle. Non, c'est moi.",
				"Papa dit que les jumeaux sont deux fois plus de travail. Maman dit : deux fois plus de joie. Moi je dis : deux fois plus de goûter.",
				"Quand il pleut, les escargots sortent. Ils ont raison. La pluie, c'est la fête des petits.",
			},
			sur = "Loïc ment mal. Il rougit des oreilles. Je ne le lui dirai jamais, c'est ma meilleure arme.",
			apres = "Mon oiseau préféré a chanté cette nuit, alors qu'il n'y avait pas de matin. Je l'ai imité. Il a répondu.",
		},
		en = {
			nom = "Lou",
			signe = "Black curls, a yellow linen dress stained with blackberries, a wheat stalk behind her ear.",
			detail = "She can mimic every bird in the village, except Bastien's rooster, which, she says, refuses to be mimicked.",
			dit = {
				"Shh. Listen. A blackbird. No, it's me.",
				"Dad says twins are twice the work. Mum says twice the joy. I say twice the snack.",
				"When it rains the snails come out. They're right. Rain is the little ones' party.",
			},
			sur = "Loïc lies badly. His ears go red. I'll never tell him, it's my best weapon.",
			apres = "My favourite bird sang tonight, though there was no morning. I mimicked it. It answered.",
		},
	},
	berthe = {
		fr = {
			nom = "Lavandière Berthe",
			signe = "Chignon roux sous un fichu bleu, bras rouges de l'eau froide, un sourire fatigué et vrai.",
			detail = "Elle lave le linge de tout le village et ne dit jamais ce qu'elle voit dedans. Un jour elle a rendu une chemise en disant seulement : « Elle est de nouveau bien. »",
			dit = {
				"L'eau du lavoir est froide, mais elle écoute.",
				"Un linge propre, c'est un jour qui recommence.",
				"Mon neveu a encore taché son tablier. Je ne gronde plus : je frotte plus fort.",
			},
			sur = "Nils est le fils de mon frère. Il n'a rien de lui, sauf cette façon de nous regarder en silence.",
			apres = "J'ai lavé des draps ce matin qui n'étaient pas sales. J'avais besoin de mes mains occupées.",
		},
		en = {
			nom = "Washerwoman Berthe",
			signe = "Red bun under a blue kerchief, arms red from the cold water, a tired and honest smile.",
			detail = "She washes the whole village's laundry and never says what she sees in it. Once she returned a shirt saying only: 'It's good again.'",
			dit = {
				"The washhouse water is cold, but it listens.",
				"Clean linen is a day starting over.",
				"My nephew has stained his apron again. I no longer scold: I scrub harder.",
			},
			sur = "Nils is my brother's boy. He has nothing of him, except this way of watching us in silence.",
			apres = "I washed sheets this morning that weren't dirty. I needed my hands busy.",
		},
	},
	fanchon = {
		fr = {
			nom = "Fanchon",
			signe = "Queue de cheval rousse, robe de lin bleu pâle, des boucles d'oreilles qu'elle a fabriquées avec des clous.",
			detail = "Elle écrit un nom dans la buée du miroir, chaque matin, et l'efface avant que quelqu'un le lise.",
			dit = {
				"Maman dit que j'ai la tête ailleurs. Elle a raison. Elle est à Auréval, ma tête.",
				"Le lavoir, c'est le seul endroit où on peut chanter faux sans que personne le sache.",
				"Tu as un bouton qui pend. Donne. Je suis couturière de naissance.",
			},
			sur = "Tobie rougit dès que je lui parle. Je le fais exprès. Un peu.",
			apres = "Cette nuit, tout le monde parlait en même temps. Moi, j'ai écouté le silence derrière.",
		},
		en = {
			nom = "Fanchon",
			signe = "Red ponytail, a pale blue linen dress, earrings she made from nails.",
			detail = "She writes a name in the mist on the mirror every morning, and wipes it before anyone reads it.",
			dit = {
				"Mum says my head's elsewhere. She's right. It's in Auréval, my head.",
				"The washhouse is the only place you can sing off-key without anyone knowing.",
				"You've got a button hanging. Give it here. I'm a seamstress by birth.",
			},
			sur = "Tobie blushes whenever I speak to him. I do it on purpose. A little.",
			apres = "Tonight everyone talked at once. I listened to the silence behind.",
		},
	},
	clemence = {
		fr = {
			nom = "Mère Clémence",
			signe = "Cheveux blancs longs sous un fichu, petites lunettes, robe grise ravaudée cent fois.",
			detail = "Elle est un peu sourde et entend pourtant tout ce qu'il ne faut pas. Elle répond à ce qu'on pense, pas à ce qu'on dit.",
			dit = {
				"Parle plus fort. Non, plus bas. Ah, je t'ai entendu.",
				"Ma sœur coud, moi je lave. Chacune rafistole ce qu'elle peut.",
				"Le lavoir, c'est le journal du village. Mais je ne le lis qu'aux amis.",
			},
			sur = "Marguerite dit que je parle trop. Je lui réponds que quelqu'un doit le faire, pour deux.",
			apres = "J'ai entendu un grand bruit. Puis plus rien. C'est le plus long silence que j'aie jamais écouté.",
		},
		en = {
			nom = "Mother Clémence",
			signe = "Long white hair under a kerchief, small spectacles, a grey dress mended a hundred times.",
			detail = "She is a little deaf yet hears everything she shouldn't. She answers what you think, not what you say.",
			dit = {
				"Speak louder. No, lower. Ah, I heard you.",
				"My sister sews, I wash. Each of us mends what she can.",
				"The washhouse is the village newspaper. But I only read it to friends.",
			},
			sur = "Marguerite says I talk too much. I tell her someone has to, for two.",
			apres = "I heard a great noise. Then nothing. The longest silence I've ever listened to.",
		},
	},
	alderic = {
		fr = {
			nom = "Charpentier Aldéric",
			signe = "Grand, brun, longue barbe nouée d'un fil, un crayon derrière l'oreille et un autre dans la poche.",
			detail = "Il mesure tout avec sa main avant son mètre : une coudée, un empan, un pouce. Il dit que la main ne se trompe que sur les gens.",
			dit = {
				"Une poutre, ça porte ce qu'on lui donne. Comme un ami.",
				"Mesure deux fois. Coupe une. Et pense à ce qui tient derrière.",
				"Je répare les toits. Haldren répare le reste. On se partage le monde.",
			},
			sur = "Fulbert vient raboter dans mon atelier tous les matins. Le même bout de bois depuis un an. Je le laisse.",
			apres = "Trois toits ouverts, un village à loger. Je n'ai pas assez de clous, mais j'ai de la patience.",
		},
		en = {
			nom = "Carpenter Aldéric",
			signe = "Tall, dark, a long beard tied with thread, a pencil behind one ear and another in his pocket.",
			detail = "He measures everything by hand before the rule: a cubit, a span, a thumb. He says the hand is only wrong about people.",
			dit = {
				"A beam carries what you give it. Like a friend.",
				"Measure twice. Cut once. And think about what holds behind.",
				"I mend the roofs. Haldren mends the rest. We split the world.",
			},
			sur = "Fulbert comes to plane in my workshop every morning. The same piece of wood for a year. I let him.",
			apres = "Three roofs open, a village to house. Not enough nails, but plenty of patience.",
		},
	},
	tobie = {
		fr = {
			nom = "Apprenti Tobie",
			signe = "Cheveux roux hérissés, tunique de toile claire pleine de sciure, un genou toujours bandé.",
			detail = "Il a scié le pied de sa propre chaise pour la réparer. Elle penche d'un côté. Il dit qu'elle a du caractère.",
			dit = {
				"Aldéric dit : le bois sait toujours mieux que moi. Je commence à le croire.",
				"Je tiens la planche, il scie. Un jour, ce sera l'inverse. Un jour.",
				"Tu as vu mon clou ? Droit comme un serment. Enfin, presque.",
			},
			sur = "Fanchon a ri de mon chapeau. Elle a bien fait. Il était ridicule. Je ne l'ai plus remis.",
			apres = "J'ai porté des poutres toute la nuit. Mes bras ne tremblaient pas. Je ne sais pas pourquoi.",
		},
		en = {
			nom = "Apprentice Tobie",
			signe = "Spiky red hair, a pale linen tunic full of sawdust, one knee always bandaged.",
			detail = "He sawed the leg off his own chair to mend it. It leans one way. He says it has character.",
			dit = {
				"Aldéric says wood always knows better than me. I'm starting to believe it.",
				"I hold the plank, he saws. One day it'll be the reverse. One day.",
				"Seen my nail? Straight as an oath. Well, nearly.",
			},
			sur = "Fanchon laughed at my hat. She was right. It was ridiculous. I haven't worn it since.",
			apres = "I carried beams all night. My arms didn't shake. I don't know why.",
		},
	},
	merlin = {
		fr = {
			nom = "Tonnelier Merlin",
			signe = "Crâne chauve et luisant, énorme barbe grise, tablier de bois, un maillet comme un prolongement du bras.",
			detail = "Il fait des tonneaux pour tous, sauf pour lui : il dort dans le seul qui fuit. Il dit que la fuite chante.",
			dit = {
				"Un tonneau, ça tient par ses cercles. Les hommes aussi.",
				"Tu veux du vin ? Prends le tonneau. Le vin vient après.",
				"Ma femme fait des pots, moi des tonneaux. À nous deux, on garde tout.",
			},
			sur = "Rodrigue chante en tapant sur ses semelles. Je lui ai dit que ça rythmait mon travail. Il a joué plus fort.",
			apres = "J'ai cogné un cercle de plus ce soir. Pour que ça tienne. Qu'est-ce qui tient, de toute façon ?",
		},
		en = {
			nom = "Cooper Merlin",
			signe = "Bald and shining, an enormous grey beard, a wooden apron, a mallet like an extension of his arm.",
			detail = "He makes barrels for everyone but himself: he sleeps in the only one that leaks. He says the leak sings.",
			dit = {
				"A barrel holds by its hoops. So do men.",
				"Want wine? Take the barrel. The wine comes after.",
				"My wife makes pots, I make barrels. Between us we keep everything.",
			},
			sur = "Rodrigue sings while tapping his soles. I told him it kept time for my work. He played louder.",
			apres = "I drove one more hoop tonight. To make it hold. What holds, anyway?",
		},
	},
	anais = {
		fr = {
			nom = "Potière Anaïs",
			signe = "Boucles noires sous un fichu, peau brune tachée d'argile, des boucles d'oreilles en terre cuite.",
			detail = "Elle fait toujours un pot de plus que la commande, un petit, qu'elle laisse sur le muret. Le matin, il a toujours disparu.",
			dit = {
				"L'argile se souvient de chaque doigt. Sois doux.",
				"Un pot qui se fend, c'est un pot qui a vécu.",
				"Mon mari fait des tonneaux. Moi, des pots. Nous tenons la maison par les deux bouts.",
			},
			sur = "Jehan fait des lanternes dont on a envie d'ouvrir la porte. Je lui échange mes pots contre sa lumière.",
			apres = "Tous mes pots ont tremblé cette nuit. Aucun ne s'est cassé. Je ne sais pas si je dois être fière.",
		},
		en = {
			nom = "Potter Anaïs",
			signe = "Black curls under a kerchief, brown skin dusted with clay, terracotta earrings.",
			detail = "She always makes one pot more than ordered, a small one, which she leaves on the wall. By morning it has always gone.",
			dit = {
				"Clay remembers every finger. Be gentle.",
				"A pot that cracks is a pot that has lived.",
				"My husband makes barrels. I make pots. We hold the house from both ends.",
			},
			sur = "Jehan makes lanterns you want to open the door of. I trade my pots for his light.",
			apres = "All my pots trembled last night. None broke. I don't know if I should be proud.",
		},
	},
	rodrigue = {
		fr = {
			nom = "Cordonnier Rodrigue",
			signe = "Fine moustache noire, lunettes sur le front, tablier de cuir, une aiguille toujours piquée au col.",
			detail = "Il sait à la démarche de quelqu'un ce qui le tracasse. Il ne le dit jamais, il ressemelle à la place.",
			dit = {
				"Montre-moi tes bottes, je te dirai d'où tu viens et où tu n'iras pas.",
				"Un bon cuir, ça vieillit mieux que nous.",
				"Pose ton pied. Non, l'autre. Voilà. Tu boites un peu du cœur.",
			},
			sur = "Merlin tape sur ses tonneaux comme sur un tambour. Ma semelle, quand je la cloue, lui répond en mesure.",
			apres = "Tout le monde est venu faire ressemeler ses bottes. Comme si la route avait soudain besoin d'eux.",
		},
		en = {
			nom = "Cobbler Rodrigue",
			signe = "Thin black moustache, spectacles pushed up on his forehead, a leather apron, a needle always stuck in his collar.",
			detail = "He can tell by someone's walk what troubles them. He never says; he resoles instead.",
			dit = {
				"Show me your boots, I'll tell you where you came from and where you won't go.",
				"Good leather ages better than we do.",
				"Put your foot down. No, the other. There. You limp a little in the heart.",
			},
			sur = "Merlin hammers barrels like a drum. My sole, when I nail it, answers him in time.",
			apres = "Everyone came to have their boots resoled. As if the road suddenly needed them.",
		},
	},
	jehan = {
		fr = {
			nom = "Chandelier Jehan",
			signe = "Cheveux blonds longs et fins, tunique ocre tachée de cire, des doigts qui sentent le miel.",
			detail = "Il a donné un nom à chacune de ses lanternes. Celle de la fête s'appelle « Marthe », et personne ne sait qui est Marthe.",
			dit = {
				"Une lanterne, c'est une promesse : tant que je brille, tu rentres.",
				"La cire d'abeille, ça ne ment pas. Elle fond quand il faut.",
				"Ma femme tisse la nuit en tissu. Moi, je l'attrape dans des cages de verre.",
			},
			sur = "Sabine dit que mes lanternes éclairent mal. Elle a raison : elles éclairent bien, mais pour les yeux qui savent.",
			apres = "Les lanternes du champ sont tombées. J'ai ramassé les restes. Chacune a gardé son nom.",
		},
		en = {
			nom = "Chandler Jehan",
			signe = "Long fine blond hair, an ochre tunic stained with wax, fingers that smell of honey.",
			detail = "He has named each of his lanterns. The festival one is called 'Marthe', and nobody knows who Marthe is.",
			dit = {
				"A lantern is a promise: as long as I shine, you come home.",
				"Beeswax doesn't lie. It melts when it should.",
				"My wife weaves night into cloth. I catch it in glass cages.",
			},
			sur = "Sabine says my lanterns light badly. She's right: they light well, but for eyes that know how.",
			apres = "The field lanterns fell. I picked up the remains. Each kept its name.",
		},
	},
	sabine = {
		fr = {
			nom = "Tisserande Sabine",
			signe = "Cheveux châtains coupés au carré, robe bleu ciel, des doigts qui ne s'arrêtent jamais, même assise.",
			detail = "Elle tisse une bande étroite par jour, jamais la même couleur. Elle ne dit pas à qui elles sont destinées : elle en a déjà quatre cents.",
			dit = {
				"Un fil seul, c'est rien. Mille, c'est un jour.",
				"Écoute le métier. Il parle mieux que moi.",
				"Je compte les fils pour ne pas compter autre chose.",
			},
			sur = "Jehan allume ses lanternes avant la nuit. Il croit que ça la retarde. Je le laisse croire.",
			apres = "Il manque un fil dans la dernière bande. Je ne l'ai pas cassé. Je ne sais pas où il est parti.",
		},
		en = {
			nom = "Weaver Sabine",
			signe = "Chestnut bob, a sky-blue dress, fingers that never stop, even when seated.",
			detail = "She weaves one narrow band a day, never the same colour. She doesn't say who they're for: she already has four hundred.",
			dit = {
				"A single thread is nothing. A thousand are a day.",
				"Listen to the loom. It speaks better than I do.",
				"I count threads so as not to count anything else.",
			},
			sur = "Jehan lights his lanterns before night. He thinks it delays it. I let him think so.",
			apres = "A thread is missing in the last band. I didn't break it. I don't know where it went.",
		},
	},
	marguerite = {
		fr = {
			nom = "Couturière Marguerite",
			signe = "Chignon gris très droit, lunettes au bout du nez, robe prune au col de dentelle, un dé d'argent.",
			detail = "Elle raccommode les vêtements des morts avant qu'on les enterre. Elle dit qu'on ne part pas déchiré.",
			dit = {
				"Un bon ourlet ne se voit pas. Un mauvais, on le voit tout de suite. Comme les gens.",
				"Tiens-toi droit, je prends ta mesure. Pas de piège : juste ta taille.",
				"Ma sœur parle pour deux. Moi, je couds pour deux. C'est équitable.",
			},
			sur = "Clémence dit que j'entends mal. C'est elle qui est sourde. Je lui ai cousu un ruban pour s'en souvenir.",
			apres = "J'ai raccommodé quinze tabliers brûlés depuis hier. Tout le monde veut que ça tienne encore un peu.",
		},
		en = {
			nom = "Seamstress Marguerite",
			signe = "A very straight grey bun, spectacles on the tip of her nose, a plum dress with a lace collar, a silver thimble.",
			detail = "She mends the clothes of the dead before they're buried. She says you don't leave torn.",
			dit = {
				"A good hem doesn't show. A bad one shows at once. Like people.",
				"Stand straight, I'm taking your measure. No trick: just your size.",
				"My sister talks for two. I sew for two. It's fair.",
			},
			sur = "Clémence says I hear badly. She's the deaf one. I sewed her a ribbon to remind her.",
			apres = "I've mended fifteen burnt aprons since yesterday. Everyone wants things to hold a little longer.",
		},
	},
	emeric = {
		fr = {
			nom = "Paysan Émeric",
			signe = "Épaules larges, barbe courte poivre et sel, chapeau de feutre, mains crevassées de cueilleur.",
			detail = "Il a planté un pommier pour chacun de ses petits-enfants, avant même qu'ils soient nés. Il en reste un qu'il n'a pas encore utilisé.",
			dit = {
				"Un verger, ça se plante pour ceux d'après.",
				"Cueille le fruit qui tombe. Celui qui reste a encore quelque chose à apprendre au soleil.",
				"Ma fille vend mes pommes mieux que je ne les cultive. Je ne suis pas jaloux. Beaucoup.",
			},
			sur = "Isaure pèse mes pommes à l'œil. Elle tient ça de sa mère. Je tiens ma fierté d'elle.",
			apres = "Des pommes sont tombées toutes en même temps. Je les ai ramassées une à une. J'en ai gardé une, sans savoir pourquoi.",
		},
		en = {
			nom = "Farmer Émeric",
			signe = "Broad shoulders, a short pepper-and-salt beard, a felt hat, a picker's cracked hands.",
			detail = "He planted an apple tree for each of his grandchildren before they were born. One remains that he hasn't used yet.",
			dit = {
				"An orchard is planted for those who come after.",
				"Pick the fruit that falls. The one that stays still has something to learn from the sun.",
				"My daughter sells my apples better than I grow them. I'm not jealous. Much.",
			},
			sur = "Isaure weighs my apples by eye. She gets that from her mother. I get my pride from her.",
			apres = "Apples fell all at once. I picked them up one by one. I kept one, without knowing why.",
		},
	},
	sidonie = {
		fr = {
			nom = "Paysanne Sidonie",
			signe = "Ronde, tresse grise sous un fichu, robe verte, un tablier plein de pommes de la veille.",
			detail = "Elle fait la même tarte chaque dimanche, et chaque dimanche elle dit que c'est la dernière fois. Cela fait quarante ans.",
			dit = {
				"La tarte est sur la fenêtre. Pas touche. Enfin, touche un peu.",
				"On ne mange jamais assez de pommes. On dit la même chose de l'amour.",
				"Mon mari parle aux arbres. Je leur réponds à sa place. Il n'a jamais remarqué.",
			},
			sur = "Isaure vend nos pommes. Quand elle rentre, elle sent la halle et la place. Je ne lui dis pas qu'elle me manque.",
			apres = "J'ai fait la tarte comme d'habitude. Personne n'a rien dit. C'était parfait, ce silence.",
		},
		en = {
			nom = "Farmwife Sidonie",
			signe = "Round, a grey plait under a kerchief, a green dress, an apron full of yesterday's apples.",
			detail = "She makes the same tart every Sunday, and every Sunday says it's the last time. That's forty years.",
			dit = {
				"The tart is on the windowsill. Don't touch. Well, touch a little.",
				"You never eat enough apples. They say the same of love.",
				"My husband talks to the trees. I answer for them. He's never noticed.",
			},
			sur = "Isaure sells our apples. When she comes home she smells of the hall and the square. I don't tell her I miss her.",
			apres = "I made the tart as usual. Nobody said anything. That silence was perfect.",
		},
	},
	tessane = {
		fr = {
			nom = "Bergère Tessane",
			signe = "Longue tresse noire, écharpe bleue, cape de laine, une houlette plus grande qu'elle.",
			detail = "Elle ne connaît les moutons que par leurs défauts : Boudeur, Pleureuse, Grandes-Oreilles. Elle dit que les qualités se devinent toutes seules.",
			dit = {
				"Les moutons ne se perdent jamais. C'est nous qui nous trompons de direction.",
				"Il fait beau, ça sent l'herbe. Je pourrais rester là dix ans sans parler.",
				"Si tu vois un mouton qui boude, il a une raison. Moi aussi, d'ailleurs.",
			},
			sur = "Mon frère Gontran chasse en silence. Je garde en silence. Nous nous comprenons sans un mot, comme des cerfs.",
			apres = "Les moutons sont rentrés d'eux-mêmes avant la nuit. Ils savaient, je crois. Ils ne m'ont rien dit.",
		},
		en = {
			nom = "Shepherdess Tessane",
			signe = "A long black plait, a blue scarf, a wool cape, a crook taller than she is.",
			detail = "She knows her sheep only by their faults: Sulky, Weeper, Big-Ears. She says virtues find themselves.",
			dit = {
				"Sheep never get lost. It's we who take the wrong direction.",
				"It's fine, it smells of grass. I could stay here ten years without speaking.",
				"If you see a sheep sulking, it has a reason. So do I, for that matter.",
			},
			sur = "My brother Gontran hunts in silence. I keep in silence. We understand each other without a word, like deer.",
			apres = "The sheep came home by themselves before night. They knew, I think. They told me nothing.",
		},
	},
	lambert = {
		fr = {
			nom = "Bouvier Lambert",
			signe = "Grand, brun, bouc taillé net, béret enfoncé jusqu'aux sourcils, un aiguillon qu'il n'utilise jamais.",
			detail = "Il donne à ses bœufs les noms des saisons. Printemps tire à droite, Hiver à gauche, et lui, au milieu, pousse.",
			dit = {
				"Un bœuf, ça pense lentement, mais ça pense à tout.",
				"Mon père creuse des puits. Moi, je trace des sillons. Nous cherchons la même chose.",
				"Il y a des jours où je ne parle qu'à mes bêtes. Elles ne demandent rien. C'est reposant.",
			},
			sur = "Mon père Étienne creuse encore à soixante-et-onze ans. Il dit que quelqu'un doit trouver l'eau avant qu'elle se perde.",
			apres = "Les bœufs ont refusé de bouger, ce soir. Ils regardaient le ciel. J'ai fini par m'asseoir avec eux.",
		},
		en = {
			nom = "Oxherd Lambert",
			signe = "Tall, dark, a neat goatee, a beret pulled to his eyebrows, an ox-goad he never uses.",
			detail = "He gave his oxen the names of the seasons. Spring pulls right, Winter left, and he, in the middle, pushes.",
			dit = {
				"An ox thinks slowly, but it thinks of everything.",
				"My father digs wells. I draw furrows. We look for the same thing.",
				"Some days I speak only to my beasts. They ask nothing. It's restful.",
			},
			sur = "My father Étienne still digs at seventy-one. He says someone must find the water before it's lost.",
			apres = "The oxen refused to move tonight. They were looking at the sky. I ended up sitting with them.",
		},
	},
	gontran = {
		fr = {
			nom = "Chasseur Gontran",
			signe = "Queue de cheval brune, barbe courte, capuche de laine verte, des bottes qui ne font aucun bruit.",
			detail = "Il n'a jamais tué un cerf. Il dit qu'ils le regardent trop. Il chasse les lapins et les excuses.",
			dit = {
				"Chut. Un cerf, juste là. Non, une souche. Mais il était peut-être là.",
				"Un bon chasseur écoute plus qu'il ne tire.",
				"Je rapporte du gibier ou du silence. Les deux se vendent.",
			},
			sur = "Ma sœur Tessane parle plus aux moutons qu'aux gens. Je ne suis pas sûr de la corriger.",
			apres = "La forêt s'est tue cette nuit. Pas un oiseau. J'ai attendu jusqu'à l'aube. Elle est revenue, doucement.",
		},
		en = {
			nom = "Hunter Gontran",
			signe = "A brown ponytail, a short beard, a green wool hood, boots that make no sound.",
			detail = "He has never killed a stag. He says they look at him too much. He hunts rabbits and excuses.",
			dit = {
				"Shh. A stag, right there. No, a stump. But maybe it was there.",
				"A good hunter listens more than he shoots.",
				"I bring back game or silence. Both sell.",
			},
			sur = "My sister Tessane speaks more to sheep than to people. I'm not sure I'd correct her.",
			apres = "The forest fell silent last night. Not a bird. I waited until dawn. It came back, softly.",
		},
	},
	sylvain = {
		fr = {
			nom = "Pêcheur Sylvain",
			signe = "Peau brune, cheveux courts très noirs, chapeau de paille effrangé, des bottes de pêche trop grandes.",
			detail = "Il rend à l'eau le premier poisson de chaque jour, sans un mot. Sa femme dit que c'est pour le remercier. Lui, que c'est par politesse.",
			dit = {
				"La pluie, c'est le moment. Les poissons montent voir ce qui se passe.",
				"On attend toute la journée. Puis ça mord. Puis c'est fini. La vie, en plus court.",
				"Prends une canne si tu veux. Mais ne parle pas aux poissons : ils sont mal élevés.",
			},
			sur = "Basile sent le cuir mouillé, on l'évite. Moi, je l'aime bien. Il se tait mieux que les poissons.",
			apres = "La rivière a changé de couleur, un instant, cette nuit. Je ne l'ai dit à personne. Je l'ai dit à la rivière.",
		},
		en = {
			nom = "Fisherman Sylvain",
			signe = "Brown skin, very black short hair, a frayed straw hat, fishing boots too big for him.",
			detail = "He returns the first fish of each day to the water, without a word. His wife says it's to thank it. He says it's politeness.",
			dit = {
				"Rain is the moment. The fish rise to see what's happening.",
				"You wait all day. Then it bites. Then it's over. Life, shorter.",
				"Take a rod if you like. But don't talk to the fish: they're ill-mannered.",
			},
			sur = "Basile smells of wet leather, people avoid him. I like him. He keeps quiet better than fish.",
			apres = "The river changed colour for a moment last night. I told nobody. I told the river.",
		},
	},
	mael = {
		fr = {
			nom = "Veilleur Maël",
			signe = "Grand, moustache brune, long manteau bleu nuit, une écharpe de laine et une lanterne éteinte au poing.",
			detail = "Il connaît tous les bruits de la nuit par leurs noms. Seul le dernier, il ne le dit pas : celui d'avant l'aube.",
			dit = {
				"Bonne nuit. Enfin, bonne nuit pour vous. Moi, je commence.",
				"Tout est calme. C'est le mot que je dis le plus, et le moins vrai.",
				"Je dors le jour. Les gens me regardent comme si j'étais un fantôme poli.",
			},
			sur = "Aldéric laisse sa lumière allumée tard. Il croit que personne ne le voit. Je ne dis rien. Ça me tient compagnie.",
			apres = "J'ai gardé la tour toute la nuit. Pour la première fois, j'ai compté les étoiles pour de vrai. Elles étaient trop nombreuses.",
		},
		en = {
			nom = "Watchman Maël",
			signe = "Tall, a brown moustache, a long midnight-blue coat, a wool scarf, an unlit lantern in hand.",
			detail = "He knows every night sound by name. Only the last he doesn't say: the one before dawn.",
			dit = {
				"Good night. Well, good night for you. I'm starting.",
				"All's quiet. The word I say most, and the least true.",
				"I sleep by day. People look at me like a polite ghost.",
			},
			sur = "Aldéric leaves his light on late. He thinks nobody sees. I say nothing. It keeps me company.",
			apres = "I kept the tower all night. For the first time I counted the stars for real. There were too many.",
		},
	},
	anselme = {
		fr = {
			nom = "Herboriste Anselme",
			signe = "Barbe blanche longue et fine, chapeau de feutre à large bord, lunettes, une besace qui sent la menthe.",
			detail = "Il étiquette ses herbes dans un latin qu'il invente. Ça marche : personne n'ose le contredire.",
			dit = {
				"La sauge, pour la gorge. La menthe, pour le ventre. La patience, pour tout le reste.",
				"Tout ce qui soigne a un goût amer. Méfie-toi de ce qui est sucré.",
				"Mon petit messager court trop vite pour mes herbes. Elles flétrissent de peur.",
			},
			sur = "Pip me fait perdre du temps et gagner des jambes. Un marché de dupe, et j'en suis ravi.",
			apres = "Tout le monde est venu chercher de l'herbe pour dormir. Je leur ai donné du thym et un petit mensonge doux.",
		},
		en = {
			nom = "Herbalist Anselme",
			signe = "A long thin white beard, a wide-brimmed felt hat, spectacles, a satchel smelling of mint.",
			detail = "He labels his herbs in a Latin he invents. It works: nobody dares contradict him.",
			dit = {
				"Sage for the throat. Mint for the belly. Patience for all the rest.",
				"Everything that heals tastes bitter. Beware what's sweet.",
				"My little messenger runs too fast for my herbs. They wilt with fright.",
			},
			sur = "Pip makes me lose time and gain legs. A fool's bargain, and I'm delighted.",
			apres = "Everyone came for herbs to sleep. I gave them thyme and a little gentle lie.",
		},
	},
	pip = {
		fr = {
			nom = "Pip le messager",
			signe = "Cheveux roux en épis, béret rouge de travers, des jambes qui n'arrêtent jamais, une sacoche trop grande.",
			detail = "Il connaît toutes les nouvelles avant leur naissance. Il attend la fin pour les raconter, parce que le milieu l'ennuie.",
			dit = {
				"Une lettre pour toi ! Non, pour ton voisin. Mais je te la lis, je suis rapide.",
				"Je cours parce que quand je marche, je pense. Et penser, ça ralentit.",
				"Demain, il pleuvra à Brèchemoulin. Je le sais : les corbeaux me l'ont dit.",
			},
			sur = "Anselme m'a recueilli quand je n'avais rien. Il me donne des tisanes qui puent et un toit qui ne fuit pas. Bon marché.",
			apres = "J'ai couru toute la nuit avec des nouvelles. Personne ne voulait les entendre. Elles étaient pourtant bonnes.",
		},
		en = {
			nom = "Pip the Messenger",
			signe = "Spiky red hair, a red beret askew, legs that never stop, a satchel too big.",
			detail = "He knows all the news before it's born. He waits for the end to tell it, because the middle bores him.",
			dit = {
				"A letter for you! No, for your neighbour. But I'll read it, I'm quick.",
				"I run because when I walk, I think. And thinking slows you down.",
				"Tomorrow it will rain in Brèchemoulin. I know: the crows told me.",
			},
			sur = "Anselme took me in when I had nothing. He gives me foul teas and a roof that doesn't leak. A good bargain.",
			apres = "I ran all night with news. Nobody wanted to hear it. It was good news, though.",
		},
	},
	corentin = {
		fr = {
			nom = "Maître Corentin",
			signe = "Cheveux châtains soignés, veste grise, petites lunettes, un livre sous le bras qu'il n'ouvre jamais devant les enfants.",
			detail = "Il connaît les noms de tous ses élèves et le goûter de chacun. Il ne sait toujours pas lequel a caché la craie.",
			dit = {
				"Une lettre, c'est une porte. Deux, c'est une maison. Trois, c'est un mot.",
				"Vous voulez un livre ? J'en ai. Ils sont gentils : ils attendent.",
				"Un élève qui pose une question vaut mieux que dix qui répondent.",
			},
			sur = "Odile dit que l'école est le meilleur toit du village. Je lui réponds que sans elle, aucun toit ne tient.",
			apres = "Les enfants m'ont demandé ce soir pourquoi le ciel a craqué. J'ai dit : « Je ne sais pas. » C'était la première fois.",
		},
		en = {
			nom = "Master Corentin",
			signe = "Neat chestnut hair, a grey jacket, small spectacles, a book under his arm he never opens before the children.",
			detail = "He knows every pupil's name and each one's snack. He still doesn't know who hid the chalk.",
			dit = {
				"A letter is a door. Two are a house. Three are a word.",
				"Want a book? I have some. They're kind: they wait.",
				"A pupil who asks a question is worth ten who answer.",
			},
			sur = "Odile says the school is the village's best roof. I tell her without her no roof would hold.",
			apres = "The children asked me tonight why the sky cracked. I said: 'I don't know.' It was the first time.",
		},
	},
	barnabe = {
		fr = {
			nom = "Colporteur Barnabé",
			signe = "Rond, barbe fournie, chapeau cabossé couvert de badges, un sac à dos qui tinte à chaque pas.",
			detail = "Il vend de tout, sauf ce qu'on lui demande. Il dit que c'est le secret du métier : on ne vend jamais ce que quelqu'un veut, mais ce qu'il ne savait pas vouloir.",
			dit = {
				"Un ruban ? Deux sous. Un ruban avec une histoire ? Trois.",
				"Je viens de loin. Plus loin que vous ne le croyez, et moins que je ne le dis.",
				"Rien n'est cher quand on ne le paie qu'une fois.",
			},
			sur = "Orian chante ce que je vends. Lui, il fait pleurer. Moi, je fais acheter. Nous sommes frères de métier.",
			apres = "J'ai cherché mon prix toute la nuit. Rien ne se vendait. Alors j'ai donné. Je crois que c'était le bon prix.",
		},
		en = {
			nom = "Pedlar Barnabé",
			signe = "Round, a full beard, a battered hat covered in badges, a backpack that jingles with each step.",
			detail = "He sells everything except what you ask for. He says it's the trade's secret: you never sell what someone wants, but what they didn't know they wanted.",
			dit = {
				"A ribbon? Two pennies. A ribbon with a story? Three.",
				"I come from far. Farther than you think, and less than I say.",
				"Nothing is dear when you pay it only once.",
			},
			sur = "Orian sings what I sell. He makes people cry. I make them buy. We're brothers of the trade.",
			apres = "I looked for my price all night. Nothing would sell. So I gave. I think it was the right price.",
		},
	},
	armelle = {
		fr = {
			nom = "Veuve Armelle",
			signe = "Toute petite, chignon blanc comme du lait, robe noire, un tablier rouge qu'elle porte depuis cinquante ans.",
			detail = "Elle met deux bols sur la table, chaque soir. Elle en range un avant de s'asseoir, sans rien dire.",
			dit = {
				"Les prunes sont mûres. Prends-en. Elles ne sont pas pour les oiseaux.",
				"J'ai tout vu pousser ici. Les arbres, les enfants, les silences.",
				"Reste un peu. Je n'ai pas de conversation, mais j'ai de la chaleur.",
			},
			sur = "Fulbert vient s'asseoir sous mon prunier. Il ne dit rien. Moi non plus. C'est notre façon de nous aimer, à nos âges.",
			apres = "J'ai mis un seul bol, ce soir. Puis un autre. Puis j'ai rangé le premier. Je ne sais plus comment faire.",
		},
		en = {
			nom = "Widow Armelle",
			signe = "Tiny, a bun white as milk, a black dress, a red apron she has worn for fifty years.",
			detail = "She puts two bowls on the table every evening. She puts one away before sitting, saying nothing.",
			dit = {
				"The plums are ripe. Take some. They're not for the birds.",
				"I watched everything grow here. Trees, children, silences.",
				"Stay a while. I have no conversation, but I have warmth.",
			},
			sur = "Fulbert comes to sit under my plum tree. He says nothing. Neither do I. It's our way of loving at our age.",
			apres = "I set one bowl tonight. Then another. Then put the first away. I no longer know how.",
		},
	},
	fulbert = {
		fr = {
			nom = "Vieux soldat Fulbert",
			signe = "Épaules carrées, longue barbe grise, un vieux manteau vert au col usé, une jambe raide.",
			detail = "Il rabote le même morceau de bois depuis un an dans l'atelier d'Aldéric. Il dit que c'est une lance en devenir. Aldéric dit que c'est un cure-dent.",
			dit = {
				"On m'a appris à obéir, puis à me taire. Je préfère le second, c'est plus calme.",
				"La marche, c'est comme la guerre : on avance jusqu'à ce que ça s'arrête.",
				"Je n'aime plus les récits. Les vrais ne se racontent pas.",
			},
			sur = "Aldéric me laisse raboter son bois. Il fait comme si je lui rendais service. C'est faux. C'est gentil.",
			apres = "J'ai senti quelque chose de familier, ce soir. Pas le danger. Le moment d'avant. Je ne dirai pas plus.",
		},
		en = {
			nom = "Old Soldier Fulbert",
			signe = "Square shoulders, a long grey beard, an old green coat with a worn collar, a stiff leg.",
			detail = "He has planed the same piece of wood for a year in Aldéric's workshop. He says it's a spear in the making. Aldéric says it's a toothpick.",
			dit = {
				"I was taught to obey, then to keep quiet. I prefer the second, it's calmer.",
				"Marching is like war: you advance until it stops.",
				"I don't like stories any more. The true ones aren't told.",
			},
			sur = "Aldéric lets me plane his wood. He acts as if I'm doing him a favour. It's false. It's kind.",
			apres = "I felt something familiar tonight. Not danger. The moment before. I'll say no more.",
		},
	},
	solenn = {
		fr = {
			nom = "Sage-femme Solenn",
			signe = "Tresse brune lourde, robe blanche cassée, un tablier plein de poches, des mains très calmes.",
			detail = "Elle a mis au monde la moitié du village. Elle connaît le premier cri de chacun. Elle dit qu'on ne le perd jamais, qu'il change seulement de ton.",
			dit = {
				"Respire. La plupart des choses se règlent en respirant. Les autres, en attendant.",
				"Je ne soigne pas : j'accompagne. Le corps sait. Moi, je tiens la lampe.",
				"Boire de l'eau tiède, dormir, parler. Trois remèdes. Le quatrième, c'est se laisser aimer.",
			},
			sur = "Odile m'a appris que le plus dur n'est pas de naître, c'est de rester. Je lui donne raison à chaque saison.",
			apres = "J'ai bandé des mains toute la nuit. Elles brillaient sous le linge. Je n'ai pas de mot pour ça. Je n'en ai pas cherché.",
		},
		en = {
			nom = "Midwife Solenn",
			signe = "A heavy brown plait, an off-white dress, an apron full of pockets, very calm hands.",
			detail = "She brought half the village into the world. She knows everyone's first cry. She says you never lose it, it only changes pitch.",
			dit = {
				"Breathe. Most things settle with breathing. The rest, with waiting.",
				"I don't heal: I accompany. The body knows. I hold the lamp.",
				"Drink warm water, sleep, talk. Three remedies. The fourth is letting yourself be loved.",
			},
			sur = "Odile taught me the hardest part isn't being born, it's staying. I agree every season.",
			apres = "I bandaged hands all night. They glowed under the linen. I have no word for it. I didn't look for one.",
		},
	},
	basile = {
		fr = {
			nom = "Tanneur Basile",
			signe = "Crâne rasé, moustache noire, tablier raide de cuir, des mains sombres, une odeur qui arrive avant lui.",
			detail = "On l'évite à cause de l'odeur. Il habite au bout du village et laisse sa porte ouverte : il dit que ça aère, et que les gens passent.",
			dit = {
				"Oui, ça sent. Le cuir, c'est comme le passé : ça tient, mais ça sent.",
				"Une bonne peau demande du temps. Une mauvaise aussi, mais on s'en rend compte plus tard.",
				"Tu peux entrer. Personne ne s'est jamais évanoui. Presque personne.",
			},
			sur = "Sylvain vient parfois s'asseoir chez moi quand il a trop pêché de silence. Il dit que l'odeur l'aide à penser.",
			apres = "Tout le monde est passé devant ma porte, cette nuit. Personne ne s'est bouché le nez. Je ne sais pas si c'est bon signe.",
		},
		en = {
			nom = "Tanner Basile",
			signe = "Shaved head, black moustache, a stiff leather apron, dark hands, a smell that arrives before he does.",
			detail = "People avoid him because of the smell. He lives at the village's end and leaves his door open: he says it airs, and people pass.",
			dit = {
				"Yes, it smells. Leather is like the past: it holds, but it smells.",
				"A good hide takes time. A bad one too, but you notice later.",
				"You can come in. Nobody ever fainted. Hardly anybody.",
			},
			sur = "Sylvain sometimes sits at my place when he's caught too much silence. He says the smell helps him think.",
			apres = "Everyone passed my door tonight. Nobody held their nose. I don't know if that's a good sign.",
		},
	},
	etienne = {
		fr = {
			nom = "Puisatier Étienne",
			signe = "Trapu, barbe blanche fournie, vieux chapeau de feutre, des mains larges comme des pelles.",
			detail = "Il a creusé dix-sept puits au village. Il connaît l'eau mieux qu'il ne se connaît. Il dit qu'elle a beaucoup d'humour, en dessous.",
			dit = {
				"L'eau ne se cache pas. Elle attend qu'on la cherche avec le bon cœur.",
				"Un puits, c'est un trou qui rend service. On devrait tous être des trous.",
				"Écoute. Là, sous nos pieds. Tu entends ? C'est la rivière qui pense.",
			},
			sur = "Mon fils Lambert parle à ses bœufs comme à des êtres chers. Il tient ça de sa mère. Moi, je parle à l'eau.",
			apres = "J'ai senti l'eau trembler dans les puits cette nuit. Tous les dix-sept. Je les ai comptés en dormant.",
		},
		en = {
			nom = "Well-digger Étienne",
			signe = "Stocky, a full white beard, an old felt hat, hands broad as spades.",
			detail = "He dug seventeen wells in the village. He knows water better than himself. He says it has a lot of humour, down below.",
			dit = {
				"Water doesn't hide. It waits to be sought with the right heart.",
				"A well is a hole that does a favour. We should all be holes.",
				"Listen. There, under our feet. You hear? It's the river thinking.",
			},
			sur = "My son Lambert talks to his oxen as to loved ones. He gets that from his mother. I talk to water.",
			apres = "I felt the water shake in the wells last night. All seventeen. I counted them in my sleep.",
		},
	},
} :: { [string]: { fr: Voix, en: Voix } }

-- Textes à plat par langue : hab_<cle>_nom, _signe, _detail, _dit1.._dit3, _sur, _apres.
local function flatten(lang: string): { [string]: string }
	local out: { [string]: string } = {}
	for cle, voix in Habitants.voix do
		local v = (voix :: any)[lang] :: Voix
		local prefix = "hab_" .. cle .. "_"
		out[prefix .. "nom"] = v.nom
		out[prefix .. "signe"] = v.signe
		out[prefix .. "detail"] = v.detail
		for i, line in v.dit do
			out[prefix .. "dit" .. i] = line
		end
		out[prefix .. "sur"] = v.sur
		out[prefix .. "apres"] = v.apres
	end
	return out
end

Habitants.fr = flatten("fr")
Habitants.en = flatten("en")

return Habitants
