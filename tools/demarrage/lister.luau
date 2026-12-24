--!nocheck
-- Liste JSON des modules d'un profil : lune run tools/demarrage/lister balade
local process = require("@lune/process")
local serde = require("@lune/serde")
local Manifeste = require("./manifeste")

local nom = process.args[1] or "balade"
local liste, inconnus = Manifeste.profil(nom)
local modules = {}
for _, chemin in liste do
	table.insert(modules, { chemin = chemin, taille = #Manifeste.sources()[chemin] })
end
print(serde.encode("json", { profil = nom, modules = modules, inconnus = inconnus }))
