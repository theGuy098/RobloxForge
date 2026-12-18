--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Enchanting = Loader.load("logic", "Enchanting")
local EnchantData = Loader.load("data", "EnchantData")
local MaterialData = Loader.load("data", "MaterialData")
local ProgressionData = Loader.load("data", "ProgressionData")

-- Objet de test : une arme épique de niveau 20, sans gemme ni rune.
local function newItem(overrides)
	local item = {
		defId = "epee_test",
		itemLevel = 20,
		rarity = "epique",
		power = 10,
		damaged = false,
		sockets = {},
	}
	for key, value in overrides or {} do
		item[key] = value
	end
	return item
end

-- Inventaire assez garni pour payer n'importe quel coût des données.
local function richInventory()
	local inventory = {}
	for _, gem in EnchantData.gems do
		inventory[gem.id] = 10
		for _, line in gem.cost do
			inventory[line.id] = 50
		end
	end
	for _, rune in EnchantData.runes do
		for _, line in rune.cost do
			inventory[line.id] = 50
		end
	end
	return inventory
end

local function countOf(inventory, id)
	return inventory[id] or 0
end

return function()
	describe("EnchantData", function()
		it("contient au moins 24 gemmes et runes distinctes", function()
			local seen = {}
			local total = 0
			for _, list in { EnchantData.gems, EnchantData.runes } do
				for _, entry in list do
					seen[entry.id] = true
					total += 1
				end
			end
			local distinct = 0
			for _ in seen do
				distinct += 1
			end
			expect(distinct >= 24).to.be.ok()
			expect(distinct).to.equal(total)
		end)

		it("utilise uniquement des noms de stats de ProgressionData", function()
			local known = {}
			for _, name in ProgressionData.stats.names do
				known[name] = true
			end
			for _, gem in EnchantData.gems do
				expect(known[gem.stat]).to.equal(true)
			end
			for _, rune in EnchantData.runes do
				expect(known[rune.stat]).to.equal(true)
			end
		end)

		it("a des identifiants de matériaux réels pour tous les coûts", function()
			local real = {}
			for _, material in MaterialData.materials do
				real[material.id] = true
			end
			for _, gem in EnchantData.gems do
				for _, line in gem.cost do
					expect(real[line.id]).to.equal(true)
				end
			end
			for _, rune in EnchantData.runes do
				for _, line in rune.cost do
					expect(real[line.id]).to.equal(true)
				end
			end
		end)

		it("définit 5 tiers dont les poids somment à 1", function()
			expect(#EnchantData.tiers).to.equal(5)
			local sum = 0
			for _, tier in EnchantData.tiers do
				sum += tier.weight
			end
			expect(math.abs(sum - 1) < 1e-9).to.be.ok()
		end)

		it("garde la chance de base sous le plafond de pitié", function()
			for _, rune in EnchantData.runes do
				expect(rune.chance < EnchantData.pity.cap).to.be.ok()
			end
		end)
	end)

	describe("Enchanting.slotsFor", function()
		it("donne 1 emplacement à une arme commune de bas niveau", function()
			expect(Enchanting.slotsFor(newItem({ rarity = "commun", itemLevel = 10 }))).to.equal(1)
		end)
		it("donne 2 emplacements à une arme épique de bas niveau", function()
			expect(Enchanting.slotsFor(newItem({ rarity = "epique", itemLevel = 20 }))).to.equal(2)
		end)
		it("ajoute un emplacement à partir du niveau 40", function()
			expect(Enchanting.slotsFor(newItem({ rarity = "commun", itemLevel = 40 }))).to.equal(2)
		end)
		it("plafonne à 3 emplacements pour une légendaire de haut niveau", function()
			expect(Enchanting.slotsFor(newItem({ rarity = "legendaire", itemLevel = 50 }))).to.equal(
				3
			)
		end)
	end)

	describe("Enchanting.socket", function()
		it("sertit une gemme dans un emplacement libre", function()
			local inv = richInventory()
			local result =
				Enchanting.socket(newItem(), { id = "gemme_taillee_rubis_taille", tier = 2 }, inv)
			expect(result.ok).to.equal(true)
			expect(#result.item.sockets).to.equal(1)
			expect(result.item.sockets[1].tier).to.equal(2)
		end)
		it("ne modifie pas l'objet d'origine", function()
			local item = newItem()
			Enchanting.socket(item, { id = "gemme_taillee_rubis_taille" }, richInventory())
			expect(#item.sockets).to.equal(0)
		end)
		it("consomme la gemme et le coût de sertissage", function()
			local inv = richInventory()
			local gem = EnchantData.gems[1]
			local before = countOf(inv, gem.id)
			local cost = countOf(inv, gem.cost[1].id)
			Enchanting.socket(newItem(), { id = gem.id }, inv)
			expect(countOf(inv, gem.id)).to.equal(before - 1)
			expect(countOf(inv, gem.cost[1].id)).to.equal(cost - gem.cost[1].count)
		end)
		it("refuse une gemme inconnue", function()
			local result = Enchanting.socket(newItem(), { id = "gemme_inventee" }, richInventory())
			expect(result.ok).to.equal(false)
			expect(result.reason).to.equal("unknown_gem")
		end)
		it("refuse un tier hors de 1 à 5", function()
			local result = Enchanting.socket(
				newItem(),
				{ id = "gemme_taillee_rubis_taille", tier = 6 },
				richInventory()
			)
			expect(result.reason).to.equal("invalid_tier")
		end)
		it("refuse un tier décimal ou NaN", function()
			expect(
				Enchanting.socket(
					newItem(),
					{ id = "gemme_taillee_rubis_taille", tier = 2.5 },
					richInventory()
				).reason
			).to.equal("invalid_tier")
			expect(
				Enchanting.socket(
					newItem(),
					{ id = "gemme_taillee_rubis_taille", tier = 0 / 0 },
					richInventory()
				).reason
			).to.equal("invalid_tier")
		end)
		it("refuse quand tous les emplacements sont pris", function()
			local item = newItem({ rarity = "commun", itemLevel = 10 })
			local inv = richInventory()
			local first = Enchanting.socket(item, { id = "gemme_taillee_rubis_taille" }, inv)
			local second =
				Enchanting.socket(first.item, { id = "gemme_taillee_saphir_taille" }, inv)
			expect(second.reason).to.equal("no_free_slot")
		end)
		it("refuse deux gemmes du même type sur un objet", function()
			local inv = richInventory()
			local first = Enchanting.socket(newItem(), { id = "gemme_taillee_rubis_taille" }, inv)
			local second = Enchanting.socket(first.item, { id = "gemme_taillee_rubis_taille" }, inv)
			expect(second.reason).to.equal("duplicate_gem")
		end)
		it("refuse sans rien consommer si le stock manque", function()
			local inv = {}
			local result = Enchanting.socket(newItem(), { id = "gemme_taillee_rubis_taille" }, inv)
			expect(result.reason).to.equal("missing_materials")
			expect(next(inv)).to.equal(nil)
		end)
		it("refuse un objet abîmé", function()
			local result = Enchanting.socket(
				newItem({ damaged = true }),
				{ id = "gemme_taillee_rubis_taille" },
				richInventory()
			)
			expect(result.reason).to.equal("damaged_item")
		end)
	end)

	describe("Enchanting.unsocket", function()
		it("retire la gemme du bon emplacement", function()
			local inv = richInventory()
			local a = Enchanting.socket(newItem(), { id = "gemme_taillee_rubis_taille" }, inv)
			local b = Enchanting.socket(a.item, { id = "gemme_taillee_saphir_taille" }, inv)
			local result = Enchanting.unsocket(b.item, 1, inv)
			expect(result.ok).to.equal(true)
			expect(#result.item.sockets).to.equal(1)
			expect(result.item.sockets[1].id).to.equal("gemme_taillee_saphir_taille")
		end)
		it("rend une partie du coût de sertissage, au moins 1 par matériau", function()
			local inv = richInventory()
			local socketed =
				Enchanting.socket(newItem(), { id = "gemme_taillee_rubis_taille" }, inv)
			local before = countOf(inv, "lingot_lingot_d_acier")
			local result = Enchanting.unsocket(socketed.item, 1, inv)
			expect(countOf(inv, "lingot_lingot_d_acier")).to.equal(before + 1)
			expect(#result.refund).to.equal(1)
		end)
		it("refuse un emplacement inexistant", function()
			expect(Enchanting.unsocket(newItem(), 1, richInventory()).reason).to.equal(
				"invalid_slot"
			)
		end)
		it("refuse un index non entier", function()
			local inv = richInventory()
			local socketed =
				Enchanting.socket(newItem(), { id = "gemme_taillee_rubis_taille" }, inv)
			expect(Enchanting.unsocket(socketed.item, 1.5, inv).reason).to.equal("invalid_slot")
		end)
	end)

	describe("Enchanting.apply", function()
		it("refuse une rune inconnue", function()
			expect(Enchanting.apply(newItem(), "rune_fantome", 0.1, richInventory()).reason).to.equal(
				"unknown_enchant"
			)
		end)
		it("refuse un jet hors de [0, 1[", function()
			expect(Enchanting.apply(newItem(), "rune_gel", 1, richInventory()).reason).to.equal(
				"invalid_roll"
			)
			expect(Enchanting.apply(newItem(), "rune_gel", -0.1, richInventory()).reason).to.equal(
				"invalid_roll"
			)
		end)
		it("réussit quand le jet est sous la chance", function()
			local result = Enchanting.apply(newItem(), "rune_gel", 0.01, richInventory())
			expect(result.success).to.equal(true)
			expect(result.item.enchant.id).to.equal("rune_gel")
		end)
		it("ne détruit jamais l'objet sur échec", function()
			local result = Enchanting.apply(newItem(), "rune_gel", 0.99, richInventory())
			expect(result.ok).to.equal(true)
			expect(result.success).to.equal(false)
			expect(result.item).to.never.equal(nil)
		end)
		it("paie le coût même en cas d'échec", function()
			local inv = richInventory()
			local rune = Enchanting.findRune("rune_gel")
			local before = countOf(inv, rune.cost[1].id)
			Enchanting.apply(newItem(), "rune_gel", 0.99, inv)
			expect(countOf(inv, rune.cost[1].id)).to.equal(before - rune.cost[1].count)
		end)
		it("augmente la pitié après un échec", function()
			local result = Enchanting.apply(newItem(), "rune_gel", 0.99, richInventory())
			expect(result.item.enchantPity).to.equal(1)
		end)
		it("remet la pitié à zéro après une réussite", function()
			local item = newItem({ enchantPity = 3 })
			local result = Enchanting.apply(item, "rune_gel", 0.01, richInventory())
			expect(result.item.enchantPity).to.equal(0)
		end)
		it("la chance augmente avec la pitié, sans dépasser le plafond", function()
			local rune = Enchanting.findRune("rune_gel")
			expect(Enchanting.chanceFor(rune, 1) > Enchanting.chanceFor(rune, 0)).to.be.ok()
			expect(Enchanting.chanceFor(rune, 100)).to.equal(EnchantData.pity.cap)
		end)
		it("un jet juste sous la chance donne le tier le plus élevé", function()
			local rune = Enchanting.findRune("rune_gel")
			local result =
				Enchanting.apply(newItem(), "rune_gel", rune.chance - 1e-9, richInventory())
			expect(result.tier).to.equal(5)
		end)
		it("un jet nul donne le tier le plus bas", function()
			local result = Enchanting.apply(newItem(), "rune_gel", 0, richInventory())
			expect(result.tier).to.equal(1)
		end)
		it("refuse de poser la même rune deux fois", function()
			local item = newItem({ enchant = { id = "rune_gel", tier = 1 } })
			expect(Enchanting.apply(item, "rune_gel", 0.01, richInventory()).reason).to.equal(
				"already_enchanted"
			)
		end)
		it("remplacer une rune coûte plus cher", function()
			local rune = Enchanting.findRune("rune_gel")
			local item = newItem({ enchant = { id = "rune_tempete", tier = 1 } })
			local inv = richInventory()
			local before = countOf(inv, rune.cost[1].id)
			Enchanting.apply(item, "rune_gel", 0.01, inv)
			local expected = math.ceil(rune.cost[1].count * EnchantData.replaceCostMultiplier)
			expect(countOf(inv, rune.cost[1].id)).to.equal(before - expected)
		end)
		it("garde l'ancienne rune si le remplacement échoue", function()
			local item = newItem({ enchant = { id = "rune_tempete", tier = 2 } })
			local result = Enchanting.apply(item, "rune_gel", 0.99, richInventory())
			expect(result.item.enchant.id).to.equal("rune_tempete")
			expect(result.item.enchant.tier).to.equal(2)
		end)
		it("refuse sans payer si le stock manque", function()
			local inv = {}
			local result = Enchanting.apply(newItem(), "rune_gel", 0.01, inv)
			expect(result.reason).to.equal("missing_materials")
			expect(next(inv)).to.equal(nil)
		end)
		it("refuse un objet abîmé", function()
			expect(
				Enchanting.apply(newItem({ damaged = true }), "rune_gel", 0.01, richInventory()).reason
			).to.equal("damaged_item")
		end)
		it("est déterministe pour un jet donné", function()
			local a = Enchanting.apply(newItem(), "rune_sylve", 0.42, richInventory())
			local b = Enchanting.apply(newItem(), "rune_sylve", 0.42, richInventory())
			expect(a.success).to.equal(b.success)
			expect(a.tier).to.equal(b.tier)
		end)
	end)

	describe("Enchanting.statBonus", function()
		it("est vide pour un objet sans gemme ni rune", function()
			local bonus = Enchanting.statBonus(newItem())
			expect(next(bonus)).to.equal(nil)
		end)
		it("additionne la rune et la gemme sur la même stat", function()
			local inv = richInventory()
			local socketed =
				Enchanting.socket(newItem(), { id = "gemme_taillee_rubis_taille", tier = 1 }, inv)
			local item = Enchanting.apply(socketed.item, "rune_brasier", 0.01, inv).item
			local bonus = Enchanting.statBonus(item)
			expect(bonus.Intelligence > 0.03).to.be.ok()
		end)
		it("plafonne chaque stat à maxStatBonus", function()
			-- Quatre rubis au tier 5 plus la rune de feu au tier 5 dépassent 30 % : le total doit être plafonné.
			-- (statBonus ne compte pas les emplacements : c'est Enchanting.socket qui les limite.)
			local sockets = {}
			for _ = 1, 4 do
				table.insert(sockets, { id = "gemme_taillee_rubis_taille", tier = 5 })
			end
			local item = newItem({ enchant = { id = "rune_brasier", tier = 5 }, sockets = sockets })
			local bonus = Enchanting.statBonus(item)
			expect(bonus.Intelligence).to.equal(EnchantData.maxStatBonus)
		end)
		it("grandit avec le tier", function()
			local low = Enchanting.statBonus(
				newItem({ sockets = { { id = "gemme_taillee_rubis_taille", tier = 1 } } })
			)
			local high = Enchanting.statBonus(
				newItem({ sockets = { { id = "gemme_taillee_rubis_taille", tier = 5 } } })
			)
			expect(high.Intelligence > low.Intelligence).to.be.ok()
		end)
		it("ignore une gemme absente des données", function()
			local bonus =
				Enchanting.statBonus(newItem({ sockets = { { id = "gemme_inconnue", tier = 1 } } }))
			expect(next(bonus)).to.equal(nil)
		end)
		it("ne donne que des stats connues de Stats.lua", function()
			local inv = richInventory()
			local socketed =
				Enchanting.socket(newItem(), { id = "gemme_taillee_rubis_taille" }, inv)
			local bonus = Enchanting.statBonus(socketed.item)
			local known = {}
			for _, name in ProgressionData.stats.names do
				known[name] = true
			end
			for stat in bonus do
				expect(known[stat]).to.equal(true)
			end
		end)
		it("est déterministe", function()
			local item = newItem({ sockets = { { id = "gemme_taillee_saphir_taille", tier = 3 } } })
			expect(Enchanting.statBonus(item).Concentration).to.equal(
				Enchanting.statBonus(item).Concentration
			)
		end)
	end)

	describe("Enchanting.findGem / findRune", function()
		it("retrouve une gemme et une rune par identifiant", function()
			expect(Enchanting.findGem("gemme_taillee_rubis_taille") ~= nil).to.be.ok()
			expect(Enchanting.findRune("rune_gel") ~= nil).to.be.ok()
		end)
		it("renvoie nil pour un identifiant inconnu", function()
			expect(Enchanting.findGem("nope") == nil).to.be.ok()
			expect(Enchanting.findRune("nope") == nil).to.be.ok()
		end)
	end)
end
