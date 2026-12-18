--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local LootTuningGate = Loader.load("logic", "LootTuningGate")
local LootTuningApply = Loader.load("logic", "LootTuningApply")

-- Table de correction de test : tranche 6 doublée, les autres tranches inchangées.
local TEST_TUNING = {
	tierMultipliers = { [1] = 1, [2] = 1, [3] = 1, [4] = 1, [5] = 1, [6] = 2, [7] = 1, [8] = 1 },
	pity = { legendaire = { soft = 800, hard = 1000 } },
}

return function()
	describe("isEnabled", function()
		it("vaut true uniquement pour un drapeau égal à true", function()
			expect(LootTuningGate.isEnabled({ lootTuning = true })).to.equal(true)
		end)

		it("reste coupé quand le drapeau vaut false", function()
			expect(LootTuningGate.isEnabled({ lootTuning = false })).to.equal(false)
		end)

		it("reste coupé quand le drapeau est absent", function()
			expect(LootTuningGate.isEnabled({})).to.equal(false)
		end)

		it("reste coupé pour une valeur qui n'est pas un booléen (chaîne, nombre)", function()
			expect(LootTuningGate.isEnabled({ lootTuning = "true" })).to.equal(false)
			expect(LootTuningGate.isEnabled({ lootTuning = 1 })).to.equal(false)
		end)

		it("reste coupé quand la configuration n'est pas une table", function()
			expect(LootTuningGate.isEnabled(nil)).to.equal(false)
			expect(LootTuningGate.isEnabled(true)).to.equal(false)
		end)

		it("expose le nom de drapeau attendu par ServerConfig", function()
			expect(LootTuningGate.FLAG).to.equal("lootTuning")
		end)
	end)

	describe("monsterCount, drapeau coupé", function()
		it("renvoie la quantité inchangée pour toutes les tranches", function()
			for level = 1, 250 do
				expect(LootTuningGate.monsterCount(false, 1, level, TEST_TUNING)).to.equal(1)
				expect(LootTuningGate.monsterCount(false, 2, level, TEST_TUNING)).to.equal(2)
			end
		end)

		it("ne tient pas compte de la table de correction quand le drapeau est coupé", function()
			-- Même avec le tranche 6 doublée, un drapeau coupé ne change rien au niveau 150.
			expect(LootTuningGate.monsterCount(false, 1, 150, TEST_TUNING)).to.equal(1)
			expect(LootTuningGate.monsterCount(false, 1, 150)).to.equal(1)
		end)

		it("traite un drapeau non booléen comme coupé", function()
			expect(LootTuningGate.monsterCount(nil :: any, 1, 150, TEST_TUNING)).to.equal(1)
			expect(LootTuningGate.monsterCount("oui" :: any, 1, 150, TEST_TUNING)).to.equal(1)
		end)
	end)

	describe("monsterCount, drapeau actif", function()
		it("applique le multiplicateur de la tranche", function()
			-- Niveau 150 = tranche 6 : multiplicateur 2 dans la table de test.
			expect(LootTuningGate.monsterCount(true, 1, 150, TEST_TUNING)).to.equal(2)
			expect(LootTuningGate.monsterCount(true, 2, 150, TEST_TUNING)).to.equal(4)
		end)

		it("ne modifie pas les tranches sans multiplicateur", function()
			expect(LootTuningGate.monsterCount(true, 2, 10, TEST_TUNING)).to.equal(2)
		end)

		it("donne le même résultat que LootTuningApply.scaleCount", function()
			for level = 1, 250, 7 do
				local expected = LootTuningApply.scaleCount(2, level, TEST_TUNING)
				expect(LootTuningGate.monsterCount(true, 2, level, TEST_TUNING)).to.equal(expected)
			end
		end)

		it("utilise la table générée quand aucune table n'est fournie", function()
			-- Tranche 1 : multiplicateur 1 dans LootTuning, donc la quantité ne change pas.
			expect(LootTuningGate.monsterCount(true, 2, 10)).to.equal(2)
		end)

		it("ne crée pas de matériau depuis une quantité nulle", function()
			expect(LootTuningGate.monsterCount(true, 0, 150, TEST_TUNING)).to.equal(0)
		end)

		it(
			"renvoie la quantité d'origine quand le niveau est invalide au lieu d'échouer",
			function()
				expect(LootTuningGate.monsterCount(true, 1, 0 / 0, TEST_TUNING)).to.equal(1)
				expect(LootTuningGate.monsterCount(true, 1, "150" :: any, TEST_TUNING)).to.equal(1)
			end
		)

		it("renvoie la quantité d'origine quand la quantité est négative", function()
			expect(LootTuningGate.monsterCount(true, -1, 150, TEST_TUNING)).to.equal(-1)
		end)
	end)

	describe("déterminisme", function()
		it("donne le même résultat à chaque appel", function()
			local first = LootTuningGate.monsterCount(true, 2, 160, TEST_TUNING)
			local second = LootTuningGate.monsterCount(true, 2, 160, TEST_TUNING)
			expect(first).to.equal(second)
		end)
	end)
end
