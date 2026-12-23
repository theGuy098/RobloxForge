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
		monster_rat_des_cales = { color = { 104, 82, 70 }, size = { 1.6, 1.4, 2.6 } },
		monster_mouette_charognarde = { color = { 222, 220, 208 }, size = { 2.2, 2.4, 2.2 } },
		monster_naufrage_errant = { color = { 110, 128, 112 }, size = { 2.0, 5.0, 2.0 } },
		monster_mulot_meunier = { color = { 168, 128, 84 }, size = { 1.8, 2.2, 2.4 } },
		monster_heron_de_sel = { color = { 232, 228, 224 }, size = { 2.4, 5.4, 2.4 } },
		monster_epouvantail_cendre = { color = { 156, 130, 80 }, size = { 2.2, 5.8, 2.2 } },
		monster_vieux_crabe_roi = { color = { 146, 52, 44 }, size = { 8.0, 6.0, 7.0 } },
	},
}

return WorldData
