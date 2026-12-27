--!nocheck
-- Bibliothèque de mobilier : ServerStorage.MobilierAureval.<nom> (Model, pivot au sol, façade -Z). En Edit, sous verrou.
-- Module rangé dans le lot. Relançable. Matières de base de Roblox, couleurs du manifeste d'origine.
local MATIERES = {
	Stone = Enum.Material.Limestone,
	Wood = Enum.Material.Wood,
	Trim = Enum.Material.Metal,
	Wall = Enum.Material.SmoothPlastic,
	Roof = Enum.Material.SmoothPlastic,
	Accent = Enum.Material.SmoothPlastic,
	Glass = Enum.Material.Glass,
	Glow = Enum.Material.Neon,
}
local LIBRES = { Glass = true, Glow = true }
return function(lot, secondes)
	local AS, IS, SS =
		game:GetService("AssetService"),
		game:GetService("InsertService"),
		game:GetService("ServerStorage")
	local debut, notes = os.clock(), {}
	local bib = SS:FindFirstChild("MobilierAureval") or Instance.new("Folder")
	bib.Name, bib.Parent = "MobilierAureval", SS
	local source = IS:LoadAsset(tonumber(lot:GetAttribute("AssetMobilier")))
	local pieces = {}
	for _, p in source:GetDescendants() do
		if p:IsA("MeshPart") then
			local nom, role = string.match(p.Name, "^(.-)__(%a+)")
			if nom then
				pieces[nom] = pieces[nom] or {}
				pieces[nom][role] = p
			end
		end
	end
	local faits, voulus = 0, 0
	for ligne in string.gmatch(lot.Meubles.Value, "[^\n]+") do
		local nom, reste = string.match(ligne, "^(%S+) (.+)$")
		voulus += 1
		if bib:FindFirstChild(nom) then
			faits += 1
			continue
		end
		if os.clock() - debut > secondes then
			continue
		end
		local modele, rate = Instance.new("Model"), false
		modele.Name = nom
		for role, x, y, z, r, g, b in
			string.gmatch(reste, "(%a+):([%-%d%.]+),([%-%d%.]+),([%-%d%.]+),(%d+),(%d+),(%d+)")
		do
			local p = pieces[nom] and pieces[nom][role]
			local ok, q = pcall(function()
				return AS:CreateMeshPartAsync(p.MeshContent, {
					CollisionFidelity = if LIBRES[role]
						then Enum.CollisionFidelity.Box
						else Enum.CollisionFidelity.PreciseConvexDecomposition,
					RenderFidelity = Enum.RenderFidelity.Automatic,
				})
			end)
			if not ok then
				table.insert(notes, nom .. "." .. role .. " " .. tostring(q))
				rate = true
				break
			end
			q.Name, q.Size = role, p.Size
			q.CFrame = CFrame.new(tonumber(x), tonumber(y), tonumber(z)) * p.CFrame.Rotation
			q.Color, q.Material =
				Color3.fromRGB(tonumber(r), tonumber(g), tonumber(b)), MATIERES[role]
			q.Transparency = if role == "Glass" then 0.3 else 0
			q.CastShadow, q.CanTouch, q.Anchored = not LIBRES[role], false, true
			q.CanCollide, q.CanQuery = not LIBRES[role], not LIBRES[role]
			q.Parent = modele
		end
		if not rate then
			modele.WorldPivot = CFrame.identity
			modele.Parent = bib
			faits += 1
		end
	end
	source:Destroy()
	return string.format(
		"%d/%d meubles en %d s ; %s",
		faits,
		voulus,
		os.clock() - debut,
		table.concat(notes, " | ")
	)
end
