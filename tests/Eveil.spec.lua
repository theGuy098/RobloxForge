--!nocheck
-- Éveil au niveau 100 (drapeau `eveil`) : logique, profil, et service avec le drapeau allumé puis éteint.
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)

return function()
	local Eveil = Loader.load("logic", "Eveil")
	local Data = Loader.load("data", "EveilData")
	local Armes = Loader.load("data", "MaitriseArmesData")
	local DataSchema = Loader.load("logic", "DataSchema")
	local DataHealth = Loader.load("logic", "DataHealth")
	local PlayerDefaults = Loader.load("data", "PlayerDefaults")
	local Textes = require("../src/shared/data/textes/Eveil")
	local schema = DataSchema.new(PlayerDefaults)

	local function profile(level)
		local data = schema.default(1800000000)
		data.level = level
		return data
	end

	local function finish(data, family)
		local trial = Eveil.trialOf(family)
		for _ = 1, trial.kills do
			Eveil.kill(data, family, Data.monsterLevel)
		end
		for _ = 1, trial.clears do
			Eveil.clear(data, family)
		end
	end

	describe("éveil : logique", function()
		it("chaque famille d'arme a exactement une épreuve, avec ses textes fr et en", function()
			local seen = {}
			for _, trial in Data.trials do
				for _, family in trial.families do
					expect(seen[family]).to.equal(nil)
					seen[family] = true
				end
				expect(Textes.fr["eveil_essai_" .. trial.id]).to.be.ok()
				expect(Textes.en["eveil_armes_" .. trial.id]).to.be.ok()
			end
			for _, family in Armes.order do
				expect(seen[family]).to.equal(true)
			end
			for key in Textes.fr do
				expect(Textes.en[key]).to.be.ok()
			end
		end)

		it("rien ne compte avant le niveau 100, ni un monstre trop faible", function()
			local low = profile(99)
			Eveil.kill(low, "epees", 200)
			Eveil.clear(low, "epees")
			expect(low.eveil).to.equal(nil)
			local data = profile(100)
			Eveil.kill(data, "epees", Data.monsterLevel - 1)
			Eveil.kill(data, "pioche", 200)
			expect(data.eveil).to.equal(nil)
		end)

		it("réussie une fois, la voie se choisit une fois et ne se reprend pas", function()
			local data = profile(100)
			expect(Eveil.choose(data, "lame", "ardent")).to.equal("pas_fini")
			expect(data.eveil).to.equal(nil)
			finish(data, "dagues")
			local trial = Eveil.trialOf("dagues")
			Eveil.kill(data, "epees", 200)
			expect(data.eveil.essais.lame.kills).to.equal(trial.kills)
			expect(Eveil.bonus(data, "epees")).to.equal(0)
			expect(Eveil.choose(data, "lame", "rien")).to.equal("inconnu")
			expect(Eveil.choose(data, "lame", "ardent")).to.equal(nil)
			expect(Eveil.choose(data, "lame", "gardien")).to.equal("deja_choisi")
			local degats, garde = Eveil.bonus(data, "lances")
			expect(degats).to.equal(0.03)
			expect(garde).to.equal(0)
			expect(Eveil.bonus(data, "haches")).to.equal(0)
			data.level = 1 -- les points de stat du profil neuf sont ceux du niveau 1
			expect(schema.validate(data)).to.equal(true)
		end)

		it("profil : facultatif, gardé tel quel, refusé s'il est forgé", function()
			local data = profile(100)
			expect(data.eveil).to.equal(nil)
			finish(data, "arcs")
			Eveil.choose(data, "trait", "gardien")
			data.level = 1
			local repaired, repairs =
				DataHealth.repair(schema.migrate(data, 1800000000), PlayerDefaults)
			expect(#repairs).to.equal(0)
			expect(repaired.eveil.voies.trait).to.equal("gardien")
			data.eveil.essais.trait.kills = -1
			expect(schema.validate(data)).to.equal(false)
			data.eveil = { voies = { trait = 3 } }
			expect(schema.validate(data)).to.equal(false)
		end)
	end)

	if game ~= nil then
		return
	end

	describe("éveil : le service", function()
		local Faux = (require :: any)("./support/FauxServeur")
		local ServerConfig = Loader.load("data", "ServerConfig")

		local function monde(flag)
			local kills = {}
			local gestures = {}
			local m = Faux.monde({
				doubles = {
					ProgressionService = {
						onKill = function(fn)
							table.insert(kills, fn)
						end,
					},
					GestureService = {
						show = function(_, id)
							table.insert(gestures, id)
						end,
					},
				},
			})
			local before = ServerConfig.features.eveil
			ServerConfig.features.eveil = flag
			local service = m.service("EveilService")
			service.start()
			ServerConfig.features.eveil = before
			return m, service, kills, gestures
		end

		it("drapeau éteint : aucun remote, aucun comptage, aucun champ", function()
			local m, service, kills = monde(false)
			local data = profile(150)
			local player = m.joueur(1, data)
			service.receive(player, "dungeonCleared", { target = "col_gele" })
			expect(#kills).to.equal(0)
			expect(data.eveil).to.equal(nil)
			expect(pcall(m.appelle, player, "EveilEtat")).to.equal(false)
		end)

		it("le serveur compte avec l'arme tenue, puis pose le bonus de la voie choisie", function()
			local m, service, kills, gestures = monde(true)
			local data = profile(100)
			local player = m.joueur(1, data)
			player.Character:SetAttribute("WeaponCategory", "batons_lumiere")
			local trial = Eveil.trialOf("batons_lumiere")
			for _ = 1, trial.kills do
				kills[1](player, 100)
			end
			-- Un petit donjon ou un autre fait ne compte pas.
			service.receive(player, "dungeonCleared", { target = "galeries_du_phare" })
			service.receive(player, "bossKilled", { target = "col_gele" })
			expect(data.eveil.essais.secours.clears).to.equal(0)
			expect(m.appelle(player, "EveilChoisir", "secours", "gardien").reason).to.equal(
				"pas_fini"
			)
			for _ = 1, trial.clears do
				service.receive(player, "dungeonCleared", { target = "col_gele" })
			end
			local reply = m.appelle(player, "EveilChoisir", "secours", "gardien")
			expect(reply.ok).to.equal(true)
			expect(player:GetAttribute("EveilGarde_batons_lumiere")).to.equal(0.03)
			expect(player:GetAttribute("EveilDegats_batons_lumiere")).to.equal(nil)
			expect(player.Character:GetAttribute("EveilVoie")).to.equal("secours:gardien")
			expect(gestures[1]).to.equal("salut_maitre")
		end)
	end)
end
