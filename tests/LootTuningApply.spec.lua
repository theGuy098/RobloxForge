--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local LootTuningApply = Loader.load("logic", "LootTuningApply")

-- Table de correction de test : une seule tranche corrigée, valeurs hors bornes incluses.
local function tuningWith(tierMultipliers, pity)
	return {
		tierMultipliers = tierMultipliers,
		pity = pity or { legendaire = { soft = 800, hard = 1000 } },
	}
end

return function()
	describe("tierOf", function()
		it("range les niveaux 1 à 25 dans la tranche 1 (même formule que LootService)", function()
			expect(LootTuningApply.tierOf(1)).to.equal(1)
			expect(LootTuningApply.tierOf(25)).to.equal(1)
		end)

		it("passe à la tranche suivante exactement après un multiple de 25", function()
			expect(LootTuningApply.tierOf(26)).to.equal(2)
			expect(LootTuningApply.tierOf(125)).to.equal(5)
			expect(LootTuningApply.tierOf(126)).to.equal(6)
		end)

		it("borne les niveaux hors plage à la tranche 1 ou 8", function()
			expect(LootTuningApply.tierOf(0)).to.equal(1)
			expect(LootTuningApply.tierOf(-40)).to.equal(1)
			expect(LootTuningApply.tierOf(200)).to.equal(8)
			expect(LootTuningApply.tierOf(9999)).to.equal(8)
		end)

		it("refuse un niveau NaN ou infini plutôt que d'inventer une tranche", function()
			expect(pcall(LootTuningApply.tierOf, 0 / 0)).to.equal(false)
			expect(pcall(LootTuningApply.tierOf, math.huge)).to.equal(false)
			expect(pcall(LootTuningApply.tierOf, "150")).to.equal(false)
		end)
	end)

	describe("multiplierFor", function()
		it("reste dans [1 ; 15] pour tous les niveaux, avec la table générée", function()
			for level = 1, 300, 7 do
				local multiplier = LootTuningApply.multiplierFor(level)
				expect(multiplier >= LootTuningApply.MIN_MULTIPLIER).to.be.ok()
				expect(multiplier <= LootTuningApply.MAX_MULTIPLIER).to.be.ok()
			end
		end)

		it("borne une valeur trop forte au plafond de 15 sans la modifier dans la table", function()
			local tuning = tuningWith({ [6] = 40 })
			expect(LootTuningApply.multiplierFor(150, tuning)).to.equal(15)
			expect(tuning.tierMultipliers[6]).to.equal(40)
		end)

		it("ne descend jamais sous 1 et traite une tranche absente ou illisible comme 1", function()
			local tuning = tuningWith({ [6] = 0.2, [7] = 0 / 0 })
			expect(LootTuningApply.multiplierFor(150, tuning)).to.equal(1)
			expect(LootTuningApply.multiplierFor(175, tuning)).to.equal(1)
			expect(LootTuningApply.multiplierFor(10, tuning)).to.equal(1)
		end)
	end)

	describe("scaleCount", function()
		it("ne crée jamais de matériau : une quantité nulle reste nulle", function()
			expect(LootTuningApply.scaleCount(0, 150)).to.equal(0)
		end)

		it("ne corrige plus les niveaux 150+ avec la table générée", function()
			-- Ils valaient environ x15 tant qu'ils ne lâchaient que de l'essence ; ils ont désormais les
			-- drops uniques et un matériau de silhouette (CreatureLoot), la table générée vaut donc 1.
			expect(LootTuningApply.scaleCount(1, 150)).to.equal(1)
			expect(LootTuningApply.scaleCount(2, 150)).to.equal(2)
		end)

		it("laisse la quantité inchangée dans les tranches de référence", function()
			expect(LootTuningApply.scaleCount(1, 20)).to.equal(1)
			expect(LootTuningApply.scaleCount(2, 120)).to.equal(2)
		end)

		it("arrondit au plus proche, demi vers le haut", function()
			local tuning = tuningWith({ [1] = 1.5 })
			expect(LootTuningApply.scaleCount(1, 10, tuning)).to.equal(2)
			expect(LootTuningApply.scaleCount(2, 10, tuning)).to.equal(3)
		end)

		it("ne réduit jamais une quantité, quel que soit le niveau", function()
			for level = 1, 250, 9 do
				for count = 1, 5 do
					expect(LootTuningApply.scaleCount(count, level) >= count).to.be.ok()
				end
			end
		end)

		it("est monotone en quantité : une quantité plus grande ne donne jamais moins", function()
			for count = 1, 20 do
				expect(
					LootTuningApply.scaleCount(count + 1, 175)
						>= LootTuningApply.scaleCount(count, 175)
				).to.be.ok()
			end
		end)

		it("refuse une quantité négative, NaN ou infinie", function()
			expect(pcall(LootTuningApply.scaleCount, -1, 150)).to.equal(false)
			expect(pcall(LootTuningApply.scaleCount, 0 / 0, 150)).to.equal(false)
			expect(pcall(LootTuningApply.scaleCount, math.huge, 150)).to.equal(false)
		end)

		it("est déterministe : mêmes entrées, même sortie", function()
			expect(LootTuningApply.scaleCount(2, 160)).to.equal(LootTuningApply.scaleCount(2, 160))
		end)
	end)

	describe("pityConfig", function()
		it("renvoie les trois raretés suivies, avec soft et hard", function()
			local config = LootTuningApply.pityConfig()
			expect(config.rare).to.be.ok()
			expect(config.epique).to.be.ok()
			expect(config.legendaire.soft).to.equal(800)
			expect(config.legendaire.hard).to.equal(1000)
		end)

		it("renvoie une copie : modifier le résultat ne touche pas aux données", function()
			local config = LootTuningApply.pityConfig()
			config.legendaire.hard = 1
			expect(LootTuningApply.pityConfig().legendaire.hard).to.equal(1000)
		end)

		it("refuse une configuration incohérente (soft au moins égal à hard)", function()
			local tuning = tuningWith({ [1] = 1 }, { legendaire = { soft = 50, hard = 50 } })
			expect(pcall(LootTuningApply.pityConfig, tuning)).to.equal(false)
		end)
	end)
end
