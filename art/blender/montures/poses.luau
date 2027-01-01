-- Poses du jeu pour controle_montures.py : lune run poses.luau. Allure « fuite » : le galop tête haute, celui qui convient à une monture.
local serde = require("@lune/serde")
local Poses = require("../../../src/shared/logic/monstres/Poses")
local function prendre(anim: string, t: number)
	local p: any = Poses.params("Quadrupede", { vitesse = 1, amplitude = 1, posture = 0, allure = "fuite" } :: any, 0)
	local pose = Poses.compute("Quadrupede", anim, t, p)
	return pose
end
print(serde.encode("json", {
	repos = prendre("repos", 0),
	marche_1 = prendre("marche", 0.1),
	marche_2 = prendre("marche", 0.35),
	marche_3 = prendre("marche", 0.6),
	galop_1 = prendre("course", 0.05),
	galop_2 = prendre("course", 0.3),
	galop_3 = prendre("course", 0.55),
	galop_4 = prendre("course", 0.8),
}))
