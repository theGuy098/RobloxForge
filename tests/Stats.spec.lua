--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Stats = Loader.load("logic", "Stats")
local ProgressionData = Loader.load("data", "ProgressionData")

local stats =
	Stats.new(ProgressionData.stats, ProgressionData.advancements, ProgressionData.economy)

local function newState(level, unspent, ecus)
	local pool = {}
	for _, name in ProgressionData.stats.names do
		pool[name] = ProgressionData.stats.startingPointsPerStat
	end
	return { level = level, unspentPoints = unspent, stats = pool, ecus = ecus or 0 }
end

return function()
	describe("valeur d'une stat", function()
		it("vaut la base de niveau sans point investi", function()
			expect(stats.statValue(1, 0)).to.be.near(10, 1e-9)
			expect(stats.statValue(100, 0)).to.be.near(10 * (1 + 0.05 * 99), 1e-9)
		end)

		it("donne un gain relatif par point identique à bas et à haut niveau", function()
			local reference = nil
			for _, level in { 1, 10, 50, 100, 300, 500 } do
				for _, points in { 0, 50, 180 } do
					local relative = stats.statValue(level, points + 1)
							/ stats.statValue(level, points)
						- 1
					reference = reference or relative
					expect(relative).to.be.near(reference, 1e-12)
				end
			end
			expect(reference).to.be.near(0.0035, 1e-12)
		end)
	end)

	describe("plafond de 60 %", function()
		it("vaut 60 % des points totaux, arrondi vers le bas", function()
			-- Points totaux = 3 x niveau + 60 de départ (10 dans chacune des 6 stats).
			expect(stats.totalPoints(1)).to.equal(63)
			expect(stats.maxPointsPerStat(1)).to.equal(37)
			expect(stats.maxPointsPerStat(20)).to.equal(72)
			expect(stats.maxPointsPerStat(300)).to.equal(576)
		end)

		it("laisse dépasser 1 point dès le niveau 1 grâce aux points de départ", function()
			local state = newState(1, 3)
			expect(state.stats.Force).to.equal(10)
			expect(stats.allocate(state, "Force", 1)).to.equal(true)
			expect(state.stats.Force).to.equal(11)
		end)
	end)

	describe("répartition des points", function()
		it("dépense des points non dépensés", function()
			local state = newState(10, 30)
			local ok = stats.allocate(state, "Force", 10)
			expect(ok).to.equal(true)
			expect(state.stats.Force).to.equal(20)
			expect(state.unspentPoints).to.equal(20)
		end)

		it(
			"refuse une stat inconnue, une quantité invalide et un manque de points sans rien modifier",
			function()
				local state = newState(10, 5)
				expect(select(2, stats.allocate(state, "Chance", 1))).to.equal("unknown_stat")
				expect(select(2, stats.allocate(state, "Force", 0))).to.equal("invalid_amount")
				expect(select(2, stats.allocate(state, "Force", -3))).to.equal("invalid_amount")
				expect(select(2, stats.allocate(state, "Force", 1.5))).to.equal("invalid_amount")
				expect(select(2, stats.allocate(state, "Force", 0 / 0))).to.equal("invalid_amount")
				expect(select(2, stats.allocate(state, "Force", 6))).to.equal("not_enough_points")
				expect(state.unspentPoints).to.equal(5)
				expect(state.stats.Force).to.equal(10)
			end
		)

		it("refuse de dépasser le plafond de 60 %", function()
			local state = newState(20, 100)
			-- Plafond du niveau 20 : 72 points au total dans la stat (10 de départ compris).
			expect(stats.allocate(state, "Force", 62)).to.equal(true)
			local ok, reason = stats.allocate(state, "Force", 1)
			expect(ok).to.equal(false)
			expect(reason).to.equal("cap_reached")
			expect(state.stats.Force).to.equal(72)
		end)
	end)

	describe("réattribution", function()
		it("coûte 2 h de farm pour tout et 0,6 h pour une stat", function()
			expect(stats.respecCost(100, false)).to.equal(3600)
			expect(stats.respecCost(100, true)).to.equal(1080)
			expect(stats.respecCost(300, false)).to.equal(9600)
		end)

		it("rend les points et retire les Écus", function()
			local state = newState(100, 0, 5000)
			state.stats.Force = 110
			state.stats.Esprit = 60
			state.unspentPoints = 150
			local ok, _, cost = stats.respec(state, nil)
			expect(ok).to.equal(true)
			expect(cost).to.equal(3600)
			expect(state.ecus).to.equal(1400)
			expect(state.unspentPoints).to.equal(300)
			-- Les 10 points de départ restent acquis.
			expect(state.stats.Force).to.equal(10)
			expect(state.stats.Esprit).to.equal(10)
		end)

		it("réattribue une seule stat", function()
			local state = newState(100, 0, 2000)
			state.stats.Force = 110
			state.stats.Esprit = 60
			local ok = stats.respec(state, "Force")
			expect(ok).to.equal(true)
			expect(state.stats.Force).to.equal(10)
			expect(state.stats.Esprit).to.equal(60)
			expect(state.unspentPoints).to.equal(100)
			expect(state.ecus).to.equal(920)
		end)

		it("refuse sans assez d'Écus ou sans rien à réattribuer, sans rien modifier", function()
			local poor = newState(100, 0, 10)
			poor.stats.Force = 15
			local ok, reason = stats.respec(poor, nil)
			expect(ok).to.equal(false)
			expect(reason).to.equal("not_enough_ecus")
			expect(poor.stats.Force).to.equal(15)
			local empty = newState(100, 300, 99999)
			expect(select(2, stats.respec(empty, nil))).to.equal("nothing_to_reset")
			expect(empty.ecus).to.equal(99999)
			expect(select(2, stats.respec(empty, "Chance"))).to.equal("unknown_stat")
		end)
	end)

	describe("avancements", function()
		it("démarrent au niveau 100 et reviennent tous les 100 niveaux", function()
			expect(stats.advancementCount(99)).to.equal(0)
			expect(stats.advancementCount(100)).to.equal(1)
			expect(stats.advancementCount(199)).to.equal(1)
			expect(stats.advancementCount(200)).to.equal(2)
			expect(stats.advancementCount(1000)).to.equal(10)
		end)

		it("donnent +15 % puis +3 points par avancement jusqu'à +30 %", function()
			expect(stats.advancementBonus(1)).to.be.near(0.15, 1e-12)
			expect(stats.advancementBonus(6)).to.be.near(0.30, 1e-12)
			expect(stats.advancementBonus(9)).to.be.near(0.30, 1e-12)
		end)

		it("tournent sur les 6 stats", function()
			expect(stats.advancementStat(1)).to.equal("Force")
			expect(stats.advancementStat(6)).to.equal("Concentration")
			expect(stats.advancementStat(7)).to.equal("Force")
		end)

		it("multiplient la valeur de la bonne stat seulement", function()
			expect(stats.advancementMultiplier(100, "Force")).to.be.near(1.15, 1e-12)
			expect(stats.advancementMultiplier(100, "Agilite")).to.equal(1)
			-- Avancement 1 : +15 % ; avancement 7 : +30 % (plafond), les deux sur la Force.
			expect(stats.advancementMultiplier(700, "Force")).to.be.near(1.15 * 1.30, 1e-12)
		end)
	end)

	describe("effets selon l'affinité", function()
		it("combat : sans point l'effet vaut 1, et monte avec l'affinité", function()
			expect(stats.combatEffect(0, 1)).to.equal(1)
			expect(stats.combatEffect(180, 1.0)).to.be.greaterThan(stats.combatEffect(180, 0.4))
		end)

		it("activité : saturant, borné par le bonus maximal", function()
			for _, points in { 0, 100, 540, 100000 } do
				local effect = stats.activityEffect(points, 1.0, 0.25)
				expect(effect >= 0).to.equal(true)
				expect(effect <= 0.25).to.equal(true)
			end
			expect(stats.activityEffect(180, 1.0, 0.1)).to.be.greaterThan(
				stats.activityEffect(180, 0.4, 0.1)
			)
		end)

		it("le plafond de 60 % limite l'avantage d'un build spécialisé au niveau 300", function()
			local capped = stats.maxPointsPerStat(300)
			local spread = stats.totalPoints(300) / 6
			local advantage = stats.statValue(300, capped) / stats.statValue(300, spread)
			expect(advantage).to.be.greaterThan(3.5)
			expect(advantage).to.be.lessThan(4.5)
		end)
	end)
end
