--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local PerfBudget = Loader.load("logic", "PerfBudget")
local QualityPresets = Loader.load("data", "QualityPresets")

return function()
	describe("PerfBudget.partBudget", function()
		it("donne à une prairie sa part du plafond du préréglage", function()
			-- Le plafond de « haut » est de 3000 Parts ; une prairie n'en prend que 20 %.
			expect(PerfBudget.partBudget("haut", "prairie")).to.equal(600)
		end)

		it("réserve plus de Parts à la forêt dense qu'à la forêt claire", function()
			local dense = PerfBudget.partBudget("moyen", "foret_dense")
			local clear = PerfBudget.partBudget("moyen", "foret_claire")
			expect(dense > clear).to.equal(true)
		end)

		it("réserve le plus petit budget aux champs, sauf pour une zone inconnue", function()
			local fields = PerfBudget.partBudget("bas", "champs")
			expect(fields).to.equal(120)
			expect(PerfBudget.partBudget("bas", "zone_inconnue")).to.equal(fields)
		end)

		it("donne un budget plus grand quand le préréglage est plus riche", function()
			local low = PerfBudget.partBudget("tres_bas", "foret_dense")
			local mid = PerfBudget.partBudget("moyen", "foret_dense")
			local high = PerfBudget.partBudget("haut", "foret_dense")
			expect(low < mid).to.equal(true)
			expect(mid < high).to.equal(true)
		end)

		it("ne dépasse jamais le plafond du préréglage", function()
			for _, id in QualityPresets.order do
				local cap = QualityPresets.byId[id].plateauPartCap
				expect(PerfBudget.partBudget(id, "foret_dense") <= cap).to.equal(true)
			end
		end)

		it("renvoie un entier positif pour chaque préréglage et chaque zone", function()
			for _, id in QualityPresets.order do
				for _, zone in { "foret_dense", "foret_claire", "prairie", "champs", "capitale" } do
					local budget = PerfBudget.partBudget(id, zone)
					expect(budget).to.equal(math.floor(budget))
					expect(budget > 0).to.equal(true)
				end
			end
		end)

		it("utilise le préréglage le plus léger pour un identifiant inconnu", function()
			expect(PerfBudget.partBudget("ultra", "prairie")).to.equal(
				PerfBudget.partBudget("tres_bas", "prairie")
			)
		end)
	end)

	describe("PerfBudget.clampCount", function()
		it("garde la valeur voulue quand elle tient dans le budget", function()
			expect(PerfBudget.clampCount(40, 100)).to.equal(40)
		end)

		it("ramène la valeur voulue au budget quand elle le dépasse", function()
			expect(PerfBudget.clampCount(250, 100)).to.equal(100)
		end)

		it("accepte un budget égal à la valeur voulue", function()
			expect(PerfBudget.clampCount(100, 100)).to.equal(100)
		end)

		it("tronque les fractions vers le bas", function()
			expect(PerfBudget.clampCount(12.9, 100)).to.equal(12)
			expect(PerfBudget.clampCount(12, 10.7)).to.equal(10)
		end)

		it("renvoie 0 pour une valeur voulue négative", function()
			expect(PerfBudget.clampCount(-5, 100)).to.equal(0)
		end)

		it("renvoie 0 pour un budget négatif", function()
			expect(PerfBudget.clampCount(5, -100)).to.equal(0)
		end)

		it("renvoie 0 pour une valeur voulue NaN ou infinie, ou un budget infini", function()
			expect(PerfBudget.clampCount(0 / 0, 100)).to.equal(0)
			expect(PerfBudget.clampCount(math.huge, 100)).to.equal(0)
			expect(PerfBudget.clampCount(10, math.huge)).to.equal(0)
		end)

		it("renvoie 0 quand le budget est nul", function()
			expect(PerfBudget.clampCount(10, 0)).to.equal(0)
		end)

		it("ne renvoie jamais plus que le budget", function()
			for wanted = 0, 60, 7 do
				expect(PerfBudget.clampCount(wanted, 25) <= 25).to.equal(true)
			end
		end)
	end)

	describe("PerfBudget.report", function()
		it("ne renvoie rien quand tous les compteurs tiennent dans leur budget", function()
			local lines = PerfBudget.report({ { name = "Plateau", used = 900, budget = 1200 } })
			expect(#lines).to.equal(0)
		end)

		it("ne renvoie rien pour une liste vide", function()
			expect(#PerfBudget.report({})).to.equal(0)
		end)

		it("signale un dépassement avec le nombre de pièces et l'écart", function()
			local lines = PerfBudget.report({ { name = "Plateau", used = 1300, budget = 1200 } })
			expect(#lines).to.equal(1)
			expect(lines[1]).to.equal("Plateau : 1300 pièces pour un budget de 1200 (+100)")
		end)

		it("garde l'ordre reçu et ne signale que les dépassements", function()
			local lines = PerfBudget.report({
				{ name = "Forêt", used = 500, budget = 400 },
				{ name = "Prairie", used = 100, budget = 400 },
				{ name = "Rochers", used = 700, budget = 600 },
			})
			expect(#lines).to.equal(2)
			expect(string.find(lines[1], "Forêt", 1, true)).to.equal(1)
			expect(string.find(lines[2], "Rochers", 1, true)).to.equal(1)
		end)

		it("ne signale pas un compteur exactement égal à son budget", function()
			expect(#PerfBudget.report({ { name = "Herbe", used = 300, budget = 300 } })).to.equal(0)
		end)

		it("ignore les entrées mal formées au lieu de planter", function()
			local lines = PerfBudget.report({
				{ name = "", used = 0 / 0, budget = 10 },
				{ name = 42, used = 50, budget = 10 },
				{ name = "Valide", used = 50, budget = 10 },
			})
			expect(#lines).to.equal(1)
			expect(string.find(lines[1], "Valide", 1, true)).to.equal(1)
		end)

		it("arrondit les valeurs décimales à l'entier inférieur", function()
			local lines = PerfBudget.report({ { name = "Lucioles", used = 10.9, budget = 4.4 } })
			expect(lines[1]).to.equal("Lucioles : 10 pièces pour un budget de 4 (+6)")
		end)
	end)
end
