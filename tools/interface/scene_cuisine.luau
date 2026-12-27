--!nocheck
-- Scènes de l'écran de cuisine (agent `cuisine`) : à ajouter au contrôle de l'interface.
-- Chargé par tools/interface/controler_cuisine.luau ; pour l'intégrer à `controler`, ajouter à la fin de scenes.luau :
--   require("./scene_cuisine")
local Scenes = require("./scenes")

local function dishNames()
	local ids = {}
	for _, base in { "viande", "poisson", "legumes", "farine" } do
		for _, garniture in { "herbe", "champignon", "fruit", "racine" } do
			table.insert(ids, base .. "_" .. garniture)
		end
	end
	return ids
end

local function etat(extra, sans)
	local ids = dishNames()
	local state = {
		ok = true,
		discovered = { ids[1], ids[2], ids[9], ids[12], ids[16] },
		ready = { { n = 1, dish = ids[9] }, { n = 2, dish = ids[3] } },
		skillLevel = 7,
		feu = { id = "marmite", village = true },
		table = "table_du_village",
		basket = true,
		seated = nil,
	}
	for key, value in extra or {} do
		state[key] = value
	end
	for _, key in sans or {} do
		state[key] = nil
	end
	return state
end

local function monte(w, state, view)
	w.reponses.CuisineEtat = state
	w.fait(function()
		if not w.cuisinePrete then
			w.cuisinePrete = true
			local gui = w.playerGui:FindFirstChild("Hud")
			local page = w.module("src/client/ui/pages/CuisinePage.lua")
			w.pages.register(gui, page.id, page.titleKey, page.build)
			page.hook()
			w.module("src/client/controllers/CuisineController.lua").start()
		end
	end)
	w.envoie("CuisineChanged", state)
	if view then
		w.envoie("RepasTable", view)
	end
	w.fait(function()
		w.pages.open("cuisine")
	end)
	w.avance(0.8)
end

local noms = {}
local function scene(name, run)
	table.insert(noms, name)
	table.insert(Scenes.liste, { name = name, run = run, fenetre = true, page = "cuisine" })
end

scene("cuisine_foyer", function(w)
	monte(w, etat(), nil)
end)
scene("cuisine_en_cours", function(w)
	monte(w, etat({ cooking = { seconds = 12, left = 7, cuisson = "mijoter" } }), nil)
end)
scene("cuisine_table_attente", function(w)
	monte(w, etat({ seated = "table_du_village" }, { "feu" }), {
		id = "table_du_village",
		phase = "gathering",
		left = 14,
		dishes = { { id = "legumes_herbe", cook = 1 }, { id = "viande_fruit", cook = 2 } },
		seats = { { userId = 1, index = 1 } },
		max = 8,
		village = true,
	})
end)
scene("cuisine_table_pleine_et_repas", function(w)
	local seats = {}
	for index = 1, 8 do
		table.insert(seats, { userId = index, index = index })
	end
	monte(
		w,
		etat({
			seated = "table_du_village",
			buff = { dish = "legumes_herbe", stats = {}, left = 540 },
		}, { "feu" }),
		{
			id = "table_du_village",
			phase = "eating",
			left = 5,
			dishes = {
				{ id = "legumes_herbe", cook = 1 },
				{ id = "viande_fruit", cook = 2 },
				{ id = "poisson_racine", cook = 3 },
				{ id = "farine_champignon", cook = 4 },
			},
			seats = seats,
			max = 8,
			village = true,
		}
	)
end)
scene("cuisine_loin", function(w)
	monte(w, etat({ ready = {} }, { "feu", "table" }), nil)
end)
scene("cuisine_tout_decouvert", function(w)
	monte(w, etat({ discovered = dishNames(), ready = {} }), nil)
end)

return noms
