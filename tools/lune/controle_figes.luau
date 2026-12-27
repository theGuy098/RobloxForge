--!nocheck
-- Compare le sol des rectangles figés entre une ancienne carte et celle d'aujourd'hui, tous les 20 studs.
-- Usage : lune run tools/lune/controle_figes DOSSIER_ANCIEN   (logic/CarteRelief.lua et data/carte dedans)
local process, fs, serde = require("@lune/process"), require("@lune/fs"), require("@lune/serde")
local dossier = process.args[1]
local actuel = require("../../src/shared/logic/CarteRelief").new(require("../../src/shared/data/carte"))
local ancien = require(dossier .. "/logic/CarteRelief").new(require(dossier .. "/data/carte"))
for nom, r in serde.decode("json", fs.readFile("simulations/carte/villes_figees.json")) do
	local n, autres, pire, ou = 0, 0, 0, ""
	for x = r[1] + 2, r[2], 20 do
		for z = r[3] + 2, r[4], 20 do
			local a, na = ancien.sample(x, z)
			local b, nb = actuel.sample(x, z)
			n += 1
			if math.abs(a - b) > 0.01 or na ~= nb then
				autres += 1
				if math.abs(a - b) > pire then
					pire, ou = math.abs(a - b), `{x}, {z}`
				end
			end
		end
	end
	print(string.format("%-20s %6d points, %d différents, pire %.2f %s", nom, n, autres, pire, ou))
end
