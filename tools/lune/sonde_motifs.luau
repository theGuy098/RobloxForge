--!nocheck
-- Motifs de refus du placement, par espèce. Usage : lune run tools/lune/sonde_motifs
local CarteRelief = require("../../src/shared/logic/CarteRelief")
local Carte = require("../../src/shared/data/carte")
local R = require("../../src/shared/logic/ReperesMonstres")
local D = require("../../src/shared/data/ReperesMonstresData")
local reader = CarteRelief.new(Carte)
local region = D.regions.val_d_aube
for _, id in region.especes do
	local e = D.especes[id]
	local m, ok = {}, 0
	for i = 1, 4000 do
		local a = R.tirage(5, i, 1, 1) * math.pi * 2
		local f = R.tirage(5, i, 2, 2)
		local d = math.sqrt(e.anneau[1]^2 + f * (e.anneau[2]^2 - e.anneau[1]^2))
		local v, why = R.valide(region, e, reader, nil, region.centre.x + math.cos(a)*d, region.centre.z + math.sin(a)*d)
		if v then ok += 1 else m[why] = (m[why] or 0) + 1 end
	end
	local s = ""
	for k, n in m do s ..= k .. "=" .. n .. " " end
	print(id, "ok", ok, s)
end
