--!strict
-- Dans quelle région est un point ? Logique pure, lecture de la grille générée (data/RegionMap.lua).
-- Le coût est fixe : une rangée, puis une recherche dans ses quelques suites.

local RegionMap = (require :: any)(
	if game ~= nil then script.Parent.Parent.data.RegionMap else "../data/RegionMap"
)

local Region = {}

local byId: { [string]: any } = {}
local byOld: { [string]: string } = {}
for _, region in RegionMap.regions do
	byId[region.id] = region
	if region.oldId ~= nil then
		byOld[region.oldId] = region.id
	end
end

local function finite(value: any): boolean
	return type(value) == "number" and value == value and math.abs(value) < math.huge
end

-- Identifiant de la région au point (x, z), ou nil en mer, hors carte ou pour une position abîmée.
function Region.regionAt(x: number, z: number): string?
	if not finite(x) or not finite(z) then
		return nil
	end
	local column = math.floor((x - RegionMap.origin) / RegionMap.cell + 0.5)
	local line = math.floor((z - RegionMap.origin) / RegionMap.cell + 0.5)
	if column < 0 or line < 0 or column >= RegionMap.size or line >= RegionMap.size then
		return nil
	end
	local runs = RegionMap.rows[line + 1]
	for i = 1, #runs, 2 do
		if column <= runs[i] then
			local region = RegionMap.regions[runs[i + 1]]
			return if region ~= nil then region.id else nil
		end
	end
	return nil
end

function Region.get(id: string): any
	return byId[id]
end

-- Ancien identifiant (WorldData, Bestiary...) vers le nouveau ; un identifiant déjà nouveau est rendu tel quel.
function Region.fromOld(id: string): string?
	return byOld[id] or (if byId[id] ~= nil then id else nil)
end

-- Ville dont le disque contient le point, ou nil.
function Region.townAt(x: number, z: number): any
	for _, town in RegionMap.towns do
		local dx, dz = x - town.x, z - town.z
		if dx * dx + dz * dz <= town.radius * town.radius then
			return town
		end
	end
	return nil
end

-- Lieu nommé à moins de `radius` studs du point, ou nil.
function Region.placeNear(x: number, z: number, radius: number): any
	for _, place in RegionMap.places do
		local dx, dz = x - place.x, z - place.z
		if dx * dx + dz * dz <= radius * radius then
			return place
		end
	end
	return nil
end

return Region
