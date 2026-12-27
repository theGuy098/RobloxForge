--!strict
-- Lieux du Val d'Aube où vivent les habitants, et gabarits de journée (données pures).
--
-- Un habitant ne connaît jamais une coordonnée : il connaît le NOM d'un lieu. Le lieu dit où il est (zone), ce qu'on
-- peut y faire (dormir, manger, travailler) et s'il abrite de la pluie. Le point exact (lit, chaise, porte) vient des
-- points nommés posés par l'agent `pose` (src/shared/data/carte/PointsValDAube, voir logic/npc/ValDAube.pointOf) ;
-- tant qu'ils n'existent pas, la zone donne un repli.
--
-- `zones` : centre APPROXIMATIF, relevé sur le village posé (clocher, auberge, halle, forge, maisons) et sur
-- docs/refonte/donnees/plan_val_daube.json. Il ne sert qu'au repli de pose et au contrôle des trajets des tests.
--
-- `gabarits` : une journée en tronçons { "HH:MM", lieu, activité }. Un tronçon dure jusqu'au suivant ; le premier
-- commence à 00:00 ; heures rondes ou demies. Un lieu « @maison », « @travail », « @midi », « @soir », « @abri » est
-- remplacé par celui de l'habitant (NpcValDAube). Trois sortes de jour : normal, pluie (facultatif : dérivé du
-- jour normal), fete (la Fête des Lueurs, gabarit commun choisi par `fete`).

local Lieux = {}

-- Vitesse de marche d'un habitant : 12 studs/s, un jour de jeu = 2 400 s (DayNight) donc 1,667 s par minute de jeu.
Lieux.walkStudsPerGameMinute = 20
-- Les rues serpentent : distance à vol d'oiseau multipliée par ce facteur.
Lieux.pathFactor = 1.3
-- Un tronçon de journée dure une demi-heure de jeu ; un trajet doit y tenir.
Lieux.slotMinutes = 30

Lieux.zones = {
	centre = { x = -192, z = 7112 },
	auberge = { x = -316, z = 7134 },
	halle = { x = -122, z = 7022 },
	forge = { x = -30, z = 7008 },
	lavoir = { x = -170, z = 6965 },
	vergers = { x = -430, z = 7085 },
	festival = { x = -340, z = 6930 },
	roseaux = { x = -100, z = 7175 },
	ruisseau = { x = -30, z = 7084 },
	champs = { x = -60, z = 7250 },
	pres = { x = -260, z = 7290 },
	colosse = { x = -100, z = 7450 },
	riviere = { x = -490, z = 6702 },
} :: { [string]: { x: number, z: number } }

export type Lieu = {
	zone: string,
	-- Dedans : à l'abri de la pluie, et on peut y faire des tâches d'intérieur.
	indoors: boolean?,
	-- Couvert (auvent, porche) : à l'abri de la pluie sans être une pièce.
	abri: boolean?,
	-- Un lit : seul endroit où l'on dort.
	lit: boolean?,
	-- Une table : seul endroit où l'on mange.
	table: boolean?,
	-- Un poste : seul endroit où l'on travaille ou vend.
	travail: boolean?,
	-- Une classe : seul endroit où l'on étudie.
	etude: boolean?,
	-- Repère de pose : « lot:<modèle> », « rue:<nom>#<rang> » (rang 1 = la plus proche de la place) ou « repere:<nom> ».
	ancre: string,
	fr: string,
	en: string,
}

local L: { [string]: Lieu } = {}
Lieux.lieux = L

local function add(id: string, lieu: Lieu)
	assert(L[id] == nil, "lieu en double : " .. id)
	L[id] = lieu
end

-- Lieux communs.
add("place_village", {
	zone = "centre",
	table = true,
	ancre = "repere:place",
	fr = "Place du village",
	en = "Village square",
})
add("tour_cloche", {
	zone = "centre",
	abri = true,
	travail = true,
	ancre = "lot:tour_cloche",
	fr = "Pied du clocher",
	en = "Foot of the bell tower",
})
add("auberge_salle", {
	zone = "auberge",
	indoors = true,
	table = true,
	travail = true,
	ancre = "lot:auberge_lueur",
	fr = "Salle de l'auberge",
	en = "Inn common room",
})
add("auberge_chambres", {
	zone = "auberge",
	indoors = true,
	lit = true,
	ancre = "lot:auberge_lueur#etage",
	fr = "Chambres de l'auberge",
	en = "Inn bedrooms",
})
add("halle_marche", {
	zone = "halle",
	abri = true,
	travail = true,
	ancre = "lot:halle_marche",
	fr = "Halle du marché",
	en = "Market hall",
})
add("soins", {
	zone = "halle",
	abri = true,
	indoors = true,
	travail = true,
	ancre = "lot:halle_marche#coin_soins",
	fr = "Coin des soins, sous la halle",
	en = "Care corner, under the hall",
})
add("four_a_pain", {
	zone = "centre",
	indoors = true,
	travail = true,
	ancre = "lot:four_a_pain",
	fr = "Four à pain",
	en = "Bakehouse",
})
add("poulailler_bastien", {
	zone = "centre",
	travail = true,
	ancre = "repere:poulailler",
	fr = "Poulailler de Bastien",
	en = "Bastien's coop",
})
add("forge_atelier", {
	zone = "forge",
	indoors = true,
	travail = true,
	ancre = "lot:forge_haldren#atelier",
	fr = "Forge de Haldren",
	en = "Haldren's forge",
})
add("forge_chambre", {
	zone = "forge",
	indoors = true,
	lit = true,
	table = true,
	ancre = "lot:forge_haldren#chambre",
	fr = "Chambre de la forge",
	en = "Forge bedroom",
})
add("ruisseau_rive", {
	zone = "forge",
	ancre = "repere:ruisseau",
	fr = "Rive du ruisseau",
	en = "Stream bank",
})
add("lavoir", {
	zone = "lavoir",
	abri = true,
	travail = true,
	ancre = "repere:lavoir",
	fr = "Lavoir",
	en = "Washhouse",
})
add("puits", {
	zone = "centre",
	travail = true,
	ancre = "repere:puits",
	fr = "Puits",
	en = "Well",
})
add("verger", {
	zone = "vergers",
	travail = true,
	ancre = "repere:verger",
	fr = "Verger",
	en = "Orchard",
})
add("pressoir", {
	zone = "vergers",
	indoors = true,
	travail = true,
	ancre = "repere:pressoir",
	fr = "Pressoir",
	en = "Cider press",
})
add("champs", {
	zone = "champs",
	travail = true,
	ancre = "repere:champs",
	fr = "Champs",
	en = "Fields",
})
add("grange", {
	zone = "champs",
	indoors = true,
	travail = true,
	ancre = "repere:grange",
	fr = "Grange",
	en = "Barn",
})
add("pres", {
	zone = "pres",
	travail = true,
	ancre = "repere:pres",
	fr = "Prés des moutons",
	en = "Sheep meadows",
})
add("bergerie", {
	zone = "pres",
	indoors = true,
	travail = true,
	ancre = "repere:bergerie",
	fr = "Bergerie",
	en = "Sheepfold",
})
add("colosse_pied", {
	zone = "colosse",
	ancre = "repere:colosse",
	fr = "Pied du Colosse",
	en = "Foot of the Colossus",
})
add("champ_des_lueurs", {
	zone = "champs",
	ancre = "repere:champ_des_lueurs",
	fr = "Champ des Lueurs",
	en = "Lantern Field",
})
add("gue_riviere", {
	zone = "riviere",
	travail = true,
	ancre = "repere:gue",
	fr = "Gué de la rivière",
	en = "River ford",
})
add("tannerie", {
	zone = "festival",
	travail = true,
	ancre = "repere:tannerie",
	fr = "Tannerie",
	en = "Tannery",
})
add("route_festival", {
	zone = "festival",
	travail = true,
	ancre = "repere:route_du_festival",
	fr = "Route du Festival",
	en = "Festival Road",
})

-- Maisons : rue, nombre de lots. Rang 1 = la plus proche de la place. Une maison est un lit, une table et un abri.
Lieux.rues = {
	festival = { zone = "festival", nom = "Route du Festival", lots = 7 },
	roseaux = { zone = "roseaux", nom = "Route des Roseaux", lots = 3 },
	ruisseau = { zone = "ruisseau", nom = "Rue du Ruisseau", lots = 5 },
	lavoir = { zone = "lavoir", nom = "Ruelle du Lavoir", lots = 4 },
	vergers = { zone = "vergers", nom = "Chemin des Vergers", lots = 7 },
	forge = { zone = "forge", nom = "Ruelle de la Forge", lots = 4 },
} :: { [string]: { zone: string, nom: string, lots: number } }

local function house(id: string, zone: string, ancre: string, fr: string, en: string)
	add(
		id,
		{ zone = zone, indoors = true, lit = true, table = true, ancre = ancre, fr = fr, en = en }
	)
end
for key, rue in Lieux.rues do
	for rang = 1, rue.lots do
		house(
			("maison_%s_%d"):format(key, rang),
			rue.zone,
			("rue:%s#%d"):format(rue.nom, rang),
			("Maison %d, %s"):format(rang, rue.nom),
			("House %d, %s"):format(rang, rue.nom)
		)
	end
end
house("maison_doyenne", "centre", "lot:maison_doyenne", "Maison de la Doyenne", "The Elder's house")

-- Ateliers : une pièce de travail dans la maison d'un artisan (même lot que sa maison).
local function atelier(id: string, maison: string, fr: string, en: string)
	local m = L[maison]
	assert(m ~= nil, "maison inconnue : " .. maison)
	add(id, {
		zone = m.zone,
		indoors = true,
		travail = true,
		ancre = m.ancre .. "#atelier",
		fr = fr,
		en = en,
	})
end
atelier("atelier_charpentier", "maison_forge_1", "Atelier du charpentier", "Carpenter's workshop")
atelier("tonnellerie", "maison_ruisseau_2", "Tonnellerie", "Cooperage")
atelier("poterie", "maison_ruisseau_2", "Poterie", "Pottery")
atelier("cordonnerie", "maison_ruisseau_3", "Cordonnerie", "Cobbler's shop")
atelier("lanternerie", "maison_ruisseau_4", "Atelier des lanternes", "Lantern workshop")
atelier("tissage", "maison_ruisseau_4", "Métier à tisser", "Weaving loom")
atelier("fromagerie", "maison_ruisseau_1", "Fromagerie", "Cheese dairy")
atelier("couture", "maison_lavoir_1", "Couture", "Sewing room")
atelier("herboristerie", "maison_lavoir_2", "Herboristerie", "Herbalist's room")

-- École : au rez-de-chaussée de la maison du maître d'école.
add("ecole", {
	zone = "festival",
	indoors = true,
	travail = true,
	etude = true,
	ancre = L["maison_festival_4"].ancre .. "#classe",
	fr = "École",
	en = "Schoolroom",
})

-- Lieu où personne ne va, que tout le monde évite du regard (texte seulement) : jamais dans un horaire.
Lieux.interdits = { "ferme_brulee" }

-- Activités. `exige` : propriété du lieu que l'activité demande. Un contrôle des tests interdit « dormir debout »
-- (dormir hors d'un lit), manger hors d'une table, travailler hors d'un poste.
Lieux.activites = {
	dormir = { exige = "lit" },
	manger = { exige = "table" },
	travailler = { exige = "travail" },
	vendre = { exige = "travail" },
	etudier = { exige = "etude" },
	bricoler = { exige = "indoors" },
	veiller = {},
	flaner = {},
	jouer = {},
	preparer = {},
	celebrer = {},
} :: { [string]: { exige: string? } }

local function slotsOf(entries: { { string } }): { { string } }
	return entries
end

-- Journées. Chaque gabarit : normal, et facultativement pluie.
Lieux.gabarits = {
	-- Bêcher, traire, cueillir : debout à l'aube, couché avec le jour.
	paysan = {
		normal = slotsOf({
			{ "00:00", "@maison", "dormir" },
			{ "05:00", "@maison", "manger" },
			{ "05:30", "@travail", "travailler" },
			{ "12:00", "@midi", "manger" },
			{ "13:00", "@travail", "travailler" },
			{ "18:00", "@maison", "manger" },
			{ "19:00", "@soir", "veiller" },
			{ "21:00", "@maison", "dormir" },
		}),
	},
	artisan = {
		normal = slotsOf({
			{ "00:00", "@maison", "dormir" },
			{ "06:30", "@maison", "manger" },
			{ "07:00", "@travail", "travailler" },
			{ "12:00", "@midi", "manger" },
			{ "13:00", "@travail", "travailler" },
			{ "18:00", "@maison", "manger" },
			{ "19:00", "@soir", "veiller" },
			{ "22:00", "@maison", "dormir" },
		}),
	},
	marchand = {
		normal = slotsOf({
			{ "00:00", "@maison", "dormir" },
			{ "06:30", "@maison", "manger" },
			{ "07:00", "halle_marche", "vendre" },
			{ "12:00", "@midi", "manger" },
			{ "13:00", "halle_marche", "vendre" },
			{ "17:30", "@maison", "bricoler" },
			{ "18:30", "@maison", "manger" },
			{ "19:30", "@soir", "veiller" },
			{ "22:00", "@maison", "dormir" },
		}),
	},
	-- Le pain se pétrit avant le jour : on se couche avec lui.
	boulanger = {
		normal = slotsOf({
			{ "00:00", "@maison", "dormir" },
			{ "03:00", "@travail", "travailler" },
			{ "07:00", "@maison", "manger" },
			{ "07:30", "@travail", "vendre" },
			{ "12:00", "@midi", "manger" },
			{ "13:00", "@maison", "dormir" },
			{ "15:00", "halle_marche", "flaner" },
			{ "16:30", "@travail", "travailler" },
			{ "18:30", "@maison", "manger" },
			{ "19:30", "@maison", "dormir" },
		}),
	},
	aubergiste = {
		normal = slotsOf({
			{ "00:00", "auberge_salle", "vendre" },
			{ "01:00", "auberge_chambres", "dormir" },
			{ "07:30", "auberge_salle", "manger" },
			{ "08:00", "auberge_salle", "travailler" },
			{ "12:00", "auberge_salle", "manger" },
			{ "12:30", "auberge_salle", "vendre" },
			{ "14:30", "halle_marche", "flaner" },
			{ "15:30", "auberge_salle", "travailler" },
			{ "17:00", "auberge_salle", "vendre" },
		}),
	},
	menestrel = {
		normal = slotsOf({
			{ "00:00", "auberge_salle", "jouer" },
			{ "02:00", "auberge_chambres", "dormir" },
			{ "10:30", "auberge_salle", "manger" },
			{ "11:00", "place_village", "flaner" },
			{ "12:30", "auberge_salle", "manger" },
			{ "13:30", "place_village", "jouer" },
			{ "16:00", "auberge_chambres", "bricoler" },
			{ "17:30", "auberge_salle", "manger" },
			{ "18:30", "auberge_salle", "jouer" },
		}),
	},
	-- Le veilleur dort le jour, comme la nuit des autres.
	veilleur = {
		normal = slotsOf({
			{ "00:00", "tour_cloche", "veiller" },
			{ "05:00", "@maison", "manger" },
			{ "05:30", "@maison", "dormir" },
			{ "13:00", "@maison", "manger" },
			{ "13:30", "tour_cloche", "travailler" },
			{ "18:00", "@soir", "manger" },
			{ "19:00", "tour_cloche", "veiller" },
		}),
	},
	enfant = {
		normal = slotsOf({
			{ "00:00", "@maison", "dormir" },
			{ "07:00", "@maison", "manger" },
			{ "08:00", "ecole", "etudier" },
			{ "12:00", "@midi", "manger" },
			{ "13:00", "@travail", "travailler" },
			{ "15:00", "colosse_pied", "jouer" },
			{ "17:30", "place_village", "jouer" },
			{ "18:00", "@maison", "manger" },
			{ "19:00", "@maison", "veiller" },
			{ "20:00", "@maison", "dormir" },
		}),
	},
	ancien = {
		normal = slotsOf({
			{ "00:00", "@maison", "dormir" },
			{ "06:30", "@maison", "manger" },
			{ "07:30", "@travail", "travailler" },
			{ "11:30", "@midi", "manger" },
			{ "12:30", "@maison", "dormir" },
			{ "14:30", "place_village", "veiller" },
			{ "17:30", "@maison", "manger" },
			{ "18:30", "@maison", "bricoler" },
			{ "20:30", "@maison", "dormir" },
		}),
	},
	lavandiere = {
		normal = slotsOf({
			{ "00:00", "@maison", "dormir" },
			{ "06:00", "@maison", "manger" },
			{ "06:30", "lavoir", "travailler" },
			{ "12:00", "@midi", "manger" },
			{ "13:00", "lavoir", "travailler" },
			{ "17:00", "@maison", "bricoler" },
			{ "18:00", "@maison", "manger" },
			{ "19:00", "@soir", "veiller" },
			{ "21:30", "@maison", "dormir" },
		}),
	},
	-- Pêcheur et chasseur : partis avant le jour, la prise vendue à la halle en fin d'après-midi.
	prise = {
		normal = slotsOf({
			{ "00:00", "@maison", "dormir" },
			{ "04:30", "@maison", "manger" },
			{ "05:00", "@travail", "travailler" },
			{ "11:30", "@midi", "manger" },
			{ "12:30", "@travail", "travailler" },
			{ "15:30", "route_festival", "flaner" },
			{ "16:30", "halle_marche", "vendre" },
			{ "17:30", "@maison", "manger" },
			{ "19:00", "@soir", "veiller" },
			{ "21:00", "@maison", "dormir" },
		}),
	},
	maitre_ecole = {
		normal = slotsOf({
			{ "00:00", "@maison", "dormir" },
			{ "06:30", "@maison", "manger" },
			{ "07:00", "@maison", "bricoler" },
			{ "08:00", "ecole", "travailler" },
			{ "12:00", "@midi", "manger" },
			{ "13:00", "@maison", "bricoler" },
			{ "15:00", "halle_marche", "flaner" },
			{ "15:30", "colosse_pied", "flaner" },
			{ "17:00", "place_village", "flaner" },
			{ "17:30", "@maison", "manger" },
			{ "19:00", "@soir", "veiller" },
			{ "21:30", "@maison", "dormir" },
		}),
	},
	colporteur = {
		normal = slotsOf({
			{ "00:00", "auberge_chambres", "dormir" },
			{ "08:00", "auberge_salle", "manger" },
			{ "08:30", "route_festival", "travailler" },
			{ "12:00", "halle_marche", "vendre" },
			{ "17:30", "auberge_salle", "manger" },
			{ "18:30", "auberge_salle", "veiller" },
			{ "23:00", "auberge_chambres", "dormir" },
		}),
	},
	haldren = {
		normal = slotsOf({
			{ "00:00", "forge_chambre", "dormir" },
			{ "04:30", "forge_atelier", "travailler" },
			{ "07:30", "forge_chambre", "manger" },
			{ "08:00", "forge_atelier", "travailler" },
			{ "12:00", "forge_chambre", "manger" },
			{ "12:30", "forge_atelier", "travailler" },
			{ "17:30", "ruisseau_rive", "flaner" },
			{ "18:30", "forge_chambre", "manger" },
			{ "19:00", "forge_atelier", "travailler" },
			{ "22:00", "forge_chambre", "dormir" },
		}),
		pluie = slotsOf({
			{ "00:00", "forge_chambre", "dormir" },
			{ "04:30", "forge_atelier", "travailler" },
			{ "07:30", "forge_chambre", "manger" },
			{ "08:00", "forge_atelier", "travailler" },
			{ "12:00", "forge_chambre", "manger" },
			{ "12:30", "forge_atelier", "travailler" },
			{ "18:30", "forge_chambre", "manger" },
			{ "19:00", "forge_atelier", "travailler" },
			{ "22:00", "forge_chambre", "dormir" },
		}),
	},
	odile = {
		normal = slotsOf({
			{ "00:00", "maison_doyenne", "dormir" },
			{ "06:00", "maison_doyenne", "manger" },
			{ "06:30", "place_village", "flaner" },
			{ "08:00", "halle_marche", "flaner" },
			{ "09:30", "tour_cloche", "travailler" },
			{ "12:00", "maison_doyenne", "manger" },
			{ "13:00", "maison_doyenne", "dormir" },
			{ "14:00", "tour_cloche", "travailler" },
			{ "16:30", "lavoir", "flaner" },
			{ "17:30", "maison_doyenne", "manger" },
			{ "18:30", "auberge_salle", "veiller" },
			{ "21:00", "maison_doyenne", "dormir" },
		}),
	},
} :: { [string]: { normal: { { string } }, pluie: { { string } }? } }

-- Fête des Lueurs : trois gabarits communs (le veilleur et les gens de la fête gardent leur rôle par `touches`).
Lieux.fetes = {
	adulte = slotsOf({
		{ "00:00", "@maison", "dormir" },
		{ "07:00", "@midi", "manger" },
		{ "08:00", "champ_des_lueurs", "preparer" },
		{ "12:00", "place_village", "manger" },
		{ "13:30", "place_village", "celebrer" },
		{ "16:00", "champ_des_lueurs", "preparer" },
		{ "18:00", "place_village", "manger" },
		{ "19:30", "champ_des_lueurs", "celebrer" },
		{ "22:30", "place_village", "celebrer" },
		{ "23:30", "@maison", "dormir" },
	}),
	enfant = slotsOf({
		{ "00:00", "@maison", "dormir" },
		{ "07:30", "@midi", "manger" },
		{ "08:30", "champ_des_lueurs", "jouer" },
		{ "12:00", "place_village", "manger" },
		{ "13:30", "colosse_pied", "jouer" },
		{ "16:00", "champ_des_lueurs", "preparer" },
		{ "18:00", "place_village", "manger" },
		{ "19:30", "champ_des_lueurs", "celebrer" },
		{ "21:30", "place_village", "celebrer" },
		{ "22:30", "@maison", "dormir" },
	}),
	ancien = slotsOf({
		{ "00:00", "@maison", "dormir" },
		{ "07:30", "@midi", "manger" },
		{ "09:00", "place_village", "flaner" },
		{ "12:00", "place_village", "manger" },
		{ "14:00", "place_village", "veiller" },
		{ "15:00", "@maison", "dormir" },
		{ "16:30", "place_village", "veiller" },
		{ "18:00", "place_village", "manger" },
		{ "19:30", "champ_des_lueurs", "celebrer" },
		{ "21:30", "@maison", "dormir" },
	}),
} :: { [string]: { { string } } }

return Lieux
