--!nocheck
-- Contrats entre joueurs : logique pure (argent bloqué, une seule paie, expiration, annulation, deux serveurs,
-- pannes) et conservation des écus et des objets par une simulation aléatoire avec coupures.
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)

return function()
	local Contrat = Loader.load("logic", "ContratJoueur")
	local DataSchema = Loader.load("logic", "DataSchema")
	local PlayerDefaults = Loader.load("data", "PlayerDefaults")
	local schema = DataSchema.new(PlayerDefaults)
	local R = Contrat.rules

	local T0 = 1800000000
	local FREE = {
		ecus = 0,
		quantity = function()
			return 0
		end,
	}
	local IRON = { kind = "material", id = "lingot_fer" }
	local SWORD = { kind = "item", id = "epees", minRarity = "rare", minLevel = 5, forged = true }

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

	local function sword(changes)
		local item = {
			defId = "epe_01",
			itemLevel = 10,
			rarity = "rare",
			power = 10,
			damaged = false,
			smithName = "Forgeron",
		}
		for k, v in changes or {} do
			item[k] = v
		end
		return item
	end

	-- Une opération de bout en bout, sans panne.
	local function play(docs, data, player, request, now, frozen)
		local op, reason = Contrat.begin(data, player, request, frozen or FREE, now or T0)
		if op == nil then
			return { ok = false, reason = reason }
		end
		local doc, outcome = Contrat.apply(docs[op.town], op, now or T0)
		docs[op.town] = doc
		assert(Contrat.settle(data, op.id, outcome, 8), "réglée deux fois")
		return outcome, op
	end

	local function order(quantity, price, want, duration)
		return {
			kind = "create",
			town = "v",
			want = want or IRON,
			quantity = quantity,
			unitPrice = price,
			duration = duration or 1,
		}
	end
	local function deliver(contractId, quantity, want, itemId)
		return {
			kind = "fill",
			town = "v",
			contractId = contractId,
			quantity = quantity,
			want = want or IRON,
			itemId = itemId,
		}
	end
	local function collect(town)
		return { kind = "collect", town = town or "v" }
	end

	describe("contrats : commande et argent bloqué", function()
		it("l'argent sort du sac à la commande", function()
			local docs, a = {}, profile(1000, 0)
			local out, op = play(docs, a, "1", order(200, 3))
			expect(out.ok).to.equal(true)
			expect(a.ecus).to.equal(400)
			expect(docs.v.contracts[op.id].remaining).to.equal(200)
			expect(schema.validate(a)).to.equal(true)
		end)
		it("refuse sans rien changer", function()
			local a = profile(100, 0)
			local function refused(request, reason, frozen)
				local op, why = Contrat.begin(a, "1", request, frozen or FREE, T0)
				expect(op).to.equal(nil)
				expect(why).to.equal(reason)
				expect(a.ecus).to.equal(100)
			end
			refused(order(200, 3), "not_enough_ecus")
			refused(order(0, 3), "invalid_quantity")
			refused(order(2.5, 3), "invalid_quantity")
			refused(order(1, -3), "invalid_price")
			refused(order(999, 100000), "order_too_large")
			refused(order(1, 3, IRON, 9), "invalid_duration")
			refused(order(2, 3, SWORD), "invalid_quantity")
			refused(order(10, 5), "in_trade", {
				ecus = 60,
				quantity = function()
					return 0
				end,
			})
		end)
		it("limite les contrats ouverts et rend l'argent du refusé", function()
			local docs, a = {}, profile(1000, 0)
			for _ = 1, R.maxPerPlayer do
				expect(play(docs, a, "1", order(1, 10)).ok).to.equal(true)
			end
			local out = play(docs, a, "1", order(1, 10))
			expect(out.reason).to.equal("too_many")
			expect(a.ecus).to.equal(1000 - 10 * R.maxPerPlayer)
		end)
	end)

	describe("contrats : livraison", function()
		it("paie le porteur une fois, même auteur absent", function()
			local docs, a, b = {}, profile(1000, 0), profile(0, 50)
			local _, made = play(docs, a, "1", order(10, 10))
			local op = assert(Contrat.begin(b, "2", deliver(made.id, 10), FREE, T0))
			local doc, outcome = Contrat.apply(docs.v, op, T0)
			-- La même écriture renvoyée (réponse perdue) rend le même résultat sans repayer.
			local again, second = Contrat.apply(doc, op, T0 + 5)
			expect(second.claim.ecus).to.equal(outcome.claim.ecus)
			expect(again.burned).to.equal(doc.burned)
			expect(Contrat.settle(b, op.id, second, 8)).to.equal(true)
			expect(Contrat.settle(b, op.id, outcome, 8)).to.equal(false)
			expect(b.ecus).to.equal(88)
			expect(again.burned).to.equal(12)
			expect(b.materials.lingot_fer).to.equal(40)
			docs.v = again
			expect(next(docs.v.contracts)).to.equal(nil)
			-- L'auteur revient plus tard.
			expect(Contrat.owes(docs.v, "1", T0 + 999999)).to.equal(true)
			play(docs, a, "1", collect(), T0 + 999999)
			expect(Contrat.owes(docs.v, "1", T0 + 999999)).to.equal(false)
			expect(a.contratsJoueurs.depot.v.goods["material:lingot_fer"]).to.equal(10)
			expect(Contrat.withdraw(a, "v", "material:lingot_fer", 10, 4, 8)).to.equal(false)
			expect(Contrat.withdraw(a, "v", "material:lingot_fer", 10, 10, 8)).to.equal(true)
			expect(a.materials.lingot_fer).to.equal(10)
			expect(a.contratsJoueurs.depot.v).to.equal(nil)
			expect(a.ecus).to.equal(900)
		end)
		it("deux serveurs : le second ne prend que le reste, puis plus rien", function()
			local docs, a = {}, profile(1000, 0)
			local b, c, d = profile(0, 8), profile(0, 8), profile(0, 8)
			local _, made = play(docs, a, "1", order(10, 10))
			-- Les trois engagent avant qu'aucune écriture ne passe.
			local ops = {}
			for i, data in { b, c, d } do
				ops[i] = assert(Contrat.begin(data, tostring(i + 1), deliver(made.id, 8), FREE, T0))
			end
			local out = {}
			for i, data in { b, c, d } do
				docs.v, out[i] = Contrat.apply(docs.v, ops[i], T0)
				Contrat.settle(data, ops[i].id, out[i], 8)
			end
			expect(out[1].filled).to.equal(8)
			expect(out[2].filled).to.equal(2)
			expect(c.materials.lingot_fer).to.equal(6)
			expect(out[3].reason).to.equal("gone")
			expect(d.materials.lingot_fer).to.equal(8)
			expect(d.ecus).to.equal(0)
			expect(docs.v.claims["1"].goods["material:lingot_fer"]).to.equal(10)
		end)
		it("refuse son propre contrat et la mauvaise marchandise", function()
			local docs, a, b = {}, profile(100, 20), profile(0, 0)
			local _, made = play(docs, a, "1", order(10, 10))
			expect(play(docs, a, "1", deliver(made.id, 5)).reason).to.equal("own_contract")
			expect(a.materials.lingot_fer).to.equal(20)
			b.materials.planche_cendre = 5
			local out = play(
				docs,
				b,
				"2",
				deliver(made.id, 5, { kind = "material", id = "planche_cendre" })
			)
			expect(out.reason).to.equal("wrong_item")
			expect(b.materials.planche_cendre).to.equal(5)
		end)
		it("objet : équipé, d'histoire, proposé ou non conforme refusé", function()
			local docs, a, b = {}, profile(100, 0), profile(0, 0)
			local _, made = play(docs, a, "1", order(1, 100, SWORD))
			local function refused(item, reason, setup, frozen)
				b.items = { x = item }
				b.equippedWeaponId = nil
				if setup then
					setup()
				end
				local out = play(docs, b, "2", deliver(made.id, 1, SWORD, "x"), T0, frozen)
				expect(out.reason).to.equal(reason)
				expect(b.items.x).to.equal(item)
				expect(b.ecus).to.equal(0)
			end
			refused(sword(), "equipped", function()
				b.equippedWeaponId = "x"
			end)
			refused(sword(), "equipped", function()
				b.equipment = { plastron = "x" }
			end)
			b.equipment = {}
			refused(sword({ storyItem = true }), "story_item")
			refused(sword(), "in_trade", nil, {
				ecus = 0,
				quantity = function(key)
					return if key == "item:x" then 1 else 0
				end,
			})
			refused(sword({ rarity = "commun" }), "wrong_item")
			refused(sword({ itemLevel = 4 }), "wrong_item")
			refused(sword({ defId = "hac_01" }), "wrong_item")
			refused(sword({ damaged = true }), "wrong_item")
			refused(sword({ durability = 40 }), "wrong_item")
			local unsigned = sword()
			unsigned.smithName = nil
			refused(unsigned, "wrong_item")
			b.items = { x = sword() }
			expect(play(docs, b, "2", deliver(made.id, 1, SWORD, "x")).ok).to.equal(true)
			expect(b.items.x).to.equal(nil)
			play(docs, a, "1", collect())
			expect(Contrat.withdraw(a, "v", "item:x", 1, 1, 8)).to.equal(true)
			expect(a.items.x.smithName).to.equal("Forgeron")
		end)
		it("la commande ment sur le modèle : le document revérifie la fiche", function()
			local docs, a, b = {}, profile(100, 0), profile(0, 0)
			local _, made = play(docs, a, "1", order(1, 100, SWORD))
			b.items = { y = sword({ defId = "hac_01" }) }
			local out =
				play(docs, b, "2", deliver(made.id, 1, { kind = "item", id = "haches" }, "y"))
			expect(out.reason).to.equal("wrong_item")
			expect(b.items.y.defId).to.equal("hac_01")
		end)
	end)

	describe("contrats : annulation, expiration, vieilles opérations", function()
		it("annuler rend le reste, à l'auteur seulement, une fois", function()
			local docs, a, b = {}, profile(100, 0), profile(0, 4)
			local _, made = play(docs, a, "1", order(10, 10))
			play(docs, b, "2", deliver(made.id, 4))
			local cancel = { kind = "cancel", town = "v", contractId = made.id }
			expect(play(docs, b, "2", cancel).reason).to.equal("not_owner")
			expect(play(docs, a, "1", cancel).ok).to.equal(true)
			expect(a.ecus).to.equal(60)
			expect(a.contratsJoueurs.depot.v.goods["material:lingot_fer"]).to.equal(4)
			expect(play(docs, a, "1", cancel).reason).to.equal("gone")
			expect(a.ecus).to.equal(60)
		end)
		it("à l'échéance l'argent revient, la livraison en retard aussi", function()
			local docs, a, b = {}, profile(100, 0), profile(0, 10)
			local _, made = play(docs, a, "1", order(10, 10))
			local late = T0 + R.durations[1]
			expect(Contrat.owes(docs.v, "1", late)).to.equal(true)
			expect(#Contrat.list(docs.v, late)).to.equal(0)
			local out = play(docs, b, "2", deliver(made.id, 10), late)
			expect(out.reason).to.equal("gone")
			expect(b.materials.lingot_fer).to.equal(10)
			play(docs, a, "1", collect(), late)
			play(docs, a, "1", collect(), late)
			expect(a.ecus).to.equal(100)
		end)
		it("une opération confirmée ou trop vieille ne se rejoue pas", function()
			local a = profile(100, 0)
			local op = assert(Contrat.begin(a, "1", order(1, 10), FREE, T0))
			local doc = Contrat.apply(nil, op, T0)
			doc = Contrat.confirm(doc, "1", 2, T0 + 1)
			local _, again = Contrat.apply(doc, op, T0 + 2)
			expect(again.reason).to.equal("already_done")
			expect(again.back.ecus).to.equal(0)
			local _, stale = Contrat.apply(nil, op, T0 + R.orphanSeconds + 1)
			expect(stale.reason).to.equal("stale")
			expect(stale.back.ecus).to.equal(0)
		end)
		it("un dépôt trop plein bloque les nouvelles commandes", function()
			local a = profile(100, 0)
			local held = Contrat.state(a).depot
			held.v = Contrat.bundle()
			for i = 1, R.maxDepot do
				held.v.goods["item:o" .. i] = 1
			end
			local _, why = Contrat.begin(a, "1", order(1, 10), FREE, T0)
			expect(why).to.equal("depot_full")
			expect(a.ecus).to.equal(100)
		end)
		it("la réparation du profil garde la boîte d'envoi et le dépôt", function()
			local a = profile(100, 0)
			assert(Contrat.begin(a, "1", order(1, 10), FREE, T0))
			Contrat.state(a).depot.v =
				{ ecus = 5, goods = { ["material:lingot_fer"] = 2 }, details = {} }
			local repaired = Loader.load("logic", "DataHealth").repair(a, PlayerDefaults)
			expect(schema.validate(repaired)).to.equal(true)
			expect(repaired.contratsJoueurs.ops["1:1"].escrow.ecus).to.equal(10)
			expect(repaired.contratsJoueurs.depot.v.ecus).to.equal(5)
		end)
		it("une opération jamais partie se défait en entier", function()
			local a = profile(100, 0)
			local op = assert(Contrat.begin(a, "1", order(1, 10), FREE, T0))
			Contrat.undo(a, op.id, 8)
			Contrat.undo(a, op.id, 8)
			expect(a.ecus).to.equal(100)
			expect(next(a.contratsJoueurs.ops)).to.equal(nil)
		end)
	end)

	describe("contrats : conservation, au hasard, avec pannes et coupures", function()
		local function run(seed)
			local state = seed
			local function random(n)
				state = (state * 48271) % 2147483647
				return state % n + 1
			end
			local towns = { "v", "w" }
			local docs, live, saved = {}, {}, {}
			local now = T0
			local nextItem = 0
			for i = 1, 4 do
				local data = profile(3000, 60)
				for _ = 1, 3 do
					nextItem += 1
					data.items["o" .. nextItem] = sword()
				end
				live[i] = data
				saved[i] = copy(data)
			end
			local totalEcus, totalIron, totalItems = 4 * 3000, 4 * 60, nextItem

			local function check(profiles, step)
				local ecus, iron, items = 0, 0, 0
				local function bundle(b)
					ecus += b.ecus
					for key, n in b.goods do
						if key == "material:lingot_fer" then
							iron += n
						else
							items += n
						end
					end
				end
				for i, data in profiles do
					ecus += data.ecus
					iron += data.materials.lingot_fer or 0
					for _ in data.items do
						items += 1
					end
					local mine = data.contratsJoueurs
					if mine then
						for _, held in mine.depot do
							bundle(held)
						end
						for id, op in mine.ops do
							local entry = docs[op.town] and docs[op.town].ops[id]
							if entry == nil then
								bundle(op.escrow)
							else
								assert(entry.out, "opération confirmée encore en boîte " .. step)
								bundle(entry.out.back)
								bundle(entry.out.claim)
							end
						end
					end
					assert(data.ecus >= 0, "écus négatifs " .. i)
				end
				for _, doc in docs do
					ecus += doc.burned
					for _, c in doc.contracts do
						ecus += c.remaining * c.unitPrice
					end
					for _, claim in doc.claims do
						bundle(claim)
					end
				end
				if ecus ~= totalEcus or iron ~= totalIron or items ~= totalItems then
					error(
						string.format(
							"graine %d pas %d : écus %d fer %d objets %d",
							seed,
							step,
							ecus,
							iron,
							items
						)
					)
				end
			end

			local function save(i)
				saved[i] = copy(live[i])
			end
			local function confirm(i, town)
				docs[town] = Contrat.confirm(docs[town], tostring(i), Contrat.floor(saved[i]), now)
			end
			local done = { fill = 0, create = 0, cancel = 0, expired = 0 }
			local function send(i, op)
				local fate = random(10)
				if fate == 1 then
					return -- le DataStore refuse : rien d'écrit
				end
				local doc, outcome = Contrat.apply(docs[op.town], op, now)
				docs[op.town] = doc
				if fate == 2 then
					return -- écrit, mais la réponse se perd
				end
				if Contrat.settle(live[i], op.id, outcome, 8) then
					if outcome.ok and done[op.kind] then
						done[op.kind] += 1
					end
					if random(3) > 1 then
						save(i)
						confirm(i, op.town)
					end
				end
			end

			for step = 1, 1500 do
				local i = random(4)
				local data, player = live[i], tostring(i)
				local town = towns[random(2)]
				local action = random(12)
				local request = nil
				local frozen = FREE
				if random(8) == 1 then
					local held = random(500)
					frozen = {
						ecus = held,
						quantity = function()
							return held % 3
						end,
					}
				end
				local open = if docs[town] then Contrat.list(docs[town], now) else {}
				local contract = open[random(math.max(1, #open))]
				if action <= 2 then
					if random(4) == 1 then
						request = order(1, random(200), SWORD, random(3))
					else
						request = order(random(20), random(30), IRON, random(3))
					end
					request.town = town
				elseif action <= 5 and contract then
					local itemId = nil
					if contract.want.kind == "item" then
						local ids = {}
						for id in data.items do
							table.insert(ids, id)
						end
						table.sort(ids)
						itemId = ids[random(math.max(1, #ids))]
					end
					request = deliver(contract.id, random(25), contract.want, itemId)
					request.town = town
					request.vip = random(3) == 1
				elseif action == 6 and contract then
					request = { kind = "cancel", town = town, contractId = contract.id }
				elseif action == 7 then
					request = collect(town)
				elseif action == 8 then
					local op = Contrat.pending(data)[1]
					if op then
						save(i)
						send(i, op)
					end
				elseif action == 9 then
					now += random(20000)
				elseif action == 10 then
					-- Coupure : on repart de la dernière sauvegarde.
					live[i] = copy(saved[i])
				elseif action == 11 then
					local held = data.contratsJoueurs and data.contratsJoueurs.depot[town]
					if held then
						for key, n in held.goods do
							Contrat.withdraw(data, town, key, random(n), random(n), 8)
							break
						end
					end
				else
					save(i)
				end
				if request then
					local op = Contrat.begin(data, player, request, frozen, now)
					if op then
						local fate = random(10)
						if fate == 1 then
							Contrat.undo(data, op.id, 8) -- la sauvegarde a échoué
						else
							save(i)
							if fate > 2 then
								send(i, op)
							end
						end
					end
				end
				check(live, step)
				check(saved, step)
			end
			-- Tout le monde revient longtemps après : plus rien ne reste coincé.
			now += 30 * 86400
			for i = 1, 4 do
				for _, op in Contrat.pending(live[i]) do
					local doc, outcome = Contrat.apply(docs[op.town], op, now)
					docs[op.town] = doc
					Contrat.settle(live[i], op.id, outcome, 8)
				end
				for _, town in towns do
					play(docs, live[i], tostring(i), collect(town), now)
				end
				assert(schema.validate(live[i]), "profil invalide après la partie")
			end
			check(live, 1501)
			for _, town in towns do
				assert(next(docs[town].contracts) == nil, "contrat jamais remboursé")
				assert(next(docs[town].claims) == nil, "livraison jamais retirée")
			end
			return done
		end

		it("écus, fer et objets ne bougent pas d'un point", function()
			local sum = { fill = 0, create = 0, cancel = 0 }
			for seed = 1, 40 do
				local done = run(seed * 977)
				for key in sum do
					sum[key] += done[key]
				end
			end
			expect(sum.create > 500).to.equal(true)
			expect(sum.fill > 300).to.equal(true)
			expect(sum.cancel > 100).to.equal(true)
		end)
	end)

	if game ~= nil then
		return
	end

	describe("contrats : le service, deux serveurs et des pannes", function()
		local Faux = (require :: any)("./support/FauxServeur")
		local CoffresData = Loader.load("data", "CoffresData")
		local ServerConfig = Loader.load("data", "ServerConfig")
		local town = CoffresData.towns[1]

		-- Un DataStore commun aux serveurs ; `panne` : "avant" (rien d'écrit) ou "apres" (écrit, réponse perdue).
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

		local function serveur(shared, flags)
			local sauvegarde = { marche = true }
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
			local before = ServerConfig.features.contratsJoueurs
			ServerConfig.features.contratsJoueurs = flags ~= false
			local service = monde.service("ContratJoueurService")
			service.start()
			ServerConfig.features.contratsJoueurs = before
			local DataService = monde.service("../persistence/DataService")
			return monde, sauvegarde, DataService
		end

		local function joueur(monde, id, data)
			local player = monde.joueur(id, data, town.x, 0, town.z)
			monde.avance(1)
			return player
		end

		local function poster(monde, player, quantity, price)
			return monde.appelle(
				player,
				"ContratPoster",
				town.id,
				"material",
				"lingot_fer",
				quantity,
				price,
				1,
				"",
				0
			)
		end

		it("publier, livrer depuis un autre serveur, toucher au retour", function()
			local shared = magasin()
			shared.conflit = true
			local a, b = serveur(shared), serveur(shared)
			local author = profile(1000, 0)
			local p1 = joueur(a, 1, author)
			expect(poster(a, p1, 20, 5).ok).to.equal(true)
			expect(author.ecus).to.equal(900)
			a.quitte(p1)

			local worker = profile(0, 30)
			local p2 = joueur(b, 2, worker)
			local state = b.appelle(p2, "ContratsJoueursEtat")
			expect(#state.contracts).to.equal(1)
			local contract = state.contracts[1]
			expect(contract.have).to.equal(30)
			local reply = b.appelle(p2, "ContratRemplir", town.id, contract.id, 20, "")
			expect(reply.ok).to.equal(true)
			expect(worker.ecus).to.equal(88)
			expect(worker.materials.lingot_fer).to.equal(10)

			local c = serveur(shared)
			local p3 = joueur(c, 1, author)
			expect(author.contratsJoueurs.depot[town.id].goods["material:lingot_fer"]).to.equal(20)
			expect(c.dernier(p3, "ContratNouvelle")).to.be.ok()
			local took = c.appelle(p3, "ContratRetirer", town.id, "material:lingot_fer", 20)
			expect(took.ok).to.equal(true)
			expect(author.materials.lingot_fer).to.equal(20)
			expect(author.ecus).to.equal(900)
			expect(schema.validate(author)).to.equal(true)
			expect(next(author.contratsJoueurs.ops)).to.equal(nil)
		end)

		it("reprise : les écus du dépôt rentrent jusqu'au plafond, le reste attend", function()
			local cap = DataSchema.LIMITS.counter
			local shared = magasin()
			local a = serveur(shared)
			local data = profile(cap - 50, 0)
			data.contratsJoueurs = {
				seq = 0,
				ops = {},
				towns = {},
				depot = { [town.id] = { ecus = 300, goods = {}, details = {} } },
			}
			local p1 = joueur(a, 1, data)
			expect(data.ecus).to.equal(cap)
			expect(data.contratsJoueurs.depot[town.id].ecus).to.equal(250)
			data.ecus = cap - 1000
			a.appelle(p1, "ContratsJoueursEtat")
			expect(data.ecus).to.equal(cap - 750)
			local depot = data.contratsJoueurs.depot[town.id]
			expect(depot == nil or depot.ecus == 0).to.equal(true)
		end)

		it("deux serveurs livrent la même commande : un seul paie", function()
			local shared = magasin()
			local a, b = serveur(shared), serveur(shared)
			local p1 = joueur(a, 1, profile(100, 0))
			poster(a, p1, 10, 10)
			local d2, d3 = profile(0, 10), profile(0, 10)
			local p2, p3 = joueur(a, 2, d2), joueur(b, 3, d3)
			local id = a.appelle(p2, "ContratsJoueursEtat").contracts[1].id
			-- Le second serveur garde une vue périmée où la commande existe encore.
			b.appelle(p3, "ContratsJoueursEtat")
			expect(a.appelle(p2, "ContratRemplir", town.id, id, 10, "").ok).to.equal(true)
			local late = b.appelle(p3, "ContratRemplir", town.id, id, 10, "")
			expect(late.ok).to.equal(false)
			expect(late.reason).to.equal("gone")
			expect(d2.ecus).to.equal(88)
			expect(d3.ecus).to.equal(0)
			expect(d3.materials.lingot_fer).to.equal(10)
		end)

		for _, panne in { "avant", "apres" } do
			it(
				"panne DataStore " .. panne .. " l'écriture : rien perdu, rien en double",
				function()
					local shared = magasin()
					local a = serveur(shared)
					local data = profile(100, 0)
					local p1 = joueur(a, 1, data)
					shared.panne = panne
					local reply = poster(a, p1, 5, 10)
					expect(reply.ok).to.equal(false)
					expect(reply.reason).to.equal("pending")
					expect(data.ecus).to.equal(50)
					shared.panne = nil
					a.avance(130, 1)
					expect(next(data.contratsJoueurs.ops)).to.equal(nil)
					expect(data.ecus).to.equal(50)
					local doc = shared.values[town.id]
					local n = 0
					for _, contract in doc.contracts do
						n += contract.remaining * contract.unitPrice
					end
					expect(n).to.equal(50)
				end
			)
		end

		it("sauvegarde non confirmée : rien ne part, tout revient", function()
			local shared = magasin()
			local a, _, DataService = serveur(shared)
			local data = profile(100, 0)
			local p1 = joueur(a, 1, data)
			DataService.flush = function()
				return false
			end
			local reply = poster(a, p1, 5, 10)
			expect(reply.reason).to.equal("save_failed")
			expect(data.ecus).to.equal(100)
			expect(shared.values[town.id]).to.equal(nil)
		end)

		it(
			"annulation et expiration remboursent ; la ville et l'objet porté sont vérifiés",
			function()
				local shared = magasin()
				local a = serveur(shared)
				local data = profile(100, 0)
				local p1 = joueur(a, 1, data)
				expect(
					a.appelle(
						p1,
						"ContratPoster",
						"ailleurs",
						"material",
						"lingot_fer",
						1,
						1,
						1,
						"",
						0
					).reason
				).to.equal("not_here")
				poster(a, p1, 5, 10)
				local id = a.appelle(p1, "ContratsJoueursEtat").contracts[1].id
				expect(a.appelle(p1, "ContratRemplir", town.id, id, 1, "").reason).to.equal(
					"own_contract"
				)
				expect(a.appelle(p1, "ContratAnnuler", town.id, id).ok).to.equal(true)
				a.avance(2)
				local held = data.contratsJoueurs.depot[town.id]
				expect(data.ecus).to.equal(100)
				expect(held).to.equal(nil)

				expect(
					a.appelle(p1, "ContratPoster", town.id, "item", "epees", 1, 50, 1, "rare", 5).ok
				).to.equal(true)
				local worker = profile(0, 0)
				worker.items = { x = sword() }
				worker.equippedWeaponId = "x"
				local p2 = joueur(a, 2, worker)
				local order_ = a.appelle(p2, "ContratsJoueursEtat").contracts[1]
				expect(order_.have).to.equal(0)
				expect(a.appelle(p2, "ContratRemplir", town.id, order_.id, 1, "x").reason).to.equal(
					"equipped"
				)
				expect(worker.items.x).to.be.ok()

				a.unix += R.durations[1] + 1
				a.avance(130, 1)
				expect(data.ecus).to.equal(100)
			end
		)

		it("drapeau éteint : aucun remote branché", function()
			local monde = serveur(magasin(), false)
			expect(function()
				monde.appelle(nil, "ContratsJoueursEtat")
			end).to.throw()
		end)
	end)

	-- La vraie page dans le Roblox simulé : aucun chevauchement, cibles de 44 px, textes lisibles.
	describe("contrats : la page sur téléphone", function()
		local Controle = (require :: any)("../tools/interface/controle")
		local Faux = (require :: any)("../tools/interface/faux_roblox")
		local Scenes = (require :: any)("../tools/interface/scenes")
		local scene = { name = "contrats", fenetre = true, page = "contrats_joueurs" }
		local state = {
			inTown = true,
			town = "val_daube",
			ecus = 98765,
			vip = false,
			depot = { { itemKey = "material:lingot_fer", count = 200, room = 200 } },
			contracts = {
				{
					id = "1:1",
					want = { kind = "material", id = "lingot_fer" },
					total = 200,
					remaining = 120,
					unitPrice = 12,
					expiresIn = 172800,
					mine = false,
					have = 35,
					items = {},
				},
				{
					id = "3:1",
					want = {
						kind = "item",
						id = "batons_lumiere",
						minRarity = "legendaire",
						minLevel = 100,
					},
					total = 1,
					remaining = 1,
					unitPrice = 100000,
					expiresIn = 7200,
					mine = false,
					have = 2,
					items = {
						{
							uid = "a",
							detail = { defId = "blu_23", itemLevel = 120, rarity = "legendaire" },
						},
						{
							uid = "b",
							detail = { defId = "blu_24", itemLevel = 130, rarity = "legendaire" },
						},
					},
				},
				{
					id = "2:4",
					want = { kind = "material", id = "planche_cendre@legendaire" },
					total = 999,
					remaining = 999,
					unitPrice = 1000,
					expiresIn = 600000,
					mine = true,
					have = 0,
					items = {},
				},
			},
		}

		local function tour(size, language)
			local world
			for _, ecran in Scenes.ecrans do
				if ecran.name == size then
					world = Scenes.ouvre(ecran, language)
				end
			end
			assert(world, "écran inconnu")
			Scenes.repos(world)
			local textes = world.module("src/shared/data/StringsExtra.lua")
			local mine = world.module("src/shared/data/textes/ContratsJoueurs.lua")
			textes.fr.contratj_titre, textes.en.contratj_titre =
				mine.fr.contratj_titre, mine.en.contratj_titre
			local asked = {}
			world.reponses.ContratsJoueursEtat = state
			world.reponses.ContratPoster = function(...)
				asked = { ... }
				return { ok = true, state = state }
			end
			local page = world.module("src/client/ui/pages/ContratsJoueursPage.lua")
			local T = if language == "fr" then mine.fr else mine.en
			world.fait(function()
				local gui = world.env.Instance.new("ScreenGui")
				gui.Name = "Contrats"
				gui.Parent = world.player:FindFirstChild("PlayerGui")
				world.pages.register(gui, page.id, page.titleKey, page.build)
				page.start()
				world.pages.open(page.id)
			end)
			world.avance(0.8)

			local out = {}
			local function faults(step)
				for _, text in world.errors do
					table.insert(out, step .. " : erreur " .. string.sub(text, 1, 400))
				end
				for _, text in world.avertissements do
					table.insert(out, step .. " : avertissement " .. string.sub(text, 1, 300))
				end
				table.clear(world.errors)
				table.clear(world.avertissements)
				for turn = 0, 30 do
					if turn > 0 and not Controle.defile(world) then
						break
					end
					for _, line in Controle.fautes(world, scene, Faux) do
						table.insert(out, step .. " : " .. line)
					end
					if #out > 8 then
						break
					end
				end
			end
			local function find(test)
				return Scenes.trouve(world, test)
			end
			local function press(node, step)
				assert(node ~= nil, "bouton introuvable : " .. step)
				world.fire(node, "Activated")
				world.avance(0.5)
				faults(step)
			end
			local function button(start)
				return find(function(node)
					return node:IsA("TextButton") and string.find(node.Text, start, 1, true) == 1
				end)
			end
			local function rows()
				local list = {}
				for index = 1, 5 do
					local at = 0
					local node = find(function(found)
						if found.Name == "Row" then
							at += 1
							return at == index
						end
						return false
					end)
					if node then
						table.insert(list, index)
					end
				end
				return list
			end
			local function row(index)
				local at = 0
				return find(function(node)
					if node.Name == "Row" then
						at += 1
						return at == index
					end
					return false
				end)
			end
			local function back()
				local node = find(function(found)
					return found.Name == "Back"
				end)
				if node then
					press(node, "retour")
				end
			end

			faults("liste")
			local seen = #rows()
			for index = 1, seen do
				press(row(index), "fiche " .. index)
				back()
			end
			-- La commande : depuis la ligne « Passer une commande » jusqu'à l'envoi.
			local opener = find(function(node)
				if node.Name ~= "Row" then
					return false
				end
				for _, child in node:GetDescendants() do
					if child:IsA("TextLabel") and child.Text == T.contratj_nouveau then
						return true
					end
				end
				return false
			end)
			press(opener, "nouvelle")
			press(
				find(function(node)
					return node.Name == "Action"
				end),
				"modèle"
			)
			local choix = string.format(T.contratj_choix, "?")
			press(button(choix), "familles")
			press(button(T.contratj_famille_metal), "objets")
			press(
				find(function(node)
					return node:IsA("TextButton")
						and node.Text ~= T.contratj_retour_commande
						and node.LayoutOrder > 2
				end),
				"choisi"
			)
			press(
				find(function(node)
					return node.Name == "Publish"
				end),
				"publié"
			)
			assert(asked[2] == "material" and asked[4] == 10, "demande de commande non envoyée")

			press(opener and find(function(node)
				return node.Name == "Row"
			end), "après")
			return table.concat(out, "\n"), seen
		end

		for _, case in { { "640x360", "fr" }, { "844x390", "en" }, { "1280x720", "fr" } } do
			it(`aucune faute sur {case[1]} en {case[2]}`, function()
				local out, seen = tour(case[1], case[2])
				expect(out).to.equal("")
				expect(seen).to.equal(5)
			end)
		end
	end)
end
