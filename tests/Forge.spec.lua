--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Forge = Loader.load("logic", "Forge")
local EquipmentData = Loader.load("data", "EquipmentData")
local Smithing = Loader.load("logic", "Smithing")

local forge = Forge.new(EquipmentData)

-- Générateur déterministe (congruentiel linéaire) pour des tests reproductibles.
local function makeRng(seed)
	local state = seed
	return function()
		state = (state * 1103515245 + 12345) % 2147483648
		return state / 2147483648
	end
end

local function counter()
	local n = 0
	return function()
		n += 1
		return "item" .. n
	end
end

local recipe = {
	id = "r1",
	level = 1,
	materialLevel = 10,
	inputs = { { material = "fer", count = 3 } },
	outputId = "epee_001",
}

local function newState(iron)
	return { forgeLevel = 0, forgeXp = 0, materials = { fer = iron }, items = {} }
end

local function options(rng, onFailure)
	return {
		rng = rng,
		newId = counter(),
		classBonus = 0,
		specialization = 0,
		statScore = 0,
		affinity = 1,
		onFailure = onFailure or "salvage",
	}
end

return function()
	describe("rareté", function()
		it("les poids somment 1 et reprennent les taux de base à forge 0", function()
			local w = forge.rarityWeights(0)
			local sum = 0
			for _, rarity in EquipmentData.rarityOrder do
				sum += w[rarity]
			end
			expect(math.abs(sum - 1) < 1e-12).to.equal(true)
			expect(math.abs(w.rare - 0.008) < 1e-12).to.equal(true)
			expect(math.abs(w.legendaire - 0.0001) < 1e-12).to.equal(true)
		end)

		it("les raretés hautes augmentent avec la forge", function()
			local previous = forge.rarityWeights(0)
			for _, level in { 25, 50, 100, 200, 400 } do
				local w = forge.rarityWeights(level)
				for _, rarity in { "rare", "epique", "legendaire" } do
					expect(w[rarity] > previous[rarity]).to.equal(true)
				end
				previous = w
			end
		end)

		it("plafonne à ×3, ×6, ×11 en théorie", function()
			local w = forge.rarityWeights(1e9)
			expect(math.abs(w.rare / 0.008 - 3) < 1e-3).to.equal(true)
			expect(math.abs(w.epique / 0.0019 - 6) < 1e-3).to.equal(true)
			expect(math.abs(w.legendaire / 0.0001 - 11) < 1e-3).to.equal(true)
		end)

		it("le tirage suit les poids (Monte Carlo, 200 000 tirages)", function()
			local rng = makeRng(42)
			local counts = { commun = 0, rare = 0, epique = 0, legendaire = 0 }
			local n = 200000
			for _ = 1, n do
				local rarity = forge.rollRarity(100, rng)
				counts[rarity] += 1
			end
			local w = forge.rarityWeights(100)
			expect(math.abs(counts.commun / n - w.commun) < 0.005).to.equal(true)
			expect(math.abs(counts.rare / n - w.rare) < 0.003).to.equal(true)
		end)
	end)

	describe("niveau, puissance et progression", function()
		it("niveau d'objet = (2 x matériaux + forge) / 3, arrondi vers le bas", function()
			expect(forge.itemLevel(10, 0)).to.equal(6)
			expect(forge.itemLevel(30, 30)).to.equal(30)
			expect(forge.itemLevel(1, 0)).to.equal(0)
		end)

		it("la puissance suit la rareté", function()
			expect(forge.itemPower(1, "commun")).to.equal(20)
			expect(math.abs(forge.itemPower(1, "legendaire") - 34) < 1e-9).to.equal(true)
			expect(forge.itemPower(21, "commun")).to.equal(40)
		end)

		it("l'XP de forge suit niveau x coefficient de rareté", function()
			expect(forge.xpForItem(10, "commun")).to.equal(10)
			expect(forge.xpForItem(10, "legendaire")).to.equal(1250)
		end)

		it("addForgeXp enchaîne plusieurs niveaux et conserve le reste", function()
			local level, xp, gained = forge.addForgeXp(0, 0, 10000)
			expect(gained > 3).to.equal(true)
			expect(level).to.equal(gained)
			expect(xp < forge.xpToNext(level)).to.equal(true)
		end)
	end)

	describe("échec", function()
		it("reste borné entre le minimum et le maximum", function()
			expect(forge.failureChance(10000, 1, 1, 1)).to.equal(EquipmentData.forge.failureMin)
			expect(forge.failureChance(0, 10000, 0, 1)).to.equal(EquipmentData.forge.failureMax)
		end)

		it("baisse avec la forge et les stats", function()
			local base = forge.failureChance(0, 1, 0, 1)
			expect(forge.failureChance(50, 1, 0, 1) < base).to.equal(true)
			expect(forge.failureChance(0, 1, 1, 1) < base).to.equal(true)
			expect(forge.failureChance(0, 1, 1, 0) == base).to.equal(true)
		end)
	end)

	describe("fabrication", function()
		it("refuse sans matériaux, sans rien consommer ni créer", function()
			local state = newState(2)
			local result = forge.craft(state, recipe, options(makeRng(1)))
			expect(result.ok).to.equal(false)
			expect(result.reason).to.equal("missing_materials")
			expect(state.materials.fer).to.equal(2)
			expect(next(state.items)).to.equal(nil)
		end)

		it("crée un objet unique et consomme exactement les matériaux", function()
			local state = newState(30)
			local opts = options(function()
				return 0.99
			end)
			local result = forge.craft(state, recipe, opts)
			expect(result.ok).to.equal(true)
			expect(result.failed).to.equal(false)
			expect(state.materials.fer).to.equal(27)
			expect(state.items[result.itemId].defId).to.equal("epee_001")
			expect(state.items[result.itemId].damaged).to.equal(false)
		end)

		it("un échec en mode « salvage » donne un objet à -40 % sans XP", function()
			local state = newState(30)
			local opts = options(function()
				return 0
			end)
			local result = forge.craft(state, recipe, opts)
			expect(result.failed).to.equal(true)
			expect(result.xpGained).to.equal(0)
			local item = state.items[result.itemId]
			expect(item.damaged).to.equal(true)
			expect(item.rarity).to.equal("commun")
			expect(math.abs(item.power - forge.itemPower(item.itemLevel, "commun") * 0.6) < 1e-9).to.equal(
				true
			)
			expect(state.materials.fer).to.equal(27)
		end)

		it("un échec en mode « lose » perd 40 % des matériaux et ne crée rien", function()
			local state = newState(30)
			local opts = options(function()
				return 0
			end, "lose")
			local result = forge.craft(state, recipe, opts)
			expect(result.failed).to.equal(true)
			expect(result.itemId).to.equal(nil)
			expect(next(state.items)).to.equal(nil)
			expect(state.materials.fer).to.equal(30 - 2)
		end)

		it("jamais d'identifiant dupliqué après 1000 fabrications", function()
			local state = newState(100000)
			local opts = options(makeRng(7))
			local ids = {}
			for _ = 1, 1000 do
				local result = forge.craft(state, recipe, opts)
				expect(result.ok).to.equal(true)
				if result.itemId ~= nil then
					expect(ids[result.itemId]).to.equal(nil)
					ids[result.itemId] = true
				end
			end
			local created = 0
			for _ in state.items do
				created += 1
			end
			expect(created > 500).to.equal(true)
		end)

		it("un forgeron de haut niveau produit plus de raretés hautes", function()
			local function highShare(forgeLevel)
				local rng = makeRng(99)
				local state =
					{ forgeLevel = forgeLevel, forgeXp = 0, materials = { fer = 1e9 }, items = {} }
				local high = 0
				local total = 0
				local opts = options(rng)
				for _ = 1, 20000 do
					local result = forge.craft(state, recipe, opts)
					if result.item ~= nil and not result.item.damaged then
						total += 1
						if result.item.rarity ~= "commun" then
							high += 1
						end
					end
					state.forgeLevel = forgeLevel
				end
				return high / total
			end
			expect(highShare(400) > highShare(0)).to.equal(true)
		end)

		it("l'XP de forge fait monter le niveau", function()
			local state = newState(1e9)
			local opts = options(function()
				return 0.99
			end)
			for _ = 1, 50 do
				forge.craft(state, recipe, opts)
			end
			expect(state.forgeLevel >= 1).to.equal(true)
		end)
	end)
	describe("forge libre : lecture des matériaux", function()
		it("fusionne les doublons en un total par matériau", function()
			local list = Smithing.parseMaterials("fer:5,fer:5")
			expect(#list).to.equal(1)
			expect(list[1].id).to.equal("fer")
			expect(list[1].count).to.equal(10)
		end)

		it("un doublon dépassant le stock est refusé sans rien retirer", function()
			-- Même contrôle que ForgeService : total agrégé comparé au stock, avant toute soustraction.
			local stock = { fer = 5 }
			local list = Smithing.parseMaterials("fer:5,fer:5")
			local enough = true
			for _, entry in list do
				if (stock[entry.id] or 0) < entry.count then
					enough = false
				end
			end
			expect(enough).to.equal(false)
			expect(stock.fer).to.equal(5)
		end)

		it("garde l'ordre et refuse toujours un texte invalide ou trop gros", function()
			local list = Smithing.parseMaterials("b:1,a:2,b:3")
			expect(#list).to.equal(2)
			expect(list[1].id).to.equal("b")
			expect(list[1].count).to.equal(4)
			expect(list[2].id).to.equal("a")
			expect(Smithing.parseMaterials("fer:30,fer:30")).to.equal(nil)
			expect(Smithing.parseMaterials("fer")).to.equal(nil)
		end)
	end)

	describe("bonus de classe", function()
		it(
			"donne +60 au forgeur légendaire de domaine tout et rien à une classe de combat",
			function()
				local classes = Loader.load("logic", "Classes").new(
					Loader.load("data", "ClassData"),
					Loader.load("data", "ProgressionData").stats.affinity
				)
				expect(forge.classBonus(classes.forgeBonusKind("forgeur_des_sceaux"))).to.equal(60)
				expect(forge.classBonus(classes.forgeBonusKind("forgeron"))).to.equal(10)
				expect(forge.classBonus(classes.forgeBonusKind("briseur_de_sceaux"))).to.equal(0)
				expect(forge.classBonus("inconnu")).to.equal(0)
			end
		)
	end)
end
