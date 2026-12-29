--!nocheck
-- Passe l'écran de l'ouverture au contrôle de l'interface (tools/interface/controle.luau, sans le modifier) : toutes les
-- tailles, les deux langues, chaque état. Usage : lune run tools/ouverture/controler_ecran [taille]
local process = require("@lune/process")

local Controle = require("../interface/controle")
local Faux = require("../interface/faux_roblox")
local Scenes = require("../interface/scenes")

local ETATS = {
	{
		"noir",
		function(e, l)
			e.texte("phrase", l("ouv_question"), 60)
			e.coin("ouv_calme_oui", function() end)
		end,
		couvert = true,
	},
	{
		"marche_et_replique",
		function(e, l)
			e.texte("replique", l("ouv_nils_ici"), 60, l("ouv_nom_nils"))
			e.geste({ texte = l("ouv_geste_marcher"), touche = "WASD", bouton = false })
		end,
	},
	{
		"maitre_et_prendre",
		function(e, l)
			e.texte("replique", l("ouv_haldren_lanterne"), 60, l("ouv_nom_haldren"))
			e.geste({ texte = l("ouv_geste_prendre"), touche = "E", bouton = true })
		end,
	},
	{
		"rubans",
		function(e)
			e.rubans({ "famille", "ami", "animal", "personne" }, function() end)
		end,
		fenetre = true,
	},
	{
		"esquive",
		function(e, l)
			e.texte("replique", l("ouv_nils_aide"), 60, l("ouv_nom_nils"))
			e.geste({ texte = l("ouv_geste_esquiver"), touche = "Q", bouton = true })
		end,
	},
	{
		"phrase_doree_et_main",
		function(e, l)
			e.texte("or", l("ouv_pas_toi"), 60)
			e.geste({ texte = l("ouv_geste_fermer"), touche = "E", bouton = true, tenir = true })
			e.avancement(0.6)
		end,
	},
	{
		"compte",
		function(e, l)
			e.texte("compte", l("ouv_compte", "12 345 678", "12 345 679e"), 60)
			e.coin("ouv_passer", function() end)
		end,
	},
	{
		-- Scène rejouée : le bouton « Passer » reste au coin pendant les répliques.
		"replique_et_passer",
		function(e, l)
			e.coin("ouv_passer", function() end)
			e.texte("replique", l("ouv_haldren_lanterne"), 60, l("ouv_nom_haldren"))
			e.geste({ texte = l("ouv_geste_prendre"), touche = "E", bouton = true })
		end,
	},
	{
		"titre",
		function(e, l)
			e.texte("titre", l("ouv_titre"), 60)
		end,
	},
	{
		"matin",
		function(e, l)
			e.texte("replique", l("ouv_haldren_main"), 60, l("ouv_nom_haldren"))
			e.geste({ texte = l("ouv_geste_lever"), touche = "E", bouton = true })
		end,
	},
}

local voulue = process.args[1]
local total = 0
for _, ecran in Scenes.ecrans do
	if voulue ~= nil and voulue ~= ecran.name then
		continue
	end
	for _, langue in { "fr", "en" } do
		for _, etat in ETATS do
			local w = Faux.monde(ecran)
			w.langue = langue
			w.retouches["src/shared/data/Strings.lua"] = function(strings)
				strings.setLanguage(langue)
			end
			w.fait(function()
				local e = w.module("src/client/ui/OuvertureEcran.lua")
				e.ouvrir()
				if not etat.couvert then
					e.voiler(0, 0.1)
				end
				etat[2](e, e.lire)
			end)
			w.avance(2, 0.1)
			assert(#w.errors == 0, w.errors[1])
			local fautes = Controle.fautes(
				w,
				{ name = etat[1], fenetre = etat.fenetre, run = function() end },
				Faux
			)
			local vus = Controle.affiches(w)
			assert(#vus > 1, etat[1] .. " n'affiche rien")
			for _, faute in fautes do
				total += 1
				print(`{ecran.name} {langue} {etat[1]} : {faute}`)
			end
		end
	end
end
print(`{total} faute(s), {#Scenes.ecrans} tailles, 2 langues, {#ETATS} états`)
if total > 0 then
	process.exit(1)
end
