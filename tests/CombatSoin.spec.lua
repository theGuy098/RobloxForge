--!nocheck
-- Un soin ne dépasse jamais les PV max, et un nombre abîmé ne change pas la vie.
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Soin = Loader.load("logic", "combat/Soin")

local NAN = 0 / 0

return function()
	describe("Soin", function()
		it("soigne sans dépasser les PV max", function()
			expect(Soin.vie(50, 100, 20)).to.equal(70)
			expect(Soin.vie(90, 100, 500)).to.equal(100)
		end)

		it("ignore un montant négatif, nul, NaN ou infini", function()
			for _, amount in { -30, 0, NAN, math.huge, -math.huge } do
				expect(Soin.vie(50, 100, amount)).to.equal(50)
			end
		end)

		it("ne ressuscite pas un mort et ne lit pas un maximum abîmé", function()
			expect(Soin.vie(0, 100, 20)).to.equal(0)
			expect(Soin.vie(50, NAN, 20)).to.equal(50)
		end)
	end)
end
