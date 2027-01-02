--!nocheck
-- Scènes de la page hospice. Chargé par tools/interface/controler_hospice.luau.
local Scenes = require("./scenes")

local function ligne(w, text)
	local label = Scenes.trouve(w, function(node)
		return node:IsA("TextLabel") and node.Text == text
	end)
	local node = label
	while node and not node:IsA("GuiButton") do
		node = node.Parent
	end
	assert(node ~= nil, "ligne introuvable : " .. text)
	w.fire(node, "Activated")
	w.avance(0.5)
end

local noms = {}
local function scene(name, etat, rangee)
	table.insert(noms, name)
	table.insert(Scenes.liste, {
		name = name,
		fenetre = true,
		page = "hospice",
		run = function(w)
			w.reponses.HospiceEtat = { ok = true, vue = etat() }
			w.fait(function()
				if not w.hospice then
					w.hospice = w.module("src/client/ui/pages/HospicePage.lua")
					local gui = w.playerGui:FindFirstChild("Hud")
					w.pages.register(gui, w.hospice.id, w.hospice.titleKey, w.hospice.build)
					w.hospice.start()
				end
			end)
			w.fait(function()
				w.pages.open("hospice")
			end)
			w.avance(0.8)
			if rangee then
				ligne(w, rangee[if w.langue == "en" then 2 else 1])
				w.avance(0.4)
			end
		end,
	})
end

local function etat()
	return {
		left = 2400,
		price = 320,
		ecus = 5000,
		near = true,
		patient = "ecoute",
		helps = 3,
		cap = 10,
	}
end

scene("hospice_liste", etat)
scene("hospice_blessure", etat, { "Blessure longue : 40 min", "Lasting wound: 40 min" })
scene("hospice_soin", etat, { "S'asseoir et écouter", "Sit and listen" })

return noms
