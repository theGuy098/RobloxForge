--!strict
-- Hospice (drapeau `hospice`) : la blessure longue, ses soins et les malades qu'on aide.

return {
	minLevel = 20, -- les débutants ne sont jamais blessés
	durationSeconds = 3600, -- temps réel : il passe aussi hors du jeu
	damagePenalty = 0.05,
	-- Payer : ce prix par niveau pour une heure restante, au prorata, avec un minimum.
	ecusPerLevelHour = 12,
	minPrice = 10,
	-- Aider un malade raccourcit sa propre blessure.
	helpSeconds = 600,
	helpsPerDay = 10,
	helpCooldownSeconds = 15,
	placeTag = "Hospice", -- facultatif : à défaut, toute ville a son hospice
	-- Le besoin d'un malade ; le texte du signe est `hospice_signe_<id>`, le geste `hospice_soin_<id>`.
	needs = { "eau", "bandage", "chaleur", "ecoute" },
}
