--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local RarityMark = Loader.load("logic", "RarityMark")
local Accessibility = Loader.load("logic", "Accessibility")

return function()
	describe("RarityMark", function()
		it("donne à chaque rareté une forme de cadre différente", function()
			local seen = {}
			for _, rarity in { "commun", "rare", "epique", "legendaire" } do
				local shape = RarityMark.shape(rarity)
				-- L'épaisseur seule ne suffit pas : la clé ne compte que les filets et les losanges.
				local key = `{shape.lines}-{shape.corners}-{shape.middles}`
				expect(seen[key]).to.equal(nil)
				seen[key] = rarity
			end
			expect(RarityMark.shape("inconnue").lines).to.equal(1)
			expect(RarityMark.shape(nil).lines).to.equal(1)
		end)

		it("classe les raretés par rang croissant", function()
			expect(RarityMark.rank("commun")).to.equal(1)
			expect(RarityMark.rank("rare")).to.equal(2)
			expect(RarityMark.rank("epique")).to.equal(3)
			expect(RarityMark.rank("legendaire")).to.equal(4)
		end)

		it("chaque rareté a un rang distinct (le signe ne dépend pas de la couleur)", function()
			local seen = {}
			for _, rarity in { "commun", "rare", "epique", "legendaire" } do
				local rank = RarityMark.rank(rarity)
				expect(seen[rank]).to.equal(nil)
				seen[rank] = true
				expect(rank <= RarityMark.maxRank).to.equal(true)
			end
		end)

		it("une rareté inconnue ou invalide vaut le rang du commun", function()
			expect(RarityMark.rank("mythique")).to.equal(1)
			expect(RarityMark.rank(nil)).to.equal(1)
			expect(RarityMark.rank(42)).to.equal(1)
		end)

		it("ne remplace aucune couleur sans mode daltonien", function()
			expect(RarityMark.paletteColor("none", "rare")).to.equal(nil)
			expect(RarityMark.paletteColor(nil, "rare")).to.equal(nil)
			expect(RarityMark.paletteColor("inconnu", "rare")).to.equal(nil)
		end)

		it("renvoie la teinte de la palette du mode choisi", function()
			local color = RarityMark.paletteColor("deuteranopia", "rare")
			expect(color).to.be.ok()
			expect(color[3]).to.equal(Accessibility.palette("deuteranopia").rarity.rare[3])
			expect(RarityMark.paletteColor("tritanopia", "mythique")).to.equal(nil)
		end)
	end)
end
