--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Receipt = Loader.load("logic", "Receipt")
local Entitlements = Loader.load("logic", "Entitlements")
local MonetisationData = Loader.load("data", "MonetisationData")

-- Les produits réels n'ont pas encore de ProductId (créés sur le Creator Hub). Chaque test installe donc des
-- identifiants fictifs, puis les restaure, même en cas d'échec, pour ne pas polluer les autres specs.
local TEST_IDS = {
	teinture_braise = 1001,
	teinture_glace = 1002,
	aura_cendre = 1003,
	passe_saison = 1006,
	inventaire_plus = 2001, -- passe de jeu : ne doit JAMAIS être accordé par un reçu
}

local function withProductIds(body)
	local saved = {}
	for key, id in TEST_IDS do
		saved[key] = MonetisationData.products[key].productId
		MonetisationData.products[key].productId = id
	end
	local ok, err = pcall(body)
	for key, id in saved do
		MonetisationData.products[key].productId = id
	end
	if not ok then
		error(err, 0)
	end
end

local function receipt(purchaseId, productId)
	return { PurchaseId = purchaseId, PlayerId = 42, ProductId = productId }
end

local function count(list)
	local total = 0
	for _ in list do
		total += 1
	end
	return total
end

return function()
	describe("process : accord", function()
		it("accorde un produit cosmétique et renvoie la clé du produit", function()
			withProductIds(function()
				local decision, _, grant = Receipt.process(Receipt.empty(), receipt("p-1", 1001))
				expect(decision).to.equal("granted")
				expect(grant).to.equal("teinture_braise")
			end)
		end)

		it("marque le cosmétique comme possédé dans les droits", function()
			withProductIds(function()
				local _, newState = Receipt.process(Receipt.empty(), receipt("p-1", 1003))
				expect(Entitlements.has(newState.entitlements, "aura_cendre")).to.equal(true)
				expect(Entitlements.cosmetics(newState.entitlements)[1]).to.equal("aura_cendre")
			end)
		end)

		it("mémorise le PurchaseId après un accord", function()
			withProductIds(function()
				local _, newState = Receipt.process(Receipt.empty(), receipt("p-1", 1001))
				expect(newState.purchases[1]).to.equal("p-1")
				expect(#newState.purchases).to.equal(1)
			end)
		end)

		it("ne modifie jamais l'état reçu, même en cas d'accord", function()
			withProductIds(function()
				local before = Receipt.empty()
				Receipt.process(before, receipt("p-1", 1001))
				expect(#before.purchases).to.equal(0)
				expect(Entitlements.has(before.entitlements, "teinture_braise")).to.equal(false)
			end)
		end)

		it("accorde deux achats distincts du même produit, sans doublon de droit", function()
			withProductIds(function()
				local first, state1 = Receipt.process(Receipt.empty(), receipt("p-1", 1001))
				local second, state2 = Receipt.process(state1, receipt("p-2", 1001))
				expect(first).to.equal("granted")
				expect(second).to.equal("granted")
				expect(#state2.purchases).to.equal(2)
				expect(#Entitlements.cosmetics(state2.entitlements)).to.equal(1)
			end)
		end)

		it("accorde le passe de saison quand la saison est fournie", function()
			withProductIds(function()
				local decision, newState, grant =
					Receipt.process(Receipt.empty(), receipt("p-s", 1006), "saison2")
				expect(decision).to.equal("granted")
				expect(grant).to.equal("passe_saison")
				expect(Entitlements.hasSeasonPremium(newState.entitlements, "saison2")).to.equal(
					true
				)
				expect(Entitlements.hasSeasonPremium(newState.entitlements, "saison1")).to.equal(
					false
				)
			end)
		end)
	end)

	describe("process : idempotence", function()
		it("un PurchaseId déjà traité rend « already » sans accord", function()
			withProductIds(function()
				local _, state1 = Receipt.process(Receipt.empty(), receipt("p-1", 1001))
				local decision, state2, grant = Receipt.process(state1, receipt("p-1", 1001))
				expect(decision).to.equal("already")
				expect(grant).to.equal(nil)
				expect(#state2.purchases).to.equal(1)
			end)
		end)

		it("rejouer un reçu après sérialisation reste « already »", function()
			withProductIds(function()
				local _, state1 = Receipt.process(Receipt.empty(), receipt("p-9", 1002))
				local restored = Receipt.deserialize(Receipt.serialize(state1))
				local decision = Receipt.process(restored, receipt("p-9", 1002))
				expect(decision).to.equal("already")
			end)
		end)

		it("un PurchaseId déjà vu reste « already » même pour un autre produit", function()
			withProductIds(function()
				local _, state1 = Receipt.process(Receipt.empty(), receipt("p-1", 1001))
				local decision = Receipt.process(state1, receipt("p-1", 1002))
				expect(decision).to.equal("already")
			end)
		end)

		it("un PurchaseId récent reste reconnu après 199 autres achats", function()
			withProductIds(function()
				local state = Receipt.empty()
				local _, first = Receipt.process(state, receipt("ancien", 1001))
				state = first
				for index = 1, 199 do
					local _, nextState = Receipt.process(state, receipt("n-" .. index, 1002))
					state = nextState
				end
				expect(count(state.purchases)).to.equal(Receipt.MAX_REMEMBERED)
				expect(Receipt.process(state, receipt("ancien", 1001))).to.equal("already")
			end)
		end)

		it("la mémoire est bornée : le 201e achat chasse le plus ancien", function()
			withProductIds(function()
				local state = Receipt.empty()
				for index = 1, 201 do
					local _, nextState = Receipt.process(state, receipt("p-" .. index, 1001))
					state = nextState
				end
				expect(count(state.purchases)).to.equal(200)
				expect(state.purchases[1]).to.equal("p-2")
				expect(state.purchases[200]).to.equal("p-201")
			end)
		end)
	end)

	describe("process : refus", function()
		it("rend « unknown » pour un ProductId absent du catalogue", function()
			withProductIds(function()
				local decision, state, grant =
					Receipt.process(Receipt.empty(), receipt("p-1", 555555))
				expect(decision).to.equal("unknown")
				expect(grant).to.equal(nil)
				expect(#state.purchases).to.equal(0)
			end)
		end)

		it("rend « unknown » pour un passe de jeu, jamais livré par reçu", function()
			withProductIds(function()
				local decision = Receipt.process(Receipt.empty(), receipt("p-1", 2001))
				expect(decision).to.equal("unknown")
			end)
		end)

		it("rend « unknown » si le ProductId n'est pas un nombre", function()
			withProductIds(function()
				expect(Receipt.process(Receipt.empty(), receipt("p-1", "1001"))).to.equal("unknown")
				expect(Receipt.process(Receipt.empty(), receipt("p-1", nil))).to.equal("unknown")
			end)
		end)

		it(
			"rend « unknown » si un ProductId est lié à deux produits (erreur de configuration)",
			function()
				withProductIds(function()
					MonetisationData.products.teinture_glace.productId = 1001
					local ok, decision = pcall(function()
						return Receipt.process(Receipt.empty(), receipt("p-1", 1001))
					end)
					MonetisationData.products.teinture_glace.productId = nil
					expect(ok).to.equal(true)
					expect(decision).to.equal("unknown")
				end)
			end
		)

		it("rend « unknown » pour un PurchaseId vide", function()
			withProductIds(function()
				expect(Receipt.process(Receipt.empty(), receipt("", 1001))).to.equal("unknown")
			end)
		end)

		it("rend « unknown » pour un PurchaseId absent", function()
			withProductIds(function()
				expect(Receipt.process(Receipt.empty(), { PlayerId = 1, ProductId = 1001 })).to.equal(
					"unknown"
				)
			end)
		end)

		it("rend « unknown » pour un PurchaseId contenant un espace", function()
			withProductIds(function()
				expect(Receipt.process(Receipt.empty(), receipt("p 1", 1001))).to.equal("unknown")
			end)
		end)

		it("rend « unknown » pour un PurchaseId de plus de 128 caractères", function()
			withProductIds(function()
				local long = string.rep("x", 129)
				expect(Receipt.process(Receipt.empty(), receipt(long, 1001))).to.equal("unknown")
			end)
		end)

		it("rend « unknown » si le reçu n'est pas une table", function()
			expect(Receipt.process(Receipt.empty(), "reçu")).to.equal("unknown")
		end)

		it("rend « retry » pour un passe de saison sans saison en cours", function()
			withProductIds(function()
				local decision, state, grant =
					Receipt.process(Receipt.empty(), receipt("p-s", 1006), nil)
				expect(decision).to.equal("retry")
				expect(grant).to.equal(nil)
				expect(#state.purchases).to.equal(0)
			end)
		end)

		it("rend « retry » pour un état corrompu, sans rien accorder", function()
			withProductIds(function()
				local corrupt = {
					purchases = {},
					entitlements = { owned = { ["x y"] = true }, seasons = {}, cosmetics = {} },
				}
				local decision = Receipt.process(corrupt, receipt("p-1", 1001))
				expect(decision).to.equal("retry")
			end)
		end)
	end)

	describe("sérialisation", function()
		it("une chaîne vide désigne un joueur neuf", function()
			local state = Receipt.deserialize("")
			expect(state).to.be.ok()
			expect(#state.purchases).to.equal(0)
		end)

		it("un état avec achats survit à un aller-retour identique", function()
			withProductIds(function()
				local _, state = Receipt.process(Receipt.empty(), receipt("p-1", 1001))
				local _, state2 = Receipt.process(state, receipt("p-2", 1003))
				local text = Receipt.serialize(state2)
				expect(Receipt.serialize(Receipt.deserialize(text))).to.equal(text)
			end)
		end)

		it("rejette une chaîne sans séparateur", function()
			expect(Receipt.deserialize("p=abc")).to.equal(nil)
		end)

		it("rejette une chaîne sans préfixe p=", function()
			expect(Receipt.deserialize("x=abc|v1;o=;s=;c=")).to.equal(nil)
		end)

		it("rejette un PurchaseId mal formé dans la liste", function()
			expect(Receipt.deserialize("p=bon,mau vais|v1;o=;s=;c=")).to.equal(nil)
		end)

		it("rejette une partie droits invalide", function()
			expect(Receipt.deserialize("p=a|pas_des_droits")).to.equal(nil)
		end)

		it("ne garde que les 200 derniers PurchaseId à la lecture", function()
			local ids = {}
			for index = 1, 210 do
				table.insert(ids, "id" .. index)
			end
			local text = "p=" .. table.concat(ids, ",") .. "|v1;o=;s=;c="
			local state = Receipt.deserialize(text)
			expect(state).to.be.ok()
			expect(#state.purchases).to.equal(200)
			expect(state.purchases[1]).to.equal("id11")
			expect(state.purchases[200]).to.equal("id210")
		end)

		it("rend le nombre de mémorisations attendu", function()
			expect(Receipt.MAX_REMEMBERED).to.equal(200)
		end)
	end)
end
