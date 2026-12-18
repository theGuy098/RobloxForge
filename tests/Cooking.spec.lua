--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Cooking = Loader.load("logic", "Cooking")
local CookingData = Loader.load("data", "CookingData")
local MaterialData = Loader.load("data", "MaterialData")
local StatusData = Loader.load("data", "StatusData")
local ProgressionData = Loader.load("data", "ProgressionData")
local ConsumableData = Loader.load("data", "ConsumableData")

-- Inventaire contenant exactement de quoi cuisiner une recette.
local function stockFor(recipe, extra)
	local inventory = {}
	for _, input in recipe.inputs do
		inventory[input.id] = input.count
	end
	for id, count in extra or {} do
		inventory[id] = count
	end
	return inventory
end

local function recipeOf(id)
	return Cooking.findRecipe(id)
end

local function statusIds()
	local ids = {}
	for _, status in StatusData.list do
		ids[status.id] = status
	end
	return ids
end

return function()
	describe("CookingData", function()
		it("contient au moins 30 recettes", function()
			expect(#CookingData.recipes >= 30).to.be.ok()
		end)

		it("a des identifiants de recette uniques", function()
			local seen = {}
			local duplicate = false
			for _, recipe in CookingData.recipes do
				if seen[recipe.id] then
					duplicate = true
				end
				seen[recipe.id] = true
			end
			expect(duplicate).to.equal(false)
		end)

		it("n'utilise que des identifiants de matériaux réels", function()
			local real = {}
			for _, material in MaterialData.materials do
				real[material.id] = true
			end
			for _, recipe in CookingData.recipes do
				for _, input in recipe.inputs do
					expect(real[input.id]).to.equal(true)
				end
			end
		end)

		it("ne réutilise aucun identifiant de ConsumableCatalog", function()
			local consumable = {}
			for _, entry in ConsumableData.consumables do
				consumable[entry.id] = true
			end
			for _, recipe in CookingData.recipes do
				expect(consumable[recipe.id]).to.never.equal(true)
			end
		end)

		it("respecte les catégories et les niveaux de métier", function()
			local categories = {}
			for _, name in CookingData.categories do
				categories[name] = true
			end
			for _, recipe in CookingData.recipes do
				expect(categories[recipe.category]).to.equal(true)
				expect(recipe.level >= 1 and recipe.level <= 100).to.be.ok()
			end
		end)

		it("garde toutes les durées d'effet entre 5 et 30 minutes", function()
			for _, recipe in CookingData.recipes do
				expect(recipe.durationSeconds >= CookingData.durationMin).to.be.ok()
				expect(recipe.durationSeconds <= CookingData.durationMax).to.be.ok()
			end
		end)

		it("ne donne que des statuts bénéfiques existants", function()
			local known = statusIds()
			for _, recipe in CookingData.recipes do
				for _, effect in recipe.effects do
					if effect.kind == "status" then
						expect(known[effect.statusId] ~= nil).to.be.ok()
						expect(known[effect.statusId].category).to.equal("bénéfique")
					end
				end
			end
		end)

		it("ne donne que des stats connues et des bonus bornés", function()
			local stats = {}
			for _, name in ProgressionData.stats.names do
				stats[name] = true
			end
			for _, recipe in CookingData.recipes do
				for _, effect in recipe.effects do
					if effect.kind == "stat" then
						expect(stats[effect.stat]).to.equal(true)
						expect(effect.amount > 0 and effect.amount <= CookingData.statMax).to.be.ok()
					end
				end
			end
		end)
	end)

	describe("Cooking.findRecipe", function()
		it("retrouve une recette par identifiant", function()
			expect(recipeOf("plat_ragout_de_sanglier") ~= nil).to.be.ok()
		end)
		it("renvoie nil pour une recette inconnue", function()
			expect(recipeOf("plat_fantome") == nil).to.be.ok()
		end)
	end)

	describe("Cooking.missing", function()
		it("renvoie une liste vide quand tout est là", function()
			local recipe = recipeOf("plat_soupe_de_poireau")
			expect(#Cooking.missing(recipe, stockFor(recipe))).to.equal(0)
		end)
		it("liste exactement la quantité qui manque", function()
			local recipe = recipeOf("plat_soupe_de_poireau")
			local stock = stockFor(recipe)
			stock["legume_poireau"] = 1
			local missing = Cooking.missing(recipe, stock)
			expect(#missing).to.equal(1)
			expect(missing[1].id).to.equal("legume_poireau")
			expect(missing[1].count).to.equal(1)
		end)
	end)

	describe("Cooking.quality", function()
		it("vaut 1 au niveau de la recette sans bonus", function()
			local recipe = recipeOf("plat_soupe_de_poireau")
			expect(Cooking.quality(recipe, recipe.level, 0.99)).to.equal(1)
		end)
		it("gagne un cran par tranche de 20 niveaux", function()
			local recipe = recipeOf("plat_soupe_de_poireau")
			expect(Cooking.quality(recipe, recipe.level + 20, 0.99)).to.equal(2)
		end)
		it("ajoute un cran bonus avec un jet faible", function()
			local recipe = recipeOf("plat_soupe_de_poireau")
			expect(Cooking.quality(recipe, recipe.level, 0.01)).to.equal(2)
		end)
		it("ne dépasse jamais la qualité maximale", function()
			local recipe = recipeOf("plat_soupe_de_poireau")
			expect(Cooking.quality(recipe, 100, 0.0)).to.equal(CookingData.qualityMax)
		end)
	end)

	describe("Cooking.craft", function()
		it("fabrique un plat et débite les ingrédients", function()
			local recipe = recipeOf("plat_soupe_de_poireau")
			local stock = stockFor(recipe)
			local result = Cooking.craft(recipe, stock, recipe.level, 0.99, 1000)
			expect(result.ok).to.equal(true)
			expect(result.dish.id).to.equal(recipe.id)
			expect(stock["legume_poireau"]).to.equal(0)
		end)
		it("refuse sans rien consommer si des ingrédients manquent", function()
			local recipe = recipeOf("plat_soupe_de_poireau")
			local stock = stockFor(recipe)
			stock["legume_navet"] = 0
			local result = Cooking.craft(recipe, stock, recipe.level, 0.5, 0)
			expect(result.ok).to.equal(false)
			expect(result.reason).to.equal("missing_ingredients")
			expect(stock["legume_poireau"]).to.equal(2)
		end)
		it("refuse un niveau de métier trop bas", function()
			local recipe = recipeOf("plat_civet_de_cerf")
			local result = Cooking.craft(recipe, stockFor(recipe), 1, 0.5, 0)
			expect(result.reason).to.equal("skill_too_low")
		end)
		it("refuse une recette inconnue", function()
			local result = Cooking.craft({ id = "plat_fantome" }, {}, 10, 0.5, 0)
			expect(result.reason).to.equal("unknown_recipe")
		end)
		it("refuse un jet hors de [0, 1[", function()
			local recipe = recipeOf("plat_soupe_de_poireau")
			expect(Cooking.craft(recipe, stockFor(recipe), recipe.level, 1, 0).reason).to.equal(
				"invalid_input"
			)
		end)
		it("pose une date de péremption selon la catégorie", function()
			local recipe = recipeOf("boi_cidre_de_pomme")
			local result = Cooking.craft(recipe, stockFor(recipe), recipe.level, 0.5, 1000)
			expect(result.dish.expiresAt).to.equal(1000 + CookingData.shelfLife.boisson)
		end)
		it("ne pose pas de date sans horloge", function()
			local recipe = recipeOf("boi_cidre_de_pomme")
			local result = Cooking.craft(recipe, stockFor(recipe), recipe.level, 0.5)
			expect(result.dish.expiresAt == nil).to.be.ok()
		end)
		it("grandit l'effet de stat avec la qualité", function()
			local recipe = recipeOf("plat_civet_de_cerf")
			local low = Cooking.craft(recipe, stockFor(recipe), recipe.level, 0.99, 0).dish
			local high = Cooking.craft(recipe, stockFor(recipe), recipe.level + 40, 0.99, 0).dish
			expect(high.effects[1].amount > low.effects[1].amount).to.be.ok()
		end)
		it("ne change pas les effets de statut avec la qualité", function()
			local recipe = recipeOf("plat_ragout_de_sanglier")
			local dish = Cooking.craft(recipe, stockFor(recipe), recipe.level + 40, 0.99, 0).dish
			expect(dish.effects[1].statusId).to.equal("regeneration")
			expect(dish.effects[1].amount == nil).to.be.ok()
		end)
		it("est déterministe pour des entrées identiques", function()
			local recipe = recipeOf("alc_elixir_de_force")
			local a = Cooking.craft(recipe, stockFor(recipe), recipe.level, 0.3, 5).dish
			local b = Cooking.craft(recipe, stockFor(recipe), recipe.level, 0.3, 5).dish
			expect(a.quality).to.equal(b.quality)
			expect(a.effects[1].amount).to.equal(b.effects[1].amount)
		end)
	end)

	describe("Cooking.canEat", function()
		it("autorise un plat avant sa péremption", function()
			expect(Cooking.canEat({ expiresAt = 100 } :: any, 99)).to.equal(true)
		end)
		it("refuse un plat périmé", function()
			expect(Cooking.canEat({ expiresAt = 100 } :: any, 100)).to.equal(false)
		end)
		it("refuse un temps invalide", function()
			expect(Cooking.canEat({ expiresAt = 100 } :: any, 0 / 0)).to.equal(false)
		end)
	end)

	describe("Cooking.consume et Cooking.activeBuffs", function()
		local function dishAt(id, category, startedAt, duration)
			return {
				id = id,
				category = category,
				quality = 1,
				durationSeconds = duration,
				effects = {},
				startedAt = startedAt,
			}
		end

		it("un seul plat actif par catégorie : le plus récent gagne", function()
			local list = {}
			list = Cooking.consume(list, dishAt("plat_a", "nourriture", 0, 600) :: any, 0)
			list = Cooking.consume(list, dishAt("plat_b", "nourriture", 100, 600) :: any, 100)
			local buffs = Cooking.activeBuffs(list, 150)
			expect(#buffs).to.equal(1)
			expect(buffs[1].id).to.equal("plat_b")
		end)
		it("garde des catégories différentes actives ensemble", function()
			local list = {}
			list = Cooking.consume(list, dishAt("plat_a", "nourriture", 0, 600) :: any, 0)
			list = Cooking.consume(list, dishAt("boi_b", "boisson", 0, 600) :: any, 0)
			expect(#Cooking.activeBuffs(list, 10)).to.equal(2)
		end)
		it("un effet n'est actif que pendant sa durée", function()
			local list = { dishAt("plat_a", "nourriture", 0, 600) :: any }
			expect(#Cooking.activeBuffs(list, 599)).to.equal(1)
			expect(#Cooking.activeBuffs(list, 600)).to.equal(0)
		end)
		it("n'est pas actif avant son début", function()
			local list = { dishAt("plat_a", "nourriture", 50, 600) :: any }
			expect(#Cooking.activeBuffs(list, 10)).to.equal(0)
		end)
		it("refuse de manger un plat périmé sans modifier la liste", function()
			local list = {}
			local dish: any = {
				id = "plat_a",
				category = "nourriture",
				quality = 1,
				durationSeconds = 600,
				effects = {},
				expiresAt = 5,
			}
			local result, reason = Cooking.consume(list, dish, 10)
			expect(reason).to.equal("spoiled")
			expect(#result).to.equal(0)
		end)
		it("refuse un temps invalide", function()
			local _, reason =
				Cooking.consume({}, dishAt("plat_a", "nourriture", 0, 600) :: any, 0 / 0)
			expect(reason).to.equal("invalid_time")
		end)
		it("ne modifie pas la liste d'origine", function()
			local list = { dishAt("plat_a", "nourriture", 0, 600) :: any }
			Cooking.consume(list, dishAt("plat_b", "nourriture", 10, 600) :: any, 10)
			expect(#list).to.equal(1)
			expect(list[1].id).to.equal("plat_a")
		end)
		it("renvoie les catégories actives dans l'ordre de CookingData", function()
			local list = {
				dishAt("alc_x", "potion", 0, 600) :: any,
				dishAt("plat_x", "nourriture", 0, 600) :: any,
			}
			local buffs = Cooking.activeBuffs(list, 1)
			expect(buffs[1].category).to.equal("nourriture")
			expect(buffs[2].category).to.equal("potion")
		end)
	end)
end
