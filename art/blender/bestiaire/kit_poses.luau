-- Poses du jeu pour kit_express.py : lune run kit_poses.luau <morphotype> <geste du m1> <allure>. Écrit du JSON : { nom = { pose, echelle } }.
local process = require("@lune/process")
local serde = require("@lune/serde")
local Poses = require("../../../src/shared/logic/monstres/Poses")
local morpho, style, allure = process.args[1], process.args[2], process.args[3]
local function prendre(anim: string, t: number, duree: number?)
	local p: any = Poses.params(morpho, { vitesse = 1, amplitude = 1, posture = 0, style = style, allure = allure } :: any, 0)
	p.duree = duree
	local pose, echelle = Poses.compute(morpho, anim, t, p)
	return { pose = pose, echelle = echelle or { x = 1, y = 1, z = 1 } }
end
local duree, contact = Poses.decoupeM1(morpho, 0.5, 1)
print(serde.encode("json", {
	marche_1 = prendre("marche", 0.25),
	marche_2 = prendre("marche", 0.75),
	course = prendre("course", 0.25),
	coup_prepare = prendre("m1", contact * 0.6, duree),
	coup = prendre("m1", contact, duree),
	competence = prendre("cone_frappe", 0.15, 0.6),
	mort = prendre("mort", 3),
}))
