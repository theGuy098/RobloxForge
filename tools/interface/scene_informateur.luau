--!nocheck
-- Scènes de la page de l'informateur. Chargé par tools/interface/controler_informateur.luau.
local Scenes = require("./scenes")
local Textes = require("../../src/shared/data/textes/MarcheInfos")

local noms = {}
local NOW = 1800000000

local function etat(ville, infos, ventes)
	return {
		ville = ville,
		ecus = 98765432,
		now = NOW,
		offres = {
			{ genre = "boss", prix = 60 },
			{ genre = "lieu", prix = 40 },
			{ genre = "matiere", prix = 30 },
			{ genre = "route", prix = 25 },
		},
		infos = infos,
		ventes = ventes,
		trouvees = {},
		achats = 2,
		maxAchats = 8,
		gains = 40,
		maxGains = 100,
	}
end

local SU = {
	boss = {
		boss = "cerf_blanc_des_brumes",
		ouvert = true,
		region = "marches_sylvestres",
		fin = NOW + 900,
	},
	lieu = {
		lieu = "val_d_aube_1",
		region = "marches_sylvestres",
		cap = "no",
		pas = 12300,
		fin = NOW + 3000,
	},
	matiere = { ville = "aureval", objet = "material:fer", quantite = 240, fin = NOW + 1200 },
	route = {
		cause = "faille",
		region = "marches_sylvestres",
		pres = "vigile_sur_neige",
		fin = NOW + 1500,
	},
}
local VENTES = {
	{ cle = "faille:s1", genre = "faille", prix = 40, region = "cote_des_brisants" },
	{ cle = "lieu:marches_sylvestres_3", genre = "lieu", prix = 15, lieu = "marches_sylvestres_3" },
}

local function monte(w, state)
	w.reponses.MarcheInfosEtat = state
	w.fait(function()
		if not w.informateur then
			w.informateur = w.module("src/client/ui/pages/InformateurPage.lua")
			local gui = w.playerGui:FindFirstChild("Hud")
			local page = w.informateur
			w.pages.register(gui, page.id, page.titleKey, page.build)
			page.start()
		end
	end)
	w.fait(function()
		w.pages.close()
	end)
	w.fait(function()
		w.pages.open("informateur")
	end)
	w.avance(0.8)
end

local function scene(name, run)
	table.insert(noms, name)
	table.insert(Scenes.liste, { name = name, run = run, fenetre = true, page = "informateur" })
end

local function fiche(cle)
	return function(w)
		monte(w, etat("aureval", SU, VENTES))
		local titre = Textes[w.langue or "fr"][cle]
		local node = Scenes.trouve(w, function(n)
			return n.ClassName == "TextLabel" and n.Text == titre
		end)
		while node and node.ClassName ~= "TextButton" do
			node = node.Parent
		end
		assert(node, "ligne introuvable")
		w.fire(node, "Activated")
		w.avance(0.5)
	end
end

scene("informateur_liste", function(w)
	monte(w, etat("aureval", SU, VENTES))
end)
scene("informateur_loin", function(w)
	monte(w, etat(nil, {}, {}))
end)
scene("informateur_su", fiche("info_nom_route"))
scene("informateur_boss", fiche("info_nom_boss"))
scene("informateur_raconter", fiche("info_vente_faille"))
return noms
