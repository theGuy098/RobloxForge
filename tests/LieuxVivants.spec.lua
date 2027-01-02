--!nocheck
-- Petits lieux des routes : butin une fois par jour, peu d'écus, récolte possible partout. Ne tourne que sous Lune.
return function()
	if game ~= nil then
		return
	end
	local Lieux = (require :: any)("../src/shared/logic/LieuxVivants")
	local Textes = (require :: any)("../src/shared/data/textes/Lieux")
	local GatherData = (require :: any)("../src/shared/data/GatherData")

	local function moitie()
		return 0.5
	end

	describe("LieuxVivants", function()
		it("n'ouvre un coffre qu'une fois par jour et par joueur", function()
			local profile = {}
			local butin, readyAt = Lieux.ouvrir(profile, "r1", "rives", 100000, moitie)
			expect(#butin.materials > 0).to.equal(true)
			expect(readyAt).to.equal(2 * Lieux.JOUR)
			expect(Lieux.ouvrir(profile, "r1", "rives", 100001, moitie)).to.equal(nil)
			expect(Lieux.ouvrir(profile, "r1", "rives", readyAt, moitie)).to.be.ok()
		end)

		it("ne donne des écus qu'aux premiers coffres du jour, et très peu", function()
			local profile = {}
			local total = 0
			for i = 1, 40 do
				local butin = Lieux.ouvrir(profile, "r" .. i, "rives", 100000, function()
					return 0.999
				end)
				total += butin.ecus
			end
			expect(total).to.equal(Lieux.COFFRES_A_ECUS * Lieux.ECUS_MAX)
		end)

		it("ne touche pas aux coffres du monde encore fermés, et oublie les périmés", function()
			local profile = { chests = { monde = 900000, vieux = 5 } }
			Lieux.noter(profile, "vue", "r1", 100000)
			expect(profile.chests.monde).to.equal(900000)
			expect(profile.chests.vieux).to.equal(nil)
			expect(Lieux.noter({ chests = "x" }, "vue", "r1", 100000)).to.equal(false)
		end)

		it("a de quoi récolter dans toutes les régions", function()
			for region in GatherData.regionLevel do
				for _, sorte in Lieux.SORTES do
					assert(Lieux.recoltable(sorte, region), region .. " : " .. sorte)
				end
			end
		end)

		it("donne au voyageur trois répliques différentes, traduites", function()
			for i = 1, 300 do
				local dits = Lieux.repliques("lieu_r" .. i)
				expect(#dits).to.equal(3)
				assert(dits[1] ~= dits[2] and dits[2] ~= dits[3] and dits[1] ~= dits[3], i)
				for _, n in dits do
					assert(Textes.fr["lv_dit_" .. n] and Textes.en["lv_dit_" .. n], n)
				end
			end
			for key in Textes.fr do
				assert(Textes.en[key], key)
			end
		end)
	end)

	-- Le vrai service sur le faux serveur : des repères posés, et ce qui se réveille.
	local Faux = (require :: any)("./support/FauxServeur")
	local ServerConfig = require("../src/shared/data/ServerConfig")

	local function serveur(allume)
		local m
		local coffres, recoltes, habitants, butins = {}, {}, {}, {}
		m = Faux.monde({
			doubles = {
				ChestService = {
					place = function(id, _, position, _, parent, onOpen)
						local model = m.create("Model")
						local base = m.create("Part")
						base.Position, base.Parent = position, model
						model.PrimaryPart, model.Parent = base, parent
						coffres[id] = { model = model, open = onOpen }
						return model
					end,
					pushInitial = function() end,
				},
				GatherService = {
					give = function(_, kind)
						table.insert(recoltes, kind)
						return true
					end,
				},
				NpcService = {
					addPeople = function(_, people)
						for _, npc in people do
							table.insert(habitants, npc)
						end
					end,
					spawnWorld = function() end,
				},
				LootService = {
					apply = function(_, _, reward)
						table.insert(butins, reward)
					end,
				},
				DestinyService = { action = function() end },
				DeathService = { FIRE_TAG = "FeuDeRepos" },
				GameEvents = { emit = function() end },
			},
		})
		local function dossier(nom, parent)
			local f = m.create("Folder")
			f.Name, f.Parent = nom, parent
			return f
		end
		local groupe = dossier("lieu_route_essai", dossier("Lieux", dossier("Carte", m.workspace)))
		local reperes = dossier("Reperes", groupe)
		local function lieu(id, genre, raison, objet, x, pose)
			local repere = m.create("Part")
			repere.Name, repere.Parent = id, reperes
			repere.Position = Faux.Vector3.new(x, 52, 0)
			repere:SetAttribute("Genre", genre)
			repere:SetAttribute("Raison", raison)
			repere:SetAttribute("Ancre", id .. "_0")
			repere:SetAttribute("Objet", objet)
			if pose ~= false then
				local model = m.create("Model")
				model.Name, model.Parent = id .. "_0", groupe
				local part = m.create("Part")
				part.Name = "HumanoidRootPart"
				part.Position = Faux.Vector3.new(x, 50, 0)
				part.Parent = model
			end
		end
		lieu("a", "campement", "feu", "foyer_marmite", 100)
		lieu("b", "sanctuaire", "feu", "autel_route", 300)
		lieu("c", "ruine", "coffre", "coffre_ferre", 500)
		lieu("d", "champ", "récolte", "gerbes_ble", 700)
		lieu("e", "belvedere", "vue", "banc_pierre", 900)
		lieu("f", "ferme", "habitant", "maison_berger", 1100)
		lieu("g", "ruine", "coffre", "coffre_ferre", 1300, false)
		local avant = { ServerConfig.features.lieuxVivants, ServerConfig.features.cuisine }
		ServerConfig.features.lieuxVivants, ServerConfig.features.cuisine = allume, true
		m.service("LieuxVivantsService").start()
		m.avance(3)
		ServerConfig.features.lieuxVivants, ServerConfig.features.cuisine = avant[1], avant[2]
		return m, coffres, recoltes, habitants, butins
	end

	describe("LieuxVivantsService", function()
		it("ne fait rien, drapeau éteint", function()
			local m, coffres, _, habitants = serveur(false)
			expect(m.workspace:FindFirstChild("LieuxVivants")).to.equal(nil)
			expect(next(coffres)).to.equal(nil)
			expect(#habitants).to.equal(0)
		end)

		it("réveille chaque raison, et rien là où l'objet n'est pas posé", function()
			local m, coffres, recoltes, habitants, butins = serveur(true)
			expect(#m.collection:GetTagged("FeuDeRepos")).to.equal(2)
			local CuisineData = require("../src/shared/data/CuisineData")
			expect(#m.collection:GetTagged(CuisineData.fireTag)).to.equal(1)
			expect(#habitants).to.equal(1)
			expect(coffres["lieu:g"]).to.equal(nil)
			local joueur = m.joueur(1, Faux.profil(1), 500, 50, 0)
			local coffre = coffres["lieu:c"]
			coffre.open(coffre.model, joueur)
			coffre.open(coffre.model, joueur)
			expect(#butins).to.equal(1)
			local dossier = m.workspace:FindFirstChild("LieuxVivants")
			local champ = dossier:FindFirstChild("d")
			joueur.Character.HumanoidRootPart.Position = champ.Position
			local invite = champ:FindFirstChildOfClass("ProximityPrompt")
			invite.Enabled = true
			invite.Triggered:Fire(joueur)
			invite.Triggered:Fire(joueur)
			expect(#recoltes).to.equal(1)
			expect(recoltes[1]).to.equal("champ")
			local banc = dossier:FindFirstChild("e")
			joueur.Character.HumanoidRootPart.Position = banc.Position
			local regard = banc:FindFirstChildOfClass("ProximityPrompt")
			regard.Triggered:Fire(joueur)
			regard.Triggered:Fire(joueur)
			expect(m.dernier(joueur, "NpcNotice")).to.be.ok()
		end)
	end)
end
