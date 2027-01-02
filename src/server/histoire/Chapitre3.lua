--!nonstrict
-- Chapitre 3 : « Ceux qu'on n'a pas enterrés » (Basses-Fanges, Croquevase, niveaux 41 à 55).
-- La question : garde-t-on ses morts pour eux, ou pour soi ?
-- SECRET D'AUTEUR : ce chapitre reste côté serveur. Il est assemblé par Chapitre2Recit, et ses textes partent
-- déjà traduits au joueur, scène par scène : rien n'en est lisible d'avance dans shared/ ou client/.
-- Ce que le joueur apprend : un prénom que disent les morts, et que la brûlure des Apaisés ressemble à une autre.
-- Ce qu'il ne doit pas savoir : qui était ce prénom. Aucun texte ne le dit.
-- Positions : repère de la nouvelle carte (docs/refonte/donnees/carte_orrevane.json), jamais vues en place.

-- Atelier d'écriture : mêmes formes que Chapitre1 (voir shared/data/histoire/Ecriture).
local Chapitre3 = {}

Chapitre3.chapter = {
	id = "c3",
	title = { "Ceux qu'on n'a pas enterrés", "The Ones We Never Buried" },
}

local quests: { any } = {
	{
		id = "c3_01",
		title = { "La gorge", "The Gorge" },
		level = 41,
		chasse = "chasse_cote",
		objectives = {
			{
				type = "reach",
				target = "pas_des_roseaux",
				label = { "Gagner le Pas des Roseaux", "Reach Reed Pass" },
			},
			{
				type = "interact",
				target = "borne_des_roseaux",
				scene = "c3_borne",
				label = { "Lire la borne du col", "Read the marker stone" },
			},
			{
				type = "escort",
				target = "sentier_des_roseaux",
				path = { "planches_1", "planches_2", "planches_3", "planches_4", "planches_5" },
				label = { "Suivre le sentier à pied", "Follow the footpath" },
			},
		},
		reward = { xp = 6000, ecus = 280 },
	},
	{
		id = "c3_02",
		title = { "La ville dans la souche", "The Town in the Stump" },
		level = 42,
		chasse = "chasse_cote",
		objectives = {
			{
				type = "reach",
				target = "souche_noyee",
				label = { "Entrer à Croquevase", "Enter Croquevase" },
			},
			{
				type = "talk",
				target = "croquevase_habitant",
				scene = "c3_corvane",
				label = { "Se présenter à Mère Corvane", "Introduce yourself to Mother Corvane" },
			},
			{
				type = "interact",
				target = "ecorce_des_noms",
				scene = "c3_ecorce",
				label = { "Poser la main sur l'écorce", "Lay your hand on the bark" },
			},
		},
		reward = { xp = 13000, ecus = 300 },
	},
	{
		id = "c3_03",
		title = { "Le feu de vase", "The Mud Fire" },
		level = 44,
		chasse = "chasse_cote",
		objectives = {
			{
				type = "talk",
				target = "croquevase_donneur",
				scene = "c3_ysme",
				label = { "Demander le quatrième feu à Ysmé", "Ask Ysmé for the fourth fire" },
			},
			{
				type = "craft",
				target = "potion_soin",
				-- Aucun établi à Croquevase : le bain se prépare au feu d'Ysmé (`etabli_croquevase` jamais prêt). Le jour où
				-- la souche a son établi, ce remplaçant disparaît.
				lien = "etabli_croquevase",
				standIn = { type = "interact", target = "bain_d_ysme" },
				label = { "Préparer un bain de soin", "Brew a healing draught" },
			},
			{
				type = "interact",
				target = "chaudron_d_ysme",
				scene = "c3_masque",
				label = { "Tremper le masque dans la vase", "Dip the mask in the mud" },
			},
		},
		reward = { xp = 14000, ecus = 320 },
	},
	{
		id = "c3_04",
		title = { "Des noms sur l'eau", "Names on the Water" },
		level = 46,
		chasse = "chasse_cote",
		objectives = {
			{
				type = "talk",
				target = "croquevase_habitant",
				scene = "c3_lanternes",
				label = { "Prendre les lanternes chez Corvane", "Take the lanterns from Corvane" },
			},
			{
				type = "interact",
				target = "lanterne_des_eaux_1",
				path = { "lanterne_des_eaux_1", "lanterne_des_eaux_2", "lanterne_des_eaux_3" },
				label = { "Poser les lanternes sur le marais", "Set the lanterns on the marsh" },
			},
			{
				type = "interact",
				target = "eau_des_noms",
				scene = "c3_noms",
				label = { "Écouter l'eau", "Listen to the water" },
			},
		},
		reward = { xp = 15600, ecus = 340 },
	},
	{
		id = "c3_05",
		title = { "Le prix d'un secret", "The Price of a Secret" },
		level = 48,
		chasse = "chasse_cote",
		objectives = {
			{
				type = "talk",
				target = "aureval_personne",
				scene = "c3_personne",
				label = { "Trouver « Personne » en Ville Basse", 'Find "Nobody" in the Low Town' },
			},
			{
				type = "interact",
				target = "lanterne_oubliee",
				scene = "c3_lanterne_oubliee",
				label = { "Voir la lanterne oubliée", "See the forgotten lantern" },
			},
		},
		reward = { xp = 16200, ecus = 360 },
	},
	{
		id = "c3_06",
		title = { "Le Marais des Noyés", "The Marsh of the Drowned" },
		level = 50,
		chasse = "chasse_cote",
		objectives = {
			{
				type = "reach",
				target = "marais_des_noyes",
				label = { "Gagner le Marais des Noyés", "Reach the Marsh of the Drowned" },
			},
			{
				type = "dungeon",
				target = "marais_des_noyes",
				standIn = {
					type = "kill",
					target = "*",
					count = 14,
					-- Sans repaires dans les Fanges : on passe les gués à pied.
					chasse = "chasse_cote",
					standIn = {
						type = "interact",
						target = "gue_1",
						path = { "gue_1", "gue_2", "gue_3" },
					},
				},
				label = { "Traverser le marais", "Make your way through the marsh" },
			},
			{
				type = "interact",
				target = "barque_de_la_mere",
				scene = "c3_mere",
				label = { "Approcher la barque", "Go to the boat" },
			},
		},
		reward = { xp = 17300, ecus = 420 },
	},
	{
		id = "c3_07",
		title = { "Prêter l'oreille", "Lending an Ear" },
		level = 52,
		chasse = "chasse_cote",
		objectives = {
			{
				type = "reach",
				target = "sanctuaire_des_murmurants",
				label = { "Trouver le sanctuaire caché", "Find the hidden shrine" },
			},
			{
				type = "rest",
				target = "seuil_des_murmurants",
				label = { "Attendre la nuit sur le seuil", "Wait on the step for night" },
			},
			{
				type = "choose",
				target = "oreille",
				scene = "c3_oreille",
				at = "bol_des_murmures",
				label = { "Répondre aux Murmurants", "Give the Murmurers your answer" },
			},
		},
		reward = { xp = 19100, ecus = 380 },
	},
	{
		id = "c3_08",
		title = { "La même brûlure", "The Same Burn" },
		level = 54,
		chasse = "chasse_cote",
		objectives = {
			{
				type = "talk",
				target = "hautepine_revenu",
				scene = "c3_aubin",
				when = { "flag:cachette=dite" },
				label = { "Revoir Aubin à Hautépine", "See Aubin again in Hautépine" },
			},
			{
				type = "talk",
				target = "port_de_mareval_gardien",
				scene = "c3_ronan",
				when = { "flag:cachette=tue" },
				label = { "Revoir Ronan à Mareval", "See Ronan again in Mareval" },
			},
			{
				type = "talk",
				target = "val_daube_forgeron",
				scene = "c3_haldren",
				label = { "Montrer cette brûlure à Haldren", "Tell Haldren about the burn" },
			},
			{
				type = "interact",
				target = "etagere_de_la_forge",
				scene = "c3_tasse",
				label = { "Regarder l'étagère du haut", "Look at the top shelf" },
			},
		},
		reward = { xp = 10000, ecus = 400 },
	},
} :: any -- (le vérificateur de types se perd dans ces grandes tables ; les tests les contrôlent)

local scenes: { [string]: any } = {
	c3_borne = {
		at = "borne_des_roseaux",
		who = "toi",
		lines = {
			a = {
				fr = "La grande route est noyée sous les roseaux. Il faudra bien des bras pour la rouvrir.",
				en = "The main road lies drowned under the reeds. It will take many hands to open it again.",
				next = "b",
			},
			b = {
				fr = "Un sentier de planches file à côté. Sur la borne, à la craie : « Marche sans t'arrêter. L'eau retient. »",
				en = 'A plank path runs alongside. Chalked on the stone: "Keep walking. The water holds on."',
				choices = { { fr = "Prendre les planches.", en = "Take the planks." } },
			},
		},
	},
	c3_corvane = {
		at = "croquevase_habitant",
		who = "corvane",
		lines = {
			a = {
				fr = "Entre. Ne me dis pas ton nom, je l'oublierais. Ici on garde les noms des morts, c'est déjà beaucoup.",
				en = "Come in. Don't tell me your name, I'd forget it. We keep the names of the dead here. That's plenty.",
				choices = {
					{
						fr = "Vous ne me regardez pas.",
						en = "You're not looking at me.",
						next = "b",
					},
					{ fr = "Quelle est cette ville ?", en = "What is this town?", next = "c" },
				},
			},
			b = {
				fr = "Je regarde la boue sur tes bottes. Elle dit d'où tu viens. Les visages mentent mieux que les bottes.",
				en = "I look at the mud on your boots. It says where you've been. Faces lie better than boots.",
				next = "d",
			},
			c = {
				fr = "Un arbre mort qui refuse de tomber. On vit dedans. Personne ne l'a enterré, lui non plus.",
				en = "A dead tree that won't fall down. We live inside it. Nobody buried it either.",
				next = "d",
			},
			d = {
				fr = "Si tu restes, mets la main sur l'écorce. C'est la coutume. Ensuite va voir Ysmé, elle tousse moins.",
				en = "If you're staying, lay your hand on the bark. It's the custom. Then see Ysmé, she coughs less.",
			},
		},
	},
	c3_ecorce = {
		at = "ecorce_des_noms",
		who = "toi",
		lines = {
			a = {
				fr = "L'écorce est couverte de noms gravés. Certains très vieux, d'autres encore clairs.",
				en = "The bark is covered in carved names. Some very old, some still pale and fresh.",
				choices = { { fr = "Poser la main.", en = "Lay your hand on it.", next = "b" } },
			},
			b = {
				fr = "Ta marque tiédit. Un instant, on dirait que tous les noms attendent qu'on les appelle.",
				en = "Your mark grows warm. For a moment, every name seems to be waiting to be called.",
			},
		},
	},
	c3_ysme = {
		at = "croquevase_donneur",
		who = "ysme",
		lines = {
			a = {
				fr = "Un livret de compagnon ! Trois feux déjà. Le quatrième, c'est la vase noire. Elle pue et elle pardonne.",
				en = "A journeyman's book! Three fires already. The fourth is black mud. It stinks, and it forgives.",
				choices = { { fr = "Elle pardonne ?", en = "It forgives?", next = "b" } },
			},
			b = {
				fr = "Le métal refroidit lentement. Une erreur a le temps de se rattraper. Mais d'abord, tes poumons.",
				en = "Metal cools slowly in it. A mistake has time to put itself right. But first, your lungs.",
				next = "c",
			},
			c = {
				fr = "La nuit, les vapeurs montent. Voici des herbes : fais-en un bain, et on y trempera un masque.",
				en = "At night the vapours rise. Here are herbs: brew them into a bath, and we'll soak a mask in it.",
				effects = {
					{ kind = "giveItem", item = "herbe_pale", count = 6, claim = "herbes" },
				},
			},
		},
	},
	c3_masque = {
		at = "chaudron_d_ysme",
		who = "ysme",
		lines = {
			a = {
				fr = "Verse ton bain. Plonge le masque. Compte jusqu'à vingt, sans tricher, et respire par le nez.",
				en = "Pour in your draught. Sink the mask. Count to twenty, no cheating, and breathe through your nose.",
				choices = { { fr = "Compter.", en = "Count.", next = "b" } },
			},
			b = {
				fr = "... Dix-neuf, vingt. Voilà. Quatrième feu. C'est de la haute alchimie, ne le dis pas trop fort.",
				en = "... Nineteen, twenty. There. Fourth fire. That's high alchemy, so don't say it too loud.",
				next = "c",
			},
			c = {
				fr = "Qu'est-ce que je disais ? Ah. Le masque. Garde-le. Et reviens me dire ton nom, je l'ai perdu.",
				en = "What was I saying? Oh. The mask. Keep it. And come back and tell me your name, I've lost it.",
			},
		},
	},
	c3_lanternes = {
		at = "croquevase_habitant",
		who = "corvane",
		lines = {
			a = {
				fr = "Le marais a pris des gens sans rendre les corps. Pas de tombe. Alors on leur pose des lumières.",
				en = "The marsh took people and never gave the bodies back. No graves. So we set lights out for them.",
				choices = {
					{ fr = "Pour qu'ils partent ?", en = "So they'll move on?", next = "b" },
				},
			},
			b = {
				fr = "Pour qu'ils se taisent. Ou pour qu'on les entende encore. Chacun a son idée. Moi, je n'ai plus la mienne.",
				en = "So they'll hush. Or so we can still hear them. Everyone has a view. I no longer have mine.",
				next = "c",
			},
			c = {
				fr = "Trois lanternes. Pose-les l'une après l'autre, puis écoute. Ne réponds pas.",
				en = "Three lanterns. Set them down one after another, then listen. Don't answer.",
				effects = { { kind = "reputation", city = "croquevase", amount = 30 } },
			},
		},
	},
	c3_noms = {
		at = "eau_des_noms",
		who = "morts",
		lines = {
			a = {
				who = "toi",
				fr = "Les trois lumières tournent. L'eau se ride sans vent. Des voix montent, basses, très nombreuses.",
				en = "The three lights drift in a circle. The water ripples with no wind. Low voices rise, a great many.",
				next = "b",
			},
			b = {
				fr = "Ysaline. ... Ysaline. ... Tu as vu Ysaline ?",
				en = "Ysaline. ... Ysaline. ... Have you seen Ysaline?",
				next = "v",
			},
			v = {
				who = "voix",
				fr = "Ne les écoute pas. Les morts ne savent pas ce qu'ils veulent.",
				en = "Don't listen to them. The dead don't know what they want.",
				choices = {
					{ fr = "Qui est Ysaline ?", en = "Who is Ysaline?", next = "c" },
					{
						fr = "Reculer, sans répondre.",
						en = "Step back without answering.",
						next = "d",
					},
				},
			},
			c = {
				who = "toi",
				fr = "Les voix se taisent toutes ensemble. Les lanternes s'éteignent. Personne ne te répond.",
				en = "The voices all fall silent at once. The lanterns go out. No one answers you.",
			},
			d = {
				who = "toi",
				fr = "Tu recules. Les voix continuent, doucement, le même prénom, jusqu'à ce que tu sois loin.",
				en = "You step back. The voices carry on, softly, the same name, until you're far away.",
			},
		},
	},
	c3_personne = {
		at = "aureval_personne",
		who = "personne",
		lines = {
			a = {
				fr = "Tu cherches un prénom. Ici on vend ça. Le premier renseignement se paie avec un des tiens.",
				en = "You're after a name. We sell that sort of thing. The first answer costs one of yours.",
				choices = {
					{
						fr = "Je dors mal depuis la Fêlure.",
						en = "I sleep badly since the sky split.",
						next = "b",
					},
					{
						fr = "J'ai peur de ma propre main.",
						en = "I'm afraid of my own hand.",
						next = "b",
					},
					{
						fr = "Vous n'aurez rien de moi.",
						en = "You'll get nothing from me.",
						next = "c",
					},
				},
			},
			b = {
				fr = "Payé. Il y a douze ans, on a commandé une lanterne à ce nom. Personne n'est venu la chercher.",
				en = "Paid. Twelve years ago someone ordered a lantern with that name on it. Nobody came to collect it.",
				next = "d",
			},
			c = {
				fr = "Ça aussi, c'est un renseignement. Tiens, à crédit : une lanterne à ce nom attend depuis douze ans.",
				en = "That's an answer too. Here, on credit: a lantern with that name has been waiting twelve years.",
				next = "d",
			},
			d = {
				fr = "Autre chose, gratuit. Des gens qui écoutent les morts voudraient travailler avec toi. Ils sont patients.",
				en = "Something else, free. Some people who listen to the dead would like to work with you. They're patient.",
			},
		},
	},
	c3_lanterne_oubliee = {
		at = "lanterne_oubliee",
		who = "toi",
		lines = {
			a = {
				fr = "Au fond d'une échoppe fermée, une lanterne de fête sous la poussière. Le papier est peint avec soin.",
				en = "At the back of a shuttered shop, a festival lantern under dust. Its paper is carefully painted.",
				choices = { { fr = "Lire l'étiquette.", en = "Read the label.", next = "b" } },
			},
			b = {
				fr = "« Ysaline. À retirer avant la Fête. » Le prix est payé. Personne n'est jamais revenu.",
				en = '"Ysaline. To be collected before the Festival." Paid in full. No one ever came back.',
			},
		},
	},
	c3_mere = {
		at = "barque_de_la_mere",
		who = "mere",
		lines = {
			a = {
				who = "toi",
				fr = "La Mère des Noyés compte, assise dans sa barque. Autour d'elle, des centaines de lueurs serrées.",
				en = "The Mother of the Drowned sits counting in her boat. Around her, hundreds of small lights crowd.",
				next = "b",
			},
			b = {
				fr = "Trois cent douze. Trois cent treize. S'il en part un seul, je recommence.",
				en = "Three hundred and twelve. Three hundred and thirteen. If even one leaves, I start again.",
				choices = {
					{
						fr = "Ils veulent peut-être partir.",
						en = "Perhaps they want to go.",
						next = "c",
					},
					{ fr = "Qui avez-vous perdu ?", en = "Who did you lose?", next = "d" },
				},
			},
			c = {
				fr = "Partir ? Je les aime. Je leur tiens chaud. Qui les aimera, là où tu veux les envoyer ?",
				en = "Go? I love them. I keep them warm. Who will love them, where you want to send them?",
				next = "e",
			},
			d = {
				fr = "Un. Un seul. Il m'a glissé des doigts. Depuis, je garde tous les autres. Tous, tu comprends.",
				en = "One. Just one. He slipped through my fingers. Since then I keep all the others. All of them.",
				next = "e",
			},
			e = {
				who = "toi",
				fr = "Elle reprend son compte, doucement. Une lueur s'échappe pourtant, et monte. Elle ne la voit pas.",
				en = "She goes back to her counting, softly. One light slips away even so, and rises. She doesn't see.",
			},
		},
	},
	c3_oreille = {
		at = "bol_des_murmures",
		who = "murmurante",
		lines = {
			a = {
				fr = "Capuche baissée, on te tend un bol d'eau noire. Ta main dedans, et nous entendons ce que tu entends.",
				en = "Hood low, someone offers a bowl of black water. Your hand in it, and we hear what you hear.",
				choices = { { fr = "Qu'y gagne-t-on ?", en = "What do we gain?", next = "b" } },
			},
			b = {
				fr = "Toi, ce que ce prénom veut dire. Nous, la voix. Mais ce qui écoute peut être suivi. Je le dis.",
				en = "You, what that name means. We, the voice. But whatever listens can be followed. I'm telling you.",
				choices = {
					{
						fr = "Prêter l'oreille : savoir maintenant, et leur ouvrir ta marque.",
						en = "Lend an ear: know now, and open your mark to them.",
						next = "pretee",
						effects = { { kind = "setFlag", flag = "oreille", value = "pretee" } },
					},
					{
						fr = "Refuser : ne rien savoir, et ne rien laisser suivre.",
						en = "Refuse: learn nothing, and leave nothing to follow.",
						next = "refusee",
						effects = { { kind = "setFlag", flag = "oreille", value = "refusee" } },
					},
					{ fr = "Pas tout de suite.", en = "Not just yet.", later = true },
				},
			},
			pretee = {
				fr = "L'eau tremble longtemps. Puis une réponse : « Une fille que quelqu'un garde. » Et plus rien.",
				en = 'The water trembles a long while. Then an answer: "A girl someone is keeping." Nothing more.',
				next = "v",
			},
			v = {
				who = "voix",
				fr = "Ils écoutent. Nous aussi.",
				en = "They are listening. So are we.",
			},
			refusee = {
				fr = "Bien. Tu gardes ta nuit, nous gardons la nôtre. Notre petite boutique te reste ouverte.",
				en = "Very well. You keep your night, we keep ours. Our little shop stays open to you.",
			},
		},
	},
	c3_aubin = {
		at = "hautepine_revenu",
		who = "aubin",
		lines = {
			a = {
				fr = "Oh, bonjour. Mon père dit qu'on se connaît. Là-haut ils ont été très gentils. Je dors beaucoup.",
				en = "Oh, hello. My father says we've met. They were very kind up there. I sleep a lot.",
				choices = {
					{
						fr = "Et vos pieds ? Toujours froids ?",
						en = "How are your feet? Still cold?",
						next = "b",
					},
				},
			},
			b = {
				fr = "Mes pieds ? Je ne sais pas. Ils sont là. ... C'est drôle que vous demandiez ça.",
				en = "My feet? I don't know. They're there. ... Funny thing to ask.",
				choices = {
					{ fr = "Montrez-moi votre main.", en = "Show me your hand.", next = "c" },
				},
			},
			c = {
				who = "toi",
				fr = "Sous le bandage, une brûlure ronde, à trois branches. Tu l'as déjà vue. Sur la main de Haldren.",
				en = "Under the bandage, a round burn with three arms. You've seen it before. On Haldren's hand.",
			},
		},
	},
	c3_ronan = {
		at = "port_de_mareval_gardien",
		who = "ronan",
		lines = {
			a = {
				fr = "Bonjour. La dame de la jetée chante, le soir. C'est joli. Elle me regarde beaucoup, je ne sais pas pourquoi.",
				en = "Good day. The lady on the pier sings of an evening. Lovely. She looks at me a lot, I don't know why.",
				choices = {
					{
						fr = "Vous connaissez la chanson ?",
						en = "Do you know the song?",
						next = "b",
					},
				},
			},
			b = {
				fr = "Non. Mais mon pied bat la mesure tout seul. Je le retiens, c'est impoli.",
				en = "No. But my foot keeps time all by itself. I hold it still, it's rude.",
				choices = {
					{ fr = "Montrez-moi votre main.", en = "Show me your hand.", next = "c" },
				},
			},
			c = {
				who = "toi",
				fr = "Sous le bandage, une brûlure ronde, à trois branches. Tu l'as déjà vue. Sur la main de Haldren.",
				en = "Under the bandage, a round burn with three arms. You've seen it before. On Haldren's hand.",
			},
		},
	},
	c3_haldren = {
		at = "val_daube_forgeron",
		who = "haldren",
		lines = {
			a = {
				fr = "Tu sens la vase. Quatrième feu ? Bien. Assieds-toi. Tu regardes ma main depuis la porte.",
				en = "You smell of mud. Fourth fire? Good. Sit. You've been looking at my hand since the door.",
				choices = {
					{
						fr = "Ils ont la même brûlure.",
						en = "They have the same burn.",
						next = "b",
					},
				},
			},
			b = {
				who = "toi",
				fr = "Le marteau s'arrête en l'air. Il le pose sans bruit. Il regarde sa main très longtemps.",
				en = "The hammer stops in mid-air. He lays it down without a sound. He looks at his hand a long time.",
				choices = {
					{ fr = "Et qui est Ysaline ?", en = "And who is Ysaline?", next = "c" },
					{ fr = "Ne rien ajouter.", en = "Say nothing more.", next = "d" },
				},
			},
			c = {
				fr = "... Pas encore. Je te le dirai. Pas encore.",
				en = "... Not yet. I'll tell you. Not yet.",
				next = "e",
			},
			d = {
				fr = "Merci de ne pas demander. ... Je te le dirai. Pas encore. Pas encore.",
				en = "Thank you for not asking. ... I'll tell you. Not yet. Not yet.",
				next = "e",
			},
			e = {
				fr = "Va. Il y a de la soupe. Reviens quand tes mains sauront.",
				en = "Off you go. There's soup. Come back when your hands know.",
			},
		},
	},
	c3_tasse = {
		at = "etagere_de_la_forge",
		who = "toi",
		lines = {
			a = {
				fr = "Tout en haut, une petite tasse d'enfant, réparée avec grand soin. Aucune poussière dessus.",
				en = "Right at the top, a child's little cup, mended with great care. Not a speck of dust on it.",
				choices = { { fr = "La laisser à sa place.", en = "Leave it where it is." } },
			},
		},
	},
} :: any

Chapitre3.quests = quests
Chapitre3.scenes = scenes

Chapitre3.noms = {
	corvane = { "Mère Corvane", "Mother Corvane" },
	ysme = { "Apothicaire Ysmé", "Ysmé the Apothecary" },
	personne = { "« Personne »", '"Nobody"' },
	morts = { "Les morts", "The dead" },
	mere = { "La Mère des Noyés", "The Mother of the Drowned" },
	murmurante = { "Une silhouette", "A hooded figure" },
}

-- Croquevase sur la nouvelle carte. Identifiant à part : celui de la carte (croquevase) désigne encore le lieu de
-- départ de l'ancien monde.
Chapitre3.centres = {
	souche_croquevase = { x = 17250, z = 16600, fr = "Croquevase", en = "Croquevase" },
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

Chapitre3.gens = {
	person(
		"croquevase_habitant",
		"souche_croquevase",
		"Mère Corvane",
		"Doyenne",
		17250,
		16590,
		true,
		"Essuie tes bottes. Ou pas. Ça ne change rien.",
		"Wipe your boots. Or don't. It changes nothing.",
		true
	),
	person(
		"croquevase_donneur",
		"souche_croquevase",
		"Apothicaire Ysmé",
		"Apothicaire",
		17280,
		16620,
		true,
		"Ne touche pas la fiole bleue. Je ne sais plus ce qu'elle fait.",
		"Don't touch the blue flask. I've forgotten what it does.",
		true
	),
	person(
		"aureval_personne",
		"aureval",
		"Personne",
		"Sans-Sceau",
		-1180,
		-820,
		false,
		"Tu ne m'as pas vu. C'est gratuit, pour cette fois.",
		"You never saw me. That one's free."
	),
	person(
		"hautepine_revenu",
		"hautepine",
		"Aubin",
		"Fils du bûcheron",
		-950,
		-10690,
		false,
		"Il fait beau, non ? Je crois qu'il fait beau.",
		"Lovely day, isn't it? I think it's a lovely day."
	),
	person(
		"port_de_mareval_gardien",
		"cote_mareval",
		"Ronan",
		"Ancien gardien",
		-27732,
		1089,
		false,
		"Bonjour. Est-ce que je vous dois quelque chose ?",
		"Good day. Do I owe you something?"
	),
}

local function at(x: number, z: number, geste: string, fr: string, en: string): any
	return { x = x, z = z, geste = geste, fr = fr, en = en }
end

Chapitre3.points = {
	-- Pas des Roseaux et sentier de planches
	borne_des_roseaux = at(810, 10550, "regarder", "Borne du col", "Pass marker"),
	planches_1 = at(3200, 11500, "suivre", "Le sentier", "The footpath"),
	planches_2 = at(6500, 12800, "suivre", "Le sentier", "The footpath"),
	planches_3 = at(10000, 14100, "suivre", "Le sentier", "The footpath"),
	planches_4 = at(13500, 15500, "suivre", "Le sentier", "The footpath"),
	planches_5 = at(16300, 16400, "suivre", "Vue sur la souche", "First sight of the stump"),
	-- Croquevase
	ecorce_des_noms = at(17250, 16570, "main", "L'écorce aux noms", "The bark of names"),
	chaudron_d_ysme = at(17295, 16630, "travailler", "Le chaudron d'Ysmé", "Ysmé's cauldron"),
	lanterne_des_eaux_1 = at(17500, 16965, "lacher", "Première lanterne", "First lantern"),
	lanterne_des_eaux_2 = at(17540, 17000, "lacher", "Deuxième lanterne", "Second lantern"),
	lanterne_des_eaux_3 = at(17580, 17040, "lacher", "Troisième lanterne", "Third lantern"),
	eau_des_noms = at(17620, 17080, "ecouter", "L'eau qui parle", "The speaking water"),
	bain_d_ysme = at(17305, 16600, "travailler", "Le feu d'Ysmé", "Ysmé's fire"),
	-- Gués du marais (remplaçant de sa traversée, quand il n'y a rien à chasser)
	gue_1 = at(20410, 19405, "suivre", "Premier gué", "First ford"),
	gue_2 = at(20415, 19415, "suivre", "Deuxième gué", "Second ford"),
	gue_3 = at(20425, 19425, "suivre", "Dernier gué", "Last ford"),
	-- Auréval, Ville Basse
	lanterne_oubliee = at(-1200, -790, "regarder", "Échoppe fermée", "Shuttered shop"),
	-- Marais des Noyés
	barque_de_la_mere = at(20430, 19430, "regarder", "La barque", "The boat"),
	-- Sanctuaire des Murmurants
	seuil_des_murmurants = at(15320, 22100, "attendre", "Le seuil", "The doorstep"),
	bol_des_murmures = at(15335, 22115, "ecouter", "Le bol d'eau noire", "The bowl of black water"),
	-- La forge de Haldren
	etagere_de_la_forge = {
		dans = "forge_haldren",
		ici = { 7, 0.6, 5 },
		geste = "regarder",
		fr = "L'étagère du haut",
		en = "The top shelf",
	},
}

-- Retours (voir Chapitre2.retours).
Chapitre3.retours = {
	c3_noms = { { x = -1180, z = -805, y = 115 } }, -- la Ville Basse d'Auréval
	c3_lanterne_oubliee = { { x = 17300, z = 16600, y = 25 } }, -- Croquevase
	c3_oreille = {
		{ x = -950, z = -10675, y = 41, when = { "flag:cachette=dite" } }, -- Hautépine
		{ x = -27455, z = 990, y = 55 }, -- Mareval
	},
	c3_aubin = { { x = -250, z = 7150, y = 74 } },
	c3_ronan = { { x = -250, z = 7150, y = 74 } },
}

Chapitre3.reperes = {
	pas_des_roseaux = { x = 810, z = 10550, radius = 120 },
	souche_noyee = { x = 17250, z = 16600, radius = 200 },
	marais_des_noyes = { x = 20400, z = 19400, radius = 120 },
	sanctuaire_des_murmurants = { x = 15320, z = 22100, radius = 90 },
}

return Chapitre3
