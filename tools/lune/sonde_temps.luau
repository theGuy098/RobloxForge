--!nocheck
local CarteRelief = require("../../src/shared/logic/CarteRelief")
local Carte = require("../../src/shared/data/carte")
local R = require("../../src/shared/logic/ReperesMonstres")
local D = require("../../src/shared/data/ReperesMonstresData")
local reader = CarteRelief.new(Carte)
local n = 0
local real = reader.sample
local r2 = { sample = function(x, z) n += 1 return real(x, z) end, biome = reader.biome }
local t = os.clock()
for g = 1, 20 do R.placer(D.regions.val_d_aube, r2, function() return false end, g) end
print("20 graines", os.clock() - t, "samples", n)
