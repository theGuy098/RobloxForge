--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local GesturePlan = Loader.load("logic", "GesturePlan")

local UiPoses = Loader.load("logic", "UiPoses")
local AnimDef = Loader.load("logic", "combat/AnimDef")

local function context(now, extra)
	local out = { now = now, inCombat = false, reducedMotion = false, switching = false }
	for key, value in extra or {} do
		out[key] = value
	end
	return out
end

return function()
	describe("gestes d'ouverture", function()
		it("fait le geste long la première fois, en 0,9 s au plus", function()
			for _, id in { "map", "inventory", "quests", "destiny", "forge", "shop", "menu" } do
				local plan = GesturePlan.open({}, id, context(10))
				expect(`{id} {plan.version}`).to.equal(`{id} long`)
				expect(plan.total <= 0.9).to.equal(true)
				expect(plan.revealAt + plan.revealTime <= plan.total + 1e-9).to.equal(true)
				expect(plan.body).to.equal(true)
				expect(GesturePlan.isPose(plan.gesture.pose)).to.equal(true)
			end
		end)

		it("passe à la version courte à la troisième ouverture rapprochée", function()
			local history = {}
			expect(GesturePlan.open(history, "map", context(0)).version).to.equal("long")
			expect(GesturePlan.open(history, "map", context(20)).version).to.equal("long")
			local third = GesturePlan.open(history, "map", context(40))
			expect(third.version).to.equal("short")
			expect(third.total <= 0.2).to.equal(true)
			expect(third.body).to.equal(false)
			-- Un autre écran garde son geste ; après un long moment, celui-ci revient.
			expect(GesturePlan.open(history, "inventory", context(41)).version).to.equal("long")
			expect(GesturePlan.open(history, "map", context(400)).version).to.equal("long")
		end)

		it("raccourcit en combat, en mouvements réduits et d'une page à l'autre", function()
			for _, key in { "inCombat", "reducedMotion", "switching" } do
				local plan = GesturePlan.open({}, "map", context(0, { [key] = true }))
				expect(plan.version).to.equal("short")
				expect(plan.total <= 0.2).to.equal(true)
				expect(plan.body).to.equal(false)
			end
		end)

		it("ouvre les réglages et un écran inconnu tout de suite", function()
			for _, id in { "settings", "inconnu" } do
				local plan = GesturePlan.open({}, id, context(0))
				expect(plan.version).to.equal("none")
				expect(plan.total).to.equal(0)
				expect(GesturePlan.reveal(plan, 0)).to.equal(1)
			end
		end)

		it("avance de 0 à 1 sans reculer, et saute à la fin au premier toucher", function()
			local plan = GesturePlan.open({}, "inventory", context(0))
			local last = 0
			for step = 0, 100 do
				local value = GesturePlan.reveal(plan, step / 100 * plan.total)
				expect(value >= last).to.equal(true)
				last = value
			end
			expect(last).to.equal(1)
			expect(GesturePlan.reveal(plan, 0)).to.equal(0)
			expect(GesturePlan.reveal(plan, GesturePlan.skip(plan))).to.equal(1)
		end)

		it("a une pose valide pour chaque geste", function()
			for _, name in GesturePlan.POSES do
				local pose = UiPoses.get(name)
				expect(`{name} {pose ~= nil}`).to.equal(`{name} true`)
				expect(table.concat(AnimDef.validate(pose), ", ")).to.equal("")
				-- Le corps a fini son geste avant la fin de l'ouverture.
				expect(pose.duration <= GesturePlan.LONG).to.equal(true)
			end
			expect(UiPoses.get("danse")).to.equal(nil)
		end)

		it("ne garde pas une horloge qui recule, et refuse une pose inconnue", function()
			local history = { map = { 500, 501 } }
			expect(GesturePlan.open(history, "map", context(3)).version).to.equal("long")
			for _, bad in { "danse", 4, true } do
				expect(GesturePlan.isPose(bad)).to.equal(false)
			end
			expect(GesturePlan.isPose(nil)).to.equal(false)
		end)
	end)
end
