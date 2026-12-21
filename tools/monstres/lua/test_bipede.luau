-- Vérifie Bipede.lua hors du jeu : valeurs finies, pentes, opposition des jambes. Lancer : luau tools/monstres/lua/test_bipede.luau
local Bipede = require("../../../src/shared/logic/monstres/poses/Bipede")
local STYLES = { "griffes", "morsure", "ecrasement", "coup_poing", "coup_queue", "corne", "piqure", "bec", "lame", "pince", "tentacule", "crachat", "inconnu" }
local VARIANTES = { "souffle", "jet", "cri", "onde", "attrape", "rayon", "ruee", "bond", "roulade", "plongeon" }
local ANIMS = { "repos", "marche", "course", "reaction", "etourdi", "mort", "m1", "charge_prepare", "charge", "charge_fin", "cone_prepare", "cone_frappe" }
local CH = { "x", "y", "z", "rx", "ry", "rz" }
local pb, pire, ou = 0, 0, ""
local function verifie(anim, params)
	local cyc = anim == "marche" or anim == "course"
	local prev
	for i = 0, 100 do
		local t = if cyc then i / 50 else i * 0.012
		local pose = Bipede.sample(anim, t, params)
		for nom, tr in pose do
			for _, c in CH do
				local v = (tr :: any)[c]
				if v ~= nil then
					if v ~= v or math.abs(v) > 20 then pb += 1; print("NaN/énorme", anim, params.style, params.variante, nom, c, v) end
					local p = prev and (prev :: any)[nom] and (prev :: any)[nom][c]
					if p ~= nil then
						local pente = math.abs(v - p) / (if cyc then 0.02 else 0.012)
						if pente > pire then pire, ou = pente, anim .. " " .. tostring(params.style or params.variante) .. " " .. nom .. "." .. c end
					end
				end
			end
		end
		prev = pose
	end
end
for _, a in ANIMS do
	for _, amp in { 0.3, 1, 2 } do
		local base = { amplitude = amp, posture = 1, phase = 0.3, duree = if a == "m1" then 0.5 else nil }
		verifie(a, base)
		if a == "m1" then
			for _, s in STYLES do base.style = s; verifie(a, base) end
		end
		if a == "cone_prepare" or a == "cone_frappe" or a == "charge_prepare" then
			for _, v in VARIANTES do base.variante = v; verifie(a, base) end
		end
	end
end
-- Jambes opposées pendant la marche.
local p = Bipede.sample("marche", 0.25, { amplitude = 1, posture = 1, phase = 0 })
assert(math.abs(p.HancheG.rx + p.HancheD.rx) < 1e-9 and math.abs(p.HancheG.rx) > 0.2, "jambes en opposition")
print(string.format("problèmes : %d ; pente max : %.1f rad/s (%s)", pb, pire, ou))
