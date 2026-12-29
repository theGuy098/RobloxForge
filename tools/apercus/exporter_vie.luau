-- Écrit en JSON les images clés des gestes de data/AnimVieData, pour planche_vie.py, et les mesures utiles au réglage.
-- Usage : lune run tools/apercus/exporter_vie <fichier.json>
local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")

local AnimDef = require("../../src/shared/logic/combat/AnimDef")
local AnimVie = require("../../src/shared/logic/AnimVie")
local AnimVieData = require("../../src/shared/data/AnimVieData")
local GestureTimeline = require("../../src/shared/logic/GestureTimeline")
local Ik = require("../../src/shared/logic/combat/Ik")
local Palette = require("../../src/client/ui/Palette")

local function v(p)
	return { p.x, p.y, p.z }
end
local function frame(f)
	return { p = v(f.pos), x = v(f.rot[1]), y = v(f.rot[2]), z = v(f.rot[3]) }
end

local out = {}
for famille, gestes in AnimVieData.familles do
	for id, geste in gestes do
		local def, report =
			GestureTimeline.compile({ id = id, duration = geste.duree, keys = geste.keys })
		if report.hand > 0.1 or report.foot > 0.05 then
			print(id, "main", report.hand, "pied", report.foot)
		end
		local vus = {}
		for pas = 0, 60 do
			local t = geste.duree * pas / 60
			for _, erreur in AnimVie.horsLimites(AnimDef.sample(def, t) :: any) do
				local nom = string.match(erreur, "^(.-) à") or erreur
				if not vus[nom] then
					vus[nom] = true
					print(id, string.format("%.2f", t), erreur)
				end
			end
		end
		local shots = {}
		for _, key in geste.keys do
			local bones = Ik.solve(AnimDef.sample(def, key.t) :: any)
			local shot = { t = key.t, bones = {}, parts = {} }
			for name, f in bones do
				shot.bones[name] = frame(f)
			end
			local function dessine(objet: any)
				for index, p in GestureTimeline.place(objet, bones, key.t) do
					local f: any = frame({ pos = p.pos, rot = p.rot })
					f.size, f.color, f.clear = v(p.size), Palette.object[p.color], p.clear
					f.glow, f.shape =
						objet.parts[index].glow == true, objet.parts[index].shape or "block"
					table.insert(shot.parts, f)
				end
			end
			for _, nom in geste.objets do
				dessine(AnimVieData.objets[nom])
			end
			for _, nom in geste.decor or {} do
				dessine(AnimVieData.decor[nom])
			end
			table.insert(shots, shot)
		end
		out[id] = {
			famille = famille,
			shots = shots,
			boucle = geste.boucle,
			impact = if geste.impact then (geste.boucle or 0) + geste.impact else nil,
			duree = geste.duree,
		}
	end
end
fs.writeFile(process.args[1], serde.encode("json", out))
