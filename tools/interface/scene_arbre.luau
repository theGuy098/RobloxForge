--!nocheck
-- Scènes de la page de l'arbre de la marque. Chargé par tools/interface/controler_arbre.luau.
local Scenes = require("./scenes")

-- Un arbre déjà bien avancé : deux branches jusqu'à l'anneau 24, plus la clef de la première.
local function noeuds()
	local list = {}
	for anneau = 1, 25 do
		table.insert(list, `{anneau}.1.2`)
	end
	for anneau = 1, 12 do
		table.insert(list, `{anneau}.2.1`)
	end
	return list
end

local function monte(w, vue, niveau)
	w.reponses.ArbreEtat = { ok = true, vue = vue }
	w.fait(function()
		if not w.arbrePret then
			w.arbrePret = true
			local gui = w.playerGui:FindFirstChild("Hud")
			local page = w.module("src/client/ui/pages/ArbrePage.lua")
			w.pages.register(gui, page.id, page.titleKey, page.build)
			page.start()
		end
		w.module("src/client/controllers/State.lua").player.level = niveau
	end)
	w.fait(function()
		w.pages.open("arbre")
	end)
	w.avance(0.8)
end

local function vue(list, niveau)
	return { noeuds = list, niveau = niveau, ecus = 999999, prixTout = 98765, prixBranche = 29630 }
end

local function toucher(w, texte)
	for _, e in w.controle.affiches(w) do
		if e.node:IsA("GuiButton") and e.node.Text == texte then
			w.fire(e.node, "Activated")
			w.avance(0.5)
			return
		end
	end
	error("bouton absent : " .. texte)
end

local noms = {}
local function scene(name, run)
	table.insert(noms, name)
	table.insert(Scenes.liste, { name = name, run = run, fenetre = true, page = "arbre" })
end

-- Les scènes se suivent dans le même monde : la page garde sa sélection et son zoom.
scene("arbre_noeud", function(w)
	monte(w, vue(noeuds(), 300), 300)
end)
scene("arbre_region", function(w)
	monte(w, vue(noeuds(), 300), 300)
	toucher(w, w.texte("arbre_region"))
end)
scene("arbre_ciel", function(w)
	monte(w, vue(noeuds(), 300), 300)
	toucher(w, w.texte("arbre_ciel"))
end)
scene("arbre_choix_dette", function(w)
	monte(w, vue(noeuds(), 300), 10)
	toucher(w, w.texte("arbre_proche"))
	toucher(w, w.texte("arbre_recentrer"))
end)

-- L'achat par appui maintenu : un appui court ne fait rien, un appui long envoie l'identifiant du nœud.
scene("arbre_achat", function(w)
	monte(w, vue({ "1.1.2" }, 300), 300)
	local achats = {}
	w.reponses.ArbreAcheter = function(id)
		table.insert(achats, id)
		return { ok = true, vue = vue({ "1.1.2", id }, 300) }
	end
	toucher(w, w.texte("arbre_proche"))
	toucher(w, w.texte("arbre_recentrer"))
	local function appui(duree)
		local bouton
		for _, e in w.controle.affiches(w) do
			local enfant = e.node:IsA("TextButton") and e.node:FindFirstChildOfClass("TextLabel")
			if enfant and enfant.Text == w.texte("arbre_acheter") then
				bouton = e.node
			end
		end
		if bouton == nil then
			return
		end
		local doigt = {
			UserInputType = w.env.Enum.UserInputType.Touch,
			Position = w.env.Vector3.new(0, 0, 0),
			Changed = {
				Connect = function()
					return { Disconnect = function() end }
				end,
			},
		}
		w.fire(bouton, "InputBegan", doigt)
		w.avance(duree)
		w.fire(bouton, "InputEnded", doigt)
		w.avance(0.3)
	end
	-- Un voisin du nœud acquis : un nœud visible qui fait apparaître le bouton d'achat.
	for _, e in w.controle.affiches(w) do
		local parent = e.node.Parent
		if e.node:IsA("TextButton") and parent.Parent and parent.Parent.Name == "Toile" then
			w.fire(e.node, "Activated")
			w.avance(0.3)
			appui(0.2)
			assert(#achats == 0, "un appui court a acheté")
			appui(1)
			if #achats > 0 then
				break
			end
		end
	end
	assert(#achats == 1, "achat par appui maintenu : " .. #achats)
end)

return noms
