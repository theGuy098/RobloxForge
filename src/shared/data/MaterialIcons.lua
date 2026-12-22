--!strict
-- Images d'inventaire des matériaux (planches envoyées sur Roblox). À remplir après l'envoi :
-- planches = { "rbxassetid://..." } ; index[id] = { planche = n, x = pixels, y = pixels }
-- (la forme { n, x, y } est aussi acceptée). Vide : l'interface garde le pictogramme.

local MaterialIcons: { taille: number, planches: { string }, index: { [string]: any } } = {
	taille = 256,
	planches = {},
	index = {},
}

return MaterialIcons
