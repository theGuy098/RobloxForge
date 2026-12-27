--!nocheck
-- Compare, colonne par colonne, le Val d'Aube d'une ancienne carte à celui d'aujourd'hui.
-- Usage : lune run tools/lune/empreinte_val [DOSSIER_ANCIEN] [PAS]
-- DOSSIER_ANCIEN (relatif à ce fichier) contient logic/CarteRelief.lua et data/carte ; sans lui : empreinte seule.
local process = require("@lune/process")
local Empreinte = require("../../tests/support/EmpreinteVal")
local actuel = require("../../src/shared/logic/CarteRelief").new(
	require("../../src/shared/data/carte")
)
local pas = tonumber(process.args[2]) or 5
local clock = os.clock()
print("aujourd'hui", Empreinte.calculer(actuel, pas))
print(string.format("%.1f s", os.clock() - clock))
if process.args[1] then
	local dossier = process.args[1]
	local ancien = require(dossier .. "/logic/CarteRelief").new(require(dossier .. "/data/carte"))
	print("ancien     ", Empreinte.calculer(ancien, pas))
	local zone, pire, ecarts = Empreinte.ZONE, 0, 0
	for x = zone.x0 + 2, zone.x1, 4 * pas do
		for z = zone.z0 + 2, zone.z1, 4 * pas do
			local a, na = ancien.sample(x, z)
			local b, nb = actuel.sample(x, z)
			if a ~= b or na ~= nb or ancien.biome(x, z) ~= actuel.biome(x, z) then
				ecarts += 1
				if math.abs(a - b) > pire then
					pire = math.abs(a - b)
					print(`écart {pire} en {x}, {z}`)
				end
			end
		end
	end
	print(`colonnes différentes : {ecarts}, pire écart {pire}`)
end
