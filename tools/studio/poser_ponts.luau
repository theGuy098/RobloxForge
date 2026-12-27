--!nocheck
-- Prépare le terrain d'un pont : lit creusé sous l'arche (rempli d'eau), rives tenues sous les culées, approches mises
-- à niveau avec la chaussée. Le pont lui-même se pose ensuite avec le Poseur (sol=garder). En Edit, sous verrou.
-- Relançable : la même opération redonne le même sol. Repère : la route suit l'axe X du pont, `lacet` en degrés.
return function(p)
	-- p = { x, z, lacet, base (y du bas du modèle), bout (longueur / 2), arche (demi-portée libre), large (demi-
	--       largeur), niveau (hauteur de la chaussée aux bouts), eau (y de la surface), lit, chemin (cases) }
	local Terrain = workspace.Terrain
	local VOXEL, LIFT = 4, 2 -- mêmes règles que poser_village.luau
	local APPROCHE, FONDU, FONDU_LIT = 14, 18, 10 -- studs
	local cadre = CFrame.new(p.x, 0, p.z) * CFrame.Angles(0, math.rad(p.lacet), 0)
	local rayons = RaycastParams.new()
	rayons.FilterType, rayons.IgnoreWater = Enum.RaycastFilterType.Include, true
	rayons.FilterDescendantsInstances = { Terrain }
	local function hors(v, demi) -- distance hors d'un intervalle centré
		return math.max(math.abs(v) - demi, 0)
	end
	local function fondu(d, large)
		local t = 1 - math.clamp(d / large, 0, 1)
		return t * t * (3 - 2 * t)
	end
	local rayon = p.bout + APPROCHE + FONDU + VOXEL
	local function caler(v)
		return math.floor(v / VOXEL) * VOXEL
	end
	local x0, z0 = caler(p.x - rayon), caler(p.z - rayon)
	local n = math.ceil(2 * rayon / VOXEL) + 1
	local cibles, cases, mini, maxi = {}, {}, math.huge, -math.huge
	local seuil = p.base + p.niveau
	for a = 1, n do
		cibles[a], cases[a] = {}, {}
		for b = 1, n do
			local x, z = x0 + (a - 0.5) * VOXEL, z0 + (b - 0.5) * VOXEL
			local l = cadre:PointToObjectSpace(Vector3.new(x, 0, z))
			local r = workspace:Raycast(Vector3.new(x, 1500, z), Vector3.yAxis * -3000, rayons)
			local h, c = r.Position.Y, nil
			local y = h
			-- Approches : à niveau avec le bout de la chaussée.
			local dx = math.max(p.bout - 3 - math.abs(l.X), math.abs(l.X) - p.bout - APPROCHE, 0)
			local t = fondu(math.sqrt(dx * dx + hors(l.Z, p.large) ^ 2), FONDU)
			if math.abs(l.X) > p.arche then
				y += (seuil - 0.3 - y) * t
				if t > 0.97 then
					c = p.chemin
				end
			end
			-- Sous la chaussée, la terre ne dépasse jamais les culées.
			if math.abs(l.X) < p.bout - 2 and math.abs(l.Z) < p.large + 3 then
				y = math.min(y, p.base + p.niveau - 1.5)
			end
			-- Lit : creusé sous l'arche, et un peu de chaque côté.
			local d = math.sqrt(hors(l.X, p.arche - 3) ^ 2 + hors(l.Z, p.large + 4) ^ 2)
			local u = fondu(d, FONDU_LIT)
			if y > p.base - 0.5 and u > 0 then
				y += (p.base - 0.5 - y) * u
				c = if u > 0.2 then p.lit else c
			end
			if math.abs(y - h) > 0.05 or c then
				cibles[a][b], cases[a][b] = y, c
				mini, maxi = math.min(mini, y, h), math.max(maxi, y, h)
			end
		end
	end
	local y0 = math.floor(mini / VOXEL) - 4
	local haut = math.ceil(maxi / VOXEL) + 2 - y0
	local zone = Region3.new(
		Vector3.new(x0, y0 * VOXEL, z0),
		Vector3.new(x0 + n * VOXEL, (y0 + haut) * VOXEL, z0 + n * VOXEL)
	)
	local lu = Terrain:ReadVoxelChannels(
		zone,
		VOXEL,
		{ "SolidMaterialIndex", "SolidOccupancy", "LiquidOccupancy" }
	)
	local m, s, w = lu.SolidMaterialIndex, lu.SolidOccupancy, lu.LiquidOccupancy
	local change = 0
	for a = 1, n do
		for b = 1, n do
			local y = cibles[a][b]
			if y then
				local dessus = cases[a][b]
				if not dessus then
					for k = haut, 1, -1 do
						if s[a][k][b] > 0.05 then
							dessus = m[a][k][b]
							break
						end
					end
				end
				for k = 1, haut do
					local plein =
						math.clamp(0.5 + (y - LIFT - (y0 + k - 0.5) * VOXEL) / VOXEL, 0, 1)
					if plein > 0.004 then
						if s[a][k][b] <= 0.05 or y - (y0 + k) * VOXEL < 3 * VOXEL then
							m[a][k][b] = dessus or m[a][k][b]
						end
						s[a][k][b] = plein
					else
						m[a][k][b], s[a][k][b] = 1, 0
					end
					-- Eau jusqu'à la surface de la rivière voisine, là où le sol est dessous.
					local sousEau = y < p.eau - 0.5
					w[a][k][b] = if sousEau
						then math.max(
							w[a][k][b],
							math.clamp(0.5 + (p.eau - LIFT - (y0 + k - 0.5) * VOXEL) / VOXEL, 0, 1)
						)
						else 0
				end
				change += 1
			end
		end
	end
	Terrain:WriteVoxelChannels(
		zone,
		VOXEL,
		{ SolidMaterialIndex = m, SolidOccupancy = s, LiquidOccupancy = w }
	)
	return change .. " colonnes de terrain refaites"
end
