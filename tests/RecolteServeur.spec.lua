--!nocheck
-- Les vrais services de récolte, de pêche et de repas, joués sous Lune avec le faux serveur : chaque système de bout
-- en bout, et ce qu'un client ne peut pas faire. Ne tourne pas dans Studio (les services y ont leurs vraies pièces).
local HORS_ROBLOX = game == nil

return function()
	if not HORS_ROBLOX then
		return
	end
	local Faux = (require :: any)("./support/FauxServeur")
	local ServerConfig = require("../src/shared/data/ServerConfig")
	local CuisineData = require("../src/shared/data/CuisineData")
	local GatherRegions = require("../src/shared/data/GatherRegions")
	local TutorialData = require("../src/shared/data/TutorialData")
	local TutorialPlan = require("../src/shared/logic/TutorialPlan")

	-- Allume des drapeaux le temps d'un essai, puis rend la configuration comme avant.
	local function avec(drapeaux, essai)
		local avant = {}
		for _, drapeau in drapeaux do
			avant[drapeau] = ServerConfig.features[drapeau] == true
			ServerConfig.features[drapeau] = true
		end
		local ok, err = pcall(essai)
		for drapeau, valeur in avant do
			ServerConfig.features[drapeau] = valeur
		end
		assert(ok, err)
	end

	local function monde()
		local faits, butins, xp = {}, {}, { total = 0 }
		local outil = {
			buildTool = function()
				local model = {}
				function model:Destroy() end
				return model
			end,
		}
		local m
		m = Faux.monde({
			services = { Lighting = { ClockTime = 12 } },
			partages = {
				GatherBuilder = {
					build = function()
						local model = m.create("Model")
						local root = m.create("Part")
						root.Name = "Racine"
						root.Parent = model
						model.PrimaryPart = root
						rawset(outil, "dernier", model)
						local pivot = function(_, cframe)
							root.CFrame = cframe
						end
						model.PivotTo = pivot
						return model
					end,
					buildTool = outil.buildTool,
				},
			},
			doubles = {
				GameEvents = {
					emit = function(_, name, payload)
						table.insert(faits, { name = name, payload = payload })
					end,
				},
				LootService = {
					apply = function(player, source, reward)
						table.insert(butins, { source = source, reward = reward })
						for _, item in reward.materials do
							local sac = m.profils[player].materials
							sac[item.id] = (sac[item.id] or 0) + item.count
						end
					end,
				},
				ProgressionService = {
					grant = function(_, gain)
						xp.total += gain
					end,
				},
			},
		})
		m.workspace.GetServerTimeNow = function()
			return m.unix
		end
		return m, faits, butins, xp
	end

	local filon = GatherRegions.get("val_d_aube").spots[1]

	describe("récolte par région", function()
		it("coupe du bois à Hautépine seulement avec le drapeau repairesSylve", function()
			local arbre = GatherRegions.get("marches_sylvestres").spots[1]
			local function poses(drapeaux)
				local trouve, butins, faits
				avec(drapeaux, function()
					local m, f, b = monde()
					local joueur = m.joueur(1, Faux.profil(1), arbre.x, 50, arbre.z)
					local racine = joueur.Character.HumanoidRootPart
					m.service("GatherRegionService").start()
					m.avance(3)
					local dossier = m.workspace:FindFirstChild("GatheringRegion")
					for _, model in dossier:GetChildren() do
						if model:GetAttribute("GatherId") == "marches_sylvestres/arbre:fixe:1" then
							trouve = true
							racine.Position = model.PrimaryPart.Position
							local geste = m.appelle(
								joueur,
								"RecolteCommencer",
								"marches_sylvestres/arbre:fixe:1",
								false
							)
							expect(geste.ok).to.equal(true)
							m.avance(2)
							expect(m.appelle(joueur, "RecolteTerminer", geste.token).ok).to.equal(
								true
							)
						end
					end
					butins, faits = b, f
				end)
				return trouve, butins, faits
			end
			expect(poses({ "recolte" })).to.never.be.ok()
			local trouve, butins, faits = poses({ "recolte", "repairesSylve" })
			expect(trouve).to.equal(true)
			expect(butins[1].reward.materials[1].id:sub(1, 5)).to.equal("bois_")
			expect(faits[1].name).to.equal("resourceGathered")
			expect(faits[1].payload.kind).to.equal("arbre")
		end)

		it("reste éteinte sans le drapeau", function()
			local m = monde()
			local service = m.service("GatherRegionService")
			service.start()
			m.avance(3)
			expect(service.count()).to.equal(0)
		end)

		it("ne démarre pas à côté de l'ancienne récolte", function()
			avec({ "recolte" }, function()
				local avant = ServerConfig.profile
				ServerConfig.profile = "ancien"
				local m = monde()
				local service = m.service("GatherRegionService")
				service.start()
				ServerConfig.profile = avant
				m.avance(3)
				expect(service.count()).to.equal(0)
			end)
		end)

		it("donne la ressource de près, à son rythme, et prévient les quêtes", function()
			avec({ "recolte" }, function()
				local m, faits, butins = monde()
				local joueur = m.joueur(1, Faux.profil(1), filon.x, 68, filon.z)
				local racine = joueur.Character.HumanoidRootPart
				local service = m.service("GatherRegionService")
				service.start()
				m.avance(3)
				expect(service.count() > 0).to.equal(true)
				local dossier = m.workspace:FindFirstChild("GatheringRegion")
				local id
				for _, model in dossier:GetChildren() do
					if model:GetAttribute("GatherId") == "minerai:fixe:1" then
						id = "minerai:fixe:1"
						racine.Position = model.PrimaryPart.Position
					end
				end
				expect(id).to.be.ok()
				local chez = racine.Position

				-- De loin : rien.
				racine.Position = chez + Faux.Vector3.new(60, 0, 0)
				expect(m.appelle(joueur, "RecolteCommencer", id, false).reason).to.equal("loin")
				racine.Position = chez

				-- Trop vite : la fin avant le temps minimal est refusée.
				m.avance(2)
				local geste = m.appelle(joueur, "RecolteCommencer", id, false)
				expect(geste.ok).to.equal(true)
				expect(m.appelle(joueur, "RecolteTerminer", geste.token).reason).to.equal(
					"trop_tot"
				)
				expect(#butins).to.equal(0)
				expect(m.appelle(joueur, "RecolteTerminer", geste.token).ok).to.equal(false)

				-- Parti avant la fin : rien.
				m.avance(2)
				geste = m.appelle(joueur, "RecolteCommencer", id, false)
				m.avance(geste.duration * geste.sweet)
				racine.Position = chez + Faux.Vector3.new(60, 0, 0)
				expect(m.appelle(joueur, "RecolteTerminer", geste.token).reason).to.equal("loin")
				racine.Position = chez

				m.avance(2)
				geste = m.appelle(joueur, "RecolteCommencer", id, false)
				m.avance(geste.duration * geste.sweet)
				local reponse = m.appelle(joueur, "RecolteTerminer", geste.token)
				expect(reponse.ok).to.equal(true)
				expect(reponse.units > 0).to.equal(true)
				expect(butins[1].source).to.equal("recolte")
				expect(butins[1].reward.ecus).to.equal(0)
				expect(faits[1].name).to.equal("resourceGathered")
				expect(faits[1].payload.target).to.equal(reponse.material)
				expect(faits[1].payload.kind).to.equal("minerai")
			end)
		end)

		it("se reconnecter ne remet pas les plafonds à zéro", function()
			local m = monde()
			local partage = m.service("GatherShared")
			local joueur = { UserId = 7 }
			local registre = partage.ledger(joueur)
			table.insert(registre.units, { 0, 100 })
			partage.forget(joueur)
			expect(partage.ledger(joueur)).to.equal(registre)
			expect(#partage.ledger(joueur).units).to.equal(1)
		end)
	end)

	describe("pêche", function()
		it("du lancer à la prise, et la ligne lâche si on s'éloigne", function()
			avec({ "peche" }, function()
				local m, faits, butins = monde()
				-- Un relevé avec une rivière partout : le terrain réel est essayé par tests/Peche.spec.
				local partage = m.service("GatherShared")
				partage.reader = function()
					return {
						sample = function()
							return 60, 65, "riviere"
						end,
					}
				end
				local joueur = m.joueur(2, Faux.profil(1), 0, 66, 0)
				joueur.Character.HumanoidRootPart.CFrame = Faux.CFrame.new(0, 66, 0)
				m.service("PecheService").start()
				expect(m.appelle(joueur, "PecheLancer", true).ok).to.equal(true)
				joueur.Character.HumanoidRootPart.Position = Faux.Vector3.new(40, 66, 0)
				m.avance(1)
				expect(m.dernier(joueur, "PecheEtat").phase).to.equal("echappe")

				m.avance(3)
				expect(m.appelle(joueur, "PecheLancer", true).ok).to.equal(true)
				for _ = 1, 700 do
					m.avance(0.1)
					if m.dernier(joueur, "PecheEtat").phase == "touche" then
						break
					end
				end
				m.avance(0.3)
				expect(m.appelle(joueur, "PecheFerrer").ok).to.equal(true)
				m.appelle(joueur, "PecheTirer", true)
				m.avance(60)
				expect(m.dernier(joueur, "PecheEtat").phase).to.equal("prise")
				expect(butins[1].reward.ecus).to.equal(0)
				expect(faits[1].payload.kind).to.equal("peche")
			end)
		end)
	end)

	describe("pêche : la fin arrive pendant un appui", function()
		-- Le temps simulé par PecheTirer peut finir le combat : l'écran doit l'apprendre.
		local function combat()
			local m, _, butins = monde()
			local partage = m.service("GatherShared")
			partage.reader = function()
				return {
					sample = function()
						return 60, 65, "riviere"
					end,
				}
			end
			local joueur = m.joueur(2, Faux.profil(1), 0, 66, 0)
			joueur.Character.HumanoidRootPart.CFrame = Faux.CFrame.new(0, 66, 0)
			m.service("PecheService").start()
			expect(m.appelle(joueur, "PecheLancer", false).ok).to.equal(true)
			for _ = 1, 700 do
				m.avance(0.1)
				if m.dernier(joueur, "PecheEtat").phase == "touche" then
					break
				end
			end
			m.avance(0.3)
			expect(m.appelle(joueur, "PecheFerrer").ok).to.equal(true)
			return m, joueur, butins
		end

		it("annonce la ligne cassée", function()
			avec({ "peche" }, function()
				local m, joueur = combat()
				m.appelle(joueur, "PecheTirer", true)
				m.clock += 30
				m.appelle(joueur, "PecheTirer", false)
				expect(m.dernier(joueur, "PecheEtat").phase).to.equal("casse")
			end)
		end)

		it("annonce le poisson échappé", function()
			avec({ "peche" }, function()
				local m, joueur = combat()
				m.clock += 10
				m.appelle(joueur, "PecheTirer", true)
				expect(m.dernier(joueur, "PecheEtat").phase).to.equal("echappe")
			end)
		end)
	end)

	describe("cuisine et repas", function()
		it("la soupe du panier se cuisine, se mange et sert", function()
			avec({ "cuisine" }, function()
				local m, faits, _, xp = monde()
				local lieux = {}
				for _, lieu in CuisineData.places do
					lieux[lieu.id] = lieu
				end
				local marmite, tableau = lieux.marmite, lieux.table_du_village
				local joueur = m.joueur(3, Faux.profil(1), marmite.x, marmite.y, marmite.z)
				local attributs = {}
				joueur.SetAttribute = function(_, nom, valeur)
					attributs[nom] = valeur
				end
				local humanoid = joueur.Character:FindFirstChildOfClass("Humanoid")
				m.service("RepasService").start()
				expect(#m.collection:GetTagged(CuisineData.fireTag) > 0).to.equal(true)

				local reponse = m.appelle(
					joueur,
					"CuisineCommencer",
					"legumes",
					"herbe",
					"mijoter",
					"nature",
					true
				)
				expect(reponse.ok).to.equal(true)
				expect(m.appelle(joueur, "CuisineFinir").reason).to.equal("too_early")
				m.avance(reponse.seconds)
				local fini = m.appelle(joueur, "CuisineFinir")
				expect(fini.ok).to.equal(true)
				expect(xp.total >= 0).to.equal(true)
				expect(faits[1].payload.target).to.equal("marmite")

				local racine = joueur.Character.HumanoidRootPart
				racine.Position = Faux.Vector3.new(tableau.x, tableau.y, tableau.z)
				expect(m.appelle(joueur, "RepasPoser", fini.n).ok).to.equal(true)
				expect(m.appelle(joueur, "RepasAsseoir").ok).to.equal(true)
				humanoid.Health = 20
				expect(m.appelle(joueur, "RepasServir").ok).to.equal(true)
				m.avance(CuisineData.table.mealSeconds + 1, 0.5)
				expect(humanoid.Health).to.equal(100)
				expect(attributs.RepasEndurance > 0).to.equal(true)
				expect(m.compte("repas_pris")).to.equal(1)
				expect(m.compte("warn")).to.equal(0)
			end)
		end)
	end)

	describe("tutoriel", function()
		local function parcours()
			local plan = TutorialPlan.new(TutorialData, nil, os.clock)
			local vues = {}
			for _ = 1, #TutorialData.steps do
				local etape = plan:current()
				if etape == nil then
					break
				end
				vues[etape.id] = true
				plan:onEvent(etape.trigger, { target = etape.target })
			end
			return vues
		end

		it("ne demande que ce qui est allumé", function()
			avec({ "quests" }, function()
				expect(parcours().recolte).to.equal(nil)
				avec({ "recolte", "habitantsVal" }, function()
					local vues = parcours()
					expect(vues.recolte).to.equal(true)
					expect(vues.pnj).to.equal(true)
				end)
			end)
		end)
	end)
end
