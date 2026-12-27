-- Emballe la carte du continent et l'outil d'écriture du terrain dans un seul modèle, pour Studio.
--   lune run tools/carte/empaqueter_monde.luau     -> art/export/envoi/monde/monde.rbxm
-- Envoi, puis installation dans ServerStorage._Outils_carte.Monde : .claude/branchement/relief.md.
local fs, roblox, serde = require("@lune/fs"), require("@lune/roblox"), require("@lune/serde")
local Instance = roblox.Instance

local racine = Instance.new("Folder")
racine.Name = "Monde"
local texte = {}
local function module(nom, chemin, parent)
	local m = Instance.new("ModuleScript")
	m.Name = nom
	m.Source = fs.readFile(chemin)
	m.Parent = parent
	table.insert(texte, m.Source)
	return m
end
for _, nom in { "CarteRelief", "CarteSols", "TerrainContinentMorceau" } do
	module(nom, `src/shared/logic/{nom}.lua`, racine)
end
module("Ecrivain", "tools/studio/ecrire_terrain.luau", racine)
local carte = module("carte", "src/shared/data/carte/init.lua", racine)
for _, f in fs.readDir("src/shared/data/carte") do
	local nom = string.match(f, "^(.+)%.lua$")
	if nom == "Biomes" or nom == "Eaux" or nom == "Routes" or string.match(nom or "", "^Hauteur%d+$") then
		module(nom, "src/shared/data/carte/" .. f, carte)
	end
end
table.sort(texte)
local empreinte = string.sub(serde.hash("sha256", table.concat(texte)), 1, 16)
racine:SetAttribute("Empreinte", empreinte)
if not fs.isDir("art/export/envoi/monde") then
	fs.writeDir("art/export/envoi/monde")
end
fs.writeFile("art/export/envoi/monde/monde.rbxm", roblox.serializeModel({ racine }))
print("empreinte", empreinte, #fs.readFile("art/export/envoi/monde/monde.rbxm"), "octets")
