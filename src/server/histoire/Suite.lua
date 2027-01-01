--!strict
-- Chapitres 2 à 8 : squelette (titres, étapes, choix, drapeaux relus). Rien n'est encore jouable : chaque
-- quête est `coming`, l'histoire s'arrête proprement devant `c2_01`.
-- SECRET D'AUTEUR : ces textes ne partent dans aucune table affichée (RecitComplet ne les transforme pas en clés),
-- et ce fichier reste côté serveur : un client modifié peut lire tout ce qui est dans shared/.
--
-- `etape(type, cible, note, when?)` : une étape à écrire. `when` : embranchement (voir StoryFlow).

local function etape(type: string, target: string, note: string, when: { string }?): any
	return { type = type, target = target, note = note, when = when }
end

local function choix(flag: string, note: string): any
	return { type = "choose", target = flag, note = note }
end

local Suite = {}

Suite.chapters = {
	{ id = "c2", title = { "La marée ne rend pas tout", "The Tide Keeps Some" } },
	{ id = "c3", title = { "Ceux qu'on n'a pas enterrés", "The Ones We Never Buried" } },
	{ id = "c4", title = { "Le serment du vent", "The Oath of the Wind" } },
	{ id = "c5", title = { "Le désert n'oublie rien", "The Desert Forgets Nothing" } },
	{ id = "c6", title = { "La main brûlée", "The Burned Hand" } },
	{ id = "c7", title = { "L'atelier sous la montagne", "The Workshop Under the Mountain" } },
	{ id = "c8", title = { "Ce qui tombe a droit au repos", "What Falls Has Earned Its Rest" } },
}

-- { id, niveau, titre français, titre anglais, étapes }
local quests: { { any } } = {
	-- Chapitre 2 : que doit-on à ceux qui sont partis ?
	{
		"c2_01",
		30,
		"Le convoi du Couchant",
		"The Sunset Convoy",
		{
			etape("talk", "tour_commandante", "Prendre le contrat"),
			etape("escort", "convoi_du_couchant", "Traverser la steppe avec la caravane"),
		},
	},
	{
		"c2_02",
		31,
		"Le prix du sel",
		"The Price of Salt",
		{
			etape("deliver", "port_de_mareval_marchand", "Acheter ici, revendre là"),
			etape("talk", "port_de_mareval_passeur", "Orsa Venn ouvre les passeurs"),
		},
	},
	{
		"c2_03",
		33,
		"Le feu de mer",
		"The Sea Fire",
		{
			etape(
				"talk",
				"anse_aux_mouettes_forgeron",
				"Dagur demande des nouvelles d'une gauchère bavarde"
			),
			etape("forge", "arme", "Troisième feu"),
		},
	},
	{
		"c2_04",
		35,
		"À marée basse",
		"At Low Tide",
		{
			etape("reach", "cimetiere_des_nefs", "Entrer avant que l'eau revienne"),
			etape("interact", "epave", "Fouiller les épaves"),
		},
	},
	{
		"c2_05",
		36,
		"Le phare éteint",
		"The Dark Lighthouse",
		{
			etape("talk", "port_de_mareval_pecheuse", "Tilda cherche son mari, le gardien"),
			etape("interact", "phare_eteint", "Comprendre qui a donné l'ordre"),
		},
	},
	{
		"c2_06",
		38,
		"Les Galeries du Phare",
		"The Lighthouse Galleries",
		{
			etape("dungeon", "galeries_du_phare", "Le Vieux Crabe-Roi"),
			etape("interact", "registre_de_livraisons", "Une bougie par jour, depuis douze ans"),
		},
	},
	{
		"c2_07",
		39,
		"Rallumer",
		"Lighting It Again",
		{ choix("phare", "En haut du phare, la nuit") },
	},
	{
		"c2_08",
		40,
		"L'homme qui revient",
		"The Man Who Comes Back",
		{
			etape("talk", "port_marin", "Deux barques manquent", { "flag:phare=noir" }),
			etape(
				"talk",
				"port_marin",
				"Les pêcheurs offrent leur prix",
				{ "flag:phare=rallume" }
			),
			etape(
				"talk",
				"port_de_mareval_pecheuse",
				"Tilda chante seule : ni musique, ni caméra"
			),
		},
	},
	-- Chapitre 3 : garde-t-on ses morts pour eux, ou pour soi ?
	{
		"c3_01",
		42,
		"La gorge",
		"The Gorge",
		{ etape("reach", "pas_des_roseaux", "Le sentier à pied, ou le grand chantier") },
	},
	{
		"c3_02",
		43,
		"La ville dans la souche",
		"The Town in the Stump",
		{ etape("talk", "croquevase_habitant", "Mère Corvane laisse entrer sans regarder") },
	},
	{
		"c3_03",
		45,
		"Le feu de vase",
		"The Mud Fire",
		{
			etape("talk", "croquevase_donneur", "Quatrième feu, Ysmé"),
			etape("craft", "masque_a_vapeurs", "Fabriquer le masque"),
		},
	},
	{
		"c3_04",
		48,
		"Des noms sur l'eau",
		"Names on the Water",
		{ etape("interact", "lanternes_du_marais", "Un même prénom revient sans cesse") },
	},
	{
		"c3_05",
		50,
		"Le prix d'un secret",
		"The Price of a Secret",
		{ etape("talk", "aureval_personne", "Ville Basse : une faction fait une offre") },
	},
	{
		"c3_06",
		53,
		"Le Marais des Noyés",
		"The Marsh of the Drowned",
		{ etape("dungeon", "marais_des_noyes", "Celle qui n'a pas supporté d'en perdre un") },
	},
	{
		"c3_07",
		55,
		"Prêter l'oreille",
		"Lending an Ear",
		{ choix("oreille", "Écouter à travers la marque") },
	},
	{
		"c3_08",
		56,
		"La même brûlure",
		"The Same Burn",
		{
			etape("talk", "aubin", "Un des dix est revenu", { "flag:cachette=dite" }),
			etape("talk", "mari_de_tilda", "Le gardien du phare", { "flag:cachette=tue" }),
			etape("talk", "val_daube_forgeron", "« Pas encore. »"),
		},
	},
	-- Chapitre 4 : peut-on refuser un cadeau qui sauve des vies ?
	{
		"c4_01",
		58,
		"La ville qui marche",
		"The Walking Town",
		{ etape("reach", "selvent", "Le puits est à sec depuis trois saisons") },
	},
	{
		"c4_02",
		60,
		"Le feu du vent",
		"The Wind Fire",
		{ etape("talk", "selvent_khane", "Cinquième feu, dos au vent") },
	},
	{
		"c4_03",
		62,
		"Un cheval sans nom",
		"A Horse Without a Name",
		{ etape("interact", "monture_sauvage", "De la patience, pas de combat") },
	},
	{
		"c4_04",
		65,
		"Dix mille lances",
		"Ten Thousand Lances",
		{ etape("interact", "champ_de_lances", "La lance de l'ancêtre d'un enfant") },
	},
	{
		"c4_05",
		67,
		"L'eau du Primat",
		"The High Prelate's Water",
		{ etape("interact", "puits_de_selvent", "L'eau revient, tout le monde danse") },
	},
	{
		"c4_06",
		69,
		"Le Kourgane",
		"The Kurgan",
		{ etape("dungeon", "kourgane_du_premier_khan", "Le Porte-Soleil ; la voix veut la corne") },
	},
	{
		"c4_07",
		71,
		"Le serment",
		"The Oath",
		{ choix("serment", "Devant tout le clan") },
	},
	{
		"c4_08",
		73,
		"L'Arbre aux Rubans",
		"The Ribbon Tree",
		{ etape("interact", "arbre_aux_rubans", "Un vieux ruban, écriture d'enfant") },
	},
	-- Chapitre 5 : si réparer ici casse là-bas, est-ce encore réparer ?
	{
		"c5_01",
		75,
		"La dernière fontaine",
		"The Last Fountain",
		{ etape("reach", "porte_du_midi", "Une stèle ; un nom est frais") },
	},
	{
		"c5_02",
		77,
		"L'oasis qui baisse",
		"The Sinking Oasis",
		{ etape("talk", "cantelame_donneur", "Depuis quand l'eau descend-elle ?") },
	},
	{
		"c5_03",
		80,
		"Le feu de sable",
		"The Sand Fire",
		{ etape("talk", "cantelame_habitant", "Sixième feu, et la gravure") },
	},
	{
		"c5_04",
		84,
		"La Réserve interdite",
		"The Forbidden Stacks",
		{
			etape("talk", "aureval_habitant", "Verane ouvre une porte"),
			etape(
				"interact",
				"boutique_discrete",
				"Un raccourci amical",
				{ "flag:oreille=refusee" }
			),
		},
	},
	{
		"c5_05",
		88,
		"L'ombre de midi",
		"The Noon Shadow",
		{ etape("interact", "obelisques", "À une heure précise, l'ombre montre l'entrée") },
	},
	{
		"c5_06",
		91,
		"Les Archives Ensablées",
		"The Buried Archives",
		{ etape("dungeon", "archives_ensablees", "Il avait promis de garder un livre") },
	},
	{
		"c5_07",
		95,
		"Ton nom",
		"Your Name",
		{ etape("interact", "registre_des_porteurs", "Le vrai nom du joueur, encre de mille ans") },
	},
	{
		"c5_08",
		97,
		"La clé de l'eau",
		"The Water Key",
		{ choix("eau", "À qui revient l'eau ?") },
	},
	-- Chapitre 6 : à qui a-t-on le droit de ne pas pardonner ?
	{
		"c6_01",
		100,
		"La forge froide",
		"The Cold Forge",
		{
			etape("interact", "forge_froide", "Une lanterne réparée, avec ton nom"),
			etape("talk", "cantelame_donneur", "Des nouvelles de l'oasis", { "flag:eau=oasis" }),
			etape("talk", "selvent_khane", "Des nouvelles de la steppe", { "flag:eau=steppe" }),
			etape("talk", "chef_de_chantier", "Des nouvelles du canal", { "flag:eau=canal" }),
		},
	},
	{
		"c6_02",
		104,
		"Le Col Gelé",
		"The Frozen Pass",
		{ etape("dungeon", "col_gele", "On ne passe pas sans préparation d'artisan") },
	},
	{
		"c6_03",
		108,
		"Les mains bandées",
		"Bandaged Hands",
		{
			etape("talk", "vigile_sur_neige_habitant", "Lunne soigne une rue entière"),
			etape(
				"talk",
				"croquevase_habitant",
				"Leur sanctuaire a brûlé",
				{ "flag:oreille=pretee" }
			),
		},
	},
	{
		"c6_04",
		112,
		"Une place réservée",
		"A Place Reserved",
		{ etape("talk", "val_daube_nils", "Il est sur la liste. Il est fier") },
	},
	{
		"c6_05",
		115,
		"Trois feux dans la neige",
		"Three Fires in the Snow",
		{
			etape("rest", "refuge_des_trois_feux", "Septième feu"),
			etape(
				"talk",
				"val_daube_forgeron",
				"Pour qui, cette lanterne ? (famille)",
				{ "flag:lanterne=famille" }
			),
			etape(
				"talk",
				"val_daube_forgeron",
				"Pour qui, cette lanterne ? (ami)",
				{ "flag:lanterne=ami" }
			),
			etape(
				"talk",
				"val_daube_forgeron",
				"Pour qui, cette lanterne ? (animal)",
				{ "flag:lanterne=animal" }
			),
			etape(
				"talk",
				"val_daube_forgeron",
				"Pour qui, cette lanterne ? (personne)",
				{ "flag:lanterne=personne" }
			),
			etape("talk", "val_daube_forgeron", "Le récit, en douze répliques"),
		},
	},
	{
		"c6_06",
		118,
		"La Montée des Pèlerins",
		"The Pilgrims' Climb",
		{ choix("pelerinage", "Arrêter le convoi, ou y monter") },
	},
	{
		"c6_07",
		120,
		"Le Grand Cloître",
		"The Great Cloister",
		{
			etape("talk", "cathedrale_prevot", "Le service rendu", { "flag:cachette=dite" }),
			etape(
				"talk",
				"vigile_sur_neige_donneur",
				"Thessa ouvre, de nuit",
				{ "flag:pelerinage=arrete" }
			),
			etape(
				"interact",
				"voiture_blanche",
				"Entrer avec les autres",
				{ "flag:pelerinage=infiltre" }
			),
			etape("reach", "grand_cloitre", "On n'arrive pas à le détester"),
		},
	},
	{
		"c6_08",
		123,
		"Son livret",
		"The Booklet",
		{ etape("talk", "val_daube_forgeron", "Il rend la première page") },
	},
	-- Chapitre 7 : quand faut-il s'arrêter ?
	{
		"c7_01",
		125,
		"La Grande Haie",
		"The Great Hedge",
		{
			etape("talk", "tour_commandante", "Préparer l'expédition"),
			etape("talk", "cruxmont_habitant", "La galerie murée sonne"),
		},
	},
	{
		"c7_02",
		129,
		"L'encre vivante",
		"Living Ink",
		{ etape("talk", "feuillancre_encriere", "Un dessin qu'elle garde pour elle") },
	},
	{
		"c7_03",
		133,
		"Le Jardin des Idoles",
		"The Garden of Idols",
		{ etape("useMark", "jardin_des_idoles", "Ils sont encore debout") },
	},
	{
		"c7_04",
		137,
		"Le Temple-Colosse",
		"The Colossus Temple",
		{ etape("dungeon", "temple_colosse", "Il voit la marque, et s'agenouille") },
	},
	{
		"c7_05",
		141,
		"Le feu vivant",
		"The Living Fire",
		{ etape("talk", "brasillon_donneur", "Huitième feu, Kolven") },
	},
	{
		"c7_06",
		145,
		"La Faille d'Ardent",
		"Ardent's Rift",
		{ etape("dungeon", "faille_d_ardent", "Un forgeron qui n'a pas su s'arrêter") },
	},
	{
		"c7_07",
		150,
		"La Lame Sans Nom",
		"The Nameless Blade",
		{ choix("lame", "Ce que l'on fond dedans"), etape("forge", "arme", "Le chef-d'œuvre") },
	},
	{
		"c7_08",
		154,
		"Le visiteur",
		"The Visitor",
		{ etape("talk", "visiteur", "Seul, sans garde, poli") },
	},
	{
		"c7_09",
		157,
		"À ma place",
		"In My Place",
		{ etape("interact", "atelier", "Une main tendue") },
	},
	{
		"c7_10",
		160,
		"Allumer le feu",
		"Light the Fire",
		{
			etape("reach", "val_daube", "Rentrer par la Porte de Braise"),
			etape("interact", "forge_du_val", "Prendre le marteau"),
		},
	},
	-- Chapitre 8 : qu'est-ce que tu refuses de perdre ?
	{
		"c8_01",
		165,
		"Le dernier camp",
		"The Last Camp",
		{ etape("talk", "dernier_feu_veuve", "Ici, on regarde ce que ça donne") },
	},
	{
		"c8_02",
		168,
		"Le Village arrêté",
		"The Stopped Village",
		{ etape("reach", "village_arrete", "Une fille court après un cerceau") },
	},
	{
		"c8_03",
		171,
		"Marcher à l'envers",
		"Walking Upside Down",
		{ etape("reach", "foret_renversee", "La règle de la région") },
	},
	{
		"c8_04",
		175,
		"L'Enclume Fendue",
		"The Split Anvil",
		{ etape("dungeon", "enclume_fendue", "Neuvième feu, sans maître") },
	},
	{
		"c8_05",
		179,
		"Trois portes",
		"Three Doors",
		{
			etape("interact", "tunnel", "Quelqu'un a creusé jusqu'ici", { "flag:dormeur=libre" }),
			etape(
				"talk",
				"vigile_sur_neige_donneur",
				"La porte de Thessa",
				{ "!flag:dormeur=libre", "flag:pelerinage=arrete" }
			),
			etape(
				"interact",
				"cellule",
				"Entrer les mains liées",
				{ "!flag:dormeur=libre", "flag:pelerinage=infiltre" }
			),
		},
	},
	{
		"c8_06",
		182,
		"Trente-quatre cellules",
		"Thirty-Four Cells",
		{ etape("interact", "cellules", "Ouvrir, ou non ; le Sonneur aide en silence") },
	},
	{
		"c8_07",
		185,
		"Le Garde aux trois couronnes",
		"The Guard of Three Crowns",
		{
			etape("talk", "lison", "Les dix sont là", { "flag:cachette=tue" }),
			etape("talk", "port_de_mareval_passeur", "Orsa Venn est là", { "flag:phare=noir" }),
			etape("talk", "port_marin", "Les pêcheurs sont là", { "flag:phare=rallume" }),
			etape("talk", "selvent_khane", "Les cavaliers sont là", { "flag:serment=clan" }),
			etape("dungeon", "crypte_des_trois_couronnes", "Le combat"),
		},
	},
	{
		"c8_08",
		188,
		"La nef",
		"The Nave",
		{ etape("useMark", "nef", "Le même gris que la première nuit") },
	},
	{
		"c8_09",
		191,
		"La forge du Primat",
		"The High Prelate's Forge",
		{
			etape(
				"kill",
				"gardien_de_la_forge",
				"La lame obéit à la voix",
				{ "flag:lame=eclats" }
			),
			etape("kill", "gardien_de_la_forge", "La lame résiste", { "flag:lame=enfant" }),
			etape("talk", "cathedrale_primat", "Le crédit du pacte", { "flag:serment=pacte" }),
		},
	},
	{
		"c8_10",
		194,
		"Le dernier adieu",
		"The Last Goodbye",
		{ choix("severin", "Son sort") },
	},
	{
		"c8_11",
		196,
		"Pour qui, cette lanterne ?",
		"Who Is This Lantern For?",
		{
			etape("talk", "voix", "La voix se souvient du ruban", { "flag:lanterne" }),
			choix("marques", "Le sort des marques"),
		},
	},
	{
		"c8_12",
		198,
		"La cloche",
		"The Bell",
		{
			etape(
				"talk",
				"val_daube_doyenne",
				"Un an après (la foule le pleure)",
				{ "flag:severin=acheve" }
			),
			etape(
				"talk",
				"val_daube_doyenne",
				"Un an après (le procès)",
				{ "flag:severin=livre" }
			),
			etape(
				"talk",
				"val_daube_doyenne",
				"Un an après (il a éteint)",
				{ "flag:severin=adieu" }
			),
			etape("interact", "ciel", "Ils ont tout retrouvé", { "flag:marques=rendues" }),
			etape("interact", "ciel", "Ta main brille encore", { "flag:marques=gardees" }),
			etape("interact", "ciel", "Le ciel est entier", { "flag:marques=sceau" }),
			etape("interact", "lanterne_de_la_place", "Pour qui, cette année ?"),
		},
	},
}

Suite.quests = quests

return Suite
