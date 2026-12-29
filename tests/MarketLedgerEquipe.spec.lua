--!nocheck
local Loader = (require :: any)("./support/Loader")
local MarketLedger = Loader.load("logic", "MarketLedger")
local MarketDepot = Loader.load("logic", "MarketDepot")
local MarketOutbox = Loader.load("logic", "MarketOutbox")
local Market = Loader.load("logic", "Market")
local MarketData = Loader.load("data", "MarketData")
return function()
	describe("MarketLedger : objets qui ne se vendent pas", function()
		local function data()
			local function item(extra)
				local it =
					{ defId = "epee", itemLevel = 10, rarity = "rare", power = 30, damaged = false }
				for k, v in extra or {} do
					it[k] = v
				end
				return it
			end
			return {
				ecus = 0,
				materials = {},
				consumables = {},
				books = {},
				items = {
					arme = item(),
					casque = item(),
					libre = item(),
					histoire = item({ storyItem = true }),
				},
				equippedWeaponId = "arme",
				equipment = { casque = "casque" },
			}
		end
		it("les échanges ne proposent que les objets libres ; le poids compte tout", function()
			local offered = MarketLedger.goods(data(), true)
			expect(offered["item:libre"]).to.equal(1)
			for _, id in { "arme", "casque", "histoire" } do
				expect(offered["item:" .. id]).to.equal(nil)
				expect(MarketLedger.goods(data())["item:" .. id]).to.equal(1)
			end
		end)

		it("refuse l'arme équipée, l'armure portée et un objet d'histoire", function()
			for _, id in { "arme", "casque", "histoire" } do
				expect(MarketLedger.count(data(), "item:" .. id)).to.equal(0)
				expect(MarketLedger.wallet(data(), "item:" .. id).goods["item:" .. id]).to.equal(
					nil
				)
			end
			expect(MarketLedger.count(data(), "item:libre")).to.equal(1)
		end)
		it(
			"un achat ne touche pas à ce qui est porté, et une vente ne l'efface jamais",
			function()
				local d = data()
				MarketLedger.apply(d, { ecus = 5, goods = {}, details = {} }, "item:arme")
				expect(d.items.arme ~= nil).to.equal(true)
			end
		)

		-- Constat 8 du plan (§24.1) : les trois sorties possibles du sac.
		it("ne se met pas en vente", function()
			local market = Market.new(MarketData)
			for _, id in { "arme", "casque", "histoire" } do
				local d = data()
				local key = "item:" .. id
				local result = market.createSellOrder(
					market.newBook("aureval"),
					MarketLedger.wallet(d, key),
					{ playerId = "a" },
					key,
					1,
					100,
					0
				)
				expect(result.ok).to.equal(false)
				expect(d.items[id] ~= nil).to.equal(true)
			end
		end)

		it("ne se dépose ni ne s'engage dans une opération de marché", function()
			local rules =
				{ maxPending = 8, maxQuantity = 99, maxUnitPrice = 999, maxOrderValue = 9999 }
			for _, id in { "arme", "casque", "histoire" } do
				local d = data()
				d.ecus = 50
				expect((MarketDepot.take(d, "item:" .. id, 1))).to.equal(false)
				for _, kind in { "sell", "sellNow" } do
					local op = MarketOutbox.begin(d, "a", {
						kind = kind,
						town = "aureval",
						shard = 0,
						itemKey = "item:" .. id,
						quantity = 1,
						unitPrice = 10,
					}, rules, 0)
					expect(op).to.equal(nil)
				end
				expect(d.items[id] ~= nil).to.equal(true)
				expect(d.ecus).to.equal(50)
			end
		end)
	end)
end
