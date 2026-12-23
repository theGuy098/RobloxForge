--!nocheck
-- Butin et économie (PD §15.1 et §16.2), à graine fixe.
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Loot = Loader.load("logic", "Loot")
local Melt = Loader.load("logic", "Melt")
local Repair = Loader.load("logic", "Repair")
local ItemStats = Loader.load("logic", "ItemStats")
local Stats = Loader.load("logic", "Stats")
local ProgressionData = Loader.load("data", "ProgressionData")
local ArmorData = Loader.load("data", "ArmorData")
local WeaponCatalog = Loader.load("data", "WeaponCatalog")
local CraftingData = Loader.load("data", "CraftingData")
local MaterialStats1 = Loader.load("data", "MaterialStats1")
local MaterialStats2 = Loader.load("data", "MaterialStats2")
local Crafting = Loader.load("logic", "Crafting")
local MaterialData = Loader.load("data", "MaterialData")
local ConsumableData = Loader.load("data", "ConsumableData")
local CraftRecipeData = Loader.load("data", "CraftRecipeData")
local Bestiary = Loader.load("data", "Bestiary")
local CreatureLoot = Loader.load("logic", "CreatureLoot")
local MaterialDrops = Loader.load("data", "MaterialDrops")
local crafting = Crafting.new(CraftingData, MaterialData, ConsumableData, CraftRecipeData)

-- Écus que rapporte, en moyenne, la vente aux PNJ des matériaux d'un monstre ordinaire de ce niveau : drops
-- uniques de l'espèce, matériau de silhouette et essence (mêmes règles que LootService.monsterDrop), prix
-- réellement touché (Crafting.sellPrice). Moyenne sur les espèces des zones qui couvrent ce niveau.
local TIER_SIZE = 25
local MAX_TIER = 8
local function monsterSaleAverage(level)
	local tier = math.clamp(math.ceil(level / TIER_SIZE), 1, MAX_TIER)
	local silhouettes, essences = {}, {}
	for _, material in MaterialData.materials do
		if material.source == "monstre" and material.animal then
			silhouettes[material.animal] = silhouettes[material.animal] or {}
			table.insert(silhouettes[material.animal], material)
		elseif material.source == "monstre" and material.family == "essence" then
			table.insert(essences, material)
		end
	end
	local function meanPrice(pool)
		local total = 0
		for _, material in pool do
			total += crafting.sellPrice(material.id)
		end
		return if #pool > 0 then total / #pool else 0
	end
	local sum, count = 0, 0
	-- Au-dessus du dernier niveau couvert, on prend la zone la plus haute (comme tools/lune/mesure_butin_materiaux).
	local top = Bestiary.zones[1]
	for _, zone in Bestiary.zones do
		if zone.maxLevel > top.maxLevel then
			top = zone
		end
	end
	for _, zone in Bestiary.zones do
		if
			(level >= zone.minLevel and level <= zone.maxLevel)
			or (level > top.maxLevel and zone == top)
		then
			for _, species in zone.species do
				local sale = 0
				for _, drop in MaterialDrops.bySpecies[species.id] or {} do
					sale += drop[2] * (drop[3] + drop[4]) / 2 * crafting.sellPrice(drop[1])
				end
				local pool = {}
				for _, material in silhouettes[species.silhouette] or {} do
					if CreatureLoot.genericFits(material.level, tier) then
						table.insert(pool, material)
					end
				end
				-- Quantité de silhouette : 1 ou 2, soit 1,5 en moyenne.
				sale += CreatureLoot.GENERIC_CHANCE * 1.5 * meanPrice(pool)
				local essencePool = {}
				for _, material in essences do
					if material.level <= tier then
						table.insert(essencePool, material)
					end
				end
				sale += CreatureLoot.ESSENCE_CHANCE * meanPrice(essencePool)
				sum += sale
				count += 1
			end
		end
	end
	return sum / count
end

local stats =
	Stats.new(ProgressionData.stats, ProgressionData.advancements, ProgressionData.economy)
local ctx = {
	weapons = WeaponCatalog.weapons,
	categories = WeaponCatalog.categories,
	armor = ArmorData.pieces,
	materials = {},
}

local function seeded(seed)
	local state = seed
	return function()
		state = (state * 48271) % 2147483647
		return state / 2147483647
	end
end

local function valueOf(id)
	local row = MaterialStats1[id] or MaterialStats2[id]
	return row[9]
end

-- Des centaines d'heures de chasse : les objets trouvés sont fondus et les matériaux vendus au marchand ;
-- les écus paient une réparation par heure, le reste achète des objets d'artisan (1 h 30 de revenu).
local function simulate(level, hours, rng)
	local found, bought, income, purse = 0, 0, 0, 0
	for _ = 1, hours do
		local earned = stats.hourlyIncome(level)
		for _ = 1, 60 * ProgressionData.xp.monstersPerMinute do
			local drop = Loot.monsterEquipment(ctx, level, level, rng)
			if drop then
				found += 1
				local item = { itemLevel = drop.itemLevel, rarity = drop.rarity }
				for _, entry in Melt.quote(item, "arme", 0) do
					earned += valueOf(entry.material) * CraftingData.npcSellRatio * entry.max
				end
			end
		end
		income += earned
		purse += earned
		local worn = { itemLevel = level, rarity = "commun", durability = 90, damaged = false }
		purse -= 4 * Repair.quote(worn, { kind = "npc" }).price
		local price = 1.5 * Repair.hourlyIncome(level)
		while purse >= price do
			purse -= price
			bought += 1
		end
		assert(purse >= 0, "bourse négative")
	end
	return found / (found + bought), income / hours
end

return function()
	describe("butin", function()
		it("la rareté du butin suit sa propre table, sans la forge", function()
			local rng = seeded(5)
			local counts = { commun = 0, rare = 0, epique = 0, legendaire = 0 }
			for _ = 1, 100000 do
				counts[Loot.rollRarity("monster", rng)] += 1
			end
			expect(counts.commun > 95000 and counts.commun < 97000).to.equal(true)
			expect(counts.legendaire < 40).to.equal(true)
		end)

		it("un monstre ordinaire ne donne pas au-dessus de son niveau", function()
			local rng = seeded(9)
			local seen = 0
			for _ = 1, 200000 do
				local drop = Loot.monsterEquipment(ctx, 200, 30, rng)
				if drop then
					seen += 1
					expect(drop.itemLevel <= 30).to.equal(true)
				end
			end
			expect(seen > 200 and seen < 450).to.equal(true)
		end)

		it("à niveau et rareté égaux, l'objet fabriqué est meilleur", function()
			for _, rarity in ItemStats.rarityOrder do
				local power = ItemStats.power(30, rarity, 10)
				expect(
					power * ItemStats.itemBonus({ smithName = "K" })
						> power * ItemStats.itemBonus({})
				).to.equal(true)
			end
		end)

		-- Le revenu d'une heure de chasse = or direct des monstres + vente de leurs matériaux aux PNJ : sans
		-- la seconde part, un dépassement (x3 avant le réglage) passait inaperçu.
		it(
			"la vente des matériaux de monstres compte : le revenu total reste proche du §16.2",
			function()
				if game ~= nil then
					return
				end
				local fs = (require :: any)("@lune/fs")
				local serde = (require :: any)("@lune/serde")
				local params = serde.decode("json", fs.readFile("simulations/params.json"))
				local tolerance = params.prix_reference.tolerance_butin
				local perHour = 60 * ProgressionData.xp.monstersPerMinute
				for key, target in params.prix_reference.revenu_horaire_cible do
					local level = tonumber(key)
					local gold = stats.hourlyIncome(level)
						* ProgressionData.economy.monsterGoldFactor
					local sale = monsterSaleAverage(level) * perHour
					local total = gold + sale
					expect(math.abs(total / target - 1) <= tolerance).to.equal(true)
					-- Et la vente seule ne dépasse plus le revenu visé.
					expect(sale < target).to.equal(true)
				end
			end
		)

		it("simulation : moitié monstres, moitié artisans, revenu proche du §16.2", function()
			local rng = seeded(2026)
			for _, row in { { 10, 450 }, { 30, 750 }, { 60, 1200 }, { 100, 1800 }, { 200, 3300 } } do
				local share, perHour = simulate(row[1], 400, rng)
				expect(share > 0.4 and share < 0.6).to.equal(true)
				expect(perHour >= row[2] and perHour <= row[2] * 1.1).to.equal(true)
			end
		end)
	end)
end
