-- Écrit la description d'un lot de versions lointaines (tools/carte/lots_lointains.py) en .rbxm, sans maillage ni script.
--   lune run tools/carte/ecrire_lointains.luau <lot.json> <lot.rbxm> <nom du lot>
local fs, process, roblox, serde =
	require("@lune/fs"), require("@lune/process"), require("@lune/roblox"), require("@lune/serde")
local Instance, Vector3, Color3 = roblox.Instance, roblox.Vector3, roblox.Color3

local racine = Instance.new("Model")
racine.Name = "LotLointain_" .. process.args[3]
for _, f in serde.decode("json", fs.readFile(process.args[1])) do
	local m = Instance.new("Folder")
	m.Name = f.maillage
	m:SetAttribute("Nom", f.nom)
	m:SetAttribute("Niveau", string.format("%d", f.niveau))
	m:SetAttribute("Empreinte", f.empreinte)
	for _, p in f.pieces do
		local d = Instance.new("Folder")
		d.Name = p.nom
		d:SetAttribute("Centre", Vector3.new(table.unpack(p.centre)))
		d:SetAttribute("Taille", Vector3.new(table.unpack(p.taille)))
		d:SetAttribute("Couleur", Color3.fromRGB(table.unpack(p.couleur)))
		d:SetAttribute("Matiere", p.matiere)
		d:SetAttribute("Variante", p.variante)
		d:SetAttribute("Double", p.double)
		d:SetAttribute("Transparence", p.transparence)
		d.Parent = m
	end
	m.Parent = racine
end
fs.writeFile(process.args[2], roblox.serializeModel({ racine }))
