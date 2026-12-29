--!strict
-- Prologue : « La nuit où le ciel s'est fêlé » (Val d'Aube, Brèchemoulin, niveaux 1 à 20).
-- La question : qu'est-ce qu'on fait le lendemain ? On répare, ensemble, avec ses mains.
-- Écriture : 160 caractères au plus par réplique, dans les deux langues (vérifié par les tests).
-- La voix ne ment jamais, n'explique rien, ne se nomme pas. Haldren évite les questions sur la marque.

-- Espèces du Val d'Aube, des plus douces aux plus dures (data/ReperesMonstresData). Les anciennes zones restent
-- acceptées : les monstres déjà en place les annoncent encore.
local PETITES_BETES = { "rainette_perlee", "mulot_meunier", "rives", "zone_rives" }
local BETES = {
	"gelatin",
	"rainette_perlee",
	"mulot_meunier",
	"herisson_des_digues",
	"corbeau_des_moulins",
	"faucon_des_digues",
	"loup_gris",
	"epouvantail_cendre",
	"rives",
	"zone_rives",
	"champs_de_sel",
	"zone_champs_de_sel",
}

local Ecriture = require("./Ecriture")

local Prologue = {}

Prologue.chapter = {
	id = "c0",
	title = { "La nuit où le ciel s'est fêlé", "The Night the Sky Cracked" },
}

local quests: { Ecriture.Quest } = {
	{
		-- L'ouverture filmée (PD §4) pourra poser elle-même le drapeau : le choix est alors déjà rempli.
		id = "c0_00",
		title = { "La Fête des Lueurs", "Festival of Glows" },
		level = 1,
		objectives = {
			{
				type = "choose",
				target = "lanterne",
				scene = "c0_fete",
				at = "val_daube_forgeron",
				label = { "Prendre ta lanterne chez Haldren", "Get your lantern from Haldren" },
			},
			{
				type = "interact",
				target = "lanterne_de_la_place",
				scene = "c0_lueur",
				label = { "Lâcher ta lanterne sur la place", "Release your lantern on the square" },
			},
		},
		reward = { xp = 60, ecus = 20 },
	},
	{
		id = "c0_01",
		title = { "La main bandée", "The Bandaged Hand" },
		level = 1,
		objectives = {
			{
				type = "talk",
				target = "val_daube_forgeron",
				scene = "c0_reveil",
				label = { "Écouter Haldren", "Hear Haldren out" },
			},
			{
				type = "interact",
				target = "four_de_mahaut",
				scene = "c0_mahaut",
				label = { "Aider Mahaut au fournil", "Help Mahaut at the bakehouse" },
			},
			{
				type = "interact",
				target = "poulailler_de_bastien",
				scene = "c0_bastien",
				label = { "Retrouver les poules de Bastien", "Find Bastien's hens" },
			},
			{
				type = "talk",
				target = "val_daube_nils",
				scene = "c0_nils",
				label = { "Voir comment va Nils", "See how Nils is doing" },
			},
			{
				type = "talk",
				target = "val_daube_doyenne",
				scene = "c0_odile",
				label = { "Rendre compte à Doyenne Odile", "Report to Elder Odile" },
			},
		},
		reward = { xp = 110, ecus = 30, consumables = { pain_cuit = 2 } },
	},
	{
		id = "c0_02",
		title = { "Le métal du colosse", "The Colossus's Metal" },
		level = 2,
		objectives = {
			{
				type = "talk",
				target = "val_daube_forgeron",
				scene = "c0_metal",
				label = { "Rejoindre Haldren à la forge", "Join Haldren at the forge" },
			},
			{
				type = "interact",
				target = "eclat_1",
				path = { "eclat_1", "eclat_2", "eclat_3" },
				label = { "Ramasser les éclats du colosse", "Pick up the colossus's shards" },
			},
			{
				type = "kill",
				target = "gelatin",
				-- Toute petite bête du Val compte : on ne laisse pas un joueur chercher la bonne.
				also = PETITES_BETES,
				count = 5,
				lien = "monstres",
				standIn = {
					type = "interact",
					target = "slime_1",
					path = { "slime_1", "slime_2", "slime_3" },
				},
				label = { "Chasser les slimes attirés", "Drive off the slimes" },
			},
			{
				type = "talk",
				target = "val_daube_forgeron",
				scene = "c0_eau",
				label = { "Apprendre le premier feu", "Learn the first fire" },
			},
			{
				type = "forge",
				target = "arme",
				lien = "forge",
				-- Enclume absente : Haldren la forge avec toi (la scène suivante parle de l'arme).
				standIn = { type = "interact", target = "enclume" },
				label = { "Forger ta première arme", "Forge your first weapon" },
			},
			{
				type = "talk",
				target = "val_daube_forgeron",
				scene = "c0_arme",
				label = { "Montrer ton arme à Haldren", "Show Haldren your weapon" },
			},
		},
		reward = { xp = 260, ecus = 40 },
	},
	{
		id = "c0_03",
		title = { "Le pain d'abord", "Bread First" },
		level = 4,
		objectives = {
			{
				type = "talk",
				target = "val_daube_doyenne",
				scene = "c0_soupe",
				label = { "Trouver Doyenne Odile", "Find Elder Odile" },
			},
			{
				type = "gather",
				target = "herbe_pale",
				-- Toute herbe sauvage compte : la pâle ne pousse pas partout, et la quête ne doit pas bloquer.
				kind = "herbe",
				count = 6,
				lien = "recolte",
				standIn = {
					type = "interact",
					target = "herbe_1",
					path = { "herbe_1", "herbe_2", "herbe_3" },
				},
				label = { "Cueillir six brins d'herbe", "Pick six sprigs of herbs" },
			},
			{
				type = "interact",
				target = "marmite",
				scene = "c0_marmite",
				label = { "Préparer la soupe du village", "Make soup for the village" },
			},
			{
				-- Le vrai geste de cuisine, au même chaudron (CuisineData.story.cookedAt).
				type = "interact",
				target = "marmite",
				lien = "cuisine",
				label = { "Cuisiner à la grande marmite", "Cook at the big pot" },
			},
			{
				type = "interact",
				target = "table_du_village",
				scene = "c0_table",
				label = { "Manger avec tout le monde", "Eat with everyone" },
			},
			{
				-- Le vrai repas partagé, à la même table (CuisineData.story.ateAt).
				type = "interact",
				target = "table_du_village",
				lien = "cuisine",
				label = { "Partager le plat à table", "Share the dish at the table" },
			},
		},
		reward = { xp = 520, ecus = 50, consumables = { ragout = 2 } },
	},
	{
		id = "c0_04",
		title = { "Trois toits", "Three Roofs" },
		level = 6,
		objectives = {
			{
				type = "talk",
				target = "val_daube_doyenne",
				scene = "c0_toits",
				label = { "Demander à Odile ce qui presse", "Ask Odile what can't wait" },
			},
			{
				type = "interact",
				target = "toit_de_bastien",
				scene = "c0_toit1",
				label = { "Réparer le toit de Bastien", "Mend Bastien's roof" },
			},
			{
				type = "interact",
				target = "toit_de_mahaut",
				scene = "c0_toit2",
				label = { "Réparer le toit du fournil", "Mend the bakehouse roof" },
			},
			{
				type = "interact",
				target = "toit_de_nils",
				scene = "c0_toit3",
				label = { "Réparer le toit de Nils", "Mend Nils's roof" },
			},
			{
				type = "rest",
				target = "banc_de_la_place",
				label = { "T'asseoir et regarder les toits", "Sit and look at the roofs" },
			},
		},
		reward = { xp = 560, ecus = 60 },
	},
	{
		id = "c0_05",
		title = { "La charrette de Nell", "Nell's Cart" },
		level = 8,
		objectives = {
			{
				type = "interact",
				target = "charrette_de_nell",
				scene = "c0_nell",
				label = { "Parler à Nell, près de sa charrette", "Talk to Nell by her cart" },
			},
			{
				type = "escort",
				target = "charrette_de_nell",
				path = { "route_1", "route_2", "route_3", "route_4", "route_5" },
				label = { "Escorter la farine", "Escort the flour" },
			},
			{
				type = "interact",
				target = "halle_aux_farines",
				scene = "c0_vente",
				label = { "Vendre la farine à la halle", "Sell the flour at the hall" },
			},
			{
				type = "talk",
				target = "brechemoulin_donneur",
				scene = "c0_ulric",
				label = { "Saluer Sergent Ulric", "Greet Sergeant Ulric" },
			},
		},
		reward = { xp = 1050, ecus = 120 },
	},
	{
		id = "c0_06",
		title = { "La cave qui respire", "The Cellar That Breathes" },
		level = 10,
		chasse = "chasse_loin",
		objectives = {
			{
				type = "talk",
				target = "brechemoulin_habitant",
				scene = "c0_cave",
				label = { "Voir la meunière Jorna", "See Jorna the miller" },
			},
			{
				type = "reach",
				target = "cave_qui_respire",
				label = { "Descendre sous le moulin", "Go down beneath the mill" },
			},
			{
				type = "dungeon",
				target = "cave_qui_respire",
				lien = "donjons",
				-- Tant que le donjon n'existe pas : les bêtes attirées autour du moulin, puis la porte de la cave.
				standIn = {
					type = "kill",
					target = "loup_gris",
					also = BETES,
					count = 8,
					-- Aucun repaire près du moulin : sans chasse à portée, la porte de la cave.
					lien = "chasse_loin",
					standIn = { type = "interact", target = "porte_de_la_cave" },
				},
				label = { "Dégager la cave", "Clear the cellar" },
			},
		},
		reward = { xp = 850, ecus = 70 },
	},
	{
		id = "c0_07",
		title = { "Le Dormeur", "The Sleeper" },
		level = 11,
		chasse = "chasse_loin",
		objectives = {
			{
				type = "interact",
				target = "fond_de_la_cave",
				scene = "c0_gamelle",
				-- Choix déjà fait au fond du donjon : plus personne ne souffle derrière ce mur.
				when = { "!flag:dormeur" },
				label = { "Regarder au fond", "Look at the back" },
			},
			{
				type = "choose",
				target = "dormeur",
				scene = "c0_dormeur",
				at = "le_dormeur",
				label = { "Décider du sort du Dormeur", "Decide the Sleeper's fate" },
			},
			{
				type = "talk",
				target = "brechemoulin_habitant",
				scene = "c0_apres",
				label = { "Retrouver Jorna", "Go back to Jorna" },
			},
		},
		reward = { xp = 850, ecus = 80 },
	},
	{
		id = "c0_08",
		title = { "Le premier livre", "The First Book" },
		level = 12,
		objectives = {
			{
				type = "talk",
				target = "val_daube_forgeron",
				scene = "c0_livre",
				label = { "Répondre à la question de Haldren", "Answer Haldren's question" },
			},
			{
				type = "class",
				target = "livre",
				label = { "Ouvrir ton livre de classe", "Open your class book" },
			},
		},
		reward = { xp = 1400, ecus = 100 },
	},
	{
		id = "c0_09",
		title = { "La lumière dans ta main", "The Light in Your Hand" },
		level = 14,
		objectives = {
			{
				type = "rest",
				target = "lit_de_la_forge",
				label = { "Dormir sous le toit de la forge", "Sleep in the forge loft" },
			},
			{
				type = "useMark",
				target = "fenetre_de_la_forge",
				scene = "c0_secret",
				label = { "Suivre la lumière de ta main", "Follow the light in your hand" },
			},
			{
				type = "talk",
				target = "val_daube_nils",
				scene = "c0_nuit",
				label = { "Parler à Nils, qui ne dort pas", "Talk to Nils, who isn't asleep" },
			},
		},
		reward = { xp = 1600, ecus = 100 },
	},
	{
		id = "c0_10",
		title = { "La route de la capitale", "The Road to the Capital" },
		level = 16,
		objectives = {
			{
				type = "talk",
				target = "val_daube_forgeron",
				scene = "c0_depart",
				label = { "Dire au revoir à Haldren", "Say goodbye to Haldren" },
			},
			{
				type = "talk",
				target = "brechemoulin_passeur",
				scene = "c0_mule",
				label = { "Emprunter la mule de Nell", "Borrow Nell's mule" },
			},
			{
				type = "interact",
				target = "tour_de_haute_garde",
				scene = "c0_vue",
				label = { "Monter voir la plaine", "Climb up and see the plain" },
			},
			{
				type = "interact",
				target = "registre_de_la_porte",
				scene = "c0_registre",
				label = {
					"Te présenter à la porte d'Auréval",
					"Present yourself at Auréval's gate",
				},
			},
			{
				type = "interact",
				target = "grand_portrait",
				scene = "c0_portrait",
				label = { "Descendre la grande avenue", "Walk down the great avenue" },
			},
		},
		reward = { xp = 2000, ecus = 200 },
	},
}

local function book(fr: string, en: string, class: string): Ecriture.Choice
	return {
		fr = fr,
		en = en,
		next = "livret",
		effects = { { kind = "giveBook", class = class, claim = "livre" } },
	}
end

-- Un toit : du bois, du fer pour les clous, ou du travail. Le travail est toujours possible.
local function roof(at: string, who: string, a: Ecriture.Text, b: Ecriture.Text): Ecriture.Scene
	return {
		at = at,
		who = who,
		lines = {
			a = {
				fr = a.fr,
				en = a.en,
				choices = {
					{
						fr = "Donner huit bois de cendre.",
						en = "Give eight ashwood.",
						next = "b",
						requires = { "hasItem:bois_cendre>=8" },
						effects = {
							{ kind = "takeItem", item = "bois_cendre", count = 8, claim = "don" } :: Ecriture.Effect,
							{ kind = "giveXp", amount = 60, claim = "merci" },
						},
					} :: Ecriture.Choice,
					{
						fr = "Donner quatre fers, pour les clous.",
						en = "Give four iron, for the nails.",
						next = "b",
						requires = { "hasItem:fer_brut>=4" },
						effects = {
							{ kind = "takeItem", item = "fer_brut", count = 4, claim = "don" } :: Ecriture.Effect,
							{ kind = "giveXp", amount = 60, claim = "merci" },
						},
					},
					{
						fr = "Donner une heure de bras.",
						en = "Give an hour's work.",
						next = "b",
						effects = { { kind = "giveXp", amount = 40, claim = "merci" } },
					},
				},
			},
			b = { fr = b.fr, en = b.en },
		},
	}
end

local scenes: { [string]: Ecriture.Scene } = {
	c0_fete = {
		at = "val_daube_forgeron",
		who = "haldren",
		lines = {
			a = {
				fr = "Tiens. J'ai repris la couture ce matin. Elle éclaire. C'est tout ce qu'on lui demande.",
				en = "Here. I fixed the seam this morning. It gives light. That's all anyone asks of it.",
				choices = { { fr = "Merci, Haldren.", en = "Thank you, Haldren.", next = "b" } },
			},
			b = {
				fr = "Choisis ton ruban, maintenant. Pour qui allumes-tu ta lueur, cette année ?",
				en = "Now pick your ribbon. Who are you lighting your glow for, this year?",
				choices = {
					{
						fr = "Quelqu'un de ma famille.",
						en = "Someone in my family.",
						next = "famille",
						effects = { { kind = "setFlag", flag = "lanterne", value = "famille" } },
					} :: Ecriture.Choice,
					{
						fr = "Un ami.",
						en = "A friend.",
						next = "ami",
						effects = { { kind = "setFlag", flag = "lanterne", value = "ami" } },
					},
					{
						fr = "Un animal.",
						en = "An animal.",
						next = "animal",
						effects = { { kind = "setFlag", flag = "lanterne", value = "animal" } },
					},
					{
						fr = "Quelqu'un que je n'ai pas encore perdu.",
						en = "Someone I haven't lost yet.",
						next = "personne",
						effects = { { kind = "setFlag", flag = "lanterne", value = "personne" } },
					},
				},
			},
			famille = {
				fr = "Alors fais un nœud double. Ceux-là, on ne les laisse pas s'envoler.",
				en = "Then tie it twice. Those are the ones you don't let blow away.",
			},
			ami = {
				fr = "Un ami. J'en ai eu un. Allez, file, la place se remplit.",
				en = "A friend. I had one of those. Go on, the square's filling up.",
			},
			animal = {
				fr = "Elle ira jusqu'à lui. Les bêtes savent suivre une lumière. Mieux que nous.",
				en = "It'll find its way. Animals know how to follow a light. Better than we do.",
			},
			personne = {
				fr = "Drôle de réponse. Garde-la. C'est la meilleure de la soirée.",
				en = "Odd answer. Hold on to it. It's the best one I've heard tonight.",
			},
		},
	},
	c0_lueur = {
		at = "lanterne_de_la_place",
		who = "toi",
		lines = {
			a = {
				who = "nils",
				fr = "Lâche-la, lâche-la ! La mienne est déjà plus haute que le clocher !",
				en = "Let go, let go! Mine's already higher than the bell tower!",
				choices = {
					{ fr = "Lâcher la lanterne.", en = "Let the lantern go.", next = "b" },
				},
			},
			b = {
				fr = "Elle monte avec des centaines d'autres. La cloche fêlée sonne : une note fausse, et belle.",
				en = "It rises with hundreds of others. The cracked bell rings: one wrong note, and a lovely one.",
				next = "c",
			},
			c = {
				fr = "Puis plus un bruit. Toutes les lueurs s'éteignent d'un coup. Une ligne d'or fend le ciel.",
				en = "Then not a sound. Every glow goes out at once. A line of gold splits the sky.",
				next = "d",
			},
			d = {
				fr = "Quelque chose d'immense tombe sur la place, les bras ouverts. Un éclat d'or te traverse la main.",
				en = "Something enormous falls toward the square, arms open. A golden shard goes through your hand.",
				next = "e",
			},
			e = {
				who = "voix",
				fr = "Pas toi. Pas maintenant. Ferme la main.",
				en = "Not you. Not now. Close your hand.",
				choices = { { fr = "Fermer la main.", en = "Close your hand.", next = "f" } },
			},
			f = {
				fr = "Le géant est rejeté sur la colline. Sa main se referme en touchant le sol. La tienne s'allume.",
				en = "The giant is thrown back onto the hill. Its hand closes as it lands. Yours begins to glow.",
			},
		},
	},
	c0_reveil = {
		at = "val_daube_forgeron",
		who = "haldren",
		lines = {
			a = {
				fr = "Ne bouge pas. Ça ne saigne plus. Ça brille, c'est tout.",
				en = "Hold still. It's stopped bleeding. It's only glowing now.",
				choices = {
					{ fr = "Qu'est-ce que c'est ?", en = "What is it?", next = "b" } :: Ecriture.Choice,
					{ fr = "J'ai entendu une voix.", en = "I heard a voice.", next = "c" },
				},
			},
			b = {
				fr = "Une marque. Trente et une mains comme ça, rien qu'au village. La tienne. Celle de Nils.",
				en = "A mark. Thirty-one hands like that, in this village alone. Yours. Nils's.",
				choices = {
					{ fr = "Tu en avais déjà vu ?", en = "Had you seen one before?", next = "d" } :: Ecriture.Choice,
					{ fr = "Je fais quoi, maintenant ?", en = "What do I do now?", next = "e" },
				},
			},
			c = {
				fr = "On entend toutes sortes de choses, ces nuits-là. Et... qu'est-ce qu'elle disait ?",
				en = "You hear all sorts of things on a night like that. And... what did it say?",
				choices = { { fr = "De fermer la main.", en = "To close my hand.", next = "c2" } },
			},
			c2 = {
				fr = "Alors garde-la fermée. Pour aujourd'hui.",
				en = "Then keep it closed. For today.",
				next = "e",
			},
			d = {
				fr = "J'ai bandé beaucoup de mains. Tourne la tienne. Voilà. C'est serré.",
				en = "I've bandaged a lot of hands. Turn yours over. There. That'll hold.",
				next = "e",
			},
			e = {
				fr = "On ne reste pas couché un lendemain pareil. Mahaut, Bastien, Nils. Va voir ce qu'il leur faut.",
				en = "A morning like this isn't for lying down. Mahaut, Bastien, Nils. See what they need.",
			},
		},
	},
	c0_mahaut = {
		at = "four_de_mahaut",
		who = "mahaut",
		lines = {
			a = {
				fr = "Le four tient debout, et c'est ma main qui fait de la lumière. Pratique, pour surveiller le pain.",
				en = "The oven's standing, and it's my hand that's lit up. Handy, for keeping an eye on the bread.",
				choices = {
					{
						fr = "Je t'aide à dégager la porte.",
						en = "Let me help clear the door.",
						next = "b",
					},
				},
			},
			b = {
				fr = "À deux, ça va. Pousse. Là ! Sens-moi ça. Les géants peuvent tomber, on mange quand même.",
				en = "Two of us can do it. Push. There! Smell that. Giants may fall, folk still eat.",
			},
		},
	},
	c0_bastien = {
		at = "poulailler_de_bastien",
		who = "bastien",
		lines = {
			a = {
				fr = "Mes poules sont parties au premier craquement. Plus de tête que nous. Tu entends, sous la planche ?",
				en = "My hens left at the first crack. More sense than us. Hear that, under the board?",
				choices = { { fr = "Soulever la planche.", en = "Lift the board.", next = "b" } },
			},
			b = {
				fr = "Cinq, six... Et la septième qui pond, en plein malheur. Dis à Odile que je n'ai besoin de rien. Presque.",
				en = "Five, six... and the seventh laying an egg, today of all days. Tell Odile I need nothing. Nearly.",
			},
		},
	},
	c0_nils = {
		at = "val_daube_nils",
		who = "nils",
		lines = {
			a = {
				fr = "Je n'ai pas pleuré. C'est la poussière.",
				en = "I wasn't crying. It's the dust.",
				choices = {
					{
						fr = "Bien sûr. Il y en a partout.",
						en = "Of course. It's everywhere.",
						next = "b",
					} :: Ecriture.Choice,
					{ fr = "Moi, j'ai eu peur.", en = "I was scared.", next = "c" },
				},
			},
			b = {
				fr = "Elle fait de la lumière sous la couverture. J'arrive à lire avec. Enfin, je regarde les images.",
				en = "It glows under the blanket. I can read by it. Well. I look at the pictures.",
				next = "d",
			},
			c = {
				fr = "Toi aussi ? ... Ne le dis pas à Haldren. Il lui faut des apprentis courageux.",
				en = "You too? ... Don't tell Haldren. He needs brave apprentices.",
				next = "d",
			},
			d = {
				fr = "Un jour, je forgerai comme toi. Regarde. J'ai déjà la main.",
				en = "One day I'll be a smith like you. Look. I've already got the hand for it.",
			},
		},
	},
	c0_odile = {
		at = "val_daube_doyenne",
		who = "odile",
		lines = {
			a = {
				fr = "Trente et une mains. J'ai compté deux fois. Que des gens que j'ai vus naître.",
				en = "Thirty-one hands. I counted twice. All of them people I watched being born.",
				choices = {
					{
						fr = "Qu'est-ce qu'on dit aux autres ?",
						en = "What do we tell the rest?",
						next = "b",
					},
				},
			},
			b = {
				fr = "Qu'on a faim, froid, et trois toits ouverts. Le reste attendra. Haldren te cherche, je crois.",
				en = "That we're hungry, cold, and three roofs short. The rest can wait. Haldren wants you, I think.",
			},
		},
	},
	c0_metal = {
		at = "val_daube_forgeron",
		who = "haldren",
		lines = {
			a = {
				fr = "Le géant est couché sur la colline. Certains prient devant, d'autres lui jettent des pierres. Moi, j'ai vu du bon métal.",
				en = "The giant's lying on the hill. Some folk pray to it, some throw stones. Me, I saw good metal.",
				choices = { { fr = "On peut y toucher ?", en = "Can we touch it?", next = "b" } },
			},
			b = {
				fr = "Ramasse ce qui s'est détaché. Rien d'autre. Et laisse sa main tranquille.",
				en = "Take what's come loose. Nothing else. And leave its hand alone.",
				choices = {
					{ fr = "Pourquoi sa main ?", en = "Why its hand?", next = "c" } :: Ecriture.Choice,
					{ fr = "Compris.", en = "Understood." },
				},
			},
			c = {
				fr = "Parce qu'elle est fermée.",
				en = "Because it's closed.",
			},
		},
	},
	c0_eau = {
		at = "val_daube_forgeron",
		who = "haldren",
		lines = {
			a = {
				fr = "Le premier feu, c'est l'eau. On croit que tout se joue dans la flamme. Non. C'est quand on la quitte.",
				en = "The first fire is water. People think it all happens in the flame. No. It's when you leave it.",
				choices = { { fr = "Montre-moi.", en = "Show me.", next = "b" } },
			},
			b = {
				fr = "Écoute le métal. D'abord il crie. Après, il chante. Tu le sors quand il chante. Ni avant, ni après.",
				en = "Listen to the metal. First it screams. Then it sings. You lift it when it sings. Not before, not after.",
				choices = { { fr = "J'entends.", en = "I can hear it.", next = "c" } },
			},
			c = {
				fr = "Prends ce fer et ce bois. Forge ce qui te ressemble. Et donne-lui un nom, sinon tu l'oublieras dans un fossé.",
				en = "Take this iron, and this wood. Forge something like you. And name it, or you'll leave it in a ditch.",
				effects = {
					{ kind = "giveItem", item = "fer_brut", count = 8 } :: Ecriture.Effect,
					{ kind = "giveItem", item = "bois_cendre", count = 4 },
				},
			},
		},
	},
	c0_arme = {
		at = "val_daube_forgeron",
		who = "haldren",
		lines = {
			a = {
				fr = "Fais voir. La garde penche un peu. Tant mieux. On saura que c'est toi.",
				en = "Let's see. The guard leans a little. Good. They'll know it's yours.",
				choices = {
					{ fr = "Merci, Haldren.", en = "Thank you, Haldren." } :: Ecriture.Choice,
					{
						fr = "Et cette petite tasse, là-haut ?",
						en = "What about that little cup, up there?",
						next = "b",
					},
				},
			},
			b = {
				fr = "C'est une tasse.",
				en = "It's a cup.",
				choices = {
					{ fr = "Elle est recousue d'or.", en = "It's mended with gold.", next = "c" },
				},
			},
			c = {
				fr = "... Ton arme mérite une meilleure lumière. Va donc la regarder dehors.",
				en = "... Your weapon deserves better light than this. Go and look at it outside.",
			},
		},
	},
	c0_soupe = {
		at = "val_daube_doyenne",
		who = "odile",
		lines = {
			a = {
				fr = "On a peur, on a froid, et chacun mange dans son coin. Le coin, ça s'arrête ce soir.",
				en = "We're scared, we're cold, and everyone's eating alone. The alone part ends tonight.",
				choices = {
					{ fr = "Qu'est-ce qu'il te faut ?", en = "What do you need?", next = "b" },
				},
			},
			b = {
				fr = "De l'herbe, six brins. La pâle, si tu en trouves : elle pique un peu. Comme moi. La marmite est sur la place.",
				en = "Herbs, six sprigs. Pale ones, if you find any: a bit sharp. So am I. The pot's on the square.",
			},
		},
	},
	c0_marmite = {
		at = "marmite",
		who = "toi",
		lines = {
			a = {
				fr = "L'eau frémit. Odile a déjà mis le sel, un os, et une carotte qui a dû connaître son grand-père.",
				en = "The water's simmering. Odile has added salt, a bone, and a carrot older than some of the guests.",
				choices = {
					{
						fr = "Verser les six brins d'herbe pâle.",
						en = "Add the six sprigs of pale herb.",
						next = "b",
						requires = { "hasItem:herbe_pale>=6" },
						effects = { { kind = "takeItem", item = "herbe_pale", count = 6 } },
					} :: Ecriture.Choice,
					{
						fr = "Piocher dans le panier d'Odile.",
						en = "Help yourself from Odile's basket.",
						next = "b",
						requires = { "!hasItem:herbe_pale>=6" },
					},
				},
			},
			b = {
				who = "mahaut",
				fr = "J'ai quinze pains et demi. Le demi, c'est Nils.",
				en = "I've got fifteen loaves and a half. The half was Nils.",
			},
		},
	},
	c0_table = {
		at = "table_du_village",
		who = "toi",
		lines = {
			a = {
				who = "odile",
				fr = "Assieds-toi. Non, pas au bout. Personne ne mange au bout, ce soir.",
				en = "Sit. No, not at the end. Nobody eats at the end tonight.",
				choices = {
					{
						fr = "Te glisser près de Haldren.",
						en = "Squeeze in by Haldren.",
						next = "haldren",
					} :: Ecriture.Choice,
					{ fr = "Te glisser près de Nils.", en = "Squeeze in by Nils.", next = "nils" },
				},
			},
			haldren = {
				fr = "Haldren te passe le sel sans un mot. Il mange d'une seule main. L'autre reste sous la table, gantée.",
				en = "Haldren passes you the salt without a word. He eats one-handed. The other stays under the table, gloved.",
				next = "c",
			},
			nils = {
				fr = "Nils a mis sa marque sous son bol. « Regardez, ma soupe brille ! » Même Bastien rit.",
				en = 'Nils has put his mark under his bowl. "Look, my soup\'s glowing!" Even Bastien laughs.',
				next = "c",
			},
			c = {
				who = "odile",
				fr = "Trente et une mains qui brillent autour d'une table. Il y a pire, comme bougies.",
				en = "Thirty-one glowing hands around one table. I've seen worse candles.",
			},
		},
	},
	c0_toits = {
		at = "val_daube_doyenne",
		who = "odile",
		lines = {
			a = {
				fr = "Trois toits ouverts, et de la pluie demain. Du bois, du fer ou des bras : je prends tout.",
				en = "Three roofs open, and rain tomorrow. Wood, iron, or your back: I'll take any of it.",
				choices = { { fr = "Je commence par Bastien.", en = "I'll start with Bastien." } },
			},
		},
	},
	c0_toit1 = roof("toit_de_bastien", "bastien", {
		fr = "Par ce trou, je voyais les étoiles, cette nuit. C'est joli. C'est surtout humide.",
		en = "I could see the stars through that hole last night. Pretty. Mostly damp.",
	}, {
		fr = "Voilà. Les poules te remercient. Elles ne sont pas rentrées, mais le cœur y est.",
		en = "There. The hens say thank you. They haven't come back in, but they mean it.",
	}),
	c0_toit2 = roof("toit_de_mahaut", "mahaut", {
		fr = "Si l'eau entre, la farine colle. Si la farine colle, tout le village fait la tête.",
		en = "If the water gets in, the flour sticks. If the flour sticks, the whole village sulks.",
	}, {
		fr = "C'est droit ! Bon, presque droit. Tu auras la première miche demain. La chaude.",
		en = "It's straight! Well. Nearly. First loaf's yours tomorrow. The hot one.",
	}),
	c0_toit3 = roof("toit_de_nils", "nils", {
		fr = "Moi je tiens l'échelle. C'est le travail le plus important. C'est Haldren qui l'a dit.",
		en = "I'll hold the ladder. It's the most important job. Haldren said so.",
	}, {
		fr = "Demain il va pleuvoir et je serai dans mon lit et je n'aurai même pas mouillé.",
		en = "Tomorrow it's going to rain and I'll be in bed and I won't even be wet.",
	}),
	c0_nell = {
		at = "charrette_de_nell",
		who = "nell",
		lines = {
			a = {
				fr = "Vingt sacs, une mule, et personne derrière pour pousser. Tu marches, toi ? Alors tu es de la maison.",
				en = "Twenty sacks, one mule, and nobody behind to push. Can you walk? Then you're hired.",
				choices = { { fr = "Je viens avec toi.", en = "I'm coming with you.", next = "b" } },
			},
			b = {
				fr = "La mule s'appelle Duchesse. Ne lui dis jamais qu'elle est vieille. Elle s'assoit.",
				en = "The mule's called Duchess. Never tell her she's old. She sits down.",
			},
		},
	},
	c0_vente = {
		at = "halle_aux_farines",
		who = "nell",
		lines = {
			a = {
				fr = "Lis-moi l'ardoise, tu veux ? Le prix. J'ai... le soleil dans les yeux.",
				en = "Read me the slate, would you? The price. I've got... the sun in my eyes.",
				choices = {
					{ fr = "Douze écus le sac.", en = "Twelve crowns a sack.", next = "b" } :: Ecriture.Choice,
					{
						fr = "On est à l'ombre, Nell.",
						en = "We're in the shade, Nell.",
						next = "c",
					},
				},
			},
			b = {
				fr = "Douze ! La semaine d'avant, c'était neuf. Le ciel se fend et la farine monte. Tiens, ta part.",
				en = "Twelve! It was nine the week before. The sky cracks and flour goes up. Here, your share.",
				effects = {
					{ kind = "giveItem", item = "farine_cendre", count = 4, claim = "part" },
				},
			},
			c = {
				fr = "... Oui. Bon. Dis-moi le chiffre, et on n'en parle plus.",
				en = "... Yes. Well. Just tell me the number, and we'll say no more about it.",
				choices = {
					{ fr = "Douze écus le sac.", en = "Twelve crowns a sack.", next = "b" },
				},
			},
		},
	},
	c0_ulric = {
		at = "brechemoulin_donneur",
		who = "ulric",
		lines = {
			a = {
				fr = "Encore une main bandée. La onzième aujourd'hui. Il y a des gens qui les comptent, tu sais.",
				en = "Another bandaged hand. That's eleven today. There are people counting them, you know.",
				choices = { { fr = "Quels gens ?", en = "What people?", next = "b" } },
			},
			b = {
				fr = "Bien habillés. Très polis. Je n'ai pas demandé plus. Va voir la meunière, elle ne dort plus.",
				en = "Well dressed. Very polite. I didn't ask further. Go see the miller, she's stopped sleeping.",
			},
		},
	},
	c0_cave = {
		at = "brechemoulin_habitant",
		who = "jorna",
		lines = {
			a = {
				fr = "Descends trois marches et écoute. Ça respire. Mon mari ronflait moins fort, et pourtant.",
				en = "Go down three steps and listen. It's breathing. My husband snored quieter, and that's saying something.",
				choices = { { fr = "Depuis quand ?", en = "Since when?", next = "b" } },
			},
			b = {
				fr = "Oh, ça, depuis toujours. Mais ça dormait. Depuis la nuit du ciel, ça se retourne.",
				en = "Oh, always. But it used to sleep. Since the night of the sky, it's been turning over.",
				choices = {
					{ fr = "Depuis toujours ?", en = "Always?", next = "c" } :: Ecriture.Choice,
					{ fr = "Je descends voir.", en = "I'll go down and look." },
				},
			},
			c = {
				fr = "J'ai dit ça ? Je suis fatiguée. Va voir, tu veux ? Doucement. Je veux dire : fais attention.",
				en = "Did I say that? I'm tired. Go and look, will you? Gently. I mean: carefully.",
			},
		},
	},
	c0_gamelle = {
		at = "fond_de_la_cave",
		who = "toi",
		lines = {
			a = {
				fr = "Au fond, une gamelle propre. Un reste de farine et de miel. Quelqu'un descend ici tous les soirs.",
				en = "At the back, a clean bowl. A little flour and honey left. Someone comes down here every night.",
				next = "b",
			},
			b = {
				fr = "Derrière le mur, le souffle. Lent. Chaud. Il sent le pain.",
				en = "Behind the wall, the breathing. Slow. Warm. It smells of bread.",
			},
		},
	},
	c0_dormeur = {
		at = "le_dormeur",
		who = "toi",
		lines = {
			a = {
				fr = "Il remplit toute la salle. Un éclat d'or est planté dans son flanc. Il souffle dessus, comme sur une bougie.",
				en = "It fills the whole room. A golden shard is stuck in its side. It's blowing on it, like a candle.",
				next = "b",
			},
			b = {
				who = "jorna",
				fr = "Il ne m'a jamais rien fait. Mais s'il se retourne encore, le moulin tombe, et la ville ne mange plus.",
				en = "He's never done me any harm. But if he turns over again the mill comes down, and the town goes hungry.",
				choices = {
					{
						fr = "L'achever, vite et bien.",
						en = "End it, quick and clean.",
						next = "tue",
						effects = {
							{ kind = "setFlag", flag = "dormeur", value = "tue" } :: Ecriture.Effect,
							{ kind = "giveItem", item = "lingot_fer", count = 4 },
							{ kind = "reputation", city = "brechemoulin", amount = 20 },
						},
					} :: Ecriture.Choice,
					{
						fr = "Ouvrir le mur et le laisser partir.",
						en = "Open the wall and let him go.",
						next = "libre",
						effects = { { kind = "setFlag", flag = "dormeur", value = "libre" } },
					},
					{ fr = "Il me faut un moment.", en = "I need a moment.", later = true },
				},
			},
			tue = {
				fr = "Cela se fait sans bruit. Jorna garde la main sur son front jusqu'au bout. En haut, les meules repartent.",
				en = "It's done without a sound. Jorna keeps a hand on his brow to the end. Above, the millstones start again.",
			},
			libre = {
				fr = "Il creuse droit devant lui, sans se presser, vers le nord. La cave s'effondre derrière, et la farine avec.",
				en = "He digs straight ahead, in no hurry, toward the north. The cellar falls in behind him, flour and all.",
			},
		},
	},
	c0_apres = {
		at = "brechemoulin_habitant",
		who = "jorna",
		start = "tue",
		openings = { { requires = { "flag:dormeur=libre" }, node = "libre" } },
		lines = {
			tue = {
				fr = "Le moulin tourne. C'est ce que je voulais. C'est drôle, je n'arrive toujours pas à dormir.",
				en = "The mill's turning. That's what I wanted. Funny. I still can't sleep.",
				choices = {
					{
						fr = "Tu descendais le nourrir.",
						en = "You used to feed him.",
						next = "tue2",
					} :: Ecriture.Choice,
					{ fr = "Repose-toi, Jorna.", en = "Get some rest, Jorna." },
				},
			},
			tue2 = {
				fr = "Farine et miel. Il aimait le miel. ... Tiens, prends ce pain. J'en ai fait trop. J'en fais toujours trop.",
				en = "Flour and honey. He liked honey. ... Here, take this bread. I made too much. I always make too much.",
			},
			libre = {
				fr = "Plus de cave, une semaine de farine sous les pierres, et la moitié de la ville qui râle.",
				en = "No cellar, a week's flour under the rubble, and half the town grumbling at me.",
				choices = { { fr = "Tu regrettes ?", en = "Do you regret it?", next = "libre2" } },
			},
			libre2 = {
				fr = "J'ai dormi, tu sais. Toute la nuit. Je ne savais plus que c'était si long.",
				en = "I slept, you know. The whole night. I'd forgotten how long they are.",
			},
		},
	},
	c0_livre = {
		at = "val_daube_forgeron",
		who = "haldren",
		lines = {
			a = {
				fr = "Tu as forgé, cuisiné, cloué, marché. De tout ça, qu'est-ce que tes mains ont préféré ?",
				en = "You've forged, cooked, hammered, walked. Out of all that, what did your hands like best?",
				choices = {
					{ fr = "Le feu et le fer.", en = "Fire and iron.", next = "forge" } :: Ecriture.Choice,
					{ fr = "Les routes et les gens.", en = "Roads and people.", next = "pacte" },
					{
						fr = "Ce qui pousse, ce qui guérit.",
						en = "What grows, what heals.",
						next = "vie",
					},
					{
						fr = "J'ai déjà mon livre.",
						en = "I already have my book.",
						next = "livret",
						requires = { "hasClass" },
					},
				},
			},
			forge = {
				fr = "Alors ouvre un de ceux-là. Attention, ils tiennent chaud.",
				en = "Then open one of these. Mind, they run warm.",
				choices = {
					book("Le livre de l'Épéiste.", "The Swordsman's book.", "epeiste"),
					book("Le livre du Pyromancien.", "The Pyromancer's book.", "pyromancien"),
					book("Le livre du Forgeron.", "The Blacksmith's book.", "forgeron"),
					book("Le livre du Rempart.", "The Bulwark's book.", "rempart"),
					{ fr = "Attends, je réfléchis.", en = "Wait, let me think.", next = "a" },
				},
			},
			pacte = {
				fr = "Des livres de poche. Ils se lisent en marchant.",
				en = "Pocket books. Made to be read on the move.",
				choices = {
					book("Le livre de l'Assassin.", "The Assassin's book.", "assassin"),
					book("Le livre du Lancier.", "The Lancer's book.", "lancier"),
					book("Le livre du Marchand.", "The Merchant's book.", "marchand"),
					book("Le livre du Tailleur.", "The Tailor's book.", "tailleur"),
					{ fr = "Attends, je réfléchis.", en = "Wait, let me think.", next = "a" },
				},
			},
			vie = {
				fr = "Ceux-là sentent l'herbe. Quelqu'un les a oubliés sous la pluie, un jour.",
				en = "These ones smell of grass. Somebody left them out in the rain once.",
				choices = {
					book("Le livre de l'Archer.", "The Archer's book.", "archer"),
					book("Le livre du Clerc.", "The Cleric's book.", "clerc"),
					book("Le livre de l'Alchimiste.", "The Alchemist's book.", "alchimiste"),
					book("Le livre de l'Éclaireur.", "The Scout's book.", "eclaireur"),
					{ fr = "Attends, je réfléchis.", en = "Wait, let me think.", next = "a" },
				},
			},
			livret = {
				fr = "Ce n'est pas un serment. On change de livre, on garde ses mains. Et prends ça aussi.",
				en = "It's not an oath. You can change books. You keep your hands. And take this too.",
				next = "livret2",
			},
			livret2 = {
				fr = "Un livret de compagnon. Neuf feux, neuf maîtres, neuf traces. Tu as l'eau. Il t'en reste huit.",
				en = "A journeyman's booklet. Nine fires, nine masters, nine traces. You have water. Eight to go.",
				choices = {
					{
						fr = "Il manque la première page.",
						en = "The first page is missing.",
						next = "livret3",
					} :: Ecriture.Choice,
					{ fr = "J'en prendrai soin.", en = "I'll take care of it." },
				},
			},
			livret3 = {
				fr = "Oui.",
				en = "Yes.",
			},
		},
	},
	c0_secret = {
		-- Six secrets ; `secret` est calculé à partir du joueur, jamais enregistré (StoryFlow.variant).
		at = "fenetre_de_la_forge",
		who = "toi",
		start = "s1",
		openings = {
			{ requires = { "flag:secret=2" }, node = "s2" },
			{ requires = { "flag:secret=3" }, node = "s3" },
			{ requires = { "flag:secret=4" }, node = "s4" },
			{ requires = { "flag:secret=5" }, node = "s5" },
			{ requires = { "flag:secret=6" }, node = "s6" },
		},
		lines = {
			s1 = {
				fr = "Ta main chauffe. Elle éclaire le mur. Quelqu'un y a gravé ta taille, chaque hiver, jusqu'à tes huit ans.",
				en = "Your hand grows warm. It lights the wall. Someone carved your height there, every winter, until you were eight.",
				next = "z",
			},
			s2 = {
				fr = "La marque bat. Tu comptes. Ce n'est pas ton cœur qu'elle suit. C'est celui de quelqu'un qui dort, loin d'ici.",
				en = "The mark is beating. You count. It isn't following your heart. It's following someone asleep, far from here.",
				next = "z",
			},
			s3 = {
				fr = "La lumière dessine une route dans ta paume. Elle part du village et s'arrête où tu n'as jamais mis les pieds.",
				en = "The light draws a road across your palm. It leaves the village and stops somewhere you have never been.",
				next = "z",
			},
			s4 = {
				fr = "Tu fredonnes sans y penser. La marque baisse quand tu te trompes. Tu ne sais plus qui t'a appris cet air.",
				en = "You're humming without thinking. The mark dims when you get it wrong. You can't recall who taught you the tune.",
				next = "z",
			},
			s5 = {
				fr = "Tu te penches sur la cuvette d'eau. Ton reflet lève la main. Un tout petit peu avant toi.",
				en = "You lean over the washbasin. Your reflection raises its hand. Just a little before you do.",
				next = "z",
			},
			s6 = {
				fr = "La lumière glisse sous une latte. Dessous, un jouet de bois à ton initiale. Cassé, puis recousu d'étain.",
				en = "The light slips under a floorboard. Beneath it, a wooden toy with your initial. Broken once, mended with tin.",
				next = "z",
			},
			z = {
				fr = "Puis tout s'éteint. C'est à toi, maintenant. Tu peux le raconter. Ou pas.",
				en = "Then it goes dark. This is yours now. You can tell someone. Or not.",
			},
		},
	},
	c0_nuit = {
		at = "val_daube_nils",
		who = "nils",
		lines = {
			a = {
				fr = "Elle t'a réveillé aussi ? Moi, je laisse la porte ouverte, la nuit. C'est pour le chat.",
				en = "Did yours wake you up too? I leave my door open at night. It's for the cat.",
				choices = {
					{ fr = "Tu n'as pas de chat.", en = "You don't have a cat.", next = "b" } :: Ecriture.Choice,
					{
						fr = "Je passerai voir le chat.",
						en = "I'll look in on the cat.",
						next = "c",
					},
				},
			},
			b = {
				fr = "... Non. Mais il pourrait venir.",
				en = "... No. But one might come.",
				choices = {
					{
						fr = "Alors je passerai voir.",
						en = "Then I'll look in, just in case.",
						next = "c",
					},
				},
			},
			c = {
				fr = "D'accord. Mais ne le dis à personne, pour le chat.",
				en = "All right. But don't tell anyone. About the cat.",
			},
		},
	},
	c0_depart = {
		at = "val_daube_forgeron",
		who = "haldren",
		lines = {
			a = {
				fr = "À Auréval, on écrit le nom des marqués. Vas-y de toi-même, la tête haute. C'est mieux que d'attendre qu'on vienne.",
				en = "In Auréval they write down the names of the marked. Go on your own feet, head up. Better than being fetched.",
				choices = {
					{ fr = "Tu viens avec moi ?", en = "Are you coming with me?", next = "b" },
				},
			},
			b = {
				fr = "J'ai des casseroles à finir. Va voir du pays. Reviens quand tes mains sauront.",
				en = "I've got pots to finish. Go and see some country. Come back when your hands know.",
			},
		},
	},
	c0_mule = {
		at = "brechemoulin_passeur",
		who = "nell",
		lines = {
			a = {
				fr = "Duchesse veut bien te porter. C'est elle qui a choisi. Moi, j'ai juste dit oui.",
				en = "Duchess says she'll carry you. It was her idea. I only said yes.",
				choices = {
					{
						fr = "Je te la ramène entière.",
						en = "I'll bring her back in one piece.",
						next = "b",
					},
				},
			},
			b = {
				fr = "Et toi avec. Monte la vieille tour, en chemin. De là-haut, on voit tout. Même ce qu'on évite de regarder.",
				en = "And yourself too. Climb the old tower on your way. You can see it all. Even what you'd rather not.",
			},
		},
	},
	c0_vue = {
		at = "tour_de_haute_garde",
		who = "toi",
		lines = {
			a = {
				fr = "La plaine s'ouvre d'un coup. Auréval, blanche. La Tour de la Guilde. Et au-dessus de tout, la Fêlure.",
				en = "The plain opens all at once. Auréval, white. The Guild Tower. And above it all, the Rift.",
				choices = { { fr = "Rester un moment.", en = "Stay a moment.", next = "b" } },
			},
			b = {
				fr = "Tu n'avais jamais vu autant de cheminées. Sous chacune, quelqu'un prépare à manger.",
				en = "You've never seen so many chimneys. Under every one of them, someone is making supper.",
			},
		},
	},
	c0_registre = {
		at = "registre_de_la_porte",
		who = "garde",
		lines = {
			a = {
				fr = "Montrez la main. L'autre. Merci. Nom, village, métier ? Prenez votre temps, l'encre sèche lentement.",
				en = "Show me your hand. The other one. Thank you. Name, village, trade? Take your time, the ink's slow.",
				choices = {
					{
						fr = "À quoi sert cette liste ?",
						en = "What is this list for?",
						next = "b",
					},
				},
			},
			b = {
				fr = "À savoir combien de lits il faut, je crois. On m'a surtout dit d'être aimable. Je le suis ?",
				en = "To know how many beds are needed, I think. Mostly they told me to be kind. Am I?",
				choices = {
					{ fr = "Très.", en = "Very.", next = "c" } :: Ecriture.Choice,
					{ fr = "Des lits pour quoi faire ?", en = "Beds for what?", next = "c" },
				},
			},
			c = {
				fr = "Page deux cent douze. Vous voilà dedans. Bienvenue à Auréval. Prenez l'avenue, elle est belle, à cette heure.",
				en = "Page two hundred and twelve. There you are. Welcome to Auréval. Take the avenue. It's lovely at this hour.",
			},
		},
	},
	c0_portrait = {
		at = "grand_portrait",
		who = "toi",
		lines = {
			a = {
				fr = "Un portrait haut comme trois maisons. Un homme aux yeux doux. Dessous, des fleurs, et un mot d'enfant.",
				en = "A portrait three houses tall. A man with gentle eyes. Beneath it, flowers, and a note in a child's hand.",
				choices = { { fr = "Lire le mot.", en = "Read the note.", next = "b" } },
			},
			b = {
				fr = "« Merci pour le puits. » Les fleurs sont fraîches. Quelqu'un les change tous les jours.",
				en = '"Thank you for the well." The flowers are fresh. Someone changes them every day.',
				next = "c",
			},
			c = {
				fr = "Une voiture blanche passe sans bruit. À la vitre, Mahaut. Elle te reconnaît. Elle te fait signe, contente.",
				en = "A white carriage goes by without a sound. At the window, Mahaut. She knows you. She waves, happy.",
				choices = { { fr = "Lui faire signe.", en = "Wave back." } },
			},
		},
	},
}

Prologue.quests = quests
Prologue.scenes = scenes

return Prologue
