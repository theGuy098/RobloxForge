--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local ChestPlan = Loader.load("logic", "ChestPlan")
local ChestData = Loader.load("data", "ChestData")
local ContinentData = Loader.load("data", "ContinentData")

local plan = ChestPlan.new(ContinentData, ChestData)
local all = plan.all()

return function()
	describe("ChestPlan", function()
		it("répartit des milliers de coffres sur le continent", function()
			expect(#all > 2500).to.equal(true)
		end)

		it("est déterministe", function()
			local again = ChestPlan.new(ContinentData, ChestData).all()
			expect(#again).to.equal(#all)
			local ids = {}
			for _, s in all do
				ids[s.id] = true
			end
			for _, s in again do
				expect(ids[s.id]).to.equal(true)
			end
		end)

		it("ne duplique aucun identifiant et reste sur le continent", function()
			local seen = {}
			for _, s in all do
				expect(seen[s.id]).to.equal(nil)
				seen[s.id] = true
				expect(s.x * s.x + s.z * s.z < ContinentData.radius ^ 2).to.equal(true)
			end
		end)

		it(
			"emploie les quatre raretés, avec des légendaires bien plus rares que les communs",
			function()
				local count = { commun = 0, rare = 0, epique = 0, legendaire = 0 }
				for _, s in all do
					count[s.rarity] += 1
				end
				expect(count.legendaire > 30).to.equal(true)
				expect(
					count.commun > count.rare
						and count.rare > count.epique
						and count.epique > count.legendaire
				).to.equal(true)
			end
		)

		it("cache les légendaires plus loin des routes que les communs", function()
			local sum = { commun = 0, legendaire = 0 }
			local n = { commun = 0, legendaire = 0 }
			for _, s in all do
				if s.rarity == "commun" or s.rarity == "legendaire" then
					local d = plan.roadDistance(s.x, s.z)
					if d < math.huge then
						sum[s.rarity] += d
						n[s.rarity] += 1
					end
				end
			end
			expect(sum.legendaire / n.legendaire > sum.commun / n.commun).to.equal(true)
		end)

		it("place des coffres en ville, au bord des routes, en campagne et en cachette", function()
			local kinds = {}
			for _, s in all do
				kinds[s.kind] = (kinds[s.kind] or 0) + 1
			end
			for _, kind in { "ville", "route", "sauvage", "cache" } do
				expect((kinds[kind] or 0) > 20).to.equal(true)
			end
		end)
	end)
end
