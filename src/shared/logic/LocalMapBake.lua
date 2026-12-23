--!strict
-- Relief du monde local « cuit » une fois dans Studio (tools/studio/relief_bake.luau) puis lu par le client à la
-- place du relevé par rayons de LocalTerrainSampler. Avec StreamingEnabled, un rayon client ne touche que le terrain
-- déjà reçu : toute la carte hors de la portée apparaîtrait comme de la pleine mer. Le relevé cuit ne dépend pas
-- du streaming et ne coûte aucun rayon au démarrage (9 216 rayons, environ 0,8 ms chacun, sur téléphone).
--
-- Format (JSON, dans ReplicatedStorage.MapRelief.Value) : { cells, span, palette, colors, water, heights, mats }.
-- `heights` : 4 chiffres hexadécimaux par case (entier signé en dixièmes de stud, décalé de 32768) ; `mats` : 2
-- chiffres hexadécimaux par case (indice dans `palette`, à partir de 1). Cases dans l'ordre ligne par ligne.
-- Logique pure : aucun service Roblox, testable avec Lune.

local LocalMapGrid = (require :: any)(
	if game ~= nil then script.Parent.LocalMapGrid else "./LocalMapGrid"
)

export type Sample = { height: number, material: string }
export type Payload = {
	cells: number,
	span: number,
	palette: { string },
	colors: { [string]: { number } },
	water: { number },
	heights: string,
	mats: string,
}

local HEIGHT_SCALE = 10 -- dixièmes de stud
local HEIGHT_OFFSET = 32768 -- décalage pour écrire un entier signé sur 16 bits non signés
local HEIGHT_DIGITS = 4
local MAT_DIGITS = 2
local MAX_PALETTE = 255

local LocalMapBake = {}
LocalMapBake.HEIGHT_SCALE = HEIGHT_SCALE

-- Encode `samples` (cells * cells cases, ligne par ligne) ; nil si la palette dépasse 255 matériaux.
function LocalMapBake.encode(
	cells: number,
	span: number,
	samples: { Sample },
	colors: { [string]: { number } },
	water: { number }
): Payload?
	local palette: { string } = {}
	local ids: { [string]: number } = {}
	local heights: { string } = table.create(#samples)
	local mats: { string } = table.create(#samples)
	for index, sample in samples do
		local id = ids[sample.material]
		if id == nil then
			if #palette >= MAX_PALETTE then
				return nil
			end
			table.insert(palette, sample.material)
			id = #palette
			ids[sample.material] = id
		end
		local scaled =
			math.clamp(math.floor(sample.height * HEIGHT_SCALE + 0.5) + HEIGHT_OFFSET, 0, 65535)
		heights[index] = string.format("%04x", scaled)
		mats[index] = string.format("%02x", id)
	end
	return {
		cells = cells,
		span = span,
		palette = palette,
		colors = colors,
		water = water,
		heights = table.concat(heights),
		mats = table.concat(mats),
	}
end

-- Vrai si `payload` a la forme attendue pour une grille de `cells` cases sur `span` studs.
function LocalMapBake.valid(payload: any, cells: number, span: number): boolean
	if type(payload) ~= "table" then
		return false
	end
	local total = cells * cells
	return payload.cells == cells
		and payload.span == span
		and type(payload.palette) == "table"
		and type(payload.heights) == "string"
		and type(payload.mats) == "string"
		and #payload.heights == total * HEIGHT_DIGITS
		and #payload.mats == total * MAT_DIGITS
end

-- Remplit `grid` depuis `payload`. Renvoie faux (grille intacte) si le relevé ne correspond pas à la grille.
function LocalMapBake.decode(payload: any, grid: any): boolean
	if not LocalMapBake.valid(payload, grid.size, grid.span) then
		return false
	end
	local typed = payload :: Payload
	local palette = typed.palette
	for iz = 0, grid.size - 1 do
		for ix = 0, grid.size - 1 do
			local index = iz * grid.size + ix
			local rawHeight = tonumber(
				string.sub(typed.heights, index * HEIGHT_DIGITS + 1, (index + 1) * HEIGHT_DIGITS),
				16
			)
			local id = tonumber(
				string.sub(typed.mats, index * MAT_DIGITS + 1, (index + 1) * MAT_DIGITS),
				16
			)
			local material = if id ~= nil then palette[id] else nil
			if rawHeight == nil or material == nil then
				return false
			end
			LocalMapGrid.set(grid, ix, iz, (rawHeight - HEIGHT_OFFSET) / HEIGHT_SCALE, material)
		end
	end
	return true
end

return LocalMapBake
