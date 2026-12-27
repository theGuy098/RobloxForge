--!strict
--!native
--!optimize 2
-- Empreinte du terrain du Val d'Aube tel que CarteRelief le décrit : hauteur, eau, biome, rive et route de chaque
-- colonne. Deux empreintes égales donnent les mêmes voxels, à matières égales (CarteSols).
local EmpreinteVal = {}

-- Bords du terrain déjà sculpté dans la place (TerrainContinentData.sculptees).
EmpreinteVal.ZONE = { x0 = -4900, x1 = 1748, z0 = 1652, z1 = 9152 }

local function mix(hash: number, value: number): number
	-- 24 bits à la fois : le produit reste exact dans un double.
	return (bit32.bxor(hash, value % 16777216) * 16777 + value // 16777216) % 4294967291
end

-- `pas` : 1 = toutes les colonnes de 4 studs (3,1 millions), 5 = une sur vingt-cinq.
function EmpreinteVal.calculer(reader: any, pas: number): (number, number)
	local zone = EmpreinteVal.ZONE
	local hash, count = 2166136261, 0
	local names: { [string]: number } = {}
	local known = 0
	for i = 0, (zone.x1 - zone.x0) // 4 - 1, pas do
		for k = 0, (zone.z1 - zone.z0) // 4 - 1, pas do
			local x, z = zone.x0 + i * 4 + 2, zone.z0 + k * 4 + 2
			local h, level, _, _, shore, axis, half, way = reader.sample(x, z)
			local biome = reader.biome(x, z) or "-"
			if not names[biome] then
				known += 1
				names[biome] = known
			end
			hash = mix(hash, math.round((h + 1000) * 1000))
			hash = mix(hash, if level then math.round((level + 1000) * 1000) else 7)
			hash = mix(hash, names[biome] * 8 + (if way then 1 else 0))
			hash = mix(hash, math.round(math.clamp(shore, -500, 60) * 100 + 60000))
			hash = mix(hash, if way then math.round((axis + half) * 100) else 3)
			count += 1
		end
	end
	return hash, count
end

return EmpreinteVal
