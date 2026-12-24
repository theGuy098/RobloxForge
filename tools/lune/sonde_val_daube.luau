--!nocheck
-- Carte ASCII du relief réel autour du Val d'Aube. Usage : lune run tools/lune/sonde_val_daube
local CarteRelief = require("../../src/shared/logic/CarteRelief")
local Carte = require("../../src/shared/data/carte")
local reader = CarteRelief.new(Carte)
local letter = { prairie_vallonnee = "p", vallee_fluviale = "v", bocage_agricole = "b", foret_feuillus = "F" }
for z = 6150, 8150, 60 do
	local row = {}
	for x = -1250, 750, 30 do
		local h, level, kind, slope, shore, axis, half, way = reader.sample(x, z)
		local c = letter[reader.biome(x, z) or "?"] or "?"
		if level then c = "~" elseif way and axis < half + 6 then c = "=" elseif math.abs(x + 250) < 420 and math.abs(z - 7150) < 420 and (x+250)^2+(z-7150)^2 < 420^2 then c = "#" end
		table.insert(row, c)
	end
	print(string.format("%5d %s", z, table.concat(row)))
end
