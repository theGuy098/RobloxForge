--!strict
-- Lieux à explorer répartis sur le continent : grottes, bosquets enchantés, forteresses de monstres,
-- ruines. Données pures ; le placement est dans shared/logic/PoiPlan.lua, la construction dans
-- shared/logic/PoiBuilder.lua et l'apparition côté serveur dans services/PoiService.lua.
-- chests : { rareté, rareté, ... } posés à l'intérieur ; guards : nombre de monstres d'élite.

local PoiData = {
	cellSize = 1400,
	loadRadius = 650,
	unloadRadius = 950,
	minRoadDistance = 140,
	townMargin = 260,
	-- Un lieu par case au plus ; "chance" est la probabilité d'avoir ce type dans la case (tirés dans l'ordre).
	-- ruggedFactor : multiplicateur dans les régions de montagne ou de forêt.
	kinds = {
		grotte = {
			chance = 0.1,
			ruggedFactor = 2,
			radius = 26,
			chests = { "rare" },
			bonusChest = { chance = 0.3, rarity = "epique" },
			guards = 3,
			levelBonus = 3,
			title = "Grotte",
			eliteName = "Tapi",
		},
		bosquet = {
			chance = 0.045,
			ruggedFactor = 2.5,
			radius = 46,
			chests = { "epique" },
			bonusChest = { chance = 0.2, rarity = "legendaire" },
			guards = 4,
			levelBonus = 4,
			title = "Bosquet enchanté",
			eliteName = "Gardien",
		},
		forteresse = {
			chance = 0.03,
			ruggedFactor = 1.3,
			radius = 70,
			chests = { "epique", "rare" },
			bonusChest = { chance = 0.35, rarity = "legendaire" },
			guards = 7,
			levelBonus = 5,
			boss = true,
			title = "Forteresse de monstres",
			eliteName = "Garde",
		},
		ruines = {
			chance = 0.07,
			ruggedFactor = 1,
			radius = 34,
			chests = { "commun", "rare" },
			bonusChest = { chance = 0.2, rarity = "epique" },
			guards = 2,
			levelBonus = 2,
			title = "Ruines",
			eliteName = "Rôdeur",
		},
	},
	order = { "forteresse", "bosquet", "grotte", "ruines" },
	-- Palettes (Color3 RGB) par type : [pierre, pierre sombre, accent, lueur].
	palettes = {
		grotte = { { 118, 112, 122 }, { 74, 70, 84 }, { 120, 200, 255 }, { 150, 220, 255 } },
		bosquet = { { 70, 120, 74 }, { 52, 84, 60 }, { 240, 150, 255 }, { 255, 235, 150 } },
		forteresse = { { 96, 90, 98 }, { 58, 54, 62 }, { 170, 40, 44 }, { 255, 120, 60 } },
		ruines = { { 170, 162, 146 }, { 116, 110, 100 }, { 96, 140, 84 }, { 255, 220, 140 } },
	},
}

return PoiData
