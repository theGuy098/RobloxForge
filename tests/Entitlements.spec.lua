--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Entitlements = Loader.load("logic", "Entitlements")
local MonetisationData = Loader.load("data", "MonetisationData")

-- Champs de `grants` autorisés. Tout autre champ doit faire échouer le test de neutralité.
local ALLOWED_GRANT_FIELDS = {
	inventorySlots = true,
	saveSlots = true,
	shopTab = true,
	guildBanner = true,
	cosmetics = true,
	seasonPremium = true,
}

-- Champs qui toucheraient à la puissance : interdits sans exception dans `grants`.
local FORBIDDEN_POWER_FIELDS = {
	damage = true,
	attack = true,
	defense = true,
	defence = true,
	health = true,
	hp = true,
	stats = true,
	speed = true,
	critical = true,
	crit = true,
	power = true,
}

local function count(list)
	local total = 0
	for _ in list do
		total += 1
	end
	return total
end

-- Helper exécuté hors du corps du spec : `expect` n'existe pas ici, on échoue donc directement.
local function grantOk(state, key, seasonId)
	local ok, result = Entitlements.grant(state, key, seasonId)
	if ok ~= true then
		error("grant refusé pour " .. tostring(key) .. " : " .. tostring(result), 2)
	end
	return result
end

return function()
	describe("neutralité de puissance du catalogue", function()
		it("chaque produit est déclaré neutre en puissance", function()
			for key, product in MonetisationData.products do
				expect(product.isPowerNeutral).to.equal(true)
				expect(key).to.be.ok()
			end
		end)

		it("aucun grant ne contient de champ de puissance", function()
			for _, product in MonetisationData.products do
				for field in product.grants do
					expect(FORBIDDEN_POWER_FIELDS[field]).never.to.be.ok()
					expect(ALLOWED_GRANT_FIELDS[field]).to.be.ok()
				end
			end
		end)

		it(
			"chaque cosmétique accordé par un produit existe dans le catalogue cosmétique",
			function()
				for _, product in MonetisationData.products do
					if product.grants.cosmetics ~= nil then
						for _, cosmeticId in product.grants.cosmetics do
							expect(MonetisationData.cosmetics[cosmeticId]).to.be.ok()
						end
					end
				end
			end
		)

		it("aucun ProductId réel n'est inventé dans le catalogue", function()
			for _, product in MonetisationData.products do
				expect(product.productId).to.equal(nil)
			end
		end)

		it("chaque description tient en 140 caractères au plus", function()
			for _, product in MonetisationData.products do
				expect(utf8.len(product.description) <= 140).to.equal(true)
				expect(#product.title > 0).to.equal(true)
			end
		end)
	end)

	describe("grant", function()
		it("accorde un game pass et le marque possédé", function()
			local state = grantOk(Entitlements.empty(), "inventaire_plus")
			expect(Entitlements.has(state, "inventaire_plus")).to.equal(true)
		end)

		it("refuse un produit inconnu sans toucher à l'état", function()
			local before = Entitlements.empty()
			local ok, reason = Entitlements.grant(before, "produit_inexistant")
			expect(ok).to.equal(false)
			expect(string.find(reason, "produit inconnu", 1, true)).to.be.ok()
			expect(count(before.owned)).to.equal(0)
		end)

		it("ne modifie jamais l'état reçu", function()
			local before = Entitlements.empty()
			grantOk(before, "onglet_boutique")
			expect(Entitlements.has(before, "onglet_boutique")).to.equal(false)
		end)

		it("est idempotent : acheter deux fois ne change rien", function()
			local once = grantOk(Entitlements.empty(), "inventaire_plus")
			local twice = grantOk(once, "inventaire_plus")
			expect(Entitlements.serialize(twice)).to.equal(Entitlements.serialize(once))
			expect(Entitlements.inventoryBonus(twice)).to.equal(20)
		end)

		it("exige une saison pour un passe de saison", function()
			local ok, reason = Entitlements.grant(Entitlements.empty(), "passe_saison")
			expect(ok).to.equal(false)
			expect(string.find(reason, "saison requise", 1, true)).to.be.ok()
		end)

		it("refuse un état corrompu", function()
			local ok = Entitlements.grant(
				{ owned = { ["x y"] = true }, seasons = {}, cosmetics = {} },
				"aura_cendre"
			)
			expect(ok).to.equal(false)
		end)
	end)

	describe("passe de saison", function()
		it("hasSeasonPremium ne vaut que pour la saison achetée", function()
			local state = grantOk(Entitlements.empty(), "passe_saison", "saison1")
			expect(Entitlements.hasSeasonPremium(state, "saison1")).to.equal(true)
			expect(Entitlements.hasSeasonPremium(state, "saison2")).to.equal(false)
		end)

		it("has pour le passe de saison vaut dès qu'une saison est achetée", function()
			expect(Entitlements.has(Entitlements.empty(), "passe_saison")).to.equal(false)
			local state = grantOk(Entitlements.empty(), "passe_saison", "saison3")
			expect(Entitlements.has(state, "passe_saison")).to.equal(true)
		end)

		it("ne donne aucun bonus d'emplacement au passe de saison", function()
			local state = grantOk(Entitlements.empty(), "passe_saison", "saison1")
			expect(Entitlements.inventoryBonus(state)).to.equal(0)
		end)
	end)

	describe("bonus de confort", function()
		it("inventaire : 20 emplacements avec le passe d'inventaire, 0 sans", function()
			expect(Entitlements.inventoryBonus(Entitlements.empty())).to.equal(0)
			expect(Entitlements.inventoryBonus(grantOk(Entitlements.empty(), "inventaire_plus"))).to.equal(
				20
			)
		end)

		it("tenues : un emplacement de sauvegarde en plus avec son passe", function()
			local state = grantOk(Entitlements.empty(), "tenues_supplementaires")
			expect(Entitlements.saveSlotBonus(state)).to.equal(1)
			expect(Entitlements.saveSlotBonus(Entitlements.empty())).to.equal(0)
		end)

		it("onglet de boutique et bannière de guilde suivent leur passe", function()
			local state = grantOk(Entitlements.empty(), "onglet_boutique")
			expect(Entitlements.hasShopTab(state)).to.equal(true)
			expect(Entitlements.hasGuildBanner(state)).to.equal(false)
			state = grantOk(state, "banniere_guilde")
			expect(Entitlements.hasGuildBanner(state)).to.equal(true)
		end)

		it("un cosmétique de produit apparaît dans la liste des cosmétiques", function()
			local state = grantOk(Entitlements.empty(), "teinture_braise")
			local list = Entitlements.cosmetics(state)
			expect(#list).to.equal(1)
			expect(list[1]).to.equal("teinture_braise")
		end)

		it("grantCosmetic débloque un cosmétique de récompense et refuse un inconnu", function()
			local ok, state = Entitlements.grantCosmetic(Entitlements.empty(), "pas_sentier")
			expect(ok).to.equal(true)
			expect(Entitlements.cosmetics(state)[1]).to.equal("pas_sentier")
			local refused = Entitlements.grantCosmetic(Entitlements.empty(), "cosmetique_inconnu")
			expect(refused).to.equal(false)
		end)
	end)

	describe("sérialisation", function()
		it("un état vide survit à un aller-retour", function()
			local text = Entitlements.serialize(Entitlements.empty())
			local decoded = Entitlements.deserialize(text)
			expect(decoded).to.be.ok()
			expect(Entitlements.serialize(decoded)).to.equal(text)
		end)

		it("un état riche survit à un aller-retour identique", function()
			local state = grantOk(Entitlements.empty(), "inventaire_plus")
			state = grantOk(state, "teinture_glace")
			state = grantOk(state, "passe_saison", "saison2")
			local text = Entitlements.serialize(state)
			expect(Entitlements.serialize(Entitlements.deserialize(text))).to.equal(text)
		end)

		it("l'ordre d'achat n'influe pas sur la chaîne produite", function()
			local a = grantOk(grantOk(Entitlements.empty(), "aura_cendre"), "pas_brume")
			local b = grantOk(grantOk(Entitlements.empty(), "pas_brume"), "aura_cendre")
			expect(Entitlements.serialize(a)).to.equal(Entitlements.serialize(b))
		end)

		it("rejette un texte mal formé", function()
			expect(Entitlements.deserialize("n'importe quoi")).to.equal(nil)
			expect(Entitlements.deserialize("v2;o=;s=;c=")).to.equal(nil)
			expect(Entitlements.deserialize(42)).to.equal(nil)
		end)

		it("rejette un identifiant contenant un caractère interdit", function()
			expect(Entitlements.deserialize("v1;o=a b;s=;c=")).to.equal(nil)
		end)

		it("écarte silencieusement un produit retiré du catalogue", function()
			local decoded = Entitlements.deserialize("v1;o=produit_retire,inventaire_plus;s=;c=")
			expect(decoded).to.be.ok()
			expect(Entitlements.has(decoded, "inventaire_plus")).to.equal(true)
			expect(count(decoded.owned)).to.equal(1)
		end)

		it("ne décode jamais une chaîne de plus de 64 caractères par identifiant", function()
			local long = string.rep("a", 65)
			expect(Entitlements.deserialize("v1;o=" .. long .. ";s=;c=")).to.equal(nil)
		end)
	end)
end
