--!strict
-- Emplacement des coffres (logique pure, déterministe) : le même continent donne les mêmes coffres sur tous
-- les serveurs. Quatre sortes de lieux :
--   ville   : dans les villes et villages, entre les bâtiments (communs et rares surtout) ;
--   route   : au bord des routes, à vue (communs surtout) ;
--   sauvage : en pleine campagne, une case sur deux environ ;
--   cache   : loin des routes, en montagne et dans la sylve : c'est là que dorment les légendaires.
-- Les coffres sont répartis par cases ; le serveur ne fait apparaître que celles proches des joueurs.

local Seeded = require("./Seeded")

local ChestPlan = {}

export type Spot = { id: string, x: number, z: number, rarity: string, kind: string }

local function pickRarity(weights: { [string]: number }, order: { string }, roll: number): string
	local total = 0
	for _, rarity in order do
		total += weights[rarity] or 0
	end
	local at = roll * total
	for _, rarity in order do
		at -= weights[rarity] or 0
		if at <= 0 then
			return rarity
		end
	end
	return order[1]
end

local function segmentDistance(
	px: number,
	pz: number,
	ax: number,
	az: number,
	bx: number,
	bz: number
): number
	local dx, dz = bx - ax, bz - az
	local length2 = dx * dx + dz * dz
	local t = if length2 > 0
		then math.clamp(((px - ax) * dx + (pz - az) * dz) / length2, 0, 1)
		else 0
	local cx, cz = ax + dx * t, az + dz * t
	return math.sqrt((px - cx) ^ 2 + (pz - cz) ^ 2)
end

function ChestPlan.new(continent: any, config: any)
	local size = config.cellSize
	local buckets: { [string]: { Spot } } = {}

	local function cellOf(x: number, z: number): (number, number)
		return math.floor(x / size), math.floor(z / size)
	end
	local function add(spot: Spot)
		local cx, cz = cellOf(spot.x, spot.z)
		local key = `{cx}:{cz}`
		buckets[key] = buckets[key] or {}
		table.insert(buckets[key], spot)
	end

	-- Segments de routes, pour la distance aux routes (cachettes) et pour les coffres de bord de route.
	local segments: { { number } } = {}
	local roads: { { { number } } } = {}
	for _, road in continent.roads do
		table.insert(roads, road)
		for i = 1, #road - 1 do
			table.insert(segments, { road[i][1], road[i][2], road[i + 1][1], road[i + 1][2] })
		end
	end
	local start = continent.start
	local zone = continent.startZone
	local startRoad = {}
	for _, point in zone.road do
		table.insert(startRoad, { start.x + point[1], start.z + point[2] })
	end
	table.insert(roads, startRoad)
	for i = 1, #startRoad - 1 do
		table.insert(
			segments,
			{ startRoad[i][1], startRoad[i][2], startRoad[i + 1][1], startRoad[i + 1][2] }
		)
	end

	local function roadDistance(x: number, z: number): number
		local best = math.huge
		for _, s in segments do
			-- Rejet rapide : boîte englobante élargie.
			local minX, maxX = math.min(s[1], s[3]) - best, math.max(s[1], s[3]) + best
			local minZ, maxZ = math.min(s[2], s[4]) - best, math.max(s[2], s[4]) + best
			if x >= minX and x <= maxX and z >= minZ and z <= maxZ then
				best = math.min(best, segmentDistance(x, z, s[1], s[2], s[3], s[4]))
			end
		end
		return best
	end

	local function inTown(x: number, z: number, margin: number): boolean
		for _, city in continent.cities do
			if (x - city.x) ^ 2 + (z - city.z) ^ 2 < (city.radius + margin) ^ 2 then
				return true
			end
		end
		for _, t in zone.towns do
			if (x - start.x - t[1]) ^ 2 + (z - start.z - t[2]) ^ 2 < (t[3] + margin) ^ 2 then
				return true
			end
		end
		return false
	end

	local function regionAt(x: number, z: number): any
		local best, bestDistance = nil, math.huge
		for _, region in continent.regions do
			local d = (x - region.x) ^ 2 + (z - region.z) ^ 2
			if d < bestDistance then
				best, bestDistance = region, d
			end
		end
		return best
	end

	local function onLand(x: number, z: number): boolean
		local limit = continent.radius - 600
		return x * x + z * z < limit * limit and z < continent.southCoastZ - 250
	end

	local function rarityFor(kind: string, rng: () -> number): string
		return pickRarity(config.placement[kind], config.order, rng())
	end

	-- Villes : un coffre pour `cityPerStuds` studs de rayon, répartis dans le disque.
	local function town(id: string, cx: number, cz: number, radius: number)
		local count = math.max(2, math.floor(radius / config.cityPerStuds))
		for i = 1, count do
			local rng = Seeded.new(`ville:{id}:{i}`)
			local angle = rng() * math.pi * 2
			local distance = math.sqrt(rng()) * radius * 0.92
			add({
				id = `ville:{id}:{i}`,
				x = cx + math.cos(angle) * distance,
				z = cz + math.sin(angle) * distance,
				rarity = rarityFor("ville", rng),
				kind = "ville",
			})
		end
	end
	for _, city in continent.cities do
		town(city.id, city.x, city.z, city.radius)
	end
	for index, t in zone.towns do
		town(`depart{index}`, start.x + t[1], start.z + t[2], t[3])
	end

	-- Routes : un point tous les `routeSpacing` studs, un coffre sur `1 / routeChance`, un peu à l'écart.
	for roadIndex, road in roads do
		local carried = 0
		for i = 1, #road - 1 do
			local ax, az, bx, bz = road[i][1], road[i][2], road[i + 1][1], road[i + 1][2]
			local length = math.sqrt((bx - ax) ^ 2 + (bz - az) ^ 2)
			local steps = math.floor(length / config.routeSpacing)
			for step = 1, steps do
				local t = step / (steps + 1)
				local x, z = ax + (bx - ax) * t, az + (bz - az) * t
				carried += 1
				local rng = Seeded.new(`route:{roadIndex}:{i}:{step}`)
				if rng() < config.routeChance and not inTown(x, z, 40) then
					local nx, nz = -(bz - az) / length, (bx - ax) / length
					local side = if rng() < 0.5 then -1 else 1
					local away = 9 + rng() * 14
					add({
						id = `route:{roadIndex}:{i}:{step}`,
						x = x + nx * away * side,
						z = z + nz * away * side,
						rarity = rarityFor("route", rng),
						kind = "route",
					})
				end
			end
		end
	end

	-- Campagne et cachettes : décidées case par case, à la demande.
	local decided: { [string]: boolean } = {}
	local function decideCell(cx: number, cz: number)
		local key = `{cx}:{cz}`
		if decided[key] then
			return
		end
		decided[key] = true
		local rng = Seeded.new(`case:{key}`)
		local function point(): (number, number)
			return (cx + rng()) * size, (cz + rng()) * size
		end
		local x, z = point()
		if onLand(x, z) and not inTown(x, z, 80) and rng() < config.wildChance then
			add({
				id = `sauvage:{key}`,
				x = x,
				z = z,
				rarity = rarityFor("sauvage", rng),
				kind = "sauvage",
			})
		end
		-- Cachette : loin de toute route ; deux fois plus fréquente en montagne et dans la sylve.
		local hx, hz = point()
		if onLand(hx, hz) and not inTown(hx, hz, 200) then
			local region = regionAt(hx, hz)
			local rugged = region ~= nil
				and (region.peaks > 0 or string.find(region.id, "sylve", 1, true) ~= nil)
			local chance = config.cacheChance * (if rugged then 2 else 1)
			if rng() < chance and roadDistance(hx, hz) > 450 then
				add({
					id = `cache:{key}`,
					x = hx,
					z = hz,
					rarity = rarityFor("cache", rng),
					kind = "cache",
				})
			end
		end
	end

	return {
		-- Coffres de la case (cx, cz).
		cell = function(cx: number, cz: number): { Spot }
			decideCell(cx, cz)
			return buckets[`{cx}:{cz}`] or {}
		end,
		cellOf = cellOf,
		cellSize = size,
		-- Tous les coffres du continent (tests, statistiques).
		all = function(): { Spot }
			local radius = continent.radius
			for cx = math.floor(-radius / size) - 1, math.floor(radius / size) + 1 do
				for cz = math.floor(-radius / size) - 1, math.floor(radius / size) + 1 do
					decideCell(cx, cz)
				end
			end
			local out = {}
			for _, list in buckets do
				for _, spot in list do
					table.insert(out, spot)
				end
			end
			return out
		end,
		roadDistance = roadDistance,
		inTown = inTown,
		regionAt = regionAt,
		onLand = onLand,
	}
end

return ChestPlan
