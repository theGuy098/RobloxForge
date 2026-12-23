--!nocheck
-- Audit du butin : lune run tools/lune/audit_butin (depuis la racine du dépôt). Sort en moins de 60 s.
-- Tire avec les VRAIES tables du jeu : coffres via shared/logic/Loot (pur), boss et monstres via les règles
-- de services/LootService (recopiées ici, car ce service dépend de Roblox ; à garder synchrones).
-- Écrit docs/audit_butin.md : taux par source, essais attendus pour un légendaire, valeur moyenne en écus,
-- anomalies et recommandations chiffrées. La section « ## Analyse » rédigée à la main, en fin de fichier,
-- est conservée lors d'une régénération.

local fs = require("@lune/fs")
local Loot = require("../../src/shared/logic/Loot")
local ItemStats = require("../../src/shared/logic/ItemStats")
local Smithing = require("../../src/shared/logic/Smithing")
local CreatureLoot = require("../../src/shared/logic/CreatureLoot")
local MaterialDrops = require("../../src/shared/data/MaterialDrops")
local Seeded = require("../../src/shared/logic/Seeded")
local LootAudit = require("../../src/shared/logic/LootAudit")
local Bestiary = require("../../src/shared/data/Bestiary")
local ChestData = require("../../src/shared/data/ChestData")
local EquipmentData = require("../../src/shared/data/EquipmentData")
local ArmorData = require("../../src/shared/data/ArmorData")
local WeaponCatalog = require("../../src/shared/data/WeaponCatalog")
local MaterialData = require("../../src/shared/data/MaterialData")
local CraftingData = require("../../src/shared/data/CraftingData")

local OUTPUT = "docs/audit_butin.md"
local CHEST_TRIALS = 4000
local BOSS_TRIALS = 4000
local MONSTER_TRIALS = 20000
-- Niveau du joueur de référence pour les coffres (leur contenu suit le niveau du joueur).
local CHEST_PLAYER_LEVEL = 50
local MONSTER_LEVELS = { 5, 20, 40, 60, 80, 120, 150, 200 }
-- Nombre de sources entre deux légendaires visés, pour les recommandations.
local TARGETS = { 100, 300, 1000 }

-- Règles de LootService (recopiées) : monstre normal et boss.
local MONSTER_MATERIAL_CHANCE = CreatureLoot.GENERIC_CHANCE
local MONSTER_ESSENCE_CHANCE = CreatureLoot.ESSENCE_CHANCE
local BOSS_EQUIPMENT_CHANCE = 0.45
local BOSS_EQUIPMENT_DECAY = 0.4
local BOSS_EQUIPMENT_TRIES = 3

-- Parts de rareté : équipement comme à la forge sans bonus (niveau de forge 0), matériaux comme les arbres.
local EQUIP_WEIGHTS = EquipmentData.baseWeights
local MATERIAL_SHARES = LootAudit.shares(ItemStats.materialRarityWeights)
local EQUIP_SHARES = LootAudit.shares(EQUIP_WEIGHTS)

local function fr(value: number, digits: number): string
	return (string.gsub(string.format("%." .. digits .. "f", value), "%.", ","))
end

local function sci(value: number): string
	if value <= 0 then
		return "0"
	end
	return (string.gsub(string.format("%.2e", value), "%.", ","))
end

local function tries(value: number): string
	if value == math.huge then
		return "∞"
	end
	return fr(value, 0)
end

local function pct(fraction: number, digits: number): string
	return fr(fraction * 100, digits) .. " %"
end

-- Tirage d'une rareté selon des poids (ordre de la table de rareté d'équipement).
local function sampleRarity(weights: { [string]: number }, rng: () -> number): string
	local roll = rng()
	local cumulative = 0
	for _, rarity in EquipmentData.rarityOrder do
		cumulative += weights[rarity]
		if roll < cumulative then
			return rarity
		end
	end
	return "commun"
end

local materialValue: { [string]: number } = {}
local materialsForLoot = {}
for _, material in MaterialData.materials do
	materialValue[material.id] = material.value or CraftingData.materialBaseValue * material.level
	table.insert(materialsForLoot, {
		id = material.id,
		level = material.level,
		rarity = material.rarity,
		boss = material.boss,
	})
end
local context = {
	weapons = WeaponCatalog.weapons,
	categories = WeaponCatalog.categories,
	armor = ArmorData.pieces,
	materials = materialsForLoot,
}

-- Valeur attendue d'une unité de matériau : même formule que Crafting.materialValue, moyennée sur les raretés.
local function unitValue(id: string): number
	local base = materialValue[id] or CraftingData.materialBaseValue
	local total = 0
	for _, rarity in ItemStats.rarityOrder do
		local multiplier = ItemStats.rarityMultiplier[rarity] or 1
		local tier = if rarity == "commun" then 1 else 3
		total += ItemStats.materialRarityWeights[rarity] * base * multiplier * tier
	end
	return total
end

-- Prix d'un équipement : même formule que la boutique (Smithing.priceFor x priceMultiplier).
local function itemValue(drop): number
	return Smithing.priceFor(drop.itemLevel, drop.variant)
		* (EquipmentData.priceMultiplier[drop.rarity] or 1)
end

local function rewardValue(reward): number
	local total = reward.ecus
	for _, material in reward.materials do
		total += material.count * unitValue(material.id)
	end
	for _, drop in reward.equipment do
		total += itemValue(drop)
	end
	return total
end

-- Règles de LootService.monsterDrop, pour une espèce tirée au hasard dans `species`.
local silhouetteDrops: { [string]: { any } } = {}
local essences: { any } = {}
for _, material in MaterialData.materials do
	if material.source == "monstre" and material.animal then
		silhouetteDrops[material.animal] = silhouetteDrops[material.animal] or {}
		table.insert(silhouetteDrops[material.animal], material)
	elseif material.source == "monstre" and material.family == "essence" then
		table.insert(essences, material)
	end
end

local function monsterDraw(species: { any }, level: number)
	local tier = math.clamp(math.ceil(level / 25), 1, 8)
	return function(rng)
		local reward = { ecus = 0, materials = {}, equipment = {} }
		local specimen = species[1 + math.floor(rng() * #species) % #species]
		reward.materials = CreatureLoot.roll(MaterialDrops.bySpecies, specimen.id, rng)
		if rng() < MONSTER_MATERIAL_CHANCE then
			local pool = {}
			for _, material in silhouetteDrops[specimen.silhouette] or {} do
				if CreatureLoot.genericFits(material.level, tier) then
					table.insert(pool, material)
				end
			end
			if #pool > 0 then
				local pick = pool[1 + math.floor(rng() * #pool) % #pool]
				table.insert(reward.materials, { id = pick.id, count = 1 + math.floor(rng() * 2) })
			end
		end
		if rng() < MONSTER_ESSENCE_CHANCE then
			local pool = {}
			for _, material in essences do
				if material.level <= tier then
					table.insert(pool, material)
				end
			end
			if #pool > 0 then
				local pick = pool[1 + math.floor(rng() * #pool) % #pool]
				table.insert(reward.materials, { id = pick.id, count = 1 })
			end
		end
		return reward
	end
end

-- Règles de LootService.bossDrop : matériaux propres du boss, puis jusqu'à trois équipements.
local function bossDraw(boss, level: number)
	return function(rng)
		local reward = { ecus = 0, materials = {}, equipment = {} }
		for _, drop in boss.loot do
			if rng() < drop.chance then
				local count = drop.min + math.floor(rng() * (drop.max - drop.min + 1))
				table.insert(reward.materials, { id = drop.material, count = count })
			end
		end
		for _, drop in CreatureLoot.roll(MaterialDrops.bySpecies, boss.id, rng) do
			table.insert(reward.materials, drop)
		end
		local chance = BOSS_EQUIPMENT_CHANCE
		for _ = 1, BOSS_EQUIPMENT_TRIES do
			if rng() < chance then
				local drop = Loot.equipment(context, level, function()
					return sampleRarity(EQUIP_WEIGHTS, rng)
				end, rng)
				if drop then
					table.insert(reward.equipment, drop)
				end
			end
			chance *= BOSS_EQUIPMENT_DECAY
		end
		return reward
	end
end

-- Coffre d'une rareté, au niveau de joueur de référence (Loot.chest : code réel, pas recopié).
local function chestDraw(rarity: string)
	return function(rng)
		return Loot.chest(ChestData, rarity, CHEST_PLAYER_LEVEL, context, function()
			return sampleRarity(EQUIP_WEIGHTS, rng)
		end, rng)
	end
end

-- Échantillon d'une source : `trials` tirages, chacun avec son propre flux déterministe.
local function measure(id: string, label: string, kind: string, level: number, trials: number, draw)
	local rng = Seeded.new("audit:" .. id)
	local sample = {
		id = id,
		label = label,
		kind = kind,
		level = level,
		trials = trials,
		withAny = 0,
		withEquipment = 0,
		equipmentItems = 0,
		materialUnits = 0,
		ecus = 0,
		value = 0,
		equipmentShares = EQUIP_SHARES,
		materialShares = MATERIAL_SHARES,
	}
	for _ = 1, trials do
		local reward = draw(rng)
		local units = 0
		for _, material in reward.materials do
			units += material.count
		end
		local items = #reward.equipment
		if reward.ecus > 0 or units > 0 or items > 0 then
			sample.withAny += 1
		end
		if items > 0 then
			sample.withEquipment += 1
		end
		sample.equipmentItems += items
		sample.materialUnits += units
		sample.ecus += reward.ecus
		sample.value += rewardValue(reward)
	end
	return sample
end

-- Moyenne en écus d'un monstre normal de niveau `level`, sur les espèces de `species`.
local function monsterReference(species: { any }, level: number, id: string): number
	local sample = measure(id, id, "monstre", level, MONSTER_TRIALS, monsterDraw(species, level))
	return sample.value / sample.trials
end

local allSpecies: { any } = {}
for _, zone in Bestiary.zones do
	for _, species in zone.species do
		table.insert(allSpecies, species)
	end
end

local started = os.clock()
local samples = {}
for _, level in MONSTER_LEVELS do
	-- Espèces de la zone qui couvre ce niveau : leurs drops uniques ont sa valeur.
	local here = allSpecies
	for _, zone in Bestiary.zones do
		if level >= zone.minLevel and level <= zone.maxLevel then
			here = zone.species
		end
	end
	table.insert(
		samples,
		measure(
			`monstre_{level}`,
			`Monstre normal, niveau {level}`,
			"monstre",
			level,
			MONSTER_TRIALS,
			monsterDraw(here, level)
		)
	)
end
for _, rarity in ChestData.order do
	table.insert(
		samples,
		measure(
			rarity,
			`Coffre {rarity}`,
			"coffre",
			CHEST_PLAYER_LEVEL,
			CHEST_TRIALS,
			chestDraw(rarity)
		)
	)
end
for _, zone in Bestiary.zones do
	for _, boss in zone.bosses do
		local level = zone.maxLevel + Bestiary.bossLevelOffset
		local reference = monsterReference(zone.species, level, `ref_{boss.id}`)
		local sample =
			measure(boss.id, boss.name, "boss", level, BOSS_TRIALS, bossDraw(boss, level))
		sample.referenceValue = reference
		table.insert(samples, sample)
	end
end

local rows = {}
for _, sample in samples do
	table.insert(rows, LootAudit.summarize(sample))
end
local anomalies = LootAudit.findAnomalies(rows)

local function rowsOf(kind: string)
	local out = {}
	for _, row in rows do
		if row.kind == kind then
			table.insert(out, row)
		end
	end
	return out
end

local lines = {}
local function out(text: string)
	table.insert(lines, text)
end

out("# Audit du butin")
out("")
out(
	"> Généré par `lune run tools/lune/audit_butin` (depuis la racine du dépôt). La section « ## Analyse » en fin de fichier est écrite à la main et conservée à chaque régénération."
)
out("")
out("## 1. Méthode")
out("")
out(
	"- Coffres : Loot.chest (code réel) au niveau de joueur de référence "
		.. CHEST_PLAYER_LEVEL
		.. ", "
		.. CHEST_TRIALS
		.. " tirages par rareté."
)
out(
	"- Boss : règles de LootService.bossDrop (recopiées), au niveau du boss = niveau max de sa zone + "
		.. Bestiary.bossLevelOffset
		.. ", "
		.. BOSS_TRIALS
		.. " tirages par boss."
)
out(
	"- Monstres normaux : règles de LootService.monsterDrop (recopiées), espèces tirées au hasard, "
		.. MONSTER_TRIALS
		.. " tirages par niveau."
)
out(
	"- Raretés d'équipement : parts de `EquipmentData.baseWeights` (niveau de forge 0, sans bonus de classe). Raretés de matériaux : `ItemStats.materialRarityWeights`. Parts exactes (analytiques), car les raretés rares ne se mesurent pas à l'échantillon."
)
out(
	"- Valeur en écus : équipement = `Smithing.priceFor` x `EquipmentData.priceMultiplier` (prix de boutique) ; matériau = formule de `Crafting.materialValue` moyennée sur les raretés ; écus donnés tels quels."
)
out("- Graine fixe par source : le script est déterministe.")
out("")
out("## 2. Taux de drop par source")
out("")
out(
	"| Source | Niveau | Tirages | Au moins un objet | Équipement | Objets équip. / tirage | Unités matériau / tirage | Écus moyens | Valeur moyenne (écus) |"
)
out("|---|---:|---:|---:|---:|---:|---:|---:|---:|")
for _, row in rows do
	out(
		`| {row.label} | {row.level} | {row.trials} | {pct(row.pAnything, 1)} | {pct(
			row.pEquipment,
			2
		)} | {fr(row.itemsPerTrial, 3)} | {fr(row.materialsPerTrial, 3)} | {fr(row.meanEcus, 1)} | {fr(
			row.meanValue,
			1
		)} |`
	)
end
out("")
out("## 3. Raretés d'équipement : taux par tirage et essais attendus")
out("")
out(
	"| Source | Commun | Rare | Épique | Légendaire | Essais pour un rare | Essais pour un épique | Essais pour un légendaire |"
)
out("|---|---:|---:|---:|---:|---:|---:|---:|")
for _, row in rows do
	if row.kind ~= "monstre" then
		local r = row.equipmentRate
		local t = row.equipmentTries
		out(
			`| {row.label} | {sci(r.commun)} | {sci(r.rare)} | {sci(r.epique)} | {sci(r.legendaire)} | {tries(
				t.rare
			)} | {tries(t.epique)} | {tries(t.legendaire)} |`
		)
	end
end
out("")
out("## 4. Matériaux : taux par tirage et par rareté (unités)")
out("")
out("| Source | Commun | Rare | Épique | Légendaire | Essais pour un légendaire |")
out("|---|---:|---:|---:|---:|---:|")
for _, row in rows do
	local r = row.materialRate
	out(
		`| {row.label} | {sci(r.commun)} | {sci(r.rare)} | {sci(r.epique)} | {sci(r.legendaire)} | {tries(
			row.materialTries.legendaire
		)} |`
	)
end
out("")
out("## 5. Coffres : des raretés aux valeurs")
out("")
out(
	"| Rareté | Écus moyens | Valeur moyenne (écus) | Chance d'équipement | Parts de placement (ville / route / sauvage / cache) |"
)
out("|---|---:|---:|---:|---:|")
for _, row in rowsOf("coffre") do
	local placement = {}
	for _, kind in { "ville", "route", "sauvage", "cache" } do
		local weights = ChestData.placement[kind]
		local total = weights.commun + weights.rare + weights.epique + weights.legendaire
		table.insert(placement, pct(weights[row.id] / total, 1))
	end
	out(
		`| {row.id} | {fr(row.meanEcus, 1)} | {fr(row.meanValue, 1)} | {pct(row.pEquipment, 1)} | {table.concat(
			placement,
			" / "
		)} |`
	)
end
out("")
out("## 5 bis. Boss face au monstre normal de même niveau")
out("")
out("| Boss | Niveau | Valeur boss (écus) | Monstre normal, même niveau (écus) | Rapport |")
out("|---|---:|---:|---:|---:|")
for _, row in rowsOf("boss") do
	out(
		`| {row.label} | {row.level} | {fr(row.meanValue, 1)} | {fr(row.referenceValue, 1)} | x{fr(
			row.meanValue / row.referenceValue,
			1
		)} |`
	)
end
out("")
out("## 6. Anomalies")
out("")
if #anomalies == 0 then
	out("Aucune anomalie détectée.")
else
	out("| Gravité | Source | Constat |")
	out("|---|---|---|")
	for _, anomaly in anomalies do
		out(`| {anomaly.severity} | {anomaly.source} | {anomaly.message} |`)
	end
end
out("")
out("## 7. Recommandations chiffrées")
out("")
out(
	"Part que doit avoir le légendaire dans les objets d'équipement d'un boss pour qu'il tombe en N kills de ce boss en moyenne. Part actuelle : `EquipmentData.baseWeights.legendaire`. Les valeurs sont des options à arbitrer, pas des réglages appliqués."
)
out("")
local header =
	"| Boss | Objets équip. / kill | Légendaire actuel | Part pour 1 / 100 kills | 1 / 300 kills | 1 / 1000 kills |"
out(header)
out("|---|---:|---:|---:|---:|---:|")
for _, row in rowsOf("boss") do
	local cells = {}
	for _, target in TARGETS do
		table.insert(cells, sci(LootAudit.requiredShare(target, row.itemsPerTrial)))
	end
	out(
		`| {row.label} | {fr(row.itemsPerTrial, 3)} | {sci(
			row.equipmentRate.legendaire / math.max(row.itemsPerTrial, 1e-12)
		)} | {table.concat(cells, " | ")} |`
	)
end
out("")
out(
	"Une part plus haute se règle par `EquipmentData.baseWeights` (monde entier) ou, plus ciblé, par `LootPity` : une garantie après N kills sans légendaire, par table de butin et par joueur."
)
out("")
out("## 8. Limites")
out("")
out(
	"- Élite : le jeu ne définit aucune catégorie « élite » (aucun champ dans `Bestiary`) : cette catégorie n'est pas mesurée."
)
out(
	"- Les règles de boss et de monstre sont recopiées de `LootService` (service Roblox, non chargeable hors Studio) : à synchroniser si ce service change."
)
out(
	"- Niveau de forge 0 : les joueurs qui forgent ou ont une classe de forge tirent plus de raretés hautes (`Forge.rollRarity`) ; l'audit sous-estime donc les raretés pour eux."
)
out(
	"- Valeurs en écus : prix de boutique pour l'équipement, formule de craft pour les matériaux, donc indicatives ; le marché (médiane des ventes) peut différer."
)
out(
	"- Les valeurs moyennes des boss sont dominées par les rares équipements : un écart de quelques pour cent est de l'ordre de l'erreur d'échantillonnage."
)
out("")

local body = table.concat(lines, "\n")
local previous = ""
local readOk, existing = pcall(fs.readFile, OUTPUT)
if readOk then
	local start = string.find(existing, "\n## Analyse", 1, true)
	if start ~= nil then
		previous = string.sub(existing, start)
	end
end
fs.writeFile(
	OUTPUT,
	body .. (if previous ~= "" then previous else "\n## Analyse\n\n(à rédiger)\n")
)

local elapsed = os.clock() - started
print(`audit_butin : {#rows} sources, {#anomalies} anomalies, {fr(elapsed, 1)} s -> {OUTPUT}`)
