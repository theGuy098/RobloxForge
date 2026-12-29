--!nocheck
-- Scènes de l'écran de l'atelier. Chargé par tools/interface/controler_atelier.luau.
local Scenes = require("./scenes")

local function devis(extra)
	local reply = {
		ok = true,
		repairNpc = { from = 12, to = 70, price = 12345, clearsCrack = false },
		repairArtisan = { from = 12, to = 100, price = 9876, clearsCrack = true },
		melt = {
			{ material = "lingot_fer", min = 12, max = 27 },
			{ material = "planche_cendre", min = 12, max = 27 },
		},
		upgrade = {
			target = 6,
			chance = 0.7,
			price = 98765,
			materials = { lingot_fer = 12, planche_cendre = 12 },
			gamble = true,
		},
	}
	for key, value in extra or {} do
		reply[key] = value
	end
	return reply
end

local function monte(w, reply, choisi)
	w.reponses.AtelierQuote = reply
	w.fait(function()
		if not w.atelierPret then
			w.atelierPret = true
			local gui = w.playerGui:FindFirstChild("Hud")
			local page = w.module("src/client/ui/pages/AtelierPage.lua")
			w.pages.register(gui, page.id, page.titleKey, page.build)
			page.start()
		end
	end)
	local controller
	w.fait(function()
		controller = w.module("src/client/controllers/AtelierController.lua")
		w.pages.open("atelier")
		controller.select(if choisi then w.donnees.forge.items[1].id else nil)
	end)
	w.avance(0.8)
	return controller
end

local noms = {}
local function scene(name, run)
	table.insert(noms, name)
	table.insert(Scenes.liste, { name = name, run = run, fenetre = true, page = "atelier" })
end

scene("atelier_liste", function(w)
	monte(w, devis(), false)
end)
scene("atelier_objet", function(w)
	local item = w.donnees.forge.items[1]
	item.history =
		{ "forge|20000|Kaïn|Hautépine", "nom|20001|Dernière Lueur", "repare|20002|Kaïn" }
	item.damaged, item.durability = true, 12
	monte(w, devis(), true)
end)
scene("atelier_refus", function(w)
	monte(w, { ok = false, reason = "too_far" }, true)
end)
scene("atelier_fondre", function(w)
	local controller = monte(w, devis(), true)
	w.fait(function()
		controller.ask("melt")
	end)
	w.avance(0.4)
end)
scene("atelier_pari", function(w)
	local controller = monte(w, devis(), true)
	w.fait(function()
		controller.ask("upgrade", 6)
	end)
	w.avance(0.4)
end)

return noms
