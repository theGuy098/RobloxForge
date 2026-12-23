--!strict
-- Arbres de dialogue des PNJ clés (données) : dix personnages réels de NpcData (chef de la guilde,
-- forgeron, marchands, gardes, donneurs de quête principale). Logique dans shared/logic/DialogueTree.lua.
--
-- Conditions (texte) : "level>=N", "quest:<id>=none|active|done", "reputation:<ville>>=<rang>",
-- "hasItem:<objet>" ou "hasItem:<objet>>=N", "flag:<nom>".
-- Effets : giveXp, giveItem, setFlag, reputation, startQuest, openShop (voir DialogueTree.lua).
-- Chaque arbre a au moins deux embranchements aux conséquences distinctes ; les identifiants sont
-- vérifiés par tests/DialogueTrees.spec.lua.

-- Formes des données (mêmes champs que DialogueTree.lua, sans l'importer : un module de données ne charge pas
-- de logique). Les réponses ne déclarent que les champs qui les concernent (« ? » = facultatif). Les effets
-- restent typés « any » : leur forme est vérifiée à l'exécution par DialogueTree.validate (tests/DialogueTrees.spec.lua).
type Choice = { text: string, next: string?, requires: { string }?, effects: { any }? }
type Node = { id: string, speaker: string, text: string, choices: { Choice }, onEnter: { any }? }
type Tree = { npcId: string, start: string, nodes: { [string]: Node } }

-- Clé : identifiant du PNJ dans NpcData. Le nœud « start » est toujours le point d'entrée.
local trees: { [string]: Tree } = {
	-- Chef de la guilde du port : donne la quête « Le port d'Anse-aux-Mouettes ».
	anse_aux_mouettes_maitre_guilde = {
		npcId = "anse_aux_mouettes_maitre_guilde",
		start = "start",
		nodes = {
			start = {
				id = "start",
				speaker = "Maître Halvard",
				text = "La guilde reconnaît ceux qui reviennent. Qu'est-ce qui t'amène à la porte ?",
				choices = {
					{ text = "Je cherche une occupation.", next = "occupation" },
					{ text = "Parle-moi de la guilde.", next = "guilde" },
					{
						text = "Je suis allé jusqu'à la cité de forge.",
						next = "forge",
						requires = { "quest:prologue_route=done" },
					},
					{ text = "Rien de précis, je regarde." },
				},
			},
			occupation = {
				id = "occupation",
				speaker = "Maître Halvard",
				text = "Le forgeron Dagur, près du poste de forge, manque d'aide. Va le trouver, il t'expliquera.",
				choices = {
					{
						text = "Je prends la mission.",
						next = "mission",
						effects = { { kind = "startQuest", quest = "prologue_port" } },
						requires = { "quest:prologue_port=none" },
					},
					{ text = "Et la guilde, elle paie ?", next = "guilde" },
					{ text = "Plus tard." },
				},
			},
			mission = {
				id = "mission",
				speaker = "Maître Halvard",
				text = "Bien. Reviens me voir quand tu auras parlé à Dagur. La guilde se souvient de ceux qui tiennent parole.",
				choices = {
					{
						text = "Merci, Maître.",
						effects = {
							{ kind = "reputation", city = "anse_aux_mouettes", amount = 5 },
						},
					},
					{ text = "Je reviens bientôt." },
				},
			},
			guilde = {
				id = "guilde",
				speaker = "Maître Halvard",
				text = "La guilde des Veilleurs du port accueille qui sait tenir un outil. Nous rendons service avant de vendre.",
				choices = {
					{ text = "Et les ressources ?", next = "ressources" },
					{ text = "Je reviendrai." },
				},
			},
			ressources = {
				id = "ressources",
				speaker = "Maître Halvard",
				text = "Quand tu rapportes une juste part de ce que tu trouves, la guilde te le rend en matériel.",
				choices = {
					{
						text = "Donne-moi ce qu'il faut pour coudre.",
						effects = { { kind = "giveItem", item = "fil_lin", count = 1 } },
					},
					{ text = "Merci, Maître." },
				},
			},
			forge = {
				id = "forge",
				speaker = "Maître Halvard",
				text = "Brèchemoulin t'a accueilli. La route ne fait pas de cadeau, tu l'as pourtant prise. La guilde a ta place.",
				onEnter = { { kind = "reputation", city = "anse_aux_mouettes", amount = 15 } },
				choices = {
					{ text = "Quel est le prochain pas ?", next = "prochain" },
					{ text = "Au revoir." },
				},
			},
			prochain = {
				id = "prochain",
				speaker = "Maître Halvard",
				text = "Les gens de la forge parlent de la garde. Les routes du nord ont besoin de bras, et d'yeux.",
				choices = {
					{
						text = "Merci, j'ai compris.",
						effects = { { kind = "setFlag", flag = "indice_garde_brechemoulin" } },
					},
				},
			},
		},
	},

	-- Forgeron du port : donne la quête « La route de Brèchemoulin ».
	anse_aux_mouettes_forgeron = {
		npcId = "anse_aux_mouettes_forgeron",
		start = "start",
		nodes = {
			start = {
				id = "start",
				speaker = "Forgeron Dagur",
				text = "Le poste de forge est juste là. Tu cherches du travail, ou tu viens voir le métal ?",
				choices = {
					{ text = "Qu'est-ce que tu forges ?", next = "forge" },
					{
						text = "Halvard m'envoie vers toi.",
						next = "envoi",
						requires = { "quest:prologue_port=active" },
					},
					{
						text = "Donne-moi une route vers le nord.",
						next = "route",
						effects = { { kind = "startQuest", quest = "prologue_route" } },
						requires = { "quest:prologue_route=none" },
					},
					{ text = "Au revoir." },
				},
			},
			forge = {
				id = "forge",
				speaker = "Forgeron Dagur",
				text = "De l'acier de la côte : clous, lames, ferrures. Tout ce qui tient sur un bateau passe par ici.",
				choices = {
					{ text = "Je peux t'apporter du fer ?", next = "fer" },
					{ text = "Merci pour l'accueil." },
				},
			},
			fer = {
				id = "fer",
				speaker = "Forgeron Dagur",
				text = "Apporte-moi du fer brut, six morceaux, et je te dirai quoi en tirer. La fonte se fait à la forge de la ville.",
				choices = {
					{
						text = "Je vais en chercher.",
						effects = { { kind = "setFlag", flag = "cherche_fer_brut" } },
					},
					{ text = "Tu as un conseil ?", next = "conseil" },
				},
			},
			conseil = {
				id = "conseil",
				speaker = "Forgeron Dagur",
				text = "Le fer de la côte est mou. Celui des Rives tient mieux à la lame. Ne le fonds jamais trop chaud.",
				choices = {
					{ text = "Merci, Dagur.", effects = { { kind = "giveXp", amount = 20 } } },
				},
			},
			envoi = {
				id = "envoi",
				speaker = "Forgeron Dagur",
				text = "Halvard t'envoie ? Alors tu as déjà ta place. Prends ce pain de la côte, la route est longue.",
				choices = {
					{
						text = "Merci, je m'en souviendrai.",
						effects = { { kind = "giveItem", item = "pain_cuit", count = 1 } },
					},
				},
			},
			route = {
				id = "route",
				speaker = "Forgeron Dagur",
				text = "La route part vers le nord, dans le sable humide. Brèchemoulin t'attend, avec ses fonderies.",
				choices = {
					{
						text = "Je pars tout de suite.",
						effects = {
							{ kind = "reputation", city = "anse_aux_mouettes", amount = 5 },
						},
					},
					{ text = "Et après ?", next = "apres" },
				},
			},
			apres = {
				id = "apres",
				speaker = "Forgeron Dagur",
				text = "Une fois en ville, cherche le veilleur Hadrien. Le guet a toujours besoin de bras, et ça paie.",
				choices = {
					{
						text = "Entendu, Dagur.",
						effects = { { kind = "setFlag", flag = "indice_sergent_ulric" } },
					},
				},
			},
		},
	},

	-- Marchand du port : ouvre l'étal (boutique) et propose la route du nord.
	anse_aux_mouettes_marchand = {
		npcId = "anse_aux_mouettes_marchand",
		start = "start",
		nodes = {
			start = {
				id = "start",
				speaker = "Marchand Lisk",
				text = "Cordes, fioles, et du pain frais du port. Dis-moi ce qu'il te faut.",
				choices = {
					{ text = "Montre-moi tes marchandises.", next = "etal" },
					{ text = "Tu achètes ce que je ramasse ?", next = "rachat" },
					{ text = "Tu connais la route du nord ?", next = "route" },
					{ text = "Quand peut-on acheter ?", next = "horaires" },
					{ text = "Au revoir." },
				},
			},
			etal = {
				id = "etal",
				speaker = "Marchand Lisk",
				text = "Voilà l'étal. Regarde à ton aise, les prix sont affichés sur la planche.",
				choices = {
					{
						text = "Ouvrir l'étal.",
						effects = { { kind = "openShop", npc = "anse_aux_mouettes_marchand" } },
					},
					{ text = "Plus tard." },
				},
			},
			rachat = {
				id = "rachat",
				speaker = "Marchand Lisk",
				text = "Tout ce qui sort de la mer m'intéresse. Ton butin vaut davantage quand il est propre et entier.",
				choices = {
					{
						text = "Et si je viens souvent ?",
						next = "fidele",
					},
					{ text = "Compris." },
				},
			},
			fidele = {
				id = "fidele",
				speaker = "Marchand Lisk",
				text = "Les habitués du port ont une remise, et parfois des offres que les autres ne voient pas.",
				choices = {
					{
						text = "Je reviendrai souvent.",
						effects = {
							{ kind = "reputation", city = "anse_aux_mouettes", amount = 5 },
						},
					},
				},
			},
			route = {
				id = "route",
				speaker = "Marchand Lisk",
				text = "La route du nord passe par Brèchemoulin. Prends de quoi boire, la poussière est mauvaise.",
				choices = {
					{
						text = "Donne-m'en une, s'il te plaît.",
						effects = { { kind = "giveItem", item = "potion_soin", count = 1 } },
					},
					{ text = "Non, merci." },
				},
			},
			horaires = {
				id = "horaires",
				speaker = "Marchand Lisk",
				text = "Le jour, tout l'étal est ouvert. La nuit, seuls l'aubergiste et les gardes servent encore.",
				choices = {
					{ text = "Je reviendrai le matin." },
				},
			},
		},
	},

	-- Sergent de la garde de Brèchemoulin : donne « Le fer de la garde » et « Des lingots pour la garde ».
	brechemoulin_donneur = {
		npcId = "brechemoulin_donneur",
		start = "start",
		nodes = {
			start = {
				id = "start",
				speaker = "Sergent Ulric",
				text = "Les Veilleurs manquent de bras. Tu en as deux, ça tombe bien. Que veux-tu savoir ?",
				choices = {
					{ text = "Quel travail pour la garde ?", next = "travail" },
					{ text = "Qu'est-ce que la garde protège ?", next = "protection" },
					{
						text = "Une mission, sergent ?",
						next = "mission",
						requires = { "quest:prologue_route=done" },
					},
					{
						text = "Le fer est livré, et les lingots ?",
						next = "lingots",
						requires = { "quest:prologue_fer=done" },
					},
					{ text = "Au revoir." },
				},
			},
			travail = {
				id = "travail",
				speaker = "Sergent Ulric",
				text = "La garde tient les routes et les ponts. Chaque recrue sait manier une lame et un marteau.",
				choices = {
					{ text = "Je veux m'engager.", next = "mission" },
					{ text = "Je repasserai." },
				},
			},
			protection = {
				id = "protection",
				speaker = "Sergent Ulric",
				text = "Les Veilleurs gardent les Champs de Sel contre les brigands et les bêtes des Grèves. Sans nous, les moulins s'arrêtent.",
				choices = {
					{
						text = "Une bonne cause, sergent.",
						effects = { { kind = "reputation", city = "brechemoulin", amount = 10 } },
					},
					{ text = "Où sont les brigands ?", next = "brigands" },
				},
			},
			brigands = {
				id = "brigands",
				speaker = "Sergent Ulric",
				text = "Au nord, sur les routes de la cité. Les gens d'ici reconnaissent leur bande à la fumée des feux de camp.",
				choices = {
					{
						text = "Je vais y faire un tour.",
						effects = { { kind = "setFlag", flag = "indice_brigands_nord" } },
					},
				},
			},
			mission = {
				id = "mission",
				speaker = "Sergent Ulric",
				text = "Rapporte-moi du fer brut, six morceaux. Les recrues attendent. Va sur les filons et reviens vite.",
				choices = {
					{
						text = "C'est noté, je pars.",
						effects = { { kind = "startQuest", quest = "prologue_fer" } },
						requires = { "quest:prologue_fer=none" },
					},
					{
						text = "J'ai les six morceaux.",
						next = "remise",
						requires = { "hasItem:fer_brut>=6", "quest:prologue_fer=active" },
					},
					{ text = "Pas tout de suite." },
				},
			},
			remise = {
				id = "remise",
				speaker = "Sergent Ulric",
				text = "Parfait ! La garde n'oublie pas les siens. Ta part est déjà notée au registre des Veilleurs.",
				choices = {
					{
						text = "Merci, sergent.",
						effects = {
							{ kind = "giveXp", amount = 50 },
							{ kind = "reputation", city = "brechemoulin", amount = 10 },
						},
					},
				},
			},
			lingots = {
				id = "lingots",
				speaker = "Sergent Ulric",
				text = "Le fer ne tient pas à la bataille. Il faut le fondre : deux lingots à la fonderie, puis les Grèves de Mareval.",
				choices = {
					{
						text = "Compris, sergent.",
						effects = { { kind = "setFlag", flag = "lingots_demandes" } },
					},
				},
			},
		},
	},

	-- Colporteur de Brèchemoulin : boutique et rachat, il connaît le marché des lingots.
	brechemoulin_marchand = {
		npcId = "brechemoulin_marchand",
		start = "start",
		nodes = {
			start = {
				id = "start",
				speaker = "Colporteur Brenn",
				text = "Potions, pain, et je rachète ce que tu ramasses. Que te faut-il ?",
				choices = {
					{ text = "Montre-moi tes potions.", next = "etal" },
					{ text = "Tu rachètes quoi, exactement ?", next = "rachat" },
					{ text = "Quelles nouvelles en ville ?", next = "nouvelles" },
					{ text = "Au revoir." },
				},
			},
			etal = {
				id = "etal",
				speaker = "Colporteur Brenn",
				text = "Voilà l'étal : potions, pain, et deux ou trois curiosités que personne ne m'achète.",
				choices = {
					{
						text = "Ouvrir l'étal.",
						effects = { { kind = "openShop", npc = "brechemoulin_marchand" } },
					},
					{ text = "Plus tard." },
				},
			},
			rachat = {
				id = "rachat",
				speaker = "Colporteur Brenn",
				text = "Fer brut, fil de lin, peaux. Tout ce qui est propre et entier. Je paie en écus, pas en promesses.",
				choices = {
					{
						text = "Et le fer pour la garde ?",
						next = "fer",
						requires = { "quest:prologue_fer=active" },
					},
					{ text = "Je note." },
				},
			},
			fer = {
				id = "fer",
				speaker = "Colporteur Brenn",
				text = "Le sergent Ulric en prend beaucoup. Si tu en as trop, je te le paie correctement, et la garde n'en pâtit pas.",
				choices = {
					{
						text = "Entendu, je te le garde en tête.",
						effects = { { kind = "reputation", city = "brechemoulin", amount = 5 } },
					},
					{ text = "Et les gros lingots ?", next = "lingots" },
				},
			},
			lingots = {
				id = "lingots",
				speaker = "Colporteur Brenn",
				text = "Les lingots partent à la Halle d'Auréval. Je n'en ai pas assez pour les acheter, mais je connais les acheteurs.",
				choices = {
					{
						text = "Merci pour l'adresse.",
						effects = { { kind = "setFlag", flag = "indice_halle_aureval" } },
					},
				},
			},
			nouvelles = {
				id = "nouvelles",
				speaker = "Colporteur Brenn",
				text = "On dit que la cave du moulin respire la nuit. Les anciens n'y descendent plus. Moi, je vends des bougies.",
				choices = {
					{
						text = "Un pain pour la route, merci.",
						effects = { { kind = "giveItem", item = "pain_cuit", count = 1 } },
					},
					{ text = "Intéressant." },
				},
			},
		},
	},

	-- Chasseuse de Hautépine : donne « Les Sillons de sel ».
	hautepine_donneur = {
		npcId = "hautepine_donneur",
		start = "start",
		nodes = {
			start = {
				id = "start",
				speaker = "Chasseuse Rédan",
				text = "J'ai plus de pistes que de chasseurs. Une te tente ?",
				choices = {
					{ text = "Quelles pistes ?", next = "pistes" },
					{ text = "Des traces, à la lisière ?", next = "lisiere" },
					{ text = "Des conseils pour la Sylve ?", next = "conseil" },
					{
						text = "Je cherche à rejoindre les Sillons.",
						next = "sillons",
						requires = { "quest:prologue_sylve=done" },
					},
					{ text = "Pas aujourd'hui." },
				},
			},
			pistes = {
				id = "pistes",
				speaker = "Chasseuse Rédan",
				text = "Des loups gris près du chemin, un ours brumeux vers la lisière. Chaque bête paie sa peau à la hutte.",
				choices = {
					{ text = "Lequel est le plus dangereux ?", next = "danger" },
					{
						text = "Je reviens quand je suis prêt.",
						effects = { { kind = "reputation", city = "hautepine", amount = 5 } },
					},
				},
			},
			danger = {
				id = "danger",
				speaker = "Chasseuse Rédan",
				text = "L'ours brumeux. Il charge en ligne droite, mais il fait du bruit avant. Écoute avant de bouger.",
				choices = {
					{
						text = "Merci, je ferai attention.",
						effects = { { kind = "setFlag", flag = "indice_ours_brumeux" } },
					},
				},
			},
			lisiere = {
				id = "lisiere",
				speaker = "Chasseuse Rédan",
				text = "Des traces fraîches ont paru à la lisière. Un chasseur seul ne doit pas y aller.",
				choices = {
					{
						text = "Je vais observer de loin.",
						effects = { { kind = "setFlag", flag = "lisiere_observee" } },
					},
					{ text = "Je reste à l'abri." },
				},
			},
			conseil = {
				id = "conseil",
				speaker = "Chasseuse Rédan",
				text = "Dans la Sylve, marche sur les racines, pas sur la mousse. La mousse cache les fosses.",
				choices = {
					{ text = "Bon à savoir.", effects = { { kind = "giveXp", amount = 40 } } },
				},
			},
			sillons = {
				id = "sillons",
				speaker = "Chasseuse Rédan",
				text = "Les Sillons de sel sont plus durs que la lisière. Abats-en dix et reviens : la route vers le lac en dépend.",
				choices = {
					{
						text = "Je m'en occupe.",
						effects = { { kind = "startQuest", quest = "prologue_sillons" } },
						requires = { "quest:prologue_sillons=none" },
					},
					{ text = "Je reviendrai plus tard." },
				},
			},
		},
	},

	-- Haut Enclumier d'Auréval : forgeron de la capitale, cible de la dernière quête du prologue.
	aureval_donneur = {
		npcId = "aureval_donneur",
		start = "start",
		nodes = {
			start = {
				id = "start",
				speaker = "Haut Enclumier Garrick Sol",
				text = "La capitale a toujours une commande en retard. Tu veux la prendre, ou tu passes ton chemin ?",
				choices = {
					{ text = "Quelle commande ?", next = "commande" },
					{ text = "Auréval manque de lingots ?", next = "lingots" },
					{ text = "Des pièces d'armure de garde ?", next = "armure" },
					{
						text = "La Grande Archiviste m'envoie.",
						next = "accueil",
						requires = { "quest:prologue_aureval=active" },
					},
					{ text = "Au revoir." },
				},
			},
			accueil = {
				id = "accueil",
				speaker = "Haut Enclumier Garrick Sol",
				text = "Verane m'a parlé de toi. Tu as traversé le plateau, c'est rare. L'Enclume te doit un accueil.",
				choices = {
					{
						text = "Merci, Haut Enclumier.",
						effects = {
							{ kind = "reputation", city = "aureval", amount = 15 },
						},
					},
				},
			},
			commande = {
				id = "commande",
				speaker = "Haut Enclumier Garrick Sol",
				text = "Une armure de garde pour les Halles. Le client veut des lingots purs, pas du fer mélangé. Tu vois la différence ?",
				choices = {
					{
						text = "Je vois ce qu'il faut.",
						effects = { { kind = "giveXp", amount = 60 } },
					},
					{ text = "Et si je te ramène du fer ?", next = "lingots" },
				},
			},
			lingots = {
				id = "lingots",
				speaker = "Haut Enclumier Garrick Sol",
				text = "Du fer de Brèchemoulin, fondu deux fois, c'est une bonne base. Apporte-moi ce que tu as, je jugerai.",
				choices = {
					{
						text = "Je reviens avec du fer.",
						effects = { { kind = "setFlag", flag = "fer_pour_garrick" } },
					},
					{
						text = "Je te montre mes lingots.",
						next = "remise",
						requires = { "hasItem:lingot_fer>=2" },
					},
				},
			},
			remise = {
				id = "remise",
				speaker = "Haut Enclumier Garrick Sol",
				text = "Deux lingots bien purs. Garde-les pour l'instant : je veux voir ta qualité avant de payer.",
				choices = {
					{
						text = "Merci, je reviendrai.",
						effects = { { kind = "reputation", city = "aureval", amount = 20 } },
					},
				},
			},
			armure = {
				id = "armure",
				speaker = "Haut Enclumier Garrick Sol",
				text = "Les armures de garde se portent lourd. Pour une pièce qui tient, passe aux Halles et vois le Maître.",
				choices = {
					{
						text = "Où sont les Halles ?",
						effects = { { kind = "setFlag", flag = "indice_halles_aureval" } },
					},
				},
			},
		},
	},

	-- Maître des Halles d'Auréval : boutique, et offres réservées aux habitués honorés.
	aureval_marchand = {
		npcId = "aureval_marchand",
		start = "start",
		nodes = {
			start = {
				id = "start",
				speaker = "Maître des Halles Paolo Reis",
				text = "Les Halles ont tout. Moi, j'ai le meilleur. Que puis-je te montrer ?",
				choices = {
					{ text = "Montre-moi tes offres.", next = "offres" },
					{ text = "Tu fais des remises ?", next = "remises" },
					{
						text = "Tu as des offres réservées ?",
						next = "exclusif",
						requires = { "reputation:aureval>=honore" },
					},
					{ text = "Un voleur a été vu aux Halles ?", next = "vol" },
					{ text = "Au revoir." },
				},
			},
			offres = {
				id = "offres",
				speaker = "Maître des Halles Paolo Reis",
				text = "Potions de soin, pains, ragoûts. Les grandes fioles sont à l'étage, sous clé.",
				choices = {
					{
						text = "Ouvrir l'étal.",
						effects = { { kind = "openShop", npc = "aureval_marchand" } },
					},
					{ text = "Et les grandes fioles ?", next = "fioles" },
				},
			},
			fioles = {
				id = "fioles",
				speaker = "Maître des Halles Paolo Reis",
				text = "Les grandes fioles se méritent. Ta réputation dans la cité décide de ce qu'on te montre.",
				choices = {
					{
						text = "Je reviendrai.",
						effects = { { kind = "reputation", city = "aureval", amount = 5 } },
					},
				},
			},
			exclusif = {
				id = "exclusif",
				speaker = "Maître des Halles Paolo Reis",
				text = "Pour les clients honorés : élixirs de vie, panacées et banquets. Ta place est gardée à l'étage.",
				choices = {
					{
						text = "Ouvrir l'étal.",
						effects = { { kind = "openShop", npc = "aureval_marchand" } },
					},
					{ text = "Plus tard." },
				},
			},
			remises = {
				id = "remises",
				speaker = "Maître des Halles Paolo Reis",
				text = "Une remise par rang de réputation : ceux qui reviennent souvent paient moins cher, jusqu'à douze pour cent.",
				choices = {
					{
						text = "Je m'en souviendrai.",
						effects = { { kind = "setFlag", flag = "remises_aureval_connues" } },
					},
				},
			},
			vol = {
				id = "vol",
				speaker = "Maître des Halles Paolo Reis",
				text = "Oui, un voleur de bourse. La garde l'a attrapé, mais il a menti. Si tu le croises, préviens-moi.",
				choices = {
					{
						text = "Je le guetterai.",
						effects = {
							{ kind = "reputation", city = "aureval", amount = 5 },
						},
					},
				},
			},
		},
	},

	-- Batelière du Relais du Lac : donne « Le lac et la route du plateau ».
	relais_du_lac_donneur = {
		npcId = "relais_du_lac_donneur",
		start = "start",
		nodes = {
			start = {
				id = "start",
				speaker = "Batelière Isaure",
				text = "Les gens d'ici ont toujours quelque chose à faire porter. Que veux-tu savoir ?",
				choices = {
					{ text = "Quoi à porter ?", next = "courrier" },
					{ text = "Le lac, il est profond ?", next = "profondeur" },
					{
						text = "Je veux aller jusqu'à Auréval.",
						next = "lac",
						requires = { "quest:prologue_sillons=done" },
					},
					{ text = "Au revoir." },
				},
			},
			courrier = {
				id = "courrier",
				speaker = "Batelière Isaure",
				text = "Des lettres pour Cantelame et une caisse pour Auréval. La barge part quand tout est à bord.",
				choices = {
					{
						text = "Je porte la caisse.",
						effects = { { kind = "giveItem", item = "fer_brut", count = 2 } },
					},
					{
						text = "Je porte les lettres.",
						effects = { { kind = "reputation", city = "relais_du_lac", amount = 10 } },
					},
				},
			},
			profondeur = {
				id = "profondeur",
				speaker = "Batelière Isaure",
				text = "Par temps clair, on distingue au fond une couronne de pierre. Personne n'a plongé jusque-là.",
				choices = {
					{ text = "Une couronne ?", next = "couronne" },
					{
						text = "Intriguant.",
						effects = { { kind = "setFlag", flag = "couronne_du_lac" } },
					},
				},
			},
			couronne = {
				id = "couronne",
				speaker = "Batelière Isaure",
				text = "Certains disent qu'elle est gravée des Trois Sceaux. D'autres, que c'est l'entrée de la capitale.",
				choices = {
					{
						text = "Merci pour l'histoire.",
						effects = { { kind = "giveXp", amount = 30 } },
					},
				},
			},
			lac = {
				id = "lac",
				speaker = "Batelière Isaure",
				text = "Après le lac, les ruines commencent, puis la capitale. Tu veux qu'on te porte jusqu'au plateau ?",
				choices = {
					{
						text = "Oui, donne-moi la route.",
						effects = { { kind = "startQuest", quest = "prologue_lac" } },
						requires = { "quest:prologue_lac=none" },
					},
					{ text = "Comment rejoindre le quai ?", next = "barge" },
				},
			},
			barge = {
				id = "barge",
				speaker = "Batelière Isaure",
				text = "Le rameur Teodor attend au quai. Il ne part pas sans destination, alors dis-lui où tu vas.",
				choices = {
					{
						text = "Je pars avec lui.",
						effects = { { kind = "reputation", city = "relais_du_lac", amount = 5 } },
					},
				},
			},
		},
	},

	-- Maréchale de Vigile-sur-Neige : garde de la garnison, préviens des chants sous la glace.
	vigile_sur_neige_donneur = {
		npcId = "vigile_sur_neige_donneur",
		start = "start",
		nodes = {
			start = {
				id = "start",
				speaker = "Maréchale Thessa",
				text = "Soldat ou non, ici chacun prend son tour. Que veux-tu savoir ?",
				choices = {
					{ text = "Quel est ton tour, maréchale ?", next = "tour" },
					{ text = "Il fait froid, non ?", next = "froid" },
					{
						text = "Tu as fait confiance à mes pas, maréchale.",
						next = "confiance",
						requires = { "reputation:vigile_sur_neige>=connu" },
					},
					{ text = "Au revoir." },
				},
			},
			tour = {
				id = "tour",
				speaker = "Maréchale Thessa",
				text = "Une nuit sur deux, on tient les remparts. Les sentinelles entendent chanter sous la glace.",
				choices = {
					{ text = "Et la nuit, qui garde les portes ?", next = "nuit" },
					{ text = "Qu'est-ce qui chante sous la glace ?", next = "chant" },
					{
						text = "Je prendrai mon tour.",
						effects = {
							{ kind = "reputation", city = "vigile_sur_neige", amount = 10 },
						},
					},
				},
			},
			chant = {
				id = "chant",
				speaker = "Maréchale Thessa",
				text = "Personne ne le sait. Certains y voient la Couronne Blanche, d'autres le vent. Reste loin des crevasses.",
				choices = {
					{
						text = "Je ferai attention.",
						effects = { { kind = "setFlag", flag = "chant_sous_glace" } },
					},
				},
			},
			nuit = {
				id = "nuit",
				speaker = "Maréchale Thessa",
				text = "Les portes ferment à la nuit. Les gardes restent, et le cantinier aussi : la garnison a toujours besoin de chaud.",
				choices = {
					{ text = "Bien noté, maréchale." },
				},
			},
			froid = {
				id = "froid",
				speaker = "Maréchale Thessa",
				text = "Approche du brasero. La guérisseuse Lunne a du bouillon pour ceux qui ont les lèvres bleues.",
				choices = {
					{ text = "Je passe la voir.", effects = { { kind = "giveXp", amount = 25 } } },
					{ text = "Ça va, merci." },
				},
			},
			confiance = {
				id = "confiance",
				speaker = "Maréchale Thessa",
				text = "Tu as déjà fait tes preuves ici. La garnison te doit une ration, et je te la rends avec plaisir.",
				choices = {
					{
						text = "Merci, maréchale.",
						effects = {
							{ kind = "giveItem", item = "ragout", count = 1 },
						},
					},
				},
			},
		},
	},
}

local DialogueTrees = {
	trees = trees,
}

return DialogueTrees
