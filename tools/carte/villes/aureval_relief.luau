--!nocheck
-- Relief d'Auréval lu dans CarteRelief, pour dessiner les tracés. Lecture seule.
-- Usage (racine du dépôt) : lune run tools/carte/villes/aureval_relief <sortie.json> [x0 x1 z0 z1 pas]
local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")
local CarteRelief = require("../../../src/shared/logic/CarteRelief")
local carte = require("../../../src/shared/data/carte")

local a = process.args
local x0, x1 = tonumber(a[2]) or -5000, tonumber(a[3]) or 3200
local z0, z1 = tonumber(a[4]) or -5000, tonumber(a[5]) or 3600
local pas = tonumber(a[6]) or 40
local lecteur = CarteRelief.new(carte)
local h, eau, route = {}, {}, {}
local nx, nz = 0, 0
for z = z0, z1, pas do
	nz += 1
	for x = x0, x1, pas do
		if nz == 1 then
			nx += 1
		end
		local y, niveau, _, _, _, axe, demi = lecteur.sample(x, z)
		table.insert(h, math.round(y * 10) / 10)
		table.insert(eau, if niveau then 1 else 0)
		table.insert(route, if axe < demi + pas / 2 then 1 else 0)
	end
end
fs.writeFile(
	a[1],
	serde.encode(
		"json",
		{ x0 = x0, z0 = z0, pas = pas, nx = nx, nz = nz, h = h, eau = eau, route = route }
	)
)
print(nx, nz)
