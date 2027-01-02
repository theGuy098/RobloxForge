--!strict
-- Emplacement des gisements d'une région (logique pure, déterministe) : chaque case de `cell` studs tire quelques
-- points d'après la graine du monde ; un point est gardé si le sol le permet (terre ferme, hors route, pente et
-- distance à l'eau de la sorte, biome de la sorte). Le relief vient d'un lecteur CarteRelief injecté, la région
-- d'une fonction injectée : aucun nom de lieu ici, tout est dans GatherRegions.

local Seeded = require("./Seeded")

local GatherSpots = {}

-- Distance à l'eau au-delà de laquelle tout se vaut, studs.
GatherSpots.FAR = 1000

export type Node = {
	id: string,
	kind: string,
	x: number,
	y: number,
	z: number,
	yaw: number,
	seed: number,
	level: number,
	biome: string,
}

export type Context = {
	reader: any, -- CarteRelief.Reader
	region: any, -- GatherRegions.Region
	regionAt: (x: number, z: number) -> string?,
	-- Table des sortes (GatherRegions.Region.kinds), pour ne pas dépendre du module de données.
	seed: string,
}

-- Vrai si l'heure `hour` (0 à 24) tombe dans [from, to[ ; la fenêtre passe minuit si from > to.
function GatherSpots.inWindow(hour: number, window: { number }?): boolean
	if window == nil then
		return true
	end
	local from, to = window[1], window[2]
	if from <= to then
		return hour >= from and hour < to
	end
	return hour >= from or hour < to
end

-- Niveau d'un gisement : il monte avec la distance au centre de la région.
function GatherSpots.levelAt(region: any, x: number, z: number): number
	local dx, dz = x - region.center[1], z - region.center[2]
	local steps = math.floor(math.sqrt(dx * dx + dz * dz) / region.levelStep)
	return math.clamp(region.levels[1] + steps, region.levels[1], region.levels[2])
end

-- La sorte `kind` peut-elle pousser ici ? Mesures : biome, pente (gradient), distance à l'eau.
function GatherSpots.fits(kindCfg: any, biome: string, slope: number, shore: number): boolean
	local weight = kindCfg.biomes[biome]
	if weight == nil or weight <= 0 then
		return false
	end
	return slope >= kindCfg.slope[1]
		and slope <= kindCfg.slope[2]
		and shore >= kindCfg.shore[1]
		and shore <= kindCfg.shore[2]
end

local function keptOut(region: any, x: number, z: number): boolean
	for _, zone in region.keepOut do
		local dx, dz = x - zone[1], z - zone[2]
		if dx * dx + dz * dz < zone[3] * zone[3] then
			return true
		end
	end
	return false
end

-- Gisements d'une case (cx, cz). Même graine, mêmes gisements, sur tous les serveurs.
function GatherSpots.cell(ctx: Context, cx: number, cz: number): { Node }
	local region = ctx.region
	local size = region.cell
	local list: { Node } = {}
	local key = `{cx}:{cz}`
	local rng = Seeded.new(`gather:{ctx.seed}:{region.region}:{key}`)
	for attempt = 1, region.attempts do
		local x, z = (cx + rng()) * size, (cz + rng()) * size
		local roll, pick, yaw, seed = rng(), rng(), rng() * math.pi * 2, math.floor(rng() * 1e6)
		if roll > region.chance or ctx.regionAt(x, z) ~= region.region or keptOut(region, x, z) then
			continue
		end
		local h, water, _, slope, farShore, roadAxis, roadHalf = ctx.reader.sample(x, z)
		local shore = math.min(farShore, GatherSpots.FAR) -- l'infini devient « très loin »
		if
			water ~= nil
			or shore < region.waterMargin
			or roadAxis - roadHalf < region.roadMargin
		then
			continue
		end
		local biome = ctx.reader.biome(x, z)
		if biome == nil then
			continue
		end
		local total = 0
		local weights: { number } = {}
		for i, kind in region.order do
			local cfg = region.kinds[kind]
			local w = if GatherSpots.fits(cfg, biome, slope, shore) then cfg.biomes[biome] else 0
			weights[i] = w
			total += w
		end
		if total <= 0 then
			continue
		end
		local at = pick * total
		for i, kind in region.order do
			at -= weights[i]
			if weights[i] > 0 and at <= 0 then
				table.insert(list, {
					id = `{kind}:{key}:{attempt}`,
					kind = kind,
					x = x,
					y = h,
					z = z,
					yaw = yaw,
					seed = seed,
					level = GatherSpots.levelAt(region, x, z),
					biome = biome,
				})
				break
			end
		end
	end
	return list
end

-- Gisements posés à la main (region.spots) : mêmes champs que ceux de la graine.
function GatherSpots.fixed(ctx: Context): { Node }
	local region = ctx.region
	local list: { Node } = {}
	for index, spot in region.spots or {} do
		local h = ctx.reader.sample(spot.x, spot.z)
		table.insert(list, {
			id = `{spot.kind}:fixe:{index}`,
			kind = spot.kind,
			x = spot.x,
			y = h,
			z = spot.z,
			yaw = index * 1.7,
			seed = index * 7919,
			level = GatherSpots.levelAt(region, spot.x, spot.z),
			biome = ctx.reader.biome(spot.x, spot.z) or "",
		})
	end
	return list
end

-- Cases à parcourir autour d'un point, dans un rayon.
function GatherSpots.cellsAround(region: any, x: number, z: number, radius: number): { { number } }
	local size = region.cell
	local cells = {}
	for cx = math.floor((x - radius) / size), math.floor((x + radius) / size) do
		for cz = math.floor((z - radius) / size), math.floor((z + radius) / size) do
			table.insert(cells, { cx, cz })
		end
	end
	return cells
end

-- Matériaux possibles d'un gisement à cette heure : liste { id, weight }. `fine` : un geste fin favorise les rares.
function GatherSpots.pool(
	kindCfg: any,
	rules: any,
	hour: number,
	nodeLevel: number,
	biome: string,
	fine: boolean
): { { id: string, weight: number } }
	local out: { { id: string, weight: number } } = {}
	for _, item in kindCfg.pool do
		local biomes: { string }? = item.biomes
		if
			nodeLevel >= (item.minLevel or 1)
			and GatherSpots.inWindow(hour, item.hours)
			and (biomes == nil or table.find(biomes, biome) ~= nil)
		then
			local w = item.weight
			if fine and w < 1.5 then
				w *= rules.fineRarityBoost
			end
			table.insert(out, { id = item.id, weight = w })
		end
	end
	return out
end

-- Tirage pondéré (`roll` dans [0, 1[). nil si la liste est vide.
function GatherSpots.choose(pool: { { id: string, weight: number } }, roll: number): string?
	local total = 0
	for _, item in pool do
		total += item.weight
	end
	if total <= 0 then
		return nil
	end
	local at = roll * total
	for _, item in pool do
		at -= item.weight
		if at < 0 then
			return item.id
		end
	end
	return pool[#pool].id
end

-- Unités d'un gisement neuf à cette heure (la rosée et le soir en ajoutent une).
function GatherSpots.stock(kindCfg: any, hour: number): number
	local extra = if kindCfg.boost ~= nil and GatherSpots.inWindow(hour, kindCfg.boostHours)
		then 1
		else 0
	return kindCfg.stock + extra
end

return GatherSpots
