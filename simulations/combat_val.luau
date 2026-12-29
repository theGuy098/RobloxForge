--!nocheck
-- Combat et écus des niveaux 1 à 20 au Val d'Aube, avec les modules et les données du jeu (aucune valeur recopiée,
-- sauf les formules des services Roblox : vie du monstre et dégâts du joueur). `lune run simulations/combat_val`
local Loader = require("../tests/support/Loader")
local Stats = Loader.load("logic", "Stats")
local StatsAuto = Loader.load("logic", "StatsAuto")
local Arbre = Loader.load("logic", "ArbreMarque")
local ItemStats = Loader.load("logic", "ItemStats")
local MonsterAI = Loader.load("logic", "MonsterAI")
local ForgeGestes = Loader.load("logic", "ForgeGestes")
local Forge = Loader.load("logic", "Forge")
local Progression = Loader.load("logic", "Progression")
local DataSchema = Loader.load("logic", "DataSchema")
local ProgressionData = Loader.load("data", "ProgressionData")
local MonsterAIData = Loader.load("data", "MonsterAIData")
local Bestiary = Loader.load("data", "Bestiary")
local Catalogue = Loader.load("data", "monstres/catalogue")
local Equilibrage = Loader.load("data", "monstres/equilibrage")
local CombatConfig = Loader.load("data", "CombatConfig")
local Balance = Loader.load("data", "combat/Balance")
local WeaponCatalog = Loader.load("data", "WeaponCatalog")
local EquipmentData = Loader.load("data", "EquipmentData")
local ConsumableData = Loader.load("data", "ConsumableData")
local PlayerDefaults = Loader.load("data", "PlayerDefaults")

local VAL = {
	"gelatin",
	"rainette_perlee",
	"mulot_meunier",
	"herisson_des_digues",
	"corbeau_des_moulins",
	"faucon_des_digues",
	"loup_gris",
	"epouvantail_cendre",
}
local EFFICIENCY = 0.6 -- BalanceSim.EFFICIENCY : coups manqués, esquives, déplacements

local stats =
	Stats.new(ProgressionData.stats, ProgressionData.advancements, ProgressionData.economy)
local progression = Progression.new(ProgressionData.xp)
local ai = MonsterAI.new(MonsterAIData)

local species = {}
for _, zone in Bestiary.zones do
	for _, s in zone.species do
		species[s.id] = s
	end
end

local function referenceDamage(level)
	return stats.statValue(
		level,
		math.floor(stats.totalPoints(level) / #ProgressionData.stats.names)
	)
end

-- Profil converti (drapeau arbreMarque) : stats automatiques, plus un nœud de Force au choix.
local function playerDamage(level, node)
	local profile = {
		level = level,
		stats = {},
		arbre = { converti = true, noeuds = if node then { node } else {} },
	}
	return stats.effectiveValue(level, "Force", StatsAuto.stats(profile).Force)
end

-- Arme forgée au niveau demandé, matières du prologue, gestes moyens.
local function forged(level)
	local data = DataSchema.new(PlayerDefaults).default(1800000000)
	data.level = level
	data.materials = { fer_brut = 50, bois_cendre = 50 }
	local lame = {
		arme = "epees",
		metal = "fer_brut",
		coeur = "bois_cendre",
		manche = "bois_cendre",
		chauffe = "vif",
		frappe = "etirer",
		feu = "eau",
		plongee = "fil",
		finition = "polir",
	}
	local result = ForgeGestes.new(nil).forger(data, lame, {
		forge = Forge.new(EquipmentData),
		effective = 1,
		weapons = WeaponCatalog.weapons,
		rng = function()
			return 0.5
		end,
		uid = function()
			return "lame"
		end,
		artisan = "Essai",
		jour = 1,
		lieu = "val_daube",
		nom = "Essai",
	})
	assert(result.ok, tostring(result.raison))
	local item = data.items[result.itemId]
	local variant = tonumber(string.match(item.defId, "(%d+)$")) or 1
	return ItemStats.damageFactor(item.itemLevel, item.rarity, variant, level)
		* ItemStats.itemBonus(item),
		item
end

local node = Arbre.id(1, 1, 1)
local crit = 1 + Balance.critical.chance * (Balance.critical.multiplier - 1)
local cooldown = CombatConfig.autoAttack.epees.cooldown

local function fight(level, id, factor, withNode)
	local s = species[id]
	local health = math.floor(
		referenceDamage(level)
				* CombatConfig.killSecondsTarget
				/ CombatConfig.attackCooldown
				* s.healthFactor
			+ 0.5
	)
	local dps = playerDamage(level, if withNode then node else nil) * factor * crit / cooldown
	local ttk = health / dps / EFFICIENCY
	local fraction = ai.damageFraction(level, level, s.damageFactor, false)
	local cadence = Equilibrage.cadences[Catalogue[id].m1.cadenceKey]
	-- Mort sans rien esquiver : coups de base seuls, puis avec charge et cône à chaque recharge.
	local m1 = math.ceil(1 / (fraction * Equilibrage.m1.degats)) * cadence
	local all = 1
		/ (
			fraction
			* (
				Equilibrage.m1.degats / cadence
				+ Equilibrage.charge.degats / Equilibrage.charge.recharge
				+ Equilibrage.cone.degats / Equilibrage.cone.recharge
			)
		)
	return ttk, m1, all
end

print(`nœud essayé : {node} ; Force niveau 10 : {playerDamage(10)} -> {playerDamage(10, node)}`)
print("niveau | facteur arme forgée")
for _, level in { 1, 5, 10, 15, 20 } do
	local factor, item = forged(level)
	print(level, string.format("%.2f", factor), item.defId, item.itemLevel, item.rarity)
end

print(
	"\nespèce | TTK mains nues / forgée / forgée+nœud (s, pire niveau 1-20) | mort M1 / avec spéciales (s)"
)
local flagged = {}
for _, id in VAL do
	local worst = { 0, 0, 0 }
	local m1, all = math.huge, math.huge
	for level = 1, 20 do
		local factor = forged(level)
		local bare = fight(level, id, 1, false)
		local armed, a, b = fight(level, id, factor, false)
		local both = fight(level, id, factor, true)
		worst[1], worst[2], worst[3] =
			math.max(worst[1], bare), math.max(worst[2], armed), math.max(worst[3], both)
		m1, all = math.min(m1, a), math.min(all, b)
	end
	print(
		string.format(
			"%-22s %5.1f %5.1f %5.1f   %5.1f %5.1f",
			id,
			worst[1],
			worst[2],
			worst[3],
			m1,
			all
		)
	)
	if worst[1] > 15 then
		table.insert(flagged, `{id} : {string.format("%.1f", worst[1])} s à mains nues`)
	end
	if math.min(m1, all) < 4 then
		table.insert(flagged, `{id} : mort en {string.format("%.1f", math.min(m1, all))} s`)
	end
end
print("\nsignalés : " .. (if #flagged == 0 then "aucun" else table.concat(flagged, " ; ")))

-- Écus : moyenne par bête à niveau égal (ProgressionService.rewardKill), et prix.
print("\nniveau | écus par bête | bêtes pour une potion de soin")
local potion
for _, c in ConsumableData.consumables do
	if c.id == "potion_soin" then
		potion = c.price
	end
end
for _, level in { 1, 5, 10, 15, 20 } do
	local gold = stats.hourlyIncome(level)
		* ProgressionData.economy.monsterGoldFactor
		/ (60 * ProgressionData.xp.monstersPerMinute)
	print(level, string.format("%.2f", gold), math.ceil(potion / gold))
end
local Smithing = Loader.load("logic", "Smithing")
local low, high = math.huge, 0
for _, offer in Smithing.shopOffers(WeaponCatalog.weapons, WeaponCatalog.categories) do
	if offer.category == "epees" then
		low, high = math.min(low, offer.price), math.max(high, offer.price)
	end
end
print(`épées du forgeron : {low} à {high} écus ; potion {potion}`)
