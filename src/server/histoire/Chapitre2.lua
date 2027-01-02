--!nonstrict
-- Chapitre 2 : « La marée ne rend pas tout » (Route de l'Ouest, Port-de-Mareval, Anse-aux-Mouettes, niveaux 26 à 40).
-- La question : que doit-on à ceux qui sont partis ?
-- SECRET D'AUTEUR : ce chapitre reste côté serveur. Il est assemblé par Chapitre2Recit, et ses textes partent
-- déjà traduits au joueur, scène par scène : rien n'en est lisible d'avance dans shared/ ou client/.
-- Ce que le joueur ne doit pas encore savoir : comment on retire une marque. Aucun texte ne le dit.
-- Positions : repère de la nouvelle carte (docs/refonte/donnees/carte_orrevane.json), jamais vues en place.

-- Atelier d'écriture : mêmes formes que Chapitre1 (voir shared/data/histoire/Ecriture).
local Chapitre2 = {}

local ServerConfig: any = (require :: any)(
	if game ~= nil
		then (game :: any)
			:GetService("ReplicatedStorage")
			:WaitForChild("Shared")
			:WaitForChild("data")
			:WaitForChild("ServerConfig")
		else "../../shared/data/ServerConfig"
)

-- La traversée des Galeries (c2_06). Drapeau `dungeons` allumé : seul `dungeonCleared` la valide. Éteint : une chasse
-- de 12 la remplace, pour que personne ne reste devant une porte fermée. `lien` sert le jour où le serveur dit quels
-- domaines sont prêts (StoryFlow.effective).
function Chapitre2.traversee(donjonsAllumes: boolean): any
	return {
		type = "dungeon",
		target = "galeries_du_phare",
		lien = if donjonsAllumes then nil else "donjons",
		standIn = if donjonsAllumes
			then nil
			else {
				type = "kill",
				target = "*",
				count = 12,
				-- Sans repaires sur la côte : on cherche le passage à pied.
				chasse = "chasse_cote",
				standIn = {
					type = "interact",
					target = "passage_1",
					path = { "passage_1", "passage_2", "passage_3" },
				},
			},
		label = { "Traverser les Galeries", "Make your way through" },
	}
end

Chapitre2.chapter = {
	id = "c2",
	title = { "La marée ne rend pas tout", "The Tide Keeps Some" },
}

local quests: { any } = {
	{
		id = "c2_01",
		title = { "Le convoi du Couchant", "The Sunset Convoy" },
		level = 26,
		chasse = "chasse_cote",
		objectives = {
			{
				type = "talk",
				target = "tour_commandante",
				scene = "c2_brune",
				label = { "Prendre le contrat chez Brune", "Take the contract from Brune" },
			},
			{
				type = "interact",
				target = "borne_du_couchant",
				scene = "c2_borne",
				label = { "Rejoindre la caravane à la Borne", "Join the caravan at the stone" },
			},
			{
				type = "escort",
				target = "convoi_du_couchant",
				path = { "convoi_1", "convoi_2", "convoi_3", "convoi_4", "convoi_5" },
				label = {
					"Traverser la steppe avec la caravane",
					"Cross the steppe with the caravan",
				},
			},
			{
				type = "interact",
				target = "criee_de_mareval",
				scene = "c2_arrivee",
				label = { "Découvrir la criée de Mareval", "See the fish market at Mareval" },
			},
		},
		reward = { xp = 5300, ecus = 220 },
	},
	{
		id = "c2_02",
		title = { "Le prix du sel", "The Price of Salt" },
		level = 28,
		chasse = "chasse_cote",
		objectives = {
			{
				type = "talk",
				target = "port_de_mareval_marchand",
				scene = "c2_oreline",
				label = { "Apprendre les prix avec Oreline", "Learn about prices from Oreline" },
			},
			{
				type = "talk",
				target = "anse_aux_mouettes_pecheuse",
				scene = "c2_wenna",
				label = { "Vendre le fil à l'Anse-aux-Mouettes", "Sell the thread at Gull Cove" },
			},
			{
				type = "talk",
				target = "port_de_mareval_capitaine",
				scene = "c2_orsa",
				label = { "Voir la Capitaine Orsa Venn", "Meet Captain Orsa Venn" },
			},
		},
		reward = { xp = 6500, ecus = 300 },
	},
	{
		id = "c2_03",
		title = { "Le feu de mer", "The Sea Fire" },
		level = 30,
		chasse = "chasse_cote",
		objectives = {
			{
				type = "talk",
				target = "anse_aux_mouettes_forgeron",
				scene = "c2_dagur",
				label = { "Demander le troisième feu à Dagur", "Ask Dagur for the third fire" },
			},
			{
				type = "forge",
				target = "arme",
				label = { "Forger une arme pour l'eau de mer", "Forge a weapon for the sea water" },
			},
			{
				type = "talk",
				target = "anse_aux_mouettes_forgeron",
				scene = "c2_gauchere",
				label = { "Montrer la lame à Dagur", "Show Dagur the blade" },
			},
		},
		reward = { xp = 7700, ecus = 250 },
	},
	{
		id = "c2_04",
		title = { "À marée basse", "At Low Tide" },
		level = 32,
		chasse = "chasse_cote",
		objectives = {
			{
				type = "reach",
				target = "cimetiere_des_nefs",
				label = { "Gagner le Cimetière des Nefs", "Reach the Ship Graveyard" },
			},
			{
				type = "rest",
				target = "rocher_de_guet",
				label = { "Attendre que la mer se retire", "Wait for the sea to draw back" },
			},
			{
				type = "interact",
				target = "epave_1",
				path = { "epave_1", "epave_2", "epave_3" },
				label = { "Fouiller les épaves", "Search the wrecks" },
			},
			{
				type = "interact",
				target = "cale_ouverte",
				scene = "c2_journal",
				label = { "Lire le journal de bord", "Read the ship's log" },
			},
		},
		reward = { xp = 8500, ecus = 260 },
	},
	{
		id = "c2_05",
		title = { "Le phare éteint", "The Dark Lighthouse" },
		level = 34,
		chasse = "chasse_cote",
		objectives = {
			{
				type = "talk",
				target = "port_de_mareval_pecheuse",
				scene = "c2_tilda",
				label = { "Écouter Tilda sur la jetée", "Listen to Tilda on the pier" },
			},
			{
				type = "interact",
				target = "pied_du_phare",
				scene = "c2_porte",
				label = { "Entrer au Phare des Brisants", "Enter Breakers Lighthouse" },
			},
			{
				type = "interact",
				target = "lanterne_du_phare",
				scene = "c2_lampe",
				label = { "Examiner la grande lampe", "Examine the great lamp" },
			},
		},
		reward = { xp = 9300, ecus = 240 },
	},
	{
		id = "c2_06",
		title = { "Les Galeries du Phare", "The Lighthouse Galleries" },
		level = 36,
		chasse = "chasse_cote",
		objectives = {
			{
				type = "reach",
				target = "galeries_du_phare",
				label = { "Descendre sous le phare", "Go down beneath the lighthouse" },
			},
			Chapitre2.traversee(ServerConfig.features.dungeons == true),
			{
				type = "interact",
				target = "registre_des_livraisons",
				scene = "c2_registre",
				label = { "Ouvrir le registre de livraisons", "Open the delivery book" },
			},
		},
		reward = { xp = 10200, ecus = 300 },
	},
	{
		id = "c2_07",
		title = { "Rallumer", "Lighting It Again" },
		level = 38,
		chasse = "chasse_cote",
		objectives = {
			{
				type = "talk",
				target = "port_de_mareval_capitaine",
				scene = "c2_orsa_phare",
				label = { "Entendre Orsa Venn", "Hear Orsa Venn out" },
			},
			{
				type = "talk",
				target = "port_de_mareval_pecheuse",
				scene = "c2_tilda_phare",
				label = { "Entendre Tilda", "Hear Tilda out" },
			},
			{
				type = "choose",
				target = "phare",
				scene = "c2_phare",
				at = "lanterne_du_phare",
				label = { "Décider, en haut du phare", "Decide, at the top of the lighthouse" },
			},
		},
		reward = { xp = 5300, ecus = 200 },
	},
	{
		id = "c2_08",
		title = { "L'homme qui revient", "The Man Who Comes Back" },
		level = 39,
		chasse = "chasse_cote",
		objectives = {
			{
				type = "talk",
				target = "port_marin",
				scene = "c2_barques",
				when = { "flag:phare=noir" },
				label = { "Rejoindre le patron Joss au quai", "Find Skipper Joss on the quay" },
			},
			{
				type = "talk",
				target = "port_marin",
				scene = "c2_pecheurs",
				when = { "flag:phare=rallume" },
				label = { "Rejoindre le patron Joss au quai", "Find Skipper Joss on the quay" },
			},
			{
				type = "interact",
				target = "voiture_du_quai",
				scene = "c2_ronan",
				label = { "Voir qui descend de la voiture", "See who steps out of the carriage" },
			},
			{
				type = "talk",
				target = "port_de_mareval_pecheuse",
				scene = "c2_chanson",
				label = { "Rester avec Tilda", "Stay with Tilda" },
			},
			{
				type = "talk",
				target = "val_daube_forgeron",
				scene = "c2_haldren",
				label = { "Rentrer chez Haldren", "Go home to Haldren" },
			},
		},
		reward = { xp = 12200, ecus = 350 },
	},
} :: any -- (le vérificateur de types se perd dans ces grandes tables ; les tests les contrôlent)

local scenes: { [string]: any } = {
	c2_brune = {
		at = "tour_commandante",
		who = "brune",
		lines = {
			a = {
				fr = "Te voilà. Une caravane part vers la côte. Elle porte du grain, du fil, et deux vieux qui n'ont jamais vu la mer.",
				en = "There you are. A caravan's leaving for the coast. Grain, thread, and two old folk who've never seen the sea.",
				choices = {
					{ fr = "Je les emmène.", en = "I'll take them.", next = "b" },
					{ fr = "Qu'est-ce qui les menace ?", en = "What's the danger?", next = "c" },
				},
			},
			b = {
				fr = "Bien. Rendez-vous à la Borne du Couchant. Et tu les ramènes à la mer, pas à peu près.",
				en = "Good. Meet them at the Sunset Stone. And you get them to the sea, not just near it.",
			},
			c = {
				fr = "La distance. Les gens pensent aux bandits. C'est l'ennui qui fait quitter la route, et là on se perd.",
				en = "The distance. People think of bandits. It's boredom that makes them leave the road, and then they're lost.",
				next = "b",
			},
		},
	},
	c2_borne = {
		at = "borne_du_couchant",
		who = "aymar",
		lines = {
			a = {
				fr = "La Tour t'envoie ? Regarde le tableau : douze escortes, huit rayées. Rayée, ça veut dire arrivée.",
				en = "The Tower sent you? Look at the board: twelve escorts, eight crossed out. Crossed out means arrived.",
				choices = {
					{ fr = "Et les quatre autres ?", en = "And the other four?", next = "b" },
				},
			},
			b = {
				fr = "En route. Je préfère le dire comme ça. Marche devant, les mules n'aiment pas qu'on les regarde par derrière.",
				en = "On their way. That's how I like to put it. Walk in front: mules hate being watched from behind.",
			},
		},
	},
	c2_arrivee = {
		at = "criee_de_mareval",
		who = "toi",
		lines = {
			a = {
				fr = "La mer, enfin. Les deux vieux s'arrêtent et ne disent rien. L'un prend la main de l'autre sans regarder.",
				en = "The sea, at last. The two old folk stop and say nothing. One takes the other's hand without looking.",
				next = "b",
			},
			b = {
				fr = "La criée affiche des prix à la craie. Le sel : deux écus. Le fil : trois fois ce qu'il vaut chez toi.",
				en = "The market chalks up its prices. Salt: two coins. Thread: three times what it's worth back home.",
			},
		},
	},
	c2_oreline = {
		at = "port_de_mareval_marchand",
		who = "oreline",
		lines = {
			a = {
				fr = "Tu comptes comme quelqu'un qui n'a jamais vécu loin de chez soi. Ici, le prix, c'est la distance.",
				en = "You count like someone who's never lived far from home. Here, distance is what you pay for.",
				choices = { { fr = "Montrez-moi.", en = "Show me.", next = "b" } },
			},
			b = {
				fr = "Dix écheveaux de lin, à crédit. À l'Anse, on raccommode les filets : Wenna les paiera trois fois mieux.",
				en = "Ten skeins of linen, on credit. At Gull Cove they mend nets: Wenna will pay three times as much.",
				effects = { { kind = "giveItem", item = "fil_lin", count = 10, claim = "credit" } },
				choices = {
					{ fr = "Et mon bénéfice ?", en = "And my profit?", next = "c" },
					{ fr = "J'y vais.", en = "I'm on my way.", next = "d" },
				},
			},
			c = {
				fr = "La moitié pour toi, l'autre pour moi. Le reste, c'est de la marche. La marche, on ne la paie jamais assez.",
				en = "Half for you, half for me. The rest is walking. Walking is never paid what it's worth.",
				next = "d",
			},
			d = {
				fr = "Mon père avait un bateau. Je le rachète, écheveau par écheveau. Ça avance. Lentement, mais ça avance.",
				en = "My father had a boat. I'm buying it back, skein by skein. It's getting there. Slowly, but it is.",
			},
		},
	},
	c2_wenna = {
		at = "anse_aux_mouettes_pecheuse",
		who = "wenna",
		lines = {
			a = {
				fr = "Du fil d'Oreline ? J'ai trois filets ouverts et des doigts qui s'impatientent.",
				en = "Oreline's thread? I've three torn nets and fingers that can't wait.",
				choices = {
					{
						fr = "Vendre les dix écheveaux.",
						en = "Sell her the ten skeins.",
						next = "b",
						requires = { "hasItem:fil_lin>=10" },
						effects = {
							{ kind = "takeItem", item = "fil_lin", count = 10, claim = "vente" },
						},
					},
					{
						fr = "Je n'ai plus tout le fil.",
						en = "I don't have all the thread any more.",
						next = "c",
						requires = { "!hasItem:fil_lin>=10" },
					},
				},
			},
			b = {
				fr = "Voilà le compte. Chaque port a son prix : le sel ici, le fer là-bas. Celui qui marche le mieux gagne.",
				en = "There's your count. Every port has its price: salt here, iron there. The best walker wins.",
			},
			c = {
				fr = "Alors quelqu'un d'autre l'a eu avant moi. Ça arrive. La prochaine fois, garde-le pour qui l'attend.",
				en = "Then someone got to it before me. It happens. Next time, save it for whoever's waiting for it.",
			},
		},
	},
	c2_orsa = {
		at = "port_de_mareval_capitaine",
		who = "orsa",
		lines = {
			a = {
				fr = "Oreline dit que tu portes les choses jusqu'au bout. C'est rare. Mes passeurs cherchent des gens comme ça.",
				en = "Oreline says you carry things all the way. That's rare. My ferrymen look for people like that.",
				choices = { { fr = "Que passez-vous ?", en = "What do you ferry?", next = "b" } },
			},
			b = {
				fr = "Du sel, du courrier, des gens qui ne veulent pas qu'on sache où ils vont. Nous ne demandons pas pourquoi.",
				en = "Salt, letters, people who'd rather nobody knew where they're going. We don't ask why.",
				next = "c",
			},
			c = {
				fr = "Nos barges sont à toi quand tu en as besoin. Si tu entends parler d'une voiture blanche, viens me le dire.",
				en = "Our barges are yours when you need them. If you hear of a white carriage, come and tell me.",
			},
		},
	},
	c2_dagur = {
		at = "anse_aux_mouettes_forgeron",
		who = "dagur",
		lines = {
			a = {
				fr = "Un livret de compagnon. Deux traces dedans. La tienne, c'est Haldren qui l'a commencée : je reconnais.",
				en = "A journeyman's book. Two marks in it. Haldren started yours: I'd know his hand.",
				choices = { { fr = "Vous le connaissez ?", en = "You know him?", next = "b" } },
			},
			b = {
				fr = "Trois ans à la même enclume. Il réparait à l'étain, toujours. Prends ce fer. L'eau de mer n'attend pas.",
				en = "Three years at one anvil. Always mended with tin, he did. Take this iron. Sea water won't wait.",
				effects = {
					{ kind = "giveItem", item = "fer_brut", count = 8, claim = "fer" },
					{ kind = "giveItem", item = "bois_cendre", count = 4, claim = "bois" },
				},
			},
		},
	},
	c2_gauchere = {
		at = "anse_aux_mouettes_forgeron",
		who = "dagur",
		lines = {
			a = {
				fr = "Plonge-la. Elle siffle, elle crache, elle se calme. Le sel entre dans le fer. Troisième feu : c'est toi.",
				en = "Dip it. It hisses, it spits, it settles. The salt goes into the iron. Third fire: that's you done.",
				choices = {
					{ fr = "Merci, maître Dagur.", en = "Thank you, Master Dagur.", next = "b" },
				},
			},
			b = {
				fr = "Dis-moi. La petite gauchère qui parlait tout le temps, chez Haldren. Elle forge toujours ?",
				en = "Tell me. The little left-handed girl at Haldren's, who never stopped talking. Still at the forge?",
				choices = {
					{
						fr = "Je ne connais pas de gauchère.",
						en = "I don't know any left-handed girl.",
						next = "c",
					},
					{ fr = "Elle s'appelait comment ?", en = "What was her name?", next = "d" },
				},
			},
			c = {
				fr = "... Ah. Haldren m'a écrit, une fois. Je n'ai pas ouvert la lettre. On s'habitue à une enveloppe.",
				en = "... Oh. Haldren wrote to me, once. I never opened the letter. You get used to an envelope.",
			},
			d = {
				fr = "Je l'appelais la Bavarde. Je ne retiens que les surnoms. Haldren m'a écrit, une fois. Je n'ai pas ouvert.",
				en = "I called her Chatterbox. I only remember nicknames. Haldren wrote to me once. I didn't open it.",
			},
		},
	},
	c2_journal = {
		at = "cale_ouverte",
		who = "toi",
		lines = {
			a = {
				fr = "Un journal gonflé d'eau, sous une poutre. Les dernières pages sont lisibles. La mer remonte déjà.",
				en = "A water-swollen log, under a beam. The last pages can still be read. The sea is creeping back.",
				next = "b",
			},
			b = {
				fr = "« Nuit noire. Pas de phare. On a cherché la lumière jusqu'au dernier moment. Si on rentre, on demandera à Ronan. »",
				en = '"Black night. No lighthouse. We looked for the light to the very end. If we get back, we\'ll ask Ronan."',
				choices = { { fr = "Refermer et remonter.", en = "Close it and climb out." } },
			},
		},
	},
	c2_tilda = {
		at = "port_de_mareval_pecheuse",
		who = "tilda",
		lines = {
			a = {
				fr = "Ronan ? C'est mon mari. Le gardien du phare. Il a éteint sa lampe, une nuit, et il n'est pas rentré.",
				en = "Ronan? That's my husband. The lighthouse keeper. He put out his lamp one night and never came home.",
				choices = {
					{
						fr = "Pourquoi l'a-t-il éteinte ?",
						en = "Why did he put it out?",
						next = "b",
					},
					{ fr = "Comment est-il ?", en = "What's he like?", next = "c" },
				},
			},
			b = {
				fr = "Il a dit : « On me l'a demandé. Des gens polis. » Il avait mis sa belle chemise, comme pour une visite.",
				en = 'He said, "I was asked to. Polite people." He\'d put on his good shirt, as if paying a call.',
				next = "d",
			},
			c = {
				fr = "Têtu, gentil, chante faux. Chaque soir on chantait sur la jetée. Depuis, je chante seule le premier couplet.",
				en = "Stubborn, kind, sings flat. Every evening we sang on the pier. Now I sing the first verse alone.",
				next = "d",
			},
			d = {
				fr = "Va voir le phare. Moi, je ne peux pas monter. Je compte les marches et je m'arrête à la douzième.",
				en = "Go to the lighthouse. I can't climb it. I count the steps and stop at the twelfth.",
			},
		},
	},
	c2_porte = {
		at = "pied_du_phare",
		who = "toi",
		lines = {
			a = {
				fr = "La porte n'est pas forcée. La clé est sur la table, à côté d'une assiette propre et d'une lettre pliée.",
				en = "The door hasn't been forced. The key lies on the table, by a clean plate and a folded letter.",
				choices = { { fr = "Lire la lettre.", en = "Read the letter.", next = "b" } },
			},
			b = {
				fr = "« Éteignez du troisième au cinquième jour, pour le repos des voyageurs. » Pas de nom. Un cachet de cire blanche.",
				en = '"Keep dark from the third to the fifth day, for the travellers\' rest." No name. A seal of white wax.',
			},
		},
	},
	c2_lampe = {
		at = "lanterne_du_phare",
		who = "toi",
		lines = {
			a = {
				fr = "La lampe est intacte, l'huile pleine. Personne n'a saboté. On a soufflé la mèche, avec soin, puis essuyé le verre.",
				en = "The lamp is whole, the oil full. No one broke it. Someone blew out the wick, gently, then wiped the glass.",
				next = "b",
			},
			b = {
				fr = "Sous les dalles, un courant d'air sent la marée et la cire. Des galeries, et quelqu'un y descend souvent.",
				en = "Beneath the slabs, a draught smells of tide and wax. Galleries, and someone goes down often.",
				choices = { { fr = "Chercher l'escalier.", en = "Look for the stairs." } },
			},
		},
	},
	c2_registre = {
		at = "registre_des_livraisons",
		who = "toi",
		lines = {
			a = {
				fr = "Derrière le Vieux Crabe-Roi, une niche sèche. Un gros livre de comptes, des caisses vides, de la cire.",
				en = "Past the Old Crab King, a dry alcove. A thick account book, empty crates, spots of wax.",
				choices = { { fr = "Tourner les pages.", en = "Turn the pages.", next = "b" } },
			},
			b = {
				fr = "« Une bougie. Chapelle de Y. » Puis la même ligne, le lendemain. Et le lendemain. Pendant douze ans.",
				en = '"One candle. Chapel of Y." The same line the next day. And the next. For twelve years.',
				next = "c",
			},
			c = {
				fr = "Toujours payée d'avance. Aucune date sautée, même les jours de tempête.",
				en = "Always paid in advance. Not a single date missed, not even on storm days.",
			},
		},
	},
	c2_orsa_phare = {
		at = "port_de_mareval_capitaine",
		who = "orsa",
		lines = {
			a = {
				fr = "Sois franc : tu veux le rallumer ? Les navires blancs lisent la même lumière que les pêcheurs.",
				en = "Be honest: you want to light it again? The white ships read the same light the fishermen do.",
				choices = {
					{ fr = "Et que transportent-ils ?", en = "What do they carry?", next = "b" },
				},
			},
			b = {
				fr = "Des gens qui ont peur, parfois. J'en cache un, ce mois-ci, sur une barge. S'il fait noir, il passe.",
				en = "People who are frightened, sometimes. I'm hiding one on a barge this month. In the dark, he gets by.",
				next = "c",
			},
			c = {
				fr = "S'il fait clair, on le voit. Je ne dis pas quoi faire. Je dis seulement ce que ça coûte.",
				en = "If it's lit, they'll see him. I'm not telling you what to do. I'm telling you the price.",
			},
		},
	},
	c2_tilda_phare = {
		at = "port_de_mareval_pecheuse",
		who = "tilda",
		lines = {
			a = {
				fr = "Si le phare reste noir, des barques se perdent. Je connais les hommes qui les mènent. Ils ont des enfants.",
				en = "If the lighthouse stays dark, boats go astray. I know the men who sail them. They have children.",
				choices = { { fr = "Et Ronan ?", en = "And Ronan?", next = "b" } },
			},
			b = {
				fr = "Ronan voulait qu'on rentre. Toujours. Pourtant il a éteint. Alors je ne sais plus ce qu'il voulait.",
				en = "Ronan wanted folk to come home. Always. And still he put it out. So I don't know what he wanted.",
				next = "c",
			},
			c = {
				fr = "Monte. Choisis en haut, là où la mer est grande. D'en bas, on ne voit que ses voisins.",
				en = "Go up. Choose at the top, where the sea looks wide. From down here you only see your neighbours.",
			},
		},
	},
	c2_phare = {
		at = "lanterne_du_phare",
		who = "toi",
		lines = {
			a = {
				fr = "La nuit est tombée. En bas, des lanternes de barques cherchent le large. Plus loin, trois voiles blanches.",
				en = "Night has fallen. Below, boat lanterns feel their way out to sea. Farther off, three white sails.",
				next = "v",
			},
			v = {
				who = "voix",
				fr = "Nous voyons loin, d'ici.",
				en = "We can see far from here.",
				next = "b",
			},
			b = {
				fr = "La mèche attend. La clé est dans ta main. Personne ne choisira à ta place.",
				en = "The wick is waiting. The key is in your hand. No one will choose for you.",
				choices = {
					{
						fr = "Rallumer : les pêcheurs rentrent, les voiles blanches aussi voient.",
						en = "Light it: the fishermen get home, and the white sails can see.",
						next = "rallume",
						effects = {
							{ kind = "setFlag", flag = "phare", value = "rallume" },
							{ kind = "reputation", city = "port_de_mareval", amount = 40 },
						},
					},
					{
						fr = "Laisser noir : le bateau caché passe, des barques se perdront.",
						en = "Leave it dark: the hidden boat slips by, some boats will be lost.",
						next = "noir",
						effects = {
							{ kind = "setFlag", flag = "phare", value = "noir" },
							{ kind = "reputation", city = "port_de_mareval", amount = -20 },
						},
					},
					{ fr = "Attendre encore un peu.", en = "Wait a little longer.", later = true },
				},
			},
			rallume = {
				fr = "La flamme prend. La lumière tourne sur l'eau et s'arrête, un instant, sur chaque barque. Une voile blanche aussi.",
				en = "The flame catches. The light sweeps the water and lingers on each boat. On a white sail too.",
			},
			noir = {
				fr = "Tu fermes la porte de la lampe. La mer reste noire. Une barge glisse sans bruit, quelque part en bas.",
				en = "You shut the lamp's little door. The sea stays black. Somewhere below, a barge slips by without a sound.",
			},
		},
	},
	c2_barques = {
		at = "port_marin",
		who = "joss",
		lines = {
			a = {
				fr = "Onze barques sorties, neuf rentrées. Le petit Lenn et son frère. On a cherché jusqu'au matin.",
				en = "Eleven boats out, nine back. Young Lenn and his brother. We searched till morning.",
				choices = {
					{
						fr = "C'est moi qui ai laissé le noir.",
						en = "I'm the one who left it dark.",
						next = "b",
					},
					{ fr = "Je suis désolé.", en = "I'm so sorry.", next = "c" },
				},
			},
			b = {
				fr = "... Tu as le courage de le dire. Ça ne les ramène pas. Mais je préfère le savoir que le deviner.",
				en = "... It takes courage to say it. It won't bring them back. But I'd rather know than guess.",
				next = "d",
			},
			c = {
				fr = "Oui. On l'est tous. Ça ne les ramène pas.",
				en = "Aye. We all are. It won't bring them back.",
				next = "d",
			},
			d = {
				fr = "Une voiture blanche est au quai. Elle ramène quelqu'un. Va voir, avant que Tilda la voie.",
				en = "A white carriage is on the quay. It's bringing someone back. Go, before Tilda sees it.",
			},
		},
	},
	c2_pecheurs = {
		at = "port_marin",
		who = "joss",
		lines = {
			a = {
				fr = "Onze barques sorties, onze rentrées. Les gars veulent te payer. On a fait un chapeau, il est lourd.",
				en = "Eleven boats out, eleven back. The lads want to pay you. We passed a hat round, and it's heavy.",
				choices = {
					{ fr = "Gardez-le pour Tilda.", en = "Keep it for Tilda.", next = "b" },
					{ fr = "Merci, je le prends.", en = "Thank you, I'll take it.", next = "c" },
				},
			},
			b = {
				fr = "Pour Tilda. Bien. Elle le refusera, puis elle achètera du sucre pour les gosses. On la connaît.",
				en = "For Tilda. Good. She'll refuse it, then buy sugar for the young ones. We know her.",
				next = "d",
			},
			c = {
				fr = "Il est à toi. Ici, on ne dit pas merci deux fois.",
				en = "It's yours. Round here, we don't say thank you twice.",
				next = "d",
			},
			d = {
				fr = "Une voiture blanche est au quai. Elle ramène quelqu'un. Va voir, avant que Tilda la voie.",
				en = "A white carriage is on the quay. It's bringing someone back. Go, before Tilda sees it.",
			},
		},
	},
	c2_ronan = {
		at = "voiture_du_quai",
		who = "ronan",
		lines = {
			a = {
				fr = "Bonjour. Excusez-moi, c'est bien ici, le phare ? On m'a dit que j'y travaillais. C'est très joli.",
				en = "Good morning. Excuse me, is this the lighthouse? I'm told I used to work there. It's very pretty.",
				choices = { { fr = "Ronan ? Et Tilda ?", en = "Ronan? And Tilda?", next = "b" } },
			},
			b = {
				fr = "Tilda. ... C'est un beau prénom. On m'a très bien soigné, vous savez. Je dors. Je ne fais plus de rêves.",
				en = "Tilda. ... A lovely name. They looked after me very well, you know. I sleep. I don't dream any more.",
				choices = {
					{
						fr = "Qu'avez-vous à la main ?",
						en = "What happened to your hand?",
						next = "c",
					},
				},
			},
			c = {
				fr = "Oh, ça ? Une petite brûlure, je suppose. Elle ne fait pas mal. Rien ne fait mal, c'est curieux.",
				en = "Oh, that? A little burn, I suppose. It doesn't hurt. Nothing hurts, which is odd.",
				next = "d",
			},
			d = {
				who = "toi",
				fr = "Il sourit, gentiment. La voiture repart, propre, sentant le linge. Sur la jetée, quelqu'un arrive en courant.",
				en = "He smiles, kindly. The carriage drives off, spotless, smelling of linen. Someone is running down the pier.",
			},
		},
	},
	c2_chanson = {
		at = "port_de_mareval_pecheuse",
		who = "tilda",
		lines = {
			a = {
				fr = "Il m'a demandé si je vendais du poisson. ... Assieds-toi. Ne dis rien.",
				en = "He asked me whether I sold fish. ... Sit down. Don't say anything.",
				choices = { { fr = "S'asseoir.", en = "Sit down.", next = "b" } },
			},
			b = {
				who = "toi",
				fr = "Elle chante. Elle chante juste. Au refrain, elle se tait, là où il reprenait. Elle attend.",
				en = "She sings. She sings true. At the chorus she stops, where he used to come in. She waits.",
				next = "c",
			},
			c = {
				who = "toi",
				fr = "Puis elle continue. Toute seule, jusqu'à la fin.",
				en = "Then she carries on. All alone, to the end.",
			},
		},
	},
	c2_haldren = {
		at = "val_daube_forgeron",
		who = "haldren",
		openings = { { requires = { "flag:phare=noir" }, node = "noir" } },
		lines = {
			a = {
				fr = "Ta chaise a quatre pieds, maintenant. J'ai réparé l'autre. À l'étain. Assieds-toi, tu as l'air d'un port.",
				en = "Your chair has four legs now. I mended the old one. With tin. Sit, you look like a whole harbour.",
				choices = {
					{ fr = "J'ai rallumé le phare.", en = "I lit the lighthouse.", next = "b" },
				},
			},
			noir = {
				fr = "Ta chaise a quatre pieds, maintenant. J'ai réparé l'autre. À l'étain. Assieds-toi, tu as l'air d'un port.",
				en = "Your chair has four legs now. I mended the old one. With tin. Sit, you look like a whole harbour.",
				choices = {
					{
						fr = "J'ai laissé le phare noir.",
						en = "I left the lighthouse dark.",
						next = "c",
					},
				},
			},
			b = {
				fr = "Une lumière, ça ne choisit pas qui elle guide. Toi, si. C'est lourd. Mange.",
				en = "A light doesn't choose who it guides. You did. That's heavy. Eat.",
				next = "d",
			},
			c = {
				fr = "Alors tu as choisi qui restait dehors. C'est lourd. Mange quand même.",
				en = "So you chose who stayed out there. That's heavy. Eat anyway.",
				next = "d",
			},
			d = {
				fr = "Dagur m'a demandé des nouvelles de quelqu'un, je suppose. Il demande toujours.",
				en = "Dagur asked after someone, I expect. He always does.",
				choices = {
					{
						fr = "D'une gauchère. Bavarde.",
						en = "A left-handed girl. A talker.",
						next = "e",
					},
				},
			},
			e = {
				fr = "... Il est tard. Le quatrième feu, c'est la vase. Va dormir. Reviens quand tes mains sauront.",
				en = "... It's late. The fourth fire is mud. Go to bed. Come back when your hands know.",
			},
		},
	},
} :: any

Chapitre2.quests = quests
Chapitre2.scenes = scenes

Chapitre2.noms = {
	aymar = { "Caravanier Aymar", "Aymar the Caravan Master" },
	oreline = { "Marchande Oreline", "Oreline the Trader" },
	wenna = { "Pêcheuse Wenna", "Wenna the Fisher" },
	orsa = { "Capitaine Orsa Venn", "Captain Orsa Venn" },
	dagur = { "Forgeron Dagur", "Dagur the Smith" },
	tilda = { "Tilda la Pêcheuse", "Tilda the Fisher" },
	joss = { "Patron Joss", "Skipper Joss" },
	ronan = { "Ronan, le gardien", "Ronan the Keeper" },
}

-- Lieux habités propres à ce chapitre. Identifiants à part : ceux de la carte (port_de_mareval, anse_aux_mouettes)
-- désignent encore les lieux de départ de l'ancien monde.
Chapitre2.centres = {
	cote_mareval = { x = -27450, z = 1000, fr = "Port-de-Mareval", en = "Port-de-Mareval" },
	cote_anse = { x = -25300, z = 11950, fr = "Anse-aux-Mouettes", en = "Gull Cove" },
}

-- `deplace` : la carte connaît déjà ce personnage, mais dans l'ancien lieu de départ ; l'histoire le fait venir sur
-- la côte (StoryService).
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

local marchand = person(
	"port_de_mareval_marchand",
	"cote_mareval",
	"Marchande Oreline",
	"Marchande",
	-27725,
	1237,
	true,
	"Tout se vend, à condition de marcher assez loin.",
	"Everything sells, if you walk far enough.",
	true
)
local forgeron = person(
	"anse_aux_mouettes_forgeron",
	"cote_anse",
	"Forgeron Dagur",
	"Forgeron",
	-25340,
	11930,
	false,
	"Le sel abîme tout, sauf le bon fer.",
	"Salt spoils everything, except good iron.",
	true
)
forgeron.forge = true

Chapitre2.gens = {
	marchand,
	forgeron,
	person(
		"anse_aux_mouettes_pecheuse",
		"cote_anse",
		"Pêcheuse Wenna",
		"Pêcheuse",
		-25280,
		11960,
		true,
		"Les mouettes crient avant la marée. Écoute-les.",
		"The gulls cry before the tide turns. Listen to them.",
		true
	),
	person(
		"port_de_mareval_capitaine",
		"cote_mareval",
		"Capitaine Orsa Venn",
		"Capitaine des Passeurs",
		-27695,
		1182,
		true,
		"La mer n'est à personne. C'est son seul défaut.",
		"The sea belongs to no one. That's her only fault.",
		true
	),
	person(
		"port_de_mareval_pecheuse",
		"cote_mareval",
		"Tilda la Pêcheuse",
		"Pêcheuse",
		-27712,
		976,
		true,
		"Le soir, je suis sur la jetée. Comme toujours.",
		"Evenings, I'm on the pier. As always.",
		true
	),
	person(
		"port_marin",
		"cote_mareval",
		"Patron Joss",
		"Patron pêcheur",
		-27736,
		1002,
		false,
		"Quand le phare tourne, on dort mieux. Même à terre.",
		"When the lighthouse turns, we sleep better. Even ashore."
	),
}

local function at(x: number, z: number, geste: string, fr: string, en: string): any
	return { x = x, z = z, geste = geste, fr = fr, en = en }
end

Chapitre2.points = {
	-- Route de l'Ouest, à travers la steppe
	borne_du_couchant = at(-7775, -1760, "regarder", "Borne du Couchant", "Sunset Stone"),
	convoi_1 = at(-11390, -3190, "suivre", "La caravane", "The caravan"),
	convoi_2 = at(-17060, -3390, "suivre", "La caravane", "The caravan"),
	convoi_3 = at(-21320, -6290, "suivre", "Col du Couchant", "Sunset Pass"),
	convoi_4 = at(-24420, -2740, "suivre", "La caravane", "The caravan"),
	convoi_5 = at(-26230, -610, "suivre", "Vue sur Mareval", "First sight of Mareval"),
	-- Port-de-Mareval
	criee_de_mareval = at(-27734, 1035, "regarder", "La criée", "The fish market"),
	voiture_du_quai = at(-27733, 1075, "regarder", "La voiture blanche", "The white carriage"),
	-- Cimetière des Nefs
	rocher_de_guet = at(-26500, 6540, "attendre", "Rocher de guet", "Lookout rock"),
	epave_1 = at(-26520, 6590, "regarder", "Épave", "Wreck"),
	epave_2 = at(-26550, 6610, "regarder", "Épave", "Wreck"),
	epave_3 = at(-26560, 6650, "regarder", "Épave", "Wreck"),
	cale_ouverte = at(-26590, 6640, "regarder", "La cale ouverte", "The open hold"),
	-- Phare des Brisants
	pied_du_phare = at(-27000, 3500, "regarder", "Phare des Brisants", "Breakers Lighthouse"),
	lanterne_du_phare = at(-27010, 3490, "travailler", "La grande lampe", "The great lamp"),
	registre_des_livraisons = at(-26990, 3520, "regarder", "Une niche sèche", "A dry alcove"),
	-- Remplaçant de la traversée des Galeries, quand il n'y a rien à chasser.
	passage_1 = at(-27040, 3540, "suivre", "Vanne basse", "Low sluice"),
	passage_2 = at(-27080, 3500, "suivre", "Deuxième vanne", "Second sluice"),
	passage_3 = at(-27040, 3460, "suivre", "Dernière vanne", "Last sluice"),
}

-- Retour offert à la fin d'une scène (drapeau `histoireSecours`) : les longs chemins déjà parcourus ne se refont pas à
-- pied. `when` : la première destination dont les conditions passent.
Chapitre2.retours = {
	c1_aube = { { x = -942, z = -975, y = 117 } }, -- la Tour, à Auréval
	c2_oreline = { { x = -25300, z = 11945, y = 3 } }, -- l'Anse-aux-Mouettes
	c2_wenna = { { x = -27480, z = 1045, y = 57 } }, -- Mareval
	c2_orsa = { { x = -25320, z = 11935, y = 3 } },
	c2_chanson = { { x = -250, z = 7150, y = 74 } }, -- le Val d'Aube
}

Chapitre2.reperes = {
	cimetiere_des_nefs = { x = -26550, z = 6610, radius = 130 },
	galeries_du_phare = { x = -27000, z = 3500, radius = 40 },
}

return Chapitre2
