--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local WorldPlaces = Loader.load("logic", "WorldPlaces")
local ContinentData = Loader.load("data", "ContinentData")
local LocalWorldData = Loader.load("data", "LocalWorldData")
local NpcData = Loader.load("data", "NpcData")

return function()
	describe("lieux du monde chargé", function()
		it("ne propose que les villes construites dans le monde local", function()
			expect(#WorldPlaces.cities(false)).to.equal(3)
			local half = LocalWorldData.span / 2
			for _, place in WorldPlaces.cities(false) do
				expect(math.abs(place.x) < half and math.abs(place.z) < half).to.equal(true)
			end
		end)

		it("garde les villes du continent quand il est généré", function()
			expect(WorldPlaces.cities(true)).to.equal(ContinentData.cities)
		end)

		it("distingue une ville présente dans les deux mondes", function()
			expect(WorldPlaces.byId(false, "brechemoulin").z).to.equal(-720)
			expect(WorldPlaces.byId(true, "brechemoulin").z).to.equal(48000)
			expect(WorldPlaces.byId(false, "aureval")).to.equal(nil)
		end)

		it("reconnaît le mode du monde, local par défaut", function()
			local function world(value)
				return {
					GetAttribute = function(_, name)
						return if name == WorldPlaces.CONTINENT_ATTRIBUTE then value else nil
					end,
				}
			end
			expect(WorldPlaces.isContinent(nil)).to.equal(false)
			expect(WorldPlaces.isContinent(world(nil))).to.equal(false)
			expect(WorldPlaces.isContinent(world(false))).to.equal(false)
			expect(WorldPlaces.isContinent(world(true))).to.equal(true)
		end)

		it("donne un nom affichable à chaque ville locale", function()
			for _, place in WorldPlaces.cities(false) do
				expect(type(NpcData.placeNames[place.id])).to.equal("string")
			end
		end)
	end)
end
