--!nocheck
-- Fêlure d'or : même graine, même dessin ; elle part et arrive où on lui dit, et ne sort pas de son couloir.
local function load(): any
	if game ~= nil then
		local scripts = game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts")
		return require(scripts:WaitForChild("Client").ui.Fissure)
	end
	return require("../src/client/ui/Fissure")
end
local Fissure = load()

return function()
	describe("Fissure", function()
		it("est la même pour la même graine, différente pour une autre", function()
			local a = Fissure.build(0, 0, 200, 40, { seed = 3 })
			local b = Fissure.build(0, 0, 200, 40, { seed = 3 })
			local c = Fissure.build(0, 0, 200, 40, { seed = 4 })
			expect(#a).to.equal(#b)
			for i, segment in a do
				expect(segment.x2).to.equal(b[i].x2)
				expect(segment.y2).to.equal(b[i].y2)
			end
			expect(a[1].x2 == c[1].x2 and a[1].y2 == c[1].y2).to.equal(false)
		end)

		it("relie les deux points sans trou, et s'affine", function()
			for seed = 1, 200 do
				local steps = 4 + seed % 5
				local list =
					Fissure.build(10, 20, 310, 90, { seed = seed, steps = steps, branches = 0 })
				expect(#list).to.equal(steps)
				expect(list[1].x1).to.equal(10)
				expect(list[1].y1).to.equal(20)
				expect(math.abs(list[steps].x2 - 310) < 1e-6).to.equal(true)
				expect(math.abs(list[steps].y2 - 90) < 1e-6).to.equal(true)
				for i = 2, steps do
					expect(list[i].x1).to.equal(list[i - 1].x2)
					expect(list[i].y1).to.equal(list[i - 1].y2)
					expect(list[i].width < list[i - 1].width).to.equal(true)
				end
			end
		end)

		it("reste dans son couloir", function()
			for seed = 1, 200 do
				for _, s in Fissure.build(0, 0, 100, 0, { seed = seed, spread = 0.1, branches = 0 }) do
					expect(math.abs(s.y2) <= 10 + 1e-6).to.equal(true)
				end
			end
		end)

		it("supporte une longueur nulle et des nombres de pas absurdes", function()
			expect(#Fissure.build(5, 5, 5, 5, { seed = 1 })).to.equal(0)
			expect(#Fissure.build(0, 0, 10, 0, { seed = 1, steps = 0, branches = 9 })).to.equal(1)
		end)

		it("le cadre fêlé reste dans sa marge et passe par les quatre bords", function()
			for seed = 1, 60 do
				local w, h = 240 + seed * 7, 110 + seed * 3
				local left, right, top, bottom = w, 0, h, 0
				for _, s in Fissure.border(w, h, seed) do
					for _, p in { { s.x1, s.y1 }, { s.x2, s.y2 } } do
						expect(p[1] >= 0 and p[1] <= w and p[2] >= 0 and p[2] <= h).to.equal(true)
						local edge = math.min(p[1], w - p[1], p[2], h - p[2])
						expect(edge <= Fissure.BORDER_INSET + 1e-6).to.equal(true)
						left, right = math.min(left, p[1]), math.max(right, p[1])
						top, bottom = math.min(top, p[2]), math.max(bottom, p[2])
					end
				end
				expect(left < 10 and top < 10 and right > w - 10 and bottom > h - 10).to.equal(true)
			end
		end)
	end)
end
