--!nocheck
-- Scènes de la page Ma chambre. Chargé par tools/interface/controler_chambre.luau.
local Scenes = require("./scenes")

local function etat(inside)
	return {
		mode = "ici",
		inside = inside,
		own = inside,
		near = true,
		invites = { { owner = 2, name = "Morvane_la_Longue" } },
		players = {
			{ id = 2, name = "Morvane_la_Longue", invited = true },
			{ id = 3, name = "Aelis", invited = false },
		},
		max = 40,
		ecus = 98765432,
		materials = { planche_cendre = 120, lingot_fer = 3 },
		plan = "3;lit,0,0,0;coffre,5,0,0;table,6,6,0",
		carton = { forge_etabli = 1, chaise = 12 },
		style = 2,
		gardenReady = true,
		trophies = 7,
	}
end

local function monte(w, state)
	w.reponses.ChambreEtat = { ok = true, vue = state }
	w.fait(function()
		if not w.chambre then
			w.chambre = w.module("src/client/ui/pages/ChambrePage.lua")
			local gui = w.playerGui:FindFirstChild("Hud")
			w.pages.register(gui, w.chambre.id, w.chambre.titleKey, w.chambre.build)
			w.chambre.start()
		end
	end)
	w.fait(function()
		w.pages.close()
	end)
	w.fait(function()
		w.pages.open("chambre")
	end)
	w.avance(0.8)
end

-- Touche le bouton qui montre ce texte (ou dont un libellé le montre).
local function touche(w, fr, en, exact)
	local text = if w.langue == "en" then en else fr
	local node = Scenes.trouve(w, function(n)
		return (n.ClassName == "TextLabel" or n.ClassName == "TextButton")
			and (if exact then n.Text == text else string.find(n.Text, text, 1, true) ~= nil)
	end)
	while node and node.ClassName ~= "TextButton" do
		node = node.Parent
	end
	assert(node, "bouton introuvable : " .. text)
	w.fire(node, "Activated")
	w.avance(0.5)
end

-- Les onglets sont rangés derrière « Afficher : ... ».
local function onglet(w, fr, en)
	touche(w, "Afficher", "Show")
	touche(w, fr, en)
end

local noms = {}
local function scene(name, run)
	table.insert(noms, name)
	table.insert(Scenes.liste, { name = name, run = run, fenetre = true, page = "chambre" })
end

scene("chambre_porte", function(w)
	monte(w, etat(false))
	touche(w, "Chez ", "At ")
end)
scene("chambre_agrandir", function(w)
	monte(w, etat(true))
	touche(w, "Agrandir", "Make it bigger")
end)
scene("chambre_meubles", function(w)
	monte(w, etat(true))
	onglet(w, "Meubles", "Furniture")
end)
scene("chambre_pose", function(w)
	monte(w, etat(true))
	onglet(w, "Meubles", "Furniture")
	touche(w, "Chaise", "Chair")
	touche(w, "Placer", "Place", true)
end)
scene("chambre_amis", function(w)
	monte(w, etat(true))
	onglet(w, "Amis", "Friends")
end)

return noms
