--!nocheck
-- Plan de plantation hors ligne : lune run tools/lune/plan_arbres.luau <région> <sortie.json>
-- Le sol est lu dans CarteRelief (même relief que la place) ; tools/carte/plan_arbres.py dessine le résultat.
local fs, serde, process = require("@lune/fs"), require("@lune/serde"), require("@lune/process")
local reader =
	require("../../src/shared/logic/CarteRelief").new(require("../../src/shared/data/carte"))
local Plan = require("../../src/shared/logic/PlanVegetation")
local zone = require("../../src/shared/data/PlantationData")[process.args[1] or "val_d_aube"]

local function sol(x, z)
	local h, eau, _, _, _, axe, demi = reader.sample(x, z)
	if eau and eau > h then
		return h, "eau"
	elseif axe < demi + 2 or Plan.versChemin(zone, x, z) < 0 then
		return h, "route"
	end
	local dx = reader.sample(x + 4, z) - reader.sample(x - 4, z)
	local dz = reader.sample(x, z + 4) - reader.sample(x, z - 4)
	return h, if math.sqrt(dx * dx + dz * dz) / 8 > 0.7 then "roche" else "pre"
end
local t = os.clock()
local plants = Plan.plan(zone, sol)
local genres, n, relief = {}, 0, {}
for _, p in plants do
	genres[p.genre] = (genres[p.genre] or 0) + 1
	n += if p.buisson then 0 else 1
end
local PAS = 16
for z = zone.z0, zone.z1, PAS do
	local l = {}
	for x = zone.x0, zone.x1, PAS do
		local h, s = sol(x, z)
		table.insert(
			l,
			math.round(h * 10) / 10
				+ (if s == "eau" then 10000 elseif s == "route" then 20000 else 0)
		)
	end
	table.insert(relief, l)
end
print(string.format("%d arbres, %d buissons, %.0f s", n, #plants - n, os.clock() - t))
for g, k in genres do
	print(g, k)
end
if process.args[2] then
	fs.writeFile(
		process.args[2],
		serde.encode("json", { zone = zone, plants = plants, relief = relief, pas = PAS })
	)
end
