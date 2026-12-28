--!nocheck
-- Peint des rues et des places dans le terrain d'un village, sans changer la forme du sol (seule la case de matière
-- change). Module ServerStorage._Outils_carte.Rues ; en Edit, sous verrou ; relançable. Le Val d'Aube a son propre
-- outil (peindre_chemins.luau, agent sols).
--   Rues({ bords = 23, coeur = 30, place = 27, axes = { { largeur, x, z, x, z, ... } }, ronds = { { x, z, rayon } } })
return function(p)
	local Terrain = workspace.Terrain
	local VOXEL, FOND = 4, 3 -- studs ; cases repeintes sous la surface
	local BLOC = 32
	local rayons = RaycastParams.new()
	rayons.FilterType, rayons.IgnoreWater = Enum.RaycastFilterType.Include, true
	rayons.FilterDescendantsInstances = { Terrain }
	local segments, blocs = {}, {}
	local function toucher(x0, x1, z0, z1)
		local c = BLOC * VOXEL
		for a = math.floor(x0 / c), math.floor(x1 / c) do
			for b = math.floor(z0 / c), math.floor(z1 / c) do
				blocs[a * 100000 + b] = { a * c, b * c }
			end
		end
	end
	for _, r in p.axes or {} do
		for i = 2, #r - 3, 2 do
			local s = { r[i], r[i + 1], r[i + 2], r[i + 3], r[1] / 2 }
			table.insert(segments, s)
			toucher(
				math.min(s[1], s[3]) - s[5] - 4,
				math.max(s[1], s[3]) + s[5] + 4,
				math.min(s[2], s[4]) - s[5] - 4,
				math.max(s[2], s[4]) + s[5] + 4
			)
		end
	end
	for _, r in p.ronds or {} do
		toucher(r[1] - r[3] - 6, r[1] + r[3] + 6, r[2] - r[3] - 6, r[2] + r[3] + 6)
	end
	local total = 0
	for _, bloc in blocs do
		local cases, mini, maxi = {}, math.huge, -math.huge
		for a = 1, BLOC do
			cases[a] = {}
			for b = 1, BLOC do
				local x, z = bloc[1] + (a - 0.5) * VOXEL, bloc[2] + (b - 0.5) * VOXEL
				-- Bord irrégulier : un chemin de village n'est pas tiré au cordeau.
				local grain = math.noise(x * 0.07, z * 0.07, 3.1) * 3
				local c = nil
				for _, s in segments do
					local dx, dz = s[3] - s[1], s[4] - s[2]
					local t = math.clamp(
						((x - s[1]) * dx + (z - s[2]) * dz) / math.max(dx * dx + dz * dz, 1e-3),
						0,
						1
					)
					local d = math.sqrt((x - s[1] - dx * t) ^ 2 + (z - s[2] - dz * t) ^ 2)
					local demi = math.max(s[5], 3)
					if d < demi * 0.45 then
						c = p.coeur
					elseif d < math.max(demi + grain * 0.5, 3) and c ~= p.coeur then
						c = p.bords
					end
				end
				for _, r in p.ronds or {} do
					local d = math.sqrt((x - r[1]) ^ 2 + (z - r[2]) ^ 2) + grain
					if d < r[3] then
						c = p.place
					elseif d < r[3] + 5 and c == nil then
						c = p.bords
					end
				end
				if c then
					local r =
						workspace:Raycast(Vector3.new(x, 2500, z), Vector3.yAxis * -5000, rayons)
					if r then
						cases[a][b] = { c, r.Position.Y }
						mini, maxi = math.min(mini, r.Position.Y), math.max(maxi, r.Position.Y)
					end
				end
			end
		end
		if mini < math.huge then
			local y0, haut = math.floor(mini / VOXEL) - FOND - 1, nil
			haut = math.ceil(maxi / VOXEL) + 2 - y0
			local zone = Region3.new(
				Vector3.new(bloc[1], y0 * VOXEL, bloc[2]),
				Vector3.new(bloc[1] + BLOC * VOXEL, (y0 + haut) * VOXEL, bloc[2] + BLOC * VOXEL)
			)
			local lu = Terrain:ReadVoxelChannels(
				zone,
				VOXEL,
				{ "SolidMaterialIndex", "SolidOccupancy", "LiquidOccupancy" }
			)
			local m, s = lu.SolidMaterialIndex, lu.SolidOccupancy
			for a = 1, BLOC do
				for b = 1, BLOC do
					local c = cases[a][b]
					if c then
						local bas = math.floor(c[2] / VOXEL) - FOND - y0 + 1
						for y = math.max(bas, 1), haut do
							if s[a][y][b] > 0.004 then
								m[a][y][b] = c[1]
							end
						end
						total += 1
					end
				end
			end
			Terrain:WriteVoxelChannels(zone, VOXEL, {
				SolidMaterialIndex = m,
				SolidOccupancy = s,
				LiquidOccupancy = lu.LiquidOccupancy,
			})
		end
		task.wait()
	end
	return total .. " cases peintes"
end
