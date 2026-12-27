--!nocheck
-- Contrôle : tout ce qu'un joueur voit est solide, et rien d'invisible ne l'arrête. Lecture seule, à passer en Edit,
-- sous verrou, sur chaque modèle posé. Module ServerStorage._Outils_carte.Verif :
--   require(game.ServerStorage._Outils_carte.Verif:Clone())({ workspace.Carte.ValDAube.Colosse, ... }, secondes)
--
-- 1. Pièces traversables : des points pris sur les vraies faces visibles (EditableMesh). Depuis RECUL studs devant la
--    face, un rayon doit toucher une collision au plus TOLERANCE studs derrière elle.
-- 2. Murs invisibles : des rayons lancés vers le modèle, à hauteur de joueur et d'en haut. Tout point touché doit être
--    à TOLERANCE_MUR studs au plus d'une face visible ou du terrain.
-- 3. Portes : un joueur (3 studs de large, 5 de haut) passe dans chaque embrasure dont le vantail est ouvert.
-- Résultat : une ligne par pièce fautive (part de l'échantillon, pire exemple). « 0 pièce traversable » = accepté.
local RECUL, TOLERANCE, TOLERANCE_MUR = 1.5, 1, 1.5 -- studs
local POINTS = 400 -- par pièce
local PART_MAX = 0.02 -- part de points fautifs acceptée : arêtes vives et recoins plus fins qu'un pied
local PAS_MUR = 4 -- studs entre deux rayons
local HAUTEURS = { 1.5, 4, 8 } -- studs au-dessus du sol : jambes, tête, saut
-- Matières qu'on traverse exprès : feuillage, herbe, fleurs, flammes, tissus fins, papier.
local LIBRES = {
	Foliage = true,
	Foliage_A = true,
	Foliage_B = true,
	FoliageB = true,
	Feuilles_ombre = true,
	Feuilles_milieu = true,
	Feuilles_lumiere = true,
	Fleur = true,
	Fleurs = true,
	Fruits = true,
	Glow = true,
	Cloth = true,
	AccentB = true,
	Papier = true,
	Cire = true,
	MossFeuille = true,
	Fanes_feuille = true,
}

local AssetService, Workspace = game:GetService("AssetService"), game:GetService("Workspace")
return function(MODELES, secondes)
	local debut = os.clock()
	local rapport, fautives = {}, 0
	local alea = Random.new(7) -- mêmes points à chaque passage
	local function roleDe(nom)
		return string.match(nom, "__(.+)$") or nom
	end
	local function solides(liste)
		local p = RaycastParams.new()
		p.FilterType = Enum.RaycastFilterType.Include
		p.FilterDescendantsInstances = liste
		p.RespectCanCollide = true
		p.IgnoreWater = true
		return p
	end
	local proche = OverlapParams.new()
	proche.FilterType = Enum.RaycastFilterType.Include
	proche.RespectCanCollide = true
	local bille = Instance.new("Part") -- sonde : le point est-il déjà dans la matière ?
	bille.Shape, bille.Size = Enum.PartType.Ball, Vector3.one * 0.6
	bille.Anchored, bille.CanCollide, bille.CanQuery, bille.Transparency = true, false, false, 1

	for _, modele in MODELES do
		if os.clock() - debut > (secondes or 200) then
			table.insert(rapport, "PAS EU LE TEMPS : " .. modele.Name)
			continue
		end
		local avec, terrain = solides({ modele, Workspace.Terrain }), solides({ Workspace.Terrain })
		proche.FilterDescendantsInstances = { modele }
		bille.Parent = Workspace
		local visibles, total, mauvais = {}, 0, 0
		for _, p in modele:GetDescendants() do
			if not p:IsA("MeshPart") or p.Transparency >= 1 then
				continue
			end
			local ok, m = pcall(AssetService.CreateEditableMeshAsync, AssetService, p.MeshContent)
			if not ok then
				table.insert(rapport, "illisible : " .. p:GetFullName() .. " " .. tostring(m))
				continue
			end
			local taille = m:GetSize()
			local echelle = p.Size
				/ Vector3.new(
					math.max(taille.X, 1e-3),
					math.max(taille.Y, 1e-3),
					math.max(taille.Z, 1e-3)
				)
			table.insert(visibles, { piece = p, maille = m, echelle = echelle })
			if LIBRES[roleDe(p.Name)] then
				continue
			end
			-- Tirage au prorata de la surface.
			local faces, cumul, somme = {}, {}, 0
			for _, f in m:GetFaces() do
				local v = m:GetFaceVertices(f)
				local a, b, c =
					m:GetPosition(v[1]) * echelle,
					m:GetPosition(v[2]) * echelle,
					m:GetPosition(v[3]) * echelle
				local n = (b - a):Cross(c - a)
				if n.Magnitude > 1e-4 then
					somme += n.Magnitude
					table.insert(faces, { a, b, c, n.Unit })
					table.insert(cumul, somme)
				end
			end
			local vus, percees, exemple = 0, 0, nil
			for _ = 1, POINTS do
				local cible, bas, haut = alea:NextNumber(0, somme), 1, #cumul
				while bas < haut do
					local mi = (bas + haut) // 2
					if cumul[mi] < cible then
						bas = mi + 1
					else
						haut = mi
					end
				end
				local f = faces[bas]
				local u, w = alea:NextNumber(), alea:NextNumber()
				if u + w > 1 then
					u, w = 1 - u, 1 - w
				end
				local ici = p.CFrame:PointToWorldSpace(f[1] + (f[2] - f[1]) * u + (f[3] - f[1]) * w)
				local n = p.CFrame:VectorToWorldSpace(f[4])
				local sol =
					Workspace:Raycast(ici + Vector3.yAxis * 400, Vector3.yAxis * -900, terrain)
				if sol and sol.Position.Y > ici.Y + 0.2 then
					continue -- enterré : personne ne le voit
				end
				vus += 1
				if not Workspace:Raycast(ici + n * RECUL, -n * (RECUL + TOLERANCE), avec) then
					-- Le départ du rayon était peut-être déjà dans une autre pièce solide.
					bille.Position = ici
					if #Workspace:GetPartsInPart(bille, proche) == 0 then
						percees += 1
						exemple = exemple or ici
					end
				end
			end
			total += 1
			if vus > 0 and percees / vus > PART_MAX then
				mauvais += 1
				table.insert(
					rapport,
					string.format(
						"TRAVERSABLE %s.%s : %.0f %% de %d points, ex. (%.0f, %.0f, %.0f)",
						p.Parent.Name,
						p.Name,
						100 * percees / vus,
						vus,
						exemple.X,
						exemple.Y,
						exemple.Z
					)
				)
			end
			task.wait()
		end

		-- Murs invisibles.
		local function ecart(point)
			local mieux = math.huge
			for _, v in visibles do
				local l = v.piece.CFrame:PointToObjectSpace(point)
				local h = v.piece.Size / 2 + Vector3.one * 4
				if math.abs(l.X) < h.X and math.abs(l.Y) < h.Y and math.abs(l.Z) < h.Z then
					local _, q = v.maille:FindClosestPointOnSurface(l / v.echelle)
					if q then
						mieux = math.min(mieux, (q * v.echelle - l).Magnitude)
					end
				end
			end
			return mieux
		end
		local cadre, taille = modele:GetBoundingBox()
		local demi, murs, rayons, noms = taille / 2, 0, 0, {}
		local function tester(depart, direction)
			local r = Workspace:Raycast(depart, direction, avec)
			rayons += 1
			if r and r.Instance ~= Workspace.Terrain then
				local e = ecart(r.Position)
				if e > TOLERANCE_MUR then
					murs += 1
					local cle = r.Instance.Parent.Name .. "." .. r.Instance.Name
					local n = noms[cle] or { 0, 0, r.Position }
					noms[cle] = { n[1] + 1, math.max(n[2], if e == math.huge then 99 else e), n[3] }
				end
			end
			if rayons % 400 == 0 then
				task.wait()
			end
		end
		for x = -demi.X, demi.X, PAS_MUR do
			for z = -demi.Z, demi.Z, PAS_MUR do
				tester(cadre * Vector3.new(x, demi.Y + 5, z), Vector3.yAxis * -(taille.Y + 10))
			end
		end
		for _, h in HAUTEURS do
			for a = 0, 1, 1 do -- deux axes, dans les deux sens
				local long, large =
					if a == 0 then demi.X else demi.Z, if a == 0 then demi.Z else demi.X
				for t = -large, large, PAS_MUR do
					for _, sens in { -1, 1 } do
						local l = if a == 0
							then Vector3.new(sens * (long + 5), 0, t)
							else Vector3.new(t, 0, sens * (long + 5))
						local d = if a == 0
							then Vector3.new(-sens, 0, 0)
							else Vector3.new(0, 0, -sens)
						local depart = cadre * l
						local sol = Workspace:Raycast(
							Vector3.new(depart.X, 1500, depart.Z),
							Vector3.yAxis * -3000,
							terrain
						)
						if sol then
							tester(
								sol.Position + Vector3.yAxis * h,
								cadre:VectorToWorldSpace(d) * (2 * long + 10)
							)
						end
					end
				end
			end
		end
		for cle, n in noms do
			table.insert(
				rapport,
				string.format(
					"MUR INVISIBLE %s : %d rayons, jusqu'à %.1f studs, ex. (%.0f, %.0f, %.0f)",
					cle,
					n[1],
					n[2],
					n[3].X,
					n[3].Y,
					n[3].Z
				)
			)
		end
		for _, v in visibles do
			v.maille:Destroy()
		end
		for _, porte in modele:GetDescendants() do
			if porte:IsA("Model") and porte:GetAttribute("Ouverte") then
				local boite = porte:FindFirstChildWhichIsA("BasePart", true)
				local ferme = porte:GetPivot()
					* CFrame.Angles(0, -math.rad(porte:GetAttribute("AngleOuvert")), 0)
				local large = porte:GetExtentsSize()
				large = math.max(large.X, large.Z)
				-- Côté du battant : le centre de sa boîte, vu depuis les gonds.
				local cote = math.sign(porte:GetPivot():PointToObjectSpace(boite.Position).X)
				local bouche = 0
				for _, x in { 0.3, 0.5, 0.7 } do
					for _, y in { 1, 3, 5 } do
						for _, sens in { -1, 1 } do
							local d = ferme * Vector3.new(cote * large * x, y, 4 * sens)
							if
								Workspace:Raycast(
									d,
									ferme:VectorToWorldSpace(Vector3.zAxis * -8 * sens),
									avec
								)
							then
								bouche += 1
								break
							end
						end
					end
				end
				table.insert(rapport, porte.Name .. " : " .. bouche .. " passages sur 9 bouchés")
			end
		end
		bille.Parent = nil
		fautives += mauvais
		table.insert(
			rapport,
			string.format(
				"%s : %d pièces contrôlées, %d traversables ; %d rayons, %d sur du vide",
				modele.Name,
				total,
				mauvais,
				rayons,
				murs
			)
		)
	end
	bille:Destroy()
	table.insert(rapport, if fautives == 0 then "ACCEPTÉ : 0 pièce traversable" else "REFUSÉ")
	return table.concat(rapport, "\n")
end
