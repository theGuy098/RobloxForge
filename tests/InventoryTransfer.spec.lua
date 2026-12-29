--!nocheck
-- Échange tout ou rien entre deux profils : refus, abus, et conservation des biens sur des milliers de tirages.
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local InventoryTransfer = Loader.load("logic", "InventoryTransfer")
local TradeFlow = Loader.load("logic", "TradeFlow")
local Transport = Loader.load("logic", "Transport")
local MarketData = Loader.load("data", "MarketData")
local TradeData = Loader.load("data", "TradeData")

local function item(extra: any?)
	local made =
		{ defId = "epee_fer", itemLevel = 10, rarity = "commun", power = 5, damaged = false }
	for key, value in extra or {} do
		made[key] = value
	end
	return made
end

local function profile()
	return {
		ecus = 1000,
		materials = { fer = 10 },
		consumables = { potion = 3 },
		items = {},
		books = {},
		townStorage = {},
		equipment = {},
		classId = "guerrier",
	}
end

local function pair()
	local a, b = profile(), profile()
	a.items.epee = item({ history = { "x" }, smithName = "Lune" })
	a.items.portee = item()
	a.items.casque = item()
	a.equippedWeaponId = "portee"
	a.equipment = { casque = "casque" }
	b.materials = { bois = 4 }
	return a, b
end

local function offer(items: any?, ecus: number?)
	return { items = items or {}, ecus = ecus or 0 }
end

local function line(key: string, quantity: number?)
	return { key = key, quantity = quantity or 1 }
end

local function same(a: any, b: any): boolean
	if type(a) ~= "table" or type(b) ~= "table" then
		return a == b
	end
	for key, value in a do
		if not same(value, b[key]) then
			return false
		end
	end
	for key in b do
		if a[key] == nil then
			return false
		end
	end
	return true
end

local function snapshot(data: any): any
	if type(data) ~= "table" then
		return data
	end
	local result = {}
	for key, value in data do
		result[key] = snapshot(value)
	end
	return result
end

return function()
	-- Refus attendu : le code, et aucun des deux profils modifié.
	local function refused(a, b, offerA, offerB, code: string?, options: any?)
		local beforeA, beforeB = snapshot(a), snapshot(b)
		local ok, reason = InventoryTransfer.transfer(a, b, offerA, offerB, options)
		expect(ok).to.equal(false)
		if code ~= nil then
			expect(reason).to.equal(code)
		end
		expect(same(a, beforeA)).to.equal(true)
		expect(same(b, beforeB)).to.equal(true)
	end

	describe("échange réussi", function()
		it("passe objets, matériaux, consommables et écus des deux côtés", function()
			local a, b = pair()
			local ok = InventoryTransfer.transfer(
				a,
				b,
				offer({ line("item:epee"), line("material:fer", 10) }, 300),
				offer({ line("material:bois", 1) }, 50)
			)
			expect(ok).to.equal(true)
			expect(a.items.epee).to.equal(nil)
			expect(b.items.epee.smithName).to.equal("Lune")
			expect(b.items.epee.history[1]).to.equal("x")
			expect(a.materials.fer).to.equal(nil)
			expect(b.materials.fer).to.equal(10)
			expect(a.materials.bois).to.equal(1)
			expect(b.materials.bois).to.equal(3)
			expect(a.ecus).to.equal(750)
			expect(b.ecus).to.equal(1250)
		end)

		it("accepte un don sans retour", function()
			local a, b = pair()
			expect(
				InventoryTransfer.transfer(a, b, offer({ line("consumable:potion", 3) }), offer())
			).to.equal(true)
			expect(b.consumables.potion).to.equal(6)
			expect(a.consumables.potion).to.equal(nil)
		end)
	end)

	describe("refus sans rien changer", function()
		it("objet porté, armure portée, objet d'histoire, lié, payé", function()
			local a, b = pair()
			a.items.quete = item({ storyItem = true })
			a.items.lie = item({ bound = true })
			a.items.paye = item({ paid = true })
			for _, case in
				{
					{ "item:portee", "equipped" },
					{ "item:casque", "equipped" },
					{ "item:quete", "story_item" },
					{ "item:lie", "bound" },
					{ "item:paye", "paid" },
					{ "item:fantome", "missing_goods" },
				}
			do
				refused(a, b, offer({ line(case[1]) }), offer(), case[2])
				refused(b, a, offer(), offer({ line(case[1]) }), case[2])
			end
			local goods = InventoryTransfer.tradableGoods(a)
			expect(goods["item:epee"]).to.equal(1)
			for _, key in { "item:portee", "item:casque", "item:quete", "item:lie", "item:paye" } do
				expect(goods[key]).to.equal(nil)
			end
		end)

		it("livre équipé, lié ou déjà possédé", function()
			local a, b = pair()
			a.books.eq = { classId = "mage", state = "equipped" }
			a.books.lie = { classId = "rodeur", state = "free", bound = true }
			a.books.libre = { classId = "moine", state = "free" }
			b.books.autre = { classId = "moine", state = "free" }
			refused(a, b, offer({ line("book:eq") }), offer(), "equipped")
			refused(a, b, offer({ line("book:lie") }), offer(), "bound")
			refused(a, b, offer({ line("book:libre") }), offer(), "already_owned")
		end)

		it("quantités et écus invalides", function()
			local a, b = pair()
			for _, quantity in { 0, -1, 0.5, 11, 10000, 1e300, 0 / 0, math.huge, "2" } do
				refused(a, b, offer({ { key = "material:fer", quantity = quantity } }), offer())
			end
			for _, ecus in { -1, 0.5, 1001, 0 / 0, math.huge, "5" } do
				refused(a, b, { items = {}, ecus = ecus }, offer())
				refused(a, b, offer(), { items = {}, ecus = ecus })
			end
			refused(a, b, offer({ line("item:epee", 2) }), offer(), "invalid_quantity")
		end)

		it("offres mal formées, doublons, clés inventées", function()
			local a, b = pair()
			refused(a, b, nil, offer(), "invalid_offer")
			refused(a, b, { ecus = 0 }, offer(), "invalid_offer")
			refused(a, b, offer({ "item:epee" }), offer(), "invalid_offer")
			refused(a, b, offer({ line("material:fer", 6), line("material:fer", 6) }), offer())
			refused(a, b, offer({ line("vip:tout") }), offer(), "unknown_item")
			refused(a, b, offer({ line("material:") }), offer(), "unknown_item")
			refused(a, b, offer(), offer(), "nothing")
			refused(a, a, offer({ line("material:fer") }), offer(), "same_profile")
		end)

		it("copie d'objet déjà chez le receveur, sac ou coffre", function()
			local a, b = pair()
			b.items.epee = item()
			refused(a, b, offer({ line("item:epee") }), offer(), "unknown_item")
			b.items.epee = nil
			b.townStorage =
				{ aureval = { materials = {}, consumables = {}, items = { epee = item() } } }
			refused(a, b, offer({ line("item:epee") }), offer(), "unknown_item")
		end)

		it("un défaut du second côté annule aussi le premier", function()
			local a, b = pair()
			refused(
				a,
				b,
				offer({ line("item:epee") }, 100),
				offer({ line("material:bois", 5) }),
				"missing_goods"
			)
		end)

		it("place insuffisante : trop d'objets uniques, coffres compris", function()
			local a, b = pair()
			for index = 1, 1999 do
				b.items["o" .. index] = item()
			end
			b.townStorage =
				{ aureval = { materials = {}, consumables = {}, items = { c = item() } } }
			refused(a, b, offer({ line("item:epee") }), offer(), "bag_full")
			-- En échange d'un des siens, la place est là.
			local ok = InventoryTransfer.transfer(
				a,
				b,
				offer({ line("item:epee") }),
				offer({ line("item:o1") })
			)
			expect(ok).to.equal(true)
		end)

		it("place insuffisante : trop lourd, mais s'alléger reste permis", function()
			local a, b = pair()
			local transport = Transport.new(MarketData)
			local options = {
				transport = transport,
				capacityOf = function()
					return 100
				end,
				maxLoadRatio = 1.5,
			}
			a.materials.fer = 100
			refused(a, b, offer({ line("material:fer", 100) }), offer(), "bag_full", options)
			b.materials.bois = 500
			a.materials.fer = 1
			local ok = InventoryTransfer.transfer(
				a,
				b,
				offer(nil, 10),
				offer({ line("material:bois", 1) }),
				options
			)
			expect(ok).to.equal(true)
		end)
	end)

	describe("branchement avec l'échange", function()
		local function confirmed(a, b)
			local function valueOf(key: string)
				return InventoryTransfer.valueOf(key, TradeData.unitValue, {})
			end
			local state = TradeFlow.new(valueOf)
			local asked = TradeFlow.request(state, "1", "2", 0)
			state = TradeFlow.respond(asked.state, "2", asked.requestId, true, 1).state
			local inventories = {
				["1"] = { ecus = a.ecus, goods = InventoryTransfer.tradableGoods(a) },
				["2"] = { ecus = b.ecus, goods = InventoryTransfer.tradableGoods(b) },
			}
			state = TradeFlow.offer(state, "1", offer({ line("item:epee") }), 2, inventories).state
			state = TradeFlow.offer(state, "2", offer(nil, 40), 3, inventories).state
			state = TradeFlow.lock(state, "1", 4, inventories).state
			state = TradeFlow.lock(state, "2", 5, inventories).state
			state = TradeFlow.confirm(state, "1", 6, inventories).state
			state = TradeFlow.confirm(state, "2", 7, inventories).state
			local session = TradeFlow.sessionOf(state, "1")
			return TradeFlow.settle(state, session.id, 8, inventories)
		end

		it("applique les opérations d'un échange conclu, une seule fois", function()
			local a, b = pair()
			local settled = confirmed(a, b)
			expect(settled.ok).to.equal(true)
			local profiles = { ["1"] = a, ["2"] = b }
			expect(InventoryTransfer.applyOps(profiles, settled.ops)).to.equal(true)
			expect(b.items.epee).to.be.ok()
			expect(a.ecus).to.equal(1040)
			-- Rejeu : l'objet n'est plus là.
			expect(InventoryTransfer.applyOps(profiles, settled.ops)).to.equal(false)
			expect(a.ecus).to.equal(1040)
		end)

		it("ne change rien si un joueur part avant l'application", function()
			local a, b = pair()
			local settled = confirmed(a, b)
			local beforeA, beforeB = snapshot(a), snapshot(b)
			expect(InventoryTransfer.applyOps({ ["1"] = a }, settled.ops)).to.equal(false)
			expect(InventoryTransfer.applyOps({ ["2"] = b }, settled.ops)).to.equal(false)
			expect(same(a, beforeA)).to.equal(true)
			expect(same(b, beforeB)).to.equal(true)
		end)

		it("refuse des opérations qui créent ou détruisent", function()
			local a, b = pair()
			local profiles = { ["1"] = a, ["2"] = b }
			local function op(kind, key, amount)
				return { kind = kind, key = key, amount = amount }
			end
			local bad = {
				{ op("add", "ecus:1", 500), op("add", "ecus:2", 500) },
				{ op("remove", "ecus:1", 5), op("add", "ecus:2", 500) },
				{ op("remove", "ecus:1", 5) },
				{ op("remove", "ecus:1", 5), op("add", "ecus:1", 5) },
				{ op("remove", "ecus:1", -5), op("add", "ecus:2", -5) },
				{
					op("remove", "ecus:1", 5),
					op("add", "ecus:2", 5),
					op("add", "goods:2|material:or", 1),
				},
				{},
			}
			local beforeA, beforeB = snapshot(a), snapshot(b)
			for _, ops in bad do
				expect(InventoryTransfer.applyOps(profiles, ops)).to.equal(false)
			end
			expect(same(a, beforeA)).to.equal(true)
			expect(same(b, beforeB)).to.equal(true)
		end)
	end)

	describe("propriété", function()
		it("la somme des biens des deux joueurs ne change jamais", function()
			local random = Random and Random.new(7)
			local seed = 7
			local function roll(n: number): number
				if random then
					return random:NextInteger(1, n)
				end
				seed = (seed * 48271) % 2147483647
				return seed % n + 1
			end
			-- Total des deux sacs, clé par clé ; un objet unique porte son identifiant.
			local function totals(a, b)
				local sum = { ecus = a.ecus + b.ecus }
				for _, data in { a, b } do
					for _, bag in { "materials", "consumables" } do
						for id, count in data[bag] do
							sum[bag .. id] = (sum[bag .. id] or 0) + count
						end
					end
					for _, bag in { "items", "books" } do
						for id, record in data[bag] do
							sum[bag .. id] = (sum[bag .. id] or 0) + 1
							sum[id .. "def"] = record.defId or record.classId
						end
					end
				end
				return sum
			end
			local a, b = pair()
			a.items.quete = item({ storyItem = true })
			a.items.lie = item({ bound = true })
			b.items.hache = item({ defId = "hache" })
			b.books.livre = { classId = "moine", state = "free" }
			local start = totals(a, b)
			local keys = {
				"material:fer",
				"material:bois",
				"consumable:potion",
				"item:epee",
				"item:hache",
				"item:portee",
				"item:quete",
				"item:lie",
				"item:casque",
				"book:livre",
				"material:rien",
				"faux",
			}
			-- Une fois sur quatre, une offre tirée au hasard (souvent abusive) ; sinon une offre possible.
			local function draw(data)
				local items = {}
				if roll(4) == 1 then
					for _ = 1, roll(3) do
						table.insert(items, { key = keys[roll(#keys)], quantity = roll(8) - 2 })
					end
					return offer(items, roll(1500) - 100)
				end
				local owned = {}
				for key in InventoryTransfer.tradableGoods(data) do
					table.insert(owned, key)
				end
				table.sort(owned)
				if #owned > 0 and roll(3) > 1 then
					local key = owned[roll(#owned)]
					local count = InventoryTransfer.tradableGoods(data)[key]
					table.insert(items, { key = key, quantity = roll(count) })
				end
				return offer(items, if roll(2) == 1 then roll(data.ecus + 1) - 1 else 0)
			end
			local done = 0
			local intact = true
			for _ = 1, 4000 do
				local beforeA, beforeB = snapshot(a), snapshot(b)
				local first, second = a, b
				if roll(2) == 1 then
					first, second = b, a
				end
				local ok = InventoryTransfer.transfer(first, second, draw(first), draw(second))
				if ok then
					done += 1
				else
					intact = intact and same(a, beforeA) and same(b, beforeB)
				end
				intact = intact and same(totals(a, b), start)
				intact = intact and a.ecus >= 0 and b.ecus >= 0
			end
			expect(intact).to.equal(true)
			expect(done > 1000).to.equal(true)
			expect(a.items.quete).to.be.ok()
			expect(a.items.lie).to.be.ok()
			expect(a.items.portee).to.be.ok()
			expect(a.items.casque).to.be.ok()
		end)
	end)

	describe("empreinte d'une offre verrouillée", function()
		it("change si l'objet est fêlé, usé ou renommé, pas si autre chose bouge", function()
			local lines =
				{ { key = "item:lame", quantity = 1 }, { key = "material:fer", quantity = 3 } }
			local data: any = {
				items = {
					lame = { defId = "epees_001", durability = 100, upgrade = 6 },
					autre = { defId = "x" },
				},
				books = {},
				materials = { fer = 9 },
			}
			local start = InventoryTransfer.fingerprint(data, lines)
			data.materials.fer = 5
			data.items.autre = nil
			expect(InventoryTransfer.fingerprint(data, lines)).to.equal(start)
			for field, value in
				{ damaged = true, durability = 60, upgrade = 5, givenName = "Aube" } :: any
			do
				local before = data.items.lame[field]
				data.items.lame[field] = value
				expect(InventoryTransfer.fingerprint(data, lines) == start).to.equal(false)
				data.items.lame[field] = before
			end
			expect(InventoryTransfer.fingerprint(data, lines)).to.equal(start)
		end)
	end)
end
