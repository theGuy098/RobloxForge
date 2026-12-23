--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local ItemHistory = Loader.load("logic", "ItemHistory")
local ItemStats = Loader.load("logic", "ItemStats")
local DataSchema = Loader.load("logic", "DataSchema")

local function item(extra)
	local it =
		{ id = "a", defId = "epee", itemLevel = 10, rarity = "rare", power = 30, damaged = false }
	for key, value in extra or {} do
		it[key] = value
	end
	return it
end

return function()
	describe("ItemHistory", function()
		it("signe, code et relit une ligne", function()
			local it_ = item()
			expect(ItemHistory.sign(it_, "Kaïn|\n", 20000, "Hautépine")).to.equal(true)
			expect(it_.smithName).to.equal("Kaïn")
			local line = ItemHistory.decode(it_.history[1])
			expect(line.code).to.equal("forge")
			expect(line.day).to.equal(20000)
			expect(line.args[2]).to.equal("Hautépine")
			expect(DataSchema.isItem(it_)).to.equal(true)
		end)

		it("borne la taille d'une ligne sans couper un accent", function()
			local line = ItemHistory.encode("boss", 1, string.rep("é", 100))
			expect(#line <= 64).to.equal(true)
			expect(utf8.len(line) ~= nil).to.equal(true)
		end)

		it("refuse un code inconnu et un jour absurde", function()
			expect(ItemHistory.encode("libre", 1, "texte")).to.equal(nil)
			expect(ItemHistory.encode("boss", 0 / 0)).to.equal(nil)
			expect(ItemHistory.decode("n'importe quoi")).to.equal(nil)
		end)

		it("simulation : 500 faits, 12 lignes au plus, les plus marquantes gardées", function()
			local it_ = item()
			ItemHistory.sign(it_, "Kaïn", 1)
			local codes = { "boss", "main", "ameliore", "brise", "repare" }
			local seed = 11
			for day = 2, 500 do
				seed = (seed * 48271) % 2147483647
				ItemHistory.add(it_, codes[seed % #codes + 1], day, "x")
				expect(#it_.history <= 12).to.equal(true)
				expect(ItemHistory.decode(it_.history[1]).code).to.equal("forge")
			end
			for i = 2, 12 do
				expect(ItemHistory.decode(it_.history[i]).code).to.equal("boss")
			end
			expect(ItemHistory.add(it_, "repare", 501, "x")).to.equal(false)
			expect(ItemHistory.heirloom(it_).code).to.equal("forge")
			expect(DataSchema.isItem(it_)).to.equal(true)
		end)

		it("un nom filtré est refusé, un nom correct est posé", function()
			local it_ = item()
			expect(select(2, ItemHistory.setGivenName(it_, "####", 1))).to.equal("filtered")
			expect(ItemHistory.setGivenName(it_, "   ", 1)).to.equal(false)
			expect(ItemHistory.setGivenName(it_, string.rep("a", 49), 1)).to.equal(false)
			expect(it_.givenName).to.equal(nil)
			expect(ItemHistory.setGivenName(it_, " Dernière Lueur ", 1)).to.equal(true)
			expect(it_.givenName).to.equal("Dernière Lueur")
		end)

		it("les piles distinguent un objet signé ou nommé", function()
			local stacks = ItemStats.groupItems({
				item({ id = "1" }),
				item({ id = "2" }),
				item({ id = "3", smithName = "Kaïn" }),
				item({ id = "4", smithName = "Kaïn" }),
				item({ id = "5", givenName = "Lueur" }),
				item({ id = "6", givenName = "Lueur" }),
				item({ id = "7", durability = 40 }),
			})
			expect(#stacks).to.equal(5)
		end)

		it("l'objet fabriqué vaut plus que l'objet trouvé, l'amélioration s'ajoute", function()
			expect(ItemStats.itemBonus(item())).to.equal(1)
			expect(ItemStats.itemBonus(item({ smithName = "K" })) > 1).to.equal(true)
			expect(ItemStats.itemBonus(item({ upgrade = 5 }))).to.be.near(1.2, 1e-9)
		end)
	end)
end
