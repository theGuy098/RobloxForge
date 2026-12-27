-- Banc d'essai des matières du terrain pour le téléphone : dix dalles numérotées dans le pré à l'ouest du village,
-- centre (-560, 82, 7240), une hypothèse par dalle. En Edit, sous verrou. MODE "poser" (relançable) ou "retirer".
-- 1 matière de base · 2 Sol_pave tel quel · 3 sans rugosité · 4 rugosité en 1024 · 5 motif Regular · 6 couleur seule
-- 7 tout en 512 · 8 RF_pave du bâtiment · 9 Sol_pave sur une Part · 10 RF_pave sur une Part
local MODE = "poser"
local C, N, R = "111151090652910", "81415108090536", "112990342850098" -- couleur, relief, rugosité de Sol_pave
local DALLES = { -- case, variante, couleur, relief, rugosité, motif
	{ 27 },
	{ 31, "Sol_pave" },
	{ 32, "Essai_3", C, N, "", "Organic" },
	{ 33, "Essai_4", C, N, "74224419148209", "Organic" },
	{ 34, "Essai_5", C, N, R, "Regular" },
	{ 35, "Essai_6", C, "", "", "Organic" },
	{ 36, "Essai_7", "86198825203275", "102806332252421", R, "Organic" },
	{ 37, "RF_pave" },
	{ 0, "Sol_pave" },
	{ 0, "RF_pave" },
}
local X0, Z0, COTE, PAS, V = -620, 7216, 5, 24, 4 -- coin, voxels par dalle, studs d'une dalle à l'autre, voxel

local MS, ES, T =
	game:GetService("MaterialService"), game:GetService("EncodingService"), workspace.Terrain
local zone = Region3.new(Vector3.new(X0, 60, Z0), Vector3.new(X0 + 5 * PAS, 100, Z0 + 2 * PAS))
local lu = T:ReadVoxelChannels(zone, V, { "SolidMaterialIndex", "SolidOccupancy" })
local index, s = lu.SolidMaterialIndex, lu.Size
local banc = workspace.Carte:FindFirstChild("Banc_sols")
if banc then -- matières d'origine, gardées dans le dossier
	local b = ES:Base64Decode(buffer.fromstring(banc:GetAttribute("origine")))
	for a = 1, s.X do
		for y = 1, s.Y do
			for c = 1, s.Z do
				local avant = buffer.readu8(b, ((a - 1) * s.Y + y - 1) * s.Z + c - 1)
				if index[a][y][c] > 1 and avant > 1 then
					index[a][y][c] = avant
				end
			end
		end
	end
	banc:Destroy()
end
if MODE == "poser" then
	local b = buffer.create(s.X * s.Y * s.Z)
	for a = 1, s.X do
		for y = 1, s.Y do
			for c = 1, s.Z do
				buffer.writeu8(b, ((a - 1) * s.Y + y - 1) * s.Z + c - 1, index[a][y][c])
			end
		end
	end
	banc = Instance.new("Folder")
	banc.Name = "Banc_sols"
	banc:SetAttribute("origine", buffer.tostring(ES:Base64Encode(b)))
	local rayon = RaycastParams.new()
	rayon.FilterType = Enum.RaycastFilterType.Include
	rayon.FilterDescendantsInstances = { T }
	local function piece(taille, cadre, couleur)
		local p = Instance.new("Part")
		p.Anchored, p.Size, p.CFrame, p.Color, p.Parent = true, taille, cadre, couleur, banc
		return p
	end
	for i, d in DALLES do
		local case, nom = d[1], d[2]
		if d[3] then
			local v = MS:FindFirstChild(nom) or Instance.new("MaterialVariant")
			v.Name, v.BaseMaterial, v.StudsPerTile = nom, Enum.Material.Cobblestone, 13
			for k, carte in { "ColorMap", "NormalMap", "RoughnessMap" } do
				local id = if d[k + 2] == "" then "" else "rbxassetid://" .. d[k + 2]
				if v[carte] ~= id then
					v[carte] = id
				end
			end
			v.MaterialPattern, v.Parent = Enum.MaterialPattern[d[6]], MS
		end
		if case > 30 then
			T:SetMaterialSlot(case, Enum.Material.Cobblestone, nom, Color3.new(1, 1, 1))
		end
		local ca, cc = (i - 1) % 5 * PAS / V, (i - 1) // 5 * PAS / V
		if case > 0 then
			for a = ca + 1, ca + COTE do
				for y = 1, s.Y do
					for c = cc + 1, cc + COTE do
						if index[a][y][c] > 1 then
							index[a][y][c] = case
						end
					end
				end
			end
		end
		local x, z = X0 + ca * V + 10, Z0 + cc * V + 10
		local function sol(px, pz)
			return workspace:Raycast(Vector3.new(px, 200, pz), Vector3.yAxis * -300, rayon).Position.Y
		end
		if case == 0 then
			local p = piece(
				Vector3.new(18, 1, 18),
				CFrame.new(x, sol(x, z) + 0.6, z),
				Color3.new(1, 1, 1)
			)
			p.Material, p.MaterialVariant = Enum.Material.Cobblestone, nom
		end
		local bord = z + 11
		local panneau = piece(
			Vector3.new(4, 4, 0.4),
			CFrame.new(x, sol(x, bord) + 3.4, bord),
			Color3.fromRGB(92, 66, 44)
		)
		piece(
			Vector3.new(0.4, 3, 0.4),
			CFrame.new(x, sol(x, bord) + 0.6, bord),
			Color3.fromRGB(70, 50, 34)
		)
		for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
			local g = Instance.new("SurfaceGui")
			g.Face, g.CanvasSize = face, Vector2.new(200, 200)
			local t = Instance.new("TextLabel")
			t.Size, t.BackgroundTransparency, t.Text = UDim2.fromScale(1, 1), 1, tostring(i)
			t.TextScaled, t.Font, t.TextColor3 =
				true, Enum.Font.GothamBold, Color3.fromRGB(255, 240, 210)
			t.Parent, g.Parent = g, panneau
		end
	end
	banc.Parent = workspace.Carte
end
T:WriteVoxelChannels(zone, V, { SolidMaterialIndex = index, SolidOccupancy = lu.SolidOccupancy })
if MODE == "retirer" then
	for i, d in DALLES do
		if d[3] and MS:FindFirstChild(d[2]) then
			MS[d[2]]:Destroy()
		end
		if d[1] > 30 then
			T:ResetMaterialSlot(d[1])
		end
	end
end
return "banc " .. MODE
