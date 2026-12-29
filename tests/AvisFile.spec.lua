--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local AvisFile = Loader.load("logic", "AvisFile")

return function()
	describe("file des avis", function()
		it("montre un avis à la fois, dans l'ordre, puis l'efface seul", function()
			local file = AvisFile.new()
			AvisFile.push(file, "a", 1, 0)
			AvisFile.push(file, "b", 2, 0)
			expect(AvisFile.current(file, 1, false).id).to.equal("a")
			expect(AvisFile.current(file, 1 + AvisFile.VISIBLE - 0.1, false).id).to.equal("a")
			expect(AvisFile.current(file, 1 + AvisFile.VISIBLE, false).id).to.equal("b")
			expect(AvisFile.current(file, 1 + 2 * AvisFile.VISIBLE, false)).to.equal(nil)
		end)

		it("attend quand l'écran est pris, sans dépasser la durée de vie", function()
			local file = AvisFile.new()
			AvisFile.push(file, "a", 1, 0, 20)
			expect(AvisFile.current(file, 1, true)).to.equal(nil)
			expect(AvisFile.current(file, 15, false).id).to.equal("a")
			expect(AvisFile.current(file, 20, false)).to.equal(nil)
		end)

		it("refuse les doublons et une file trop longue ; retire sur demande", function()
			local file = AvisFile.new()
			expect(AvisFile.push(file, "a", 1, 0)).to.equal(true)
			expect(AvisFile.push(file, "a", 1, 0)).to.equal(false)
			for index = 2, AvisFile.MAX do
				expect(AvisFile.push(file, "n" .. index, 1, 0)).to.equal(true)
			end
			expect(AvisFile.push(file, "trop", 1, 0)).to.equal(false)
			expect(AvisFile.remove(file, "a")).to.equal(true)
			expect(AvisFile.remove(file, "a")).to.equal(false)
			expect(AvisFile.current(file, 1, false).id).to.equal("n2")
		end)
	end)
end
