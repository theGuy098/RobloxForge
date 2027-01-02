-- Poses et calculs exacts du jeu (montures/Allures) pour planche_cavalier.py, en JSON sur la sortie standard.
--   lune run tools/montures/planche_cavalier                  : poses de chaque cas et harnais des montures
--   lune run tools/montures/planche_cavalier <entrée.json>    : membres du cavalier (Allures.membre)
local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")
local Allures = require("../../src/shared/logic/montures/Allures")

if process.args[1] then
	local sortie = {}
	for nom, m in serde.decode("json", fs.readFile(process.args[1])) do
		local un, deux, bout = Allures.membre(m.depart, m.cible, m.a, m.b, m.pole, m.sens)
		sortie[nom] = { un = un, deux = deux, bout = bout }
	end
	print(serde.encode("json", sortie))
	return
end

local cas = {}
local function un(nom: string, allure: any, cycles: number, elan: number)
	cas[nom] = {
		monture = Allures.monture(allure, cycles, 0.8, elan),
		cavalier = Allures.cavalier(allure, cycles, 0.8, elan),
	}
end
un("arret", "arret", 0, 0)
un("pas_1", "pas", 0.1, 0)
un("pas_2", "pas", 0.45, 0)
un("trot_1", "trot", 0.22, 0)
un("trot_2", "trot", 0.72, 0)
un("galop_1", "galop", 0.1, 0)
un("galop_2", "galop", 0.6, 0)
un("saut_1", "saut", 0, 1)
un("saut_2", "saut", 0, -1)
local harnais = {}
for _, id in { "jument_des_plaines", "mule_de_bat", "cerf_des_sylves", "etalon_de_mareval", "chameau_des_dunes", "loup_des_futaies" } do
	local pied, main, mors = Allures.harnais(id)
	harnais[id] = { pied = pied, main = main, mors = mors }
end
print(serde.encode("json", { cas = cas, harnais = harnais }))
