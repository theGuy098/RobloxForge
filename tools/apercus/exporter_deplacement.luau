-- Écrit en JSON les images des cycles de data/gestes/Deplacement, pour planche_vie.py. La nage est montrée couchée.
-- Usage : lune run tools/apercus/exporter_deplacement <fichier.json>
local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")

local AnimDef = require("../../src/shared/logic/combat/AnimDef")
local AnimVie = require("../../src/shared/logic/AnimVie")
local Data = require("../../src/shared/data/gestes/Deplacement")
local Deplacement = require("../../src/shared/logic/Deplacement")
local Ik = require("../../src/shared/logic/combat/Ik")
local Vec = require("../../src/shared/logic/combat/Vec")

local COUCHE = { nage_surface = 80, nage_plongee = 95 }

local function v(p)
	return { p.x, p.y, p.z }
end

local out = {}
for id, cycle in Data.cycles do
	local def = Deplacement.def(id)
	local rapport = Deplacement.rapports[id]
	if rapport.hand > 0.1 or rapport.foot > 0.05 then
		print(id, "main", rapport.hand, "pied", rapport.foot)
	end
	local vus = {}
	for pas = 0, 60 do
		local t = cycle.duree * pas / 60
		for _, erreur in AnimVie.horsLimites(AnimDef.sample(def, t) :: any) do
			local nom = string.match(erreur, "^(.-) à") or erreur
			if not vus[nom] then
				vus[nom] = true
				print(id, string.format("%.2f", t), erreur)
			end
		end
	end
	local couche = Vec.euler(-(COUCHE[id] or 0), 0, 0)
	local pivot = vector.create(0, -1.05, 0)
	local shots = {}
	for _, key in cycle.keys do
		local shot = { t = key.t, bones = {}, parts = {} }
		for name, f in Ik.solve(AnimDef.sample(def, math.min(key.t, cycle.duree - 1e-4)) :: any) do
			local rot = Vec.mul(couche, f.rot)
			shot.bones[name] = {
				p = v(pivot + Vec.apply(couche, f.pos - pivot)),
				x = v(rot[1]),
				y = v(rot[2]),
				z = v(rot[3]),
			}
		end
		table.insert(shots, shot)
	end
	out[id] = { famille = "deplacement", shots = shots, duree = cycle.duree }
end
fs.writeFile(process.args[1], serde.encode("json", out))
