--!strict
-- Placement déterministe des lieux à explorer (voir data/PoiData). Une case de 1 400 studs contient au
-- plus un lieu ; le type est tiré dans l'ordre de PoiData.order. Les lieux évitent les villes et les routes.

local Seeded = require("./Seeded")

local PoiPlan = {}

export type Poi = { id: string, kind: string, x: number, z: number, yaw: number, seed: number }

-- `chestPlan` fournit les aides géométriques (routes, villes, régions, terre ferme).
function PoiPlan.new(chestPlan: any, config: any)
	local size = config.cellSize
	local cache: { [string]: { Poi } } = {}

	local function decide(cx: number, cz: number): { Poi }
		local key = `{cx}:{cz}`
		local found = cache[key]
		if found then
			return found
		end
		local list: { Poi } = {}
		cache[key] = list
		local rng = Seeded.new(`poi:{key}`)
		local x, z = (cx + 0.15 + rng() * 0.7) * size, (cz + 0.15 + rng() * 0.7) * size
		local yaw = rng() * math.pi * 2
		local roll = rng()
		if
			not chestPlan.onLand(x, z)
			or chestPlan.inTown(x, z, config.townMargin)
			or chestPlan.roadDistance(x, z) < config.minRoadDistance
		then
			return list
		end
		local region = chestPlan.regionAt(x, z)
		local rugged = region ~= nil
			and (region.peaks > 0 or string.find(region.id, "sylve", 1, true) ~= nil)
		local at = 0
		for _, kind in config.order do
			local spec = config.kinds[kind]
			at += spec.chance * (if rugged then spec.ruggedFactor else 1)
			if roll < at then
				table.insert(list, {
					id = `{kind}:{key}`,
					kind = kind,
					x = x,
					z = z,
					yaw = yaw,
					seed = math.floor(rng() * 1e6),
				})
				break
			end
		end
		return list
	end

	return {
		cell = decide,
		cellSize = size,
		all = function(): { Poi }
			local radius = chestPlan and 60000 or 0
			local out = {}
			for cx = math.floor(-radius / size) - 1, math.floor(radius / size) + 1 do
				for cz = math.floor(-radius / size) - 1, math.floor(radius / size) + 1 do
					for _, poi in decide(cx, cz) do
						table.insert(out, poi)
					end
				end
			end
			return out
		end,
	}
end

return PoiPlan
