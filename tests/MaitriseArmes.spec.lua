--!nocheck
-- Maîtrise d'arme : la logique, le champ de profil, puis le vrai MaitriseArmesService sous Lune.
return function()
	if game ~= nil then
		return
	end
	local Faux = (require :: any)("./support/FauxServeur")
	local ServerConfig = require("../src/shared/data/ServerConfig")
	local Data = require("../src/shared/data/MaitriseArmesData")
	local Logic = require("../src/shared/logic/MaitriseArmes")
	local Mastery = require("../src/shared/logic/Mastery")
	local DataSchema = require("../src/shared/logic/DataSchema")
	local DataHealth = require("../src/shared/logic/DataHealth")
	local PlayerDefaults = require("../src/shared/data/PlayerDefaults")
	local EmoteData = require("../src/shared/data/EmoteData")
	local GestureTimeline = require("../src/shared/logic/GestureTimeline")
	local AnimDef = require("../src/shared/logic/combat/AnimDef")
	local Validators = require("../src/shared/logic/Validators")
	local definitions = require("../src/shared/data/remotes/MaitriseArmes")(Validators)
	local Textes = require("../src/shared/data/textes/MaitriseArmes")

	local function essai(run)
		local features = ServerConfig.features :: any
		local before = features.maitriseArmes
		features.maitriseArmes = true
		local ok, err = pcall(function()
			local kill
			local m = Faux.monde({
				doubles = {
					ProgressionService = {
						onKill = function(callback)
							kill = callback
							return function() end
						end,
					},
				},
			})
			local service = m.service("MaitriseArmesService")
			service.start()
			local profile = Faux.profil(1)
			profile.level = 30
			local player = m.joueur(1, profile, 0, 0, 0)
			player.Character:SetAttribute("WeaponCategory", "epees")
			run(m, player, profile, function(level)
				kill(player, level)
			end, service)
		end)
		features.maitriseArmes = before
		assert(ok, tostring(err))
	end

	describe("MaitriseArmes", function()
		it("textes dans les deux langues et remotes", function()
			for key in Textes.fr do
				expect(Textes.en[key]).to.be.ok()
			end
			for _, title in Data.titles do
				expect(Textes.fr["armes_titre_" .. title.id]).to.be.ok()
			end
			for _, trail in Data.trails do
				expect(Textes.fr["armes_trainee_" .. trail.id]).to.be.ok()
			end
			expect(#definitions).to.equal(3)
			local emote = EmoteData.gagnes[Data.saluteEmote]
			expect(emote).to.be.ok()
			expect(EmoteData.emotes[Data.saluteEmote]).to.equal(nil)
			local clip =
				GestureTimeline.compile({ id = "e", duration = emote.duration, keys = emote.keys })
			expect(table.concat(AnimDef.validate(clip), " | ")).to.equal("")
		end)

		it("aucun point sur un monstre trop faible", function()
			expect(Logic.gain(30, 30)).to.equal(Data.xpPerKill)
			expect(Logic.gain(30, 30 - Mastery.TRIVIAL_GAP)).to.equal(Data.xpPerKill)
			expect(Logic.gain(30, 30 - Mastery.TRIVIAL_GAP - 1)).to.equal(0)
			expect(Logic.gain(200, 1)).to.equal(0)
		end)

		it("la puissance est très plafonnée", function()
			expect(Logic.damageBonus(1)).to.equal(0)
			expect(Logic.damageBonus(24)).to.equal(0)
			expect(Logic.damageBonus(25)).to.equal(0.005)
			expect(Logic.damageBonus(100)).to.equal(0.02)
			expect(Logic.damageBonus(9999)).to.equal(0.02)
		end)

		it("chaque famille monte à part, jusqu'à 100", function()
			local data = { level = 10 }
			for _ = 1, 20 do
				Logic.kill(data, "arcs", 10)
			end
			expect(Logic.entry(data, "arcs").level > 1).to.equal(true)
			expect(Logic.entry(data, "epees").level).to.equal(1)
			expect(Logic.kill(data, "poele", 10)).to.equal(0)
			data.maitriseArmes.arcs = { level = 100, xp = 0 }
			expect(Logic.kill(data, "arcs", 10)).to.equal(0)
		end)

		it("une traînée demande le niveau de la famille", function()
			local data = { level = 10, maitriseArmes = { epees = { level = 10, xp = 5 } } }
			expect(Logic.choose(data, "epees", "braise")).to.equal("niveau")
			expect(Logic.choose(data, "arcs", "argent")).to.equal("niveau")
			expect(Logic.choose(data, "epees", "violet")).to.equal("inconnue")
			expect(Logic.choose(data, "epees", "argent")).to.equal(nil)
			expect(data.maitriseArmes.epees.trainee).to.equal("argent")
			expect(data.maitriseArmes.epees.xp).to.equal(5)
			expect(Logic.choose(data, "epees", "origine")).to.equal(nil)
			expect(data.maitriseArmes.epees.trainee).to.equal(nil)
		end)

		it("le champ est facultatif, vérifié, et réparé sans bloquer le profil", function()
			local schema = DataSchema.new(PlayerDefaults)
			local data = schema.default(1800000000)
			expect(data.maitriseArmes).to.equal(nil)
			expect(schema.validate(data)).to.equal(true)
			data.maitriseArmes = { epees = { level = 12, xp = 3, trainee = "argent" } }
			expect(schema.validate(data)).to.equal(true)
			data.maitriseArmes.arcs = { level = 500, xp = -1 }
			local ok, why = schema.validate(data)
			expect(ok).to.equal(false)
			expect(why).to.equal("invalid maitriseArmes")
			local repaired = DataHealth.repair(data, PlayerDefaults)
			expect(schema.validate(repaired)).to.equal(true)
			expect(repaired.maitriseArmes.epees.level).to.equal(12)
			expect(repaired.maitriseArmes.arcs).to.equal(nil)
		end)

		it("le serveur compte l'arme tenue, pose le bonus et la traînée", function()
			essai(function(m, player, profile, kill)
				kill(1)
				expect(profile.maitriseArmes).to.equal(nil)
				expect(player:GetAttribute("MaitriseDegats_epees")).to.equal(nil)
				expect(player:GetAttribute("Geste_salut_maitre")).to.equal(nil)
				kill(30)
				expect(profile.maitriseArmes.epees.xp > 0 or profile.maitriseArmes.epees.level > 1).to.equal(
					true
				)
				profile.maitriseArmes.epees = { level = 24, xp = Mastery.xpFor(24) - 1 }
				kill(30)
				expect(player:GetAttribute("MaitriseDegats_epees")).to.equal(0.005)
				expect(player:GetAttribute("Geste_salut_maitre")).to.equal(true)
				expect(m.pushes[#m.pushes].name).to.equal("MaitriseArmesAvis")
				expect(player.Character:GetAttribute(Data.trailAttribute)).to.equal(nil)
				local answer = m.appelle(player, "MaitriseArmesTrainee", "epees", "braise")
				expect(answer.ok).to.equal(true)
				expect(player.Character:GetAttribute(Data.trailAttribute)).to.equal("braise")
				expect(m.appelle(player, "MaitriseArmesTrainee", "epees", "or").reason).to.equal(
					"niveau"
				)
				expect(answer.vue.best).to.equal(25)
				expect(answer.vue.held).to.equal("epees")
			end)
		end)

		it("drapeau éteint : rien n'est branché", function()
			local m = Faux.monde({
				doubles = {
					ProgressionService = {
						onKill = function()
							error("abonné alors que le drapeau est éteint")
						end,
					},
				},
			})
			m.service("MaitriseArmesService").start()
			local player = m.joueur(1, Faux.profil(1), 0, 0, 0)
			expect(player:GetAttribute("MaitriseDegats_epees")).to.equal(nil)
		end)
	end)
end
