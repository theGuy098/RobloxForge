--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Market = Loader.load("logic", "Market")
local MarketLedger = Loader.load("logic", "MarketLedger")
local MarketData = Loader.load("data", "MarketData")
local DataSchema = Loader.load("logic", "DataSchema")
local PlayerDefaults = Loader.load("data", "PlayerDefaults")

local market = Market.new(MarketData)
local schema = DataSchema.new(PlayerDefaults)

local IRON = "material:fer_brut"
local SWORD = "item:uid-1"

local function profile(ecus)
	local data = schema.default(0)
	data.ecus = ecus
	return data
end

local function sell(book, data, playerId, key, quantity, price)
	local wallet = MarketLedger.wallet(data, key)
	local result =
		market.createSellOrder(book, wallet, { playerId = playerId }, key, quantity, price, 0)
	if result.ok then
		MarketLedger.apply(data, wallet, key)
	end
	return result
end

return function()
	describe("portefeuille", function()
		it("retire du profil ce qui part en annonce", function()
			local data = profile(100)
			data.materials.fer_brut = 10
			local result = sell(market.newBook("aureval"), data, "a", IRON, 4, 100)
			expect(result.ok).to.equal(true)
			expect(data.materials.fer_brut).to.equal(6)
			expect(data.ecus).to.equal(90)
		end)

		it("ne touche jamais un livre équipé", function()
			local data = profile(100)
			data.books.b1 = { classId = "epeiste", state = "equipped" }
			expect(MarketLedger.count(data, "book:b1")).to.equal(0)
			local result = sell(market.newBook("aureval"), data, "a", "book:b1", 1, 100)
			expect(result.ok).to.equal(false)
			MarketLedger.apply(data, MarketLedger.wallet(data, "book:b1"), "book:b1")
			expect(data.books.b1.state).to.equal("equipped")
		end)

		it("rend un objet unique avec ses propriétés après annulation", function()
			local data = profile(100)
			data.items["uid-1"] =
				{ defId = "epees_001", itemLevel = 1, rarity = "rare", power = 12, damaged = false }
			local book = market.newBook("aureval")
			local result = sell(book, data, "a", SWORD, 1, 100)
			expect(data.items["uid-1"]).to.equal(nil)
			market.cancel(book, "a", result.orderId)
			local wallet = MarketLedger.wallet(data, SWORD)
			expect(market.claimGoods(book, wallet, "a", SWORD, 1)).to.equal(true)
			MarketLedger.apply(data, wallet, SWORD)
			expect(data.items["uid-1"].power).to.equal(12)
		end)
	end)

	describe("dépôt persistant", function()
		it(
			"réunit dépôt, annonces et ordres d'achat, puis se recharge à l'identique",
			function()
				local book = market.newBook("aureval")
				local data = profile(1000)
				data.materials.fer_brut = 10
				sell(book, data, "a", IRON, 10, 50)
				local wallet = MarketLedger.wallet(data, "material:fil_lin")
				market.createBuyOrder(
					book,
					wallet,
					{ playerId = "a" },
					"material:fil_lin",
					3,
					20,
					0
				)
				MarketLedger.apply(data, wallet, "material:fil_lin")

				local held = MarketLedger.holdings(book, "a")
				expect(held.goods[IRON]).to.equal(10)
				expect(held.ecus).to.equal(60)
				data.market = { aureval = held }
				expect(schema.validate(data)).to.equal(true)

				MarketLedger.remove(book, "a")
				expect(MarketLedger.holdings(book, "a")).to.equal(nil)
				local fresh = market.newBook("aureval")
				MarketLedger.restore(fresh, "a", data.market.aureval)
				expect(fresh.claims.a.goods[IRON]).to.equal(10)
				expect(fresh.claims.a.ecus).to.equal(60)
			end
		)

		it("ne partage aucune table avec le carnet", function()
			local book = market.newBook("aureval")
			local data = profile(100)
			data.materials.fer_brut = 2
			sell(book, data, "a", IRON, 2, 10)
			local held = MarketLedger.holdings(book, "a")
			held.goods[IRON] = 99
			expect(MarketLedger.holdings(book, "a").goods[IRON]).to.equal(2)
		end)

		it("refuse un dépôt corrompu", function()
			local data = profile(0)
			data.market = { aureval = { ecus = -1, goods = {}, details = {} } }
			expect(schema.validate(data)).to.equal(false)
		end)
	end)
end
