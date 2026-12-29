--!strict
-- Apparition des monstres : zone d'une position, tirage d'une espèce et d'un niveau, stats.
-- Logique pure et déterministe (même graine, même résultat) : les données sont injectées
-- (shared/data/Bestiary.lua et shared/data/ContinentData.lua).
-- Une espèce retirée (data/monstres/retires) n'est jamais tirée ; ses fiches restent lisibles (`species`, `statsFor`).

local Retires = require("../data/monstres/retires")

export type Curve = { base: number, linear: number, square: number }

export type Drop = { material: string, chance: number, min: number, max: number }

export type Species = {
	id: string,
	name: string,
	model: string,
	silhouette: string,
	features: { string },
	colors: { { number } },
	size: number,
	healthFactor: number,
	damageFactor: number,
	xpFactor: number,
	weight: number?,
	loot: { Drop },
}

export type Zone = {
	id: string,
	region: string,
	name: string,
	minLevel: number,
	maxLevel: number,
	species: { Species },
	bosses: { Species },
}

export type Bestiary = {
	levelSpan: number,
	bossLevelOffset: number,
	curves: { health: Curve, damage: Curve, xp: Curve },
	zones: { Zone },
}

export type Continent = {
	radius: number,
	coastNoise: number,
	southCoastZ: number,
	regions: { { id: string, x: number, z: number } },
}

export type Stats = { level: number, health: number, damage: number, xp: number }

export type Spawn = {
	species: Species,
	boss: boolean,
	level: number,
	health: number,
	damage: number,
	xp: number,
}

export type Spawning = {
	zone: (zoneId: string) -> Zone?,
	zoneForRegion: (regionId: string) -> Zone?,
	zoneAt: (x: number, z: number) -> Zone?,
	species: (speciesId: string) -> Species?,
	bossLevel: (zone: Zone) -> number,
	statsFor: (speciesId: string, level: number) -> Stats?,
	roll: (zoneId: string, seed: number) -> Spawn?,
	bosses: (zoneId: string) -> { Spawn },
}

local Spawning = {}

-- Produit modulo 2^32 sans perte de précision (les nombres sont des doubles).
local function multiply(a: number, b: number): number
	local low = (a % 65536) * b
	local high = ((math.floor(a / 65536) * b) % 65536) * 65536
	return (low + high) % 4294967296
end

-- Nombre dans [0, 1[ à partir d'une graine entière et d'un numéro de tirage.
local function hash(seed: number, salt: number): number
	local h = (math.floor(seed) + multiply(salt, 0x9E3779B9)) % 4294967296
	h = multiply(bit32.bxor(h, bit32.rshift(h, 16)), 0x45D9F3B)
	h = multiply(bit32.bxor(h, bit32.rshift(h, 16)), 0x45D9F3B)
	h = bit32.bxor(h, bit32.rshift(h, 16))
	return h / 4294967296
end

local function evaluate(curve: Curve, level: number, factor: number): number
	local value = (curve.base + curve.linear * level + curve.square * level * level) * factor
	return math.max(1, math.floor(value + 0.5))
end

-- `retiree` : règle des espèces écartées (par défaut la vraie). Les essais des données en passent une vide.
function Spawning.new(
	bestiary: Bestiary,
	continent: Continent,
	retiree: ((string) -> boolean)?
): Spawning
	local ecartee: (string) -> boolean = retiree or Retires.retiree
	local zonesById: { [string]: Zone } = {}
	local zonesByRegion: { [string]: Zone } = {}
	local speciesById: { [string]: Species } = {}
	for _, zone in bestiary.zones do
		zonesById[zone.id] = zone
		zonesByRegion[zone.region] = zone
		for _, list in { zone.species, zone.bosses } do
			for _, species in list do
				speciesById[species.id] = species
			end
		end
	end

	local function statsOf(species: Species, level: number): Stats
		local curves = bestiary.curves
		return {
			level = level,
			health = evaluate(curves.health, level, species.healthFactor),
			damage = evaluate(curves.damage, level, species.damageFactor),
			xp = evaluate(curves.xp, level, species.xpFactor),
		}
	end

	local function spawnOf(species: Species, level: number, boss: boolean): Spawn
		local stats = statsOf(species, level)
		return {
			species = species,
			boss = boss,
			level = level,
			health = stats.health,
			damage = stats.damage,
			xp = stats.xp,
		}
	end

	local function bossLevel(zone: Zone): number
		return zone.maxLevel + bestiary.bossLevelOffset
	end

	-- Région la plus proche de la position ; nil en mer (hors du continent).
	local function zoneAt(x: number, z: number): Zone?
		local limit = continent.radius + continent.coastNoise
		if x * x + z * z > limit * limit or z > continent.southCoastZ then
			return nil
		end
		local best: string? = nil
		local bestDistance = math.huge
		for _, region in continent.regions do
			local distance = (x - region.x) ^ 2 + (z - region.z) ^ 2
			if distance < bestDistance then
				best, bestDistance = region.id, distance
			end
		end
		return if best then zonesByRegion[best] else nil
	end

	-- Espèce tirée selon son poids, niveau uniforme dans la tranche de la zone.
	local function roll(zoneId: string, seed: number): Spawn?
		local zone = zonesById[zoneId]
		if zone == nil then
			return nil
		end
		local pool: { Species } = {}
		local total = 0
		for _, species in zone.species do
			if not ecartee(species.id) then
				table.insert(pool, species)
				total += species.weight or 1
			end
		end
		if #pool == 0 then
			Retires.avertir(zoneId, `aucune espèce à faire apparaître dans {zoneId}`)
			return nil
		end
		local pick = hash(seed, 1) * total
		local chosen = pool[#pool]
		for _, species in pool do
			pick -= species.weight or 1
			if pick < 0 then
				chosen = species
				break
			end
		end
		local count = zone.maxLevel - zone.minLevel + 1
		local level = zone.minLevel + math.floor(hash(seed, 2) * count)
		return spawnOf(chosen, level, false)
	end

	local function bosses(zoneId: string): { Spawn }
		local list: { Spawn } = {}
		local zone = zonesById[zoneId]
		if zone ~= nil then
			for _, species in zone.bosses do
				if ecartee(species.id) then
					Retires.avertir(
						species.id,
						`boss retiré « {species.id} » : rien n'apparaît`
					)
				else
					table.insert(list, spawnOf(species, bossLevel(zone), true))
				end
			end
		end
		return list
	end

	return {
		zone = function(zoneId: string): Zone?
			return zonesById[zoneId]
		end,
		zoneForRegion = function(regionId: string): Zone?
			return zonesByRegion[regionId]
		end,
		zoneAt = zoneAt,
		species = function(speciesId: string): Species?
			return speciesById[speciesId]
		end,
		bossLevel = bossLevel,
		statsFor = function(speciesId: string, level: number): Stats?
			local species = speciesById[speciesId]
			return if species then statsOf(species, level) else nil
		end,
		roll = roll,
		bosses = bosses,
	}
end

return Spawning
