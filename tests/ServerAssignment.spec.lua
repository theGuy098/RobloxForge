--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local ServerAssignment = Loader.load("logic", "ServerAssignment")
local ServerConfig = Loader.load("data", "ServerConfig")

local config = ServerConfig.matchmaking

return function()
	describe("indice de puissance", function()
		it("est compris entre 0 et 100 et croît avec le niveau", function()
			local previous = -1
			for _, level in { 1, 10, 50, 100, 200, 300, 1000 } do
				local index = ServerAssignment.powerIndex(config, level, 0, 0)
				expect(index).to.be.greaterThan(previous)
				expect(index <= 100).to.equal(true)
				previous = index
			end
		end)

		it("tient compte de l'équipement et des quêtes", function()
			local base = ServerAssignment.powerIndex(config, 50, 0, 0)
			expect(ServerAssignment.powerIndex(config, 50, 50, 0)).to.be.greaterThan(base)
			expect(ServerAssignment.powerIndex(config, 50, 0, 50)).to.be.greaterThan(base)
		end)

		it("monte avec les quêtes difficiles réussies et baisse avec les échecs", function()
			local up = ServerAssignment.updateQuestScore(config, 10, 1, true)
			local down = ServerAssignment.updateQuestScore(config, 10, 1, false)
			expect(up).to.equal(10 + config.questGain)
			expect(down).to.equal(10 - config.questLoss)
			expect(ServerAssignment.updateQuestScore(config, 2, 1, false)).to.equal(0)
			expect(ServerAssignment.updateQuestScore(config, 99, 1, true)).to.equal(100)
			expect(ServerAssignment.updateQuestScore(config, 10, 0, true)).to.equal(10)
		end)
	end)

	describe("catégorie", function()
		it("attribue la bonne catégorie par seuil", function()
			expect(ServerAssignment.categoryFor(config, 0, nil)).to.equal("cendre")
			expect(ServerAssignment.categoryFor(config, 30, nil)).to.equal("fer")
			expect(ServerAssignment.categoryFor(config, 60, nil)).to.equal("argent")
			expect(ServerAssignment.categoryFor(config, 99, nil)).to.equal("aube")
		end)

		it("monte immédiatement quand le seuil est franchi", function()
			expect(ServerAssignment.categoryFor(config, 25, "cendre")).to.equal("fer")
		end)

		it("ne redescend pas dans la marge d'hystérésis", function()
			expect(ServerAssignment.categoryFor(config, 22, "fer")).to.equal("fer")
			expect(ServerAssignment.categoryFor(config, 19.9, "fer")).to.equal("cendre")
		end)
	end)

	describe("affectation", function()
		local listings = {
			{ jobId = "A", category = "fer", players = 5 },
			{ jobId = "B", category = "fer", players = 30 },
			{ jobId = "C", category = "fer", players = config.serverSize },
			{ jobId = "D", category = "argent", players = 10 },
		}

		it("reste sur place si le serveur n'a pas encore de catégorie", function()
			expect(ServerAssignment.decide(config, "fer", nil, listings).action).to.equal("stay")
		end)

		it("reste sur place si la catégorie correspond", function()
			expect(ServerAssignment.decide(config, "fer", "fer", listings).action).to.equal("stay")
		end)

		it("rejoint le serveur le plus peuplé qui n'est pas plein", function()
			local decision = ServerAssignment.decide(config, "fer", "cendre", listings)
			expect(decision.action).to.equal("join")
			expect(decision.jobId).to.equal("B")
		end)

		it("crée un serveur si aucun n'a de place", function()
			expect(ServerAssignment.decide(config, "aube", "cendre", listings).action).to.equal(
				"create"
			)
			expect(ServerAssignment.decide(config, "fer", "cendre", { listings[3] }).action).to.equal(
				"create"
			)
		end)
	end)

	describe("score d'équipement", function()
		local order = { "commun", "rare", "epique", "legendaire" }

		it("vaut 0 sans équipement et 100 avec le maximum", function()
			expect(ServerAssignment.equipmentScore(order, {}, 1)).to.equal(0)
			expect(ServerAssignment.equipmentScore(order, { "legendaire" }, 1)).to.equal(100)
		end)

		it("croît avec la rareté et ignore les raretés inconnues", function()
			local previous = 0
			for _, rarity in order do
				local score = ServerAssignment.equipmentScore(order, { rarity }, 1)
				expect(score).to.be.greaterThan(previous)
				previous = score
			end
			expect(ServerAssignment.equipmentScore(order, { "inconnue" }, 1)).to.equal(0)
		end)

		it("somme les rangs sur plusieurs emplacements, plafonné à 100", function()
			expect(ServerAssignment.equipmentScore(order, { "legendaire", "commun" }, 2)).to.equal(
				63
			)
			expect(ServerAssignment.equipmentScore(order, { "legendaire", "legendaire" }, 1)).to.equal(
				100
			)
			expect(ServerAssignment.equipmentScore(order, { "rare" }, 0)).to.equal(0)
		end)
	end)
end
