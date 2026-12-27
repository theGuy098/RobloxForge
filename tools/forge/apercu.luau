--!nocheck
-- Écrit en JSON les poses et les outils de la forge, calculés par les vrais modules, pour tools/forge/apercu.py.
-- Usage : lune run tools/forge/apercu <fichier.json>
local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")
local AnimDef = require("../../src/shared/logic/combat/AnimDef")
local Ik = require("../../src/shared/logic/combat/Ik")
local GestureTimeline = require("../../src/shared/logic/GestureTimeline")
local ForgeAnimData = require("../../src/shared/data/ForgeAnimData")
local Palette = require("../../src/client/ui/Palette")

local FRAMES = 8
local function v(p)
	return { p.x, p.y, p.z }
end
local out = {}
for id, geste in ForgeAnimData.gestes do
	local def, report = GestureTimeline.compile({ id = id, duration = geste.duree, keys = geste.keys })
	local shots = {}
	for i = 0, FRAMES - 1 do
		local t = geste.duree * i / (FRAMES - 1)
		if i == 5 and geste.impact then
			t = (geste.boucle or 0) + geste.impact
		end
		local bones = Ik.solve(AnimDef.sample(def, t))
		local shot = { t = t, bones = {}, parts = {}, corners = {} }
		for name, f in bones do
			shot.bones[name] = { p = v(f.pos), x = v(f.rot[1]), y = v(f.rot[2]), z = v(f.rot[3]) }
		end
		for _, name in geste.objets do
			local objet = ForgeAnimData.objets[name]
			for index, p in GestureTimeline.place(objet, bones, t) do
				local piece = objet.parts[index]
				table.insert(shot.parts, {
					p = v(p.pos),
					x = v(p.rot[1]),
					y = v(p.rot[2]),
					z = v(p.rot[3]),
					size = v(p.size),
					color = if piece.metal and id ~= "montrer" and id ~= "finir"
						then { 226, 90, 40 }
						else Palette.object[p.color],
					clear = p.clear,
					glow = piece.metal == true,
					shape = piece.shape or "block",
				})
			end
		end
		table.insert(shots, shot)
	end
	out[id] = { shots = shots, reveal = geste.duree, duration = geste.duree, report = report }
end
fs.writeFile(process.args[1], serde.encode("json", out))
