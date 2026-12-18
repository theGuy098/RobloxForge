--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Auction = Loader.load("logic", "Auction")
local Transaction = Loader.load("logic", "Transaction")

local IRON = "material:fer_brut" -- référence 100
local SWORD = "item:uid-1" -- référence 1000, objet unique
local NOW = 1000000
local HOUR = 3600

-- Configuration de test : les prix de référence sont fournis, le reste vient des valeurs par défaut.
local function config(overrides)
	local result = { referencePrices = { [IRON] = 100, [SWORD] = 1000 } }
	for key, value in overrides or {} do
		result[key] = value
	end
	return result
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

-- Liste une quantité ; renvoie le résultat complet pour inspection.
local function listing(state, seller, item, quantity, price, now, cfg)
	return Auction.list(state, seller, item, quantity, price, now or NOW, cfg or config())
end

-- État avec une annonce « alice » de 10 fers à 100 écus.
local function withIron()
	local result = listing(Auction.empty(), "alice", IRON, 10, 100)
	assert(result.ok, "fixture invalide")
	return result.state, result.listingId
end

return function()
	describe("list", function()
		it("refuse un objet sans prix de référence", function()
			local result =
				Auction.list(Auction.empty(), "alice", "material:inconnu", 1, 10, NOW, config())
			expect(result.ok).to.equal(false)
			expect(result.reason).to.be.ok()
		end)

		it("prélève la taxe de mise en vente de 2 % sur la valeur de l'annonce", function()
			local result = listing(Auction.empty(), "alice", IRON, 10, 100)
			expect(result.ok).to.equal(true)
			expect(result.fee).to.equal(20)
		end)

		it("arrondit la taxe à l'écu le plus proche, moitié vers le haut", function()
			-- 25 × 2 % = 0,5 : arrondi à 1.
			local result = listing(Auction.empty(), "alice", IRON, 1, 25)
			expect(result.ok).to.equal(true)
			expect(result.fee).to.equal(1)
		end)

		it("applique le plancher de taxe de mise en vente", function()
			local result =
				listing(Auction.empty(), "alice", IRON, 1, 50, NOW, config({ minListingTax = 5 }))
			expect(result.ok).to.equal(true)
			expect(result.fee).to.equal(5)
		end)

		it("ne facture jamais une taxe supérieure à la valeur de l'annonce", function()
			local result =
				listing(Auction.empty(), "alice", IRON, 1, 2, NOW, config({ minListingTax = 9 }))
			expect(result.ok).to.equal(true)
			expect(result.fee).to.equal(2)
		end)

		it("sépare les marchandises du vendeur et prélève la taxe en écus", function()
			local result = listing(Auction.empty(), "alice", IRON, 10, 100)
			expect(result.transfers[1].kind).to.equal("remove")
			expect(result.transfers[1].key).to.equal("goods:alice|" .. IRON)
			expect(result.transfers[1].amount).to.equal(10)
			expect(result.transfers[2].kind).to.equal("add")
			expect(result.transfers[2].key).to.equal("escrow:a1")
			expect(result.transfers[2].amount).to.equal(10)
			expect(result.transfers[3].key).to.equal("ecus:alice")
			expect(result.transfers[3].amount).to.equal(20)
		end)

		it("fixe l'échéance à 24 h par défaut", function()
			local state, id = withIron()
			expect(state.listings[id].expiresAt).to.equal(NOW + 24 * HOUR)
		end)

		it("accepte une durée de 12 h ou 48 h autorisée", function()
			local short = listing(
				Auction.empty(),
				"alice",
				IRON,
				1,
				100,
				NOW,
				config({ durationSeconds = 12 * HOUR })
			)
			expect(short.state.listings["a1"].expiresAt).to.equal(NOW + 12 * HOUR)
			local long = listing(
				Auction.empty(),
				"alice",
				IRON,
				1,
				100,
				NOW,
				config({ durationSeconds = 48 * HOUR })
			)
			expect(long.state.listings["a1"].expiresAt).to.equal(NOW + 48 * HOUR)
		end)

		it("refuse une durée qui n'est pas dans la liste autorisée", function()
			local result = listing(
				Auction.empty(),
				"alice",
				IRON,
				1,
				100,
				NOW,
				config({ durationSeconds = 3600 })
			)
			expect(result.ok).to.equal(false)
		end)

		it("refuse une quantité nulle, négative ou non entière", function()
			expect(listing(Auction.empty(), "alice", IRON, 0, 100).ok).to.equal(false)
			expect(listing(Auction.empty(), "alice", IRON, -3, 100).ok).to.equal(false)
			expect(listing(Auction.empty(), "alice", IRON, 1.5, 100).ok).to.equal(false)
		end)

		it("refuse une quantité au-delà du plafond et accepte la limite exacte", function()
			expect(listing(Auction.empty(), "alice", IRON, 10000, 1).ok).to.equal(false)
			expect(listing(Auction.empty(), "alice", IRON, 9999, 100).ok).to.equal(true)
		end)

		it("refuse un prix nul, négatif ou non entier", function()
			expect(listing(Auction.empty(), "alice", IRON, 1, 0).ok).to.equal(false)
			expect(listing(Auction.empty(), "alice", IRON, 1, -100).ok).to.equal(false)
			expect(listing(Auction.empty(), "alice", IRON, 1, 99.5).ok).to.equal(false)
		end)

		it("refuse un prix plus de 50 fois supérieur à la référence", function()
			expect(listing(Auction.empty(), "alice", IRON, 1, 5001).ok).to.equal(false)
		end)

		it("accepte un prix exactement 50 fois supérieur à la référence", function()
			expect(listing(Auction.empty(), "alice", IRON, 1, 5000).ok).to.equal(true)
		end)

		it("refuse un prix plus de 50 fois inférieur à la référence", function()
			expect(listing(Auction.empty(), "alice", IRON, 1, 1).ok).to.equal(false)
		end)

		it("accepte un prix exactement 50 fois inférieur à la référence", function()
			expect(listing(Auction.empty(), "alice", IRON, 1, 2).ok).to.equal(true)
		end)

		it("refuse de vendre plusieurs exemplaires d'un objet unique", function()
			expect(listing(Auction.empty(), "alice", SWORD, 2, 1000).ok).to.equal(false)
		end)

		it("accepte la mise en vente à l'unité d'un objet unique", function()
			expect(listing(Auction.empty(), "alice", SWORD, 1, 1000).ok).to.equal(true)
		end)

		it("plafonne le nombre d'annonces actives par vendeur", function()
			local cfg = config({ maxActivePerSeller = 2 })
			local first = listing(Auction.empty(), "alice", IRON, 1, 100, NOW, cfg)
			local second = listing(first.state, "alice", IRON, 1, 100, NOW, cfg)
			local third = listing(second.state, "alice", IRON, 1, 100, NOW, cfg)
			expect(third.ok).to.equal(false)
			expect(listing(second.state, "bob", IRON, 1, 100, NOW, cfg).ok).to.equal(true)
		end)

		it("ne compte pas les annonces expirées dans le plafond", function()
			local cfg = config({ maxActivePerSeller = 1 })
			local first = listing(Auction.empty(), "alice", IRON, 1, 100, NOW, cfg)
			local later = listing(first.state, "alice", IRON, 1, 100, NOW + 25 * HOUR, cfg)
			expect(later.ok).to.equal(true)
		end)

		it("refuse une annonce dont la valeur dépasse le plafond", function()
			local result = listing(
				Auction.empty(),
				"alice",
				IRON,
				20,
				100,
				NOW,
				config({ maxOrderValue = 1000 })
			)
			expect(result.ok).to.equal(false)
		end)

		it("refuse une clé d'objet sans genre", function()
			expect(listing(Auction.empty(), "alice", "fer", 1, 100).ok).to.equal(false)
		end)

		it("refuse un vendeur vide ou un état invalide", function()
			expect(listing(Auction.empty(), "", IRON, 1, 100).ok).to.equal(false)
			expect(Auction.list(nil :: any, "alice", IRON, 1, 100, NOW, config()).ok).to.equal(
				false
			)
		end)

		it("refuse une configuration incohérente", function()
			expect(
				listing(Auction.empty(), "alice", IRON, 1, 100, NOW, config({ saleTaxRate = 2 })).ok
			).to.equal(false)
		end)

		it("numérote les annonces dans l'ordre", function()
			local first = listing(Auction.empty(), "alice", IRON, 1, 100)
			local second = listing(first.state, "bob", IRON, 1, 100)
			expect(first.listingId).to.equal("a1")
			expect(second.listingId).to.equal("a2")
			expect(second.state.nextSeq).to.equal(3)
		end)

		it(
			"sans configuration, n'a aucun prix de référence et refuse la mise en vente",
			function()
				local result = Auction.list(Auction.empty(), "alice", IRON, 1, 100, NOW, nil)
				expect(result.ok).to.equal(false)
			end
		)

		it("ne modifie jamais l'état reçu", function()
			local before = Auction.empty()
			local snapshot = copy(before)
			listing(before, "alice", IRON, 10, 100)
			expect(same(before, snapshot)).to.equal(true)
		end)
	end)

	describe("buy", function()
		it("paie le montant brut, verse le produit net au vendeur et prélève 5 %", function()
			local state, id = withIron()
			local result = Auction.buy(state, "bob", id, 10, 5000, NOW + 10, config())
			expect(result.ok).to.equal(true)
			expect(result.gross).to.equal(1000)
			expect(result.saleTax).to.equal(50)
			expect(result.transfers[1].key).to.equal("ecus:bob")
			expect(result.transfers[1].amount).to.equal(1000)
			expect(result.transfers[2].key).to.equal("ecus:alice")
			expect(result.transfers[2].amount).to.equal(950)
		end)

		it("livre les marchandises à l'acheteur depuis la séquestration", function()
			local state, id = withIron()
			local result = Auction.buy(state, "bob", id, 10, 5000, NOW + 10, config())
			expect(result.transfers[3].kind).to.equal("remove")
			expect(result.transfers[3].key).to.equal("escrow:" .. id)
			expect(result.transfers[3].amount).to.equal(10)
			expect(result.transfers[4].key).to.equal("goods:bob|" .. IRON)
			expect(result.transfers[4].amount).to.equal(10)
		end)

		it("permet un achat partiel et garde le reliquat en vente", function()
			local state, id = withIron()
			local result = Auction.buy(state, "bob", id, 4, 5000, NOW + 10, config())
			expect(result.ok).to.equal(true)
			expect(result.filled).to.equal(4)
			expect(result.state.listings[id].quantity).to.equal(6)
		end)

		it("retire l'annonce quand elle est entièrement achetée", function()
			local state, id = withIron()
			local result = Auction.buy(state, "bob", id, 10, 5000, NOW + 10, config())
			expect(result.state.listings[id]).to.equal(nil)
		end)

		it("refuse un achat sans écus suffisants et ne change rien", function()
			local state, id = withIron()
			local result = Auction.buy(state, "bob", id, 10, 999, NOW + 10, config())
			expect(result.ok).to.equal(false)
			expect(result.transfers[1]).to.equal(nil)
			expect(result.state).to.equal(state)
		end)

		it("accepte un acheteur qui a exactement le montant", function()
			local state, id = withIron()
			expect(Auction.buy(state, "bob", id, 10, 1000, NOW + 10, config()).ok).to.equal(true)
		end)

		it("interdit d'acheter sa propre annonce", function()
			local state, id = withIron()
			expect(Auction.buy(state, "alice", id, 1, 5000, NOW + 10, config()).ok).to.equal(false)
		end)

		it(
			"refuse une annonce expirée et accepte la seconde qui précède l'échéance",
			function()
				local state, id = withIron()
				local expiry = state.listings[id].expiresAt
				expect(Auction.buy(state, "bob", id, 1, 5000, expiry, config()).ok).to.equal(false)
				expect(Auction.buy(state, "bob", id, 1, 5000, expiry - 1, config()).ok).to.equal(
					true
				)
			end
		)

		it("refuse une quantité supérieure au reliquat ou nulle", function()
			local state, id = withIron()
			expect(Auction.buy(state, "bob", id, 11, 99999, NOW + 10, config()).ok).to.equal(false)
			expect(Auction.buy(state, "bob", id, 0, 99999, NOW + 10, config()).ok).to.equal(false)
		end)

		it("refuse une quantité non entière", function()
			local state, id = withIron()
			expect(Auction.buy(state, "bob", id, 2.5, 99999, NOW + 10, config()).ok).to.equal(false)
		end)

		it("refuse une annonce inconnue", function()
			local state = withIron()
			expect(Auction.buy(state, "bob", "a999", 1, 5000, NOW + 10, config()).ok).to.equal(
				false
			)
		end)

		it("applique un plancher de 1 écu à la taxe de vente", function()
			-- 1 fer à 2 écus : 5 % font 0,1, arrondi à 0, relevé au plancher de 1.
			local state = listing(Auction.empty(), "alice", IRON, 1, 2).state
			local result =
				Auction.buy(state, "bob", "a1", 1, 10, NOW + 1, config({ minSaleTax = 1 }))
			expect(result.saleTax).to.equal(1)
		end)

		it("arrondit la taxe de vente à l'écu le plus proche", function()
			-- 30 × 5 % = 1,5 : arrondi à 2.
			local state = listing(Auction.empty(), "alice", IRON, 1, 30).state
			local result = Auction.buy(state, "bob", "a1", 1, 100, NOW + 1, config())
			expect(result.saleTax).to.equal(2)
		end)

		it("ne verse rien au vendeur si la taxe absorbe tout le produit", function()
			local state, id = withIron()
			local result =
				Auction.buy(state, "bob", id, 1, 5000, NOW + 1, config({ saleTaxRate = 1 }))
			expect(result.saleTax).to.equal(100)
			for _, op in result.transfers do
				expect(op.key == "ecus:alice").to.equal(false)
			end
		end)

		it("enregistre la vente dans l'historique de l'objet", function()
			local state, id = withIron()
			local result = Auction.buy(state, "bob", id, 3, 5000, NOW + 7, config())
			local history = result.state.sales[IRON]
			expect(#history).to.equal(1)
			expect(history[1].quantity).to.equal(3)
			expect(history[1].unitPrice).to.equal(100)
			expect(history[1].soldAt).to.equal(NOW + 7)
		end)

		it("conserve les écus à la taxe près, lorsqu'on applique les transferts", function()
			local state, id = withIron()
			local buyerEcus = 5000
			local wallets = {
				["ecus:bob"] = buyerEcus,
				["ecus:alice"] = 0,
				["escrow:" .. id] = 10,
				["goods:bob|" .. IRON] = 0,
			}
			local result = Auction.buy(state, "bob", id, 10, buyerEcus, NOW + 1, config())
			local ok, after = Transaction.apply(wallets, result.transfers)
			expect(ok).to.equal(true)
			-- La taxe de 50 quitte le jeu : tout le reste est conservé.
			expect(after["ecus:bob"] + after["ecus:alice"]).to.equal(buyerEcus - result.saleTax)
			expect(after["goods:bob|" .. IRON]).to.equal(10)
			expect(after["escrow:" .. id]).to.equal(0)
		end)

		it("ne modifie jamais l'état reçu", function()
			local state, id = withIron()
			local snapshot = copy(state)
			Auction.buy(state, "bob", id, 4, 5000, NOW + 1, config())
			expect(same(state, snapshot)).to.equal(true)
		end)
	end)

	describe("expire", function()
		it("rend le reliquat au vendeur et retire l'annonce", function()
			local state, id = withIron()
			local result = Auction.expire(state, NOW + 24 * HOUR)
			expect(result.state.listings[id]).to.equal(nil)
			expect(result.returned[1].sellerId).to.equal("alice")
			expect(result.returned[1].quantity).to.equal(10)
			expect(result.transfers[2].key).to.equal("goods:alice|" .. IRON)
			expect(result.transfers[2].amount).to.equal(10)
		end)

		it("ne rembourse pas la taxe de mise en vente", function()
			local state = withIron()
			local result = Auction.expire(state, NOW + 24 * HOUR)
			for _, op in result.transfers do
				expect(op.key:sub(1, 5) == "ecus:").to.equal(false)
			end
		end)

		it("ne touche pas aux annonces encore valides", function()
			local state, id = withIron()
			local result = Auction.expire(state, NOW + 23 * HOUR)
			expect(result.state.listings[id]).to.never.equal(nil)
			expect(#result.transfers).to.equal(0)
		end)

		it("produit toujours la même liste, dans l'ordre des identifiants", function()
			local state = withIron()
			state = listing(state, "bob", IRON, 2, 100).state
			state = listing(state, "carol", IRON, 3, 100).state
			local first = Auction.expire(state, NOW + 30 * HOUR)
			local second = Auction.expire(state, NOW + 30 * HOUR)
			expect(#first.returned).to.equal(3)
			expect(first.returned[1].listingId).to.equal("a1")
			expect(first.returned[3].listingId).to.equal("a3")
			expect(same(first.transfers, second.transfers)).to.equal(true)
		end)

		it("ne modifie jamais l'état reçu", function()
			local state = withIron()
			local snapshot = copy(state)
			Auction.expire(state, NOW + 24 * HOUR)
			expect(same(state, snapshot)).to.equal(true)
		end)

		it("conserve les marchandises : séquestre vidé, vendeur recrédité", function()
			local state, id = withIron()
			local wallets = { ["escrow:" .. id] = 10, ["goods:alice|" .. IRON] = 0 }
			local result = Auction.expire(state, NOW + 24 * HOUR)
			local ok, after = Transaction.apply(wallets, result.transfers)
			expect(ok).to.equal(true)
			expect(after["goods:alice|" .. IRON]).to.equal(10)
			expect(after["escrow:" .. id]).to.equal(0)
		end)
	end)

	describe("priceHistory", function()
		it("renvoie count 0 et aucun prix quand il n'y a pas eu de vente", function()
			local history = Auction.priceHistory(Auction.empty(), IRON)
			expect(history.count).to.equal(0)
			expect(history.min).to.equal(nil)
			expect(history.median).to.equal(nil)
		end)

		it("calcule min, médiane et max d'un nombre impair de ventes", function()
			local state, id = withIron()
			state = Auction.buy(state, "bob", id, 1, 5000, NOW + 1, config()).state
			state = Auction.buy(state, "bob", id, 1, 5000, NOW + 2, config()).state
			state = Auction.buy(state, "bob", id, 1, 5000, NOW + 3, config()).state
			local history = Auction.priceHistory(state, IRON)
			expect(history.count).to.equal(3)
			expect(history.min).to.equal(100)
			expect(history.median).to.equal(100)
			expect(history.max).to.equal(100)
		end)

		it("prend la moyenne des deux valeurs centrales pour un nombre pair", function()
			local state = Auction.empty()
			local prices = { 100, 300, 200, 400 }
			for index, price in prices do
				state = Auction.list(state, "alice", IRON, 1, price, NOW, config()).state
				state =
					Auction.buy(state, "bob", "a" .. index, 1, 9999999, NOW + index, config()).state
			end
			local history = Auction.priceHistory(state, IRON)
			expect(history.median).to.equal(250)
			expect(history.min).to.equal(100)
			expect(history.max).to.equal(400)
		end)

		it("ne mélange pas les ventes de deux objets différents", function()
			local state, id = withIron()
			state = Auction.buy(state, "bob", id, 1, 5000, NOW + 1, config()).state
			local history = Auction.priceHistory(state, SWORD)
			expect(history.count).to.equal(0)
		end)

		it("ne garde que les 50 dernières ventes", function()
			local state = Auction.empty()
			for index = 1, 60 do
				state = Auction.list(state, "alice", IRON, 1, 100 + index, NOW, config()).state
				state =
					Auction.buy(state, "bob", "a" .. index, 1, 9999999, NOW + index, config()).state
			end
			local history = Auction.priceHistory(state, IRON)
			expect(history.count).to.equal(50)
			expect(history.min).to.equal(111)
			expect(history.max).to.equal(160)
		end)
	end)

	describe("search", function()
		it("ne renvoie que l'objet demandé, du moins cher au plus cher", function()
			local state = Auction.empty()
			state = Auction.list(state, "alice", IRON, 1, 300, NOW, config()).state
			state = Auction.list(state, "bob", IRON, 1, 100, NOW, config()).state
			state = Auction.list(state, "carol", SWORD, 1, 1000, NOW, config()).state
			local found = Auction.search(state, { itemKey = IRON })
			expect(#found).to.equal(2)
			expect(found[1].unitPrice).to.equal(100)
			expect(found[2].unitPrice).to.equal(300)
		end)

		it("exclut le vendeur demandé", function()
			local state = Auction.empty()
			state = Auction.list(state, "alice", IRON, 1, 100, NOW, config()).state
			state = Auction.list(state, "bob", IRON, 1, 100, NOW, config()).state
			local found = Auction.search(state, { excludeSellerId = "alice" })
			expect(#found).to.equal(1)
			expect(found[1].sellerId).to.equal("bob")
		end)

		it("borne les prix minimum et maximum, bornes incluses", function()
			local state = Auction.empty()
			for _, price in { 100, 200, 300 } do
				state = Auction.list(state, "alice", IRON, 1, price, NOW, config()).state
			end
			local found = Auction.search(state, { minUnitPrice = 200, maxUnitPrice = 300 })
			expect(#found).to.equal(2)
		end)

		it("exclut les annonces expirées quand on fournit l'instant de recherche", function()
			local state = Auction.list(Auction.empty(), "alice", IRON, 1, 100, NOW, config()).state
			expect(#Auction.search(state, { activeAt = NOW + 23 * HOUR })).to.equal(1)
			expect(#Auction.search(state, { activeAt = NOW + 25 * HOUR })).to.equal(0)
		end)

		it("renvoie des copies : modifier un résultat ne touche pas l'état", function()
			local state = Auction.list(Auction.empty(), "alice", IRON, 1, 100, NOW, config()).state
			local found = Auction.search(state, {})
			found[1].quantity = 999
			expect(state.listings["a1"].quantity).to.equal(1)
		end)
	end)
end
