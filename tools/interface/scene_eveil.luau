--!nocheck
-- Scènes de la page Éveil. Chargé par tools/interface/controler_eveil.luau.
local Scenes = require("./scenes")

local function etat(level)
	return {
		ok = true,
		vue = {
			level = level or 100,
			held = "epees",
			essais = {
				{ id = "lame", kills = 150, clears = 3 },
				{ id = "choc", kills = 37, clears = 1 },
				{ id = "trait", kills = 200, clears = 2, voie = "gardien" },
				{ id = "arcane", kills = 0, clears = 0 },
				{ id = "secours", kills = 12, clears = 0 },
			},
		},
	}
end

local function monte(w, state)
	w.reponses.EveilEtat = state
	w.fait(function()
		if not w.eveil then
			w.eveil = w.module("src/client/ui/pages/EveilPage.lua")
			local gui = w.playerGui:FindFirstChild("Hud")
			w.pages.register(gui, w.eveil.id, w.eveil.titleKey, w.eveil.build)
			w.eveil.start()
		end
	end)
	w.fait(function()
		w.pages.close()
	end)
	w.fait(function()
		w.pages.open("eveil")
	end)
	w.avance(0.8)
end

local function touche(w, text)
	local node = Scenes.trouve(w, function(n)
		return n.ClassName == "TextLabel" and string.find(n.Text, text, 1, true) ~= nil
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
	table.insert(Scenes.liste, { name = name, run = run, fenetre = true, page = "eveil" })
end

scene("eveil_liste", function(w)
	monte(w, etat())
end)
scene("eveil_fiche_choix", function(w)
	monte(w, etat())
	touche(w, if w.langue == "en" then "Burning path" else "Voie ardente")
end)
scene("eveil_fiche_en_cours", function(w)
	monte(w, etat())
	touche(w, if w.langue == "en" then "impact" else "du choc")
end)
scene("eveil_avant_100", function(w)
	monte(w, etat(42))
end)

return noms
