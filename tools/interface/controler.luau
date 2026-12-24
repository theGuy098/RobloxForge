--!nocheck
-- Contrôle de l'interface sur toutes les tailles, tous les états et les deux langues.
-- Usage : lune run tools/interface/controler [taille|tout] [fr|en|tout] [scène]
-- Exemples : lune run tools/interface/controler 844x390 fr combat ; lune run tools/interface/controler tout tout
local process = require("@lune/process")

local Audit = require("./audit")

local size, language, scene = process.args[1], process.args[2], process.args[3]
local count = 0
-- FOUILLE=1 : touche aussi les boutons de chaque page (onglets, fiches), plus long.
Audit.fouille = process.env.FOUILLE ~= nil
Audit.chrono = process.env.CHRONO ~= nil
local function run()
	for _, row in Audit.lance(size, language, scene) do
		print(`== {row.ecran} {row.langue} {row.scene}`)
		for _, line in row.fautes do
			count += 1
			print("   " .. line)
		end
	end
end
run()
print(`{count} faute(s)`)
if count > 0 then
	process.exit(1)
end
