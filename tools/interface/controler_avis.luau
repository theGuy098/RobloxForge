--!nocheck
-- Contrôle des bulles d'avis, de la page Serments et des roues, sans toucher à scenes.luau.
-- Usage : lune run tools/interface/controler_avis [taille|tout] [fr|en|tout]
local process = require("@lune/process")

local Avis = require("./scene_avis")
local Controle = require("./controle")
local Faux = require("./faux_roblox")
local Scenes = require("./scenes")

local size, language = process.args[1], process.args[2]
local count = 0
for _, ecran in Scenes.ecrans do
	for _, langue in { "fr", "en" } do
		local wanted = (size == nil or size == "tout" or size == ecran.name)
			and (language == nil or language == "tout" or language == langue)
		if not wanted then
			continue
		end
		for _, scene in Avis.liste do
			local w = Avis.ouvre(ecran, langue)
			scene.run(w)
			local faults = Controle.fautes(w, scene, Faux)
			for _, list in { w.errors, w.avertissements } do
				for _, message in list do
					table.insert(faults, "code : " .. string.sub(message, 1, 300))
				end
			end
			if #faults > 0 then
				print(`== {ecran.name} {langue} {scene.name}`)
				for _, line in faults do
					count += 1
					print("   " .. line)
				end
			end
		end
	end
end
print(`{count} faute(s)`)
if count > 0 then
	process.exit(1)
end
