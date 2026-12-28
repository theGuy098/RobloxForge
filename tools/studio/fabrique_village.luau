--!nocheck
-- Bibliothèque de bâtiments : assemble un lot (tools/carte/lots_village.py) et ses GLB déjà en ligne en modèles prêts à
-- poser. Module ServerStorage._Outils_carte.Fabrique ; en Edit, sous verrou. Mode d'emploi : tools/studio/LISEZMOI_POSE.md.
--   require(game.ServerStorage._Outils_carte.Fabrique:Clone())(numéro du lot, { secondes = 100, bib = "ModelesVillage" })
-- Sans numéro (liaison coupée) : numéro = nom du lot, `lot` = le lot lu sur le disque, `brut` = ses maillages passés par
-- l'importateur 3D de Studio. Ces deux objets sont laissés intacts.
-- Relançable : un modèle au même contenu (attribut Empreinte) est gardé, un ancien est rangé dans
-- ServerStorage.Anciens_<bib>. Résultat, pivot à l'origine et façade vers +Z :
--   ServerStorage.<bib>.<nom> { Visuel (maillages), Collisions (boîtes), Points (attaches), Portes (réglages) }
local AssetService, InsertService =
	game:GetService("AssetService"), game:GetService("InsertService")
local MaterialService, ServerStorage =
	game:GetService("MaterialService"), game:GetService("ServerStorage")
local SANS_OMBRE = { Glow = true, Glass = true, Fleur = true, Papier = true, Cire = true }
local VERRE, VERRE_FONDU = "Glass", 0.35
local ECART_TAILLE = 0.03 -- part tolérée entre la taille reçue et celle du fichier

local function enfant(parent, nom, classe)
	local e = parent:FindFirstChild(nom) or Instance.new(classe)
	e.Name, e.Parent = nom, parent
	return e
end

return function(numero, reglages)
	reglages = reglages or {}
	local nomBib = reglages.bib or "ModelesVillage"
	local bib = enfant(ServerStorage, nomBib, "Folder")
	local debut, notes, faits, restent = os.clock(), {}, 0, 0
	local source = if reglages.lot then nil else InsertService:LoadAsset(numero)
	local lot = if source then source:FindFirstChild("Lot", true) else reglages.lot:Clone()
	local charges = {} -- un même envoi peut contenir les maillages de plusieurs modèles (« modèle__pièce »)
	for _, fiche in lot:GetChildren() do
		local ancien = bib:FindFirstChild(fiche.Name)
		if
			ancien
			and ancien:GetAttribute("Empreinte") == fiche:GetAttribute("Empreinte")
			and ancien:GetAttribute("Lot") == numero
		then
			faits += 1
			continue
		end
		if os.clock() - debut > (reglages.secondes or 100) then
			restent += 1
			continue
		end
		local num, ok = tonumber(fiche:GetAttribute("Numero")), true
		local brut = reglages.brut or charges[num]
		if not brut then
			ok, brut = pcall(InsertService.LoadAsset, InsertService, num)
			charges[num] = ok and brut or nil
		end
		if not ok then
			table.insert(notes, fiche.Name .. " : " .. tostring(brut))
			continue
		end
		local m, visuel, rate = Instance.new("Model"), Instance.new("Model"), false
		m.Name, visuel.Name = fiche.Name, "Visuel"
		for cle, valeur in fiche:GetAttributes() do
			m:SetAttribute(cle, valeur)
		end
		m:SetAttribute("Lot", numero)
		-- L'import tourne les maillages d'un demi-tour : mesuré sur les centres, puis corrigé.
		local recus, accord = {}, 0
		for _, p in brut:GetDescendants() do
			local a, b = string.match(p.Name, "^(.-)__(.+)$")
			local role = p:IsA("MeshPart") and (b or p.Name)
			if role and a and a ~= fiche.Name then
				continue -- pièce d'un autre modèle du même envoi
			end
			local d = role and fiche.Pieces:FindFirstChild(role)
			if d then
				local c = d:GetAttribute("Centre")
				accord += p.Position.X * c.X + p.Position.Z * c.Z
				recus[role] = p
			elseif role then
				table.insert(notes, fiche.Name .. " : pièce inattendue " .. role)
			end
		end
		local tour = CFrame.Angles(0, if accord > 0 then 0 else math.pi, 0)
		for _, d in fiche.Pieces:GetChildren() do
			local p = recus[d.Name]
			if not p then
				table.insert(notes, fiche.Name .. " : pièce manquante " .. d.Name)
				rate = true
				continue
			end
			local maillage = d:GetAttribute("Solidite") == "maillage"
			local bon, q = pcall(AssetService.CreateMeshPartAsync, AssetService, p.MeshContent, {
				CollisionFidelity = if maillage
					then Enum.CollisionFidelity.PreciseConvexDecomposition
					else Enum.CollisionFidelity.Box,
				RenderFidelity = Enum.RenderFidelity.Automatic,
			})
			if not bon then
				table.insert(notes, fiche.Name .. "." .. d.Name .. " : " .. tostring(q))
				rate = true
				continue
			end
			local taille = d:GetAttribute("Taille")
			if (p.Size - taille).Magnitude > ECART_TAILLE * taille.Magnitude then
				table.insert(
					notes,
					string.format("%s.%s : taille %s", fiche.Name, d.Name, tostring(p.Size))
				)
			end
			q.Name, q.Size, q.CFrame = d.Name, taille, CFrame.new(d:GetAttribute("Centre")) * tour
			q.Color, q.Material =
				d:GetAttribute("Couleur"), Enum.Material[d:GetAttribute("Matiere")]
			local variante = d:GetAttribute("Variante")
			if variante ~= "" then
				local v = MaterialService:FindFirstChild(variante)
				if v then
					q.Material = v.BaseMaterial -- sinon Roblox ignore la variante
				else
					table.insert(notes, "variante absente " .. variante)
				end
				q.MaterialVariant = variante
			end
			q.Transparency = if d.Name == VERRE then VERRE_FONDU else 0
			local fondu = d:GetAttribute("Transparence")
			if fondu and fondu >= 0 then
				q.Transparency = fondu
			end
			q.DoubleSided, q.CastShadow = d:GetAttribute("Double"), not SANS_OMBRE[d.Name]
			q.Anchored, q.CanCollide, q.CanTouch, q.CanQuery = true, maillage, false, maillage
			q:SetAttribute("Solidite", d:GetAttribute("Solidite"))
			q.Parent = visuel
		end
		if rate then
			m:Destroy()
			continue
		end
		visuel.WorldPivot = CFrame.identity
		if m:GetAttribute("Genre") == "batiment" then
			visuel.LevelOfDetail = Enum.ModelLevelOfDetail.SLIM
		end
		visuel.Parent = m
		for _, nom in { "Collisions", "Points", "Portes" } do
			local partie = fiche:FindFirstChild(nom)
			if partie then
				if partie:IsA("Model") then
					partie.WorldPivot = CFrame.identity
				end
				partie.Parent = m
			end
		end
		m.WorldPivot = CFrame.identity
		if ancien then
			ancien.Parent = enfant(ServerStorage, "Anciens_" .. nomBib, "Folder")
		end
		m.Parent = bib
		faits += 1
		task.wait()
	end
	(source or lot):Destroy()
	for _, brut in charges do
		brut:Destroy()
	end
	return string.format(
		"%d prêts, %d restent, %d s. %s",
		faits,
		restent,
		os.clock() - debut,
		table.concat(notes, " | ")
	)
end
