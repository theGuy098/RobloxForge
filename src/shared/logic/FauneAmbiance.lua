--!strict
-- Faune d'ambiance (logique pure, sans API Roblox) : où les animaux d'une région se tiennent, comment ils réagissent
-- au pas, à la course, aux coups et à la nuit, et lesquels bougent. Aucun effet sur le jeu. Le client peuple les
-- cases autour du joueur ; les mêmes graines donnent les mêmes animaux. Les règles d'activité (nocturnes,
-- crépusculaires) sont celles de logic/Faune.

local Faune = require("./Faune")
local Seeded = require("./Seeded")

local FauneAmbiance = {}

export type Mode = "dort" | "brouter" | "alerte" | "fuite" | "envol"

export type Spawn = {
	id: string,
	species: any,
	x: number,
	y: number,
	z: number,
	yaw: number,
	count: number,
}

export type Context = {
	reader: any, -- CarteRelief.Reader
	region: any, -- FauneRegionData.Region
	regionAt: (x: number, z: number) -> string?,
	keepOut: { { number } }, -- x, z, rayon
	config: any, -- FauneRegionData.config
	seed: string,
}

-- Rayon de bruit d'un joueur selon son allure, en studs.
function FauneAmbiance.noiseRadius(
	cfg: any,
	speed: number,
	jumping: boolean,
	fighting: boolean
): number
	local radius = 0
	if speed > 14 then
		radius = cfg.noise.run
	elseif speed > 1 then
		radius = cfg.noise.walk * math.clamp(speed / 8, 0.5, 1.5)
	end
	if jumping then
		radius = math.max(radius, cfg.noise.jump)
	end
	if fighting then
		radius = math.max(radius, cfg.noise.combat)
	end
	return radius
end

-- Biome de faune (prairie, lisière, rivage) d'après le biome de la carte et la distance à l'eau ; nil : pas d'animal.
function FauneAmbiance.faunaBiome(mapBiome: string?, shore: number, shoreMax: number): string?
	if mapBiome == nil then
		return nil
	end
	if mapBiome == "vallee_fluviale" and shore <= shoreMax then
		return "rivage"
	elseif
		mapBiome == "prairie_vallonnee"
		or mapBiome == "bocage_agricole"
		or mapBiome == "vallee_fluviale"
	then
		return "prairie"
	elseif mapBiome == "foret_feuillus" or mapBiome == "lande_bruyere" then
		return "lisiere"
	end
	return nil
end

-- Réaction d'un animal : distance au joueur le plus proche, bruit (rayon), heure de jeu.
function FauneAmbiance.mode(
	cfg: any,
	species: any,
	distance: number,
	noise: number,
	hour: number
): Mode
	local resting = species.kind ~= "poisson" and Faune.activity(species.animal, hour) < 0.5
	local k = if resting then cfg.restFactor else 1
	local fleeRadius = species.flee * k + noise * 0.6
	local alertRadius = species.alert * k + noise
	if distance < fleeRadius then
		return if species.kind == "echassier" or species.kind == "oiseau_sol"
			then "envol"
			else "fuite"
	elseif distance < alertRadius then
		return "alerte"
	end
	return if resting and noise * cfg.noiseWake < distance then "dort" else "brouter"
end

-- Animaux qui bougent : les `max` plus proches parmi ceux qui sont dans le rayon de surveillance et pas endormis.
-- Chaque entrée : { key, x, z, mode }. Renvoie l'ensemble des clés animées.
function FauneAmbiance.animated(
	list: { { key: string, x: number, z: number, mode: Mode } },
	px: number,
	pz: number,
	cfg: any
): { [string]: boolean }
	local near: { { key: string, d: number } } = {}
	for _, item in list do
		local d = (item.x - px) ^ 2 + (item.z - pz) ^ 2
		if d <= cfg.watch ^ 2 and item.mode ~= "dort" then
			table.insert(near, { key = item.key, d = d })
		end
	end
	table.sort(near, function(a, b)
		return a.d < b.d
	end)
	local out: { [string]: boolean } = {}
	for i = 1, math.min(cfg.maxAnimated, #near) do
		out[near[i].key] = true
	end
	return out
end

local function keptOut(ctx: Context, x: number, z: number): boolean
	for _, zone in ctx.keepOut do
		local reach = zone[3] + ctx.config.townMargin
		if (x - zone[1]) ^ 2 + (z - zone[2]) ^ 2 < reach ^ 2 then
			return true
		end
	end
	return false
end

-- Animaux terrestres d'une case à une heure donnée (la même case donne les mêmes points ; l'heure ne change que
-- l'espèce tirée).
function FauneAmbiance.cell(ctx: Context, cx: number, cz: number, hour: number): { Spawn }
	local cfg = ctx.config
	local list: { Spawn } = {}
	local rng = Seeded.new(`faune:{ctx.seed}:{ctx.region.region}:{cx}:{cz}`)
	for attempt = 1, cfg.attempts do
		local x, z = (cx + rng()) * cfg.cell, (cz + rng()) * cfg.cell
		local roll, pickRoll, groupRoll, yaw = rng(), rng(), rng(), rng() * math.pi * 2
		if roll > cfg.chance or ctx.regionAt(x, z) ~= ctx.region.region or keptOut(ctx, x, z) then
			continue
		end
		local h, water, _, slope, shore, roadAxis, roadHalf = ctx.reader.sample(x, z)
		if water ~= nil or slope > cfg.slopeMax or roadAxis - roadHalf < 6 or shore < 3 then
			continue
		end
		local biome = FauneAmbiance.faunaBiome(ctx.reader.biome(x, z), shore, cfg.shoreMax)
		if biome == nil then
			continue
		end
		local species = Faune.pickSpecies(ctx.region.species, biome, pickRoll, hour)
		if species == nil then
			continue
		end
		local low, high = species.group[1], species.group[2]
		table.insert(list, {
			id = `{cx}:{cz}:{attempt}`,
			species = species,
			x = x,
			y = h,
			z = z,
			yaw = yaw,
			count = math.clamp(low + math.floor(groupRoll * (high - low + 1)), low, high),
		})
	end
	return list
end

-- Bancs de poissons d'une case : points en eau assez profonde (rivière ou lac), à la profondeur du banc.
function FauneAmbiance.fish(ctx: Context, cx: number, cz: number): { Spawn }
	local cfg = ctx.config
	local list: { Spawn } = {}
	local fish: any = nil
	for _, species in ctx.region.species do
		if species.kind == "poisson" then
			fish = species
		end
	end
	if fish == nil then
		return list
	end
	local rng = Seeded.new(`poisson:{ctx.seed}:{ctx.region.region}:{cx}:{cz}`)
	for attempt = 1, cfg.attempts * 2 do
		local x, z = (cx + rng()) * cfg.cell, (cz + rng()) * cfg.cell
		local groupRoll, yaw = rng(), rng() * math.pi * 2
		local h, level, kind = ctx.reader.sample(x, z)
		if level ~= nil and (kind == "riviere" or kind == "lac") and level - h >= cfg.fishDepth then
			table.insert(list, {
				id = `{cx}:{cz}:f{attempt}`,
				species = fish,
				x = x,
				y = level - math.min(level - h, 4) * 0.5, -- à mi-profondeur, jamais plus bas que 2 studs
				z = z,
				yaw = yaw,
				count = math.clamp(
					fish.group[1] + math.floor(groupRoll * (fish.group[2] - fish.group[1] + 1)),
					fish.group[1],
					fish.group[2]
				),
			})
		end
	end
	return list
end

-- Cases à parcourir autour d'un point dans le rayon de peuplement.
function FauneAmbiance.cellsAround(cfg: any, x: number, z: number): { { number } }
	local cells = {}
	local r = cfg.radius
	for cx = math.floor((x - r) / cfg.cell), math.floor((x + r) / cfg.cell) do
		for cz = math.floor((z - r) / cfg.cell), math.floor((z + r) / cfg.cell) do
			table.insert(cells, { cx, cz })
		end
	end
	return cells
end

return FauneAmbiance
