--!nocheck
-- Règle du PD §14.1. Remplace les tests de l'ancienne pénalité douce (écus, tombe, dette d'XP).
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local DeathPenalty = Loader.load("logic", "DeathPenalty")

local function seeded(seed)
	local state = seed
	return function()
		state = (state * 48271) % 2147483647
		return state / 2147483647
	end
end

local function compute(level, cause, extra)
	local context = { cause = cause or "monster" }
	for key, value in extra or {} do
		context[key] = value
	end
	return DeathPenalty.compute(level, context)
end

return function()
	describe("DeathPenalty", function()
		it("ne prend rien avant le niveau 5, quelle que soit la cause", function()
			for _, cause in { "monster", "environment", "player" } do
				local p = compute(4, cause)
				expect(p.xpFraction).to.equal(0)
				expect(p.durabilityLoss).to.equal(0)
				expect(p.dropChance).to.equal(0)
			end
		end)

		it(
			"face à un monstre ou au décor : 33 % d'un niveau, 10 d'usure, rien ne tombe",
			function()
				for _, cause in { "monster", "environment" } do
					local p = compute(5, cause)
					expect(p.xpFraction).to.equal(0.33)
					expect(p.durabilityLoss).to.equal(10)
					expect(p.dropChance).to.equal(0)
					expect(p.canLoseLevel).to.equal(false)
				end
			end
		)

		it("on ne perd un niveau qu'à partir du niveau 100", function()
			expect(compute(99).canLoseLevel).to.equal(false)
			expect(compute(100).canLoseLevel).to.equal(true)
		end)

		it("tué par un joueur : pas d'XP, 20 % par objet, 10 d'usure", function()
			local p = compute(150, "player", { killerLevel = 150 })
			expect(p.xpFraction).to.equal(0)
			expect(p.dropChance).to.equal(0.2)
			expect(p.durabilityLoss).to.equal(10)
		end)

		it(
			"protège d'un agresseur de plus de 30 niveaux, et après dix morts de sa main",
			function()
				expect(compute(20, "player", { killerLevel = 50 }).dropChance).to.equal(0.2)
				local far = compute(20, "player", { killerLevel = 51 })
				expect(far.dropChance).to.equal(0)
				expect(far.durabilityLoss).to.equal(0)
				expect(compute(20, "player", { previousKills = 9 }).dropChance).to.equal(0.2)
				expect(compute(20, "player", { previousKills = 10 }).dropChance).to.equal(0)
			end
		)

		it("refuse les entrées absurdes", function()
			for _, bad in { 0, -3, 0 / 0, math.huge } do
				expect(compute(bad)).to.equal(nil)
			end
			expect(compute(10, "magie")).to.equal(nil)
			expect(DeathPenalty.compute(10, nil)).to.equal(nil)
		end)

		it("ne fait jamais tomber un objet protégé", function()
			local carried = {
				{ kind = "item", id = "histoire", count = 1, storyItem = true },
				{ kind = "item", id = "robux", count = 1, paid = true },
				{ kind = "book", id = "actif", count = 1, activeBook = true },
				{ kind = "material", id = "fer", count = 40 },
			}
			local dropped = DeathPenalty.rollDrops(carried, 1, function()
				return 0
			end)
			expect(#dropped).to.equal(1)
			expect(dropped[1].id).to.equal("fer")
			expect(dropped[1].count).to.equal(40)
			expect(#DeathPenalty.rollDrops(carried, 0, function()
				return 0
			end)).to.equal(0)
		end)

		it("fait tomber environ une chose sur cinq (graine fixe)", function()
			local rng = seeded(7)
			local carried = {}
			for i = 1, 50 do
				carried[i] = { kind = "item", id = "i" .. i, count = 1 }
			end
			local total = 0
			for _ = 1, 400 do
				total += #DeathPenalty.rollDrops(carried, 0.2, rng)
			end
			local share = total / (400 * 50)
			expect(share > 0.19 and share < 0.21).to.equal(true)
		end)
	end)
end
