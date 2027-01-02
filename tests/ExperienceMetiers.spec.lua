--!nocheck
-- Expérience des métiers : les boucles refusées, les plafonds, le profil, puis le vrai service sous Lune.
return function()
	if game ~= nil then
		return
	end
	local Faux = (require :: any)("./support/FauxServeur")
	local ServerConfig = require("../src/shared/data/ServerConfig")
	local Data = require("../src/shared/data/ExperienceMetiersData")
	local Logic = require("../src/shared/logic/ExperienceMetiers")
	local DataSchema = require("../src/shared/logic/DataSchema")
	local Progression = require("../src/shared/logic/Progression")
	local ProgressionData = require("../src/shared/data/ProgressionData")

	local function vente(buyer, item, value)
		return { buyer = buyer, item = item or "material:fer", value = value or 100 }
	end

	describe("ExperienceMetiers", function()
		it("plafonne chaque source par jour, puis repart le lendemain", function()
			for fait, source in Data.faits do
				local data = {}
				local payes = 0
				for i = 1, 40 do
					local payload = if source == "commerce" then vente("b" .. i) else nil
					if Logic.appliquer(data, fait, payload, 10, "moi") then
						payes += 1
					end
				end
				expect(payes).to.equal(Data.sources[source].parJour)
				expect(Logic.appliquer(data, fait, vente("z"), 11, "moi")).to.equal(source)
				expect(DataSchema.experienceMetiersValid(data.experienceMetiers)).to.equal(true)
			end
		end)

		it("commerce : même acheteur, soi-même et petit prix refusés", function()
			local data = {}
			local function vend(payload)
				return Logic.appliquer(data, "tradeSold", payload, 1, "moi")
			end
			expect(vend(vente("moi"))).to.equal(nil)
			expect(vend(vente("a", nil, Data.venteMinimale - 1))).to.equal(nil)
			expect(vend(vente("a", nil, 0 / 0))).to.equal(nil)
			expect(vend(nil)).to.equal(nil)
			expect(vend(vente("a"))).to.equal("commerce")
			expect(vend(vente("a", "material:bois"))).to.equal(nil)
		end)

		it("commerce : ni revente, ni aller-retour entre deux comptes", function()
			local a, b = {}, {}
			expect(Logic.appliquer(a, "tradeSold", vente("b"), 1, "a")).to.equal("commerce")
			Logic.appliquer(b, "tradeBought", { seller = "a", item = "material:fer" }, 1, "b")
			-- B revend à A, ou à un tiers, ce qu'il vient d'acheter.
			expect(Logic.appliquer(b, "tradeSold", vente("a", "material:bois"), 1, "b")).to.equal(
				nil
			)
			expect(Logic.appliquer(b, "tradeSold", vente("c"), 1, "b")).to.equal(nil)
			expect(Logic.appliquer(b, "tradeSold", vente("c", "material:bois"), 1, "b")).to.equal(
				"commerce"
			)
		end)

		it("commerce : une mémoire pleine coupe le commerce du jour", function()
			local data = {}
			for i = 1, Data.memoire + 1 do
				Logic.appliquer(data, "tradeBought", { seller = "v" .. i, item = "x" }, 1, "moi")
			end
			expect(Logic.appliquer(data, "tradeSold", vente("c"), 1, "moi")).to.equal(nil)
		end)

		it("ignore les autres faits et refuse un profil abîmé", function()
			local data = {}
			for _, fait in { "shopPurchase", "townVisited", "placeReached", "levelGained" } do
				expect(Logic.appliquer(data, fait, nil, 1, "moi")).to.equal(nil)
			end
			expect(data.experienceMetiers).to.equal(nil)
			expect(DataSchema.experienceMetiersValid({ jour = 1 })).to.equal(false)
			expect(DataSchema.experienceMetiersValid(3)).to.equal(false)
		end)

		it("forge : sous le coût minimal rien ; l'armure paie comme l'arme", function()
			local data = {}
			local function forge(fait, n)
				return Logic.appliquer(data, fait, { materials = n }, 1, "moi")
			end
			expect(forge("weaponForged", Data.forgeMinimale - 1)).to.equal(nil)
			expect(forge("weaponForged", "x")).to.equal(nil)
			expect(forge("weaponForged", Data.forgeMinimale)).to.equal("forge")
			expect(forge("armorForged", Data.forgeMinimale)).to.equal("forge")
		end)

		it("le plein d'une journée vaut environ une heure de chasse", function()
			local minutes = 0
			for _, source in Data.sources do
				minutes += source.minutes * source.parJour
			end
			expect(minutes > 40 and minutes <= 75).to.equal(true)
		end)

		it("service : drapeau éteint rien, allumé paie et prévient", function()
			local features = ServerConfig.features :: any
			local avant = features.experienceMetiers
			local ok, err = pcall(function()
				local recu = 0
				local m = Faux.monde({
					doubles = {
						ProgressionService = {
							grant = function(_, xp)
								recu += xp
							end,
						},
					},
				})
				local service = m.service("ExperienceMetiersService")
				local data = Faux.profil(1)
				data.level = 20
				local player = m.joueur(1, data)
				features.experienceMetiers = false
				service.receive(player, "weaponForged", {})
				expect(recu).to.equal(0)
				expect(data.experienceMetiers).to.equal(nil)
				features.experienceMetiers = true
				service.receive(player, "weaponForged", {})
				local attendu = math.floor(
					Data.sources.forge.minutes * Progression.new(ProgressionData.xp).xpPerMinute(20)
				)
				expect(recu).to.equal(attendu)
				local dit = false
				for _, push in m.pushes do
					dit = dit or push.name == "NpcNotice"
				end
				expect(dit).to.equal(true)
			end)
			features.experienceMetiers = avant
			assert(ok, tostring(err))
		end)
	end)
end
