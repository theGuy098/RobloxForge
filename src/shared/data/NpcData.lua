--!strict
-- PNJ des villes et villages-relais (données) : personnages écrits à la main, réglages, et la
-- population complétée par shared/logic/NpcRoster.lua.
-- Chaque lieu de ContinentData a un personnage écrit à la main par rôle, d'identifiant
-- "<lieu>_<rôle>" ; les PNJ générés s'appellent "<lieu>_<rôle>_<numéro>". Un seul passeur par lieu.

-- Chargement d'un module voisin, dans Roblox comme dans les tests Lune.
local function load(group: string, name: string): any
	if game ~= nil then
		return (require :: any)((script :: any).Parent.Parent[group][name])
	end
	return (require :: any)("../" .. group .. "/" .. name)
end

local ContinentData = load("data", "ContinentData")
local NpcLines = load("data", "NpcLines")
local NpcRoster = load("logic", "NpcRoster")
local NpcHabitantsLocaux = load("data", "NpcHabitantsLocaux")

export type Choice = { label: string, next: string? }
-- `textKey` : clé de Strings/StringsEn de la réplique, pour l'afficher dans la langue du joueur.
export type Node = { text: string, choices: { Choice }, textKey: string? }
export type Look = {
	cloth: { number },
	legs: { number },
	skin: { number },
	hair: { number },
	body: number,
	hat: number,
}
export type Npc = {
	id: string,
	-- Habitants du monde local : sexe (accord du titre et de la tenue), rôle de NpcScheduleData qui règle leur
	-- présence selon l'heure, et scène à laquelle ils appartiennent.
	female: boolean?,
	schedule: string?,
	scene: string?,
	-- Rang du membre dans sa scène (1 ou 2 pour les scènes à deux) : qui parle en premier dans les bulles.
	slot: number?,
	place: string,
	role: string,
	name: string,
	dialogue: { [string]: Node },
	-- Métier affiché sous le nom ; les personnages écrits à la main affichent leur rôle.
	title: string?,
	authored: boolean?,
	-- Tient un poste de forge : son panneau de dialogue propose de l'ouvrir.
	forge: boolean?,
	-- Service ouvert par une seconde invite sur le PNJ : "atelier" ou "marche".
	service: string?,
	-- Boutique des classes : l'unique invite du PNJ ouvre la page des classes (voir NpcService).
	classShop: boolean?,
	-- Position et point regardé, relatifs au centre du lieu.
	x: number,
	z: number,
	-- Hauteur propre à ce personnage, au même sens que celle de son lieu (absente : celle du lieu).
	y: number?,
	faceX: number,
	faceZ: number,
	look: Look,
}

type Place = {
	id: string,
	name: string,
	habitant: { name: string, hello: string, about: string, rumor: string },
	donneur: { name: string, hello: string },
	marchand: { name: string, hello: string },
	passeur: { name: string, hello: string },
}

local places: { Place } = {
	{
		id = "brechemoulin",
		name = "Brèchemoulin",
		habitant = {
			name = "Meunière Jorna",
			hello = "Entre donc, la farine ne mord pas. Qu'est-ce qui t'amène ?",
			about = "Brèchemoulin nourrit la moitié des Champs de Sel. Quand les meules s'arrêtent, tout le monde le sent.",
			rumor = "On dit que la vieille cave sous le moulin respire la nuit. Moi, je ne descends plus.",
		},
		donneur = {
			name = "Sergent Ulric",
			hello = "Les Veilleurs manquent de bras. Tu en as deux, ça tombe bien.",
		},
		marchand = {
			name = "Colporteur Brenn",
			hello = "Potions, pain, et je rachète ce que tu ramasses.",
		},
		passeur = {
			name = "Charretière Nell",
			hello = "Mes roues connaissent toutes les routes. Où veux-tu aller ?",
		},
	},
	{
		id = "hautepine",
		name = "Hautépine",
		habitant = {
			name = "Bûcheron Maëlis",
			hello = "Doucement avec les branches basses, voyageur. Tu cherches quelque chose ?",
			about = "Ici on vit du bois et de la chasse. Les meilleurs arcs de Valdrenne sortent de nos ateliers.",
			rumor = "Certains soirs, la brume monte entre les pins et les chiens refusent de sortir.",
		},
		donneur = {
			name = "Chasseuse Rédan",
			hello = "J'ai plus de pistes que de chasseurs. Une te tente ?",
		},
		marchand = {
			name = "Fourreur Osvin",
			hello = "Du solide pour la forêt. Regarde à ton aise.",
		},
		passeur = {
			name = "Guide Fenn",
			hello = "Je passe là où les cartes s'arrêtent. Ta destination ?",
		},
	},
	{
		id = "croquevase",
		name = "Croquevase",
		habitant = {
			name = "Mère Corvane",
			hello = "Tu as de la boue jusqu'aux genoux. C'est bon signe : tu as survécu au chemin.",
			about = "Le marais donne ses herbes à qui sait attendre, et garde ceux qui se pressent.",
			rumor = "Des lanternes flottent sur les tourbières. Personne ne les tient.",
		},
		donneur = {
			name = "Apothicaire Ysmé",
			hello = "Mes fioles sont vides. Rends-moi service, je paie bien.",
		},
		marchand = { name = "Marchand Gorse", hello = "Tout est sec, promis. Presque tout." },
		passeur = {
			name = "Perchiste Aldo",
			hello = "En barque ou à pied sur les planches ? Dis-moi où.",
		},
	},
	{
		id = "cruxmont",
		name = "Cruxmont",
		habitant = {
			name = "Fondeuse Oda",
			hello = "Parle fort, les fours couvrent tout.",
			about = "Le Col Noir est creux comme un vieux tronc. Mes lingots viennent de ses entrailles.",
			rumor = "Une galerie murée depuis la Rupture sonne encore sous les pioches.",
		},
		donneur = {
			name = "Chef de fosse Barrak",
			hello = "J'ai une fosse à tenir et pas assez de monde. Tu en es ?",
		},
		marchand = {
			name = "Intendante Moire",
			hello = "Prix de mineur : justes et sans discussion.",
		},
		passeur = { name = "Muletier Horn", hello = "Mes mules montent partout. Choisis ta pente." },
	},
	{
		id = "aureval",
		name = "Auréval",
		habitant = {
			name = "Grande Archiviste Verane",
			hello = "Bienvenue à Auréval. Les pierres d'ici ont meilleure mémoire que les gens.",
			about = "La cité s'est bâtie au pied de l'Antique Couronne. Les guildes, les Halles et les Enclumes s'y rencontrent.",
			rumor = "Trois Sceaux, trois voies : la Forge, le Pacte et la Vie. Le reste ne se lit pas, il se mérite.",
		},
		donneur = {
			name = "Haut Enclumier Garrick Sol",
			hello = "La capitale a toujours une commande en retard.",
		},
		marchand = {
			name = "Maître des Halles Paolo Reis",
			hello = "Les Halles ont tout. Moi, j'ai le meilleur.",
		},
		passeur = {
			name = "Maîtresse de poste Ilda",
			hello = "Toutes les routes partent d'ici. Laquelle prends-tu ?",
		},
	},
	{
		id = "cantelame",
		name = "Cantelame",
		habitant = {
			name = "Archiviste Mina",
			hello = "Secoue ton manteau dehors, le sable abîme les rouleaux.",
			about = "Cantelame vit des caravanes. Tout passe par ici, surtout ce qui ne devrait pas.",
			rumor = "Après les grandes tempêtes, des toits de verre apparaissent dans les dunes.",
		},
		donneur = {
			name = "Négociant Sef Alir",
			hello = "Une affaire à saisir. Pour toi comme pour moi.",
		},
		marchand = {
			name = "Épicière Daria",
			hello = "De l'eau, des remèdes, et un sourire offert.",
		},
		passeur = {
			name = "Caravanier Ozan",
			hello = "La caravane part quand tu paies. Vers où ?",
		},
	},
	{
		id = "brasillon",
		name = "Brasillon",
		habitant = {
			name = "Cendrier Yuu",
			hello = "Garde tes bottes aux pieds, le sol est tiède partout.",
			about = "Nos forges boivent la chaleur du volcan. On y travaille ce qu'aucun four ne ferait fondre.",
			rumor = "La coulée du nord a changé de lit. Comme si quelque chose la poussait.",
		},
		donneur = {
			name = "Forge-maître Kolven",
			hello = "Le métal n'attend pas. Tu veux gagner ta soupe ?",
		},
		marchand = { name = "Revendeuse Cyra", hello = "Tout résiste au feu, sauf le crédit." },
		passeur = {
			name = "Convoyeur Brasc",
			hello = "Je connais les croûtes qui tiennent. Où t'emmener ?",
		},
	},
	{
		id = "vigile_sur_neige",
		name = "Vigile-sur-Neige",
		habitant = {
			name = "Guérisseuse Lunne",
			hello = "Approche du brasero, tu as les lèvres bleues.",
			about = "La garnison veille sur la Couronne Blanche. Ce qui descend des glaciers s'arrête ici.",
			rumor = "Les sentinelles entendent chanter sous la glace, les nuits sans vent.",
		},
		donneur = {
			name = "Maréchale Thessa",
			hello = "Soldat ou non, ici chacun prend son tour.",
		},
		marchand = { name = "Cantinier Ruben", hello = "Chaud, nourrissant, et payé d'avance." },
		passeur = {
			name = "Traîneau Sivi",
			hello = "Mes chiens s'ennuient. Donne-leur une direction.",
		},
	},
	{
		id = "relais_des_salines",
		name = "Relais des Salines",
		habitant = {
			name = "Saunier Pell",
			hello = "Tu as l'air d'avoir marché longtemps. Assieds-toi une minute.",
			about = "On récolte le sel et on abreuve les bêtes des voyageurs. La route de Brèchemoulin passe juste là.",
			rumor = "Les crabes remontent de plus en plus loin dans les terres.",
		},
		donneur = {
			name = "Cantonnière Vessa",
			hello = "La route ne s'entretient pas toute seule. Un coup de main ?",
		},
		marchand = { name = "Roulotte de Tam", hello = "Petit étal, bons prix. Jette un œil." },
		passeur = { name = "Postillon Garin", hello = "Les attelages sont frais. Où va-t-on ?" },
	},
	{
		id = "relais_du_gue",
		name = "Relais du Gué",
		habitant = {
			name = "Lavandière Oriane",
			hello = "L'eau est froide mais les nouvelles sont fraîches.",
			about = "Tout le monde s'arrête au gué avant la forêt. On refait ses lacets et on respire un coup.",
			rumor = "Un marchand jure avoir vu la rivière couler à l'envers.",
		},
		donneur = {
			name = "Passeur d'eau Remi",
			hello = "J'ai des commissions qui traînent. Tu vas dans quel sens ?",
		},
		marchand = { name = "Boutiquière Ama", hello = "De quoi tenir jusqu'à Hautépine." },
		passeur = {
			name = "Cocher Lorin",
			hello = "Monte, il reste une place. Pour quelle destination ?",
		},
	},
	{
		id = "relais_de_la_sylve",
		name = "Relais de la Sylve",
		habitant = {
			name = "Veilleur Dorn",
			hello = "Reste près du feu, la nuit tombe vite sous les arbres.",
			about = "Ici la route se partage : le marais à l'est, le col à l'ouest, le lac au nord.",
			rumor = "Les loups gris suivent les voyageurs sans jamais attaquer sur le pavé.",
		},
		donneur = {
			name = "Pisteuse Alvine",
			hello = "La lisière s'agite. J'ai besoin de quelqu'un de sûr.",
		},
		marchand = {
			name = "Herboriste Cael",
			hello = "Mes remèdes sentent fort, c'est qu'ils agissent.",
		},
		passeur = {
			name = "Éclaireur Joss",
			hello = "Je connais les raccourcis. Lequel te faut-il ?",
		},
	},
	{
		id = "relais_du_lac",
		name = "Relais du Lac",
		habitant = {
			name = "Pêcheur Anselme",
			hello = "Chut... Bon, il est parti. Qu'est-ce que tu veux ?",
			about = "Dernière halte avant Auréval. Après le lac, les ruines commencent.",
			rumor = "Au fond, par temps clair, on distingue une couronne de pierre.",
		},
		donneur = {
			name = "Batelière Isaure",
			hello = "Les gens d'ici ont toujours quelque chose à faire porter.",
		},
		marchand = { name = "Vivandier Pol", hello = "Poisson fumé et fioles propres." },
		passeur = {
			name = "Rameur Teodor",
			hello = "La barge part à la demande. Où allons-nous ?",
		},
	},
}

-- Lieux de départ : hors du continent (pas de voyage, pas de ville générée). Chacun a un marchand écrit à la main.
-- x, z : centre du lieu en coordonnées du continent (z = ContinentData.start.z + z du monde local) ; y : hauteur
-- du sol ; le marchand se tient au centre. Dans le monde local de la place, NpcService retranche start.z.
local startPlaces = {
	{
		id = "anse_aux_mouettes",
		name = "Anse-aux-Mouettes",
		x = 29.5,
		y = 14.1,
		z = 58044,
		merchant = {
			name = "Marchand Lisk",
			hello = "Cordes, fioles, et du pain frais du port. Dis-moi ce qu'il te faut.",
		},
	},
	{
		id = "port_de_mareval",
		name = "Port-de-Mareval",
		x = -647,
		y = 7.1,
		z = 58430,
		-- Regarde l'étal, à l'est-sud-est.
		faceX = 3,
		faceZ = -2,
		merchant = {
			name = "Marchande Oreline",
			hello = "Le port vend tout, à condition de savoir ce qu'on cherche.",
		},
	},
	{
		-- Le bourg de départ des Champs de Sel, à ne pas confondre avec la ville du continent (même nom).
		id = "brechemoulin_depart",
		-- Ville du monde local (WorldPlaces) où il se trouve : les autres lieux de départ portent leur propre id.
		cityId = "brechemoulin",
		name = "Brèchemoulin",
		x = 450.5,
		y = 36,
		z = 57108.5,
		-- Regarde l'étal, au nord-ouest.
		faceX = -2.5,
		faceZ = -2.5,
		merchant = {
			name = "Marchand Corentin",
			hello = "Ici, le fer se forge et le pain se vend. Pour les potions, c'est chez moi.",
		},
	},
}
-- PNJ de départ sans boutique ni quête : forgerons, artisans, greffiers des Halles, habitants.
-- x, z : décalage depuis le centre du lieu ; faceX, faceZ : point regardé, relatif au centre et distinct
-- de la position. `service` : seconde invite sur le PNJ ("atelier" ou "marche").
type StartNpc = {
	id: string,
	place: string,
	name: string,
	title: string,
	x: number,
	z: number,
	faceX: number?,
	faceZ: number?,
	forge: boolean?,
	service: string?,
	-- Boutique des classes (le bibliothécaire du port) : sa seule invite ouvre la page des classes.
	classShop: boolean?,
	role: string?,
	hello: string,
}
local startNpcs: { StartNpc } = {
	{
		id = "anse_aux_mouettes_forgeron",
		place = "anse_aux_mouettes",
		name = "Forgeron Dagur",
		title = "Forgeron",
		x = -51.5,
		z = 29,
		-- Face à l'enclume.
		faceX = -51.5,
		faceZ = 24,
		forge = true,
		hello = "Le poste de forge est juste là. Apporte-moi du fer, je te dirai quoi en tirer.",
	},
	{
		id = "anse_aux_mouettes_maitre_guilde",
		place = "anse_aux_mouettes",
		name = "Maître Halvard",
		title = "Maître de guilde",
		x = -63.5,
		z = -31,
		faceX = -53.5,
		faceZ = -21,
		hello = "La guilde reconnaît ceux qui reviennent. Repasse quand tu auras fait tes preuves.",
	},
	{
		id = "anse_aux_mouettes_artisan",
		place = "anse_aux_mouettes",
		name = "Artisane Brann",
		title = "Artisane",
		x = -2.5,
		z = 28,
		faceX = -7.5,
		faceZ = 28,
		service = "atelier",
		hello = "L'établi est libre. Herbes, fioles, bois : dis-moi ce que tu veux fabriquer.",
	},
	{
		id = "anse_aux_mouettes_halles",
		place = "anse_aux_mouettes",
		name = "Greffier Osmer",
		title = "Greffier des Halles",
		x = -39.5,
		z = -8.5,
		faceX = -39.5,
		faceZ = -23,
		service = "marche",
		hello = "Les Halles gardent tes annonces, d'un Éclat à l'autre. Un prix, un objet, et le Courrier s'en charge.",
	},
	{
		id = "anse_aux_mouettes_pecheuse",
		place = "anse_aux_mouettes",
		name = "Pêcheuse Wenna",
		title = "Pêcheuse",
		x = -9.5,
		z = -26,
		faceX = -9.5,
		faceZ = -40,
		hello = "Les mouettes crient avant la marée haute. Aujourd'hui, elles se taisent. Ça ne me plaît pas.",
	},
	{
		id = "port_de_mareval_capitaine",
		place = "port_de_mareval",
		name = "Capitaine Orsa Venn",
		title = "Capitaine des Passeurs",
		x = 41,
		z = 216,
		faceX = 51,
		faceZ = 216,
		hello = "Mon navire part quand la mer le veut. Les autres continents attendront ton niveau.",
	},
	{
		id = "port_de_mareval_pecheuse",
		place = "port_de_mareval",
		name = "Tilda la Pêcheuse",
		title = "Pêcheuse",
		x = -8,
		z = 55,
		faceX = -8,
		faceZ = 70,
		hello = "Si tu cherches de l'ouvrage, les filets ne se raccommodent pas tout seuls.",
	},
	{
		id = "port_de_mareval_bibliothecaire",
		place = "port_de_mareval",
		name = "Bibliothécaire Odile",
		title = "Bibliothécaire",
		-- Devant la Librairie, au même poste que l'ancien PNJ en blocs (-606, 636), tourné à l'ouest-nord-ouest.
		x = 41,
		z = 6,
		faceX = 32.3,
		faceZ = 1,
		classShop = true,
		hello = "Les livres de classe dorment sur ces étagères. Choisis-en un, et ta main s'en souviendra.",
	},
	{
		id = "port_de_mareval_halles",
		place = "port_de_mareval",
		name = "Greffière Maëlle",
		title = "Greffière des Halles",
		x = 72,
		z = 45.5,
		faceX = 72,
		faceZ = 30,
		service = "marche",
		hello = "Une annonce déposée ici voyage jusqu'aux autres Éclats. Compte le prix du Courrier, tout de même.",
	},
	{
		id = "brechemoulin_depart_forgeron",
		place = "brechemoulin_depart",
		name = "Forgeron Maël",
		title = "Forgeron",
		x = -26.5,
		z = -10.5,
		faceX = -26.5,
		faceZ = -16.5,
		forge = true,
		hello = "Deux enclumes, un seul marteau, et pas assez de bras. Apporte du métal, j'ai du travail.",
	},
	{
		id = "brechemoulin_depart_artisan",
		place = "brechemoulin_depart",
		name = "Artisane Soline",
		title = "Artisane",
		x = 5.5,
		z = -28.5,
		faceX = 1.5,
		faceZ = -28.5,
		service = "atelier",
		hello = "Le moulin tourne, l'établi aussi. Ce qui se fabrique ici part par la route des Pèlerins.",
	},
	{
		id = "brechemoulin_depart_halles",
		place = "brechemoulin_depart",
		name = "Greffier Barthélemy",
		title = "Greffier des Halles",
		x = -50.5,
		z = 17,
		faceX = -50.5,
		faceZ = 2,
		service = "marche",
		hello = "Brèchemoulin vend son grain jusqu'en Ysmark. Les Halles se chargent des papiers.",
	},
	{
		id = "brechemoulin_depart_garde",
		place = "brechemoulin_depart",
		name = "Veilleur Hadrien",
		title = "Veilleur d'Aube",
		x = -90.5,
		z = 51.5,
		faceX = -96.5,
		faceZ = 65.5,
		hello = "La porte reste ouverte tant que la route est sûre. Elle l'est, pour l'instant.",
	},
	{
		id = "brechemoulin_depart_meuniere",
		place = "brechemoulin_depart",
		name = "Meunière Aude",
		title = "Meunière",
		x = -14.5,
		z = -48.5,
		faceX = -14.5,
		faceZ = -60,
		hello = "La farine du moulin nourrit toute la plaine. Quand les ailes s'arrêtent, je m'inquiète.",
	},
}
local roles = { "habitant", "donneur", "marchand", "passeur" }

local npcs: { Npc } = {}
local byId: { [string]: Npc } = {}
local placeNames: { [string]: string } = {}
-- Centre et hauteur du sol de tout lieu habité : villes, relais et lieux de départ. Les positions
-- des PNJ sont relatives à ce centre.
local centers: { [string]: { x: number, y: number, z: number } } = {}
for _, list in { ContinentData.cities :: { any }, startPlaces :: { any } } do
	for _, place in list do
		centers[place.id] = place
	end
end

local function habitantTree(place: Place): { [string]: Node }
	local back = { label = "J'ai une autre question.", next = "start" }
	local bye = { label = "Au revoir." }
	return {
		start = {
			text = place.habitant.hello,
			choices = {
				{ label = "Parle-moi de cet endroit.", next = "lieu" },
				{ label = "Des rumeurs ?", next = "rumeur" },
				bye,
			},
		},
		lieu = { text = place.habitant.about, choices = { back, bye } },
		rumeur = { text = place.habitant.rumor, choices = { back, bye } },
	}
end

local NpcData = {
	roles = roles,
	npcs = npcs,
	byId = byId,
	placeNames = placeNames,
	places = centers,
	startPlaces = startPlaces,

	-- Emplacement du bâtiment du marché dans le monde local de la place (x, z du monde local, façade au nord),
	-- relevé dégagé et plat dans Studio. Le greffier des Halles se tient derrière son comptoir, 0,5 stud au sud.
	marketSpots = {
		anse_aux_mouettes = { x = -10, z = 235 },
		port_de_mareval = { x = -575, z = 675 },
		brechemoulin = { x = 400, z = -675 },
	} :: { [string]: { x: number, z: number } },

	-- Portée de l'invite, et marge accordée au serveur (latence).
	promptDistance = 10,
	-- Touches de la seconde invite des PNJ de service (forge, atelier, marché). Ni E (invite « Parler »), ni H (menu
	-- en rond), ni O (gestes et phrases) : toutes les lettres sont prises, d'où le 7 du clavier principal (5 et 6
	-- choisissent une carte à l'écran de forge, L1 y change d'onglet ; manette : clic du stick gauche). Ni une touche
	-- de combat, de menu ou de monture : tests/NpcLocal.spec.lua le vérifie contre KeyBindingData et le client.
	servicePrompt = { key = "Seven", gamepad = "ButtonL3" },
	rangeTolerance = 8,
	-- Un PNJ apparaît à moins de spawnRadius d'un joueur et disparaît au-delà de despawnRadius ;
	-- au plus maxPerPlayer autour de chacun, créés à raison de perFrame par image.
	streaming = {
		spawnRadius = 160,
		despawnRadius = 200,
		cap = 60,
		perFrame = 3,
		interval = 0.5,
	},
	-- Distance au centre des personnages écrits à la main : villages-relais et villes.
	ringRelay = 19,
	ringCity = 24,

	-- Voyage : coût = baseCost + costPerKm par kilomètre (1 stud = 1 m). `free` : premier cercle
	-- (deux premiers relais et première ville), gratuit entre ses lieux (feuille de route, voyage).
	travel = {
		baseCost = 10,
		costPerKm = 3,
		free = { "relais_des_salines", "relais_du_gue", "brechemoulin" },
	},

	-- Couleurs de tenue des personnages écrits à la main, par rôle (R, V, B).
	outfits = {
		habitant = { 150, 120, 90 },
		donneur = { 140, 60, 60 },
		marchand = { 70, 130, 90 },
		passeur = { 70, 90, 140 },
	} :: { [string]: { number } },
}

-- Position d'un personnage écrit à la main : les quatre rôles sont répartis en cercle.
function NpcData.offset(role: string, relay: boolean): (number, number)
	local ring = if relay then NpcData.ringRelay else NpcData.ringCity
	local index = table.find(roles, role) or 1
	local angle = (index - 1) / #roles * math.pi * 2 + math.pi / 4
	return math.cos(angle) * ring, math.sin(angle) * ring
end

local relays: { [string]: boolean } = {}
for _, city in ContinentData.cities do
	relays[city.id] = city.kind == "relais"
end

for _, place in places do
	placeNames[place.id] = place.name
	for _, role in roles do
		local info = (place :: any)[role]
		local id = place.id .. "_" .. role
		local x, z = NpcData.offset(role, relays[place.id])
		local npc: Npc = {
			id = id,
			place = place.id,
			role = role,
			name = info.name,
			authored = true,
			x = x,
			z = z,
			faceX = 0,
			faceZ = 0,
			look = NpcRoster.look(NpcLines, id, NpcData.outfits[role]),
			dialogue = if role == "habitant"
				then habitantTree(place)
				else { start = { text = info.hello, choices = {} } },
		}
		table.insert(npcs, npc)
		byId[npc.id] = npc
	end
end

for _, place in startPlaces do
	placeNames[place.id] = place.name
	local id = place.id .. "_marchand"
	local npc: Npc = {
		id = id,
		place = place.id,
		role = "marchand",
		name = place.merchant.name,
		authored = true,
		x = 0,
		z = 0,
		-- Regarde l'étal ou, à défaut, l'intérieur des terres : un point distinct de sa position (sinon
		-- orientation dégénérée).
		faceX = (place :: any).faceX or -8,
		faceZ = (place :: any).faceZ or 0,
		look = NpcRoster.look(NpcLines, id, NpcData.outfits.marchand),
		dialogue = {
			start = { text = place.merchant.hello, choices = {}, textKey = "npc_hello_" .. id },
		},
	}
	table.insert(npcs, npc)
	byId[npc.id] = npc
end
for _, info in startNpcs do
	local id = info.id
	local role = info.role or "habitant"
	local npc: Npc = {
		id = id,
		place = info.place,
		role = role,
		name = info.name,
		title = info.title,
		forge = info.forge == true,
		service = info.service,
		classShop = info.classShop,
		authored = true,
		x = info.x,
		z = info.z,
		faceX = info.faceX or 0,
		faceZ = info.faceZ or 0,
		look = NpcRoster.look(NpcLines, id, NpcData.outfits[role]),
		dialogue = { start = { text = info.hello, choices = {}, textKey = "npc_hello_" .. id } },
	}
	table.insert(npcs, npc)
	byId[npc.id] = npc
end
-- Habitants du monde local : coordonnées absolues converties en positions relatives au centre du lieu.
local FEMININE_TITLES: { [string]: string } =
	{ Meunier = "Meunière", Paysan = "Paysanne", Docker = "Dockeuse" }
local function titleFor(job: string, female: boolean): string
	for _, list in { NpcLines.residents, NpcLines.merchants, NpcLines.givers } do
		for _, entry in list :: { any } do
			if entry.m == job then
				return if female then entry.f else entry.m
			end
		end
	end
	return if female then FEMININE_TITLES[job] or job else job
end
for _, place in startPlaces do
	local list = NpcHabitantsLocaux.places[place.id]
	if list == nil then
		continue
	end
	local localZ = place.z - ContinentData.start.z
	local slots: { [string]: number } = {}
	for _, h in list do
		slots[h.scene] = (slots[h.scene] or 0) + 1
		local title = titleFor(h.job, h.female)
		local npc: Npc = {
			id = h.id,
			female = h.female,
			schedule = h.schedule,
			scene = h.scene,
			slot = slots[h.scene],
			place = place.id,
			role = "habitant",
			name = title .. " " .. h.first,
			title = title,
			authored = true,
			x = h.x - place.x,
			z = h.z - localZ,
			faceX = h.fx - place.x,
			faceZ = h.fz - localZ,
			look = NpcRoster.look(NpcLines, h.id, NpcData.outfits.habitant),
			dialogue = {
				start = { text = h.hello, choices = {}, textKey = "npc_hello_" .. h.id },
			},
		}
		table.insert(npcs, npc)
		byId[npc.id] = npc
	end
end
local deps = {
	continent = ContinentData,
	bestiary = load("data", "Bestiary"),
	kit = load("data", "BuildingKit"),
	cityPlan = load("logic", "CityPlan"),
	buildings = load("logic", "Buildings"),
	lines = NpcLines,
}
for _, npc in NpcRoster.npcs(deps, npcs) do
	table.insert(npcs, npc)
	byId[npc.id] = npc
end
-- Quêtes tirées des gabarits ; ajoutées à celles écrites à la main par SideQuestData.
NpcData.generatedQuests = NpcRoster.quests(deps, npcs, placeNames)

return NpcData
