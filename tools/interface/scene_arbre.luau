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
		local player = w.module("src/client/controllers/State.lua").player
		player.level, player.converti = niveau, true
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

-- La page du personnage d'un profil converti renvoie à l'arbre : plus de saisie ni de réattribution.
scene("arbre_personnage", function(w)
	monte(w, vue({}, 2), 2)
	w.fait(function()
		w.pages.open("character")
	end)
	w.avance(0.8)
	for _, e in w.controle.affiches(w) do
		assert(not e.node:IsA("TextBox"), "saisie de points encore affichée")
	end
	toucher(w, w.texte("arbre_ouvrir"))
	assert(w.pages.current() == "arbre", "le bouton n'ouvre pas l'arbre")
end)

-- Niveau 1, arbre vide : le premier anneau est à l'écran, un toucher montre le gain et le bouton.
scene("arbre_premier", function(w)
	monte(w, vue({}, 1), 1)
	toucher(w, w.texte("arbre_proche"))
	toucher(w, w.texte("arbre_recentrer"))
	local toile
	for _, e in w.controle.affiches(w) do
		if e.node.Name == "Toile" then
			toile = e.node
		end
	end
	local cadre = toile.AbsolutePosition
	local bas = cadre.Y + toile.AbsoluteSize.Y
	local premier
	for _, e in w.controle.affiches(w) do
		local n = e.node
		if n:IsA("TextButton") and n.Parent.Parent and n.Parent.Parent.Name == "Toile" then
			local y = n.AbsolutePosition.Y
			if
				y + n.AbsoluteSize.Y <= bas and (premier == nil or y > premier.AbsolutePosition.Y)
			then
				premier = n
			end
		end
	end
	w.fire(premier, "Activated")
	w.avance(0.3)
	local achat = false
	for _, e in w.controle.affiches(w) do
		if e.node:IsA("TextLabel") and e.node.Text == w.texte("arbre_acheter") then
			achat = true
		end
	end
	assert(achat, "aucun nœud du premier anneau achetable à l'écran")
end)

-- Montée de niveau : trois lignes, la pastille sur la marque, aucune fenêtre ouverte.
scene("arbre_niveau", function(w)
	local State = w.module("src/client/controllers/State.lua")
	w.fait(function()
		w.pages.close()
		local player = table.clone(w.donnees.player)
		player.converti, player.pointsArbre, player.level = true, 0, player.level
		w.reponses.GetPlayerState = player
		State.start()
	end)
	w.avance(0.5)
	w.fait(function()
		local player = table.clone(w.reponses.GetPlayerState)
		player.level += 1
		player.pointsArbre = 1
		w.reponses.GetPlayerState = player
		State.start()
	end)
	w.avance(3, 0.15)
	local annonce = false
	for _, e in w.controle.affiches(w) do
		if
			e.node:IsA("TextLabel")
			and e.node.Text == string.format(w.texte("arbre_niveau_point"), 1)
		then
			annonce = true
		end
	end
	assert(annonce, "pas d'annonce de montée de niveau")
	assert(w.pages.current() == nil, "une fenêtre s'est ouverte")
end)
Scenes.liste[#Scenes.liste].fenetre = false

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

-- Une technique prise : la fiche nomme la compétence et dit dans quelle case elle est.
scene("arbre_technique", function(w)
	local list = {}
	for anneau = 1, 6 do
		table.insert(list, `{anneau}.1.2`)
	end
	monte(w, vue(list, 30), 30)
	toucher(w, w.texte("arbre_proche"))
	toucher(w, w.texte("arbre_recentrer"))
	-- La case dépend de la classe du joueur d'essai : n'importe laquelle des quatre.
	local function lu()
		for _, e in w.controle.affiches(w) do
			for case = 1, 4 do
				local attendu = string.format(w.texte("arbre_tech_case"), case)
				if e.node:IsA("TextLabel") and e.node.Text == attendu then
					return true
				end
			end
		end
		return false
	end
	-- « Recentrer » met le dernier nœud pris (la technique 6.1.2) au milieu de la toile.
	local toile
	for _, e in w.controle.affiches(w) do
		if e.node.Name == "Toile" then
			toile = e.node
		end
	end
	local milieu = toile.AbsolutePosition + toile.AbsoluteSize / 2
	local centre, proche = nil, math.huge
	for _, e in w.controle.affiches(w) do
		local n = e.node
		if n:IsA("TextButton") and n.Parent.Parent and n.Parent.Parent.Name == "Toile" then
			local ecart = (n.AbsolutePosition + n.AbsoluteSize / 2 - milieu).Magnitude
			if ecart < proche then
				centre, proche = n, ecart
			end
		end
	end
	w.fire(centre, "Activated")
	w.avance(0.3)
	assert(lu(), "la fiche de la technique ne dit pas sa case")
end)

return noms
