--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local RegionMap = Loader.load("data", "RegionMap")
local Region = Loader.load("logic", "Region")
local Seeded = Loader.load("logic", "Seeded")

return function()
	describe("Region", function()
		it("compte dix régions, quatorze villes et quarante-deux lieux", function()
			expect(#RegionMap.regions).to.equal(10)
			expect(#RegionMap.towns).to.equal(14)
			expect(#RegionMap.places).to.equal(42)
		end)

		it("place chaque ville et chaque lieu dans sa région", function()
			local problems = {}
			for _, list in { RegionMap.towns, RegionMap.places } do
				for _, spot in list do
					local found = Region.regionAt(spot.x, spot.z)
					if found ~= spot.region then
						table.insert(problems, spot.id .. " -> " .. tostring(found))
					end
				end
			end
			assert(#problems == 0, table.concat(problems, ", "))
		end)

		it("donne à chaque région une ancienne région, sauf la Côte des Brisants", function()
			local seen = {}
			for _, region in RegionMap.regions do
				expect(region.minLevel < region.maxLevel).to.equal(true)
				if region.oldId == nil then
					expect(region.id).to.equal("cote_des_brisants")
				else
					expect(seen[region.oldId]).to.equal(nil)
					seen[region.oldId] = true
					expect(Region.fromOld(region.oldId)).to.equal(region.id)
				end
			end
			expect(Region.fromOld("val_d_aube")).to.equal("val_d_aube")
			expect(Region.fromOld("inconnue")).to.equal(nil)
		end)

		it("refuse les positions abîmées, la mer et l'extérieur", function()
			expect(Region.regionAt(0 / 0, 0)).to.equal(nil)
			expect(Region.regionAt(math.huge, 0)).to.equal(nil)
			expect(Region.regionAt(1e7, 0)).to.equal(nil)
			expect(Region.regionAt(-32999, -32999)).to.equal(nil)
		end)

		it("a des rangées complètes et croissantes", function()
			expect(#RegionMap.rows).to.equal(RegionMap.size)
			for _, runs in RegionMap.rows do
				local last = -1
				for i = 1, #runs, 2 do
					assert(
						runs[i] > last and runs[i + 1] >= 0 and runs[i + 1] <= 10,
						"donnée attendue absente ou fausse"
					)
					last = runs[i]
				end
				assert(last == RegionMap.size - 1, "donnée attendue absente ou fausse")
			end
		end)

		it("ne plante jamais sur 5 000 points au hasard", function()
			local random = Seeded.new("regions")
			local land = 0
			for _ = 1, 5000 do
				local id = Region.regionAt(random() * 70000 - 35000, random() * 70000 - 35000)
				if id ~= nil then
					assert(Region.get(id) ~= nil, "donnée attendue absente ou fausse")
					land += 1
				end
			end
			expect(land > 1500).to.equal(true)
		end)

		it("trouve la ville et le lieu proches", function()
			expect(Region.townAt(-1000, -1000).id).to.equal("aureval")
			expect(Region.townAt(-20000, -20000)).to.equal(nil)
			expect(Region.placeNear(9840, -20100, 100).id).to.equal("refuge_des_trois_feux")
		end)
	end)
end
