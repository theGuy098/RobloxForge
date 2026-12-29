local CarteRelief = require("../../src/shared/logic/CarteRelief")
local reader = CarteRelief.new(require("../../src/shared/data/carte"))
local G = require("../../src/shared/data/GatherRegions")
local S = require("../../src/shared/logic/GatherSpots")
local Region = require("../../src/shared/logic/Region")
local r = G.get("marches_sylvestres")
local ctx = { reader = reader, region = r, regionAt = Region.regionAt, seed = "orrevane" }
local n = {}
for _, c in S.cellsAround(r, -960, -10692, 900) do for _, node in S.cell(ctx, c[1], c[2]) do n[node.kind] = (n[node.kind] or 0) + 1 end end
for k, v in n do print(k, v) end
