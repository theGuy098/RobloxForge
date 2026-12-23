--!strict
-- Artisanat hors forge : activités, progression et garde-fous anti-exploitation de l'XP.
-- Source de vérité des chiffres : simulations/params.json (section "artisanat").

export type CraftingData = {
	activities: { string },
	maxLevel: number,
	xpBase: number,
	xpExponent: number,
	recipeXpBase: number,
	recipeXpPerLevel: number,
	trivialFree: number,
	trivialDropPerLevel: number,
	hourlyCapBase: number,
	hourlyCapPerLevel: number,
	windowSeconds: number,
	npcSellRatio: number,
	monsterSellRatio: number,
	monsterSources: { [string]: boolean },
	materialBaseValue: number,
}

local CraftingData: CraftingData = {
	activities = { "fonderie", "etabli", "tannerie", "alchimie", "cuisine" },
	maxLevel = 100,
	xpBase = 40,
	xpExponent = 1.2,
	recipeXpBase = 10,
	recipeXpPerLevel = 4,
	trivialFree = 10,
	trivialDropPerLevel = 0.1,
	hourlyCapBase = 600,
	hourlyCapPerLevel = 90,
	windowSeconds = 3600,
	npcSellRatio = 0.4,
	-- Matériaux lâchés par les monstres : vendus bien moins cher (l'or des monstres est déjà le revenu visé,
	-- plan 16.2). Les sources sont celles de MaterialData (« creature » : drops uniques, « monstre » : silhouette, essence).
	monsterSellRatio = 0.065,
	monsterSources = { creature = true, monstre = true },
	materialBaseValue = 6,
}

return CraftingData
