--!strict
-- Compose un bâtiment à partir du kit modulaire : modèle, nombre d'étages, palette.
-- Logique pure : renvoie la liste des pièces à poser, sans rien créer dans le jeu.

export type Part = {
	module: string,
	slot: string,
	position: { number },
	size: { number },
	color: { number },
}

export type Building = {
	id: string,
	width: number,
	floors: number,
	palette: string,
	height: number,
	parts: { Part },
}

local Buildings = {}

function Buildings.find(kit: any, id: string): any
	for _, model in kit.models do
		if model.id == id then
			return model
		end
	end
	return nil
end

-- Modules empilés de bas en haut, avec la hauteur de base de chacun.
function Buildings.stack(kit: any, model: any, floors: number): { { name: string, y: number } }
	local list = { { name = `rdc_{model.ground}_{model.width}`, y = 0 } }
	for i = 1, floors do
		table.insert(list, {
			name = `etage_{model.floor}_{model.width}`,
			y = kit.groundHeight + (i - 1) * kit.floorHeight,
		})
	end
	table.insert(list, {
		name = `toit_{model.roof}_{model.width}`,
		y = kit.groundHeight + floors * kit.floorHeight,
	})
	return list
end

-- `floors` est ramené dans les limites du modèle ; une palette inconnue devient la première.
function Buildings.plan(kit: any, id: string, floors: number?, palette: string?): Building?
	local model = Buildings.find(kit, id)
	if model == nil then
		return nil
	end
	local count = math.clamp(math.floor(floors or model.min), model.min, model.max)
	local paletteName = if palette and kit.palettes[palette] then palette else kit.paletteOrder[1]
	local colors = kit.palettes[paletteName]
	local parts: { Part } = {}
	for _, item in Buildings.stack(kit, model, count) do
		for _, piece in kit.modules[item.name] do
			local slot, center, size = piece[1], piece[2], piece[3]
			table.insert(parts, {
				module = item.name,
				slot = slot,
				position = { center[1], center[2] + item.y, center[3] },
				size = size,
				color = colors[slot],
			})
		end
	end
	return {
		id = id,
		width = model.width,
		floors = count,
		palette = paletteName,
		height = kit.groundHeight + count * kit.floorHeight,
		parts = parts,
	}
end

return Buildings
