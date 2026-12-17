--!strict
-- Prologue de l'intrigue principale (données) : huit quêtes enchaînées, du port d'Anse-aux-Mouettes
-- jusqu'à la capitale Auréval, sur le plateau central. Tous les identifiants renvoient à des données
-- existantes (NpcData, ContinentData, Bestiary, MaterialData, CraftRecipeData) : vérifié par les tests.
--
-- `prev` : quête précédente (chaînage linéaire, sans cycle). `level` : niveau minimal, strictement
-- croissant le long de la chaîne. Chaque objectif a un `type` :
--   talk (parler à un PNJ), reach (atteindre un lieu), kill (abattre des créatures d'une zone),
--   gather (récolter un matériau), craft (fabriquer un objet), deliver (remettre un matériau à un PNJ).
-- `target` : identifiant visé ; `count` : quantité (1 par défaut) ; `item` : matériau, pour `deliver`.
-- `label` : texte court affiché dans le journal.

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

export type Quest = {
	id: string,
	title: string,
	level: number,
	prev: string?,
	giver: string,
	-- Au plus trois répliques, prononcées par le PNJ qui donne la quête.
	dialogue: { string },
	objectives: { Objective },
	reward: Reward,
	placeholder: boolean?,
}

local quests: { Quest } = {
	{
		id = "prologue_port",
		title = "Le port d'Anse-aux-Mouettes",
		level = 1,
		giver = "anse_aux_mouettes_maitre_guilde",
		dialogue = {
			"La guilde reconnaît ceux qui reviennent. Tu as l'air de savoir tenir un outil.",
			"Va voir le forgeron Dagur, près du poste de forge. Il te dira ce qu'il lui faut.",
		},
		objectives = {
			{
				type = "talk",
				target = "anse_aux_mouettes_maitre_guilde",
				label = "Parler à Maître Halvard",
			},
			{
				type = "talk",
				target = "anse_aux_mouettes_forgeron",
				label = "Rencontrer le forgeron Dagur",
			},
		},
		reward = { xp = 100, ecus = 50, materials = { fil_lin = 2 } },
	},
	{
		id = "prologue_route",
		title = "La route de Brèchemoulin",
		level = 2,
		prev = "prologue_port",
		giver = "anse_aux_mouettes_forgeron",
		dialogue = {
			"Le fer se travaille à Brèchemoulin. La route part vers le nord, suis-la.",
			"Je ne peux rien forger sans métal : la cité a les fonderies qu'il me faut.",
		},
		objectives = {
			{
				type = "reach",
				target = "brechemoulin",
				label = "Gagner Brèchemoulin, la cité de forge",
			},
		},
		reward = { xp = 180, ecus = 60 },
	},
	{
		id = "prologue_fer",
		title = "Le fer de la garde",
		level = 4,
		prev = "prologue_route",
		giver = "brechemoulin_donneur",
		dialogue = {
			"La garde a besoin de fer brut. Récolte-le sur les filons des environs.",
			"Rapporte-le-moi quand tu en auras six. Les recrues attendent.",
		},
		objectives = {
			{ type = "talk", target = "brechemoulin_donneur", label = "Parler au sergent Ulric" },
			{
				type = "gather",
				target = "fer_brut",
				count = 6,
				label = "Récolter six morceaux de fer brut",
			},
			{
				type = "deliver",
				target = "brechemoulin_donneur",
				item = "fer_brut",
				count = 6,
				label = "Remettre le fer au sergent Ulric",
			},
		},
		reward = { xp = 260, ecus = 90 },
	},
	{
		id = "prologue_lingots",
		title = "Des lingots pour la garde",
		level = 7,
		prev = "prologue_fer",
		giver = "brechemoulin_donneur",
		dialogue = {
			"Le fer brut ne tient pas à la bataille. Il faut le fondre à la fonderie.",
			"Fonds-m'en deux lingots, puis va nettoyer les Grèves de Mareval.",
		},
		objectives = {
			{
				type = "craft",
				target = "lingot_fer",
				count = 2,
				label = "Fondre deux lingots de fer",
			},
			{
				type = "kill",
				target = "zone_rives",
				count = 8,
				label = "Abattre huit créatures des Grèves",
			},
		},
		reward = { xp = 400, ecus = 120 },
	},
	{
		id = "prologue_sylve",
		title = "Le chemin de la Sylve",
		level = 10,
		prev = "prologue_lingots",
		giver = "brechemoulin_donneur",
		dialogue = {
			"La Sylve Grise est trop dangereuse seule. Hautépine organise les chasses.",
			"Cherche la chasseuse Rédan là-bas : elle connaît les pistes.",
		},
		objectives = {
			{
				type = "reach",
				target = "hautepine",
				label = "Gagner Hautépine, à l'orée de la Sylve",
			},
			{
				type = "talk",
				target = "hautepine_donneur",
				label = "Rencontrer la chasseuse Rédan",
			},
		},
		reward = { xp = 600, ecus = 160 },
	},
	{
		id = "prologue_sillons",
		title = "Les Sillons de sel",
		level = 20,
		prev = "prologue_sylve",
		giver = "hautepine_donneur",
		dialogue = {
			"Les Sillons de sel sont plus durs que la lisière. Les créatures y sont plus fortes.",
			"Abats-en dix et reviens : la route vers le lac en dépend.",
		},
		objectives = {
			{
				type = "kill",
				target = "zone_champs_de_sel",
				count = 10,
				label = "Abattre dix créatures des Sillons",
			},
		},
		reward = { xp = 1200, ecus = 240 },
	},
	{
		id = "prologue_lac",
		title = "Le lac et la route du plateau",
		level = 22,
		prev = "prologue_sillons",
		giver = "relais_du_lac_donneur",
		dialogue = {
			"Après le lac, les ruines commencent. Auréval est au bout de la route.",
			"Porte tes pas jusqu'au plateau central : la capitale t'y attend.",
		},
		objectives = {
			{ type = "reach", target = "relais_du_lac", label = "Gagner le Relais du Lac" },
			{
				type = "reach",
				target = "aureval",
				label = "Gagner Auréval, sur le plateau central",
			},
		},
		reward = { xp = 1600, ecus = 300 },
	},
	{
		id = "prologue_aureval",
		title = "La capitale",
		level = 24,
		prev = "prologue_lac",
		giver = "aureval_habitant",
		dialogue = {
			"Bienvenue à Auréval. Les Trois Sceaux ont chacun leur voie, la tienne reste à choisir.",
			"Va voir le Haut Enclumier : il a toujours une commande en retard, et tu la mérites.",
		},
		objectives = {
			{
				type = "talk",
				target = "aureval_habitant",
				label = "Parler à la Grande Archiviste Verane",
			},
			{
				type = "talk",
				target = "aureval_donneur",
				label = "Rencontrer le Haut Enclumier Garrick Sol",
			},
		},
		reward = { xp = 2400, ecus = 400, materials = { lingot_fer = 4 } },
	},
}

local MainQuestData = {
	quests = quests,
	-- Premier maillon de la chaîne ; `MainQuest.validate` vérifie qu'il est unique.
	firstId = "prologue_port",
}

return MainQuestData
