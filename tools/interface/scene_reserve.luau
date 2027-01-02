--!nocheck
-- Scènes de la page de gravure et de la Réserve. Chargé par tools/interface/controler_reserve.luau.
local Scenes = require("./scenes")

local function etat()
	local reserve = {}
	for _, spec in
		{
			{ "mage_d_archives", "quete", "c5_06", 0, 1 },
			{ "garde_des_archives", "quetes", nil, 15, 15 },
			{ "chasseur_d_ombres", "lieux", nil, 12, 25 },
			{ "maitre_d_armes", "niveau", nil, 84, 100 },
			{ "sceau_brise", "quete", "c6_08", 0, 1 },
		}
	do
		table.insert(reserve, {
			classId = spec[1],
			kind = spec[2],
			quest = spec[3],
			done = spec[4],
			target = spec[5],
			obtained = false,
			owned = false,
		})
	end
	return {
		canEngrave = true,
		open = true,
		near = true,
		reserve = reserve,
		weapons = {
			{
				id = "a",
				defId = "epees_001",
				givenName = "Aube-des-Marches",
				formula = "nom_garde",
			},
			{ id = "b", defId = "epees_001" },
		},
		books = { { id = "b1", classId = "epeiste" } },
	}
end

-- La ligne d'une liste est un bouton sans texte : on remonte depuis son titre.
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
-- `rangees` : textes (français, anglais) des lignes touchées l'une après l'autre.
local function scene(name, ...)
	local rangees = { ... }
	table.insert(noms, name)
	table.insert(Scenes.liste, {
		name = name,
		fenetre = true,
		page = "reserveGravure",
		run = function(w)
			w.reponses.ReserveGravureEtat = { ok = true, vue = etat() }
			w.fait(function()
				if not w.reserve then
					w.reserve = w.module("src/client/ui/pages/ReserveGravurePage.lua")
					local gui = w.playerGui:FindFirstChild("Hud")
					w.pages.register(gui, w.reserve.id, w.reserve.titleKey, w.reserve.build)
					w.reserve.start()
				end
			end)
			w.fait(function()
				w.pages.open("reserveGravure")
			end)
			w.avance(0.8)
			for _, rangee in rangees do
				ligne(w, rangee[if w.langue == "en" then 2 else 1])
				w.avance(0.4)
			end
		end,
	})
end

scene("reserve_liste")
scene("reserve_formule", { "Je veillerai sur eux.", "I will watch over them." })
scene(
	"reserve_arme",
	{ "Aube-des-Marches (Épée de départ)", "Aube-des-Marches (Épée de départ)" }
)
scene("reserve_prendre", { "Chasseur d'ombres", "Chasseur d'ombres" })

return noms
