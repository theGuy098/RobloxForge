--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local ItemStats = Loader.load("logic", "ItemStats")

return function()
	describe("ItemStats", function()
		it("le modèle 26 ne dépasse jamais +25 % du modèle 1", function()
			expect(ItemStats.variantBonus(1)).to.equal(1)
			expect(math.abs(ItemStats.variantBonus(26) - 1.25) < 1e-9).to.equal(true)
			expect(ItemStats.power(100, "commun", 26) / ItemStats.power(100, "commun", 1) <= 1.2501).to.equal(
				true
			)
		end)
		it("le niveau pèse bien plus que le modèle", function()
			expect(ItemStats.power(200, "commun", 1) > ItemStats.power(100, "commun", 26) * 1.3).to.equal(
				true
			)
		end)
		it("arrondit par dizaines", function()
			expect(ItemStats.snapLevel(257)).to.equal(250)
			expect(ItemStats.snapLevel(3)).to.equal(10)
		end)
		it("le forgeron choisit entre 10 et son niveau", function()
			local levels = ItemStats.forgeLevels(300)
			expect(levels[1]).to.equal(10)
			expect(levels[#levels]).to.equal(300)
			expect(ItemStats.clampForgeLevel(999, 300)).to.equal(300)
			expect(ItemStats.clampForgeLevel(nil, 125)).to.equal(120)
		end)
		it("équipable à partir de 20 niveaux sous l'objet", function()
			expect(ItemStats.canEquip(240, 260)).to.equal(true)
			expect(ItemStats.canEquip(239, 260)).to.equal(false)
		end)
		it("brise le niveau de l'objet à celui du porteur", function()
			expect(ItemStats.effectivePower(800, "commun", 1, 150)).to.equal(
				ItemStats.power(150, "commun", 1)
			)
			expect(ItemStats.damageFactor(800, "commun", 1, 150)).to.equal(1)
		end)
		it("un objet très sous-niveau est plus faible", function()
			expect(ItemStats.damageFactor(10, "commun", 1, 100) < 0.6).to.equal(true)
		end)
		it("le butin reste dans la fourchette du joueur", function()
			for i = 0, 20 do
				local level = ItemStats.dropLevel(260, function()
					return i / 20
				end)
				expect(level >= 240 and level <= 260 and level % 10 == 0).to.equal(true)
			end
		end)
		it("rareté de matériau 99/0,6/0,3/0,1", function()
			expect(ItemStats.rollMaterialRarity(function()
				return 0.5
			end)).to.equal("commun")
			expect(ItemStats.rollMaterialRarity(function()
				return 0.992
			end)).to.equal("rare")
			expect(ItemStats.rollMaterialRarity(function()
				return 0.9985
			end)).to.equal("epique")
			expect(ItemStats.rollMaterialRarity(function()
				return 0.9995
			end)).to.equal("legendaire")
		end)
		it("clé de matériau", function()
			expect(ItemStats.materialKey("bois_chene", "rare")).to.equal("bois_chene@rare")
			local base, rarity = ItemStats.parseMaterialKey("bois_chene@rare")
			expect(base).to.equal("bois_chene")
			expect(rarity).to.equal("rare")
			expect(ItemStats.parseMaterialKey("bois_chene")).to.equal("bois_chene")
		end)
		it("piles : 50 équipements, 1000 autres", function()
			expect(#ItemStats.splitStacks(2500, 1000)).to.equal(3)
			local items = {}
			for i = 1, 120 do
				items[i] = { id = "i" .. i, defId = "epees_001", itemLevel = 10, rarity = "commun" }
			end
			local stacks = ItemStats.groupItems(items)
			expect(#stacks).to.equal(3)
			expect(stacks[1].count).to.equal(50)
			expect(stacks[3].count).to.equal(20)
		end)
	end)
end
