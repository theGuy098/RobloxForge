--!nocheck
-- Scènes de la page chroniques. Chargé par tools/interface/controler_chroniques.luau.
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
		page = "chroniques",
		run = function(w)
			w.reponses.ChroniquesEtat = { ok = true, vue = etat() }
			w.fait(function()
				if not w.chroniques then
					w.chroniques = w.module("src/client/ui/pages/ChroniquesPage.lua")
					local gui = w.playerGui:FindFirstChild("Hud")
					w.pages.register(
						gui,
						w.chroniques.id,
						w.chroniques.titleKey,
						w.chroniques.build
					)
					w.chroniques.start()
				end
			end)
			w.fait(function()
				w.pages.open("chroniques")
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
		server = {
			{
				id = "chapitre_1",
				kind = "chapitre",
				value = 1,
				hidden = false,
				name = "Aline-des-Brumes",
				day = 20820,
			},
			{ hidden = true },
			{
				id = "boss_vieux_crabe_roi",
				kind = "boss",
				bossName = "Vieux Crabe-Roi",
				hidden = false,
				name = "Aline-des-Brumes",
				day = 20820,
			},
			{ id = "niveau_50", kind = "niveau", value = 50, hidden = false },
			{ id = "aide_50", kind = "aide", value = 50, hidden = false, name = "Bo", day = 20821 },
		},
		mine = { { id = "chapitre_1", kind = "chapitre", value = 1 } },
		records = {
			forge = { n = "Aline-des-Brumes", level = 88 },
			guilde = { n = "Les Braises du Couchant", xp = 125000 },
			objet = { n = "Bo", g = "Aube-Claire", d = "epees_001" },
			chantiers = {
				{
					id = "pont_du_couchant",
					list = { { n = "Aline-des-Brumes", s = 5200 }, { n = "Bo", s = 3100 } },
				},
			},
		},
		counts = { quetes = 12, lieux = 9, malades = 4 },
	}
end

scene("chroniques_liste", etat)
scene("chroniques_page", etat, { "Premier à finir le chapitre 1", "First to finish chapter 1" })
scene("chroniques_scellee", etat, { "Page scellée", "Sealed page" })

scene("chroniques_record", etat, { "Objet le plus célèbre", "Most famous item" })
scene(
	"chroniques_batisseurs",
	etat,
	{ "Bâtisseurs : Pont du Couchant", "Builders: Westgate Bridge" }
)

return noms
