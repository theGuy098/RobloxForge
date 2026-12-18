--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local PurchaseFlow = Loader.load("logic", "PurchaseFlow")
local Receipt = Loader.load("logic", "Receipt")
local MonetisationData = Loader.load("data", "MonetisationData")

-- Les produits réels n'ont pas encore de ProductId : chaque test installe des identifiants fictifs puis les
-- restaure, même en cas d'échec, pour ne pas polluer les autres specs.
local TEST_IDS = {
	teinture_braise = 1001,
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
	return { PlayerId = 1, PurchaseId = purchaseId, ProductId = productId }
end

-- Sauvegarde factice : compte ses appels et renvoie `result` (true, false, nil) ou lève une erreur ("throw").
local function fakeSave(result)
	local spy = { calls = 0, last = nil }
	local function save(state)
		spy.calls += 1
		spy.last = state
		if result == "throw" then
			error("disque indisponible")
		end
		return result
	end
	return save, spy
end

return function()
	describe("profil non chargé", function()
		it("répond notYet sans rien sauvegarder", function()
			withProductIds(function()
				local save, spy = fakeSave(true)
				local result = PurchaseFlow.run(nil, receipt("achat-1", 1001), "saison1", save)
				expect(result.outcome).to.equal("notYet")
				expect(spy.calls).to.equal(0)
			end)
		end)
	end)

	describe("reçu nouveau", function()
		it("accorde le produit quand la sauvegarde est confirmée", function()
			withProductIds(function()
				local save, spy = fakeSave(true)
				local result =
					PurchaseFlow.run(Receipt.empty(), receipt("achat-1", 1001), "saison1", save)
				expect(result.outcome).to.equal("granted")
				expect(spy.calls).to.equal(1)
				expect(spy.last.entitlements.owned.teinture_braise).to.equal(true)
			end)
		end)

		it("sauvegarde un état où le PurchaseId est inscrit", function()
			withProductIds(function()
				local save, spy = fakeSave(true)
				PurchaseFlow.run(Receipt.empty(), receipt("achat-7", 1001), "saison1", save)
				expect(spy.last.purchases[1]).to.equal("achat-7")
			end)
		end)

		it("refuse de répondre granted si la sauvegarde renvoie false", function()
			withProductIds(function()
				local save = fakeSave(false)
				local result =
					PurchaseFlow.run(Receipt.empty(), receipt("achat-1", 1001), "saison1", save)
				expect(result.outcome).to.equal("notYet")
				expect(result.reason).to.equal("sauvegarde non confirmée")
			end)
		end)

		it("traite un retour nil de la sauvegarde comme non confirmé", function()
			withProductIds(function()
				local save = fakeSave(nil)
				local result =
					PurchaseFlow.run(Receipt.empty(), receipt("achat-1", 1001), "saison1", save)
				expect(result.outcome).to.equal("notYet")
			end)
		end)

		it("intercepte une erreur de sauvegarde et répond notYet", function()
			withProductIds(function()
				local save = fakeSave("throw")
				local ok, result = pcall(
					PurchaseFlow.run,
					Receipt.empty(),
					receipt("achat-1", 1001),
					"saison1",
					save
				)
				expect(ok).to.equal(true)
				expect(result.outcome).to.equal("notYet")
				expect(string.find(result.reason, "sauvegarde en erreur", 1, true)).to.be.ok()
			end)
		end)

		it("ne modifie pas l'état reçu", function()
			withProductIds(function()
				local state = Receipt.empty()
				local save = fakeSave(true)
				PurchaseFlow.run(state, receipt("achat-1", 1001), "saison1", save)
				expect(#state.purchases).to.equal(0)
				expect(state.entitlements.owned.teinture_braise).to.equal(nil)
			end)
		end)
	end)

	describe("reçu déjà traité", function()
		it("répond granted sans re-donner ni sauvegarder", function()
			withProductIds(function()
				local save, spy = fakeSave(true)
				local _, granted =
					Receipt.process(Receipt.empty(), receipt("achat-1", 1001), "saison1")
				local result = PurchaseFlow.run(granted, receipt("achat-1", 1001), "saison1", save)
				expect(result.outcome).to.equal("granted")
				expect(spy.calls).to.equal(0)
			end)
		end)

		it("un rejeu après sauvegarde réussie ne double pas le don", function()
			withProductIds(function()
				local save, spy = fakeSave(true)
				local first =
					PurchaseFlow.run(Receipt.empty(), receipt("achat-1", 1001), "saison1", save)
				local second = PurchaseFlow.run(spy.last, receipt("achat-1", 1001), "saison1", save)
				expect(first.outcome).to.equal("granted")
				expect(second.outcome).to.equal("granted")
				expect(spy.calls).to.equal(1)
			end)
		end)

		it("après une sauvegarde échouée, le même reçu reste accordable", function()
			withProductIds(function()
				local failing = fakeSave(false)
				local first =
					PurchaseFlow.run(Receipt.empty(), receipt("achat-1", 1001), "saison1", failing)
				expect(first.outcome).to.equal("notYet")

				-- Roblox rejoue le reçu ; l'état chargé est toujours l'état d'origine, donc pas de faux « déjà traité ».
				local save, spy = fakeSave(true)
				local retry =
					PurchaseFlow.run(Receipt.empty(), receipt("achat-1", 1001), "saison1", save)
				expect(retry.outcome).to.equal("granted")
				expect(spy.calls).to.equal(1)
			end)
		end)
	end)

	describe("reçus refusés sans sauvegarde", function()
		it("refuse un produit inconnu du catalogue", function()
			withProductIds(function()
				local save, spy = fakeSave(true)
				local result =
					PurchaseFlow.run(Receipt.empty(), receipt("achat-1", 9999), "saison1", save)
				expect(result.outcome).to.equal("notYet")
				expect(spy.calls).to.equal(0)
			end)
		end)

		it("refuse un ProductId qui n'appartient à aucun produit configuré", function()
			withProductIds(function()
				local save, spy = fakeSave(true)
				-- 1005 n'est lié à aucun produit du test : tenue_voyageur reste sans productId, donc invendable.
				local result =
					PurchaseFlow.run(Receipt.empty(), receipt("achat-1", 1005), "saison1", save)
				expect(result.outcome).to.equal("notYet")
				expect(spy.calls).to.equal(0)
			end)
		end)

		it("refuse une passe de jeu présentée comme un reçu", function()
			withProductIds(function()
				local save, spy = fakeSave(true)
				local result =
					PurchaseFlow.run(Receipt.empty(), receipt("achat-1", 2001), "saison1", save)
				expect(result.outcome).to.equal("notYet")
				expect(spy.calls).to.equal(0)
			end)
		end)

		it("refuse un reçu sans PurchaseId", function()
			withProductIds(function()
				local save, spy = fakeSave(true)
				local result = PurchaseFlow.run(
					Receipt.empty(),
					{ PlayerId = 1, ProductId = 1001 },
					"saison1",
					save
				)
				expect(result.outcome).to.equal("notYet")
				expect(spy.calls).to.equal(0)
			end)
		end)

		it("refuse un passe de saison hors saison en cours", function()
			withProductIds(function()
				local save, spy = fakeSave(true)
				local result =
					PurchaseFlow.run(Receipt.empty(), receipt("achat-1", 1006), nil, save)
				expect(result.outcome).to.equal("notYet")
				expect(spy.calls).to.equal(0)
			end)
		end)
	end)

	describe("passe de saison", function()
		it("accorde le passe premium pour la saison en cours", function()
			withProductIds(function()
				local save, spy = fakeSave(true)
				local result =
					PurchaseFlow.run(Receipt.empty(), receipt("achat-1", 1006), "saison2", save)
				expect(result.outcome).to.equal("granted")
				expect(spy.last.entitlements.seasons.saison2).to.equal(true)
				expect(spy.last.entitlements.seasons.saison1).to.equal(nil)
			end)
		end)
	end)
end
