--!nocheck
-- Bibliothèque d'immeubles : ServerStorage.ModelesAureval.<id> (Model, pivot au sol au centre de l'emprise, façade -Z).
-- En Edit, sous verrou. Relançable : reprend où il s'est arrêté ; rend « 150/150 » quand tout est fait.
-- Lots : tools/carte/villes/aureval_envois.json. Couleurs par sommet : la pièce reste blanche (docs/brief_villes.md).
-- Murs et toits : collision calculée sur les faces (portes fermées dans le modèle, arcades ouvertes). Vitres : aucune.
local LOTS = { 95760686708426, 139150616927165, 112918958763326, 97470371002591, 90589343858407 }
local TOTAL = 150
return function(secondes)
	local AS, IS, SS =
		game:GetService("AssetService"),
		game:GetService("InsertService"),
		game:GetService("ServerStorage")
	local debut, notes = os.clock(), {}
	local bib = SS:FindFirstChild("ModelesAureval") or Instance.new("Folder")
	bib.Name, bib.Parent = "ModelesAureval", SS
	for _, numero in LOTS do
		if (bib:GetAttribute("Lot" .. numero) or false) == true then
			continue
		end
		local ok, lot = pcall(IS.LoadAsset, IS, numero)
		if not ok then
			table.insert(notes, tostring(lot))
			continue
		end
		local complet = true
		for _, source in lot:GetChildren()[1]:GetChildren() do
			local id = source.Name
			if not string.match(id, "^ville_%d+$") or bib:FindFirstChild(id) then
				continue
			end
			if os.clock() - debut > secondes then
				complet = false
				break
			end
			local modele, rate = Instance.new("Model"), false
			modele.Name = id
			for _, p in source:GetDescendants() do
				if not p:IsA("MeshPart") then
					continue
				end
				local role = string.match(p.Name, "_(%a+)%d*$")
				local vitre = role == "Vitres"
				local fait, q = pcall(AS.CreateMeshPartAsync, AS, p.MeshContent, {
					CollisionFidelity = if vitre
						then Enum.CollisionFidelity.Box
						else Enum.CollisionFidelity.PreciseConvexDecomposition,
					RenderFidelity = Enum.RenderFidelity.Automatic,
				})
				if not fait then
					table.insert(notes, id .. "." .. role .. " " .. tostring(q))
					rate = true
					break
				end
				q.Name, q.Size, q.CFrame = role, p.Size, p.CFrame
				q.Color, q.Material = Color3.new(1, 1, 1), Enum.Material.SmoothPlastic
				q.DoubleSided = true -- ferme les filets de 0,4 stud des encadrements
				q.Anchored, q.CanTouch, q.CanCollide, q.CanQuery, q.CastShadow =
					true, false, not vitre, not vitre, not vitre
				q.Parent = modele
			end
			source.Name = id .. "_fait"
			if not rate then
				modele.Parent = bib
			end
		end
		lot:Destroy()
		if complet and #notes == 0 then
			bib:SetAttribute("Lot" .. numero, true)
		end
		if not complet then
			break
		end
	end
	return string.format(
		"%d/%d en %d s ; %s",
		#bib:GetChildren(),
		TOTAL,
		os.clock() - debut,
		table.concat(notes, " | ")
	)
end
