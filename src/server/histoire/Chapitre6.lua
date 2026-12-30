--!nonstrict
-- Chapitre 6 : « La main brûlée » (Couronne Blanche, Vigile-sur-Neige, niveaux 100 à 123).
-- La question : à qui a-t-on le droit de ne pas pardonner ?
-- SECRET D'AUTEUR : ce chapitre reste côté serveur, et ses textes partent déjà traduits, scène par scène.
-- Ce que le joueur apprend : Haldren raconte Ysaline, la cloche et l'ami perdu.
-- Ce qu'il ne doit pas encore savoir : ce que la voix a promis à l'ami, ni ce qu'elle est. Aucun texte ne le dit.
-- Les nouvelles lointaines arrivent par lettre (`at` = un point) : personne à déplacer à l'autre bout de la carte.
-- Positions : repère de la nouvelle carte (docs/refonte/donnees/carte_orrevane.json), jamais vues en place.

-- Atelier d'écriture : mêmes formes que Chapitre1 (voir shared/data/histoire/Ecriture).
local Chapitre6 = {}

Chapitre6.chapter = {
	id = "c6",
	title = { "La main brûlée", "The Burned Hand" },
}

local quests: { any } = {
	{
		id = "c6_01",
		title = { "La forge froide", "The Cold Forge" },
		level = 100,
		objectives = {
			{
				type = "interact",
				target = "forge_froide",
				scene = "c6_forge",
				label = { "Entrer dans la forge de Haldren", "Go into Haldren's forge" },
			},
			{
				type = "talk",
				target = "cantelame_donneur",
				at = "lettre_de_l_oasis",
				scene = "c6_oasis",
				when = { "flag:eau=oasis" },
				label = { "Lire la lettre de Cantelame", "Read the letter from Cantelame" },
			},
			{
				type = "talk",
				target = "selvent_khane",
				at = "lettre_de_la_steppe",
				scene = "c6_steppe",
				when = { "flag:eau=steppe" },
				label = { "Lire la lettre de Selvent", "Read the letter from Selvent" },
			},
			{
				type = "talk",
				target = "chef_de_chantier",
				at = "lettre_du_canal",
				scene = "c6_canal",
				when = { "flag:eau=canal" },
				label = { "Lire la lettre du chantier", "Read the letter from the works" },
			},
		},
		reward = { xp = 7000, ecus = 650 },
	},
	{
		id = "c6_02",
		title = { "Le Col Gelé", "The Frozen Pass" },
		level = 104,
		objectives = {
			{
				type = "reach",
				target = "col_gele",
				label = { "Gagner le Col Gelé", "Reach the Frozen Pass" },
			},
			{
				type = "interact",
				target = "cache_du_col",
				scene = "c6_preparation",
				label = { "Fouiller la cache du col", "Search the cache at the pass" },
			},
			{
				type = "craft",
				target = "potion_soin",
				label = { "Préparer de quoi tenir le froid", "Brew something against the cold" },
			},
			{
				type = "interact",
				target = "brasero_du_col",
				label = { "Rallumer le brasero", "Light the brazier again" },
			},
			{
				type = "dungeon",
				target = "col_gele",
				standIn = { type = "kill", target = "*", count = 16 },
				label = { "Forcer le passage", "Force your way through" },
			},
		},
		reward = { xp = 8500, ecus = 750 },
	},
	{
		id = "c6_03",
		title = { "Les mains bandées", "Bandaged Hands" },
		level = 108,
		objectives = {
			{
				type = "talk",
				target = "vigile_sur_neige_habitant",
				scene = "c6_lunne",
				label = { "Aider la Guérisseuse Lunne", "Help Lunne the healer" },
			},
			{
				type = "interact",
				target = "rue_des_apaises",
				scene = "c6_rue",
				label = { "Marcher dans la rue des Apaisés", "Walk down the street of the Calmed" },
			},
			{
				type = "talk",
				target = "vigile_sur_neige_donneur",
				scene = "c6_doute",
				label = { "Parler à la Maréchale Thessa", "Speak with Marshal Thessa" },
			},
			{
				type = "talk",
				target = "croquevase_habitant",
				at = "tente_des_murmurants",
				scene = "c6_corvane",
				when = { "flag:oreille=pretee" },
				label = { "Retrouver les Murmurants", "Find the Murmurers" },
			},
		},
		reward = { xp = 7800, ecus = 700 },
	},
	{
		id = "c6_04",
		title = { "Une place réservée", "A Place Reserved" },
		level = 112,
		objectives = {
			{
				type = "interact",
				target = "lettre_d_odile",
				scene = "c6_odile",
				label = { "Lire la lettre d'Odile", "Read Odile's letter" },
			},
			{
				type = "talk",
				target = "val_daube_nils",
				at = "halte_blanche",
				scene = "c6_nils",
				label = { "Trouver Nils à la halte blanche", "Find Nils at the white halt" },
			},
		},
		reward = { xp = 8000, ecus = 700 },
	},
	{
		id = "c6_05",
		title = { "Trois feux dans la neige", "Three Fires in the Snow" },
		level = 115,
		objectives = {
			{
				type = "rest",
				target = "refuge_des_trois_feux",
				label = { "Attendre la nuit au refuge", "Wait for night at the refuge" },
			},
			{
				type = "interact",
				target = "enclume_de_neige",
				scene = "c6_septieme",
				label = { "Apprendre le septième feu", "Learn the seventh fire" },
			},
			{
				type = "forge",
				target = "arme",
				label = { "Forger une arme dans la neige", "Forge a weapon in the snow" },
			},
			{
				type = "talk",
				target = "val_daube_forgeron",
				at = "feu_de_haldren",
				scene = "c6_lanterne_famille",
				when = { "flag:lanterne=famille" },
				label = { "Répondre à Haldren", "Answer Haldren" },
			},
			{
				type = "talk",
				target = "val_daube_forgeron",
				at = "feu_de_haldren",
				scene = "c6_lanterne_ami",
				when = { "flag:lanterne=ami" },
				label = { "Répondre à Haldren", "Answer Haldren" },
			},
			{
				type = "talk",
				target = "val_daube_forgeron",
				at = "feu_de_haldren",
				scene = "c6_lanterne_animal",
				when = { "flag:lanterne=animal" },
				label = { "Répondre à Haldren", "Answer Haldren" },
			},
			{
				type = "talk",
				target = "val_daube_forgeron",
				at = "feu_de_haldren",
				scene = "c6_lanterne_personne",
				when = { "flag:lanterne=personne" },
				label = { "Répondre à Haldren", "Answer Haldren" },
			},
			{
				type = "talk",
				target = "val_daube_forgeron",
				at = "feu_de_haldren",
				scene = "c6_recit",
				label = { "Écouter Haldren", "Listen to Haldren" },
			},
		},
		reward = { xp = 9500, ecus = 800 },
	},
	{
		id = "c6_06",
		title = { "La Montée des Pèlerins", "The Pilgrims' Climb" },
		level = 118,
		objectives = {
			{
				type = "escort",
				target = "convoi_des_pelerins",
				path = { "montee_1", "montee_2", "montee_3" },
				label = { "Suivre les voitures blanches", "Follow the white carriages" },
			},
			{
				type = "choose",
				target = "pelerinage",
				scene = "c6_choix",
				at = "halte_du_convoi",
				label = { "Décider pour le convoi", "Decide about the convoy" },
			},
			{
				type = "interact",
				target = "voitures_arretees",
				scene = "c6_arrete",
				when = { "flag:pelerinage=arrete" },
				label = { "Ouvrir les portes des voitures", "Open the carriage doors" },
			},
			{
				type = "interact",
				target = "salle_des_marques",
				scene = "c6_infiltre",
				when = { "flag:pelerinage=infiltre" },
				label = { "Voir où vont les marques", "See where the marks go" },
			},
		},
		reward = { xp = 9000, ecus = 800 },
	},
	{
		id = "c6_07",
		title = { "Le Grand Cloître", "The Great Cloister" },
		level = 120,
		objectives = {
			{
				type = "talk",
				target = "cathedrale_prevot",
				at = "bureau_du_prevot",
				scene = "c6_morvane",
				when = { "flag:cachette=dite" },
				label = { "Demander son service à Morvane", "Ask Morvane for her favour" },
			},
			{
				type = "talk",
				target = "vigile_sur_neige_donneur",
				at = "porte_de_nuit",
				scene = "c6_porte",
				when = { "flag:pelerinage=arrete" },
				label = { "Retrouver Thessa à la porte de nuit", "Meet Thessa at the night door" },
			},
			{
				type = "interact",
				target = "voiture_blanche",
				scene = "c6_voiture",
				when = { "flag:pelerinage=infiltre" },
				label = { "Entrer avec les autres", "Go in with the others" },
			},
			{
				type = "reach",
				target = "grand_cloitre",
				label = { "Entrer dans le Grand Cloître", "Enter the Great Cloister" },
			},
			{
				type = "interact",
				target = "jardin_du_cloitre",
				scene = "c6_cloitre",
				label = { "Regarder ceux qui guérissent", "Watch those who are healing" },
			},
		},
		reward = { xp = 9500, ecus = 850 },
	},
	{
		id = "c6_08",
		title = { "Son livret", "The Booklet" },
		level = 123,
		objectives = {
			{
				type = "talk",
				target = "val_daube_nils",
				at = "nils_au_refuge",
				scene = "c6_nils_sauve",
				when = { "flag:pelerinage=arrete" },
				label = { "Voir Nils au refuge", "See Nils at the refuge" },
			},
			{
				type = "talk",
				target = "val_daube_nils",
				scene = "c6_nils_apaise",
				when = { "flag:pelerinage=infiltre" },
				label = { "Revoir Nils au Val d'Aube", "See Nils again in Val d'Aube" },
			},
			{
				type = "talk",
				target = "val_daube_forgeron",
				at = "feu_de_haldren",
				scene = "c6_livret",
				label = { "Montrer ton livret à Haldren", "Show Haldren your booklet" },
			},
		},
		reward = { xp = 10000, ecus = 900 },
	},
} :: any -- (le vérificateur de types se perd dans ces grandes tables ; les tests les contrôlent)

Chapitre6.quests = quests

Chapitre6.noms = {
	sef = { "Négociant Sef Alir", "Sef Alir the Trader" },
	ouldane = { "Khane Ouldane", "Khane Ouldane" },
	chantier = { "Chef de chantier", "The Foreman" },
	lunne = { "Guérisseuse Lunne", "Lunne the Healer" },
	thessa = { "Maréchale Thessa", "Marshal Thessa" },
	corvane = { "Mère Corvane", "Mother Corvane" },
	morvane = { "Prévôt Morvane", "Provost Morvane" },
}

-- Vigile-sur-Neige sur la nouvelle carte. Identifiant à part : celui de la carte désigne l'ancien lieu.
Chapitre6.centres = {
	vigile_du_gel = { x = 5850, z = -21900, fr = "Vigile-sur-Neige", en = "Snowwatch" },
}

local function person(
	id: string,
	name: string,
	title: string,
	x: number,
	z: number,
	fr: string,
	en: string
): any
	return {
		id = id,
		place = "vigile_du_gel",
		name = name,
		title = title,
		role = "habitant",
		female = true,
		x = x,
		z = z,
		hello = { fr = fr, en = en },
		-- La carte connaît déjà ces deux personnes : elles sont déplacées, pas ajoutées.
		deplace = true,
	}
end

Chapitre6.gens = {
	person(
		"vigile_sur_neige_habitant",
		"Guérisseuse Lunne",
		"Guérisseuse",
		5850,
		-21912,
		"Approche du brasero. Tes mains d'abord, le reste après.",
		"Come to the brazier. Hands first, the rest after."
	),
	person(
		"vigile_sur_neige_donneur",
		"Maréchale Thessa",
		"Maréchale",
		5882,
		-21880,
		"Ici chacun prend son tour de garde. Même les questions.",
		"Here everyone takes a watch. Even the questions."
	),
}

local function at(x: number, z: number, geste: string, fr: string, en: string): any
	return { x = x, z = z, geste = geste, fr = fr, en = en }
end

local function forge(ici: { number }, geste: string, fr: string, en: string): any
	return { dans = "forge_haldren", ici = ici, geste = geste, fr = fr, en = en }
end

Chapitre6.points = {
	-- La forge éteinte et les lettres
	forge_froide = forge({ 2, 0.6, 2.6 }, "regarder", "L'établi froid", "The cold workbench"),
	lettre_de_l_oasis = forge(
		{ 8, 0.6, 8 },
		"regarder",
		"Lettre de Cantelame",
		"Letter from Cantelame"
	),
	lettre_de_la_steppe = forge(
		{ 8, 0.6, 8 },
		"regarder",
		"Lettre de Selvent",
		"Letter from Selvent"
	),
	lettre_du_canal = forge(
		{ 8, 0.6, 8 },
		"regarder",
		"Lettre du chantier",
		"Letter from the works"
	),
	-- Col Gelé
	cache_du_col = at(560, -17140, "regarder", "Cache des voyageurs", "Travellers' cache"),
	brasero_du_col = at(590, -17170, "travailler", "Brasero éteint", "Cold brazier"),
	-- Vigile-sur-Neige
	rue_des_apaises = at(
		5800,
		-21860,
		"regarder",
		"La rue des Apaisés",
		"The street of the Calmed"
	),
	tente_des_murmurants = at(5760, -21990, "parler", "Tente grise", "Grey tent"),
	lettre_d_odile = at(5900, -21930, "regarder", "Relais des lettres", "Letter post"),
	halte_blanche = at(5960, -21840, "parler", "La halte blanche", "The white halt"),
	-- Refuge des Trois-Feux
	refuge_des_trois_feux = at(
		9840,
		-20100,
		"attendre",
		"Refuge des Trois-Feux",
		"Three Fires Refuge"
	),
	enclume_de_neige = at(9858, -20092, "travailler", "Enclume dans la neige", "Anvil in the snow"),
	feu_de_haldren = at(9866, -20110, "asseoir", "Le feu de Haldren", "Haldren's fire"),
	nils_au_refuge = at(9824, -20086, "parler", "Nils, près du feu", "Nils, by the fire"),
	-- Montée des Pèlerins
	montee_1 = at(7200, -21300, "suivre", "La montée", "The climb"),
	montee_2 = at(8500, -20600, "suivre", "La montée", "The climb"),
	montee_3 = at(10100, -19700, "suivre", "Les voitures blanches", "The white carriages"),
	halte_du_convoi = at(10130, -19660, "parler", "Halte du convoi", "Convoy halt"),
	voitures_arretees = at(10150, -19640, "aider", "Voitures arrêtées", "Stopped carriages"),
	salle_des_marques = at(9540, -16580, "regarder", "La salle close", "The closed room"),
	-- Grand Cloître
	bureau_du_prevot = at(9400, -16350, "parler", "Loge du Prévôt", "The Provost's lodge"),
	porte_de_nuit = at(9300, -16450, "parler", "Porte de nuit", "Night door"),
	voiture_blanche = at(9480, -16300, "suivre", "La voiture blanche", "The white carriage"),
	jardin_du_cloitre = at(9500, -16520, "regarder", "Jardin du cloître", "Cloister garden"),
}

Chapitre6.reperes = {
	col_gele = { x = 600, z = -17200, radius = 120 },
	grand_cloitre = { x = 9500, z = -16500, radius = 90 },
}

local scenes: { [string]: any } = {}
Chapitre6.scenes = scenes

-- Scène sans embranchement : répliques à la suite. `{ qui, français, anglais }`.
local function suite(where: string, who: string, list: { any }): any
	local lines = {}
	for index, line in list do
		lines["l" .. index] = {
			who = line[1],
			fr = line[2],
			en = line[3],
			next = if index < #list then "l" .. (index + 1) else nil,
		}
	end
	return { at = where, who = who, start = "l1", lines = lines }
end

-- c6_01
scenes.c6_forge = suite("forge_froide", "toi", {
	{
		nil,
		"La forge est froide. Jamais tu ne l'avais vue froide. La soupe a séché au fond de la marmite.",
		"The forge is cold. You've never seen it cold. The soup has dried at the bottom of the pot.",
	},
	{
		nil,
		"Sur l'établi, une lanterne de fête réparée, coutures d'étain. Ton nom est peint dessus.",
		"On the bench, a festival lantern, mended with tin seams. Your name is painted on it.",
	},
	{
		nil,
		"À côté, à la craie : « Parti au nord. Ne fais pas de bêtise. Mange. »",
		'Beside it, in chalk: "Gone north. Do nothing stupid. Eat."',
	},
})
scenes.c6_oasis = suite("lettre_de_l_oasis", "sef", {
	{
		nil,
		"L'eau remonte à l'oasis. On a ressorti les tables. Les affaires sont bonnes, pour une fois.",
		"The water's rising at the oasis. We've put the tables out again. Business is good, for once.",
	},
	{
		nil,
		"Des cavaliers d'Ocre sont passés acheter de l'eau. J'ai fait un prix. Pas un bon.",
		"Riders from the steppe came to buy water. I gave them a price. Not a good one.",
	},
})
scenes.c6_steppe = suite("lettre_de_la_steppe", "ouldane", {
	{
		nil,
		"Les puits tiennent. Aucun enfant n'a eu soif cet hiver. Un des miens écrit pour moi.",
		"The wells hold. No child went thirsty this winter. One of mine writes for me.",
	},
	{
		nil,
		"On dit que l'oasis se vide de ses gens. Je ne regrette pas. J'y pense quand même.",
		"They say the oasis is losing its people. I don't regret it. I do think about it.",
	},
})
scenes.c6_canal = suite("lettre_du_canal", "chantier", {
	{
		nil,
		"Le canal avance. Trente toises ce mois-ci. Deux pelles cassées, une bagarre, un mariage.",
		"The canal's coming on. Sixty yards this month. Two broken shovels, one brawl, one wedding.",
	},
	{
		nil,
		"Ceux de l'oasis et ceux de la steppe mangent à la même table. Pas encore du même plat.",
		"The oasis folk and the steppe folk eat at one table now. Not from the same dish yet.",
	},
})
-- c6_02
scenes.c6_preparation = {
	at = "cache_du_col",
	who = "toi",
	lines = {
		a = {
			fr = "Une cache : fourrures raides, bois sec, herbes. Gravé au couvercle : « Qui monte sans rien ne redescend pas. »",
			en = 'A cache: stiff furs, dry wood, herbs. Cut into the lid: "Who climbs with nothing stays up there."',
			choices = { { fr = "Prendre ce qu'il faut.", en = "Take what you need.", next = "b" } },
		},
		b = {
			fr = "Tu prends la fourrure et les herbes. D'abord un bain chaud, puis le brasero, puis le col.",
			en = "You take a fur and the herbs. A hot draught first, then the brazier, then the pass.",
			effects = { { kind = "giveItem", item = "herbe_pale", count = 4, claim = "cache" } },
		},
	},
}
-- c6_03
scenes.c6_lunne = suite("vigile_sur_neige_habitant", "lunne", {
	{
		nil,
		"Tiens la bassine. Toute une rue à panser. Ils disent merci, tous pareil, avec la même voix douce.",
		"Hold the basin. A whole street to dress. They all say thank you, the same way, in the same soft voice.",
	},
	{
		nil,
		"La brûlure guérit bien. Trop bien. C'est le reste que je ne sais pas panser.",
		"The burn heals nicely. Too nicely. It's the rest I don't know how to dress.",
	},
	{
		nil,
		"Hier, une mère a demandé à qui était le petit garçon chez elle. Poliment.",
		"Yesterday a mother asked whose little boy that was in her house. Politely.",
	},
})
scenes.c6_rue = suite("rue_des_apaises", "toi", {
	{
		nil,
		"Des portes ouvertes. Des gens assis, les mains bandées sur les genoux. Ils te sourient tous.",
		"Open doors. People sitting, bandaged hands in their laps. Every one of them smiles at you.",
	},
	{
		nil,
		"Aucun ne te demande ton nom. Une femme met le couvert pour quatre, puis s'arrête, et ne sait plus.",
		"None asks your name. A woman lays the table for four, then stops, and no longer knows why.",
	},
})
scenes.c6_doute = {
	at = "vigile_sur_neige_donneur",
	who = "thessa",
	lines = {
		a = {
			fr = "J'ai escorté ces voitures pendant cinq ans. J'ai tenu des portes. J'étais fière.",
			en = "I escorted those carriages for five years. I held their doors. I was proud of it.",
			choices = {
				{ fr = "Et maintenant ?", en = "And now?", next = "b" },
				{ fr = "Vous saviez ?", en = "Did you know?", next = "c" },
			},
		},
		b = {
			fr = "Maintenant je compte. Ceux qui montent, ce qu'ils redisent en rentrant. Ça ne tombe pas juste.",
			en = "Now I count. Who goes up, what they can still say coming down. The sums don't come out.",
		},
		c = {
			fr = "Non. Je n'ai pas demandé. C'est différent, et pas tellement mieux.",
			en = "No. I didn't ask. That's different, and not much better.",
		},
	},
}
scenes.c6_corvane = suite("tente_des_murmurants", "corvane", {
	{
		nil,
		"Essuie tes bottes. Ah. C'est de la neige. Notre sanctuaire a brûlé. Des lanternes blanches, la nuit.",
		"Wipe your boots. Ah. It's snow. Our shrine has burned. White lanterns, in the night.",
	},
	{
		nil,
		"Tu nous as prêté l'oreille. On a peut-être été suivis par là. Je ne te le reproche pas. Pas tout haut.",
		"You lent us your ear. That may be how we were followed. I don't blame you. Not out loud.",
	},
})
-- c6_04
scenes.c6_odile = suite("lettre_d_odile", "odile", {
	{
		nil,
		"Mange avant de lire. Nils est sur la liste du prochain pèlerinage. Ils sont venus avec des rubans.",
		"Eat before you read. Nils is on the list for the next pilgrimage. They came with ribbons.",
	},
	{
		nil,
		"Sa voiture s'arrête à la Vigile avant de monter. Je ne sais pas quoi lui dire. Toi, peut-être.",
		"His carriage stops at Snowwatch before the climb. I don't know what to tell him. Maybe you do.",
	},
})
scenes.c6_nils = {
	at = "halte_blanche",
	who = "nils",
	lines = {
		a = {
			fr = "Tu as vu la voiture ? Blanche ! Avec des coussins ! Ils m'ont choisi. Moi !",
			en = "Did you see the carriage? White! With cushions! They picked me. Me!",
			choices = {
				{
					fr = "Tu sais ce qu'on fait là-haut ?",
					en = "Do you know what they do up there?",
					next = "b",
				},
				{ fr = "Tu as peur ?", en = "Are you scared?", next = "c" },
			},
		},
		b = {
			fr = "On me soigne. Après je ne fais plus de cauchemars. Tu en fais encore, toi ?",
			en = "They make me better. After that no more nightmares. Do you still get them?",
			next = "d",
		},
		c = {
			fr = "Un peu. Mais la dame a dit que c'est justement ça qu'on enlève.",
			en = "A bit. But the lady said that's exactly the thing they take away.",
			next = "d",
		},
		d = {
			fr = "Tu diras au maître que je tiens le soufflet dans ma tête. Tous les jours.",
			en = "Tell the master I work the bellows in my head. Every day.",
		},
	},
}
-- c6_05
scenes.c6_septieme = {
	at = "enclume_de_neige",
	who = "haldren",
	lines = {
		a = {
			fr = "Te voilà. J'avais dit pas de bêtise. Enlève tes gants. Septième feu : on forge dans la neige.",
			en = "There you are. I said nothing stupid. Gloves off. Seventh fire: we forge in the snow.",
			choices = { { fr = "Pourquoi ici ?", en = "Why here?", next = "b" } },
		},
		b = {
			fr = "Le froid mord d'un côté, le feu de l'autre. Le métal apprend à ne pas choisir. Voilà du fer.",
			en = "Cold bites one side, fire the other. The metal learns not to choose. Here's your iron.",
			next = "c",
			effects = { { kind = "giveItem", item = "fer_brut", count = 6, claim = "fer" } },
		},
		c = {
			fr = "Frappe. Je ne regarde pas. ... Si, je regarde.",
			en = "Strike. I'm not watching. ... Yes, I am.",
		},
	},
}
local function lanterne(fr: string, en: string): any
	return suite("feu_de_haldren", "haldren", {
		{
			nil,
			"Cette lanterne, la première nuit. Je n'ai jamais demandé. Je demande. Pour qui ?",
			"That lantern, the first night. I never asked. I'm asking. Who was it for?",
		},
		{ "toi", fr, en },
		{
			nil,
			"... C'est bien d'avoir gardé ça. Remets du bois. C'est mon tour.",
			"... Good that you held on to that. More wood on the fire. My turn.",
		},
	})
end
scenes.c6_lanterne_famille = lanterne(
	"Pour ma famille. Tu le dis simplement, et le feu craque.",
	"For my family. You say it simply, and the fire cracks."
)
scenes.c6_lanterne_ami = lanterne(
	"Pour un ami. Tu dis son prénom, pour la première fois depuis longtemps.",
	"For a friend. You say the name, for the first time in a long while."
)
scenes.c6_lanterne_animal = lanterne(
	"Pour une bête qui dormait contre toi. Il ne rit pas.",
	"For an animal that used to sleep against you. He doesn't laugh."
)
scenes.c6_lanterne_personne = lanterne(
	"Pour personne. Puis : pour personne que je sache nommer.",
	"For no one. Then: for no one I know how to name."
)
scenes.c6_recit = suite("feu_de_haldren", "haldren", {
	{
		nil,
		"Elle s'appelait Ysaline. Dix-sept ans, gauchère. Mon apprentie. La fille de Séverin, mon ami.",
		"Her name was Ysaline. Seventeen, left-handed. My apprentice. The daughter of Séverin, my friend.",
	},
	{
		nil,
		"Elle faisait un bruit en travaillant. Elle chantonnait faux, et elle tapait deux fois, toc, toc.",
		"She made a noise when she worked. Hummed out of tune and struck twice, tap, tap.",
	},
	{
		nil,
		"Elle ne supportait pas une chose cassée. La cloche du village était fêlée. La Fête approchait.",
		"She couldn't bear a broken thing. The village bell was cracked. The Festival was coming.",
	},
	{
		nil,
		"J'avais un éclat, éveillé depuis longtemps. Elle travaillait tout contre. Elle s'est mise à entendre.",
		"I had a shard, long awake. She worked right beside it. She began to hear things.",
	},
	{
		nil,
		"Elle disait qu'on lui soufflait comment faire. J'ai ri. J'ai dit : mange, et va dormir.",
		"She said something was telling her how. I laughed. I said: eat, and go to bed.",
	},
	{
		nil,
		"La nuit de la Fête, elle a refondu la cloche toute seule. Pour faire une surprise. Le feu a pris.",
		"On Festival night she recast the bell on her own. As a surprise. The fire caught.",
	},
	{
		nil,
		"Je suis arrivé trop tard. Il n'y a rien à raconter là. J'ai couru. C'était trop tard.",
		"I got there too late. There's nothing to tell about that. I ran. It was too late.",
	},
	{
		nil,
		"Séverin m'a emmené chez lui, à la ferme des Sorel. Il n'a pas crié. Il a pris ma main.",
		"Séverin took me to his house, the Sorel farm. He didn't shout. He took my hand.",
	},
	{
		nil,
		"Il a arraché ma marque. Voilà la brûlure. Je l'ai laissé faire. Jusqu'au milieu, je l'ai laissé.",
		"He tore my mark out. There's your burn. I let him. Halfway through, I was still letting him.",
	},
	{
		nil,
		"On ne s'est plus parlé. Il a pris la robe. Des hospices, des puits. Vous l'appelez le Primat.",
		"We never spoke again. He took the robe. Hospices, wells. You call him the High Prelate.",
	},
	{
		nil,
		"Il fait du bien. Je ne mens pas là-dessus. Et il monte ces enfants dans ses voitures.",
		"He does good. I won't lie about that. And he drives those children up in his carriages.",
	},
	{
		nil,
		"Je n'ai pas su la garder. Je n'ai pas su lui en vouloir, à lui. Voilà. C'est tout.",
		"I couldn't keep her safe. I couldn't hate him for this. There. That's the lot.",
	},
	{ "voix", "Il ne t'a pas tout dit.", "He has not told you all." },
})
-- c6_06
scenes.c6_choix = {
	at = "halte_du_convoi",
	who = "toi",
	lines = {
		a = {
			fr = "Les voitures font halte. Nils et douze marqués chantent à l'intérieur. Les Veilleurs boivent chaud.",
			en = "The carriages halt. Inside, Nils and twelve marked folk are singing. The Watchers sip something hot.",
			choices = {
				{
					fr = "Arrêter le convoi : les sauver, et être recherché.",
					en = "Stop the convoy: save them, and be hunted.",
					next = "arrete",
					effects = {
						{ kind = "setFlag", flag = "pelerinage", value = "arrete" },
						{ kind = "reputation", city = "vigile_sur_neige", amount = -40 },
					},
				},
				{
					fr = "Monter déguisé : tout voir, et laisser Nils monter.",
					en = "Climb aboard in disguise: see it all, and let Nils go up.",
					next = "infiltre",
					effects = {
						{ kind = "setFlag", flag = "pelerinage", value = "infiltre" },
						{ kind = "reputation", city = "vigile_sur_neige", amount = 20 },
					},
				},
				{ fr = "Pas tout de suite.", en = "Not just yet.", later = true },
			},
		},
		arrete = {
			fr = "Tu sors sur la route, la main levée. L'or de ta marque se voit de très loin.",
			en = "You step into the road, hand raised. The gold of your mark can be seen a long way off.",
		},
		infiltre = {
			fr = "Tu bandes ta main et tu montes. Nils te fait une place sur le coussin. Il est content.",
			en = "You bandage your hand and climb in. Nils makes room for you on the cushion. He's pleased.",
		},
	},
}
scenes.c6_arrete = suite("voitures_arretees", "toi", {
	{
		nil,
		"Treize portes, treize visages. Certains pleurent de soulagement. D'autres te crient de refermer.",
		"Thirteen doors, thirteen faces. Some weep with relief. Others shout at you to shut them again.",
	},
	{
		"nils",
		"C'était ma place ! La mienne ! ... Pourquoi tu trembles ?",
		"That was my place! Mine! ... Why are you shaking?",
	},
	{
		nil,
		"Les Veilleurs ont vu ton visage. L'hospice ne te soignera plus.",
		"The Watchers have seen your face. The hospice won't tend you any more.",
	},
})
scenes.c6_infiltre = suite("salle_des_marques", "toi", {
	{
		nil,
		"Une salle blanche et chaude. Une prière, une main posée sur la tienne. Nils passe le premier.",
		"A warm white room. A prayer, a hand laid over yours. Nils goes first.",
	},
	{
		nil,
		"Les marques descendent en un fil d'or, par le sol, vers un escalier. Tu retiens le chemin.",
		"The marks run down in a thread of gold, through the floor, to a stair. You learn the way.",
	},
	{
		nil,
		"Ta main reste bandée et fermée. Nils ressort en souriant. Il te cède le passage, poliment.",
		"Your hand stays wrapped and shut. Nils comes out smiling. He politely lets you go first.",
	},
})
-- c6_07
scenes.c6_morvane = suite("bureau_du_prevot", "morvane", {
	{
		nil,
		"Vous m'avez dit où ils se cachaient. Je vous devais un service. Je paie mes dettes.",
		"You told me where they were hiding. I owed you a favour. I pay what I owe.",
	},
	{
		nil,
		"Voici un laissez-passer pour le cloître. Regardez bien. Ensuite, dites-moi si j'ai eu tort.",
		"Here is a pass to the cloister. Look well. Then tell me I was wrong.",
	},
})
scenes.c6_porte = suite("porte_de_nuit", "thessa", {
	{
		nil,
		"Capuche. Je ne vous ai pas vu, et vous n'avez arrêté aucun convoi ce soir.",
		"Hood up. I never saw you, and you stopped no convoy tonight.",
	},
	{
		nil,
		"Entrez. Regardez tout. Ce que vous verrez de bon est vrai aussi. C'est le pire.",
		"In you go. Look at everything. The good you'll see is real too. That's the worst part.",
	},
})
scenes.c6_voiture = suite("voiture_blanche", "toi", {
	{
		nil,
		"La voiture blanche passe sous l'arche. Personne ne compte les passagers. On vous offre du lait chaud.",
		"The white carriage rolls under the arch. No one counts heads. You're all handed warm milk.",
	},
})
scenes.c6_cloitre = suite("jardin_du_cloitre", "toi", {
	{
		nil,
		"De la lumière partout, un jardin en plein hiver. Un vieil homme marche pour la première fois.",
		"Light everywhere, a garden in deep winter. An old man takes his first steps.",
	},
	{
		nil,
		"Une fillette respire sans tousser. Sa mère rit et pleure. Ce n'est pas un mensonge.",
		"A little girl breathes without coughing. Her mother laughs and cries. It is no lie.",
	},
	{
		nil,
		"Au fond, le Primat noue un lacet à un malade. Tu voudrais le détester. Tu n'y arrives pas.",
		"At the far end the High Prelate ties a sick man's bootlace. You want to hate him. You can't.",
	},
})
-- c6_08
scenes.c6_nils_sauve = suite("nils_au_refuge", "nils", {
	{
		nil,
		"Je t'en veux encore un peu. J'ai fait un cauchemar. Le maître m'a fait une soupe.",
		"I'm still a bit cross with you. I had a nightmare. The master made me soup.",
	},
	{
		nil,
		"Il dit que le cauchemar, c'est à moi. J'ai le droit de le garder. C'est nul, comme cadeau.",
		"He says the nightmare is mine. I'm allowed to keep it. Rubbish present, if you ask me.",
	},
})
scenes.c6_nils_apaise = suite("val_daube_nils", "nils", {
	{
		nil,
		"Bonjour, monsieur. Ou madame ? Excusez-moi. On m'a dit qu'on se connaissait.",
		"Good morning, sir. Or madam? Pardon me. I'm told we know each other.",
	},
	{
		nil,
		"Je dors très bien. Il y a un soufflet à la forge. Je ne sais pas pourquoi je vous le dis.",
		"I sleep very well. There's a pair of bellows at the forge. I don't know why I'm telling you.",
	},
})
scenes.c6_livret = {
	at = "feu_de_haldren",
	who = "haldren",
	lines = {
		a = {
			fr = "Montre ton livret. Sept feux. ... C'était le sien. Il restait deux pages.",
			en = "Show me your booklet. Seven fires. ... It was hers. There were two pages left.",
			choices = {
				{
					fr = "La première page a été arrachée.",
					en = "The first page was torn out.",
					next = "b",
				},
			},
		},
		b = {
			who = "toi",
			fr = "Il la sort de son tablier, usée à force d'être pliée. Il te la rend. « Ysaline, apprentie. »",
			en = 'He takes it from his apron, soft from folding. He hands it back to you. "Ysaline, apprentice."',
			next = "c",
		},
		c = {
			fr = "Je l'ai arrachée le jour où je te l'ai donné. Elle est à sa place. Toi aussi, maintenant.",
			en = "I tore it out the day I gave you the book. It's back where it goes. So are you, now.",
		},
	},
}

return Chapitre6
