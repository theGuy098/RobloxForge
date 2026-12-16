--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Market = Loader.load("logic", "Market")
local Transport = Loader.load("logic", "Transport")
local MarketData = Loader.load("data", "MarketData")
local ClassData = Loader.load("data", "ClassData")
local MaterialData = Loader.load("data", "MaterialData")
local ContinentData = Loader.load("data", "ContinentData")

local market = Market.new(MarketData)
local transport = Transport.new(MarketData)

local IRON = "material:fer_brut"
local SWORD = "item:uid-1"
local DURATION = MarketData.orderDurationSeconds

local function wallet(ecus, goods)
	return { ecus = ecus or 0, goods = goods or {}, details = {} }
end

local function trader(id, classId, vip)
	return { playerId = id, classId = classId, vip = vip }
end

local alice, bob, carol = trader("alice"), trader("bob"), trader("carol")

-- Écus et marchandises totaux : portefeuilles + marché.
local function census(book, wallets)
	local ecus, goods = market.totals(book)
	for _, w in wallets do
		ecus += w.ecus
		for key, quantity in w.goods do
			goods[key] = (goods[key] or 0) + quantity
		end
	end
	return ecus, goods
end

return function()
	describe("données", function()
		it("ouvre un marché dans chaque ville et capitale, pas dans les relais", function()
			local expected = 0
			for _, city in ContinentData.cities do
				if city.kind ~= "relais" then
					expected += 1
					expect(table.find(MarketData.cities, city.id)).to.be.ok()
				end
			end
			expect(#MarketData.cities).to.equal(expected)
			expect(function()
				market.newBook("relais_du_lac")
			end).to.throw()
		end)

		it("ne donne aucun bonus de commerce aux classes de combat", function()
			for _, def in ClassData.classes do
				if def.domain == "combat" or def.domain == "hybride" then
					expect(MarketData.classBonuses[def.id]).to.equal(nil)
				end
			end
		end)

		it("ne cite que des classes existantes et pèse tous les matériaux", function()
			local known = {}
			for _, def in ClassData.classes do
				known[def.id] = true
			end
			for classId in MarketData.classBonuses do
				expect(known[classId]).to.equal(true)
			end
			for _, material in MaterialData.materials do
				expect(transport.unitWeight("material:" .. material.id)).to.be.ok()
			end
		end)
	end)

	describe("taxes", function()
		it("applique 12 % et 2,5 %, ou 6 % et 1 % en VIP", function()
			local tax, fee = market.rates(nil, false)
			expect(market.saleTax(100000, tax)).to.equal(12000)
			expect(market.listingFee(100000, fee)).to.equal(2500)
			tax, fee = market.rates(nil, true)
			expect(market.saleTax(100000, tax)).to.equal(6000)
			expect(market.listingFee(100000, fee)).to.equal(1000)
		end)

		it("réduit taxes et frais pour les classes de commerce, cumulable au VIP", function()
			local tax, fee = market.rates("marchand", false)
			expect(tax).to.be.near(0.09)
			expect(fee).to.be.near(0.01875)
			expect((market.rates("marchand", true))).to.be.near(0.045)
			expect((market.rates("epeiste", false))).to.be.near(0.12)
			expect((market.rates("forgeron", false))).to.be.near(0.12)
		end)

		it("garde un plancher d'un écu", function()
			expect(market.saleTax(1, 0.12)).to.equal(1)
			expect(market.listingFee(3, 0.025)).to.equal(1)
		end)
	end)

	describe("vente et achat", function()
		it("séquestre les marchandises et prélève les frais d'annonce", function()
			local book = market.newBook("aureval")
			local seller = wallet(100, { [IRON] = 10 })
			local result = market.createSellOrder(book, seller, alice, IRON, 10, 100, 0)
			expect(result.ok).to.equal(true)
			expect(result.fee).to.equal(25)
			expect(seller.ecus).to.equal(75)
			expect(seller.goods[IRON]).to.equal(nil)
			expect(book.orders[result.orderId].remaining).to.equal(10)
		end)

		it("permet un achat partiel et dépose le produit taxé au vendeur", function()
			local book = market.newBook("aureval")
			local seller, buyer = wallet(100, { [IRON] = 10 }), wallet(1000)
			local listed = market.createSellOrder(book, seller, alice, IRON, 10, 100, 0)
			local result = market.buyNow(book, buyer, bob, IRON, 4, 100, 1)
			expect(result.filled).to.equal(4)
			expect(buyer.ecus).to.equal(600)
			expect(book.orders[listed.orderId].remaining).to.equal(6)
			expect(book.claims.alice.ecus).to.equal(352)
			expect(book.claims.bob.goods[IRON]).to.equal(4)
		end)

		it("sert le moins cher d'abord, puis le plus ancien", function()
			local book = market.newBook("aureval")
			local a, b, c = wallet(100, { [IRON] = 5 }), wallet(100, { [IRON] = 5 }), wallet(100)
			c.goods[IRON] = 5
			market.createSellOrder(book, a, alice, IRON, 5, 20, 0)
			market.createSellOrder(book, b, bob, IRON, 5, 10, 1)
			market.createSellOrder(book, c, carol, IRON, 5, 10, 2)
			local result = market.buyNow(book, wallet(1000), trader("dan"), IRON, 12, 20, 3)
			expect(result.filled).to.equal(12)
			expect(result.fills[1].sellerId).to.equal("bob")
			expect(result.fills[2].sellerId).to.equal("carol")
			expect(result.fills[3].sellerId).to.equal("alice")
			expect(result.fills[3].quantity).to.equal(2)
		end)

		it("respecte le prix maximal et les écus disponibles", function()
			local book = market.newBook("aureval")
			market.createSellOrder(book, wallet(100, { [IRON] = 10 }), alice, IRON, 10, 100, 0)
			expect(market.buyNow(book, wallet(1000), bob, IRON, 1, 99, 1).reason).to.equal(
				"no_offer"
			)
			expect(market.buyNow(book, wallet(99), bob, IRON, 1, 100, 1).reason).to.equal(
				"not_enough_ecus"
			)
			local buyer = wallet(350)
			expect(market.buyNow(book, buyer, bob, IRON, 10, 100, 1).filled).to.equal(3)
			expect(buyer.ecus).to.equal(50)
		end)

		it("apparie un ordre d'achat au prix de l'annonce déjà en place", function()
			local book = market.newBook("aureval")
			market.createSellOrder(book, wallet(100, { [IRON] = 3 }), alice, IRON, 3, 50, 0)
			local buyer = wallet(1000)
			local result = market.createBuyOrder(book, buyer, bob, IRON, 5, 80, 1)
			expect(result.filled).to.equal(3)
			expect(buyer.ecus).to.equal(1000 - 3 * 50 - 2 * 80)
			expect(book.orders[result.orderId].remaining).to.equal(2)
		end)

		it("apparie une annonce aux meilleurs ordres d'achat, à leur prix", function()
			local book = market.newBook("aureval")
			market.createBuyOrder(book, wallet(1000), bob, IRON, 2, 60, 0)
			market.createBuyOrder(book, wallet(1000), carol, IRON, 2, 90, 1)
			local result =
				market.createSellOrder(book, wallet(100, { [IRON] = 3 }), alice, IRON, 3, 50, 2)
			expect(result.filled).to.equal(3)
			expect(result.orderId).to.equal(nil)
			expect(result.fills[1].buyerId).to.equal("carol")
			expect(result.fills[1].unitPrice).to.equal(90)
			expect(result.fills[2].unitPrice).to.equal(60)
		end)

		it("vend immédiatement sans frais d'annonce, avec la taxe de la classe", function()
			local book = market.newBook("aureval")
			market.createBuyOrder(book, wallet(1000), bob, IRON, 10, 100, 0)
			local seller = wallet(0, { [IRON] = 15 })
			local result = market.sellNow(book, seller, trader("alice", "marchand"), IRON, 15, 1, 1)
			expect(result.filled).to.equal(10)
			expect(seller.goods[IRON]).to.equal(5)
			expect(book.claims.alice.ecus).to.equal(910)
		end)

		it("fige le taux du vendeur à la mise en vente", function()
			local book = market.newBook("aureval")
			local seller = wallet(100, { [IRON] = 10 })
			market.createSellOrder(book, seller, trader("alice", nil, true), IRON, 10, 100, 0)
			market.buyNow(book, wallet(1000), bob, IRON, 10, 100, 1)
			expect(book.claims.alice.ecus).to.equal(940)
		end)

		it("sépare les marchés des villes", function()
			local north, south = market.newBook("vigile_sur_neige"), market.newBook("brechemoulin")
			market.createSellOrder(north, wallet(100, { [IRON] = 1 }), alice, IRON, 1, 10, 0)
			expect(market.buyNow(south, wallet(100), bob, IRON, 1, 10, 1).reason).to.equal(
				"no_offer"
			)
		end)

		it("transmet les propriétés d'un objet unique à l'acheteur", function()
			local book = market.newBook("aureval")
			local seller = wallet(1000, { [SWORD] = 1 })
			seller.details[SWORD] = { rarity = "epique" }
			market.createSellOrder(book, seller, alice, SWORD, 1, 500, 0)
			expect(seller.details[SWORD]).to.equal(nil)
			local buyer = wallet(500)
			expect(market.buyNow(book, buyer, bob, SWORD, 1, 500, 1).ok).to.equal(true)
			expect(market.claimGoods(book, buyer, "bob", SWORD, 1)).to.equal(true)
			expect(buyer.goods[SWORD]).to.equal(1)
			expect(buyer.details[SWORD].rarity).to.equal("epique")
			expect(market.claimGoods(book, buyer, "bob", SWORD, 1)).to.equal(false)
		end)

		it("refuse les ordres d'achat d'objets uniques et les quantités multiples", function()
			local book = market.newBook("aureval")
			expect(market.createBuyOrder(book, wallet(1000), bob, SWORD, 1, 5, 0).reason).to.equal(
				"unique_item"
			)
			local seller = wallet(1000, { [SWORD] = 2 })
			expect(market.createSellOrder(book, seller, alice, SWORD, 2, 5, 0).reason).to.equal(
				"invalid_quantity"
			)
		end)
	end)

	describe("annulation et expiration", function()
		it("rend les marchandises sans rembourser les frais", function()
			local book = market.newBook("aureval")
			local seller = wallet(100, { [IRON] = 10 })
			local id = market.createSellOrder(book, seller, alice, IRON, 10, 100, 0).orderId
			expect(market.cancel(book, "alice", id)).to.equal(true)
			expect(market.claimGoods(book, seller, "alice", IRON, 10)).to.equal(true)
			expect(seller.goods[IRON]).to.equal(10)
			expect(seller.ecus).to.equal(75)
		end)

		it("rembourse le reliquat d'un ordre d'achat une seule fois", function()
			local book = market.newBook("aureval")
			local buyer = wallet(500)
			local id = market.createBuyOrder(book, buyer, bob, IRON, 5, 100, 0).orderId
			market.sellNow(book, wallet(0, { [IRON] = 2 }), alice, IRON, 2, 100, 1)
			expect(market.cancel(book, "bob", id)).to.equal(true)
			local again, reason = market.cancel(book, "bob", id)
			expect(again).to.equal(false)
			expect(reason).to.equal("unknown_order")
			local _, _, amount = market.claimEcus(book, buyer, "bob")
			expect(amount).to.equal(300)
			expect(market.claimEcus(book, buyer, "bob")).to.equal(false)
			expect(buyer.ecus).to.equal(300)
		end)

		it("interdit d'annuler l'ordre d'un autre", function()
			local book = market.newBook("aureval")
			local id = market.createBuyOrder(book, wallet(500), bob, IRON, 5, 100, 0).orderId
			local ok, reason = market.cancel(book, "alice", id)
			expect(ok).to.equal(false)
			expect(reason).to.equal("not_owner")
		end)

		it("n'apparie plus après 48 h et rembourse à l'expiration", function()
			local book = market.newBook("aureval")
			market.createSellOrder(book, wallet(100, { [IRON] = 2 }), alice, IRON, 2, 10, 0)
			market.createBuyOrder(book, wallet(100), carol, IRON, 1, 5, 0)
			expect(market.buyNow(book, wallet(100), bob, IRON, 1, 10, DURATION).reason).to.equal(
				"no_offer"
			)
			expect(#market.expire(book, DURATION - 1)).to.equal(0)
			expect(#market.expire(book, DURATION)).to.equal(2)
			expect(#market.expire(book, DURATION)).to.equal(0)
			expect(book.claims.alice.goods[IRON]).to.equal(2)
			expect(book.claims.carol.ecus).to.equal(5)
		end)

		it("limite les ordres actifs, toutes villes confondues", function()
			local book = market.newBook("aureval")
			local buyer = wallet(1000)
			for _ = 1, MarketData.maxActiveOrdersPerPlayer do
				expect(market.createBuyOrder(book, buyer, bob, IRON, 1, 1, 0).ok).to.equal(true)
			end
			expect(market.createBuyOrder(book, buyer, bob, IRON, 1, 1, 0).reason).to.equal(
				"order_limit"
			)
			local busy = { playerId = "alice", activeElsewhere = 20 }
			local seller = wallet(100, { [IRON] = 1 })
			expect(market.createSellOrder(book, seller, busy, IRON, 1, 50, 0).reason).to.equal(
				"order_limit"
			)
		end)
	end)

	describe("abus", function()
		it("interdit d'acheter ou de remplir sa propre annonce", function()
			local book = market.newBook("aureval")
			local own = wallet(1000, { [IRON] = 5 })
			market.createSellOrder(book, own, alice, IRON, 5, 10, 0)
			expect(market.buyNow(book, own, alice, IRON, 1, 10, 1).reason).to.equal("own_order")
			local crossing = market.createBuyOrder(book, own, alice, IRON, 1, 10, 1)
			expect(crossing.filled).to.equal(0)
			own.goods[IRON] = 1
			expect(market.sellNow(book, own, alice, IRON, 1, 1, 2).reason).to.equal("own_order")
		end)

		it("rejette quantités et prix négatifs, nuls, décimaux, NaN ou infinis", function()
			local book = market.newBook("aureval")
			local w = wallet(1000, { [IRON] = 5 })
			local bad = { -1, 0, 1.5, 0 / 0, math.huge, -math.huge, "3" }
			for _, value in bad do
				for _, action in
					{ market.createSellOrder, market.createBuyOrder, market.buyNow, market.sellNow }
				do
					expect(action(book, w, alice, IRON, value, 10, 0).reason).to.equal(
						"invalid_quantity"
					)
					expect(action(book, w, alice, IRON, 1, value, 0).reason).to.equal(
						"invalid_price"
					)
				end
				expect(market.claimGoods(book, w, "alice", IRON, value)).to.equal(false)
			end
			expect(w.ecus).to.equal(1000)
			expect(w.goods[IRON]).to.equal(5)
			expect(next(book.orders)).to.equal(nil)
			expect(book.burned).to.equal(0)
		end)

		it("refuse portefeuille corrompu, objet inconnu et montant démesuré", function()
			local book = market.newBook("aureval")
			expect(market.createBuyOrder(book, wallet(0 / 0), bob, IRON, 1, 1, 0).reason).to.equal(
				"invalid_wallet"
			)
			expect(market.createBuyOrder(book, wallet(10), bob, "ecus:triche", 1, 1, 0).reason).to.equal(
				"unknown_item"
			)
			expect(market.createBuyOrder(book, wallet(10), bob, IRON, 9999, 100000000, 0).reason).to.equal(
				"order_too_large"
			)
		end)

		it("ne change rien quand un ordre est refusé", function()
			local book = market.newBook("aureval")
			local poor = wallet(0, { [IRON] = 2 })
			expect(market.createSellOrder(book, poor, alice, IRON, 2, 100, 0).reason).to.equal(
				"not_enough_ecus"
			)
			expect(market.createSellOrder(book, poor, alice, IRON, 3, 100, 0).reason).to.equal(
				"missing_goods"
			)
			expect(poor.goods[IRON]).to.equal(2)
			expect(next(book.orders)).to.equal(nil)
		end)

		it("conserve écus et marchandises sur 3000 opérations aléatoires", function()
			local book = market.newBook("aureval")
			local wallets = {}
			local players = { alice, trader("bob", "marchand"), trader("carol", nil, true) }
			for index = 1, #players do
				wallets[index] = wallet(100000, { [IRON] = 500 })
			end
			local startEcus, startGoods = census(book, wallets)
			-- Générateur déterministe (congruentiel).
			local seed = 12345
			local function roll(n)
				seed = (seed * 1103515245 + 12345) % 2147483648
				return math.floor(seed / 65536) % n + 1
			end
			local actions =
				{ market.createSellOrder, market.createBuyOrder, market.buyNow, market.sellNow }
			local now = 0
			for _ = 1, 3000 do
				now += roll(600)
				local index = roll(#players)
				local who, w = players[index], wallets[index]
				local choice = roll(8)
				if choice <= 4 then
					actions[choice](book, w, who, IRON, roll(30), roll(50), now)
				elseif choice == 5 then
					local mine = {}
					for id, order in book.orders do
						if order.owner == who.playerId then
							table.insert(mine, id)
						end
					end
					table.sort(mine)
					if #mine > 0 then
						market.cancel(book, who.playerId, mine[roll(#mine)])
					end
				elseif choice == 6 then
					market.expire(book, now)
				elseif choice == 7 then
					market.claimEcus(book, w, who.playerId)
				else
					market.claimGoods(book, w, who.playerId, IRON, roll(30))
				end
				local ecus, goods = census(book, wallets)
				expect(ecus).to.equal(startEcus)
				expect(goods[IRON]).to.equal(startGoods[IRON])
				expect(w.ecus >= 0 and w.ecus % 1 == 0).to.equal(true)
				expect((w.goods[IRON] or 0) >= 0).to.equal(true)
			end
		end)
	end)

	describe("transport", function()
		it("additionne le poids des marchandises", function()
			expect(transport.load({})).to.equal(0)
			expect(transport.load({ [IRON] = 10, [SWORD] = 1 })).to.equal(50)
		end)

		it("donne plus de capacité aux seules classes de commerce", function()
			local base = MarketData.transport.baseCapacity
			expect(transport.capacity(nil)).to.equal(base)
			expect(transport.capacity("epeiste")).to.equal(base)
			expect(transport.capacity("forgeron")).to.equal(base)
			expect(transport.capacity("marchand")).to.equal(base * 2)
			expect(transport.capacity("tisseur_de_pactes")).to.equal(base * 2.5)
		end)

		it("borne le bonus de Force", function()
			expect(transport.capacity(nil, 99)).to.equal(375)
			expect(transport.capacity(nil, -1)).to.equal(300)
			expect(transport.capacity(nil, 0 / 0)).to.equal(300)
		end)

		it("ralentit en surcharge sans jamais immobiliser", function()
			local full = transport.status({ [IRON] = 100 })
			expect(full.overloaded).to.equal(false)
			expect(full.speedMultiplier).to.equal(1)
			expect(full.canFastTravel).to.equal(true)
			local heavy = transport.status({ [IRON] = 125 })
			expect(heavy.overloaded).to.equal(true)
			expect(heavy.speedMultiplier).to.be.near(0.7)
			expect(heavy.canFastTravel).to.equal(false)
			expect(transport.status({ [IRON] = 1000 }).speedMultiplier).to.be.near(0.4)
		end)

		it("limite ce qu'on peut encore prendre", function()
			expect(transport.acceptable({}, IRON)).to.equal(150)
			expect(transport.acceptable({}, IRON, "marchand")).to.equal(300)
			expect(transport.acceptable({ [IRON] = 200 }, IRON)).to.equal(0)
			expect(transport.acceptable({}, "inconnu:x")).to.equal(0)
		end)

		it("refuse une quantité négative ou NaN", function()
			expect(function()
				transport.load({ [IRON] = -5 })
			end).to.throw()
			expect(function()
				transport.load({ [IRON] = 0 / 0 })
			end).to.throw()
		end)
	end)
end
