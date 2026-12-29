--!nocheck
-- Profil `tranche` avec le drapeau `ouverture` : un joueur neuf vit la scène (vrai contrôleur, vrai service serveur),
-- puis enchaîne sur le tutoriel et le prologue. Coupure au milieu, mort, retour, joueur d'avant la scène.
-- Lune seulement : les deux faux mondes lisent les sources sur le disque.
if game ~= nil then
	return function() end
end

local Client = (require :: any)("../tools/interface/faux_roblox")
local Serveur = (require :: any)("./support/FauxServeur")
local Loader = (require :: any)("./support/Loader")
local ServerConfig = (require :: any)("../src/shared/data/ServerConfig")
local Recit = (require :: any)("../src/server/histoire/Chapitre2Recit")
local Data = Loader.load("data", "OuvertureData")
local AudioEvents = Loader.load("logic", "AudioEvents")
local StoryFlow = Loader.load("logic", "StoryFlow")
local TutorialPlan = Loader.load("logic", "TutorialPlan")
local TutorialData = Loader.load("data", "TutorialData")
local QuestFlow = Loader.load("logic", "QuestFlow")

local MUETS = { appel = true, rires = true, silence = true }

-- Les drapeaux de `tranche`, plus `ouverture`, le temps d'un essai.
local function avecTranche(essai)
	local avant = table.clone(ServerConfig.features)
	for _, flag in ServerConfig.profiles.tranche.features do
		ServerConfig.features[flag] = true
	end
	ServerConfig.features.ouverture = true
	local ok, raison = pcall(essai)
	for flag, value in avant do
		ServerConfig.features[flag] = value
	end
	assert(ok, raison)
end

local function serveur()
	local m = { recompenses = {} }
	m.monde = Serveur.monde({
		doubles = {
			QuestService = {
				reward = function(_, reward)
					table.insert(m.recompenses, reward)
				end,
				refresh = function() end,
			},
			WorldStateService = {
				isStarted = function()
					return false
				end,
				add = function() end,
			},
		},
		services = { Debris = {} },
	})
	m.service = m.monde.service("OuvertureService")
	m.service.start()
	return m
end

local function garde(player)
	local character = player.Character
	return character ~= nil and character:FindFirstChild("OuvertureGarde") ~= nil
end

local function client(s, player, options)
	options = options or {}
	local w = Client.monde({
		width = 667,
		height = 375,
		insets = { left = 0, right = 0, top = 36, bottom = 0 },
		touch = true,
		langue = "fr",
	})
	local c = { monde = w, sons = {} }
	local workspace = w.env.game:GetService("Workspace")
	local npcs = w.env.Instance.new("Folder")
	npcs.Name = "Npcs"
	npcs.Parent = workspace
	local haldren = w.env.Instance.new("Model")
	haldren.Name = "val_daube_forgeron"
	haldren.Parent = npcs
	c.corps = w.env.Instance.new("Part")
	c.corps.LocalTransparencyModifier = 0
	c.corps.Parent = haldren
	c.hud = w.env.Instance.new("ScreenGui")
	c.hud.Name = "Hud"
	c.hud.Parent = w.playerGui

	local lus, recus = 0, 0
	local function reseau()
		while lus < #w.envois do
			lus += 1
			local envoi = w.envois[lus]
			if envoi[1] == "OuvertureGeste" then
				s.monde.appelle(player, envoi[1], envoi[2], envoi[3])
			end
		end
		while recus < #s.monde.pushes do
			recus += 1
			local push = s.monde.pushes[recus]
			if push.player == player and push.name == "OuvertureEtat" then
				local recu = push.payload
				if recu.points then
					recu = table.clone(recu)
					recu.points = {}
					for index, at in push.payload.points do
						recu.points[index] = w.env.Vector3.new(at.X, at.Y, at.Z)
					end
					c.lieux = recu.lieux
				end
				w.envoie("OuvertureEtat", recu)
			end
		end
	end

	w.fait(function()
		c.controller = w.module("src/client/controllers/OuvertureController.lua")
		c.controller.commandes = function(actives)
			c.commandes = actives
		end
		c.pages = w.module("src/client/ui/PageManager.lua")
		c.controller.start()
	end)

	local function bouton(nom)
		for _, gui in w.playerGui:GetChildren() do
			local found = gui:FindFirstChild(nom, true)
			if found and found:IsA("TextButton") then
				return found
			end
		end
		return nil
	end

	local appuye = nil
	local touche = { UserInputType = w.env.Enum.UserInputType.Touch }
	-- Joue au doigt, le plus vite possible, jusqu'à la fin ou jusqu'à `arret`.
	function c.jouer(arret, secondes)
		local limite = w.horloge + (secondes or 900)
		while w.horloge < limite and c.controller.etat() ~= "finie" do
			w.avance(0.2, 0.2)
			s.monde.avance(0.2, 0.2)
			reseau()
			assert(#w.errors == 0, w.errors[1])
			local root = w.character:FindFirstChild("HumanoidRootPart")
			for _, id in { "maitre", "etal" } do
				if c.lieux then
					root.Position = w.env.Vector3.new(c.lieux[id][1], 3, c.lieux[id][3])
					w.avance(0.2, 0.2)
					s.monde.avance(0.2, 0.2)
				end
			end
			if options.calme then
				local coin = bouton("Coin")
				if coin and coin.Text == "Version calme" then
					w.fire(coin, "Activated")
					c.calmeChoisi = true
				end
			end
			for _, ruban in Data.rubans do
				local b = bouton("Ruban_" .. ruban)
				if b then
					w.fire(b, "Activated")
					break
				end
			end
			local geste = bouton("Mot")
			if geste and geste ~= appuye then
				appuye = geste
				w.fire(geste, "InputBegan", touche)
			end
			if arret and arret() then
				break
			end
		end
		w.avance(0.2, 0.2)
		reseau()
		return c
	end

	return c
end

local function neuf()
	return (Serveur.profil(1))
end

return function()
	describe("Ouverture dans le profil tranche", function()
		for _, calme in { false, true } do
			local nom = if calme then "en version calme" else "en version normale"
			it(`joue la scène {nom}, puis le tutoriel et le prologue sans rien refaire`, function()
				avecTranche(function()
					local s, data = serveur(), neuf()
					local player = s.monde.joueur(1, data)
					local c = client(s, player, { calme = calme })
					c.jouer(function()
						return c.lieux ~= nil
					end)
					-- Pendant la scène : écran tenu, panneaux qui se rallument éteints, vrai forgeron caché.
					expect(c.pages.current()).to.equal("ouverture")
					c.pages.open("inventory")
					expect(c.pages.page()).to.equal(nil)
					c.hud.Enabled = true
					c.monde.avance(0.2, 0.2)
					expect(c.hud.Enabled).to.equal(false)
					expect(garde(player)).to.equal(true)
					local cache = false
					c.jouer(function()
						cache = cache or c.corps.LocalTransparencyModifier == 1
						return false
					end)
					expect(cache).to.equal(true)
					expect(c.corps.LocalTransparencyModifier).to.equal(0)
					expect(select(2, c.controller.etat())).to.equal("fin")
					if calme then
						expect(c.calmeChoisi).to.equal(true)
					end
					expect(c.pages.current()).to.equal(nil)
					for _, message in c.monde.avertissements do
						assert(not string.find(message, "ouverture", 1, true), message)
					end
					expect(c.hud.Enabled).to.equal(true)
					expect(c.commandes).to.equal(true)
					expect(s.monde.compte("ouverture_refus")).to.equal(0)
					expect(garde(player)).to.equal(false)
					expect(data.introSeen).to.equal(true)
					expect(data.storyFlags.lanterne).to.be.ok()
					expect(data.mainQuest.done[Data.quete.id]).to.equal(true)
					expect(#s.recompenses).to.equal(1)

					-- Le prologue reprend au réveil chez Haldren : ni lanterne, ni place.
					local ready =
						StoryFlow.readiness(ServerConfig.features, ServerConfig.profiles.tranche)
					local state = StoryFlow.load(Recit, data.mainQuest)
					local context = StoryFlow.contextOf(state, data, {}, ready)
					local now = StoryFlow.current(Recit, state, context)
					expect(now.quest.id).to.equal("c0_01")
					expect(now.locked).to.equal(false)
					expect(StoryFlow.sceneAt(Recit, state, context, "val_daube_forgeron").id).to.equal(
						"c0_reveil"
					)
					StoryFlow.apply(
						Recit,
						data,
						{ type = "scene", target = "c0_reveil" },
						{},
						ready
					)
					expect(data.mainQuest.current).to.equal("c0_01")
					expect(data.mainQuest.index).to.equal(2)

					-- Le tutoriel commence : les premiers gestes, puis Haldren.
					local tutoriel = TutorialData.stepsFor(ServerConfig.features)
					local plan = TutorialPlan.new(
						setmetatable({ steps = tutoriel }, { __index = TutorialData }),
						data.tutorial,
						os.clock
					)
					local quest = QuestFlow.mainFromSaved(nil, 1)
					for _, fait in
						{
							{ "moved" },
							{ "cameraMoved" },
							{ "npcTalked", { npcId = "val_daube_forgeron" } },
						}
					do
						local outcome = QuestFlow.apply(
							{ plan = plan, mainQuest = quest },
							fait[1],
							fait[2],
							{ tutorialData = TutorialData }
						)
						expect(outcome.accepted).to.equal(true)
					end

					-- Retour : rien à revoir.
					s.monde.quitte(player)
					local revenu = s.monde.joueur(1, data)
					expect(s.service.isPlaying(revenu)).to.equal(false)
					expect(garde(revenu)).to.equal(false)
					local c2 = client(s, revenu)
					c2.jouer(nil, 10)
					expect(select(2, c2.controller.etat())).to.equal("vue")
					expect(c2.monde.playerGui:FindFirstChild("Ouverture")).to.equal(nil)
				end)
			end)
		end

		it("rend une scène neuve après une coupure au milieu", function()
			avecTranche(function()
				local s, data = serveur(), neuf()
				local player = s.monde.joueur(1, data)
				local c = client(s, player)
				c.jouer(nil, 60)
				expect(c.controller.etat()).to.equal("jeu")
				s.monde.quitte(player)
				expect(data.introSeen).to.equal(false)
				expect(data.storyFlags.lanterne).to.equal(nil)
				expect(next(data.mainQuest.done)).to.equal(nil)
				-- Le tutoriel a pu donner un niveau pendant la scène : elle revient quand même.
				data.level = 2
				local revenu = s.monde.joueur(1, data)
				expect(s.service.isPlaying(revenu)).to.equal(true)
			end)
		end)

		it("protège encore le joueur qui réapparaît", function()
			avecTranche(function()
				local s = serveur()
				local player = s.monde.joueur(1, neuf())
				s.monde.appelle(player, "OuvertureGeste", "pret")
				player.Character:Destroy()
				s.monde.personnage(player, 0, 0, 0)
				s.monde.avance(1)
				expect(garde(player)).to.equal(true)
			end)
		end)

		it("ne la joue pas à un joueur qui avait commencé sans elle", function()
			avecTranche(function()
				local s, data = serveur(), neuf()
				data.mainQuest.done.c0_00 = true
				local player = s.monde.joueur(1, data)
				expect(s.service.isPlaying(player)).to.equal(false)
				expect(data.introSeen).to.equal(true)
				expect(#s.recompenses).to.equal(0)
			end)
		end)

		it("donne à la fête la récompense écrite dans le récit", function()
			local quest = Recit.byId[Data.quete.id]
			expect(quest.reward.xp).to.equal(Data.quete.xp)
			expect(quest.reward.ecus).to.equal(Data.quete.ecus)
		end)

		it("fait entendre ses repères, sauf ceux qui restent muets exprès", function()
			for _, temps in Data.temps do
				for _, repere in temps.reperes do
					local son = repere.son
					if son ~= nil then
						local court = string.gsub(son, "^ouverture%.", "")
						local muet = MUETS[court] or string.sub(court, 1, 6) == "theme_"
						expect(AudioEvents.resolve(son, 0).kind == "native").to.equal(muet == true)
					end
				end
			end
		end)
	end)
end
