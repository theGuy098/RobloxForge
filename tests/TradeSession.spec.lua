--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local TradeSession = Loader.load("logic", "TradeSession")
local Transaction = Loader.load("logic", "Transaction")

local IRON = "material:fer_brut"
local SWORD = "item:uid-1"
local T0 = 5000

-- Inventaires de départ : Alice a des écus, du fer et une épée ; Bob a des écus et du fer.
local function inventories()
	return {
		alice = { ecus = 1000, goods = { [IRON] = 10, [SWORD] = 1 } },
		bob = { ecus = 500, goods = { [IRON] = 5 } },
	}
end

local function offer(items, ecus)
	return { items = items or {}, ecus = ecus or 0 }
end

local function item(key, quantity)
	return { key = key, quantity = quantity }
end

-- Ouvre une session entre Alice et Bob, et la renvoie en supposant que l'ouverture réussit.
local function open(now)
	local result = TradeSession.create("s1", "alice", "bob", now or T0)
	assert(result.ok, "fixture invalide")
	return result.session
end

-- Applique une action qui doit réussir, et renvoie la session obtenue.
local function must(result)
	assert(result.ok, "action refusée : " .. tostring(result.reason))
	return result.session
end

local function copy(value)
	if type(value) ~= "table" then
		return value
	end
	local result = {}
	for key, inner in value do
		result[key] = copy(inner)
	end
	return result
end

local function same(a, b)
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

-- Session prête à être confirmée : offres posées, les deux verrouillées.
local function lockedBoth(now)
	local session = open(now)
	session = must(
		TradeSession.setOffer(
			session,
			"alice",
			offer({ item(IRON, 2) }, 100),
			T0 + 1,
			inventories()
		)
	)
	session = must(
		TradeSession.setOffer(session, "bob", offer({ item(IRON, 1) }, 0), T0 + 2, inventories())
	)
	session = must(TradeSession.lock(session, "alice", T0 + 3, inventories()))
	session = must(TradeSession.lock(session, "bob", T0 + 4, inventories()))
	return session
end

return function()
	describe("create", function()
		it("ouvre une session à l'état open, offres vides, avec son journal", function()
			local session = open()
			expect(session.state).to.equal("open")
			expect(#session.a.offer.items).to.equal(0)
			expect(session.a.offer.ecus).to.equal(0)
			expect(session.log[1].action).to.equal("ouverture")
		end)

		it("refuse un échange avec soi-même", function()
			expect(TradeSession.create("s1", "alice", "alice", T0).ok).to.equal(false)
		end)

		it("refuse un identifiant de session ou de joueur vide", function()
			expect(TradeSession.create("", "alice", "bob", T0).ok).to.equal(false)
			expect(TradeSession.create("s1", "", "bob", T0).ok).to.equal(false)
		end)

		it("refuse une horloge invalide", function()
			expect(TradeSession.create("s1", "alice", "bob", -1).ok).to.equal(false)
			expect(TradeSession.create("s1", "alice", "bob", 0 / 0).ok).to.equal(false)
		end)

		it("refuse un délai d'expiration nul", function()
			expect(TradeSession.create("s1", "alice", "bob", T0, { timeoutSeconds = 0 }).ok).to.equal(
				false
			)
		end)
	end)

	describe("setOffer", function()
		it("accepte une offre possédée et la trie par clé", function()
			local session = must(
				TradeSession.setOffer(
					open(),
					"alice",
					offer({ item(SWORD, 1), item(IRON, 2) }, 10),
					T0 + 1,
					inventories()
				)
			)
			-- Tri lexicographique : "item:…" précède "material:…".
			expect(session.a.offer.items[1].key).to.equal(SWORD)
			expect(session.a.offer.items[2].key).to.equal(IRON)
		end)

		it("refuse un objet que le joueur ne possède pas", function()
			local result = TradeSession.setOffer(
				open(),
				"bob",
				offer({ item(SWORD, 1) }),
				T0 + 1,
				inventories()
			)
			expect(result.ok).to.equal(false)
		end)

		it("refuse une quantité supérieure à l'inventaire", function()
			local result = TradeSession.setOffer(
				open(),
				"bob",
				offer({ item(IRON, 6) }),
				T0 + 1,
				inventories()
			)
			expect(result.ok).to.equal(false)
		end)

		it("refuse une quantité nulle, négative ou non entière", function()
			expect(
				TradeSession.setOffer(
					open(),
					"bob",
					offer({ item(IRON, 0) }),
					T0 + 1,
					inventories()
				).ok
			).to.equal(false)
			expect(
				TradeSession.setOffer(
					open(),
					"bob",
					offer({ item(IRON, -1) }),
					T0 + 1,
					inventories()
				).ok
			).to.equal(false)
			expect(
				TradeSession.setOffer(
					open(),
					"bob",
					offer({ item(IRON, 1.5) }),
					T0 + 1,
					inventories()
				).ok
			).to.equal(false)
		end)

		it("refuse plus d'écus que le joueur n'en possède", function()
			local result =
				TradeSession.setOffer(open(), "bob", offer({}, 501), T0 + 1, inventories())
			expect(result.ok).to.equal(false)
			expect(TradeSession.setOffer(open(), "bob", offer({}, 500), T0 + 1, inventories()).ok).to.equal(
				true
			)
		end)

		it("refuse un objet répété dans la même offre", function()
			local result = TradeSession.setOffer(
				open(),
				"alice",
				offer({ item(IRON, 1), item(IRON, 2) }),
				T0 + 1,
				inventories()
			)
			expect(result.ok).to.equal(false)
		end)

		it("plafonne le nombre de lignes d'objets par côté à 12", function()
			local inv = inventories()
			local items = {}
			for index = 1, 13 do
				inv.alice.goods["material:m" .. index] = 1
				table.insert(items, item("material:m" .. index, 1))
			end
			expect(TradeSession.setOffer(open(), "alice", offer(items), T0 + 1, inv).ok).to.equal(
				false
			)
			table.remove(items)
			expect(TradeSession.setOffer(open(), "alice", offer(items), T0 + 1, inv).ok).to.equal(
				true
			)
		end)

		it("refuse un joueur qui ne participe pas à l'échange", function()
			expect(TradeSession.setOffer(open(), "carol", offer({}), T0 + 1, inventories()).ok).to.equal(
				false
			)
		end)

		it("rouvre les deux verrous après une modification réelle", function()
			local locked = lockedBoth()
			expect(locked.state).to.equal("locked")
			local changed = must(
				TradeSession.setOffer(
					locked,
					"alice",
					offer({ item(IRON, 3) }, 100),
					T0 + 10,
					inventories()
				)
			)
			expect(changed.state).to.equal("open")
			expect(changed.a.locked).to.equal(false)
			expect(changed.b.locked).to.equal(false)
		end)

		it("ne rouvre rien quand l'offre est répétée à l'identique", function()
			local locked = lockedBoth()
			local same_ = must(
				TradeSession.setOffer(
					locked,
					"alice",
					offer({ item(IRON, 2) }, 100),
					T0 + 10,
					inventories()
				)
			)
			expect(same_.state).to.equal("locked")
			expect(same_.a.locked).to.equal(true)
		end)

		it("refuse toute modification une fois la session confirmée", function()
			local locked = lockedBoth()
			local confirmed = must(
				TradeSession.confirm(
					must(TradeSession.confirm(locked, "alice", T0 + 5, inventories())),
					"bob",
					T0 + 6,
					inventories()
				)
			)
			expect(confirmed.state).to.equal("confirmed")
			expect(TradeSession.setOffer(confirmed, "alice", offer({}), T0 + 7, inventories()).ok).to.equal(
				false
			)
		end)

		it("ne modifie jamais la session reçue", function()
			local session = open()
			local snapshot = copy(session)
			TradeSession.setOffer(
				session,
				"alice",
				offer({ item(IRON, 1) }, 5),
				T0 + 1,
				inventories()
			)
			expect(same(session, snapshot)).to.equal(true)
		end)
	end)

	describe("lock et unlock", function()
		it("un seul verrou laisse la session à l'état open", function()
			local session = must(
				TradeSession.setOffer(
					open(),
					"alice",
					offer({ item(IRON, 1) }),
					T0 + 1,
					inventories()
				)
			)
			session = must(TradeSession.lock(session, "alice", T0 + 2, inventories()))
			expect(session.state).to.equal("open")
			expect(session.a.locked).to.equal(true)
		end)

		it("les deux verrous passent la session à locked", function()
			expect(lockedBoth().state).to.equal("locked")
		end)

		it("refuse de verrouiller deux fois le même côté", function()
			local session = must(TradeSession.lock(open(), "alice", T0 + 1, inventories()))
			expect(TradeSession.lock(session, "alice", T0 + 2, inventories()).ok).to.equal(false)
		end)

		it("refuse le verrouillage si l'inventaire ne suffit plus", function()
			local session = must(
				TradeSession.setOffer(
					open(),
					"alice",
					offer({ item(IRON, 8) }),
					T0 + 1,
					inventories()
				)
			)
			local shrunk = inventories()
			shrunk.alice.goods[IRON] = 3
			expect(TradeSession.lock(session, "alice", T0 + 2, shrunk).ok).to.equal(false)
		end)

		it("déverrouille son propre côté et efface les confirmations", function()
			local locked = lockedBoth()
			local unlocked = must(TradeSession.unlock(locked, "bob", T0 + 8))
			expect(unlocked.state).to.equal("open")
			expect(unlocked.a.locked).to.equal(false)
			expect(unlocked.b.locked).to.equal(false)
		end)

		it("refuse de déverrouiller un côté qui n'est pas verrouillé", function()
			expect(TradeSession.unlock(open(), "alice", T0 + 1).ok).to.equal(false)
		end)
	end)

	describe("confirm", function()
		it("refuse de confirmer sans que les deux côtés soient verrouillés", function()
			local session = must(TradeSession.lock(open(), "alice", T0 + 1, inventories()))
			expect(TradeSession.confirm(session, "alice", T0 + 2, inventories()).ok).to.equal(false)
		end)

		it("une seule confirmation laisse locked, les deux passent à confirmed", function()
			local one = must(TradeSession.confirm(lockedBoth(), "alice", T0 + 5, inventories()))
			expect(one.state).to.equal("locked")
			local both = must(TradeSession.confirm(one, "bob", T0 + 6, inventories()))
			expect(both.state).to.equal("confirmed")
		end)

		it("refuse de confirmer deux fois le même côté", function()
			local one = must(TradeSession.confirm(lockedBoth(), "alice", T0 + 5, inventories()))
			expect(TradeSession.confirm(one, "alice", T0 + 6, inventories()).ok).to.equal(false)
		end)

		it("refuse la confirmation si un objet a disparu de l'inventaire", function()
			local inv = inventories()
			local locked = lockedBoth()
			inv.alice.goods[IRON] = 1
			expect(TradeSession.confirm(locked, "alice", T0 + 5, inv).ok).to.equal(false)
		end)
	end)

	describe("cancel", function()
		it("annule une session ouverte avec une entrée d'audit", function()
			local result = TradeSession.cancel(open(), "bob", T0 + 1)
			expect(result.ok).to.equal(true)
			expect(result.session.state).to.equal("cancelled")
			expect(result.session.log[#result.session.log].action).to.equal("annulation")
		end)

		it("annule une session verrouillée", function()
			expect(TradeSession.cancel(lockedBoth(), "alice", T0 + 9).session.state).to.equal(
				"cancelled"
			)
		end)

		it("refuse d'annuler une session déjà terminée", function()
			local cancelled = must(TradeSession.cancel(open(), "bob", T0 + 1))
			expect(TradeSession.cancel(cancelled, "alice", T0 + 2).ok).to.equal(false)
		end)
	end)

	describe("expiration", function()
		it("ne fait pas expirer une session inactive depuis 59 s", function()
			local result = TradeSession.setOffer(
				open(),
				"alice",
				offer({ item(IRON, 1) }),
				T0 + 59,
				inventories()
			)
			expect(result.ok).to.equal(true)
		end)

		it("annule une session inactive depuis 60 s, avant toute action", function()
			local result = TradeSession.setOffer(
				open(),
				"alice",
				offer({ item(IRON, 1) }),
				T0 + 60,
				inventories()
			)
			expect(result.ok).to.equal(false)
			expect(result.reason).to.equal("session expirée")
			expect(result.session.state).to.equal("cancelled")
			expect(result.session.log[#result.session.log].action).to.equal("expiration")
		end)

		it("chaque action remet le compteur d'inactivité à zéro", function()
			local session = must(
				TradeSession.setOffer(
					open(),
					"alice",
					offer({ item(IRON, 1) }),
					T0 + 50,
					inventories()
				)
			)
			local later = must(TradeSession.lock(session, "alice", T0 + 100, inventories()))
			expect(later.lastActivity).to.equal(T0 + 100)
		end)

		it("bloque aussi la confirmation d'une session expirée", function()
			local locked = lockedBoth()
			local result =
				TradeSession.confirm(locked, "alice", locked.lastActivity + 60, inventories())
			expect(result.ok).to.equal(false)
			expect(result.session.state).to.equal("cancelled")
		end)

		it("respecte un délai d'expiration personnalisé", function()
			local session =
				TradeSession.create("s1", "alice", "bob", T0, { timeoutSeconds = 10 }).session
			expect(TradeSession.setOffer(session, "alice", offer({}), T0 + 10, inventories()).ok).to.equal(
				false
			)
		end)
	end)

	describe("ops et settle", function()
		it("produit des opérations symétriques qui conservent les objets et les écus", function()
			local session = lockedBoth()
			session = must(TradeSession.confirm(session, "alice", T0 + 5, inventories()))
			session = must(TradeSession.confirm(session, "bob", T0 + 6, inventories()))
			local result = TradeSession.ops(session)
			expect(result.ok).to.equal(true)

			-- Alice donne 2 fers et 100 écus ; Bob donne 1 fer.
			local wallets = {
				["goods:alice|" .. IRON] = 10,
				["goods:bob|" .. IRON] = 5,
				["ecus:alice"] = 1000,
				["ecus:bob"] = 500,
			}
			local ok, after = Transaction.apply(wallets, result.ops)
			expect(ok).to.equal(true)
			expect(after["goods:alice|" .. IRON]).to.equal(9)
			expect(after["goods:bob|" .. IRON]).to.equal(6)
			expect(after["ecus:alice"]).to.equal(900)
			expect(after["ecus:bob"]).to.equal(600)
			expect(Transaction.conserved(wallets, after, result.ops)).to.equal(true)
		end)

		it("refuse les opérations d'un échange non confirmé", function()
			expect(TradeSession.ops(lockedBoth()).ok).to.equal(false)
		end)

		it("refuse un échange confirmé où personne n'offre rien", function()
			local session = open()
			session = must(TradeSession.lock(session, "alice", T0 + 1, inventories()))
			session = must(TradeSession.lock(session, "bob", T0 + 2, inventories()))
			session = must(TradeSession.confirm(session, "alice", T0 + 3, inventories()))
			session = must(TradeSession.confirm(session, "bob", T0 + 4, inventories()))
			expect(TradeSession.ops(session).ok).to.equal(false)
		end)

		it("settle renvoie la session terminée, son journal et les opérations", function()
			local session = must(TradeSession.confirm(lockedBoth(), "alice", T0 + 5, inventories()))
			session = must(TradeSession.confirm(session, "bob", T0 + 6, inventories()))
			local result = TradeSession.settle(session, T0 + 7, inventories())
			expect(result.ok).to.equal(true)
			expect(result.session.state).to.equal("done")
			expect(#result.ops > 0).to.equal(true)
			expect(result.session.log[#result.session.log].action).to.equal("finalisation")
		end)

		it("settle refuse une session expirée", function()
			local session = must(TradeSession.confirm(lockedBoth(), "alice", T0 + 5, inventories()))
			session = must(TradeSession.confirm(session, "bob", T0 + 6, inventories()))
			local result = TradeSession.settle(session, T0 + 6 + 60, inventories())
			expect(result.ok).to.equal(false)
			expect(result.session.state).to.equal("cancelled")
		end)

		it("une application échouée ne laisse rien à moitié déplacé", function()
			local session = must(TradeSession.confirm(lockedBoth(), "alice", T0 + 5, inventories()))
			session = must(TradeSession.confirm(session, "bob", T0 + 6, inventories()))
			local result = TradeSession.ops(session)
			-- Le stock de Bob a fondu après la confirmation : la transaction doit tout refuser.
			local wallets = {
				["goods:alice|" .. IRON] = 10,
				["goods:bob|" .. IRON] = 0,
				["ecus:alice"] = 1000,
				["ecus:bob"] = 500,
			}
			local ok = Transaction.apply(wallets, result.ops)
			expect(ok).to.equal(false)
			expect(wallets["goods:alice|" .. IRON]).to.equal(10)
		end)
	end)

	describe("journal", function()
		it("chaque entrée porte un instant, un acteur et une action", function()
			local session = must(
				TradeSession.setOffer(
					open(),
					"alice",
					offer({ item(IRON, 1) }),
					T0 + 1,
					inventories()
				)
			)
			session = must(TradeSession.lock(session, "alice", T0 + 2, inventories()))
			for _, entry in session.log do
				expect(type(entry.t)).to.equal("number")
				expect(type(entry.actor)).to.equal("string")
				expect(type(entry.action)).to.equal("string")
			end
			expect(#session.log).to.equal(3)
		end)

		it("consigne la réouverture quand une offre verrouillée change", function()
			local changed = must(
				TradeSession.setOffer(
					lockedBoth(),
					"bob",
					offer({ item(IRON, 2) }),
					T0 + 9,
					inventories()
				)
			)
			local actions = {}
			for _, entry in changed.log do
				table.insert(actions, entry.action)
			end
			expect(table.find(actions, "réouverture des verrous")).to.be.ok()
		end)
	end)
end
