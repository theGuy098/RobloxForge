--!nocheck
-- Contrôle de la carte dans le monde de la balade (marque, minicarte, grande carte, voyage), avec les règles de
-- controle.luau. Les images du monde sont remplacées par leur fond uni : ce sont des décors, jamais des voisins.
-- Usage : lune run tools/interface/controler_carte [taille|tout] [fr|en|tout] [scène]
local process = require("@lune/process")

local Controle = require("./controle")
local Faux = require("./faux_roblox")
local Scenes = require("./scenes")
local balade = require("./balade_carte")
local Carte = require("./scene_carte")

local taille, langue, seule = process.args[1], process.args[2], process.args[3]

local function veut(valeur, nom)
	return valeur == nil or valeur == "tout" or valeur == nom
end

local total, jouees = 0, 0
for _, ecran in Scenes.ecrans do
	for _, code in { "fr", "en" } do
		if veut(taille, ecran.name) and veut(langue, code) then
			local w = balade(ecran, code)
			for _, scene in Carte.liste do
				if veut(seule, scene.name) then
					Carte.repos(w)
					local ok, message = pcall(scene.run, w)
					local fautes, connues = {}, {}
					if not ok then
						table.insert(fautes, "scène : " .. tostring(message))
					end
					for _ = 1, 8 do
						for _, ligne in Controle.fautes(w, scene, Faux) do
							local cle = string.gsub(ligne, "%[[^%]]*%]", "")
							if not connues[cle] then
								connues[cle] = true
								table.insert(fautes, ligne)
							end
						end
						if not scene.fenetre or not Controle.defile(w) then
							break
						end
					end
					for _, texte in w.errors do
						table.insert(fautes, "erreur du code : " .. string.sub(texte, 1, 500))
					end
					for _, texte in w.avertissements do
						table.insert(fautes, "avertissement : " .. string.sub(texte, 1, 300))
					end
					table.clear(w.errors)
					table.clear(w.avertissements)
					jouees += 1
					if #fautes > 0 then
						print(`== {ecran.name} {code} {scene.name}`)
						for _, ligne in fautes do
							total += 1
							print("   " .. ligne)
						end
					end
				end
			end
		end
	end
end
print(`{jouees} scènes, {total} faute(s)`)
if total > 0 then
	process.exit(1)
end
