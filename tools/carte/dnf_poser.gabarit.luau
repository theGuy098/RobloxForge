-- Écrit par tools/carte/dernierfeu_ville.py : ne pas retoucher à la main. La forme du terrain ne change jamais
-- (sol=garder) ; seules les rues changent de matière, et VIDER les remet comme avant.
-- En Edit, après la Fabrique (bib = "ModelesDernierFeu"). À relancer tant que la réponse commence par « à suivre ».
-- Pour tout retirer : mettre VIDER = true et lancer une fois. Rien hors de Workspace.Carte.DernierFeu n'est effacé.
local VIDER = false
local SECONDES = 90
local ORDRE_RUES = true -- false : ne pas peindre les rues

local depart = os.clock()
local Workspace, ServerStorage = game:GetService("Workspace"), game:GetService("ServerStorage")
local Terrain = Workspace.Terrain
local VOXEL, BLOC, FOND = 4, 32, 2

local function enfant(parent, nom, classe)
	local e = parent:FindFirstChild(nom)
	if not e then
		e = Instance.new(classe)
		e.Name, e.Parent = nom, parent
	end
	return e
end
local function lire(t, f)
	for ligne in string.gmatch(t, "[^\n]+") do
		f(string.split(ligne, " "))
	end
end
local function zone(x0, y0, z0, haut)
	return Region3.new(
		Vector3.new(x0, y0 * VOXEL, z0),
		Vector3.new(x0 + BLOC * VOXEL, (y0 + haut) * VOXEL, z0 + BLOC * VOXEL)
	)
end
local CANAUX = { "SolidMaterialIndex", "SolidOccupancy", "LiquidOccupancy" }

-- Remet la matière d'origine de chaque case peinte (gardée dans Sol).
local function depeindre(ville)
	local dossier = ville:FindFirstChild("Sol")
	if not dossier then
		return
	end
	for _, v in dossier:GetChildren() do
		local x0, y0, z0, haut = table.unpack(string.split(v.Name, "_"))
		local z = zone(tonumber(x0), tonumber(y0), tonumber(z0), tonumber(haut))
		local lu = Terrain:ReadVoxelChannels(z, VOXEL, CANAUX)
		for a, y, b, m in string.gmatch(v.Value, "(%d+),(%d+),(%d+),(%d+);") do
			lu.SolidMaterialIndex[tonumber(a)][tonumber(y)][tonumber(b)] = tonumber(m)
		end
		Terrain:WriteVoxelChannels(z, VOXEL, lu)
		v:Destroy()
		task.wait()
	end
	dossier:Destroy()
end

if VIDER then
	local carte = Workspace:FindFirstChild("Carte")
	local ville = carte and carte:FindFirstChild("DernierFeu")
	if ville then
		depeindre(ville)
		ville:Destroy()
	end
	return "Dernier-Feu retiré"
end

local POSES = [[
@POSES@
]]

local sonde = RaycastParams.new()
sonde.FilterType, sonde.IgnoreWater = Enum.RaycastFilterType.Include, true
sonde.FilterDescendantsInstances = { Terrain }
assert(
	Workspace:Raycast(Vector3.new(-9650, 2500, -9150), Vector3.yAxis * -5000, sonde),
	"pas de terrain à Dernier-Feu : l'écrire d'abord (docs/reprise/branchement/dernierfeu_pose.md)"
)

local ville = enfant(enfant(Workspace, "Carte", "Folder"), "DernierFeu", "Folder")
local poser = require(ServerStorage._Outils_carte.Poseur:Clone())
local restent, paquet = {}, {}
for ligne in string.gmatch(POSES, "[^\n]+") do
	local cle = string.match(ligne, "cle=(%S+)")
	if not ville:FindFirstChild(cle) then
		table.insert(restent, ligne)
	end
end
local total, faits = #restent, 0
for i, ligne in restent do
	table.insert(paquet, ligne)
	if #paquet == 10 or i == total then
		poser({
			dossier = "DernierFeu",
			bib = "ModelesDernierFeu",
			portes = "fermees",
			poses = table.concat(paquet, "\n"),
		})
		faits += #paquet
		table.clear(paquet)
		if os.clock() - depart > SECONDES and i < total then
			return string.format(
				"à suivre : relancer (%d posés, %d restent)",
				faits,
				total - faits
			)
		end
	end
end

-- La Forge bâchée reste fermée : la porte qui intrigue ne s'ouvre pas.
for _, d in ville:GetDescendants() do
	if d.Name == "Porte_bache" then
		d:SetAttribute("Ouvrable", false)
		d:SetAttribute("Ouverte", false)
	end
end

local function neuf(nom)
	local d = ville:FindFirstChild(nom)
	if d then
		d:Destroy()
	end
	return enfant(ville, nom, "Folder")
end
local function piece(parent, nom, taille, cadre, couleur, matiere)
	local p = Instance.new("Part")
	p.Name, p.Anchored, p.Size, p.CFrame = nom, true, taille, cadre
	p.Color, p.Material = couleur, matiere
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

-- Marches, pierres de calage sous les abris, rondins des petits feux, lanternes de la Ronde, échelle de la tour.
local STYLES = {
	Marche = { Color3.fromRGB(104, 86, 70), Enum.Material.WoodPlanks },
	Socle = { Color3.fromRGB(128, 122, 112), Enum.Material.Slate },
	Tronc = { Color3.fromRGB(98, 82, 68), Enum.Material.Wood },
	Pieu = { Color3.fromRGB(70, 58, 46), Enum.Material.Wood },
	Lampe = { Color3.fromRGB(248, 178, 66), Enum.Material.Neon },
	Lueur = { Color3.fromRGB(255, 140, 60), Enum.Material.SmoothPlastic },
}
local ouvrages = neuf("Ouvrages")
lire(
	[[
@PIECES@
]],
	function(v)
		local n = {}
		for i = 2, 8 do
			n[i] = tonumber(v[i])
		end
		local cadre = CFrame.new(n[2], n[3], n[4]) * CFrame.Angles(0, math.rad(n[8]), 0)
		local taille = Vector3.new(n[5], n[6], n[7])
		if v[1] == "Echelle" then
			local t = Instance.new("TrussPart")
			t.Name, t.Anchored, t.Size, t.CFrame = "Echelle", true, taille, cadre
			t.Color, t.Parent = STYLES.Pieu[1], ouvrages
			return
		end
		local s = STYLES[v[1]]
		local p = piece(ouvrages, v[1], taille, cadre, s[1], s[2])
		if v[1] == "Tronc" then
			p.Shape = Enum.PartType.Cylinder
		elseif v[1] == "Lampe" or v[1] == "Lueur" then
			-- Attache « lumiere » : allumée le soir par NightLights, comme les lanternes des modèles.
			p.CanCollide, p.CastShadow = false, false
			local a = Instance.new("Attachment")
			a.Name = "lumiere"
			local feu = v[1] == "Lueur"
			a:SetAttribute("Portee", if feu then 30 else 22)
			a:SetAttribute("Intensite", if feu then 1.6 else 1)
			a:SetAttribute(
				"Couleur",
				Color3.fromRGB(255, if feu then 140 else 170, if feu then 60 else 90)
			)
			if feu then
				p.Transparency = 1
			end
			a.Parent = p
			a:AddTag("PointCarte")
		end
	end
)

-- Arbres : feuillage traversable, un seul tronc solide.
local bib, arbres = ServerStorage.ModelesDernierFeu, neuf("Arbres")
local absents = {}
lire(
	[[
@ARBRES@
]],
	function(v)
		local source = bib:FindFirstChild(v[1])
		if not source then
			absents[v[1]] = true
			return
		end
		local x, y, z, lacet, ech =
			tonumber(v[2]), tonumber(v[3]), tonumber(v[4]), tonumber(v[5]), tonumber(v[6])
		local m = source:Clone()
		for _, q in m:GetDescendants() do
			if q:IsA("BasePart") then
				q.CanCollide, q.Anchored = false, true
			end
		end
		m.WorldPivot = CFrame.identity
		m:ScaleTo(ech)
		m:PivotTo(CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(lacet), 0))
		m.Parent = arbres
		local t = piece(
			m,
			"Tronc_solide",
			Vector3.new(8 * ech, 2.4 * ech, 2.4 * ech),
			CFrame.new(x, y + 4 * ech, z) * CFrame.Angles(0, 0, math.rad(90)),
			Color3.new(),
			Enum.Material.Wood
		)
		t.Shape, t.Transparency, t.CastShadow = Enum.PartType.Cylinder, 1, false
	end
)

-- Repères invisibles : services, habitants, points de l'histoire.
local reperes = neuf("Reperes")
lire(
	[[
@REPERES@
]],
	function(v)
		local p = piece(
			reperes,
			v[1],
			Vector3.one,
			CFrame.new(tonumber(v[2]), tonumber(v[3]), tonumber(v[4]))
				* CFrame.Angles(0, math.rad(tonumber(v[5])), 0),
			Color3.new(1, 1, 0),
			Enum.Material.SmoothPlastic
		)
		p.Transparency, p.CanCollide, p.CanQuery = 1, false, false
	end
)

-- Rues, Rond du Feu et petits feux : terre tassée. Seule la matière des cases de surface change ; l'ancienne est gardée.
if ORDRE_RUES and not ville:FindFirstChild("Sol") then
	local dossier = enfant(ville, "Sol", "Folder")
	-- Numéro de la matière Ground, lu sur un cube écrit tout en bas puis remis comme avant.
	local coin = Vector3.new(-9650, -480, -9150)
	local cube = Region3.new(coin, coin + Vector3.one * VOXEL)
	local avant = Terrain:ReadVoxelChannels(cube, VOXEL, CANAUX)
	Terrain:WriteVoxels(cube, VOXEL, { { { Enum.Material.Ground } } }, { { { 1 } } })
	local terre = Terrain:ReadVoxelChannels(cube, VOXEL, CANAUX).SolidMaterialIndex[1][1][1]
	Terrain:WriteVoxelChannels(cube, VOXEL, avant)

	local segments, blocs = {}, {}
	local function toucher(x0, x1, z0, z1)
		local c = BLOC * VOXEL
		for a = math.floor(x0 / c), math.floor(x1 / c) do
			for b = math.floor(z0 / c), math.floor(z1 / c) do
				blocs[a * 100000 + b] = { a * c, b * c }
			end
		end
	end
	lire(
		[[
@AXES@
]],
		function(v)
			local n = {}
			for i, t in v do
				n[i] = tonumber(t)
			end
			for i = 2, #n - 3, 2 do
				local s = { n[i], n[i + 1], n[i + 2], n[i + 3], n[1] / 2 }
				table.insert(segments, s)
				toucher(
					math.min(s[1], s[3]) - s[5] - 4,
					math.max(s[1], s[3]) + s[5] + 4,
					math.min(s[2], s[4]) - s[5] - 4,
					math.max(s[2], s[4]) + s[5] + 4
				)
			end
		end
	)
	local ronds = {}
	lire(
		[[
@RONDS@
]],
		function(v)
			local r = { tonumber(v[1]), tonumber(v[2]), tonumber(v[3]) }
			table.insert(ronds, r)
			toucher(r[1] - r[3] - 6, r[1] + r[3] + 6, r[2] - r[3] - 6, r[2] + r[3] + 6)
		end
	)

	for _, bloc in blocs do
		local cases, mini, maxi = {}, math.huge, -math.huge
		for a = 1, BLOC do
			cases[a] = {}
			for b = 1, BLOC do
				local x, z = bloc[1] + (a - 0.5) * VOXEL, bloc[2] + (b - 0.5) * VOXEL
				local grain = math.noise(x * 0.07, z * 0.07, 3.1) * 3 -- bord irrégulier
				local peint = false
				for _, r in ronds do
					peint = peint or (x - r[1]) ^ 2 + (z - r[2]) ^ 2 < (r[3] + grain) ^ 2
				end
				for _, s in segments do
					if peint then
						break
					end
					local dx, dz = s[3] - s[1], s[4] - s[2]
					local t = math.clamp(
						((x - s[1]) * dx + (z - s[2]) * dz) / math.max(dx * dx + dz * dz, 1e-3),
						0,
						1
					)
					local d = math.sqrt((x - s[1] - dx * t) ^ 2 + (z - s[2] - dz * t) ^ 2)
					peint = d < math.max(s[5] * 0.75 + grain * 0.5, 3)
				end
				if peint then
					local r =
						Workspace:Raycast(Vector3.new(x, 2500, z), Vector3.yAxis * -5000, sonde)
					if r then
						cases[a][b] = r.Position.Y
						mini, maxi = math.min(mini, r.Position.Y), math.max(maxi, r.Position.Y)
					end
				end
			end
		end
		if mini < math.huge then
			local y0 = math.floor(mini / VOXEL) - FOND - 1
			local haut = math.ceil(maxi / VOXEL) + 2 - y0
			local z = zone(bloc[1], y0, bloc[2], haut)
			local lu = Terrain:ReadVoxelChannels(z, VOXEL, CANAUX)
			local m, s = lu.SolidMaterialIndex, lu.SolidOccupancy
			local anciennes = {}
			for a = 1, BLOC do
				for b = 1, BLOC do
					local h = cases[a][b]
					if h then
						local bas = math.floor(h / VOXEL) - FOND - y0 + 1
						for y = math.max(bas, 1), haut do
							if s[a][y][b] > 0.004 and m[a][y][b] ~= terre then
								table.insert(
									anciennes,
									string.format("%d,%d,%d,%d;", a, y, b, m[a][y][b])
								)
								m[a][y][b] = terre
							end
						end
					end
				end
			end
			if #anciennes > 0 then
				local v = Instance.new("StringValue")
				v.Name = string.format("%d_%d_%d_%d", bloc[1], y0, bloc[2], haut)
				v.Value = table.concat(anciennes)
				v.Parent = dossier
				Terrain:WriteVoxelChannels(z, VOXEL, lu)
			end
		end
		task.wait()
	end
end

local rapport =
	string.format("Dernier-Feu posé : %d modèles neufs, %d s", faits, os.clock() - depart)
for nom in absents do
	rapport ..= " ; arbre absent de la bibliothèque : " .. nom
end
return rapport
