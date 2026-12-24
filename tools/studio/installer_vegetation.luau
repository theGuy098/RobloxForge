--!nocheck
-- Prépare les plantes à os envoyées par art/blender/vegetation : os gardés, matières, tronc solide, puis rangement.
-- À lancer en Edit, sous verrou. Résultat : <DESTINATION>/<proche|moyen|loin>/<nom>, un Model au pied à l'origine.
-- Proche et moyen : RootPart ancré, pièces tenues par Motor6D (sans eux, les os n'agissent plus). Loin : pièces ancrées,
-- sans os ; c'est elle que le serveur pose et dont le tronc arrête le joueur.
local DESTINATION = "ServerStorage/_Test_vegetation"
local PLANCHE = "rbxassetid://0" -- rameaux.png
local ECORCE, RELIEF = "rbxassetid://120981039626918", "rbxassetid://103077911287513"
local ENVOIS = {} -- { "proche" | "moyen" | "loin", identifiant du modèle }
local POUSSE = 4 -- studs : en dessous, une plante se traverse

local AssetService, InsertService =
	game:GetService("AssetService"), game:GetService("InsertService")
local racine = game
for morceau in string.gmatch(DESTINATION, "[^/]+") do
	local suivant = racine:FindFirstChild(morceau)
	if suivant == nil then
		suivant = Instance.new("Folder")
		suivant.Name, suivant.Parent = morceau, racine
	end
	racine = suivant
end

local function habiller(p, role, niveau, hauteur, arbre)
	p.Name, p.Material = role, Enum.Material.SmoothPlastic
	p.CanCollide, p.CanTouch, p.CanQuery, p.Massless = false, false, false, true
	local sa = Instance.new("SurfaceAppearance")
	if role == "Tronc" then
		sa.ColorMap, sa.NormalMap = ECORCE, RELIEF
		if niveau == "loin" and arbre and hauteur >= POUSSE then
			local forme = AssetService:CreateMeshPartAsync(
				p.MeshContent,
				{ CollisionFidelity = Enum.CollisionFidelity.PreciseConvexDecomposition }
			)
			p:ApplyMesh(forme)
			p.CanCollide, p.CanQuery = true, true
		end
	else
		sa.ColorMap, sa.AlphaMode = PLANCHE, Enum.AlphaMode.Transparency
		p.DoubleSided = true
	end
	sa.Parent = p
	-- La couche sombre est au coeur : son ombre ne se distingue pas de celle des autres.
	p.CastShadow = role ~= "Feuilles_ombre" and role ~= "Fleurs"
end

local rapport = {}
for _, envoi in ENVOIS do
	local niveau = envoi[1]
	local rang = racine:FindFirstChild(niveau) or Instance.new("Folder")
	rang.Name, rang.Parent = niveau, racine
	local charge = InsertService:LoadAsset(envoi[2])
	local plantes = {}
	for _, d in charge:GetDescendants() do
		local nom, role = string.match(d.Name, "^(.-)__(.+)$")
		if d:IsA("MeshPart") and nom then
			nom = string.gsub(string.gsub(nom, "_moyen$", ""), "_loin$", "")
			plantes[nom] = plantes[nom] or {}
			table.insert(plantes[nom], { d, role })
		end
	end
	for nom, pieces in plantes do
		local vieux = rang:FindFirstChild(nom)
		if vieux then
			vieux:Destroy()
		end
		local m, haut, n, os_ = Instance.new("Model"), 0, 0, 0
		m.Name = nom
		local source = pieces[1][1]:FindFirstAncestorOfClass("Model")
		local pied = source:FindFirstChild("RootPart")
		for _, q in pieces do
			haut = math.max(haut, q[1].Position.Y + q[1].Size.Y / 2)
		end
		if pied and niveau ~= "loin" then
			pied.Anchored, pied.CanCollide, pied.CanTouch, pied.CanQuery = true, false, false, false
			pied.Transparency, pied.CastShadow, pied.Parent = 1, false, m
			os_ = #pied:GetDescendants()
		end
		for _, q in pieces do
			local p = q[1]
			habiller(
				p,
				q[2],
				niveau,
				haut,
				string.match(nom, "^noisetier") == nil and string.match(nom, "^aubepine") == nil
			)
			p.Anchored = not (pied and niveau ~= "loin")
			if p.Anchored then
				p:BreakJoints()
				for _, e in p:GetChildren() do
					if not e:IsA("SurfaceAppearance") then
						e:Destroy()
					end
				end
			end
			p.Parent = m
			n += 1
		end
		if m:FindFirstChild("RootPart") then
			m.PrimaryPart = m.RootPart
			m.RootPart.PivotOffset = CFrame.identity
		else
			m.WorldPivot = CFrame.identity
		end
		m.Parent = rang
		table.insert(
			rapport,
			string.format("%s/%s : %d pièces, %d os, %.1f studs", niveau, nom, n, os_, haut)
		)
	end
	charge:Destroy()
end
return table.concat(rapport, "\n")
