--!nocheck
-- Contrôle de l'écran de cuisine, sans toucher à scenes.luau.
-- Usage : lune run tools/interface/controler_cuisine [taille|tout] [fr|en|tout] [scène]
local process = require("@lune/process")

local Faux = require("./faux_roblox")
local pack = require("../../src/shared/data/textes/Cuisine")
local monde = Faux.monde
-- La place n'enregistre pas encore les textes de la cuisine dans StringsExtra : on les y ajoute pour le contrôle.
Faux.monde = function(ecran)
	local world = monde(ecran)
	world.retouches["src/shared/data/StringsExtra.lua"] = function(extra)
		for key, text in pack.fr do
			extra.fr[key] = text
		end
		for key, text in pack.en do
			extra.en[key] = text
		end
	end
	return world
end

local noms = require("./scene_cuisine")
local Audit = require("./audit")

local size, language = process.args[1], process.args[2]
local scene = process.args[3]
Audit.chrono = process.env.CHRONO ~= nil
local count = 0
for _, name in noms do
	if scene == nil or scene == name then
		for _, row in Audit.lance(size, language, name) do
			print(`== {row.ecran} {row.langue} {row.scene}`)
			for _, line in row.fautes do
				count += 1
				print("   " .. line)
			end
		end
	end
end
print(`{count} faute(s)`)
if count > 0 then
	process.exit(1)
end
