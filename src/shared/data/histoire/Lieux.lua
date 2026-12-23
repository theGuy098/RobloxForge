--!strict
-- Lieux de l'histoire : objets à toucher, étapes à suivre, repères à atteindre.
-- C'est le seul fichier du récit qui contient des coordonnées. Elles valent pour la carte actuelle ; quand la
-- nouvelle carte sera posée, il suffira de changer `base` et les décalages. La hauteur est mesurée en jeu.
-- `base` : lieu habité (NpcData.places) ; dx, dz : décalage en studs. Sans `base`, dx et dz sont absolus.

export type Point = {
	base: string?,
	dx: number,
	dz: number,
	-- Distance à laquelle le geste est accepté (studs) ; Lieux.reach par défaut.
	radius: number?,
	fr: string,
	en: string,
	-- Verbe affiché : clé de Lieux.gestes.
	geste: string,
}

local Lieux = {}

Lieux.reach = 14
-- Une étape de charrette se franchit de plus loin : on marche sur une route, pas sur un clou.
Lieux.escortReach = 45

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
} :: { [string]: { string } }

local function near(
	base: string,
	dx: number,
	dz: number,
	geste: string,
	fr: string,
	en: string
): Point
	return { base = base, dx = dx, dz = dz, geste = geste, fr = fr, en = en }
end

local function at(x: number, z: number, geste: string, fr: string, en: string): Point
	return { dx = x, dz = z, geste = geste, fr = fr, en = en }
end

local VAL, MOULIN, PINE, CAPITALE = "anse_aux_mouettes", "brechemoulin", "hautepine", "aureval"

Lieux.points = {
	-- Val d'Aube
	lanterne_de_la_place = near(VAL, 4, -16, "lacher", "Ta lanterne", "Your lantern"),
	four_de_mahaut = near(VAL, -18, -24, "aider", "Four de Mahaut", "Mahaut's oven"),
	poulailler_de_bastien = near(VAL, -30, 6, "aider", "Poulailler de Bastien", "Bastien's coop"),
	eclat_1 = near(VAL, 84, -52, "ramasser", "Éclat du colosse", "Shard of the colossus"),
	eclat_2 = near(VAL, 112, -18, "ramasser", "Éclat du colosse", "Shard of the colossus"),
	eclat_3 = near(VAL, 96, 26, "ramasser", "Éclat du colosse", "Shard of the colossus"),
	marmite = near(VAL, 2, -32, "cuisiner", "La grande marmite", "The big pot"),
	table_du_village = near(VAL, -8, -36, "asseoir", "La longue table", "The long table"),
	toit_de_bastien = near(VAL, -36, 12, "travailler", "Toit de Bastien", "Bastien's roof"),
	toit_de_mahaut = near(VAL, -24, -30, "travailler", "Toit du fournil", "Bakehouse roof"),
	toit_de_nils = near(VAL, 38, 34, "travailler", "Toit de Nils", "Nils's roof"),
	banc_de_la_place = near(VAL, 8, -10, "asseoir", "Banc de la place", "Bench on the square"),
	lit_de_la_forge = near(
		VAL,
		40,
		22,
		"dormir",
		"Lit sous le toit de la forge",
		"Bed in the forge loft"
	),
	fenetre_de_la_forge = near(
		VAL,
		44,
		16,
		"main",
		"Le mur près de ton lit",
		"The wall by your bed"
	),
	-- Route du Festival
	charrette_de_nell = near(VAL, 20, -44, "parler", "Charrette de Nell", "Nell's cart"),
	route_1 = at(430, 57080, "suivre", "Route du Festival", "Festival Road"),
	route_2 = at(150, 55400, "suivre", "Route du Festival", "Festival Road"),
	route_3 = at(120, 53000, "suivre", "Relais des Salines", "Saltpan Waystation"),
	route_4 = at(-200, 50600, "suivre", "Route du Festival", "Festival Road"),
	route_5 = at(-40, 48540, "suivre", "Porte de Brèchemoulin", "Brèchemoulin gate"),
	-- Brèchemoulin
	halle_aux_farines = near(MOULIN, 34, 30, "parler", "Halle aux farines", "Flour hall"),
	fond_de_la_cave = near(MOULIN, 92, -64, "regarder", "Fond de la cave", "Back of the cellar"),
	le_dormeur = near(MOULIN, 104, -72, "regarder", "Le Dormeur", "The Sleeper"),
	-- Vers la capitale
	tour_de_haute_garde = at(-300, 14000, "regarder", "Haut de la Tour", "Top of the tower"),
	registre_de_la_porte = near(
		CAPITALE,
		120,
		700,
		"parler",
		"Registre de la porte",
		"Gate register"
	),
	grand_portrait = near(CAPITALE, 60, 420, "regarder", "Le grand portrait", "The great portrait"),
	-- Route de la Sylve et Hautépine
	borne_de_la_sylve = at(100, 29000, "regarder", "Borne de la Sylve", "Greywood waystone"),
	cloche_1 = at(140, 30600, "ecouter", "Cloche à brume", "Fog bell"),
	cloche_2 = at(190, 32300, "ecouter", "Cloche à brume", "Fog bell"),
	cloche_3 = at(230, 34000, "ecouter", "Cloche à brume", "Fog bell"),
	cloche_muette = at(270, 35600, "ecouter", "Cloche muette", "Silent bell"),
	dix_lits = near(PINE, -58, 34, "regarder", "Le dortoir", "The dormitory"),
	trace_1 = near(PINE, 210, -90, "suivre", "Traces de pas", "Footprints"),
	trace_2 = near(PINE, 330, -160, "suivre", "Traces de pas", "Footprints"),
	trace_3 = near(PINE, 470, -210, "suivre", "Lisière de brume", "Edge of the mist"),
	vieux_chene = near(PINE, 90, 80, "main", "Le vieux chêne", "The old oak"),
	etabli_de_maelis = near(PINE, 40, 58, "travailler", "Établi de Maëlis", "Maëlis's bench"),
	affut = near(PINE, 440, -200, "attendre", "L'affût de Rédan", "Rédan's hide"),
	cerf_1 = near(PINE, 520, -260, "suivre", "La bête blanche", "The white beast"),
	cerf_2 = near(PINE, 610, -330, "suivre", "La bête blanche", "The white beast"),
	cerf_3 = near(PINE, 690, -420, "suivre", "La bête blanche", "The white beast"),
	clairiere = near(PINE, 740, -500, "regarder", "La clairière", "The clearing"),
	refuge_sous_les_racines = near(
		PINE,
		770,
		-540,
		"regarder",
		"Sous les racines",
		"Beneath the roots"
	),
	vieille_souche = at(-200, 40200, "regarder", "Vieille souche", "Old stump"),
} :: { [string]: Point }

-- Repères dont l'arrivée est signalée, en plus des villes et relais (NpcService.watchPlaces).
Lieux.reperes = {
	cave_qui_respire = { base = MOULIN, dx = 86, dz = -58, radius = 30 },
	souterrains_de_la_sylve = { base = PINE, dx = 752, dz = -520, radius = 34 },
} :: { [string]: { base: string?, dx: number, dz: number, radius: number } }

-- Position au sol d'un point ou d'un repère. `centers` : lieux habités (NpcData.places). Nil si la base manque.
function Lieux.position(spot: any, centers: { [string]: any }): (number?, number?)
	if spot.base == nil then
		return spot.dx, spot.dz
	end
	local center = centers[spot.base]
	if center == nil then
		return nil, nil
	end
	return center.x + spot.dx, center.z + spot.dz
end

return Lieux
