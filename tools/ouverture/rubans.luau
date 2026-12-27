--!nocheck
-- Rubans du ciel fendu vus d'un point, en JSON sur la sortie standard. Lu par comparer_ciel.py.
-- Usage : lune run tools/ouverture/rubans.luau <palier> <x> <y> <z> <heure>
local process = require("@lune/process")
local serde = require("@lune/serde")

local CielFendu = require("../../src/shared/logic/CielFendu")
local Data = require("../../src/shared/data/CielFenduData")
local Trace = require("../../src/shared/data/CielFenduTrace")
local LightingData = require("../../src/shared/data/LightingData")

local tier = Data.tiers[process.args[1]]
local view = {
	x = tonumber(process.args[2]),
	y = tonumber(process.args[3]),
	z = tonumber(process.args[4]),
	growth = 1,
}
local lines = CielFendu.compile(Trace, Data)
local core, hint = CielFendu.segments(lines, view, Data, Trace.altitude, tier)
local started = os.clock()
for _ = 1, 50 do
	core, hint = CielFendu.segments(lines, view, Data, Trace.altitude, tier, hint)
end
local cost = (os.clock() - started) / 50
local halo = {}
for _, i in CielFendu.haloOf(core, tier.halo) do
	table.insert(halo, core[i])
end
print(serde.encode("json", {
	rayon = Data.radius,
	coeur = core,
	halo = halo,
	largeurHalo = Data.width.halo,
	opaciteHalo = Data.halo.opacity,
	lumiere = CielFendu.light(tonumber(process.args[5]), 1, Data, LightingData.blancMax),
	ms = cost * 1000,
}))
