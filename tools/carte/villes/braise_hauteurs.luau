--!nocheck
-- Hauteurs exactes (CarteRelief) d'un rectangle : une ligne par z, « hauteur » suivie de w (eau) ou r (route).
--   lune run tools/carte/villes/braise_hauteurs.luau X0 X1 Z0 Z1 PAS FICHIER
local fs, process = require("@lune/fs"), require("@lune/process")
local CarteRelief = require("../../../src/shared/logic/CarteRelief")
local lecteur = CarteRelief.new(require("../../../src/shared/data/carte"))
local a = process.args
local x0, x1, z0, z1, pas =
	tonumber(a[1]), tonumber(a[2]), tonumber(a[3]), tonumber(a[4]), tonumber(a[5])
local lignes = {}
for z = z0, z1, pas do
	local l = {}
	for x = x0, x1, pas do
		local h, eau, _, _, _, axe, demi, genre = lecteur.sample(x, z)
		table.insert(
			l,
			string.format(
				"%.1f%s",
				h,
				if eau and eau > h then "w" elseif genre and axe < demi then "r" else ""
			)
		)
	end
	table.insert(lignes, table.concat(l, ","))
end
fs.writeFile(a[6], table.concat(lignes, "\n"))
