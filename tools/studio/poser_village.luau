--!nocheck
-- Pose le village du Val d'Aube depuis ServerStorage.ModelesVillage (modèles solides, façade vers +Z). En Edit, sous
-- verrou. Plan : docs/refonte/donnees/plan_val_daube.json (tools/carte/plan_village.py). Relançable : un lot déjà posé
-- au même endroit est remplacé. Pour chaque lot : arbres gênants rangés dans ServerStorage.ArbresDeplaces, sol mis à
-- plat sous l'emprise avec un raccord doux, modèle, intérieur (étiquette InterieurCarte), points du manifeste.
-- Annuler : détruire Workspace.Carte.ValDAube.Village, remettre ArbresDeplaces, relancer 40_zone_terrain sur la zone.

-- « modèle:x:z:lacet:mur:toit:intérieurs », couleurs « r.g.b » facultatives.
local LOTS = [[
tour_cloche:-192:7112:0:::cloche_felee
auberge_lueur:-316:7134:82:::auberge_lueur_salle,auberge_lueur_etage
halle_marche:-122:7022:-44:::
forge_haldren:-30:7008:0:::forge_haldren_atelier,forge_haldren_chambre
maison_colombage:-180.4:7176.9:174:238.222.188:150.112.78:maison_colombage_interieur
maison_perron:-135.6:7174.9:177::194.163.105:
maison_ronde:-57.1:7087.5:-168:222.196.158:206.176.118:
maison_longere:-48.2:7132.9:-26:232.206.172:178.150.104:maison_longere_interieur
maison_tisserands:-6:7081.4:166:236.210.184:150.112.78:
]]
-- « modèle=point:x,y,z » (repère Roblox du modèle) ; lampe : « :portée,intensité,r,g,b ».
local POINTS = [[
maison_longere=fumee:-19.6,33,0 banc:-10,0,11.2 lumiere:-0.3,7.22,10.8:14,0.9,255,190,110 porte:-4.3,0.5,12
maison_colombage=fumee:-7.4,52,-7 lumiere:4.1,7.22,12.3:14,0.9,255,190,110 porte:0.1,0.5,13.5
maison_perron=fumee:8.5,42,-3.5 lumiere:9.1,15.8,11.3:14,0.9,255,190,110 porte:5.3,9,12.5
maison_ronde=fumee:5.2,33,-5.2 banc:7,0,13 lumiere:0,9.28,13.1:16.1,0.9,255,190,110 porte:0,0.4,12.5
maison_tisserands=fumee:12,46,-4 galerie:0,13,9 lumiere:-3.7,7.04,7.3:14,0.9,255,190,110 porte:-7.6,0.4,8.5
forge_haldren=fumee:19.5,54,-2 eau_de_source:-23.8,0,2 devant_forge:9,0,23 banc:-9.6,0,17.6 enseigne:-2.2,11,17.5 lumiere:-5.9,7.38,14.3:14,0.9,255,190,110 porte:-9.9,0.5,15.5 enclume:5.2,0.62,2.6 etabli:6,0.62,-6.2 foyer:9.4,0.62,-2.4 lumiere:12.5,5.62,-2:36,2.6,255,140,60
auberge_lueur=fumee:14,53,-4 tableau_contrats:-8,0.5,16.8 enseigne:6.6,9.4,25.5 banc:-17.5,0.5,17.6 lumiere:-10.4,8.84,20.2:16.8,0.9,255,190,110 lumiere:17.3,8.84,20.2:16.8,0.9,255,190,110 porte:0,0.5,16.5 client_comptoir:7,0.62,-1.8 atre:-17,0.62,-1 escalier:21,0.62,-11.6 lumiere:-21.8,2.52,-2:30,2.2,255,160,80 lumiere:6,11,2:32,2,255,190,110
halle_marche=marchand_1:9,1,6.2 marchand_2:18,1,-9 peseur:-6,1,6.6 centre:0,1,0 lumiere:0,35.96,0:25.2,0.9,255,190,110
tour_cloche=pivot_cloche:0,32,0 sous_la_cloche:0,2.7,0 lumiere:4.8,12.72,6.6:15.4,0.9,255,190,110 lumiere:-4.8,12.72,-6.6:15.4,0.9,255,190,110
]]
-- Couloirs sans arbre : axes de rues, place et vue du point d'arrivée vers le Colosse. { demi-largeur, x, z, x, z, ... }
local COULOIRS = {
	{ 11, -228, 7124, -262, 7052, -318, 6934, -383, 6882, -401, 6861, -469, 6754 },
	{ 11, -230, 7130, -177, 7147, -121, 7149, -68, 7168, -18, 7193, 36, 7237, 102, 7288 },
	{ 9, -150, 7084, -90, 7062, -20, 7050, 60, 7058, 140, 7046, 215, 7058 },
	{ 8, -206, 7050, -196, 7000, -168, 6950, -150, 6905 },
	{ 9, -262, 7092, -330, 7078, -410, 7088, -500, 7070, -580, 7084 },
	{ 8, 40, 7056, 32, 7010, 4, 6970, -70, 6950 },
	{ 60, -230, 7130, -185, 7095 },
	{ 24, -250, 7150, -160, 7330 },
}
local PLAT, RACCORD, MARGE_ARBRE = 3, 18, 12 -- studs autour de l'emprise
local VOXEL, EPAISSEUR, LIFT = 4, 24, 2 -- mêmes règles que tools/monde_gen/40_zone_terrain.luau
local AIR = Enum.Material.Air

local Workspace, SS = game:GetService("Workspace"), game:GetService("ServerStorage")
local CollectionService = game:GetService("CollectionService")
local Terrain, bib = Workspace.Terrain, SS.ModelesVillage
local region = Workspace.Carte.ValDAube
local village = region:FindFirstChild("Village") or Instance.new("Folder")
village.Name, village.Parent = "Village", region
local rayons = RaycastParams.new()
rayons.FilterType = Enum.RaycastFilterType.Include
rayons.FilterDescendantsInstances = { Terrain }
rayons.IgnoreWater = true
local function sol(x, z)
	local r = Workspace:Raycast(Vector3.new(x, 1500, z), Vector3.yAxis * -3000, rayons)
	return r.Position.Y, r.Material
end
local function couleur(t)
	local r, g, b = string.match(t, "(%d+)%.(%d+)%.(%d+)")
	return r and Color3.fromRGB(r, g, b)
end

local lots = {}
local x0, x1, z0, z1 = math.huge, -math.huge, math.huge, -math.huge
for nom, x, z, lacet, mur, toit, dedans in
	string.gmatch(
		LOTS,
		"([%w_]+):([%-%d%.]+):([%-%d%.]+):([%-%d%.]+):([%d%.]*):([%d%.]*):([%w_,]*)"
	)
do
	local l = {
		nom = nom,
		x = tonumber(x),
		z = tonumber(z),
		mur = couleur(mur),
		toit = couleur(toit),
		dedans = dedans,
	}
	l.cadre = CFrame.new(l.x, 0, l.z) * CFrame.Angles(0, math.rad(tonumber(lacet)), 0)
	local a, b, c, d = math.huge, -math.huge, math.huge, -math.huge -- emprise dans le repère du modèle
	for _, p in bib[nom]:GetChildren() do
		local q, t = p.Position, p.Size / 2
		a, b = math.min(a, q.X - t.X), math.max(b, q.X + t.X)
		c, d = math.min(c, q.Z - t.Z), math.max(d, q.Z + t.Z)
	end
	l.a, l.b, l.c, l.d = a, b, c, d
	local h = {}
	for i = 0, 4 do
		for j = 0, 4 do
			local p = l.cadre * Vector3.new(a + (b - a) * i / 4, 0, c + (d - c) * j / 4)
			table.insert(h, (sol(p.X, p.Z)))
			x0, x1, z0, z1 =
				math.min(x0, p.X), math.max(x1, p.X), math.min(z0, p.Z), math.max(z1, p.Z)
		end
	end
	table.sort(h)
	l.y, l.denivele = h[13], h[25] - h[1]
	table.insert(lots, l)
end
local function ecart(l, x, z) -- distance d'un point à l'emprise
	local p = l.cadre:PointToObjectSpace(Vector3.new(x, 0, z))
	local dx, dz = math.max(l.a - p.X, 0, p.X - l.b), math.max(l.c - p.Z, 0, p.Z - l.d)
	return math.sqrt(dx * dx + dz * dz)
end

-- 1. Arbres gênants, gardés de côté.
local cote = SS:FindFirstChild("ArbresDeplaces") or Instance.new("Folder")
cote.Name, cote.Parent = "ArbresDeplaces", SS
local deplaces = 0
for _, m in region.Arbres:GetChildren() do
	local p = m:GetPivot().Position
	local gene = false
	for _, l in lots do
		gene = gene or ecart(l, p.X, p.Z) < MARGE_ARBRE
	end
	for _, c in COULOIRS do
		for i = 2, #c - 3, 2 do
			local dx, dz = c[i + 2] - c[i], c[i + 3] - c[i + 1]
			local t =
				math.clamp(((p.X - c[i]) * dx + (p.Z - c[i + 1]) * dz) / (dx * dx + dz * dz), 0, 1)
			gene = gene or (p.X - c[i] - dx * t) ^ 2 + (p.Z - c[i + 1] - dz * t) ^ 2 < c[1] ^ 2
		end
	end
	if gene then
		m.Parent = cote
		deplaces += 1
	end
end

-- 2. Sol.
local bord = PLAT + RACCORD + VOXEL
local function caler(v)
	return math.floor(v / VOXEL) * VOXEL
end
x0, x1, z0, z1 = caler(x0 - bord), caler(x1 + bord), caler(z0 - bord), caler(z1 + bord)
local MORCEAU = 24
for cx = x0, x1 - VOXEL, MORCEAU * VOXEL do
	for cz = z0, z1 - VOXEL, MORCEAU * VOXEL do
		local w, d = math.min(MORCEAU, (x1 - cx) / VOXEL), math.min(MORCEAU, (z1 - cz) / VOXEL)
		local cibles, matieres, mini, maxi, change = {}, {}, math.huge, -math.huge, false
		for a = 1, w do
			cibles[a], matieres[a] = {}, {}
			for b = 1, d do
				local x, z = cx + (a - 0.5) * VOXEL, cz + (b - 0.5) * VOXEL
				local h, m = sol(x, z)
				local fort, somme, poids = 0, 0, 0
				for _, l in lots do
					local t = 1 - math.clamp((ecart(l, x, z) - PLAT) / RACCORD, 0, 1)
					if t > 0 then
						t = t * t * (3 - 2 * t)
						fort = math.max(fort, t)
						local p = if t >= 1 then 1000 else t -- sous un bâtiment, lui seul décide
						somme += p * l.y
						poids += p
					end
				end
				local n = if poids > 0 then h + (somme / poids - h) * fort else h
				change = change or fort > 0
				-- L'herbe animée du terrain ne pousse que sur Grass : sous un bâtiment elle percerait le plancher.
				if
					poids >= 1000 and (m == Enum.Material.Grass or m == Enum.Material.LeafyGrass)
				then
					m = Enum.Material.Ground
				end
				cibles[a][b], matieres[a][b] = n, m
				mini, maxi = math.min(mini, n, h), math.max(maxi, n, h)
			end
		end
		if change then
			local y0 = math.floor(mini / VOXEL) - EPAISSEUR
			local tall = math.ceil(maxi / VOXEL) + 2 - y0
			local mats, pleins, eaux = {}, {}, {}
			for a = 1, w do
				local mp, sp, wp = {}, {}, {}
				for y = 1, tall do
					mp[y], sp[y], wp[y] =
						table.create(d, AIR), table.create(d, 0), table.create(d, 0)
					local centre = (y0 + y - 0.5) * VOXEL
					for b = 1, d do
						local plein = math.clamp(0.5 + (cibles[a][b] - LIFT - centre) / VOXEL, 0, 1)
						if plein > 0.004 then
							mp[y][b], sp[y][b] = matieres[a][b], plein
						end
					end
				end
				mats[a], pleins[a], eaux[a] = mp, sp, wp
			end
			Terrain:WriteVoxelChannels(
				Region3.new(
					Vector3.new(cx, y0 * VOXEL, cz),
					Vector3.new(cx + w * VOXEL, (y0 + tall) * VOXEL, cz + d * VOXEL)
				),
				VOXEL,
				{ SolidMaterial = mats, SolidOccupancy = pleins, LiquidOccupancy = eaux }
			)
		end
		task.wait()
	end
end

-- 3. Bâtiments.
local rapport = {}
for _, l in lots do
	local cle = string.format("%s_%d_%d", l.nom, l.x, l.z)
	local vieux = village:FindFirstChild(cle)
	if vieux then
		vieux:Destroy()
	end
	local m = Instance.new("Model")
	m.Name = cle
	local visuel = bib[l.nom]:Clone()
	visuel.LevelOfDetail = Enum.ModelLevelOfDetail.SLIM
	for _, p in visuel:GetChildren() do
		if p.Name == "Wall" and l.mur then
			p.Color = l.mur
		elseif p.Name == "Roof" and l.toit then
			p.Color = l.toit
		end
	end
	visuel.Parent = m
	for dedans in string.gmatch(l.dedans, "[%w_]+") do
		local i = bib[dedans]:Clone()
		if dedans == "cloche_felee" then
			i:PivotTo(CFrame.new(0, 32, 0)) -- origine au pivot de la cloche
		else
			CollectionService:AddTag(i, "InterieurCarte")
		end
		i.Parent = m
	end
	-- Bâtiments ouverts : murs en boîtes (manifeste) avec le vide de la porte. La collision calculée sur le maillage
	-- (PreciseConvexDecomposition) bouche les embrasures ; Wall et Stone y sont donc sans collision.
	local murs = bib:FindFirstChild("Murs_" .. l.nom)
	if murs then
		murs:Clone().Parent = m
	end
	local socle = Instance.new("Part")
	socle.Name, socle.Size, socle.CFrame, socle.Transparency =
		"Points", Vector3.one, CFrame.identity, 1
	socle.Anchored, socle.CanCollide, socle.CanTouch, socle.CanQuery, socle.CastShadow =
		true, false, false, false, false
	for nom, x, y, z, reste in
		string.gmatch(
			string.match(POINTS, l.nom .. "=([^\n]+)") .. " ",
			"([%w_]+):([%-%d%.]+),([%-%d%.]+),([%-%d%.]+):?([%d%.,]*) "
		)
	do
		local a = Instance.new("Attachment")
		a.Name, a.Position = nom, Vector3.new(tonumber(x), tonumber(y), tonumber(z))
		local portee, force, r, g, b = string.match(reste, "([%d%.]+),([%d%.]+),(%d+),(%d+),(%d+)")
		if portee then
			a:SetAttribute("Portee", tonumber(portee))
			a:SetAttribute("Intensite", tonumber(force))
			a:SetAttribute("Couleur", Color3.fromRGB(r, g, b))
		end
		CollectionService:AddTag(a, "PointCarte")
		a.Parent = socle
	end
	socle.Parent = m
	m.WorldPivot = CFrame.identity
	m:PivotTo(CFrame.new(0, l.y, 0) * l.cadre)
	m.Parent = village
	table.insert(rapport, string.format("%s y=%.1f (dénivelé %.1f)", l.nom, l.y, l.denivele))
	task.wait()
end
game:GetService("ChangeHistoryService"):SetWaypoint("Village du Val d'Aube")
return deplaces .. " arbres rangés ; " .. table.concat(rapport, " ; ")
