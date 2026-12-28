--!nocheck
-- Plus grand écart de chaque valeur de lumière entre deux pas de 0,05 h, avec l'heure où il se produit.
-- Usage : lune run tools/lumiere/sauts.luau
local DayNight = require("../../src/shared/logic/DayNight")
local pire = {}
local avant = DayNight.lighting(0)
for pas = 1, 480 do
	local ici = DayNight.lighting(pas / 20)
	for cle, v in ici do
		local e = 0
		if type(v) == "table" then
			for i = 1, 3 do
				e = math.max(e, math.abs(v[i] - avant[cle][i]))
			end
		else
			e = math.abs(v - avant[cle])
		end
		if pire[cle] == nil or e > pire[cle][1] then
			pire[cle] = { e, pas / 20 }
		end
	end
	avant = ici
end
for cle, p in pire do
	print(string.format("%-20s %.4g à %.2f h", cle, p[1], p[2]))
end
