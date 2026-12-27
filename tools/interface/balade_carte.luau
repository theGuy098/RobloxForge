--!nocheck
-- Monde de la balade pour contrôler ou dessiner la carte : la marque, la minicarte, la grande carte, et rien d'autre.
-- `avecImages` : garde les images (aperçus) ; sinon elles sont remplacées par leur fond uni (contrôle).
local Faux = require("./faux_roblox")
local Carte = require("./scene_carte")
local LieuxVisite = require("../../src/shared/data/carte/LieuxVisite")

return function(ecran, code, avecImages)
	local w = Faux.monde(ecran)
	w.retouches["src/shared/data/ServerConfig.lua"] = function(config)
		for nom in config.features do
			config.features[nom] = false
		end
		config.features.voyageLibre = true
		config.features.settingsScreen = true
	end
	w.retouches["src/shared/data/Strings.lua"] = function(strings)
		strings.setLanguage(code)
	end
	w.retouches["src/shared/data/carte/CarteImages.lua"] = function(images)
		if avecImages then
			return
		end
		for _, tuile in images.tuiles do
			tuile.image = ""
		end
		images.cadre = ""
		images.icones.image = ""
	end
	w.reponses.VoyageLieux = Carte.lieux
	for _, lieu in LieuxVisite do
		if lieu.id == "bois_aube" then
			w.nomDuBois = lieu[code]
		end
	end
	local racine = w.character:FindFirstChild("HumanoidRootPart")
	racine.CFrame = w.env.CFrame.new(-235, 75, 7135)
	racine.Position = w.env.Vector3.new(-235, 75, 7135)
	w.pages = w.module("src/client/ui/PageManager.lua")
	for _, nom in { "ExplorationController", "CarteController" } do
		w.fait(function()
			w.module("src/client/controllers/" .. nom .. ".lua").start()
		end)
	end
	w.avance(1)
	return w
end
