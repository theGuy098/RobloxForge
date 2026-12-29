--!nocheck
-- Contrôle de l'écran de l'atelier, sans toucher à scenes.luau.
-- Usage : lune run tools/interface/controler_atelier [taille|tout] [fr|en|tout] [scène]
local process = require("@lune/process")

local noms = require("./scene_atelier")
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
