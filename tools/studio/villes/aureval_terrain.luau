--!nocheck
-- Écrit le sol d'un quartier d'Auréval d'après le lot (tools/carte/villes/aureval_lot.luau). Module rangé dans le lot.
-- require(lot.Terrain:Clone())(lot, { secondes = 100, debut = 1 }) ; relancer avec le `debut` rendu. Rejouable.
-- Aucune variante de matière : cases 23 à 30 de `sols` (matières de base teintées) et matières d'origine.
local VOXEL, EPAISSEUR, LIFT, COTE = 4, 24, 2, 32 -- mêmes règles que tools/monde_gen/40_zone_terrain.luau
local BAS, HAUT = -512, 3072 -- studs : tranche effacée avant d'écrire
local ZERO = 35 -- code du premier symbole ; 90 symboles, sans guillemet ni barre oblique inverse

return function(lot, options)
	local Terrain = workspace.Terrain
	local depart = os.clock()
	local x0, z0, nx, nz =
		lot:GetAttribute("X0"),
		lot:GetAttribute("Z0"),
		lot:GetAttribute("NX"),
		lot:GetAttribute("NZ")
	local mini, pas = lot:GetAttribute("Mini"), lot:GetAttribute("Pas")
	-- Numéros de case : 23 et plus tels quels ; une matière d'origine se retrouve par son nom.
	local origine = {}
	for i = 2, 22 do
		local base = Terrain:GetMaterialSlot(i)
		if base then
			origine[base.Name] = i
		end
	end
	local cases = {}
	for nom in string.gmatch(lot:GetAttribute("Cases"), "[^,]+") do
		-- « garder » : colonne déjà sculptée par un autre agent, ni effacée ni réécrite.
		local numero = if nom == "garder" then 0 else tonumber(nom) or origine[nom]
		if numero == nil then
			return "REFUSÉ : matière sans case : " .. nom
		end
		if numero > 22 then
			local base, variante = Terrain:GetMaterialSlot(numero)
			if base == nil or (variante ~= nil and variante ~= "") then
				return "REFUSÉ : case " .. numero .. " vide ou avec variante"
			end
		end
		table.insert(cases, numero)
	end
	local bandes = {}
	local function code(i, k) -- colonne i, k comptées depuis 0 ; rend hauteur, case
		local b = i // COTE
		bandes[b] = bandes[b] or buffer.fromstring(lot.Sol["B" .. b].Value)
		local o = ((i % COTE) * nz + k) * 3
		local function v(d)
			local c = buffer.readu8(bandes[b], o + d) - ZERO
			return if c >= 57 then c - 1 else c -- la barre oblique inverse (92) est sautée
		end
		return mini + (v(0) * 90 + v(1)) * pas, cases[v(2) + 1]
	end
	local eau = {}
	for i, k, niveau in string.gmatch(lot.Eau.Value, "(%d+),(%d+),([%-%d%.]+)") do
		eau[tonumber(i) * nz + tonumber(k)] = tonumber(niveau)
	end
	local colonnes, total = math.ceil(nx / COTE), math.ceil(nx / COTE) * math.ceil(nz / COTE)
	for index = options.debut or 1, total do
		if os.clock() - depart > (options.secondes or 100) then
			return "à suivre : debut = " .. index .. " sur " .. total
		end
		local ci, ck = ((index - 1) % colonnes) * COTE, ((index - 1) // colonnes) * COTE
		local w, d = math.min(COTE, nx - ci), math.min(COTE, nz - ck)
		local h, m, low, high = {}, {}, math.huge, -math.huge
		for a = 1, w do
			h[a], m[a] = {}, {}
			for b = 1, d do
				h[a][b], m[a][b] = code(ci + a - 1, ck + b - 1)
				low, high =
					math.min(low, h[a][b]),
					math.max(high, h[a][b], eau[(ci + a - 1) * nz + ck + b - 1] or -math.huge)
			end
		end
		local gardees = 0
		for a = 1, w do
			for b = 1, d do
				gardees += if m[a][b] == 0 then 1 else 0
			end
		end
		if gardees == w * d then
			task.wait()
			continue
		end
		local x, z = x0 + ci * VOXEL, z0 + ck * VOXEL
		local y0 = math.floor(low / VOXEL) - EPAISSEUR
		local tall = math.ceil(high / VOXEL) + 2 - y0
		local zone = Region3.new(
			Vector3.new(x, y0 * VOXEL, z),
			Vector3.new(x + w * VOXEL, (y0 + tall) * VOXEL, z + d * VOXEL)
		)
		local avant = nil
		if gardees > 0 then
			avant = Terrain:ReadVoxelChannels(
				zone,
				VOXEL,
				{ "SolidMaterialIndex", "SolidOccupancy", "LiquidOccupancy" }
			)
		end
		local indices, solides, liquides = table.create(w), table.create(w), table.create(w)
		for a = 1, w do
			local pi, ps, pl = table.create(tall), table.create(tall), table.create(tall)
			for y = 1, tall do
				pi[y], ps[y], pl[y] = table.create(d, 0), table.create(d, 0), table.create(d, 0)
			end
			for b = 1, d do
				if m[a][b] == 0 then
					for y = 1, tall do
						pi[y][b] = avant.SolidMaterialIndex[a][y][b]
						ps[y][b] = avant.SolidOccupancy[a][y][b]
						pl[y][b] = avant.LiquidOccupancy[a][y][b]
					end
					continue
				end
				local hauteur, niveau = h[a][b], eau[(ci + a - 1) * nz + ck + b - 1]
				local surface = math.floor(hauteur / VOXEL) - y0 + 1
				for y = math.max(1, surface - EPAISSEUR), tall do
					local centre = (y0 + y - 0.5) * VOXEL
					local solide = math.clamp(0.5 + (hauteur - LIFT - centre) / VOXEL, 0, 1)
					if solide > 0.004 then
						pi[y][b], ps[y][b] = m[a][b], solide
					end
					if niveau and solide < 1 then
						local liquide = math.clamp(0.5 + (niveau - centre) / VOXEL, 0, 1)
						if liquide > 0.004 then
							pl[y][b] = liquide
						end
					elseif solide <= 0.004 then
						break
					end
				end
			end
			indices[a], solides[a], liquides[a] = pi, ps, pl
		end
		-- L'ancien sol est effacé sur toute la tranche, sauf sous les colonnes gardées.
		if gardees == 0 then
			Terrain:FillBlock(
				CFrame.new(x + w * VOXEL / 2, (BAS + HAUT) / 2, z + d * VOXEL / 2),
				Vector3.new(w * VOXEL, HAUT - BAS, d * VOXEL),
				Enum.Material.Air
			)
		else
			for a = 1, w do
				local b = 1
				while b <= d do
					local fin = b
					if m[a][b] ~= 0 then
						while fin < d and m[a][fin + 1] ~= 0 do
							fin += 1
						end
						local n = fin - b + 1
						Terrain:FillBlock(
							CFrame.new(
								x + (a - 0.5) * VOXEL,
								(BAS + HAUT) / 2,
								z + (b - 1 + n / 2) * VOXEL
							),
							Vector3.new(VOXEL, HAUT - BAS, n * VOXEL),
							Enum.Material.Air
						)
					end
					b = fin + 1
				end
			end
		end
		Terrain:WriteVoxelChannels(
			Region3.new(
				Vector3.new(x, y0 * VOXEL, z),
				Vector3.new(x + w * VOXEL, (y0 + tall) * VOXEL, z + d * VOXEL)
			),
			VOXEL,
			{ SolidMaterialIndex = indices, SolidOccupancy = solides, LiquidOccupancy = liquides }
		)
		task.wait()
	end
	return string.format("terrain fini : %d morceaux, %d s", total, os.clock() - depart)
end
