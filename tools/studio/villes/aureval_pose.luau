--!nocheck
-- Pose bâtiments et mobilier d'un quartier d'Auréval d'après le lot. Module rangé dans le lot. Rejouable, sans doublon.
-- require(lot.Pose:Clone())(lot, { quoi = "batiments" | "mobilier" | "arbres" | "retirer" })
-- Un îlot = un modèle : Bati (murs, toits) et Vitres (à part : l'éclairage de nuit les change). Maillages partagés.
local GRILLE = 48 -- studs entre deux immeubles dans les lots importés
local LOT = 60 -- objets entre deux pauses

return function(lot, options)
	local SS, CS = game:GetService("ServerStorage"), game:GetService("CollectionService")
	local bib, meubles = SS.ModelesAureval, SS:FindFirstChild("MobilierAureval")
	local carte = workspace.Carte
	local ville = carte:FindFirstChild("Aureval") or Instance.new("Folder")
	ville.Name, ville.Parent = "Aureval", carte
	local nom = lot:GetAttribute("Lieu")
	local quartier = ville:FindFirstChild(nom) or Instance.new("Folder")
	quartier.Name, quartier.Parent = nom, ville
	quartier:SetAttribute("Empreinte", lot:GetAttribute("Empreinte"))
	local n = 0
	local function souffle()
		n += 1
		if n % LOT == 0 then
			task.wait()
		end
	end
	local function neuf(cle)
		local ancien = quartier:FindFirstChild(cle)
		if ancien then
			ancien:Destroy()
		end
		local d = Instance.new("Folder")
		d.Name = cle
		return d
	end
	if options.quoi == "retirer" then
		quartier:Destroy()
		return nom .. " retiré"
	end

	if options.quoi == "batiments" then
		local absents, parIlot, ordre = {}, {}, {}
		for modele, x, y, z, yaw, ilot in
			string.gmatch(
				lot.Batiments.Value,
				"([%w_]+) ([%-%d%.]+) ([%-%d%.]+) ([%-%d%.]+) ([%-%d%.]+) (%d+)"
			)
		do
			local source = bib:FindFirstChild(modele)
			if source == nil then
				absents[modele] = true
				continue
			end
			local groupe = parIlot[ilot]
			if groupe == nil then
				groupe = Instance.new("Model")
				groupe.Name = "Ilot_" .. ilot
				for _, cle in { "Bati", "Vitres" } do
					local s = Instance.new("Model")
					s.Name, s.Parent = cle, groupe
				end
				parIlot[ilot] = groupe
				table.insert(ordre, groupe)
			end
			local p = source.Murs.Position
			local origine =
				Vector3.new(math.round(p.X / GRILLE) * GRILLE, 0, math.round(p.Z / GRILLE) * GRILLE)
			local cadre = CFrame.new(tonumber(x), tonumber(y), tonumber(z))
				* CFrame.Angles(0, tonumber(yaw), 0)
			for _, piece in source:GetChildren() do
				local c = piece:Clone()
				c.CFrame = cadre * (piece.CFrame - origine)
				c:SetAttribute("Modele", modele)
				c.Parent = if piece.Name == "Vitres" then groupe.Vitres else groupe.Bati
			end
			souffle()
		end
		local dossier = neuf("Batiments")
		dossier.Parent = quartier
		for _, g in ordre do
			g.Bati.LevelOfDetail = Enum.ModelLevelOfDetail.SLIM
			g.Vitres.LevelOfDetail = Enum.ModelLevelOfDetail.SLIM
			CS:AddTag(g, "VilleIlot")
			g.Parent = dossier
			task.wait()
		end
		local liste = {}
		for m in absents do
			table.insert(liste, m)
		end
		return string.format(
			"%s : %d bâtiments, %d îlots ; absents : %s",
			nom,
			n,
			#ordre,
			table.concat(liste, " ")
		)
	end

	if options.quoi == "mobilier" then
		if meubles == nil then
			return "REFUSÉ : ServerStorage.MobilierAureval absent"
		end
		local dossier, absents = neuf("Mobilier"), {}
		dossier.Parent = quartier
		for modele, x, y, z, yaw in
			string.gmatch(
				lot.Mobilier.Value,
				"([%w_]+) ([%-%d%.]+) ([%-%d%.]+) ([%-%d%.]+) ([%-%d%.]+)"
			)
		do
			local source = meubles:FindFirstChild(modele)
			if source then
				local c = source:Clone()
				c:PivotTo(
					CFrame.new(tonumber(x), tonumber(y), tonumber(z))
						* CFrame.Angles(0, math.rad(tonumber(yaw)), 0)
				)
				c.LevelOfDetail = Enum.ModelLevelOfDetail.SLIM
				c.Parent = dossier
			else
				absents[modele] = true
			end
			souffle()
		end
		local liste = {}
		for m in absents do
			table.insert(liste, m)
		end
		return string.format("%s : %d meubles ; absents : %s", nom, n, table.concat(liste, " "))
	end
	return "quoi ?"
end
