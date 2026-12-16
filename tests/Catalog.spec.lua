--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Catalog = Loader.load("logic", "Catalog")
local WeaponCatalog = Loader.load("data", "WeaponCatalog")
local MaterialData = Loader.load("data", "MaterialData")
local RecipeData = Loader.load("data", "RecipeData")
local Strings = Loader.load("data", "Strings")

return function()
	local catalog = Catalog.new(WeaponCatalog, MaterialData, RecipeData)

	describe("catalogue chargé depuis les données", function()
		it("est cohérent (identifiants uniques, références valides)", function()
			expect(#catalog.validate()).to.equal(0)
		end)

		it("couvre les 12 catégories d'armes", function()
			expect(#WeaponCatalog.categories).to.equal(12)
			local seen = {}
			for _, weapon in WeaponCatalog.weapons do
				seen[weapon.category] = true
			end
			for _, category in WeaponCatalog.categories do
				expect(seen[category]).to.equal(true)
			end
		end)

		it("chaque recette produit une arme existante", function()
			for _, recipe in catalog.recipes() do
				expect(catalog.weapon(recipe.output) ~= nil).to.equal(true)
			end
		end)

		it("détecte un matériau inconnu dans une recette", function()
			local broken = Catalog.new(WeaponCatalog, MaterialData, {
				recipes = {
					{
						id = "x",
						output = "epees_001",
						level = 1,
						materialLevel = 1,
						inputs = { { material = "inconnu", count = 1 } },
					},
				},
			})
			expect(#broken.validate() > 0).to.equal(true)
		end)

		it("détecte un identifiant dupliqué", function()
			local broken = Catalog.new({
				categories = { "epees" },
				weapons = {
					{ id = "a", category = "epees", itemLevel = 1, material = "fer_brut" },
					{ id = "a", category = "epees", itemLevel = 1, material = "fer_brut" },
				},
			}, MaterialData, { recipes = {} })
			expect(#broken.validate() > 0).to.equal(true)
		end)
	end)

	describe("textes", function()
		it("chaque arme, catégorie et matériau a un nom dans la table de textes", function()
			for _, category in WeaponCatalog.categories do
				expect(Strings.get("category_" .. category)).never.to.equal("category_" .. category)
			end
			for _, weapon in WeaponCatalog.weapons do
				expect(Strings.get("weapon_" .. weapon.id)).never.to.equal("weapon_" .. weapon.id)
			end
			for _, material in MaterialData.materials do
				expect(Strings.get("material_" .. material.id)).never.to.equal(
					"material_" .. material.id
				)
			end
		end)
	end)
end
