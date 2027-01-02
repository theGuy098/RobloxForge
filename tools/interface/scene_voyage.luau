--!nocheck
-- Scènes du voyage (drapeau `voyage`) : carte avec villes, fiche, brouillard, trajet en cours et panneau.
local Faux = require("./faux_roblox")

local M = {}

function M.monde(ecran, code, avecImages)
	local w = Faux.monde(ecran)
	w.retouches["src/shared/data/ServerConfig.lua"] = function(config)
		for nom in config.features do
			config.features[nom] = false
		end
		for _, nom in
			{ "voyage", "settingsScreen", "coffres", "passeurs", "crime", "boutiquesLouees" }
		do
			config.features[nom] = true
		end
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
	w.reponses.VoyageEtat = { villes = { "brechemoulin", "aureval", "hautepine" } }
	local racine = w.character:FindFirstChild("HumanoidRootPart")
	racine.CFrame = w.env.CFrame.new(-235, 75, 7135)
	racine.Position = w.env.Vector3.new(-235, 75, 7135)
	w.pages = w.module("src/client/ui/PageManager.lua")
	for _, nom in { "ExplorationController", "CarteController" } do
		w.fait(function()
			w.module("src/client/controllers/" .. nom .. ".lua").start()
		end)
	end
	-- Le faux monde n'a pas MoveTo.
	local humain = w.character:FindFirstChildOfClass("Humanoid")
	pcall(function()
		humain.MoveTo = function() end
	end)
	w.avance(1)
	return w
end

local function page(w)
	return w.module("src/client/ui/CartePage.lua")
end

local function cherche(w, test)
	for _, node in w.playerGui:GetDescendants() do
		if test(node) then
			return node
		end
	end
	error("élément introuvable")
end

local function touche(w, nom)
	w.fire(
		cherche(w, function(node)
			return node:IsA("GuiButton") and (node.Name == nom or node.Text == nom)
		end),
		"Activated"
	)
	w.avance(0.6)
end

local function ouvre(w)
	w.fait(function()
		page(w).ouvrir()
	end)
	w.avance(0.8)
end

local function loin(w)
	for _ = 1, 4 do
		touche(w, "Moins")
	end
end

-- Choisit un lieu de la liste par son nom.
local function ligne(w, nom)
	touche(w, nom)
end

M.liste = {
	{ name = "carte_villes", fenetre = true, run = ouvre },
	{
		name = "carte_brume",
		fenetre = true,
		run = function(w)
			ouvre(w)
			loin(w)
		end,
	},
	{
		name = "fiche_connue",
		fenetre = true,
		run = function(w)
			ouvre(w)
			ligne(w, "Hautépine")
		end,
	},
	{
		name = "fiche_inconnue",
		fenetre = true,
		run = function(w)
			ouvre(w)
			ligne(w, "Port-de-Mareval")
		end,
	},
	{
		name = "en_route",
		vide = true,
		run = function(w)
			ouvre(w)
			ligne(w, "Hautépine")
			touche(w, "YAller")
			w.avance(1)
			assert(not page(w).estOuverte(), "la carte est restée ouverte")
			assert(w.player:GetAttribute("VoyageVisible") == true, "panneau absent")
		end,
	},
	{
		name = "en_selle",
		vide = true,
		run = function(w)
			ouvre(w)
			ligne(w, "Hautépine")
			touche(w, "YAller")
			w.player:SetAttribute("MountPace", 24)
			w.avance(1)
			touche(w, "Suivre")
		end,
	},
	{
		name = "carte_route",
		fenetre = true,
		run = function(w)
			ouvre(w)
			ligne(w, "Hautépine")
			touche(w, "YAller")
			ouvre(w)
			loin(w)
		end,
	},
}

function M.repos(w)
	w.avance(5)
	w.fait(function()
		w.pages.dismiss()
		w.module("src/client/ui/CartePage.lua").fermer()
		w.module("src/client/controllers/VoyageController.lua").arreter()
	end)
	w.player:SetAttribute("MountPace", nil)
	w.avance(5)
end

return M
