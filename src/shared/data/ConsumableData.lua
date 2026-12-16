--!strict
-- Consommables (données) : effet et délai de réutilisation. `amount` est une fraction de la santé maximale.

local ConsumableData = {
	consumables = {
		{ id = "potion_soin", effect = "heal", amount = 0.35, cooldown = 10, price = 40 },
		{ id = "potion_soin_sup", effect = "heal", amount = 0.6, cooldown = 15, price = 160 },
		{ id = "pain_cuit", effect = "heal", amount = 0.15, cooldown = 8, price = 15 },
		{ id = "ragout", effect = "heal", amount = 0.3, cooldown = 12, price = 60 },
		{ id = "potion_soin_majeure", effect = "heal", amount = 0.75, cooldown = 20, price = 400 },
		{ id = "elixir_vital", effect = "heal", amount = 0.9, cooldown = 20, price = 1200 },
		{ id = "panacee", effect = "heal", amount = 1.0, cooldown = 20, price = 3000 },
		{ id = "festin", effect = "heal", amount = 0.5, cooldown = 20, price = 250 },
		{ id = "banquet", effect = "heal", amount = 0.8, cooldown = 20, price = 900 },
	},
}

return ConsumableData
