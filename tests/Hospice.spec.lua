--!nocheck
-- Hospice : la logique, le champ de profil, puis le vrai HospiceService sous Lune.
return function()
	if game ~= nil then
		return
	end
	local Faux = (require :: any)("./support/FauxServeur")
	local ServerConfig = require("../src/shared/data/ServerConfig")
	local Data = require("../src/shared/data/HospiceData")
	local Logic = require("../src/shared/logic/Hospice")
	local DataSchema = require("../src/shared/logic/DataSchema")
	local DataHealth = require("../src/shared/logic/DataHealth")
	local PlayerDefaults = require("../src/shared/data/PlayerDefaults")
	local Validators = require("../src/shared/logic/Validators")
	local definitions = require("../src/shared/data/remotes/Hospice")(Validators)
	local Textes = require("../src/shared/data/textes/Hospice")

	local NOW = 1800000000

	local function essai(run)
		local features = ServerConfig.features :: any
		local before = features.hospice
		features.hospice = true
		local ok, err = pcall(function()
			local fall
			local m = Faux.monde({
				doubles = {
					DeathService = {
						onReport = function(callback)
							fall = callback
						end,
					},
					ProgressionService = { pushInitial = function() end },
				},
			})
			local world = { near = true, now = NOW }
			local service = m.service("HospiceService")
			service.start({
				near = function()
					return world.near
				end,
				now = function()
					return world.now
				end,
			})
			local profile = Faux.profil(1)
			profile.level = 40
			profile.ecus = 5000
			local player = m.joueur(1, profile, 0, 0, 0)
			run(m, player, profile, world, function(cause)
				fall(player, cause)
			end)
		end)
		features.hospice = before
		assert(ok, tostring(err))
	end

	describe("Hospice", function()
		it("textes dans les deux langues, un signe et un geste par besoin", function()
			for key in Textes.fr do
				expect(Textes.en[key]).to.be.ok()
			end
			for _, need in Data.needs do
				expect(Textes.fr["hospice_signe_" .. need]).to.be.ok()
				expect(Textes.fr["hospice_soin_" .. need]).to.be.ok()
			end
			expect(#definitions).to.equal(4)
		end)

		it("ni débutant, ni duel, ni deux blessures ; elle passe avec le temps", function()
			expect(Logic.wound({ level = 5 }, "monster", NOW)).to.equal(false)
			expect(Logic.wound({ level = 40 }, "player", NOW)).to.equal(false)
			local data = { level = 40 }
			expect(Logic.wound(data, "monster", NOW)).to.equal(true)
			expect(Logic.wound(data, "monster", NOW + 10)).to.equal(false)
			expect(Logic.remaining(data, NOW + Data.durationSeconds)).to.equal(0)
			expect(Logic.price(data, NOW + 1800) < Logic.price(data, NOW)).to.equal(true)
		end)

		it("champ facultatif : vérifié et réparé", function()
			local schema = DataSchema.new(PlayerDefaults)
			local data = schema.default(NOW)
			expect(data.hospice).to.equal(nil)
			data.hospice = { blessure = NOW, total = 3 }
			expect(schema.validate(data)).to.equal(true)
			data.hospice.aides = -1
			local ok, why = schema.validate(data)
			expect(ok).to.equal(false)
			expect(why).to.equal("invalid hospice")
			local repaired = DataHealth.repair(data, PlayerDefaults)
			expect(schema.validate(repaired)).to.equal(true)
			expect(repaired.hospice.total).to.equal(3)
		end)

		it("blessure, soin payé, malus retiré", function()
			essai(function(m, player, profile, world, fall)
				fall("monster")
				expect(player:GetAttribute("BlessureLongue")).to.equal(Data.damagePenalty)
				world.near = false
				expect(m.appelle(player, "HospicePayer").reason).to.equal("loin")
				world.near = true
				profile.ecus = 1
				expect(m.appelle(player, "HospicePayer").reason).to.equal("ecus")
				profile.ecus = 5000
				local answer = m.appelle(player, "HospicePayer")
				expect(answer.ok).to.equal(true)
				expect(profile.ecus).to.equal(5000 - Data.ecusPerLevelHour * 40)
				expect(player:GetAttribute("BlessureLongue")).to.equal(nil)
				expect(m.appelle(player, "HospicePayer").reason).to.equal("gueri")
			end)
		end)

		it("aider : le bon geste compte, avec une attente et un plafond par jour", function()
			essai(function(m, player, profile, world, fall)
				fall("monster")
				local function signe()
					return m.appelle(player, "HospiceEtat").vue.patient
				end
				local besoin = signe()
				local autre = if besoin == "eau" then "bandage" else "eau"
				expect(m.appelle(player, "HospiceAider", autre).reason).to.equal("mauvais")
				expect(profile.hospice.total).to.equal(nil)
				world.now += 5
				local before = Logic.remaining(profile, world.now)
				expect(m.appelle(player, "HospiceAider", besoin).ok).to.equal(true)
				expect(Logic.remaining(profile, world.now)).to.equal(before - Data.helpSeconds)
				expect(m.appelle(player, "HospiceAider", signe()).reason).to.equal("attends")
				for _ = 2, Data.helpsPerDay do
					world.now += Data.helpCooldownSeconds
					expect(m.appelle(player, "HospiceAider", signe()).ok).to.equal(true)
				end
				world.now += Data.helpCooldownSeconds
				expect(m.appelle(player, "HospiceAider", signe()).reason).to.equal("assez")
				expect(profile.hospice.total).to.equal(Data.helpsPerDay)
			end)
		end)
	end)
end
