-- Écrit un lot de bâtiments (.json de lots_village.py) en .rbxm : un Model par bâtiment, sans maillage ni script.
--   lune run tools/carte/ecrire_lot.luau <lot.json> <lot.rbxm>
local fs, process, roblox, serde =
	require("@lune/fs"), require("@lune/process"), require("@lune/roblox"), require("@lune/serde")
local Instance, CFrame, Vector3, Color3 =
	roblox.Instance, roblox.CFrame, roblox.Vector3, roblox.Color3

local function v3(t)
	return Vector3.new(t[1], t[2], t[3])
end
local function dossier(nom, parent)
	local d = Instance.new("Folder")
	d.Name = nom
	d.Parent = parent
	return d
end

local racine = Instance.new("Model")
racine.Name = "Lot"
for _, f in serde.decode("json", fs.readFile(process.args[1])) do
	local m = Instance.new("Model")
	m.Name = f.nom
	m:SetAttribute("Numero", string.format("%d", f.id)) -- texte : Lune écrit les nombres sur 32 bits
	m:SetAttribute("Empreinte", f.empreinte)
	m:SetAttribute("Sol", f.sol)
	m:SetAttribute("Genre", f.genre)
	m:SetAttribute("Triangles", f.triangles)
	m:SetAttribute("Interieurs", table.concat(f.interieurs, ","))
	m:SetAttribute("Mobiles", table.concat(f.mobiles, " "))
	local pieces = dossier("Pieces", m)
	for _, p in f.pieces do
		local d = dossier(p.nom, pieces)
		d:SetAttribute("Centre", v3(p.centre))
		d:SetAttribute("Taille", v3(p.taille))
		d:SetAttribute("Couleur", Color3.fromRGB(p.couleur[1], p.couleur[2], p.couleur[3]))
		d:SetAttribute("Matiere", p.matiere)
		d:SetAttribute("Variante", p.variante)
		d:SetAttribute("Solidite", p.solidite)
		d:SetAttribute("Double", p.double)
		d:SetAttribute("Transparence", p.transparence)
	end
	local portes = dossier("Portes", m)
	for _, p in f.portes do
		local d = dossier(p.nom, portes)
		d:SetAttribute("Vantail", p.vantail)
		d:SetAttribute("Pivot", v3(p.pivot))
		d:SetAttribute("Lacet", p.lacet)
		d:SetAttribute("Ouvert", p.ouvert)
		d:SetAttribute("Ouvrable", p.ouvrable)
	end
	local boites = Instance.new("Model")
	boites.Name = "Collisions"
	for _, b in f.boites do
		local p = Instance.new(if b.rampe then "WedgePart" else "Part")
		p.Name = if b.rampe then "Rampe" else "Bloc"
		p.Size = v3(b.taille)
		p.CFrame = CFrame.new(table.unpack(b.cadre))
		p.Anchored, p.CanCollide, p.CanQuery = true, true, true
		p.CanTouch, p.CastShadow, p.Transparency = false, false, 1
		p.Parent = boites
	end
	boites.Parent = m
	if #f.points > 0 then
		local socle = Instance.new("Part")
		socle.Name, socle.Size, socle.CFrame = "Points", Vector3.new(1, 1, 1), CFrame.new(0, 0, 0)
		socle.Anchored, socle.Transparency = true, 1
		socle.CanCollide, socle.CanTouch, socle.CanQuery, socle.CastShadow =
			false, false, false, false
		for _, q in f.points do
			local a = Instance.new("Attachment")
			a.Name = q.nom
			a.CFrame = CFrame.new(q.pos[1], q.pos[2], q.pos[3])
				* CFrame.Angles(0, math.rad(q.lacet), 0)
			if q.portee > 0 then
				a:SetAttribute("Portee", q.portee)
			end
			if q.couleur then
				a:SetAttribute("Intensite", q.intensite)
				a:SetAttribute("Couleur", Color3.fromRGB(q.couleur[1], q.couleur[2], q.couleur[3]))
			end
			a:AddTag("PointCarte")
			a.Parent = socle
		end
		socle.Parent = m
	end
	m.Parent = racine
end
fs.writeFile(process.args[2], roblox.serializeModel({ racine }))
print(#racine:GetChildren() .. " modèles écrits")
