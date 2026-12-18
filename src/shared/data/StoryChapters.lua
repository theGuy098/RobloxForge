--!strict
-- Intrigue principale (données). Elle prolonge le prologue (MainQuestData) à partir d'Auréval, par deux
-- chapitres intermédiaires (7 et 8, niveaux 25 à 54) qui comblent le trou de niveaux avant le chapitre 1,
-- puis un chapitre par région principale de la bible (Brume-Noire, Col Noir, Sablerune, Couronne
-- Blanche, Cendres Vives, Antique Couronne). Le fil conducteur est le mystère de la Rupture : pourquoi les
-- Revenants reviennent, et qui a brisé le premier Sceau. Texte et choix : voir docs/histoire_principale.md.
--
-- Format des quêtes : identique à MainQuestData (mêmes types d'objectifs talk, reach, kill, gather,
-- craft, deliver), pour que la même couche serveur les joue. Deux conventions propres à cette intrigue :
--   - `kill` cible soit une zone (on compte les créatures abattues), soit un boss réel (on compte le boss).
--     Le dernier objectif de chaque chapitre vise le boss final du chapitre.
--   - `placeholder = true` : la quête désigne un lieu ou un PNJ qui n'existe pas encore dans le monde.
--     Ces identifiants sont listés dans docs/histoire_principale.md et doivent être créés côté monde.
--
-- Les identifiants ch7 et ch8 ne suivent pas l'ordre de jeu : l'ordre réel est celui des listes `chapters`
-- et `quests`. Les identifiants existants (ch1 à ch6) restent inchangés.
--
-- Toutes les répliques font au plus 160 caractères ; les quêtes se suivent par `prev` (une seule chaîne).

export type Objective = {
	type: string,
	target: string,
	count: number?,
	item: string?,
	label: string,
}

export type Reward = {
	xp: number,
	ecus: number,
	materials: { [string]: number }?,
}

export type ChapterReward = {
	xp: number,
	ecus: number,
	materials: { [string]: number }?,
	-- Titre décerné en fin de chapitre : identifiant présent dans AchievementData.
	title: string,
}

export type Quest = {
	id: string,
	chapter: string,
	title: string,
	level: number,
	prev: string?,
	giver: string,
	dialogue: { string },
	objectives: { Objective },
	reward: Reward,
	placeholder: boolean?,
}

export type Chapter = {
	id: string,
	title: string,
	regionName: string,
	zone: string,
	levelMin: number,
	levelMax: number,
	-- Boss final : identifiant réel de Bestiary, présent dans la zone du chapitre.
	boss: string,
	synopsis: { string },
	-- Révélation clé du chapitre, une seule phrase.
	reveal: string,
	-- Ouverture laissée pour des extensions futures.
	epilogue: string,
	reward: ChapterReward,
}

export type Data = {
	-- Quête du prologue (MainQuestData) qui ouvre le chapitre 1.
	startAfter: string,
	firstId: string,
	chapters: { Chapter },
	quests: { Quest },
}

local chapters: { Chapter } = {
	-- Chapitre intermédiaire 7 : niveaux 25 à 39, dans les Champs de Sel (bible §3, bestiaire 21 à 50).
	{
		id = "ch7",
		title = "Le moulin des Sillons",
		regionName = "Champs de Sel",
		zone = "zone_champs_de_sel",
		levelMin = 25,
		levelMax = 39,
		boss = "meunier_fendu",
		synopsis = {
			"Les Champs de Sel nourrissent Valdrenne : les moulins de Brèchemoulin broient le grain de tout le continent.",
			"Depuis une semaine, les meules se sont arrêtées. Les digues cèdent, et les Veilleurs ont perdu deux patrouilles.",
			"La Meunière Jorna dit que le vent ne tourne plus, et que la vieille cave sous le moulin respire la nuit.",
			"Le Sergent Ulric manque de bras. Il ne demande pas qui tu es : il veut tenir les digues jusqu'à la relève.",
			"Dans les salines, des épouvantails de cendre se lèvent sans qu'on les appelle, et marchent vers les meules.",
			"Le Meunier Fendu règne sur les moulins morts. Il attend que le grain revienne, et ne laisse personne moudre à sa place.",
		},
		reveal = "Pendant la Rupture, les moulins de Brèchemoulin nourrissaient les armées ; leurs gardiens n'ont jamais cessé de veiller.",
		epilogue = "Les meules tournent à nouveau, mais la cave du moulin est restée ouverte, et personne ne sait ce qui y dort (à valider).",
		reward = {
			xp = 2500,
			ecus = 800,
			materials = { farine_cendre = 4 },
			title = "titre_vainqueur_meunier_fendu",
		},
	},
	-- Chapitre intermédiaire 8 : niveaux 40 à 54, dans la Sylve Grise (bible §3, bestiaire 40 à 69).
	{
		id = "ch8",
		title = "Le cerf des Futaies grises",
		regionName = "Sylve Grise",
		zone = "zone_sylve_grise",
		levelMin = 40,
		levelMax = 54,
		boss = "cerf_blanc_des_brumes",
		synopsis = {
			"La Sylve Grise est une forêt de brume où les pins cachent des sentiers que les chasseurs ne reconnaissent plus.",
			"Hautépine vit du bois et de la chasse. Ses ateliers fournissent les arcs de Valdrenne, et ses pistes se font rares.",
			"Le Bûcheron Maëlis dit que les bêtes fuient la lisière, comme si elles sentaient quelque chose d'anormal.",
			"La Chasseuse Rédan suit une trace qui ne ressemble à aucune bête : un cerf blanc, lumineux dans la brume.",
			"Sangliers, araignées et cerfs-spectres ont pris les sentiers. Le cerf blanc semble les conduire.",
			"Le Cerf Blanc des Brumes ne fuit pas. Il attend qu'on le suive jusqu'à l'endroit où les ombres se rassemblent.",
		},
		reveal = "Le Cerf Blanc des Brumes n'est pas une bête : il marque les anciennes routes que la Rupture a fermées.",
		epilogue = "Le cerf a disparu dans la brume, mais Hautépine dit qu'il revient chaque hiver, toujours au même endroit (à valider).",
		reward = {
			xp = 4000,
			ecus = 1200,
			materials = { bois_cendre = 6 },
			title = "titre_vainqueur_cerf_blanc_des_brumes",
		},
	},
	{
		id = "ch1",
		title = "Les eaux de Brume-Noire",
		regionName = "Brume-Noire",
		zone = "zone_brume_noire",
		levelMin = 55,
		levelMax = 80,
		boss = "mere_des_noyes",
		synopsis = {
			"Les tourbières de Brume-Noire gardent sous l'eau des corps que personne n'a réclamés.",
			"À la lisière, Croquevase vit du commerce des baumes et des rumeurs que la brume apporte.",
			"Mère Corvane, qui parle au nom des Murmurants, reconnaît les mains du joueur : celles de quelqu'un qui revient.",
			"Elle propose de retrouver ce que la Rupture a laissé dans l'eau : une part du Sceau du Pacte.",
			"Pour approcher la crypte, il faut porter un objet maudit, et les noyés le sentent de loin.",
			"Le fragment est gardé par la Mère des Noyés, qui ne le rend jamais sans combat.",
		},
		reveal = "Le Sceau du Pacte n'a pas été perdu : des maîtres l'ont plongé dans l'eau de Brume-Noire pour le cacher.",
		epilogue = "Les Murmurants demandent où est passé le reste du Pacte. La réponse se trouve à Cruxmont (à valider).",
		reward = {
			xp = 6000,
			ecus = 1500,
			materials = { cuir_tanne = 4 },
			title = "titre_vainqueur_mere_des_noyes",
		},
	},
	{
		id = "ch2",
		title = "Le fer de Cruxmont",
		regionName = "Col Noir",
		zone = "zone_col_noir",
		levelMin = 75,
		levelMax = 110,
		boss = "contremaitre_de_fer",
		synopsis = {
			"Le Col Noir a fondu une part des armes que portent les Revenants, sans que personne sache d'où vient son schiste.",
			"Cruxmont vit dans les galeries. La Fondeuse Oda y forge à la lumière des coulées, et le Chef de fosse Barrak fait tenir les équipes.",
			"Les coulées se refroidissent depuis trois jours : quelque chose sous la galerie gêne le métal.",
			"Le Sceau de la Forge a été descellé ici, puis refondu dans les lingots de la mine. Les mineurs le portent sans le savoir.",
			"Le Contremaître de Fer garde la galerie où la fonte se fait encore, avec des ordres qui n'ont plus de maître.",
			"Dans ses plaques, les mineurs reconnaissent le marteau du premier atelier, celui qu'on a enterré avec le Sceau.",
		},
		reveal = "Le Sceau de la Forge a été fondu dans les lingots de la mine : Cruxmont l'a porté pendant mille ans sans le savoir.",
		epilogue = "Les mineurs disent que la galerie n'est jamais vide, même après la mort du Contremaître (à valider).",
		reward = {
			xp = 15000,
			ecus = 3000,
			materials = { lingot_fer = 8 },
			title = "titre_vainqueur_contremaitre_de_fer",
		},
	},
	{
		id = "ch3",
		title = "Les rouleaux de Sablerune",
		regionName = "Sablerune",
		zone = "zone_sablerune",
		levelMin = 105,
		levelMax = 135,
		boss = "archiviste_desseche",
		synopsis = {
			"Sablerune est un désert de verre fondu. Les caravanes y avancent de nuit, guidées par des Archives qu'on croyait perdues.",
			"À Cantelame, l'Archiviste Mina cherche la trace d'une copie de la Rupture que la guerre n'a pas réussi à détruire.",
			"Les rouleaux enfouis sous le sable sont écrits de la main d'un des maîtres de la Forge, et ils ne mentent pas.",
			"Le texte dit que la guerre n'était pas une querelle entre les Sceaux, mais un choix fait en secret.",
			"Pour lire la copie en entier, il faut descendre sous le sable et affronter ceux qui gardent les rouleaux.",
			"L'Archiviste Desséché garde les rouleaux depuis si longtemps qu'il a oublié qu'il est mort, sans oublier ce qu'il sait.",
		},
		reveal = "Les Archives de Sablerune prouvent que la Rupture n'était pas une guerre, mais un choix fait en silence par les maîtres.",
		epilogue = "Une ligne des rouleaux désigne un maître resté sans nom, qui aurait ouvert les portes de la Rupture (à valider).",
		reward = {
			xp = 25000,
			ecus = 5000,
			materials = { cristal_givre = 6 },
			title = "titre_vainqueur_archiviste_desseche",
		},
	},
	{
		id = "ch4",
		title = "Le Sceau dans la glace",
		regionName = "Couronne Blanche",
		zone = "zone_couronne_blanche",
		levelMin = 130,
		levelMax = 160,
		boss = "gardien_du_col_glace",
		synopsis = {
			"La Couronne Blanche est un plateau de glace où le vent use les armures plus vite que les coups.",
			"Vigile-sur-Neige tient le col avec les Veilleurs d'Aube. La Maréchale Thessa a perdu trop de guetteurs cette saison.",
			"Les blessés du col ont vu, dans la neige, une lumière qui ne vient pas du ciel : celle du Sceau de Vie, encore vivant.",
			"La Guérisseuse Lunne soigne ceux qui reviennent du plateau, et s'inquiète : ils ne saignent plus, ils gèlent.",
			"Le Gardien du Col Glacé veille la chambre où le Sceau a été scellé dans la glace.",
			"Il ne se bat pas pour gagner. Il se bat pour qu'on comprenne ce qu'il protège.",
		},
		reveal = "Le Sceau de Vie repose dans la glace de la Couronne Blanche, et il respire encore.",
		epilogue = "Le Sceau de Vie ne se laisse pas enlever : il attend qu'on décide quel usage en faire (à valider).",
		reward = {
			xp = 35000,
			ecus = 8000,
			materials = { cristal_givre = 8 },
			title = "titre_vainqueur_gardien_du_col_glace",
		},
	},
	{
		id = "ch5",
		title = "La signature de Brasillon",
		regionName = "Cendres Vives",
		zone = "zone_cendres_vives",
		levelMin = 155,
		levelMax = 185,
		boss = "cendrier_premier",
		synopsis = {
			"Cendres Vives est un volcan dont les coulées ont tout effacé, sauf les ateliers. Brasillon forge encore au bord du cratère.",
			"Le Forge-maître Kolven travaille avec une braise qui ne s'éteint pas, et il affirme que son atelier est le dernier du Premier Forgeron.",
			"Les salamandres et les forgerons calcinés rôdent autour de la faille. La chaleur ne les tue pas, elle les fige.",
			"Le Cendrier Yuu recueille les cendres des morts, et reconnaît sur les lames une signature ancienne.",
			"La faille de Brasillon mène à un atelier intact, protégé par le Cendrier Premier.",
			"Le Cendrier Premier n'est pas une bête : c'est la dernière flamme d'un forgeron qui refusait de mourir.",
		},
		reveal = "Le dernier atelier du Premier Forgeron est à Brasillon, et sa signature est gravée sur chaque lame de la ville.",
		epilogue = "L'atelier ne contient pas le Sceau de la Forge, seulement sa marque. Le reste serait sous l'Antique Couronne (à valider).",
		reward = {
			xp = 45000,
			ecus = 12000,
			materials = { braise_pure = 8 },
			title = "titre_vainqueur_cendrier_premier",
		},
	},
	{
		id = "ch6",
		title = "Le Souvenir du Premier Forgeron",
		regionName = "Antique Couronne",
		zone = "zone_antique_couronne",
		levelMin = 180,
		levelMax = 199,
		boss = "souvenir_du_premier_forgeron",
		synopsis = {
			"L'Antique Couronne est le cœur du monde : des ruines, un lac, et un plateau que le Premier Forgeron a bâti de ses mains.",
			"Auréval a été construite sur ces ruines. Ses habitants savent qu'il y a plus dessous, et ne le disent pas.",
			"Les trois Sceaux ont été forgés ici. Il en reste des traces dans les cryptes et dans le nom des rues.",
			"La Grande Archiviste Verane a rassemblé les marques trouvées à Cantelame, Cruxmont et Brasillon. Elles pointent vers le même lieu.",
			"Dans la chambre sous le plateau, le Souvenir du Premier Forgeron garde ce que le maître a voulu oublier.",
			"La vérité n'est pas un trésor, c'est une charge : elle explique pourquoi les Revenants reviennent.",
		},
		reveal = "Le Premier Forgeron a brisé le premier Sceau lui-même, pour que nul ne rappelle plus les morts ; les Revenants en sont le reste.",
		epilogue = "Le Sceau de Vie attend encore une décision. Les Revenants ont désormais un nom à donner au maître qui les a faits (à valider).",
		reward = {
			xp = 60000,
			ecus = 20000,
			materials = { cristal_givre = 6, braise_pure = 6 },
			title = "titre_vainqueur_souvenir_du_premier_forgeron",
		},
	},
}

local quests: { Quest } = {
	-- Chapitre intermédiaire 7 : Champs de Sel, niveaux 25 à 39. Zone de farm et boss dans les Champs de Sel.
	{
		id = "ch7_q1",
		chapter = "ch7",
		title = "Les digues du sel",
		level = 25,
		giver = "brechemoulin_donneur",
		dialogue = {
			"Les Veilleurs manquent de bras, et les digues cèdent à chaque marée. Tu en as deux, ça tombe bien.",
			"Gagne Brèchemoulin, puis retrouve-moi au poste des digues. Je t'expliquerai le reste sur place.",
		},
		objectives = {
			{
				type = "reach",
				target = "brechemoulin",
				label = "Gagner Brèchemoulin, le moulin des Sillons",
			},
			{
				type = "talk",
				target = "brechemoulin_donneur",
				label = "Rencontrer le Sergent Ulric",
			},
		},
		reward = { xp = 300, ecus = 60 },
	},
	{
		id = "ch7_q2",
		chapter = "ch7",
		title = "Le grain perdu",
		level = 27,
		prev = "ch7_q1",
		giver = "brechemoulin_habitant",
		dialogue = {
			"Sans meules, le grain pourrit dans les sacs. Il faut de la farine fraîche avant la fin de la semaine.",
			"Récolte-m'en cinq. Je te paierai en écus, et tu auras de quoi manger ce soir.",
		},
		objectives = {
			{
				type = "gather",
				target = "farine_cendre",
				count = 5,
				label = "Récolter cinq sacs de farine de cendre",
			},
			{
				type = "deliver",
				target = "brechemoulin_habitant",
				item = "farine_cendre",
				count = 5,
				label = "Remettre la farine à la Meunière Jorna",
			},
		},
		reward = { xp = 350, ecus = 70 },
	},
	{
		id = "ch7_q3",
		chapter = "ch7",
		title = "Les pillards des salines",
		level = 29,
		prev = "ch7_q2",
		giver = "brechemoulin_donneur",
		dialogue = {
			"Des pillards ont pris les sentiers des salines. Ils volent les charrettes et laissent les blessés.",
			"Huit d'entre eux, et les digues seront de nouveau gardées. Ne les poursuis pas dans les bassins.",
		},
		objectives = {
			{
				type = "kill",
				target = "zone_champs_de_sel",
				count = 8,
				label = "Abattre huit pillards des salines",
			},
		},
		reward = { xp = 400, ecus = 80 },
	},
	{
		id = "ch7_q4",
		chapter = "ch7",
		title = "Les épouvantails",
		level = 31,
		prev = "ch7_q3",
		giver = "brechemoulin_habitant",
		dialogue = {
			"Les épouvantails de cendre quittent leurs piquets la nuit. Ils ont la forme des hommes qui gardaient les champs.",
			"Abats-en dix, puis reviens me dire s'ils ont laissé quelque chose dans les sillons.",
		},
		objectives = {
			{
				type = "kill",
				target = "zone_champs_de_sel",
				count = 10,
				label = "Abattre dix épouvantails de cendre",
			},
			{
				type = "talk",
				target = "brechemoulin_habitant",
				label = "Rendre compte à la Meunière Jorna",
			},
		},
		reward = { xp = 450, ecus = 90 },
	},
	{
		id = "ch7_q5",
		chapter = "ch7",
		title = "Des lés pour les digues",
		level = 33,
		prev = "ch7_q4",
		giver = "brechemoulin_marchand",
		dialogue = {
			"Les digues demandent des toiles goudronnées, et le lin manque. Tisse-moi deux lés.",
			"Une fois tissés, porte-les au Colporteur Brenn. Il les rachète au juste prix.",
		},
		objectives = {
			{ type = "craft", target = "tissu_lin", count = 2, label = "Tisser deux lés de lin" },
			{
				type = "talk",
				target = "brechemoulin_marchand",
				label = "Livrer les lés au Colporteur Brenn",
			},
		},
		reward = { xp = 500, ecus = 100 },
	},
	{
		id = "ch7_q6",
		chapter = "ch7",
		title = "Les hérons de sel",
		level = 35,
		prev = "ch7_q5",
		giver = "brechemoulin_donneur",
		dialogue = {
			"Les hérons de sel se posent sur les vannes et les font grincer. Les écluses ne tiennent plus.",
			"Douze d'entre eux suffiront pour que les vannes retrouvent leur place. Fais vite.",
		},
		objectives = {
			{
				type = "kill",
				target = "zone_champs_de_sel",
				count = 12,
				label = "Abattre douze hérons de sel",
			},
		},
		reward = { xp = 550, ecus = 110 },
	},
	{
		id = "ch7_q7",
		chapter = "ch7",
		title = "Les gardiens des bassins",
		level = 37,
		prev = "ch7_q6",
		giver = "brechemoulin_donneur",
		dialogue = {
			"Les gardiens des bassins ne quittent jamais leur poste. Ils barrent l'accès au moulin.",
			"Quatorze d'entre eux, et la route vers le moulin sera libre. Ne reste pas près de l'eau.",
		},
		objectives = {
			{
				type = "kill",
				target = "zone_champs_de_sel",
				count = 14,
				label = "Abattre quatorze gardiens des bassins",
			},
			{
				type = "talk",
				target = "brechemoulin_donneur",
				label = "Rendre compte au Sergent Ulric",
			},
		},
		reward = { xp = 600, ecus = 120 },
	},
	{
		id = "ch7_q8",
		chapter = "ch7",
		title = "Le Meunier Fendu",
		level = 39,
		prev = "ch7_q7",
		giver = "brechemoulin_donneur",
		dialogue = {
			"Le Meunier Fendu tient la meule depuis que le vent s'est arrêté. Il ne sait plus qu'il est mort.",
			"Ne le laisse pas moudre. Une fois vaincu, le moulin tournera de nouveau, et la digue tiendra.",
		},
		objectives = {
			{
				type = "kill",
				target = "meunier_fendu",
				count = 1,
				label = "Vaincre le Meunier Fendu",
			},
		},
		reward = { xp = 900, ecus = 200 },
	},

	-- Chapitre intermédiaire 8 : Sylve Grise, niveaux 40 à 54. Zone de farm et boss dans la Sylve Grise.
	{
		id = "ch8_q1",
		chapter = "ch8",
		title = "Les pistes de Hautépine",
		level = 40,
		prev = "ch7_q8",
		giver = "hautepine_donneur",
		dialogue = {
			"Les pistes de la Sylve Grise ont changé depuis la brume. Les bêtes passent où elles ne passaient jamais.",
			"Gagne Hautépine, puis retrouve-moi. Je te montrerai la piste la plus fraîche.",
		},
		objectives = {
			{
				type = "reach",
				target = "hautepine",
				label = "Gagner Hautépine, à la lisière des futaies",
			},
			{
				type = "talk",
				target = "hautepine_donneur",
				label = "Rencontrer la Chasseuse Rédan",
			},
		},
		reward = { xp = 700, ecus = 150 },
	},
	{
		id = "ch8_q2",
		chapter = "ch8",
		title = "Le bois de cendre",
		level = 42,
		prev = "ch8_q1",
		giver = "hautepine_habitant",
		dialogue = {
			"Le bois de cendre ne brûle plus dans nos fours : il faut le fendre et le sécher avant la saison.",
			"Récolte-m'en six morceaux, et porte-les au Fourreur Osvin. Il sait les préparer.",
		},
		objectives = {
			{
				type = "gather",
				target = "bois_cendre",
				count = 6,
				label = "Récolter six morceaux de bois de cendre",
			},
			{
				type = "deliver",
				target = "hautepine_marchand",
				item = "bois_cendre",
				count = 6,
				label = "Livrer le bois au Fourreur Osvin",
			},
		},
		reward = { xp = 750, ecus = 160 },
	},
	{
		id = "ch8_q3",
		chapter = "ch8",
		title = "Les bêtes de la futaie",
		level = 44,
		prev = "ch8_q2",
		giver = "hautepine_donneur",
		dialogue = {
			"Les sangliers cuirassés ont défoncé la palissade du chemin. Les chasseurs ne passent plus seuls.",
			"Douze bêtes abattues, et les convois repasseront par la futaie sans escorte.",
		},
		objectives = {
			{
				type = "kill",
				target = "zone_sylve_grise",
				count = 12,
				label = "Abattre douze bêtes de la futaie",
			},
		},
		reward = { xp = 800, ecus = 170 },
	},
	{
		id = "ch8_q4",
		chapter = "ch8",
		title = "Des planches pour la lisière",
		level = 46,
		prev = "ch8_q3",
		giver = "hautepine_marchand",
		dialogue = {
			"Les palissades tombent sous les coups. Il faut retailler les planches du chemin.",
			"Deux planches de cendre suffiront. Rapporte-les-moi, je les poserai moi-même.",
		},
		objectives = {
			{
				type = "craft",
				target = "planche_cendre",
				count = 2,
				label = "Tailler deux planches de cendre",
			},
			{
				type = "talk",
				target = "hautepine_marchand",
				label = "Montrer les planches au Fourreur Osvin",
			},
		},
		reward = { xp = 850, ecus = 180 },
	},
	{
		id = "ch8_q5",
		chapter = "ch8",
		title = "Le fil des araignées",
		level = 48,
		prev = "ch8_q4",
		giver = "hautepine_habitant",
		dialogue = {
			"Les araignées de bruine tendent leurs fils entre les pins. Les bêtes s'y prennent et y meurent.",
			"Quatorze créatures de la brume, et la route de la lisière redeviendra sûre pour les bûcherons.",
		},
		objectives = {
			{
				type = "kill",
				target = "zone_sylve_grise",
				count = 14,
				label = "Abattre quatorze bêtes de la brume",
			},
		},
		reward = { xp = 900, ecus = 190 },
	},
	{
		id = "ch8_q6",
		chapter = "ch8",
		title = "La piste du guide",
		level = 50,
		prev = "ch8_q5",
		giver = "hautepine_passeur",
		dialogue = {
			"Le cerf blanc a été vu près du relais. Je ne sais pas ce qu'il cherche, mais il laisse des traces.",
			"Suis la piste jusqu'au relais de la Sylve, puis dis-moi ce que tu as vu.",
		},
		objectives = {
			{
				type = "reach",
				target = "relais_de_la_sylve",
				label = "Suivre la piste jusqu'au relais de la Sylve",
			},
			{ type = "talk", target = "hautepine_passeur", label = "Rendre compte au Guide Fenn" },
		},
		reward = { xp = 950, ecus = 200 },
	},
	{
		id = "ch8_q7",
		chapter = "ch8",
		title = "Les cerfs-spectres",
		level = 52,
		prev = "ch8_q6",
		giver = "hautepine_donneur",
		dialogue = {
			"Les cerfs-spectres se tiennent en lisière, immobiles comme des statues. Ils ne fuient plus.",
			"Quatorze créatures de la lisière, et le cerf blanc ne trouvera plus de troupeau pour le suivre.",
		},
		objectives = {
			{
				type = "kill",
				target = "zone_sylve_grise",
				count = 14,
				label = "Abattre quatorze créatures de la lisière",
			},
		},
		reward = { xp = 1000, ecus = 220 },
	},
	{
		id = "ch8_q8",
		chapter = "ch8",
		title = "Le Cerf Blanc des Brumes",
		level = 54,
		prev = "ch8_q7",
		giver = "hautepine_donneur",
		dialogue = {
			"Le cerf blanc marche dans la brume et ne s'arrête jamais. Plusieurs chasseurs l'ont suivi sans revenir.",
			"Ne le suis pas seul. S'il tombe, dis-nous ce qu'il protégeait sous les pins.",
		},
		objectives = {
			{
				type = "kill",
				target = "cerf_blanc_des_brumes",
				count = 1,
				label = "Vaincre le Cerf Blanc des Brumes",
			},
		},
		reward = { xp = 1100, ecus = 260 },
	},

	-- Chapitre 1 : Brume-Noire
	{
		id = "ch1_q1",
		chapter = "ch1",
		title = "Les mains qui se souviennent",
		level = 55,
		prev = "ch8_q8",
		giver = "croquevase_habitant",
		dialogue = {
			"Tes paumes ont des cals de forge. Ici, on n'a que de la boue sous les ongles.",
			"Je suis Mère Corvane. Nous cherchons ce que la Rupture a englouti dans l'eau. Tu peux nous aider.",
		},
		objectives = {
			{
				type = "reach",
				target = "croquevase",
				label = "Gagner Croquevase, au bord des tourbières",
			},
			{ type = "talk", target = "croquevase_habitant", label = "Parler à Mère Corvane" },
		},
		reward = { xp = 1200, ecus = 300 },
	},
	{
		id = "ch1_q2",
		chapter = "ch1",
		title = "Les herbes pâles",
		level = 58,
		prev = "ch1_q1",
		giver = "croquevase_donneur",
		dialogue = {
			"L'herbe pâle pousse sur les berges. Sans elle, mes baumes ne tiennent plus.",
			"Rapporte-m'en six. Tu les trouveras là où la brume ne se lève jamais.",
		},
		objectives = {
			{
				type = "gather",
				target = "herbe_pale",
				count = 6,
				label = "Récolter six herbes pâles",
			},
			{
				type = "deliver",
				target = "croquevase_donneur",
				item = "herbe_pale",
				count = 6,
				label = "Remettre les herbes à l'Apothicaire Ysmé",
			},
		},
		reward = { xp = 1400, ecus = 300 },
	},
	{
		id = "ch1_q3",
		chapter = "ch1",
		title = "Les crapauds de tourbe",
		level = 62,
		prev = "ch1_q2",
		giver = "croquevase_donneur",
		dialogue = {
			"Les crapauds de tourbe ont envahi les berges. Ils mangent tout ce qui respire.",
			"Abats-en douze. Je te paierai en écus, et en conseils si tu en veux.",
		},
		objectives = {
			{
				type = "kill",
				target = "zone_brume_noire",
				count = 12,
				label = "Abattre douze créatures des tourbières",
			},
		},
		reward = { xp = 1800, ecus = 400 },
	},
	{
		id = "ch1_q4",
		chapter = "ch1",
		title = "Le murmure",
		level = 66,
		prev = "ch1_q3",
		giver = "croquevase_habitant",
		dialogue = {
			"La crypte ne s'ouvre qu'à qui porte un objet maudit. Les Murmurants en ont un pour toi.",
			"Retourne voir la crypte quand tu auras compris ce qu'elle attend. Elle ne répond pas aux questions.",
		},
		objectives = {
			{
				type = "talk",
				target = "croquevase_habitant",
				label = "Demander à Mère Corvane où mène la crypte",
			},
			{
				type = "reach",
				target = "cryptes_de_brume_noire",
				label = "Trouver les cryptes de Brume-Noire",
			},
		},
		reward = { xp = 2100, ecus = 450 },
		placeholder = true,
	},
	{
		id = "ch1_q5",
		chapter = "ch1",
		title = "Des cuirs pour la traversée",
		level = 70,
		prev = "ch1_q4",
		giver = "croquevase_marchand",
		dialogue = {
			"Les marais rongent le cuir. Tanne-m'en deux pour que les hommes passent les eaux.",
			"Le tannage prend du temps, mais il vaut la peine. Reviens me voir quand c'est fait.",
		},
		objectives = {
			{ type = "craft", target = "cuir_tanne", count = 2, label = "Tanner deux cuirs" },
			{
				type = "talk",
				target = "croquevase_marchand",
				label = "Rendre les cuirs à Marchand Gorse",
			},
		},
		reward = { xp = 2300, ecus = 500 },
	},
	{
		id = "ch1_q6",
		chapter = "ch1",
		title = "Le pont des noyés",
		level = 73,
		prev = "ch1_q5",
		giver = "croquevase_donneur",
		dialogue = {
			"La crypte respire la nuit, la Mère l'a dit. Ne descends pas seul.",
			"Il y a un vieux pont, une grille et une lueur verte. Le reste, tu le verras sur place.",
		},
		objectives = {
			{ type = "reach", target = "pont_des_noyes", label = "Traverser le pont des noyés" },
		},
		reward = { xp = 2600, ecus = 550 },
		placeholder = true,
	},
	{
		id = "ch1_q7",
		chapter = "ch1",
		title = "Les feux-follets",
		level = 77,
		prev = "ch1_q6",
		giver = "croquevase_habitant",
		dialogue = {
			"Les feux-follets guident les noyés. Éteins-les, et la Mère restera seule.",
			"Il en faut quatorze. Ne te fie pas à leur lueur, elle ment toujours.",
		},
		objectives = {
			{
				type = "kill",
				target = "zone_brume_noire",
				count = 14,
				label = "Éteindre quatorze feux-follets",
			},
		},
		reward = { xp = 2900, ecus = 600 },
	},
	{
		id = "ch1_q8",
		chapter = "ch1",
		title = "La Mère des Noyés",
		level = 80,
		prev = "ch1_q7",
		giver = "croquevase_donneur",
		dialogue = {
			"Elle était des nôtres, avant l'eau. C'est elle qui garde la part du Pacte.",
			"Ne lui parle pas de son passé. Abats-la, et rapporte-nous ce qu'elle protège.",
		},
		objectives = {
			{
				type = "kill",
				target = "mere_des_noyes",
				count = 1,
				label = "Vaincre la Mère des Noyés",
			},
		},
		reward = { xp = 3500, ecus = 800 },
	},

	-- Chapitre 2 : Col Noir
	{
		id = "ch2_q1",
		chapter = "ch2",
		title = "La fonderie froide",
		level = 82,
		prev = "ch1_q8",
		giver = "cruxmont_habitant",
		dialogue = {
			"La fonderie est froide depuis trois jours. Quelque chose sous la galerie gêne les coulées.",
			"Prends la passerelle du Muletier Horn : elle évite les éboulis de la route basse.",
		},
		objectives = {
			{ type = "reach", target = "cruxmont", label = "Gagner Cruxmont, la cité des fosses" },
			{ type = "talk", target = "cruxmont_habitant", label = "Parler à la Fondeuse Oda" },
		},
		reward = { xp = 2500, ecus = 450 },
	},
	{
		id = "ch2_q2",
		chapter = "ch2",
		title = "Le fer de la fosse",
		level = 86,
		prev = "ch2_q1",
		giver = "cruxmont_donneur",
		dialogue = {
			"Il nous manque du fer brut pour relancer les coulées.",
			"Descends dans la fosse, ramasse-en huit, et rapporte-les-moi avant la relève.",
		},
		objectives = {
			{
				type = "gather",
				target = "fer_brut",
				count = 8,
				label = "Récolter huit morceaux de fer brut",
			},
			{
				type = "deliver",
				target = "cruxmont_donneur",
				item = "fer_brut",
				count = 8,
				label = "Remettre le fer au Chef de fosse Barrak",
			},
		},
		reward = { xp = 2800, ecus = 500 },
	},
	{
		id = "ch2_q3",
		chapter = "ch2",
		title = "Les golems de schiste",
		level = 91,
		prev = "ch2_q2",
		giver = "cruxmont_donneur",
		dialogue = {
			"Les golems de schiste ont quitté leur galerie. Ils frappent les étais.",
			"Douze golems à abattre avant qu'un étai ne tombe sur une équipe entière.",
		},
		objectives = {
			{
				type = "kill",
				target = "zone_col_noir",
				count = 12,
				label = "Abattre douze golems de schiste",
			},
		},
		reward = { xp = 3100, ecus = 550 },
	},
	{
		id = "ch2_q4",
		chapter = "ch2",
		title = "Le moule",
		level = 95,
		prev = "ch2_q3",
		giver = "cruxmont_habitant",
		dialogue = {
			"Il faut des lingots propres pour que la coulée tienne. Les vieux moules sont fendus.",
			"Fonds-m'en quatre. Sans eux, je ne peux rien refaire.",
		},
		objectives = {
			{
				type = "craft",
				target = "lingot_fer",
				count = 4,
				label = "Fondre quatre lingots de fer",
			},
			{
				type = "talk",
				target = "cruxmont_marchand",
				label = "Montrer les lingots à l'Intendante Moire",
			},
		},
		reward = { xp = 3300, ecus = 600 },
	},
	{
		id = "ch2_q5",
		chapter = "ch2",
		title = "Le passage du Muletier",
		level = 99,
		prev = "ch2_q4",
		giver = "cruxmont_passeur",
		dialogue = {
			"Mes mules ne passent plus à la Trouée. Quelque chose les effraie là-bas.",
			"Va voir ce qui se passe au passage, et dis-moi si c'est une bête ou pire.",
		},
		objectives = {
			{
				type = "reach",
				target = "trouee_de_cruxmont",
				label = "Atteindre la Trouée de Cruxmont",
			},
			{
				type = "talk",
				target = "cruxmont_passeur",
				label = "Rendre compte au Muletier Horn",
			},
		},
		reward = { xp = 3500, ecus = 650 },
		placeholder = true,
	},
	{
		id = "ch2_q6",
		chapter = "ch2",
		title = "Les chauves-souris de fosse",
		level = 103,
		prev = "ch2_q5",
		giver = "cruxmont_donneur",
		dialogue = {
			"Les chauves-souris de fosse ont couvert la galerie est. Les lampes ne les effraient plus.",
			"Quatorze, c'est le compte qu'il me faut pour rouvrir la galerie aux équipes.",
		},
		objectives = {
			{
				type = "kill",
				target = "zone_col_noir",
				count = 14,
				label = "Abattre quatorze chauves-souris de fosse",
			},
		},
		reward = { xp = 3700, ecus = 700 },
	},
	{
		id = "ch2_q7",
		chapter = "ch2",
		title = "Le marteau sans maître",
		level = 107,
		prev = "ch2_q6",
		giver = "cruxmont_habitant",
		dialogue = {
			"Un marteau reste sur l'enclume depuis la dernière coulée. Personne n'ose le toucher.",
			"Quand tu l'auras vu, tu comprendras pourquoi le Contremaître ne sort plus de sa galerie.",
		},
		objectives = {
			{
				type = "kill",
				target = "zone_col_noir",
				count = 10,
				label = "Abattre dix gardes de la fosse",
			},
			{
				type = "talk",
				target = "cruxmont_habitant",
				label = "Rendre compte à la Fondeuse Oda",
			},
		},
		reward = { xp = 3900, ecus = 750 },
	},
	{
		id = "ch2_q8",
		chapter = "ch2",
		title = "Le Contremaître de Fer",
		level = 110,
		prev = "ch2_q7",
		giver = "cruxmont_donneur",
		dialogue = {
			"Il garde l'entrée du cœur de la mine, là où la fonte se fait encore.",
			"Il exécute des ordres anciens, sans les comprendre. Ne lui laisse pas l'initiative.",
		},
		objectives = {
			{
				type = "kill",
				target = "contremaitre_de_fer",
				count = 1,
				label = "Vaincre le Contremaître de Fer",
			},
		},
		reward = { xp = 4500, ecus = 900 },
	},

	-- Chapitre 3 : Sablerune
	{
		id = "ch3_q1",
		chapter = "ch3",
		title = "Les rouleaux de Cantelame",
		level = 113,
		prev = "ch2_q8",
		giver = "cantelame_habitant",
		dialogue = {
			"Il existe une copie de la Rupture. Un caravanier l'a vue dans une cave de sable.",
			"Je ne peux pas y aller seule. Cherche d'abord l'appui du négociant, il connaît les routes.",
		},
		objectives = {
			{
				type = "reach",
				target = "cantelame",
				label = "Gagner Cantelame, la ville des caravanes",
			},
			{ type = "talk", target = "cantelame_habitant", label = "Parler à l'Archiviste Mina" },
		},
		reward = { xp = 4000, ecus = 800 },
	},
	{
		id = "ch3_q2",
		chapter = "ch3",
		title = "Le grain des caravanes",
		level = 116,
		prev = "ch3_q1",
		giver = "cantelame_donneur",
		dialogue = {
			"Les caravanes manquent de farine. Sans elle, les gardes ne tiennent pas l'étape.",
			"Récolte-m'en six, et porte-les à l'Épicière Daria. Elle paiera le juste prix.",
		},
		objectives = {
			{
				type = "gather",
				target = "farine_cendre",
				count = 6,
				label = "Récolter six sacs de farine de cendre",
			},
			{
				type = "deliver",
				target = "cantelame_marchand",
				item = "farine_cendre",
				count = 6,
				label = "Livrer la farine à l'Épicière Daria",
			},
		},
		reward = { xp = 4300, ecus = 850 },
	},
	{
		id = "ch3_q3",
		chapter = "ch3",
		title = "Les scorpions de verre",
		level = 119,
		prev = "ch3_q2",
		giver = "cantelame_donneur",
		dialogue = {
			"Les scorpions de verre tranchent les bâches des tentes. Il faut les chasser.",
			"Douze suffiront pour que la route redevienne sûre entre les dunes.",
		},
		objectives = {
			{
				type = "kill",
				target = "zone_sablerune",
				count = 12,
				label = "Abattre douze scorpions de verre",
			},
		},
		reward = { xp = 4600, ecus = 900 },
	},
	{
		id = "ch3_q4",
		chapter = "ch3",
		title = "Le puits des Archives",
		level = 122,
		prev = "ch3_q3",
		giver = "cantelame_habitant",
		dialogue = {
			"Le puits s'est enfoncé dans le sable. C'est là que dorment les rouleaux.",
			"Descends avec une lampe, et ne touche à rien sans me prévenir. Certaines pages se défont à l'air.",
		},
		objectives = {
			{
				type = "reach",
				target = "archives_enfouies_sablerune",
				label = "Descendre dans les Archives enfouies",
			},
		},
		reward = { xp = 4900, ecus = 950 },
		placeholder = true,
	},
	{
		id = "ch3_q5",
		chapter = "ch3",
		title = "Les momies de sel",
		level = 125,
		prev = "ch3_q4",
		giver = "cantelame_donneur",
		dialogue = {
			"Les momies de sel gardent les accès. Elles ne se fatiguent pas et ne se rendent pas.",
			"Quatorze, puis nous pourrons ouvrir les salles de lecture aux archivistes.",
		},
		objectives = {
			{
				type = "kill",
				target = "zone_sablerune",
				count = 14,
				label = "Abattre quatorze momies de sel",
			},
		},
		reward = { xp = 5200, ecus = 1000 },
	},
	{
		id = "ch3_q6",
		chapter = "ch3",
		title = "La copie de la Rupture",
		level = 128,
		prev = "ch3_q5",
		giver = "cantelame_habitant",
		dialogue = {
			"Le rouleau est fragile. Il faut une toile neuve pour le protéger du sable.",
			"Tisse-la-moi avec du lin. Deux lés suffiront, et je ferai le reste.",
		},
		objectives = {
			{ type = "craft", target = "tissu_lin", count = 2, label = "Tisser deux lés de lin" },
			{
				type = "talk",
				target = "cantelame_habitant",
				label = "Relire la copie avec l'Archiviste Mina",
			},
		},
		reward = { xp = 5500, ecus = 1050 },
	},
	{
		id = "ch3_q7",
		chapter = "ch3",
		title = "Les vers des dunes",
		level = 131,
		prev = "ch3_q6",
		giver = "cantelame_donneur",
		dialogue = {
			"Les vers des dunes creusent sous les salles. Le sol cède sous les pas.",
			"Dix vers, et la salle de lecture tiendra jusqu'au bout de la copie.",
		},
		objectives = {
			{
				type = "kill",
				target = "zone_sablerune",
				count = 10,
				label = "Abattre dix vers des dunes",
			},
		},
		reward = { xp = 5800, ecus = 1100 },
	},
	{
		id = "ch3_q8",
		chapter = "ch3",
		title = "L'Archiviste Desséché",
		level = 135,
		prev = "ch3_q7",
		giver = "cantelame_habitant",
		dialogue = {
			"Le gardien des rouleaux connaît le nom de celui qui a décidé la Rupture.",
			"Il parlera en premier, puis il combattra. Ne te laisse pas détourner par ses paroles.",
		},
		objectives = {
			{
				type = "kill",
				target = "archiviste_desseche",
				count = 1,
				label = "Vaincre l'Archiviste Desséché",
			},
		},
		reward = { xp = 6500, ecus = 1200 },
	},

	-- Chapitre 4 : Couronne Blanche
	{
		id = "ch4_q1",
		chapter = "ch4",
		title = "Le col des vents",
		level = 138,
		prev = "ch3_q8",
		giver = "vigile_sur_neige_donneur",
		dialogue = {
			"Tu arrives à temps. Le col nous a déjà pris trois guetteurs.",
			"Gagne Vigile-sur-Neige, puis rends-toi chez la Guérisseuse Lunne.",
		},
		objectives = {
			{ type = "reach", target = "vigile_sur_neige", label = "Gagner Vigile-sur-Neige" },
			{
				type = "talk",
				target = "vigile_sur_neige_habitant",
				label = "Rencontrer la Guérisseuse Lunne",
			},
		},
		reward = { xp = 6000, ecus = 1300 },
	},
	{
		id = "ch4_q2",
		chapter = "ch4",
		title = "Les gelés du col",
		level = 142,
		prev = "ch4_q1",
		giver = "vigile_sur_neige_habitant",
		dialogue = {
			"Ceux qui reviennent du plateau gèlent sur place. Leur chair reste souple, mais leur cœur se tait.",
			"Il me faut des cristaux de givre pour les réchauffer. Six, pas un de plus.",
		},
		objectives = {
			{
				type = "gather",
				target = "cristal_givre",
				count = 6,
				label = "Récolter six cristaux de givre",
			},
			{
				type = "deliver",
				target = "vigile_sur_neige_habitant",
				item = "cristal_givre",
				count = 6,
				label = "Remettre les cristaux à la Guérisseuse Lunne",
			},
		},
		reward = { xp = 6500, ecus = 1350 },
	},
	{
		id = "ch4_q3",
		chapter = "ch4",
		title = "Les loups blancs",
		level = 146,
		prev = "ch4_q2",
		giver = "vigile_sur_neige_donneur",
		dialogue = {
			"Les loups blancs suivent les caravanes jusqu'aux portes. Ils ne mordent pas, ils attendent.",
			"Douze loups, et la route vers l'Escalier des Veilleurs sera libre.",
		},
		objectives = {
			{
				type = "kill",
				target = "zone_couronne_blanche",
				count = 12,
				label = "Abattre douze loups blancs",
			},
		},
		reward = { xp = 7000, ecus = 1400 },
	},
	{
		id = "ch4_q4",
		chapter = "ch4",
		title = "Le givre qui respire",
		level = 150,
		prev = "ch4_q3",
		giver = "vigile_sur_neige_donneur",
		dialogue = {
			"La glace du col se fend la nuit. Il faut prélever là où elle est la plus pure.",
			"Huit cristaux, pris proprement. Le Gardien les sentira si tu les arraches à la lame.",
		},
		objectives = {
			{
				type = "gather",
				target = "cristal_givre",
				count = 8,
				label = "Récolter huit cristaux de givre purs",
			},
		},
		reward = { xp = 7500, ecus = 1450 },
	},
	{
		id = "ch4_q5",
		chapter = "ch4",
		title = "Un manteau pour la garnison",
		level = 154,
		prev = "ch4_q4",
		giver = "vigile_sur_neige_marchand",
		dialogue = {
			"Les Veilleurs gèlent sous leurs cuirs. Il faut doubler les manteaux avant la relève.",
			"Tanne quatre cuirs et porte-les-moi. Je fais le reste de la couture.",
		},
		objectives = {
			{ type = "craft", target = "cuir_tanne", count = 4, label = "Tanner quatre cuirs" },
			{
				type = "talk",
				target = "vigile_sur_neige_marchand",
				label = "Remettre les manteaux au Cantinier Ruben",
			},
		},
		reward = { xp = 8000, ecus = 1500 },
	},
	{
		id = "ch4_q6",
		chapter = "ch4",
		title = "Les revenants gelés",
		level = 157,
		prev = "ch4_q5",
		giver = "vigile_sur_neige_donneur",
		dialogue = {
			"Les revenants gelés marchent sur le col. Ils ont la forme d'hommes que l'on a connus.",
			"Quatorze, et la Maréchale pourra enfin fermer la porte du col.",
		},
		objectives = {
			{
				type = "kill",
				target = "zone_couronne_blanche",
				count = 14,
				label = "Abattre quatorze revenants gelés",
			},
		},
		reward = { xp = 8500, ecus = 1550 },
	},
	{
		id = "ch4_q7",
		chapter = "ch4",
		title = "L'Escalier des Veilleurs",
		level = 159,
		prev = "ch4_q6",
		giver = "vigile_sur_neige_donneur",
		dialogue = {
			"L'escalier mène à la chambre. Personne ne l'a monté depuis la dernière garde.",
			"Monte-le en tête de notre patrouille, et ne te penche pas au-dessus des marches.",
		},
		objectives = {
			{
				type = "reach",
				target = "escalier_des_veilleurs",
				label = "Monter l'Escalier des Veilleurs",
			},
		},
		reward = { xp = 8700, ecus = 1600 },
		placeholder = true,
	},
	{
		id = "ch4_q8",
		chapter = "ch4",
		title = "Le Gardien du Col Glacé",
		level = 160,
		prev = "ch4_q7",
		giver = "vigile_sur_neige_donneur",
		dialogue = {
			"Le Gardien veille le Sceau dans la glace. Il est juste, mais il ne cède pas.",
			"Si tu tombes, nous garderons ton nom. Si tu passes, dis-nous ce qu'il y a dans la chambre.",
		},
		objectives = {
			{
				type = "kill",
				target = "gardien_du_col_glace",
				count = 1,
				label = "Vaincre le Gardien du Col Glacé",
			},
		},
		reward = { xp = 9500, ecus = 1700 },
	},

	-- Chapitre 5 : Cendres Vives
	{
		id = "ch5_q1",
		chapter = "ch5",
		title = "Le dernier atelier",
		level = 162,
		prev = "ch4_q8",
		giver = "brasillon_donneur",
		dialogue = {
			"Brasillon a survécu aux coulées parce que nous forgeons au bord de la mort. Tu le sens ?",
			"Va voir le Cendrier Yuu : il garde les cendres, et peut-être des réponses sur la signature.",
		},
		objectives = {
			{
				type = "reach",
				target = "brasillon",
				label = "Gagner Brasillon, au bord du cratère",
			},
			{
				type = "talk",
				target = "brasillon_donneur",
				label = "Rencontrer le Forge-maître Kolven",
			},
		},
		reward = { xp = 9000, ecus = 2000 },
	},
	{
		id = "ch5_q2",
		chapter = "ch5",
		title = "La braise qui ne s'éteint pas",
		level = 166,
		prev = "ch5_q1",
		giver = "brasillon_donneur",
		dialogue = {
			"Ma braise s'use. Sans braise pure, je ne peux plus cuire les lames du Sceau.",
			"Six morceaux de braise pure, tirés des coulées. Pas de métal, pas de bois, seulement la braise.",
		},
		objectives = {
			{
				type = "gather",
				target = "braise_pure",
				count = 6,
				label = "Récolter six morceaux de braise pure",
			},
			{
				type = "deliver",
				target = "brasillon_donneur",
				item = "braise_pure",
				count = 6,
				label = "Remettre la braise au Forge-maître Kolven",
			},
		},
		reward = { xp = 9500, ecus = 2100 },
	},
	{
		id = "ch5_q3",
		chapter = "ch5",
		title = "Les salamandres",
		level = 170,
		prev = "ch5_q2",
		giver = "brasillon_habitant",
		dialogue = {
			"Les salamandres ont investi les anciens fours. Elles brûlent les cendres qu'on tente de recueillir.",
			"Douze salamandres, et je pourrai enfin trier les cendres des morts.",
		},
		objectives = {
			{
				type = "kill",
				target = "zone_cendres_vives",
				count = 12,
				label = "Abattre douze salamandres",
			},
		},
		reward = { xp = 10000, ecus = 2200 },
	},
	{
		id = "ch5_q4",
		chapter = "ch5",
		title = "Les marques",
		level = 174,
		prev = "ch5_q3",
		giver = "brasillon_donneur",
		dialogue = {
			"Il faut refondre le fer des vieux outils pour lire la signature gravée sur les lames.",
			"Six lingots, et je te montrerai la marque qui relie les lames entre elles.",
		},
		objectives = {
			{
				type = "craft",
				target = "lingot_fer",
				count = 6,
				label = "Fondre six lingots de fer",
			},
			{
				type = "talk",
				target = "brasillon_habitant",
				label = "Montrer les lingots au Cendrier Yuu",
			},
		},
		reward = { xp = 10500, ecus = 2300 },
	},
	{
		id = "ch5_q5",
		chapter = "ch5",
		title = "Les forgerons calcinés",
		level = 177,
		prev = "ch5_q4",
		giver = "brasillon_donneur",
		dialogue = {
			"Les forgerons calcinés gardent encore leurs marteaux. Ils frappent la pierre sans fin.",
			"Quatorze, et le chemin vers la faille sera libre pour les équipes.",
		},
		objectives = {
			{
				type = "kill",
				target = "zone_cendres_vives",
				count = 14,
				label = "Abattre quatorze forgerons calcinés",
			},
		},
		reward = { xp = 11000, ecus = 2400 },
	},
	{
		id = "ch5_q6",
		chapter = "ch5",
		title = "La faille de Brasillon",
		level = 180,
		prev = "ch5_q5",
		giver = "brasillon_habitant",
		dialogue = {
			"La faille s'ouvre à la saison sèche. C'est maintenant qu'il faut descendre.",
			"Ne reste pas seul sous les coulées. Le Cendrier Premier défend l'atelier depuis des siècles.",
		},
		objectives = {
			{
				type = "reach",
				target = "faille_de_brasillon",
				label = "Descendre dans la faille de Brasillon",
			},
		},
		reward = { xp = 11500, ecus = 2500 },
		placeholder = true,
	},
	{
		id = "ch5_q7",
		chapter = "ch5",
		title = "La signature",
		level = 183,
		prev = "ch5_q6",
		giver = "brasillon_marchand",
		dialogue = {
			"Chaque lame de la ville porte la même marque. Je ne l'avais jamais regardée de près.",
			"Montre-la au Cendrier Yuu. Il saura dire à qui elle appartenait.",
		},
		objectives = {
			{
				type = "talk",
				target = "brasillon_habitant",
				label = "Montrer la marque au Cendrier Yuu",
			},
		},
		reward = { xp = 12000, ecus = 2600 },
	},
	{
		id = "ch5_q8",
		chapter = "ch5",
		title = "Le Cendrier Premier",
		level = 185,
		prev = "ch5_q7",
		giver = "brasillon_donneur",
		dialogue = {
			"Il ne parle pas, il forge. C'est pour cela qu'il est dangereux.",
			"Vaincs-le, et rapporte la marque. Le dernier atelier nous attend sous l'Antique Couronne.",
		},
		objectives = {
			{
				type = "kill",
				target = "cendrier_premier",
				count = 1,
				label = "Vaincre le Cendrier Premier",
			},
		},
		reward = { xp = 13000, ecus = 2800 },
	},

	-- Chapitre 6 : Antique Couronne
	{
		id = "ch6_q1",
		chapter = "ch6",
		title = "Les ruines de la Couronne",
		level = 188,
		prev = "ch5_q8",
		giver = "aureval_habitant",
		dialogue = {
			"Les marques de Cantelame, Cruxmont et Brasillon portent le même nom. Il est gravé sur le plateau.",
			"Va prévenir le Haut Enclumier, puis reviens me dire ce que tu as vu dans les allées.",
		},
		objectives = {
			{
				type = "talk",
				target = "aureval_habitant",
				label = "Montrer les marques à la Grande Archiviste Verane",
			},
			{
				type = "talk",
				target = "aureval_donneur",
				label = "Prévenir le Haut Enclumier Garrick Sol",
			},
		},
		reward = { xp = 12000, ecus = 3500 },
	},
	{
		id = "ch6_q2",
		chapter = "ch6",
		title = "Les sentinelles",
		level = 190,
		prev = "ch6_q1",
		giver = "aureval_donneur",
		dialogue = {
			"Les sentinelles de pierre gardent les allées. Elles ne voient pas les vivants, seulement les marques.",
			"Douze d'entre elles, et l'allée restera ouverte aux gens de la ville.",
		},
		objectives = {
			{
				type = "kill",
				target = "zone_antique_couronne",
				count = 12,
				label = "Abattre douze sentinelles de pierre",
			},
		},
		reward = { xp = 12500, ecus = 3700 },
	},
	{
		id = "ch6_q3",
		chapter = "ch6",
		title = "La chambre du plateau",
		level = 192,
		prev = "ch6_q2",
		giver = "aureval_habitant",
		dialogue = {
			"La chambre est creusée sous le plateau. Ses entrées sont anciennes, mais on les trouve.",
			"Prends la rampe du nord. Elle mène à un seuil de pierre noire que personne n'a franchi.",
		},
		objectives = {
			{
				type = "reach",
				target = "chambre_du_plateau",
				label = "Atteindre la chambre sous le plateau",
			},
		},
		reward = { xp = 13000, ecus = 3900 },
		placeholder = true,
	},
	{
		id = "ch6_q4",
		chapter = "ch6",
		title = "Les ombres des Archives",
		level = 194,
		prev = "ch6_q3",
		giver = "aureval_donneur",
		dialogue = {
			"Les ombres des Archives errent dans les galeries. Elles répètent des phrases que personne n'a dites.",
			"Quatorze ombres, pour que la Grande Archiviste puisse lire ce qu'elles récitent.",
		},
		objectives = {
			{
				type = "kill",
				target = "zone_antique_couronne",
				count = 14,
				label = "Abattre quatorze ombres des Archives",
			},
		},
		reward = { xp = 13500, ecus = 4100 },
	},
	{
		id = "ch6_q5",
		chapter = "ch6",
		title = "Le Sceau rassemblé",
		level = 195,
		prev = "ch6_q4",
		giver = "aureval_habitant",
		dialogue = {
			"Il ne manque plus que la dernière pièce : le souvenir lui-même.",
			"Garrick Sol doit voir les lames avant que tu n'y touches. Il connaît la main qui les a faites.",
		},
		objectives = {
			{
				type = "talk",
				target = "aureval_habitant",
				label = "Rendre compte à la Grande Archiviste Verane",
			},
			{
				type = "talk",
				target = "aureval_donneur",
				label = "Montrer les lames à Garrick Sol",
			},
		},
		reward = { xp = 13800, ecus = 4300 },
	},
	{
		id = "ch6_q6",
		chapter = "ch6",
		title = "Des lingots pour le seuil",
		level = 196,
		prev = "ch6_q5",
		giver = "aureval_marchand",
		dialogue = {
			"Le seuil demande un renfort de fer, et ce fer doit être fondu ici, sur le plateau.",
			"Six lingots, et la porte se laissera ouvrir sans que la pierre ne se brise.",
		},
		objectives = {
			{
				type = "craft",
				target = "lingot_fer",
				count = 6,
				label = "Fondre six lingots de fer pour le seuil",
			},
		},
		reward = { xp = 14000, ecus = 4500 },
	},
	{
		id = "ch6_q7",
		chapter = "ch6",
		title = "Les statues veilleuses",
		level = 198,
		prev = "ch6_q6",
		giver = "aureval_donneur",
		dialogue = {
			"Les statues veilleuses défendent le seuil. Elles ne tombent que devant une lame qui les respecte.",
			"Celle-ci est la gardienne du seuil. Vaincs-la, et le Souvenir t'attendra dans la chambre.",
		},
		objectives = {
			{
				type = "kill",
				target = "statue_veilleuse",
				count = 1,
				label = "Vaincre la Statue Veilleuse",
			},
		},
		reward = { xp = 14500, ecus = 4700 },
	},
	{
		id = "ch6_q8",
		chapter = "ch6",
		title = "Le Souvenir du Premier Forgeron",
		level = 199,
		prev = "ch6_q7",
		giver = "aureval_habitant",
		dialogue = {
			"Le Premier Forgeron a laissé ce souvenir pour qu'on décide à sa place. Ne le laisse pas faire.",
			"Quand il tombera, tu sauras ce qui a brisé le premier Sceau, et ce qui reste à faire.",
		},
		objectives = {
			{
				type = "kill",
				target = "souvenir_du_premier_forgeron",
				count = 1,
				label = "Vaincre le Souvenir du Premier Forgeron",
			},
		},
		reward = { xp = 16000, ecus = 5000 },
	},
}

local StoryChapters: Data = {
	startAfter = "prologue_aureval",
	firstId = "ch7_q1",
	chapters = chapters,
	quests = quests,
}

return StoryChapters
