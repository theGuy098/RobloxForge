-- Sol, eau et biome en une liste de points (même relief que la place). Pour routes.py.
--   lune run tools/carte/rte_releve.luau -- <entrée.json { p = {x, z, ...} }> <sortie.json>
local fs, process, serde = require("@lune/fs"), require("@lune/process"), require("@lune/serde")
local CarteRelief = require("../../src/shared/logic/CarteRelief") :: any
local carte = require("../../src/shared/data/carte") :: any

local a = table.clone(process.args)
if a[1] == "--" then
	table.remove(a, 1)
end
local p = serde.decode("json", fs.readFile(a[1])).p
local lecteur = CarteRelief.new(carte)
local h, e, b, noms, rang = {}, {}, {}, {}, {}
for i = 1, #p, 2 do
	local x, z = p[i], p[i + 1]
	local y, niveau = lecteur.sample(x, z)
	local biome = tostring(lecteur.biome(x, z))
	if not rang[biome] then
		table.insert(noms, biome)
		rang[biome] = #noms - 1
	end
	table.insert(h, math.round(y * 100) / 100)
	table.insert(e, if niveau then math.round(niveau * 100) / 100 else -99999)
	table.insert(b, rang[biome])
end
fs.writeFile(a[2], serde.encode("json", { h = h, e = e, b = b, noms = noms }))
