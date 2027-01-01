--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Boutique = Loader.load("logic", "BoutiqueLouee")
local Data = Loader.load("data", "BoutiquesData")
local DataSchema = Loader.load("logic", "DataSchema")
local DataHealth = Loader.load("logic", "DataHealth")
local PlayerDefaults = Loader.load("data", "PlayerDefaults")

local schema = DataSchema.new(PlayerDefaults)
local TOWN, STALL = "val_daube", "e4"
local RENT = Boutique.rent(TOWN, STALL)
local BOOKS = 4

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

-- Le DataStore : un document par ville, qui peut tomber en panne avant ou après l'écriture.
local function world()
	local w = { docs = {}, now = 1000000, fail = nil }
	function w.update(town, transform)
		if w.fail == "before" then
			return false
		end
		-- UpdateAsync peut rappeler la fonction : la première valeur est jetée.
		transform(copy(w.docs[town]))
		w.docs[town] = transform(copy(w.docs[town]))
		return w.fail ~= "after"
	end
	return w
end

local function player(w, id, ecus)
	local p = { id = id, data = schema.default(0), flushes = true }
	p.data.ecus = ecus or 0
	p.saved = copy(p.data)
	p.port = {
		data = function()
			return p.data
		end,
		now = function()
			return w.now
		end,
		flush = function()
			if p.flushes then
				p.saved = copy(p.data)
			end
			return p.flushes
		end,
		update = w.update,
	}
	function p.act(kind, fields)
		local request = copy(fields or {})
		request.kind, request.town = kind, request.town or TOWN
		request.stall = request.stall or STALL
		return Boutique.execute(p.port, p.id, request, BOOKS)
	end
	return p
end

local function sword()
	return { defId = "epees_001", itemLevel = 1, rarity = "rare", power = 12, damaged = false }
end

local function depot(p, town)
	return Boutique.state(p.data).depot[town or TOWN]
end

local function shop(w)
	local owner = player(w, "1", 10000)
	owner.data.materials.fer_brut = 10
	owner.data.items.u1 = sword()
	assert(owner.act("rent", { name = "Chez Nils" }), "loyer")
	return owner
end

local function listing(w, index)
	return w.docs[TOWN].stalls[STALL].listings[index or 1]
end

return function()
	describe("étals", function()
		it("chaque ville a des étals et un loyer, les meilleurs plus chers", function()
			for town, def in Data.villes do
				expect(#Boutique.stallIds(town)).to.equal(def.etals)
				expect(Boutique.rent(town, "e1") > Boutique.rent(town, "e" .. def.etals)).to.equal(
					true
				)
			end
			expect(Boutique.rent(TOWN, "e99")).to.equal(nil)
		end)

		it(
			"loue, met en vente, vend : le vendeur hors ligne touche son argent au retour",
			function()
				local w = world()
				local owner = shop(w)
				expect(owner.data.ecus).to.equal(10000 - RENT)
				expect(owner.act("stock", { itemKey = "item:u1", quantity = 1, unitPrice = 500 })).to.equal(
					true
				)
				expect(owner.data.items.u1).to.equal(nil)
				local buyer = player(w, "2", 1000)
				expect(buyer.act("buy", { listing = listing(w).id, quantity = 1, unitPrice = 500 })).to.equal(
					true
				)
				expect(buyer.data.ecus).to.equal(500)
				expect(depot(buyer).goods["item:u1"]).to.equal(1)
				expect(Boutique.withdraw(buyer.data, TOWN, "item:u1", 1, 1, BOOKS)).to.equal(true)
				expect(buyer.data.items.u1.power).to.equal(12)
				expect(w.docs[TOWN].claims["1"].ecus).to.equal(500 - Boutique.saleTax(500))
				expect(owner.act("sweep")).to.equal(true)
				expect(owner.data.ecus).to.equal(10000 - RENT + 500 - Boutique.saleTax(500))
			end
		)

		it("refuse un objet porté, d'histoire ou absent sans rien changer", function()
			local w = world()
			local owner = shop(w)
			local stock = { itemKey = "item:u1", quantity = 1, unitPrice = 5 }
			owner.data.equippedWeaponId = "u1"
			local ok, reason = owner.act("stock", stock)
			expect(ok).to.equal(false)
			expect(reason).to.equal("equipped")
			owner.data.equippedWeaponId = nil
			owner.data.items.u1.storyItem = true
			ok, reason = owner.act("stock", stock)
			expect(reason).to.equal("story_item")
			ok, reason =
				owner.act("stock", { itemKey = "material:fer_brut", quantity = 11, unitPrice = 5 })
			expect(reason).to.equal("missing_goods")
			ok, reason = owner.act("stock", {
				itemKey = "material:fer_brut",
				quantity = 5,
				unitPrice = 5,
				frozenQuantity = 8,
			})
			expect(reason).to.equal("in_trade")
			expect(owner.data.items.u1).to.be.ok()
			expect(owner.data.materials.fer_brut).to.equal(10)
		end)

		it("ne vend qu'une fois, même demandé par deux serveurs", function()
			local w = world()
			local owner = shop(w)
			owner.act("stock", { itemKey = "item:u1", quantity = 1, unitPrice = 100 })
			local id = listing(w).id
			local a, b = player(w, "2", 100), player(w, "3", 100)
			-- Les deux demandes sont engagées avant qu'aucune ne soit écrite.
			local request = {
				kind = "buy",
				town = TOWN,
				stall = STALL,
				listing = id,
				quantity = 1,
				unitPrice = 100,
			}
			local first = Boutique.begin(a.data, a.id, request, w.now)
			local second = Boutique.begin(b.data, b.id, request, w.now)
			local resultA = Boutique.send(a.port, a.id, BOOKS)[first.id]
			local resultB = Boutique.send(b.port, b.id, BOOKS)[second.id]
			expect(resultA.ok).to.equal(true)
			expect(resultB.reason).to.equal("sold_out")
			expect(a.data.ecus + b.data.ecus).to.equal(100)
			expect(depot(b)).to.equal(nil)
		end)

		it("loyer impayé : l'étal se libère et les objets sont rendus, jamais perdus", function()
			local w = world()
			local owner = shop(w)
			owner.act("stock", { itemKey = "item:u1", quantity = 1, unitPrice = 100 })
			owner.act("stock", { itemKey = "material:fer_brut", quantity = 4, unitPrice = 10 })
			w.now += Data.week + 1
			local other = player(w, "2", 10000)
			expect(other.act("rent", { name = "La relève" })).to.equal(true)
			expect(#w.docs[TOWN].stalls[STALL].listings).to.equal(0)
			w.now += 500 * 86400
			expect(owner.act("sweep")).to.equal(true)
			expect(depot(owner).goods["item:u1"]).to.equal(1)
			expect(depot(owner).details["item:u1"].power).to.equal(12)
			expect(depot(owner).goods["material:fer_brut"]).to.equal(4)
			expect(Boutique.state(owner.data).towns[TOWN]).to.equal(nil)
		end)

		it("loyer payable au plus quatre semaines d'avance, un étal par ville", function()
			local w = world()
			local owner = shop(w)
			for _ = 1, 3 do
				expect(owner.act("pay")).to.equal(true)
			end
			local ok, reason = owner.act("pay")
			expect(ok).to.equal(false)
			expect(reason).to.equal("paid_enough")
			expect(owner.data.ecus).to.equal(10000 - 4 * RENT)
			ok, reason = owner.act("rent", { stall = "e2", name = "Deuxième" })
			expect(reason).to.equal("one_per_town")
		end)

		it("fermer rend les lots ; un nom masqué par le filtre est refusé", function()
			local w = world()
			local owner = shop(w)
			owner.act("stock", { itemKey = "material:fer_brut", quantity = 10, unitPrice = 1 })
			local ok, reason = owner.act("rename", { name = "#### ##" })
			expect(ok).to.equal(false)
			expect(reason).to.equal("invalid_name")
			expect(owner.act("close")).to.equal(true)
			expect(depot(owner).goods["material:fer_brut"]).to.equal(10)
			expect(w.docs[TOWN].stalls[STALL]).to.equal(nil)
		end)
	end)

	describe("pannes", function()
		it("sauvegarde refusée : rien ne part et tout revient", function()
			local w = world()
			local owner = shop(w)
			owner.flushes = false
			local ok, reason =
				owner.act("stock", { itemKey = "item:u1", quantity = 1, unitPrice = 9 })
			expect(ok).to.equal(false)
			expect(reason).to.equal("save_failed")
			expect(owner.data.items.u1).to.be.ok()
			expect(#w.docs[TOWN].stalls[STALL].listings).to.equal(0)
		end)

		for _, moment in { "before", "after" } do
			it("DataStore en panne (" .. moment .. ") : repris sans double ni perte", function()
				local w = world()
				local owner = shop(w)
				w.fail = moment
				local ok, reason =
					owner.act("stock", { itemKey = "item:u1", quantity = 1, unitPrice = 9 })
				expect(ok).to.equal(false)
				expect(reason).to.equal("pending")
				expect(owner.data.items.u1).to.equal(nil)
				-- Le serveur s'arrête : le profil relu est le dernier sauvegardé.
				owner.data = copy(owner.saved)
				w.fail = nil
				Boutique.send(owner.port, owner.id, BOOKS)
				expect(#w.docs[TOWN].stalls[STALL].listings).to.equal(1)
				expect(owner.data.items.u1).to.equal(nil)
				expect(#Boutique.pending(owner.data)).to.equal(0)
			end)
		end

		it("le profil garde ses étals au passage du schéma et de la réparation", function()
			local w = world()
			local owner = shop(w)
			owner.act("close")
			expect(schema.validate(owner.data)).to.equal(true)
			local repaired = DataHealth.repair(owner.data, PlayerDefaults)
			expect(repaired.boutiques.seq).to.equal(owner.data.boutiques.seq)
		end)
	end)

	describe("conservation (simulation aléatoire)", function()
		-- Tout ce qui existe : bourses, sacs, dépôts, engagements pas encore appliqués, document, loyers et taxes.
		local function census(w, players)
			local ecus, goods = 0, {}
			local function add(bundle)
				ecus += bundle.ecus or 0
				for key, n in bundle.goods or {} do
					goods[key] = (goods[key] or 0) + n
				end
			end
			for _, p in players do
				ecus += p.data.ecus
				add({
					goods = p.data.materials
						and { ["material:fer_brut"] = p.data.materials.fer_brut },
				})
				for id in p.data.items do
					add({ goods = { ["item:" .. id] = 1 } })
				end
				local state = Boutique.state(p.data)
				for _, held in state.depot do
					add(held)
				end
				for _, op in state.ops do
					local doc = w.docs[op.town]
					local entry = doc and doc.ops[op.id]
					if entry == nil then
						add(op.escrow)
					else
						add(entry.out.back)
						add(entry.out.claim)
					end
				end
			end
			for _, doc in w.docs do
				ecus += doc.sunk
				for _, claim in doc.claims do
					add(claim)
				end
				for _, stall in doc.stalls do
					for _, lot in stall.listings do
						add({ goods = { [lot.itemKey] = lot.quantity } })
					end
				end
			end
			return ecus, goods
		end

		it("argent et objets constants avec pannes, arrêts et loyers impayés", function()
			local random = 12345
			local function roll(n)
				random = (random * 1103515245 + 12345) % 2147483648
				return (random // 65536) % n + 1
			end
			local w = world()
			local players = {}
			for i = 1, 4 do
				local p = player(w, tostring(i), 20000)
				p.data.materials.fer_brut = 30
				for j = 1, 3 do
					p.data.items["u" .. i .. "_" .. j] = sword()
				end
				p.saved = copy(p.data)
				players[i] = p
			end
			local ecus0, goods0 = census(w, players)
			local done = {}
			local towns = { TOWN, "aureval" }
			for step = 1, 2500 do
				local p = players[roll(#players)]
				local town = towns[roll(2)]
				local id = "e" .. roll(3)
				local doc = w.docs[town]
				local stall = doc and doc.stalls[id]
				-- Sur la moitié des pas, le joueur vise l'étal qu'il tient déjà.
				if doc and roll(2) == 1 then
					for other, s in doc.stalls do
						if s.owner == p.id then
							id, stall = other, s
						end
					end
				end
				local lot = stall and #stall.listings > 0 and stall.listings[roll(#stall.listings)]
				local keys = {}
				for key in p.data.items do
					table.insert(keys, "item:" .. key)
				end
				table.sort(keys)
				table.insert(keys, "material:fer_brut")
				local kinds = {
					"rent",
					"pay",
					"stock",
					"stock",
					"stock",
					"unstock",
					"buy",
					"buy",
					"buy",
					"close",
					"sweep",
				}
				local kind = kinds[roll(#kinds)]
				local key = keys[roll(#keys)]
				w.fail = ({ "before", "after" })[roll(10)]
				p.flushes = roll(12) ~= 1
				local ok = p.act(kind, {
					town = town,
					stall = id,
					name = "Étal " .. step,
					listing = lot and lot.id or "l0",
					itemKey = key,
					quantity = if kind == "buy" and lot
						then roll(lot.quantity)
						elseif key == "material:fer_brut" then roll(5)
						else 1,
					unitPrice = if kind == "buy" and lot then lot.unitPrice else roll(300),
				})
				if ok then
					done[kind] = (done[kind] or 0) + 1
				end
				w.fail, p.flushes = nil, true
				if roll(15) == 1 then
					p.data = copy(p.saved) -- arrêt brutal du serveur
				end
				local depotState = Boutique.state(p.data).depot[town]
				if depotState and roll(4) == 1 then
					local first = next(depotState.goods)
					if first then
						Boutique.withdraw(p.data, town, first, 1, 1, BOOKS)
						p.saved = copy(p.data)
					end
				end
				if roll(40) == 1 then
					w.now += roll(5) * 86400
				end
				local ecus, goods = census(w, players)
				assert(ecus == ecus0, "écus au pas " .. step .. " : " .. ecus - ecus0)
				for k, n in goods0 do
					assert(goods[k] == n, "objet " .. k .. " au pas " .. step)
				end
				for k in goods do
					assert(goods0[k], "objet apparu au pas " .. step)
				end
			end
			-- La simulation a bien exercé les ventes.
			for _, kind in { "rent", "pay", "stock", "unstock", "buy", "close" } do
				assert((done[kind] or 0) > 5, "trop peu de " .. kind .. " : " .. (done[kind] or 0))
			end
		end)
	end)
end
