--!nocheck
-- Scènes de la page de maîtrise d'arme. Chargé par tools/interface/controler_armes.luau.
local Scenes = require("./scenes")

local ORDER = {
	"epees",
	"dagues",
	"lances",
	"haches",
	"masses",
	"fleaux",
	"arcs",
	"arbaletes",
	"batons_feu",
	"batons_givre",
	"batons_lumiere",
	"batons_damnes",
}

local function etat()
	local families = {}
	for index, id in ORDER do
		local level = if index == 1 then 30 else index
		table.insert(
			families,
			{ id = id, level = level, xp = 12345, need = 98765, trail = "argent" }
		)
	end
	return { families = families, held = "epees", best = 30 }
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
-- `rangee` : texte (français, anglais) de la ligne touchée pour ouvrir sa fiche.
local function scene(name, rangee)
	table.insert(noms, name)
	table.insert(Scenes.liste, {
		name = name,
		fenetre = true,
		page = "maitriseArmes",
		run = function(w)
			w.reponses.MaitriseArmesEtat = { ok = true, vue = etat() }
			w.fait(function()
				if not w.armes then
					w.armes = w.module("src/client/ui/pages/MaitriseArmesPage.lua")
					local gui = w.playerGui:FindFirstChild("Hud")
					w.pages.register(gui, w.armes.id, w.armes.titleKey, w.armes.build)
					w.armes.start()
				end
			end)
			w.fait(function()
				w.pages.open("maitriseArmes")
			end)
			w.avance(0.8)
			if rangee then
				ligne(w, rangee[if w.langue == "en" then 2 else 1])
				w.avance(0.4)
			end
		end,
	})
end

scene("armes_liste")
scene("armes_famille", { "Épées", "Swords" })
scene("armes_trainee", { "Épées : Braise", "Swords: Ember" })
scene("armes_trainee_bloquee", { "Épées : Or", "Swords: Gold" })

return noms
