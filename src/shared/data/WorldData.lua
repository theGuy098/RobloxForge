--!strict
-- Monde de départ (données) : récolte et apparence des monstres. Les positions sont dans le lieu.

local WorldData = {
	harvest = {
		ore = { material = "fer_brut", count = 2, respawnSeconds = 45, nameKey = "harvest_ore" },
		wood = {
			material = "bois_cendre",
			count = 2,
			respawnSeconds = 45,
			nameKey = "harvest_wood",
		},
		herb = { material = "herbe_pale", count = 2, respawnSeconds = 30, nameKey = "harvest_herb" },
	},
	harvestHoldSeconds = 1.2,
	promptDistance = 12,
	labelDistance = 60,
	monsterRespawnSeconds = 6,
	monsters = {
		monster_gelatin = { color = { 90, 200, 110 }, size = { 3.4, 2.8, 3.4 } },
		monster_crab = { color = { 186, 84, 58 }, size = { 3.8, 1.8, 3 } },
		monster_wolf = { color = { 112, 112, 118 }, size = { 2.2, 2.6, 4.6 } },
	},
}

return WorldData
