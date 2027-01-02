-- Range les versions lointaines dans ReplicatedStorage.ModelesLointains.lod1 et lod2 (client : VilleLodController).
-- À coller dans la barre de commande, en Edit, après avoir importé un lot : le .glb (importateur 3D) et le .rbxm
-- (art/export/envoi/loin/, mode d'emploi : docs/reprise/branchement/villes_lointaines.md).
-- Relançable. Rien d'autre n'est écrasé : un modèle qui n'a pas été rangé par ce script reste tel quel.
-- ANNULER = true retire tout ce que ce script a rangé et remet les anciennes versions.
local ANNULER = false
local SECONDES = 90

local AssetService = game:GetService("AssetService")
local MaterialService = game:GetService("MaterialService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local depart = os.clock()
local MARQUE = "RangeParOutil" -- attribut posé sur tout ce que ce script crée

local function enfant(parent, nom)
	local e = parent:FindFirstChild(nom)
	if not e then
		e = Instance.new("Folder")
		e.Name = nom
		e:SetAttribute(MARQUE, true)
		e.Parent = parent
	end
	return e
end

if ANNULER then
	local bib = ReplicatedStorage:FindFirstChild("ModelesLointains")
	local retires, remis = 0, 0
	for _, rang in if bib then bib:GetChildren() else {} do
		for _, m in rang:GetChildren() do
			if m:GetAttribute(MARQUE) then
				m:Destroy()
				retires += 1
			end
		end
	end
	local anciens = ServerStorage:FindFirstChild("Anciens_lointains")
	for _, m in if anciens then anciens:GetChildren() else {} do
		local niveau = m:GetAttribute("Niveau")
		if niveau and bib then
			local rang = enfant(bib, "lod" .. niveau)
			if not rang:FindFirstChild(m.Name) then
				m.Parent = rang
				remis += 1
			end
		end
	end
	if bib then
		for _, rang in bib:GetChildren() do
			if rang:GetAttribute(MARQUE) and #rang:GetChildren() == 0 then
				rang:Destroy()
			end
		end
		if bib:GetAttribute(MARQUE) and #bib:GetChildren() == 0 then
			bib:Destroy()
		end
	end
	return print(string.format("Annulé : %d retirés, %d anciens remis", retires, remis))
end

-- Les lots et les maillages importés : dans Workspace, ou déjà rangés lors d'un passage précédent.
local lots, maillages, paquets = {}, {}, {}
local function fouiller(racine)
	for _, i in racine:GetDescendants() do
		if i:IsA("Model") and string.match(i.Name, "^LotLointain_") then
			table.insert(lots, i)
		elseif i:IsA("MeshPart") then
			local fichier, piece = string.match(i.Name, "^(.-_LOD[12])__(.+)$")
			if fichier then
				maillages[fichier] = maillages[fichier] or {}
				maillages[fichier][piece] = i
				paquets[fichier] = i
			end
		end
	end
end
fouiller(Workspace)
local rangement = ServerStorage:FindFirstChild("ImportsLointains")
if rangement then
	fouiller(rangement)
end
if #lots == 0 then
	return warn("Aucun lot trouvé : insère d'abord le fichier .rbxm du lot dans Workspace.")
end

local bib = enfant(ReplicatedStorage, "ModelesLointains")
local faits, deja, laisses, restent, absents, notes = 0, 0, 0, 0, {}, {}

for _, lot in lots do
	-- L'importateur peut tourner les maillages d'un demi-tour : mesuré sur l'ensemble du lot, puis corrigé.
	local paires, moyenP, moyenC = {}, Vector3.zero, Vector3.zero
	for _, f in lot:GetChildren() do
		for _, d in f:GetChildren() do
			local p = maillages[f.Name] and maillages[f.Name][d.Name]
			if p then
				local c = d:GetAttribute("Centre")
				table.insert(paires, { p.Position, c })
				moyenP += p.Position
				moyenC += c
			end
		end
	end
	local accord = 0
	if #paires > 0 then
		moyenP, moyenC = moyenP / #paires, moyenC / #paires
		for _, q in paires do
			local a, b = q[1] - moyenP, q[2] - moyenC
			accord += a.X * b.X + a.Z * b.Z
		end
	end
	local tour = CFrame.Angles(0, if accord >= 0 then 0 else math.pi, 0)

	local complet = true
	for _, f in lot:GetChildren() do
		local nom, niveau = f:GetAttribute("Nom"), f:GetAttribute("Niveau")
		local rang = enfant(bib, "lod" .. niveau)
		local ancien = rang:FindFirstChild(nom)
		if ancien and not ancien:GetAttribute(MARQUE) then
			laisses += 1
			continue
		end
		if ancien and ancien:GetAttribute("Empreinte") == f:GetAttribute("Empreinte") then
			deja += 1
			continue
		end
		if os.clock() - depart > SECONDES then
			restent += 1
			complet = false
			continue
		end
		local m, rate = Instance.new("Model"), false
		m.Name = nom
		for _, d in f:GetChildren() do
			local p = maillages[f.Name] and maillages[f.Name][d.Name]
			if not p then
				rate = true
				break
			end
			local bon, q = pcall(AssetService.CreateMeshPartAsync, AssetService, p.MeshContent, {
				CollisionFidelity = Enum.CollisionFidelity.Box,
				RenderFidelity = Enum.RenderFidelity.Automatic,
			})
			if not bon then
				table.insert(notes, f.Name .. "." .. d.Name .. " : " .. tostring(q))
				rate = true
				break
			end
			q.Name, q.Size = d.Name, d:GetAttribute("Taille")
			q.CFrame = CFrame.new(d:GetAttribute("Centre")) * tour
			q.Color = d:GetAttribute("Couleur")
			q.Material = Enum.Material[d:GetAttribute("Matiere")]
			local variante = d:GetAttribute("Variante")
			if variante ~= "" and MaterialService:FindFirstChild(variante) then
				q.Material = MaterialService[variante].BaseMaterial
				q.MaterialVariant = variante
			end
			local fondu = d:GetAttribute("Transparence")
			q.Transparency = if fondu >= 0 then fondu else 0
			q.DoubleSided = d:GetAttribute("Double")
			q.Anchored, q.CanCollide, q.CanTouch, q.CanQuery = true, false, false, false
			q.CastShadow = niveau == "1" and d.Name ~= "Glow" and d.Name ~= "Glass"
			q.Parent = m
		end
		if rate then
			m:Destroy()
			complet = false
			table.insert(absents, f.Name)
			continue
		end
		m.WorldPivot = CFrame.identity
		m:SetAttribute(MARQUE, true)
		m:SetAttribute("Niveau", niveau)
		m:SetAttribute("Empreinte", f:GetAttribute("Empreinte"))
		if ancien then
			ancien.Parent = enfant(ServerStorage, "Anciens_lointains")
		end
		m.Parent = rang
		faits += 1
		if faits % 20 == 0 then
			task.wait()
		end
	end

	-- Lot entièrement rangé : ses imports quittent Workspace (gardés dans ServerStorage.ImportsLointains).
	if complet and lot:IsDescendantOf(Workspace) then
		local range = enfant(ServerStorage, "ImportsLointains")
		local tops = {}
		for _, f in lot:GetChildren() do
			local p = paquets[f.Name]
			if p and p:IsDescendantOf(Workspace) then
				while p.Parent ~= Workspace do
					p = p.Parent
				end
				tops[p] = true
			end
		end
		for top in tops do
			-- Seulement un paquet qui ne contient que des versions lointaines.
			local pur = true
			for _, i in top:GetDescendants() do
				if i:IsA("BasePart") and not string.match(i.Name, "_LOD[12]__") then
					pur = false
				end
			end
			if pur then
				top.Parent = range
			end
		end
		lot.Parent = range
	end
end

if #notes > 0 then
	warn(table.concat(notes, " | ", 1, math.min(#notes, 10)))
end
if #absents > 0 then
	warn(
		string.format(
			"%d modèles sans leurs maillages (le .glb du lot est-il importé ?) : %s",
			#absents,
			table.concat(absents, ", ", 1, math.min(#absents, 8))
		)
	)
end
return print(
	string.format(
		"%d rangés, %d déjà là, %d laissés tels quels, %d restent%s",
		faits,
		deja,
		laisses,
		restent,
		if restent > 0 then " : relance le script" else ""
	)
)
