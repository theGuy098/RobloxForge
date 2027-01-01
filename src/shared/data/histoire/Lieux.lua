--!strict
-- Lieux de l'histoire sur le continent réel : objets à toucher, étapes à suivre, repères à atteindre.
-- x vers l'est, z vers le sud, en studs. Un point se donne en clair (`x`, `z`), ou dans un bâtiment posé (`dans`, et
-- `ici` dans le repère du modèle, façade vers +z) : il suit alors le bâtiment, étage compris.
-- Ce fichier ne contient que des positions écrites à la main, jamais tirées de l'ancien monde. Le sol, l'eau, les
-- pentes et les trajets sont contrôlés sur le relief par tests/HistoireLieux.spec.lua ; la hauteur se mesure en jeu.

export type Batiment = { x: number, z: number, lacet: number }
export type Point = {
	x: number?,
	z: number?,
	-- Bâtiment (Lieux.batiments) et place dans son repère : { x, hauteur, z }.
	dans: string?,
	ici: { number }?,
	-- Donjon dont l'entrée sert de repère (Lieux.entrees) : `x` et `z` sont alors des décalages.
	entree: string?,
	-- Distance à laquelle le geste est accepté (studs) ; Lieux.reach par défaut.
	radius: number?,
	-- Écart de hauteur accepté, quand le geste doit marcher depuis l'étage du dessous (studs).
	hauteur: number?,
	fr: string,
	en: string,
	-- Verbe affiché : clé de Lieux.gestes.
	geste: string,
}

local Lieux = {}

Lieux.reach = 14
-- Une étape de charrette se franchit de plus loin : on marche sur une route, pas sur un clou.
Lieux.escortReach = 45

-- Centres des lieux habités du récit (docs/refonte/donnees/carte_orrevane.json).
Lieux.centres = {
	val_daube = { x = -250, z = 7150, fr = "Val d'Aube", en = "Val d'Aube" },
	brechemoulin = { x = -2950, z = 5050, fr = "Brèchemoulin", en = "Brèchemoulin" },
	aureval = { x = -1000, z = -1000, fr = "Auréval", en = "Auréval" },
	hautepine = { x = -1000, z = -10750, fr = "Hautépine", en = "Hautépine" },
} :: { [string]: { x: number, z: number, fr: string, en: string } }

-- Bâtiments posés (tools/studio/poser_village.luau) ou attendus à cet endroit (moulin, tour). Un bâtiment trouvé dans
-- Workspace.Carte sous le même nom gagne sur ces nombres.
Lieux.batiments = {
	forge_haldren = { x = -30, z = 7008, lacet = 0 },
	maison_colombage = { x = -180.4, z = 7176.9, lacet = 174 }, -- fournil de Mahaut
	maison_longere = { x = -48.2, z = 7132.9, lacet = -26 }, -- Bastien
	maison_ronde = { x = -57.1, z = 7087.5, lacet = -168 }, -- Nils
	tour_haute_garde = { x = -3190, z = 3190, lacet = 0 },
} :: { [string]: Batiment }

Lieux.gestes = {
	regarder = { "Regarder", "Look" },
	aider = { "Aider", "Help" },
	parler = { "Parler", "Talk" },
	lacher = { "Lâcher la lanterne", "Let it go" },
	ramasser = { "Ramasser", "Pick up" },
	travailler = { "Se mettre au travail", "Get to work" },
	cuisiner = { "Cuisiner", "Cook" },
	asseoir = { "S'asseoir", "Sit down" },
	dormir = { "Dormir", "Sleep" },
	attendre = { "Attendre", "Wait" },
	main = { "Poser la main", "Lay your hand" },
	suivre = { "Suivre", "Follow" },
	ecouter = { "Écouter", "Listen" },
	cueillir = { "Cueillir", "Pick" },
	chasser = { "Faire fuir", "Shoo away" },
} :: { [string]: { string } }

-- Entrées des donjons : remplies par le serveur (RecitComplet, StoryService) depuis server/donjons/DungeonEntrees, qui
-- seul les connaît. Rien n'est recopié ici.
Lieux.entrees = {} :: { [string]: { x: number, z: number } }

local function at(x: number, z: number, geste: string, fr: string, en: string): Point
	return { x = x, z = z, geste = geste, fr = fr, en = en }
end

local function dans(batiment: string, ici: { number }, geste: string, fr: string, en: string): Point
	return { dans = batiment, ici = ici, geste = geste, fr = fr, en = en }
end

local function cave(x: number, z: number, geste: string, fr: string, en: string): Point
	return { entree = "cave_qui_respire", x = x, z = z, geste = geste, fr = fr, en = en }
end

-- La chambre est au-dessus de l'atelier : le geste passe aussi depuis le bas de l'escalier.
local function chambre(ici: { number }, geste: string, fr: string, en: string): Point
	local point = dans("forge_haldren", ici, geste, fr, en)
	point.hauteur = 20
	return point
end

Lieux.points = {
	-- Village du Val d'Aube
	lanterne_de_la_place = at(-236, 7138, "lacher", "Ta lanterne", "Your lantern"),
	four_de_mahaut = dans(
		"maison_colombage",
		{ 0, 0, 18 },
		"aider",
		"Four de Mahaut",
		"Mahaut's oven"
	),
	poulailler_de_bastien = dans(
		"maison_longere",
		{ -13, 0, 21 },
		"aider",
		"Poulailler de Bastien",
		"Bastien's coop"
	),
	-- Mêmes endroits que data/CuisineData.places : le vrai chaudron et la vraie table.
	marmite = at(-248, 7118, "cuisiner", "La grande marmite", "The big pot"),
	table_du_village = at(-258, 7114, "asseoir", "La longue table", "The long table"),
	toit_de_bastien = dans(
		"maison_longere",
		{ 6, 0, 17 },
		"travailler",
		"Toit de Bastien",
		"Bastien's roof"
	),
	toit_de_mahaut = dans(
		"maison_colombage",
		{ -14, 0, 21 },
		"travailler",
		"Toit du fournil",
		"Bakehouse roof"
	),
	toit_de_nils = dans("maison_ronde", { 6, 0, 18 }, "travailler", "Toit de Nils", "Nils's roof"),
	enclume = dans("forge_haldren", { 5.2, 0.6, 2.6 }, "travailler", "Enclume", "Anvil"),
	banc_de_la_place = at(-232, 7104, "asseoir", "Banc de la place", "Bench on the square"),
	lit_de_la_forge = chambre(
		{ -10.6, 15.5, 7 },
		"dormir",
		"Lit sous le toit de la forge",
		"Bed in the forge loft"
	),
	fenetre_de_la_forge = chambre(
		{ -8, 15.5, 9.4 },
		"main",
		"Le mur près de ton lit",
		"The wall by your bed"
	),
	-- Pente du Colosse, côté village
	eclat_1 = at(-175, 7318, "ramasser", "Éclat du colosse", "Shard of the colossus"),
	eclat_2 = at(-110, 7300, "ramasser", "Éclat du colosse", "Shard of the colossus"),
	eclat_3 = at(-55, 7312, "ramasser", "Éclat du colosse", "Shard of the colossus"),
	-- Remplaçants (voir server/histoire/Attentes) : slimes et herbes, quand ces domaines sont éteints
	slime_1 = at(-80, 7280, "chasser", "Slime attiré", "Drawn-in slime"),
	slime_2 = at(-130, 7272, "chasser", "Slime attiré", "Drawn-in slime"),
	slime_3 = at(-180, 7262, "chasser", "Slime attiré", "Drawn-in slime"),
	herbe_1 = at(-150, 6884, "cueillir", "Herbe pâle", "Pale herb"),
	herbe_2 = at(-118, 6870, "cueillir", "Herbe pâle", "Pale herb"),
	herbe_3 = at(-176, 6862, "cueillir", "Herbe pâle", "Pale herb"),
	-- Route du Festival
	charrette_de_nell = at(-296, 6990, "parler", "Charrette de Nell", "Nell's cart"),
	route_1 = at(-643, 6595, "suivre", "Route du Festival", "Festival Road"),
	route_2 = at(-1424, 6529, "suivre", "Route du Festival", "Festival Road"),
	route_3 = at(-2075, 6207, "suivre", "Route du Festival", "Festival Road"),
	route_4 = at(-2459, 5573, "suivre", "Route du Festival", "Festival Road"),
	route_5 = at(-2782, 5138, "suivre", "Porte de Brèchemoulin", "Brèchemoulin gate"),
	-- Brèchemoulin
	halle_aux_farines = at(-2925, 5035, "parler", "Halle aux farines", "Flour hall"),
	-- La cave, autour de l'entrée du donjon : pour qui est sorti sans avoir tout vu. Pendant la partie, le donjon joue
	-- ses propres repères.
	porte_de_la_cave = cave(0, 0, "suivre", "Porte de la cave", "Cellar door"),
	fond_de_la_cave = cave(-8, -10, "regarder", "Fond de la cave", "Back of the cellar"),
	le_dormeur = cave(8, -10, "regarder", "Le Dormeur", "The Sleeper"),
	-- Vers la capitale. Tour posée : on monte jusqu'en haut ; absente : on regarde depuis la colline.
	tour_de_haute_garde = dans(
		"tour_haute_garde",
		{ 0, 61.8, 0 },
		"regarder",
		"Haut de la Tour",
		"Top of the tower"
	),
	registre_de_la_porte = at(-786, 1918, "parler", "Registre de la porte", "Gate register"),
	grand_portrait = at(-697, 2186, "regarder", "Le grand portrait", "The great portrait"),
} :: { [string]: Point }

-- Retour offert à la fin d'une scène (drapeau `histoireSecours`) : la souche est au bord du chemin du retour, et
-- Hautépine est à 17 minutes de marche du Val d'Aube, sans rien à y faire.
Lieux.retours = {
	c1_souche = { x = -250, z = 7150, y = 73 },
} :: { [string]: { x: number, z: number, y: number } }

-- Repères dont l'arrivée est signalée, en plus des villes et relais (NpcService.watchPlaces).
Lieux.reperes = {
	cave_qui_respire = { entree = "cave_qui_respire", x = 0, z = 0, radius = 40 },
} :: { [string]: { x: number, z: number, radius: number, entree: string? } }

-- Place d'un point d'un bâtiment sur la carte. Un lacet positif tourne la façade (+z) vers +x, comme CFrame.Angles.
function Lieux.dansLeMonde(batiment: Batiment, ici: { number }): (number, number)
	local angle = math.rad(batiment.lacet)
	local c, s = math.cos(angle), math.sin(angle)
	return batiment.x + ici[1] * c + ici[3] * s, batiment.z - ici[1] * s + ici[3] * c
end

-- Position d'un point ou d'un repère, et sa hauteur au-dessus du sol (étage). Nil si le bâtiment ou l'entrée est
-- inconnu.
function Lieux.position(spot: any): (number?, number?, number)
	if spot.entree ~= nil then
		local porte = Lieux.entrees[spot.entree]
		if porte == nil then
			return nil, nil, 0
		end
		return porte.x + spot.x, porte.z + spot.z, 0
	end
	if spot.dans == nil then
		return spot.x, spot.z, 0
	end
	local batiment = Lieux.batiments[spot.dans]
	if batiment == nil then
		return nil, nil, 0
	end
	local x, z = Lieux.dansLeMonde(batiment, spot.ici)
	return x, z, spot.ici[2]
end

-- Poste d'un personnage du récit (Gens) au format des PNJ : son lieu, puis sa place et le point qu'il regarde,
-- relatifs au centre de ce lieu. Un lieu que la carte (`places`) ne connaît pas est rendu à déclarer, à l'origine du
-- monde comme le fait NpcValDAubeService (`nouveau` = true). Nil si le lieu ou le bâtiment est inconnu.
function Lieux.poste(person: any, places: { [string]: any }): any
	local centre = Lieux.centres[person.place]
	local x, z = Lieux.position(person)
	if centre == nil or x == nil or z == nil then
		return nil
	end
	local lieu = places[person.place]
	local nouveau = lieu == nil
	if nouveau then
		lieu = { id = person.place, name = centre.fr, x = 0, y = 0, z = 0 }
	end
	local vers = person.vers or { centre.x, centre.z }
	return {
		lieu = lieu,
		nouveau = nouveau,
		x = (x :: number) - lieu.x,
		z = (z :: number) - lieu.z,
		faceX = vers[1] - lieu.x,
		faceZ = vers[2] - lieu.z,
	}
end

return Lieux
