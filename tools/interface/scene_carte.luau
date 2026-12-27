--!nocheck
-- Scènes de la carte (agent `carte_ui`), jouées dans le monde de la balade : minicarte, marque et grande carte seules.
-- Chargé par tools/interface/controler_carte.luau.
local LIEUX = {
	{ id = "val_place", x = -235, z = 7135 },
	{ id = "val_forge", x = -62, z = 7036 },
	{ id = "colosse", x = -190, z = 7330 },
	{ id = "riviere_festival", x = -455, z = 6755 },
	{ id = "bois_aube", x = -2085, z = 6215 },
}

local liste = {}
local function scene(nom, jouer, options)
	local entree = options or {}
	entree.name, entree.run = nom, jouer
	table.insert(liste, entree)
end

local function page(w)
	return w.module("src/client/ui/CartePage.lua")
end

local function ouvre(w)
	w.reponses.VoyageLieux = LIEUX
	w.fait(function()
		page(w).ouvrir()
	end)
	w.avance(0.6)
end

local function cherche(w, test)
	for _, node in w.playerGui:GetDescendants() do
		if test(node) then
			return node
		end
	end
	error("élément introuvable")
end

local function touche(w, nom)
	w.fire(
		cherche(w, function(node)
			return node:IsA("GuiButton") and (node.Name == nom or node.Text == nom)
		end),
		"Activated"
	)
	w.avance(0.6)
end

-- Appui du doigt sur la carte, en parts de sa largeur et de sa hauteur.
local function doigt(w, u, v, duree)
	local surface = cherche(w, function(node)
		return node.Name == "Surface"
	end)
	local coin, taille = surface.AbsolutePosition, surface.AbsoluteSize
	local entree = {
		UserInputType = w.env.Enum.UserInputType.Touch,
		KeyCode = w.env.Enum.KeyCode.Unknown,
		Position = w.env.Vector3.new(coin.X + taille.X * u, coin.Y + taille.Y * v, 0),
	}
	w.fire(surface, "InputBegan", entree)
	w.avance(duree)
	w.fire(w.input, "InputEnded", entree)
	w.avance(0.3)
end

scene("balade", function() end, { vide = true })
scene("balade_tourne", function(w)
	w.player:SetAttribute("CarteTourne", true)
	w.avance(0.5)
end, { vide = true })
-- Noms les plus longs sous la minicarte : ils tiennent dans la largeur du rond.
for _, lieu in
	{ { "mouettes", -25300, 11950 }, { "mareval", -27450, 1000 }, { "auberge", -316, 7134 } }
do
	scene("balade_" .. lieu[1], function(w)
		local racine = w.character:FindFirstChild("HumanoidRootPart")
		w.placeInitiale = w.placeInitiale or racine.Position
		racine.Position = w.env.Vector3.new(lieu[2], 75, lieu[3])
		w.avance(1.2)
	end, { vide = true })
end
scene("roue", function(w)
	w.fait(function()
		w.module("src/client/ui/MarkMenu.lua").press("menu", 60, 100)
		w.module("src/client/ui/MarkMenu.lua").release()
	end)
	w.avance(1)
end, { menu = true })
scene("carte_ouverte", ouvre, { fenetre = true })
scene("carte_lieu_choisi", function(w)
	ouvre(w)
	touche(w, "Pastille_val_place")
end, { fenetre = true })
scene("carte_lieu_de_la_liste", function(w)
	ouvre(w)
	touche(w, w.nomDuBois)
end, { fenetre = true })
scene("carte_repere", function(w)
	ouvre(w)
	doigt(w, 0.35, 0.7, 0.1)
	assert(page(w).repere() ~= nil, "le toucher n'a pas posé de repère")
end, { fenetre = true })
scene("carte_continent", function(w)
	ouvre(w)
	for _ = 1, 9 do
		touche(w, "Moins")
	end
end, { fenetre = true })
scene("carte_pays", function(w)
	ouvre(w)
	for _ = 1, 3 do
		touche(w, "Moins")
	end
end, { fenetre = true })
scene("carte_tout_pres", function(w)
	ouvre(w)
	touche(w, "Moi")
	for _ = 1, 4 do
		touche(w, "Plus")
	end
end, { fenetre = true })
scene("carte_sans_lieu", function(w)
	w.reponses.VoyageLieux = {}
	w.fait(function()
		page(w).chercherLieux()
		page(w).ouvrir()
	end)
	w.avance(0.6)
end, { fenetre = true })
for _, raison in { "attente", "eau", "vide", "inconnu", "perso", "autre" } do
	scene("carte_refus_" .. raison, function(w)
		ouvre(w)
		touche(w, "Pastille_val_place")
		w.reponses.VoyageAller = { ok = false, reason = raison }
		touche(w, "YAller")
		w.avance(0.6)
		assert(page(w).estOuverte(), "la carte s'est fermée malgré le refus")
	end, { fenetre = true })
end
scene("carte_en_route", function(w)
	ouvre(w)
	touche(w, "Pastille_val_place")
	-- Le serveur ne répond pas encore : le voile reste.
	w.reponses.VoyageAller = function()
		w.env.task.wait(2)
		return { ok = true }
	end
	touche(w, "YAller")
end, { fenetre = true })
scene("carte_arrivee", function(w)
	ouvre(w)
	touche(w, "Pastille_val_place")
	w.reponses.VoyageAller = { ok = true }
	touche(w, "YAller")
	w.avance(1.5)
	assert(not page(w).estOuverte(), "la carte est restée ouverte à l'arrivée")
end, { vide = true })
scene("carte_appui_long", function(w)
	ouvre(w)
	w.reponses.VoyageAller = { ok = true }
	doigt(w, 0.35, 0.7, 0.9)
	w.avance(1.5)
	assert(not page(w).estOuverte(), "l'appui long n'a pas emmené le joueur")
end, { vide = true })
scene("carte_glisser", function(w)
	ouvre(w)
	local function place()
		return cherche(w, function(node)
			return node.Name == "Point_lieu" -- le premier lieu : la place du village
		end).AbsolutePosition.X
	end
	local surface = cherche(w, function(node)
		return node.Name == "Surface"
	end)
	local coin = surface.AbsolutePosition
	local entree = { UserInputType = w.env.Enum.UserInputType.Touch }
	entree.KeyCode = w.env.Enum.KeyCode.Unknown
	entree.Position = w.env.Vector3.new(coin.X + 120, coin.Y + 120, 0)
	local avant = place()
	w.repereAvant = page(w).repere()
	w.fire(surface, "InputBegan", entree)
	entree.Position = w.env.Vector3.new(coin.X + 90, coin.Y + 120, 0)
	w.fire(w.input, "InputChanged", entree)
	w.fire(w.input, "InputEnded", entree)
	w.avance(0.2)
	assert(place() < avant - 20, "la carte n'a pas suivi le doigt")
	assert(page(w).repere() == w.repereAvant, "un glissement a posé un repère")
end, { fenetre = true })

-- Remet la balade au repos entre deux scènes.
local function repos(w)
	w.avance(4)
	w.fait(function()
		w.pages.dismiss()
	end)
	w.player:SetAttribute("CarteTourne", nil)
	w.reponses.VoyageAller = nil
	if w.placeInitiale ~= nil then
		w.character:FindFirstChild("HumanoidRootPart").Position = w.placeInitiale
	end
	w.avance(0.5)
end

return { liste = liste, repos = repos, lieux = LIEUX }
