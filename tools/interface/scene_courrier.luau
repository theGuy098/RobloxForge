--!nocheck
-- Scènes de la page Courrier. Chargé par tools/interface/controler_courrier.luau.
local Scenes = require("./scenes")

local LONG = "Morvane_la_Longue"

local function etat()
	return {
		ecus = 98765432,
		lu = 2,
		attente = {
			{ lieu = "contrat", ville = "val_daube", ecus = 0, objets = 120 },
			{ lieu = "etal", ville = "aureval", ecus = 0, objets = 14 },
			{ lieu = "halles", ville = "val_daube", ecus = 1234567, objets = 999 },
		},
		lignes = {
			{
				n = 1,
				genre = "guilde",
				lieu = "guilde",
				q = 40,
				objet = "material:lingot_fer",
				qui = LONG,
			},
			{ n = 2, genre = "guilde", lieu = "guilde", ecus = 250000, qui = LONG },
			{
				n = 3,
				genre = "commande",
				lieu = "contrat",
				ville = "val_daube",
				q = 20,
				objet = "famille:armure_casque",
			},
			{
				n = 4,
				genre = "commande",
				lieu = "halles",
				ville = "val_daube",
				q = 5,
				objet = "material:lingot_fer",
			},
			{
				n = 5,
				genre = "vente",
				lieu = "etal",
				ville = "val_daube",
				q = 99,
				objet = "material:lingot_fer",
				ecus = 8712000,
			},
		},
	}
end

local function monte(w, state)
	w.reponses.CourrierEtat = state
	w.fait(function()
		if not w.courrier then
			w.courrier = w.module("src/client/ui/pages/CourrierPage.lua")
			local gui = w.playerGui:FindFirstChild("Hud")
			w.pages.register(gui, w.courrier.id, w.courrier.titleKey, w.courrier.build)
			w.courrier.start()
		end
	end)
	w.fait(function()
		w.pages.close()
	end)
	w.fait(function()
		w.pages.open("courrier")
	end)
	w.avance(0.8)
end

-- Touche la ligne de la liste qui montre ce texte.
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
	table.insert(Scenes.liste, { name = name, run = run, fenetre = true, page = "courrier" })
end

scene("courrier_liste", function(w)
	monte(w, etat())
end)
scene("courrier_fiche_vente", function(w)
	monte(w, etat())
	touche(w, "×99")
end)
scene("courrier_fiche_attente", function(w)
	monte(w, etat())
	touche(w, if w.langue == "en" then "stalls" else "Étals")
end)
scene("courrier_vide", function(w)
	monte(w, { ecus = 12, lu = 0, attente = {}, lignes = {} })
end)
table.insert(noms, "courrier_retour")
table.insert(Scenes.liste, {
	name = "courrier_retour",
	run = function(w)
		monte(w, etat())
		w.fait(function()
			w.pages.close()
		end)
		w.avance(0.5)
		w.envoie("CourrierAvis", { nonLus = 3, attente = 2 })
		w.avance(0.6)
	end,
})

return noms
