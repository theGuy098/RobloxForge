-- Ressenti de combat : quel moment, quelle force, et le confort toujours respecté.
local Loader = require("./support/Loader")

local RessentiCombat = Loader.load("logic", "RessentiCombat")
local SfxData = Loader.load("data", "SfxData")

local ALL = { reducedMotion = false, shake = true, flash = true, vibration = true }

return function()
	describe("RessentiCombat", function()
		it("reconnaît le coup final avant le coup parfait, et seulement les siens", function()
			local event = { user = 1, hits = { { critical = true }, { killed = true } } }
			expect(RessentiCombat.fromHits(event, 1)).to.equal("final")
			expect(RessentiCombat.fromHits({ user = 1, hits = { { critical = true } } }, 1)).to.equal(
				"parfait"
			)
			expect(RessentiCombat.fromHits({ user = 1, hits = { { critical = false } } }, 1)).never.to.be.ok()
			expect(RessentiCombat.fromHits(event, 2)).never.to.be.ok()
		end)

		it("dose le dégât reçu et ignore les miettes et les soins", function()
			expect(RessentiCombat.hurtStrength(100, 99, 100)).never.to.be.ok()
			expect(RessentiCombat.hurtStrength(50, 80, 100)).never.to.be.ok()
			local small = RessentiCombat.hurtStrength(100, 90, 100)
			local big = RessentiCombat.hurtStrength(100, 20, 100)
			expect(big).to.equal(1)
			expect(small < big).to.equal(true)
		end)

		it("sans mouvement : ni secousse ni arrêt d'image, éclat adouci", function()
			local calm = { reducedMotion = true, shake = true, flash = true, vibration = true }
			for kind in RessentiCombat.moments do
				local plan = RessentiCombat.plan(kind, calm)
				expect(plan.shake).never.to.be.ok()
				expect(plan.freeze).to.equal(0)
				expect(plan.flash.alpha < RessentiCombat.plan(kind, ALL).flash.alpha).to.equal(true)
			end
		end)

		it("coupe chaque effet à part", function()
			local off = { reducedMotion = false, shake = false, flash = false, vibration = false }
			local plan = RessentiCombat.plan("subi", off)
			expect(plan.flash).never.to.be.ok()
			expect(plan.shake).never.to.be.ok()
			expect(plan.vibration).never.to.be.ok()
		end)

		it("reste sobre et n'emploie que des sons connus", function()
			for kind, data in RessentiCombat.moments do
				expect(data.alpha <= 0.6).to.equal(true)
				expect(data.freeze <= 0.12).to.equal(true)
				expect(RessentiCombat.plan(kind, ALL).flash.duration <= 0.4).to.equal(true)
				if data.sound then
					expect(SfxData.combat[data.sound]).to.be.ok()
				end
			end
		end)
	end)
end
