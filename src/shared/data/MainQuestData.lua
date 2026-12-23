--!strict
-- Prologue de l'intrigue principale (données) : huit quêtes enchaînées, du port d'Anse-aux-Mouettes
-- jusqu'à la capitale Auréval, sur le plateau central (le monde local y ajoute cinq quêtes : voir `localInsertions`). Tous les identifiants renvoient à des données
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
		title = "Le fer du guet",
		level = 4,
		prev = "prologue_route",
		giver = "brechemoulin_depart_garde",
		dialogue = {
			"Le guet a besoin de fer brut. Récolte-le sur les filons des environs.",
			"Rapporte-le-moi quand tu en auras six. Les veilleurs attendent.",
		},
		objectives = {
			{
				type = "talk",
				target = "brechemoulin_depart_garde",
				label = "Parler au veilleur Hadrien",
			},
			{
				type = "gather",
				target = "fer_brut",
				count = 6,
				label = "Récolter six morceaux de fer brut",
			},
			{
				type = "deliver",
				target = "brechemoulin_depart_garde",
				item = "fer_brut",
				count = 6,
				label = "Remettre le fer au veilleur Hadrien",
			},
		},
		reward = { xp = 260, ecus = 90 },
	},
	{
		id = "prologue_lingots",
		title = "Des lingots pour le guet",
		level = 7,
		prev = "prologue_fer",
		giver = "brechemoulin_depart_garde",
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
		giver = "brechemoulin_depart_garde",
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

-- Variante pour le monde local de la place (Anse-aux-Mouettes, Port-de-Mareval, Brèchemoulin) : les quêtes 5 à 8
-- demandent Hautépine, le Relais du Lac et Auréval, absents de la place. Les mêmes identifiants, niveaux, chaînage
-- et récompenses sont gardés (un profil reste valide d'un monde à l'autre) ; seuls le donneur, les textes et les
-- objectifs changent, et suivent les mêmes temps forts que le prologue du continent (docs/histoire_principale.md) :
-- la lisière dangereuse et un guide, les Sillons de sel, la route de l'eau, la capitale et ses deux maîtres.
-- Les quêtes d'origine restent intactes dans `quests` : `forWorld(true)` les rend telles quelles.
local localVariants: { [string]: { title: string?, giver: string, dialogue: { string }, objectives: { Objective } } } =
	{
		prologue_sylve = {
			title = "Le chemin des Rives",
			giver = "brechemoulin_depart_garde",
			dialogue = {
				"Les Rives sont trop dangereuses seul. Le capitaine du port organise les sorties.",
				"Gagne Port-de-Mareval et demande les pistes au capitaine : il les connaît toutes.",
			},
			objectives = {
				{
					type = "reach",
					target = "port_de_mareval",
					label = "Gagner Port-de-Mareval, au bord des Rives",
				},
				{
					type = "talk",
					target = "port_de_mareval_capitaine",
					label = "Rencontrer le capitaine du port",
				},
			},
		},
		prologue_sillons = {
			giver = "port_de_mareval_capitaine",
			dialogue = {
				"La cloche sonne encore, et les noyés avec elle. Aguerris-toi d'abord : les créatures des Sillons de sel sont plus fortes que celles des Rives.",
				"Abats-en dix et reviens : la route de l'eau en dépend.",
			},
			objectives = {
				{
					type = "kill",
					target = "zone_champs_de_sel",
					count = 10,
					label = "Abattre dix créatures des Sillons",
				},
			},
		},
		prologue_lac = {
			title = "L'eau et la route du retour",
			giver = "port_de_mareval_pecheuse",
			dialogue = {
				"Les pêcheurs du port ont vu ce que tu as fait sur les Rives. La guilde attend ton compte rendu.",
				"Reprends la route d'Anse-aux-Mouettes : la guilde y tient ses registres.",
			},
			objectives = {
				{
					type = "reach",
					target = "port_de_mareval",
					label = "Passer par Port-de-Mareval",
				},
				{
					type = "reach",
					target = "anse_aux_mouettes",
					label = "Regagner Anse-aux-Mouettes, port d'attache de la guilde",
				},
			},
		},
		prologue_aureval = {
			title = "Les registres de la guilde",
			giver = "anse_aux_mouettes_halles",
			dialogue = {
				"Bienvenue aux registres. Les Trois Sceaux ont chacun leur voie, la tienne reste à choisir.",
				"Va voir le forgeron Dagur : il a toujours une commande en retard, et tu la mérites.",
			},
			objectives = {
				{
					type = "talk",
					target = "anse_aux_mouettes_halles",
					label = "Parler au greffier Osmer, aux Halles",
				},
				{
					type = "talk",
					target = "anse_aux_mouettes_forgeron",
					label = "Rencontrer le forgeron Dagur",
				},
			},
		},
	}

-- Quêtes qui n'existent que dans le monde local : le fil de la place, sans trou jusqu'au niveau 30.
-- Le prologue du continent saute du niveau 10 au niveau 20 puis s'arrête au 24 ; la place, elle, se joue
-- jusqu'au niveau 30 et boucle son acte contre le Vieux Crabe-Roi, maître des Rives (docs/bible_monde.md, §3).
-- Chaque groupe s'insère après la quête `after` ; `forWorld(false)` en règle le chaînage (`prev`) et reprend la
-- quête suivante de la chaîne d'origine. Les identifiants d'origine, leur ordre et leurs récompenses ne bougent pas :
-- un profil enregistré reste valide (MainQuest.reconcile rattrape celui qui avait dépassé le point d'insertion).
-- Le récit : des noyés remontent les Rives, une cloche de bronze les rappelle, sa marque de forge renvoie vers
-- les registres d'Auréval, et le Vieux Crabe-Roi la porte en couronne.
local localInsertions: { { after: string, quests: { Quest } } } = {
	{
		after = "prologue_sylve",
		quests = {
			{
				id = "rives_marcheurs",
				title = "Les marcheurs de la grève",
				level = 13,
				giver = "port_de_mareval_capitaine",
				dialogue = {
					"Depuis la dernière lune, des noyés remontent la grève et marchent vers le port. Mes passeurs n'osent plus sortir au crépuscule.",
					"Abats-en huit sur les Rives, puis va voir Odile, à la bibliothèque : elle garde les journaux de bord du premier ferry.",
				},
				objectives = {
					{
						type = "kill",
						target = "zone_rives",
						count = 8,
						label = "Abattre huit rôdeurs des Rives",
					},
					{
						type = "talk",
						target = "port_de_mareval_bibliothecaire",
						label = "Rapporter ce que tu as vu à la bibliothécaire Odile",
					},
				},
				reward = { xp = 800, ecus = 190 },
			},
			{
				id = "rives_cloche",
				title = "La cloche du premier ferry",
				level = 16,
				giver = "port_de_mareval_bibliothecaire",
				dialogue = {
					"Le journal du premier ferry parle d'une cloche de bronze fondue à Brèchemoulin. Les noyés se lèvent quand elle sonne, dit-il.",
					"Je ne sais pas lire la marque gravée dessous. Maël, le forgeron de Brèchemoulin, le saura peut-être : porte-lui du fer pour sa fonte d'essai.",
				},
				objectives = {
					{
						type = "gather",
						target = "fer_brut",
						count = 6,
						label = "Récolter six fers bruts pour la fonte d'essai",
					},
					{
						type = "deliver",
						target = "brechemoulin_depart_forgeron",
						item = "fer_brut",
						count = 6,
						label = "Remettre le fer au forgeron Maël, à Brèchemoulin",
					},
				},
				reward = { xp = 1000, ecus = 230 },
			},
		},
	},
	{
		after = "prologue_aureval",
		quests = {
			{
				id = "rives_commande",
				title = "La commande de Dagur",
				level = 26,
				giver = "anse_aux_mouettes_forgeron",
				dialogue = {
					"Maël m'a envoyé le calque de la marque : c'est une signature de forge d'avant la Rupture. Pour y répondre, il me faut des lingots.",
					"Fonds-en trois et rapporte-les-moi. J'en tirerai de quoi faire taire cette cloche.",
				},
				objectives = {
					{
						type = "craft",
						target = "lingot_fer",
						count = 3,
						label = "Fondre trois lingots de fer",
					},
					{
						type = "deliver",
						target = "anse_aux_mouettes_forgeron",
						item = "lingot_fer",
						count = 3,
						label = "Remettre les lingots au forgeron Dagur",
					},
				},
				reward = { xp = 2800, ecus = 420 },
			},
			{
				id = "rives_conseil",
				title = "Le conseil de la guilde",
				level = 28,
				giver = "anse_aux_mouettes_maitre_guilde",
				dialogue = {
					"Dagur a lu la marque. Le Vieux Crabe-Roi a fait sienne la cloche du premier ferry : il la porte en couronne, au large des Rives.",
					"Tant qu'elle sonne, les noyés se relèveront. La guilde ne peut pas l'abattre sans toi : prévenons d'abord Orsa Venn, à Port-de-Mareval.",
				},
				objectives = {
					{
						type = "talk",
						target = "anse_aux_mouettes_maitre_guilde",
						label = "Écouter Maître Halvard",
					},
					{
						type = "talk",
						target = "port_de_mareval_capitaine",
						label = "Prévenir le capitaine Orsa Venn, à Port-de-Mareval",
					},
				},
				reward = { xp = 3400, ecus = 480 },
			},
			{
				id = "rives_crabe_roi",
				title = "Le Vieux Crabe-Roi",
				level = 30,
				giver = "port_de_mareval_capitaine",
				dialogue = {
					"Il est là, au bout des Rives : une carapace grosse comme une barque, et la cloche du premier ferry en couronne.",
					"Brise-le. Quand la cloche se taira, les noyés rentreront à l'eau. Rends ensuite compte à Halvard : cette marque de forge n'est qu'une pièce d'un puzzle plus ancien, que la guilde suit jusqu'à Auréval.",
				},
				objectives = {
					{
						type = "kill",
						target = "vieux_crabe_roi",
						label = "Abattre le Vieux Crabe-Roi, au bout des Rives",
					},
					{
						type = "talk",
						target = "anse_aux_mouettes_maitre_guilde",
						label = "Rendre compte à Maître Halvard, à Anse-aux-Mouettes",
					},
				},
				reward = { xp = 5200, ecus = 800, materials = { lingot_fer = 6 } },
			},
		},
	},
}

local MainQuestData = {
	quests = quests,
	-- Premier maillon de la chaîne ; `MainQuest.validate` vérifie qu'il est unique.
	firstId = "prologue_port",
	localVariants = localVariants,
	localInsertions = localInsertions,
}

-- Données du prologue pour un monde : sur le continent les quêtes d'origine, dans le monde local les mêmes
-- quêtes avec leurs variantes locales, et les quêtes propres à la place insérées à leur point de chaînage.
-- Renvoie toujours une table neuve `{ quests, firstId }`.
function MainQuestData.forWorld(continent: boolean)
	if continent then
		return { quests = quests, firstId = MainQuestData.firstId }
	end
	-- Suite de chaque quête d'origine, et groupes à insérer après chacune.
	local successorOf: { [string]: string } = {}
	for _, quest in quests do
		if quest.prev ~= nil then
			successorOf[quest.prev] = quest.id
		end
	end
	local insertedAfter: { [string]: { Quest } } = {}
	for _, insertion in localInsertions do
		insertedAfter[insertion.after] = insertion.quests
	end
	-- Nouveau `prev` des quêtes d'origine dont la précédente est désormais suivie de quêtes insérées.
	local rewired: { [string]: string } = {}
	local result: { Quest } = {}
	for _, quest in quests do
		local variant = localVariants[quest.id]
		local copy = table.clone(quest)
		if variant ~= nil then
			copy.title = variant.title or quest.title
			copy.giver = variant.giver
			copy.dialogue = variant.dialogue
			copy.objectives = variant.objectives
		end
		if rewired[quest.id] ~= nil then
			copy.prev = rewired[quest.id]
		end
		table.insert(result, copy)
		local extra = insertedAfter[quest.id]
		if extra ~= nil then
			local previous = quest.id
			for _, added in extra do
				local addedCopy = table.clone(added)
				addedCopy.prev = previous
				table.insert(result, addedCopy)
				previous = added.id
			end
			local following = successorOf[quest.id]
			if following ~= nil then
				rewired[following] = previous
			end
		end
	end
	return { quests = result, firstId = MainQuestData.firstId }
end

return MainQuestData
