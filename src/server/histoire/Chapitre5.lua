--!nonstrict
-- Chapitre 5 : « Le désert n'oublie rien » (Mer de Sable, Cantelame, Grande Bibliothèque, niveaux 75 à 97).
-- La question : si réparer ici casse là-bas, est-ce encore réparer ?
-- SECRET D'AUTEUR : ce chapitre reste côté serveur. Il est assemblé par Chapitre2Recit, et ses textes partent
-- déjà traduits au joueur, scène par scène : rien n'en est lisible d'avance dans shared/ ou client/.
-- Ce que le joueur apprend : son nom est dans un registre de mille ans ; la marque était déjà en lui.
-- Ce qu'il ne doit pas savoir : qui a écrit ce registre, ni à qui appartient la fin de nom sur la page arrachée.
-- Positions : repère de la nouvelle carte (docs/refonte et docs/plans_villes/cantelame), jamais vues en place.

-- Atelier d'écriture : mêmes formes que Chapitre1 (voir shared/data/histoire/Ecriture).
local Chapitre5 = {}

Chapitre5.chapter = {
	id = "c5",
	title = { "Le désert n'oublie rien", "The Desert Forgets Nothing" },
}

local quests: { any } = {
	{
		id = "c5_01",
		title = { "La dernière fontaine", "The Last Fountain" },
		level = 75,
		objectives = {
			{
				type = "reach",
				target = "porte_du_midi",
				label = { "Gagner la Porte du Midi", "Reach the Noon Gate" },
			},
			{
				type = "interact",
				target = "fontaine_du_midi",
				scene = "c5_fontaine",
				label = { "Remplir sa gourde", "Fill your flask" },
			},
			{
				type = "interact",
				target = "stele_du_midi",
				scene = "c5_stele",
				label = { "Lire la stèle", "Read the standing stone" },
			},
		},
		reward = { xp = 6000, ecus = 550 },
	},
	{
		id = "c5_02",
		title = { "L'oasis qui baisse", "The Sinking Oasis" },
		level = 77,
		objectives = {
			{
				type = "talk",
				target = "cantelame_donneur",
				scene = "c5_sef",
				label = {
					"Parler à Sef Alir, vendeur d'eau",
					"Talk to Sef Alir, the water seller",
				},
			},
			{
				type = "interact",
				target = "marches_de_la_citerne",
				scene = "c5_marches",
				label = { "Compter les marches de la citerne", "Count the cistern steps" },
			},
			{
				type = "talk",
				target = "cantelame_passeur",
				scene = "c5_ozan",
				label = { "Demander à Ozan depuis quand", "Ask Ozan since when" },
			},
		},
		reward = { xp = 6200, ecus = 580 },
	},
	{
		id = "c5_03",
		title = { "Le feu de sable", "The Sand Fire" },
		level = 80,
		objectives = {
			{
				type = "talk",
				target = "cantelame_habitant",
				scene = "c5_mina",
				label = { "Demander le sixième feu à Mina", "Ask Mina for the sixth fire" },
			},
			{
				type = "interact",
				target = "dune_fine",
				label = { "Remplir un seau de sable fin", "Fill a bucket with fine sand" },
			},
			{
				type = "interact",
				target = "etabli_de_mina",
				scene = "c5_gravure",
				label = { "Graver une première ligne", "Engrave your first line" },
			},
		},
		reward = { xp = 6600, ecus = 610 },
	},
	{
		id = "c5_04",
		title = { "La Réserve interdite", "The Forbidden Stacks" },
		level = 84,
		objectives = {
			{
				type = "talk",
				target = "aureval_habitant",
				scene = "c5_verane",
				label = { "Voir Verane à Auréval", "See Verane in Auréval" },
			},
			{
				type = "interact",
				target = "boutique_discrete",
				scene = "c5_boutique",
				when = { "flag:oreille=refusee" },
				label = { "Passer à la petite boutique", "Stop by the little shop" },
			},
			{
				type = "reach",
				target = "grande_bibliotheque",
				label = { "Gagner la Grande Bibliothèque", "Reach the Great Library" },
			},
			{
				type = "interact",
				target = "pupitre_de_la_reserve",
				scene = "c5_enigme",
				label = { "Répondre au Gardien de la Réserve", "Answer the Keeper of the Stacks" },
			},
			{
				type = "interact",
				target = "rayon_qui_pivote",
				scene = "c5_passage",
				label = { "Prendre le passage", "Take the passage" },
			},
		},
		reward = { xp = 7000, ecus = 640 },
	},
	{
		id = "c5_05",
		title = { "L'ombre de midi", "The Noon Shadow" },
		level = 88,
		objectives = {
			{
				type = "reach",
				target = "vallee_des_obelisques",
				label = { "Gagner la Vallée des Obélisques", "Reach the Obelisk Valley" },
			},
			{
				type = "rest",
				target = "pierre_d_attente",
				label = { "Attendre que midi approche", "Wait for noon to draw near" },
			},
			{
				type = "interact",
				target = "obelisques",
				scene = "c5_ombre",
				label = { "Suivre l'ombre de midi", "Follow the noon shadow" },
			},
		},
		reward = { xp = 7500, ecus = 680 },
	},
	{
		id = "c5_06",
		title = { "Les Archives Ensablées", "The Buried Archives" },
		level = 91,
		objectives = {
			{
				type = "reach",
				target = "archives_ensablees",
				label = { "Gagner les Archives Ensablées", "Reach the Buried Archives" },
			},
			{
				type = "dungeon",
				target = "archives_ensablees",
				standIn = { type = "kill", target = "*", count = 14 },
				label = { "Traverser les salles de sable", "Make your way through the sand halls" },
			},
			{
				type = "interact",
				target = "lutrin_de_l_archiviste",
				scene = "c5_archiviste",
				label = { "Approcher le vieil archiviste", "Go to the old archivist" },
			},
		},
		reward = { xp = 9500, ecus = 820 },
	},
	{
		id = "c5_07",
		title = { "Ton nom", "Your Name" },
		level = 95,
		objectives = {
			{
				type = "interact",
				target = "registre_des_porteurs",
				scene = "c5_registre",
				label = { "Ouvrir le registre des porteurs", "Open the register of bearers" },
			},
			{
				type = "interact",
				target = "page_arrachee",
				scene = "c5_page",
				label = { "Regarder la page arrachée", "Look at the torn page" },
			},
		},
		reward = { xp = 8500, ecus = 760 },
	},
	{
		id = "c5_08",
		title = { "La clé de l'eau", "The Water Key" },
		level = 97,
		objectives = {
			{
				type = "choose",
				target = "eau",
				scene = "c5_eau",
				at = "comptoir_de_l_eau",
				label = { "Décider à qui revient l'eau", "Decide who gets the water" },
			},
			{
				type = "interact",
				target = "marches_de_la_citerne",
				scene = "c5_citerne_oasis",
				when = { "flag:eau=oasis" },
				label = { "Voir l'eau remonter", "Watch the water rise" },
			},
			{
				type = "talk",
				target = "cantelame_donneur",
				scene = "c5_sef_steppe",
				when = { "flag:eau=steppe" },
				label = { "Annoncer ta décision à Sef", "Tell Sef what you decided" },
			},
			{
				type = "talk",
				target = "cantelame_passeur",
				scene = "c5_ozan_canal",
				when = { "flag:eau=canal" },
				label = { "Tracer le canal avec Ozan", "Draw the canal with Ozan" },
			},
			{
				type = "talk",
				target = "val_daube_forgeron",
				scene = "c5_haldren",
				label = { "Repasser à la forge", "Go back to the forge" },
			},
		},
		reward = { xp = 9000, ecus = 850 },
	},
} :: any -- (le vérificateur de types se perd dans ces grandes tables ; les tests les contrôlent)

local scenes: { [string]: any } = {
	c5_fontaine = {
		at = "fontaine_du_midi",
		who = "toi",
		lines = {
			a = {
				fr = "La dernière fontaine avant le sable. L'eau est claire. Autour, des centaines de pas s'en vont au sud.",
				en = "The last fountain before the sand. The water is clear. Around it, hundreds of footprints head south.",
				choices = { { fr = "Remplir sa gourde.", en = "Fill your flask.", next = "b" } },
			},
			b = {
				fr = "Très peu de pas reviennent. Le vent a peut-être effacé les autres.",
				en = "Very few footprints come back. Perhaps the wind wiped away the rest.",
			},
		},
	},
	c5_stele = {
		at = "stele_du_midi",
		who = "toi",
		lines = {
			a = {
				fr = "Une haute pierre, dorée par le soir. Des noms : ceux qui ne sont pas revenus du désert.",
				en = "A tall stone, golden in the evening light. Names: those who never came back from the desert.",
				choices = { { fr = "Lire jusqu'en bas.", en = "Read to the bottom.", next = "b" } },
			},
			b = {
				fr = "Le dernier nom est frais. La poussière de pierre est encore au pied. À côté, un bol vide.",
				en = "The last name is fresh. Stone dust still lies at the foot. Beside it, an empty bowl.",
			},
		},
	},
	c5_sef = {
		at = "cantelame_donneur",
		who = "sef",
		lines = {
			a = {
				fr = "Tu veux de l'eau ? C'est le double du mois dernier. Ne me regarde pas, regarde la citerne.",
				en = "Want water? Twice last month's price. Don't look at me, look at the cistern.",
				choices = {
					{ fr = "Elle se vide ?", en = "Is it running dry?", next = "b" },
					{
						fr = "Vous en profitez bien.",
						en = "You're doing well out of it.",
						next = "c",
					},
				},
			},
			b = {
				fr = "Elle baisse. Chaque semaine, un peu. Les marches du bas n'avaient jamais vu le soleil.",
				en = "It's sinking. A little every week. The bottom steps had never seen the sun.",
				next = "d",
			},
			c = {
				fr = "Je vends de l'eau à des gens qui me saluent encore. Quand il n'y en aura plus, je vendrai quoi ?",
				en = "I sell water to people who still say hello. When there's none left, what do I sell?",
				next = "d",
			},
			d = {
				fr = "Va compter les marches. La porteuse d'eau les marque à la craie. Moi, je n'ose plus.",
				en = "Go count the steps. The water girl chalks them. I don't dare any more.",
			},
		},
	},
	c5_marches = {
		at = "marches_de_la_citerne",
		who = "toi",
		lines = {
			a = {
				fr = "Des traits de craie sur la pierre, un par semaine. Sous chacun, une marche neuve, encore verte.",
				en = "Chalk marks on the stone, one a week. Under each, a new step, still green.",
				choices = { { fr = "Compter.", en = "Count.", next = "b" } },
			},
			b = {
				fr = "Onze marches. L'eau était tout en haut depuis toujours. Quelqu'un doit savoir depuis quand.",
				en = "Eleven steps. The water had always been right at the top. Someone must know since when.",
			},
		},
	},
	c5_ozan = {
		at = "cantelame_passeur",
		who = "ozan",
		lines = {
			a = {
				fr = "Onze semaines ? Attends. Il y a onze semaines, je menais des outres à Selvent. Il y avait fête.",
				en = "Eleven weeks? Wait. Eleven weeks ago I was hauling waterskins to Selvent. There was a feast.",
				choices = { { fr = "La fête de l'eau.", en = "The water feast.", next = "b" } },
			},
			b = {
				fr = "Le Primat avait rouvert leur puits. Tout le monde dansait. Je suis reparti avec mes outres pleines.",
				en = "The High Prelate had opened their well again. Everyone danced. I left with my skins still full.",
				choices = {
					{ fr = "J'ai dansé aussi.", en = "I danced too.", next = "c" },
					{ fr = "C'est la même eau ?", en = "Is it the same water?", next = "d" },
				},
			},
			c = {
				fr = "Alors danse encore, si tu peux. C'était une belle fête. Je ne dis pas le contraire.",
				en = "Then dance again, if you can. It was a fine feast. I'm not saying otherwise.",
				next = "d",
			},
			d = {
				fr = "Rien ne coule de nulle part. Mina a les vieux plans des eaux. Demande-lui.",
				en = "Nothing flows out of nowhere. Mina has the old water maps. Ask her.",
			},
		},
	},
	c5_mina = {
		at = "cantelame_habitant",
		who = "mina",
		lines = {
			a = {
				fr = "Un livret de compagnon. Cinq feux. Tu viens pour le sixième, ou pour les plans des eaux ?",
				en = "A journeyman's book. Five fires. Here for the sixth, or for the water maps?",
				choices = {
					{ fr = "Les deux.", en = "Both.", next = "b" },
					{
						fr = "Qu'est-ce que le sable apprend ?",
						en = "What does sand teach?",
						next = "c",
					},
				},
			},
			b = {
				fr = "Les plans d'abord : une seule nappe, sous la steppe et sous nous. On tire là-bas, ça baisse ici.",
				en = "Maps first: one water table, under the steppe and under us. Draw there, it sinks here.",
				next = "d",
			},
			c = {
				fr = "La patience. On enterre la lame chaude dans le sable. Il la refroidit sans la brusquer.",
				en = "Patience. You bury the hot blade in sand. It cools it without rushing.",
				next = "d",
			},
			d = {
				fr = "Va chercher du sable fin dans les dunes. Ensuite on grave. Ici, on écrit dans le métal.",
				en = "Fetch fine sand from the dunes. Then we engrave. Here, we write in metal.",
				effects = { { kind = "reputation", city = "cantelame", amount = 40 } },
			},
		},
	},
	c5_gravure = {
		at = "etabli_de_mina",
		who = "mina",
		lines = {
			a = {
				fr = "Le sable a fait son travail. Prends la pointe. Une seule ligne : ce que tu ne veux pas oublier.",
				en = "The sand has done its work. Take the graver. One line: what you never want to forget.",
				choices = {
					{ fr = "Un nom.", en = "A name.", next = "b" },
					{ fr = "Un endroit.", en = "A place.", next = "c" },
					{ fr = "Une promesse.", en = "A promise.", next = "d" },
				},
			},
			b = {
				fr = "Un nom. Appuie plus fort : les noms s'usent plus vite que le reste.",
				en = "A name. Press harder: names wear away faster than the rest.",
				next = "e",
			},
			c = {
				fr = "Un endroit. Grave-le comme il était. Les endroits changent, ta ligne non.",
				en = "A place. Engrave it as it was. Places change, your line won't.",
				next = "e",
			},
			d = {
				fr = "Une promesse. Celle-là, on la relit chaque fois qu'on dégaine. Tu es sûr ? Bien.",
				en = "A promise. You'll read it every time you draw the blade. Sure? Good.",
				next = "e",
			},
			e = {
				fr = "Sixième feu. Verane, à Auréval, garde ce qui parle des sources. Dis-lui que c'est urgent.",
				en = "Sixth fire. Verane, in Auréval, keeps what speaks of the springs. Tell her it's urgent.",
			},
		},
	},
	c5_verane = {
		at = "aureval_habitant",
		who = "verane",
		lines = {
			a = {
				fr = "Les sources ? Mina ne demande jamais rien. C'est donc grave. Il y a une porte, au fond.",
				en = "The springs? Mina never asks for anything. So it's serious. There's a door, at the back.",
				choices = {
					{ fr = "Qu'y a-t-il derrière ?", en = "What's behind it?", next = "b" },
				},
			},
			b = {
				fr = "Je ne sais pas. Je ne l'ai jamais ouverte. Mes maîtres non plus. Voici la clé, elle est neuve.",
				en = "I don't know. I've never opened it. Nor have my teachers. Here's the key, still new.",
				choices = { { fr = "Pourquoi moi ?", en = "Why me?", next = "c" } },
			},
			c = {
				fr = "Parce que ta main a brillé quand j'ai touché la serrure. Viens à la Bibliothèque.",
				en = "Because your hand lit up when I touched the lock. Come to the Library.",
			},
		},
	},
	c5_boutique = {
		at = "boutique_discrete",
		who = "toi",
		lines = {
			a = {
				fr = "La petite boutique t'est ouverte. Sur le comptoir, un plan de la Bibliothèque et un mot plié.",
				en = "The little shop is open to you. On the counter, a map of the Library and a folded note.",
				choices = { { fr = "Déplier le mot.", en = "Unfold the note.", next = "b" } },
			},
			b = {
				fr = "« Au gardien, réponds ce qui garde sans lire. De la part d'amis qui n'ont rien suivi. »",
				en = '"To the keeper, answer what holds without reading. From friends who followed nothing."',
			},
		},
	},
	c5_enigme = {
		at = "pupitre_de_la_reserve",
		who = "gardien_reserve",
		lines = {
			a = {
				fr = "On me confie tout. Je ne répète rien. Je ne lis jamais ce que je porte. Qui suis-je ?",
				en = "All is entrusted to me. I repeat nothing. I never read what I carry. What am I?",
				choices = {
					{ fr = "Une étagère.", en = "A shelf.", next = "bon" },
					{ fr = "Un archiviste.", en = "An archivist.", next = "non" },
					{ fr = "Une voix.", en = "A voice.", next = "non" },
					{ fr = "Je reviendrai.", en = "I'll come back.", later = true },
				},
			},
			non = {
				fr = "Non. Celui-là lit, et il parle. Pense plus bas. Plus en bois.",
				en = "No. That one reads, and speaks. Think lower. Think wooden.",
				next = "a",
			},
			bon = {
				fr = "Oui. Mille ans que je porte et que je me tais. Passe. Ne range rien de travers.",
				en = "Yes. A thousand years of carrying and keeping quiet. Pass. Put nothing back crooked.",
			},
		},
	},
	c5_passage = {
		at = "rayon_qui_pivote",
		who = "toi",
		lines = {
			a = {
				fr = "Le rayon pivote sans un bruit. Derrière, des cartes. Toutes les eaux du monde, en bleu pâle.",
				en = "The shelf turns without a sound. Behind it, maps. All the world's waters, in pale blue.",
				choices = {
					{ fr = "Chercher le désert.", en = "Look for the desert.", next = "b" },
				},
			},
			b = {
				fr = "Sous Cantelame, une note : « La source a son livre aux Archives. À midi, suivre l'ombre. »",
				en = 'Under Cantelame, a note: "The spring has its book in the Archives. At noon, follow the shadow."',
			},
		},
	},
	c5_ombre = {
		at = "obelisques",
		who = "toi",
		lines = {
			a = {
				fr = "Midi. Toutes les ombres rentrent sous leurs pierres. Une seule reste, longue, contre le soleil.",
				en = "Noon. Every shadow draws in under its stone. One alone stays long, against the sun.",
				choices = { { fr = "La suivre.", en = "Follow it.", next = "b" } },
			},
			b = {
				fr = "Elle s'arrête sur une dalle tiède. Ta marque s'allume, et la dalle indique le sud-est.",
				en = "It stops on a warm slab. Your mark lights up, and the slab points south-east.",
			},
		},
	},
	c5_archiviste = {
		at = "lutrin_de_l_archiviste",
		who = "desseche",
		lines = {
			a = {
				fr = "Halte. J'ai promis de garder un livre. J'ai oublié à qui. Je n'ai pas oublié la promesse.",
				en = "Stop. I promised to keep a book. I've forgotten to whom. I have not forgotten the promise.",
				choices = {
					{
						fr = "Mille ans ont passé.",
						en = "A thousand years have passed.",
						next = "b",
					},
					{ fr = "Vous l'avez bien gardé.", en = "You kept it well.", next = "c" },
				},
			},
			b = {
				fr = "Mille ? Alors il n'y a plus personne pour me dire d'arrêter. Montre ta main.",
				en = "A thousand? Then there's no one left to tell me to stop. Show me your hand.",
				next = "d",
			},
			c = {
				fr = "Personne ne me l'avait dit. Merci. C'était long. Montre ta main.",
				en = "No one had ever told me. Thank you. It was long. Show me your hand.",
				next = "d",
			},
			d = {
				fr = "Ah. C'est toi qu'il attendait. Le livre est là. Je peux m'asseoir, à présent.",
				en = "Ah. You're the one it was waiting for. The book is there. I may sit down now.",
			},
		},
	},
	c5_registre = {
		at = "registre_des_porteurs",
		who = "toi",
		lines = {
			a = {
				fr = "Un registre énorme, encre brune. En tête : « Porteurs ». Des colonnes de noms, mille ans de noms.",
				en = 'A huge register, brown ink. At the top: "Bearers". Columns of names, a thousand years of names.',
				choices = { { fr = "Tourner les pages.", en = "Turn the pages.", next = "b" } },
			},
			b = {
				fr = "Ton nom. Le vrai, celui que tu portes. Même encre, même main que le premier de la page.",
				en = "Your name. Your true one. Same ink, same hand as the very first on the page.",
				next = "v",
			},
			v = {
				who = "voix",
				fr = "Ton nom était là avant toi. C'est bien.",
				en = "Your name was here before you. That is good.",
				choices = {
					{ fr = "Qui l'a écrit ?", en = "Who wrote it?", next = "c" },
					{ fr = "Fermer la main.", en = "Close your hand.", next = "d" },
				},
			},
			c = {
				fr = "Rien ne répond. La marque est tiède, comme contente. Elle était en toi avant la Fêlure.",
				en = "Nothing answers. The mark is warm, as if pleased. It was in you before the sky split.",
			},
			d = {
				fr = "Tu serres le poing. La lueur passe entre tes doigts. Elle était là avant la Fêlure.",
				en = "You clench your fist. The glow slips between your fingers. It was there before the sky split.",
			},
		},
	},
	c5_page = {
		at = "page_arrachee",
		who = "toi",
		lines = {
			a = {
				fr = "Une page manque, arrachée près de la couture. Le papier a gardé un bout de mot.",
				en = "A page is missing, torn out near the binding. The paper has kept a scrap of a word.",
				choices = {
					{ fr = "L'approcher de la lampe.", en = "Hold it to the lamp.", next = "b" },
				},
			},
			b = {
				fr = "La fin d'un nom : « …dren ». Plus bas, une ligne sur la source : on peut la guider.",
				en = 'The end of a name: "…dren". Lower down, a line about the spring: it can be guided.',
			},
		},
	},
	c5_eau = {
		at = "comptoir_de_l_eau",
		who = "sef",
		lines = {
			a = {
				fr = "La vanne des sources, dans ta main ? Alors parle. Ici, chaque semaine, une marche de moins.",
				en = "The key to the springs, in your hand? Then speak. Here the water keeps falling.",
				choices = {
					{ fr = "Et à Selvent ?", en = "And Selvent?", next = "b" },
					{ fr = "Je dois décider.", en = "I have to decide.", next = "c" },
				},
			},
			b = {
				fr = "Là-bas, des enfants n'avaient jamais vu un puits plein. Maintenant, si. Voilà l'ennui.",
				en = "Over there, children had never seen a full well. Now they have. That's the trouble.",
				next = "c",
			},
			c = {
				fr = "Un canal servirait les deux. Long, cher. Il faut que les deux villes te connaissent bien.",
				en = "A canal would serve both. Long and costly. Both towns would need to know you well.",
				choices = {
					{
						fr = "Rendre l'eau à l'oasis.",
						en = "Give the water back to the oasis.",
						next = "oasis",
						effects = {
							{ kind = "setFlag", flag = "eau", value = "oasis" },
							{ kind = "reputation", city = "cantelame", amount = 80 },
							{ kind = "reputation", city = "selvent", amount = -30 },
						},
					},
					{
						fr = "Laisser l'eau à la steppe.",
						en = "Leave the water to the steppe.",
						next = "steppe",
						effects = {
							{ kind = "setFlag", flag = "eau", value = "steppe" },
							{ kind = "reputation", city = "selvent", amount = 80 },
							{ kind = "reputation", city = "cantelame", amount = -30 },
						},
					},
					{
						fr = "Tenter le canal, avec les deux villes.",
						en = "Try the canal, with both towns.",
						next = "canal",
						requires = {
							"reputation:cantelame>=connu",
							"reputation:selvent>=connu",
						},
						effects = {
							{ kind = "setFlag", flag = "eau", value = "canal" },
							{ kind = "reputation", city = "cantelame", amount = 40 },
							{ kind = "reputation", city = "selvent", amount = 40 },
						},
					},
					{ fr = "Pas tout de suite.", en = "Not just yet.", later = true },
				},
			},
			oasis = {
				fr = "L'oasis. Ce soir on boira sans compter. Ne me demande pas ce qu'ils boiront là-bas.",
				en = "The oasis. Tonight we drink without counting. Don't ask me what they'll drink over there.",
			},
			steppe = {
				fr = "La steppe. Tu leur laisses leur fête. Ici, je vais devoir rationner des gens que j'aime bien.",
				en = "The steppe. You leave them their feast. Here I'll have to ration people I'm fond of.",
			},
			canal = {
				fr = "Le canal. Des années de pioches. Je fournirai les outres, et pas au prix fort.",
				en = "The canal. Years of digging. I'll supply the waterskins, and not at top price.",
			},
		},
	},
	c5_citerne_oasis = {
		at = "marches_de_la_citerne",
		who = "toi",
		lines = {
			a = {
				fr = "L'eau remonte d'une marche, puis deux. Des enfants crient de joie. Loin au nord, un puits baisse.",
				en = "The water climbs a step, then two. Children shout with joy. Far to the north, a well sinks.",
				choices = { { fr = "Regarder encore.", en = "Keep watching." } },
			},
		},
	},
	c5_sef_steppe = {
		at = "cantelame_donneur",
		who = "sef",
		lines = {
			a = {
				fr = "C'est fait ? Bon. Une gourde par foyer, à partir de demain. La tienne reste gratuite.",
				en = "Is it done? Right. One flask per household from tomorrow. Yours is still free.",
				choices = {
					{ fr = "Je n'en veux pas.", en = "I don't want it.", next = "b" },
					{ fr = "Merci.", en = "Thank you.", next = "b" },
				},
			},
			b = {
				fr = "Des familles parlent de partir. Elles ne t'en veulent pas. Enfin, pas toutes.",
				en = "Some families talk of leaving. They don't blame you. Well, not all of them.",
			},
		},
	},
	c5_ozan_canal = {
		at = "cantelame_passeur",
		who = "ozan",
		lines = {
			a = {
				fr = "Un canal. J'ai tracé la route cent fois pour mes bêtes. Où veux-tu la première borne ?",
				en = "A canal. I've walked that route a hundred times with my beasts. Where's the first marker?",
				choices = {
					{ fr = "Près de la citerne.", en = "Near the cistern.", next = "b" },
					{ fr = "Du côté de la steppe.", en = "On the steppe side.", next = "b" },
				},
			},
			b = {
				fr = "Plantée. Il en manque quelques milliers. On ne le finira pas seuls, ni vite. C'est commencé.",
				en = "Planted. Only a few thousand to go. We won't finish alone, or soon. It's begun.",
			},
		},
	},
	c5_haldren = {
		at = "val_daube_forgeron",
		who = "haldren",
		lines = {
			a = {
				fr = "Sixième feu. Ça se voit : tu attends que le métal soit prêt. Assieds-toi.",
				en = "Sixth fire. It shows: you wait until the metal's ready. Sit.",
				choices = {
					{
						fr = "Mon nom était déjà écrit.",
						en = "My name was already written.",
						next = "b",
					},
					{ fr = "Vous faites un sac ?", en = "Are you packing?", next = "c" },
				},
			},
			b = {
				fr = "... Alors ce n'est pas la Fêlure qui t'a choisi. Mange. Tu y penseras le ventre plein.",
				en = "... So it wasn't the split sky that chose you. Eat. Think about it on a full stomach.",
				next = "c",
			},
			c = {
				who = "toi",
				fr = "Près de la porte, un sac de voyage attend, sanglé. Il le pousse du pied sous l'établi.",
				en = "By the door, a travelling pack waits, strapped shut. He nudges it under the bench.",
				choices = { { fr = "Ne rien demander.", en = "Ask nothing.", next = "d" } },
			},
			d = {
				fr = "Va vivre un peu. L'enclume ne t'apprendra pas tout. Reviens quand tes mains sauront.",
				en = "Go and live a little. The anvil won't teach you everything. Come back when your hands know.",
			},
		},
	},
} :: any

Chapitre5.quests = quests
Chapitre5.scenes = scenes

Chapitre5.noms = {
	mina = { "Archiviste Mina", "Mina the Archivist" },
	sef = { "Négociant Sef Alir", "Sef Alir the Trader" },
	ozan = { "Caravanier Ozan", "Ozan the Caravaneer" },
	verane = { "Grande Archiviste Verane", "Grand Archivist Verane" },
	gardien_reserve = { "Gardien de la Réserve", "Keeper of the Stacks" },
	desseche = { "L'Archiviste Desséché", "The Withered Archivist" },
}

-- Identifiants à part : la carte connaît déjà « cantelame » (lieu de l'ancien monde).
Chapitre5.centres = {
	cadran_cantelame = { x = -1500, z = 20300, fr = "Cantelame", en = "Cantelame" },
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
	en: string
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
		-- La carte les connaît déjà : l'histoire les fait venir à leur place sur la nouvelle carte.
		deplace = true,
	}
end

Chapitre5.gens = {
	person(
		"cantelame_habitant",
		"cadran_cantelame",
		"Archiviste Mina",
		"Archiviste",
		-1390,
		20487,
		true,
		"Secoue ton manteau dehors. Le sable abîme les rouleaux.",
		"Shake your coat outside. Sand ruins the scrolls."
	),
	person(
		"cantelame_donneur",
		"cadran_cantelame",
		"Négociant Sef Alir",
		"Vendeur d'eau",
		-1468,
		20346,
		false,
		"Une gorgée ? La première est offerte. La première seulement.",
		"A sip? The first one is free. Only the first."
	),
	person(
		"cantelame_passeur",
		"cadran_cantelame",
		"Caravanier Ozan",
		"Caravanier",
		-1314,
		20098,
		false,
		"Les dunes ont bougé cette nuit. Pas moi.",
		"The dunes moved last night. I didn't."
	),
	person(
		"aureval_habitant",
		"aureval",
		"Grande Archiviste Verane",
		"Archiviste",
		-940,
		-1040,
		true,
		"Parle bas. Même dehors, j'ai l'habitude.",
		"Keep your voice down. Even outside, it's a habit."
	),
}

local function at(x: number, z: number, geste: string, fr: string, en: string): any
	return { x = x, z = z, geste = geste, fr = fr, en = en }
end

Chapitre5.points = {
	-- Porte du Midi
	fontaine_du_midi = at(-4790, 11150, "travailler", "La dernière fontaine", "The last fountain"),
	stele_du_midi = at(-4830, 11165, "regarder", "La stèle", "The standing stone"),
	-- Cantelame
	marches_de_la_citerne = at(-1455, 20215, "regarder", "La citerne", "The cistern"),
	dune_fine = at(-1300, 20760, "ramasser", "Sable fin", "Fine sand"),
	etabli_de_mina = at(-1403, 20484, "travailler", "L'établi de Mina", "Mina's bench"),
	comptoir_de_l_eau = at(-1470, 20357, "parler", "Le Comptoir de l'Eau", "The Water Counter"),
	-- Auréval et la Grande Bibliothèque
	boutique_discrete = at(-1160, -800, "regarder", "Petite boutique", "Little shop"),
	pupitre_de_la_reserve = at(
		700,
		-2600,
		"ecouter",
		"La porte de la Réserve",
		"The door to the Stacks"
	),
	rayon_qui_pivote = at(715, -2625, "aider", "Un rayon qui pivote", "A turning shelf"),
	-- Vallée des Obélisques
	pierre_d_attente = at(-1860, 13730, "asseoir", "Une pierre plate", "A flat stone"),
	obelisques = at(-1810, 13690, "suivre", "L'ombre de midi", "The noon shadow"),
	-- Archives Ensablées, registre
	lutrin_de_l_archiviste = at(3000, 22520, "regarder", "Un vieux lutrin", "An old lectern"),
	registre_des_porteurs = at(3015, 22535, "main", "Le registre", "The register"),
	page_arrachee = at(3022, 22540, "regarder", "La page arrachée", "The torn page"),
}

Chapitre5.reperes = {
	porte_du_midi = { x = -4810, z = 11130, radius = 120 },
	grande_bibliotheque = { x = 700, z = -2600, radius = 200 },
	vallee_des_obelisques = { x = -1840, z = 13710, radius = 200 },
	archives_ensablees = { x = 3000, z = 22500, radius = 150 },
}

return Chapitre5
