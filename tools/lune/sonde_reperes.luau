--!nocheck
-- Place les repaires du Val d'Aube pour quelques graines. Usage : lune run tools/lune/sonde_reperes
local CarteRelief = require("../../src/shared/logic/CarteRelief")
local Carte = require("../../src/shared/data/carte")
local R = require("../../src/shared/logic/ReperesMonstres")
local D = require("../../src/shared/data/ReperesMonstresData")
local reader = CarteRelief.new(Carte)
local region = D.regions.val_d_aube
for _, graine in { 1, 2, 3, 77 } do
	local t = os.clock()
	local rep, rap = R.placer(region, reader, nil, graine)
	local s = ""
	for id, n in rap.parEspece do s ..= id .. "=" .. n .. " " end
	print(graine, rap.poses .. "/" .. rap.voulus, string.format("%.2fs", os.clock() - t), s)
end
