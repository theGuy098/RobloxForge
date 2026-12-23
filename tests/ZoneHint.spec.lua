--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local ZoneHint = Loader.load("logic", "ZoneHint")
local GoldQueue = Loader.load("logic", "GoldQueue")

return function()
	describe("zone entourée", function()
		it("contient toujours la cible, sans jamais la mettre au centre", function()
			math.randomseed(7)
			for _ = 1, 400 do
				local target =
					{ x = math.random() * 12000 - 6000, z = math.random() * 12000 - 6000 }
				local circle = ZoneHint.circle(target)
				expect(ZoneHint.inside(circle, target.x, target.z)).to.equal(true)
				local gap = math.sqrt((circle.x - target.x) ^ 2 + (circle.z - target.z) ^ 2)
				expect(gap >= circle.radius * 0.25).to.equal(true)
				-- Stable : le même appel rend le même cercle.
				expect(ZoneHint.circle(target).x).to.equal(circle.x)
			end
		end)

		it("refuse une cible abîmée", function()
			for _, bad in { {}, { x = 1 }, { x = 0 / 0, z = 1 }, { x = math.huge, z = 1 }, "a" } do
				expect(ZoneHint.circle(bad)).to.equal(nil)
			end
			expect(ZoneHint.circle(nil)).to.equal(nil)
		end)

		it("garde la flèche la première heure, ou avec l'aide", function()
			expect(ZoneHint.arrowAllowed(false, 0, 1)).to.equal(true)
			expect(ZoneHint.arrowAllowed(false, 3599, 50)).to.equal(true)
			expect(ZoneHint.arrowAllowed(false, 3600, 1)).to.equal(false)
			expect(ZoneHint.arrowAllowed(true, 90000, 90)).to.equal(true)
			-- Durée inconnue : le niveau 10 vaut une heure.
			expect(ZoneHint.arrowAllowed(false, nil, 9)).to.equal(true)
			expect(ZoneHint.arrowAllowed(false, nil, 10)).to.equal(false)
			expect(ZoneHint.arrowAllowed(false, nil, nil)).to.equal(false)
			expect(ZoneHint.arrowAllowed("oui", nil, 30)).to.equal(false)
		end)
	end)

	describe("fenêtres d'or", function()
		it("en montre une à la fois, dans l'ordre", function()
			local state = GoldQueue.new()
			expect(GoldQueue.push(state, { text = "un" }, 0)).to.equal(true)
			expect(GoldQueue.push(state, { text = "deux" }, 0)).to.equal(true)
			expect(GoldQueue.next(state, 0).text).to.equal("un")
			expect(GoldQueue.next(state, 1)).to.equal(nil)
			GoldQueue.finish(state)
			expect(GoldQueue.next(state, 2).text).to.equal("deux")
		end)

		it("s'arrête à trois par soirée, sauf pour l'histoire", function()
			local state = GoldQueue.new()
			for index = 1, 3 do
				expect(GoldQueue.push(state, { text = "a" .. index }, index)).to.equal(true)
				GoldQueue.next(state, index)
				GoldQueue.finish(state)
			end
			expect(GoldQueue.push(state, { text = "quatre" }, 10)).to.equal(false)
			expect(GoldQueue.push(state, { text = "histoire", story = true }, 11)).to.equal(true)
			GoldQueue.next(state, 11)
			GoldQueue.finish(state)
			expect(GoldQueue.push(state, { text = "demain" }, 12 + GoldQueue.EVENING)).to.equal(
				true
			)
		end)

		it("refuse le vide, les doublons et les abus", function()
			local state = GoldQueue.new()
			for _, bad in { {}, { text = "" }, { text = 4 }, "a" } do
				expect(GoldQueue.push(state, bad, 0)).to.equal(false)
			end
			expect(GoldQueue.push(state, nil, 0)).to.equal(false)
			expect(GoldQueue.push(state, { text = "a", id = "x" }, 0)).to.equal(true)
			expect(GoldQueue.push(state, { text = "a", id = "x" }, 0)).to.equal(false)
			for _ = 1, 50 do
				GoldQueue.push(state, { text = "b" }, 0)
			end
			expect(#state.waiting <= GoldQueue.MAX_WAITING).to.equal(true)
		end)

		it("laisse le temps de lire, sans s'éterniser", function()
			expect(GoldQueue.readTime("Bouge.") >= 2.5).to.equal(true)
			expect(GoldQueue.readTime(string.rep("a", 60)) > GoldQueue.readTime("a")).to.equal(true)
			expect(GoldQueue.readTime(string.rep("a", 900))).to.equal(9)
		end)
	end)
end
