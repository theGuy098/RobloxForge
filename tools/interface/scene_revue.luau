--!nocheck
-- Scènes des pages récentes (revue sur téléphone). Chargé par tools/interface/controler_revue.luau.
local Scenes = require("./scenes")

local PAGES = "src/client/ui/pages/"
local LONG = "Morvane_la_Longue"

local noms = {}
local function scene(name, run, page)
	table.insert(noms, name)
	table.insert(Scenes.liste, { name = name, run = run, fenetre = true, page = page })
end

local function touchable(node)
	while node and node.ClassName ~= "TextButton" do
		node = node.Parent
	end
	return node
end

-- Touche le bouton (ou la ligne) qui montre ce texte, en français ou en anglais.
local function touche(w, fr, en)
	local text = if w.langue == "en" then en or fr else fr
	local node = touchable(Scenes.trouve(w, function(n)
		return (n.ClassName == "TextLabel" or n.ClassName == "TextButton")
			and string.find(n.Text, text, 1, true) ~= nil
	end))
	assert(node, "texte introuvable : " .. text)
	w.fire(node, "Activated")
	w.avance(0.5)
end

local function ouvre(w, file, before)
	w.fait(function()
		local page = w.module(file)
		w.page = page
		if before then
			before(page)
		end
		w.pages.register(w.playerGui:FindFirstChild("Hud"), page.id, page.titleKey, page.build)
		if page.start then
			page.start()
		elseif page.hook then
			page.hook()
		end
	end)
	w.fait(function()
		w.pages.open(w.page.id)
	end)
	w.avance(1)
end

------------------------------------------------------------------------------------------ Étage de guilde
local function etage(w, change)
	w.fait(function()
		local HousePlan = w.module("src/shared/logic/HousePlan.lua")
		local EtageData = w.module("src/shared/data/EtageData.lua")
		local layout = HousePlan.empty(EtageData.tier)
		layout = HousePlan.place(layout, "table", { x = 2, z = 2 }, 0) or layout
		layout = HousePlan.place(layout, "lit", { x = 0, z = 0 }, 0) or layout
		w.plan = HousePlan.encode(layout)
		w.stock = {}
		for _, def in w.module("src/shared/data/HouseData.lua").items do
			for _, need in def.cost.materials do
				w.stock[need.id] = 99
			end
		end
	end)
	local state = {
		inside = true,
		own = true,
		guild = "g1",
		near = true,
		plan = w.plan,
		max = 60,
		ecus = 12500,
		materials = w.stock,
		box = { chaise = 2 },
		rights = { place = true, buy = true, invite = true, remove = true },
		invites = {},
		players = {
			{ id = 2, name = LONG, member = false, invited = false },
			{ id = 3, name = "Aubin", member = true, invited = false },
		},
	}
	if change then
		change(state)
	end
	w.reponses.EtageEtat = { ok = true, vue = state }
	w.reponses.EtagePoser = { ok = true, vue = state }
	w.reponses.EtageRetirer = { ok = true, vue = state }
	ouvre(w, PAGES .. "EtagePage.lua")
end

scene("etage_liste", function(w)
	etage(w)
end, "etage")
scene("etage_meuble", function(w)
	etage(w)
	touche(w, "Tu es à l'étage", "You are on the floor")
end, "etage")
scene("etage_pose", function(w)
	etage(w)
	touche(w, "Table", "Table")
	touche(w, "Placer", "Place")
end, "etage")
scene("etage_sans_guilde", function(w)
	etage(w, function(s)
		s.guild, s.inside, s.own, s.box, s.players = nil, false, false, {}, {}
	end)
end, "etage")

------------------------------------------------------------------------------------------ Projets de guilde
local function projets(w, answer)
	w.reponses.ProjetsGuildeEtat = answer
	ouvre(w, PAGES .. "ProjetsGuildePage.lua")
end
local function vue()
	return {
		ok = true,
		vue = {
			left = 260000,
			goal = "recolte",
			n = 420,
			target = 1500,
			reward = 2500,
			paid = false,
			boss = "donjon_phare_boss",
			level = 12,
			bossPaid = false,
			won = false,
			bossReward = 4000,
		},
	}
end
scene("projets_liste", function(w)
	projets(w, vue())
end, "projets")
scene("projets_fiche", function(w)
	projets(w, vue())
	touche(w, "Projet de la semaine", "This week's project")
end, "projets")
scene("projets_sans_guilde", function(w)
	projets(w, { ok = false, reason = "sans_guilde" })
end, "projets")

------------------------------------------------------------------------------------------ Guilde de joueurs
local function guilde(w, change)
	local state = {
		enGuilde = true,
		name = "Les Lanternes du Nord",
		level = 3,
		max = 20,
		rank = "chef",
		rights = { promote = true, kick = true, invite = true, bank = true, motd = true },
		members = {
			{ userId = 1, name = "Aubin", rank = "chef", me = true },
			{ userId = 2, name = LONG, rank = "recrue", online = true },
			{ userId = 3, name = "Perrine", rank = "officier" },
		},
		invitable = { { userId = 4, name = "Garin_44" } },
		invites = {},
		chest = true,
		bankEcus = 125000,
		bank = { { key = "material:lingot_fer", count = 320 } },
		bag = { { key = "material:lingot_fer", count = 12 } },
		ecus = 5400,
		leftEcus = 5000,
		leftItems = 200,
		pending = 0,
		motd = "Réunion au coffre samedi soir.",
	}
	if change then
		change(state)
	end
	w.reponses.GuildeJoueursEtat = { ok = true, vue = state }
	w.reponses.GuildeJoueursDeposer = { ok = true, vue = state }
	ouvre(w, PAGES .. "GuildeJoueursPage.lua")
end
scene("guilde_sans", function(w)
	guilde(w, function(s)
		s.enGuilde = false
		s.invites = { { guild = "g2", from = LONG, name = "Les Veilleurs" } }
	end)
end, "guildeJoueurs")
scene("guilde_membres", function(w)
	guilde(w)
end, "guildeJoueurs")
scene("guilde_membre_ouvert", function(w)
	guilde(w)
	touche(w, LONG)
end, "guildeJoueurs")
scene("guilde_coffre", function(w)
	guilde(w)
	touche(w, "Coffre", "Chest")
end, "guildeJoueurs")

------------------------------------------------------------------------------------------ Étals à louer
local function etals(w, change)
	local state = {
		town = "aureval",
		ecus = 4200,
		slots = 8,
		tax = 5,
		stalls = {
			{ id = "a", index = 1, rent = 500, taken = false, mine = false, listings = {} },
			{
				id = "b",
				index = 2,
				rent = 500,
				taken = true,
				mine = true,
				name = "Chez Aubin",
				days = 4,
				listings = {
					{ id = "l1", itemKey = "material:lingot_fer", quantity = 20, unitPrice = 45 },
				},
			},
			{
				id = "c",
				index = 3,
				rent = 500,
				taken = true,
				mine = false,
				name = "La Bonne Affaire du Gué",
				listings = {
					{ id = "l2", itemKey = "material:lingot_fer", quantity = 5, unitPrice = 60 },
				},
			},
		},
		bag = { { itemKey = "material:lingot_fer", count = 12 } },
		depot = {},
	}
	if change then
		change(state)
	end
	for _, remote in { "BoutiqueEtat", "BoutiqueAcheter", "BoutiqueRetirer" } do
		w.reponses[remote] = { ok = true, vue = state }
	end
	ouvre(w, PAGES .. "BoutiqueLoueePage.lua")
end
scene("etals_liste", function(w)
	etals(w)
end, "boutiques")
scene("etals_mien", function(w)
	etals(w)
	touche(w, "Chez Aubin")
end, "boutiques")
scene("etals_autre", function(w)
	etals(w)
	touche(w, "La Bonne Affaire")
end, "boutiques")
scene("etals_libre", function(w)
	etals(w)
	touche(w, "Étal 1", "Stall 1")
end, "boutiques")
scene("etals_depot", function(w)
	etals(w)
	touche(w, "Mon dépôt", "My storage")
end, "boutiques")

------------------------------------------------------------------------------------------ Contrats entre joueurs
local function contrats(w, change)
	local state = {
		inTown = true,
		town = "aureval",
		ecus = 4200,
		vip = false,
		contracts = {
			{
				id = "c1",
				want = { kind = "material", id = "lingot_fer" },
				remaining = 40,
				total = 50,
				unitPrice = 12,
				expiresIn = 200000,
				have = 12,
				items = {},
				mine = false,
			},
			{
				id = "c2",
				want = { kind = "item", id = "armure_casque", minRarity = "rare", minLevel = 10 },
				remaining = 1,
				total = 1,
				unitPrice = 900,
				expiresIn = 7200,
				have = 0,
				items = {},
				mine = true,
			},
		},
		depot = { { itemKey = "material:lingot_fer", count = 30, room = 30 } },
		pending = 0,
	}
	if change then
		change(state)
	end
	w.reponses.ContratsJoueursEtat = state
	ouvre(w, PAGES .. "ContratsJoueursPage.lua")
end
scene("contrats_liste", function(w)
	contrats(w)
end, "contrats_joueurs")
scene("contrats_fiche", function(w)
	contrats(w)
	touche(w, "×40")
end, "contrats_joueurs")
scene("contrats_commande", function(w)
	contrats(w)
	touche(w, "Passer une commande", "order")
	touche(w, "Passer une commande", "order")
end, "contrats_joueurs")
scene("contrats_vide", function(w)
	contrats(w, function(s)
		s.contracts, s.depot = {}, {}
	end)
end, "contrats_joueurs")

------------------------------------------------------------------------------------------ Compétences et boss
scene("competences", function(w)
	ouvre(w, PAGES .. "CompetencesPage.lua")
end, "competences")

local function boss(w)
	local function one(name, level, kills)
		return {
			known = true,
			name = name,
			level = level,
			kills = kills,
			place = "Les Bois du Gué",
			drops = { { id = "lingot_fer", chance = 0.6, min = 2, max = 3 } },
			equipment = { 0.4, 0.16, 0.064 },
			rarity = { commun = 0.7, rare = 0.22, epique = 0.07, legendaire = 0.01 },
		}
	end
	w.reponses.BossListe = {
		bosses = {
			one("La Mère des ronces", 8, 3),
			one("Le Gardien noyé", 14, 0),
			{ known = false },
		},
	}
	ouvre(w, PAGES .. "BossPage.lua")
end
scene("boss_liste", function(w)
	boss(w)
end, "boss")
scene("boss_fiche", function(w)
	boss(w)
	touche(w, "La Mère des ronces")
end, "boss")

------------------------------------------------------------------------------------------ Écurie
local function ecurie(w, change)
	local view = {
		owned = { "mule_de_bat" },
		chosen = "mule_de_bat",
		offers = { { id = "jument_des_plaines", price = 800 } },
		near = true,
		ecus = 500,
	}
	if change then
		change(view)
	end
	w.reponses.EcurieEtat = { ok = true, view = view }
	ouvre(w, PAGES .. "EcuriePage.lua")
end
scene("ecurie_liste", function(w)
	ecurie(w)
end, "ecurie")
scene("ecurie_achat", function(w)
	ecurie(w)
	touche(w, "Jument des plaines", "Plains")
end, "ecurie")
scene("ecurie_vide", function(w)
	ecurie(w, function(v)
		v.owned, v.chosen, v.offers = {}, nil, {}
	end)
end, "ecurie")

------------------------------------------------------------------------------------------ Chantiers
local function chantier(w, change)
	w.fait(function()
		w.data = w.module("src/shared/data/ChantierData.lua")
	end)
	local first = w.data.list[1]
	local got, offers = {}, {}
	for index, need in first.needs do
		got[need.key] = math.floor(need.target * 0.3)
		if need.key ~= "travail" and index <= 2 then
			table.insert(offers, { need = need.key, item = "bois_cendre", amount = 25 })
		end
	end
	local state = {
		ok = true,
		progress = { done = false, tier = 1, fraction = 0.3, got = got },
		mine = { open = true, here = true, crate = false, canTake = false, offers = offers },
		plaque = { top = {}, others = {} },
	}
	if change then
		change(state)
	end
	w.reponses.ChantierInfo = state
	w.reponses.ChantierGive = { ok = true, accepted = 25 }
	ouvre(w, PAGES .. "ChantierPage.lua")
end
scene("chantier_ici", function(w)
	chantier(w)
end, "chantier")
scene("chantier_loin", function(w)
	chantier(w, function(s)
		s.mine.here = false
	end)
end, "chantier")

------------------------------------------------------------------------------------------ Justice et prison
local function crime(w, status, prison)
	w.fait(function()
		w.crime = w.module("src/client/controllers/CrimeController.lua")
		w.crime.start()
	end)
	w.avance(0.2)
	if prison then
		w.envoie("PrisonState", prison)
	end
	w.envoie("CrimeState", status)
	w.avance(5, 0.2)
	w.fait(function()
		w.crime.open()
	end)
	w.avance(0.5)
end
scene("justice_innocent", function(w)
	crime(w, { state = "innocent", bounty = 0, victims = {} })
end)
scene("justice_recherche", function(w)
	crime(w, {
		state = "criminel",
		bounty = 1200,
		fine = 300,
		victims = { { userId = 2, name = LONG } },
	})
end)
scene("justice_avis", function(w)
	w.reponses.BountyBoard = {
		ok = true,
		entries = { { userId = 2, name = LONG, level = 24, bounty = 1500 } },
	}
	crime(w, { state = "innocent", bounty = 0, victims = {} })
	touche(w, "Avis de recherche", "Wanted board")
end)
scene("justice_prison", function(w)
	crime(
		w,
		{ state = "prison", bounty = 0, victims = {} },
		{ sentence = 340, escapeStage = 1, cell = 3 }
	)
end)

------------------------------------------------------------------------------------------ Mort et donjon
scene("mort_resume", function(w)
	w.character:SetAttribute("Sheathed", true)
	w.fait(function()
		w.module("src/client/ui/EcranMort.lua").show({
			cause = "player",
			xpLost = 1240,
			levelsLost = 1,
			durabilityLossPct = 10,
			damagedItems = 6,
			brokenItems = 2,
			droppedItems = 3,
		})
	end)
	w.avance(1.5, 0.2)
end)

local function donjon(w, blocked)
	w.fait(function()
		w.donjon = w.module("src/client/ui/FenetreDonjon.lua")
		w.donjon.open({
			nameKey = "donjon_cave_nom",
			levelMin = 12,
			materials = { histoire = { "lingot_fer", "bois_cendre" } },
			party = 3,
			blocked = function()
				return blocked
			end,
			enter = function()
				return nil
			end,
		})
	end)
	w.avance(0.8)
end
scene("donjon_fenetre", function(w)
	donjon(w, nil)
end)
scene("donjon_quitter", function(w)
	w.fait(function()
		w.donjon = w.module("src/client/ui/FenetreDonjon.lua")
		w.donjon.setInside(true, function()
			return true
		end)
	end)
	w.avance(0.3)
	touche(w, "Quitter", "Leave")
end)

return noms
