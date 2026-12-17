--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local ChestData = Loader.load("data", "ChestData")
local ChestPlan = Loader.load("logic", "ChestPlan")
local ContinentData = Loader.load("data", "ContinentData")
local PoiData = Loader.load("data", "PoiData")
local PoiPlan = Loader.load("logic", "PoiPlan")

local chests = ChestPlan.new(ContinentData, ChestData)
local plan = PoiPlan.new(chests, PoiData)
local all = plan.all()
local counts = { grotte = 0, bosquet = 0, forteresse = 0, ruines = 0 }
for _, poi in all do
	counts[poi.kind] += 1
end

return function()
	describe("PoiPlan", function()
		it("répartit des centaines de lieux de chaque type", function()
			expect(#all > 300).to.equal(true)
			for _, n in counts do
				expect(n > 20).to.equal(true)
			end
		end)

		it("est déterministe", function()
			local again = PoiPlan.new(ChestPlan.new(ContinentData, ChestData), PoiData).all()
			expect(#again).to.equal(#all)
		end)

		it("évite les villes et les routes", function()
			for _, poi in all do
				expect(chests.inTown(poi.x, poi.z, 100)).to.equal(false)
				expect(chests.roadDistance(poi.x, poi.z) >= 140).to.equal(true)
			end
		end)
	end)
end
