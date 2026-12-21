-- Échantillonne les poses d'un morphotype et les écrit en JSON (une ligne par image) sur la sortie standard.
-- Lancé par tools/monstres/anim_preview.py, qui écrit un fichier de paramètres `dump_params.luau` à côté.
local Poses = require("../../../src/shared/logic/monstres/Poses")
local P = require("./dump_params")

local function num(v) return string.format("%.5f", v or 0) end
local module = Poses.pour(P.morphotype)
for _, anim in P.anims do
	local cyclique = anim == "marche" or anim == "course"
	for i = 0, P.images - 1 do
		local u = i / P.images
		local t = if cyclique then u else u * (P.duree[anim] or 1)
		local params = Poses.params(P.morphotype, { vitesse = 1, amplitude = P.amplitude, posture = P.posture, style = P.style, allure = P.allure }, 0)
		params.duree = P.duree[anim]
		params.variante = P.variante[anim]
		local pose = module.sample(anim, t, params)
		local os = {}
		for b, tr in pose do
			table.insert(os, string.format('"%s":[%s,%s,%s,%s,%s,%s]', b, num(tr.x), num(tr.y), num(tr.z), num(tr.rx), num(tr.ry), num(tr.rz)))
		end
		print(string.format('{"anim":"%s","i":%d,"pose":{%s}}', anim, i, table.concat(os, ",")))
	end
end
