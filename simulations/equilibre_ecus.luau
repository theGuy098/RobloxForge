--!nocheck
-- Équilibre des écus : joueurs types sur 30 jours, avec les modules et les données du jeu. Graine fixe.
-- `lune run simulations/equilibre_ecus`. Les COMPORTEMENTS des joueurs (table PROFILS) sont des hypothèses.
local Loader = require("../tests/support/Loader")
local Stats = Loader.load("logic", "Stats")
local Crafting = Loader.load("logic", "Crafting")
local Loot = Loader.load("logic", "Loot")
local Melt = Loader.load("logic", "Melt")
local ChestPlan = Loader.load("logic", "ChestPlan")
local Smithing = Loader.load("logic", "Smithing")
local ProgressionData = Loader.load("data", "ProgressionData")
local MaterialData = Loader.load("data", "MaterialData")
local MaterialDrops = Loader.load("data", "MaterialDrops")
local CraftingData = Loader.load("data", "CraftingData")
local ConsumableData = Loader.load("data", "ConsumableData")
local CraftRecipeData = Loader.load("data", "CraftRecipeData")
local ChestData = Loader.load("data", "ChestData")
local ContinentData = Loader.load("data", "ContinentData")
local ShopData = Loader.load("data", "ShopData")
local EquipmentData = Loader.load("data", "EquipmentData")
local ArmorData = Loader.load("data", "ArmorData")
local WeaponCatalog = Loader.load("data", "WeaponCatalog")
local AtelierData = Loader.load("data", "AtelierData")
local AchievementData = Loader.load("data", "AchievementData")
local HouseData = Loader.load("data", "HouseData")
local BoutiquesData = Loader.load("data", "BoutiquesData")
local PasseursData = Loader.load("data", "PasseursData")
local FactionsVillesData = Loader.load("data", "FactionsVillesData")
local ProjetsGuildeData = Loader.load("data", "ProjetsGuildeData")
local SideQuestData = Loader.load("data", "SideQuestData")

local stats =
	Stats.new(ProgressionData.stats, ProgressionData.advancements, ProgressionData.economy)
local crafting = Crafting.new(CraftingData, MaterialData, ConsumableData, CraftRecipeData)
local H = stats.hourlyIncome

-- Hasard reproductible (MINSTD).
local seed = 20270101
local function rng()
	seed = (seed * 48271) % 2147483647
	return seed / 2147483647
end

-- ------------------------------------------------------------------ Sources ------------------------
-- Valeur de revente moyenne des matériaux lâchés par un monstre ordinaire.
local function dropValue()
	local total, species = 0, 0
	for _, drops in MaterialDrops.bySpecies do
		species += 1
		for _, drop in drops do
			total += drop[2] * (drop[3] + drop[4]) / 2 * crafting.sellPrice(drop[1])
		end
	end
	return total / math.max(1, species)
end
local MONSTER_MATERIALS = dropValue()

local function chestAverage(rarity, level)
	local ecus, materials = 0, 0
	local config = table.clone(ChestData)
	config.rarities = table.clone(ChestData.rarities)
	config.rarities[rarity] = table.clone(ChestData.rarities[rarity])
	config.rarities[rarity].equipChance = 0
	for _ = 1, 400 do
		local reward = Loot.chest(
			config,
			rarity,
			level,
			{ materials = MaterialData.materials },
			function()
				return "commun"
			end,
			rng
		)
		ecus += reward.ecus
		for _, material in reward.materials do
			materials += material.count * crafting.sellPrice(material.id)
		end
	end
	return ecus / 400, materials / 400
end

local spots = ChestPlan.new(ContinentData, ChestData).all()
local chestCount = { commun = 0, rare = 0, epique = 0, legendaire = 0 }
local cityCount = { commun = 0, rare = 0, epique = 0, legendaire = 0 }
local biggestCity = {}
for _, spot in spots do
	chestCount[spot.rarity] += 1
	if spot.kind == "ville" then
		cityCount[spot.rarity] += 1
		local town = string.match(spot.id, "^ville:(.-):%d+$")
		biggestCity[town] = (biggestCity[town] or 0) + 1
	end
end

-- Quêtes : (niveau, écus), dans l'ordre des niveaux.
local quests = {}
local function addQuests(list, fallback)
	for _, quest in list do
		local reward = quest.reward
		if reward and reward.ecus then
			table.insert(quests, { level = quest.level or fallback or 1, ecus = reward.ecus })
		end
	end
end
for _, path in { "histoire/Prologue", "histoire/Chapitre1" } do
	local module = Loader.load("data", path)
	addQuests(module.quests or module.list or module)
end
for index = 2, 8 do
	local module = require("../src/server/histoire/Chapitre" .. index)
	addQuests(module.quests or module.list or module)
end
addQuests(SideQuestData.quests or SideQuestData.list or SideQuestData)
table.sort(quests, function(a, b)
	return a.level < b.level
end)

-- ------------------------------------------------------------------ Boucles ------------------------
local function shopPrice(id)
	return math.max(1, math.floor(crafting.materialValue(id) * ShopData.materialMarkup))
end

local worstBuySell = 0
for _, material in MaterialData.materials do
	worstBuySell = math.max(worstBuySell, crafting.sellPrice(material.id) / shopPrice(material.id))
end

local craftLoops = {}
for _, recipe in CraftRecipeData.recipes do
	if recipe.output.kind == "material" then
		local cost = 0
		for _, input in recipe.inputs do
			cost += shopPrice(input.material) * input.count
		end
		local gain = crafting.sellPrice(recipe.output.id) * recipe.output.count
		if gain > cost then
			table.insert(craftLoops, { id = recipe.id, cost = cost, gain = gain })
		end
	end
end

-- Acheter au marchand, fondre, revendre les matériaux.
local function meltValue(item, kind)
	local value = 0
	for _, yield in Melt.quote(item, kind, 1000) do
		value += (yield.min + yield.max) / 2 * crafting.sellPrice(yield.material)
	end
	return value
end
local meltBest, meltCount = { profit = -math.huge }, 0
local function testMelt(name, price, item, kind)
	local value = meltValue(item, kind)
	local profit = value - price
	if profit > 0 then
		meltCount += 1
	end
	if profit > meltBest.profit then
		meltBest =
			{ profit = profit, price = price, value = value, name = name, level = item.itemLevel }
	end
end
for level = 1, 200 do
	for _, rarity in { "commun", "rare" } do
		local multiplier = EquipmentData.priceMultiplier[rarity]
		for _, weapon in WeaponCatalog.weapons or WeaponCatalog do
			if type(weapon) == "table" and weapon.itemLevel then
				testMelt(
					weapon.id,
					math.floor(Smithing.priceFor(level, weapon.itemLevel) * multiplier),
					{ itemLevel = level, rarity = rarity },
					"arme"
				)
			end
		end
		for _, piece in ArmorData.pieces or {} do
			if piece.price and piece.price > 0 then
				testMelt(
					piece.id,
					math.floor(piece.price * (0.5 + level / 20) * multiplier),
					{ itemLevel = level, rarity = rarity },
					piece.material
				)
			end
		end
	end
end

-- ------------------------------------------------------------------ Joueurs ------------------------
-- Parts du temps de jeu : chasse (6 monstres/min), contrats de guilde, le reste (trajets, métiers, quêtes).
local PROFILS = {
	{
		id = "occasionnel (30 min/j)",
		minutes = 30,
		hunt = 0.5,
		contracts = 0.25,
		kills = 6,
		chests = 6,
		boss = 0,
		trade = 0,
	},
	{
		id = "assidu (2 h/j)",
		minutes = 120,
		hunt = 0.5,
		contracts = 0.25,
		kills = 6,
		chests = 8,
		boss = 1,
		trade = 0,
	},
	{
		id = "en groupe (2 h/j)",
		minutes = 120,
		hunt = 0.6,
		contracts = 0.15,
		kills = 8,
		chests = 6,
		boss = 3,
		trade = 0,
	},
	{
		id = "commerçant (1 h/j)",
		minutes = 60,
		hunt = 0.2,
		contracts = 0.1,
		kills = 6,
		chests = 4,
		boss = 0,
		trade = 1,
	},
}
-- Coffres ouverts en explorant : surtout le long des routes.
local CHEST_MIX = { commun = 0.6, rare = 0.3, epique = 0.09, legendaire = 0.01 }

local function minutesPerLevel(level)
	return 10 * (1 + (math.min(level, 300) - 1) / 30) ^ 1.327
end

local chestCache = {}
local function chestMean(level)
	local key = math.ceil(level / 10)
	if chestCache[key] == nil then
		local ecus, materials = 0, 0
		for rarity, share in CHEST_MIX do
			local e, m = chestAverage(rarity, level)
			ecus += e * share
			materials += m * share
		end
		chestCache[key] = { ecus, materials }
	end
	return chestCache[key][1], chestCache[key][2]
end

local QUEST_MINUTES = 8
local DAILY = { 100, 150, 200, 250, 300, 400, 600 }
local WANTED = {
	"monture 900",
	"monture 1 200",
	"livre 300",
	"maison 1 500",
	"manoir 4 000",
	"grande maison 9 000",
	"étal 1 semaine",
	"amélioration +5",
	"épique du marché",
}

-- Chiffres PROPOSÉS (rien n'est appliqué au jeu) : écus des coffres divisés par 3 ; cadeau du jour 40 à 250.
local PROPOSE = { chest = 1 / 3, daily = { 40, 60, 80, 100, 120, 160, 250 } }

local function run(profile, changes)
	seed = 20270101
	local level, progress, nextQuest, budget = 1, 0, 1, 0
	local income, spent = {}, {}
	local wallet = 0
	local paid, counters =
		{}, { monsters_killed = 0, bosses_killed = 0, chests_opened = 0, gold_earned = 0 }
	local reached = {}
	local function earn(source, amount)
		income[source] = (income[source] or 0) + amount
		wallet += amount
		counters.gold_earned += amount
	end
	local function pay(post, amount)
		amount = math.min(amount, wallet)
		spent[post] = (spent[post] or 0) + amount
		wallet -= amount
	end
	for day = 1, 30 do
		local hours = profile.minutes / 60
		-- Niveau (courbe de docs/economie.md §2).
		progress += profile.minutes
		while progress >= minutesPerLevel(level) do
			progress -= minutesPerLevel(level)
			level += 1
		end
		local huntHours = hours * profile.hunt
		local kills = huntHours * 60 * profile.kills
		counters.monsters_killed += kills
		earn("monstres (écus)", kills * H(level) * ProgressionData.economy.monsterGoldFactor / 360)
		earn("monstres (matériaux vendus)", kills * MONSTER_MATERIALS)
		earn("contrats de guilde", H(level) * hours * profile.contracts)
		local chests = hours * profile.chests
		counters.chests_opened += chests
		local chestEcus, chestMaterials = chestMean(level)
		earn("coffres (écus)", chests * chestEcus * (if changes then changes.chest else 1))
		earn("coffres (matériaux vendus)", chests * chestMaterials)
		local bosses = profile.boss * hours / 2
		counters.bosses_killed += bosses
		earn("boss (matériaux vendus)", bosses * 15 * H(level) / 360)
		earn("cadeau du jour", (if changes then changes.daily else DAILY)[(day - 1) % #DAILY + 1])
		-- Quêtes : une par 8 minutes du temps qui reste (ni chasse ni contrat), dans l'ordre des niveaux.
		budget += profile.minutes * (1 - profile.hunt - profile.contracts) / QUEST_MINUTES
		while budget >= 1 and quests[nextQuest] and quests[nextQuest].level <= level do
			earn("quêtes et histoire", quests[nextQuest].ecus)
			nextQuest += 1
			budget -= 1
		end
		for _, achievement in AchievementData.achievements do
			local count = counters[achievement.metric]
			if count then
				for index, tier in achievement.tiers do
					local key = achievement.id .. index
					if not paid[key] and count >= tier.target then
						paid[key] = true
						earn("succès", tier.ecus)
					end
				end
			end
		end
		earn(
			"solde de faction",
			FactionsVillesData.levels[if day < 10 then 1 elseif day < 20 then 2 else 3].stipend
		)
		if profile.trade > 0 then
			-- Commerce entre joueurs : de l'argent qui change de mains (neutre), moins la taxe de 12 % et le loyer.
			local turnover = H(level) * hours * 3
			pay("taxes de vente (12 %)", turnover * 0.12)
			if day % 7 == 1 then
				pay("loyer d'étal", BoutiquesData.villes.val_daube.loyer)
			end
		end

		-- Dépenses courantes.
		pay("réparations", hours * H(level) * (if profile.boss > 1 then 0.08 else 0.06))
		pay(
			"potions",
			hours
				* (1 - profile.contracts)
				* 4
				* (if level < 20 then 40 elseif level < 60 then 160 else 400)
		)
		pay(
			"passeurs",
			hours * 2 * (PasseursData.rates.baseCost + 3 * PasseursData.rates.costPerKm)
		)
		if level % 10 == 0 or day % 5 == 0 then
			pay("équipement de marchand", Smithing.priceFor(level, 5) * 1.5)
		end

		-- Paliers : jour où la bourse suffit la première fois (sans rien acheter d'autre).
		local prices = {
			["monture 900"] = 900,
			["monture 1 200"] = 1200,
			["livre 300"] = 300,
			["maison 1 500"] = HouseData.tiers[2].upgrade.ecus,
			["manoir 4 000"] = HouseData.tiers[3].upgrade.ecus,
			["grande maison 9 000"] = HouseData.tiers[4].upgrade.ecus,
			["étal 1 semaine"] = BoutiquesData.villes.val_daube.loyer,
			["amélioration +5"] = math.ceil(
				AtelierData.hourlyIncome[3].ecus * AtelierData.upgrade.hours[5]
			),
			["épique du marché"] = math.floor(1.5 * H(level) * 30),
		}
		for name, price in prices do
			if not reached[name] and wallet >= price then
				reached[name] = day
			end
		end
	end
	return { level = level, wallet = wallet, income = income, spent = spent, reached = reached }
end

local function sortedLines(map)
	local keys, total = {}, 0
	for key, value in map do
		table.insert(keys, key)
		total += value
	end
	table.sort(keys, function(a, b)
		return map[a] > map[b]
	end)
	return keys, total
end

print(
	`Coffres du continent : {#spots} ({chestCount.commun} communs, {chestCount.rare} rares, {chestCount.epique} épiques, {chestCount.legendaire} légendaires)`
)
print(
	`Matériaux revendus par monstre : {string.format("%.2f", MONSTER_MATERIALS)} écus ; quêtes : {#quests}`
)
for _, profile in PROFILS do
	local r = run(profile)
	local keys, total = sortedLines(r.income)
	print(
		`\n== {profile.id} : niveau {r.level}, gagné {math.floor(total)}, reste {math.floor(
			r.wallet
		)} écus en 30 jours`
	)
	for _, key in keys do
		print(
			string.format(
				"   + %-32s %9d  %4.1f %%",
				key,
				r.income[key],
				100 * r.income[key] / total
			)
		)
	end
	keys, total = sortedLines(r.spent)
	for _, key in keys do
		print(string.format("   - %-32s %9d", key, r.spent[key]))
	end
	print(`   dépensé en tout : {math.floor(total)}`)
	for _, name in WANTED do
		print(
			string.format(
				"   palier %-24s %s",
				name,
				if r.reached[name] then "jour " .. r.reached[name] else "jamais en 30 j"
			)
		)
	end
end

print("\n== Avec les chiffres proposés : écus gagnés par heure de jeu, et paliers")
for _, profile in PROFILS do
	local before, after = run(profile), run(profile, PROPOSE)
	local hours = 30 * profile.minutes / 60
	local function total(map)
		local sum = 0
		for _, value in map do
			sum += value
		end
		return sum
	end
	local days = {}
	for _, name in WANTED do
		table.insert(days, `{name} : {after.reached[name] or "-"}`)
	end
	print(
		`{profile.id} : {math.floor(total(before.income) / hours)} -> {math.floor(
			total(after.income) / hours
		)} écus/h (visé {math.floor(H(1))} à {math.floor(H(before.level))}) ; jours : {table.concat(
			days,
			" ; "
		)}`
	)
end

print("\n== Boucles")
print(
	string.format(
		"Acheter un matériau puis le revendre : au mieux %.2f écu rendu pour 1 payé",
		worstBuySell
	)
)
print(`Acheter les ingrédients, fabriquer, revendre : {#craftLoops} recettes gagnantes`)
for _, loop in craftLoops do
	print(`   {loop.id} : payé {loop.cost}, revendu {loop.gain}`)
end
print(
	`Acheter au marchand, fondre, revendre : {meltCount} cas gagnants ; meilleur : {meltBest.name} niv. {meltBest.level}, payé {meltBest.price}, revendu {math.floor(
		meltBest.value
	)}`
)
local most, town = 0, "?"
for id, count in biggestCity do
	if count > most then
		most, town = count, id
	end
end
for _, level in { 1, 30, 100 } do
	local tour, all = 0, 0
	for rarity, count in cityCount do
		local e, m = chestAverage(rarity, level)
		tour += count * (e + m)
	end
	for rarity, count in chestCount do
		local e, m = chestAverage(rarity, level)
		all += count * (e + m)
	end
	print(
		`Niveau {level} : tous les coffres de ville = {math.floor(tour)} écus, tous les coffres du monde = {math.floor(
			all
		)} (revenu horaire visé {math.floor(H(level))})`
	)
end
print(
	`Plus grande ville : {town}, {most} coffres. Projets de guilde : {ProjetsGuildeData.goals[1].reward} + {ProjetsGuildeData.bossReward} écus au coffre de guilde par semaine.`
)
