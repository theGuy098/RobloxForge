--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local WildlifeData = Loader.load("data", "WildlifeData")
local MaterialData = Loader.load("data", "MaterialData")

-- Matériaux entrant dans au moins une recette (forge, artisanat, cuisine).
local function usedMaterials()
	local used = {}
	for _, name in { "RecipeData", "CraftRecipeData", "CookingData" } do
		local data = Loader.load("data", name)
		for _, recipe in data.recipes or {} do
			for _, input in recipe.inputs or {} do
				used[input.material or input.id] = true
			end
		end
	end
	return used
end

return function()
	describe("Butin de la faune", function()
		it(
			"chaque espèce donne de la viande et une peau ou des plumes, qui servent en recette",
			function()
				local used = usedMaterials()
				local byAnimal = {}
				for _, material in MaterialData.materials do
					if material.source == "chasse" and material.animal then
						byAnimal[material.animal] = byAnimal[material.animal] or {}
						table.insert(byAnimal[material.animal], material)
					end
				end
				for _, species in WildlifeData.species do
					local meat, hide, hideUsed, meatUsed = false, false, false, false
					for _, material in byAnimal[species.animal] or {} do
						if material.family == "viande" then
							meat = true
							meatUsed = meatUsed or used[material.id] == true
						elseif
							material.family == "cuir"
							or material.family == "fourrure"
							or material.family == "plume"
						then
							hide = true
							hideUsed = hideUsed or used[material.id] == true
						end
					end
					expect(meat).to.equal(true)
					expect(hide).to.equal(true)
					-- La viande se cuisine pour toutes les espèces.
					expect(meatUsed).to.equal(true)
				end
			end
		)

		it("les matériaux de chasse de la faune ont des identifiants uniques", function()
			local seen = {}
			for _, material in MaterialData.materials do
				if material.source == "chasse" then
					expect(seen[material.id]).to.equal(nil)
					seen[material.id] = true
				end
			end
		end)
	end)
end
