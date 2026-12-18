--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local LootPity = Loader.load("logic", "LootPity")
local Seeded = Loader.load("logic", "Seeded")

local TWO_RARITIES = { commun = 0.9, rare = 0.1 }
local ALL_RARITIES = { commun = 0.5, rare = 0.3, epique = 0.15, legendaire = 0.05 }

local function sumOf(weights)
	local total = 0
	for _, rarity in LootPity.ORDER do
		total += weights[rarity]
	end
	return total
end

-- Tire un résultat selon des poids ajustés (ordre de LootPity.ORDER).
local function drawFrom(weights, roll)
	local cumulative = 0
	for _, rarity in LootPity.ORDER do
		cumulative += weights[rarity]
		if roll < cumulative then
			return rarity
		end
	end
	return "legendaire"
end

-- Joue `draws` tirages pour un joueur et renvoie la liste des séries sans `rarity` (tirages avant
-- chaque obtention, compté en tirages totaux) et la plus longue série observée.
local function simulate(weights, rarity, draws, seed, config)
	local rng = Seeded.new(seed)
	local counters = {}
	local gaps = {}
	local current = 0
	local longest = 0
	local rank = { commun = 1, rare = 2, epique = 3, legendaire = 4 }
	for _ = 1, draws do
		local adjusted = LootPity.adjust(weights, counters, config)
		local result = drawFrom(adjusted, rng())
		counters = LootPity.update(counters, result, config)
		if rank[result] >= rank[rarity] then
			table.insert(gaps, current + 1)
			current = 0
		else
			current += 1
			longest = math.max(longest, current)
		end
	end
	return gaps, longest
end

-- Espérance théorique du nombre de tirages avant la première obtention, avec pitié :
-- E[T] = somme sur k >= 0 de P(T > k), où P(T > k) = produit des (1 - p(m)) pour m < k.
local function theoreticalDraws(base, spec)
	local survive = 1
	local expectation = 0
	for misses = 0, spec.hard do
		expectation += survive
		survive *= 1 - LootPity.probabilityAt(base, misses, spec)
	end
	return expectation
end

return function()
	describe("LootPity", function()
		it("renvoie une table de poids dont la somme vaut 1", function()
			for misses = 0, 25 do
				local adjusted = LootPity.adjust(TWO_RARITIES, { rare = misses })
				expect(math.abs(sumOf(adjusted) - 1) < 1e-9).to.equal(true)
			end
		end)

		it("ne produit jamais de poids négatif", function()
			for misses = 0, 25 do
				local adjusted = LootPity.adjust(ALL_RARITIES, {
					rare = misses,
					epique = misses * 2,
					legendaire = misses * 5,
				})
				for _, rarity in LootPity.ORDER do
					expect(adjusted[rarity] >= 0).to.equal(true)
				end
			end
		end)

		it("ne change rien sans compteur", function()
			local adjusted = LootPity.adjust(TWO_RARITIES, {})
			expect(adjusted.commun).to.be.near(0.9, 1e-12)
			expect(adjusted.rare).to.be.near(0.1, 1e-12)
		end)

		it("ne change rien avant le seuil soft", function()
			local adjusted = LootPity.adjust(TWO_RARITIES, { rare = 5 })
			expect(adjusted.rare).to.be.near(0.1, 1e-12)
			expect(adjusted.commun).to.be.near(0.9, 1e-12)
		end)

		it("augmente la probabilité dès le seuil soft", function()
			local adjusted = LootPity.adjust(TWO_RARITIES, { rare = 6 })
			expect(adjusted.rare).to.be.greaterThan(0.1)
		end)

		it("augmente la probabilité de façon croissante jusqu'à hard - 1", function()
			local previous = 0
			for misses = 6, 19 do
				local adjusted = LootPity.adjust(TWO_RARITIES, { rare = misses })
				expect(adjusted.rare).to.be.greaterThan(previous)
				previous = adjusted.rare
			end
			expect(previous < 1).to.equal(true)
		end)

		it("garantit la rareté au seuil hard", function()
			local adjusted = LootPity.adjust(TWO_RARITIES, { rare = 20 })
			expect(adjusted.rare).to.equal(1)
			expect(adjusted.commun).to.equal(0)
		end)

		it("prend la hausse sur les communs d'abord", function()
			local base = LootPity.adjust(TWO_RARITIES, {})
			local boosted = LootPity.adjust(TWO_RARITIES, { rare = 10 })
			local gained = boosted.rare - base.rare
			expect(gained > 0).to.equal(true)
			expect(base.commun - boosted.commun).to.be.near(gained, 1e-12)
		end)

		it("ne touche pas aux raretés non boostées", function()
			local adjusted = LootPity.adjust(ALL_RARITIES, { rare = 10 })
			expect(adjusted.epique).to.be.near(0.15, 1e-12)
			expect(adjusted.legendaire).to.be.near(0.05, 1e-12)
		end)

		it("finance la hausse du légendaire par les communs seulement", function()
			local adjusted = LootPity.adjust(ALL_RARITIES, { legendaire = 100 })
			expect(adjusted.legendaire).to.be.greaterThan(0.05)
			expect(adjusted.epique).to.be.near(0.15, 1e-12)
			expect(adjusted.rare).to.be.near(0.3, 1e-12)
			expect(ALL_RARITIES.commun - adjusted.commun).to.be.near(
				adjusted.legendaire - 0.05,
				1e-12
			)
		end)

		it("ne laisse jamais une hausse vider une rareté plus haute", function()
			local adjusted = LootPity.adjust(ALL_RARITIES, { rare = 19, epique = 59 })
			expect(adjusted.legendaire).to.be.near(0.05, 1e-12)
			expect(adjusted.epique).to.be.greaterThan(0)
			expect(sumOf(adjusted)).to.be.near(1, 1e-9)
		end)

		it(
			"garantit au moins une rareté haute à son seuil hard et écarte les plus basses",
			function()
				local adjusted = LootPity.adjust(ALL_RARITIES, { rare = 20 })
				expect(adjusted.commun).to.equal(0)
				expect(adjusted.rare > 0).to.equal(true)
				expect(math.abs(sumOf(adjusted) - 1) < 1e-9).to.equal(true)
			end
		)

		it("garantit le légendaire à son seuil hard", function()
			local adjusted = LootPity.adjust(ALL_RARITIES, { legendaire = 150 })
			expect(adjusted.legendaire).to.equal(1)
			expect(adjusted.rare).to.equal(0)
		end)

		it("accepte une table sans communs et sans compteur", function()
			local adjusted = LootPity.adjust({ rare = 1 }, {})
			expect(adjusted.rare).to.equal(1)
			expect(adjusted.commun).to.equal(0)
		end)

		it("rejette une configuration où soft n'est pas inférieur à hard", function()
			expect(function()
				LootPity.adjust(TWO_RARITIES, {}, { rare = { soft = 20, hard = 20 } })
			end).to.throw("soft")
		end)

		it("rejette une rareté suivie inconnue ou commune", function()
			expect(function()
				LootPity.validate({ mythique = { soft = 1, hard = 2 } })
			end).to.throw("inconnue")
			expect(function()
				LootPity.validate({ commun = { soft = 1, hard = 2 } })
			end).to.throw("inconnue")
		end)

		it("rejette un poids négatif, une rareté inconnue ou une somme nulle", function()
			expect(function()
				LootPity.adjust({ commun = -0.1, rare = 1.1 }, {})
			end).to.throw("poids invalide")
			expect(function()
				LootPity.adjust({ commun = 1, mythique = 0.1 }, {})
			end).to.throw("inconnue")
			expect(function()
				LootPity.adjust({ commun = 0, rare = 0 }, {})
			end).to.throw("positive")
		end)

		it("incrémente les compteurs des raretés non atteintes", function()
			local counters = LootPity.update({ rare = 2, epique = 5 }, "commun")
			expect(counters.rare).to.equal(3)
			expect(counters.epique).to.equal(6)
		end)

		it("remet à zéro une rareté égale ou supérieure au résultat", function()
			local counters = LootPity.update({ rare = 7, epique = 9 }, "rare")
			expect(counters.rare).to.equal(0)
			expect(counters.epique).to.equal(10)
			local reset = LootPity.update({ rare = 7, epique = 9 }, "legendaire")
			expect(reset.rare).to.equal(0)
			expect(reset.epique).to.equal(0)
		end)

		it("plafonne le compteur à hard", function()
			local counters = LootPity.update({ rare = 20 }, "commun")
			expect(counters.rare).to.equal(20)
		end)

		it("ne modifie pas la table de compteurs reçue", function()
			local counters = { rare = 3 }
			LootPity.update(counters, "commun")
			expect(counters.rare).to.equal(3)
		end)

		it("rejette une rareté tirée inconnue", function()
			expect(function()
				LootPity.update({}, "mythique")
			end).to.throw("inconnue")
		end)

		it("sérialise en entiers séparés par des virgules, dans l'ordre fixe", function()
			expect(LootPity.encode({})).to.equal("0,0,0")
			expect(LootPity.encode({ rare = 3, epique = 12, legendaire = 0 })).to.equal("3,12,0")
		end)

		it("relit exactement ce qui a été sérialisé", function()
			local counters = { rare = 7, epique = 33, legendaire = 149 }
			local restored = LootPity.decode(LootPity.encode(counters))
			expect(restored.rare).to.equal(7)
			expect(restored.epique).to.equal(33)
			expect(restored.legendaire).to.equal(149)
		end)

		it(
			"relit une sauvegarde abîmée sans erreur : champs invalides à 0, valeurs plafonnées",
			function()
				local restored = LootPity.decode("abc,-4,9999")
				expect(restored.rare).to.equal(0)
				expect(restored.epique).to.equal(0)
				expect(restored.legendaire).to.equal(150)
				local short = LootPity.decode("5")
				expect(short.rare).to.equal(5)
				expect(short.epique).to.equal(0)
				expect(short.legendaire).to.equal(0)
			end
		)

		it("est déterministe : même graine, mêmes tirages", function()
			local gapsA = simulate(TWO_RARITIES, "rare", 2000, "graine-test", nil)
			local gapsB = simulate(TWO_RARITIES, "rare", 2000, "graine-test", nil)
			expect(#gapsA).to.equal(#gapsB)
			expect(gapsA[1]).to.equal(gapsB[1])
			expect(gapsA[#gapsA]).to.equal(gapsB[#gapsB])
		end)

		it("l'espérance simulée des rares est proche de la théorie à 15 % près", function()
			local gaps = simulate(TWO_RARITIES, "rare", 20000, "rare-esperance", nil)
			local total = 0
			for _, gap in gaps do
				total += gap
			end
			local observed = total / #gaps
			local theory = theoreticalDraws(0.1, LootPity.DEFAULT_CONFIG.rare)
			expect(math.abs(observed - theory) / theory <= 0.15).to.equal(true)
		end)

		it(
			"l'espérance simulée des légendaires est proche de la théorie à 15 % près",
			function()
				local weights = { commun = 0.99, legendaire = 0.01 }
				local gaps = simulate(weights, "legendaire", 10000, "legendaire-esperance", nil)
				local total = 0
				for _, gap in gaps do
					total += gap
				end
				local observed = total / #gaps
				local theory = theoreticalDraws(0.01, LootPity.DEFAULT_CONFIG.legendaire)
				expect(math.abs(observed - theory) / theory <= 0.15).to.equal(true)
			end
		)

		it("la pitié réduit l'attente des rares par rapport au tirage sans pitié", function()
			local withPity = theoreticalDraws(0.1, LootPity.DEFAULT_CONFIG.rare)
			local withoutPity = 1 / 0.1
			expect(withPity).to.be.lessThan(withoutPity)
		end)

		it("ne dépasse jamais la garantie hard sur 10 000 tirages", function()
			local _, longest = simulate({ commun = 0.998, rare = 0.002 }, "rare", 10000, "dur", nil)
			expect(longest <= LootPity.DEFAULT_CONFIG.rare.hard).to.equal(true)
		end)

		it("ne dépasse jamais la garantie légendaire hard sur 10 000 tirages", function()
			local _, longest = simulate(
				{ commun = 0.999, legendaire = 0.001 },
				"legendaire",
				10000,
				"dur-legendaire",
				nil
			)
			expect(longest <= LootPity.DEFAULT_CONFIG.legendaire.hard).to.equal(true)
		end)

		it("la probabilité après pitié reste dans [base, 1] pour chaque tirage", function()
			local spec = { soft = 6, hard = 20 }
			for misses = 0, 30 do
				local p = LootPity.probabilityAt(0.1, misses, spec)
				expect(p >= 0.1 and p <= 1).to.equal(true)
			end
		end)

		it("accepte une configuration personnalisée", function()
			local config = { rare = { soft = 2, hard = 4 } }
			local adjusted = LootPity.adjust(TWO_RARITIES, { rare = 4 }, config)
			expect(adjusted.rare).to.equal(1)
		end)
	end)
end
