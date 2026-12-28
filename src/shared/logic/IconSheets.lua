--!strict
-- Découpe d'une icône dans des planches envoyées sur Roblox (data/MaterialIcons, data/ConsumableIcons).
-- Entrée d'index : { planche, x, y } ou { planche = n, x = pixels, y = pixels }.

export type Sheets = { taille: number, planches: { string }, index: { [string]: any } }
export type Cut = { image: string, x: number, y: number, size: number }

local IconSheets = {}

-- nil tant que l'image n'est pas en ligne (objet inconnu, planche absente ou sans numéro Roblox) :
-- l'interface garde alors son pictogramme, jamais une case vide.
function IconSheets.find(sheets: Sheets, id: string): Cut?
	local entry = sheets.index[id]
	if entry == nil then
		return nil
	end
	local image = sheets.planches[entry.planche or entry[1]]
	if image == nil or string.match(image, "^rbxassetid://[1-9]%d*$") == nil then
		return nil
	end
	return { image = image, x = entry.x or entry[2], y = entry.y or entry[3], size = sheets.taille }
end

return IconSheets
