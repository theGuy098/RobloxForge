--!nocheck
-- Hôtel des ventes (drapeau `encheres`) : logique (séquestre, mise, fin, remboursements, rejeux) puis service avec un
-- DataStore partagé, deux serveurs et des coupures. Rien ne se perd ni ne se crée.
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)

return function()
	local Encheres = Loader.load("logic", "Encheres")
	local Courrier = Loader.load("logic", "Courrier")
	local DataHealth = Loader.load("logic", "DataHealth")
	local DataSchema = Loader.load("logic", "DataSchema")
	local PlayerDefaults = Loader.load("data", "PlayerDefaults")
	local schema = DataSchema.new(PlayerDefaults)
	local R = Encheres.rules
	local CAP = DataSchema.LIMITS.counter

	local T0 = 1800000000
	local FREE = {
		ecus = 0,
		quantity = function()
			return 0
		end,
	}
	local IRON = "material:lingot_fer"

	local function copy(value)
		if type(value) ~= "table" then
			return value
		end
		local out = {}
		for k, v in value do
			out[k] = copy(v)
		end
		return out
	end

	local function profile(ecus, iron)
		local data = schema.default(T0)
		data.ecus = ecus
		data.materials = { lingot_fer = iron }
		return data
	end

	local function sword()
		return { defId = "epees_001", itemLevel = 10, rarity = "rare", power = 10, damaged = false }
	end

	-- Écus et fer partout : profils (sac, boîte d'envoi exceptée car réglée), dépôts, document, plus ce qui est retiré.
	local function total(doc, profiles)
		local ecus, iron = doc.burned, 0
		for _, lot in doc.lots do
			ecus += lot.bid
			iron += if lot.itemKey == IRON then lot.quantity else 0
		end
		for _, claim in doc.claims do
			ecus += claim.ecus
			iron += claim.goods[IRON] or 0
		end
		for _, data in profiles do
			ecus += data.ecus
			iron += data.materials.lingot_fer or 0
			local state = data.encheres
			for _, held in state and state.depot or {} do
				ecus += held.ecus
				iron += held.goods[IRON] or 0
			end
		end
		return ecus, iron
	end

	local function play(box, data, player, request, now)
		local op, reason = Encheres.begin(data, player, request, FREE, now or T0)
		if op == nil then
			return { ok = false, reason = reason }
		end
		local doc, outcome = Encheres.apply(box.doc, op, now or T0)
		box.doc = doc
		assert(Encheres.settle(data, op.id, outcome, 8), "réglée deux fois")
		return outcome, op
	end

	local function sell(quantity, price, duration, key)
		return {
			kind = "sell",
			town = "v",
			itemKey = key or IRON,
			quantity = quantity,
			price = price,
			duration = duration or 1,
		}
	end

	local function bid(id, amount)
		return { kind = "bid", town = "v", lotId = id, price = amount }
	end

	local function collect()
		return { kind = "collect", town = "v" }
	end

	describe("enchères : la logique", function()
		it(
			"le lot est séquestré, le dépassé est remboursé, la fin paie le vendeur et livre le gagnant",
			function()
				local box = {}
				local seller, a, b = profile(100, 20), profile(500, 0), profile(500, 0)
				local outcome, op = play(box, seller, "1", sell(20, 100))
				expect(outcome.ok).to.equal(true)
				expect(seller.materials.lingot_fer).to.equal(nil)
				expect(seller.ecus).to.equal(100 - Encheres.listingFee(100))
				expect(play(box, a, "2", bid(op.id, 99)).reason).to.equal("outbid")
				expect(a.ecus).to.equal(500)
				expect(play(box, a, "2", bid(op.id, 100)).ok).to.equal(true)
				expect(play(box, b, "3", bid(op.id, 104)).reason).to.equal("outbid")
				expect(play(box, b, "3", bid(op.id, 105)).ok).to.equal(true)
				expect(box.doc.claims["2"].ecus).to.equal(100)
				expect(
					play(box, seller, "1", { kind = "cancel", town = "v", lotId = op.id }).reason
				).to.equal("has_bid")
				local later = T0 + R.durations[1] + 1
				play(box, a, "2", collect(), later)
				expect(a.ecus).to.equal(500)
				play(box, b, "3", collect(), later)
				play(box, seller, "1", collect(), later)
				expect(b.encheres.depot.v.goods[IRON]).to.equal(20)
				expect(b.ecus).to.equal(395)
				expect(seller.ecus).to.equal(
					100 - Encheres.listingFee(100) + 105 - Encheres.saleTax(105)
				)
				local ecus, iron = total(box.doc, { seller, a, b })
				expect(ecus).to.equal(1100)
				expect(iron).to.equal(20)
			end
		)

		it("refus : son lot, gratuit, objet porté, lot fini ; rien ne bouge", function()
			local box = {}
			local seller = profile(100, 5)
			seller.items = { s = sword() }
			seller.equippedWeaponId = "s"
			expect(play(box, seller, "1", sell(1, 10, 1, "item:s")).reason).to.equal("equipped")
			expect(play(box, seller, "1", sell(6, 10)).reason).to.equal("missing_goods")
			expect(play(box, seller, "1", sell(1, 0)).reason).to.equal("invalid_price")
			expect(seller.ecus).to.equal(100)
			local _, op = play(box, seller, "1", sell(5, 10))
			expect(play(box, seller, "1", bid(op.id, 10)).reason).to.equal("own_lot")
			local late = profile(50, 0)
			local reply = play(box, late, "2", bid(op.id, 10), T0 + R.durations[1] + 1)
			expect(reply.reason).to.equal("gone")
			expect(late.ecus).to.equal(50)
			-- Sans mise, le lot revient au vendeur, les frais non.
			play(box, seller, "1", collect(), T0 + R.durations[1] + 2)
			expect(seller.encheres.depot.v.goods[IRON]).to.equal(5)
		end)

		it("une mise de dernière minute repousse la fin", function()
			local box = {}
			local seller, a = profile(100, 5), profile(100, 0)
			local _, op = play(box, seller, "1", sell(5, 10))
			local now = T0 + R.durations[1] - 10
			play(box, a, "2", bid(op.id, 10), now)
			expect(box.doc.lots[op.id].expiresAt).to.equal(now + R.lastMinutes)
		end)

		it("la même opération rejouée ne paie, ne livre et ne rembourse qu'une fois", function()
			local box = {}
			local seller, a, b = profile(100, 5), profile(100, 0), profile(100, 0)
			local _, op = play(box, seller, "1", sell(5, 10))
			play(box, a, "2", bid(op.id, 10))
			local second = Encheres.begin(b, "3", bid(op.id, 20), FREE, T0)
			local doc1, out1 = Encheres.apply(box.doc, second, T0)
			local doc2, out2 = Encheres.apply(doc1, second, T0)
			expect(out2.ok).to.equal(out1.ok)
			expect(doc2.claims["2"].ecus).to.equal(10)
			expect(doc2.lots[op.id].bid).to.equal(20)
			expect(Encheres.settle(b, second.id, out1, 8)).to.equal(true)
			expect(Encheres.settle(b, second.id, out2, 8)).to.equal(false)
			expect(b.ecus).to.equal(80)
			-- La clôture ne se rejoue pas non plus.
			box.doc = doc2
			local later = T0 + R.durations[1] + 1
			play(box, seller, "1", collect(), later)
			local paid = seller.ecus
			play(box, seller, "1", collect(), later)
			expect(seller.ecus).to.equal(paid)
		end)

		it(
			"bourse pleine et sac : le surplus reste au dépôt, le profil reste valide et intact",
			function()
				local box = {}
				local seller, a = profile(100, 5), profile(1000, 0)
				local _, op = play(box, seller, "1", sell(5, 500))
				play(box, a, "2", bid(op.id, 500))
				seller.ecus = CAP - 10
				play(box, seller, "1", collect(), T0 + R.durations[1] + 1)
				expect(seller.ecus).to.equal(CAP)
				expect(seller.encheres.depot.v.ecus).to.equal(500 - Encheres.saleTax(500) - 10)
				expect(schema.validate(seller)).to.equal(true)
				local pendingOp = Encheres.begin(a, "2", bid("x:1", 5), FREE, T0)
				expect(pendingOp).to.be.ok()
				local repaired, repairs =
					DataHealth.repair(schema.migrate(copy(a), T0), PlayerDefaults)
				expect(#repairs).to.equal(0)
				expect(repaired.encheres.ops[pendingOp.id].escrow.ecus).to.equal(5)
				expect(schema.validate(repaired)).to.equal(true)
			end
		)

		it(
			"courrier : vendeur et gagnant prévenus, une seule fois ; annulation et invendu se taisent",
			function()
				local box = {}
				local seller, a = profile(100, 10), profile(100, 0)
				local _, op = play(box, seller, "1", sell(5, 10))
				local _, unsold = play(box, seller, "1", sell(5, 10))
				play(box, a, "2", bid(op.id, 20))
				local before = box.doc
				play(box, seller, "1", collect(), T0 + R.durations[1] + 1)
				local notes = Courrier.encheresFinies(before, box.doc, "v")
				expect(#notes).to.equal(2)
				expect(notes[1].pour).to.equal("1")
				expect(notes[1].ligne.ecus).to.equal(20 - Encheres.saleTax(20))
				expect(notes[2].pour).to.equal("2")
				expect(box.doc.lots[unsold.id]).to.equal(nil)
				expect(#Courrier.encheresFinies(box.doc, box.doc, "v")).to.equal(0)
			end
		)

		it("simulation avec coupures : écus et fer conservés", function()
			local seed = 7
			local function random(n)
				seed = (seed * 48271) % 2147483647
				return seed % n + 1
			end
			local box = { doc = Encheres.open(nil) }
			local players = {}
			for i = 1, 4 do
				players[i] = profile(10000, 100)
			end
			local now = T0
			for _ = 1, 600 do
				now += random(3000)
				local who = random(4)
				local data = players[who]
				local ids = {}
				for id in box.doc.lots do
					table.insert(ids, id)
				end
				table.sort(ids)
				local id = ids[random(math.max(1, #ids))] or "0:0"
				local lot = box.doc.lots[id]
				local requests = {
					sell(random(10), random(50), random(3)),
					bid(id, if lot then Encheres.minimum(lot) + random(5) - 1 else 5),
					{ kind = "cancel", town = "v", lotId = id },
					collect(),
				}
				local op = Encheres.begin(data, tostring(who), requests[random(4)], FREE, now)
				if op ~= nil then
					local cut = random(5)
					if cut == 1 then
						Encheres.undo(data, op.id, 8) -- jamais partie
					elseif cut ~= 2 then -- 2 : le serveur tombe avant l'écriture, l'opération reste au profil
						box.doc = Encheres.apply(box.doc, op, now)
						if cut ~= 3 then -- 3 : le serveur tombe après l'écriture, avant de régler
							local doc, outcome = Encheres.apply(box.doc, op, now)
							box.doc = doc
							Encheres.settle(data, op.id, outcome, 8)
						end
					end
				end
				-- Reprise : les opérations en route repartent telles quelles.
				if random(3) == 1 then
					for _, waiting in Encheres.pending(data) do
						local doc, outcome = Encheres.apply(box.doc, waiting, now)
						box.doc = doc
						Encheres.settle(data, waiting.id, outcome, 8)
					end
				end
			end
			for _, data in players do
				for _, waiting in Encheres.pending(data) do
					local doc, outcome = Encheres.apply(box.doc, waiting, now)
					box.doc = doc
					Encheres.settle(data, waiting.id, outcome, 8)
				end
			end
			local ecus, iron = total(box.doc, players)
			expect(ecus).to.equal(40000)
			expect(iron).to.equal(400)
		end)
	end)

	describe("enchères : le service, deux serveurs et des pannes", function()
		local Faux = (require :: any)("./support/FauxServeur")
		local CoffresData = Loader.load("data", "CoffresData")
		local ServerConfig = Loader.load("data", "ServerConfig")
		local town = CoffresData.towns[1]
		local function magasin()
			local values = {}
			local m = { values = values, panne = nil, conflit = false }
			local store = {
				UpdateAsync = function(_, key, transform)
					if m.panne == "avant" then
						error("DataStore indisponible")
					end
					if m.conflit then
						-- Un autre serveur a écrit entre la lecture et l'écriture : Roblox rappelle la fonction.
						transform(copy(values[key]))
					end
					values[key] = copy(transform(copy(values[key])))
					if m.panne == "apres" then
						error("réponse perdue")
					end
					return copy(values[key])
				end,
				GetAsync = function(_, key)
					if m.panne then
						error("DataStore indisponible")
					end
					return copy(values[key])
				end,
			}
			m.service = {
				GetDataStore = function()
					return store
				end,
			}
			return m
		end

		local function serveur(shared, courrier)
			local sauvegarde = {}
			local monde = Faux.monde({
				services = {
					DataStoreService = shared.service,
					RunService = {
						Heartbeat = { Connect = function() end, Fire = function() end },
						IsStudio = function()
							return false
						end,
					},
				},
				doubles = {
					ClassService = { pushInitial = function() end },
					ServicesVilleService = { poser = function() end },
				},
			})
			local before, mail = ServerConfig.features.encheres, ServerConfig.features.courrier
			ServerConfig.features.courrier = courrier == true
			ServerConfig.features.encheres = true
			local service = monde.service("EnchereService")
			service.start()
			ServerConfig.features.encheres, ServerConfig.features.courrier = before, mail
			local DataService = monde.service("../persistence/DataService")
			return monde, sauvegarde, DataService
		end

		local function joueur(monde, id, data)
			local player = monde.joueur(id, data, town.x, 0, town.z)
			monde.avance(1)
			return player
		end

		local function vendre(monde, player, quantity, price)
			return monde.appelle(player, "EnchereVendre", town.id, IRON, quantity, price, 1)
		end

		it(
			"vendre, miser d'un autre serveur, vendeur et gagnant absents, tout arrive au retour",
			function()
				local shared = magasin()
				shared.conflit = true
				local a, b = serveur(shared, true), serveur(shared, true)
				local seller = profile(100, 20)
				local p1 = joueur(a, 1, seller)
				expect(vendre(a, p1, 20, 50).ok).to.equal(true)
				a.quitte(p1)

				local first, second = profile(200, 0), profile(200, 0)
				local p2, p3 = joueur(b, 2, first), joueur(b, 3, second)
				local lot = b.appelle(p2, "EncheresEtat").lots[1]
				expect(b.appelle(p2, "EnchereMiser", town.id, lot.id, 50).ok).to.equal(true)
				expect(b.appelle(p3, "EnchereMiser", town.id, lot.id, 60).ok).to.equal(true)
				-- Le dépassé est remboursé à son prochain passage.
				b.appelle(p2, "EncheresEtat")
				expect(first.ecus).to.equal(200)
				b.quitte(p2)
				b.quitte(p3)

				local c = serveur(shared, true)
				c.unix += R.durations[1] + 600
				local p4 = joueur(c, 1, seller)
				expect(seller.ecus).to.equal(
					100 - Encheres.listingFee(50) + 60 - Encheres.saleTax(60)
				)
				expect(c.dernier(p4, "EnchereNouvelle")).to.be.ok()
				local p5 = joueur(c, 3, second)
				expect(second.encheres.depot[town.id].goods[IRON]).to.equal(20)
				expect(c.appelle(p5, "EnchereRetirer", town.id, IRON, 20).ok).to.equal(true)
				expect(second.materials.lingot_fer).to.equal(20)
				expect(second.ecus).to.equal(140)
				local lines = seller.courrier and seller.courrier.lignes or {}
				expect(#lines).to.equal(1)
				expect(lines[1].lieu).to.equal("encheres")
				expect(#second.courrier.lignes).to.equal(1)
				expect(schema.validate(seller)).to.equal(true)
				expect(schema.validate(second)).to.equal(true)
			end
		)

		for _, panne in { "avant", "apres" } do
			it(
				"panne DataStore " .. panne .. " l'écriture : rien perdu, rien en double",
				function()
					local shared = magasin()
					local a = serveur(shared)
					local data = profile(100, 5)
					local p1 = joueur(a, 1, data)
					shared.panne = panne
					local reply = vendre(a, p1, 5, 100)
					expect(reply.reason).to.equal("pending")
					expect(data.materials.lingot_fer).to.equal(nil)
					shared.panne = nil
					a.avance(130, 1)
					expect(next(data.encheres.ops)).to.equal(nil)
					expect(data.ecus).to.equal(100 - Encheres.listingFee(100))
					local n = 0
					for _, lot in shared.values[town.id].lots do
						n += lot.quantity
					end
					expect(n).to.equal(5)
				end
			)
		end

		it(
			"serveur coupé après la mise, avant de régler : le profil repris ailleurs ne paie qu'une fois",
			function()
				local shared = magasin()
				local a = serveur(shared)
				local p1 = joueur(a, 1, profile(100, 5))
				vendre(a, p1, 5, 10)
				local bidder = profile(100, 0)
				local p2 = joueur(a, 2, bidder)
				local lot = a.appelle(p2, "EncheresEtat").lots[1]
				shared.panne = "apres"
				expect(a.appelle(p2, "EnchereMiser", town.id, lot.id, 30).reason).to.equal(
					"pending"
				)
				local saved = copy(bidder)
				shared.panne = nil
				local b = serveur(shared)
				joueur(b, 2, saved)
				expect(next(saved.encheres.ops)).to.equal(nil)
				expect(saved.ecus).to.equal(70)
				local doc = shared.values[town.id]
				expect(doc.lots[lot.id].bid).to.equal(30)
				expect(next(doc.claims)).to.equal(nil)
			end
		)

		it(
			"sauvegarde non confirmée, mauvaise ville, double appui : rien ne part à tort",
			function()
				local shared = magasin()
				local a, _, DataService = serveur(shared)
				local data = profile(100, 5)
				local p1 = joueur(a, 1, data)
				expect(a.appelle(p1, "EnchereVendre", "ailleurs", IRON, 1, 1, 1).reason).to.equal(
					"not_here"
				)
				DataService.flush = function()
					return false
				end
				expect(vendre(a, p1, 5, 10).reason).to.equal("save_failed")
				expect(data.ecus).to.equal(100)
				expect(data.materials.lingot_fer).to.equal(5)
				expect(shared.values[town.id]).to.equal(nil)
			end
		)

		it("drapeau éteint : aucun remote, aucun champ", function()
			local shared = magasin()
			local monde = Faux.monde({
				services = { DataStoreService = shared.service },
				doubles = {
					ClassService = { pushInitial = function() end },
					ServicesVilleService = { poser = function() end },
				},
			})
			monde.service("EnchereService").start()
			local data = profile(10, 1)
			local player = monde.joueur(1, data, town.x, 0, town.z)
			expect(pcall(monde.appelle, player, "EncheresEtat")).to.equal(false)
			expect(data.encheres).to.equal(nil)
		end)
	end)
end
