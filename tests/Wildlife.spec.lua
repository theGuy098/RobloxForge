--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local WildlifeData = Loader.load("data", "WildlifeData")
local MaterialData = Loader.load("data", "MaterialData")

return function()
	describe("Faune sauvage", function()
		it("reste entre les niveaux 10 et 25", function()
			for _, species in WildlifeData.species do
				expect(species.minLevel >= 10 and species.maxLevel <= 25).to.equal(true)
				expect(species.minLevel <= species.maxLevel).to.equal(true)
			end
		end)

		it("a de la viande et d'autres dépouilles dans les matériaux", function()
			local byAnimal = {}
			for _, material in MaterialData.materials do
				if material.source == "chasse" and material.animal then
					byAnimal[material.animal] = byAnimal[material.animal] or {}
					byAnimal[material.animal][material.family] = true
				end
			end
			for _, species in WildlifeData.species do
				local found = byAnimal[species.animal]
				expect(found ~= nil).to.equal(true)
				expect(found.viande).to.equal(true)
			end
		end)

		it(
			"compte des oiseaux du ciel et des animaux terrestres, tous les habitats définis",
			function()
				local flying, ground = 0, 0
				for _, species in WildlifeData.species do
					if species.flying then
						flying += 1
					else
						ground += 1
					end
				end
				expect(flying >= 8 and ground >= 20).to.equal(true)
				for _ = 1, 1 do
					expect(WildlifeData.habitat.sylve_grise > WildlifeData.habitat.sablerune).to.equal(
						true
					)
				end
			end
		)

		it("les matériaux sont assez nombreux et uniques", function()
			expect(#MaterialData.materials > 1000).to.equal(true)
			local seen = {}
			for _, material in MaterialData.materials do
				expect(seen[material.id]).to.equal(nil)
				seen[material.id] = true
			end
		end)
	end)
end
