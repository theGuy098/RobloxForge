--!nocheck
-- Scènes de la page Enchères. Chargé par tools/interface/controler_encheres.luau.
local Scenes = require("./scenes")

local function etat()
	return {
		inTown = true,
		town = "val_daube",
		ecus = 98765432,
		vip = false,
		pending = 0,
		lots = {
			{
				id = "1:1",
				itemKey = "material:lingot_fer",
				quantity = 999,
				price = 125000,
				hasBid = true,
				minimum = 131250,
				expiresIn = 172000,
				mine = false,
				leading = false,
			},
			{
				id = "2:1",
				itemKey = "item:a",
				quantity = 1,
				detail = { defId = "epees_001", itemLevel = 120, rarity = "legendaire" },
				price = 5000,
				hasBid = true,
				minimum = 5250,
				expiresIn = 240,
				mine = false,
				leading = true,
			},
			{
				id = "3:1",
				itemKey = "material:fer_brut",
				quantity = 40,
				price = 90,
				hasBid = false,
				minimum = 90,
				expiresIn = 3600,
				mine = true,
				leading = false,
			},
		},
		goods = {
			{ itemKey = "material:lingot_fer", count = 999 },
			{ itemKey = "material:fer_brut", count = 12 },
		},
		depot = { { itemKey = "material:lingot_fer", count = 999, room = 999 } },
	}
end

local function monte(w, state)
	w.reponses.EncheresEtat = state
	w.fait(function()
		if not w.encheres then
			w.encheres = w.module("src/client/ui/pages/EncherePage.lua")
			local gui = w.playerGui:FindFirstChild("Hud")
			w.pages.register(gui, w.encheres.id, w.encheres.titleKey, w.encheres.build)
			w.encheres.start()
		end
	end)
	w.fait(function()
		w.pages.close()
	end)
	w.fait(function()
		w.pages.open("encheres")
	end)
	w.avance(0.8)
end

-- Touche la ligne ou le bouton qui montre ce texte.
local function touche(w, text)
	local node = Scenes.trouve(w, function(n)
		return (n.ClassName == "TextLabel" or n.ClassName == "TextButton")
			and string.find(n.Text, text, 1, true) ~= nil
	end)
	while node and node.ClassName ~= "TextButton" do
		node = node.Parent
	end
	assert(node, "ligne introuvable : " .. text)
	w.fire(node, "Activated")
	w.avance(0.5)
end

local noms = {}
local function scene(name, run)
	table.insert(noms, name)
	table.insert(Scenes.liste, { name = name, run = run, fenetre = true, page = "encheres" })
end

scene("encheres_liste", function(w)
	monte(w, etat())
end)
scene("encheres_fiche_lot", function(w)
	monte(w, etat())
	touche(w, "125000")
end)
scene("encheres_fiche_mien", function(w)
	monte(w, etat())
	touche(w, "×40")
end)
local function formulaire(w)
	monte(w, etat())
	local libelle = if w.langue == "en" then "Sell something" else "Mettre en vente"
	touche(w, libelle)
	local bouton = Scenes.trouve(w, function(n)
		return n.ClassName == "TextButton" and n.Text == libelle
	end)
	assert(bouton, "bouton de mise en vente introuvable")
	w.fire(bouton, "Activated")
	w.avance(0.5)
end
scene("encheres_vente", formulaire)
scene("encheres_choix", function(w)
	formulaire(w)
	touche(w, if w.langue == "en" then "What:" else "Quoi")
end)
scene("encheres_vide", function(w)
	local state = etat()
	state.lots, state.depot, state.goods = {}, {}, {}
	monte(w, state)
end)

return noms
