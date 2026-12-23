--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local SkinChoice = Loader.load("logic", "SkinChoice")

return function()
	describe("SkinChoice", function()
		it("le skin 1 n'est jamais verrouillé", function()
			expect(SkinChoice.state(1, 2, { [1] = true })).to.equal("available")
			expect(SkinChoice.state(1, 1, {})).to.equal("active")
		end)

		it("distingue actif, verrouillé et disponible", function()
			local locked = { [3] = true }
			expect(SkinChoice.state(2, 2, locked)).to.equal("active")
			expect(SkinChoice.state(3, 1, locked)).to.equal("locked")
			expect(SkinChoice.state(2, 1, locked)).to.equal("available")
		end)

		it("retient un refus locked et le libère après un accord", function()
			local locked = {}
			expect(SkinChoice.remember(locked, 2, false, "locked")).to.equal(true)
			expect(SkinChoice.state(2, 1, locked)).to.equal("locked")
			expect(SkinChoice.remember(locked, 2, false, "locked")).to.equal(false)
			expect(SkinChoice.remember(locked, 2, true, nil)).to.equal(true)
			expect(SkinChoice.state(2, 1, locked)).to.equal("available")
		end)

		it("ignore les autres refus, le skin 1 et les numéros hors bornes", function()
			local locked = {}
			expect(SkinChoice.remember(locked, 2, false, "bad_index")).to.equal(false)
			expect(SkinChoice.remember(locked, 1, false, "locked")).to.equal(false)
			expect(SkinChoice.remember(locked, 4, false, "locked")).to.equal(false)
			expect(next(locked)).to.equal(nil)
		end)
	end)
end
