--!nocheck
-- Contrôle de l'écran de la forge en cinq gestes, avec le vrai déroulé du serveur (ForgeSeance) derrière les remotes.
-- Usage : lune run tools/forge/controler [taille|tout] [fr|en|tout] [scène]
local process = require("@lune/process")

local Faux = require("../interface/faux_roblox")
local pack = require("../../src/shared/data/textes/Forge")
local monde = Faux.monde
Faux.monde = function(ecran)
	local world = monde(ecran)
	-- Les textes de la forge ne sont pas encore dans StringsExtra : on les y ajoute pour le contrôle.
	world.retouches["src/shared/data/StringsExtra.lua"] = function(extra)
		for key, text in pack.fr do
			extra.fr[key] = text
		end
		for key, text in pack.en do
			extra.en[key] = text
		end
	end
	-- Le corps et les outils en 3D dépassent le faux moteur (poses vérifiées par tools/forge/apercu) : on les
	-- remplace par des doubles, ce contrôle ne regarde que l'écran.
	world.retouches["src/client/controllers/ForgeScene.lua"] = function(scene)
		scene.ouvrir = function(character)
			return { character = character, chaleur = 0 }
		end
		scene.attendre = function(s, etape)
			s.geste = etape
		end
		scene.chauffer = function(s, chaleur)
			s.chaleur = chaleur
		end
		scene.tour = function()
			world.env.task.wait(0.3)
			return true
		end
		scene.arreter = function() end
		scene.active = function()
			return nil
		end
	end
	return world
end

local Scenes = require("../interface/scenes")
local Audit = require("../interface/audit")

-- Un sac rempli de matières aux noms longs, et tous les feux : le cas le plus chargé.
local PLEIN = {
	fer_brut = 999,
	bois_cendre = 999,
	cuir_tanne = 12,
	braise_pure = 999,
	lingot_lingot_d_alliage_d_aube = 128,
	lingot_lingot_d_acier_trempe = 44,
	["fer_brut@legendaire"] = 9,
	bois_bois_de_bouleau_de_l_antique_couronne = 12,
}
local FEUX = {
	{
		id = "seve",
		code = "b",
		points = { souplesse = 2, durete = -1, eclat = -1 },
		fr = "Sève",
		en = "Sap",
	},
	{
		id = "mer",
		code = "c",
		points = { durete = 2, eclat = -2 },
		fr = "Eau de mer",
		en = "Seawater",
	},
	{
		id = "vase",
		code = "d",
		points = { poids = 2, tranchant = -1, eclat = -1 },
		fr = "Vase noire",
		en = "Black mud",
	},
}

local function atelier(w, plein)
	local function m(path)
		return w.module("src/shared/" .. path .. ".lua")
	end
	local data = m("logic/DataSchema").new(m("data/PlayerDefaults")).default(0)
	data.materials = if plein then table.clone(PLEIN) else { fer_brut = 8, bois_cendre = 4 }
	if plein then
		data.mentor.techniques = { "feu_seve", "feu_mer", "feu_vase" }
	end
	local n = 0
	local seance = m("logic/ForgeSeance").new({
		regles = m("logic/ForgeGestes").new(FEUX),
		forge = m("logic/Forge").new(m("data/EquipmentData")),
		weapons = m("data/WeaponCatalog").weapons,
		data = function()
			return data
		end,
		lieu = function()
			return "val_daube"
		end,
		effective = function()
			return 0
		end,
		artisan = function()
			return "Aldebert_de_Hautecombe"
		end,
		texte = function(cle)
			return pack[w.langue][cle]
		end,
		filtrer = function(_, t)
			return if t == "Vilain" then "######" else t
		end,
		maintenant = function()
			return w.horloge
		end,
		jour = function()
			return 20448
		end,
		rng = function()
			return 0.9999
		end,
		uid = function()
			n += 1
			return "arme-" .. n
		end,
		decrireFeu = function(id)
			for _, feu in FEUX do
				if feu.id == id then
					return feu[w.langue]
				end
			end
			return nil
		end,
	})
	w.reponses.Forge5Ouvrir = function()
		return seance.ouvrir("j")
	end
	w.reponses.Forge5Choisir = function(r, c)
		return seance.choisir("j", r, c)
	end
	w.reponses.Forge5Valider = function(e)
		return seance.valider("j", e)
	end
	w.reponses.Forge5Finir = function(t, s, x)
		return seance.finir("j", t, s, x)
	end
	return data, seance
end

local function ecran(w)
	return w.playerGui:FindFirstChild("ForgeAtelier")
end
local function cherche(w, nom)
	local gui = ecran(w)
	for _, node in if gui then gui:GetDescendants() else {} do
		if node.Name == nom then
			return node
		end
	end
	return nil
end
local function touche(w, nom)
	local node = cherche(w, nom)
	assert(node, "introuvable : " .. nom)
	w.fire(node, "Activated")
	w.avance(0.3)
end

local function ouvre(w, plein)
	local controller = w.module("src/client/controllers/ForgeController.lua")
	w.fait(function()
		controller.start()
		controller.fermer()
	end)
	local data = atelier(w, plein)
	w.fait(function()
		w.env.task.spawn(controller.ouvrir)
	end)
	w.avance(2.5)
	assert(ecran(w), "l'écran ne s'ouvre pas")
	return data, controller
end

-- Prend toujours la première carte, fait les gestes, s'arrête à l'étape voulue.
local function jusqua(w, etape)
	for _ = 1, 30 do
		if cherche(w, "Onglet_nom") then
			break
		end
		local titre = cherche(w, "Tete"):FindFirstChildOfClass("TextLabel").Text
		if titre == pack[w.langue]["forge5_etape_" .. etape] and cherche(w, "Choix").Visible then
			return
		end
		if cherche(w, "Geste"):GetAttribute("Inactive") then
			touche(w, "Carte2")
		else
			touche(w, "Geste")
			w.avance(12)
		end
	end
end

local noms = {}
local function scene(nom, run)
	table.insert(noms, nom)
	table.insert(Scenes.liste, { name = nom, run = run, fenetre = true })
end
scene("forge5_premiere", function(w)
	ouvre(w, false)
end)
scene("forge5_matieres", function(w)
	ouvre(w, true)
	touche(w, "Onglet_metal")
end)
scene("forge5_coeur", function(w)
	ouvre(w, true)
	touche(w, "Onglet_coeur")
	touche(w, "Carte1")
	touche(w, "Onglet_coeur")
end)
scene("forge5_chauffe", function(w)
	ouvre(w, false)
	jusqua(w, "chauffer")
end)
scene("forge5_marteau", function(w)
	ouvre(w, false)
	jusqua(w, "frapper")
	touche(w, "Carte1")
	touche(w, "Geste")
	assert(cherche(w, "Marteau").Visible, "pas de marteau")
end)
scene("forge5_facon", function(w)
	ouvre(w, false)
	jusqua(w, "frapper")
end)
scene("forge5_bain", function(w)
	ouvre(w, true)
	jusqua(w, "tremper")
	touche(w, "Onglet_feu")
end)
scene("forge5_nom", function(w)
	ouvre(w, false)
	jusqua(w, "finir")
	touche(w, "Carte2")
end)
scene("forge5_nom_refuse", function(w)
	ouvre(w, false)
	jusqua(w, "finir")
	touche(w, "Carte2")
	local box = cherche(w, "Saisie")
	box.Text = "Vilain"
	w.fire(box, "FocusLost")
	w.avance(0.3)
	touche(w, "Geste")
end)
scene("forge5_recommencer", function(w)
	local data = ouvre(w, false)
	jusqua(w, "frapper")
	touche(w, "Recommencer")
	w.avance(1)
	assert(cherche(w, "Onglet_arme") or cherche(w, "Carte1"), "pas revenu au choix")
	assert(not cherche(w, "Recommencer").Visible, "bouton resté")
	assert(data.materials.fer_brut == 8, "matières prises")
end)
scene("forge5_resultat", function(w)
	local data, controller = ouvre(w, false)
	jusqua(w, "finir")
	touche(w, "Carte2")
	touche(w, "Carte1")
	touche(w, "Geste")
	w.avance(12)
	assert(cherche(w, "Resultat"), "pas de résultat")
	assert(next(data.items), "pas d'arme")
	assert(data.materials.fer_brut < 8, "matières non prises")
	assert(controller.estOuvert(), "écran fermé trop tôt")
end)

local size, language, only = process.args[1], process.args[2], process.args[3]
if process.env.DUMP then
	-- Rectangles d'une scène en JSON, pour tools/forge/ecran.py.
	local serde = require("@lune/serde")
	local fs = require("@lune/fs")
	Audit.lance(size, language, only, function(world, _, e)
		world.layout()
		local out = { w = e.width, h = e.height, items = {} }
		for _, entry in world.ecrans do
			if entry.gui.Name == "ForgeAtelier" then
				for _, item in entry.items do
					local n = item.node
					local c = n.BackgroundColor3
					local t = if item.text then n.TextColor3 else nil
					table.insert(out.items, {
						r = { item.rect.x0, item.rect.y0, item.rect.x1, item.rect.y1 },
						k = { item.clip.x0, item.clip.y0, item.clip.x1, item.clip.y1 },
						bg = { c.R, c.G, c.B },
						a = n.BackgroundTransparency,
						text = if item.text then n.Text else nil,
						size = if item.text then n.TextSize else nil,
						al = if item.text then n.TextXAlignment.Name else nil,
						fg = if t then { t.R, t.G, t.B } else nil,
					})
				end
			end
		end
		fs.writeFile(process.env.DUMP, serde.encode("json", out))
	end)
	return
end
local count = 0
for _, nom in noms do
	if only == nil or only == nom then
		for _, row in Audit.lance(size, language, nom) do
			print(`== {row.ecran} {row.langue} {row.scene}`)
			for _, line in row.fautes do
				count += 1
				print("   " .. line)
			end
		end
	end
end
print(`{count} faute(s)`)
if count > 0 then
	process.exit(1)
end
