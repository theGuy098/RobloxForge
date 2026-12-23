--!strict
-- Conversations du prologue au Val d'Aube (quêtes c0_01 à c0_04). Format : logic/StoryDialogue. Voix : Voix.lua.
-- Règles : 160 caractères au plus par réplique ; aucun accord en genre avec le joueur ; rien ici ne dit ce que
-- les personnages cachent, seulement qu'ils se taisent.

return {
	-- c0_01 -------------------------------------------------------------------------------------------------
	c0_01_reveil = {
		id = "c0_01_reveil",
		who = "haldren",
		lines = {
			{ fr = "Bouge les doigts. Bien. Encore.", en = "Move your fingers. Good. Again." },
			{
				who = "recit",
				fr = "Sous le lin, au creux de ta paume, quelque chose luit. Pas comme une braise. Comme un œil qui s'ouvre.",
				en = "Under the linen, in the hollow of your palm, something glows. Not like an ember. Like an eye opening.",
				choices = {
					{ fr = "Qu'est-ce que c'est ?", en = "What is it?", next = "quoi" },
					{ fr = "Vous avez déjà vu ça ?", en = "Have you seen this before?", next = "deja" },
					{ fr = "Ça ne fait pas mal.", en = "It doesn't hurt.", next = "mal" },
				},
			},
			{
				id = "quoi",
				fr = "De l'or. Ou pas. Garde-la bandée.",
				en = "Gold. Or not. Keep it wrapped.",
				next = "suite",
			},
			{
				id = "deja",
				fr = "J'ai vu beaucoup de brûlures.",
				en = "I've seen a lot of burns.",
				next = "gants",
			},
			{
				id = "gants",
				who = "recit",
				fr = "Il n'a pas répondu. Il remet son gant de cuir, qu'il porte même au coin du feu.",
				en = "That was not an answer. He pulls his leather glove back on. He wears it even by the fire.",
				next = "suite",
			},
			{
				id = "mal",
				fr = "Non. Pas tout de suite.",
				en = "No. Not at first.",
				next = "suite",
			},
			{
				id = "suite",
				fr = "Dehors, tout est cassé. Ils ont besoin de bras. Va.",
				en = "Everything's broken out there. They need hands. Go.",
			},
		},
	},
	c0_01_four = {
		id = "c0_01_four",
		who = "mahaut",
		lines = {
			{
				fr = "Oh, merci ! De l'or plein mon four, et pas moyen d'acheter un œuf avec : ça fond quand on souffle dessus.",
				en = "Bless you! An oven full of gold and I can't buy an egg with it: it melts when you breathe on it.",
			},
			{
				fr = "Toi, c'est la croûte bien brune, presque brûlée. Depuis toujours. Je n'oublie jamais le pain de quelqu'un.",
				en = "You're a dark crust, nearly burnt. Always have been. I never forget a person's bread.",
				choices = {
					{ fr = "Votre main aussi ?", en = "Your hand too?", next = "main" },
					{ fr = "Et Haldren, c'est lequel ?", en = "And Haldren? Which bread?", next = "haldren" },
				},
			},
			{
				id = "main",
				fr = "La gauche. Elle brille quand je pétris. Pratique à quatre heures du matin ! Bon. Un peu effrayant aussi.",
				en = "The left one. It shines when I knead. Handy at four in the morning! Well. A little scary, too.",
				next = "fin",
			},
			{
				id = "haldren",
				fr = "Le pain de seigle, coupé en deux. Il a longtemps pris deux parts. Il n'en prend plus qu'une.",
				en = "Rye, cut in half. For years he took both halves. Now he only takes the one.",
				next = "fin",
			},
			{
				id = "fin",
				fr = "Allez, file, j'ai cinquante ventres à remplir et plus une porte à ce four !",
				en = "Off you go, I've fifty bellies to fill and an oven with no door!",
			},
		},
	},
	c0_01_chien = {
		id = "c0_01_chien",
		who = "firmin",
		lines = {
			{
				who = "recit",
				fr = "Un museau gris sort de sous l'estrade, puis le reste du chien, puis un ruban de lanterne dans sa gueule.",
				en = "A grey muzzle comes out from under the stage, then the rest of the dog, then a lantern ribbon in its teeth.",
			},
			{
				fr = "Miette ! Là, là… Merci. Merci beaucoup. Nous avons eu très peur, tous les deux. Surtout moi.",
				en = "Crumb! There, there… Thank you. Thank you so much. We were very frightened, the pair of us. Mostly me.",
			},
			{
				fr = "C'est le ruban de ma femme, qu'elle a dans la gueule. Nous le lâchons chaque année. Cette fois, il est revenu.",
				en = "That's my wife's ribbon she's holding. We let it go every year. This time, it came back.",
				choices = {
					{
						fr = "Vous allez le garder ?",
						en = "Will you keep it?",
						next = "garder",
					},
					{
						fr = "On peut le relâcher ce soir.",
						en = "We could let it go again tonight.",
						next = "lacher",
					},
				},
			},
			{
				id = "garder",
				fr = "Une nuit, je crois. Une seule. Après, nous le rendrons au ciel. C'est l'usage, n'est-ce pas ?",
				en = "One night, I think. Just one. Then we'll give it back to the sky. That's how it's done, isn't it?",
				next = false,
			},
			{
				id = "lacher",
				fr = "Oui… Oui, vous avez raison. Mais pas ce soir. Demain. Demain, nous serons prêts.",
				en = "Yes… Yes, you're right. Only not tonight. Tomorrow. We'll be ready tomorrow.",
			},
		},
	},
	c0_01_nils = {
		id = "c0_01_nils",
		who = "nils",
		lines = {
			{
				fr = "Trente et un ! Trente et une mains qui brillent, j'ai fait toutes les portes. Tu fais voir la tienne ? Tu fais voir ?",
				en = "Thirty-one! Thirty-one shiny hands, I knocked on every door. Show me yours? Go on, show me?",
			},
			{
				who = "recit",
				fr = "Il ouvre la main. Sa marque est toute petite, bien au centre. Près de la tienne, les deux s'éclairent un peu.",
				en = "He opens his hand. His mark is tiny, right in the middle. Close to yours, they both glow a little.",
				choices = {
					{
						fr = "Ta jambe, ça va ?",
						en = "How's your leg?",
						next = "jambe",
					},
					{
						fr = "Tu as compté Haldren ?",
						en = "Did you count Haldren?",
						next = "haldren",
					},
				},
			},
			{
				id = "jambe",
				fr = "Elle est bleue. Mais bleu foncé ! Tu m'as sorti de là, alors maintenant je te suis. C'est la règle. Je viens de l'inventer.",
				en = "It's blue. Like, dark blue! You got me out, so now I follow you around. That's the rule. I just made it up.",
				next = "fin",
			},
			{
				id = "haldren",
				fr = "Il a pas voulu enlever son gant. J'ai mis un point d'interrogation. Ça compte pour un demi, tu crois ?",
				en = "He wouldn't take his glove off. I put a question mark. Does that count as half, you think?",
				next = "fin",
			},
			{
				id = "fin",
				fr = "La Doyenne veut te voir. Elle a dit « tout de suite ». Elle dit toujours « tout de suite ».",
				en = "The Elder wants you. She said “right now”. She always says “right now”.",
			},
		},
	},
	c0_01_odile = {
		id = "c0_01_odile",
		who = "odile",
		lines = {
			{
				fr = "Assieds-toi. Non ? Alors reste debout, mais mange. On ne sauve pas un village le ventre vide.",
				en = "Sit down. No? Then stand, but eat. Nobody ever saved a village on an empty stomach.",
			},
			{
				fr = "Onze maisons sans toit, trente et une mains en or, et ce géant sur notre colline. Mais personne de mort. Personne.",
				en = "Eleven roofs gone, thirty-one golden hands, and that giant on our hill. But nobody dead. Not one.",
				choices = {
					{
						fr = "Le ciel, qu'est-ce que c'était ?",
						en = "The sky. What was that?",
						next = "ciel",
					},
					{
						fr = "Par quoi on commence ?",
						en = "Where do we start?",
						next = "travail",
					},
				},
			},
			{
				id = "ciel",
				fr = "Une assiette se casse, on ramasse d'abord, on accuse après. C'est ce que disait ma mère.",
				en = "When a plate breaks, you sweep first and blame later. That's what my mother used to say.",
			},
			{
				id = "travail",
				fr = "On commence par du fer. Il nous faut des clous, des outils. Et sur la colline, il y en a une montagne.",
				en = "We start with iron. We need nails, we need tools. And there's a mountain of it lying on that hill.",
			},
			{
				fr = "Va voir Haldren. Il dira non. Puis il prendra son marteau.",
				en = "Go and see Haldren. He'll say no. Then he'll pick up his hammer.",
				on = { { kind = "giveItem", item = "pain_cuit", count = 2 } },
			},
		},
	},

	-- c0_02 -------------------------------------------------------------------------------------------------
	c0_02_avant = {
		id = "c0_02_avant",
		who = "haldren",
		lines = {
			{
				fr = "Non.",
				en = "No.",
				choices = {
					{ fr = "La Doyenne a dit…", en = "The Elder said…" },
					{ fr = "(Poser le métal sur l'établi)", en = "(Put the metal on the bench)" },
				},
			},
			{
				who = "recit",
				fr = "Il retourne un éclat entre ses doigts. Le métal est tiède. Il le repose très vite.",
				en = "He turns a shard over in his fingers. The metal is warm. He puts it down very quickly.",
			},
			{
				fr = "Drôle de fer. Il servira. Tu vas forger.",
				en = "Strange iron. It'll do. You're forging it.",
				choices = {
					{ fr = "Moi ?", en = "Me?", next = "moi" },
					{ fr = "Je n'ai jamais fait ça.", en = "I've never done this.", next = "jamais" },
				},
			},
			{
				id = "moi",
				fr = "Je ne vois personne d'autre.",
				en = "I don't see anyone else.",
				next = "gestes",
			},
			{
				id = "jamais",
				fr = "Moi non plus, au début.",
				en = "Neither had I, once.",
				next = "gestes",
			},
			{
				id = "gestes",
				fr = "Choisis. Chauffe. Frappe. Puis l'eau. L'eau de la source, froide.",
				en = "Choose. Heat. Strike. Then water. Spring water, cold.",
				on = { { kind = "giveItem", item = "fer_brut", count = 4 } },
			},
			{
				fr = "C'est le premier feu. Il pardonne beaucoup.",
				en = "That's the first fire. It forgives a lot.",
			},
		},
	},
	c0_02_nom = {
		id = "c0_02_nom",
		who = "haldren",
		lines = {
			{
				who = "recit",
				fr = "Il pose ta lame à plat sur un doigt. Elle penche. Il la repose. Il a presque souri.",
				en = "He balances your blade on one finger. It tips. He sets it down. He very nearly smiled.",
			},
			{ fr = "Elle est tordue. Elle est à toi.", en = "It's crooked. It's yours." },
			{
				fr = "Une lame sans nom se perd.",
				en = "A blade with no name gets lost.",
				choices = {
					{
						fr = "Dernière Lueur",
						en = "Last Glow",
						effects = {
							{ kind = "nameWeapon", name = { fr = "Dernière Lueur", en = "Last Glow" } },
						},
					},
					{
						fr = "Petit Matin",
						en = "Daybreak",
						effects = {
							{ kind = "nameWeapon", name = { fr = "Petit Matin", en = "Daybreak" } },
						},
					},
					{
						fr = "Même Pas Peur",
						en = "Not Scared",
						effects = {
							{ kind = "nameWeapon", name = { fr = "Même Pas Peur", en = "Not Scared" } },
						},
					},
					{
						fr = "La Tordue",
						en = "Old Crooked",
						effects = {
							{ kind = "nameWeapon", name = { fr = "La Tordue", en = "Old Crooked" } },
						},
					},
					{ fr = "Je lui ai déjà donné un nom.", en = "I've already named it." },
				},
			},
			{
				fr = "Bien. Maintenant, tu en prends soin.",
				en = "Good. Now you look after it.",
				on = { { kind = "setFlag", flag = "feu_eau" } },
			},
			{
				who = "recit",
				fr = "Tout en haut d'une étagère, hors de portée, une petite tasse d'enfant. Une couture d'or la traverse. Il suit ton regard.",
				en = "High on a shelf, out of reach, a small child's cup. A seam of gold runs through it. He sees you looking.",
			},
			{ fr = "Odile t'attend. Va manger.", en = "Odile's waiting. Go eat." },
		},
	},

	-- c0_03 -------------------------------------------------------------------------------------------------
	c0_03_odile = {
		id = "c0_03_odile",
		who = "odile",
		lines = {
			{
				fr = "Voilà des bras ! Tout le monde répare, personne n'a mangé. On va arranger ça : le pain d'abord, les murs après.",
				en = "There you are, hands! Everyone's mending, no one's eaten. We'll fix that: bread first, walls later.",
			},
			{
				fr = "Deux poireaux, un navet, une pincée de sel. Mon potager est là, derrière. Il a perdu la barrière, pas le moral.",
				en = "Two leeks, one turnip, a pinch of salt. My garden's just there. It lost its fence, not its spirits.",
				choices = {
					{ fr = "Une soupe pour tout le village ?", en = "One soup for the whole village?" },
					{ fr = "J'y vais.", en = "On my way.", next = false },
				},
			},
			{
				fr = "Chacun en apporte une. On verse tout dans la même marmite. C'est comme ça qu'elle est bonne.",
				en = "Everyone brings one. It all goes in the same pot. That's why it's good.",
			},
		},
	},
	c0_03_table = {
		id = "c0_03_table",
		who = "odile",
		lines = {
			{
				who = "recit",
				fr = "La table fait toute la place. On se serre. Quelqu'un te passe une cuillère sans demander qui tu es.",
				en = "The table runs the whole length of the square. People shift up. Someone hands you a spoon and doesn't ask who you are.",
			},
			{
				who = "nils",
				fr = "Quarante-sept bols. Et il y a un bol en trop. Il est à qui ? Doyenne, il est à qui, celui-là ?",
				en = "Forty-seven bowls. And there's one extra. Whose is it? Elder, whose is that one?",
			},
			{
				fr = "À qui aura faim. Mange, Nils.",
				en = "Whoever turns up hungry. Eat, Nils.",
			},
			{
				who = "firmin",
				fr = "Nous mettions toujours un bol de plus, nous aussi. Miette en a bien profité. Merci. C'est très bon. Merci.",
				en = "We always set an extra bowl too. Crumb did very well out of it. Thank you. It's very good. Thank you.",
			},
			{
				who = "mahaut",
				fr = "Haldren mange debout, là-bas, dos à la cloche. Douze ans que je l'invite à s'asseoir. Il viendra. Un jour, il viendra.",
				en = "There's Haldren, eating on his feet with his back to the bell. Twelve years I've asked him to sit. He'll come. One day.",
				choices = {
					{ fr = "Pourquoi dos à la cloche ?", en = "Why his back to the bell?", next = "cloche" },
					{ fr = "(Lui porter un bol)", en = "(Take him a bowl)", next = "bol" },
					{ fr = "(Reprendre de la soupe)", en = "(Have more soup)", next = "fin" },
				},
			},
			{
				id = "cloche",
				who = "recit",
				fr = "Mahaut cherche ses mots. La Doyenne pose la main sur son bras et lui ressert de la soupe.",
				en = "Mahaut looks for the words. The Elder lays a hand on her arm and refills her bowl.",
				next = "fin",
			},
			{
				id = "bol",
				who = "haldren",
				fr = "Trop de sel. Merci.",
				en = "Too much salt. Thank you.",
				on = { { kind = "friendship", npc = "val_daube_forgeron", amount = 1 } },
				next = "fin",
			},
			{
				id = "fin",
				who = "recit",
				fr = "La nuit tombe. Personne n'allume de lanterne, ce soir. Mais personne ne rentre non plus.",
				en = "Night falls. Nobody lights a lantern tonight. But nobody goes home, either.",
			},
		},
	},

	-- c0_04 -------------------------------------------------------------------------------------------------
	c0_04_odile = {
		id = "c0_04_odile",
		who = "odile",
		lines = {
			{
				fr = "Huit toits refaits cette nuit. Il en reste trois, et il va pleuvoir : mon genou l'a dit.",
				en = "Eight roofs done overnight. Three to go, and rain on the way: my knee says so.",
			},
			{
				fr = "Du bois, de la pierre, ou tes deux mains. On donne ce qu'on a. On ne regarde pas qui donne quoi.",
				en = "Wood, stone, or your own two hands. You give what you've got. Nobody keeps score.",
				choices = {
					{ fr = "Et si je n'ai rien ?", en = "What if I've got nothing?" },
					{ fr = "Je commence par lequel ?", en = "Which one first?", next = "ordre" },
				},
			},
			{
				fr = "Alors tu tiens l'échelle. Celui qui tient l'échelle, personne ne le chante, et sans lui, tout le monde tombe.",
				en = "Then you hold the ladder. No one sings about whoever holds the ladder, and without them, everyone falls.",
				next = false,
			},
			{
				id = "ordre",
				fr = "Firmin ne demandera rien. Commence par ceux qui ne demandent rien.",
				en = "Firmin won't ask for help. Start with the ones who don't ask.",
			},
		},
	},
	c0_04_soir = {
		id = "c0_04_soir",
		who = "odile",
		lines = {
			{
				who = "recit",
				fr = "Les premières gouttes tombent. Trois fenêtres s'éclairent, l'une après l'autre.",
				en = "The first drops fall. Three windows light up, one after another.",
			},
			{
				fr = "Voilà. Hier c'était un trou, ce soir c'est une maison. On ne fera jamais mieux que ça, tu sais.",
				en = "There. Yesterday it was a hole, tonight it's a home. That's as good as it ever gets, you know.",
			},
			{
				when = { "flag:lanterne=famille" },
				fr = "J'ai vu ton ruban, l'autre soir. La famille. On garde une chaise, et un jour on s'assoit dessus. C'est permis.",
				en = "I saw your ribbon the other night. Family. You keep their chair, and one day you sit in it. That's allowed.",
			},
			{
				when = { "flag:lanterne=ami" },
				fr = "J'ai vu ton ruban, l'autre soir. Un ami. Ceux-là, personne ne pense à nous demander comment on va, après.",
				en = "I saw your ribbon the other night. A friend. Nobody ever thinks to ask how you are, after a friend.",
			},
			{
				when = { "flag:lanterne=animal" },
				fr = "J'ai vu ton ruban, l'autre soir. Celui qui dit que ce n'était qu'une bête, envoie-le-moi. J'ai un rouleau à pâte.",
				en = "I saw your ribbon the other night. Anyone tells you it was only an animal, send them to me. I own a rolling pin.",
			},
			{
				when = { "flag:lanterne=personne" },
				fr = "J'ai vu ton ruban, l'autre soir. Quelqu'un qu'on n'a pas encore perdu. Alors qu'est-ce que tu fais là ? Va lui dire.",
				en = "I saw your ribbon the other night. Someone you haven't lost yet. Then what are you doing here? Go and tell them.",
			},
			{
				fr = "Nell part à l'aube pour Brèchemoulin. La route n'est plus sûre. Elle dira que si.",
				en = "Nell leaves for Brèchemoulin at dawn. The road isn't safe any more. She'll tell you it is.",
			},
		},
	},
}
