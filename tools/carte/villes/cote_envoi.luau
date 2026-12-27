-- Écrit le paquet d'un lieu de la Côte (.json de cote_envoi.py) en .rbxm : le poseur, le relief et les poses.
--   lune run tools/carte/villes/cote_envoi.luau <paquet.json> <lieu.rbxm>
local fs, process, roblox, serde =
	require("@lune/fs"), require("@lune/process"), require("@lune/roblox"), require("@lune/serde")
local Instance = roblox.Instance

local paquet = serde.decode("json", fs.readFile(process.args[1]))
local racine = Instance.new("Model")
racine.Name = "Cote"
local module = Instance.new("ModuleScript")
module.Name, module.Source, module.Parent = "Poseur", paquet.source, racine
for nom, lettre in { Terrain = "T", Poses = "P" } do
	local d = paquet[string.lower(nom)]
	local tete = Instance.new("StringValue")
	tete.Name, tete.Value, tete.Parent = nom, d.info, racine
	for i, texte in d.textes do
		local v = Instance.new("StringValue")
		v.Name, v.Value, v.Parent = lettre .. i, texte, tete
	end
end
fs.writeFile(process.args[2], roblox.serializeModel({ racine }))
