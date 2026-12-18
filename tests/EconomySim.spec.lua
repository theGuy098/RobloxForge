--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local EconomySim = Loader.load("logic", "EconomySim")

-- Courbe de niveaux de test, du même type que Progression.minutesPerLevel.
local function minutesPerLevel(level)
	return 10 * (1 + (level - 1) / 30) ^ 1.327
end

-- Configuration de base, réduite (200 joueurs) pour que la suite reste rapide.
local function config(overrides)
	local result = {
		days = 30,
		players = 200,
		baseHourlyIncome = 300,
		incomePivotLevel = 20,
		respecAllHours = 2,
		minutesPerLevel = minutesPerLevel,
		saleTax = 0.12,
		listingFee = 0.025,
		marketEnabled = true,
	}
	for key, value in overrides or {} do
		result[key] = value
	end
	return result
end

local function run(overrides, seed)
	local report, reason = EconomySim.run(config(overrides), seed or 42)
	assert(report ~= nil, "simulation refusée : " .. tostring(reason))
	return report
end

local function sameSeries(a, b)
	if #a ~= #b then
		return false
	end
	for index = 1, #a do
		if a[index] ~= b[index] then
			return false
		end
	end
	return true
end

return function()
	describe("générateur à graine", function()
		it("donne la même suite pour la même graine", function()
			expect(sameSeries(EconomySim.uniforms(7, 50), EconomySim.uniforms(7, 50))).to.equal(
				true
			)
		end)

		it("donne une suite différente pour une autre graine", function()
			expect(sameSeries(EconomySim.uniforms(7, 50), EconomySim.uniforms(8, 50))).to.equal(
				false
			)
		end)

		it("reste dans l'intervalle [0 ; 1[", function()
			for _, value in EconomySim.uniforms(123, 5000) do
				expect(value >= 0).to.equal(true)
				expect(value < 1).to.equal(true)
			end
		end)

		it("a une moyenne proche de 0,5 sur un grand échantillon", function()
			local values = EconomySim.uniforms(2026, 20000)
			local total = 0
			for _, value in values do
				total += value
			end
			expect(math.abs(total / #values - 0.5)).to.be.lessThan(0.01)
		end)

		it("donne la graine 0 sans erreur ni suite constante", function()
			local values = EconomySim.uniforms(0, 10)
			expect(values[1]).to.never.equal(values[2])
		end)
	end)

	describe("run", function()
		it("produit le même rapport pour la même configuration et la même graine", function()
			local first = run({}, 99)
			local second = run({}, 99)
			expect(first.totals.sources).to.equal(second.totals.sources)
			expect(first.totals.sinks).to.equal(second.totals.sinks)
			expect(sameSeries(first.supply, second.supply)).to.equal(true)
		end)

		it("change de résultat avec la graine", function()
			expect(run({}, 1).totals.farm).never.to.equal(run({}, 2).totals.farm)
		end)

		it("ne modifie pas la configuration reçue", function()
			local input = config({})
			EconomySim.run(input, 5)
			expect(input.days).to.equal(30)
			expect(input.players).to.equal(200)
			expect(input.profiles).to.equal(nil)
		end)

		it("donne une valeur par jour pour la masse, les créations et les destructions", function()
			local report = run({ days = 12 })
			expect(#report.supply).to.equal(12)
			expect(#report.sources).to.equal(12)
			expect(#report.sinks).to.equal(12)
		end)

		it(
			"respecte la conservation : masse finale = départ + créations − destructions",
			function()
				local report = run({ startingEcus = 500 })
				local expected = 500 * 200 + report.totals.sources - report.totals.sinks
				expect(math.abs(report.supply[30] - expected)).to.be.lessThan(0.001)
			end
		)

		it("ne laisse jamais la masse monétaire passer sous zéro", function()
			local report = run({})
			for _, value in report.supply do
				expect(value >= 0).to.equal(true)
			end
		end)

		it(
			"sans hôtel, ne prélève aucune taxe et crée des écus par la revente aux PNJ",
			function()
				local report = run({ marketEnabled = false })
				expect(report.totals.taxes).to.equal(0)
				expect(report.totals.npcResale > 0).to.equal(true)
			end
		)

		it("avec hôtel, ne crée aucun écu par revente aux PNJ et prélève des taxes", function()
			local report = run({ marketEnabled = true })
			expect(report.totals.npcResale).to.equal(0)
			expect(report.totals.taxes > 0).to.equal(true)
		end)

		it("sans hôtel, la masse finale est plus élevée qu'avec hôtel", function()
			-- La croissance relative sur 7 jours ne sert pas ici : elle est quasi identique dans les
			-- deux cas, car la masse est aussi plus grande sans hôtel.
			local with = run({ marketEnabled = true })
			local without = run({ marketEnabled = false })
			expect(without.supply[30] > with.supply[30]).to.equal(true)
		end)

		it("doubler les taxes ne change pas le volume de marchandises", function()
			local base = run({})
			local doubled = run({ saleTax = 0.24, listingFee = 0.05 })
			expect(doubled.totals.goodsValue).to.equal(base.totals.goodsValue)
		end)

		it("doubler les taxes ne fait pas plus que doubler les prélèvements", function()
			local base = run({})
			local doubled = run({ saleTax = 0.24, listingFee = 0.05 })
			expect(doubled.totals.taxes > base.totals.taxes).to.equal(true)
			expect(doubled.totals.taxes <= 2 * base.totals.taxes + 0.001).to.equal(true)
		end)

		it("répartit les joueurs selon les parts des profils", function()
			local report = run({})
			expect(report.profiles.casual.count).to.equal(100)
			expect(report.profiles.regular.count).to.equal(70)
			expect(report.profiles.intensive.count).to.equal(30)
		end)

		it("fait progresser les joueurs intensifs plus vite que les occasionnels", function()
			local report = run({})
			expect(report.profiles.intensive.meanLevel > report.profiles.casual.meanLevel).to.equal(
				true
			)
		end)

		it("fait monter le niveau moyen au-dessus du niveau de départ", function()
			local report = run({ startLevel = 1 })
			expect(report.meanLevel > 1).to.equal(true)
		end)

		it("calcule le ratio puits/sources à partir des totaux", function()
			local report = run({})
			expect(report.sinkSourceRatio).to.be.near(
				report.totals.sinks / report.totals.sources,
				1e-12
			)
		end)

		it("range la richesse : médiane ≤ 90e centile, et le rapport est au moins 1", function()
			local report = run({})
			expect(report.wealth.median <= report.wealth.p90).to.equal(true)
			expect(report.wealth.p90ToMedian >= 1).to.equal(true)
		end)

		it("accepte une simulation d'un seul jour", function()
			local report = run({ days = 1 })
			expect(#report.supply).to.equal(1)
		end)
	end)

	describe("validation", function()
		it("refuse une graine négative, fractionnaire ou hors de 32 bits", function()
			expect(select(2, EconomySim.run(config({}), -1))).to.be.ok()
			expect(select(2, EconomySim.run(config({}), 1.5))).to.be.ok()
			expect(select(2, EconomySim.run(config({}), 4294967296))).to.be.ok()
		end)

		it("refuse zéro jour ou zéro joueur", function()
			expect(select(2, EconomySim.run(config({ days = 0 }), 1))).to.be.ok()
			expect(select(2, EconomySim.run(config({ players = 0 }), 1))).to.be.ok()
		end)

		it("refuse un taux de taxe au-delà de 100 %", function()
			expect(select(2, EconomySim.run(config({ saleTax = 1.5 }), 1))).to.be.ok()
		end)

		it("refuse des parts de profils qui ne totalisent pas 1", function()
			local profiles = {
				casual = { share = 0.5, hoursPerDay = 1, respecFactor = 1 },
				regular = { share = 0.4, hoursPerDay = 2, respecFactor = 1 },
			}
			expect(select(2, EconomySim.run(config({ profiles = profiles }), 1))).to.be.ok()
		end)

		it("refuse des heures de jeu impossibles", function()
			local profiles = { only = { share = 1, hoursPerDay = 30, respecFactor = 1 } }
			expect(select(2, EconomySim.run(config({ profiles = profiles }), 1))).to.be.ok()
		end)

		it("refuse une configuration sans courbe de niveaux", function()
			local input = config({})
			input.minutesPerLevel = nil
			expect(select(2, EconomySim.run(input, 1))).to.be.ok()
		end)

		it("refuse un indicateur de marché qui n'est pas un booléen", function()
			expect(select(2, EconomySim.run(config({ marketEnabled = "oui" }), 1))).to.be.ok()
		end)

		it("refuse une configuration qui n'est pas une table", function()
			expect(select(2, EconomySim.run(nil :: any, 1))).to.be.ok()
		end)
	end)
end
