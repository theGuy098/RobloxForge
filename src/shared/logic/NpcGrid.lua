--!strict
-- Choix des PNJ à instancier : découpage du monde en cases pour ne regarder que le voisinage des
-- joueurs, hystérésis entre apparition et disparition, plafond par joueur. Logique pure.

export type Point = { id: string, x: number, z: number, priority: boolean? }
export type Viewer = { x: number, z: number }
export type Options = { spawnRadius: number, despawnRadius: number, cap: number }
export type Wanted = { id: string, distance: number }

export type NpcGrid = {
	-- Renvoie les PNJ qui doivent exister, les plus proches d'abord.
	select: (viewers: { Viewer }, present: { [string]: any }) -> { Wanted },
}

local NpcGrid = {}

-- Avantage de classement (studs) des PNJ déjà là et des PNJ essentiels, quand le plafond tranche.
local KEEP_BONUS = 15
local PRIORITY_BONUS = 60

function NpcGrid.new(points: { Point }, options: Options): NpcGrid
	local size = options.despawnRadius
	local cells: { [string]: { Point } } = {}
	for _, point in points do
		local key = `{math.floor(point.x / size)}:{math.floor(point.z / size)}`
		local cell = cells[key]
		if cell == nil then
			cell = {}
			cells[key] = cell
		end
		table.insert(cell, point)
	end

	local function select(viewers: { Viewer }, present: { [string]: any }): { Wanted }
		local best: { [string]: number } = {}
		for _, viewer in viewers do
			local cx, cz = math.floor(viewer.x / size), math.floor(viewer.z / size)
			local found: { { id: string, distance: number, rank: number } } = {}
			for dx = -1, 1 do
				for dz = -1, 1 do
					local cell: { Point } = cells[`{cx + dx}:{cz + dz}`] or {}
					for _, point in cell do
						local distance =
							math.sqrt((point.x - viewer.x) ^ 2 + (point.z - viewer.z) ^ 2)
						local there = present[point.id] ~= nil
						local limit = if there then options.despawnRadius else options.spawnRadius
						if distance <= limit then
							local rank = distance
								- (if there then KEEP_BONUS else 0)
								- (if point.priority then PRIORITY_BONUS else 0)
							table.insert(found, { id = point.id, distance = distance, rank = rank })
						end
					end
				end
			end
			table.sort(found, function(a, b)
				if a.rank ~= b.rank then
					return a.rank < b.rank
				end
				return a.id < b.id
			end)
			for i = 1, math.min(options.cap, #found) do
				local item = found[i]
				local current = best[item.id]
				if current == nil or item.distance < current then
					best[item.id] = item.distance
				end
			end
		end
		local list: { Wanted } = {}
		for id, distance in best do
			table.insert(list, { id = id, distance = distance })
		end
		table.sort(list, function(a, b)
			if a.distance ~= b.distance then
				return a.distance < b.distance
			end
			return a.id < b.id
		end)
		return list
	end

	return { select = select }
end

return NpcGrid
