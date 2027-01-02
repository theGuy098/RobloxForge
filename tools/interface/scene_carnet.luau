--!nocheck
-- Scènes des pages Carnet et Fêtes. Chargé par tools/interface/controler_carnet.luau.
local Scenes = require("./scenes")
local Data = require("../../src/shared/data/DecouvertesData")

local noms = {}
local function monte(w, field, file, page, remote, state)
	w.reponses[remote] = state
	w.fait(function()
		if not w[field] then
			w[field] = w.module("src/client/ui/pages/" .. file)
			local gui = w.playerGui:FindFirstChild("Hud")
			w.pages.register(gui, w[field].id, w[field].titleKey, w[field].build)
			w[field].start()
		end
	end)
	w.fait(function()
		w.pages.close()
	end)
	w.fait(function()
		w.pages.open(page)
	end)
	w.avance(0.8)
end

local function scene(name, page, run)
	table.insert(noms, name)
	table.insert(Scenes.liste, { name = name, run = run, fenetre = true, page = page })
end

local function carnet(ids)
	return function(w)
		monte(w, "carnet", "CarnetPage.lua", "carnet", "DecouvertesEtat", {
			ecus = 98765432,
			trouvees = ids,
		})
	end
end

local tous = {}
for _, lieu in Data.lieux do
	table.insert(tous, lieu.id)
end
scene("carnet_plein", "carnet", carnet(tous))
scene("carnet_vide", "carnet", carnet({}))
-- Deux temps sous 700 px : la liste, puis la fiche du lieu touché.
scene("carnet_fiche", "carnet", function(w)
	carnet(tous)(w)
	local titre =
		require("../../src/shared/data/textes/Decouvertes")[w.langue or "fr"].dec_val_d_aube_1
	local node = Scenes.trouve(w, function(n)
		return n.ClassName == "TextLabel" and n.Text == titre
	end)
	while node and node.ClassName ~= "TextButton" do
		node = node.Parent
	end
	assert(node, "ligne introuvable")
	w.fire(node, "Activated")
	w.avance(0.5)
end)
scene("fetes_calendrier", "fetes", function(w)
	monte(w, "fetes", "FetesPage.lua", "fetes", "FetesEtat", {
		ecus = 98765432,
		possede = { chapeau_de_paille = true },
		porte = "chapeau_de_paille",
		remise = 0.1,
		fetes = {
			{
				id = "fete_moisson_aureval",
				encours = true,
				jusquaMois = 9,
				jusquaJour = 5,
				activites = {
					{ id = "chasse", but = 10, fait = 3 },
					{ id = "recolte", but = 20, fait = 20, paye = true },
					{ id = "cuisine", but = 3, fait = 0 },
				},
			},
			{
				id = "grande_chasse",
				encours = false,
				mois = 10,
				jour = 1,
				jusquaMois = 10,
				jusquaJour = 15,
				activites = {},
			},
		},
	})
end)

scene("fetes_fiche", "fetes", function(w)
	w.fait(function() end)
	for _, entry in Scenes.liste do
		if entry.name == "fetes_calendrier" then
			entry.run(w)
		end
	end
	local titre =
		require("../../src/shared/data/textes/Fetes")[w.langue or "fr"].fete_moisson_aureval
	local node = Scenes.trouve(w, function(n)
		return n.ClassName == "TextLabel" and n.Text == titre
	end)
	while node and node.ClassName ~= "TextButton" do
		node = node.Parent
	end
	assert(node, "ligne introuvable")
	w.fire(node, "Activated")
	w.avance(0.5)
end)

scene("fetes_tenue", "fetes", function(w)
	for _, entry in Scenes.liste do
		if entry.name == "fetes_calendrier" then
			entry.run(w)
		end
	end
	local titre = require("../../src/shared/data/textes/Fetes")[w.langue or "fr"].echarpe_moisson
	local node = Scenes.trouve(w, function(n)
		return n.ClassName == "TextLabel" and n.Text == titre
	end)
	while node and node.ClassName ~= "TextButton" do
		node = node.Parent
	end
	assert(node, "ligne introuvable")
	w.fire(node, "Activated")
	w.avance(0.5)
end)

return noms
