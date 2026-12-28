--!nocheck
-- Pose des bâtiments d'une ville depuis la bibliothèque (fabrique_village.luau). Module
-- ServerStorage._Outils_carte.Poseur ; en Edit, sous verrou. Mode d'emploi : tools/studio/LISEZMOI_POSE.md.
--   require(game.ServerStorage._Outils_carte.Poseur:Clone())({ dossier = "Nord.Vigile", poses = [[ ... ]] })
-- Une pose par ligne : « nom x z lacet [clé=valeur ...] », façade vers +Z à 0°, vers +X à 90°. Clés facultatives :
--   y=70.5 (sinon la hauteur médiane du sol) · sol=garder (terrain intact) · mur=238,222,188 · toit=150,112,78
--   raccord=44 (studs de talus pour cette pose)
--   cle=ecole (nom de l'instance, sinon <nom>_<x>_<z>) · avec=cloche_felee@0,32,0 (modèle ajouté dedans)
-- Pour chaque pose : arbres gênants rangés, sol mis à plat sous l'emprise avec un raccord doux (sans changer ses
-- matières), bâtiment, intérieurs (étiquette InterieurCarte), vantaux (étiquette PorteCarte), points (PointCarte).
-- Relançable : la même clé est remplacée. Une pose étrangère à cet outil est rangée dans ServerStorage.Anciens_batiments.
local Workspace, ServerStorage = game:GetService("Workspace"), game:GetService("ServerStorage")
local CollectionService = game:GetService("CollectionService")
local Terrain = Workspace.Terrain
local VOXEL, LIFT = 4, 2 -- studs ; la surface affichée passe LIFT au-dessus du plein (40_zone_terrain.luau)
local SOUS, SUR = 12, 4 -- cases relues sous le point le plus bas et sur le plus haut
local MORCEAU = 24 -- cases par côté
local DEBORD = 2 -- studs : avancée des toits, retirée de l'emprise
local HERBES = { [Enum.Material.Grass] = true, [Enum.Material.LeafyGrass] = true }

local function enfant(parent, nom, classe)
	local e = parent:FindFirstChild(nom) or Instance.new(classe)
	e.Name, e.Parent = nom, parent
	return e
end
local function chemin(racine, texte)
	for nom in string.gmatch(texte, "[^%.]+") do
		racine = enfant(racine, nom, "Folder")
	end
	return racine
end
local function nombres(t)
	local r = {}
	for v in string.gmatch(t, "[%-%d%.]+") do
		table.insert(r, tonumber(v))
	end
	return table.unpack(r)
end
local rayons = RaycastParams.new()
rayons.FilterType, rayons.IgnoreWater = Enum.RaycastFilterType.Include, true
rayons.FilterDescendantsInstances = { Terrain }
local function sol(x, z)
	local r = Workspace:Raycast(Vector3.new(x, 2500, z), Vector3.yAxis * -5000, rayons)
	if not r then
		error(string.format("pas de terrain en (%d, %d)", x, z))
	end
	return r.Position.Y, r.Material
end

return function(reglages)
	local bib = ServerStorage[reglages.bib or "ModelesVillage"]
	local dossier = chemin(enfant(Workspace, "Carte", "Folder"), reglages.dossier)
	local PLAT, RACCORD = reglages.plat or 3, reglages.raccord or 18 -- studs autour de l'emprise
	local rapport = {}

	-- 1. Lecture des poses.
	local lots = {}
	for ligne in string.gmatch(reglages.poses, "[^\n]+") do
		local nom, x, z, lacet, reste =
			string.match(ligne, "^%s*(%S+)%s+(%S+)%s+(%S+)%s+(%S+)(.*)$")
		if nom then
			local l = { nom = nom, x = tonumber(x), z = tonumber(z) }
			for cle, valeur in string.gmatch(reste, "(%w+)=(%S+)") do
				l[cle] = valeur
			end
			local modele = bib:FindFirstChild(nom)
			assert(modele, nom .. " absent de la bibliothèque")
			l.modele, l.cle = modele, l.cle or string.format("%s_%d_%d", nom, l.x, l.z)
			l.cadre = CFrame.new(l.x, 0, l.z) * CFrame.Angles(0, math.rad(tonumber(lacet)), 0)
			local a, b, c, d = math.huge, -math.huge, math.huge, -math.huge
			for _, p in modele.Visuel:GetChildren() do
				local q, t = p.Position, p.Size / 2
				a, b = math.min(a, q.X - t.X), math.max(b, q.X + t.X)
				c, d = math.min(c, q.Z - t.Z), math.max(d, q.Z + t.Z)
			end
			l.a, l.b, l.c, l.d = a + DEBORD, b - DEBORD, c + DEBORD, d - DEBORD
			local h = {}
			for i = 0, 4 do
				for j = 0, 4 do
					local p = l.cadre
						* Vector3.new(l.a + (l.b - l.a) * i / 4, 0, l.c + (l.d - l.c) * j / 4)
					table.insert(h, (sol(p.X, p.Z)))
				end
			end
			table.sort(h)
			l.y, l.denivele = tonumber(l.y) or h[13], h[25] - h[1]
			table.insert(lots, l)
		end
	end
	local function ecart(l, x, z) -- distance d'un point à l'emprise
		local p = l.cadre:PointToObjectSpace(Vector3.new(x, 0, z))
		local dx, dz = math.max(l.a - p.X, 0, p.X - l.b), math.max(l.c - p.Z, 0, p.Z - l.d)
		return math.sqrt(dx * dx + dz * dz)
	end

	-- 2. Arbres gênants, gardés de côté. `couloirs` : { demi-largeur, x, z, x, z, ... }
	local deplaces = 0
	if reglages.arbres then
		local cote = enfant(ServerStorage, "ArbresDeplaces", "Folder")
		for _, m in reglages.arbres:GetChildren() do
			local p, gene = m:GetPivot().Position, false
			for _, l in lots do
				gene = gene or ecart(l, p.X, p.Z) < (reglages.margeArbre or 10)
			end
			for _, c in reglages.couloirs or {} do
				for i = 2, #c - 3, 2 do
					local dx, dz = c[i + 2] - c[i], c[i + 3] - c[i + 1]
					local t = math.clamp(
						((p.X - c[i]) * dx + (p.Z - c[i + 1]) * dz) / (dx * dx + dz * dz),
						0,
						1
					)
					gene = gene
						or (p.X - c[i] - dx * t) ^ 2 + (p.Z - c[i + 1] - dz * t) ^ 2 < c[1] ^ 2
				end
			end
			if gene then
				m.Parent = cote
				deplaces += 1
			end
		end
	end

	-- 3. Sol. Chaque colonne garde la matière de sa surface : les sols peints (SolidMaterialIndex) restent.
	local assis = {}
	for _, l in lots do
		if l.sol ~= "garder" then
			table.insert(assis, l)
		end
	end
	local morceaux = {}
	for _, l in assis do -- morceaux de grille touchés, chacun une seule fois
		local r = math.max(-l.a, l.b, -l.c, l.d) * 1.42
			+ PLAT
			+ (tonumber(l.raccord) or RACCORD)
			+ VOXEL
		local cote = MORCEAU * VOXEL
		for cx = math.floor((l.x - r) / cote), math.floor((l.x + r) / cote) do
			for cz = math.floor((l.z - r) / cote), math.floor((l.z + r) / cote) do
				morceaux[cx * 10000 + cz] = { cx * cote, cz * cote }
			end
		end
	end
	local prets = {} -- toutes les hauteurs sont relevées avant la première écriture
	for _, coin in morceaux do
		local cx, cz = coin[1], coin[2]
		local cibles, herbe, mini, maxi, change = {}, {}, math.huge, -math.huge, false
		for a = 1, MORCEAU do
			cibles[a], herbe[a] = {}, {}
			for b = 1, MORCEAU do
				local x, z = cx + (a - 0.5) * VOXEL, cz + (b - 0.5) * VOXEL
				local fort, somme, poids = 0, 0, 0
				for _, l in assis do
					local t = 1
						- math.clamp(
							(ecart(l, x, z) - PLAT) / (tonumber(l.raccord) or RACCORD),
							0,
							1
						)
					if t > 0 then
						t = t * t * (3 - 2 * t)
						fort = math.max(fort, t)
						local p = if t >= 1 then 1000 else t -- sous un bâtiment, lui seul décide
						somme += p * l.y
						poids += p
					end
				end
				if fort > 0 then
					local h, matiere = sol(x, z)
					local n = h + (somme / poids - h) * fort
					cibles[a][b], change = n, true
					herbe[a][b] = poids >= 1000 and HERBES[matiere] or false
					mini, maxi = math.min(mini, n, h), math.max(maxi, n, h)
				end
			end
		end
		if change then
			table.insert(prets, { cx, cz, cibles, herbe, mini, maxi })
		end
	end
	for _, m in prets do
		local cx, cz, cibles, herbe = m[1], m[2], m[3], m[4]
		local y0 = math.floor(m[5] / VOXEL) - SOUS
		local haut = math.ceil(m[6] / VOXEL) + SUR - y0
		local zone = Region3.new(
			Vector3.new(cx, y0 * VOXEL, cz),
			Vector3.new(cx + MORCEAU * VOXEL, (y0 + haut) * VOXEL, cz + MORCEAU * VOXEL)
		)
		local lu = Terrain:ReadVoxelChannels(
			zone,
			VOXEL,
			{ "SolidMaterialIndex", "SolidOccupancy", "LiquidOccupancy" }
		)
		local matieres, pleins = lu.SolidMaterialIndex, lu.SolidOccupancy
		for a = 1, MORCEAU do
			for b = 1, MORCEAU do
				local n = cibles[a][b]
				if n then
					local dessus = nil -- matière de la surface actuelle
					for y = haut, 1, -1 do
						if pleins[a][y][b] > 0.05 then
							dessus = matieres[a][y][b]
							break
						end
					end
					-- L'herbe animée ne pousse que sur l'herbe : sous un bâtiment, elle percerait le plancher.
					if herbe[a][b] and reglages.solDessous then
						dessus = reglages.solDessous
					end
					for y = 1, haut do
						local plein =
							math.clamp(0.5 + (n - LIFT - (y0 + y - 0.5) * VOXEL) / VOXEL, 0, 1)
						if plein > 0.004 then
							if pleins[a][y][b] <= 0.05 or n - (y0 + y) * VOXEL < 3 * VOXEL then
								matieres[a][y][b] = dessus or matieres[a][y][b]
							end
							pleins[a][y][b] = plein
						else
							matieres[a][y][b], pleins[a][y][b] = 1, 0
						end
					end
				end
			end
		end
		Terrain:WriteVoxelChannels(zone, VOXEL, {
			SolidMaterialIndex = matieres,
			SolidOccupancy = pleins,
			LiquidOccupancy = lu.LiquidOccupancy,
		})
		task.wait()
	end

	-- 4. Bâtiments.
	local function vantaux(parent, portes)
		for _, d in portes:GetChildren() do
			local v = bib:FindFirstChild(d:GetAttribute("Vantail"))
			if not v then
				table.insert(rapport, "vantail absent : " .. d:GetAttribute("Vantail"))
				continue
			end
			local p = v:Clone()
			p.Name = "Porte_" .. d.Name
			local ferme = CFrame.new(d:GetAttribute("Pivot"))
				* CFrame.Angles(0, math.rad(d:GetAttribute("Lacet")), 0)
			local ouvrable = d:GetAttribute("Ouvrable")
			local ouverte = ouvrable and reglages.portes ~= "fermees"
			for cle in p:GetAttributes() do
				p:SetAttribute(cle, nil)
			end
			p:SetAttribute("Ouvrable", ouvrable)
			p:SetAttribute("Ouverte", ouverte)
			p:SetAttribute("AngleOuvert", d:GetAttribute("Ouvert"))
			for _, nom in { "Points", "Portes" } do
				if p:FindFirstChild(nom) then
					p[nom]:Destroy()
				end
			end
			p:PivotTo(
				ferme
					* CFrame.Angles(0, if ouverte then math.rad(d:GetAttribute("Ouvert")) else 0, 0)
			)
			CollectionService:AddTag(p, "PorteCarte")
			p.Parent = parent
		end
		portes:Destroy()
	end
	-- Ailes, rouages : posés au pivot donné, étiquette PieceMobile (Axe local, ToursMinute) pour le code qui les tourne.
	local function mobiles(parent)
		for _, texte in string.split(parent:GetAttribute("Mobiles") or "", " ") do
			local nom, ou, axe, tours, angle =
				string.match(texte, "^([%w_]+):([^:]+):(%u):([^:]+):([^:]+)$")
			local source = nom and bib:FindFirstChild(nom)
			if source then
				local i = source:Clone()
				for cle in i:GetAttributes() do
					i:SetAttribute(cle, nil)
				end
				if i:FindFirstChild("Portes") then
					i.Portes:Destroy()
				end
				i:SetAttribute("Axe", axe)
				i:SetAttribute("ToursMinute", tonumber(tours))
				local tour = CFrame.fromAxisAngle(
					Vector3.FromAxis(Enum.Axis[axe]),
					math.rad(tonumber(angle))
				)
				i:PivotTo(CFrame.new(nombres(ou)) * tour)
				CollectionService:AddTag(i, "PieceMobile")
				i.Parent = parent
			elseif nom then
				table.insert(rapport, "pièce mobile absente : " .. nom)
			end
		end
	end
	for _, l in lots do
		local vieux = dossier:FindFirstChild(l.cle)
		if vieux then
			if vieux:GetAttribute("Outil") == 2 then
				vieux:Destroy()
			else
				vieux.Parent = enfant(ServerStorage, "Anciens_batiments", "Folder")
			end
		end
		local m = l.modele:Clone()
		m.Name = l.cle
		m:SetAttribute("Outil", 2)
		m:SetAttribute("Modele", l.nom)
		for role, cle in { Wall = "mur", Roof = "toit" } do
			local p = l[cle] and m.Visuel:FindFirstChild(role)
			if p then
				p.Color = Color3.fromRGB(nombres(l[cle]))
			end
		end
		local dedans = string.split(m:GetAttribute("Interieurs") or "", ",")
		if l.avec then
			table.insert(dedans, l.avec)
		end
		vantaux(m, m.Portes)
		mobiles(m)
		for _, texte in dedans do
			local nom, ou = string.match(texte, "^([%w_]+)@?(.*)$")
			local source = nom and bib:FindFirstChild(nom)
			if source then
				local i = source:Clone()
				vantaux(i, i.Portes)
				mobiles(i)
				if ou ~= "" then
					i:PivotTo(CFrame.new(nombres(ou)))
				else
					CollectionService:AddTag(i, "InterieurCarte")
				end
				-- Toutes les attaches d'un bâtiment sont réunies dans son « Points ».
				local points = i:FindFirstChild("Points")
				if points and m:FindFirstChild("Points") then
					for _, a in points:GetChildren() do
						local la = m.Points.CFrame:ToObjectSpace(a.WorldCFrame)
						a.Parent = m.Points
						a.CFrame = la
					end
					points:Destroy()
				elseif points then
					points.Parent = m
				end
				i.Parent = m
			elseif nom then
				table.insert(rapport, "intérieur absent : " .. nom)
			end
		end
		m.WorldPivot = CFrame.identity
		m:PivotTo(CFrame.new(0, l.y - (m:GetAttribute("Sol") or 0), 0) * l.cadre)
		m.Parent = dossier
		table.insert(rapport, string.format("%s y=%.1f (dénivelé %.1f)", l.cle, l.y, l.denivele))
		task.wait()
	end
	return string.format("%d arbres rangés, %d morceaux de sol ; ", deplaces, #prets)
		.. table.concat(rapport, " ; ")
end
