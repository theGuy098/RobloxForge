--!nocheck
-- Scènes du profil `tranche` (agent `ecrans`) : tous ses drapeaux allumés, les éléments de l'écran montés ensemble.
-- Chargé par tools/interface/controler_tranche.luau ; ne touche ni à scenes.luau ni au jeu.
local Faux = require("./faux_roblox")
local Scenes = require("./scenes")

local CONFIG = "src/shared/data/ServerConfig.lua"
local EXTRA = "src/shared/data/StringsExtra.lua"
-- Textes que la place n'inscrit peut-être pas encore dans StringsExtra.
local PACKS = { "Recolte", "RetoursCombat", "PageUnique", "Forge", "Arbre" }
local packs = {}
for _, name in PACKS do
	packs[name] = require("../../src/shared/data/textes/" .. name)
end

-- Scenes.ouvre pose sa propre retouche de ServerConfig : la nôtre (les drapeaux de `tranche`) passe après elle.
local monde = Faux.monde
Faux.monde = function(ecran)
	local world = monde(ecran)
	local function tranche(config)
		for _, name in config.profiles.tranche.features do
			config.features[name] = true
		end
	end
	-- Un relais vide : chaque pose passe par __newindex, même la deuxième (un simple metatable la laisserait passer).
	local poses = {}
	world.retouches = setmetatable({}, {
		__index = poses,
		__newindex = function(_, path, f)
			poses[path] = if path == CONFIG
				then function(config)
					f(config)
					tranche(config)
				end
				else f
		end,
	})
	world.retouches[CONFIG] = function() end
	world.retouches[EXTRA] = function(extra)
		for _, pack in packs do
			for key, text in pack.fr do
				extra.fr[key] = text
			end
			for key, text in pack.en do
				extra.en[key] = text
			end
		end
	end
	-- Le corps et les outils 3D de la forge dépassent le faux moteur (comme dans tools/forge/controler) : des doubles.
	world.retouches["src/client/controllers/ForgeScene.lua"] = function(forge)
		forge.ouvrir = function(character)
			return { character = character, chaleur = 0 }
		end
		forge.attendre = function(etat, etape)
			etat.geste = etape
		end
		forge.chauffer = function(etat, chaleur)
			etat.chaleur = chaleur
		end
		forge.tour = function()
			world.env.task.wait(0.3)
			return true
		end
		forge.arreter = function() end
		forge.active = function()
			return nil
		end
	end
	-- Le bouton « Pêcher » dépend du relief : la scène dit elle-même s'il y a de l'eau devant.
	world.retouches["src/shared/logic/Peche.lua"] = function(peche)
		peche.findWater = function()
			return if world.eau then {} else nil
		end
	end
	-- Les écoutes de CombatController, pour pouvoir annoncer un ultime et un compteur de coups.
	world.ecoutes = {}
	world.retouches["src/client/controllers/combat/CombatController.lua"] = function(controller)
		local onChange = controller.onChange
		controller.onChange = function(listener)
			table.insert(world.ecoutes, listener)
			onChange(listener)
		end
	end
	world.retouches[EXTRA] = function(extra)
		for _, pack in packs do
			for key, text in pack.fr do
				extra.fr[key] = text
			end
			for key, text in pack.en do
				extra.en[key] = text
			end
		end
	end
	return world
end

local BOSS = "Morvane, la Reine des Braises éteintes"

-- Ce que init.client démarre pour `tranche` et que scenes.luau ne démarre pas.
local function complete(w)
	if w.tranche then
		return
	end
	w.tranche = true
	local config = w.module(CONFIG)
	for _, name in config.profiles.tranche.features do
		assert(config.features[name] == true, "drapeau de tranche éteint : " .. name)
	end
	for _, name in { "RetoursCombatController", "RecolteController" } do
		w.fait(function()
			w.module("src/client/controllers/" .. name .. ".lua").start()
		end)
	end
end

local function pastille(w)
	w.layout()
	for _, node in w.playerGui:FindFirstChild("MarkMenu"):GetDescendants() do
		if node.Name == "Points" then
			return node.Visible
		end
	end
	return false
end

local noms = {}
local function scene(name, run, options)
	local entry = options or {}
	entry.name = "tranche_" .. name
	entry.run = function(w)
		complete(w)
		w.module("src/client/controllers/ForgeController.lua").fermer()
		w.character:SetAttribute("WeaponCategory", nil)
		w.eau = false
		-- Le panneau de récolte et le bouton de pêche ne se ferment pas avec Scenes.repos ; la chute du personnage
		-- remet le contrôleur au repos (geste en cours oublié).
		w.fire(w.player, "CharacterRemoving", w.character)
		run(w)
	end
	table.insert(noms, entry.name)
	table.insert(Scenes.liste, entry)
end

local function guide(w, hint)
	w.horsVue = true
	w.envoie("QuestState", w.donnees.questState(true, hint))
end

local INDICE = {
	id = "combat",
	title = "Apprendre à se battre avec l'arme de son choix",
	pc = "Cliquez pour attaquer, puis esquivez avec la touche A quand la créature se prépare à frapper.",
	touch = "Touchez Attaque, puis Esquive quand la créature se prépare à frapper.",
}

local function arme(w)
	-- scenes.luau pose une catégorie vide (categories[1].id n'existe pas) : sans ceci, CombatHud reste caché.
	local catalogue = w.module("src/shared/data/WeaponCatalog.lua")
	w.character:SetAttribute("WeaponCategory", catalogue.weapons[1].category)
	w.character:SetAttribute("Sheathed", false)
	w.player:SetAttribute("EnergyRatio", 0.5)
	w.humanoid.Health = 34
	w.fire(w.humanoid, "HealthChanged", 34)
end

local function boss(w)
	local box = w.env.Instance.new("Folder")
	box.Name = "Greybox"
	local part = w.env.Instance.new("Part")
	part.Position = w.env.Vector3.new(5, 5, 5)
	part.Size = w.env.Vector3.new(8, 10, 8)
	for key, value in
		{ Boss = true, Health = 1234567, MaxHealth = 2345678, Level = 128, DisplayName = BOSS }
	do
		part:SetAttribute(key, value)
	end
	part.Parent = box
	box.Parent = w.env.workspace
end

local function experience(w)
	local more = table.clone(w.donnees.player)
	more.xp += 123456
	w.envoie("StateChanged", more)
end

local function recharges(w)
	w.reponses.UseSkill = { ok = true, resource = 50, cooldown = 128 }
	w.reponses.UseArmorSkill = { ok = true, cooldown = 128 }
	for _, name in { "SkillBar", "ArmorSkillBar" } do
		for _, node in w.playerGui:FindFirstChild(name):GetDescendants() do
			if node:IsA("GuiButton") then
				w.fire(node, "Activated")
				w.avance(0.1)
			end
		end
	end
end

-- Exploration : rien que la marque, la minicarte et le nom du lieu.
scene("exploration", function() end, { vide = true })
-- Arme portée mais rangée : l'exploration ordinaire (Attaque et Esquive restent à l'écran, la minicarte aussi).
scene("arme_au_fourreau", function(w)
	-- Sans coup reçu : on attend la fin du combat de la scène précédente.
	local catalogue = w.module("src/shared/data/WeaponCatalog.lua")
	w.character:SetAttribute("WeaponCategory", catalogue.weapons[1].category)
	w.avance(30, 0.25)
end)
scene("arme_rangee_apres_combat", function(w)
	arme(w)
	w.avance(1)
	w.character:SetAttribute("Sheathed", true)
	w.avance(0.5)
end)
scene("guidage", function(w)
	guide(w)
	w.avance(1)
end)
scene("indice", function(w)
	guide(w, INDICE)
	w.avance(1.5)
end)
scene("combat", function(w)
	guide(w, INDICE)
	arme(w)
	recharges(w)
	w.avance(1.5)
end)
scene("combat_boss_butin", function(w)
	guide(w)
	arme(w)
	boss(w)
	w.avance(1)
	Scenes.butin(w)
	experience(w)
	w.avance(2.5)
end)
scene("combat_butin", function(w)
	arme(w)
	Scenes.butin(w)
	experience(w)
	w.avance(2.5)
end)
scene("experience", function(w)
	guide(w, INDICE)
	experience(w)
	w.avance(1)
end)

local function annonce(w)
	assert(#w.ecoutes > 0, "aucune écoute du combat")
	for _, listener in w.ecoutes do
		listener("combo", 128)
		listener("ultimate", "Jugement de la cloche fêlée")
	end
	w.avance(0.3)
end
scene("annonce_ultime", function(w)
	guide(w)
	arme(w)
	w.avance(1)
	annonce(w)
end)
scene("annonce_boss", function(w)
	arme(w)
	boss(w)
	w.avance(1)
	Scenes.butin(w)
	w.avance(1.5)
	recharges(w)
	annonce(w)
end)

-- Récolte : le gisement touché (appui court), puis le résultat.
local function recolte(w, reponse)
	w.reponses.RecolteCommencer = reponse
	local prompt = w.env.Instance.new("ProximityPrompt")
	prompt:SetAttribute("GatherId", "essai")
	prompt:SetAttribute("GatherKind", "mine")
	local service = w.env.game:GetService("ProximityPromptService")
	w.fire(service, "PromptTriggered", prompt, w.player)
end
local GESTE = { ok = true, duration = 30, width = 0.15, sweet = 0.6, token = "t" }
scene("recolte_geste", function(w)
	guide(w)
	recolte(w, GESTE)
	w.avance(1)
end)
scene("recolte_en_combat", function(w)
	arme(w)
	recolte(w, GESTE)
	w.avance(1)
end)
scene("recolte_refus", function(w)
	recolte(w, { ok = false, reason = "plafond" })
	w.avance(0.5)
end)
scene("peche_bouton", function(w)
	guide(w)
	arme(w)
	w.eau = true
	w.avance(1)
end)
scene("peche_bouton_au_calme", function(w)
	guide(w)
	w.eau = true
	w.avance(1)
end)
scene("peche_panneau", function(w)
	guide(w)
	w.fait(function()
		w.module("src/client/controllers/RecolteController.lua").openFishing()
	end)
	w.avance(1)
end)
scene("peche_en_combat", function(w)
	arme(w)
	w.fait(function()
		w.module("src/client/controllers/RecolteController.lua").openFishing()
	end)
	w.envoie("PecheEtat", { phase = "combat", tension = 0.6, fatigue = 0.4 })
	w.avance(1)
end)

-- Arbre de la marque : pastille de points sur la marque, annonce de montée de niveau, page.
local function marque(w, niveau, points)
	local player = table.clone(w.donnees.player)
	player.converti, player.level, player.pointsArbre = true, niveau, points
	w.envoie("StateChanged", player)
	w.avance(0.2)
end
scene("pastille", function(w)
	guide(w)
	marque(w, 128, 128)
	w.avance(1)
	-- Au bureau il n'y a pas de bouton de marque, donc pas de pastille.
	assert(not w.options.touch or pastille(w), "pas de pastille sur la marque")
end)
scene("niveau_gagne", function(w)
	guide(w, INDICE)
	marque(w, 127, 0)
	marque(w, 128, 3)
	w.avance(2, 0.15)
end)
scene("niveau_gagne_en_combat", function(w)
	arme(w)
	boss(w)
	marque(w, 127, 0)
	marque(w, 128, 3)
	w.avance(2, 0.15)
end)
scene("arbre", function(w)
	local noeuds = {}
	for anneau = 1, 12 do
		table.insert(noeuds, `{anneau}.1.2`)
	end
	w.reponses.ArbreEtat = {
		ok = true,
		vue = {
			noeuds = noeuds,
			niveau = 128,
			ecus = 999999,
			prixTout = 98765,
			prixBranche = 29630,
		},
	}
	marque(w, 128, 116)
	w.fait(function()
		w.pages.open("arbre")
	end)
	w.avance(0.8)
end, { fenetre = true, page = "arbre" })

-- Forge en cinq gestes, avec le vrai déroulé du serveur (ForgeSeance) derrière les remotes.
local function atelier(w)
	local function m(path)
		return w.module("src/shared/" .. path .. ".lua")
	end
	local data = m("logic/DataSchema").new(m("data/PlayerDefaults")).default(0)
	data.materials = { fer_brut = 999, bois_cendre = 999, cuir_tanne = 12, braise_pure = 999 }
	local n = 0
	local seance = m("logic/ForgeSeance").new({
		regles = m("logic/ForgeGestes").new({}),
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
			return packs.Forge[w.langue][cle]
		end,
		filtrer = function(_, texte)
			return texte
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
		decrireFeu = function()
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
end

local function dans(w, nom)
	local gui = w.playerGui:FindFirstChild("ForgeAtelier")
	for _, node in if gui then gui:GetDescendants() else {} do
		if node.Name == nom then
			return node
		end
	end
	return nil
end
local function toucher(w, nom)
	local node = assert(dans(w, nom), "introuvable : " .. nom)
	w.fire(node, "Activated")
	w.avance(0.3)
end
local function forge(w, etape)
	-- Pas de forge en plein combat : on attend que celui de la scène précédente soit fini.
	w.avance(30, 0.25)
	local controller = w.module("src/client/controllers/ForgeController.lua")
	w.fait(function()
		controller.start()
		controller.fermer()
	end)
	atelier(w)
	w.fait(function()
		w.env.task.spawn(controller.ouvrir)
	end)
	w.avance(2.5)
	assert(w.playerGui:FindFirstChild("ForgeAtelier"), "la forge ne s'ouvre pas")
	for _ = 1, 30 do
		if etape == nil or (dans(w, "Onglet_nom") and etape == "finir") then
			break
		end
		local titre = dans(w, "Tete"):FindFirstChildOfClass("TextLabel").Text
		if
			titre == packs.Forge[w.langue]["forge5_etape_" .. etape] and dans(w, "Choix").Visible
		then
			break
		end
		if dans(w, "Geste"):GetAttribute("Inactive") then
			toucher(w, "Carte2")
		else
			toucher(w, "Geste")
			w.avance(12)
		end
	end
end
local function ferme(w)
	w.fait(function()
		w.module("src/client/controllers/ForgeController.lua").fermer()
	end)
end
local function forgeScene(nom, etape, ensuite)
	scene(nom, function(w)
		guide(w, INDICE)
		forge(w, etape)
		if ensuite then
			ensuite(w)
		end
	end, { fenetre = true })
end
forgeScene("forge_matieres")
forgeScene("forge_marteau", "frapper", function(w)
	toucher(w, "Carte1")
	toucher(w, "Geste")
	assert(dans(w, "Marteau").Visible, "pas de marteau")
end)
forgeScene("forge_resultat", "finir", function(w)
	toucher(w, "Carte2")
	toucher(w, "Carte1")
	toucher(w, "Geste")
	w.avance(12)
	assert(dans(w, "Resultat"), "pas de résultat")
end)
-- La forge refermée rend l'écran de jeu.
scene("forge_refermee", function(w)
	ferme(w)
	arme(w)
	w.avance(1)
end)

-- Une fenêtre : tout le reste s'efface.
local function copie(name, from)
	for _, other in Scenes.liste do
		if other.name == from then
			scene(name, function(w)
				guide(w, INDICE)
				arme(w)
				other.run(w)
			end, { fenetre = other.fenetre, menu = other.menu, page = other.page })
			return
		end
	end
	error("scène introuvable : " .. from)
end
copie("dialogue", "dialogue")
copie("dialogue_histoire", "dialogue_histoire")
copie("sac", "page_inventory")
copie("menu", "menu")

-- Ne reste que la liste de `tranche` : un seul monde par taille et par langue, pour tenir en une minute.
for index = #Scenes.liste, 1, -1 do
	if not table.find(noms, Scenes.liste[index].name) then
		table.remove(Scenes.liste, index)
	end
end

return noms
