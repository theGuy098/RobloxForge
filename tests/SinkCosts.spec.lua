--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local SinkCosts = Loader.load("logic", "SinkCosts")
local SinkTuning = Loader.load("data", "SinkTuning")
local ItemStats = Loader.load("logic", "ItemStats")

return function()
	describe("SinkCosts", function()
		describe("multiplicateurs de rareté", function()
			it("un objet commun paie le coût normal", function()
				expect(SinkCosts.repairCost(100, "commun")).to.equal(100)
				expect(SinkCosts.craftFee(100, "commun")).to.equal(100)
			end)
			it("un objet rare coûte deux fois le coût normal", function()
				expect(SinkCosts.repairCost(100, "rare")).to.equal(200)
				expect(SinkCosts.craftFee(100, "rare")).to.equal(200)
			end)
			it("un objet épique coûte quatre fois le coût normal", function()
				expect(SinkCosts.repairCost(100, "epique")).to.equal(400)
				expect(SinkCosts.craftFee(100, "epique")).to.equal(400)
			end)
			it("un objet légendaire coûte huit fois le coût normal", function()
				expect(SinkCosts.repairCost(100, "legendaire")).to.equal(800)
				expect(SinkCosts.craftFee(100, "legendaire")).to.equal(800)
			end)
			it(
				"le multiplicateur de chaque rareté est exposé et conforme à la consigne",
				function()
					expect(SinkCosts.rarityMultiplier("commun")).to.equal(1)
					expect(SinkCosts.rarityMultiplier("rare")).to.equal(2)
					expect(SinkCosts.rarityMultiplier("epique")).to.equal(4)
					expect(SinkCosts.rarityMultiplier("legendaire")).to.equal(8)
				end
			)
			it("la table de réglages couvre exactement les raretés du jeu", function()
				for _, rarity in ItemStats.rarityOrder do
					expect(SinkTuning.rarityMultiplier[rarity]).to.be.ok()
				end
				local count = 0
				for _ in SinkTuning.rarityMultiplier do
					count += 1
				end
				expect(count).to.equal(#ItemStats.rarityOrder)
			end)
			it("le coût croît strictement avec la rareté, dans l'ordre du jeu", function()
				local previous = -1
				for _, rarity in ItemStats.rarityOrder do
					local cost = SinkCosts.repairCost(50, rarity)
					expect(cost > previous).to.equal(true)
					previous = cost
				end
			end)
		end)

		describe("arrondi", function()
			it("arrondit au supérieur un coût fractionnaire", function()
				-- 2,5 × 2 = 5 : exact, pas d'arrondi.
				expect(SinkCosts.repairCost(2.5, "rare")).to.equal(5)
				-- 0,3 × 4 = 1,2 : arrondi au supérieur, le joueur paie 2 écus.
				expect(SinkCosts.repairCost(0.3, "epique")).to.equal(2)
			end)
			it("un coût non nul ne tombe jamais à zéro", function()
				expect(SinkCosts.craftFee(0.01, "commun")).to.equal(1)
			end)
			it("un coût nul reste nul (rien à réparer, frais nul)", function()
				expect(SinkCosts.repairCost(0, "legendaire")).to.equal(0)
				expect(SinkCosts.craftFee(0, "rare")).to.equal(0)
			end)
			it("le résultat est toujours un entier", function()
				local cost = SinkCosts.repairCost(7.3, "rare")
				expect(math.floor(cost)).to.equal(cost)
			end)
		end)

		describe("entrées invalides", function()
			it("refuse une rareté inconnue avec une raison explicite", function()
				local cost, reason = SinkCosts.repairCost(100, "mythique")
				expect(cost).to.equal(nil)
				expect(reason).to.equal("unknown_rarity")
			end)
			it("refuse une rareté absente ou non textuelle", function()
				local cost, reason = SinkCosts.craftFee(100, nil)
				expect(cost).to.equal(nil)
				expect(reason).to.equal("unknown_rarity")
				local cost2, reason2 = SinkCosts.craftFee(100, 3)
				expect(cost2).to.equal(nil)
				expect(reason2).to.equal("unknown_rarity")
			end)
			it("refuse un coût de base négatif", function()
				local cost, reason = SinkCosts.repairCost(-1, "commun")
				expect(cost).to.equal(nil)
				expect(reason).to.equal("invalid_base")
			end)
			it("refuse un coût de base NaN, infini ou non numérique", function()
				expect(SinkCosts.repairCost(0 / 0, "rare")).to.equal(nil)
				expect(SinkCosts.repairCost(math.huge, "rare")).to.equal(nil)
				expect(SinkCosts.craftFee("100", "rare")).to.equal(nil)
			end)
			it("refuse un coût de base au-delà du plafond de sécurité", function()
				local cost, reason = SinkCosts.craftFee(SinkTuning.maxBaseCost + 1, "commun")
				expect(cost).to.equal(nil)
				expect(reason).to.equal("invalid_base")
			end)
			it("accepte exactement le plafond de sécurité", function()
				expect(SinkCosts.craftFee(SinkTuning.maxBaseCost, "commun")).to.equal(
					SinkTuning.maxBaseCost
				)
			end)
			it(
				"un refus ne renvoie aucun montant, même pour une rareté valide par ailleurs",
				function()
					local cost = SinkCosts.repairCost(-5, "legendaire")
					expect(cost).to.equal(nil)
				end
			)
		end)

		describe("déterminisme", function()
			it("la même entrée donne toujours la même sortie", function()
				local first = SinkCosts.repairCost(37, "epique")
				for _ = 1, 20 do
					expect(SinkCosts.repairCost(37, "epique")).to.equal(first)
				end
			end)
			it("réparation et frais suivent la même règle de rareté", function()
				for _, rarity in ItemStats.rarityOrder do
					expect(SinkCosts.repairCost(64, rarity)).to.equal(
						SinkCosts.craftFee(64, rarity)
					)
				end
			end)
		end)
	end)
end
