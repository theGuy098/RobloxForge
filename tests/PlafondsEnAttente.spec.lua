--!nocheck
-- Plafonds des listes en attente et de la bourse : rien n'est perdu, personne n'est expulsé. Un chargement ramène les
-- écus à `LIMITS.counter` : tout ajout au-delà serait donc de l'argent perdu, il doit rester dû.
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local DataSchema = Loader.load("logic", "DataSchema")
local DataHealth = Loader.load("logic", "DataHealth")
local PlayerDefaults = Loader.load("data", "PlayerDefaults")
local Boutique = Loader.load("logic", "BoutiqueLouee")
local Contrat = Loader.load("logic", "ContratJoueur")
local Guilde = Loader.load("logic", "GuildeJoueurs")
local GuildeData = Loader.load("data", "GuildeJoueursData")
local Market = Loader.load("logic", "Market")
local MarketData = Loader.load("data", "MarketData")
local MarketDepot = Loader.load("logic", "MarketDepot")

local Transfer = Loader.load("logic", "InventoryTransfer")
local Repair = Loader.load("logic", "Repair")
local Crime = Loader.load("logic", "Crime")
local Bounty = Loader.load("logic", "Bounty")
local Melt = Loader.load("logic", "Melt")
local Enchanting = Loader.load("logic", "Enchanting")
local HouseFlow = Loader.load("logic", "HouseFlow")
local HousePlan = Loader.load("logic", "HousePlan")
local DialogueFlow = Loader.load("logic", "DialogueFlow")
local RewardFlow = Loader.load("logic", "RewardFlow")
local Crafting = Loader.load("logic", "Crafting")
local crafting = Crafting.new(
	Loader.load("data", "CraftingData"),
	Loader.load("data", "MaterialData"),
	Loader.load("data", "ConsumableData"),
	Loader.load("data", "CraftRecipeData")
)
local CraftRecipeData = Loader.load("data", "CraftRecipeData")
local EnchantData = Loader.load("data", "EnchantData")

local schema = DataSchema.new(PlayerDefaults)
local CAP = DataSchema.LIMITS.counter
local NOW = 1830000000
-- Plafonds attendus : objets différents en dépôt (étals, toutes villes) et dans un dépôt de marché (une ville).
local SHOP_CAP, MARKET_CAP = 100, 100

local function copy(value)
	if type(value) ~= "table" then
		return value
	end
	local result = {}
	for k, v in value do
		result[k] = copy(v)
	end
	return result
end

local function sword()
	return { defId = "epees_001", itemLevel = 1, rarity = "rare", power = 12, damaged = false }
end

local function profile(ecus)
	local data = schema.default(NOW)
	data.ecus = ecus or 0
	return data
end

-- Le chargement réel : migration, santé, validation. Le joueur ne doit être ni expulsé ni appauvri.
local function accepted(data)
	local repaired, repairs = DataHealth.repair(schema.migrate(data, NOW), PlayerDefaults)
	local ok, reason = schema.validate(repaired)
	assert(ok, "refusé : " .. tostring(reason))
	assert(#repairs == 0, "réparé : " .. table.concat(repairs, " ; "))
end

local function depotItems(n)
	local held = { ecus = 0, goods = {}, details = {} }
	for i = 1, n do
		held.goods["item:d" .. i] = 1
		held.details["item:d" .. i] = sword()
	end
	return held
end

local function shopWorld()
	local w = { docs = {} }
	function w.player(id, ecus)
		local data = profile(ecus)
		local port = {
			data = function()
				return data
			end,
			now = function()
				return NOW
			end,
			flush = function()
				return true
			end,
			update = function(town, transform)
				w.docs[town] = transform(copy(w.docs[town]))
				return true
			end,
		}
		local function act(kind, fields)
			local request = copy(fields or {})
			request.kind, request.town = kind, request.town or "val_daube"
			request.stall = request.stall or "e4"
			return Boutique.execute(port, id, request, 100)
		end
		return data, act, port
	end
	return w
end

return function()
	describe("étals : bourse pleine", function()
		it("le produit d'une vente au-delà du plafond reste dû, puis est versé", function()
			local w = shopWorld()
			local seller, sell = w.player("1", 10000)
			local _, buy = w.player("2", 10000)
			seller.materials.fer_brut = 10
			sell("rent", { name = "Chez moi" })
			sell("stock", { itemKey = "material:fer_brut", quantity = 10, unitPrice = 100 })
			local lot = w.docs.val_daube.stalls.e4.listings[1].id
			buy("buy", {
				listing = lot,
				itemKey = "material:fer_brut",
				quantity = 10,
				unitPrice = 100,
			})
			local due = w.docs.val_daube.claims["1"].ecus
			expect(due > 0).to.equal(true)
			seller.ecus = CAP - 10
			sell("sweep")
			expect(seller.ecus).to.equal(CAP)
			expect(seller.boutiques.depot.val_daube.ecus).to.equal(due - 10)
			accepted(seller)
			-- Après une dépense, le reste arrive tout seul.
			seller.ecus = 0
			sell("sweep")
			expect(seller.ecus).to.equal(due - 10)
			expect(seller.boutiques.depot.val_daube).to.equal(nil)
		end)

		it("un engagement rendu au-delà du plafond reste dû", function()
			local data = profile(5000)
			local op = Boutique.begin(data, "1", {
				kind = "rent",
				town = "val_daube",
				stall = "e4",
				name = "Chez moi",
			}, NOW)
			data.ecus = CAP
			Boutique.undo(data, op.id, 100)
			expect(data.ecus).to.equal(CAP)
			expect(data.boutiques.depot.val_daube.ecus).to.equal(op.escrow.ecus)
		end)
	end)

	describe("étals : dépôt plein", function()
		local function full()
			local data = profile(100000)
			data.materials.fer_brut = 10
			data.items.u1 = sword()
			Boutique.state(data).depot.aureval = depotItems(SHOP_CAP)
			return data
		end
		local function begin(data, kind, fields)
			local request = copy(fields or {})
			request.kind, request.town, request.stall = kind, "val_daube", "e4"
			return Boutique.begin(data, "1", request, NOW)
		end

		it("refuse vente, achat et retours sans rien prendre", function()
			local requests = {
				{ "stock", { itemKey = "item:u1", quantity = 1, unitPrice = 5 } },
				{ "stock", { itemKey = "material:fer_brut", quantity = 5, unitPrice = 5 } },
				{ "buy", { listing = "l1", itemKey = "item:x", quantity = 1, unitPrice = 5 } },
				{ "unstock", { listing = "l1" } },
				{ "close", {} },
			}
			for _, entry in requests do
				local data = full()
				local op, reason = begin(data, entry[1], entry[2])
				expect(op).to.equal(nil)
				expect(reason).to.equal("depot_full")
				expect(data.ecus).to.equal(100000)
				expect(data.materials.fer_brut).to.equal(10)
				expect(data.items.u1).to.be.ok()
			end
		end)

		it("laisse passer l'argent et les reprises", function()
			for _, kind in { "sweep", "pay" } do
				expect(begin(full(), kind, {})).to.be.ok()
			end
		end)

		it("un dépôt déjà au-dessus reste accepté et se vide", function()
			local data = full()
			data.boutiques.depot.aureval = depotItems(SHOP_CAP + 50)
			accepted(data)
			for i = 1, 60 do
				expect(Boutique.withdraw(data, "aureval", "item:d" .. i, 1, 1, 100)).to.equal(true)
			end
			expect(begin(data, "stock", { itemKey = "item:u1", quantity = 1, unitPrice = 5 })).to.be.ok()
			accepted(data)
		end)
	end)

	describe("tailles : un profil trop gros est signalé, jamais refusé", function()
		it("dépôt énorme ou très long", function()
			local data = profile(0)
			local big = depotItems(6000)
			for key, detail in big.details do
				detail.note = string.rep("n", 400)
				big.details[key] = detail
			end
			Boutique.state(data).depot.val_daube = big
			local ok, reason = schema.validate(data)
			expect(reason).to.equal(nil)
			expect(ok).to.equal(true)
			expect(DataHealth.inspect(data, PlayerDefaults).ok).to.equal(false)
		end)
	end)

	describe("contrats : bourse pleine", function()
		it("les écus gardés au dépôt finissent par être versés", function()
			local data = profile(1000)
			local op = Contrat.begin(data, "1", {
				kind = "create",
				town = "aureval",
				want = { kind = "material", id = "fer_brut" },
				quantity = 10,
				unitPrice = 100,
				duration = 1,
			}, {
				ecus = 0,
				quantity = function()
					return 0
				end,
			}, NOW)
			data.ecus = CAP - 300
			Contrat.undo(data, op.id, 100)
			expect(data.ecus).to.equal(CAP)
			expect(data.contratsJoueurs.depot.aureval.ecus).to.equal(700)
			accepted(data)
			data.ecus = 0
			Contrat.collectEcus(data)
			expect(data.ecus).to.equal(700)
			expect(data.contratsJoueurs.depot.aureval).to.equal(nil)
		end)
	end)

	-- Les listes des contrats étaient déjà bornées (commande refusée à partir de `maxDepot`) : preuve seulement.
	describe("contrats : dépôt plein", function()
		it("plus de nouvelle commande, mais le profil reste accepté et se vide", function()
			local data = profile(100000)
			local n = Contrat.rules.maxDepot + 30
			data.contratsJoueurs =
				{ seq = 0, ops = {}, towns = {}, depot = { aureval = depotItems(n) } }
			accepted(data)
			local request = {
				kind = "create",
				town = "aureval",
				want = { kind = "material", id = "fer_brut" },
				quantity = 1,
				unitPrice = 1,
				duration = 1,
			}
			local frozen = {
				ecus = 0,
				quantity = function()
					return 0
				end,
			}
			local op, reason = Contrat.begin(data, "1", request, frozen, NOW)
			expect(op).to.equal(nil)
			expect(reason).to.equal("depot_full")
			for i = 1, n do
				expect(Contrat.withdraw(data, "aureval", "item:d" .. i, 1, 1, 100)).to.equal(true)
			end
			expect(Contrat.begin(data, "1", request, frozen, NOW)).to.be.ok()
		end)
	end)

	describe("guilde : bourse pleine", function()
		local function withdraw(data)
			return Guilde.begin(
				data,
				1,
				{ kind = "withdraw", guild = "g", ecus = 1000 },
				GuildeData,
				NOW
			)
		end

		it("un retrait accepté attend la place dans la boîte d'envoi", function()
			local data = profile(0)
			local op = withdraw(data)
			data.ecus = CAP - 10
			expect(Guilde.settle(data, op.id, { ok = true }, "aureval", 100)).to.equal(false)
			expect(data.ecus).to.equal(CAP - 10)
			expect(data.guildOutbox.ops[op.id]).to.be.ok()
			accepted(data)
			data.ecus = 0
			expect(Guilde.settle(data, op.id, { ok = true }, "aureval", 100)).to.equal(true)
			expect(data.ecus).to.equal(1000)
		end)

		it("un dépôt refusé attend aussi la place", function()
			local data = profile(1000)
			local op = Guilde.begin(
				data,
				1,
				{ kind = "deposit", guild = "g", ecus = 1000 },
				GuildeData,
				NOW
			)
			data.ecus = CAP
			local settled =
				Guilde.settle(data, op.id, { ok = false, reason = "coffre plein" }, "aureval", 100)
			expect(settled).to.equal(false)
			expect(data.guildOutbox.ops[op.id]).to.be.ok()
			data.ecus = 0
			expect(Guilde.undo(data, op.id, "aureval", 100)).to.equal(true)
			expect(data.ecus).to.equal(1000)
		end)

		it("une pile pleine fait attendre le retrait, et les opérations sont bornées", function()
			local data = profile(0)
			local function take()
				return Guilde.begin(
					data,
					1,
					{ kind = "withdraw", guild = "g", itemKey = "material:fer_brut", quantity = 5 },
					GuildeData,
					NOW
				)
			end
			local op = take()
			data.materials.fer_brut = CAP
			expect(Guilde.settle(data, op.id, { ok = true }, "aureval", 100)).to.equal(false)
			expect(data.materials.fer_brut).to.equal(CAP)
			for _ = 2, GuildeData.maxPending do
				expect(take()).to.be.ok()
			end
			local refused, reason = take()
			expect(refused).to.equal(nil)
			expect(reason).to.equal("occupe")
		end)
	end)

	describe("dépôt de ville et marché", function()
		it("retirer ou rendre des écus ne dépasse pas le plafond : le reste reste dû", function()
			local data = profile(CAP - 10)
			data.market = { aureval = { ecus = 100, goods = {}, details = {} } }
			local ok, _, amount = MarketDepot.withdrawEcus(data, "aureval")
			expect(ok).to.equal(true)
			expect(amount).to.equal(10)
			expect(data.market.aureval.ecus).to.equal(90)
			local refused, reason = MarketDepot.withdrawEcus(data, "aureval")
			expect(refused).to.equal(false)
			expect(reason).to.equal("wallet_full")
			MarketDepot.giveBack(data, "aureval", { ecus = 40, goods = {}, details = {} }, 100)
			expect(data.ecus).to.equal(CAP)
			expect(data.market.aureval.ecus).to.equal(130)
			accepted(data)
		end)

		local market = Market.new(MarketData)
		local function trader(id)
			return { playerId = id }
		end

		it("le marché ne verse que ce qui tient dans la bourse", function()
			local book = market.newBook(MarketData.cities[1])
			book.claims.a = { ecus = 500, goods = {}, details = {} }
			local wallet = { ecus = CAP - 100, goods = {}, details = {} }
			local ok, _, amount = market.claimEcus(book, wallet, "a")
			expect(ok).to.equal(true)
			expect(amount).to.equal(100)
			expect(wallet.ecus).to.equal(CAP)
			expect(book.claims.a.ecus).to.equal(400)
			local refused, reason = market.claimEcus(book, wallet, "a")
			expect(refused).to.equal(false)
			expect(reason).to.equal("wallet_full")
			expect(book.claims.a.ecus).to.equal(400)
		end)

		it("dépôt plein : ni achat ni mise en vente, mais l'annulation rend toujours", function()
			local book = market.newBook(MarketData.cities[1])
			local iron = "material:fer_brut"
			local function wallet()
				return { ecus = 100000, goods = { [iron] = 10, ["item:u1"] = 1 }, details = {} }
			end
			local sale = market.createSellOrder(book, wallet(), trader("b"), iron, 5, 10, NOW)
			expect(sale.ok).to.equal(true)
			local mine = market.createSellOrder(book, wallet(), trader("a"), "item:u1", 1, 10, NOW)
			expect(mine.ok).to.equal(true)
			book.claims.a = depotItems(MARKET_CAP)
			local w = wallet()
			for _, result in
				{
					market.buyNow(book, w, trader("a"), iron, 1, 10, NOW),
					market.createBuyOrder(book, w, trader("a"), iron, 1, 1, NOW),
					market.createSellOrder(book, w, trader("a"), iron, 1, 10, NOW),
				}
			do
				expect(result.ok).to.equal(false)
				expect(result.reason).to.equal("depot_full")
			end
			expect(w.ecus).to.equal(100000)
			expect(w.goods[iron]).to.equal(10)
			expect(market.cancel(book, "a", mine.orderId)).to.equal(true)
			expect(book.claims.a.goods["item:u1"]).to.equal(1)
			-- Une pile déjà au dépôt ne l'allonge pas : l'achat reste permis.
			book.claims.a.goods[iron] = 1
			expect(market.buyNow(book, w, trader("a"), iron, 1, 10, NOW).ok).to.equal(true)
		end)
	end)

	describe("Aucun autre ajout ne dépasse le plafond", function()
		it("échange : refusé avant tout mouvement si une bourse dépasserait", function()
			local a, b = profile(CAP - 10), profile(100)
			local ok, why = Transfer.transfer(
				a,
				b,
				{ items = {}, ecus = 0 },
				{ items = {}, ecus = 11 }
			)
			expect(ok).to.equal(false)
			expect(why).to.equal("too_much")
			expect(a.ecus).to.equal(CAP - 10)
			expect(b.ecus).to.equal(100)
			expect(Transfer.transfer(a, b, { items = {}, ecus = 0 }, { items = {}, ecus = 10 })).to.equal(
				true
			)
			expect(a.ecus).to.equal(CAP)
		end)

		it(
			"réparation par un joueur : rien n'est payé si la bourse de l'artisan est pleine",
			function()
				local owner, artisan = profile(100000), profile(CAP)
				owner.items.a = sword()
				owner.items.a.itemLevel = 30
				owner.items.a.durability = 10
				artisan.forgeLevel = 40
				local quote, why = Repair.applyFor(owner, artisan, "a", "Kaïn", 1)
				expect(quote).to.equal(nil)
				expect(why).to.equal("smith_wallet_full")
				expect(owner.ecus).to.equal(100000)
				expect(owner.items.a.durability).to.equal(10)
			end
		)

		it("dédommagement : refusé si la victime ne peut pas encaisser", function()
			local data = {
				ecus = 1000,
				crime = {
					state = "criminel",
					bounty = 600,
					sentence = 0,
					deposit = 0,
					level = 60,
					victims = { ["2"] = 1 },
				},
			}
			local victim = { ecus = CAP }
			local paid, why = Crime.repair(data, victim, 2, 100)
			expect(paid).to.equal(nil)
			expect(why).to.equal("victim_wallet_full")
			expect(data.ecus).to.equal(1000)
			expect(data.crime.bounty).to.equal(600)
		end)

		it(
			"prime de chasse : coupée à la place restante, la coupe est rendue pour le journal",
			function()
				local mine = { ecus = CAP - 100 }
				local theirs = {
					ecus = 1000,
					crime = {
						state = "criminel",
						bounty = 600,
						sentence = 0,
						deposit = 0,
						level = 60,
					},
				}
				local h, t = { userId = 1, level = 60 }, { userId = 2, level = 60 }
				expect(Bounty.take(mine, h, theirs, t, 0, 1)).to.equal(true)
				local claim = Bounty.claim(mine, h, theirs, t, 10, 1)
				expect(claim.paid).to.equal(100)
				expect(claim.cut).to.equal(500)
				expect(mine.ecus).to.equal(CAP)
				expect(theirs.ecus).to.equal(900)
			end
		)

		it("artisanat : fabriquer, acheter, vendre sont refusés avant de consommer", function()
			local recipe
			for _, one in CraftRecipeData.recipes do
				if one.id == "c_lingot_fer" then
					recipe = one
				end
			end
			local state = { ecus = 100000, materials = {}, consumables = {}, skills = {} }
			for _, input in recipe.inputs do
				state.materials[input.material] = input.count
			end
			local output = recipe.output
			local bag = if output.kind == "material" then state.materials else state.consumables
			bag[output.id] = CAP
			local result = crafting.craft(state, "c_lingot_fer", 0)
			expect(result.reason).to.equal("stack_full")
			for _, input in recipe.inputs do
				expect(state.materials[input.material]).to.equal(input.count)
			end
			state.consumables.potion_soin = CAP
			local bought, why = crafting.buy(state, "potion_soin", 1)
			expect(bought).to.equal(false)
			expect(why).to.equal("stack_full")
			expect(state.ecus).to.equal(100000)
			state.ecus = CAP
			state.materials.fer_brut = 10
			local sold, reason = crafting.sellMaterial(state, "fer_brut", 10)
			expect(sold).to.equal(false)
			expect(reason).to.equal("wallet_full")
			expect(state.materials.fer_brut).to.equal(10)
		end)

		it("fonte : l'objet n'est pas détruit si une pile de matériaux est pleine", function()
			local data = profile(0)
			data.forgeLevel = 40
			data.items.a = sword()
			for _, entry in Melt.quote(data.items.a, "weapon", 40) do
				data.materials[entry.material] = CAP
			end
			local gained, why = Melt.apply(data, "a", "weapon", function()
				return 0.5
			end)
			expect(gained).to.equal(nil)
			expect(why).to.equal("stack_full")
			expect(data.items.a).to.be.ok()
		end)

		it("gemme retirée : refusé si le remboursement ne tient pas", function()
			local gem = EnchantData.gems[1]
			local inventory = {}
			for _, line in gem.cost do
				inventory[line.id] = CAP
			end
			local item = sword()
			item.sockets = { { id = gem.id, tier = gem.tier or 1 } }
			local result = Enchanting.unsocket(item, 1, inventory)
			expect(result.ok).to.equal(false)
			expect(result.reason).to.equal("stack_full")
		end)

		it("coffre de maison : le retrait est refusé si la pile du sac déborderait", function()
			local start = {
				layout = HousePlan.empty(1),
				ecus = 0,
				materials = { fer_brut = CAP - 2 },
				storage = { fer_brut = 5 },
			}
			local after = HouseFlow.withdraw(start, "fer_brut", 5)
			expect(after).to.equal(nil)
			expect(start.storage.fer_brut).to.equal(5)
			expect(HouseFlow.withdraw(start, "fer_brut", 2).materials.fer_brut).to.equal(CAP)
		end)

		it("récompenses sans « dû » : coupées au plafond, la coupe est signalée", function()
			local stock, _, cut = RewardFlow.creditConsumables(
				{ potion_soin = CAP - 1 },
				{ potion_soin = 5 },
				{ potion_soin = true }
			)
			expect(stock.potion_soin).to.equal(CAP)
			expect(cut.potion_soin).to.equal(4)
			local data = profile(0)
			data.materials.fer_brut = CAP - 1
			local gift = { kind = "giveItem", item = "fer_brut", count = 5 }
			local applied = DialogueFlow.applyEffects(
				data,
				{ id = "t", nodes = { n = { onEnter = { gift } } } },
				{ gift },
				{
					isMaterial = function()
						return true
					end,
					isConsumable = function()
						return false
					end,
					now = NOW,
				}
			)
			expect(data.materials.fer_brut).to.equal(CAP)
			expect(applied.cut.fer_brut).to.equal(4)
		end)
	end)
end
