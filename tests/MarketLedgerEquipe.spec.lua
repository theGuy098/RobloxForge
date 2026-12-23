--!nocheck
local Loader = (require :: any)("./support/Loader")
local MarketLedger = Loader.load("logic", "MarketLedger")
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
	end)
end
