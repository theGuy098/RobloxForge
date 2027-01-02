--!nonstrict
-- Petits travaux des villes, chapitres 1 à 8 (drapeau `travauxVilles`) : dans la ville du chapitre, un habitant déjà
-- rencontré demande un coup de main et dit un mot d'un système du jeu (seulement s'il est allumé). Et là où le récit
-- renvoyait à pied très loin pour parler à quelqu'un, le joueur est conduit (`trajets`).
-- SECRET D'AUTEUR : reste côté serveur, comme les chapitres. Aucun texte n'annonce la suite.
-- Même forme que shared/data/histoire/TravauxVal, qui les intercale. Positions : près du centre de chaque ville,
-- jamais vues en place.

local TravauxVilles = {}

-- « quête/objectif » : quand cet objectif devient le but, une charrette y conduit (StoryService). Seulement des
-- retours vers des lieux où l'on est déjà allé ; les voyages de découverte (`reach`, escortes) restent à pied.
TravauxVilles.trajets = {
	["c1_07/1"] = true,
	["c1_07/2"] = true,
	["c1_08/2"] = true,
	["c2_01/1"] = true,
	["c2_02/2"] = true,
	["c2_02/3"] = true,
	["c2_03/1"] = true,
	["c2_05/1"] = true,
	["c2_08/5"] = true,
	["c3_05/1"] = true,
	["c3_08/1"] = true,
	["c3_08/2"] = true,
	["c3_08/3"] = true,
	["c5_04/1"] = true,
	["c5_08/5"] = true,
	["c6_08/2"] = true,
	["c6_08/3"] = true,
	["c8_05/1"] = true,
	["c8_12/1"] = true,
} :: { [string]: boolean }

-- Dit quand la charrette a conduit le joueur.
TravauxVilles.conduit = {
	fr = "Une charrette t'avance jusque-là.",
	en = "A cart gives you a ride there.",
}

TravauxVilles.points = {} :: { [string]: any }
TravauxVilles.quests = {} :: { any }
TravauxVilles.scenes = {} :: { [string]: any }

-- `textes` : une à deux répliques { fr, en }.
local function replique(point: string, who: string, textes: { any }): any
	local lines = { a = table.clone(textes[1]) }
	if textes[2] ~= nil then
		lines.a.next = "b"
		lines.b = table.clone(textes[2])
	end
	return { at = point, who = who, lines = lines }
end

-- Paire attendue par l'atelier d'écriture.
local function paire(texte: any): { string }
	return { texte.fr, texte.en }
end

-- `t` : { id, avant, level, who, nom, x, z, systeme, titre, demande, merci, mot, geste, but, peche|herbe }.
-- XP : environ cinq minutes de chasse à ce niveau.
local function travail(t: any)
	local accueil = t.id .. "_accueil"
	TravauxVilles.points[accueil] =
		{ x = t.x, z = t.z, geste = "parler", fr = t.nom.fr, en = t.nom.en }
	local path = {}
	for index, offset in { { 14, 6 }, { 22, -8 }, { 8, -18 } } do
		local id = `{t.id}_{index}`
		TravauxVilles.points[id] = {
			x = t.x + offset[1],
			z = t.z + offset[2],
			geste = t.geste,
			fr = t.chose.fr,
			en = t.chose.en,
		}
		table.insert(path, id)
	end
	local sur_place = { type = "interact", target = path[1], path = path, label = paire(t.but) }
	local tache = sur_place
	if t.recolte ~= nil then
		tache = table.clone(t.recolte)
		tache.label, tache.standIn = paire(t.but), sur_place
	end
	TravauxVilles.scenes[t.id .. "_a"] = replique(accueil, t.who, t.demande)
	TravauxVilles.scenes[t.id .. "_b"] = replique(accueil, t.who, t.merci)
	table.insert(TravauxVilles.quests, {
		id = t.id,
		avant = t.avant,
		travail = true,
		level = t.level,
		title = paire(t.titre),
		-- Le mot sur le système : ajouté à la scène de remerciement seulement si le système tourne.
		systeme = t.systeme,
		mot = { scene = t.id .. "_b", fr = t.mot.fr, en = t.mot.en },
		objectives = {
			{ type = "interact", target = accueil, scene = t.id .. "_a", label = paire(t.aller) },
			tache,
			{ type = "interact", target = accueil, scene = t.id .. "_b", label = paire(t.retour) },
		},
		reward = { xp = 5 * (44 + 4 * (t.level - 1)), ecus = 2 * t.level },
	})
end

travail({
	id = "v_c1",
	avant = "c1_04",
	level = 21,
	who = "maelis",
	x = -990,
	z = -10730,
	nom = { fr = "Maëlis", en = "Maëlis" },
	systeme = "guilde",
	titre = { fr = "Les seaux de sève", en = "The Sap Buckets" },
	demande = {
		{
			fr = "Les seaux sont pleins et mes bras aussi.",
			en = "The buckets are full and so are my arms.",
		},
		{ fr = "Tu m'en rapportes trois ?", en = "Will you bring me three?" },
	},
	merci = { { fr = "Pas une goutte perdue. Merci.", en = "Not a drop lost. Thank you." } },
	mot = {
		fr = "Pour un travail payé, la Guilde affiche des contrats à Auréval.",
		en = "For paid work, the Guild posts contracts in Auréval.",
	},
	geste = "ramasser",
	chose = { fr = "Seau de sève", en = "Sap bucket" },
	aller = { fr = "Voir Maëlis", en = "See Maëlis" },
	but = { fr = "Rapporter les seaux", en = "Bring in the buckets" },
	retour = { fr = "Rendre les seaux à Maëlis", en = "Give Maëlis the buckets" },
})

travail({
	id = "v_c2",
	avant = "c2_03",
	level = 28,
	who = "wenna",
	x = -25280,
	z = 11930,
	nom = { fr = "Wenna", en = "Wenna" },
	systeme = "factionsVilles",
	titre = { fr = "Le panier de Wenna", en = "Wenna's Basket" },
	demande = {
		{
			fr = "La marée monte et mon panier est vide.",
			en = "The tide's up and my basket's empty.",
		},
		{ fr = "Attrape-m'en un, veux-tu ?", en = "Catch me one, will you?" },
	},
	merci = { { fr = "Voilà le souper. Merci à toi.", en = "That's supper. Thank you." } },
	mot = {
		fr = "Ici la ville a sa faction : on y monte en rendant service.",
		en = "The town has its faction here: you rise by helping out.",
	},
	geste = "ramasser",
	chose = { fr = "Casier de pêche", en = "Fish trap" },
	aller = { fr = "Voir Wenna", en = "See Wenna" },
	but = { fr = "Rapporter de quoi remplir le panier", en = "Fill Wenna's basket" },
	retour = { fr = "Porter le panier à Wenna", en = "Take Wenna the basket" },
	recolte = { type = "gather", target = "poisson_gardon", kind = "peche", lien = "peche" },
})

travail({
	id = "v_c3",
	avant = "c3_03",
	level = 42,
	who = "corvane",
	x = 17270,
	z = 16580,
	nom = { fr = "Mère Corvane", en = "Mother Corvane" },
	systeme = "dungeons",
	titre = { fr = "Les planches du quai", en = "The Boardwalk" },
	demande = {
		{ fr = "Trois planches ont pris la vase.", en = "Three boards have sunk in the mud." },
		{
			fr = "Recale-les avant qu'un petit n'y tombe.",
			en = "Set them right before a child falls in.",
		},
	},
	merci = {
		{ fr = "On passe à pied sec. C'est beaucoup.", en = "Dry feet again. That's a lot." },
	},
	mot = {
		fr = "Les lieux profonds se fouillent à plusieurs : entre dans un donjon avec un groupe.",
		en = "Deep places are best searched together: enter a dungeon with a party.",
	},
	geste = "travailler",
	chose = { fr = "Planche enfoncée", en = "Sunken board" },
	aller = { fr = "Voir Mère Corvane", en = "See Mother Corvane" },
	but = { fr = "Recaler les planches", en = "Set the boards" },
	retour = { fr = "Prévenir Mère Corvane", en = "Tell Mother Corvane" },
})

travail({
	id = "v_c4",
	avant = "c4_04",
	level = 62,
	who = "bairek",
	x = -14980,
	z = 11730,
	nom = { fr = "Baïrek", en = "Baïrek" },
	systeme = "mounts",
	titre = { fr = "Les piquets de l'enclos", en = "The Paddock Stakes" },
	demande = {
		{
			fr = "Le vent arrache mes piquets chaque nuit.",
			en = "The wind pulls my stakes up every night.",
		},
		{ fr = "Trois à replanter. Serre bien.", en = "Three to drive back in. Tight, now." },
	},
	merci = {
		{ fr = "Les bêtes resteront chez elles ce soir.", en = "The beasts will stay in tonight." },
	},
	mot = {
		fr = "Une monture à toi s'appelle depuis le menu : la steppe devient courte.",
		en = "Call a mount of your own from the menu: the steppe gets short.",
	},
	geste = "travailler",
	chose = { fr = "Piquet arraché", en = "Loose stake" },
	aller = { fr = "Voir Baïrek", en = "See Baïrek" },
	but = { fr = "Replanter les piquets", en = "Drive the stakes back in" },
	retour = { fr = "Revenir vers Baïrek", en = "Go back to Baïrek" },
})

travail({
	id = "v_c5",
	avant = "c5_03",
	level = 77,
	who = "ozan",
	x = -1480,
	z = 20280,
	nom = { fr = "Ozan", en = "Ozan" },
	systeme = "house",
	titre = { fr = "Les jarres d'Ozan", en = "Ozan's Jars" },
	demande = {
		{ fr = "Mes jarres traînent au soleil.", en = "My jars are sitting in the sun." },
		{
			fr = "Mets-les à l'ombre, l'eau te dira merci.",
			en = "Move them to the shade. The water will thank you.",
		},
	},
	merci = { { fr = "Fraîches comme au matin. Merci.", en = "Cool as morning. Thank you." } },
	mot = {
		fr = "Quand on voyage tant, un coffre chez soi n'est pas un luxe.",
		en = "When you travel this much, a chest at home is no luxury.",
	},
	geste = "ramasser",
	chose = { fr = "Jarre au soleil", en = "Jar in the sun" },
	aller = { fr = "Voir Ozan", en = "See Ozan" },
	but = { fr = "Mettre les jarres à l'ombre", en = "Move the jars to the shade" },
	retour = { fr = "Revenir vers Ozan", en = "Go back to Ozan" },
})

travail({
	id = "v_c6",
	avant = "c6_04",
	level = 108,
	who = "lunne",
	x = 5870,
	z = -21920,
	nom = { fr = "Lunne", en = "Lunne" },
	systeme = "encheres",
	titre = { fr = "Des herbes pour Lunne", en = "Herbs for Lunne" },
	demande = {
		{
			fr = "Mes bocaux sont vides et le froid ne l'est pas.",
			en = "My jars are empty and the cold isn't.",
		},
		{ fr = "Trouve-moi des herbes.", en = "Find me some herbs." },
	},
	merci = { { fr = "De quoi tenir la semaine. Merci.", en = "Enough for the week. Thank you." } },
	mot = {
		fr = "Ce qui te manque se trouve parfois à l'hôtel des ventes de la ville.",
		en = "What you lack can often be found at the town's auction house.",
	},
	geste = "cueillir",
	chose = { fr = "Touffe d'herbe", en = "Tuft of herbs" },
	aller = { fr = "Voir Lunne", en = "See Lunne" },
	but = { fr = "Cueillir les herbes", en = "Gather the herbs" },
	retour = { fr = "Porter les herbes à Lunne", en = "Take Lunne the herbs" },
	recolte = {
		type = "gather",
		target = "herbe_pale",
		kind = "herbe",
		count = 4,
		lien = "recolte",
	},
})

travail({
	id = "v_c7",
	avant = "c7_02",
	level = 125,
	who = "oda",
	x = 16720,
	z = -4870,
	nom = { fr = "Oda", en = "Oda" },
	systeme = "guildeJoueurs",
	titre = { fr = "Les moules d'Oda", en = "Oda's Moulds" },
	demande = {
		{
			fr = "Mes moules refroidissent n'importe où.",
			en = "My moulds are cooling all over the place.",
		},
		{
			fr = "Range-les avant qu'on marche dessus.",
			en = "Put them away before someone steps on one.",
		},
	},
	merci = {
		{ fr = "Un atelier où l'on voit le sol. Merci.", en = "A floor I can see. Thank you." },
	},
	mot = {
		fr = "Seul, on porte peu. Une guilde à toi porte bien plus.",
		en = "Alone you carry little. A guild of your own carries far more.",
	},
	geste = "ramasser",
	chose = { fr = "Moule", en = "Mould" },
	aller = { fr = "Voir Oda", en = "See Oda" },
	but = { fr = "Ranger les moules", en = "Put the moulds away" },
	retour = { fr = "Revenir vers Oda", en = "Go back to Oda" },
})

travail({
	id = "v_c8",
	avant = "c8_02",
	level = 165,
	who = "tarn",
	x = -9630,
	z = -9175,
	nom = { fr = "Veuve Tarn", en = "Widow Tarn" },
	systeme = "contratsRegions",
	titre = { fr = "Le bois du camp", en = "Wood for the Camp" },
	demande = {
		{ fr = "La nuit tombe tôt, ici.", en = "Night falls early out here." },
		{ fr = "Ramasse-moi de quoi tenir le feu.", en = "Bring me enough to keep the fire going." },
	},
	merci = {
		{ fr = "Nous aurons chaud. C'est déjà ça.", en = "We'll be warm. That's something." },
	},
	mot = {
		fr = "La Guilde a des contrats jusqu'ici, pour qui veut s'endurcir.",
		en = "The Guild has contracts even out here, for those who want to harden.",
	},
	geste = "ramasser",
	chose = { fr = "Bois sec", en = "Dry wood" },
	aller = { fr = "Voir Veuve Tarn", en = "See Widow Tarn" },
	but = { fr = "Ramasser du bois", en = "Gather wood" },
	retour = { fr = "Porter le bois à Veuve Tarn", en = "Take Widow Tarn the wood" },
})

-- Copie des travaux pour ce qui tourne : le mot sur un système n'est dit que si son drapeau est allumé.
function TravauxVilles.pour(features: any): any
	local scenes = table.clone(TravauxVilles.scenes)
	for _, quest in TravauxVilles.quests do
		if features[quest.systeme] == true then
			local scene = table.clone(scenes[quest.mot.scene])
			local lines = table.clone(scene.lines)
			local last = if lines.b ~= nil then "b" else "a"
			lines[last] = table.clone(lines[last])
			lines[last].next = "mot"
			lines.mot = { fr = quest.mot.fr, en = quest.mot.en }
			scene.lines = lines
			scenes[quest.mot.scene] = scene
		end
	end
	return { points = TravauxVilles.points, quests = TravauxVilles.quests, scenes = scenes }
end

return TravauxVilles
