--!strict
-- Petits travaux du Val d'Aube (drapeau `travauxVal`). Entre deux chapitres du prologue, un habitant demande un coup
-- de main : livrer, retrouver, réparer, pêcher, cuisiner, ramasser du bois. Chacun présente un geste du jeu et donne
-- l'expérience qui manquait (plus de chasse imposée). Écrits comme des quêtes du récit et intercalés par
-- `inserer` : sans lui, rien ne change. `avant` : la quête du prologue devant laquelle le travail se place ; qui l'a
-- déjà faite ne revient pas en arrière (StoryFlow).

local function load(name: string): any
	if game ~= nil then
		return (require :: any)((script :: any).Parent[name])
	end
	return (require :: any)("./" .. name)
end

local Ecriture = load("Ecriture")
local Lieux = load("Lieux")

local TravauxVal = {}

local function at(x: number, z: number, geste: string, fr: string, en: string): any
	return { x = x, z = z, geste = geste, fr = fr, en = en }
end

local function dans(batiment: string, ici: { number }, geste: string, fr: string, en: string): any
	return { dans = batiment, ici = ici, geste = geste, fr = fr, en = en }
end

TravauxVal.points = {
	-- Les habitants, devant chez eux
	seuil_de_mahaut = dans("maison_colombage", { 6, 0, 19 }, "parler", "Mahaut", "Mahaut"),
	seuil_de_bastien = dans("maison_longere", { -6, 0, 18 }, "parler", "Bastien", "Bastien"),
	sac_de_farine = at(-220, 7160, "ramasser", "Sac de farine", "Sack of flour"),
	-- Le ruban de Nils
	ruban_1 = at(-224, 7150, "regarder", "Près des lanternes", "By the lanterns"),
	ruban_2 = at(-208, 7118, "regarder", "Sous le banc", "Under the bench"),
	ruban_3 = at(-262, 7152, "regarder", "Dans l'herbe", "In the grass"),
	-- La clôture de Bastien
	cloture_1 = dans("maison_longere", { -18, 0, 14 }, "travailler", "Piquet", "Fence post"),
	cloture_2 = dans("maison_longere", { -20, 0, 20 }, "travailler", "Piquet", "Fence post"),
	cloture_3 = dans("maison_longere", { -18, 0, 26 }, "travailler", "Piquet", "Fence post"),
	-- Repli de la pêche et du bois, quand ces systèmes sont éteints
	rive_du_nord = at(-230, 6842, "cueillir", "La rive", "The riverbank"),
	tas_de_bois = at(-205, 7090, "ramasser", "Tas de bois", "Woodpile"),
}

-- Retour offert à la fin d'une scène : après la cave, on ne refait pas à pied la route de Brèchemoulin (3 min 30).
TravauxVal.retours = {
	c0_apres = { x = -30, z = 7040, y = 73 },
} :: { [string]: { x: number, z: number, y: number } }

local function travail(
	id: string,
	avant: string,
	level: number,
	xp: number,
	title: { string },
	objectives: { any }
): any
	return {
		id = id,
		avant = avant,
		travail = true,
		level = level,
		title = title,
		objectives = objectives,
		reward = { xp = xp, ecus = 10 },
	}
end

local function visite(point: string, scene: string, fr: string, en: string): any
	return { type = "interact", target = point, scene = scene, label = { fr, en } }
end

local function parler(npc: string, scene: string, fr: string, en: string): any
	return { type = "talk", target = npc, scene = scene, label = { fr, en } }
end

TravauxVal.quests = {
	travail("t_farine", "c0_02", 1, 100, { "La farine d'Odile", "Odile's Flour" }, {
		visite("seuil_de_mahaut", "t_farine_a", "Passer voir Mahaut", "Drop by Mahaut's"),
		{
			type = "interact",
			target = "sac_de_farine",
			label = { "Prendre le sac de farine", "Pick up the sack of flour" },
		},
		parler(
			"val_daube_doyenne",
			"t_farine_b",
			"Livrer le sac à Odile",
			"Take the sack to Odile"
		),
	}),
	travail("t_ruban", "c0_03", 2, 220, { "Le ruban de Nils", "Nils's Ribbon" }, {
		parler("val_daube_nils", "t_ruban_a", "Écouter Nils", "Hear Nils out"),
		{
			type = "interact",
			target = "ruban_1",
			path = { "ruban_1", "ruban_2", "ruban_3" },
			label = { "Chercher le ruban", "Look for the ribbon" },
		},
		parler("val_daube_nils", "t_ruban_b", "Rendre le ruban", "Give back the ribbon"),
	}),
	travail("t_cloture", "c0_03", 2, 220, { "La clôture de Bastien", "Bastien's Fence" }, {
		visite("seuil_de_bastien", "t_cloture_a", "Aller chez Bastien", "Go to Bastien's"),
		{
			type = "interact",
			target = "cloture_1",
			path = { "cloture_1", "cloture_2", "cloture_3" },
			label = { "Réparer la clôture", "Mend the fence" },
		},
		visite("seuil_de_bastien", "t_cloture_b", "Prévenir Bastien", "Tell Bastien"),
	}),
	travail("t_peche", "c0_04", 4, 240, { "Un poisson pour Mahaut", "A Fish for Mahaut" }, {
		visite("seuil_de_mahaut", "t_peche_a", "Voir ce que veut Mahaut", "See what Mahaut needs"),
		{
			type = "gather",
			target = "poisson_gardon",
			kind = "peche",
			lien = "peche",
			standIn = { type = "interact", target = "rive_du_nord" },
			label = { "Pêcher un poisson (au nord)", "Catch a fish (to the north)" },
		},
		visite(
			"seuil_de_mahaut",
			"t_peche_b",
			"Porter la prise à Mahaut",
			"Bring Mahaut the catch"
		),
	}),
	travail("t_plat", "c0_05", 6, 200, { "Le plat de Nils", "A Dish for Nils" }, {
		parler("val_daube_nils", "t_plat_a", "Voir Nils", "See Nils"),
		{
			type = "interact",
			target = "marmite",
			lien = "cuisine",
			standIn = { type = "interact", target = "marmite" },
			label = { "Cuisiner un plat à la marmite", "Cook a dish at the pot" },
		},
		parler(
			"val_daube_nils",
			"t_plat_b",
			"Dire à Nils que c'est prêt",
			"Tell Nils it's ready"
		),
	}),
	travail("t_bois", "c0_05", 6, 200, { "Du bois pour l'hiver", "Wood for Winter" }, {
		visite("seuil_de_bastien", "t_bois_a", "Repasser chez Bastien", "Call on Bastien again"),
		{
			type = "gather",
			target = "bois_cendre",
			kind = "arbre",
			count = 4,
			lien = "recolte",
			standIn = { type = "interact", target = "tas_de_bois" },
			label = { "Rapporter du bois", "Bring back some wood" },
		},
		visite("seuil_de_bastien", "t_bois_b", "Livrer le bois", "Hand over the wood"),
	}),
}

local function scene(point: string, who: string, fr: { string }, en: { string }): any
	local lines: { [string]: any } = { a = { fr = fr[1], en = en[1] } }
	if fr[2] ~= nil then
		lines.a.next = "b"
		lines.b = { fr = fr[2], en = en[2] }
	end
	return { at = point, who = who, lines = lines }
end

TravauxVal.scenes = {
	t_farine_a = scene("seuil_de_mahaut", "mahaut", {
		"Odile attend sa farine et mon four n'attend pas.",
		"Le sac est près de la place. Tu me rends ce service ?",
	}, {
		"Odile is waiting for her flour and my oven won't wait.",
		"The sack is by the square. Will you do me that favour?",
	}),
	t_farine_b = scene("val_daube_doyenne", "odile", {
		"De la farine, et pas un grain par terre.",
		"Merci. Ici, on se souvient des bras qui aident.",
	}, {
		"Flour, and not a grain spilled.",
		"Thank you. Here we remember who lends a hand.",
	}),
	t_ruban_a = scene("val_daube_nils", "nils", {
		"J'ai perdu le ruban de ma lanterne.",
		"Il doit être vers la place. Tu as de bons yeux, toi ?",
	}, {
		"I lost the ribbon off my lantern.",
		"It must be near the square. Are your eyes any good?",
	}),
	t_ruban_b = scene(
		"val_daube_nils",
		"nils",
		{ "Mon ruban ! Je savais que tu le trouverais." },
		{
			"My ribbon! I knew you'd find it.",
		}
	),
	t_cloture_a = scene("seuil_de_bastien", "bastien", {
		"Mes poules ont trouvé le trou avant moi.",
		"Trois piquets à redresser. Mon dos dit que c'est pour toi.",
	}, {
		"My hens found the gap before I did.",
		"Three posts to set straight. My back says that's your job.",
	}),
	t_cloture_b = scene("seuil_de_bastien", "bastien", {
		"Droite comme un jour de fête. Les poules sont furieuses.",
	}, { "Straight as a feast day. The hens are furious." }),
	t_peche_a = scene("seuil_de_mahaut", "mahaut", {
		"J'ai envie d'une tourte au poisson pour ce soir.",
		"La rivière est au nord du village. Rapporte-m'en un.",
	}, {
		"I fancy a fish pie tonight.",
		"The river is north of the village. Bring me one.",
	}),
	t_peche_b = scene("seuil_de_mahaut", "mahaut", {
		"Belle prise. Tu as la patience d'un vrai pêcheur.",
	}, { "A fine catch. You've got a real angler's patience." }),
	t_plat_a = scene("val_daube_nils", "nils", {
		"Haldren oublie de manger quand il forge.",
		"Tu sais cuisiner ? La grande marmite est libre.",
	}, {
		"Haldren forgets to eat when he's at the anvil.",
		"Can you cook? The big pot is free.",
	}),
	t_plat_b = scene("val_daube_nils", "nils", {
		"Ça sent bon. Je dirai que c'est moi... à moitié.",
	}, { "Smells good. I'll say I made it... half of it." }),
	t_bois_a = scene("seuil_de_bastien", "bastien", {
		"L'hiver ne demande pas si on est prêt.",
		"Un peu de bois, et je dormirai tranquille.",
	}, {
		"Winter never asks whether you're ready.",
		"A bit of wood and I'll sleep easy.",
	}),
	t_bois_b = scene("seuil_de_bastien", "bastien", {
		"Voilà un bon tas. Tu es d'ici, maintenant.",
	}, { "That's a good pile. You're one of us now." }),
}

-- Textes ajoutés par les travaux, par clé (`hist_...`) : le client en a besoin, voir data/textes/TravauxVal.
function TravauxVal.textes(pack: any?): any
	local from: any = pack or TravauxVal
	local texts = Ecriture.newTexts()
	for id, point in from.points do
		Ecriture.put(texts, "lieu_" .. id :: string, (point :: any).fr, (point :: any).en)
	end
	for id, source in from.scenes do
		Ecriture.tree(id, source, texts)
	end
	for _, quest in from.quests do
		Ecriture.put(texts, quest.id, quest.title[1], quest.title[2])
		for index, objective in quest.objectives do
			Ecriture.put(texts, quest.id .. "_o" .. index, objective.label[1], objective.label[2])
		end
	end
	return texts
end

-- Copie du récit avec les travaux intercalés ; le récit reçu n'est pas modifié. `features` : un métier éteint est
-- remplacé dès maintenant par un geste simple, pour ne jamais bloquer.
function TravauxVal.inserer(recit: any, features: any, pack: any?): any
	-- `pack` : d'autres travaux de même forme (server/histoire/TravauxVilles).
	local from: any = pack or TravauxVal
	local whole: any = table.clone(recit)
	whole.quests = table.clone(recit.quests)
	whole.byId = table.clone(recit.byId)
	whole.order = {}
	whole.scenes = table.clone(recit.scenes)
	whole.points = table.clone(recit.points)
	for id, point in from.points do
		whole.points[id] = point
	end
	local ignored = Ecriture.newTexts()
	for id, source in from.scenes do
		whole.scenes[id] = Ecriture.tree(id, source, ignored)
	end
	local running = {
		peche = features.peche == true,
		cuisine = features.cuisine == true,
		recolte = features.recolte == true,
	}
	for _, source in from.quests do
		local place = nil
		for index, quest in whole.quests do
			if quest.id == source.avant then
				place = index
				break
			end
		end
		if place == nil then
			continue
		end
		local quest = table.clone(source)
		quest.chapter = whole.byId[source.avant].chapter
		quest.title = Ecriture.PREFIX .. source.id
		quest.objectives = {}
		for index, objective in source.objectives do
			local copy = table.clone(objective)
			if copy.lien ~= nil and not running[copy.lien] then
				copy = table.clone(copy.standIn)
			end
			copy.label = `{Ecriture.PREFIX}{source.id}_o{index}`
			table.insert(quest.objectives, copy)
		end
		table.insert(whole.quests, place, quest)
		whole.byId[quest.id] = quest
	end
	for index, quest in whole.quests do
		whole.order[quest.id] = index
	end
	return whole
end

-- Lieux : rien à ajouter à Lieux.points, les travaux portent les leurs. Gardé ici pour les essais de position.
function TravauxVal.position(id: string): (number?, number?)
	local x, z = Lieux.position(TravauxVal.points[id] or Lieux.points[id])
	return x, z
end

return TravauxVal
