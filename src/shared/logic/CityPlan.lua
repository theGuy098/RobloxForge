--!strict
-- Plan d'une ville : îlots de deux rangées de façades, rues, avenue centrale et place.
-- Déterministe : la même graine donne la même ville sur tous les serveurs.

export type Options = {
	seed: number,
	radius: number,
	plaza: number?,
	-- 0 : maisons basses (village), 1 : grande ville
	density: number?,
}

export type Lot = {
	model: string,
	floors: number,
	palette: string,
	x: number,
	z: number,
	yaw: number,
	width: number,
}

local STREET = 24
local AVENUE = 36
local CROSS_EVERY = 150
local CROSS_WIDTH = 22
local GAP = 0.8

local CityPlan = {}

-- Générateur pseudo-aléatoire simple, identique dans Studio et dans les tests.
local function random(seed: number): () -> number
	local state = (seed * 7919 + 104729) % 2147483647
	return function()
		state = (state * 48271) % 2147483647
		return state / 2147483647
	end
end

function CityPlan.generate(kit: any, options: Options): { Lot }
	local nextValue = random(options.seed)
	local plaza = options.plaza or 60
	local density = options.density or 1
	local reach = options.radius * 0.85
	local rowStep = kit.depth * 2 + STREET + 2
	local lots: { Lot } = {}
	local rows = math.floor(reach / rowStep)

	for k = -rows, rows do
		local blockZ = k * rowStep
		-- yaw 0 : façade vers +Z
		for _, side in
			{
				{ z = blockZ + kit.depth / 2 + 1, yaw = 0 },
				{ z = blockZ - kit.depth / 2 - 1, yaw = 180 },
			}
		do
			local x = -reach
			while x < reach do
				local model = kit.models[1 + math.floor(nextValue() * #kit.models)]
				local width = model.width
				local center = x + width / 2
				local sinceCross = (x + reach) % CROSS_EVERY
				if math.abs(center) < AVENUE / 2 + width / 2 then
					x = AVENUE / 2
				elseif sinceCross + width > CROSS_EVERY then
					x += CROSS_EVERY - sinceCross + CROSS_WIDTH
				else
					local distance = math.sqrt(center * center + side.z * side.z)
					if distance + width / 2 < reach and distance > plaza + width / 2 then
						local central = (1 - distance / reach) * density
						local floors = model.min
							+ math.floor((model.max - model.min) * central + nextValue() * 1.2)
						table.insert(lots, {
							model = model.id,
							floors = math.clamp(floors, model.min, model.max),
							palette = kit.paletteOrder[1 + math.floor(
								nextValue() * #kit.paletteOrder
							)],
							x = center,
							z = side.z,
							yaw = side.yaw,
							width = width,
						})
					end
					x += width + GAP
				end
			end
		end
	end
	return lots
end

export type Street = { x: number, z: number, sizeX: number, sizeZ: number }
export type Wall = { x: number, z: number, yaw: number, length: number }
export type Point = { x: number, z: number, yaw: number }

local WALL_SEGMENT = 48
local GATE_HALF = 20

-- Rues, remparts, tours et portes autour des mêmes îlots que `generate`.
function CityPlan.surroundings(
	kit: any,
	options: Options,
	walled: boolean
): {
	streets: { Street },
	walls: { Wall },
	towers: { Point },
	gates: { Point },
}
	local reach = options.radius * 0.85
	local rowStep = kit.depth * 2 + STREET + 2
	local rows = math.floor(reach / rowStep)
	local streets: { Street } = {}

	for k = -rows - 1, rows do
		local z = (k + 0.5) * rowStep
		if math.abs(z) < reach then
			local half = math.sqrt(reach * reach - z * z)
			table.insert(streets, { x = 0, z = z, sizeX = half * 2, sizeZ = STREET })
		end
	end
	table.insert(streets, { x = 0, z = 0, sizeX = AVENUE, sizeZ = reach * 2 + 32 })
	local x = -reach + CROSS_EVERY
	while x < reach do
		local center = x + CROSS_WIDTH / 2
		if math.abs(center) < reach then
			local half = math.sqrt(reach * reach - center * center)
			table.insert(streets, { x = center, z = 0, sizeX = CROSS_WIDTH, sizeZ = half * 2 })
		end
		x += CROSS_EVERY
	end

	local walls: { Wall } = {}
	local towers: { Point } = {}
	local gates: { Point } = {}
	if not walled then
		return { streets = streets, walls = walls, towers = towers, gates = gates }
	end

	local radius = reach + 16
	local eastZ = rowStep / 2
	local eastAngle = math.asin(eastZ / radius)
	-- Sud, nord (avenue), est et ouest (grande rue).
	local angles = { math.pi / 2, -math.pi / 2, eastAngle, math.pi - eastAngle }
	local function yawAt(a: number): number
		return math.atan2(-math.cos(a), -math.sin(a))
	end
	for _, a in angles do
		table.insert(gates, { x = radius * math.cos(a), z = radius * math.sin(a), yaw = yawAt(a) })
		for _, side in { -1, 1 } do
			local flank = a + side * (GATE_HALF + 6) / radius
			table.insert(
				towers,
				{ x = radius * math.cos(flank), z = radius * math.sin(flank), yaw = yawAt(flank) }
			)
		end
	end

	local count = math.ceil(2 * math.pi * radius / WALL_SEGMENT)
	local step = 2 * math.pi / count
	for i = 0, count - 1 do
		local a = (i + 0.5) * step
		local px, pz = radius * math.cos(a), radius * math.sin(a)
		local open = false
		for _, gate in gates do
			if math.sqrt((px - gate.x) ^ 2 + (pz - gate.z) ^ 2) < GATE_HALF + WALL_SEGMENT / 2 then
				open = true
			end
		end
		if not open then
			table.insert(walls, { x = px, z = pz, yaw = yawAt(a), length = radius * step + 1 })
			if i % 5 == 0 then
				local b = i * step
				table.insert(
					towers,
					{ x = radius * math.cos(b), z = radius * math.sin(b), yaw = yawAt(b) }
				)
			end
		end
	end
	return { streets = streets, walls = walls, towers = towers, gates = gates }
end

return CityPlan
