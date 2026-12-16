--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local MonsterAI = Loader.load("logic", "MonsterAI")
local Data = Loader.load("data", "MonsterAIData")

return function()
	local ai = MonsterAI.new(Data)

	local function context(overrides)
		local value = {
			now = 10,
			dt = 0.1,
			x = 0,
			z = 0,
			homeX = 0,
			homeZ = 0,
			height = 3,
			level = 10,
			boss = false,
			targets = {},
			reach = 6,
			isSafe = function()
				return false
			end,
			random = function()
				return 0.5
			end,
		}
		for key, item in overrides or {} do
			value[key] = item
		end
		return value
	end

	local function player(x, safe)
		return { id = 1, x = x, z = 0, heightGap = 0, safe = safe == true }
	end

	local function chasing()
		local brain = ai.newBrain()
		ai.provoke(brain, 1)
		return brain
	end

	describe("repérage", function()
		it("un monstre repère un joueur proche et s'en approche", function()
			local brain = ai.newBrain()
			local decision = ai.step(brain, context({ targets = { player(20) } }))
			expect(brain.mode).to.equal("chase")
			expect(decision.x > 0).to.equal(true)
		end)

		it("ignore un joueur trop loin ou en ville", function()
			for _, target in { player(200), player(20, true) } do
				local brain = ai.newBrain()
				ai.step(brain, context({ targets = { target } }))
				expect(brain.mode).to.equal("idle")
			end
		end)

		it("un monstre de très bas niveau n'est pas agressif mais riposte", function()
			local brain = ai.newBrain()
			ai.step(brain, context({ level = 2, targets = { player(10) } }))
			expect(brain.mode).to.equal("idle")
			ai.provoke(brain, 1)
			local decision = ai.step(brain, context({ level = 2, targets = { player(10) } }))
			expect(brain.mode).to.equal("chase")
			expect(decision.x > 0).to.equal(true)
		end)
	end)

	describe("errance", function()
		it("reste autour de son point d'apparition", function()
			local brain = ai.newBrain()
			ai.step(brain, context())
			expect(math.abs(brain.goalX) <= Data.wanderRadius).to.equal(true)
			expect(math.abs(brain.goalZ) <= Data.wanderRadius).to.equal(true)
		end)
	end)

	describe("approche", function()
		it("suit les allures de l'espèce", function()
			local slow = ai.step(chasing(), context({ targets = { player(30) }, runSpeed = 8 }))
			local fast = ai.step(chasing(), context({ targets = { player(30) }, runSpeed = 16 }))
			expect(fast.x > slow.x).to.equal(true)
		end)

		it("s'arrête à la portée de son M1", function()
			local decision = ai.step(chasing(), context({ targets = { player(5) } }))
			expect(decision.x).to.equal(0)
			local ranged = ai.step(chasing(), context({ reach = 40, targets = { player(30) } }))
			expect(ranged.x).to.equal(0)
		end)

		it("ne bouge pas pendant un M1 mais suit sa cible du regard", function()
			local decision = ai.step(chasing(), context({ busy = true, targets = { player(20) } }))
			expect(decision.x).to.equal(0)
			expect(decision.faceX).to.equal(20)
		end)
	end)

	describe("abandon", function()
		it("abandonne si le joueur s'éloigne, entre en ville ou disparaît", function()
			for _, targets in { { player(100) }, { player(10, true) }, {} } do
				local brain = chasing()
				ai.step(brain, context({ targets = targets }))
				expect(brain.mode).to.equal("return")
			end
		end)

		it("abandonne trop loin de chez lui", function()
			local brain = chasing()
			ai.step(brain, context({ x = 90, targets = { player(100) } }))
			expect(brain.mode).to.equal("return")
		end)

		it("n'entre pas en zone sûre", function()
			local brain = chasing()
			local decision = ai.step(
				brain,
				context({
					targets = { player(20) },
					isSafe = function(x)
						return x > 0.5
					end,
				})
			)
			expect(decision.x).to.equal(0)
			expect(brain.mode).to.equal("return")
		end)

		it("est soigné une fois rentré", function()
			local brain = chasing()
			ai.step(brain, context())
			local decision = ai.step(brain, context({ x = 0.5 }))
			expect(decision.event).to.equal("reset")
			expect(brain.mode).to.equal("idle")
		end)
	end)

	describe("boss et dégâts", function()
		it("les boss sont plus lents mais frappent plus fort", function()
			expect(ai.profile(true).chaseSpeed < ai.profile(false).chaseSpeed).to.equal(true)
			expect(ai.damageFraction(10, 10, 1, true) > ai.damageFraction(10, 10, 1, false)).to.equal(
				true
			)
		end)

		it("les dégâts suivent l'écart de niveau sans jamais tuer d'un coup", function()
			expect(ai.damageFraction(20, 10, 1, false) > ai.damageFraction(10, 10, 1, false)).to.equal(
				true
			)
			expect(ai.damageFraction(1, 50, 1, false) < ai.damageFraction(10, 10, 1, false)).to.equal(
				true
			)
			expect(ai.damageFraction(200, 1, 3, true) <= Data.damage.maxFraction).to.equal(true)
		end)
	end)
end
