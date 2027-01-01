--!nocheck
-- Scènes de la page des bannières de ville. Chargé par tools/interface/controler_bannieres.luau.
local Scenes = require("./scenes")

local LONG = "Morvane_la_Longue"
local ORDER = {
	"aureval",
	"val_daube",
	"hautepine",
	"port_de_mareval",
	"croquevase",
	"selvent",
	"cantelame",
	"vigile_sur_neige",
	"feuillancre",
	"cruxmont",
	"brasillon",
}

local function etat(extra)
	local cities = {}
	for index, id in ORDER do
		table.insert(cities, { id = id, level = index % 5 + 1 })
	end
	local top = {}
	for index = 1, 10 do
		table.insert(top, { name = LONG, merit = 99999 - index, rank = 5, me = index == 2 })
	end
	local state = {
		city = "port_de_mareval",
		here = "port_de_mareval",
		inside = false,
		wait = 0,
		cities = cities,
		ecus = 98765432,
		materials = { lingot_fer = 999 },
		pendingGift = false,
		own = {
			level = 3,
			wealth = 98765,
			power = 39999,
			merit = 2400,
			rank = 4,
			place = 12,
			seat = 99000,
			top = top,
			claimed = false,
			stipend = 15,
			today = 200,
		},
	}
	for key, value in extra or {} do
		state[key] = value
	end
	return state
end

local function sans()
	local state = etat({ here = "vigile_sur_neige" })
	state.city, state.own = nil, nil
	return state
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
local function scene(name, state, rangee)
	table.insert(noms, name)
	table.insert(Scenes.liste, {
		name = name,
		fenetre = true,
		page = "bannieres",
		run = function(w)
			w.reponses.BanniereEtat = { ok = true, vue = state() }
			w.fait(function()
				if not w.banniere then
					w.banniere = w.module("src/client/ui/pages/BannierePage.lua")
					local gui = w.playerGui:FindFirstChild("Hud")
					w.pages.register(gui, w.banniere.id, w.banniere.titleKey, w.banniere.build)
					w.banniere.start()
				end
			end)
			w.fait(function()
				w.pages.open("bannieres")
			end)
			w.avance(0.8)
			if rangee then
				ligne(w, rangee[if w.langue == "en" then 2 else 1])
				w.avance(0.4)
			end
		end,
	})
end

scene("banniere_liste", etat)
scene("banniere_sans", sans)
scene("banniere_ma_ville", etat, { "La Voile Bleue", "The Blue Sail" })
scene("banniere_rang", etat, { "Mon rang : Notable", "My rank: Notable" })
scene("banniere_don", etat, { "Donner 500 écus", "Give 500 crowns" })
scene("banniere_rejoindre", sans, { "La Flamme Blanche", "The White Flame" })

return noms
