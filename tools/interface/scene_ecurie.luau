--!nocheck
-- Scènes de l'écurie : la page et le bouton de monture. Chargé par tools/interface/controler_ecurie.luau.
local Scenes = require("./scenes")

local function vue(near)
	return {
		owned = { "mule_de_bat", "etalon_de_mareval", "cerf_des_sylves" },
		chosen = "etalon_de_mareval",
		offers = { { id = "jument_des_plaines", price = 1200 } },
		ecus = 98765432,
		near = near,
	}
end

local function monte(w, view)
	w.reponses.EcurieEtat = { ok = true, view = view }
	w.fait(function()
		if not w.ecurie then
			w.ecurie = w.module("src/client/ui/pages/EcuriePage.lua")
			local gui = w.playerGui:FindFirstChild("Hud")
			w.pages.register(gui, w.ecurie.id, w.ecurie.titleKey, w.ecurie.build)
			w.ecurie.start()
		end
	end)
	w.fait(function()
		w.pages.close()
	end)
	w.fait(function()
		w.pages.open("ecurie")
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
	table.insert(Scenes.liste, { name = name, run = run, fenetre = true, page = "ecurie" })
end

scene("ecurie_liste", function(w)
	monte(w, vue(true))
end)
scene("ecurie_achat_loin", function(w)
	monte(w, vue(false))
	touche(w, "1200")
end)
scene("ecurie_vide", function(w)
	monte(w, { owned = {}, offers = {}, ecus = 0, near = false })
end)

-- Le bouton en jeu, sur l'écran de base avec le reste de l'interface.
table.insert(noms, "ecurie_bouton")
table.insert(Scenes.liste, {
	name = "ecurie_bouton",
	run = function(w)
		w.reponses.EcurieEtat = { ok = true, view = vue(false) }
		w.fait(function()
			w.pages.close()
			if not w.monture then
				w.monture = w.module("src/client/controllers/MountController.lua")
				w.monture.start()
			end
		end)
		w.avance(0.8)
		w.envoie("MountChanged", { owned = { "mule_de_bat" }, chosen = "mule_de_bat" })
		w.avance(0.6)
	end,
})

return noms
