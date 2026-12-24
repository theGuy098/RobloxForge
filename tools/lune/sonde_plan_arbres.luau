--!nocheck
local CarteRelief = require("../../src/shared/logic/CarteRelief")
local Carte = require("../../src/shared/data/carte")
local Plan = require("../../src/shared/logic/PlanVegetation")
local reader = CarteRelief.new(Carte)
local ZONE = {
	x0 = -2248, x1 = 1744, z0 = 5160, z1 = 9144, graine = 4107,
	village = { x = -250, z = 7150, r = 900 },
	place = { { -250, 7118 }, { -214, 7168 }, { -296, 7176 }, { -262, 7212 } },
	bois = { x = 420, z = 8250, r = 260 },
	routes = {},
	forets = { { x = -1300, z = 5750, r = 640 }, { x = 450, z = 8400, r = 560 } },
	reserves = { { x = -100, z = 7450, r = 230 }, { x = -1580, z = 5450, r = 160 } },
}
local function sol(x, z)
	local h, water, kind, slope, shore, axis, half, way = reader.sample(x, z)
	if water then return h, "eau" end
	if way and axis < half then return h, "route" end
	if slope > 0.9 then return h, "roche" end
	return h, "pre"
end
local t = os.clock()
local plants = Plan.plan(ZONE, sol)
print(#plants, os.clock() - t)
