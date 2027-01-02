--!nocheck
-- Scènes de la page Chefs-d'œuvre. Chargé par tools/interface/controler_chefs.luau.
local Scenes = require("./scenes")

local function etat(empty)
	return {
		ok = true,
		vue = {
			ecus = 98765,
			materials = 12,
			pieces = if empty
				then {}
				else {
					{ uid = "a", defId = "epees_001", quality = 100, level = 120 },
					{
						uid = "b",
						defId = "epees_001",
						name = "Aube",
						quality = 94,
						level = 40,
						chef = 3,
					},
				},
		},
	}
end

local function monte(w, state)
	w.reponses.ChefOeuvreEtat = state
	w.fait(function()
		if not w.chefs then
			w.chefs = w.module("src/client/ui/pages/ChefOeuvrePage.lua")
			local gui = w.playerGui:FindFirstChild("Hud")
			w.pages.register(gui, w.chefs.id, w.chefs.titleKey, w.chefs.build)
			w.chefs.start()
		end
	end)
	w.fait(function()
		w.pages.close()
	end)
	w.fait(function()
		w.pages.open("chefsOeuvre")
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
	table.insert(Scenes.liste, { name = name, run = run, fenetre = true, page = "chefsOeuvre" })
end

scene("chefs_liste", function(w)
	monte(w, etat())
end)
scene("chefs_fiche", function(w)
	monte(w, etat())
	touche(w, if w.langue == "en" then "Quality 100" else "Qualité 100")
end)
scene("chefs_vide", function(w)
	monte(w, etat(true))
end)

return noms
