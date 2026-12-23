--!nocheck
-- Mesure la valeur des matériaux lâchés par un monstre ordinaire : lune run tools/lune/mesure_butin_materiaux
-- (depuis la racine du dépôt). Lecture seule sur les données de jeu ; écrit simulations/reference/butin_monstres.json,
-- que simulations/sim_prix.py lit pour chiffrer la vente des matériaux de monstres.
-- Les règles de tirage sont celles de LootService.monsterDrop (service non chargeable hors Studio, comme dans
-- gen_loot_tuning) : drops uniques de l'espèce, matériau de silhouette, essence. Ici on calcule l'espérance exacte.
-- Aucune valeur de réglage n'est écrite ici : tout vient des modules de données.

local fs = require("@lune/fs")
local serde = require("@lune/serde")
local Bestiary = require("../../src/shared/data/Bestiary")
local MaterialData = require("../../src/shared/data/MaterialData")
local MaterialStats = require("../../src/shared/data/MaterialStats")
local CreatureLoot = require("../../src/shared/logic/CreatureLoot")
local MaterialDrops = require("../../src/shared/data/MaterialDrops")
local CraftingData = require("../../src/shared/data/CraftingData")
local process = require("@lune/process")

local OUTPUT = "simulations/reference/butin_monstres.json"
-- Niveaux mesurés : ceux du tableau du plan §16.2 (et leurs voisins pour lisser l'effet de zone).
local LEVELS = { 1, 5, 10, 20, 30, 45, 60, 80, 100, 125, 150, 175, 200 }
-- Tranche de monstre : ceil(niveau / 25), bornée à 1..8, comme LootService.monsterDrop.
local TIER_SIZE = 25
local MIN_TIER = 1
local MAX_TIER = 8

local function valueOf(id: string): number
	local row = MaterialStats[id]
	return if row ~= nil then row[9] else 0
end

-- Écus touchés pour un exemplaire vendu au marchand : même règle que Crafting.sellPrice (ratio des matériaux de
-- monstres, arrondi vers le bas, jamais moins d'un écu).
-- Un ratio donné en argument remplace celui du jeu, pour chercher le réglage (rien n'est écrit dans ce cas).
local SELL_RATIO = tonumber(process.args[1]) or CraftingData.monsterSellRatio
local function soldFor(id: string): number
	if MaterialStats[id] == nil then
		return 0
	end
	return math.max(1, math.floor(valueOf(id) * SELL_RATIO))
end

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

local function meanOf(pool: { any }, price: (string) -> number): number
	if #pool == 0 then
		return 0
	end
	local total = 0
	for _, material in pool do
		total += price(material.id)
	end
	return total / #pool
end

-- Espérance (unités, valeur de base) d'une mort de cette espèce pour un monstre de ce niveau.
local function expectedKill(species: any, level: number): (number, number, number)
	local tier = math.clamp(math.ceil(level / TIER_SIZE), MIN_TIER, MAX_TIER)
	local units, value, sold = 0, 0, 0
	for _, drop in MaterialDrops.bySpecies[species.id] or {} do
		local mean = (drop[3] + drop[4]) / 2
		units += drop[2] * mean
		value += drop[2] * mean * valueOf(drop[1])
		sold += drop[2] * mean * soldFor(drop[1])
	end
	local pool = {}
	for _, material in silhouetteDrops[species.silhouette] or {} do
		if CreatureLoot.genericFits(material.level, tier) then
			table.insert(pool, material)
		end
	end
	if #pool > 0 then
		-- Quantité 1 ou 2, équiprobable : 1,5 en moyenne.
		units += CreatureLoot.GENERIC_CHANCE * 1.5
		value += CreatureLoot.GENERIC_CHANCE * 1.5 * meanOf(pool, valueOf)
		sold += CreatureLoot.GENERIC_CHANCE * 1.5 * meanOf(pool, soldFor)
	end
	local essencePool = {}
	for _, material in essences do
		if material.level <= tier then
			table.insert(essencePool, material)
		end
	end
	if #essencePool > 0 then
		units += CreatureLoot.ESSENCE_CHANCE
		value += CreatureLoot.ESSENCE_CHANCE * meanOf(essencePool, valueOf)
		sold += CreatureLoot.ESSENCE_CHANCE * meanOf(essencePool, soldFor)
	end
	return units, value, sold
end

local rows = {}
for _, level in LEVELS do
	local species: { any } = {}
	for _, zone in Bestiary.zones do
		if level >= zone.minLevel and level <= zone.maxLevel then
			for _, entry in zone.species do
				table.insert(species, entry)
			end
		end
	end
	if #species == 0 then
		-- Hors de toute zone (au-dessus du dernier niveau couvert) : on prend la zone la plus haute.
		local best = Bestiary.zones[1]
		for _, zone in Bestiary.zones do
			if zone.maxLevel > best.maxLevel then
				best = zone
			end
		end
		species = best.species
	end
	local units, value, sold = 0, 0, 0
	for _, entry in species do
		local u, v, c = expectedKill(entry, level)
		units += u
		value += v
		sold += c
	end
	table.insert(rows, {
		niveau = level,
		especes = #species,
		unites_par_mort = units / #species,
		valeur_base_par_mort = value / #species,
		vente_par_mort = sold / #species,
	})
end

if process.args[1] ~= nil then
	for _, row in rows do
		print(row.niveau, row.vente_par_mort)
	end
	process.exit(0)
end

fs.writeFile(OUTPUT, serde.encode("json", {
	_commentaire = "Généré par tools/lune/mesure_butin_materiaux.luau. Ne pas modifier à la main.",
	niveaux = rows,
}, true) .. "\n")
print("écrit :", OUTPUT)
for _, row in rows do
	print(
		string.format(
			"niveau %3d  %2d espèces  %.3f unités/mort  %.2f de valeur/mort  %.3f écus vendus/mort",
			row.niveau,
			row.especes,
			row.unites_par_mort,
			row.valeur_base_par_mort,
			row.vente_par_mort
		)
	)
end
