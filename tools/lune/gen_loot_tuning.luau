--!nocheck
-- Génère src/shared/data/LootTuning.lua : lune run tools/lune/gen_loot_tuning (depuis la racine du dépôt).
-- Lecture seule sur les données de butin (MaterialData, Bestiary, EquipmentData) : seul LootTuning.lua est écrit.
-- Deux corrections, chacune plafonnée :
--  1. quantité de matériaux des monstres par tranche de niveau : multiplicateur = référence / mesure,
--     borné à [1 ; 15]. Le plafond reste explicite : au-delà, la correction fabriquerait trop de butin.
--  2. pitié des raretés d'équipement des boss : choisie pour que l'espérance de kills d'un légendaire reste
--     sous KILL_TARGET, et que le pire cas (garantie atteinte) y reste aussi.
-- Les règles de monstre et de boss sont RECOPIÉES de LootService (service Roblox, non chargeable hors Studio) :
-- à resynchroniser si ce service change, comme pour tools/lune/audit_butin.
-- Ce script n'importe pas LootTuningApply : ce module lit LootTuning, qui peut ne pas encore exister au
-- premier passage. L'arrondi « après » est donc recopié (même formule que LootTuningApply.scaleCount).

local fs = require("@lune/fs")
local Bestiary = require("../../src/shared/data/Bestiary")
local MaterialData = require("../../src/shared/data/MaterialData")
local EquipmentData = require("../../src/shared/data/EquipmentData")
local LootPity = require("../../src/shared/logic/LootPity")
local CreatureLoot = require("../../src/shared/logic/CreatureLoot")
local MaterialDrops = require("../../src/shared/data/MaterialDrops")
local Seeded = require("../../src/shared/logic/Seeded")

local OUTPUT = "src/shared/data/LootTuning.lua"

-- Tranches de monstre : tranche = ceil(niveau / 25), bornée à 1..8, comme LootService.monsterDrop.
local TIER_SIZE = 25
local MIN_TIER = 1
local MAX_TIER = 8
-- Référence : tranche 5 (niveaux 101 à 125), celle dont la fourchette de silhouette sert aux tranches
-- supérieures (CreatureLoot.GENERIC_MAX_TIER).
local REFERENCE_TIER = 5
local MIN_MULTIPLIER = 1
-- Plafond conservé à 15 (garde-fou) : depuis les drops uniques et le plafonnement de la fourchette de
-- silhouette, toutes les tranches mesurent à peu près la référence et leur multiplicateur vaut 1.
local MAX_MULTIPLIER = 15
-- Écart toléré avec la référence (bruit d'échantillonnage) : en dessous, la tranche est jugée conforme
-- et son multiplicateur reste 1. Une tranche qui dépasse la référence n'est jamais réduite.
local TOLERANCE = 0.05
local MONSTER_TRIALS = 20000

-- Monstre normal (LootService.monsterDrop) : drops uniques (non corrigés), puis silhouette et essence.
local MATERIAL_CHANCE = CreatureLoot.GENERIC_CHANCE
local ESSENCE_CHANCE = CreatureLoot.ESSENCE_CHANCE

-- Boss (LootService.bossDrop) : trois essais d'équipement, chance 0,45 puis divisée par 2,5 à chaque essai.
local BOSS_CHANCE = 0.45
local BOSS_DECAY = 0.4
local BOSS_TRIES = 3

-- Pitié : seul le légendaire est recalibré ; rare et épique gardent les valeurs de LootPity.DEFAULT_CONFIG.
local PITY_LEGENDARY = { soft = 800, hard = 1000 }
local PITY_CYCLES = 5000
-- Objectif : un légendaire de boss tombe en moyenne en au plus ce nombre de kills.
local KILL_TARGET = 1500

local function fr(value: number, digits: number): string
	return (string.gsub(string.format("%." .. digits .. "f", value), "%.", ","))
end

-- Arrondi au centième supérieur : un arrondi vers le bas laisserait la tranche sous la référence.
-- Le 1e-9 évite qu'une erreur de virgule flottante (1,08 * 100 = 108,00000000000001) ajoute un centième.
local function ceilHundredth(value: number): number
	return math.ceil(value * 100 - 1e-9) / 100
end

-- Items d'un boss par kill (moyenne exacte des trois essais) : sert à convertir des objets en kills.
local BOSS_ITEMS_PER_KILL = 0
do
	local chance = BOSS_CHANCE
	for _ = 1, BOSS_TRIES do
		BOSS_ITEMS_PER_KILL += chance
		chance *= BOSS_DECAY
	end
end

-- Tables de matériaux de monstre, comme LootService.monsterDrop.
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

-- Espèces de monstres normaux : tirées au hasard dans tout le bestiaire, comme l'audit.
local allSpecies: { any } = {}
for _, zone in Bestiary.zones do
	for _, species in zone.species do
		table.insert(allSpecies, species)
	end
end

-- Quantité arrondie comme LootTuningApply.scaleCount (une quantité nulle reste nulle).
local function scaled(count: number, multiplier: number): number
	if count == 0 then
		return 0
	end
	return math.floor(count * multiplier + 0.5)
end

-- Matériaux moyens par tirage de monstre de tranche `tier`, quantités multipliées par `multiplier`.
-- Même graine pour « avant » et « après » : les mêmes tirages sont comparés, seul le multiplicateur change.
local function monsterUnitsPerDrop(tier: number, multiplier: number): number
	local rng = Seeded.new("loot-tuning:tier:" .. tier)
	local total = 0
	for _ = 1, MONSTER_TRIALS do
		local specimen = allSpecies[1 + math.floor(rng() * #allSpecies) % #allSpecies]
		for _, drop in CreatureLoot.roll(MaterialDrops.bySpecies, specimen.id, rng) do
			total += drop.count
		end
		if rng() < MATERIAL_CHANCE then
			local pool = {}
			for _, material in silhouetteDrops[specimen.silhouette] or {} do
				if CreatureLoot.genericFits(material.level, tier) then
					table.insert(pool, material)
				end
			end
			if #pool > 0 then
				-- Le choix du matériau consomme le flux comme dans LootService, avant la quantité.
				local _pick = pool[1 + math.floor(rng() * #pool) % #pool]
				total += scaled(1 + math.floor(rng() * 2), multiplier)
			end
		end
		if rng() < ESSENCE_CHANCE then
			local pool = {}
			for _, material in essences do
				if material.level <= tier then
					table.insert(pool, material)
				end
			end
			if #pool > 0 then
				local _pick = pool[1 + math.floor(rng() * #pool) % #pool]
				total += scaled(1, multiplier)
			end
		end
	end
	return total / MONSTER_TRIALS
end

-- Multiplicateur d'une tranche : référence / mesure, arrondi au centième supérieur, borné.
local function tierMultiplier(measured: number, reference: number): number
	if measured <= 0 then
		return MAX_MULTIPLIER
	end
	local ratio = reference / measured
	if ratio < 1 + TOLERANCE then
		return MIN_MULTIPLIER
	end
	return math.clamp(ceilHundredth(ratio), MIN_MULTIPLIER, MAX_MULTIPLIER)
end

-- Avant : mesure brute de chaque tranche. La référence est la mesure de la tranche REFERENCE_TIER.
local before: { [number]: number } = {}
for tier = MIN_TIER, MAX_TIER do
	before[tier] = monsterUnitsPerDrop(tier, 1)
end
local reference = before[REFERENCE_TIER]

local multipliers: { [number]: number } = {}
for tier = MIN_TIER, MAX_TIER do
	multipliers[tier] = tierMultiplier(before[tier], reference)
	-- Une tranche plus haute n'a jamais un multiplicateur plus bas : le bruit d'échantillonnage ne doit pas
	-- faire baisser une tranche (tranches 6 à 8 au contenu identique, mesures qui fluctuent d'une graine à l'autre).
	if tier > MIN_TIER then
		multipliers[tier] = math.max(multipliers[tier], multipliers[tier - 1])
	end
end
local after: { [number]: number } = {}
for tier = MIN_TIER, MAX_TIER do
	after[tier] = monsterUnitsPerDrop(tier, multipliers[tier])
end

-- Pitié : Monte Carlo sur le vrai LootPity (adjust puis update), à partir des poids de base d'équipement.
-- Le compteur est par objet tiré (LootService appelle update après chaque équipement). Les poids ajustés
-- ne dépendent que des compteurs : ils sont mis en cache par triplet de compteurs.
local PITY_CONFIG = {
	rare = LootPity.DEFAULT_CONFIG.rare,
	epique = LootPity.DEFAULT_CONFIG.epique,
	legendaire = PITY_LEGENDARY,
}
LootPity.validate(PITY_CONFIG)

local function legendaryItemsSample(config: { [string]: any })
	local rng = Seeded.new("loot-tuning:pity")
	local cache: { [string]: { [string]: number } } = {}
	local function weightsOf(counters: { [string]: number }): { [string]: number }
		local key = string.format(
			"%d/%d/%d",
			counters.rare or 0,
			counters.epique or 0,
			counters.legendaire or 0
		)
		if cache[key] == nil then
			cache[key] = LootPity.adjust(EquipmentData.baseWeights, counters, config)
		end
		return cache[key]
	end
	local sumItems = 0
	local sumSquares = 0
	local worst = 0
	for _ = 1, PITY_CYCLES do
		local counters: { [string]: number } = {}
		local items = 0
		local rarity = "legendaire"
		repeat
			items += 1
			local weights = weightsOf(counters)
			local roll = rng()
			local cumulative = 0
			rarity = "legendaire"
			for _, candidate in LootPity.ORDER do
				cumulative += weights[candidate]
				if roll < cumulative then
					rarity = candidate
					break
				end
			end
			counters = LootPity.update(counters, rarity, config)
		until rarity == "legendaire"
		sumItems += items
		sumSquares += items * items
		worst = math.max(worst, items)
	end
	local mean = sumItems / PITY_CYCLES
	local variance = sumSquares / PITY_CYCLES - mean * mean
	return mean, math.sqrt(math.max(variance, 0)) / math.sqrt(PITY_CYCLES), worst
end

-- Part de légendaire dans les poids de base, et kills moyens sans pitié (espérance géométrique).
local totalWeight = 0
for _, rarity in LootPity.ORDER do
	totalWeight += EquipmentData.baseWeights[rarity] or 0
end
local baseShare = (EquipmentData.baseWeights.legendaire or 0) / totalWeight
local killsWithoutPity = 1 / (baseShare * BOSS_ITEMS_PER_KILL)

local meanItems, stderrItems, worstItems = legendaryItemsSample(PITY_CONFIG)
-- Wald : kills et objets sont proportionnels en espérance, donc kills = objets / objets par kill.
local expectedKills = meanItems / BOSS_ITEMS_PER_KILL
local stderrKills = stderrItems / BOSS_ITEMS_PER_KILL
-- Pire cas : la garantie tombe au plus tard au tirage « hard ».
local worstKills = PITY_LEGENDARY.hard / BOSS_ITEMS_PER_KILL

if expectedKills > KILL_TARGET then
	error(
		string.format(
			"pitié : espérance de %.0f kills pour un légendaire, au-dessus de la cible de %d",
			expectedKills,
			KILL_TARGET
		)
	)
end
if worstKills > KILL_TARGET then
	error(
		string.format(
			"pitié : pire cas de %.0f kills (hard %d), au-dessus de la cible de %d",
			worstKills,
			PITY_LEGENDARY.hard,
			KILL_TARGET
		)
	)
end
if worstItems > PITY_LEGENDARY.hard then
	error(string.format("pitié : %d objets sans légendaire, au-delà de hard", worstItems))
end

-- Écriture du fichier de données (forme stable : tranches dans l'ordre, valeurs à deux décimales).
local lines: { string } = {
	"--!strict",
	"-- Correction du butin (GÉNÉRÉE par tools/lune/gen_loot_tuning : ne pas éditer à la main).",
	"-- tierMultipliers : multiplicateur de quantité de matériaux par tranche de niveau de monstre (tranche = ceil(niveau / 25)).",
	"-- Chaque valeur est dans [1 ; 15], à deux décimales. Les tranches sans écart avec la référence restent à 1.",
	"-- pity : configuration de LootPity pour la table de butin des boss (rare et épique : valeurs par défaut).",
	"-- calibration : mesures de la génération (kills en moyenne, au pire, objets par kill de boss), pour les tests.",
	"local LootTuning = {",
	"\ttierMultipliers = {",
}
for tier = MIN_TIER, MAX_TIER do
	table.insert(lines, string.format("\t\t[%d] = %.2f,", tier, multipliers[tier]))
end
table.insert(lines, "\t},")
table.insert(lines, "\tpity = {")
for _, rarity in { "rare", "epique", "legendaire" } do
	local spec = PITY_CONFIG[rarity]
	table.insert(
		lines,
		string.format("\t\t%s = { soft = %d, hard = %d },", rarity, spec.soft, spec.hard)
	)
end
table.insert(lines, "\t},")
table.insert(lines, "\tcalibration = {")
table.insert(lines, string.format("\t\treferenceTier = %d,", REFERENCE_TIER))
table.insert(lines, string.format("\t\tbossItemsPerKill = %.3f,", BOSS_ITEMS_PER_KILL))
table.insert(lines, string.format("\t\tlegendaryKillTarget = %d,", KILL_TARGET))
table.insert(lines, string.format("\t\texpectedLegendaryKills = %.0f,", expectedKills))
table.insert(lines, string.format("\t\tworstLegendaryKills = %.0f,", worstKills))
table.insert(lines, "\t},")
table.insert(lines, "}")
table.insert(lines, "")
table.insert(lines, "return LootTuning")
table.insert(lines, "")

fs.writeFile(OUTPUT, table.concat(lines, "\n"))

-- Bilan imprimé pour la documentation : avant / après par tranche, puis pitié.
print("Tranche  niveau  matériaux/drop avant  multiplicateur  après")
for tier = MIN_TIER, MAX_TIER do
	print(
		string.format(
			"%7d  %6d  %20s  %14s  %s",
			tier,
			tier * TIER_SIZE,
			fr(before[tier], 3),
			fr(multipliers[tier], 2),
			fr(after[tier], 3)
		)
	)
end
print(
	string.format("Référence (tranche %d) : %s matériaux/drop", REFERENCE_TIER, fr(reference, 3))
)
print(
	string.format(
		"Légendaire de boss sans pitié : part %s, environ %s kills (1 sur %s)",
		fr(baseShare * 100, 4) .. " %",
		fr(killsWithoutPity, 0),
		fr(killsWithoutPity, 0)
	)
)
print(
	string.format(
		"Pitié %s : %s objets en moyenne, soit %s kills (écart type de la moyenne %s), pire cas %s kills",
		string.format("soft %d / hard %d", PITY_LEGENDARY.soft, PITY_LEGENDARY.hard),
		fr(meanItems, 1),
		fr(expectedKills, 0),
		fr(stderrKills, 1),
		fr(worstKills, 0)
	)
)
print(
	string.format(
		"Objets par kill de boss : %s ; pire objets observé : %d",
		fr(BOSS_ITEMS_PER_KILL, 3),
		worstItems
	)
)
print("Fichier écrit : " .. OUTPUT)
