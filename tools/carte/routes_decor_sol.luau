--!nocheck
-- Relevé du sol pour le décor des routes : lune run tools/carte/routes_decor_sol.luau X0 X1 Z0 Z1 PAS sortie.json
-- Lit CarteRelief (même relief que la place). Une case : hauteur, eau (0 ou 1), distance au bord de la route.
local fs, serde, process = require("@lune/fs"), require("@lune/serde"), require("@lune/process")
local reader =
	require("../../src/shared/logic/CarteRelief").new(require("../../src/shared/data/carte"))
local a = process.args
local x0, x1, z0, z1, pas =
	tonumber(a[1]), tonumber(a[2]), tonumber(a[3]), tonumber(a[4]), tonumber(a[5])
local lignes = {}
for z = z0, z1, pas do
	local h, e, r = {}, {}, {}
	for x = x0, x1, pas do
		local y, eau, _, _, _, axe, demi = reader.sample(x, z)
		table.insert(h, math.round(y * 100) / 100)
		table.insert(e, if eau and eau > y then 1 else 0)
		table.insert(r, math.round(math.min(axe - demi, 999) * 10) / 10)
	end
	table.insert(lignes, { h = h, e = e, r = r })
end
fs.writeFile(a[6], serde.encode("json", { x0 = x0, z0 = z0, pas = pas, lignes = lignes }))
print(#lignes .. " lignes")
