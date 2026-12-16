--!strict
-- Quêtes secondaires (données). Une quête se prend chez `giver` et se rend au même PNJ,
-- sauf un message, qui se remet à `target`. Chaque quête ne se fait qu'une fois.
-- kind "kill" : tuer `count` monstres de niveau `monsterLevel` ou plus.
-- kind "harvest" : rapporter `count` unités de `material` (retirées de l'inventaire au rendu).
-- kind "message" : porter un message jusqu'à `target`.
-- Les quêtes ci-dessous sont écrites à la main ; celles des PNJ générés (identifiants "g_...")
-- viennent de NpcData et sont ajoutées à la fin.

-- Chargement d'un module voisin, dans Roblox comme dans les tests Lune.
local function load(name: string): any
	if game ~= nil then
		return (require :: any)((script :: any).Parent[name])
	end
	return (require :: any)("./" .. name)
end

export type Quest = {
	id: string,
	giver: string,
	kind: string,
	level: number,
	title: string,
	text: string,
	thanks: string,
	reward: { xp: number, ecus: number },
	count: number?,
	monsterLevel: number?,
	material: string?,
	target: string?,
	-- Espèce citée dans le texte d'une chasse (le comptage ne retient que le niveau).
	species: string?,
}

local quests: { Quest } = {
	-- Relais des Salines
	{
		id = "salines_route",
		giver = "relais_des_salines_donneur",
		kind = "kill",
		level = 1,
		count = 5,
		monsterLevel = 1,
		title = "La route des Salines",
		text = "Des bestioles rôdent près du pavé. Débarrasse-nous de cinq d'entre elles.",
		thanks = "La route respire. Tiens, c'est mérité.",
		reward = { xp = 120, ecus = 40 },
	},
	{
		id = "salines_message",
		giver = "relais_des_salines_donneur",
		kind = "message",
		level = 1,
		target = "brechemoulin_donneur",
		title = "Pli pour le sergent",
		text = "Porte ce pli au sergent Ulric, à Brèchemoulin. C'est au nord, par la route.",
		thanks = "Un pli des Salines ? Il était temps. Voilà pour tes jambes.",
		reward = { xp = 150, ecus = 60 },
	},
	-- Brèchemoulin
	{
		id = "breche_fer",
		giver = "brechemoulin_donneur",
		kind = "harvest",
		level = 1,
		material = "fer_brut",
		count = 8,
		title = "Des lances à refaire",
		text = "Mes recrues ont plié leurs pointes. Rapporte-moi huit morceaux de fer brut.",
		thanks = "Du bon fer. Les recrues te remercient, enfin, elles devraient.",
		reward = { xp = 220, ecus = 80 },
	},
	{
		id = "breche_patrouille",
		giver = "brechemoulin_donneur",
		kind = "kill",
		level = 5,
		count = 8,
		monsterLevel = 5,
		title = "Patrouille des Champs de Sel",
		text = "Abats huit créatures de niveau 5 ou plus autour de nos champs.",
		thanks = "Belle patrouille. Les Veilleurs s'en souviendront.",
		reward = { xp = 400, ecus = 110 },
	},
	-- Relais du Gué
	{
		id = "gue_message",
		giver = "relais_du_gue_donneur",
		kind = "message",
		level = 1,
		target = "hautepine_donneur",
		title = "Nouvelles du gué",
		text = "Rédan, à Hautépine, attend des nouvelles de la crue. Va les lui donner.",
		thanks = "La crue recule ? Tant mieux. Merci du détour.",
		reward = { xp = 300, ecus = 90 },
	},
	{
		id = "gue_bois",
		giver = "relais_du_gue_donneur",
		kind = "harvest",
		level = 1,
		material = "bois_cendre",
		count = 10,
		title = "La passerelle",
		text = "Trois planches ont cédé. Dix bûches de bois de cendre et je répare tout.",
		thanks = "Plus personne ne finira à l'eau. Merci.",
		reward = { xp = 240, ecus = 85 },
	},
	-- Hautépine
	{
		id = "hautepine_chasse",
		giver = "hautepine_donneur",
		kind = "kill",
		level = 10,
		count = 10,
		monsterLevel = 10,
		title = "La meute de la lisière",
		text = "La meute s'enhardit. Abats dix bêtes de niveau 10 ou plus.",
		thanks = "La forêt est plus calme. Prends ta part.",
		reward = { xp = 900, ecus = 180 },
	},
	-- Relais de la Sylve
	{
		id = "sylve_herbes",
		giver = "relais_de_la_sylve_donneur",
		kind = "harvest",
		level = 1,
		material = "herbe_pale",
		count = 12,
		title = "Herbes pour les blessés",
		text = "Deux voyageurs sont arrivés en sale état. Il me faut douze herbes pâles.",
		thanks = "Ils tiendront jusqu'au matin grâce à toi.",
		reward = { xp = 260, ecus = 90 },
	},
	{
		id = "sylve_message",
		giver = "relais_de_la_sylve_donneur",
		kind = "message",
		level = 5,
		target = "croquevase_donneur",
		title = "Commande au marais",
		text = "Donne cette liste à l'apothicaire Ysmé, à Croquevase, à l'est.",
		thanks = "Cette écriture... Alvine. Je prépare tout. Voici ton dû.",
		reward = { xp = 500, ecus = 160 },
	},
	-- Croquevase
	{
		id = "croquevase_herbes",
		giver = "croquevase_donneur",
		kind = "harvest",
		level = 5,
		material = "herbe_pale",
		count = 15,
		title = "Fioles vides",
		text = "Quinze herbes pâles, bien fraîches. Mes malades n'attendront pas.",
		thanks = "Parfait. Tu as l'œil.",
		reward = { xp = 600, ecus = 180 },
	},
	-- Cruxmont
	{
		id = "cruxmont_fosse",
		giver = "cruxmont_donneur",
		kind = "kill",
		level = 15,
		count = 12,
		monsterLevel = 15,
		title = "Nettoyer la fosse",
		text = "Mes mineurs refusent de descendre. Tue douze créatures de niveau 15 ou plus.",
		thanks = "Les pioches reprennent. Bien joué.",
		reward = { xp = 1600, ecus = 300 },
	},
	-- Relais du Lac
	{
		id = "lac_message",
		giver = "relais_du_lac_donneur",
		kind = "message",
		level = 1,
		target = "aureval_habitant",
		title = "Un croquis pour l'Archiviste",
		text = "J'ai dessiné ce que j'ai vu au fond du lac. Porte-le à Verane, à Auréval.",
		thanks = "Une couronne de pierre... Je garde ce croquis. Prends ceci.",
		reward = { xp = 700, ecus = 200 },
	},
	-- Auréval
	{
		id = "aureval_commande",
		giver = "aureval_donneur",
		kind = "harvest",
		level = 10,
		material = "fer_brut",
		count = 20,
		title = "La commande en retard",
		text = "Vingt morceaux de fer brut avant que la guilde ne vienne réclamer.",
		thanks = "Tu me sauves la mise.",
		reward = { xp = 1200, ecus = 320 },
	},
	-- Cantelame
	{
		id = "cantelame_message",
		giver = "cantelame_donneur",
		kind = "message",
		level = 10,
		target = "aureval_marchand",
		title = "Lettre de change",
		text = "Remets cette lettre au maître des Halles d'Auréval. Sans la lire.",
		thanks = "Le sceau est intact. Sef sait choisir ses porteurs.",
		reward = { xp = 1400, ecus = 450 },
	},
	-- Brasillon
	{
		id = "brasillon_coulee",
		giver = "brasillon_donneur",
		kind = "kill",
		level = 20,
		count = 12,
		monsterLevel = 20,
		title = "Les abords de la coulée",
		text = "Dégage le chemin des carrières : douze créatures de niveau 20 ou plus.",
		thanks = "Les chariots repassent. Voilà ta soupe, et le pain avec.",
		reward = { xp = 2400, ecus = 420 },
	},
	-- Vigile-sur-Neige
	{
		id = "vigile_garde",
		giver = "vigile_sur_neige_donneur",
		kind = "kill",
		level = 20,
		count = 15,
		monsterLevel = 20,
		title = "Tour de garde",
		text = "Prends un tour de garde : quinze créatures de niveau 20 ou plus.",
		thanks = "Repos. Tu t'es bien battu.",
		reward = { xp = 3000, ecus = 500 },
	},
}

for _, quest in load("NpcData").generatedQuests do
	table.insert(quests, quest)
end

local byId: { [string]: Quest } = {}
for _, quest in quests do
	byId[quest.id] = quest
end

return {
	quests = quests,
	byId = byId,
	maxActive = 5,
}
