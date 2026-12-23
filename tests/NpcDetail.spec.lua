--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local NpcDetail = Loader.load("logic", "NpcDetail")

local function count(plan, level)
	local n = 0
	for _, value in plan do
		if value == level then
			n += 1
		end
	end
	return n
end

return function()
	describe("niveau de détail des PNJ", function()
		it("au-delà de 60 studs un PNJ est allégé, en deçà il est complet", function()
			local plan =
				NpcDetail.plan({ a = 10, b = 59.9, c = 60.1, d = 200 }, NpcDetail.DEFAULT, nil)
			expect(plan.a).to.equal("full")
			expect(plan.b).to.equal("full")
			expect(plan.c).to.equal("light")
			expect(plan.d).to.equal("light")
		end)

		it("sur téléphone, 12 PNJ complets au plus : les plus proches", function()
			local distances = {}
			for i = 1, 30 do
				distances["n" .. i] = i
			end
			local plan = NpcDetail.plan(distances, NpcDetail.MOBILE, nil)
			expect(count(plan, "full")).to.equal(12)
			expect(plan.n12).to.equal("full")
			expect(plan.n13).to.equal("light")
		end)

		it("sur ordinateur, seule la distance compte", function()
			local distances = {}
			for i = 1, 30 do
				distances["n" .. i] = i
			end
			expect(count(NpcDetail.plan(distances, NpcDetail.DEFAULT, nil), "full")).to.equal(30)
		end)

		it("la marge évite le clignotement autour de la limite", function()
			local first = NpcDetail.plan({ a = 59 }, NpcDetail.DEFAULT, nil)
			expect(first.a).to.equal("full")
			expect(NpcDetail.plan({ a = 63 }, NpcDetail.DEFAULT, first).a).to.equal("full")
			expect(NpcDetail.plan({ a = 67 }, NpcDetail.DEFAULT, first).a).to.equal("light")
			-- Allégé : il faut repasser sous la limite elle-même pour redevenir complet.
			local light = NpcDetail.plan({ a = 67 }, NpcDetail.DEFAULT, first)
			expect(NpcDetail.plan({ a = 63 }, NpcDetail.DEFAULT, light).a).to.equal("light")
			expect(NpcDetail.plan({ a = 59 }, NpcDetail.DEFAULT, light).a).to.equal("full")
		end)
	end)
end
