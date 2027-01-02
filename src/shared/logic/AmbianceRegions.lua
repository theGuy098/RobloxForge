--!strict
-- Choix et fondu de l'ambiance par région, ville, donjon, météo, combat et heure (drapeau `ambianceRegions`).
-- Logique pure, aucune API Roblox ; données : data/AmbianceRegionsData.lua.

local function load(folder: string, name: string): any
	return (require :: any)(
		if game ~= nil
			then game:GetService("ReplicatedStorage")
				:WaitForChild("Shared")
				:WaitForChild(folder)
				:WaitForChild(name)
			else `../{folder}/{name}`
	)
end

local Data = load("data", "AmbianceRegionsData")
local Region = load("logic", "Region")
local RegionMap = load("data", "RegionMap")

export type Context = {
	region: string,
	town: string?,
	night: boolean,
	-- État météo (WeatherData) et intensité de 0 à 1.
	weather: string?,
	intensity: number?,
	combat: boolean?,
	indoors: boolean?,
	-- Thème du donjon où l'on est (DungeonData), nil dehors.
	dungeon: string?,
	-- Distances au feu et à l'eau les plus proches ; nil s'il n'y en a pas.
	water: number?,
	fire: number?,
}
type Levels = { [string]: number }

local AmbianceRegions = {}

local DEFAULT_REGION = "val_d_aube"
local SILENT = 0.02

-- Région avec marge : on garde `previous` tant qu'un point à moins de la marge est encore chez lui. En mer ou hors
-- carte, on garde aussi la précédente.
function AmbianceRegions.region(previous: string?, x: number, z: number): string
	local here = Region.regionAt(x, z)
	if here == nil then
		return previous or DEFAULT_REGION
	end
	if previous == nil or here == previous then
		return here
	end
	local m = Data.margin.region
	for _, offset in { { m, 0 }, { -m, 0 }, { 0, m }, { 0, -m } } do
		if Region.regionAt(x + offset[1], z + offset[2]) == previous then
			return previous
		end
	end
	return here
end

-- Ville : on entre au rayon, on ne sort qu'à rayon + marge. La plus petite qui contient le point l'emporte.
function AmbianceRegions.town(previous: string?, x: number, z: number): string?
	local best: string? = nil
	local bestRadius = math.huge
	for _, town in RegionMap.towns do
		local reach = town.radius + (if town.id == previous then Data.margin.town else 0)
		if (x - town.x) ^ 2 + (z - town.z) ^ 2 <= reach ^ 2 and town.radius < bestRadius then
			best, bestRadius = town.id, town.radius
		end
	end
	return best
end

-- Numéro de l'emplacement de donjon où se trouve le point, nil dehors.
function AmbianceRegions.dungeonSlot(x: number, z: number): number?
	local area = Data.dungeonArea
	local slot = math.floor((x - area.x) / area.spacing + 0.5)
	if slot < 0 or slot >= area.slots or math.abs(z - area.z) > area.depth then
		return nil
	end
	return slot + 1
end

local function dungeonOf(theme: string): any
	return Data.dungeons[theme] or Data.dungeons[Data.defaultDungeon]
end

-- Préréglage de lumière (LightingMoodsData.interiors) d'un donjon.
function AmbianceRegions.interior(theme: string): string
	return dungeonOf(theme).interior
end

-- Ambiance de lumière et de son du lieu : la ville minière de Cruxmont a la sienne dans sa région.
function AmbianceRegions.placeId(region: string, town: string?): string
	if town ~= nil and Data.regions[town] ~= nil then
		return town
	end
	return if Data.regions[region] ~= nil then region else DEFAULT_REGION
end

-- Combat retenu quelques secondes après le dernier constat. Renvoie (en combat, dernier instant).
function AmbianceRegions.combat(last: number?, now: number, seen: boolean): (boolean, number?)
	local at = if seen then now else last
	return at ~= nil and now - at < Data.combat.hold, at
end

local function proximity(distance: number?, range: number): number
	if distance == nil then
		return 0
	end
	return math.clamp((range - distance) / (range * 2 / 3), 0, 1)
end

local function raise(levels: Levels, name: string, level: number)
	if level > (levels[name] or 0) then
		levels[name] = level
	end
end

local function outdoors(c: Context): Levels
	local profile = Data.regions[AmbianceRegions.placeId(c.region, c.town)]
	local levels: Levels = table.clone(if c.night then profile.nuit else profile.jour)
	local town = if c.town then Data.towns[c.town] else nil
	if town ~= nil then
		for name, level in levels do
			local family = Data.layers[name].family
			if family == "faune" then
				levels[name] = level * Data.town.wildlife
			elseif family == "vent" then
				levels[name] = level * Data.town.wind
			end
		end
		for name, level in town do
			local quiet = if c.night then Data.town.night else 1
			raise(levels, name, level * quiet)
		end
	end
	local weather = if c.weather then Data.weather[c.weather] else nil
	if weather ~= nil then
		local strength = math.clamp(c.intensity or 1, 0, 1)
		for name, level in levels do
			local factor = weather.factors[Data.layers[name].family] or 1
			levels[name] = level * (1 + (factor - 1) * strength)
		end
		for name, level in weather.add do
			raise(levels, name, level * strength)
		end
	end
	return levels
end

-- Niveaux voulus (0 à 1) de chaque couche, avant plafond.
function AmbianceRegions.targets(c: Context): Levels
	local levels: Levels = if c.dungeon
		then table.clone(dungeonOf(c.dungeon).levels)
		else outdoors(c)
	raise(levels, "eau", proximity(c.water, Data.waterRange))
	raise(levels, "feu", proximity(c.fire, Data.fireRange))
	for name, level in levels do
		local family = Data.layers[name].family
		local factor = 1
		if c.indoors and not c.dungeon then
			factor = Data.indoors[family] or 1
		end
		if c.combat then
			factor *= if Data.combat.muted[family] then 0 else Data.combat.duck
		end
		levels[name] = level * factor
	end
	return levels
end

-- Garde au plus `max` couches audibles (niveau × priorité).
function AmbianceRegions.budget(levels: Levels, max: number): Levels
	local names: { string } = {}
	for name, level in levels do
		if level > SILENT then
			table.insert(names, name)
		end
	end
	table.sort(names, function(a, b)
		local sa = levels[a] * Data.layers[a].priority
		local sb = levels[b] * Data.layers[b].priority
		if sa == sb then
			return a < b
		end
		return sa > sb
	end)
	local out: Levels = {}
	for index = 1, math.min(max, #names) do
		out[names[index]] = levels[names[index]]
	end
	return out
end

function AmbianceRegions.levels(c: Context, mobile: boolean): Levels
	local max = if mobile then Data.maxLayers.mobile else Data.maxLayers.pc
	return AmbianceRegions.budget(AmbianceRegions.targets(c), max)
end

-- Un pas de fondu vers `targets`. Une boucle muette n'entre que s'il reste une place sous le plafond : pendant un
-- passage, jamais plus de boucles audibles que permis. Renvoie une nouvelle table.
function AmbianceRegions.advance(
	current: Levels,
	targets: Levels,
	dt: number,
	combat: boolean?,
	mobile: boolean
): Levels
	local seconds = if combat then Data.fadeSeconds.combat else Data.fadeSeconds.normal
	local step = math.max(dt, 0) / seconds
	local max = if mobile then Data.maxLayers.mobile else Data.maxLayers.pc
	local out: Levels = {}
	local playing = 0
	for name, level in current do
		local target = targets[name] or 0
		local moved = if level < target
			then math.min(target, level + step)
			else math.max(target, level - step)
		if moved > 0 then
			out[name] = moved
			if Data.layers[name].kind == "boucle" then
				playing += 1
			end
		end
	end
	local entering: { string } = {}
	for name, target in targets do
		if current[name] == nil and target > 0 then
			table.insert(entering, name)
		end
	end
	table.sort(entering)
	for _, name in entering do
		local isLoop = Data.layers[name].kind == "boucle"
		if step > 0 and (not isLoop or playing < max) then
			out[name] = math.min(targets[name], step)
			if isLoop then
				playing += 1
			end
		end
	end
	return out
end

-- Gains des familles de couches d'AudioBaladeController (vent, grillons, le reste).
function AmbianceRegions.baladeGain(c: Context, layer: string): number
	local profile = Data.regions[AmbianceRegions.placeId(c.region, c.town)]
	local duck = if c.combat then Data.combat.duck else 1
	if layer == "vent_herbe" or layer == "vent_feuilles" then
		local roof = if c.dungeon then 0 elseif c.indoors then Data.indoors.vent else 1
		return profile.balade.vent * roof * duck
	end
	if c.dungeon then
		return 0
	end
	if layer == "grillons" then
		local dry = if c.weather == "pluie" or c.weather == "orage" then 0 else 1
		return profile.balade.grillons * dry * duck
	end
	return duck
end

return AmbianceRegions
