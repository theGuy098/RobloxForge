--!strict
-- Grille de relief du monde local (carré de `span` studs centré sur l'origine, `size` x `size` cases).
-- Elle stocke, par case, l'altitude au-dessus du niveau de l'eau (négative sous l'eau) et le nom du
-- matériau. Elle est remplie petit à petit par un échantillonneur (LocalTerrainSampler lit Workspace.Terrain)
-- puis relue par le tracé de la carte (MapRender) avec la même interface que Relief : `sample(x, z)`.
-- Logique pure : aucun service Roblox, testable avec Lune.

export type Grid = {
	size: number,
	span: number,
	-- Nombre de cases déjà remplies (0 à size * size).
	filled: number,
	heights: buffer,
	mats: buffer,
	matNames: { string },
	matIds: { [string]: number },
	-- Cases remplies : 1 = oui. Sert à la relecture avant la fin du remplissage.
	known: buffer,
}

-- Altitude renvoyée hors de toute case remplie : pleine mer (profondeur de la carte du continent).
local SEA_FLOOR = -34
local SEA_MATERIAL = "Water"

local LocalMapGrid = {}
LocalMapGrid.SEA_FLOOR = SEA_FLOOR
LocalMapGrid.SEA_MATERIAL = SEA_MATERIAL

function LocalMapGrid.new(size: number, span: number): Grid
	return {
		size = size,
		span = span,
		filled = 0,
		heights = buffer.create(size * size * 4),
		mats = buffer.create(size * size),
		matNames = {},
		matIds = {},
		known = buffer.create(size * size),
	}
end

-- Centre de la case (ix, iz) (indices de 0 à size - 1) dans le monde : (x, z) en studs.
function LocalMapGrid.cellCenter(grid: Grid, ix: number, iz: number): (number, number)
	local cell = grid.span / grid.size
	return -grid.span / 2 + (ix + 0.5) * cell, -grid.span / 2 + (iz + 0.5) * cell
end

-- Écrit une case. Renvoie faux si elle est hors de la grille.
function LocalMapGrid.set(
	grid: Grid,
	ix: number,
	iz: number,
	height: number,
	material: string
): boolean
	if ix < 0 or iz < 0 or ix >= grid.size or iz >= grid.size then
		return false
	end
	local index = iz * grid.size + ix
	local id = grid.matIds[material]
	if id == nil then
		table.insert(grid.matNames, material)
		id = #grid.matNames
		grid.matIds[material] = id
	end
	buffer.writef32(grid.heights, index * 4, height)
	buffer.writeu8(grid.mats, index, id)
	if buffer.readu8(grid.known, index) == 0 then
		buffer.writeu8(grid.known, index, 1)
		grid.filled += 1
	end
	return true
end

-- Part de la grille déjà remplie (0 à 1).
function LocalMapGrid.progress(grid: Grid): number
	return grid.filled / (grid.size * grid.size)
end

local function heightAt(grid: Grid, ix: number, iz: number): number
	local x = math.clamp(ix, 0, grid.size - 1)
	local z = math.clamp(iz, 0, grid.size - 1)
	local index = z * grid.size + x
	if buffer.readu8(grid.known, index) == 0 then
		return SEA_FLOOR
	end
	return buffer.readf32(grid.heights, index * 4)
end

-- Altitude (interpolée entre les quatre cases voisines) et matériau (case la plus proche) en (x, z).
-- Hors de la grille, ou sur une case encore vide : pleine mer.
function LocalMapGrid.sample(grid: Grid, x: number, z: number): (number, string)
	local cell = grid.span / grid.size
	-- Coordonnées en cases, les centres tombant sur les entiers.
	local fx = (x + grid.span / 2) / cell - 0.5
	local fz = (z + grid.span / 2) / cell - 0.5
	local ix0, iz0 = math.floor(fx), math.floor(fz)
	local tx, tz = fx - ix0, fz - iz0
	local h00 = heightAt(grid, ix0, iz0)
	local h10 = heightAt(grid, ix0 + 1, iz0)
	local h01 = heightAt(grid, ix0, iz0 + 1)
	local h11 = heightAt(grid, ix0 + 1, iz0 + 1)
	local top = h00 + (h10 - h00) * tx
	local bottom = h01 + (h11 - h01) * tx
	local height = top + (bottom - top) * tz
	local nx = math.clamp(math.floor(fx + 0.5), 0, grid.size - 1)
	local nz = math.clamp(math.floor(fz + 0.5), 0, grid.size - 1)
	local index = nz * grid.size + nx
	if buffer.readu8(grid.known, index) == 0 or x < -grid.span / 2 or x > grid.span / 2 then
		return SEA_FLOOR, SEA_MATERIAL
	end
	if z < -grid.span / 2 or z > grid.span / 2 then
		return SEA_FLOOR, SEA_MATERIAL
	end
	local name = grid.matNames[buffer.readu8(grid.mats, index)] or SEA_MATERIAL
	return height, name
end

return LocalMapGrid
