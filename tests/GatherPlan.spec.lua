--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local ChestPlan = Loader.load("logic", "ChestPlan")
local ChestData = Loader.load("data", "ChestData")
local ContinentData = Loader.load("data", "ContinentData")
local GatherPlan = Loader.load("logic", "GatherPlan")
local GatherData = Loader.load("data", "GatherData")
local MaterialData = Loader.load("data", "MaterialData")

local plan = GatherPlan.new(ChestPlan.new(ContinentData, ChestData), GatherData)

return function()
	describe("GatherPlan", function()
		it("est déterministe et place des points sur le continent", function()
			local total = 0
			for cx = -40, 40 do
				for cz = -40, 40 do
					local a = plan.cell(cx, cz)
					local b = GatherPlan.new(ChestPlan.new(ContinentData, ChestData), GatherData)
						.cell(cx, cz)
					expect(#a).to.equal(#b)
					total += #a
				end
			end
			expect(total > 100).to.equal(true)
		end)

		it("trouve un matériau pour chaque sorte et chaque région", function()
			local n = 0
			local rng = function()
				n += 0.137
				return n % 1
			end
			for region in GatherData.regionLevel do
				for _, kind in GatherData.order do
					if kind ~= "minerai" or true then
						local material =
							GatherPlan.pick(GatherData, MaterialData.bySource, kind, region, rng)
						expect(material ~= nil).to.equal(true)
					end
				end
			end
		end)

		it("ne donne que des familles cohérentes avec la sorte", function()
			local rng = Random and function()
				return 0.5
			end or function()
				return 0.5
			end
			local material =
				GatherPlan.pick(GatherData, MaterialData.bySource, "arbre", "sylve_grise", rng)
			expect(GatherPlan.matches("arbre", material.family)).to.equal(true)
		end)
	end)
end
