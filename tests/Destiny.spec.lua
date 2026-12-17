--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Destiny = Loader.load("logic", "Destiny")
local DestinyData = Loader.load("data", "DestinyData")

local destiny = Destiny.new(DestinyData)

return function()
	describe("Destiny", function()
		it("démarre au niveau 0 et progresse avec l'XP", function()
			local need = destiny.xpForNext(1)
			expect((destiny.levelOf(0))).to.equal(0)
			expect((destiny.levelOf(need))).to.equal(1)
			expect((destiny.levelOf(need - 1))).to.equal(0)
		end)

		it("plafonne au niveau maximum", function()
			expect((destiny.levelOf(10 ^ 9))).to.equal(DestinyData.maxLevel)
		end)

		it("ajoute de l'XP et compte les niveaux gagnés", function()
			local store = {}
			expect(destiny.add(store, "chasse", destiny.xpForNext(1))).to.equal(1)
			expect(destiny.add(store, "inconnue", 50)).to.equal(0)
			expect(store.inconnue).to.equal(nil)
		end)

		it("cumule les bonus par type avec un plafond", function()
			local store = { chasse = 10 ^ 9, arme = 10 ^ 9 }
			local expected = math.min(DestinyData.bonusCap, 30 * 0.004 + 30 * 0.005)
			expect(math.abs(destiny.bonus(store, "degats") - expected) < 1e-9).to.equal(true)
			expect(destiny.bonus(nil, "degats")).to.equal(0)
		end)

		it("sépare les bonus généraux de ceux d'une catégorie d'arme", function()
			local store = { chasse = 10 ^ 9, maitrise_arcs = 10 ^ 9 }
			expect(math.abs(destiny.bonus(store, "degats") - 30 * 0.004) < 1e-9).to.equal(true)
			expect(math.abs(destiny.bonus(store, "degats", "arcs") - 30 * 0.006) < 1e-9).to.equal(
				true
			)
			expect(destiny.bonus(store, "degats", "epees")).to.equal(0)
		end)

		it("n'utilise que des types de bonus connus", function()
			for _, track in DestinyData.tracks do
				expect(table.find(DestinyData.bonusKinds, track.bonus) ~= nil).to.equal(true)
			end
		end)
	end)
end
