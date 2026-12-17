--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Crafting = Loader.load("logic", "Crafting")
local CraftingData = Loader.load("data", "CraftingData")
local MaterialData = Loader.load("data", "MaterialData")
local ConsumableData = Loader.load("data", "ConsumableData")
local CraftRecipeData = Loader.load("data", "CraftRecipeData")
local Strings = Loader.load("data", "Strings")

local crafting = Crafting.new(CraftingData, MaterialData, ConsumableData, CraftRecipeData)

local function newState(materials)
	return { skills = {}, materials = materials or {}, consumables = {}, ecus = 0 }
end

return function()
	describe("données", function()
		it("les recettes sont cohérentes avec les matériaux et consommables", function()
			expect(#crafting.validate()).to.equal(0)
		end)

		it("chaque consommable, station et matériau a un texte", function()
			for _, c in ConsumableData.consumables do
				expect(Strings.get("consumable_" .. c.id)).never.to.equal("consumable_" .. c.id)
			end
			for _, a in CraftingData.activities do
				expect(Strings.get("station_" .. a)).never.to.equal("station_" .. a)
			end
			for _, m in MaterialData.materials do
				expect(Strings.get("material_" .. m.id)).never.to.equal("material_" .. m.id)
			end
		end)
	end)

	describe("matériaux rares", function()
		it("une recette accepte les variantes rares (communs d'abord)", function()
			local state = newState({ fer_brut = 1, ["fer_brut@rare"] = 3 })
			local result = crafting.craft(state, "c_lingot_fer", 0)
			expect(result.ok).to.equal(true)
			expect(state.materials.fer_brut).to.equal(0)
			expect(state.materials["fer_brut@rare"] < 3).to.equal(true)
		end)

		it("vend une variante rare plus cher que la commune", function()
			local a = newState({ fer_brut = 1, ["fer_brut@legendaire"] = 1 })
			local _, _, common = crafting.sellMaterial(a, "fer_brut", 1)
			local _, _, legendary = crafting.sellMaterial(a, "fer_brut@legendaire", 1)
			expect(legendary > common).to.equal(true)
		end)
	end)

	describe("fabrication", function()
		it("consomme les matériaux et produit le résultat", function()
			local state = newState({ fer_brut = 5 })
			local result = crafting.craft(state, "c_lingot_fer", 0)
			expect(result.ok).to.equal(true)
			expect(state.materials.fer_brut).to.equal(3)
			expect(state.materials.lingot_fer).to.equal(1)
			expect(result.xpGained).to.equal(crafting.recipeXp(1))
		end)

		it("refuse sans matériaux, sans rien changer", function()
			local state = newState({ fer_brut = 1 })
			local result = crafting.craft(state, "c_lingot_fer", 0)
			expect(result.ok).to.equal(false)
			expect(result.reason).to.equal("missing_materials")
			expect(state.materials.fer_brut).to.equal(1)
			expect(state.materials.lingot_fer).to.equal(nil)
		end)

		it("refuse une recette au-dessus du niveau de l'activité", function()
			local state = newState({ herbe_pale = 4, cristal_givre = 2 })
			local result = crafting.craft(state, "c_potion_soin_sup", 0)
			expect(result.reason).to.equal("level_too_low")
		end)

		it("un consommable fabriqué va dans les consommables", function()
			local state = newState({ herbe_pale = 2 })
			crafting.craft(state, "c_potion_soin", 0)
			expect(state.consumables.potion_soin).to.equal(1)
		end)
	end)

	describe("anti-exploitation de l'XP", function()
		it("une recette triviale ne rapporte plus rien", function()
			expect(crafting.trivialFactor(1, 1)).to.equal(1)
			expect(crafting.trivialFactor(11, 1)).to.equal(1)
			expect(crafting.trivialFactor(20, 1) < 1).to.equal(true)
			expect(crafting.trivialFactor(60, 1)).to.equal(0)
		end)

		it("l'XP par heure est plafonnée, puis la fenêtre se renouvelle", function()
			local state = newState({ fer_brut = 100000 })
			local gained = 0
			for _ = 1, 5000 do
				gained += crafting.craft(state, "c_lingot_fer", 100).xpGained
			end
			local entry = crafting.skill(state, "fonderie")
			expect(gained <= crafting.hourlyCap(crafting.skill(state, "fonderie").level)).to.equal(
				true
			)
			expect(entry.windowXp <= crafting.hourlyCap(entry.level) + 1).to.equal(true)
			local before = entry.level * 1e6 + entry.xp
			crafting.craft(state, "c_lingot_fer", 100 + CraftingData.windowSeconds + 1)
			expect(entry.windowXp > 0).to.equal(true)
			expect(before >= 0).to.equal(true)
		end)

		it("un artisan atteint un niveau significatif sans combattre (simulation 100 h)", function()
			local state = newState({
				fer_brut = 1e9,
				herbe_pale = 1e9,
				cristal_givre = 1e9,
				braise_pure = 1e9,
				farine_cendre = 1e9,
			})
			local order = {
				"c_panacee",
				"c_elixir_vital",
				"c_potion_soin_majeure",
				"c_potion_soin_sup",
				"c_potion_soin",
			}
			local now = 0
			for _ = 1, 100 do
				for _ = 1, 3000 do
					for _, id in order do
						local r = crafting.craft(state, id, now)
						if r.ok then
							break
						end
					end
				end
				now += CraftingData.windowSeconds
			end
			local alchimie = crafting.skill(state, "alchimie")
			print("niveau alchimie après 100 h : " .. alchimie.level)
			expect(alchimie.level >= 50).to.equal(true)
		end)
	end)

	describe("consommables et boutique", function()
		it("consume retire un exemplaire et refuse sans stock", function()
			local state = newState()
			state.consumables.potion_soin = 1
			local ok, _, def = crafting.consume(state, "potion_soin")
			expect(ok).to.equal(true)
			expect(def.effect).to.equal("heal")
			local ok2, reason = crafting.consume(state, "potion_soin")
			expect(ok2).to.equal(false)
			expect(reason).to.equal("none_owned")
		end)

		it("l'achat débite exactement le prix", function()
			local state = newState()
			state.ecus = 100
			local ok = crafting.buy(state, "potion_soin", 2)
			expect(ok).to.equal(true)
			expect(state.ecus).to.equal(100 - 80)
			local ok2, reason = crafting.buy(state, "potion_soin_sup", 1)
			expect(ok2).to.equal(false)
			expect(reason).to.equal("not_enough_ecus")
			expect(state.ecus).to.equal(20)
		end)

		it(
			"la vente de matériaux rapporte moins que leur valeur (pas de boucle d'argent)",
			function()
				local state = newState({ lingot_fer = 3 })
				local ok, _, gain = crafting.sellMaterial(state, "lingot_fer", 3)
				expect(ok).to.equal(true)
				expect(gain < crafting.materialValue("lingot_fer") * 3).to.equal(true)
				expect(state.materials.lingot_fer).to.equal(0)
				expect(state.ecus).to.equal(gain)
			end
		)
	end)
end
